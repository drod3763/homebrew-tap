# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## What this repo is

A Homebrew third-party tap (`drod3763/tap`) hosting these packages:

- **`Formula/rar.rb`** — Formula for the RAR CLI (downloads the prebuilt Apple Silicon binary from rarlab.com; macOS on ARM only)
- **`Formula/truenas-mcp.rb`** — Formula for TrueNAS MCP server (builds from source via `go build`; requires Go)
- **`Formula/humble-cli.rb`** — Formula for humble-cli, a CLI for downloading Humble Bundle purchases (builds from source via `go build`; requires Go; injects the version via `-X main.version` and installs bash/zsh/fish completions)
- **`Formula/git-delta-fork.rb`** — Formula for the drod3763 delta fork (HEAD-only; builds from source via `cargo`)
- **`Formula/osewa.rb`** — Formula for osewa, persistent remote terminals over QUIC/TLS WebSocket (prebuilt gzipped binaries from `rjyo/osewa` GitHub Releases; Apple Silicon on macOS, ARM + x86_64 on Linux). Bundles no builds for other platforms: `osewa login` (without `--no-install`) downloads the host's build from the matching GitHub release itself. Self-update is disabled by design (`OSEWA_AUTO_UPDATE=off` in the service env; the caveats give `osewa set auto-update off` for the CLI), so updates ship through this tap. `bin/osewa` is a symlink to the real binary, never a `write_env_script` wrapper: moshi-hook keeps a running server only when its content matches the `osewa` it finds, so a wrapper makes it restart the server on every enroll and Moshi hangs at "Setting up Osewa on the host". Has a `service do` block, so the server runs via `brew services` rather than osewa's own `osewa service install`
- **`Casks/openin-helper.rb`** — Cask for OpenIn Helper macOS app (downloaded from loshadki.app appcast)
- **`Casks/herdr-server.rb`** — Cask for Herdr Server.app (a bundled, resident parent for `herdr server` so macOS can grant it Local Network/TCC consent, herdrdev/herdr#808; zip from `drod3763/herdr-server-app` GitHub Releases; the Local Network grant is bound to each build's ad-hoc signature, so an upgrade replaces the granted bundle and the launcher must be re-granted after it restarts)
- **`Casks/amphetamine-power-protect.rb`** — Cask for Power Protect for Amphetamine (runs a `.pkg` from a DMG in the x74353 GitHub repo that fixes Closed-Display Mode power transitions; upstream has no releases, so the DMG URL is pinned to a commit SHA and the version is derived from that commit's timestamp)
- **`Casks/pocket-sync.rb`** — Cask for Pocket Sync, a desktop app for managing an Analogue Pocket (universal DMG from `neil-morrison44/pocket-sync` GitHub Releases; signed + notarized; the app self-updates via Tauri, so the cask sets `auto_updates true`)
- **`Casks/quiver-launcher.rb`** — Cask for Quiver Launcher 4.x stable, a launcher for community game ports/recompilations (universal DMG from `QuiverLauncher/quiver-launcher` GitHub Releases, installed on Apple Silicon only; Developer ID signed + notarized; the app replaces its own bundle from the release's signed `.app.tar.gz`, so `auto_updates true`). Installs `Quiver Launcher.app` (`com.quiverlauncher.app`). Interim: upstream's author proposed an official `quiver` cask to homebrew-cask (#308540), but it was closed unmerged on 2026-12-15 after review suggestions went unanswered; if a `quiver` cask later lands there, deprecate this cask with `replacement_cask: "quiver"`. Before 4.x this cask shipped the 3.x Velopack `QuiverLauncher.app`; its zap also clears the 3.x paths. An existing 3.x install doesn't move to 4.x on a plain `brew upgrade` (brew skips `auto_updates` casks, and 3.x's updater can't jump to 4.x): run `brew upgrade --cask --greedy drod3763/tap/quiver-launcher` or reinstall. If `quiver-launcher@beta` is installed too (the two used to coexist), first `brew uninstall --cask quiver-launcher@beta` (no `--zap`), since the 4.x casks conflict; beta-only installs then just `brew install --cask drod3763/tap/quiver-launcher`. On first launch 4.x finds the 3.x library in `~/Library/Application Support/QuiverLauncher` and offers to import it
- **`Casks/quiver-launcher@beta.rb`** — Deprecated (`replacement_cask: "quiver-launcher"`) now that 4.x is stable; no updater. Pinned to the 4.0.0-beta.7 universal DMG and kept only so existing installs see the deprecation. Installs the same `Quiver Launcher.app` as the stable cask, so the two `conflicts_with` each other. Listed in `audit_exceptions/github_prerelease_allowlist.json` (`"any"`) so the prerelease audit passes; drop that entry when the cask file is removed
- **`Casks/hint-control.rb`** — Cask for HINT Control, a Compose Multiplatform app for T-Mobile Home Internet gateways (the `aarch64` zip from `zacharee/HINTControl` GitHub Releases, Apple Silicon only; notarized; tags have no `v` prefix; the app self-updates via Sparkle, so the cask sets `auto_updates true`)
- **`Casks/nono.rb`** — Cask for nono, a capability-based sandbox for AI agents (the `aarch64-apple-darwin` tarball from `nolabs-ai/nono` GitHub Releases, Apple Silicon only; installs `bin/nono`). It exists because the homebrew-core `nono` bottle is built from source and is only ad-hoc, linker signed with no team ID, while the release binary is Developer ID signed (team `54DFBSV5GX`), notarized and built with the hardened runtime. A `preflight_steps` `codesign --verify` against a requirement that pins the Developer ID chain, that team ID and the `ai.nolabs.nono` identifier fails the install before `bin/nono` is linked, so a swapped binary never installs silently. The token shares its name with the core formula on purpose (the dotfiles install `drod3763/tap/nono`). Casks can't declare `conflicts_with formula:`, and the `binary` stanza only warns and skips the link when the formula owns `bin/nono`, so a first preflight step fails the install while `bin/nono` resolves into the Cellar: uninstall the formula first. Because of the shared name, `brew audit --cask --strict` reports "cask token conflicts with an existing homebrew/core formula"; CI's non-strict tap audit passes. Refer to it as `drod3763/tap/nono` or `--cask nono`, since a bare `nono` means the core formula. Has no updater yet

Packages that must stay private (e.g. the invite-only `rex` beta) live in the separate private tap `drod3763/private` (repo `drod3763/homebrew-private`, checked out at `~/Projects/homebrew-private`). That repo is the pre-2026-11-04 `homebrew-tap` renamed, so it holds this tap's full earlier PR and commit history; this public repo was restarted from a single commit on 2026-11-04.

## Updating packages

### RAR (manual version bump required)

```bash
# Local
scripts/update-rar.sh 7.21

# GitHub Actions (workflow_dispatch)
# Workflow: update-rar — provide version input (e.g. 7.21)
```

The script downloads the Apple Silicon tarball, computes its SHA256, and patches `version`, `url` and `sha256` in `Formula/rar.rb`.

### OpenIn Helper (can auto-detect latest)

```bash
# Local — latest stable from appcast
scripts/update-openin-helper.sh

# Local — specific version
scripts/update-openin-helper.sh 4.3.5

# GitHub Actions (workflow_dispatch)
# Workflow: update-openin-helper — version input optional
```

The script parses `https://loshadki.app/openin-helper4/releases/appcast.xml` (Sparkle format), skipping items with a non-empty `sparkle:channel` (pre-releases), then patches `Casks/openin-helper.rb`.

### truenas-mcp (auto-detects latest GitHub release)

```bash
# Local — latest GitHub release
scripts/update-truenas-mcp.sh

# Local — specific version tag
scripts/update-truenas-mcp.sh v0.0.5

# GitHub Actions (workflow_dispatch or weekly Monday cron)
# Workflow: update-truenas-mcp — version input optional
```

### humble-cli (auto-detects latest GitHub release)

```bash
# Local — latest GitHub release
scripts/update-humble-cli.sh

# Local — specific version tag
scripts/update-humble-cli.sh v0.23.2

# GitHub Actions (workflow_dispatch or weekly Monday cron)
# Workflow: update-humble-cli — version input optional
```

### osewa (auto-detects latest GitHub release)

```bash
# Local — latest GitHub release
scripts/update-osewa.sh

# Local — specific release tag
scripts/update-osewa.sh v0.1.9

# GitHub Actions (workflow_dispatch or weekly Monday cron)
# Workflow: update-osewa — version input optional
```

Downloads the three shipped assets (`osewa-darwin-arm64.gz`, `osewa-linux-{amd64,arm64}.gz`) and refuses to pin unless each one's SHA256 matches both the release's `SHA256SUMS` line and its GitHub asset `digest` (fails closed if any is missing). Each asset appears once in `Formula/osewa.rb`, as the native download (the top-level `url` for macOS arm64, `on_linux` for Linux), and the script rewrites that URL/SHA pair. It drops a manual `revision` only when the tag changes. A same-tag run (the weekly job when upstream has no newer release) keeps the revision, so `0.1.9_1` isn't rolled back to `0.1.9`. It also fails if any verified checksum differs from the current pins: an asset replaced under the same tag needs a maintainer review and a `revision` bump. The formula has no `version` line (audit flags it as redundant with the URL), so the workflow reads the version from the release URL.

Why the formula is shaped the way it is (found in osewa's source, v0.1.9):
- Auto-update checks (client daily, server hourly) honor `OSEWA_AUTO_UPDATE` (then `settings.json`), so the service env turns off the server's; the CLI's need `osewa set auto-update off`. A manual `osewa update` with no host is not gated and would replace the Cellar binary — the caveats say to use `brew upgrade` instead.
- `osewa server` creates its key on first run and holds an exclusive lock on `server.pid`, so the brew service can start before any device enrolls, and a later `osewa server --daemon` (what `osewa login` runs) reports "already running" instead of starting a second server. Clients log in to a brew-managed host with `osewa login --no-install`; without it, login uploads and runs its own `~/.local/bin/osewa`.

### herdr-server (auto-detects latest GitHub release)

```bash
# Local — latest release
scripts/update-herdr-server.sh

# Local — specific tag
scripts/update-herdr-server.sh v0.1.0

# GitHub Actions (workflow_dispatch)
# Workflow: update-herdr-server — tag input optional
```

The script downloads `Herdr-Server-<version>.zip` and its published `.sha256` from `drod3763/herdr-server-app` releases, refuses to pin unless the two agree, and patches `Casks/herdr-server.rb`. Each release is built once in that repo's CI because the Local Network grant binds to the build's ad-hoc signature; never rebuild the bundle in place on a granted machine.

### amphetamine-power-protect (auto-detects latest DMG commit)

```bash
# Local — latest commit touching the DMG
scripts/update-amphetamine-power-protect.sh

# Local — pin a specific commit SHA
scripts/update-amphetamine-power-protect.sh 895cfd55042cef4ccbe15741d022456ddd9bb2e3

# GitHub Actions (workflow_dispatch or weekly Monday cron)
# Workflow: update-amphetamine-power-protect — commit input optional
```

Upstream (`x74353/Amphetamine-Power-Protect`) has no releases or tags — it just replaces the DMG on `main`. The script queries the GitHub API for the latest commit touching `DMG/Power Protect for Amphetamine.dmg`, pins the raw download URL to that **immutable commit SHA** (so the SHA256 is stable), derives the cask `version` from that commit's timestamp (`YYYY.MM.DD.HHMMSS`, monotonic even for same-day DMG changes), computes the DMG SHA256, and patches `Casks/amphetamine-power-protect.rb`. Set `GITHUB_TOKEN` to lift the API rate limit.

Because the cask installs a root-running, sudoers-writing `.pkg`, the updater **verifies the DMG contract before writing** — it mounts the DMG and asserts it ships `Install Power Protect.pkg`, notarized and signed by the fork author's Developer ID (`U5SR49N3PT`), with receipt `com.if.pkg.AmphetaminePowerProtect`. This needs macOS (`hdiutil`/`pkgutil`); the update workflow runs on a macOS runner for this reason. Off macOS the script **fails closed** unless `AMPHETAMINE_PP_ALLOW_UNVERIFIED=1` is set. A manually-passed commit SHA is rejected unless that commit actually modified the DMG.

### pocket-sync (auto-detects latest GitHub release)

```bash
# Local — latest GitHub release
scripts/update-pocket-sync.sh

# Local — specific release tag
scripts/update-pocket-sync.sh v7.1.1

# GitHub Actions (workflow_dispatch or weekly Monday cron)
# Workflow: update-pocket-sync — version input optional
```

Upstream publishes no `.sha256` sidecar, so the script reads the asset's `digest` from the GitHub releases API and refuses to pin unless it matches the SHA256 of the downloaded `Pocket.Sync_<version>_universal.dmg` (fails closed if the asset or digest is missing), then patches `Casks/pocket-sync.rb`.

### quiver-launcher (auto-detects latest stable GitHub release)

```bash
# Local — latest stable release
scripts/update-quiver-launcher.sh

# Local — specific release tag
scripts/update-quiver-launcher.sh v4.3.0

# GitHub Actions (workflow_dispatch or weekly Monday cron)
# Workflow: update-quiver-launcher — version input optional
```

Checks `QuiverLauncher_<version>_universal.dmg` against its GitHub asset `digest` (fails closed if it's missing or mismatched), then patches `version` and `sha256` in `Casks/quiver-launcher.rb`. Rejects prerelease tags, and refuses a release the API marks as a prerelease.

The cask updaters (herdr-server, openin-helper, pocket-sync, quiver-launcher) run their `resolve` job on `macos-26`: `brew audit --cask` on a Linux runner fetches Homebrew's `x86_64_macos` package API, which 404s now that Intel macOS is Tier 3.

### hint-control (auto-detects latest GitHub release)

```bash
# Local — latest GitHub release
scripts/update-hint-control.sh

# Local — specific release tag (upstream tags have no `v` prefix)
scripts/update-hint-control.sh 1.17.3

# GitHub Actions (workflow_dispatch or weekly Monday cron)
# Workflow: update-hint-control — version input optional
```

Upstream ships separate per-arch zips and no `.sha256` sidecar; the cask pins only `hintcontrol-<version>-mac-aarch64.zip` (Apple Silicon only). The script reads that asset's GitHub `digest` and refuses to pin unless it matches the downloaded zip (fails closed if the asset or digest is missing) and the zip has `HINT Control.app` at its root, then patches `version` and `sha256` in `Casks/hint-control.rb`. It never moves the cask to an older version by default: if "latest" resolves older than the cask (e.g. upstream withdrew a release), it leaves the cask unchanged, so no PR opens. An explicitly requested older tag fails unless `HINT_CONTROL_ALLOW_DOWNGRADE=1` is set (the workflow's `allow_downgrade` input). Re-running the pinned version must reproduce the pinned checksums. If upstream replaced a zip under the same tag, the script fails rather than re-pinning it, and accepting the new zip takes a manual cask edit. Just before publishing, the workflow repeats the downgrade and same-version checks against the current `main` (a re-run reuses its original checkout). It applies the same rule to an open update PR: if `update-hint-control-<version>` already proposes different checksums, the PR job fails instead of resetting that branch; if the checksums match and that branch has an open PR to `main`, it leaves the branch (and any manual fixes on it) untouched; a matching branch with no open PR (closed PR, or a failed PR creation) fails with recovery steps instead of silently skipping. Runs only from `main`, one at a time.

## Validating changes

```bash
# Lint/style check
brew style --formula drod3763/tap/rar
brew style --formula drod3763/tap/truenas-mcp
brew style --formula drod3763/tap/humble-cli
brew style --formula drod3763/tap/osewa
brew style --cask drod3763/tap/openin-helper
brew style --cask drod3763/tap/amphetamine-power-protect
brew style --cask drod3763/tap/pocket-sync
brew style --cask drod3763/tap/quiver-launcher
brew style --cask drod3763/tap/quiver-launcher@beta
brew style --cask drod3763/tap/hint-control
brew style --cask drod3763/tap/nono

# Audit
brew audit --strict drod3763/tap/rar
brew audit --strict drod3763/tap/truenas-mcp
brew audit --strict drod3763/tap/humble-cli
brew audit --strict drod3763/tap/osewa
brew audit --cask --strict drod3763/tap/openin-helper
brew audit --cask --strict drod3763/tap/amphetamine-power-protect
brew audit --cask --strict drod3763/tap/pocket-sync
brew audit --cask --strict drod3763/tap/quiver-launcher
brew audit --cask --strict drod3763/tap/quiver-launcher@beta
brew audit --cask --strict drod3763/tap/hint-control
brew audit --cask drod3763/tap/nono  # --strict flags the token shared with the core formula
```

CI (`tests.yml`) runs `brew test-bot` across Ubuntu (x86_64 and ARM) and macOS ARM on every push/PR. Intel macOS isn't supported: Homebrew moved it to Tier 3 in September 2026 (no bottles, no CI, removal planned for September 2027), so the tap ships Apple Silicon builds only on macOS (`depends_on arch: :arm64`). Linux keeps both ARM and x86_64.

## Commit conventions

Use [Conventional Commits](https://www.conventionalcommits.org/) for hand-written changes:

```
<type>[optional scope]: <description>
```

Types used in this repo:

| Type | When |
|------|------|
| `feat` | New formula, cask, or updater script |
| `fix` | Bug fix in formula, cask, or script |
| `chore` | Repo setup, CI config, tooling changes |

Examples:
```
feat: add truenas-mcp formula with automated updater
fix: resolve shfmt and shellcheck issues in update-truenas-mcp.sh
chore: init drod3763/tap homebrew tap
```

Version bumps (from updater scripts or workflows) use Homebrew's own format instead, `<name> <version>` with the bare version (no `v` prefix), e.g. `rar 7.21` or `truenas-mcp 1.0.1`. This matches homebrew-core's [required format](https://docs.brew.sh/Formula-Cookbook#commit) and what `brew bump-formula-pr` generates.

## Key conventions

- Update scripts patch Ruby source files via inline `ruby -e` — no gems needed, just `curl` + `shasum`/`sha256sum`.
- RAR URL pattern: `rarmacos-arm-<compact_version>.tar.gz` where compact strips dots (e.g. `7.20` → `720`).
- OpenIn Helper URL pattern: `OpenIn%20Helper%20<version>.zip` (space URL-encoded).
- Power Protect has no upstream releases: the cask URL is pinned to a commit SHA (`raw.githubusercontent.com/x74353/Amphetamine-Power-Protect/<sha>/DMG/...`) and the version is that commit's timestamp (`YYYY.MM.DD.HHMMSS`). The DMG holds a `.pkg`; the cask uses `pkg` + `uninstall pkgutil:` (macOS Installer handles the Touch ID/sudoers auth — no hand-rolled root writes).
- Every updater workflow is split into read-only jobs (`contents: read`, checkout with `persist-credentials: false`) that run the updater, style/audit and any install/test, and a write job that only downloads the validated file as an artifact and opens the PR (`add-paths:` scoped to that file). The write job never sets up Homebrew or runs upstream code, and it re-validates the version string before using it in the branch/title. Keep new updaters in this shape; bind `workflow_dispatch` inputs through `env:`, never `${{ inputs.* }}` in a `run:` body.
- The write jobs open PRs with the `TAP_PR_TOKEN` secret (fine-grained PAT scoped to this repo: Contents + Pull requests read/write). PRs opened with the default `GITHUB_TOKEN` have their `tests.yml` run held at `action_required` until manually approved; the PAT avoids that. Never give the PAT to a job that also downloads or runs upstream content. If the secret is missing, the workflows fall back to `GITHUB_TOKEN` (PRs still open, but the hold returns). The PAT is set to no expiration, but GitHub deletes PATs unused for a year; an invalid PAT fails the "Create pull request" step (it does not fall back), so regenerate it and re-run `gh secret set TAP_PR_TOKEN`.
- `main` is protected by the "Protect main" ruleset with no bypass actors: every change lands through a PR, and the three `test-bot` checks (`ubuntu-24.04`, `ubuntu-24.04-arm`, `macos-26`) must pass. Merge PRs with a squash merge. No bottles are published, and there's no `brew pr-pull` label flow (it can't push to `main`).
