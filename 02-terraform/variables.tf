
variable "subscription_id" {
  description = "Azure subscription ID"
  type        = string
}

variable "location" {
  description = "Azure region"
  type        = string
  default     = "eastus"
}

variable "resource_group_name" {
  description = "Existing resource group"
  type        = string
  default     = "rg-packer-build"
}

variable "image_name" {
  description = "Managed image created by Packer"
  type        = string
}

variable "vm_name" {
  description = "Name of the VM to create"
  type        = string
  default     = "vm-packer-nginx"
}

variable "vm_size" {
  description = "Azure VM size"
  type        = string
  default     = "Standard_B1s"
}

variable "data_disk_size_gb" {
  description = "Size of the VM's LVM data disk in GiB"
  type        = number
  default     = 4
}

variable "admin_username" {
  description = "Linux VM administrator username"
  type        = string
  default     = "azureuser"
}

variable "ssh_public_key_path" {
  description = "Path to your SSH public key"
  type        = string
}

variable "admin_source_ip" {
  description = "Your public IP address with /32 for SSH access"
  type        = string
}

variable "vnet_name" {
  description = "Existing virtual network"
  type        = string
  default     = "vnet-packer-build"
}

variable "subnet_name" {
  description = "Existing subnet"
  type        = string
  default     = "snet-packer-build"
}

variable "website_hostname" {
  type = string
}