<p align="center"><img src="website/static/img/logo.svg" width="88" alt=""></p>

<h1 align="center">Azure Landing Zone</h1>

<p align="center">
  A small, secure-by-default Azure foundation in Terraform: hub-and-spoke networks, NSGs, Private Link and remote
  state, deployed by GitHub Actions through OIDC with no stored secrets.
</p>

<p align="center">
  <a href="https://github.com/EttoreCSenatore/azure-landing-zone/actions/workflows/ci.yml"><img alt="CI" src="https://github.com/EttoreCSenatore/azure-landing-zone/actions/workflows/ci.yml/badge.svg"></a>
  <a href="LICENSE"><img alt="License: Apache-2.0" src="https://img.shields.io/badge/license-Apache--2.0-blue"></a>
  <img alt="Terraform" src="https://img.shields.io/badge/terraform-%E2%89%A51.9-7B42BC">
  <img alt="azurerm" src="https://img.shields.io/badge/azurerm-5.x-0063b1">
  <a href="https://ettorecsenatore.github.io/azure-landing-zone/"><img alt="Docs" src="https://img.shields.io/badge/docs-English%20%7C%20pt--BR-0063b1"></a>
</p>

<p align="center">
  <b>English</b> · <a href="README.pt-BR.md">Português (BR)</a> ·
  <a href="https://ettorecsenatore.github.io/azure-landing-zone/">Documentation</a>
</p>

---

## What it builds

| Area | Resources |
| --- | --- |
| **Connectivity** | Hub VNet (shared services + private endpoints) and one spoke per workload, peered both ways |
| **Traffic rules** | One NSG per subnet with explicit deny-all-inbound and deny-internet-outbound; logs to Log Analytics |
| **Private Link** | Storage account with public access disabled, reached only through a private endpoint and hub private DNS |
| **Governance** | Azure Policy: allowed locations, required `environment` tag on resource groups |
| **Remote state** | Azure Storage with Entra ID only (keys disabled), versioning, soft delete, GZRS, delete lock |
| **CI/CD** | GitHub OIDC: read-only identity plans PRs; write identity applies only from the protected `production` environment |

```mermaid
flowchart LR
  PR[Pull request] -- OIDC --> P[id-github-plan · Reader]
  M[main + approval] -- OIDC --> A[id-github-apply · Contributor]
  P & A --> S[(tfstate · Entra ID only)]
  subgraph Azure
    H[Hub 10.0.0.0/22<br/>private endpoints + DNS] <--> S1[Spoke app 10.1.0.0/22]
    H <--> S2[Spoke data 10.2.0.0/22]
  end
  A --> Azure
```

## Quick start

```bash
# 1. once, from your machine (Owner on the subscription)
az login && export ARM_SUBSCRIPTION_ID="$(az account show --query id -o tsv)"
cd bootstrap && cp terraform.tfvars.example terraform.tfvars   # set github_repository
terraform init && terraform apply
terraform output -raw github_setup_commands | bash             # IDs -> GitHub variables (not secrets)

# 2. add required reviewers to the "production" environment, then open a pull request
```

Full walkthrough: [Quick start](https://ettorecsenatore.github.io/azure-landing-zone/docs/quick-start).

## Checks

Every CI check runs locally with only Docker:

```bash
scripts/check.sh all   # fmt, validate, terraform test (18 runs, mocked provider), TFLint, Checkov, gitleaks
```

## Repository layout

```text
bootstrap/          state account + CI identities (run once)
envs/dev/           the landing zone
modules/            nsg, hub, spoke, private-endpoint (each with tests/)
scripts/            check.sh, docs helpers
website/            Docusaurus docs, English + pt-BR
```

## Documentation

[Architecture](https://ettorecsenatore.github.io/azure-landing-zone/docs/architecture) ·
[Modules](https://ettorecsenatore.github.io/azure-landing-zone/docs/modules) ·
[CI/CD with OIDC](https://ettorecsenatore.github.io/azure-landing-zone/docs/ci-cd-oidc) ·
[Remote state](https://ettorecsenatore.github.io/azure-landing-zone/docs/remote-state) ·
[Security](https://ettorecsenatore.github.io/azure-landing-zone/docs/security) ·
[Roadmap](https://ettorecsenatore.github.io/azure-landing-zone/docs/project/roadmap) ·
[Decisions](https://ettorecsenatore.github.io/azure-landing-zone/docs/project/decisions)

## Contributing and security

See [CONTRIBUTING.md](CONTRIBUTING.md) and [CODE_OF_CONDUCT.md](CODE_OF_CONDUCT.md). Report vulnerabilities privately,
as described in [SECURITY.md](SECURITY.md).

## License

Code: [Apache-2.0](LICENSE). Documentation: [CC BY-SA 4.0](LICENSE-DOCS.md). See [NOTICE](NOTICE).
