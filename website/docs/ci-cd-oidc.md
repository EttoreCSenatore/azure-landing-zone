---
sidebar_position: 5
---

# CI/CD with GitHub OIDC

The pipeline never stores an Azure secret. GitHub issues a short-lived **OIDC token** to each job; Entra ID exchanges it
for an access token **only if** the token's claims match a federated credential on one of the two managed identities.

## How a job signs in

```mermaid
sequenceDiagram
  participant J as GitHub Actions job
  participant G as GitHub OIDC provider
  participant E as Entra ID
  participant A as Azure (ARM + Blob)
  J->>G: request token (permissions: id-token: write)
  G-->>J: JWT, sub = repo:owner/name:pull_request
  J->>E: exchange JWT for the client ID in ARM_CLIENT_ID
  E->>E: issuer, audience and subject match a federated credential?
  E-->>J: access token (about 1 hour)
  J->>A: terraform plan / apply, state lease on the blob
```

Terraform does the exchange itself: with `ARM_USE_OIDC=true` both the `azurerm` provider and the `azurerm` backend
read GitHub's token endpoint from the job environment. No `azure/login` step is needed.

## Two identities, three subjects

| Identity | Trusted subject | Roles | Used by |
| --- | --- | --- | --- |
| `id-alz-github-plan` | `repo:<repo>:pull_request` | Reader (subscription), Storage Blob Data Contributor (state container only) | plan on pull requests |
| `id-alz-github-plan` | `repo:<repo>:ref:refs/heads/main` | same | weekly drift check |
| `id-alz-github-apply` | `repo:<repo>:environment:production` | Contributor + Resource Policy Contributor (subscription), Storage Blob Data Contributor (state container) | apply on main |

Why this split matters:

- A pull request, even a malicious one from a collaborator, can only **read** Azure. Blob write on the state container
  is needed because `terraform plan` takes a lease (lock) on the state blob.
- Write access exists only inside the `production` **environment**, which has required reviewers. A workflow on any
  other branch, or without the environment, receives a token whose subject matches no credential.
- The apply identity is **Contributor**, not Owner: it cannot grant roles, so a compromised pipeline cannot hand out
  access to itself or others.
- Pull requests from **forks** never receive an OIDC token, so they run only the static checks in `ci.yml`.

## Workflows

| Workflow | Trigger | What it does |
| --- | --- | --- |
| `ci.yml` | every push and pull request | fmt, validate, `terraform test`, TFLint, Checkov, gitleaks, docs build; deploys the docs from `main` |
| `terraform.yml` → Plan | pull request touching `envs/` or `modules/` | `terraform plan`, summary in the job summary |
| `terraform.yml` → Apply | push to `main` | waits for approval, then plans and applies that exact plan file |
| `terraform.yml` → Drift | weekly, or manual | `plan -detailed-exitcode`; fails when Azure no longer matches `main` |

Other hardening in the workflows:

- every action is **pinned to a commit SHA** (Dependabot keeps them current);
- `permissions: contents: read` by default, `id-token: write` only on jobs that sign in;
- `persist-credentials: false` on checkout;
- a `concurrency` group so two applies never race for the state lease;
- the Terraform jobs stay skipped until the repository variables exist, so a fresh fork has green CI.

## Repository variables

| Variable | Scope | Set from |
| --- | --- | --- |
| `AZURE_TENANT_ID`, `AZURE_SUBSCRIPTION_ID` | repository | bootstrap outputs |
| `AZURE_PLAN_CLIENT_ID` | repository | `plan_client_id` |
| `TFSTATE_RESOURCE_GROUP`, `TFSTATE_STORAGE_ACCOUNT` | repository | bootstrap outputs |
| `AZURE_APPLY_CLIENT_ID` | environment `production` | `apply_client_id` |

```bash
terraform -chdir=bootstrap output -raw github_setup_commands
```
