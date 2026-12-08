---
sidebar_position: 2
---

# Rodar as checagens localmente

`scripts/check.sh` roda todas as checagens da CI via Docker com imagens fixadas, então você só precisa do Docker, e o
resultado bate com o da CI.

```bash
scripts/check.sh all        # tudo abaixo, em ordem
scripts/check.sh fmt        # terraform fmt -check
scripts/check.sh validate   # terraform init -backend=false + validate, em toda raiz e módulo
scripts/check.sh test       # terraform test (provider simulado)
scripts/check.sh lint       # TFLint com o ruleset do azurerm
scripts/check.sh checkov    # Checkov
scripts/check.sh secrets    # gitleaks
```

| Ferramenta | Versão | Imagem |
| --- | --- | --- |
| Terraform | 1.17.3 | `hashicorp/terraform` |
| TFLint | 0.66.0 (ruleset azurerm 0.33.0) | `ghcr.io/terraform-linters/tflint` |
| Checkov | 3.4.14 | `bridgecrew/checkov` |
| gitleaks | 8.30.1 | `ghcr.io/gitleaks/gitleaks` |

Os providers ficam em cache em `.tfcache/` (ignorado pelo git), então a segunda execução é rápida.

## Site de documentação

```bash
cd website
npm ci
npm start                     # inglês, http://localhost:3000/azure-landing-zone/
npm start -- --locale pt-BR   # português
python3 ../scripts/check-translation.py
```
