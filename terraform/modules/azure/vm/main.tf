resource azurerm_linux_virtual_machine "bastion" {
  location = var.location
  name = "azure-bastion"
  resource_group_name = var.main_resource_group_name
  size = "Standard_D2als_v6"
  admin_username = "admin_azure"

  network_interface_ids = [
    azurerm_network_interface.bastion.id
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
    Name = "azure-bastion"
    Role = "bastion"
    Subnet = "public"
  }
}

resource azurerm_network_interface "bastion" {
  location = var.location
  name = "bastion-ni"
  resource_group_name = var.main_resource_group_name

  ip_forwarding_enabled = true

  ip_configuration {
    name = "bastion-ni-ip"
    public_ip_address_id = var.bastion_public_ip_id
    subnet_id = var.public_subnet_id
    private_ip_address_allocation = "Dynamic"
  }
}

resource azurerm_network_interface "workers" {
  count = 2

  location = var.location
  name = "azure-worker-${count.index}-ni"
  resource_group_name = var.main_resource_group_name

  ip_configuration {
    name = "worker-${count.index}-ni-ip"
    subnet_id = var.private_subnet_id
    private_ip_address_allocation = "Dynamic"
  }
}

resource azurerm_linux_virtual_machine "workers" {
  count = 2

  location = var.location
  name = "azure-worker-${count.index}"
  resource_group_name = var.main_resource_group_name
  size = "Standard_D2als_v6"
  admin_username = "admin_azure"

  network_interface_ids = [
    azurerm_network_interface.workers[count.index].id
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
    disk_size_gb = 32
  }

  admin_ssh_key {
    username = "admin_azure"
    public_key = var.public_key
  }

  tags = {
    Name = "azure-worker-${count.index}"
    Role = "worker"
    Subnet = "private"
  }
}
