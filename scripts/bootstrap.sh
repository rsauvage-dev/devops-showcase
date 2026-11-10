#!/bin/bash
set -Eeuo pipefail
SCRIPT_DIR=$(dirname "$(realpath $0)")

handleBastionHost() {
  echo "Host $1" >> ssh/config
  echo "      HostName                    $2" >> ssh/config
  echo "      User                        $3" >> ssh/config
  echo "      IdentityFile                $SCRIPT_DIR/../ssh/id_rsa" >> ssh/config
  echo "      StrictHostKeyChecking       no" >> ssh/config
  echo "      PasswordAuthentication      no" >> ssh/config
  echo "" >> ssh/config
}

handlePrivateHost() {
  echo "Host $1" >> ssh/config
  echo "      HostName                    $2" >> ssh/config
  echo "      User                        $3" >> ssh/config
  echo "      IdentityFile                $SCRIPT_DIR/../ssh/id_rsa" >> ssh/config
  echo "      StrictHostKeyChecking       no" >> ssh/config
  echo "      PasswordAuthentication      no" >> ssh/config
  echo "      ProxyJump                   $4" >> ssh/config
  echo "" >> ssh/config
}

PRIVATE_KEY_FILE=$(mktemp)
trap 'rm -f "$PRIVATE_KEY_FILE"' EXIT

HOME_PUBLIC_IP="2.13.134.243"

# aws login
terraform -chdir=$SCRIPT_DIR/../terraform destroy -var "home_ip=$HOME_PUBLIC_IP" -auto-approve
terraform -chdir=$SCRIPT_DIR/../terraform apply -var "home_ip=$HOME_PUBLIC_IP" -auto-approve
terraform -chdir=$SCRIPT_DIR/../terraform output -raw private_key > $PRIVATE_KEY_FILE

rm -rf ssh/*
cp $PRIVATE_KEY_FILE ssh/id_rsa

touch ssh/config

handleBastionHost "aws-bastion" "$(terraform -chdir=$SCRIPT_DIR/../terraform output -raw aws_bastion_ip)" "admin"
handlePrivateHost "aws-control-plane" "$(terraform -chdir=$SCRIPT_DIR/../terraform output -raw aws_control_plane_ip)" "admin" "aws-bastion"
terraform -chdir=$SCRIPT_DIR/../terraform output -json aws_workers_ips | jq -r 'to_entries[] | [.key, .value] | @tsv' |
while IFS=$'\t' read -r index element; do
    handlePrivateHost "aws-worker-$index" "$element" "admin" "aws-bastion"
done

handleBastionHost "azure-bastion" "$(terraform -chdir=$SCRIPT_DIR/../terraform output -raw azure_bastion_ip)" "admin_azure"
terraform -chdir=$SCRIPT_DIR/../terraform output -json azure_workers_ips | jq -r 'to_entries[] | [.key, .value] | @tsv' |
while IFS=$'\t' read -r index element; do
    handlePrivateHost "azure-worker-$index" "$element" "admin_azure" "azure-bastion"
done

handleBastionHost "gcp-bastion" "$(terraform -chdir=$SCRIPT_DIR/../terraform output -raw gcp_bastion_ip)" "admin"
terraform -chdir=$SCRIPT_DIR/../terraform output -json gcp_workers_ips | jq -r 'to_entries[] | [.key, .value] | @tsv' |
while IFS=$'\t' read -r index element; do
    handlePrivateHost "gcp-worker-$index" "$element" "admin" "gcp-bastion"
done

sleep 10s
ANSIBLE_CONFIG=$SCRIPT_DIR/../ansible/ansible.cfg ansible-playbook \
  $SCRIPT_DIR/../ansible/playbooks/site.yaml \
  -e "home_public_ip=$HOME_PUBLIC_IP" \
  -e "private_key_file=$PRIVATE_KEY_FILE" \
  -e "gateway_cert_file=gateway.crt" \
  -e "gateway_cert_key_file=gateway.key"

# docker build -t registry.devopsshowcase.dev/app:latest $SCRIPT_DIR/../app
# docker push registry.devopsshowcase.dev/app:latest
# *.devopsshowcase.dev