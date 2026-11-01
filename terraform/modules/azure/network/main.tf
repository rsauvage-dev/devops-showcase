resource azurerm_virtual_network "main" {
  location = var.location
  name = "main-vnet"
  resource_group_name = var.main_resource_group_name
  address_space = ["10.0.0.32/27"]
}

resource azurerm_subnet "private" {
  resource_group_name = var.main_resource_group_name
  name = "private-subnet"
  virtual_network_name = azurerm_virtual_network.main.name

  address_prefixes = ["10.0.0.32/28"]
}

resource azurerm_subnet "public" {
  resource_group_name = var.main_resource_group_name
  name = "public-subnet"
  virtual_network_name = azurerm_virtual_network.main.name

  address_prefixes = ["10.0.0.48/28"]
}

resource azurerm_public_ip "bastion_public_ip" {
  location = var.location
  allocation_method = "Static"
  name = "bastion-public-ip"
  resource_group_name = var.main_resource_group_name
}