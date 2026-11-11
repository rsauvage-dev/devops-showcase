#!/bin/bash
set -Eeuo pipefail
SCRIPT_DIR=$(dirname "$(realpath $0)")

HOME_PUBLIC_IP="2.13.134.243"

# aws login
# az login
# gcloud auth application-default login

#terraform -chdir=$SCRIPT_DIR/../terraform destroy -var "home_ip=$HOME_PUBLIC_IP" -auto-approve
#terraform -chdir=$SCRIPT_DIR/../terraform apply -var "home_ip=$HOME_PUBLIC_IP" -auto-approve

rm -rf ssh/*
terraform -chdir=$SCRIPT_DIR/../terraform output -raw private_key > "$SCRIPT_DIR/../ssh/id_rsa"
chmod 600 "$SCRIPT_DIR/../ssh/id_rsa"

#sleep 10s
ANSIBLE_CONFIG=$SCRIPT_DIR/../ansible/ansible.cfg ansible-playbook \
  $SCRIPT_DIR/../ansible/playbooks/site.yaml \
  -e "project_path=$SCRIPT_DIR/.." \
  -e "home_public_ip=$HOME_PUBLIC_IP" \
  -e "private_key_file=$SCRIPT_DIR/../ssh/id_rsa" \
  -K

#docker build -t registry.devopsshowcase.dev/app:latest $SCRIPT_DIR/../app
#sleep 30
#docker push registry.devopsshowcase.dev/app:latest
#sudo ssh -F "$SCRIPT_DIR/../ssh/config" -N -f -L "443:$(terraform -chdir $SCRIPT_DIR/../terraform output -json | jq -r '.aws_workers_ips.value.[0]')<worker_x_ou_y_private_ip>:443 aws-bastion"

# curl -k --resolve registry.devopsshowcase.dev:443:10.0.0.7 https://registry.devopsshowcase.dev/v2/

# TODO :
# 0) Créer deployment + service + route équivalent à kubectl run test-app --image registry.devopsshowcase.dev/app:latest --overrides='{"spec": {"nodeName": "aws-worker-0"}}'
# 1) créer tunner local : sudo ssh -F /home/romain/Desktop/projects/perso/devops-showcase/ssh/config -N -f -L 443:<worker_x_ou_y_private_ip>:443 aws-bastion
# - utilisation dans ansible de async: <secondes> pour autoriser le process à durer jusqu'à ce temps là (coupé ensuite), et poll: secondes pour vérifier toutes les X secondes si la commande a succeed
#  - async: 3600 ? poll: 0 (ce n'est pas une commande qui termine)
#  - la mettre en foreground du coup, c'est ansible qui gère
# 3) Sur control plane : modifier hosts, <worker_x_ou_y_private_ip>        registry.devopsshowcase.dev
