package dev.devopsshowcase;

import io.fabric8.kubernetes.api.model.ConfigMap;
import io.fabric8.kubernetes.api.model.Pod;
import io.fabric8.kubernetes.api.model.apps.StatefulSet;
import io.fabric8.kubernetes.client.KubernetesClient;
import io.fabric8.kubernetes.client.dsl.ExecWatch;
import io.javaoperatorsdk.operator.api.config.informer.InformerEventSourceConfiguration;
import io.javaoperatorsdk.operator.api.reconciler.*;
import io.javaoperatorsdk.operator.api.reconciler.dependent.Dependent;
import io.javaoperatorsdk.operator.processing.event.source.EventSource;
import io.javaoperatorsdk.operator.processing.event.source.informer.InformerEventSource;

import java.nio.charset.StandardCharsets;
import java.util.*;
import java.util.function.Function;
import java.util.stream.Collectors;
import java.util.stream.IntStream;


@Workflow(dependents = {
        @Dependent(name = "statefulset", type = StatefulsetDependentResource.class),
        @Dependent(name = "configMap", type = ConfigMapDependentResource.class, dependsOn = "statefulset")
})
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

    public static Map<String, HaPostgres.HaPostgresServerStatus> getPodsPostgresServerStatuses(KubernetesClient client, Set<Pod> pods, String name, int replicas) {
        Map<String, Pod> podsMap = pods.stream().collect(Collectors.toMap(pod -> pod.getMetadata().getName(), Function.identity()));
        return IntStream.of(replicas)
                .boxed()
                .map(i -> "%s-%d".formatted(name, i))
                .collect(Collectors.toMap(Function.identity(), podName -> podsMap.containsKey(name)
                        ? HaPostgresReconcilier.getPodPostgresServerStatus(client, podsMap.get(podName))
                        : HaPostgres.HaPostgresServerStatus.PENDING)
                );
    }

    private static HaPostgres.HaPostgresServerStatus getPodPostgresServerStatus(KubernetesClient client, Pod pod) {
        if (pod.getStatus() == null || !"Running".equals(pod.getStatus().getPhase())) return HaPostgres.HaPostgresServerStatus.PENDING;
        try (ExecWatch execWatch = client.pods().withName(pod.getMetadata().getName()).exec("/opt/install/scripts/get-status.sh")) {
            return HaPostgres.HaPostgresServerStatus.valueOf(new String(execWatch.getOutput().readAllBytes(), StandardCharsets.UTF_8));
        } catch (Exception e) {
            return HaPostgres.HaPostgresServerStatus.DOWN;
        }
    }

    private static Map<String, HaPostgres.HaPostgresServerRole> computeDesiredRoleFromStatuses(Map<String, HaPostgres.HaPostgresServerStatus> statuses) {
        // Si aucun pod, aucun statut
        // Si tous pending, election primary #0
        // Si un primary : check standby pointent vers primary si standby, pointage vers primary si pending
        // Si plusieurs primary, on garde que le plus bas primary, pointage vers primary si pending, check standby pointent vers primary si standby

        if (statuses.isEmpty()) return Collections.emptyMap();
        var keys = statuses.keySet();

        var primaries = keys.stream()
                .filter(key -> statuses.get(key) == HaPostgres.HaPostgresServerStatus.PRIMARY)
                .collect(Collectors.toSet());

    }
}
