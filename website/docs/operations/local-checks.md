---
sidebar_position: 2
---

# Run the checks locally

`scripts/check.sh` runs every CI check through Docker with pinned images, so you need nothing installed but Docker,
and your result matches CI.

```bash
scripts/check.sh all        # everything below, in order
scripts/check.sh fmt        # terraform fmt -check
scripts/check.sh validate   # terraform init -backend=false + validate, every root and module
scripts/check.sh test       # terraform test (mocked provider)
scripts/check.sh lint       # TFLint with the azurerm ruleset
scripts/check.sh checkov    # Checkov
scripts/check.sh secrets    # gitleaks
```

| Tool | Version | Image |
| --- | --- | --- |
| Terraform | 1.17.3 | `hashicorp/terraform` |
| TFLint | 0.66.0 (azurerm ruleset 0.33.0) | `ghcr.io/terraform-linters/tflint` |
| Checkov | 3.4.14 | `bridgecrew/checkov` |
| gitleaks | 8.30.1 | `ghcr.io/gitleaks/gitleaks` |

Providers are cached in `.tfcache/` (ignored by git), so the second run is fast.

## Docs site

```bash
cd website
npm ci
npm start                     # English, http://localhost:3000/azure-landing-zone/
npm start -- --locale pt-BR   # Portuguese
python3 ../scripts/check-translation.py
```
