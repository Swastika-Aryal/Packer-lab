subscription_id      = "89d4fdd2-c376-4dc8-a461-fd467b017bcc"

location             = "eastus"
resource_group_name  = "rg-packer-build"

# Use the exact managed image name from Packer
image_name           = "img-ubuntu-nginx-v1"

vm_name              = "vm-packer-nginx"
vm_size              = "Standard_B1s"

admin_username       = "azureuser"

# Windows PowerShell path to your public SSH key
ssh_public_key_path = "C:/Users/user/.ssh/id_ed25519.pub"

# Your public IP followed by /32
admin_source_ip      = "27.34.65.240/32"

vnet_name            = "vnet-packer-build"
subnet_name          = "snet-packer-build"
