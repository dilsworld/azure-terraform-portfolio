# outputs.tf
output "vm_name" {
  value = azurerm_linux_virtual_machine.vm.name
}

output "vault_name" {
  value = azurerm_recovery_services_vault.vault.name
}

output "resource_group" {
  value = azurerm_resource_group.rg.name
}
