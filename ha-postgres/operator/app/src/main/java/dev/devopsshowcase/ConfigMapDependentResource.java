package dev.devopsshowcase;

import io.fabric8.kubernetes.api.model.ConfigMap;
import io.fabric8.kubernetes.api.model.ConfigMapBuilder;
import io.javaoperatorsdk.operator.api.reconciler.Context;
import io.javaoperatorsdk.operator.api.reconciler.dependent.ReconcileResult;
import io.javaoperatorsdk.operator.processing.dependent.kubernetes.CRUDKubernetesDependentResource;
import io.javaoperatorsdk.operator.processing.dependent.kubernetes.KubernetesDependent;

import java.util.Map;
import java.util.stream.Collectors;

@KubernetesDependent
public class ConfigMapDependentResource extends CRUDKubernetesDependentResource<ConfigMap, HaPostgres> {

    private Map<String, HaPostgres.HaPostgresServerRole> postgresServerDesiredRoles;

    public ReconcileResult<ConfigMap> reconcile(
            HaPostgres primary,
            Context<HaPostgres> context,
            Map<String, HaPostgres.HaPostgresServerRole> postgresServerDesiredRoles
    ) {
        this.postgresServerDesiredRoles = postgresServerDesiredRoles;
        return super.reconcile(primary, context);
    }

    @Override
    protected ConfigMap desired(HaPostgres haPostgres, Context<HaPostgres> context) {
        String namespace = haPostgres.getMetadata().getNamespace();
        var data = this.postgresServerDesiredRoles.entrySet().stream().collect(Collectors.toMap(
                Map.Entry::getKey,
                e -> e.getValue().name()
        ));

        return new ConfigMapBuilder()
                .withNewMetadata()
                    .withName("roles-config-map")
                    .withNamespace(namespace)
                .endMetadata()
                .withData(data)
                .build();
    }
}
