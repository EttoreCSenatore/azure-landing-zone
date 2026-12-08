output "state_resource_group_name" {
  description = "Resource group of the state account."
  value       = azurerm_resource_group.state.name
}

output "state_storage_account_name" {
  description = "Name of the state storage account."
  value       = azurerm_storage_account.state.name
}

output "state_container_name" {
  description = "Blob container that holds the state files."
  value       = azurerm_storage_container.state.name
}

output "tenant_id" {
  description = "Entra ID tenant."
  value       = data.azurerm_client_config.current.tenant_id
}

output "subscription_id" {
  description = "Subscription the landing zone is deployed to."
  value       = data.azurerm_subscription.current.subscription_id
}

output "plan_client_id" {
  description = "Client ID of the read-only identity used by pull requests."
  value       = azurerm_user_assigned_identity.plan.client_id
}

output "apply_client_id" {
  description = "Client ID of the identity used by the protected environment."
  value       = azurerm_user_assigned_identity.apply.client_id
}

output "github_setup_commands" {
  description = "Commands that store the non-secret IDs as GitHub Actions variables."
  value       = <<-EOT
    gh variable set AZURE_TENANT_ID       --repo ${var.github_repository} --body ${data.azurerm_client_config.current.tenant_id}
    gh variable set AZURE_SUBSCRIPTION_ID --repo ${var.github_repository} --body ${data.azurerm_subscription.current.subscription_id}
    gh variable set AZURE_PLAN_CLIENT_ID  --repo ${var.github_repository} --body ${azurerm_user_assigned_identity.plan.client_id}
    gh variable set TFSTATE_RESOURCE_GROUP --repo ${var.github_repository} --body ${azurerm_resource_group.state.name}
    gh variable set TFSTATE_STORAGE_ACCOUNT --repo ${var.github_repository} --body ${azurerm_storage_account.state.name}
    gh variable set AZURE_APPLY_CLIENT_ID --repo ${var.github_repository} --env ${var.github_environment} --body ${azurerm_user_assigned_identity.apply.client_id}
  EOT
}
