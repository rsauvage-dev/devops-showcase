variable "vpc_id" {
  type = string
}

variable "private_subnet_cidr_block" {
  type = string
}

variable "home_ip" {
  type = string
}

variable "azure_bastion_ip" {
  type = string
}

variable "azure_private_subnet_cidr" {
  type = string
}

variable "gcp_bastion_ip" {
  type = string
}

variable "gcp_private_subnet_cidr" {
  type = string
}

variable "bastion_network_interface_id" {
  type = string
}

variable "bastion_private_ip" {
  type = string
}

variable "control_plane_network_interface_id" {
  type = string
}

variable "workers_network_interface_ids" {
  type = list(string)
}