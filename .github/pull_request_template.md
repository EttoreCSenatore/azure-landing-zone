## What and why

<!-- What does this change, and why? Link the issue or roadmap item. -->

## Checklist

- [ ] `scripts/check.sh all` passes (fmt, validate, test, tflint, checkov, gitleaks)
- [ ] New behaviour has a `terraform test` run, or a reason why not
- [ ] Any new Checkov skip has a written reason next to it and in the Security page
- [ ] Docs updated in English and pt-BR (`scripts/check-translation.py` passes)
- [ ] The Terraform plan in the job summary shows only the expected changes
