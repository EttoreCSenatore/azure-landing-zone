# Unit tests: run with `terraform test` (no Azure account needed; the provider is mocked).
mock_provider "azurerm" {}

variables {
  name                    = "alz-test-app"
  location                = "brazilsouth"
  resource_group_name     = "rg-alz-test-app"
  address_space           = ["10.1.0.0/22"]
  hub_vnet_id             = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-hub/providers/Microsoft.Network/virtualNetworks/vnet-hub"
  hub_vnet_name           = "vnet-hub"
  hub_resource_group_name = "rg-hub"
  private_dns_zone_ids = {
    "privatelink.blob.core.windows.net" = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-hub/providers/Microsoft.Network/privateDnsZones/privatelink.blob.core.windows.net"
  }
  subnets = {
    snet-workload = { address_prefixes = ["10.1.0.0/24"] }
    snet-data     = { address_prefixes = ["10.1.1.0/24"], deny_internet_outbound = false }
  }
}

run "peers_both_ways_without_gateway_or_forwarding_by_default" {
  command = plan

  assert {
    condition     = azurerm_virtual_network_peering.spoke_to_hub.allow_virtual_network_access && azurerm_virtual_network_peering.hub_to_spoke.allow_virtual_network_access
    error_message = "Both halves of the peering must allow VNet access."
  }

  assert {
    condition     = !azurerm_virtual_network_peering.spoke_to_hub.use_remote_gateways && !azurerm_virtual_network_peering.hub_to_spoke.allow_gateway_transit
    error_message = "Gateway transit must stay off until the hub has a gateway."
  }

  assert {
    condition     = !azurerm_virtual_network_peering.spoke_to_hub.allow_forwarded_traffic
    error_message = "Forwarded traffic must stay off until the hub has a firewall."
  }

  assert {
    condition     = azurerm_virtual_network_peering.hub_to_spoke.resource_group_name == "rg-hub" && azurerm_virtual_network_peering.hub_to_spoke.virtual_network_name == "vnet-hub"
    error_message = "The hub-side peering must be created on the hub VNet."
  }
}

run "gateway_transit_when_requested" {
  command = plan

  variables {
    use_hub_gateway = true
  }

  assert {
    condition     = azurerm_virtual_network_peering.spoke_to_hub.use_remote_gateways && azurerm_virtual_network_peering.hub_to_spoke.allow_gateway_transit
    error_message = "use_hub_gateway must turn on both sides of gateway transit."
  }
}

run "every_subnet_is_private_and_has_an_nsg" {
  command = plan

  assert {
    condition     = alltrue([for s in azurerm_subnet.this : s.default_outbound_access_enabled == false])
    error_message = "Subnets must not get implicit internet egress."
  }

  assert {
    condition     = alltrue([for s in azurerm_subnet.this : s.private_endpoint_network_policies == "Enabled"])
    error_message = "NSGs must apply to private endpoints too."
  }

  assert {
    condition     = toset(keys(azurerm_subnet_network_security_group_association.this)) == toset(keys(var.subnets))
    error_message = "Every subnet needs an NSG association."
  }
}

run "links_the_hub_private_dns_zones" {
  command = plan

  assert {
    condition     = length(azurerm_private_dns_zone_virtual_network_link.spoke) == 1
    error_message = "The spoke must be linked to each hub private DNS zone."
  }

  assert {
    condition     = alltrue([for l in azurerm_private_dns_zone_virtual_network_link.spoke : l.registration_enabled == false])
    error_message = "Auto-registration must be off for Private Link zones."
  }
}

run "rejects_invalid_cidr" {
  command = plan

  variables {
    address_space = ["10.1.0.0/33"]
  }

  expect_failures = [var.address_space]
}
