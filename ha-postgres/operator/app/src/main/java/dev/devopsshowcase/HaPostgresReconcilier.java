package dev.devopsshowcase;

import io.fabric8.kubernetes.api.model.Condition;
import io.fabric8.kubernetes.api.model.ConditionBuilder;
import io.fabric8.kubernetes.api.model.Pod;
import io.fabric8.kubernetes.client.KubernetesClient;
import io.fabric8.kubernetes.client.dsl.ExecWatch;
import io.javaoperatorsdk.operator.api.config.informer.InformerEventSourceConfiguration;
import io.javaoperatorsdk.operator.api.reconciler.*;
import io.javaoperatorsdk.operator.processing.event.source.EventSource;
import io.javaoperatorsdk.operator.processing.event.source.informer.InformerEventSource;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;

import java.io.ByteArrayOutputStream;
import java.io.OutputStream;
import java.nio.charset.StandardCharsets;
import java.time.Duration;
import java.util.Collections;
import java.util.List;
import java.util.Map;
import java.util.concurrent.TimeUnit;
import java.util.function.Function;
import java.util.stream.Collectors;

@ControllerConfiguration
public class HaPostgresReconcilier implements Reconciler<HaPostgres>, Cleaner<HaPostgres> {
    private static final Logger logger = LoggerFactory.getLogger(HaPostgresReconcilier.class);

    private final StatefulSetDependentResource statefulSetDependentResource;
    private final PrimaryServiceDependentResource primaryServiceDependentResource;
    private final ReadOnlyServiceDependentResource readOnlyServiceDependentResource;
    private final ConfigMapDependentResource configMapDependentResource;

