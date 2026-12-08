---
sidebar_position: 1
---

# Adicionar um spoke

Um workload novo é uma entrada em `envs/dev/terraform.tfvars`. O módulo `spoke` cria o resource group, a VNet, as
sub-redes, os NSGs, as duas metades do peering e os vínculos de DNS privado.

## 1. Escolha uma faixa livre

Pegue o próximo `/22` do [plano de endereços](../architecture.md#plano-de-endereços), por exemplo `10.3.0.0/22`.

## 2. Adicione o spoke

```hcl
spokes = {
  # ...spokes existentes...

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

## 3. Deixe o spoke alcançar os private endpoints

Acrescente `10.3.0.0/22` em `source_address_prefixes` de `AllowHttpsToPrivateEndpoints` (e de `AllowHttpsFromSpokes`,
se o workload usar serviços compartilhados) nas sub-redes do hub.

## 4. Abra um pull request

O plan no resumo do job deve mostrar só recursos novos: um resource group, uma VNet, suas sub-redes, NSGs e
associações, dois peerings, um vínculo de DNS, e atualizações nos NSGs do hub. Qualquer outra coisa é motivo para parar
e olhar.
