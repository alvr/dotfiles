#!/usr/bin/env bash
# Shared helpers for packages/*/update.sh. Source from a package update script.

resolve_package_file() {
  local dir="$1"
  package_file="$dir/package.nix"
  # nix-update runs the script from a standalone Nix store copy with the repo as cwd.
  if [[ ! -f "$package_file" && -n "${UPDATE_NIX_ATTR_PATH:-}" ]]; then
    package_file="$PWD/packages/${UPDATE_NIX_ATTR_PATH}/package.nix"
  fi
  if [[ ! -f "$package_file" ]]; then
    echo "error: could not find package.nix" >&2
    exit 1
  fi
}

github_latest_release() {
  local repo="$1"
  local -a headers=(
    -H "Accept: application/vnd.github+json"
    -H "User-Agent: nix-packages-update-script"
  )
  if [[ -n "${GITHUB_TOKEN:-}" ]]; then
    headers+=(-H "Authorization: Bearer ${GITHUB_TOKEN}")
  fi
  curl -fsSL "${headers[@]}" "https://api.github.com/repos/${repo}/releases/latest"
}

github_latest_version() {
  local release_json="$1" tag version
  tag="$(printf '%s\n' "$release_json" | sed -n 's/.*"tag_name"[[:space:]]*:[[:space:]]*"\([^"]*\)".*/\1/p' | head -n 1)"
  version="${tag#v}"
  if [[ ! "$version" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]]; then
    echo "error: unexpected release tag '$tag'" >&2
    exit 1
  fi
  printf '%s\n' "$version"
}

to_sri() {
  local hex="$1"
  if [[ ! "$hex" =~ ^[0-9a-f]{64}$ ]]; then
    echo "error: unexpected sha256 digest '$hex'" >&2
    exit 1
  fi
  nix hash convert --hash-algo sha256 --to sri "$hex"
}

checksum_for() {
  local sums="$1" name="$2" hex
  hex="$(printf '%s\n' "$sums" | awk -v name="$name" '$2 == name { print $1; exit }')"
  if [[ ! "$hex" =~ ^[0-9a-f]{64}$ ]]; then
    echo "error: checksum not found for $name" >&2
    exit 1
  fi
  to_sri "$hex"
}

prefetch_sri() {
  local url="$1" json hash
  json="$(nix store prefetch-file --json "$url")"
  hash="$(printf '%s\n' "$json" | sed -n 's/.*"hash"[[:space:]]*:[[:space:]]*"\([^"]*\)".*/\1/p' | head -n 1)"
  if [[ "$hash" != sha256-* ]]; then
    echo "error: could not prefetch $url" >&2
    exit 1
  fi
  printf '%s\n' "$hash"
}

begin_package_rewrite() {
  tmp="$(mktemp "$package_file.XXXXXX")"
  trap 'rm -f "$tmp"' EXIT
  chmod --reference="$package_file" "$tmp"
}

commit_package_rewrite() {
  if ! cmp -s "$tmp" "$package_file"; then
    mv "$tmp" "$package_file"
  fi
  rm -f "$tmp"
  trap - EXIT
}
