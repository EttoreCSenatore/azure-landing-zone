#!/usr/bin/env python3
"""`npm audit` (production dependencies only) with a short list of accepted advisories, each with a reason.

Fails on any high or critical advisory that is not in ACCEPTED. Standard library only.
"""

import json
import subprocess
import sys

# GHSA -> reason. Review on every Docusaurus update; remove once a fixed version exists.
ACCEPTED = {
    "GHSA-fc5q-39xc-vjpf": "picomatch (ReDoS in extglob): only in the site's build tooling, with patterns from this "
    "repository; never shipped to the published site; no fixed release as of 2026-11-17",
}


def main() -> int:
    folder = sys.argv[1] if len(sys.argv) > 1 else "."
    out = subprocess.run(
        ["npm", "audit", "--omit=dev", "--json"], cwd=folder, capture_output=True, text=True, check=False
    ).stdout
    data = json.loads(out)
    new = []
    for name, v in data.get("vulnerabilities", {}).items():
        if v["severity"] not in ("high", "critical"):
            continue
        advisories = [x for x in v["via"] if isinstance(x, dict)]
        if not advisories:  # inherited from another package; the original advisory is checked there
            continue
        for a in advisories:
            ghsa = a["url"].rsplit("/", 1)[-1]
            if ghsa not in ACCEPTED:
                new.append(f"{name}: {a['title']} ({a['url']})")
    if new:
        print("security advisories not accepted:\n" + "\n".join(sorted(set(new))), file=sys.stderr)
        return 1
    print("ok: no high/critical advisory outside the accepted list")
    return 0


if __name__ == "__main__":
    sys.exit(main())
