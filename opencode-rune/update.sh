#!/usr/bin/env bash
# Bump the PKGBUILD to the current OpenCode (Rune) dev release.
#
# Upstream publishes to Anomaly's release service and mirrors the same files,
# byte for byte, to a v0.0.0-dev-<n> GitHub release. The version and SHA-256
# come from the service's linux-x64-deb target and must match the digest
# GitHub computed for the mirrored asset; makepkg then checks the .deb against
# it on every build. Linux packages are unsigned, so this relies on HTTPS to
# two independent hosts. Only pkgver, pkgrel and the checksum change.
set -euo pipefail
cd "$(dirname "$0")"

repo=anomalyco/opencode-rune
auth=()
[[ -n ${GH_TOKEN:-} ]] && auth=(--header "Authorization: Bearer $GH_TOKEN")
get() { curl --fail --silent --show-error --location "$@"; }

info=$(get https://anoma.ly/release/opencode/desktop-rune/dev/linux-x64-deb/info)
version=$(jq -r .version <<<"$info")
sha256=$(jq -r .sha256 <<<"$info")
if [[ ! $sha256 =~ ^[0-9a-f]{64}$ || ! $version =~ ^0\.0\.0-dev-([0-9]+)$ ]]; then
  echo "Unexpected release feed entry:" >&2
  echo "$info" >&2
  exit 1
fi
pkgver=0.0.0dev.${BASH_REMATCH[1]}

current=$(grep -m1 '^pkgver=' PKGBUILD | cut -d= -f2)
if (( $(vercmp "$pkgver" "$current") <= 0 )); then
  echo "opencode-rune is up to date ($current)"
  exit 0
fi

echo "New release: $current -> $pkgver"
deb="OpenCode-Rune-${version}-linux-x64.deb"
digest=$(get "${auth[@]}" "https://api.github.com/repos/$repo/releases/tags/v${version}" \
  | jq -r --arg name "$deb" '.assets[] | select(.name == $name) | .digest // "" | ltrimstr("sha256:")')
if [[ $digest != "$sha256" ]]; then
  echo "GitHub's digest for $deb (${digest:-none}) does not match the release feed ($sha256)" >&2
  exit 1
fi
echo "$deb: release feed SHA-256 matches GitHub's digest"

sed -i -E "s/^pkgver=.*/pkgver=${pkgver}/; s/^pkgrel=.*/pkgrel=1/; s/^sha256sums=.*/sha256sums=('${sha256}')/" PKGBUILD
