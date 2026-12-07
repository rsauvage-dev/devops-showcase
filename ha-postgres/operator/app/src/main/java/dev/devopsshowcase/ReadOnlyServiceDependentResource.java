package dev.devopsshowcase;

import io.fabric8.kubernetes.api.model.IntOrString;
import io.fabric8.kubernetes.api.model.Service;
import io.fabric8.kubernetes.api.model.ServiceBuilder;
import io.javaoperatorsdk.operator.api.reconciler.Context;
import io.javaoperatorsdk.operator.processing.dependent.kubernetes.CRUDKubernetesDependentResource;
import io.javaoperatorsdk.operator.processing.dependent.kubernetes.KubernetesDependent;

import java.util.Map;

@KubernetesDependent
public class ReadOnlyServiceDependentResource extends CRUDKubernetesDependentResource<Service, HaPostgres> {

    @Override
    protected Service desired(HaPostgres primary, Context<HaPostgres> context) {
        String name = primary.getMetadata().getName();
        String namespace = primary.getMetadata().getNamespace();

        return new ServiceBuilder()
            .withNewMetadata()
                .withName(name + "-readonly")
                .withNamespace(namespace)
            .endMetadata()
            .withNewSpec()
                .withType("ClusterIP")
                .withSelector(Map.of(
                    "app", name
                ))
                .addNewPort()
                    .withPort(5432)
                    .withTargetPort(new IntOrString(5432))
                .endPort()
            .endSpec()
            .build();
    }
}
