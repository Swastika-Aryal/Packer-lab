resource_group_name = "rg-packer-build"
location            = "eastus"

managed_image_name = "img-ubuntu-nginx-generalized"

vm_size = "Standard_B1s"

image_publisher = "Canonical"
image_offer     = "ubuntu-24_04-lts"
image_sku       = "server"
image_version   = "latest"

virtual_network_name                   = "vnet-packer-build"
virtual_network_subnet_name            = "snet-packer-build"
private_virtual_network_with_public_ip = false

ssh_username = "packer"

