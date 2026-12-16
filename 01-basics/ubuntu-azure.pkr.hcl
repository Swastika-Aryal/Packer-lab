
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

  # Reuse existing Azure network
  virtual_network_name                = "vnet-packer-build"
  virtual_network_subnet_name         = "snet-packer-build"
  virtual_network_resource_group_name = "rg-packer-build"

  private_virtual_network_with_public_ip = true

  ssh_username = "packer"
}

build {
  name = "ubuntu-nginx-tls-image"

  sources = [
    "source.azure-arm.ubuntu"
  ]

  # Install Nginx and create the website
  provisioner "shell" {
    script = "scripts/install-nginx.sh"

    execute_command = "chmod +x {{ .Path }}; sudo /bin/bash {{ .Path }}"
  }

  # Copy Nginx TLS configuration
  provisioner "file" {
    source      = "files/nginx-tls.conf"
    destination = "/tmp/nginx-tls.conf"
  }

  provisioner "file" {
    source      = "scripts/generate-certs.sh"
    destination = "/tmp/generate-certs.sh"
  }


  # Configure TLS inside the image

  # Install Nginx TLS configuration and prepare certificate script

  # Install Nginx configuration and permanently store certificate script
  provisioner "shell" {
    inline = [
      "sudo mkdir -p /etc/nginx/ssl",
      "sudo mkdir -p /usr/local/sbin",
      "sudo install -o root -g root -m 644 /tmp/nginx-tls.conf /etc/nginx/sites-available/swastika",
      "sudo install -o root -g root -m 755 /tmp/generate-certs.sh /usr/local/sbin/generate-certs.sh",
      "sudo rm -f /etc/nginx/sites-enabled/default",
      "sudo rm -f /etc/nginx/sites-enabled/swastika",
      "sudo systemctl disable nginx",
      "sudo rm -f /tmp/nginx-tls.conf /tmp/generate-certs.sh"
    ]
  }


}
