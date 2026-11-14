#!/bin/bash
set -Eeuo pipefail
SCRIPT_DIR=$(dirname "$(realpath $0)")

HOME_PUBLIC_IP="2.13.134.243"

# aws login
# az login
# gcloud auth application-default login

terraform -chdir=$SCRIPT_DIR/../terraform destroy -var "home_ip=$HOME_PUBLIC_IP" -auto-approve
