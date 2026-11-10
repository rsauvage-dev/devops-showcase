output "private_key" {
  value = tls_private_key.main.private_key_openssh
  sensitive = true
}

output "aws_bastion_ip" {
  value = module.aws_vm.bastion_public_ip
}

output "aws_control_plane_ip" {
  value = module.aws_vm.control_plane_private_ip
}

output "aws_workers_ips" {
  value = module.aws_vm.workers_private_ips
}

output "azure_bastion_ip" {
  value = module.azure_network.bastion_public_ip_address
}

output "azure_workers_ips" {
  value = module.azure_vm.workers_private_ip_addresses
}

output "gcp_bastion_ip" {
  value = module.gcp_vm.bastion_public_ip
}

output "gcp_workers_ips" {
  value = module.gcp_vm.workers_private_ips
}