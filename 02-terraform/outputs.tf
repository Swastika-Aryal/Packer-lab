output "vm_name" {
  value = azurerm_linux_virtual_machine.vm.name
}

output "vm_public_ip" {
  value = azurerm_public_ip.vm_ip.ip_address
}

output "website_url" {
  value = "http://${azurerm_public_ip.vm_ip.ip_address}"
}

output "packer_image_id" {
  value = data.azurerm_image.packer_image.id
}
