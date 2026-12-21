# DevOps Showcase

Projet de déploiement automatisé d'un cluster Kubernetes inter-cloud providers.

## Objectif

Projet choisi afin de pratiquer les compétences suivantes :

- Provisionnement d'infrastructure cloud par IaC (Infrastructure as Code)
- Familiarisation avec les principaux cloud providers : Azure, AWS, GCP
- Automatisation de la configuration de serveurs applicatifs  
- Orchestration avancée de containers

## Démarche et contraintes

- Utilisation de ressources cloud d'infrastructure uniquement, sans dépendre des solutions PaaS ou SaaS proposées
- Apprentissage en profondeur :
  - Utilisation de Kubeadm pour l'initialisation du cluster, pour qu'aucune étape ne soit abstraite par une implémentation plus haut niveau
  - Non-utilisation de Helm pour la création des ressources

## Outils utilisés

- **terraform** : provisionnement et mise en réseau intra-provider des VMs et ressources associées sur Azure, AWS et GCP
  - Ressources utilisées (noms variant selon le provider): VM, VNet & subnets, routes, security groups
- **ansible** : Configuration des VMs
  - Utilisation des plugins d'inventaires dynamiques des providers pour découverte des hosts
- **wireguard** : Mise en réseau inter-provider des VMs
- **nftables** : Sécurisation et NAT inter-provider
- **kubeadm** : Initialisation du cluster Kubernetes
- **Cilium** : Implémentation du CNI du cluster
  - Configurer pour utiliser eBPF, remplacer kube-proxy et fournir une implémentation de Gateway

## Ressources Kubernetes utilisées

### Réseau

- **Gateway API**
  - Gateway Class (Cilium Node IPAM), Gateway, HTTP Route
- **Services**
  - ClusterIP, headless
- **NetworkPolicies**

### Applicatif

- **Deployment**
- **StatefulSet**
- **DaemonSet**

### Stockage

- **StorageClass**
- **PersistentVolume**
- **PersistentVolumeClaim**

### Configuration

- **ConfigMap**
- **Secret**

### RBAC

- **Role** et **ClusterRole**
- **RoleBinding** et **ClusterRoleBinding**

### Scaling

- **Horizontal Pod Autoscaler**
- **Vertical Pod Autoscaler**
- **KEDA (Kubernetes Event-Driver Autoscaling)**

### Operator

- **Java Operator SDK**

## Outils secondaires

- **Java & Spring boot** : Utilisés pour implémenter l'application servie par le deployment
- **Registry** : Container registry utilisé pour gérer les images du cluster
- **PostgresSQL** : SGBD dont l'image est utilisée par l'opérateur *HA-Postgres*

## Sources principales

- https://www.stephane-robert.info

## Extra steps

- Passage des épreuves sur **dsoxlab** proposées https://www.stephane-robert.info/, pour enrichir l'expérience pratique
  - Notions pratiquées ainsi à ce jour :
    - Deployments, init containers, statefulsets, daemonSet, cronJob
    - services, gateway
    - volumes, PVC, storageClass
    - configMaps, secrets
    - kustomize
- Passage certifications KCNA, CKA, CKAD
  - KCNA : En cours
  - CKA & CKAD : Attente de pratique