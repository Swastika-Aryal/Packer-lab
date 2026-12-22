# Packer-Lab

This repository demonstrates an Azure lab that uses Packer to create a custom Ubuntu 24.04 managed image with Nginx, then uses Terraform to deploy a VM from that image.

## Repository layout

- `01-basics/` - Packer configuration for the Azure image.
  - `gen_ubuntu.pkr.hcl` - Azure ARM image build and provisioners.
  - `ubuntu-dev.pkrvars.hcl` - Packer values for the lab resources and source image.
  - `variables.pkr.hcl` - Packer variable declarations.
  - `scripts/install-nginx.sh` - installs Nginx and creates the initial website.
  - `scripts/generate-certs.sh` - creates a lab CA and server certificate and configures the TLS site.
  - `files/nginx-tls.conf` - Nginx HTTP-to-HTTPS and TLS configuration.
- `02-terraform/` - Terraform configuration for the Azure VM.
- `certificates/` - generated or sample certificates for the lab.
- `ubuntu-azure.pkr.hcl` - an additional top-level Packer configuration; run/maintain it separately from `01-basics/gen_ubuntu.pkr.hcl`.

The Packer and Terraform configurations use these Azure resources:

| Setting | Configured value |
| --- | --- |
| Resource group | `rg-packer-build` |
| Region | `eastus` |
| Virtual network | `vnet-packer-build` |
| Subnet | `snet-packer-build` |
| Packer managed image | `img-ubuntu-nginx-generalized` |
| Terraform VM | `vm-packer-nginx` |
| VM size | `Standard_B1s` |
| Website hostname | `swastika.packer.startsml.com` |

## Prerequisites

Install and configure:

- Azure CLI
- Packer
- Terraform 1.5 or later
- An Azure subscription and permission to create/manage resources in it
- An SSH key pair

Sign in and select the target subscription:

```powershell
az login
az account set --subscription "<subscription-id>"
```

Before running the lab, make sure the resource group, virtual network, and subnet in `rg-packer-build`, `vnet-packer-build`, and `snet-packer-build` already exist, unless you provision them separately.

The Packer build uses Azure CLI authentication. Terraform's AzureRM provider is configured for `subscription_id` from `02-terraform/terraform.tfvars`.

## 1. Build the Packer image

From the repository root:

```powershell
cd 01-basics
packer init gen_ubuntu.pkr.hcl
packer validate -var-file="ubuntu-dev.pkrvars.hcl" gen_ubuntu.pkr.hcl
packer build -var-file="ubuntu-dev.pkrvars.hcl" gen_ubuntu.pkr.hcl
```

The build:

1. Creates an Azure temporary build VM.
2. Installs Nginx and creates `/var/www/html/index.html`.
3. Copies the Nginx and certificate-generation files into the temporary VM.
4. Stores the Nginx site and certificate-generation script for use after deployment.
5. Generalizes the VM and creates `img-ubuntu-nginx-generalized` in `rg-packer-build`.

The Packer image is built in `eastus`; `location` is declared in the Packer variables file but is commented out in `gen_ubuntu.pkr.hcl`.

## 2. Configure Terraform

Create or update `02-terraform/terraform.tfvars` for your environment. At minimum, replace environment-specific values such as the subscription ID, SSH public-key path, and `/32` source IP. For example:

```hcl
subscription_id     = "<azure-subscription-id>"
location            = "eastus"
resource_group_name = "rg-packer-build"
image_name          = "img-ubuntu-nginx-generalized"
vm_name             = "vm-packer-nginx"
vm_size             = "Standard_B1s"
admin_username      = "azureuser"
ssh_public_key_path = "C:/path/to/your/id_ed25519.pub"
admin_source_ip     = "<your-public-ip>/32"
vnet_name           = "vnet-packer-build"
subnet_name         = "snet-packer-build"
website_hostname    = "swastika.packer.startsml.com"
```

Do not commit real subscription IDs, private keys, or environment-specific public IPs.

### Terraform SSH private-key configuration

`02-terraform/main.tf` currently references `var.ssh_private_key_path` for the optional SSH connection block, but `ssh_private_key_path` is not declared in `02-terraform/variables.tf` or `terraform.tfvars`. Add the matching variable and value before applying if the connection block is used:

```hcl
# variables.tf
variable "ssh_private_key_path" {
  description = "Path to your SSH private key"
  type        = string
}
```

```hcl
# terraform.tfvars
ssh_private_key_path = "C:/path/to/your/id_ed25519"
```

## 3. Deploy the VM

The VM is created from the Packer managed image and receives `website_hostname` through cloud-init. The included certificate script generates certificates and configures Nginx for the requested hostname.

```powershell
cd ../02-terraform
terraform init
terraform validate
terraform plan -var-file="terraform.tfvars"
terraform apply -var-file="terraform.tfvars"
```

After apply, Terraform outputs the VM name, public IP, Packer image ID, and a website URL. DNS for `swastika.packer.startsml.com` must resolve to the VM public IP; the VM NSG allows HTTP (80) and HTTPS (443), and SSH (22) only from `admin_source_ip`.

## Cleanup

Remove the Terraform VM resources:

```powershell
cd 02-terraform
terraform destroy -var-file="terraform.tfvars"
```

To remove the Packer managed image and/or supporting Azure resources, delete them explicitly in Azure. Review Azure resources carefully before deleting them because the resource group may contain resources outside this lab.

## TLS behavior

The VM certificate script creates a lab root CA and a server certificate signed by that CA. The generated CA is a private lab CA, so clients will report an untrusted certificate unless the CA certificate is imported into their trust store. It is not intended for public trust or production use.

## Known configuration notes

- `01-basics/files/nginx-tls.conf` contains the fixed hostname `swastika.packer.startsml.com`.
- `01-basics/gen_ubuntu.pkr.hcl` installs that file as `/etc/nginx/sites-available/packer-site`, while `generate-certs.sh` replaces the placeholder and enables `/etc/nginx/sites-available/swastika`. The repository's top-level `ubuntu-azure.pkr.hcl` installs the file as `swastika`. Review these paths and names so they match before relying on the certificate script as part of an image build.
- `02-terraform/outputs.tf` has a hard-coded `https://swastika.packer.startsml.com` output and should be updated to derive the value from `var.website_hostname` if you use a different hostname.
- `02-terraform/main.tf` references `ssh_private_key_path`, which is not currently declared in `variables.tf`; resolve that mismatch as described above.
