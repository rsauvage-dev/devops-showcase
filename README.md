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

### Workflow

- terraform apply
- 
  


