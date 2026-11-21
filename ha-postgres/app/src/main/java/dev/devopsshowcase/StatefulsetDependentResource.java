package dev.devopsshowcase;

import io.fabric8.kubernetes.api.model.apps.StatefulSet;
import io.fabric8.kubernetes.api.model.apps.StatefulSetBuilder;
import io.javaoperatorsdk.operator.api.reconciler.Context;
import io.javaoperatorsdk.operator.processing.dependent.kubernetes.CRUDKubernetesDependentResource;
import io.javaoperatorsdk.operator.processing.dependent.kubernetes.KubernetesDependent;

@KubernetesDependent
public class StatefulsetDependentResource extends CRUDKubernetesDependentResource<StatefulSet, HaPostgres> {

    @Override
    protected StatefulSet desired(HaPostgres primary, Context<HaPostgres> context) {
        String namespace = primary.getMetadata().getNamespace();
        Integer replicas = primary.getSpec().getReplicas();

        return new StatefulSetBuilder()
            .withNewMetadata()
                .withName(name)
                .withNamespace(namespace)
            .endMetadata()
            .withNewSpec()
                .withReplicas(replicas)
                .withServiceName(name)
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
                            .withImage("ha-postgres:latest")
                            .addNewEnv()
                                .withName("ORDINAL")
                                .withNewValueFrom()
                                    .withNewFieldRef()
                                        .withFieldPath("metadata.labels['apps.kubernetes.io/pod-index']")
                                    .endFieldRef()
                                .endValueFrom()
                            .endEnv()
                        .endContainer()
                    .endSpec()
                .endTemplate()
            .endSpec()
        .build();
    }
}
