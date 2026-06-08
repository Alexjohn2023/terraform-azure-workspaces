output "vm_name"        { value = azurerm_linux_virtual_machine.vm.name }
output "vm_size"        { value = azurerm_linux_virtual_machine.vm.size }
output "public_ip"      { value = azurerm_public_ip.pip.ip_address }
output "resource_group" { value = azurerm_resource_group.rg.name }
output "workspace"      { value = terraform.workspace }