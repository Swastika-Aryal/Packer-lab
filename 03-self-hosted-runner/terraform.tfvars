subscription_id       = "89d4fdd2-c376-4dc8-a461-fd467b017bcc"
location              = "eastus"
resource_group_name   = "rg-packer-build"
vnet_name             = "vnet-packer-build"
subnet_name           = "snet-runner"
packer_subnet_name    = "snet-packer-build"
subnet_address_prefix = "10.60.2.0/24"

runner_vm_name = "vm-gh-runner"
runner_vm_size = "Standard_B2s"

admin_username      = "azureuser"
ssh_public_key_path = "C:/Users/user/.ssh/id_ed25519.pub"

github_owner         = "Swastika-Aryal"
github_repository    = "Packer-lab"
github_runner_labels = "packer-private"
