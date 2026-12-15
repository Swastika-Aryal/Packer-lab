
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

  # Copy server certificate
  provisioner "file" {
    source      = "files/server.crt"
    destination = "/tmp/server.crt"
  }

  # Copy server private key
  provisioner "file" {
    source      = "files/server.key"
    destination = "/tmp/server.key"
  }

  # Copy Nginx TLS configuration
  provisioner "file" {
    source      = "files/nginx-tls.conf"
    destination = "/tmp/nginx-tls.conf"
  }

  # Configure TLS inside the image
  provisioner "shell" {
    inline = [
      "sudo mkdir -p /etc/nginx/ssl",
      "sudo install -o root -g root -m 644 /tmp/server.crt /etc/nginx/ssl/server.crt",
      "sudo install -o root -g root -m 600 /tmp/server.key /etc/nginx/ssl/server.key",
      "sudo install -o root -g root -m 644 /tmp/nginx-tls.conf /etc/nginx/sites-available/swastika",
      "sudo rm -f /etc/nginx/sites-enabled/default",
      "sudo ln -sfn /etc/nginx/sites-available/swastika /etc/nginx/sites-enabled/swastika",
      "sudo nginx -t",
      "sudo systemctl enable nginx",
      "sudo systemctl restart nginx",
      "sudo rm -f /tmp/server.crt /tmp/server.key /tmp/nginx-tls.conf"
    ]
  }
}
