variable "subscription_id" {
  type = string
}

variable "location" {
  type    = string
  default = "eastus"
}

variable "state_resource_group_name" {
  type    = string
  default = "rg-terraform-state"
}

variable "principal_object_id" {
  description = "Object ID of the Azure identity used by the pipeline"
  type        = string
}
