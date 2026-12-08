output "vnet_id" {
  description = "ID of the spoke VNet."
  value       = azurerm_virtual_network.spoke.id
}

output "vnet_name" {
  description = "Name of the spoke VNet."
  value       = azurerm_virtual_network.spoke.name
}

output "subnet_ids" {
  description = "Subnet IDs by name."
  value       = { for k, s in azurerm_subnet.this : k => s.id }
}

output "nsg_ids" {
  description = "NSG IDs by subnet name."
  value       = { for k, n in module.nsg : k => n.id }
}