    public HaPostgresReconcilier() {
        this.statefulSetDependentResource = new StatefulSetDependentResource();
        this.primaryServiceDependentResource = new PrimaryServiceDependentResource();
        this.configMapDependentResource = new ConfigMapDependentResource();
        this.readOnlyServiceDependentResource = new ReadOnlyServiceDependentResource();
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
                this.readOnlyServiceDependentResource.initEventSource(context),
                new InformerEventSource<>(podInformerEventSourceConfiguration)
        );
    }

    @Override
    public UpdateControl<HaPostgres> reconcile(HaPostgres resource, Context<HaPostgres> context) throws Exception {
        try {
            logger.info("--- Reconciling ---");
            var name = resource.getMetadata().getName();
            var namespace = resource.getMetadata().getNamespace();
            var replicas = resource.getSpec().getReplicas();

            List<Pod> pods = context.getClient().pods()
                    .inNamespace(namespace)
                    .withLabel("app", name)
                    .list()
                    .getItems();

            logger.info("Got " + pods.size() + "pods.");

            var postgresServersStatuses = this.getPodsPostgresServerStatuses(context.getClient(), pods, resource.getMetadata().getName());
            var postgresDesiredRoles = this.computeDesiredConfigMapData(postgresServersStatuses);

            this.statefulSetDependentResource.reconcile(resource, context);
            this.primaryServiceDependentResource.reconcile(resource, context);
            this.readOnlyServiceDependentResource.reconcile(resource, context);
            this.configMapDependentResource.reconcile(resource, context, postgresDesiredRoles);

            int readyPodsCount = 0;
            for (var pod: pods) {
                var podName = pod.getMetadata().getName();
                var postgresServerStatus = postgresServersStatuses.get(podName);
                var postgresDesiredRole = postgresDesiredRoles.get(podName);

                if (postgresServerStatus.toString().equals(postgresDesiredRole.toString())) readyPodsCount++;

                if (postgresServerStatus == HaPostgres.HaPostgresServerStatus.PRIMARY && postgresDesiredRole == HaPostgres.HaPostgresServerRole.STANDBY) {
                    logger.info("Pod " + podName + ": fencing.");
                    context.getClient().pods()
                            .inNamespace(pod.getMetadata().getNamespace())
                            .withName(pod.getMetadata().getName())
                            .delete();
                } else {
                    if (postgresServerStatus == HaPostgres.HaPostgresServerStatus.STANDBY && postgresDesiredRole == HaPostgres.HaPostgresServerRole.PRIMARY) {
                        logger.info("Pod " + podName + ": promoting.");
                        this.promoteStandBy(context.getClient(), pod);
                    }

                    if (postgresDesiredRole == HaPostgres.HaPostgresServerRole.PRIMARY) pod.getMetadata().getLabels().put("role", "primary");
                    else pod.getMetadata().getLabels().remove("role");

                    context.getClient().pods().inNamespace(namespace).withName(podName).patch(pod);
                }
                logger.info("Pod "+ podName +" -- Status : " + postgresServerStatus +", DesiredRole : " + postgresDesiredRole);
            }

            if (resource.getStatus() == null) {
                resource.setStatus(new HaPostgres.HaPostgresStatus());
            }
            HaPostgres.HaPostgresStatus status = resource.getStatus();
            Condition ready = this.computeReadyCondition(replicas, readyPodsCount);
            status.setConditions(List.of(ready));
            status.setReplicas(replicas);
            status.setSelector("app=%s".formatted(name));
            logger.info("--- Done reconciling ---");
            return UpdateControl
                    .patchStatus(resource)
                    .rescheduleAfter(Duration.ofSeconds(15));
        } catch (Exception e) {
            logger.error(e.getMessage(), e);
            throw e;
        }
    }

    private Condition computeReadyCondition(int replicas, int readyPodsCount) {
        ConditionBuilder ready = new ConditionBuilder()
                .withType("Ready");
        if (readyPodsCount < replicas) {
            ready = ready
                .withStatus("False")
                .withReason("InsufficientReplicas");
        } else {
            ready = ready
                .withStatus("True")
                .withReason("AllReplicasReady");
        }
        return ready
                .withMessage("%d out of %d pods ready".formatted(readyPodsCount, replicas))
                .build();
    }

    @Override
    public DeleteControl cleanup(HaPostgres resource, Context<HaPostgres> context) throws Exception {
        this.statefulSetDependentResource.delete(resource, context);
        this.configMapDependentResource.delete(resource, context);
        this.primaryServiceDependentResource.delete(resource, context);
        this.readOnlyServiceDependentResource.delete(resource, context);
        return DeleteControl.defaultDelete();
    }

    private void promoteStandBy(KubernetesClient client, Pod pod) {
        try (ExecWatch execWatch = client.pods()
                .inNamespace(pod.getMetadata().getNamespace())
                .withName(pod.getMetadata().getName())
                .writingOutput(OutputStream.nullOutputStream())
                .exec("/opt/install/scripts/promote-standby.sh")
        ) {
            execWatch.exitCode()
                    .orTimeout(5, TimeUnit.SECONDS)
                    .join();
        } catch (Exception e) {
            logger.error(e.getMessage(), e);
        }
    }

    private Map<String, HaPostgres.HaPostgresServerStatus> getPodsPostgresServerStatuses(KubernetesClient client, List<Pod> pods, String name) {
        return pods.stream().collect(Collectors.toMap(pod -> pod.getMetadata().getName(), pod -> this.getPodPostgresServerStatus(client, pod)));
    }

    private HaPostgres.HaPostgresServerStatus getPodPostgresServerStatus(KubernetesClient client, Pod pod) {
        ByteArrayOutputStream outputStream = new ByteArrayOutputStream();
        try (ExecWatch execWatch = client.pods()
                .inNamespace(pod.getMetadata().getNamespace())
                .withName(pod.getMetadata().getName())
                .writingOutput(outputStream)
                .exec("/opt/install/scripts/get-status.sh")
        ) {
            execWatch.exitCode()
                    .orTimeout(5, TimeUnit.SECONDS)
                    .join();
            var status = outputStream.toString(StandardCharsets.UTF_8).trim();
            logger.info("Pod " + pod.getMetadata().getName() + ": Got status : " + status);
            return HaPostgres.HaPostgresServerStatus.valueOf(status);
        } catch (Exception e) {
            logger.error(e.getMessage(), e);
            logger.info("Pod " + pod.getMetadata().getName() + ": Could not get status, DOWN it is.");
            return HaPostgres.HaPostgresServerStatus.DOWN;
        }
    }

    private Map<String, HaPostgres.HaPostgresServerRole> computeDesiredConfigMapData(Map<String, HaPostgres.HaPostgresServerStatus> statuses) {
        if (statuses.isEmpty()) return Collections.emptyMap();
        var keys = statuses.keySet().stream().sorted(String.CASE_INSENSITIVE_ORDER).toList();

        var primaryKey = keys.stream()
                .filter(k -> HaPostgres.HaPostgresServerStatus.PRIMARY == statuses.get(k))
                .findFirst()
                .orElse(keys.stream()
                        .filter(k -> HaPostgres.HaPostgresServerStatus.STANDBY == statuses.get(k))
                        .findFirst()
                        .orElse(keys.getFirst())
                );

        return keys.stream()
                .collect(Collectors.toMap(
                        Function.identity(),
                        key -> primaryKey.equals(key) ? HaPostgres.HaPostgresServerRole.PRIMARY : HaPostgres.HaPostgresServerRole.STANDBY
                ));
    }
}
