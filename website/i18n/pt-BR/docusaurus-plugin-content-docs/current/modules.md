---
sidebar_position: 4
---

# Módulos

Quatro módulos locais, cada um com sua suíte de `terraform test` em `tests/`. São pequenos de propósito: quem revisa
deve conseguir ler um em poucos minutos.

## nsg

Um network security group cujas regras são dados, com proteções:

- acrescenta **`DenyAllInbound`** e **`DenyInternetOutbound`** na prioridade 4096 (as duas podem ser desligadas);
- recusa prioridades fora de 100–4000, prioridades repetidas na mesma direção e nomes repetidos;
- recusa **SSH, RDP ou todas as portas abertas para a internet** já no plan;
- escolhe para você o argumento singular ou plural do Azure (`destination_port_range` ou `destination_port_ranges`);
- opcionalmente envia os logs `NetworkSecurityGroupEvent` e `NetworkSecurityGroupRuleCounter` ao Log Analytics.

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

Cria a VNet hub, suas sub-redes (cada uma com um NSG do módulo `nsg`) e as zonas DNS do Private Link, vinculadas ao
hub. As sub-redes têm `default_outbound_access_enabled = false` e políticas de rede ativas para private endpoints.

`GatewaySubnet`, `AzureFirewallSubnet` e `AzureBastionSubnet` são recusadas aqui: têm regras especiais de NSG (ou não
aceitam NSG) e pertencem a módulos próprios.

| Saída | Descrição |
| --- | --- |
| `vnet_id`, `vnet_name` | a VNet hub |
| `subnet_ids`, `nsg_ids` | mapas por nome de sub-rede |
| `private_dns_zone_ids` | mapa por nome de zona, repassado aos spokes e endpoints |

## spoke

Cria uma VNet spoke com sub-redes e NSGs, **as duas metades do peering** (spoke→hub no resource group do spoke,
hub→spoke no do hub) e vincula as zonas DNS privadas do hub ao spoke. Adicionar um workload é uma entrada num mapa.

| Entrada | Padrão | Efeito |
| --- | --- | --- |
| `allow_forwarded_traffic` | `false` | ligue quando um firewall/NVA no hub encaminhar tráfego |
| `use_hub_gateway` | `false` | o spoke usa o gateway de VPN/ExpressRoute do hub (gateway transit nos dois lados) |

## private-endpoint

Um private endpoint com conexão automática e DNS zone group, para o Azure manter o registro A sincronizado. Recusa uma
lista vazia de zonas DNS, porque um endpoint sem DNS deixa os clientes resolvendo o endereço público.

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

## Testes

Os testes usam o `mock_provider` do Terraform, então rodam em segundos sem conta Azure:

```bash
scripts/check.sh test
```

Cobrem as regras base de negação, a validação de regras (SSH pela internet, prioridades repetidas e reservadas), as
flags de peering, gateway transit, associação de NSG em toda sub-rede, vínculos de DNS e o DNS zone group do endpoint:
18 execuções no total.
