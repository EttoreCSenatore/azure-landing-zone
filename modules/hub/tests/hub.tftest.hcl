# Unit tests: run with `terraform test` (no Azure account needed; the provider is mocked).
mock_provider "azurerm" {}

variables {
  name                = "alz-test-hub"
  location            = "brazilsouth"
  resource_group_name = "rg-alz-test-connectivity"
  address_space       = ["10.0.0.0/22"]
  subnets = {
    snet-shared-services   = { address_prefixes = ["10.0.0.0/24"] }
    snet-private-endpoints = { address_prefixes = ["10.0.1.0/24"] }
  }
}

run "creates_private_dns_zone_linked_to_the_hub" {
  command = plan

  assert {
    condition     = contains(keys(azurerm_private_dns_zone.this), "privatelink.blob.core.windows.net")
    error_message = "The blob Private Link zone is the default."
  }

  assert {
    condition     = length(azurerm_private_dns_zone_virtual_network_link.hub) == length(azurerm_private_dns_zone.this)
    error_message = "Every zone must be linked to the hub VNet."
  }
}

run "every_subnet_has_an_nsg" {
  command = plan

  assert {
    condition     = toset(keys(azurerm_subnet_network_security_group_association.this)) == toset(keys(var.subnets))
    error_message = "Every hub subnet needs an NSG association."
  }
}

run "rejects_special_subnets" {
  command = plan

  variables {
    subnets = {
      GatewaySubnet = { address_prefixes = ["10.0.3.0/27"] }
    }
  }

  expect_failures = [var.subnets]
}
