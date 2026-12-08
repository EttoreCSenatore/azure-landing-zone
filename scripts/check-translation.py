#!/usr/bin/env python3
"""Check that every English docs page has a pt-BR page with the same structure.

English lives in `website/docs/`, Brazilian Portuguese in
`website/i18n/pt-BR/docusaurus-plugin-content-docs/current/`. Fails when a translation is missing
or when the number of headings, code blocks or images differs (a sign one version fell behind).
Standard library only.
"""

import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent / "website"
EN = ROOT / "docs"
PT = ROOT / "i18n" / "pt-BR" / "docusaurus-plugin-content-docs" / "current"


def structure(text: str) -> tuple[int, int, int]:
    body = re.sub(r"\A---\n.*?\n---\n", "", text, flags=re.S)
    code_blocks = body.count("```") // 2
    no_code = re.sub(r"```.*?```", "", body, flags=re.S)
    headings = len(re.findall(r"^#{1,4} ", no_code, flags=re.M))
    images = len(re.findall(r"!\[[^\]]*\]\(|<img ", no_code))
    return headings, code_blocks, images


def main() -> int:
    problems = []
    pages = sorted(EN.rglob("*.md*"))
    for en in pages:
        rel = en.relative_to(EN)
        pt = PT / rel
        if not pt.exists():
            problems.append(f"missing pt-BR translation of {rel}")
            continue
        a, b = structure(en.read_text(encoding="utf-8")), structure(pt.read_text(encoding="utf-8"))
        if a != b:
            problems.append(f"{rel}: different structure (headings, code blocks, images) en={a} pt-BR={b}")
    for pt in sorted(PT.rglob("*.md*")):
        if not (EN / pt.relative_to(PT)).exists():
            problems.append(f"pt-BR page without an English original: {pt.relative_to(PT)}")
    if problems:
        print("\n".join(problems), file=sys.stderr)
        return 1
    print(f"ok: {len(pages)} pages, each with a pt-BR translation of the same structure")
    return 0


if __name__ == "__main__":
    sys.exit(main())
