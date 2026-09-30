# devops-showcase
Projet de démonstration de features devOps

### Features

#### Application

- Microservice minimaliste (CRUD sur un unique domaine) basé sur Spring boot, functional endpoints, virtual threads, codé en Kotlin
- Connexion base de données PostgreSQL
- Instrumentisation OpenTelemetry (logs, metrics, traces)

#### CI

- Github Actions
- Trunked based flow
- Check de vulnérabilités (shift left), build app, build image, push image
  
#### Platforme devOps

- Container registry : Distribution
- Monitoring : Grafana Loki, Grafana Tempo, Prometheus, AlertManager

#### Cloud provider et services utilisés

- AWS

#### Outils

- Terraform -> IaC
- Ansible -> Installation Kubernetes
- Kubernetes -> Orchestration des containers

- AWS CLI

### Contraintes

- Non-dépendance aux services clouds managés. Seul le provisonnement des VM clouds est utilisé

### Objectifs

- Utilisation de l'IaC pour monter aussi bien la plateforme devOps que la plateforme applicative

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
  


