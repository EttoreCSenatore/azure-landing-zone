terraform {
  required_version = ">= 1.9.0"

  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 5.16"
    }
  }
}

resource "azurerm_virtual_network" "hub" {
  name                = "vnet-${var.name}"
  location            = var.location
  resource_group_name = var.resource_group_name
  address_space       = var.address_space
  tags                = var.tags
}

resource "azurerm_subnet" "this" {
  for_each = var.subnets

  name                 = each.key
  resource_group_name  = var.resource_group_name
  virtual_network_name = azurerm_virtual_network.hub.name
  address_prefixes     = each.value.address_prefixes

  # No implicit internet egress: outbound must go through an explicit path (NAT gateway, firewall).
  default_outbound_access_enabled = false

  # Lets NSGs and route tables apply to private endpoints in this subnet.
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

# Private DNS zones live in the hub and are linked to every spoke, so a private
# endpoint's name resolves to its private IP from anywhere in the landing zone.
resource "azurerm_private_dns_zone" "this" {
  for_each = toset(var.private_dns_zones)

  name                = each.value
  resource_group_name = var.resource_group_name
  tags                = var.tags
}

resource "azurerm_private_dns_zone_virtual_network_link" "hub" {
  for_each = azurerm_private_dns_zone.this

  name                 = "link-${azurerm_virtual_network.hub.name}"
  private_dns_zone_id  = each.value.id
  virtual_network_id   = azurerm_virtual_network.hub.id
  registration_enabled = false
  tags                 = var.tags
}
