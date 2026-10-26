terraform {
  required_version = ">= 1.6.4"
  required_providers {
    tls = {
      source  = "hashicorp/tls"
      version = "4.2.1"
    }
  }
}

resource "tls_private_key" "main_key" {
  algorithm = "RSA"
  rsa_bits  = 4096
}

module "aws" {
  source = "./aws"
  public_key = tls_private_key.main_key.public_key_openssh
}

module "azure" {
  source = "./azure"
  public_key = tls_private_key.main_key.public_key_openssh
}

output "front_server_ip" {
  value = module.aws.front_server_ip
}

output "cicd_server_ip" {
  value = module.aws.cicd_server_ip
}

output "app_servers_ips" {
  value = module.aws.app_servers_ips
}

output "private_key" {
  value = tls_private_key.main_key.private_key_openssh
  sensitive = true
}

output "front_vm_public_ip" {
  value = module.azure.front_vm_public_ip
}