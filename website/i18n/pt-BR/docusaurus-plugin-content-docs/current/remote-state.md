---
sidebar_position: 6
---

# State remoto

O state do Terraform liga o código aos IDs reais dos recursos e pode conter atributos sensíveis, então ele recebe a
storage account mais rígida do projeto.

## A conta do state

| Configuração | Valor | Por quê |
| --- | --- | --- |
| `shared_access_key_enabled` | `false` | sem chaves de conta nem SAS: todo acesso é uma identidade do Entra ID com papel RBAC, e aparece nos logs |
| `default_to_oauth_authentication` | `true` | o portal também usa Entra ID |
| `min_tls_version` | `TLS1_2` | |
| `allow_nested_items_to_be_public` | `false` | nunca há acesso anônimo a blobs |
| `infrastructure_encryption_enabled` | `true` | criptografia dupla em repouso |
| Versionamento de blobs | ligado | toda gravação do state guarda a versão anterior |
| Soft delete (blobs e containers) | 30 dias | um state apagado pode ser restaurado |
| Replicação | `GZRS` | sobrevive à queda de uma zona, com cópia na região pareada |
| Trava de gerenciamento | `CanNotDelete` | a conta não pode ser apagada por engano |
| `prevent_destroy` | ligado | `terraform destroy` no bootstrap falha em vez de apagar o state |

## Configuração do backend

`envs/dev/versions.tf` usa uma **configuração parcial**: os nomes que mudam por instalação vêm de `-backend-config` no
init, então o código não guarda nenhum valor específico de instalação.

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
  -backend-config="storage_account_name=<conta do state>"
```

Cada ambiente usa sua própria `key` (por exemplo `prod/landing-zone.tfstate`), no mesmo container.

## Travamento

O backend azurerm trava pegando um **lease no blob**. Por isso até a identidade de plan, só de leitura, tem Storage
Blob Data Contributor no container (e só no container). Se um job for cancelado no meio, o lease expira sozinho; para
quebrá-lo à mão:

```bash
az storage blob lease break --auth-mode login \
  --account-name <conta do state> --container-name tfstate --blob-name dev/landing-zone.tfstate
```

## Recuperando um state ruim

1. Liste as versões: `az storage blob list --auth-mode login --include v --prefix dev/ ...`
2. Baixe a versão anterior à gravação ruim e confira com `terraform show`.
3. Promova-a com `az storage blob copy start` usando o ID da versão como origem.

## Migrando o state do bootstrap

O bootstrap começa com state local porque a conta ainda não existe. Depois do primeiro apply você pode movê-lo para a
conta que ele criou: acrescente um bloco `backend "azurerm" {}` com `key = "bootstrap.tfstate"` em
`bootstrap/versions.tf` e rode `terraform init -migrate-state` com os mesmos valores de `-backend-config`.
