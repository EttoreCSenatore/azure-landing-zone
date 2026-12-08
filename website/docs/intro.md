---
sidebar_position: 1
slug: /intro
---

# Introduction

**Azure Landing Zone** is a small, secure-by-default Azure foundation written in Terraform. It sets up what every
workload in a subscription needs before the first application arrives: networks, traffic rules, private access to
platform services, a place for Terraform state and a pipeline that deploys all of it without stored secrets.

## What it builds

| Area | Resources |
| --- | --- |
| Connectivity | Hub VNet with shared-services and private-endpoint subnets; one spoke VNet per workload, peered both ways |
| Traffic rules | One NSG per subnet, explicit deny-all-inbound and deny-internet-outbound rules, logs to Log Analytics |
| Private Link | A storage account with public access disabled, reachable only through a private endpoint and a hub-hosted private DNS zone |
| Governance | Azure Policy: allowed locations, and a required tag on every resource group |
| State | Azure Storage account for Terraform state: Entra ID only (no keys), versioning, soft delete, GZRS, delete lock |
| CI/CD | GitHub Actions with OIDC: a read-only identity plans pull requests, a write identity applies only from a protected environment |

## Who it is for

- **Platform and cloud engineers** who want a readable starting point instead of a 200-module framework.
- **Reviewers and interviewers** who want to see how the pieces fit: every design choice is written down in
  [Decisions](./project/decisions.md).
- **Learners** preparing for AZ-104/AZ-700-style work: the address plan, peering and Private Link DNS are explained step by step.

## How it relates to Microsoft's landing zones

Microsoft's [Cloud Adoption Framework](https://learn.microsoft.com/azure/cloud-adoption-framework/ready/landing-zone/)
describes enterprise-scale landing zones with management groups, many subscriptions and a central firewall. This
project keeps the same ideas (hub-and-spoke, policy guardrails, central logging, Private Link DNS in the hub) at the
scale of **one subscription**, so it can be read in an afternoon and deployed for a few dollars a month. The
[Roadmap](./project/roadmap.md) lists the steps toward the full model.

## Where to go next

1. [Quick start](./quick-start.md): bootstrap the state and identities, then let CI deploy.
2. [Architecture](./architecture.md): the network diagram, address plan and traffic flows.
3. [CI/CD with OIDC](./ci-cd-oidc.md): how GitHub gets a token from Entra ID without a secret.
4. [Security](./security.md): what is protected, how, and the trade-offs that remain.
