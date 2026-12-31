data "azurerm_resource_group" "workload" {
  name = var.workload_resource_group_name
}

removed {
  from = random_string.state_suffix

  lifecycle {
    destroy = false
  }
}

removed {
  from = azurerm_resource_group.state

  lifecycle {
    destroy = false
  }
}

removed {
  from = azurerm_role_assignment.state_blob_contributor

  lifecycle {
    destroy = false
  }
}

removed {
  from = azurerm_storage_container.state

  lifecycle {
    destroy = false
  }
}

removed {
  from = azurerm_storage_account.state

  lifecycle {
    destroy = false
  }
}

resource "azurerm_virtual_network" "workload" {
  name                = var.vnet_name
  location            = var.location
  resource_group_name = data.azurerm_resource_group.workload.name
  address_space       = var.vnet_address_space
}

resource "azurerm_subnet" "packer" {
  name                 = var.packer_subnet_name
  resource_group_name  = data.azurerm_resource_group.workload.name
  virtual_network_name = azurerm_virtual_network.workload.name
  address_prefixes     = [var.packer_subnet_address_prefix]
}
