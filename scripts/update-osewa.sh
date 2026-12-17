#!/usr/bin/env bash
set -euo pipefail

repo_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
formula_path="${repo_root}/Formula/osewa.rb"

if [[ $# -gt 1 ]]
then
  printf 'Usage: %s [tag]\n' "$0" >&2
  printf 'Examples:\n' >&2
  printf '  %s           # use latest GitHub release\n' "$0" >&2
  printf '  %s v0.1.9    # pin specific release tag\n' "$0" >&2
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

detect_latest()
{
  gh_api_get "https://api.github.com/repos/rjyo/osewa/releases/latest" |
    ruby -rjson -e 'puts JSON.parse(STDIN.read).fetch("tag_name")'
}

if [[ $# -eq 1 ]]
then
  tag="$1"
else
  printf 'Detecting latest release...\n'
  tag="$(detect_latest)"
fi

if [[ ! "${tag}" =~ ^v[0-9]+(\.[0-9]+)+$ ]]
then
  printf 'Tag must look like v0.1.9\n' >&2
  exit 1
fi

base="https://github.com/rjyo/osewa/releases/download/${tag}"
# No Intel Mac build: Homebrew moved Intel macOS to Tier 3 in September 2026.
platforms=(darwin-arm64 linux-amd64 linux-arm64)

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

# Explicit template — portable across GNU and BSD (macOS) mktemp.
workdir="$(mktemp -d "${TMPDIR:-/tmp}/osewa.XXXXXX")"
trap 'rm -rf "${workdir}"' EXIT

printf 'Fetching release metadata and SHA256SUMS for %s...\n' "${tag}"
gh_api_get "https://api.github.com/repos/rjyo/osewa/releases/tags/${tag}" >"${workdir}/release.json"
curl -fsSL -o "${workdir}/SHA256SUMS" "${base}/SHA256SUMS"

# Every asset must agree three ways before it is pinned: the bytes downloaded here, the
# release's own SHA256SUMS (what upstream's install.sh checks), and the digest GitHub
# recorded at upload. A missing asset, digest or SHA256SUMS line fails closed.
expected_sha()
{
  local asset="$1"
  RELEASE_JSON="${workdir}/release.json" SUMS="${workdir}/SHA256SUMS" ASSET="${asset}" ruby -rjson -e '
    asset = ENV.fetch("ASSET")
    found = JSON.parse(File.read(ENV.fetch("RELEASE_JSON"))).fetch("assets").find { |a| a["name"] == asset }
    abort "Release has no asset #{asset}" unless found
    digest = found["digest"].to_s
    abort "Asset #{asset} has no sha256 digest" unless digest.start_with?("sha256:")
    digest = digest.delete_prefix("sha256:")
    line = File.readlines(ENV.fetch("SUMS")).map(&:split).find { |fields| fields[1] == asset }
    abort "SHA256SUMS has no line for #{asset}" unless line
    abort "SHA256SUMS (#{line[0]}) and GitHub digest (#{digest}) disagree for #{asset}" unless line[0] == digest
    puts digest
  '
}

shas=()
for platform in "${platforms[@]}"
do
  asset="osewa-${platform}.gz"
  printf 'Verifying + hashing %s...\n' "${asset}"
  expected="$(expected_sha "${asset}")"
  curl -fsSL -o "${workdir}/${asset}" "${base}/${asset}"
  actual="$(sha256_of "${workdir}/${asset}")"
  if [[ "${actual}" != "${expected}" ]]
  then
    printf 'Checksum mismatch for %s: computed %s, release says %s\n' "${asset}" "${actual}" "${expected}" >&2
    exit 1
  fi
  shas+=("${actual}")
done

# Each asset appears twice in the formula: once as the native download (the top-level url for
# macOS arm64, on_linux for Linux) and once as a resource bundled into libexec/dist. Rewrite both url/sha256 pairs per asset.
FORMULA_PATH="${formula_path}" TAG="${tag}" \
  DARWIN_ARM64_SHA="${shas[0]}" LINUX_AMD64_SHA="${shas[1]}" LINUX_ARM64_SHA="${shas[2]}" ruby -e '
path = ENV.fetch("FORMULA_PATH")
tag = ENV.fetch("TAG")
shas = {
  "darwin-arm64" => ENV.fetch("DARWIN_ARM64_SHA"),
  "linux-amd64"  => ENV.fetch("LINUX_AMD64_SHA"),
  "linux-arm64"  => ENV.fetch("LINUX_ARM64_SHA"),
}

updated = File.read(path)
current_tags = updated.scan(%r{/releases/download/(v[^/"]+)/osewa-}).flatten.uniq
raise "Failed to update #{path}: expected one pinned tag, found #{current_tags.inspect}" unless current_tags.length == 1

if current_tags.first == tag
  # Same-tag re-pin (the weekly run when upstream has no newer release). Keep the revision:
  # it marks a packaging fix such as 0.1.9_1, and dropping it would roll installs back to
  # 0.1.9. Refuse replaced assets: new bytes under an unchanged package version would reach
  # fresh installs only, so a maintainer has to review them and ship them with a revision bump.
  shas.each do |platform, sha|
    pinned = updated.scan(%r{/osewa-#{platform}\.gz"\n\s*sha256 "([0-9a-f]{64})"}).flatten.uniq
    next if pinned == [sha]

    raise "#{tag} osewa-#{platform}.gz changed upstream (pinned #{pinned.join(", ")}, release now #{sha}); " \
          "review the new asset, then pin it by hand with a revision bump"
  end
else
  # Drop any manual revision line on an upstream bump: revision is a per-version counter, so a
  # stale one carried into a new version would yield e.g. 0.2.0_1. A bump resets it.
  updated = updated.sub(/^\s*revision\s+\d+\s*\n/, "")
end

shas.each do |platform, sha|
  pair = %r{url "https://github\.com/rjyo/osewa/releases/download/v[^/"]+/osewa-#{platform}\.gz"\n(\s*)sha256 "[0-9a-f]{64}"}
  count = updated.scan(pair).length
  raise "Failed to update #{path}: expected 2 url/sha256 pairs for #{platform}, found #{count}" unless count == 2

  updated = updated.gsub(pair) { %(url "https://github.com/rjyo/osewa/releases/download/#{tag}/osewa-#{platform}.gz"\n#{Regexp.last_match(1)}sha256 "#{sha}") }
  raise "Failed to update #{path}: #{platform} sha256" unless updated.scan(sha).length == 2
end

stale = updated.scan(%r{/releases/download/(v[^/"]+)/}).flatten.uniq - [tag]
raise "Failed to update #{path}: stale tags #{stale.join(", ")}" unless stale.empty?

File.write(path, updated)
'

printf 'Updated %s to %s\n' "${formula_path}" "${tag}"
for i in "${!platforms[@]}"
do
  printf '%-14s %s\n' "${platforms[${i}]}:" "${shas[${i}]}"
done
