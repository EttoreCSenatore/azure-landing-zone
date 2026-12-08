---
sidebar_position: 1
---

# Add a spoke

A new workload is one entry in `envs/dev/terraform.tfvars`. The `spoke` module creates the resource group, VNet,
subnets, NSGs, both halves of the peering and the private DNS links.

## 1. Pick a free range

Take the next `/22` from the [address plan](../architecture.md#address-plan), for example `10.3.0.0/22`.

## 2. Add the spoke

```hcl
spokes = {
  # ...existing spokes...

  reporting = {
    address_space = ["10.3.0.0/22"]
    subnets = {
      snet-workload = {
        address_prefixes = ["10.3.0.0/24"]
        nsg_rules = [
          {
            name                         = "AllowHttpsFromHub"
            priority                     = 100
            direction                    = "Inbound"
            access                       = "Allow"
            protocol                     = "Tcp"
            source_address_prefixes      = ["10.0.0.0/24"]
            destination_address_prefixes = ["10.3.0.0/24"]
            destination_port_ranges      = ["443"]
          },
        ]
      }
    }
  }
}
```

## 3. Let the spoke reach the private endpoints

Add `10.3.0.0/22` to `source_address_prefixes` of `AllowHttpsToPrivateEndpoints` (and `AllowHttpsFromSpokes`, if the
workload uses shared services) in the hub's subnets.

## 4. Open a pull request

The plan in the job summary should show only new resources: one resource group, one VNet, its subnets, NSGs and
associations, two peerings, one DNS link, and in-place updates to the hub NSGs. Anything else is a reason to stop and look.
