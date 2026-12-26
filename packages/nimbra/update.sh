#!/usr/bin/env bash
set -euo pipefail

script_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
common_file="$script_dir/../update-common.sh"
[[ -f "$common_file" ]] || common_file="$PWD/packages/update-common.sh"
source "$common_file"

resolve_package_file "$script_dir"

release_json="$(github_latest_release "nimbra-mail/desktop")"
version="$(github_latest_version "$release_json")"
sums="$(curl -fsSL "https://github.com/nimbra-mail/desktop/releases/download/v${version}/SHA256SUMS.txt")"

h_x86_64_linux="$(checksum_for "$sums" "nimbra-${version}-linux-x86_64.AppImage")"
h_aarch64_linux="$(checksum_for "$sums" "nimbra-${version}-linux-aarch64.AppImage")"
h_aarch64_darwin="$(checksum_for "$sums" "Nimbra-${version}.dmg")"

begin_package_rewrite
awk \
  -v version="$version" \
  -v h_x86_64_linux="$h_x86_64_linux" \
  -v h_aarch64_linux="$h_aarch64_linux" \
  -v h_aarch64_darwin="$h_aarch64_darwin" '
  /version = "/ {
    sub(/version = "[^"]*";/, "version = \"" version "\";")
  }
  /"x86_64-linux" = \{/ { target = "x86_64-linux" }
  /"aarch64-linux" = \{/ { target = "aarch64-linux" }
  /"aarch64-darwin" = \{/ { target = "aarch64-darwin" }
  /hash = "sha256-/ {
    if (target == "x86_64-linux") sub(/hash = "[^"]*";/, "hash = \"" h_x86_64_linux "\";")
    else if (target == "aarch64-linux") sub(/hash = "[^"]*";/, "hash = \"" h_aarch64_linux "\";")
    else if (target == "aarch64-darwin") sub(/hash = "[^"]*";/, "hash = \"" h_aarch64_darwin "\";")
    target = ""
  }
  { print }
' "$package_file" > "$tmp"
commit_package_rewrite

echo "nimbra: ${version} (${package_file})"
