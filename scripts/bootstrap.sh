#!/bin/bash

SCRIPT_DIR=$(dirname "$0")

# aws login
terraform -chdir=$SCRIPT_DIR/../terraform destroy -auto-approve
terraform -chdir=$SCRIPT_DIR/../terraform apply -auto-approve
terraform -chdir=$SCRIPT_DIR/../terraform output -raw private_key > $SCRIPT_DIR/ssh/private_key
echo "
Host aws-front
        HostName                      $(terraform -chdir=$SCRIPT_DIR/../terraform output -raw front_server_ip.value)
        User                          admin
        PasswordAuthentication        no
"

terraform -chdir=$SCRIPT_DIR/../terraform output -json | jq -r ".front_server_ip.value" | xargs -I {} sed -i '/^Host aws-front$/,/^Host / { /^Host /! s/^\([[:space:]]*HostName[[:space:]]*\).*/\1{}/; }' ~/.ssh/config

# xargs -I {} : remplace les {} dans la commande à suivre par stdin
# sed : -i : remplace dans le fichier, avant { ... } : définit plage d'adresse, dans { ... } : définit le remplacement
terraform -chdir=$SCRIPT_DIR/../terraform output -json | jq -r ".front_server_ip.value" | xargs -I {} sed -i '/^Host aws-front$/,/^Host / { /^Host /! s/^\([[:space:]]*HostName[[:space:]]*\).*/\1{}/; }' ~/.ssh/config
terraform -chdir=$SCRIPT_DIR/../terraform output -json | jq -r ".front_server_ip.value" | xargs -I {} ssh-keygen -f '/home/romain/.ssh/known_hosts' -R '{}'
terraform -chdir=$SCRIPT_DIR/../terraform output -json | jq -r ".cicd_server_ip.value" | xargs -I {} sed -i '/^Host aws-cicd$/,/^Host / { /^Host /! s/^\([[:space:]]*HostName[[:space:]]*\).*/\1{}/; }' ~/.ssh/config
terraform -chdir=$SCRIPT_DIR/../terraform output -json | jq -r ".cicd_server_ip.value" | xargs -I {} ssh-keygen -f '/home/romain/.ssh/known_hosts' -R '{}'
terraform -chdir=$SCRIPT_DIR/../terraform output -json | jq -r ".app_servers_ips.value[0]" | xargs -I {} sed -i '/^Host aws-app-0$/,/^Host / { /^Host /! s/^\([[:space:]]*HostName[[:space:]]*\).*/\1{}/; }' ~/.ssh/config
terraform -chdir=$SCRIPT_DIR/../terraform output -json | jq -r ".app_servers_ips.value[0]" | xargs -I {} ssh-keygen -f '/home/romain/.ssh/known_hosts' -R '{}'
terraform -chdir=$SCRIPT_DIR/../terraform output -json | jq -r ".app_servers_ips.value[1]" | xargs -I {} sed -i '/^Host aws-app-1$/,/^Host / { /^Host /! s/^\([[:space:]]*HostName[[:space:]]*\).*/\1{}/; }' ~/.ssh/config
terraform -chdir=$SCRIPT_DIR/../terraform output -json | jq -r ".app_servers_ips.value[1]" | xargs -I {} ssh-keygen -f '/home/romain/.ssh/known_hosts' -R '{}'
sleep 10s
ANSIBLE_CONFIG=$SCRIPT_DIR/../ansible/ansible.cfg ansible-playbook $SCRIPT_DIR/../ansible/playbooks/site.yaml