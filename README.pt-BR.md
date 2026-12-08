<p align="center"><img src="website/static/img/logo.svg" width="88" alt=""></p>

<h1 align="center">Azure Landing Zone</h1>

<p align="center">
  Uma base pequena e segura por padrão para o Azure em Terraform: redes hub-and-spoke, NSGs, Private Link e state
  remoto, implantada pelo GitHub Actions via OIDC, sem nenhum segredo guardado.
</p>

<p align="center">
  <a href="https://github.com/EttoreCSenatore/azure-landing-zone/actions/workflows/ci.yml"><img alt="CI" src="https://github.com/EttoreCSenatore/azure-landing-zone/actions/workflows/ci.yml/badge.svg"></a>
  <a href="LICENSE"><img alt="Licença: Apache-2.0" src="https://img.shields.io/badge/license-Apache--2.0-blue"></a>
  <img alt="Terraform" src="https://img.shields.io/badge/terraform-%E2%89%A51.9-7B42BC">
  <img alt="azurerm" src="https://img.shields.io/badge/azurerm-5.x-0063b1">
  <a href="https://ettorecsenatore.github.io/azure-landing-zone/pt-BR/"><img alt="Documentação" src="https://img.shields.io/badge/docs-English%20%7C%20pt--BR-0063b1"></a>
</p>

<p align="center">
  <a href="README.md">English</a> · <b>Português (BR)</b> ·
  <a href="https://ettorecsenatore.github.io/azure-landing-zone/pt-BR/">Documentação</a>
</p>

---

## O que ela cria

| Área | Recursos |
| --- | --- |
| **Conectividade** | VNet hub (serviços compartilhados + private endpoints) e um spoke por workload, com peering nos dois sentidos |
| **Regras de tráfego** | Um NSG por sub-rede com negação explícita de toda entrada e de saída para a internet; logs no Log Analytics |
| **Private Link** | Storage account sem acesso público, alcançada só por private endpoint e DNS privado no hub |
| **Governança** | Azure Policy: regiões permitidas, tag `environment` obrigatória nos resource groups |
| **State remoto** | Azure Storage só com Entra ID (chaves desativadas), versionamento, soft delete, GZRS, trava contra exclusão |
| **CI/CD** | OIDC do GitHub: identidade só de leitura faz o plan dos PRs; identidade de escrita aplica só a partir do environment protegido `production` |

```mermaid
flowchart LR
  PR[Pull request] -- OIDC --> P[id-github-plan · Reader]
  M[main + aprovação] -- OIDC --> A[id-github-apply · Contributor]
  P & A --> S[(tfstate · só Entra ID)]
  subgraph Azure
    H[Hub 10.0.0.0/22<br/>private endpoints + DNS] <--> S1[Spoke app 10.1.0.0/22]
    H <--> S2[Spoke data 10.2.0.0/22]
  end
  A --> Azure
```

## Início rápido

```bash
# 1. uma vez, da sua máquina (Owner na assinatura)
az login && export ARM_SUBSCRIPTION_ID="$(az account show --query id -o tsv)"
cd bootstrap && cp terraform.tfvars.example terraform.tfvars   # defina github_repository
terraform init && terraform apply
terraform output -raw github_setup_commands | bash             # IDs -> variáveis do GitHub (não são segredos)

# 2. adicione revisores obrigatórios ao environment "production" e abra um pull request
```

Passo a passo completo: [Início rápido](https://ettorecsenatore.github.io/azure-landing-zone/pt-BR/docs/quick-start).

## Checagens

Todas as checagens da CI rodam localmente só com Docker:

```bash
scripts/check.sh all   # fmt, validate, terraform test (18 execuções, provider simulado), TFLint, Checkov, gitleaks
```

## Organização do repositório

```text
bootstrap/          conta do state + identidades da CI (roda uma vez)
envs/dev/           a landing zone
modules/            nsg, hub, spoke, private-endpoint (cada um com tests/)
scripts/            check.sh, utilitários da documentação
website/            documentação Docusaurus, inglês + pt-BR
```

## Documentação

[Arquitetura](https://ettorecsenatore.github.io/azure-landing-zone/pt-BR/docs/architecture) ·
[Módulos](https://ettorecsenatore.github.io/azure-landing-zone/pt-BR/docs/modules) ·
[CI/CD com OIDC](https://ettorecsenatore.github.io/azure-landing-zone/pt-BR/docs/ci-cd-oidc) ·
[State remoto](https://ettorecsenatore.github.io/azure-landing-zone/pt-BR/docs/remote-state) ·
[Segurança](https://ettorecsenatore.github.io/azure-landing-zone/pt-BR/docs/security) ·
[Roadmap](https://ettorecsenatore.github.io/azure-landing-zone/pt-BR/docs/project/roadmap) ·
[Decisões](https://ettorecsenatore.github.io/azure-landing-zone/pt-BR/docs/project/decisions)

## Contribuição e segurança

Veja [CONTRIBUTING.md](CONTRIBUTING.md) e [CODE_OF_CONDUCT.md](CODE_OF_CONDUCT.md). Vulnerabilidades devem ser
relatadas em privado, como descrito no [SECURITY.md](SECURITY.md).

## Licença

Código: [Apache-2.0](LICENSE). Documentação: [CC BY-SA 4.0](LICENSE-DOCS.md). Veja o [NOTICE](NOTICE).
