variable "location" {
  type = string
}

variable "main_resource_group_name" {
  type = string
}

variable "home_ip" {
  type = string
}

variable "aws_bastion_ip" {
  type = string
}

variable "gcp_bastion_ip" {
  type = string
}

variable "bastion_public_ip_address" {
  type = string
}

variable "bastion_private_ip_address" {
  type = string
}

variable "bastion_network_interface_id" {
  type = string
}

variable "workers_private_ip_addresses" {
  type = list(string)
}

variable "workers_network_interfaces_ids" {
  type = list(string)
}

variable "aws_private_subnet_address_prefix" {
  type = string
}

variable "gcp_private_subnet_address_prefix" {
  type = string
}

variable "private_subnet_address_prefix" {
  type = string
}
