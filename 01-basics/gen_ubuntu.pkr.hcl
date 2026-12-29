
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
  communicator       = "ssh"
  ssh_timeout        = "20m"

  # Reuse the existing Azure resource group
  build_resource_group_name = var.resource_group_name

  vm_size = var.vm_size

  # Ubuntu Marketplace image
  os_type         = "Linux"
  image_publisher = var.image_publisher
  image_offer     = var.image_offer
  image_sku       = var.image_sku
  image_version   = var.image_version

  # Output managed image
  managed_image_resource_group_name = var.resource_group_name
  managed_image_name                = var.managed_image_name

  # Reuse existing virtual network
  virtual_network_name                = var.virtual_network_name
  virtual_network_subnet_name         = var.virtual_network_subnet_name
  virtual_network_resource_group_name = var.resource_group_name

  # No public IP is attached to the temporary build VM.
  private_virtual_network_with_public_ip = var.private_virtual_network_with_public_ip

  ssh_username = var.ssh_username
}

build {
  name = "ubuntu-nginx-image"

  sources = [
    "source.azure-arm.ubuntu"
  ]

  post-processor "manifest" {
    output     = "packer-manifest.json"
    strip_path = true
  }

  # Step 1: Install Nginx and create the website
  provisioner "shell" {
    script = "scripts/install-nginx.sh"

    execute_command = "chmod +x {{ .Path }}; sudo /bin/bash {{ .Path }}"
  }

  # Step 2: Upload the generic Nginx TLS configuration
  provisioner "file" {
    source      = "files/nginx-tls.conf"
    destination = "/tmp/nginx-tls.conf"
  }

  # Step 3: Upload the certificate-generation script
  provisioner "file" {
    source      = "scripts/generate-certs.sh"
    destination = "/tmp/generate-certs.sh"
  }

  # Step 4: Install configuration and script in permanent locations
  provisioner "shell" {
    inline = [
      "set -eux",

      "sudo mkdir -p /etc/nginx/ssl",
      "sudo mkdir -p /usr/local/sbin",

      "sudo install -o root -g root -m 644 /tmp/nginx-tls.conf /etc/nginx/sites-available/packer-site",

      "sudo install -o root -g root -m 755 /tmp/generate-certs.sh /usr/local/sbin/generate-certs.sh",

      # Remove Ubuntu's default website
      "sudo rm -f /etc/nginx/sites-enabled/default",

      # Ensure the custom site is not activated before certificates exist
      "sudo rm -f /etc/nginx/sites-enabled/packer-site",

      # Keep Nginx stopped until Terraform supplies the hostname
      "sudo systemctl disable --now nginx",

      # Remove temporary uploaded files
      "sudo rm -f /tmp/nginx-tls.conf /tmp/generate-certs.sh",

      # Verify required files exist
      "test -f /etc/nginx/sites-available/packer-site",
      "test -x /usr/local/sbin/generate-certs.sh",
      "test -f /var/www/html/index.html"
    ]
  }

  # Step 5: Validate the certificate script syntax
  provisioner "shell" {
    inline = [
      "sudo bash -n /usr/local/sbin/generate-certs.sh"
    ]
  }

  # Step 6: Generalize the temporary Azure build VM
  provisioner "shell" {
    execute_command = "chmod +x {{ .Path }}; {{ .Vars }} sudo -E sh '{{ .Path }}'"

    inline = [
      "/usr/sbin/waagent -force -deprovision+user && export HISTSIZE=0 && sync"
    ]

    inline_shebang = "/bin/sh -x"
  }
}
