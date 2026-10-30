#!/bin/bash
set -Eeuo pipefail
SCRIPT_DIR=$(dirname "$0")

PRIVATE_KEY_FILE=$(mktemp)
#trap 'rm -f "$PRIVATE_KEY_FILE"' EXIT

HOME_PUBLIC_IP="2.13.134.243"

# aws login
terraform -chdir=$SCRIPT_DIR/../terraform destroy -auto-approve
terraform -chdir=$SCRIPT_DIR/../terraform apply -auto-approve
terraform -chdir=$SCRIPT_DIR/../terraform output -raw private_key > $PRIVATE_KEY_FILE
chmod 600 $PRIVATE_KEY_FILE
# terraform -chdir=$SCRIPT_DIR/../terraform output -json | jq -r ".front_server_ip.value" | xargs -I {} sed -i '/^Host aws-front$/,/^Host / { /^Host /! s/^\([[:space:]]*HostName[[:space:]]*\).*/\1{}/; }' ~/.ssh/config

# xargs -I {} : remplace les {} dans la commande à suivre par stdin
# sed : -i : remplace dans le fichier, avant { ... } : définit plage d'adresse, dans { ... } : définit le remplacement
# terraform -chdir=$SCRIPT_DIR/../terraform output -json | jq -r ".front_server_ip.value" | xargs -I {} sed -i '/^Host aws-front$/,/^Host / { /^Host /! s/^\([[:space:]]*HostName[[:space:]]*\).*/\1{}/; }' ~/.ssh/config
# terraform -chdir=$SCRIPT_DIR/../terraform output -json | jq -r ".front_server_ip.value" | xargs -I {} ssh-keygen -f '/home/romain/.ssh/known_hosts' -R '{}'
# terraform -chdir=$SCRIPT_DIR/../terraform output -json | jq -r ".cicd_server_ip.value" | xargs -I {} sed -i '/^Host aws-cicd$/,/^Host / { /^Host /! s/^\([[:space:]]*HostName[[:space:]]*\).*/\1{}/; }' ~/.ssh/config
# terraform -chdir=$SCRIPT_DIR/../terraform output -json | jq -r ".cicd_server_ip.value" | xargs -I {} ssh-keygen -f '/home/romain/.ssh/known_hosts' -R '{}'
# terraform -chdir=$SCRIPT_DIR/../terraform output -json | jq -r ".app_servers_ips.value[0]" | xargs -I {} sed -i '/^Host aws-app-0$/,/^Host / { /^Host /! s/^\([[:space:]]*HostName[[:space:]]*\).*/\1{}/; }' ~/.ssh/config
# terraform -chdir=$SCRIPT_DIR/../terraform output -json | jq -r ".app_servers_ips.value[0]" | xargs -I {} ssh-keygen -f '/home/romain/.ssh/known_hosts' -R '{}'
# terraform -chdir=$SCRIPT_DIR/../terraform output -json | jq -r ".app_servers_ips.value[1]" | xargs -I {} sed -i '/^Host aws-app-1$/,/^Host / { /^Host /! s/^\([[:space:]]*HostName[[:space:]]*\).*/\1{}/; }' ~/.ssh/config
# terraform -chdir=$SCRIPT_DIR/../terraform output -json | jq -r ".app_servers_ips.value[1]" | xargs -I {} ssh-keygen -f '/home/romain/.ssh/known_hosts' -R '{}'
sleep 10s
ANSIBLE_CONFIG=$SCRIPT_DIR/../ansible/ansible.cfg ansible-playbook \
  $SCRIPT_DIR/../ansible/playbooks/site.yaml \
  -e "home_public_ip=$HOME_PUBLIC_IP" \
  -e "private_key_file=$PRIVATE_KEY_FILE"

AWS_BASTION_IP=$(terraform -chdir=$SCRIPT_DIR/../terraform output -raw aws_bastion_ip)
AWS_CONTROL_PLANE_IP=$(terraform -chdir=$SCRIPT_DIR/../terraform output -raw aws_control_plane_ip)
AZURE_BASTION_IP=$(terraform -chdir=$SCRIPT_DIR/../terraform output -raw azure_bastion_ip)
ssh -i "$PRIVATE_KEY_FILE" "admin@${AWS_BASTION_IP}" "sudo nft add rule inet filter forward ip saddr ${AZURE_BASTION_IP} accept"
ssh -i "$PRIVATE_KEY_FILE" "admin@${AWS_BASTION_IP}" "sudo nft add rule ip nat prerouting tcp dport 6443 dnat to ${AWS_CONTROL_PLANE_IP}:6443"
