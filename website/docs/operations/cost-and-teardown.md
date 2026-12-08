---
sidebar_position: 3
---

# Cost and teardown

## What it costs

VNets, subnets, NSGs, peerings, resource groups, managed identities and policy assignments are free. What you pay
for, approximately (check the [Azure pricing calculator](https://azure.microsoft.com/pricing/calculator/) for your region):

| Resource | Approximate cost |
| --- | --- |
| Private endpoint | about US$ 7–10/month, plus per-GB processing |
| Private DNS zone | about US$ 0.50/month, plus queries |
| Log Analytics | pay per GB ingested; NSG logs of an idle landing zone are tiny |
| Storage accounts (state, workload) | cents for a few MB |
| VNet peering | per GB that crosses the peering |

An idle deployment stays around **US$ 10–15 per month**. Azure Firewall, a VPN gateway or Bastion would each add
much more, which is why they are on the roadmap and not deployed by default.

## Teardown

Destroy the landing zone first, then the bootstrap.

```bash
cd envs/dev
terraform destroy
```

The bootstrap protects the state on purpose (`prevent_destroy` and a `CanNotDelete` lock). To remove it too, after
the landing zone is gone:

```bash
az lock delete --name do-not-delete-tfstate --resource-group rg-alz-tfstate \
  --resource-type Microsoft.Storage/storageAccounts --resource <state account>
# remove the lifecycle { prevent_destroy = true } blocks in bootstrap/main.tf, then:
cd bootstrap && terraform destroy
```

Deleted blobs remain recoverable for the soft-delete period (30 days) until the account itself is deleted.
