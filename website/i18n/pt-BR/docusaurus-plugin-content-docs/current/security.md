---
sidebar_position: 7
---

# Segurança

Esta página lista o que a landing zone protege, como, e quais compromissos restam. Para relatar uma vulnerabilidade,
veja o [SECURITY.md](https://github.com/EttoreCSenatore/azure-landing-zone/blob/main/SECURITY.md).

## Identidade e acesso

- **Nenhum segredo guardado.** A CI entra com OIDC do GitHub e credenciais federadas; não há client secret nem
  certificado para vazar ou rotacionar.
- **Menor privilégio por job.** Pull requests usam uma identidade Reader; só o environment `production` aprovado escreve.
- **A CI não concede papéis.** A identidade de apply é Contributor mais Resource Policy Contributor, nunca Owner nem
  User Access Administrator.
- **Sem chaves de storage.** As duas storage accounts têm chaves compartilhadas desativadas; acesso aos dados exige
  uma identidade do Entra ID com papel de data plane.

## Rede

- **Negar por padrão.** Toda sub-rede tem um NSG com regras explícitas `DenyAllInbound` e `DenyInternetOutbound`;
  o padrão implícito do Azure de "permitir entrada da VNet" nunca vale.
- **Sem saída implícita.** As sub-redes têm `default_outbound_access_enabled = false`: uma VM não tem internet a menos
  que um caminho explícito (NAT gateway, firewall) seja adicionado.
- **Nenhum caminho público aos dados.** A storage account do workload tem acesso público desativado, sem exceção para
  serviços confiáveis, e só é alcançada pelo private endpoint.
- **Proteções no código.** O módulo de NSG recusa SSH, RDP ou todas as portas vindas da internet já no plan.
- **Spokes isolados.** Os spokes não têm peering entre si.

## Governança

- O Azure Policy limita as implantações à região escolhida e exige a tag `environment` nos resource groups.
- Eventos e contadores de regras dos NSGs vão para um workspace central do Log Analytics.
- Uma checagem semanal de drift falha quando alguém muda o Azure fora do Terraform.

## Cadeia de suprimentos

- Actions do GitHub fixadas por SHA de commit; Terraform, TFLint, Checkov e gitleaks fixados em versões exatas.
- Versões dos providers travadas com `.terraform.lock.hcl`; o Dependabot propõe atualizações de providers, actions e npm.
- Checkov e gitleaks rodam a cada push; `npm audit` roda para o site de documentação.

## Achados aceitos

O Checkov aponta nove achados pulados de propósito. Cada um tem o motivo ao lado do recurso.

| Checagem | Recurso | Motivo |
| --- | --- | --- |
| CKV_AZURE_59 | conta do state | runners hospedados pelo GitHub chegam a ela pela internet; acesso só por Entra ID, sem chaves |
| CKV2_AZURE_33 | conta do state | um private endpoint para o state precisa de um runner próprio dentro da VNet ([roadmap](./project/roadmap.md)) |
| CKV2_AZURE_1 | conta do state, conta do workload | chaves gerenciadas pela Microsoft com criptografia de infraestrutura; chaves do cliente precisam de um Key Vault (roadmap) |
| CKV_AZURE_33 | conta do state, conta do workload | log de filas: nenhuma das contas tem filas |
| CKV2_AZURE_21 | container do state | log de leitura de blobs precisa de um workspace que o bootstrap ainda não tem (roadmap) |
| CKV_AZURE_59 | conta do workload | falso positivo: o Checkov lê o argumento obsoleto; a conta usa `public_network_access = "Disabled"` |
| CKV_AZURE_36 | conta do workload | intencional: `bypass = ["None"]`, então nem serviços confiáveis da Microsoft contornam o private endpoint |

## Limitações conhecidas

- **Conta do state acessível pela internet** (só com Entra ID). Fechá-la exige um runner próprio dentro da rede; é o
  principal item do roadmap.
- **Sem firewall no hub.** Inspeção leste-oeste e de saída exige Azure Firewall (cerca de US$ 300+/mês no Standard),
  deixado de fora para manter a demonstração barata. A faixa de endereços está reservada.
- **Flow logs de NSG** não estão ativos: o Azure aposentou os flow logs de NSG em favor dos flow logs de VNet, que
  estão no roadmap.
