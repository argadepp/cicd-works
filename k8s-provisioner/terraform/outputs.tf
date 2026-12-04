output "resource_group_name" {
  value       = azurerm_resource_group.lab.name
  description = "Resource group containing the lab VM."
}
output "vm_name" {
  value       = azurerm_linux_virtual_machine.host.name
  description = "Azure VM name."
}
output "public_ip_address" {
  value       = azurerm_public_ip.host.ip_address
  description = "Public IP; inbound SSH is restricted to allowed_ssh_cidr."
}
output "ssh_command" {
  value       = "ssh ${var.admin_username}@${azurerm_public_ip.host.ip_address}"
  description = "SSH command for the VM."
}
