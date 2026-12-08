---
sidebar_position: 3
---

# Custo e remoção

## Quanto custa

VNets, sub-redes, NSGs, peerings, resource groups, managed identities e atribuições de policy são gratuitos. O que se
paga, aproximadamente (confira na [calculadora de preços do Azure](https://azure.microsoft.com/pricing/calculator/) para
a sua região):

| Recurso | Custo aproximado |
| --- | --- |
| Private endpoint | cerca de US$ 7–10/mês, mais processamento por GB |
| Zona DNS privada | cerca de US$ 0,50/mês, mais consultas |
| Log Analytics | paga por GB ingerido; os logs de NSG de uma landing zone ociosa são mínimos |
| Storage accounts (state, workload) | centavos para poucos MB |
| Peering de VNet | por GB que atravessa o peering |

Uma implantação ociosa fica em torno de **US$ 10–15 por mês**. Azure Firewall, um gateway de VPN ou o Bastion
acrescentariam bem mais cada um, e por isso estão no roadmap e não são implantados por padrão.

## Remoção

Destrua primeiro a landing zone, depois o bootstrap.

```bash
cd envs/dev
terraform destroy
```

O bootstrap protege o state de propósito (`prevent_destroy` e uma trava `CanNotDelete`). Para removê-lo também, depois
que a landing zone sumir:

```bash
az lock delete --name do-not-delete-tfstate --resource-group rg-alz-tfstate \
  --resource-type Microsoft.Storage/storageAccounts --resource <conta do state>
# remova os blocos lifecycle { prevent_destroy = true } em bootstrap/main.tf e então:
cd bootstrap && terraform destroy
```

Blobs apagados continuam recuperáveis durante o soft delete (30 dias) até a própria conta ser apagada.
