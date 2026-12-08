---
sidebar_position: 2
---

# Início rápido

A implantação tem duas etapas. O **bootstrap** roda uma vez a partir da sua máquina e cria o que a CI precisa: a
storage account do state e duas identidades confiáveis via OIDC do GitHub. Depois disso, **toda mudança passa por um
pull request** e o GitHub Actions faz o plan e o apply.

## Requisitos

- Uma assinatura Azure em que você seja **Owner** (o bootstrap cria atribuições de papéis).
- [Azure CLI](https://learn.microsoft.com/cli/azure/install-azure-cli), Terraform 1.9 ou mais novo e o GitHub CLI.
- Uma cópia deste repositório no GitHub (fork ou "Use this template").

## 1. Bootstrap do state e das identidades da CI

```bash
az login
export ARM_SUBSCRIPTION_ID="$(az account show --query id -o tsv)"

cd bootstrap
cp terraform.tfvars.example terraform.tfvars   # defina github_repository = "<você>/azure-landing-zone"
terraform init
terraform apply
```

Isso cria:

- `rg-alz-tfstate` com a storage account do state (chaves desativadas, versionamento, soft delete, trava contra exclusão);
- `rg-alz-cicd-identity` com duas managed identities, `id-alz-github-plan` e `id-alz-github-apply`, suas credenciais
  federadas e seus papéis.

## 2. Guarde os IDs no GitHub

O bootstrap imprime os comandos exatos. Nenhum valor é segredo: são IDs, e um token só é emitido para um workflow do
seu repositório que corresponda a uma credencial federada.

```bash
terraform output -raw github_setup_commands | bash
```

## 3. Proteja o environment de produção

Em **Settings → Environments → production**, adicione você (ou seu time) como **required reviewers** e limite as
branches de implantação a `main`. A identidade de apply só confia em jobs que rodam nesse environment, então essa
aprovação é a porta na frente de toda mudança no Azure.

## 4. Abra um pull request

Mude algo em `envs/` ou `modules/`, por exemplo uma regra nova de NSG, e abra um pull request:

- a **CI** roda fmt, validate, testes unitários, TFLint, Checkov e gitleaks (sem acesso ao Azure);
- o **Terraform / Plan** entra com a identidade só de leitura e escreve o plan no resumo do job.

Faça o merge, aprove a implantação em `production`, e o **Terraform / Apply** aplica exatamente o plan mostrado.

## 5. Confira o resultado

```bash
az network vnet list -o table
az network private-endpoint list -o table
```

De uma VM em qualquer spoke, `nslookup <conta>.blob.core.windows.net` devolve um endereço `10.0.1.x`: o private endpoint.

:::tip Trabalhando localmente
Você pode rodar o mesmo plan da sua máquina com `az login` e
`terraform init -backend-config=resource_group_name=rg-alz-tfstate -backend-config=storage_account_name=<nome>`
dentro de `envs/dev`. Seu usuário precisa de **Storage Blob Data Contributor** no container do state.
:::
