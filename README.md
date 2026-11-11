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


### Workflow

- terraform apply
- update ssh config (simplify)
- update kubeadm-config control plane endpoint, must match cicd instance (simplify)
- ansible-playbook -i inventory.yaml front_server/front_server.yaml
- ansible-playbook -i inventory.yaml cicd_server/cicd_server.yaml
  
### Next

- Ansible : créer automatiquement /opt/data ?
  - Fait, mais à faire évoluer, probablement
- Test sans mtu: 1450
- cni: chainingMode: none : vérifier raison
- Réviser Gateway de manière générale (GatewayClass, Gateway)
- Implémenter OTEL dans le cluster
  - CiliumGatewayClassConfig inclut des options de telemetry, à voir
- Poursuivre le refacto pour utilisation private key & config dédiés

### Infrastructure

- CICD :
  - Mettre en place une sorte de queue, ou un event quelconque compatible KEDA
  - Utiliser un commit hook qui va déclencher l'event
  - Spawner un job k8s qui va builder l'image, la push et mettre à jour le deployment
- APP :
  - Créer app web simple qui lit et enregistre des données (read)
  - Similer de la charge en lecture et en écriture
  - Détecter qui est le bottleneck (web ou BDD), et scaler le deployment ou le statefulset, en fonction
  - Monitorer pour déclencher le scaling / prouver qu'il était nécessaire, prouver qu'il est efficace

## En cours

Autoriser AWS bastion et private à recevoir les requêtes coté azure 