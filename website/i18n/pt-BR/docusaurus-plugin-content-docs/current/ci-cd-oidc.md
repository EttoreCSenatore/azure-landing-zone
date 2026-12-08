---
sidebar_position: 5
---

# CI/CD com OIDC do GitHub

O pipeline nunca guarda segredo do Azure. O GitHub emite um **token OIDC** de vida curta para cada job; o Entra ID o
troca por um token de acesso **só se** as claims do token baterem com uma credencial federada de uma das duas
managed identities.

## Como um job entra no Azure

```mermaid
sequenceDiagram
  participant J as Job do GitHub Actions
  participant G as Provedor OIDC do GitHub
  participant E as Entra ID
  participant A as Azure (ARM + Blob)
  J->>G: pede o token (permissions: id-token: write)
  G-->>J: JWT, sub = repo:dono/nome:pull_request
  J->>E: troca o JWT pelo client ID em ARM_CLIENT_ID
  E->>E: issuer, audience e subject batem com uma credencial federada?
  E-->>J: token de acesso (cerca de 1 hora)
  J->>A: terraform plan / apply, lease do state no blob
```

O próprio Terraform faz a troca: com `ARM_USE_OIDC=true`, o provider `azurerm` e o backend `azurerm` leem o endpoint de
token do GitHub no ambiente do job. Não é preciso um passo `azure/login`.

## Duas identidades, três subjects

| Identidade | Subject confiável | Papéis | Usada por |
| --- | --- | --- | --- |
| `id-alz-github-plan` | `repo:<repo>:pull_request` | Reader (assinatura), Storage Blob Data Contributor (só no container do state) | plan nos pull requests |
| `id-alz-github-plan` | `repo:<repo>:ref:refs/heads/main` | os mesmos | checagem semanal de drift |
| `id-alz-github-apply` | `repo:<repo>:environment:production` | Contributor + Resource Policy Contributor (assinatura), Storage Blob Data Contributor (container do state) | apply na main |

Por que essa separação importa:

- Um pull request, mesmo malicioso vindo de um colaborador, só consegue **ler** o Azure. A escrita no container do
  state é necessária porque o `terraform plan` pega um lease (trava) no blob do state.
- Acesso de escrita só existe dentro do **environment** `production`, que tem revisores obrigatórios. Um workflow em
  outra branch, ou sem o environment, recebe um token cujo subject não bate com nenhuma credencial.
- A identidade de apply é **Contributor**, não Owner: não consegue conceder papéis, então um pipeline comprometido não
  consegue dar acesso a si mesmo nem a outros.
- Pull requests de **forks** nunca recebem token OIDC, então só rodam as checagens estáticas do `ci.yml`.

## Workflows

| Workflow | Gatilho | O que faz |
| --- | --- | --- |
| `ci.yml` | todo push e pull request | fmt, validate, `terraform test`, TFLint, Checkov, gitleaks, build da documentação; publica a documentação a partir da `main` |
| `terraform.yml` → Plan | pull request que mexe em `envs/` ou `modules/` | `terraform plan`, resumo no resumo do job |
| `terraform.yml` → Apply | push na `main` | espera a aprovação, depois faz o plan e aplica exatamente esse arquivo de plan |
| `terraform.yml` → Drift | semanal, ou manual | `plan -detailed-exitcode`; falha quando o Azure não bate mais com a `main` |

Outros reforços nos workflows:

- toda action **fixada por SHA de commit** (o Dependabot mantém atualizadas);
- `permissions: contents: read` por padrão, `id-token: write` só nos jobs que entram no Azure;
- `persist-credentials: false` no checkout;
- um grupo de `concurrency` para dois applies nunca disputarem o lease do state;
- os jobs de Terraform ficam pulados até as variáveis do repositório existirem, então um fork novo tem CI verde.

## Variáveis do repositório

| Variável | Escopo | Valor vem de |
| --- | --- | --- |
| `AZURE_TENANT_ID`, `AZURE_SUBSCRIPTION_ID` | repositório | saídas do bootstrap |
| `AZURE_PLAN_CLIENT_ID` | repositório | `plan_client_id` |
| `TFSTATE_RESOURCE_GROUP`, `TFSTATE_STORAGE_ACCOUNT` | repositório | saídas do bootstrap |
| `AZURE_APPLY_CLIENT_ID` | environment `production` | `apply_client_id` |

```bash
terraform -chdir=bootstrap output -raw github_setup_commands
```
