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
  name = "main-rg"
}
