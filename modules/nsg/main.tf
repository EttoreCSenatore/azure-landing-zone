terraform {
  required_version = ">= 1.9.0"

  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 5.16"
    }
  }
}

locals {
  # Explicit catch-all rules, so the intent is visible in code and in the portal
  # instead of relying on Azure's implicit defaults (which allow VNet-to-VNet).
  baseline_rules = concat(
    var.deny_all_inbound ? [{
      name                         = "DenyAllInbound"
      description                  = "Baseline: deny anything not allowed above."
      priority                     = 4096
      direction                    = "Inbound"
      access                       = "Deny"
      protocol                     = "*"
      source_address_prefixes      = ["*"]
      destination_address_prefixes = ["*"]
      destination_port_ranges      = ["*"]
    }] : [],
    var.deny_internet_outbound ? [{
      name                         = "DenyInternetOutbound"
      description                  = "Baseline: no direct egress to the internet."
      priority                     = 4096
      direction                    = "Outbound"
      access                       = "Deny"
      protocol                     = "*"
      source_address_prefixes      = ["*"]
      destination_address_prefixes = ["Internet"]
      destination_port_ranges      = ["*"]
    }] : [],
  )

  rules = concat(var.rules, local.baseline_rules)
}

resource "azurerm_network_security_group" "this" {
  name                = var.name
  location            = var.location
  resource_group_name = var.resource_group_name
  tags                = var.tags

  dynamic "security_rule" {
    for_each = { for r in local.rules : r.name => r }

    content {
      name        = security_rule.value.name
      description = security_rule.value.description
      priority    = security_rule.value.priority
      direction   = security_rule.value.direction
      access      = security_rule.value.access
      protocol    = security_rule.value.protocol

      source_port_range = "*"

      # Azure wants the singular argument for one value and the plural for several.
      source_address_prefix        = length(security_rule.value.source_address_prefixes) == 1 ? security_rule.value.source_address_prefixes[0] : null
      source_address_prefixes      = length(security_rule.value.source_address_prefixes) > 1 ? security_rule.value.source_address_prefixes : null
      destination_address_prefix   = length(security_rule.value.destination_address_prefixes) == 1 ? security_rule.value.destination_address_prefixes[0] : null
      destination_address_prefixes = length(security_rule.value.destination_address_prefixes) > 1 ? security_rule.value.destination_address_prefixes : null
      destination_port_range       = length(security_rule.value.destination_port_ranges) == 1 ? security_rule.value.destination_port_ranges[0] : null
      destination_port_ranges      = length(security_rule.value.destination_port_ranges) > 1 ? security_rule.value.destination_port_ranges : null
    }
  }
}

resource "azurerm_monitor_diagnostic_setting" "this" {
  count = var.enable_diagnostics ? 1 : 0

  name                       = "diag-to-law"
  target_resource_id         = azurerm_network_security_group.this.id
  log_analytics_workspace_id = var.log_analytics_workspace_id

  enabled_log {
    category = "NetworkSecurityGroupEvent"
  }

  enabled_log {
    category = "NetworkSecurityGroupRuleCounter"
  }
}
