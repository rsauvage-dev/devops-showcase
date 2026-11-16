package dev.devopsshowcase;

import io.fabric8.kubernetes.api.model.apps.StatefulSet;
import io.fabric8.kubernetes.api.model.apps.StatefulSetBuilder;
import io.javaoperatorsdk.operator.api.reconciler.Context;
import io.javaoperatorsdk.operator.api.reconciler.Reconciler;
import io.javaoperatorsdk.operator.api.reconciler.UpdateControl;

public class HaPostgresReconcilier implements Reconciler<HaPostgres> {

    public HaPostgresReconcilier() {
    }


    @Override
    public UpdateControl<HaPostgres> reconcile(HaPostgres resource, Context<HaPostgres> context) throws Exception {
        var name = resource.getMetadata().getName();
        var namespace = resource.getMetadata().getNamespace();
        var imageVersion = resource.getSpec().getImageVersion();
        var replicas = resource.getSpec().getReplicas();

        StatefulSet statefulSet = new StatefulSetBuilder()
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
                            .withName("postgres")
                            .withImage("postgres:%s".formatted(imageVersion))
                        .endContainer()
                    .endSpec()
                .endTemplate()
            .endSpec()
        .build();

        context.resourceOperations().serverSideApply(statefulSet);
        
        return UpdateControl.noUpdate();
    }
}
