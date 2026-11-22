package dev.devopsshowcase;

import io.fabric8.kubernetes.api.model.Service;
import io.fabric8.kubernetes.api.model.ServiceBuilder;
import io.javaoperatorsdk.operator.api.reconciler.Context;
import io.javaoperatorsdk.operator.processing.dependent.kubernetes.CRUDKubernetesDependentResource;
import io.javaoperatorsdk.operator.processing.dependent.kubernetes.KubernetesDependent;

import java.util.Map;

@KubernetesDependent
public class ServiceDependentResource extends CRUDKubernetesDependentResource<Service, HaPostgres> {

    @Override
    protected Service desired(HaPostgres primary, Context<HaPostgres> context) {
        String name = primary.getMetadata().getName();
        String namespace = primary.getMetadata().getNamespace();

        return new ServiceBuilder()
            .withNewMetadata()
                .withName(name)
                .withNamespace(namespace)
            .endMetadata()
            .withNewSpec()
                .withType("ClusterIp")
                .withSelector(Map.of(
                    "app", name,
                    "role", "primary"
                ))
            .endSpec()
            .build();
    }
}
