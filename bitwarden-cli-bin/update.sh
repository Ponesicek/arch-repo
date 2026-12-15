#!/usr/bin/env bash
# Bump the PKGBUILD to the latest Bitwarden CLI release on GitHub.
#
# bitwarden/clients is a monorepo that also releases the web vault, desktop
# app and browser extension, so /releases/latest isn't the CLI. This takes the
# newest non-draft, non-prerelease release tagged cli-v<x.y.z>. Only pkgver,
# pkgrel and the checksum change. The SHA-256 is the digest GitHub computed for
# the asset when it was uploaded, and the download must match it; makepkg then
# checks the zip against it on every build. Bitwarden publishes no signature
# or checksum file for it, so this relies on HTTPS to GitHub. `bw update` only
# prints a download link; the CLI never replaces itself.
set -euo pipefail
cd "$(dirname "$0")"

repo=bitwarden/clients
auth=()
[[ -n ${GH_TOKEN:-} ]] && auth=(--header "Authorization: Bearer $GH_TOKEN")
get() { curl --fail --silent --show-error --location "$@"; }

releases=$(get "${auth[@]}" "https://api.github.com/repos/$repo/releases?per_page=100")

# Every stable CLI release as "<version> <GitHub sha256 of the OSS Linux zip>".
candidates=$(jq -r '
  .[] | select((.draft or .prerelease) | not)
  | (.tag_name | capture("^cli-v(?<v>[0-9]+\\.[0-9]+\\.[0-9]+)$")?.v) as $v
  | select($v != null)
  | "\($v) \([.assets[] | select(.name == "bw-oss-linux-\($v).zip") | .digest // "" | ltrimstr("sha256:")][0] // "")"
' <<<"$releases")
if [[ -z $candidates ]]; then
  echo "No stable Bitwarden CLI release among the latest 100" >&2
  exit 1
fi

latest="" digest=""
while read -r version sha; do
  if [[ -z $latest ]] || (( $(vercmp "$version" "$latest") > 0 )); then
    latest=$version digest=$sha
  fi
done <<<"$candidates"

current=$(grep -m1 '^pkgver=' PKGBUILD | cut -d= -f2)
if (( $(vercmp "$latest" "$current") <= 0 )); then
  echo "bitwarden-cli-bin is up to date ($current)"
  exit 0
fi

echo "New release: $current -> $latest"
zip="bw-oss-linux-${latest}.zip"
if [[ ! $digest =~ ^[0-9a-f]{64}$ ]]; then
  echo "GitHub lists no SHA-256 for $zip" >&2
  exit 1
fi

work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
get --output "$work/$zip" "https://github.com/$repo/releases/download/cli-v${latest}/$zip"
sha256=$(sha256sum "$work/$zip" | cut -d' ' -f1)
if [[ $sha256 != "$digest" ]]; then
  echo "$zip ($sha256) does not match GitHub's digest $digest" >&2
  exit 1
fi
echo "$zip: matches GitHub's digest"

sed -i -E "s/^pkgver=.*/pkgver=${latest}/; s/^pkgrel=.*/pkgrel=1/; s/^sha256sums=.*/sha256sums=('${sha256}')/" PKGBUILD