#!/usr/bin/env bash
# Run every CI check locally through Docker, so no Terraform/TFLint/Checkov install is needed.
# Usage: scripts/check.sh [fmt|validate|test|lint|checkov|secrets|all]
set -euo pipefail

TF_VERSION="${TF_VERSION:-1.17.3}"
TFLINT_IMAGE="ghcr.io/terraform-linters/tflint:v0.66.0"
CHECKOV_IMAGE="bridgecrew/checkov:3.4.14"
GITLEAKS_IMAGE="ghcr.io/gitleaks/gitleaks:v8.30.1"
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
ROOTS=(bootstrap envs/dev)
MODULES=(modules/nsg modules/hub modules/spoke modules/private-endpoint)

docker_run() {
  docker run --rm -u "$(id -u):$(id -g)" -e HOME=/tmp -e TF_PLUGIN_CACHE_DIR=/w/.tfcache -e TFLINT_PLUGIN_DIR=/w/.tfcache/tflint -e GITHUB_TOKEN \
    -v "$ROOT":/w -w /w "$@"
}
tf() { docker_run "hashicorp/terraform:${TF_VERSION}" "$@"; }

mkdir -p "$ROOT/.tfcache/tflint"

fmt() { echo "== terraform fmt"; tf fmt -recursive -check -diff; }

validate() {
  for d in "${ROOTS[@]}" "${MODULES[@]}"; do
    echo "== terraform validate $d"
    tf -chdir="$d" init -backend=false -input=false -no-color >/dev/null
    tf -chdir="$d" validate -no-color
  done
}

unit_test() {
  for d in "${MODULES[@]}"; do
    [ -d "$ROOT/$d/tests" ] || continue
    echo "== terraform test $d"
    tf -chdir="$d" init -backend=false -input=false -no-color >/dev/null
    tf -chdir="$d" test -no-color
  done
}

lint() {
  local rc=0
  for d in "${ROOTS[@]}" "${MODULES[@]}"; do
    echo "== tflint $d"
    docker_run --entrypoint sh "$TFLINT_IMAGE" -c \
      "tflint --init --config=/w/.tflint.hcl >/dev/null && tflint --config=/w/.tflint.hcl --chdir=$d --format=compact" || rc=1
  done
  return "$rc"
}

checkov() {
  echo "== checkov"
  docker_run "$CHECKOV_IMAGE" -d /w --framework terraform --quiet --compact \
    --skip-path .tfcache --skip-path .terraform --skip-path website
}

secrets() {
  echo "== gitleaks"
  docker run --rm -v "$ROOT":/repo:ro "$GITLEAKS_IMAGE" detect --source /repo --no-git --redact -v
}

case "${1:-all}" in
  fmt) fmt ;;
  validate) validate ;;
  test) unit_test ;;
  lint) lint ;;
  checkov) checkov ;;
  secrets) secrets ;;
  all) fmt; validate; unit_test; lint; checkov; secrets ;;
  *) echo "usage: $0 [fmt|validate|test|lint|checkov|secrets|all]" >&2; exit 2 ;;
esac
