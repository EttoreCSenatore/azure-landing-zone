---
sidebar_position: 6
---

# Remote state

Terraform state maps code to real resource IDs and can contain sensitive attributes, so it gets the strictest
storage account in the project.

## The state account

| Setting | Value | Why |
| --- | --- | --- |
| `shared_access_key_enabled` | `false` | no account keys or SAS: every access is an Entra ID identity with an RBAC role, and shows in the logs |
| `default_to_oauth_authentication` | `true` | the portal uses Entra ID too |
| `min_tls_version` | `TLS1_2` | |
| `allow_nested_items_to_be_public` | `false` | no anonymous blob access, ever |
| `infrastructure_encryption_enabled` | `true` | double encryption at rest |
| Blob versioning | on | every state write keeps the previous version |
| Soft delete (blobs and containers) | 30 days | a deleted state can be restored |
| Replication | `GZRS` | survives a zone outage, with a copy in the paired region |
| Management lock | `CanNotDelete` | the account cannot be deleted by mistake |
| `prevent_destroy` | on | `terraform destroy` on the bootstrap fails instead of deleting the state |

## Backend configuration

`envs/dev/versions.tf` uses a **partial configuration**: the names that differ per installation come from
`-backend-config` at init time, so the code holds no installation-specific value.

```hcl
backend "azurerm" {
  container_name   = "tfstate"
  key              = "dev/landing-zone.tfstate"
  use_azuread_auth = true
}
```

```bash
terraform init \
  -backend-config="resource_group_name=rg-alz-tfstate" \
  -backend-config="storage_account_name=<state account>"
```

Each environment uses its own `key` (for example `prod/landing-zone.tfstate`), in the same container.

## Locking

The azurerm backend locks by taking a **blob lease**. That is why even the read-only plan identity has Storage Blob
Data Contributor on the container (and only on the container). If a job is cancelled mid-run, the lease expires on its
own; to break it by hand:

```bash
az storage blob lease break --auth-mode login \
  --account-name <state account> --container-name tfstate --blob-name dev/landing-zone.tfstate
```

## Recovering a bad state

1. List versions: `az storage blob list --auth-mode login --include v --prefix dev/ ...`
2. Download the version from before the bad write, check it with `terraform show`.
3. Promote it with `az storage blob copy start` using the version ID as the source.

## Migrating the bootstrap state

The bootstrap starts with local state because the account does not exist yet. After the first apply you can move it
into the account it created: add a `backend "azurerm" {}` block with `key = "bootstrap.tfstate"` to
`bootstrap/versions.tf` and run `terraform init -migrate-state` with the same `-backend-config` values.
