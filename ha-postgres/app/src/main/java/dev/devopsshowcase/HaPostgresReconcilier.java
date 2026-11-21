package dev.devopsshowcase;

import io.fabric8.kubernetes.api.model.ConfigMap;
import io.fabric8.kubernetes.api.model.Pod;
import io.fabric8.kubernetes.api.model.apps.StatefulSet;
import io.javaoperatorsdk.operator.api.config.informer.InformerEventSourceConfiguration;
import io.javaoperatorsdk.operator.api.reconciler.Context;
import io.javaoperatorsdk.operator.api.reconciler.EventSourceContext;
import io.javaoperatorsdk.operator.api.reconciler.Reconciler;
import io.javaoperatorsdk.operator.api.reconciler.UpdateControl;
import io.javaoperatorsdk.operator.processing.event.source.EventSource;
import io.javaoperatorsdk.operator.processing.event.source.informer.InformerEventSource;

import java.util.List;
import java.util.Map;
import java.util.Set;
import java.util.stream.Collectors;

public class HaPostgresReconcilier implements Reconciler<HaPostgres> {

    public HaPostgresReconcilier() {
    }

    @Override
    public List<EventSource<?, HaPostgres>> prepareEventSources(EventSourceContext<HaPostgres> context) {
        var podInformerEventSourceConfiguration = InformerEventSourceConfiguration
                .from(Pod.class, HaPostgres.class)
                .withSecondaryToPrimaryMapper(new PodToHaPostgresMapper(context.getClient()))
                .build();
        return List.of(new InformerEventSource<>(podInformerEventSourceConfiguration));
    }

    @Override
    public UpdateControl<HaPostgres> reconcile(HaPostgres resource, Context<HaPostgres> context) throws Exception {
        StatefulSet statefulSet = context.getSecondaryResource(StatefulSet.class).orElse(null);
        ConfigMap configMap = context.getSecondaryResource(ConfigMap.class).orElse(null);

        Set<Pod> pods = context.getSecondaryResources(Pod.class);
        if (pods.isEmpty()) {
            return UpdateControl.noUpdate();
        }

        Map<String, HaPostgres.HaPostgresServerStatus> serverStatuses = pods.stream()
                .collect(Collectors.toMap(pod -> pod.getMetadata().getLabels().get("apps.kubernetes.io/pod-index"), this::getPodPostgresServerStatus));



        /*
            TODO :
            - Créer et maintenir une ressource ConfigMap qui représente l'état voulu
                - représente l'état voulu
                - chaque hostname de pod a sa clé, et le role associé (pod-0=primary; pod-1=standby...)
            - la CR détient le statut réel
            - Exec détermine le statut, le statut détermine le contenu de la configMap, la configMap détermine la réconciliation, la réconciliation impacte la progression d'exec
            - Statut : contient surtout le hostname du primary
              - Si vide : configmap choisi le 0 comme primary
              - Si 0 tombe :

            Algo :
            1) Si aucun pod, attendre
            2) Sinon, pour chacun, si non Ready, Unknown. Si Ready et exec dit primary, alors Primary. sinon Standby.
            3) ConfigMap:
                - Si 0 primary, #0 primary, autres standby
                - Si 1 primary, il reste primary, autre standby
                - Si plusieurs primary, le plus petit devient primary, autres standby
            4) reconcile :
                - Si unknown, rien à faire de spécial, ConfigMap va gérer
                - Si Primary mais devrait être standby : Shoot et il se réconciliera (car il existe forcément un autre primary selon les règles au dessus)
                - Si Standby mais devrait etre primary : pg_promote

         */
        return null;
    }

    private boolean isPostgresPrimary(Pod pod) {
        return false;
    }

    private boolean hasPodPrimaryRoleLabel(Pod pod) {
        return pod.getMetadata().getLabels().containsKey("role") && pod.getMetadata().getLabels().get("role").equals("primary");
    }

    private HaPostgres.HaPostgresServerStatus getPodPostgresServerStatus(Pod pod) {
        return null;
    }
}
