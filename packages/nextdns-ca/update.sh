#!/usr/bin/env bash
set -euo pipefail

script_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
common_file="$script_dir/../update-common.sh"
[[ -f "$common_file" ]] || common_file="$PWD/packages/update-common.sh"
source "$common_file"

resolve_package_file "$script_dir"

new_hash="$(prefetch_sri "https://nextdns.io/ca")"

begin_package_rewrite
awk -v h="$new_hash" '
  /hash = "sha256-/ {
    sub(/hash = "[^"]*";/, "hash = \"" h "\";")
  }
  { print }
' "$package_file" > "$tmp"
commit_package_rewrite

echo "nextdns-ca: ${new_hash} (${package_file})"
