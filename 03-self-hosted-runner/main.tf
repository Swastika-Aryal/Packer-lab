data "azurerm_virtual_network" "existing" {
  name                = var.vnet_name
  resource_group_name = var.resource_group_name
}

resource "azurerm_subnet" "runner" {
  name                 = var.subnet_name
  resource_group_name  = var.resource_group_name
  virtual_network_name = data.azurerm_virtual_network.existing.name
  address_prefixes     = [var.subnet_address_prefix]
}

data "azurerm_subnet" "packer" {
  name                 = var.packer_subnet_name
  virtual_network_name = data.azurerm_virtual_network.existing.name
  resource_group_name  = var.resource_group_name
}

resource "azurerm_public_ip" "packer_nat" {
  name                = "${var.resource_group_name}-packer-nat-ip"
  location            = var.location
  resource_group_name = var.resource_group_name

  allocation_method = "Static"
  sku               = "Standard"
}

resource "azurerm_nat_gateway" "packer" {
  name                = "nat-packer-build"
  location            = var.location
  resource_group_name = var.resource_group_name
  sku_name            = "Standard"
}

resource "azurerm_nat_gateway_public_ip_association" "packer" {
  nat_gateway_id       = azurerm_nat_gateway.packer.id
  public_ip_address_id = azurerm_public_ip.packer_nat.id
}

resource "azurerm_subnet_nat_gateway_association" "runner" {
  subnet_id      = azurerm_subnet.runner.id
  nat_gateway_id = azurerm_nat_gateway.packer.id

  depends_on = [azurerm_nat_gateway_public_ip_association.packer]
}

resource "azurerm_subnet_nat_gateway_association" "packer" {
  subnet_id      = data.azurerm_subnet.packer.id
  nat_gateway_id = azurerm_nat_gateway.packer.id

  depends_on = [azurerm_nat_gateway_public_ip_association.packer]
}

resource "azurerm_public_ip" "runner" {
  name                = "${var.runner_vm_name}-public-ip"
  location            = var.location
  resource_group_name = var.resource_group_name

  allocation_method = "Static"
  sku               = "Standard"
}

resource "azurerm_network_security_group" "runner" {
  name                = "${var.runner_vm_name}-nsg"
  location            = var.location
  resource_group_name = var.resource_group_name
}

resource "azurerm_network_interface" "runner" {
  name                = "${var.runner_vm_name}-nic"
  location            = var.location
  resource_group_name = var.resource_group_name

  ip_configuration {
    name                          = "internal"
    subnet_id                     = azurerm_subnet.runner.id
    private_ip_address_allocation = "Dynamic"
    public_ip_address_id          = azurerm_public_ip.runner.id
  }
}

resource "azurerm_network_interface_security_group_association" "runner" {
  network_interface_id      = azurerm_network_interface.runner.id
  network_security_group_id = azurerm_network_security_group.runner.id
}

resource "azurerm_linux_virtual_machine" "runner" {
  name                = var.runner_vm_name
  location            = var.location
  resource_group_name = var.resource_group_name
  size                = var.runner_vm_size

  admin_username                  = var.admin_username
  disable_password_authentication = true
  network_interface_ids           = [azurerm_network_interface.runner.id]

  admin_ssh_key {
    username   = var.admin_username
    public_key = file(var.ssh_public_key_path)
  }

  os_disk {
    name                 = "${var.runner_vm_name}-osdisk"
    caching              = "ReadWrite"
    storage_account_type = "Standard_LRS"
  }

  source_image_reference {
    publisher = "Canonical"
    offer     = "ubuntu-24_04-lts"
    sku       = "server"
    version   = "latest"
  }

  custom_data = base64encode(templatefile("${path.module}/cloud-init.tftpl", {
    github_pat_base64 = base64encode(var.github_pat)
    github_owner      = var.github_owner
    github_repository = var.github_repository
    runner_name       = var.runner_vm_name
    runner_labels     = var.github_runner_labels
  }))
}
