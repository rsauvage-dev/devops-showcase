# devops-showcase
Projet de démonstration de features devOps

## But

Construction automatisée d'une plateforme applicative complete :

- Serveurs applicatifs avec High availability et load balancing
- CICD avec building, testing et déploiement
- Monitoring logs, metrics et traces

La plateforme sera montée sur VM clouds uniquement, avec usage minimal d'abstractions, de sorte à minimiser la dépendance au provider (usage de VM et leur mise en réseau seulement dans la mesure du possible)

## Cloud providers

AWS, Azure, GCP

## Outils

- Scafolding
  - Terraform
  - Ansible
- Building applicatif
  - Git
- Building, testing (dépend de l'applicatif)
  - Vulnerability checking
  - Docker ?
- Déploiement
  - Kubernetes
  - Argo CD ?
- Monitoring
  - Grafana
  - Loki
  - Tempo
  - Prometheus (Avec AlertManager)

#### Terraform

- Intérêts :
  - Reconcilie (déclaratif)
  - Connait les ressources disponibles, permet de les filtrer (latest, template, etc)
  - Reconcilie au minimum : altère les ressources qu'il connait plutot que de les recréer dépendamment de la demande

- commandes :
  - terraform fmt : formate les fichiers tf
  - terraform init : initialise le workspace
  - terraform validate : vérifie que les configurations sont correctes (format, ressources, data existent bien, etc)

#### TODO

- Améliorer scripts Terraform (Comprendre mieux, utiliser modules et variables)
- Utiliser le concept de NAT instance pour éviter de payer pour une NAT Gateway
  - Le trafic du réseau privé vers l'extérieur passe par l'instance ayant une public IP (mais pas dans l'autre sens)
- Utiliser template pour paramétrer dynamiquement les valeurs ansible (en utilisant les facts)
- Voir pour complexifier l'usage des stockages
  - Au début, hostPath (pas de PV)
  - Puis local PV (inclus)
  - Puis, pour PVC : Local Path Provisionner pour commencer, puis eventuellement une autre implementation pour un systeme distribué
- Créer ssh/config specifique au projet (ne pas modifier celui dans ~)

### Logs

- Inscription sur AWS, free tier
- Création instance EC2 (Debian) via interface web
- Connexion ssh ok (default user admin)
- Instance supprimée
- installation AWS CLI
- aws login OK
- aws ec2 run-instances OK
  - aws ec2 run-instances --image-id ami-01ef747f983799d6f --key-name aws --subnet-id subnet-0eebd69852e23a9a8 --instance-type t3.micro --security-group-ids sg-078382d561180dd37
- aws ec2 describe-instances OK
- aws ec2 terminate-instances OK 
  - aws ec2 terminate-instances i-00b252261a6c8e32f
- installation Terraform
- configuration Terraform
- apply Terraform ici et là
- installation ansible
- Configuration poussée Kubernetes et Ansible
  - Dont cilium
- Configuration d'un stateful state Registry (Distribution)
  - Accessible pour l'instant via NodePort (30050), image push depuis local grace au ssh tunneling (ssh -N -f -L 5000:127.0.0.1:30050 aws-cicd, image taggée 127.0.0.1:5000/...)
- Provisionnements de vms sur aws, azure et gcp, mises en réseau via wireguard, firewall et routing
- Remplacement de NodePorts par gateway
  - Utilise Cilium Node IPAM LB, pour que la gateway soit accessible sur chaque noeud du cluster (hors control plane)
- configuration locale des registry pour que K8S puisse s'en servir (il héberge son propre registry)
- Pas de gestion de storage plus poussée qui en vaille la peine que local provisionning, voir détails
- configuration d'un déploiement d'une app Spring dont l'image est poussée depuis home
- configuration d'un statefulset (1 pod pour l'instant) postgresql, avec env et secrets (secret natif, pas externalisé)
- MaJ app Spring pour lecture des données en base
- Installation de metrics server
  - Patché pour utiliser --kubelet-insecure-tls
- Initialisation, débogage et finalisation d'un opérateur "HaPostgres". Rudimentaire mais fonctionne !
  
### Ansible

- nécessite installation de pipx pour que l'environnement soit séparé
- Installation de Ansible-posix : ansible-galaxy collection install ansible-posix
- Installation de amazon.aws : ansible-galaxy collection install amazon.aws
  - nécessite pipx inject ansible-core boto3 botocore
    - pipx -> environnement isolé, ce que ne fait pas pip
- Installation de amazon.aws : ansible-galaxy collection install amazon.aws
  - nécessite installation de dépendances liées
    - pipx runpip ansible-core install -r ~/.ansible/collections/ansible_collections/azure/azcollection/requirements.txt
- Installation de gcp: ansible-galaxy collection install google.cloud
  - pipx inject ansible-core google-auth
- Pour les chemins de fichiers, ansible va les chercher relativement à plusieurs emplacements (fichier role, playbook, racine du projet...)
- Handler : déclenché avec notify, seulement si la tache est bien "changed", une seule fois en fin de script (role / play)
  - Un handler configuré dans un role ne se déclenche quand même quà la fin du play appelant le role
  - Si une tache après le role nécessite qu'un handler ait été appelé, deux solutions :
    - Soit utiliser la tache meta "flush_handlers", mais elle flush TOUS les handlers en attente à ce stade
    - Simuler un handler en utilisant les instructions "register" (Crée une variable contenant les infos de fin de tache) et "when" tester si les taches on bien fini en "changed"

### Wireguard

- Utilisation de wireguard pour création VPN entre AWS, Azure et GCP

### Kubernetes

- Installation vanilla avec kubeadm, CNI Cilium
  - Nécessite port forwarding, cgroups v2, eBPF, swapoff
  - cgroups v2 et eBPF installés, swap non activée de base, port forwarding fait
  - Pas de CIDR pods donné lors de l'init du cluster : Cilium va le gérer (on va partir sur 10.0.1.0/24)
  - Service subnet choisi : 10.0.2.0/24
  - Cilium va également gérer le Load Balancing (désactiver kube-proxy)
- Cilium : ne pas restart nftables sur les nodes, le reload seulement, sinon ça casse
- Attention aux options BPF : important d'activer explicitement masquerade, désactiver hostLegacyRouting, activer tproxy
- Attention à ce que les points de montage des persistent volumes existent !! (dossiers à créer)
- Pour un setup Cilium mais qui utilise Kubernetes standard le plus possible, avec Load Balancer et Gateway API, sans LB externe, utiliser :
  - Dans dans les values cilium : nodeIPAM.enabled: true et gatewayAPI.enabled: true
  - "kubectl label node cicd node.kubernetes.io/exclude-from-external-load-balancers-" pour retirer ce label qui rend inéligible cicd en LB si présent
  - Cilium crée automatiquement les LB associés aux Gateway quand gatewayAPI: enabled: true
  - pour que le Node IPAM LB fonctionne, le LB doit être configuré avec :
    -   service:
        type: LoadBalancer
        loadBalancerClass: io.cilium/node
    - Ce que fait la classe CiliumGatewayClassConfig qui permet de configurer la GatewayClass déclarée
  - infrastructure.annotations.io.cilium.nodeipam/match-node-labels: "gateway-node=true" dans la Gateway
    - Permet d'ajouter l'annotation io.cilium.nodeipam/match-node-labels: "gateway-node=true" aux objets crée par la Gateway
      - Ce qui est le cas du LB, car Cilium le crée automatiquement quand on déclare gatewayAPI.enabled: true dans cilium values
      - Le comportement Node IPAM LB est activé grace à loadBalancerClass: io.cilium/node
  - Penser à donner le label gateway-node=true aux noeuds éligibles pour que le LB les prenne en compte
  - Checké : les deux mécanismes ont beau agir sur le même LB créé, pas moyen de centraliser.

### Notions Kubernetes
- Service :
  - ClusterIP : mise en place d'une IP virtuelle permettant d'accéder à N pods
    - le routage est niveau L3-L4 : purement de la répartition de charge et de la redondance, mais pas d'intelligence de routage
    - CoreDNS crée une entrée dns nommée selon le pattern <service_name>.<namespace>.svc.cluster.local, qui pointe sur cette IP
  - headless (type ClusterIp, avec champ clusterIp: None) : Ne met pas en place cette ip virtuelle
    - pas de routage mis en place niveau L3-L4
    - Core Dns crée la même entrée, mais qui pointe vers les 3 IP !
- Deployment : pas d'identité individuelle des pods. Pas d'ordinal (numéro de pod), pas d'ordre de création / suppression
  - Un pod de déploiement n'a ni nom stable, ni ip stable. Pas idéal pour du stateful
- Statefulset : tout l'inverse : ordre de création et suppression contrôlé, identité individuelle des nodes (numéro)
  - Un pod de statefulset a un nom stable, mais ip toujours non stable
- La combinaison statefulset + Cluster IP fait sens pour registry :
  - 1 seul pod pour l'instant mais évolutif, et il a un stockage qui rend le stateful nécessaire
  - Cluster IP : permet à la gateway de se baser sur l'IP stable du service plutôt que sur un enregistrement DNS, à priori plus stable
- Storage : plusieurs classes de gestion de storage
  - vocabulaire :
    - storage class : façon de créer un PV
    - Persistent Volume, PV : un volume montable par un pod
    - Persistent Volume Claim, PVC : indique le besoin d'un PV répondant aux critères
    - Provisioner : créée des PV
      - dynamic (provisionne pour répondre aux PVC) ou static (provisionne le PV en conf)
    - volumeClaimTemplate dans statefulset : crée 1 PVC par pod
  - Pour nous : classe "local-path" par rancher : crée des dossiers dans un dossier racine donné, un dossier enfant par PV
  - classe local storage : crée un PersistentVolume (au moment ou c'est nécessaire avec WaitForFirstConsumer) sur un noeud disponible (correspondant au node affinity)
    - Attention ! il ne crée pas le storage par noeud elligible. Il en crée un, point barre
  - local persistent static volume provisionner : automatise la création des PV selon les règles dans sa déclaration
    - Exemple : on lui donne un chemin genre /opt/data, et il va créer un persistent volume pour chaque sous dossier, sur chaque noeud disposant du chemin /opt/data
      - Pas terrible pour notre cas car ne détecte que les mounts : un dossier n'a pas de capacité fixe. K8s a besoin de connaitre la capacité, donc il compte sur le fait que ce soit un dossier mounted
        - Il estimerait la capacité d'un dossier via celle du disque. Donc il penserait qu'il y a N fois X Go, N = nombre de dossiers, X = Capacité totale du disque
- Secrets : natif vs external
  - natif : objet kubernetes. Stocké dans l'etcd du cluster. 
    - Si une ressource veut y accéder, elle doit faire partie du même namespace
      - Conseillé : 
        - créer le secret dans chaque namespace qui doit s'en servir
        - Ne jamais stocker le namespace dans un fichier yaml à apply destiné à être versionné
          - TODO : Amélioration gestion secrets
    - Mais si une application externe utilise l'API Kubernetes, elle peut l'obtenir qu'importe le namespace, si elle porte un ServiceAccount et le RBAC associé
  - external : piloté par un external secret operator
- metrics-server
  - Deployment, pas CRD
  - A installer pour pouvoir utiliser kubectl top et l'autoscaling
  - sur un cluster "de test", nécessite de passer l'arg --kubelet-insecure-tls au container dans le template
- Horizontal Pod Autoscaler (HPA)
  - Nécessite metrics servers
  - Utilise les resources "requests" des déploiements et statefulsets, dans le cas le plus classique
  - existent aussi d'autres types de métriques, notamment Pod (métrique aggrégée par Pod), Object (un autre objet K8S, genre requêtes sur un Gateway, ou external - KEDA avec github)
    - Donc KEDA se base bien sur HPA
  - Calcule la moyenne de consommation, la divise par l'objectif (> 1 si > à l'objectif), multiplie par le nombre de pods, arrondi au supérieur : ça donne le nombre voulu de pods
    - Avec tolérance de 10% par défaut (50% cible -> considère fenetre 45-55%) 
    - Par défaut : 5min de stabilisation avant de diminuer le nombre de réplicas à la fin d'un burst
    - Tous les reglages s'ajustent (temps de stabilisation, temps avant ajustement à la hausse, le lissage des recommandations...)
    - le HPA préempte le scaling manuel
    - TODO : Utiliser VPA en mode off pour obtenir recommendations de conso
      - Utile (indispensable ?) pour paramétrer HPA ensuite, à tester
  - calcul de base par exemple pour CPU : nombre de pods x ()
- Roles
  - Role, ClusterRole, RoleBinding, ClusterRoleBinding
    - Role : Décrit permissions concernant ressources dans un namespace au nom indiqué (namespacées)
    - ClusterRole : Décrit permissions concernant tous types de ressources, sans préciser de namespace
    - RoleBinding : Attribue un role ou un clusterRole à un sujet, dans un namespace donné. Applique les permission vers les ressources du role binding
      - Le sujet peut etre dans n'importe quel namespace, ou clusterscope
      - si c'est un role, alors namespace du roleBinding doit etre égal au namespace du role
      - Si c'est un cluster role, applique les permissions aux ressources du namespace du roleBinding
    - ClusterRoleBinding : Attribue un clusterRole (seulement) à un sujet. Jamais namespacé, global
- NetworkPolicies : Règles additives qui visent des pods, en Ingress ou Egress
  - A partir du moment ou une règle s'applique pour des pods et une direction, tout est fermé pour ces pods et direction sauf ce qui est spécifié dans la ou les règles
  - Règle : depuis quel pods et quels namespace (via selectors), en mode ET ou OU, ce qui est autorisé
  - Autoriser l'ingress d'un pod n'autorise pas automatiquement l'egress du pod opposé s'il est lui même la cible de policies
- Monitoring
  - Installation de prometheus pour scraper :
    - Métriques kubernetes avec kube-state-metrics, permettra notamment de faire du scaling sur les requêtes tcp simultanées sur un service donné
    - Métriques des noeuds : node-exporter, pour avoir des métriques sur les nodes eux-mêmes
      - ATTENTION, a mentionner : les permissions sont TRES larges sur le deployment node-exporter. Décision à prendre finement en production. Restreindre les permissions, protéger avec NetworkPolicies, faire du hardening aggressif
      - Ici : permet d'avoir un exemple de DaemonSet
  - Config prometheus :
    - kubernetes_sd_configs : Kubernetes Service Discovery Config. Plutot que de donner une target explicite, on utilise un mécanisme de discovery. Prometheus va découvrir les ressources lui-même sur la base des critères
      - Il crée des labels temporaires donnant des infos sur ce qu'il a découvert, par exemple __meta_kubernetes_service_label_app, qui contient la valeur du label du service (voir ci-dessous)
    - relabel_config : détermine la décision de conserver ou non les targets ayant les labels et les valeurs de labels décris
      - action labelmap : crée un label équivalent à chaque label correspondant à la regex, qui contient la valeur du groupe de capture de la regex
- Utilisateurs et groupes
  - Utilisateur : certificat X509 avec /CN=nom_user/O=groupe1/O=groupe2...
  - Doit être signé par une CA (Certification Authority) en laquelle le cluster "fait confiance"
    - par exemple, au lancement du cluster, --client-ca-file=ca.crt
  - Rappel : certificat : forcément signé, soit par le certifié lui-même (certificat autosigné), soit par une autorité extérieure (via une signing request)
    - Autorité externe : elle même authentifiée par un certificat, signé par un autre autorité, etc jusqu'à un root certificate très privé
  - Pour ajouter un autre CA, concaténer ces derniers dans le fichier pointé par /etc/kubernetes/manifests/kube-apiserver.yaml, --client-ca-file=/etc/kubernetes/pki/ca.crt
    - Fichier surveillé par le cluster, le modifier provoque sa recréation à chaud
  - Configurations :
    - kubectl config set-cluster <nom du cluster> --args (...) : donne les infos d'un cluster utilisable
    - kubectl config set-credentials <nom du user> --args (...) : donne les infos d'un user utilisable
    - kubectl config set-context <nom contexte> --cluster=dev-cluster --user=dev-user --namespace=default : crée un contexte ciblant cluster, user et namespace
    - kubectl use-context <nom contexte> : l'utiliser
  - Groupe : n'existe pas sous forme d'objet kubernetes mais seulement dans les caractéristiques d'un user. Dans RoleBinding, subject de Kind Group
- static pod : pod lancé directement par le kubelet d'un noeud, et non en réponse à une réconciliation habituelle
  - C'est ce type de pod qui permet de bootstraper un cluster, quand l'api server n'a pas encore démarré
- PSS : Pod Security Standard
  - 3 niveaux : privileged (non restreint), baseline (middle ground), restricted (complet). Appliqué par le controleur inclus par défaut "Pod Security Admission"
    - Privileged : que pour les composants système, monitoring, etc... qui ont vraiment besoin de ça
    - Baseline : niveau intermédiaire, l'utiliser au minimum sur les applis qui ne supportent pas restricted
    - Restricted : le standard à viser en prod
  - 3 modes d'application : enforce (refuse ce qui le viole), audit (log dans les journaux mais autorise), warn (affiche un warning mais autorise)
  - Pour activer : placer un label sur le namespace (s'applique au namespace entier mais n'expulse pas les pods déjà créés)
  - stratégie : auditer, corriger, appliquer
  - Ou appliquer : champ spec.containers.securityContext
- seccomp : filtre à appels système
 
### Postgresql HA
- Systeme choisi : Log-Shipping, steaming replication:
  - Le primary envoie en permanance les logs vers les standby, en TCP
- Workflow pertinent pour K8S :
  - X instances de postgresql existent, une est primary, les autres sont replicas
  - Un service ClusterIP pointe vers ce primary
  - Un élément tiers vérifie si le primary répond toujours, et si ce n'est pas le cas, bascule
  - Cet élément tiers modifie le selector du service pour qu'il pointe vers le nouveau primary
- Implémentations possibles :
  - cloudnativepg : très intégré K8S, très efficace, mais abstrait tout (même postgres, il est géré par postgres)
  - patroni : standalone mais intégrable proprement avec K8S pour obtention du workflow ci dessus
    - Utilise le etcd du cluster comme DCS (Distributed Configuration Store) grace aux features qu'ils propose
    - gère les labels comme cité au dessus
  - le faire avec un controller maison : trop compliqué, trop poussé pour ce projet
  - Ne pas utiliser les possibilités K8S ? dommage, nécessite d'impliquer HAProxy ou similaire, et un etcd en plus. Doublonne K8s
- Conclusion : opérateur maison finalement, avec josdk, patroni était mal documenté
  - operateur : combinaison CRD (Nouvelle ressource perso) + controller, sous forme d'un deployment
  - ici : implémenté avec josdk
    - le controller réconcilie en permanence état observé vers état désiré
### Misc
- kubectl wait --for=condition=Ready semble super pratique !
- Dans un pod -> spec -> container, "port" n'est pas obligatoire 

### Workflow

- terraform apply
- update ssh config (simplify)
- update kubeadm-config control plane endpoint, must match cicd instance (simplify)
- ansible-playbook -i inventory.yaml front_server/front_server.yaml
- ansible-playbook -i inventory.yaml cicd_server/cicd_server.yaml
  
### Next

- cni: chainingMode: none : vérifier raison
- Implémenter OTEL dans le cluster
  - CiliumGatewayClassConfig inclut des options de telemetry, à voir
- Utiliser kustomize pour gérer les fichiers de conf (configMapGeneration)
- Rendre Ansible vraiment idempotent (pas toujours le cas ici)

### Infrastructure

- CICD :
  - Mettre en place une sorte de queue, ou un event quelconque compatible KEDA
  - Utiliser un commit hook qui va déclencher l'event
  - Spawner un job k8s qui va builder l'image, la push et mettre à jour le deployment
- APP :
  - Simuler de la charge en lecture et en écriture
  - Détecter qui est le bottleneck (web ou BDD), et scaler le deployment ou le statefulset, en fonction
  - Monitorer pour déclencher le scaling / prouver qu'il était nécessaire, prouver qu'il est efficace

## TODO :
  - Créer un HPA pour ha-postgres, avec trigger connexions TCP simultanées
  - Mettre en place hardening sur pod spring - Fait, à tester
  - Mettre en place topologySpread sur pods spring et ha-postgres - Fait, à tester
  - Voir s'il est possible d'utiliser kubectl wait (...) dans bootstrap.sh plutot qu'une attente en secondes, arbitraire
