data "azurerm_client_config" "current" {}

data "azurerm_subscription" "current" {}

resource "random_string" "suffix" {
  length  = 6
  special = false
  upper   = false
}

locals {
  state_account_name = "st${var.prefix}tfstate${random_string.suffix.result}"
  github_issuer      = "https://token.actions.githubusercontent.com"
  github_audience    = "api://AzureADTokenExchange"
}

resource "azurerm_resource_group" "state" {
  name     = "rg-${var.prefix}-tfstate"
  location = var.location
  tags     = var.tags
}

# -----------------------------------------------------------------------------
# Remote state: Entra ID only (no account keys, no SAS), versioned, soft-deleted.
# -----------------------------------------------------------------------------
resource "azurerm_storage_account" "state" {
  #checkov:skip=CKV_AZURE_59:GitHub-hosted runners reach the account over the internet; data access is Entra ID only (keys disabled). See the Security page.
  #checkov:skip=CKV2_AZURE_33:Same reason: a private endpoint needs a self-hosted runner inside the network (roadmap).
  #checkov:skip=CKV2_AZURE_1:Microsoft-managed keys plus infrastructure encryption; a customer-managed key adds a Key Vault the bootstrap would depend on (roadmap).
  #checkov:skip=CKV_AZURE_33:The account holds no queues.
  name                = local.state_account_name
  resource_group_name = azurerm_resource_group.state.name
  location            = azurerm_resource_group.state.location

  account_kind             = "StorageV2"
  account_tier             = "Standard"
  account_replication_type = var.state_replication_type

  min_tls_version                   = "TLS1_2"
  https_traffic_only_enabled        = true
  shared_access_key_enabled         = false
  default_to_oauth_authentication   = true
  allow_nested_items_to_be_public   = false
  infrastructure_encryption_enabled = true
  cross_tenant_replication_enabled  = false
  public_network_access             = "Enabled"

  blob_properties {
    versioning_enabled = true

    delete_retention_policy {
      days = var.state_retention_days
    }

    container_delete_retention_policy {
      days = var.state_retention_days
    }
  }

  sas_policy {
    expiration_period = "00.01:00:00"
  }

  tags = var.tags

  lifecycle {
    prevent_destroy = true
  }
}

resource "azurerm_storage_container" "state" {
  #checkov:skip=CKV2_AZURE_21:Blob read logging needs a Log Analytics workspace that the bootstrap does not own yet (roadmap); Entra sign-in and activity logs record who used the CI identities.
  name                  = "tfstate"
  storage_account_id    = azurerm_storage_account.state.id
  container_access_type = "private"

  lifecycle {
    prevent_destroy = true
  }
}

# Someone deleting the state account by mistake costs more than this lock.
resource "azurerm_management_lock" "state" {
  name       = "do-not-delete-tfstate"
  scope      = azurerm_storage_account.state.id
  lock_level = "CanNotDelete"
  notes      = "Holds Terraform state for the landing zone."
}

# -----------------------------------------------------------------------------
# CI identities: two user-assigned managed identities trusted through GitHub OIDC.
#   plan  -> any pull request of the repo, read-only on Azure
#   apply -> only jobs running in the protected GitHub environment
# No client secret exists anywhere.
# -----------------------------------------------------------------------------
resource "azurerm_resource_group" "identity" {
  name     = "rg-${var.prefix}-cicd-identity"
  location = var.location
  tags     = var.tags
}

resource "azurerm_user_assigned_identity" "plan" {
  name                = "id-${var.prefix}-github-plan"
  resource_group_name = azurerm_resource_group.identity.name
  location            = azurerm_resource_group.identity.location
  tags                = var.tags
}

resource "azurerm_user_assigned_identity" "apply" {
  name                = "id-${var.prefix}-github-apply"
  resource_group_name = azurerm_resource_group.identity.name
  location            = azurerm_resource_group.identity.location
  tags                = var.tags
}

resource "azurerm_federated_identity_credential" "plan_pull_request" {
  name                      = "github-pull-request"
  user_assigned_identity_id = azurerm_user_assigned_identity.plan.id
  issuer                    = local.github_issuer
  audience                  = [local.github_audience]
  subject                   = "repo:${var.github_repository}:pull_request"
}

resource "azurerm_federated_identity_credential" "plan_main" {
  name                      = "github-main-branch"
  user_assigned_identity_id = azurerm_user_assigned_identity.plan.id
  issuer                    = local.github_issuer
  audience                  = [local.github_audience]
  subject                   = "repo:${var.github_repository}:ref:refs/heads/main"
}

resource "azurerm_federated_identity_credential" "apply_environment" {
  name                      = "github-environment-${var.github_environment}"
  user_assigned_identity_id = azurerm_user_assigned_identity.apply.id
  issuer                    = local.github_issuer
  audience                  = [local.github_audience]
  subject                   = "repo:${var.github_repository}:environment:${var.github_environment}"
}

# --- Role assignments ---------------------------------------------------------
# plan: read the subscription, and lease the state blob (terraform plan locks state).
resource "azurerm_role_assignment" "plan_reader" {
  scope                = data.azurerm_subscription.current.id
  role_definition_name = "Reader"
  principal_id         = azurerm_user_assigned_identity.plan.principal_id
  principal_type       = "ServicePrincipal"
}

resource "azurerm_role_assignment" "plan_state" {
  scope                = azurerm_storage_container.state.id
  role_definition_name = "Storage Blob Data Contributor"
  principal_id         = azurerm_user_assigned_identity.plan.principal_id
  principal_type       = "ServicePrincipal"
}

# apply: create resources and assign the landing zone policies. It cannot grant roles.
resource "azurerm_role_assignment" "apply_contributor" {
  scope                = data.azurerm_subscription.current.id
  role_definition_name = "Contributor"
  principal_id         = azurerm_user_assigned_identity.apply.principal_id
  principal_type       = "ServicePrincipal"
}

resource "azurerm_role_assignment" "apply_policy" {
  scope                = data.azurerm_subscription.current.id
  role_definition_name = "Resource Policy Contributor"
  principal_id         = azurerm_user_assigned_identity.apply.principal_id
  principal_type       = "ServicePrincipal"
}

resource "azurerm_role_assignment" "apply_state" {
  scope                = azurerm_storage_container.state.id
  role_definition_name = "Storage Blob Data Contributor"
  principal_id         = azurerm_user_assigned_identity.apply.principal_id
  principal_type       = "ServicePrincipal"
}
