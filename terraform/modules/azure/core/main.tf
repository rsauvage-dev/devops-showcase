locals {
  location = "Sweden Central"
}

resource azurerm_resource_group "main_resource_group" {
  location = local.location
  name = "main-rg"
}