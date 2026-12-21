# DevOps Showcase

Projet de déploiement automatisé d'un cluster Kubernetes inter-cloud providers.

## Démarche

- 

## Outils

- Provisionnement de VMs sur Azure, AWS et GCP
  - VM, Vnet & subnet, routes, NSG
  - Approche volontairement IaaS, pas de PaaS ou de SaaS
- Mise en réseau et configuration via Ansible
  - Inventaire dynamiques Ansible 
  - Wireguard, nftables
- Création cluster Kubernetes rassemblant les VMs des différents providers
  - Kubeadm
  - Cilium avec eBPF, kube-proxy replacement, 
- Créations objets Kubernetes
  - Gateway API
    - Gateway Class (Cilium Node IPAM), Gateway, HTTP Routes
  - Deployments
    - App simple Spring Boot + JDBC
  - Statefulsets
    - Registry
  - DaemonSet
    - node-exporters
  - Operators
    - Operator maison "HA-Postgres" (statefulset avec HA basée sur Log-Shipping, steaming replication)
    - Fait avec Java Operator SDK
  - Volumes
    - PersistentVolume (statique, local) et PVCs
    - Storage provisioner Rancher.io (dynamique, local-path-provisioner) avec configuration custom
  - ConfigMaps
  - Secrets
  - RBAC
    - Roles, ClusterRoles & bindings
    - ServiceAccounts
  - Network Policies
  - Monitoring
    - Prometheus, kube-state-metrics, node-exporter
  - HPA & VPA (donc Metrics-server) (sur Deployment Spring boot)
  - KEDA
    - ScaledObject (sur statefulset de HA-Postgres)

## Sources
- stephane-robert.info 99% du temps
- Google

## En cours

- Passage épreuves dsoxlab sur https://www.stephane-robert.info/, utilisant que kubectl explain et kubectl api-resources
  - Deployments, init containers, statefulsets, daemonSet, cronJob
  - services, gateway,
  - volumes, PVC, storageClass
  - configMaps, secrets
  - kustomize
- Passage KCNA en cours