package dev.devopsshowcase;

import io.fabric8.kubernetes.api.model.ConfigMap;
import io.fabric8.kubernetes.api.model.ConfigMapBuilder;
import io.fabric8.kubernetes.api.model.Pod;
import io.fabric8.kubernetes.client.KubernetesClient;
import io.fabric8.kubernetes.client.dsl.ExecWatch;
import io.javaoperatorsdk.operator.api.reconciler.Context;
import io.javaoperatorsdk.operator.processing.dependent.kubernetes.CRUDKubernetesDependentResource;
import io.javaoperatorsdk.operator.processing.dependent.kubernetes.KubernetesDependent;

import java.nio.charset.StandardCharsets;
import java.util.ArrayList;
import java.util.Collections;
import java.util.Map;
import java.util.Set;
import java.util.function.Function;
import java.util.stream.Collectors;
import java.util.stream.IntStream;

@KubernetesDependent
public class ConfigMapDependentResource extends CRUDKubernetesDependentResource<ConfigMap, HaPostgres> {

    private Map<String, HaPostgres.HaPostgresServerStatus> postgresServerStatuses;
    private Map<String, HaPostgres.HaPostgresServerRole> postgresServerDesiredRoles;

    @Override
    protected ConfigMap desired(HaPostgres haPostgres, Context<HaPostgres> context) {
        String namespace = haPostgres.getMetadata().getNamespace();

        Set<Pod> pods = context.getSecondaryResources(Pod.class);

        this.postgresServerStatuses = this.getPodsPostgresServerStatuses(context.getClient(), pods, name);
        this.postgresServerDesiredRoles = this.computeDesiredConfigMapData(this.postgresServerStatuses);

        var data = this.postgresServerDesiredRoles.entrySet().stream().collect(Collectors.toMap(
                Map.Entry::getKey,
                e -> e.getValue().name()
        ));

        data.keySet().stream()
                .filter(key -> this.postgresServerDesiredRoles.get(key) == HaPostgres.HaPostgresServerRole.PRIMARY)
                .findFirst()
                .ifPresent(key -> data.put("primary", key));

        return new ConfigMapBuilder()
                .withNewMetadata()
                    .withName("roles-config-map")
                    .withNamespace(namespace)
                .endMetadata()
                .withData(data)
                .build();
    }

    public Map<String, HaPostgres.HaPostgresServerStatus> getPostgresServerStatuses() {
        return postgresServerStatuses;
    }

    public Map<String, HaPostgres.HaPostgresServerRole> getPostgresServerDesiredRoles() {
        return postgresServerDesiredRoles;
    }

    private Map<String, HaPostgres.HaPostgresServerRole> computeDesiredConfigMapData(Map<String, HaPostgres.HaPostgresServerStatus> statuses) {
        if (statuses.isEmpty()) return Collections.emptyMap();
        var keys = new ArrayList<>(statuses.keySet());
        var values = new ArrayList<>(statuses.values());
        var primaryIndex = IntStream.range(0, statuses.size())
                .filter(i -> HaPostgres.HaPostgresServerStatus.PRIMARY == values.get(i))
                .findFirst()
                .orElse(IntStream.range(0, statuses.size())
                    .filter(i -> HaPostgres.HaPostgresServerStatus.STANDBY == values.get(i))
                    .findFirst()
                    .orElse(0)
                );

        return IntStream.range(0, statuses.size())
                .boxed()
                .collect(Collectors.toMap(keys::get, i -> i == primaryIndex ? HaPostgres.HaPostgresServerRole.PRIMARY : HaPostgres.HaPostgresServerRole.STANDBY));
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
}
