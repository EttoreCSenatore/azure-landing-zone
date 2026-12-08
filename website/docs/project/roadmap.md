---
sidebar_position: 1
---

# Roadmap

## Done

- **v0.1** (2026-12): hub-and-spoke networks, NSG module with guardrails, private endpoint with hub DNS, Azure Policy
  guardrails, remote state with Entra ID only, GitHub OIDC plan/apply/drift workflows, unit tests, TFLint, Checkov,
  gitleaks, docs site in English and Portuguese.

## Next

| Step | What | Why |
| --- | --- | --- |
| R1 | **Deploy and record it**: apply in a real subscription, add screenshots and `nslookup` proof to the docs | show it working, not only planned |
| R2 | **Self-hosted runner in the hub** (Container Apps job or VM scale set) and a private endpoint for the state account | closes the last internet-reachable data plane |
| R3 | **Azure Firewall (Basic) in the hub** with route tables in the spokes; enable `allow_forwarded_traffic` | spoke-to-spoke and egress inspection |
| R4 | **VNet flow logs** and Traffic Analytics; blob diagnostic settings on the state account | network and state audit trail |
| R5 | **Customer-managed keys** in Key Vault (with its own private endpoint) | closes CKV2_AZURE_1 |
| R6 | **prod environment** (`envs/prod`) with its own state key, identity and approvers | promotion between environments |
| R7 | **Management groups and policy initiatives** (Azure Landing Zones library) | from one subscription toward the enterprise-scale model |
| R8 | **Cost guardrails**: budgets and alerts in Terraform, Infracost in pull requests | see the price of a change before merging |
