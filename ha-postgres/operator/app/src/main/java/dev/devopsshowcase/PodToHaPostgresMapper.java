package dev.devopsshowcase;

import io.fabric8.kubernetes.api.model.OwnerReference;
import io.fabric8.kubernetes.api.model.Pod;
import io.fabric8.kubernetes.api.model.apps.StatefulSet;
import io.fabric8.kubernetes.client.KubernetesClient;
import io.javaoperatorsdk.operator.processing.event.ResourceID;
import io.javaoperatorsdk.operator.processing.event.source.SecondaryToPrimaryMapper;

import java.util.Collections;
import java.util.Set;

public class PodToHaPostgresMapper implements SecondaryToPrimaryMapper<Pod> {

    private static final String STATEFULSET_KIND = "StatefulSet";
    private static final String HA_POSTGRES_KIND = "HaPostgres";

    private final KubernetesClient client;

    public PodToHaPostgresMapper(KubernetesClient client) {
        this.client = client;
    }

    @Override
    public Set<ResourceID> toPrimaryResourceIDs(Pod pod) {
        OwnerReference podStatefulSetOwner = pod.getMetadata().getOwnerReferences().stream()
                .filter(ref -> STATEFULSET_KIND.equals(ref.getKind()))
                .findFirst()
                .orElse(null);
        if (podStatefulSetOwner == null) return Collections.emptySet();

        StatefulSet statefulSet = this.client.apps()
                .statefulSets()
                .inNamespace(pod.getMetadata().getNamespace())
                .withName(podStatefulSetOwner.getName())
                .get();
        if (statefulSet == null) return Collections.emptySet();

        OwnerReference statefulSetHaPostgresOwner = statefulSet.getMetadata().getOwnerReferences().stream()
                .filter(ref -> HA_POSTGRES_KIND.equals(ref.getKind()))
                .findFirst()
                .orElse(null);
        if (statefulSetHaPostgresOwner == null) return Collections.emptySet();

        return Set.of(new ResourceID(statefulSetHaPostgresOwner.getName(), pod.getMetadata().getNamespace()));
    }
}
