# Packer-Lab

This repository demonstrates an Azure lab that uses Packer to create a custom Ubuntu 24.04 managed image with Nginx, then uses Terraform to deploy a VM from that image.

## Repository layout

- `00-terraform-state/` - Creates the persistent lab VNet and Packer subnet using local Terraform state.
- `01-basics/` - Packer configuration for the Azure image.
  - `gen_ubuntu.pkr.hcl` - Azure ARM image build and provisioners.
  - `ubuntu-dev.pkrvars.hcl` - Packer values for the lab resources and source image.
  - `variables.pkr.hcl` - Packer variable declarations.
  - `scripts/install-nginx.sh` - installs Nginx and creates the initial website.
  - `scripts/generate-certs.sh` - creates a lab CA and server certificate and configures the TLS site.
  - `files/nginx-tls.conf` - Nginx HTTP-to-HTTPS and TLS configuration.
- `02-terraform/` - Terraform configuration for the Azure VM.
- `03-self-hosted-runner/` - Terraform configuration for a GitHub Actions self-hosted runner in the lab resource group and VNet.
- `certificates/` - generated or sample certificates for the lab.
- `ubuntu-azure.pkr.hcl` - an additional top-level Packer configuration; run/maintain it separately from `01-basics/gen_ubuntu.pkr.hcl`.

The Packer and Terraform configurations use these Azure resources:

| Setting | Configured value |
| --- | --- |
| Resource group | `rg-packer-build` |
| Region | `eastus` |
| Virtual network | `vnet-packer-build` (`10.60.0.0/16`) |
| Packer subnet | `snet-packer-build` (`10.60.1.0/24`) |
| Runner subnet | `snet-runner` (`10.60.2.0/24`) |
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

Before running the workflow, make sure the workload resource group `rg-packer-build` exists and the proposed address ranges do not overlap any existing VNet, VPN, or on-premises network. The first Terraform bootstrap creates `vnet-packer-build` and `snet-packer-build` in that resource group. The runner Terraform creates `snet-runner` in the same VNet.

The Packer build uses Azure CLI authentication. Terraform's AzureRM provider is configured for `subscription_id` from `02-terraform/terraform.tfvars`.

## 1. Run the GitHub Actions workflow

The [Packer and Terraform workflow](.github/workflows/packer-terraform.yml) runs the lab on pushes to the `FLSHP-71-pkr-image` branch. It is the primary deployment path for this repository.

Configure these GitHub repository or environment secrets:

- `AZURE_CLIENT_ID`
- `AZURE_TENANT_ID`
- `AZURE_SUBSCRIPTION_ID`
- `RUNNER_GITHUB_PAT`
- `AZURE_SSH_PUBLIC_KEY`

The workflow uses local Terraform state; it does not initialize or apply a remote backend. The network state is retained between workflow runs with GitHub Actions cache. Runner and application state are passed to cleanup as one-day artifacts; the runner state artifact is encrypted with `RUNNER_GITHUB_PAT`.

The workflow:

1. Applies `00-terraform-state/` to create the persistent VNet and Packer subnet.
2. Deploys the self-hosted runner from `03-self-hosted-runner/`, including its temporary runner subnet in that VNet.
3. Waits for the runner to register and run its connectivity check.
4. Checks whether `img-ubuntu-nginx-generalized` already exists.
5. Builds the Packer image from `01-basics/` if the image does not exist.
6. Deploys `vm-packer-nginx` from `02-terraform/`.
7. Waits five minutes after a successful deployment so you can inspect the resources.
8. Runs a hosted-runner cleanup job that destroys the application VM and temporary runner Terraform resources, even if an earlier deployment job fails.

The cleanup retains the VNet, Packer subnet, and Packer managed image so later workflow runs can reuse them. The temporary runner subnet is deleted; the existing workload resource group is not deleted.

### Workflow flow

```mermaid
flowchart TD
    A[Push to FLSHP-71-pkr-image] --> B[GitHub-hosted bootstrap job]
    B --> C[Create VNet and Packer subnet]
    C --> D[Terraform apply 03-self-hosted-runner]
    D --> E[Register vm-gh-runner]
    E --> F[check-self-hosted-runner workflow]
    F --> G[Build-and-deploy job on vm-gh-runner]
    G --> H{Packer image exists?}
    H -->|No| I[Packer build 01-basics]
    H -->|Yes| J[Skip Packer build]
    I --> K[Upload Packer log]
    K --> L[Terraform apply 02-terraform]
    J --> L
    L --> M[Deploy vm-packer-nginx]
    M --> N[Destroy application VM resources]
    N --> O[Destroy self-hosted runner resources]
```

The workflow selects directories by using `working-directory` in each step, so these steps do not need local `cd` commands:

- Runner Terraform: `03-self-hosted-runner/`
- Packer: `01-basics/`
- Application Terraform: `02-terraform/`

When the workflow's Packer build runs, it:

1. Creates an Azure temporary build VM.
2. Installs Nginx and creates `/var/www/html/index.html`.
3. Copies the Nginx and certificate-generation files into the temporary VM.
4. Stores the Nginx site and certificate-generation script for use after deployment.
5. Generalizes the VM and creates `img-ubuntu-nginx-generalized` in `rg-packer-build`.

