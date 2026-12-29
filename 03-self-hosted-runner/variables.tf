variable "subscription_id" {
  type = string
}

variable "location" {
  type    = string
  default = "eastus"
}

variable "resource_group_name" {
  type    = string
  default = "rg-packer-build"
}

variable "vnet_name" {
  type    = string
  default = "vnet-packer-build"
}

variable "subnet_name" {
  type    = string
  default = "snet-runner"
}

variable "packer_subnet_name" {
  type    = string
  default = "snet-packer-build"
}

variable "subnet_address_prefix" {
  type    = string
  default = "10.60.2.0/24"
}

variable "runner_vm_name" {
  type    = string
  default = "vm-gh-runner"
}

variable "runner_vm_size" {
  type    = string
  default = "Standard_B2s"
}

variable "admin_username" {
  type    = string
  default = "azureuser"
}

variable "ssh_public_key_path" {
  type = string
}

variable "github_owner" {
  type    = string
  default = "Swastika-Aryal"
}

variable "github_repository" {
  type    = string
  default = "Packer-lab"
}

variable "github_runner_labels" {
  type    = string
  default = "packer-private"
}

variable "github_pat" {
  type      = string
  sensitive = true
}
