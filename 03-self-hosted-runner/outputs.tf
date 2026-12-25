output "runner_vm_name" {
  value = azurerm_linux_virtual_machine.runner.name
}

output "runner_public_ip" {
  value = azurerm_public_ip.runner.ip_address
}

output "runner_private_ip" {
  value = azurerm_network_interface.runner.private_ip_address
}

