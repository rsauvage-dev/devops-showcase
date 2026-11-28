package dev.devopsshowcase;

import io.fabric8.kubernetes.api.model.Pod;
import io.fabric8.kubernetes.client.KubernetesClient;
import io.fabric8.kubernetes.client.dsl.ExecWatch;
import io.javaoperatorsdk.operator.api.config.informer.InformerEventSourceConfiguration;
import io.javaoperatorsdk.operator.api.reconciler.*;
import io.javaoperatorsdk.operator.processing.event.source.EventSource;
import io.javaoperatorsdk.operator.processing.event.source.informer.InformerEventSource;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;

import java.nio.charset.StandardCharsets;
import java.time.Duration;
import java.util.ArrayList;
import java.util.Collections;
import java.util.List;
import java.util.Map;
import java.util.function.Function;
import java.util.stream.Collectors;
import java.util.stream.IntStream;

@ControllerConfiguration
public class HaPostgresReconcilier implements Reconciler<HaPostgres>, Cleaner<HaPostgres> {
    private static final Logger logger = LoggerFactory.getLogger(HaPostgresReconcilier.class);

    private final StatefulSetDependentResource statefulSetDependentResource;
    private final PrimaryServiceDependentResource primaryServiceDependentResource;
    private final ConfigMapDependentResource configMapDependentResource;

    public HaPostgresReconcilier() {
        this.statefulSetDependentResource = new StatefulSetDependentResource();
        this.primaryServiceDependentResource = new PrimaryServiceDependentResource();
        this.configMapDependentResource = new ConfigMapDependentResource();
    }

    @Override
    public List<EventSource<?, HaPostgres>> prepareEventSources(EventSourceContext<HaPostgres> context) {
        this.configMapDependentResource.initEventSource(context);

        var podInformerEventSourceConfiguration = InformerEventSourceConfiguration
                .from(Pod.class, HaPostgres.class)
                .withSecondaryToPrimaryMapper(new PodToHaPostgresMapper(context.getClient()))
                .withOnUpdateFilter((_, _) -> false)
                .build();
        return List.of(
                this.configMapDependentResource.initEventSource(context),
                this.statefulSetDependentResource.initEventSource(context),
                this.primaryServiceDependentResource.initEventSource(context),
                new InformerEventSource<>(podInformerEventSourceConfiguration)
        );
    }

    @Override
    public UpdateControl<HaPostgres> reconcile(HaPostgres resource, Context<HaPostgres> context) throws Exception {
        var name = resource.getMetadata().getName();
        var namespace = resource.getMetadata().getNamespace();

        List<Pod> pods = context.getClient().pods()
                .inNamespace(namespace)
                .withLabel("app", name)
                .list()
                .getItems();

        logger.info("Pods : " + pods.size());

        var postgresServersStatuses = this.getPodsPostgresServerStatuses(context.getClient(), pods, resource.getMetadata().getName());
        var postgresDesiredRoles = this.computeDesiredConfigMapData(postgresServersStatuses, resource.getSpec().getReplicas(),resource.getMetadata().getName());

        this.statefulSetDependentResource.reconcile(resource, context);
        this.primaryServiceDependentResource.reconcile(resource, context);
        this.configMapDependentResource.reconcile(resource, context, postgresDesiredRoles);

        for (var pod: pods) {
            var podName = pod.getMetadata().getName();
            var postgresServerStatus = postgresServersStatuses.get(podName);
            var postgresDesiredRole = postgresDesiredRoles.get(podName);
            logger.info("Pod "+ podName +" : DesiredRole : " + postgresDesiredRole);

            if (postgresServerStatus == HaPostgres.HaPostgresServerStatus.STANDBY && postgresDesiredRole == HaPostgres.HaPostgresServerRole.PRIMARY) {
                this.promoteStandBy(context.getClient(), pod);
            }

            if (postgresDesiredRole == HaPostgres.HaPostgresServerRole.PRIMARY) pod.getMetadata().getLabels().put("role", "primary");
            else pod.getMetadata().getLabels().remove("role");

            context.getClient().pods().inNamespace(namespace).withName(podName).patch(pod);
        }
        return UpdateControl
                .<HaPostgres>noUpdate()
                .rescheduleAfter(Duration.ofSeconds(10));
    }

    @Override
    public DeleteControl cleanup(HaPostgres resource, Context<HaPostgres> context) throws Exception {
        this.statefulSetDependentResource.delete(resource, context);
        this.configMapDependentResource.delete(resource, context);
        this.primaryServiceDependentResource.delete(resource, context);
        return DeleteControl.defaultDelete();
    }

    private void promoteStandBy(KubernetesClient client, Pod pod) {
        client.pods().withName(pod.getMetadata().getName()).exec("/opt/install/scripts/promote-standby.sh");
    }

    private Map<String, HaPostgres.HaPostgresServerStatus> getPodsPostgresServerStatuses(KubernetesClient client, List<Pod> pods, String name) {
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
                        .filter(e -> HaPostgres.HaPostgresServerStatus.STANDBY == e.getValue())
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
