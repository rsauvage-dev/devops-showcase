package dev.devopsshowcase;

import io.fabric8.kubernetes.api.model.*;
import io.fabric8.kubernetes.api.model.apps.StatefulSet;
import io.fabric8.kubernetes.api.model.apps.StatefulSetBuilder;
import io.javaoperatorsdk.operator.api.reconciler.Context;
import io.javaoperatorsdk.operator.processing.dependent.kubernetes.CRUDKubernetesDependentResource;
import io.javaoperatorsdk.operator.processing.dependent.kubernetes.KubernetesDependent;

import java.util.Collections;
import java.util.List;
import java.util.Map;

@KubernetesDependent
public class StatefulSetDependentResource extends CRUDKubernetesDependentResource<StatefulSet, HaPostgres> {

    @Override
    protected StatefulSet desired(HaPostgres primary, Context<HaPostgres> context) {
        String name = primary.getMetadata().getName();
        String namespace = primary.getMetadata().getNamespace();
        Integer replicas = primary.getSpec().getReplicas() != null ? primary.getSpec().getReplicas() : 3;

        List<Volume> volumes = primary.getSpec().getVolumes() != null ? primary.getSpec().getVolumes() : Collections.emptyList();
        Volume dataVolume = new Volume();
        dataVolume.setName("roles-config-volume");
        ConfigMapVolumeSource dataConfigMap = new ConfigMapVolumeSource();
        dataConfigMap.setName("roles-config-map");
        dataVolume.setConfigMap(dataConfigMap);
        volumes.add(dataVolume);

        List<VolumeMount> volumeMounts = primary.getSpec().getVolumeMounts() != null ? primary.getSpec().getVolumeMounts() : Collections.emptyList();
        VolumeMount rolesConfigVolumeMount = new VolumeMount();
        rolesConfigVolumeMount.setName("roles-config-volume");
        rolesConfigVolumeMount.setMountPath("/etc/ha-postgres");
        volumeMounts.add(rolesConfigVolumeMount);
        VolumeMount dataVolumeMount = new VolumeMount();
        dataVolumeMount.setName("data");
        dataVolumeMount.setMountPath("/postgres/data");
        volumeMounts.add(dataVolumeMount);

        HaPostgres.HaPostgresSpec.HaPostgresSpecVolumeClaimTemplate volumeClaimTemplate = primary.getSpec().getVolumeClaimTemplate();
        VolumeResourceRequirements volumeClaimTemplateResources = volumeClaimTemplate.getResources() != null
                ? volumeClaimTemplate.getResources()
                : new VolumeResourceRequirements(Collections.emptyMap(), Map.of("storage", new Quantity("4Gi")));

        String metricsExporterPassword = primary.getSpec().getMetricsExporterPassword();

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
                        .addNewTopologySpreadConstraint()
                            .withMaxSkew(1)
                            .withTopologyKey("kubernetes.io/hostname")
                            .withWhenUnsatisfiable("ScheduleAnyway")
                            .withNewLabelSelector()
                                .addToMatchLabels("app", "app")
                            .endLabelSelector()
                            .withNodeAffinityPolicy("Honor")
                        .endTopologySpreadConstraint()
                        .addNewContainer()
                            .withName("ha-postgres")
                            .withImage("registry.devopsshowcase.dev/ha-postgres:latest")
                            .withVolumeMounts(volumeMounts)
                            .addNewEnv()
                                .withName("SERVICE")
                                .withValue(name)
                            .endEnv()
                        .endContainer()
                        .addNewContainer()
                            .withName("metrics-exporter")
                            .withImage("quay.io/prometheuscommunity/postgres-exporter:latest")
                            .addNewPort()
                                .withName("metrics")
                                .withContainerPort(9187)
                                .withProtocol("TCP")
                            .endPort()
                            .addNewEnv()
                                .withName("DATA_SOURCE_URI")
                                .withValue("127.0.0.1:5432/postgres?sslmode=disable")
                            .endEnv()
                            .addNewEnv()
                                .withName("DATA_SOURCE_USER")
                                .withValue("metrics-exporter")
                            .endEnv()
                            .addNewEnv()
                                .withName("DATA_SOURCE_PASS")
                                .withValue(metricsExporterPassword)
                            .endEnv()
                        .endContainer()
                        .withVolumes(volumes)
                    .endSpec()
                .endTemplate()
                .addNewVolumeClaimTemplate()
                    .withNewMetadata()
                        .withName("data")
                    .endMetadata()
                    .withNewSpec()
                        .withAccessModes("ReadWriteOncePod")
                        .withStorageClassName(volumeClaimTemplate.getStorageClassName())
                        .withResources(volumeClaimTemplateResources)
                    .endSpec()
                .endVolumeClaimTemplate()
            .endSpec()
        .build();
    }
}
