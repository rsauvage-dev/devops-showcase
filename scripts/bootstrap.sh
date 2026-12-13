#!/bin/bash
set -Eeuo pipefail
SCRIPT_DIR=$(dirname "$(realpath $0)")

HOME_PUBLIC_IP="2.13.134.243"

# aws login
# az login
# gcloud auth application-default login

#terraform -chdir=$SCRIPT_DIR/../terraform destroy -var "home_ip=$HOME_PUBLIC_IP" -auto-approve
terraform -chdir=$SCRIPT_DIR/../terraform apply -var "home_ip=$HOME_PUBLIC_IP" -auto-approve

rm -rf ssh/*
terraform -chdir=$SCRIPT_DIR/../terraform output -raw private_key > "$SCRIPT_DIR/../ssh/id_rsa"
chmod 600 "$SCRIPT_DIR/../ssh/id_rsa"

sleep 10s

ANSIBLE_CONFIG=$SCRIPT_DIR/../ansible/ansible.cfg ansible-playbook \
  $SCRIPT_DIR/../ansible/playbooks/site.yaml \
  -e "project_path=$SCRIPT_DIR/.." \
  -e "home_public_ip=$HOME_PUBLIC_IP" \
  -e "private_key_file=$SCRIPT_DIR/../ssh/id_rsa" \
  -K

sudo ssh -F "$SCRIPT_DIR/../ssh/config" -N -f -L "443:$(terraform -chdir=$SCRIPT_DIR/../terraform output -json | jq -r '.aws_workers_ips.value.[0]'):443" aws-bastion

#sleep 60s

docker build -t registry.devopsshowcase.dev/ha-postgres:latest $SCRIPT_DIR/../ha-postgres/image
docker build -t registry.devopsshowcase.dev/ha-postgres-operator:latest $SCRIPT_DIR/../ha-postgres/operator
docker build -t registry.devopsshowcase.dev/app:latest $SCRIPT_DIR/../app

sudo ssh -F "$SCRIPT_DIR/../ssh/config" aws-control-plae kubectl -n registry wait --for=jsonpath='{.status.readyReplicas}'=1 statefulset/registry --timeout=0s

docker push registry.devopsshowcase.dev/ha-postgres:latest
docker push registry.devopsshowcase.dev/ha-postgres-operator:latest
docker push registry.devopsshowcase.dev/app:latest

ssh -F "$SCRIPT_DIR/../ssh/config" aws-control-plane kubectl -n app wait --for=condition=Available deployment/app

curl -vk https://app.devopsshowcase.dev/api/stress/database-read

# while true; do curl -k https://app.devopsshowcase.dev/api/stress/database-read > /dev/null 2>&1; done