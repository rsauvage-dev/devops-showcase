######## Virtual network ############
resource azurerm_virtual_network "virtual_network" {
  location = local.location
  name = "main-vnet"
  resource_group_name = azurerm_resource_group.main_resource_group.name
  address_space = ["10.0.0.0/27"]
}

######## Subnets ############
resource azurerm_subnet "private_subnet" {
  resource_group_name = azurerm_resource_group.main_resource_group.name
  name = "private-subnet"
  virtual_network_name = azurerm_virtual_network.virtual_network.name

  address_prefixes = ["10.0.0.0/28"]
}

resource azurerm_subnet "public_subnet" {
  resource_group_name = azurerm_resource_group.main_resource_group.name
  name = "public-subnet"
  virtual_network_name = azurerm_virtual_network.virtual_network.name

  address_prefixes = ["10.0.0.16/28"]
}

######## Routes ############
resource azurerm_route_table "private_route_table" {
  location = local.location
  name = "private-route-table"
  resource_group_name = azurerm_resource_group.main_resource_group.name
}

resource azurerm_subnet_route_table_association "private_subnet_route_table_association" {
  route_table_id = azurerm_route_table.private_route_table.id
  subnet_id = azurerm_subnet.private_subnet.id
}

resource azurerm_route "route_all_to_bastion_from_private" {
  resource_group_name = azurerm_resource_group.main_resource_group.name
  name = "private-route-to-ouside"
  address_prefix = "0.0.0.0/0"
  route_table_name = azurerm_route_table.private_route_table.name
  next_hop_type = "VirtualAppliance"
  next_hop_in_ip_address = azurerm_linux_virtual_machine.bastion.private_ip_address
}

resource azurerm_route "route_all_to_internet_from_public" {
  resource_group_name = azurerm_resource_group.main_resource_group.name
  name = "private-route-to-ouside"
  address_prefix = "0.0.0.0/0"
  route_table_name = azurerm_route_table.private_route_table.name
  next_hop_type = "Internet"
}

######## Security groups ############
resource azurerm_network_security_group "public" {
  resource_group_name = azurerm_resource_group.main_resource_group.name
  location = local.location
  name = "public-nsg"

  security_rule {
    name = "allow-ssh-from-home"
    access = "Allow"
    direction = "Inbound"
    protocol = "Tcp"
    source_address_prefix = var.home_ip
    source_port_range = "*"
    destination_address_prefix = "*"
    destination_port_range = "22"
    priority = 100
  }

  security_rule {
    name = "allow-all-from-private"
    access = "Allow"
    direction = "Inbound"
    protocol = "*"
    source_address_prefixes = azurerm_subnet.private_subnet.address_prefixes
    source_port_range = "*"
    destination_address_prefix = "*"
    destination_port_range = "*"
    priority = 100
  }

  security_rule {
    name = "allow-all-from-private"
    access = "Allow"
    direction = "Outbound"
    protocol = "*"
    source_address_prefix = "*"
    source_port_range = "*"
    destination_address_prefix = "0.0.0.0"
    destination_port_range = "*"
    priority = 100
  }
}

resource azurerm_subnet_network_security_group_association "public" {
  subnet_id = azurerm_subnet.public_subnet.id
  network_security_group_id = azurerm_network_security_group.public.id
}

resource azurerm_network_security_group "private" {
  resource_group_name = azurerm_resource_group.main_resource_group.name
  location = local.location
  name = "private-nsg"

  security_rule {
    name = "allow-ssh-from-bastion"
    access = "Allow"
    direction = "Inbound"
    protocol = "Tcp"
    source_address_prefixes = azurerm_subnet.public_subnet.address_prefixes
    source_port_range = "*"
    destination_address_prefix = "*"
    destination_port_range = "22"
    priority = 100
  }

  security_rule {
    name = "allow-ssh-from-private"
    access = "Allow"
    direction = "Inbound"
    protocol = "*"
    source_address_prefixes = azurerm_subnet.private_subnet.address_prefixes
    source_port_range = "*"
    destination_address_prefix = "*"
    destination_port_range = "*"
    priority = 100
  }

  security_rule {
    name = "allow-ssh-from-private"
    access = "Allow"
    direction = "Outbound"
    protocol = "*"
    source_address_prefixes = azurerm_subnet.private_subnet.address_prefixes
    source_port_range = "*"
    destination_address_prefix = "*"
    destination_port_range = "*"
    priority = 100
  }
}

resource azurerm_subnet_network_security_group_association "private" {
  subnet_id = azurerm_subnet.private_subnet.id
  network_security_group_id = azurerm_network_security_group.private.id
}

resource azurerm_network_security_group "allow_6443" {
  resource_group_name = azurerm_resource_group.main_resource_group.name
  location = local.location
  name = "private-nsg"

  security_rule {
    access = "Allow"
    direction = "Outbound"
    name = "allow-6443"
    protocol = "Tcp"
    source_address_prefixes = azurerm_subnet.private_subnet.address_prefixes
    source_port_range = "*"
    destination_address_prefix = "*"
    destination_port_range = "6443"
    priority = 100
  }
}

resource azurerm_subnet_network_security_group_association "allow_6443_association" {
  subnet_id = azurerm_subnet.private_subnet.id
  network_security_group_id = azurerm_network_security_group.allow_6443.id
}

######## Public IP ############
resource azurerm_public_ip "bastion_public_ip" {
  location = local.location
  allocation_method = "Static"
  name = "bastion-public-ip"
  resource_group_name = azurerm_resource_group.main_resource_group.name
}

######## Interfaces ############
resource azurerm_network_interface "bastion_ni" {
  location = local.location
  name = "bastion-ni"
  resource_group_name = azurerm_resource_group.main_resource_group.name

  ip_configuration {
    name = "bastion-ni-ip"
    public_ip_address_id = azurerm_public_ip.bastion_public_ip.id
    subnet_id = azurerm_subnet.public_subnet.id
    private_ip_address_allocation = "Dynamic"
  }
}
