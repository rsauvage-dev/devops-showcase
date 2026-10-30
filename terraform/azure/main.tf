terraform {
  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "=5.0.0"
    }
  }
}

provider "azurerm" {
  features {}
  resource_provider_registrations = "core"
}

locals {
  location = "Sweden Central"
}

resource azurerm_resource_group "main_resource_group" {
  location = local.location
  name = "main-resource-group"
}

resource azurerm_virtual_network "virtual_network" {
  location = local.location
  name = "public-network"
  resource_group_name = azurerm_resource_group.main_resource_group.name
  address_space = ["10.0.0.0/27"]
}

resource azurerm_subnet "public_subnet" {
  resource_group_name = azurerm_resource_group.main_resource_group.name
  name = "public-subnet"
  virtual_network_name = azurerm_virtual_network.virtual_network.name

  address_prefixes = ["10.0.0.16/28"]
}

resource azurerm_network_security_group "bastion_nsg" {
  resource_group_name = azurerm_resource_group.main_resource_group.name
  location = local.location
  name = "bastion-nsg"

  security_rule {
    access = "Allow"
    direction = "Inbound"
    name = "test-rule"
    protocol = "Tcp"
    source_address_prefix = "*"
    source_port_range = "*"
    destination_address_prefix = "*"
    destination_port_range = "22"
    priority = 100
  }
}

resource azurerm_subnet_network_security_group_association "test_a" {
  subnet_id = azurerm_subnet.public_subnet.id
  network_security_group_id = azurerm_network_security_group.bastion_nsg.id
}

resource azurerm_subnet "private_subnet" {
  resource_group_name = azurerm_resource_group.main_resource_group.name
  name = "private-subnet"
  virtual_network_name = azurerm_virtual_network.virtual_network.name
  address_prefixes = ["10.0.0.0/28"]
}

resource azurerm_public_ip "bastion_public_ip" {
  location = local.location
  allocation_method = "Static"
  name = "bastion-public-ip"
  resource_group_name = azurerm_resource_group.main_resource_group.name
}

resource azurerm_network_interface "bastion_ni" {
  location = local.location
  name = "front-vm-ni"
  resource_group_name = azurerm_resource_group.main_resource_group.name

  ip_configuration {
    name = "front-vm-ni-ip"
    public_ip_address_id = azurerm_public_ip.bastion_public_ip.id
    subnet_id = azurerm_subnet.public_subnet.id
    private_ip_address_allocation = "Dynamic"
  }
}

resource azurerm_linux_virtual_machine "bastion" {
  location = local.location
  name = "front-server"
  resource_group_name = azurerm_resource_group.main_resource_group.name
  size = "Standard_B2ls_v2"
  admin_username = "admin_azure"

  network_interface_ids = [
    azurerm_network_interface.bastion_ni.id
  ]

  source_image_reference {
    publisher = "Debian"
    offer     = "debian-13"
    sku       = "13-gen2"
    version   = "latest"
  }

  os_disk {
    caching = "None"
    storage_account_type = "Standard_LRS"
  }

  admin_ssh_key {
    username = "admin_azure"
    public_key = var.public_key
  }

  tags = {
    Name = "bastion"
    Role = "bastion"
    Subnet = "public"
  }
}

resource azurerm_network_interface "worker_0_ni" {
  location = local.location
  name = "worker-0-ni"
  resource_group_name = azurerm_resource_group.main_resource_group.name

  ip_configuration {
    name = "worker-0-ni-ip"
    subnet_id = azurerm_subnet.private_subnet.id
    private_ip_address_allocation = "Dynamic"
  }
}

resource azurerm_linux_virtual_machine "worker_0" {
  location = local.location
  name = "worker-0"
  resource_group_name = azurerm_resource_group.main_resource_group.name
  size = "Standard_B2ls_v2"
  admin_username = "admin_azure"

  network_interface_ids = [
    azurerm_network_interface.worker_0_ni.id
  ]

  source_image_reference {
    publisher = "Debian"
    offer     = "debian-13"
    sku       = "13-gen2"
    version   = "latest"
  }

  os_disk {
    caching = "None"
    storage_account_type = "Standard_LRS"
  }

  admin_ssh_key {
    username = "admin_azure"
    public_key = var.public_key
  }

  tags = {
    Name = "bastion"
    Role = "bastion"
    Subnet = "public"
  }
}

output "bastion_ip" {
  value = azurerm_linux_virtual_machine.bastion.public_ip_address
}