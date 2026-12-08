---
sidebar_position: 3
---

# Architecture

## Overview

```mermaid
flowchart LR
  subgraph GH[GitHub]
    PR[Pull request] --> PLAN[Plan job]
    MAIN[Push to main] --> APPLY[Apply job<br/>environment: production]
  end

  subgraph ENTRA[Entra ID]
    IDP[id-alz-github-plan<br/>Reader]
    IDA[id-alz-github-apply<br/>Contributor + Policy]
  end

  subgraph SUB[Subscription]
    subgraph STATE[rg-alz-tfstate]
      ST[(State storage<br/>Entra ID only)]
    end
    subgraph CONN[rg-...-connectivity]
      HUB[Hub VNet 10.0.0.0/22<br/>snet-shared-services<br/>snet-private-endpoints]
      DNS[privatelink.blob.core.windows.net]
      PE[Private endpoint]
    end
    subgraph APP[rg-...-app]
      SA[Spoke app 10.1.0.0/22]
    end
    subgraph DATA[rg-...-data]
      SD[Spoke data 10.2.0.0/22]
      STO[(Storage account<br/>public access disabled)]
    end
    LAW[(Log Analytics)]
  end

  PLAN -- OIDC token --> IDP
  APPLY -- OIDC token --> IDA
  IDP --> ST
  IDA --> ST
  HUB <-- peering --> SA
  HUB <-- peering --> SD
  PE --> STO
  PE -.A record.-> DNS
  HUB -. NSG logs .-> LAW
```

The design follows the **hub-and-spoke** model:

- The **hub** holds what is shared: the private endpoints, their private DNS zones and room for a firewall and a VPN
  or ExpressRoute gateway later.
- Each **spoke** belongs to one workload, in its own resource group, so access and cost can be scoped per team.
- Spokes are peered **only to the hub**. Spoke-to-spoke traffic is not possible until a firewall in the hub routes
  it; that is intentional isolation, not a gap.

## Address plan

| VNet | Range | Subnets |
| --- | --- | --- |
| Hub | `10.0.0.0/22` | `snet-shared-services` 10.0.0.0/24, `snet-private-endpoints` 10.0.1.0/24, 10.0.2.0/24 reserved for `AzureFirewallSubnet`, 10.0.3.0/27 reserved for `GatewaySubnet` |
| Spoke app | `10.1.0.0/22` | `snet-workload` 10.1.0.0/24 |
| Spoke data | `10.2.0.0/22` | `snet-workload` 10.2.0.0/24 |

Each VNet gets a `/22`, which leaves room for four `/24` subnets. Ranges never overlap, so any spoke can later be
connected to on-premises networks or another region without renumbering.

## Traffic flows

| From | To | Allowed by | Port |
| --- | --- | --- | --- |
| Spokes, hub shared services | Private endpoints (`snet-private-endpoints`) | `AllowHttpsToPrivateEndpoints` | TCP 443 |
| Spokes | Hub shared services | `AllowHttpsFromSpokes` | TCP 443 |
| Hub shared services | Spoke app workload | `AllowHttpsFromHub` | TCP 443 |
| Hub shared services | Spoke data workload | `AllowSqlFromHub` | TCP 1433, 5432 |
| Azure Load Balancer probes | Spoke app workload | `AllowAzureLoadBalancerInbound` | any |
| Anything else inbound | any subnet | `DenyAllInbound` (priority 4096) | denied |
| Any subnet | Internet | `DenyInternetOutbound` (priority 4096), and no default outbound access | denied |

## Private Link and DNS

The storage account has `public_network_access = Disabled`. Clients reach it through a private endpoint in the hub:

1. The endpoint gets a private IP in `snet-private-endpoints`.
2. Its DNS zone group writes an A record into `privatelink.blob.core.windows.net`, a private DNS zone in the hub.
3. That zone is linked to the hub **and to every spoke**, so `<account>.blob.core.windows.net` resolves, through the
   public CNAME, to the private IP everywhere in the landing zone.
4. The NSG on `snet-private-endpoints` applies to the endpoint, because the subnet has
   `private_endpoint_network_policies = Enabled`.

Centralising endpoints and zones in the hub means one zone per service for the whole landing zone, instead of
duplicate zones per spoke that drift apart.

## Repository layout

```text
bootstrap/            one-time: state account, CI identities, federated credentials, roles
envs/dev/             the landing zone itself (resource groups, hub, spokes, storage, policy)
modules/
  nsg/                NSG with baseline deny rules, validation and diagnostics
  hub/                hub VNet, subnets + NSGs, private DNS zones
  spoke/              spoke VNet, subnets + NSGs, peering both ways, DNS links
  private-endpoint/   private endpoint with DNS zone group
scripts/check.sh      every CI check, locally, through Docker
website/              this documentation (Docusaurus, English and pt-BR)
```
