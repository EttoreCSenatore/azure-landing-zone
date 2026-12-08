---
sidebar_position: 1
slug: /intro
---

# Introdução

**Azure Landing Zone** é uma base pequena e segura por padrão para o Azure, escrita em Terraform. Ela monta o que toda
aplicação numa assinatura precisa antes de chegar: redes, regras de tráfego, acesso privado aos serviços da
plataforma, um lugar para o state do Terraform e um pipeline que implanta tudo isso sem segredos guardados.

## O que ela cria

| Área | Recursos |
| --- | --- |
| Conectividade | VNet hub com sub-redes de serviços compartilhados e de private endpoints; uma VNet spoke por workload, com peering nos dois sentidos |
| Regras de tráfego | Um NSG por sub-rede, regras explícitas de negar toda entrada e negar saída para a internet, logs no Log Analytics |
| Private Link | Uma storage account sem acesso público, acessível só por um private endpoint e uma zona DNS privada no hub |
| Governança | Azure Policy: regiões permitidas e tag obrigatória em todo resource group |
| State | Storage account para o state do Terraform: só Entra ID (sem chaves), versionamento, soft delete, GZRS, trava contra exclusão |
| CI/CD | GitHub Actions com OIDC: uma identidade só de leitura faz o plan dos pull requests, uma identidade de escrita aplica só a partir de um environment protegido |

## Para quem é

- **Engenheiros de plataforma e cloud** que querem um ponto de partida legível em vez de um framework de 200 módulos.
- **Revisores e entrevistadores** que querem ver como as peças se encaixam: cada escolha está registrada em
  [Decisões](./project/decisions.md).
- **Quem está estudando** para trabalhos no estilo AZ-104/AZ-700: o plano de endereços, o peering e o DNS do Private
  Link são explicados passo a passo.

## Relação com as landing zones da Microsoft

O [Cloud Adoption Framework](https://learn.microsoft.com/azure/cloud-adoption-framework/ready/landing-zone/) da
Microsoft descreve landing zones corporativas com management groups, muitas assinaturas e um firewall central. Este
projeto mantém as mesmas ideias (hub-and-spoke, guardrails de policy, logs centralizados, DNS do Private Link no hub)
na escala de **uma assinatura**, para ser lido numa tarde e implantado por poucos dólares por mês. O
[Roadmap](./project/roadmap.md) lista os passos em direção ao modelo completo.

## Por onde seguir

1. [Início rápido](./quick-start.md): crie o state e as identidades, depois deixe a CI implantar.
2. [Arquitetura](./architecture.md): o diagrama de rede, o plano de endereços e os fluxos de tráfego.
3. [CI/CD com OIDC](./ci-cd-oidc.md): como o GitHub obtém um token do Entra ID sem segredo.
4. [Segurança](./security.md): o que é protegido, como, e os compromissos que restam.
