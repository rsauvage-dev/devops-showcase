terraform {
  required_version = ">= 1.6.4"
  required_providers {
    tls = {
      source  = "hashicorp/tls"
      version = "4.2.1"
    }
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.66.0"
    }
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "=5.0.0"
    }
    google = {
      source  = "hashicorp/google"
      version = "=8.10.0"
    }
  }
}

provider "aws" {
  region = "eu-north-1"
}

provider "azurerm" {
  features {}
  resource_provider_registrations = "core"
}

provider "google" {
  project = "spatial-cargo-233113"
  region  = "europe-west3"
  zone    = "europe-west3-c"
}

resource "tls_private_key" "main" {
  algorithm = "RSA"
  rsa_bits  = 4096
}

module "aws_core" {
  source = "./modules/aws/core"
  public_key = tls_private_key.main.public_key_openssh
}

module "aws_network" {
  source = "./modules/aws/network"
}

module "aws_vm" {
  source  = "./modules/aws/vm"
  private_subnet_id = module.aws_network.private_subnet_id
  public_subnet_id = module.aws_network.public_subnet_id
  key_pair_name = module.aws_core.key_pair_name
}

module "aws_route" {
  source = "./modules/aws/route"
  vpc_id = module.aws_network.vpc_id
  private_subnet_id = module.aws_network.private_subnet_id
  public_subnet_id = module.aws_network.public_subnet_id
  bastion_network_interface_id = module.aws_vm.bastion_network_interface_id
  internet_gateway_id = module.aws_network.internet_gateway_id
}

module "azure_core" {
  source = "./modules/azure/core"
}

module "azure_network" {
  source = "./modules/azure/network"
  location = module.azure_core.location
  main_resource_group_name = module.azure_core.main_resource_groupe_name
}

module "azure_vm" {
  source = "./modules/azure/vm"
  location = module.azure_core.location
  main_resource_group_name = module.azure_core.main_resource_groupe_name
  bastion_public_ip_id = module.azure_network.bastion_public_ip_id
  private_subnet_id = module.azure_network.private_subnet_id
  public_subnet_id = module.azure_network.public_subnet_id
  public_key = tls_private_key.main.public_key_openssh
}

module "azure_route" {
  source = "./modules/azure/route"
  location = module.azure_core.location
  main_resource_group_name = module.azure_core.main_resource_groupe_name
  bastion_private_ip_address = module.azure_vm.bastion_private_ip_address
  private_subnet_id = module.azure_network.private_subnet_id
  public_subnet_id = module.azure_network.public_subnet_id
}

module "gcp_network" {
  source = "./modules/gcp/network"
}

module "gcp_vm" {
  source = "./modules/gcp/vm"
  private_subnet_id = module.gcp_network.private_subnet_id
  public_subnet_id = module.gcp_network.public_subnet_id
  public_key = tls_private_key.main.public_key_openssh
}

module "google_route" {
  source = "./modules/gcp/route"
  network_id = module.gcp_network.network_id
  bastion_id = module.gcp_vm.bastion_id
}

module "aws_security" {
  source = "./modules/aws/security"
  azure_bastion_ip = module.azure_network.bastion_public_ip_address
  azure_private_subnet_cidr = module.azure_network.private_subnet_address_prefix
  gcp_bastion_ip = module.gcp_vm.bastion_public_ip
  gcp_private_subnet_cidr = module.gcp_network.private_subnet_cidr
  vpc_id = module.aws_network.vpc_id
  bastion_network_interface_id = module.aws_vm.bastion_network_interface_id
  bastion_private_ip = module.aws_vm.bastion_private_ip
  control_plane_network_interface_id = module.aws_vm.control_plane_network_interface_id
  home_ip = var.home_ip
  private_subnet_cidr_block = module.aws_network.private_subnet_cidr_block
  workers_network_interface_ids = module.aws_vm.workers_network_interface_ids
}

module "azure_security" {
  source = "./modules/azure/security"
  location = module.azure_core.location
  main_resource_group_name = module.azure_core.main_resource_groupe_name
  aws_bastion_ip = module.aws_vm.bastion_public_ip
  gcp_bastion_ip = module.gcp_vm.bastion_public_ip
  bastion_network_interface_id = module.azure_vm.bastion_network_interface_id
  bastion_public_ip_address = module.azure_network.bastion_public_ip_address
  bastion_private_ip_address = module.azure_vm.bastion_private_ip_address
  home_ip = var.home_ip
  private_subnet_address_prefix = module.azure_network.private_subnet_address_prefix
  aws_private_subnet_address_prefix = module.aws_network.private_subnet_cidr_block
  gcp_private_subnet_address_prefix = module.gcp_network.private_subnet_cidr
  workers_network_interfaces_ids = module.azure_vm.workers_network_interfaces_ids
  workers_private_ip_addresses = module.azure_vm.workers_private_ip_addresses
}

module "gcp_security" {
  source  = "./modules/gcp/security"
  aws_bastion_ip = module.aws_vm.bastion_public_ip
  azure_bastion_ip = module.azure_network.bastion_public_ip_address
  aws_private_subnet_cidr = module.aws_network.private_subnet_cidr_block
  azure_private_subnet_cidr = module.azure_network.private_subnet_address_prefix
  bastion_private_ip = module.gcp_vm.bastion_private_ip
  home_ip = var.home_ip
  network_id = module.gcp_network.network_id
  private_subnet_cidr = module.gcp_network.private_subnet_cidr
  public_subnet_cidr = module.gcp_network.public_subnet_cidr
}

output "private_key" {
  value = tls_private_key.main.private_key_openssh
  sensitive = true
}

output "aws_bastion_ip" {
  value = module.aws_vm.bastion_public_ip
}

output "azure_bastion_ip" {
  value = module.azure_network.bastion_public_ip_address
}

output "aws_control_plane_ip" {
  value = module.aws_vm.control_plane_private_ip
}

output "aws_workers_ips" {
  value = module.aws_vm.workers_private_ips
}