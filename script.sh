#!/bin/bash

SCRIPT_DIR=$(dirname "$0")

# aws login
terraform -chdir=$SCRIPT_DIR/terraform destroy -auto-approve
terraform -chdir=$SCRIPT_DIR/terraform apply -auto-approve
sleep 10s
ANSIBLE_CONFIG=$SCRIPT_DIR/ansible/ansible.cfg ansible-playbook $SCRIPT_DIR/ansible/playbooks/front_server/front_server.yaml
ANSIBLE_CONFIG=$SCRIPT_DIR/ansible/ansible.cfg ansible-playbook -e "kubeadm_join_command_output_file=/tmp/kubeadm_join_command" $SCRIPT_DIR/ansible/playbooks/cicd_server/cicd_server.yaml
TEST="$(cat /tmp/kubeadm_join_command)"
# TODO : fix truncation bug
ANSIBLE_CONFIG=$SCRIPT_DIR/ansible/ansible.cfg ansible-playbook -e "kubeadm_join_command=$TEST" $SCRIPT_DIR/ansible/playbooks/app_server/app_server.yaml