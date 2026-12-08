# Contributing

Thanks for helping. The short version:

1. Open an issue first for anything bigger than a fix, so we agree on the design and its cost.
2. Branch from `main`, keep one topic per pull request.
3. Run the same checks as CI. You only need Docker:

   ```bash
   scripts/check.sh all
   ```

   It runs `terraform fmt`, `validate` and `test`, TFLint, Checkov and gitleaks with pinned images.
4. Add a `terraform test` run for new module behaviour (see `modules/*/tests/`). The tests use a mocked
   provider, so they need no Azure account.
5. A new Checkov skip needs a reason in the `#checkov:skip=` comment **and** a line on the Security page.
6. Docs live in `website/` (Docusaurus). English is in `website/docs/`, Brazilian Portuguese in
   `website/i18n/pt-BR/docusaurus-plugin-content-docs/current/`. Change both; CI checks they keep the same structure.
   Preview with `cd website && npm ci && npm start` (or `npm start -- --locale pt-BR`).
7. Pull requests are squash-merged. Commits must not contain subscription IDs, tenant IDs or any credential.

By contributing you agree that your contribution is licensed under Apache-2.0 (code) and CC BY-SA 4.0 (docs).
See [CODE_OF_CONDUCT.md](CODE_OF_CONDUCT.md).

---

## Como contribuir (pt-BR)

1. Para algo maior que uma correção, abra uma issue antes (desenho e custo).
2. Crie uma branch a partir de `main`, um assunto por pull request.
3. Rode as mesmas checagens da CI, só com Docker: `scripts/check.sh all`.
4. Comportamento novo nos módulos ganha um `terraform test` (provider simulado, sem conta Azure).
5. Todo `#checkov:skip` precisa de motivo no comentário e na página de Segurança.
6. A documentação fica em `website/`: inglês em `website/docs/` e português em
   `website/i18n/pt-BR/docusaurus-plugin-content-docs/current/`. Atualize as duas versões.
7. Nada de IDs de assinatura, de tenant ou credenciais nos commits.
