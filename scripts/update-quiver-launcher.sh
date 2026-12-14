#!/usr/bin/env bash
set -euo pipefail

repo_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cask_path="${repo_root}/Casks/quiver-launcher.rb"
repo="QuiverLauncher/quiver-launcher"

if [[ $# -gt 1 ]]
then
  printf 'Usage: %s [tag]\n' "$0" >&2
  printf 'Examples:\n' >&2
  printf '  %s           # use latest stable GitHub release\n' "$0" >&2
  printf '  %s v4.3.0    # pin specific release tag\n' "$0" >&2
  exit 1
fi

# Fetch a GitHub API URL, adding the auth header only when a token is present (a token lifts
# the unauthenticated rate limit shared by every job on a runner's public IP).
gh_api_get()
{
  if [[ -n "${GITHUB_TOKEN:-}" ]]
  then
    curl -fsSL -H "Authorization: Bearer ${GITHUB_TOKEN}" "$1"
  else
    curl -fsSL "$1"
  fi
}

# releases/latest skips drafts and prereleases, so this only ever tracks stable 4.x+.
detect_latest()
{
  gh_api_get "https://api.github.com/repos/${repo}/releases/latest" |
    ruby -rjson -e 'puts JSON.parse(STDIN.read).fetch("tag_name")'
}

if [[ $# -eq 1 ]]
then
  tag="$1"
else
  printf 'Detecting latest stable release...\n'
  tag="$(detect_latest)"
fi

if [[ ! "${tag}" =~ ^v[0-9]+(\.[0-9]+)+$ ]]
then
  printf 'Tag must look like v4.3.0 (stable only)\n' >&2
  exit 1
fi

version="${tag#v}"

# The cask declares auto_updates, which only holds from 4.3.0: earlier Mac builds point at
# the release page instead of replacing their own bundle (update.rs Kind::Elsewhere).
if ! MIN="4.3.0" ruby -e 'exit(Gem::Version.new(ARGV[0]) >= Gem::Version.new(ENV.fetch("MIN")) ? 0 : 1)' "${version}"
then
  printf 'Refusing %s: versions before 4.3.0 cannot update themselves on macOS, but the cask declares auto_updates\n' "${tag}" >&2
  exit 1
fi

base="https://github.com/${repo}/releases/download/${tag}"
asset="QuiverLauncher_${version}_universal.dmg"

if command -v shasum >/dev/null 2>&1
then
  sha256_of() { shasum -a 256 "$1" | cut -d' ' -f1; }
elif command -v sha256sum >/dev/null 2>&1
then
  sha256_of() { sha256sum "$1" | cut -d' ' -f1; }
else
  printf 'Need shasum or sha256sum in PATH\n' >&2
  exit 1
fi

workdir="$(mktemp -d "${TMPDIR:-/tmp}/quiver-launcher.XXXXXX")"
trap 'rm -rf "${workdir}"' EXIT

# Upstream ships no .sha256 sidecar, but GitHub records a digest for every release asset;
# require it to agree with the download before pinning, so a partial download or a swapped
# asset cannot land as a "valid" checksum. Fails closed if the asset or digest is missing,
# including if a release drops the universal DMG layout.
printf 'Looking up GitHub digest for %s...\n' "${asset}"
published="$(
  gh_api_get "https://api.github.com/repos/${repo}/releases/tags/${tag}" |
    ASSET="${asset}" ruby -rjson -e '
      release = JSON.parse(STDIN.read)
      abort "#{release["tag_name"]} is a prerelease; this cask tracks stable releases only" if release["prerelease"]
      asset = release.fetch("assets").find { |a| a["name"] == ENV.fetch("ASSET") }
      abort "Release has no asset #{ENV.fetch("ASSET")} (did the release layout change?)" unless asset
      digest = asset["digest"].to_s
      abort "Asset has no sha256 digest" unless digest.start_with?("sha256:")
      puts digest.delete_prefix("sha256:")
    '
)"

printf 'Downloading + hashing %s...\n' "${asset}"
curl -fsSL -o "${workdir}/${asset}" "${base}/${asset}"
sha="$(sha256_of "${workdir}/${asset}")"
if [[ "${sha}" != "${published}" ]]
then
  printf 'Checksum mismatch: computed %s, release says %s\n' "${sha}" "${published}" >&2
  exit 1
fi

CASK_PATH="${cask_path}" VERSION="${version}" SHA="${sha}" ruby -e '
path = ENV.fetch("CASK_PATH")
version = ENV.fetch("VERSION")
sha = ENV.fetch("SHA")
raise "Refusing to write a non-sha256 checksum" unless sha.match?(/\A[0-9a-f]{64}\z/)

content = File.read(path)
raise "Failed to update #{path}: version line not found" unless content =~ /^  version "[^"]+"$/
raise "Failed to update #{path}: sha256 line not found" unless content =~ /^  sha256 "[0-9a-f]{64}"$/

updated = content.sub(/^  version "[^"]+"$/, %(  version "#{version}"))
updated = updated.sub(/^  sha256 "[0-9a-f]{64}"$/, %(  sha256 "#{sha}"))

raise "Failed to update #{path}: version" unless updated.include?(%(version "#{version}"))
raise "Failed to update #{path}: sha256" unless updated.include?(%(sha256 "#{sha}"))

File.write(path, updated)
'

printf 'Updated %s to %s (%s)\n' "${cask_path}" "${version}" "${sha}"
