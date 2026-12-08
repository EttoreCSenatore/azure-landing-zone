# Address plan (non-overlapping /22 per VNet, room for 4 x /24 subnets each)
#   hub  10.0.0.0/22   snet-shared-services 10.0.0.0/24, snet-private-endpoints 10.0.1.0/24
#                      10.0.2.0/24 reserved for AzureFirewallSubnet, 10.0.3.0/27 for GatewaySubnet
#   app  10.1.0.0/22   snet-workload 10.1.0.0/24
#   data 10.2.0.0/22   snet-workload 10.2.0.0/24
environment    = "dev"
location       = "brazilsouth"
location_short = "brs"

hub = {
  address_space = ["10.0.0.0/22"]

  subnets = {
    snet-shared-services = {
      address_prefixes = ["10.0.0.0/24"]
      nsg_rules = [
        {
          name                         = "AllowHttpsFromSpokes"
          description                  = "Spoke workloads reach shared services over TLS."
          priority                     = 100
          direction                    = "Inbound"
          access                       = "Allow"
          protocol                     = "Tcp"
          source_address_prefixes      = ["10.1.0.0/22", "10.2.0.0/22"]
          destination_address_prefixes = ["10.0.0.0/24"]
          destination_port_ranges      = ["443"]
        },
      ]
    }

    snet-private-endpoints = {
      address_prefixes = ["10.0.1.0/24"]
      nsg_rules = [
        {
          name                         = "AllowHttpsToPrivateEndpoints"
          description                  = "Only the landing zone reaches Private Link endpoints, only over TLS."
          priority                     = 100
          direction                    = "Inbound"
          access                       = "Allow"
          protocol                     = "Tcp"
          source_address_prefixes      = ["10.0.0.0/24", "10.1.0.0/22", "10.2.0.0/22"]
          destination_address_prefixes = ["10.0.1.0/24"]
          destination_port_ranges      = ["443"]
        },
      ]
    }
  }
}

spokes = {
  app = {
    address_space = ["10.1.0.0/22"]
    subnets = {
      snet-workload = {
        address_prefixes = ["10.1.0.0/24"]
        nsg_rules = [
          {
            name                         = "AllowHttpsFromHub"
            description                  = "Ingress arrives through the hub (future firewall / app gateway)."
            priority                     = 100
            direction                    = "Inbound"
            access                       = "Allow"
            protocol                     = "Tcp"
            source_address_prefixes      = ["10.0.0.0/24"]
            destination_address_prefixes = ["10.1.0.0/24"]
            destination_port_ranges      = ["443"]
          },
          {
            name                         = "AllowAzureLoadBalancerInbound"
            description                  = "Health probes; the baseline deny would block them."
            priority                     = 3900
            direction                    = "Inbound"
            access                       = "Allow"
            protocol                     = "*"
            source_address_prefixes      = ["AzureLoadBalancer"]
            destination_address_prefixes = ["10.1.0.0/24"]
            destination_port_ranges      = ["*"]
          },
        ]
      }
    }
  }

  data = {
    address_space = ["10.2.0.0/22"]
    subnets = {
      snet-workload = {
        address_prefixes = ["10.2.0.0/24"]
        nsg_rules = [
          {
            name                         = "AllowSqlFromHub"
            description                  = "Database traffic only from shared services in the hub."
            priority                     = 100
            direction                    = "Inbound"
            access                       = "Allow"
            protocol                     = "Tcp"
            source_address_prefixes      = ["10.0.0.0/24"]
            destination_address_prefixes = ["10.2.0.0/24"]
            destination_port_ranges      = ["1433", "5432"]
          },
        ]
      }
    }
  }
}
