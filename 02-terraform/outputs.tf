output "vm_name" {
  value = azurerm_linux_virtual_machine.vm.name
}

output "vm_public_ip" {
  value = azurerm_public_ip.vm_ip.ip_address
}

output "website_url" {
  value = "https://${var.website_hostname}"
}

output "packer_image_id" {
  value = data.azurerm_image.packer_image.id
}

output "subscription_id" {
  value = var.subscription_id
}

output "resource_group_name" {
  value = var.resource_group_name
}

output "location" {
  value = var.location
}

output "vnet_name" {
  value = var.vnet_name
}

output "packer_subnet_name" {
  value = var.subnet_name
}
