#!/bin/bash
set -Eeuo pipefail
SCRIPT_DIR=$(dirname "$(realpath $0)")

HOME_PUBLIC_IP="2.13.134.243"

# aws login
# az login
# gcloud auth application-default login

terraform -chdir=$SCRIPT_DIR/../terraform destroy -var "home_ip=$HOME_PUBLIC_IP" -auto-approve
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

sleep 60s

sudo ssh -F "$SCRIPT_DIR/../ssh/config" -N -f -L "443:$(terraform -chdir=$SCRIPT_DIR/../terraform output -json | jq -r '.aws_workers_ips.value.[0]'):443" aws-bastion
docker build -t registry.devopsshowcase.dev/app:latest $SCRIPT_DIR/../app
docker push registry.devopsshowcase.dev/app:latest
docker build -t registry.devopsshowcase.dev/ha-postgres:latest $SCRIPT_DIR/../ha-postgres/
docker push registry.devopsshowcase.dev/ha-postgres:latest
docker build -t registry.devopsshowcase.dev/ha-postgres:latest $SCRIPT_DIR/../ha-postgres/image
docker push registry.devopsshowcase.dev/ha-postgres:latest
docker build -t registry.devopsshowcase.dev/ha-postgres-operator:latest $SCRIPT_DIR/../ha-postgres/operator
docker push registry.devopsshowcase.dev/ha-postgres-operator:latest

sleep 45s

curl -vk https://app.devopsshowcase.dev/api/thing
