# devops-showcase
Projet de démonstration de features devOps

## But

Construction automatisée d'une plateforme applicative complete :

- Serveurs applicatifs avec High availability et load balancing
- CICD avec building, testing et déploiement
- Monitoring logs, metrics et traces

La plateforme sera montée sur VM clouds uniquement, avec usage minimal d'abstractions, de sorte à minimiser la dépendance au provider (usage de VM et leur mise en réseau seulement dans la mesure du possible)

## Cloud provider

AWS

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
- Installation de Ansible-posix : ansible-galaxy collection install amazon.aws
  - nécessite pipx inject ansible-core boto3 botocore
    - pipx -> environnement isolé, ce que ne fait pas pip
- Pour les chemins de fichiers, ansible va les chercher relativement à plusieurs emplacements (fichier role, playbook, racine du projet...)7
- Handler : déclenché avec notify, seulement si la tache est bien "changed", une seule fois en fin de script (role / play)
  - Un handler configuré dans un role ne se déclenche quand même quà la fin du play appelant le role
  - Si une tache après le role nécessite qu'un handler ait été appelé, deux solutions :
    - Soit utiliser la tache meta "flush_handlers", mais elle flush TOUS les handlers en attente à ce stade
    - Simuler un handler en utilisant les instructions "register" (Crée une variable contenant les infos de fin de tache) et "when" tester si les taches on bien fini en "changed"

### Kubernetes

- Installation vanilla avec kubeadm, CNI Cilium
  - Nécessite port forwarding, cgroups v2, eBPF, swapoff
  - cgroups v2 et eBPF installés, swap non activée de base, port forwarding fait
  - Pas de CIDR donné lors de l'init du cluster : Cilium va le gérer (on va partir sur 10.0.1.0/24)
  - Service subnet choisi : 10.0.2.0/24
  - Cilium va également gérer le Load Balancing (désactiver kube-proxy)
- Cilium : ne pas restart nftables sur les nodes, le reload seulement, sinon ça casse
- Attention aux options BPF : important d'activer explicitement masquerade, désactiver hostLegacyRouting, activer tproxy

### Workflow

- terraform apply
- update ssh config (simplify)
- update kubeadm-config control plane endpoint, must match cicd instance (simplify)
- ansible-playbook -i inventory.yaml front_server/front_server.yaml
- ansible-playbook -i inventory.yaml cicd_server/cicd_server.yaml
  
### Next

- fichiers dans kubernetes/... : appliquer via ansible grace à kubectl apply -f
- Ajouter un service headless permettant aux autres pods de contacter en interne ce statefulset (Fournit une IP stable à chacun - ici 1 seul - des pods du statefulset)
  - Le serviceName du statefulset doit référencer ce service headless
