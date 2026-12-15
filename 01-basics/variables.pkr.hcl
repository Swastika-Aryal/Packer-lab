
variable "resource_group_name" {
  type        = string
  description = "Azure resource group for the Packer lab"
  default     = "rg-packer-build"
}

variable "location" {
  type        = string
  description = "Azure region"
  default     = "eastus"
}

variable "managed_image_name" {
  type        = string
  description = "Name of the custom image"
  default     = "img-ubuntu-nginx-v1"
}

variable "vm_size" {
  type        = string
  description = "Temporary VM size used during image creation"
  default     = "Standard_B1s"
}

variable "image_offer" {
  type    = string
  default = "ubuntu-24_04-lts"
}

variable "image_sku" {
  type    = string
  default = "server"
}
