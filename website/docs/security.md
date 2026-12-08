---
sidebar_position: 7
---

# Security

This page lists what the landing zone protects, how, and which trade-offs remain. To report a vulnerability, see
[SECURITY.md](https://github.com/EttoreCSenatore/azure-landing-zone/blob/main/SECURITY.md).

## Identity and access

- **No stored secrets.** CI signs in with GitHub OIDC and federated credentials; there is no client secret or
  certificate to leak or rotate.
- **Least privilege per job.** Pull requests use a Reader identity; only the approved `production` environment can write.
- **No role grants from CI.** The apply identity is Contributor plus Resource Policy Contributor, never Owner or User
  Access Administrator.
- **No storage keys.** Both storage accounts have shared keys disabled; data access requires an Entra ID identity
  with a data-plane role.

## Network

- **Deny by default.** Every subnet has an NSG with explicit `DenyAllInbound` and `DenyInternetOutbound` rules;
  Azure's implicit "allow VNet inbound" default never applies.
- **No implicit egress.** Subnets have `default_outbound_access_enabled = false`: a VM gets no internet access unless
  an explicit path (NAT gateway, firewall) is added.
- **No public data path.** The workload storage account has public network access disabled, no trusted-services
  bypass, and is reached only through its private endpoint.
- **Guardrails in code.** The NSG module refuses SSH, RDP or all ports from the internet at plan time.
- **Isolated spokes.** Spokes are not peered to each other.

## Governance

- Azure Policy limits deployments to the chosen region and requires an `environment` tag on resource groups.
- NSG events and rule counters go to a central Log Analytics workspace.
- A weekly drift check fails when someone changes Azure outside Terraform.

## Supply chain

- GitHub Actions pinned to commit SHAs; Terraform, TFLint, Checkov and gitleaks pinned to exact versions.
- Provider versions locked with `.terraform.lock.hcl`; Dependabot proposes updates for providers, actions and npm.
- Checkov and gitleaks run on every push; `npm audit` runs for the docs site.

## Accepted findings

Checkov reports nine findings that are skipped on purpose. Each skip has its reason next to the resource.

| Check | Resource | Reason |
| --- | --- | --- |
| CKV_AZURE_59 | state account | GitHub-hosted runners reach it over the internet; access is Entra ID only, no keys |
| CKV2_AZURE_33 | state account | a private endpoint for state needs a self-hosted runner in the VNet ([roadmap](./project/roadmap.md)) |
| CKV2_AZURE_1 | state account, workload account | Microsoft-managed keys with infrastructure encryption; customer-managed keys need a Key Vault (roadmap) |
| CKV_AZURE_33 | state account, workload account | queue logging: neither account has queues |
| CKV2_AZURE_21 | state container | blob read logging needs a workspace the bootstrap does not own yet (roadmap) |
| CKV_AZURE_59 | workload account | false positive: Checkov reads the deprecated argument; the account uses `public_network_access = "Disabled"` |
| CKV_AZURE_36 | workload account | intentional: `bypass = ["None"]`, so not even trusted Microsoft services skip the private endpoint |

## Known limitations

- **State account reachable from the internet** (with Entra ID only). Closing it needs a self-hosted runner inside the
  network; this is the main item on the roadmap.
- **No hub firewall.** East-west and egress inspection need Azure Firewall (about US$ 300+/month for Standard), left
  out to keep the demo cheap. The address range is reserved.
- **NSG flow logs** are not enabled: Azure retired NSG flow logs in favour of VNet flow logs, which are on the roadmap.
