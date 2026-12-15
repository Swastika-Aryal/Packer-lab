
packer {
  required_plugins {
    azure = {
      source  = "github.com/hashicorp/azure"
      version = "~> 2"
    }
  }
}

source "azure-arm" "ubuntu" {
  use_azure_cli_auth = true

  build_resource_group_name = "rg-packer-build"

  vm_size = var.vm_size

  os_type         = "Linux"
  image_publisher = "Canonical"
  image_offer     = var.image_offer
  image_sku       = var.image_sku
  image_version   = "latest"


  managed_image_resource_group_name = "rg-packer-build"
  managed_image_name                = var.managed_image_name

  # Reuse existing Azure VNet and subnet
  virtual_network_name                   = "vnet-packer-build"
  virtual_network_subnet_name            = "snet-packer-build"
  virtual_network_resource_group_name    = "rg-packer-build"
  private_virtual_network_with_public_ip = true

  ssh_username = "packer"
}

build {
  name = "ubuntu-nginx-image"

  sources = [
    "source.azure-arm.ubuntu"
  ]

  provisioner "shell" {
    script = "scripts/install-nginx.sh"

    execute_command = "chmod +x {{ .Path }}; sudo /bin/bash {{ .Path }}"
  }
}
