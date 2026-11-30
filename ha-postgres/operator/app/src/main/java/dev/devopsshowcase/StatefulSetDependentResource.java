package dev.devopsshowcase;

import io.fabric8.kubernetes.api.model.Quantity;
import io.fabric8.kubernetes.api.model.VolumeResourceRequirements;
import io.fabric8.kubernetes.api.model.apps.StatefulSet;
import io.fabric8.kubernetes.api.model.apps.StatefulSetBuilder;
import io.javaoperatorsdk.operator.api.reconciler.Context;
import io.javaoperatorsdk.operator.processing.dependent.kubernetes.CRUDKubernetesDependentResource;
import io.javaoperatorsdk.operator.processing.dependent.kubernetes.KubernetesDependent;

import java.util.Collections;
import java.util.Map;

@KubernetesDependent
public class StatefulSetDependentResource extends CRUDKubernetesDependentResource<StatefulSet, HaPostgres> {

    @Override
    protected StatefulSet desired(HaPostgres primary, Context<HaPostgres> context) {
        String name = primary.getMetadata().getName();
        String namespace = primary.getMetadata().getNamespace();
        Integer replicas = primary.getSpec().getReplicas();
        VolumeResourceRequirements volumeClaimTemplateResources = primary.getSpec().getVolumeClaimTemplateResources() != null
                ? primary.getSpec().getVolumeClaimTemplateResources()
                : new VolumeResourceRequirements(Collections.emptyMap(), Map.of("storage", new Quantity("4Gi")));

        return new StatefulSetBuilder()
            .withNewMetadata()
                .withName(name)
                .withNamespace(namespace)
            .endMetadata()
            .withNewSpec()
                .withReplicas(replicas)
                .withServiceName(name + "-headless")
                .withNewSelector()
                    .addToMatchLabels("app", name)
                .endSelector()
                .withNewTemplate()
                    .withNewMetadata()
                        .addToLabels("app", name)
                    .endMetadata()
                    .withNewSpec()
                        .addNewContainer()
                            .withName("ha-postgres")
                            .withImage("registry.devopsshowcase.dev/ha-postgres:latest")
                            .addNewVolumeMount()
                                .withName("roles-config-volume")
                                .withMountPath("/etc/ha-postgres")
                            .endVolumeMount()
                            .addNewVolumeMount()
                                .withName("data")
                                .withMountPath("/postgres/data")
                            .endVolumeMount()
                            .addNewEnv()
                                .withName("SERVICE")
                                .withValue(name)
                            .endEnv()
                        .endContainer()
                        .addNewVolume()
                            .withName("roles-config-volume")
                                .withNewConfigMap()
                                    .withName("roles-config-map")
                                .endConfigMap()
                        .endVolume()
                    .endSpec()
                .endTemplate()
                .addNewVolumeClaimTemplate()
                    .withNewMetadata()
                        .withName("data")
                    .endMetadata()
                    .withNewSpec()
                        .withAccessModes("ReadWriteOncePod")
                        /*
                         TODO : Adapter le yaml de rancher io pour qu'il crée des volumes adaptés (permissions, racine) à HaPostgres
                           - https://raw.githubusercontent.com/rancher/local-path-provisioner/master/deploy/local-path-storage.yaml
                         */
                        .withStorageClassName("ha-postgres-local-path")
                        .withResources(volumeClaimTemplateResources)
                    .endSpec()
                .endVolumeClaimTemplate()
            .endSpec()
        .build();
    }
}
