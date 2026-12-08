terraform {
  required_version = ">= 1.9.0"

  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 5.16"
    }
  }
}

resource "azurerm_virtual_network" "spoke" {
  name                = "vnet-${var.name}"
  location            = var.location
  resource_group_name = var.resource_group_name
  address_space       = var.address_space
  tags                = var.tags
}

resource "azurerm_subnet" "this" {
  for_each = var.subnets

  name                              = each.key
  resource_group_name               = var.resource_group_name
  virtual_network_name              = azurerm_virtual_network.spoke.name
  address_prefixes                  = each.value.address_prefixes
  default_outbound_access_enabled   = false
  private_endpoint_network_policies = "Enabled"
}

module "nsg" {
  source   = "../nsg"
  for_each = var.subnets

  name                       = "nsg-${var.name}-${each.key}"
  location                   = var.location
  resource_group_name        = var.resource_group_name
  rules                      = each.value.nsg_rules
  deny_internet_outbound     = each.value.deny_internet_outbound
  enable_diagnostics         = var.enable_diagnostics
  log_analytics_workspace_id = var.log_analytics_workspace_id
  tags                       = var.tags
}

resource "azurerm_subnet_network_security_group_association" "this" {
  for_each = var.subnets

  subnet_id                 = azurerm_subnet.this[each.key].id
  network_security_group_id = module.nsg[each.key].id
}

# --- Peering: both halves, so a spoke is a self-contained unit -----------------
resource "azurerm_virtual_network_peering" "spoke_to_hub" {
  name                      = "peer-${var.name}-to-hub"
  resource_group_name       = var.resource_group_name
  virtual_network_name      = azurerm_virtual_network.spoke.name
  remote_virtual_network_id = var.hub_vnet_id

  allow_virtual_network_access = true
  allow_forwarded_traffic      = var.allow_forwarded_traffic
  allow_gateway_transit        = false
  use_remote_gateways          = var.use_hub_gateway
}

resource "azurerm_virtual_network_peering" "hub_to_spoke" {
  name                      = "peer-hub-to-${var.name}"
  resource_group_name       = var.hub_resource_group_name
  virtual_network_name      = var.hub_vnet_name
  remote_virtual_network_id = azurerm_virtual_network.spoke.id

  allow_virtual_network_access = true
  allow_forwarded_traffic      = var.allow_forwarded_traffic
  allow_gateway_transit        = var.use_hub_gateway
  use_remote_gateways          = false
}

# Resolve the hub's Private Link zones from this spoke.
resource "azurerm_private_dns_zone_virtual_network_link" "spoke" {
  for_each = var.private_dns_zone_ids

  name                 = "link-${azurerm_virtual_network.spoke.name}"
  private_dns_zone_id  = each.value
  virtual_network_id   = azurerm_virtual_network.spoke.id
  registration_enabled = false
  tags                 = var.tags
}
