resource azurerm_route_table "private_route_table" {
  location = var.location
  name = "private-route-table"
  resource_group_name = var.main_resource_group_name
}

resource azurerm_route_table "public_route_table" {
  location = var.location
  name = "public-route-table"
  resource_group_name = var.main_resource_group_name
}

resource azurerm_subnet_route_table_association "public_subnet_route_table_association" {
  route_table_id = azurerm_route_table.public_route_table.id
  subnet_id = var.public_subnet_id
}

resource azurerm_subnet_route_table_association "private_subnet_route_table_association" {
  route_table_id = azurerm_route_table.private_route_table.id
  subnet_id = var.private_subnet_id
}

resource azurerm_route "route_all_to_bastion_from_private" {
  resource_group_name = var.main_resource_group_name
  name = "all-to-bastion-from-private"
  address_prefix = "0.0.0.0/0"
  route_table_name = azurerm_route_table.private_route_table.name
  next_hop_type = "VirtualAppliance"
  next_hop_in_ip_address = var.bastion_private_ip_address
}

resource azurerm_route "route_all_to_internet_from_bastion" {
  resource_group_name = var.main_resource_group_name
  name = "all-to-internet-from-bastion"
  address_prefix = "0.0.0.0/0"
  route_table_name = azurerm_route_table.public_route_table.name
  next_hop_type = "Internet"
}
