---
sidebar_position: 3
---

# Arquitetura

## Visão geral

```mermaid
flowchart LR
  subgraph GH[GitHub]
    PR[Pull request] --> PLAN[Job de plan]
    MAIN[Push na main] --> APPLY[Job de apply<br/>environment: production]
  end

  subgraph ENTRA[Entra ID]
    IDP[id-alz-github-plan<br/>Reader]
    IDA[id-alz-github-apply<br/>Contributor + Policy]
  end

  subgraph SUB[Assinatura]
    subgraph STATE[rg-alz-tfstate]
      ST[(Storage do state<br/>só Entra ID)]
    end
    subgraph CONN[rg-...-connectivity]
      HUB[VNet hub 10.0.0.0/22<br/>snet-shared-services<br/>snet-private-endpoints]
      DNS[privatelink.blob.core.windows.net]
      PE[Private endpoint]
    end
    subgraph APP[rg-...-app]
      SA[Spoke app 10.1.0.0/22]
    end
    subgraph DATA[rg-...-data]
      SD[Spoke data 10.2.0.0/22]
      STO[(Storage account<br/>sem acesso público)]
    end
    LAW[(Log Analytics)]
  end

  PLAN -- token OIDC --> IDP
  APPLY -- token OIDC --> IDA
  IDP --> ST
  IDA --> ST
  HUB <-- peering --> SA
  HUB <-- peering --> SD
  PE --> STO
  PE -.registro A.-> DNS
  HUB -. logs do NSG .-> LAW
```

O desenho segue o modelo **hub-and-spoke**:

- O **hub** guarda o que é compartilhado: os private endpoints, suas zonas DNS privadas e espaço para um firewall e um
  gateway de VPN ou ExpressRoute no futuro.
- Cada **spoke** pertence a um workload, no seu próprio resource group, para que acesso e custo sejam separados por time.
- Os spokes têm peering **só com o hub**. Tráfego entre spokes não é possível até um firewall no hub roteá-lo; é
  isolamento intencional, não uma falha.

## Plano de endereços

| VNet | Faixa | Sub-redes |
| --- | --- | --- |
| Hub | `10.0.0.0/22` | `snet-shared-services` 10.0.0.0/24, `snet-private-endpoints` 10.0.1.0/24, 10.0.2.0/24 reservada para `AzureFirewallSubnet`, 10.0.3.0/27 reservada para `GatewaySubnet` |
| Spoke app | `10.1.0.0/22` | `snet-workload` 10.1.0.0/24 |
| Spoke data | `10.2.0.0/22` | `snet-workload` 10.2.0.0/24 |

Cada VNet recebe um `/22`, o que deixa espaço para quatro sub-redes `/24`. As faixas nunca se sobrepõem, então qualquer
spoke pode depois ser conectado à rede local ou a outra região sem renumerar.

## Fluxos de tráfego

| De | Para | Permitido por | Porta |
| --- | --- | --- | --- |
| Spokes, serviços compartilhados do hub | Private endpoints (`snet-private-endpoints`) | `AllowHttpsToPrivateEndpoints` | TCP 443 |
| Spokes | Serviços compartilhados do hub | `AllowHttpsFromSpokes` | TCP 443 |
| Serviços compartilhados do hub | Workload do spoke app | `AllowHttpsFromHub` | TCP 443 |
| Serviços compartilhados do hub | Workload do spoke data | `AllowSqlFromHub` | TCP 1433, 5432 |
| Probes do Azure Load Balancer | Workload do spoke app | `AllowAzureLoadBalancerInbound` | qualquer |
| Qualquer outra entrada | qualquer sub-rede | `DenyAllInbound` (prioridade 4096) | negado |
| Qualquer sub-rede | Internet | `DenyInternetOutbound` (prioridade 4096), e sem acesso de saída padrão | negado |

## Private Link e DNS

A storage account tem `public_network_access = Disabled`. Os clientes chegam a ela por um private endpoint no hub:

1. O endpoint recebe um IP privado em `snet-private-endpoints`.
2. O DNS zone group dele grava um registro A em `privatelink.blob.core.windows.net`, uma zona DNS privada no hub.
3. Essa zona está vinculada ao hub **e a todo spoke**, então `<conta>.blob.core.windows.net` resolve, pelo CNAME
   público, para o IP privado em toda a landing zone.
4. O NSG de `snet-private-endpoints` vale para o endpoint, porque a sub-rede tem
   `private_endpoint_network_policies = Enabled`.

Centralizar endpoints e zonas no hub significa uma zona por serviço para toda a landing zone, em vez de zonas
duplicadas por spoke que divergem com o tempo.

## Organização do repositório

```text
bootstrap/            uma vez: storage do state, identidades da CI, credenciais federadas, papéis
envs/dev/             a landing zone em si (resource groups, hub, spokes, storage, policy)
modules/
  nsg/                NSG com regras base de negação, validação e diagnóstico
  hub/                VNet hub, sub-redes + NSGs, zonas DNS privadas
  spoke/              VNet spoke, sub-redes + NSGs, peering nos dois sentidos, vínculos de DNS
  private-endpoint/   private endpoint com DNS zone group
scripts/check.sh      todas as checagens da CI, localmente, via Docker
website/              esta documentação (Docusaurus, inglês e pt-BR)
```
