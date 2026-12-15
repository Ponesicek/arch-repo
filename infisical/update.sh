#!/usr/bin/env bash
# Bump the PKGBUILD to the latest Infisical CLI release on GitHub.
#
# /releases/latest skips drafts and prereleases. Only pkgver, pkgrel and the
# checksum change. The SHA-256 must agree between the release's checksums.txt
# (written by upstream's GoReleaser build) and the digest GitHub computed for
# the asset when it was uploaded, and the download must match both; makepkg
# then checks the tarball against it on every build. Infisical publishes no
# signature, so this relies on HTTPS to GitHub. The CLI doesn't update itself:
# it only prints a notice when a newer release exists.
set -euo pipefail
cd "$(dirname "$0")"

repo=Infisical/cli
auth=()
[[ -n ${GH_TOKEN:-} ]] && auth=(--header "Authorization: Bearer $GH_TOKEN")
get() { curl --fail --silent --show-error --location "$@"; }

release=$(get "${auth[@]}" "https://api.github.com/repos/$repo/releases/latest")
tag=$(jq -r .tag_name <<<"$release")
if [[ ! $tag =~ ^v([0-9]+\.[0-9]+\.[0-9]+)$ ]]; then
  echo "Unexpected Infisical CLI release tag: $tag" >&2
  exit 1
fi
latest=${BASH_REMATCH[1]}

current=$(grep -m1 '^pkgver=' PKGBUILD | cut -d= -f2)
if (( $(vercmp "$latest" "$current") <= 0 )); then
  echo "infisical is up to date ($current)"
  exit 0
fi

echo "New release: $current -> $latest"
tarball="cli_${latest}_linux_amd64.tar.gz"
digest=$(jq -r --arg n "$tarball" '.assets[] | select(.name == $n) | .digest // "" | ltrimstr("sha256:")' <<<"$release")
if [[ ! $digest =~ ^[0-9a-f]{64}$ ]]; then
  echo "GitHub lists no SHA-256 for $tarball" >&2
  exit 1
fi

listed=$(get "https://github.com/$repo/releases/download/$tag/checksums.txt" |
  awk -v n="$tarball" '$2 == n { print $1 }')
if [[ $listed != "$digest" ]]; then
  echo "checksums.txt lists '$listed' for $tarball, GitHub's digest is $digest" >&2
  exit 1
fi

work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
get --output "$work/$tarball" "https://github.com/$repo/releases/download/$tag/$tarball"
sha256=$(sha256sum "$work/$tarball" | cut -d' ' -f1)
if [[ $sha256 != "$digest" ]]; then
  echo "$tarball ($sha256) does not match checksums.txt and GitHub's digest $digest" >&2
  exit 1
fi
echo "$tarball: matches checksums.txt and GitHub's digest"

sed -i -E "s/^pkgver=.*/pkgver=${latest}/; s/^pkgrel=.*/pkgrel=1/; s/^sha256sums=.*/sha256sums=('${sha256}')/" PKGBUILD