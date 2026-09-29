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

### Contraintes

- Non-dépendance aux services clouds managés. Seul le provisonnement des VM clouds est utilisé

### Objectifs

- Utilisation de l'IaC pour monter aussi bien la plateforme devOps que la plateforme applicative
