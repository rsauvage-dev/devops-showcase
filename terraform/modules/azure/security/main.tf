resource azurerm_network_security_group "bastion" {
  resource_group_name = var.main_resource_group_name
  location = var.location
  name = "bastion-nsg"
}

resource azurerm_network_security_rule "allow_ssh_to_bastion_from_home" {
  resource_group_name = var.main_resource_group_name
  name = "allow_ssh_to_bastion_from_home"
  network_security_group_name = azurerm_network_security_group.bastion.name
  access = "Allow"
  direction = "Inbound"
  protocol = "Tcp"
  source_address_prefix = var.home_ip
  source_port_range = "*"
  destination_address_prefix = var.bastion_private_ip_address
  destination_port_range = "22"
  priority = 100
}

resource azurerm_network_security_rule "allow_wireguard_to_bastion_from_aws_bastion" {
  resource_group_name = var.main_resource_group_name
  name = "allow_wg_to_bstn_from_aws_bstn"
  network_security_group_name = azurerm_network_security_group.bastion.name
  access = "Allow"
  direction = "Inbound"
  protocol = "Tcp"
  source_address_prefix = var.aws_bastion_ip
  source_port_range = "*"
  destination_address_prefix = var.bastion_private_ip_address
  destination_port_range = "51820"
  priority = 101
}

resource azurerm_network_security_rule "allow_wireguard_to_bastion_from_gcp_bastion" {
  resource_group_name = var.main_resource_group_name
  name = "allow_wg_to_bstn_from_gcp_bstn"
  network_security_group_name = azurerm_network_security_group.bastion.name
  access = "Allow"
  direction = "Inbound"
  protocol = "Tcp"
  source_address_prefix = var.gcp_bastion_ip
  source_port_range = "*"
  destination_address_prefix = var.bastion_private_ip_address
  destination_port_range = "51820"
  priority = 102
}

resource azurerm_network_security_rule "allow_all_to_everywhere_from_private" {
  resource_group_name = var.main_resource_group_name
  name = "allow_all_to_ew_from_private"
  network_security_group_name = azurerm_network_security_group.bastion.name
  access = "Allow"
  direction = "Inbound"
  protocol = "*"
  source_address_prefix = var.private_subnet_address_prefix
  source_port_range = "*"
  destination_address_prefix = "*"
  destination_port_range = "*"
  priority = 103
}

resource azurerm_network_security_rule "allow_all_from_bastion_to_everywhere" {
  resource_group_name = var.main_resource_group_name
  name = "allow_all_from_bstn_to_ew"
  network_security_group_name = azurerm_network_security_group.bastion.name
  access = "Allow"
  direction = "Outbound"
  protocol = "*"
  source_address_prefix = var.bastion_private_ip_address
  source_port_range = "*"
  destination_address_prefix = "*"
  destination_port_range = "*"
  priority = 100
}

resource azurerm_network_security_rule "allow_all_from_aws_private_to_private" {
  resource_group_name = var.main_resource_group_name
  name = "allow_all_from_aws_prvt_to_prvt"
  network_security_group_name = azurerm_network_security_group.bastion.name
  access = "Allow"
  direction = "Outbound"
  protocol = "*"
  source_address_prefix = var.aws_private_subnet_address_prefix
  source_port_range = "*"
  destination_address_prefix = var.private_subnet_address_prefix
  destination_port_range = "*"
  priority = 101
}

resource azurerm_network_security_rule "allow_all_from_gcp_private_to_private" {
  resource_group_name = var.main_resource_group_name
  name = "allow_all_from_gcp_prvt_to_prvt"
  network_security_group_name = azurerm_network_security_group.bastion.name
  access = "Allow"
  direction = "Outbound"
  protocol = "*"
  source_address_prefix = var.gcp_private_subnet_address_prefix
  source_port_range = "*"
  destination_address_prefix = var.private_subnet_address_prefix
  destination_port_range = "*"
  priority = 102
}

resource azurerm_network_interface_security_group_association "bastion" {
  network_security_group_id = azurerm_network_security_group.bastion.id
  network_interface_id = var.bastion_network_interface_id
}

locals {
  private_subnets = toset([var.private_subnet_address_prefix, var.aws_private_subnet_address_prefix, var.gcp_private_subnet_address_prefix])
}

resource azurerm_network_security_group "workers" {
  count = 1
  resource_group_name = var.main_resource_group_name
  location = var.location
  name = "workers-${count.index}-nsg"

  security_rule {
    name = "allow-ssh-to-workers-from-bstn"
    access = "Allow"
    direction = "Inbound"
    protocol = "Tcp"
    source_address_prefix = var.bastion_private_ip_address
    source_port_range = "*"
    destination_address_prefix = var.workers_private_ip_addresses[count.index]
    destination_port_range = "22"
    priority = 100
  }

  security_rule {
    name = "allow-10250-to-wrkrs-from-prvt"
    access = "Allow"
    direction = "Inbound"
    protocol = "Tcp"
    source_address_prefixes = local.private_subnets
    source_port_range = "*"
    destination_address_prefix = var.workers_private_ip_addresses[count.index]
    destination_port_range = "10250"
    priority = 101
  }

  security_rule {
    name = "allow-8472-to-wrkrs-from-prvt"
    access = "Allow"
    direction = "Inbound"
    protocol = "Udp"
    source_address_prefixes = local.private_subnets
    source_port_range = "*"
    destination_address_prefix = var.workers_private_ip_addresses[count.index]
    destination_port_range = "8472"
    priority = 102
  }

  security_rule {
    name = "allow-4240-to-wrkrs-from-prvt"
    access = "Allow"
    direction = "Inbound"
    protocol = "Tcp"
    source_address_prefixes = local.private_subnets
    source_port_range = "*"
    destination_address_prefix = var.workers_private_ip_addresses[count.index]
    destination_port_range = "4240"
    priority = 103
  }

  security_rule {
    name = "allow-4244-to-wrkrs-from-prvt"
    access = "Allow"
    direction = "Inbound"
    protocol = "Tcp"
    source_address_prefixes = local.private_subnets
    source_port_range = "*"
    destination_address_prefix = var.workers_private_ip_addresses[count.index]
    destination_port_range = "4244"
    priority = 104
  }

  security_rule {
    name = "allow-4245-to-wrkrs-from-prvt"
    access = "Allow"
    direction = "Inbound"
    protocol = "Icmp"
    source_address_prefixes = local.private_subnets
    source_port_range = "*"
    destination_address_prefix = var.workers_private_ip_addresses[count.index]
    destination_port_range = "*"
    priority = 105
  }

  security_rule {
    name = "allow-all-to-wrkrs-from-pods"
    access = "Allow"
    direction = "Inbound"
    protocol = "*"
    source_address_prefix = "1.0.1.0/24"
    source_port_range = "*"
    destination_address_prefix = var.workers_private_ip_addresses[count.index]
    destination_port_range = "*"
    priority = 106
  }

  security_rule {
    name = "allow-all-from-wrkrs-to-ew"
    access = "Allow"
    direction = "Outbound"
    protocol = "*"
    source_address_prefix = var.workers_private_ip_addresses[count.index]
    source_port_range = "*"
    destination_address_prefix = "*"
    destination_port_range = "*"
    priority = 100
  }
}

resource azurerm_network_interface_security_group_association "workers" {
  count = 1
  network_security_group_id = azurerm_network_security_group.workers[count.index].id
  network_interface_id = var.workers_network_interfaces_ids[count.index]
}
