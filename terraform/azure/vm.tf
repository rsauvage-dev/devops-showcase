resource azurerm_linux_virtual_machine "bastion" {
  location = local.location
  name = "bastion"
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
    Name = "worker-0"
    Role = "worker"
    Subnet = "private"
  }
}
