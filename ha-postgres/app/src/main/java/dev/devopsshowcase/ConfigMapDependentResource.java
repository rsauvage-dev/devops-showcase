package dev.devopsshowcase;

import io.fabric8.kubernetes.api.model.ConfigMap;
import io.fabric8.kubernetes.api.model.ConfigMapBuilder;
import io.fabric8.kubernetes.api.model.Pod;
import io.fabric8.kubernetes.api.model.apps.StatefulSet;
import io.fabric8.kubernetes.api.model.apps.StatefulSetBuilder;
import io.javaoperatorsdk.operator.api.reconciler.Context;
import io.javaoperatorsdk.operator.processing.dependent.kubernetes.CRUDKubernetesDependentResource;
import io.javaoperatorsdk.operator.processing.dependent.kubernetes.KubernetesDependent;

import java.util.HashMap;
import java.util.Map;
import java.util.Set;
import java.util.stream.Collectors;
import java.util.stream.IntStream;

@KubernetesDependent
public class ConfigMapDependentResource extends CRUDKubernetesDependentResource<ConfigMap, HaPostgres> {

    @Override
    protected ConfigMap desired(HaPostgres primary, Context<HaPostgres> context) {
        String name = primary.getMetadata().getName();
        String namespace = primary.getMetadata().getNamespace();
        Integer replicas = primary.getSpec().getReplicas();

        Set<Pod> pods = context.getSecondaryResources(Pod.class);
        Map<String, String> podsStatusesMap =  HaPostgresReconcilier.getPodsPostgresServerStatuses(context.getClient(), pods, name, replicas).entrySet().stream()
                .collect(Collectors.toMap(Map.Entry::getKey, e -> e.getValue().toString()));

        Map<String, String> data = IntStream.range(0, replicas)
                .boxed()
                .collect(Collectors.toMap(i -> "%s-%d".formatted(name, i), _ -> ""));

        return new ConfigMapBuilder()
                .withNewMetadata()
                    .withName(name)
                    .withNamespace(namespace)
                .endMetadata()
                .withData(podsStatusesMap)
                .build();
    }
}
