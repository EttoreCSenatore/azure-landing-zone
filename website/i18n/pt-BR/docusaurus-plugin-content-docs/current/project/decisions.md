---
sidebar_position: 2
---

# Decisões

Registros curtos das escolhas que dão forma ao projeto, a mais recente por último. Cada um diz o que foi decidido e
por quê, para quem revisa poder discordar do motivo em vez de adivinhá-lo.

## D1. Uma assinatura, hub-and-spoke

A landing zone mira **uma assinatura**, com resource groups por responsabilidade. O modelo completo do Cloud Adoption
Framework (management groups, criação automática de assinaturas) é o destino certo para uma empresa, mas esconde o
trabalho de rede e identidade atrás de muitas camadas. Começar pequeno deixa cada recurso legível; o roadmap leva ao
modelo maior.

## D2. Managed identities em vez de app registrations

As identidades da CI são **managed identities atribuídas pelo usuário** com credenciais federadas. Ao contrário de app
registrations, não exigem papel de diretório no Entra ID para criar, não podem ter client secret e vivem num resource
group com RBAC normal do Azure.

## D3. Duas identidades, separadas pelo subject do OIDC

Plan e apply usam identidades diferentes. A claim de subject (`pull_request` ou `environment:production`) decide qual
delas um job pode usar, então a aprovação no environment do GitHub é garantida pelo Entra ID, não só pelo arquivo do
workflow.

## D4. Sem passo `azure/login`

O provider e o backend azurerm tratam o OIDC diretamente (`ARM_USE_OIDC=true`). É uma action de terceiros a menos para
fixar e confiar, e o token nunca passa pelo Azure CLI.

## D5. Private endpoints centralizados no hub

Os endpoints e suas zonas DNS ficam no hub, e cada zona é vinculada a todo spoke. Uma zona por serviço evita o clássico
DNS dividido de zonas por spoke, e o NSG de uma única sub-rede protege todos os endpoints.

## D6. Regras explícitas de negação em todo NSG

As regras implícitas do Azure permitem todo tráfego entre VNets, inclusive pelos peerings. Regras explícitas
`DenyAllInbound` e `DenyInternetOutbound` na prioridade 4096 deixam a postura pretendida visível no código e no portal.

## D7. Validação no módulo, não só na revisão

O módulo de NSG recusa SSH/RDP expostos à internet e prioridades em conflito já no plan. O erro aparece cedo, no pull
request, com uma mensagem clara.

## D8. Testes unitários com providers simulados

`terraform test` com `mock_provider` confere o comportamento dos módulos sem credenciais do Azure, então os testes
rodam em todo pull request, inclusive de forks, em segundos.

## D9. Todas as checagens executáveis localmente via Docker

`scripts/check.sh` é o que a CI roda. Quem contribui só precisa do Docker, e uma execução local que passa significa
uma CI que passa.

## D10. Licenças

Código sob **Apache-2.0** (permissiva, com concessão de patentes: combina com código de infraestrutura que outras
pessoas copiam para os próprios repositórios), documentação sob **CC BY-SA 4.0**.
