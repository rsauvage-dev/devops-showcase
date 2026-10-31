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
  home_ip = var.home_ip
}

module "azure" {
  source = "./azure"
  public_key = tls_private_key.main_key.public_key_openssh
  home_ip = var.home_ip
}

output "private_key" {
  value = tls_private_key.main_key.private_key_openssh
  sensitive = true
}

output "aws_bastion_ip" {
  value = module.aws.bastion_ip
}

output "azure_bastion_ip" {
  value = module.azure.bastion_ip
}

output "aws_control_plane_ip" {
  value = module.aws.control_plane_ip
}

output "aws_workers_ips" {
  value = module.aws.workers_ips
}

#output "front_vm_public_ip" {
#  value = module.azure.front_vm_public_ip
#}