# Unit tests: run with `terraform test` (no Azure account needed; the provider is mocked).
mock_provider "azurerm" {}

variables {
  name                 = "stexample-blob"
  location             = "brazilsouth"
  resource_group_name  = "rg-data"
  subnet_id            = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-hub/providers/Microsoft.Network/virtualNetworks/vnet-hub/subnets/snet-private-endpoints"
  target_resource_id   = "/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-data/providers/Microsoft.Storage/storageAccounts/stexample"
  subresource_name     = "blob"
  private_dns_zone_ids = ["/subscriptions/00000000-0000-0000-0000-000000000000/resourceGroups/rg-hub/providers/Microsoft.Network/privateDnsZones/privatelink.blob.core.windows.net"]
}

run "automatic_connection_with_dns_registration" {
  command = plan

  assert {
    condition     = azurerm_private_endpoint.this.private_service_connection[0].is_manual_connection == false
    error_message = "Same-tenant endpoints should be approved automatically."
  }

  assert {
    condition     = tolist(azurerm_private_endpoint.this.private_service_connection[0].subresource_names) == tolist(["blob"])
    error_message = "The endpoint must target the requested sub-resource."
  }

  assert {
    condition     = length(azurerm_private_endpoint.this.private_dns_zone_group) == 1
    error_message = "The endpoint must register its record in the private DNS zone."
  }
}

run "requires_a_dns_zone" {
  command = plan

  variables {
    private_dns_zone_ids = []
  }

  expect_failures = [var.private_dns_zone_ids]
}
