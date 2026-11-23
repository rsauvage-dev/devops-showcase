package dev.devopsshowcase;

import io.fabric8.kubernetes.api.model.Pod;
import io.fabric8.kubernetes.client.KubernetesClient;
import io.javaoperatorsdk.operator.api.config.informer.InformerEventSourceConfiguration;
import io.javaoperatorsdk.operator.api.reconciler.*;
import io.javaoperatorsdk.operator.api.reconciler.dependent.Dependent;
import io.javaoperatorsdk.operator.processing.event.source.EventSource;
import io.javaoperatorsdk.operator.processing.event.source.informer.InformerEventSource;

import java.util.List;
import java.util.function.Function;
import java.util.stream.Collectors;

@Workflow(
        dependents = {
                @Dependent(type = ServiceDependentResource.class),
                @Dependent(type = StatefulsetDependentResource.class),
                @Dependent(type = ConfigMapDependentResource.class)
        }
)
public class HaPostgresReconcilier implements Reconciler<HaPostgres> {

    private final ConfigMapDependentResource configMapDependentResource = new ConfigMapDependentResource();
    private final StatefulsetDependentResource statefulsetDependentResource = new StatefulsetDependentResource();

    @Override
    public List<EventSource<?, HaPostgres>> prepareEventSources(EventSourceContext<HaPostgres> context) {
        var podInformerEventSourceConfiguration = InformerEventSourceConfiguration
                .from(Pod.class, HaPostgres.class)
                .withSecondaryToPrimaryMapper(new PodToHaPostgresMapper(context.getClient()))
                .build();
        return List.of(new InformerEventSource<>(podInformerEventSourceConfiguration));
    }

    @Override
    public UpdateControl<HaPostgres> reconcile(HaPostgres resource, Context<HaPostgres> context) throws Exception {
        this.statefulsetDependentResource.reconcile(resource, context);
        var configMap = this.configMapDependentResource.reconcile(resource, context).getSingleResource().orElse(null);
        if (configMap == null) return UpdateControl.noUpdate();

        var podMap = context.getSecondaryResources(Pod.class).stream().collect(Collectors.toMap(
                pod -> pod.getMetadata().getName(),
                Function.identity()
        ));

        var postgresServersStatuses = this.configMapDependentResource.getPostgresServerStatuses();
        var postgresDesiredRoles = this.configMapDependentResource.getPostgresServerDesiredRoles();

        for (var entry: podMap.entrySet()) {
            var postgresServerStatus = postgresServersStatuses.get(entry.getKey());
            var postgresDesiredRole = postgresDesiredRoles.get(entry.getKey());

            if (postgresServerStatus == HaPostgres.HaPostgresServerStatus.STANDBY && postgresDesiredRole == HaPostgres.HaPostgresServerRole.PRIMARY) {
                this.promoteStandBy(context.getClient(), entry.getValue());
            }
            if (postgresDesiredRole == HaPostgres.HaPostgresServerRole.STANDBY) {
                this.updateStandByPrimaryConninfo(context.getClient(), entry.getValue());
            }
        }

        return UpdateControl.noUpdate();
    }

    private void promoteStandBy(KubernetesClient client, Pod pod) {
        client.pods().withName(pod.getMetadata().getName()).exec("/opt/install/scripts/promote-standby.sh");
    }

    private void updateStandByPrimaryConninfo(KubernetesClient client, Pod pod) {
        client.pods().withName(pod.getMetadata().getName()).exec("/opt/install/scripts/update-standby-primary-conninfo.sh");
    }
}
