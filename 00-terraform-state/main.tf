resource "random_string" "state_suffix" {
  length  = 8
  upper   = false
  special = false
}

resource "azurerm_resource_group" "state" {
  name     = var.state_resource_group_name
  location = var.location
}

data "azurerm_resource_group" "workload" {
  name = var.workload_resource_group_name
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

resource "azurerm_storage_account" "state" {
  name                      = "packerlabtf${random_string.state_suffix.result}"
  resource_group_name       = azurerm_resource_group.state.name
  location                  = azurerm_resource_group.state.location
  account_kind              = "StorageV2"
  account_tier              = "Standard"
  account_replication_type  = "LRS"
  min_tls_version           = "TLS1_2"
  shared_access_key_enabled = false

  blob_properties {
    delete_retention_policy {
      days = 7
    }
  }

  depends_on = [azurerm_resource_group.state]
}

resource "azurerm_storage_container" "state" {
  name                  = "tfstate"
  storage_account_id    = azurerm_storage_account.state.id
  container_access_type = "private"

  depends_on = [azurerm_role_assignment.state_blob_contributor]
}

resource "azurerm_role_assignment" "state_blob_contributor" {
  scope                = azurerm_storage_account.state.id
  role_definition_name = "Storage Blob Data Contributor"
  principal_id         = var.principal_object_id
}
