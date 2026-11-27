package dev.devopsshowcase;

import io.fabric8.kubernetes.api.model.ConfigMap;
import io.fabric8.kubernetes.api.model.Pod;
import io.fabric8.kubernetes.client.KubernetesClient;
import io.fabric8.kubernetes.client.dsl.ExecWatch;
import io.javaoperatorsdk.operator.api.config.informer.InformerEventSourceConfiguration;
import io.javaoperatorsdk.operator.api.reconciler.*;
import io.javaoperatorsdk.operator.api.reconciler.dependent.Dependent;
import io.javaoperatorsdk.operator.processing.event.source.EventSource;
import io.javaoperatorsdk.operator.processing.event.source.informer.InformerEventSource;

import java.nio.charset.StandardCharsets;
import java.util.*;
import java.util.function.Function;
import java.util.stream.Collectors;
import java.util.stream.IntStream;

@ControllerConfiguration
@Workflow(
        dependents = {
                @Dependent(type = StatefulSetDependentResource.class),
                @Dependent(type = HeadlessServiceDependentResource.class),
                @Dependent(type = ClusterIpServiceDependentResource.class),
                @Dependent(type = ConfigMapDependentResource.class)
        }
)
public class HaPostgresReconcilier implements Reconciler<HaPostgres> {
    private Integer reconciliation = 0;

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
        this.reconciliation++;
        System.out.printf("[Réconciliation #%d] : begin%n", this.reconciliation);

        var configMap = context.getSecondaryResource(ConfigMap.class).orElse(null);
        if (configMap == null) return UpdateControl.noUpdate();

        Set<Pod> pods = context.getSecondaryResources(Pod.class);
        System.out.printf("[Réconciliation #%d] : pods : %d", this.reconciliation, pods.size());

        var postgresServersStatuses = this.getPodsPostgresServerStatuses(context.getClient(), pods, resource.getMetadata().getName());
        var postgresDesiredRoles = this.computeDesiredConfigMapData(postgresServersStatuses, resource.getSpec().getReplicas(),resource.getMetadata().getName());

        /*
         TODO :
            - Fix replication slot (need one per replica)
            - Fix role=primary label adding
         */
        for (var pod: pods) {
            var name = pod.getMetadata().getName();
            var postgresServerStatus = postgresServersStatuses.get(name);
            var postgresDesiredRole = postgresDesiredRoles.get(name);

            if (postgresServerStatus == HaPostgres.HaPostgresServerStatus.STANDBY && postgresDesiredRole == HaPostgres.HaPostgresServerRole.PRIMARY) {
                this.promoteStandBy(context.getClient(), pod);
            }
            if (postgresDesiredRole == HaPostgres.HaPostgresServerRole.STANDBY) {
                System.out.printf("[Réconciliation #%d] : pod %s : updating conninfo", this.reconciliation, pod.getMetadata().getName());
                this.updateStandByPrimaryConninfo(context.getClient(), pod);
            }
            if (postgresDesiredRole == HaPostgres.HaPostgresServerRole.PRIMARY) pod.getMetadata().getLabels().put("role", "primary");
            else pod.getMetadata().getLabels().remove("role");
            context.getClient().resource(pod).update();
        }
        System.out.printf("[Réconciliation #%d] : end", this.reconciliation);

        return UpdateControl.noUpdate();
    }

    private void promoteStandBy(KubernetesClient client, Pod pod) {
        client.pods().withName(pod.getMetadata().getName()).exec("/opt/install/scripts/promote-standby.sh");
    }

    private void updateStandByPrimaryConninfo(KubernetesClient client, Pod pod) {
        client.pods().withName(pod.getMetadata().getName()).exec("/opt/install/scripts/update-standby-primary-conninfo.sh");
    }

    private Map<String, HaPostgres.HaPostgresServerStatus> getPodsPostgresServerStatuses(KubernetesClient client, Set<Pod> pods, String name) {
        Map<String, Pod> podsMap = pods.stream().collect(Collectors.toMap(pod -> pod.getMetadata().getName(), Function.identity()));
        return IntStream.range(0, pods.size())
                .boxed()
                .map(i -> "%s-%d".formatted(name, i))
                .collect(Collectors.toMap(Function.identity(), podName -> podsMap.containsKey(name)
                        ? this.getPodPostgresServerStatus(client, podsMap.get(podName))
                        : HaPostgres.HaPostgresServerStatus.PENDING)
                );
    }

    private HaPostgres.HaPostgresServerStatus getPodPostgresServerStatus(KubernetesClient client, Pod pod) {
        if (pod.getStatus() == null || !"Running".equals(pod.getStatus().getPhase())) return HaPostgres.HaPostgresServerStatus.PENDING;
        try (ExecWatch execWatch = client.pods().withName(pod.getMetadata().getName()).exec("/opt/install/scripts/get-status.sh")) {
            return HaPostgres.HaPostgresServerStatus.valueOf(new String(execWatch.getOutput().readAllBytes(), StandardCharsets.UTF_8));
        } catch (Exception e) {
            return HaPostgres.HaPostgresServerStatus.DOWN;
        }
    }

    private Map<String, HaPostgres.HaPostgresServerRole> computeDesiredConfigMapData(Map<String, HaPostgres.HaPostgresServerStatus> statuses, Integer replicas, String name) {
        if (statuses.isEmpty()) return Collections.emptyMap();
        var keys = new ArrayList<>(statuses.keySet());


        var primaryKey = statuses.entrySet().stream()
                .filter(e -> HaPostgres.HaPostgresServerStatus.PRIMARY == e.getValue())
                .map(Map.Entry::getKey)
                .findFirst()
                .orElse(statuses.entrySet().stream()
                        .filter(e -> HaPostgres.HaPostgresServerStatus.PRIMARY == e.getValue())
                        .map(Map.Entry::getKey)
                        .findFirst()
                        .orElse(keys.getFirst())
                );

        return IntStream.range(0, replicas)
                .boxed()
                .map(i -> "%s-%d".formatted(name, i))
                .collect(Collectors.toMap(Function.identity(), key -> primaryKey.equals(key) ? HaPostgres.HaPostgresServerRole.PRIMARY : HaPostgres.HaPostgresServerRole.STANDBY));
    }
}
