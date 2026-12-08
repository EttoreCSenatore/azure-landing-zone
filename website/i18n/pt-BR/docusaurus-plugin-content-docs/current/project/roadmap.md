---
sidebar_position: 1
---

# Roadmap

## Feito

- **v0.1** (2026-12): redes hub-and-spoke, módulo de NSG com proteções, private endpoint com DNS no hub, guardrails de
  Azure Policy, state remoto só com Entra ID, workflows de plan/apply/drift com OIDC do GitHub, testes unitários,
  TFLint, Checkov, gitleaks, site de documentação em inglês e português.

## Próximos passos

| Passo | O quê | Por quê |
| --- | --- | --- |
| R1 | **Implantar e registrar**: aplicar numa assinatura real, pôr capturas de tela e a prova com `nslookup` na documentação | mostrar funcionando, não só planejado |
| R2 | **Runner próprio no hub** (Container Apps job ou VM scale set) e private endpoint para a conta do state | fecha o último data plane acessível pela internet |
| R3 | **Azure Firewall (Basic) no hub** com route tables nos spokes; ligar `allow_forwarded_traffic` | inspeção entre spokes e de saída |
| R4 | **Flow logs de VNet** e Traffic Analytics; configurações de diagnóstico de blob na conta do state | trilha de auditoria de rede e do state |
| R5 | **Chaves gerenciadas pelo cliente** no Key Vault (com seu próprio private endpoint) | fecha o CKV2_AZURE_1 |
| R6 | **Ambiente prod** (`envs/prod`) com key de state, identidade e aprovadores próprios | promoção entre ambientes |
| R7 | **Management groups e initiatives de policy** (biblioteca Azure Landing Zones) | de uma assinatura rumo ao modelo enterprise-scale |
| R8 | **Guardrails de custo**: budgets e alertas em Terraform, Infracost nos pull requests | ver o preço de uma mudança antes do merge |
