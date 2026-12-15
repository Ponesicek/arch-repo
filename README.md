# arch-repo

A personal, signed pacman repository built by GitHub Actions. It replaces AUR
packages that would otherwise be built on your machine with `yay`, without
you ever seeing the PKGBUILD.

| Package | Upstream | Packaging based on |
|---|---|---|
| `jetbrains-toolbox` | [JetBrains Toolbox App](https://www.jetbrains.com/toolbox-app/) | [AUR `jetbrains-toolbox`](https://aur.archlinux.org/packages/jetbrains-toolbox) |
| `orca-ide` | [Orca](https://orca.dev/) ([GitHub](https://github.com/stablyai/orca)) | Upstream's official `.deb`, repackaged here (no AUR base, so no review PRs) |
| `artcraft-launcher` | [ArtCraft Launcher](https://getartcraft.com/apps) ([GitHub](https://github.com/storytold/craft-launcher)) | Upstream's official signed `.pkg.tar.zst`, repackaged here (no AUR base, so no review PRs) |
| `capy` | [Capy](https://capy.ai/download) | Upstream's official `.deb`, repackaged here (no AUR base, so no review PRs) |
| `codeaf` | [CodeAF](https://github.com/Agent-Field/CodeAF) | Built here from upstream's release tag (no AUR base, so no review PRs) |
| `paper-desktop` | [Paper](https://paper.design/downloads) | Upstream's official `.deb`, repackaged here (no AUR base, so no review PRs) |
| `ardia` | [Ardia](https://ardia.dev/) ([GitHub](https://github.com/ardia-browser/ardia)) | Upstream's official `.deb`, repackaged here (no AUR base, so no review PRs) |
| `itch` | [itch](https://itch.io/app) ([GitHub](https://github.com/itchio/itch)) | Upstream's official tarball, repackaged here from [AUR `itch-bin`](https://aur.archlinux.org/packages/itch-bin) with self-update turned off (not tracked against the AUR, so no review PRs) |
| `doop` | [doop](https://doop.design) ([GitHub](https://github.com/doop-design/doop)) | Built here from upstream's desktop release tag, with self-update turned off (not tracked against the AUR's `doop-bin`, so no review PRs) |
| `opencode-rune` | [OpenCode (Rune)](https://github.com/anomalyco/opencode-rune) | Upstream's official `.deb`, repackaged here (no AUR base, so no review PRs) |
| `infisical` | [Infisical CLI](https://infisical.com/docs/cli/overview) ([GitHub](https://github.com/Infisical/cli)) | Upstream's official release tarball, repackaged here after reading [AUR `infisical-bin`](https://aur.archlinux.org/packages/infisical-bin) (not tracked against the AUR, so no review PRs) |
| `bitwarden-cli-bin` | [Bitwarden CLI](https://bitwarden.com/help/cli/) ([GitHub](https://github.com/bitwarden/clients)) | Upstream's prebuilt OSS executable, repackaged here after reading [AUR `bitwarden-cli-bin`](https://aur.archlinux.org/packages/bitwarden-cli-bin) (not tracked against the AUR, so no review PRs) |

`orca-ide` is not `extra/orca`, which is GNOME's screen reader. Its updater
checks GitHub's latest stable release and verifies the `.deb` against the
SHA-512 in that release's `latest-linux.yml`. Orca's in-app updater recognizes
the install as externally managed and doesn't try to update itself.

`artcraft-launcher` is checked against upstream's release signing key,
pinned in [`artcraft-launcher/keys/pgp/`](artcraft-launcher/keys/pgp/)
(fingerprint `2B76 741B 414A AD6C D33E 6312 13A0 05C0 B9D7 C3ED`, also
published on [getartcraft.com/linux](https://getartcraft.com/linux)). Its
updater only takes a release whose `SHA256SUMS.txt` carries that key's
signature, and makepkg checks the package's own signature on every build.
The launcher installs the Craft apps themselves as AppImages in
`~/Applications` (or as Flatpaks when Flatpak is installed). Those apps come
straight from upstream, not from this repo.

`capy` follows `latest-linux.yml` on `downloads.capy.ai`, the file Capy's own
updater reads, and checks the `.deb` against the SHA-512 listed there. Capy
publishes no signature, so this relies on HTTPS alone. The package drops the
`.deb`'s `resources/package-type` marker, which makes Capy treat the install as
externally managed and turn its own updater off.

`codeaf` is compiled in CI from the release's git tag; makepkg pins a checksum
of the tagged tree, so a tag that moves fails the build. CodeAF embeds
upstream's prebuilt `furrow` helper, which must match the sha256 pinned in
CodeAF's own `internal/furrowbin/pin.json`. The binary lives in
`/usr/lib/codeaf/`, which CodeAF refuses to update itself in, and the
`/usr/bin/codeaf` wrapper sets `CODEAF_NO_UPDATE_CHECK=1` so it doesn't offer
its curl installer.

`paper-desktop` follows Paper's APT repository, which ToDesktop (the service
that builds Paper) hosts and signs. Its updater only takes a release when
`InRelease` carries a valid signature from ToDesktop's key, pinned in
[`paper-desktop/keys/`](paper-desktop/keys/) (fingerprint
`91C2 89D4 9135 E691 E3D7  E13B D504 2931 F557 7C5E`, taken from the
`paper-desktop.sources` file Paper's own `.deb` installs). The SHA-256 of the
`.deb` comes from that signed index, and makepkg checks it on every build. The
package drops the `.deb`'s `resources/package-type` marker, so Paper's own
updater stays off.

`ardia` follows Ardia's GitHub releases. Linux builds are nightlies so far, and
not every nightly has one, so its updater takes the newest release that carries
a Linux `.deb`. `0.2.47-nightly.6` becomes pkgver `0.2.47nightly.6`, which
pacman sorts before the stable `0.2.47`, as in upstream's own PKGBUILD. The
SHA-256 must match both the release's `.sha256` file and the digest GitHub
recorded for the asset. Ardia publishes no signature, so this relies on HTTPS
to GitHub. Ardia on Linux doesn't update itself; it only points you to the
release page. The package leaves out the setuid sandbox helper bit and the
AppArmor profile, since Arch allows unprivileged user namespaces.

`itch` follows itch's latest stable GitHub release (the `-canary` "kitch"
prereleases are skipped) and checks the tarball against the SHA-256 GitHub
recorded for it. itch publishes no signature, so this relies on HTTPS to
GitHub. Normally the app updates itself every two hours by running
`itch-setup --upgrade`, which installs a second copy into `~/.itch` and
offers to restart into it. The PKGBUILD patches that call out of the main
bundle, so pacman alone updates the app. The patch must match exactly once,
and a release that changes that code fails to build rather than shipping
with self-update on. The app still downloads its helpers `butler` (which
installs your games) and `itch-setup` from `broth.itch.zone` into
`~/.config/itch/broth` and keeps those current itself. The packaging is
based on the AUR's `itch-bin`. It isn't tracked against the AUR, because
adopting a review PR would overwrite the patch. *Open at login* in itch's
settings won't work: it looks for the `io.itch.itch.desktop` file that
`itch-setup` writes, which this package doesn't ship.

`doop` is compiled in CI from the `desktop-vX.Y.Z` git tag. makepkg pins a
checksum of the tagged tree, so a tag that moves fails the build. Its updater
takes the newest stable desktop release that upstream also shipped a Linux
`.deb` for. The app is a thin Tauri shell around the hosted app at
`doop.design`, so the code you mostly run is the website, which this package
can't pin. That site can use the shell's commands: it can run your local
Claude Code (with only doop's own MCP tools, after a native confirmation
dialog), add doop to your Codex config, and read fonts you pick. The PKGBUILD
patches `updates_enabled()` to return false, so the shell never downloads
upstream's `.deb` from its signed update feed. The patch must match exactly
once, and a release that changes that code fails to build. The AUR's `doop-bin`
repackages the `.deb` instead and keeps that updater on.

`opencode-rune` follows the dev channel on Anomaly's release service, the only
channel upstream ships. `0.0.0-dev-513` becomes pkgver `0.0.0dev.513`. The
SHA-256 the service lists for the `linux-x64-deb` target must match the digest
GitHub recorded for the same file on the mirrored `v0.0.0-dev-<n>` release.
Linux packages are unsigned upstream, so this relies on HTTPS to those two
hosts. The app's updater only runs for an AppImage or a dpkg/rpm-registered
install, so on Arch it stays off without a patch. The package bundles its own
`opencode-cli`, but the app prefers an `opencode` on your `PATH`. It leaves out
the AppArmor profile for the browser engine sidecar, which the app downloads
on first use.

`infisical` follows the Infisical CLI's latest GitHub release. The SHA-256 of
the tarball must match both the release's `checksums.txt`, which upstream's
GoReleaser build writes, and the digest GitHub recorded for the asset.
Infisical publishes no signature, so this relies on HTTPS to GitHub. The
binary is statically linked. The CLI doesn't update itself: it only prints a
notice when a newer release exists (`INFISICAL_DISABLE_UPDATE_CHECK=1` turns
the check off). The AUR's `infisical-bin` isn't tracked, because GoReleaser
regenerates it on every release with the version written into the source URLs,
which would open a review PR each time. The package conflicts with
`infisical-bin`, so installing it replaces an AUR copy.

`bitwarden-cli-bin` follows the newest stable `cli-v*` release of Bitwarden's
`clients` monorepo and checks the zip against the SHA-256 GitHub recorded for
it. Bitwarden publishes no signature or checksum file for it, so this relies
on HTTPS to GitHub. It ships the GPL-only `bw-oss` build, which has the whole
Password Manager CLI but not `bw sm` (Secrets Manager) or `device-approval`.
Those are under the Bitwarden License and only in the `bw-bit` build, which
the AUR package ships. It isn't named `bitwarden-cli`, because
`extra/bitwarden-cli` exists and lags upstream by months, and `extra` comes
first in pacman.conf, so it would shadow a package of the same name here. It
provides and conflicts with `bitwarden-cli`. `bw` is a Node single-executable
bundle, so the package is built with `!strip`. `bw update` only prints a
download link, and the CLI never replaces itself.

## How it keeps updates safe

Every 6 hours the [`Update packages`](.github/workflows/update.yml) workflow
does the following for each package:

1. **New upstream release → shipped automatically.**
   [`update.sh`](jetbrains-toolbox/update.sh) asks the JetBrains API for the
   latest stable release. It downloads the tarball and checks it against the
   SHA-256 that JetBrains publishes. Then it changes **only** `pkgver`, `pkgrel`
   and the checksum in the PKGBUILD. The package is built in a clean Arch
   container, signed, and published.
2. **AUR packaging change → waits for you.**
   [`aur-watch.sh`](scripts/aur-watch.sh) compares the AUR package with the
   AUR commit you last reviewed, stored in
   [`.aur-commit`](jetbrains-toolbox/.aur-commit).
   - If the AUR only bumped the version or checksums, it records the new
     commit and does nothing else.
   - If **anything else** changed (dependencies, install steps, the desktop
     file, new files…), it opens a **pull request** with the AUR diff. Nothing
     from that change is built until you merge it.

Your machine only installs packages signed by this repo's key, and pacman
refuses anything else.

## Setting it up on your machine

### 1. Trust the repository's signing key

```bash
curl -fsSLo /tmp/ponesicek-repo.asc \
  https://raw.githubusercontent.com/Ponesicek/arch-repo/main/keys/ponesicek-repo.asc
sudo pacman-key --add /tmp/ponesicek-repo.asc
sudo pacman-key --finger 6273CDBBCA715712CE7DD4B81301AD4BF1EC0E50
```

Check that the fingerprint printed is exactly:

```
6273 CDBB CA71 5712 CE7D  D4B8 1301 AD4B F1EC 0E50
```

Then sign it locally, so pacman trusts it:

```bash
sudo pacman-key --lsign-key 6273CDBBCA715712CE7DD4B81301AD4BF1EC0E50
```

### 2. Add the repository to pacman

Put the repo definition in its own file:

```bash
sudo tee /etc/pacman.d/ponesicek.conf > /dev/null <<'EOF'
[ponesicek]
SigLevel = Required
Server = https://github.com/Ponesicek/arch-repo/releases/download/repo
EOF
```

`SigLevel = Required` makes pacman reject any package or database that isn't
signed by a trusted key.

Then include it at the **end** of `/etc/pacman.conf`. Official repositories
come first, so they always win if a package exists in both:

```bash
echo 'Include = /etc/pacman.d/ponesicek.conf' | sudo tee -a /etc/pacman.conf
```

**Omarchy:** `omarchy refresh pacman` rewrites `/etc/pacman.conf` from a
template, which would drop that line. Add a hook that puts it back every time:

```bash
cat > ~/.config/omarchy/hooks/pre-refresh-pacman.d/ponesicek-repo <<'EOF'
#!/bin/bash
# Re-add the ponesicek repo after Omarchy rewrites pacman.conf.
LINE='Include = /etc/pacman.d/ponesicek.conf'
[[ -r /etc/pacman.d/ponesicek.conf ]] || exit 0
grep -qxF "$LINE" /etc/pacman.conf || echo "$LINE" | sudo tee -a /etc/pacman.conf > /dev/null
EOF
chmod +x ~/.config/omarchy/hooks/pre-refresh-pacman.d/ponesicek-repo
```

### 3. Install (or switch over from the AUR)

```bash
sudo pacman -Sy
sudo pacman -S ponesicek/jetbrains-toolbox
```

If you already had `jetbrains-toolbox` from the AUR, this replaces it with the
copy from this repo. Your Toolbox settings and installed IDEs live in your home
directory and are not touched. Check that it worked:

```bash
pacman -Qi jetbrains-toolbox | grep -E '^(Version|Packager|Validated By)'
pacman -Qm | grep jetbrains-toolbox || echo "not an AUR/foreign package anymore ✓"
```

### 4. Updating

Nothing new to learn. Omarchy's updater (and `sudo pacman -Syu`) now upgrades
Toolbox like any official package. Omarchy's AUR step (`yay -Sua`) only touches
*foreign* packages, so it no longer builds Toolbox.

## When a review PR shows up

GitHub notifies you when the workflow opens a PR titled
`jetbrains-toolbox: review AUR changes (…)`. It means the AUR maintainer changed
something other than the version.

1. Read the diff in the PR description. It is exactly what changed on the AUR
   since the commit you last accepted. Look out for new `source=` URLs, new
   `install=` scripts, `curl`/`wget` in `package()`, or anything you can't
   explain.
2. **Looks fine → Merge.** The workflow runs on the merge, bumps to the latest
   JetBrains release if needed, and publishes a new build.
3. **Looks wrong → Close.** Nothing changes. You'll get a new PR if the AUR
   changes again.

A newer AUR change automatically closes an older review PR for the same
package.

## Maintenance

- **Run it now:** Actions → *Update packages* → *Run workflow*, or
  `gh workflow run update.yml -R Ponesicek/arch-repo`.
- **See what got published:** the [`repo` release](https://github.com/Ponesicek/arch-repo/releases/tag/repo).
  It holds the newest build of each package plus the signed `ponesicek.db`.
- **Failed runs:** GitHub emails you. A failed run publishes nothing, so
  your machine keeps the last good version.
- **Schedule turned off?** GitHub disables scheduled workflows after 60 days
  without repo activity. The workflow re-enables itself on every scheduled run,
  and each update commits to `main`. If it ever shows as disabled anyway,
  click *Enable workflow* on the Actions tab.
- **Pushing a packaging fix yourself:** edit the PKGBUILD, raise `pkgrel`, and
  push to `main`. The push triggers a build.

### The signing key

The private key exists only as the `GPG_PRIVATE_KEY` repository secret. It has
no passphrase (CI must use it unattended) and is used for nothing else. If it
is ever exposed, or you want to rotate it:

1. Generate a new key and replace the secret:
   ```bash
   export GNUPGHOME=$(mktemp -d)
   gpg --batch --passphrase '' --quick-gen-key 'Ponesicek pacman repo <ponesicek@users.noreply.github.com>' ed25519 sign never
   gpg --armor --export-secret-keys | gh secret set GPG_PRIVATE_KEY -R Ponesicek/arch-repo
   gpg --armor --export > keys/ponesicek-repo.asc
   rm -rf "$GNUPGHOME"
   ```
2. Update the fingerprint in this README, then commit and push. Pushing
   republishes nothing on its own, so raise `pkgrel` to force a re-signed build.
   Also delete `ponesicek.db*` and `ponesicek.files*` from the `repo` release
   first: they are signed with the old key, and the workflow refuses to extend
   them.
3. On your machine: `sudo pacman-key --delete <old fingerprint>`, then repeat
   step 1 of the setup.

## Adding another package

1. Create a directory named after the package with its PKGBUILD and source
   files. To base it on the AUR, copy the files from
   `git clone https://aur.archlinux.org/<name>.git` after reading them, and
   write that commit's hash to `<name>/.aur-commit`.
2. Add an executable `<name>/update.sh` that bumps `pkgver` and the checksums
   when upstream releases, and verifies the download against an upstream
   checksum or signature. [`jetbrains-toolbox/update.sh`](jetbrains-toolbox/update.sh)
   is the template.
   If upstream signs its downloads, put the key in
   `<name>/keys/pgp/<fingerprint>.asc` and list the fingerprint in the
   PKGBUILD's `validpgpkeys`. CI imports these keys so makepkg can verify them.
3. Push. The workflow picks up every `*/PKGBUILD` automatically.

To drop a package, delete its directory and push. The next run removes it
from the signed database and deletes its files from the release. Machines
that already installed it keep it, as a foreign package.

## Layout

```
.github/workflows/update.yml   schedule + push trigger, Arch container
scripts/ci.sh                  entry point: loops over packages, pushes commits
scripts/package.sh             per package: AUR watch → update → publish
scripts/aur-watch.sh           version-only AUR change → record, else review PR
scripts/publish.sh             makepkg --sign, repo-add --sign, upload to release
scripts/prune.sh               repo-remove --sign packages whose directory is gone
keys/ponesicek-repo.asc        public signing key
jetbrains-toolbox/             PKGBUILD + files from the AUR, update.sh, .aur-commit
orca-ide/                      PKGBUILD repackaging the upstream .deb, update.sh
artcraft-launcher/             PKGBUILD repackaging the upstream signed package,
                               update.sh, keys/pgp/<fingerprint>.asc upstream key
capy/                          PKGBUILD repackaging the upstream .deb, update.sh
codeaf/                        PKGBUILD building the upstream release tag, update.sh
paper-desktop/                 PKGBUILD repackaging the upstream .deb, update.sh,
                               keys/<fingerprint>.asc ToDesktop APT key
itch/                          PKGBUILD repackaging the upstream tarball with
                               self-update patched out, update.sh
opencode-rune/                 PKGBUILD repackaging the upstream .deb, update.sh
infisical/                     PKGBUILD repackaging the upstream tarball, update.sh
bitwarden-cli-bin/             PKGBUILD repackaging the upstream OSS executable, update.sh
```
