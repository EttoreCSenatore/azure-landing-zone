output "hub_vnet_id" {
  description = "ID of the hub VNet."
  value       = module.hub.vnet_id
}

output "spoke_vnet_ids" {
  description = "Spoke VNet IDs by workload."
  value       = { for k, s in module.spoke : k => s.vnet_id }
}

output "private_storage_account_name" {
  description = "Storage account reachable only through Private Link."
  value       = azurerm_storage_account.private.name
}

output "private_storage_endpoint_ip" {
  description = "Private IP that <account>.blob.core.windows.net resolves to inside the landing zone."
  value       = module.storage_private_endpoint.private_ip_address
}

output "log_analytics_workspace_id" {
  description = "Workspace that receives NSG logs."
  value       = azurerm_log_analytics_workspace.this.id
}
