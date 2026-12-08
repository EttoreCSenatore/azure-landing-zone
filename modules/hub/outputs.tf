output "vnet_id" {
  description = "ID of the hub VNet."
  value       = azurerm_virtual_network.hub.id
}

output "vnet_name" {
  description = "Name of the hub VNet."
  value       = azurerm_virtual_network.hub.name
}

output "resource_group_name" {
  description = "Resource group of the hub VNet (spokes create the hub-side peering here)."
  value       = var.resource_group_name
}

output "subnet_ids" {
  description = "Subnet IDs by name."
  value       = { for k, s in azurerm_subnet.this : k => s.id }
}

output "nsg_ids" {
  description = "NSG IDs by subnet name."
  value       = { for k, n in module.nsg : k => n.id }
}

output "private_dns_zone_ids" {
  description = "Private DNS zone IDs by zone name."
  value       = { for k, z in azurerm_private_dns_zone.this : k => z.id }
}
