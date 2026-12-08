---
sidebar_position: 2
---

# Decisions

Short records of the choices that shape the project, newest last. Each one says what was decided and why, so a
reviewer can disagree with the reason rather than guess it.

## D1. One subscription, hub-and-spoke

The landing zone targets **one subscription** with resource groups per concern. The full Cloud Adoption Framework model
(management groups, subscription vending) is the right end state for an enterprise but hides the networking and
identity work behind many layers. Starting small keeps every resource readable; the roadmap leads to the larger model.

## D2. Managed identities instead of app registrations

The CI identities are **user-assigned managed identities** with federated credentials. Unlike app registrations they
need no Entra ID directory role to create, cannot hold a client secret, and live in a resource group with normal Azure RBAC.

## D3. Two identities, scoped by OIDC subject

Plan and apply use different identities. The subject claim (`pull_request` vs `environment:production`) decides which
one a job can use, so the approval in the GitHub environment is enforced by Entra ID, not only by the workflow file.

## D4. No `azure/login` step

The azurerm provider and backend handle OIDC directly (`ARM_USE_OIDC=true`). One fewer third-party action to pin and
trust, and the token never passes through the Azure CLI.

## D5. Private endpoints centralised in the hub

Endpoints and their DNS zones live in the hub, and each zone is linked to every spoke. One zone per service avoids
the classic split-brain DNS of per-spoke zones, and the NSG on one subnet guards every endpoint.

## D6. Explicit deny rules in every NSG

Azure's implicit rules allow all VNet-to-VNet traffic, including across peerings. Explicit `DenyAllInbound` and
`DenyInternetOutbound` rules at priority 4096 make the intended posture visible in code and in the portal.

## D7. Validation in the module, not only in review

The NSG module refuses internet-exposed SSH/RDP and colliding priorities at plan time. Mistakes fail fast, in the
pull request, with a clear message.

## D8. Unit tests with mocked providers

`terraform test` with `mock_provider` checks module behaviour without Azure credentials, so tests run on every pull
request, including from forks, in seconds.

## D9. All checks runnable locally through Docker

`scripts/check.sh` is what CI runs. Contributors need only Docker, and a passing local run means a passing CI run.

## D10. Licences

Code under **Apache-2.0** (permissive, with a patent grant: fits infrastructure code that others copy into their own
repositories), docs under **CC BY-SA 4.0**.
