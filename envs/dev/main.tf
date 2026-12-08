data "azurerm_subscription" "current" {}

locals {
  name = "${var.prefix}-${var.environment}-${var.location_short}"

  tags = merge({
    environment = var.environment
    managed-by  = "terraform"
    workload    = "landing-zone"
  }, var.tags)
}

resource "random_string" "suffix" {
  length  = 5
  special = false
  upper   = false
}

# -----------------------------------------------------------------------------
# Resource groups: one per concern, so RBAC and policy can be scoped tightly.
# -----------------------------------------------------------------------------
resource "azurerm_resource_group" "connectivity" {
  name     = "rg-${local.name}-connectivity"
  location = var.location
  tags     = local.tags
}

resource "azurerm_resource_group" "management" {
  name     = "rg-${local.name}-management"
  location = var.location
  tags     = local.tags
}

resource "azurerm_resource_group" "spoke" {
  for_each = var.spokes

  name     = "rg-${local.name}-${each.key}"
  location = var.location
  tags     = local.tags
}

# -----------------------------------------------------------------------------
# Management: central log sink for NSG events.
# -----------------------------------------------------------------------------
resource "azurerm_log_analytics_workspace" "this" {
  name                = "log-${local.name}"
  location            = var.location
  resource_group_name = azurerm_resource_group.management.name
  sku                 = "PerGB2018"
  retention_in_days   = var.log_retention_days
  tags                = local.tags
}

# -----------------------------------------------------------------------------
# Connectivity: hub, then spokes peered to it.
# -----------------------------------------------------------------------------
module "hub" {
  source = "../../modules/hub"

  name                       = "${local.name}-hub"
  location                   = var.location
  resource_group_name        = azurerm_resource_group.connectivity.name
  address_space              = var.hub.address_space
  subnets                    = var.hub.subnets
  private_dns_zones          = var.hub.private_dns_zones
  enable_diagnostics         = true
  log_analytics_workspace_id = azurerm_log_analytics_workspace.this.id
  tags                       = local.tags
}

module "spoke" {
  source   = "../../modules/spoke"
  for_each = var.spokes

  name                       = "${local.name}-${each.key}"
  location                   = var.location
  resource_group_name        = azurerm_resource_group.spoke[each.key].name
  address_space              = each.value.address_space
  subnets                    = each.value.subnets
  hub_vnet_id                = module.hub.vnet_id
  hub_vnet_name              = module.hub.vnet_name
  hub_resource_group_name    = module.hub.resource_group_name
  private_dns_zone_ids       = module.hub.private_dns_zone_ids
  enable_diagnostics         = true
  log_analytics_workspace_id = azurerm_log_analytics_workspace.this.id
  tags                       = local.tags
}

# -----------------------------------------------------------------------------
# Workload example: a storage account with no public endpoint at all, reached
# only through a private endpoint in the hub's shared private-endpoints subnet.
# -----------------------------------------------------------------------------
# tflint-ignore: azurerm_resources_missing_prevent_destroy # demo data in a dev environment that is meant to be torn down
resource "azurerm_storage_account" "private" {
  #checkov:skip=CKV2_AZURE_1:Microsoft-managed keys with infrastructure encryption; CMK is a follow-up (needs Key Vault).
  #checkov:skip=CKV_AZURE_33:No queues in this account.
  #checkov:skip=CKV_AZURE_59:False positive: Checkov reads the deprecated public_network_access_enabled; this uses azurerm v5 public_network_access = "Disabled".
  #checkov:skip=CKV_AZURE_36:Intentional: bypass = None, so not even trusted Microsoft services skip the private endpoint.
  name                = "st${var.prefix}${var.environment}data${random_string.suffix.result}"
  resource_group_name = azurerm_resource_group.spoke[var.private_storage_spoke].name
  location            = var.location

  account_kind             = "StorageV2"
  account_tier             = "Standard"
  account_replication_type = "GZRS"

  min_tls_version                   = "TLS1_2"
  https_traffic_only_enabled        = true
  shared_access_key_enabled         = false
  default_to_oauth_authentication   = true
  allow_nested_items_to_be_public   = false
  infrastructure_encryption_enabled = true
  cross_tenant_replication_enabled  = false
  public_network_access             = "Disabled"

  network_rules {
    default_action = "Deny"
    bypass         = ["None"]
  }

  blob_properties {
    versioning_enabled = true

    delete_retention_policy {
      days = 14
    }

    container_delete_retention_policy {
      days = 14
    }
  }

  sas_policy {
    expiration_period = "00.01:00:00"
  }

  tags = local.tags
}

module "storage_private_endpoint" {
  source = "../../modules/private-endpoint"

  name                 = "${azurerm_storage_account.private.name}-blob"
  location             = var.location
  resource_group_name  = azurerm_resource_group.spoke[var.private_storage_spoke].name
  subnet_id            = module.hub.subnet_ids["snet-private-endpoints"]
  target_resource_id   = azurerm_storage_account.private.id
  subresource_name     = "blob"
  private_dns_zone_ids = [module.hub.private_dns_zone_ids["privatelink.blob.core.windows.net"]]
  tags                 = local.tags
}

# -----------------------------------------------------------------------------
# Governance: guardrails at subscription scope.
# -----------------------------------------------------------------------------
resource "azurerm_subscription_policy_assignment" "allowed_locations" {
  name                 = "alz-allowed-locations"
  display_name         = "Landing zone: allowed locations"
  subscription_id      = data.azurerm_subscription.current.id
  policy_definition_id = "/providers/Microsoft.Authorization/policyDefinitions/e56962a6-4747-49cd-b67b-bf8b01975c4c"

  parameters = jsonencode({
    listOfAllowedLocations = { value = [var.location] }
  })

  non_compliance_message {
    content = "Resources in this landing zone must be deployed to ${var.location}."
  }
}

resource "azurerm_subscription_policy_assignment" "require_rg_tag" {
  name                 = "alz-require-rg-tag"
  display_name         = "Landing zone: resource groups need the '${var.required_tag}' tag"
  subscription_id      = data.azurerm_subscription.current.id
  policy_definition_id = "/providers/Microsoft.Authorization/policyDefinitions/96670d01-0a4d-4649-9c89-2d3abc0a5025"

  parameters = jsonencode({
    tagName = { value = var.required_tag }
  })

  non_compliance_message {
    content = "Add the '${var.required_tag}' tag to the resource group."
  }
}
