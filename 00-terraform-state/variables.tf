variable "subscription_id" {
  type = string
}

variable "location" {
  type    = string
  default = "eastus"
}

variable "workload_resource_group_name" {
  description = "Existing resource group for the lab network and workloads"
  type        = string
  default     = "rg-packer-build"
}

variable "vnet_name" {
  type    = string
  default = "vnet-packer-build"
}

variable "vnet_address_space" {
  type    = list(string)
  default = ["10.60.0.0/16"]
}

variable "packer_subnet_name" {
  type    = string
  default = "snet-packer-build"
}

variable "packer_subnet_address_prefix" {
  type    = string
  default = "10.60.1.0/24"
}

variable "state_resource_group_name" {
  type    = string
  default = "rg-terraform-state"
}

variable "principal_object_id" {
  description = "Object ID of the Azure identity used by the pipeline"
  type        = string
}
