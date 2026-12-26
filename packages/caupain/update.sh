#!/usr/bin/env bash
set -euo pipefail

script_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
common_file="$script_dir/../update-common.sh"
[[ -f "$common_file" ]] || common_file="$PWD/packages/update-common.sh"
source "$common_file"

resolve_package_file "$script_dir"

release_json="$(github_latest_release "deezer/caupain")"
version="$(github_latest_version "$release_json")"
base="https://github.com/deezer/caupain/releases/download/v${version}"

h_x86_64_linux="$(prefetch_sri "${base}/caupain-${version}-linuxX64.zip")"
h_aarch64_linux="$(prefetch_sri "${base}/caupain-${version}-linuxArm64.zip")"
h_aarch64_darwin="$(prefetch_sri "${base}/caupain-${version}-macosArm64.zip")"
h_bash="$(prefetch_sri "https://raw.githubusercontent.com/deezer/caupain/v${version}/cli/completions/bash-completion.sh")"
h_fish="$(prefetch_sri "https://raw.githubusercontent.com/deezer/caupain/v${version}/cli/completions/fish-completion.sh")"
h_zsh="$(prefetch_sri "https://raw.githubusercontent.com/deezer/caupain/v${version}/cli/completions/zsh-completion.sh")"

begin_package_rewrite
awk \
  -v version="$version" \
  -v h_x86_64_linux="$h_x86_64_linux" \
  -v h_aarch64_linux="$h_aarch64_linux" \
  -v h_aarch64_darwin="$h_aarch64_darwin" \
  -v h_bash="$h_bash" \
  -v h_fish="$h_fish" \
  -v h_zsh="$h_zsh" '
  /version = "/ {
    sub(/version = "[^"]*";/, "version = \"" version "\";")
  }
  /"x86_64-linux" = \{/ { target = "x86_64-linux" }
  /"aarch64-linux" = \{/ { target = "aarch64-linux" }
  /"aarch64-darwin" = \{/ { target = "aarch64-darwin" }
  /bash = fetchurl \{/ { target = "bash" }
  /fish = fetchurl \{/ { target = "fish" }
  /zsh = fetchurl \{/ { target = "zsh" }
  /hash = "sha256-/ {
    if (target == "x86_64-linux") sub(/hash = "[^"]*";/, "hash = \"" h_x86_64_linux "\";")
    else if (target == "aarch64-linux") sub(/hash = "[^"]*";/, "hash = \"" h_aarch64_linux "\";")
    else if (target == "aarch64-darwin") sub(/hash = "[^"]*";/, "hash = \"" h_aarch64_darwin "\";")
    else if (target == "bash") sub(/hash = "[^"]*";/, "hash = \"" h_bash "\";")
    else if (target == "fish") sub(/hash = "[^"]*";/, "hash = \"" h_fish "\";")
    else if (target == "zsh") sub(/hash = "[^"]*";/, "hash = \"" h_zsh "\";")
    target = ""
  }
  { print }
' "$package_file" > "$tmp"
commit_package_rewrite

echo "caupain: ${version} (${package_file})"
