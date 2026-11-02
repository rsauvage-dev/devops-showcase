output "bastion_public_ip_id" {
  value = azurerm_public_ip.bastion_public_ip.id
}

output "bastion_public_ip_address" {
  value = azurerm_public_ip.bastion_public_ip.ip_address
}

output "private_subnet_id" {
  value = azurerm_subnet.private.id
}

output "public_subnet_id" {
  value = azurerm_subnet.public.id
}

output "private_subnet_address_prefix" {
  value = azurerm_subnet.private.address_prefixes[0]
}