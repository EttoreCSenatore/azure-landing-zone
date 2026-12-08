---
sidebar_position: 4
---

# Modules

Four local modules, each with its own `terraform test` suite under `tests/`. They are small on purpose: a reviewer
should be able to read one in a few minutes.

## nsg

A network security group whose rules are data, with guardrails:

- appends **`DenyAllInbound`** and **`DenyInternetOutbound`** at priority 4096 (both can be turned off);
- rejects priorities outside 100–4000, duplicate priorities in one direction and duplicate names;
- rejects **SSH, RDP or all ports open to the internet** at plan time;
- picks the singular or plural Azure argument (`destination_port_range` vs `destination_port_ranges`) for you;
- optionally sends `NetworkSecurityGroupEvent` and `NetworkSecurityGroupRuleCounter` logs to Log Analytics.

```hcl
module "nsg" {
  source              = "../../modules/nsg"
  name                = "nsg-example"
  location            = "brazilsouth"
  resource_group_name = "rg-example"

  rules = [{
    name                         = "AllowHttpsFromHub"
    priority                     = 100
    direction                    = "Inbound"
    access                       = "Allow"
    protocol                     = "Tcp"
    source_address_prefixes      = ["10.0.0.0/24"]
    destination_address_prefixes = ["10.1.0.0/24"]
    destination_port_ranges      = ["443"]
  }]
}
```

## hub

Creates the hub VNet, its subnets (each with an NSG from the `nsg` module) and the Private Link DNS zones, linked to
the hub. Subnets have `default_outbound_access_enabled = false` and network policies enabled for private endpoints.

`GatewaySubnet`, `AzureFirewallSubnet` and `AzureBastionSubnet` are refused here: they have special NSG rules (or
forbid NSGs) and belong in dedicated modules.

| Output | Description |
| --- | --- |
| `vnet_id`, `vnet_name` | the hub VNet |
| `subnet_ids`, `nsg_ids` | maps keyed by subnet name |
| `private_dns_zone_ids` | map keyed by zone name, passed to spokes and endpoints |

## spoke

Creates a spoke VNet with its subnets and NSGs, **both halves of the peering** (spoke→hub in the spoke's resource
group, hub→spoke in the hub's), and links the hub's private DNS zones to the spoke. Adding a workload is one map entry.

| Input | Default | Effect |
| --- | --- | --- |
| `allow_forwarded_traffic` | `false` | turn on once a firewall/NVA in the hub forwards traffic |
| `use_hub_gateway` | `false` | spoke uses the hub's VPN/ExpressRoute gateway (gateway transit on both sides) |

## private-endpoint

A private endpoint with an automatic connection and a DNS zone group, so Azure keeps the A record in sync. It refuses
an empty list of DNS zones, because an endpoint without DNS leaves clients resolving the public address.

```hcl
module "storage_private_endpoint" {
  source               = "../../modules/private-endpoint"
  name                 = "stexample-blob"
  location             = "brazilsouth"
  resource_group_name  = "rg-data"
  subnet_id            = module.hub.subnet_ids["snet-private-endpoints"]
  target_resource_id   = azurerm_storage_account.private.id
  subresource_name     = "blob"
  private_dns_zone_ids = [module.hub.private_dns_zone_ids["privatelink.blob.core.windows.net"]]
}
```

## Tests

The tests use Terraform's `mock_provider`, so they run in seconds without an Azure account:

```bash
scripts/check.sh test
```

They cover the baseline deny rules, rule validation (internet SSH, duplicate and reserved priorities), peering flags,
gateway transit, NSG association on every subnet, DNS links, and the endpoint's DNS zone group: 18 runs in total.
