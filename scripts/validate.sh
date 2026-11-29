#!/usr/bin/env bash
# Checks the Terraform configuration without touching any cloud resource.
#
#   1. terraform fmt -check -recursive   (formatting of every .tf file)
#   2. terraform init -backend=false      (no state bucket, no AWS credentials needed)
#      terraform validate                (syntax and internal consistency)
#
# Only stage folders with a non-empty main.tf are validated; the placeholder
# files in the other components are skipped.
set -euo pipefail

cd "$(dirname "$0")/.."

if ! command -v terraform >/dev/null 2>&1; then
  echo "error: terraform CLI not found in PATH" >&2
  exit 1
fi

echo "==> terraform fmt -check -recursive"
terraform fmt -check -recursive -no-color

status=0
while IFS= read -r main; do
  dir=$(dirname "$main")
  lock="$dir/.terraform.lock.hcl"
  had_lock=0
  [ -f "$lock" ] && had_lock=1

  echo "==> validate $dir"
  if (cd "$dir" && terraform init -backend=false -input=false -no-color >/dev/null && terraform validate -no-color); then
    :
  else
    status=1
  fi

  # init writes a lock file; keep the tree clean unless one was committed before.
  if [ "$had_lock" -eq 0 ]; then
    rm -f "$lock"
  fi
done < <(find . -name main.tf -size +0c -not -path '*/.terraform/*' | sort)

if [ "$status" -eq 0 ]; then
  echo "All checks passed."
else
  echo "Validation failed." >&2
fi
exit "$status"
