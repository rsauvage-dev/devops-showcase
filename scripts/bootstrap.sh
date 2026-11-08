#!/bin/bash
set -Eeuo pipefail
SCRIPT_DIR=$(dirname "$0")

PRIVATE_KEY_FILE=$(mktemp)
trap 'rm -f "$PRIVATE_KEY_FILE"' EXIT

HOME_PUBLIC_IP="2.13.134.243"

# aws login
terraform -chdir=$SCRIPT_DIR/../terraform destroy -var "home_ip=$HOME_PUBLIC_IP" -auto-approve
terraform -chdir=$SCRIPT_DIR/../terraform apply -var "home_ip=$HOME_PUBLIC_IP" -auto-approve
terraform -chdir=$SCRIPT_DIR/../terraform output -raw private_key > $PRIVATE_KEY_FILE
chmod 600 $PRIVATE_KEY_FILE

ssh-keygen -f '/home/romain/.ssh/known_hosts' -R "$(terraform -chdir=$SCRIPT_DIR/../terraform output -raw aws_bastion_ip)"
ssh-keygen -f '/home/romain/.ssh/known_hosts' -R "$(terraform -chdir=$SCRIPT_DIR/../terraform output -raw azure_bastion_ip)"
ssh-keygen -f '/home/romain/.ssh/known_hosts' -R "$(terraform -chdir=$SCRIPT_DIR/../terraform output -raw gcp_bastion_ip)"

sleep 10s
ANSIBLE_CONFIG=$SCRIPT_DIR/../ansible/ansible.cfg ansible-playbook \
  $SCRIPT_DIR/../ansible/playbooks/site.yaml \
  -e "home_public_ip=$HOME_PUBLIC_IP" \
  -e "private_key_file=$PRIVATE_KEY_FILE" \
  -e "gateway_cert=$(cat $SCRIPT_DIR/gateway.crt)" \
  -e "gateway_cert_key=$(cat $SCRIPT_DIR/gateway.key)"

# docker build -t registry.devopsshowcase.dev/app:latest $SCRIPT_DIR/../app
# docker push registry.devopsshowcase.dev/app:latest
# app.devopsshowcase.dev