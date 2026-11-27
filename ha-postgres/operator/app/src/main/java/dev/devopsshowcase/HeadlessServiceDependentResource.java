package dev.devopsshowcase;

import io.fabric8.kubernetes.api.model.IntOrString;
import io.fabric8.kubernetes.api.model.Service;
import io.fabric8.kubernetes.api.model.ServiceBuilder;
import io.javaoperatorsdk.operator.api.reconciler.Context;
import io.javaoperatorsdk.operator.processing.dependent.kubernetes.CRUDKubernetesDependentResource;
import io.javaoperatorsdk.operator.processing.dependent.kubernetes.KubernetesDependent;
import io.javaoperatorsdk.operator.processing.event.ResourceID;

import java.util.Map;

@KubernetesDependent
public class HeadlessServiceDependentResource extends CRUDKubernetesDependentResource<Service, HaPostgres> {

    @Override
    protected Service desired(HaPostgres primary, Context<HaPostgres> context) {
        String name = primary.getMetadata().getName();
        String namespace = primary.getMetadata().getNamespace();

        return new ServiceBuilder()
            .withNewMetadata()
                .withName(name + "-headless")
                .withNamespace(namespace)
            .endMetadata()
            .withNewSpec()
                .withType("ClusterIP")
                .withClusterIP("None")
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

    @Override
    protected ResourceID targetSecondaryResourceID(HaPostgres primary, Context<HaPostgres> context) {
        String name = primary.getMetadata().getName();
        String namespace = primary.getMetadata().getNamespace();

        return new ResourceID(name+"-headless", namespace);
    }
}