The Packer image is built in `eastus`; `location` is declared in the Packer variables file but is commented out in `gen_ubuntu.pkr.hcl`.

## 2. Workflow configuration

The runner deployment uses Terraform defaults and `03-self-hosted-runner/terraform.tfvars`, with the workflow supplying `subscription_id` and the generated runner SSH public-key path. The workflow supplies `RUNNER_GITHUB_PAT` through `TF_VAR_github_pat`.

The Packer deployment uses `01-basics/ubuntu-dev.pkrvars.hcl`. The application VM Terraform deployment uses `02-terraform/terraform.tfvars`, except that the workflow overrides `ssh_public_key_path` with `AZURE_SSH_PUBLIC_KEY` written to a temporary runner file.

Review `02-terraform/terraform.tfvars` and update repository-specific values as needed. Because the workflow supplies the subscription ID and SSH public-key path, the relevant checked-in values can be reviewed rather than replaced for each run:

```hcl
location            = "eastus"
resource_group_name = "rg-packer-build"
image_name          = "img-ubuntu-nginx-generalized"
vm_name             = "vm-packer-nginx"
vm_size             = "Standard_B1s"
admin_username      = "azureuser"
admin_source_ip     = "<your-public-ip>/32"
vnet_name           = "vnet-packer-build"
subnet_name         = "snet-packer-build"
website_hostname    = "swastika.packer.startsml.com"
```

Do not commit real subscription IDs, private keys, PATs, or environment-specific public IPs.

## 3. Runner and VM deployment performed by the workflow

The runner configuration in `03-self-hosted-runner/` uses the existing `rg-packer-build` resource group and the VNet created by the bootstrap. It:

- creates `snet-runner` (`10.60.2.0/24` by default) in `vnet-packer-build`;
- uses the persistent `snet-packer-build` (`10.60.1.0/24`) for the Packer build;
- places the runner VM in `snet-runner`; and
- attaches both subnets to the NAT gateway used by the lab.

The workflow cleanup removes `snet-runner` and the NAT resources, but keeps the VNet and Packer subnet. Confirm that the `10.60.0.0/16` VNet range does not overlap networks connected to your Azure environment.

Create `RUNNER_GITHUB_PAT` as a GitHub PAT with repository administration/runner registration permission (do not commit it). The workflow passes this PAT into runner VM cloud-init; the runner Terraform state is encrypted with this PAT before it is uploaded as a short-lived cleanup artifact.

The runner's `terraform.tfvars` should identify the existing VNet and define the runner subnet, for example:

```hcl
subscription_id      = "<azure-subscription-id>"
location             = "eastus"
resource_group_name  = "rg-packer-build"
vnet_name            = "vnet-packer-build"
subnet_name          = "snet-runner"
packer_subnet_name   = "snet-packer-build"
subnet_address_prefix = "10.60.2.0/24"
ssh_public_key_path  = "C:/path/to/your/id_ed25519.pub"
```

After runner registration and connectivity checks succeed, the workflow's `build-and-deploy` job runs on the self-hosted runner. It checks out the repository and uses `working-directory` to run Packer and Terraform from `01-basics/` and `02-terraform/`.

The application VM is created from the Packer managed image and receives `website_hostname` through cloud-init. After apply, Terraform outputs include the VM name, public IP, Packer image ID, and a website URL. DNS for `swastika.packer.startsml.com` must resolve to the VM public IP; the VM NSG allows HTTP (80) and HTTPS (443), and SSH (22) only from `admin_source_ip`.

Terraform also attaches an empty 4 GiB Standard SSD managed data disk to the application VM. Its size is configurable with `data_disk_size_gb` in `02-terraform/variables.tf`. Cloud-init initializes the disk with LVM, creates an ext4 filesystem, and mounts it at `/mnt/data`. The deployment workflow reports Azure disk size/SKU, block devices, mount status, and filesystem usage in the run log and step summary, and uploads `data-disk-report.txt` as a seven-day workflow artifact. It fails the disk check if the mount or usage report is missing. On the VM, inspect the report with `cat /var/log/disk-usage.txt` or run `df -h /mnt/data`.

For private cross-subnet connectivity tests, run the included script on the runner VM:

```bash
./check-runner-connectivity.sh <packer-private-ip> <port>
```

The Packer and runner subnets are in the same VNet, so connectivity depends on Azure VNet routing and NSG/firewall rules. NAT gateway egress is not a substitute for allowing the required inbound traffic.


## Known configuration notes

- `01-basics/files/nginx-tls.conf` contains the fixed hostname `swastika.packer.startsml.com`.
- `01-basics/gen_ubuntu.pkr.hcl` installs that file as `/etc/nginx/sites-available/packer-site`, while `generate-certs.sh` replaces the placeholder and enables `/etc/nginx/sites-available/swastika`. The repository's top-level `ubuntu-azure.pkr.hcl` installs the file as `swastika`. Review these paths and names so they match before relying on the certificate script as part of an image build.
- The test runner configuration passes the PAT through VM custom data and Terraform state. Use a dedicated, least-privilege token and protect Terraform state. GitHub Actions secrets are not available to VM bootstrap unless a workflow or other trusted automation explicitly retrieves and sends them.
