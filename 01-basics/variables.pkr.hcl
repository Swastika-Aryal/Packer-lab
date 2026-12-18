variable "resource_group_name" {
  type        = string
  description = "Existing Azure resource group"
}

variable "location" {
  type        = string
  description = "Azure region"
}

variable "managed_image_name" {
  type        = string
  description = "Name of the generated managed image"
}

variable "vm_size" {
  type        = string
  description = "Temporary Packer build VM size"
}

variable "image_publisher" {
  type        = string
  description = "Ubuntu Marketplace publisher"
}

variable "image_offer" {
  type        = string
  description = "Ubuntu Marketplace offer"
}

variable "image_sku" {
  type        = string
  description = "Ubuntu Marketplace SKU"
}

variable "image_version" {
  type        = string
  description = "Ubuntu Marketplace image version"
}

variable "virtual_network_name" {
  type        = string
  description = "Existing Azure virtual network"
}

variable "virtual_network_subnet_name" {
  type        = string
  description = "Existing Azure subnet"
}

variable "private_virtual_network_with_public_ip" {
  type        = bool
  description = "Whether the temporary build VM requires a public IP"
}

variable "ssh_username" {
  type        = string
  description = "SSH username for the temporary build VM"
}
