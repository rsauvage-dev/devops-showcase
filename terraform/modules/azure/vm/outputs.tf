output "bastion_private_ip_address" {
  value = azurerm_network_interface.bastion.private_ip_address
}

output "bastion_network_interface_id" {
  value = azurerm_network_interface.bastion.id
}

output "workers_network_interfaces_ids" {
  value = azurerm_network_interface.workers[*].id
}

output "workers_private_ip_addresses" {
  value = azurerm_network_interface.workers[*].private_ip_address
}