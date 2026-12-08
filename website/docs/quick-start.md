---
sidebar_position: 2
---

# Quick start

Deploying takes two stages. The **bootstrap** runs once from your machine and creates what CI needs to run: the state
account and two identities trusted through GitHub OIDC. After that, **every change goes through a pull request** and
GitHub Actions plans and applies it.

## Requirements

- An Azure subscription where you are **Owner** (the bootstrap creates role assignments).
- [Azure CLI](https://learn.microsoft.com/cli/azure/install-azure-cli), Terraform 1.9 or newer, and the GitHub CLI.
- A copy of this repository on GitHub (fork or "Use this template").

## 1. Bootstrap the state and the CI identities

```bash
az login
export ARM_SUBSCRIPTION_ID="$(az account show --query id -o tsv)"

cd bootstrap
cp terraform.tfvars.example terraform.tfvars   # set github_repository = "<you>/azure-landing-zone"
terraform init
terraform apply
```

This creates:

- `rg-alz-tfstate` with the state storage account (keys disabled, versioning, soft delete, delete lock);
- `rg-alz-cicd-identity` with two user-assigned managed identities, `id-alz-github-plan` and `id-alz-github-apply`,
  their federated credentials and their role assignments.

## 2. Store the IDs in GitHub

The bootstrap prints the exact commands. None of the values is a secret: they are IDs, and a token can only be
obtained by a workflow of your repository that matches a federated credential.

```bash
terraform output -raw github_setup_commands | bash
```

## 3. Protect the production environment

In **Settings → Environments → production**, add yourself (or your team) as **required reviewers** and limit
deployment branches to `main`. The apply identity only trusts jobs that run in this environment, so this approval is
the gate in front of every change to Azure.

## 4. Open a pull request

Change something under `envs/` or `modules/`, for example a new NSG rule, and open a pull request:

- **CI** runs fmt, validate, unit tests, TFLint, Checkov and gitleaks (no Azure access needed);
- **Terraform / Plan** signs in with the read-only identity and writes the plan to the job summary.

Merge it, approve the `production` deployment, and **Terraform / Apply** applies exactly the plan it shows.

## 5. Check the result

```bash
az network vnet list -o table
az network private-endpoint list -o table
```

From a VM in any spoke, `nslookup <account>.blob.core.windows.net` returns a `10.0.1.x` address: the private endpoint.

:::tip Working locally
You can run the same plan from your machine with `az login` and
`terraform init -backend-config=resource_group_name=rg-alz-tfstate -backend-config=storage_account_name=<name>`
inside `envs/dev`. Your user needs **Storage Blob Data Contributor** on the state container.
:::
