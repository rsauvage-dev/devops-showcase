#!/bin/bash

SCRIPT_DIR=$(dirname "$0")

# aws login
terraform -chdir=$SCRIPT_DIR/terraform destroy -auto-approve
terraform -chdir=$SCRIPT_DIR/terraform apply -auto-approve
sleep 10s
ANSIBLE_CONFIG=$SCRIPT_DIR/ansible/ansible.cfg ansible-playbook $SCRIPT_DIR/ansible/playbooks/site.yaml