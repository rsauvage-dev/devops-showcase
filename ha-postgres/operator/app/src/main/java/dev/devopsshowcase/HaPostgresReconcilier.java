package dev.devopsshowcase;

import io.fabric8.kubernetes.api.model.Pod;
import io.fabric8.kubernetes.client.KubernetesClient;
import io.javaoperatorsdk.operator.api.config.informer.InformerEventSourceConfiguration;
import io.javaoperatorsdk.operator.api.reconciler.*;
import io.javaoperatorsdk.operator.api.reconciler.dependent.Dependent;
import io.javaoperatorsdk.operator.processing.event.source.EventSource;
import io.javaoperatorsdk.operator.processing.event.source.informer.InformerEventSource;

import java.util.List;
import java.util.Set;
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
    private final ServiceDependentResource serviceDependentResource = new ServiceDependentResource();
    private final ConfigMapDependentResource configMapDependentResource = new ConfigMapDependentResource();
    private final StatefulsetDependentResource statefulsetDependentResource = new StatefulsetDependentResource();

    @Override
    public List<EventSource<?, HaPostgres>> prepareEventSources(EventSourceContext<HaPostgres> context) {
        var podInformerEventSourceConfiguration = InformerEventSourceConfiguration
                .from(Pod.class, HaPostgres.class)
                .withSecondaryToPrimaryMapper(new PodToHaPostgresMapper(context.getClient()))
                .withOnUpdateFilter((_, _) -> false)
                .build();
        return List.of(new InformerEventSource<>(podInformerEventSourceConfiguration));
    }

    @Override
    public UpdateControl<HaPostgres> reconcile(HaPostgres resource, Context<HaPostgres> context) throws Exception {
        this.serviceDependentResource.reconcile(resource, context);
        this.statefulsetDependentResource.reconcile(resource, context);
        var configMap = this.configMapDependentResource.reconcile(resource, context).getSingleResource().orElse(null);
        if (configMap == null) return UpdateControl.noUpdate();

        Set<Pod> pods = context.getSecondaryResources(Pod.class);

        var postgresServersStatuses = this.configMapDependentResource.getPostgresServerStatuses();
        var postgresDesiredRoles = this.configMapDependentResource.getPostgresServerDesiredRoles();

        for (var pod: pods) {
            var name = pod.getMetadata().getName();
            var postgresServerStatus = postgresServersStatuses.get(name);
            var postgresDesiredRole = postgresDesiredRoles.get(name);

            if (postgresServerStatus == HaPostgres.HaPostgresServerStatus.STANDBY && postgresDesiredRole == HaPostgres.HaPostgresServerRole.PRIMARY) {
                this.promoteStandBy(context.getClient(), pod);
            }
            if (postgresDesiredRole == HaPostgres.HaPostgresServerRole.STANDBY) {
                this.updateStandByPrimaryConninfo(context.getClient(), pod);
            }

            this.configMapDependentResource.getPrimary().ifPresent(primaryName -> {
                if (primaryName.equals(name)) pod.getMetadata().getLabels().put("role", "primary");
                else pod.getMetadata().getLabels().remove("role");
                context.getClient().resource(pod).update();
            });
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
