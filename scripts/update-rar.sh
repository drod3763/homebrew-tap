#!/usr/bin/env bash
set -euo pipefail

if [[ $# -ne 1 ]]
then
  printf 'Usage: %s <version>\n' "$0" >&2
  printf 'Example: %s 7.21\n' "$0" >&2
  exit 1
fi

version="$1"
if [[ ! "${version}" =~ ^[0-9]+(\.[0-9]+)*$ ]]
then
  printf 'Version must look like 7.20\n' >&2
  exit 1
fi

compact_version="${version//./}"
repo_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
formula_path="${repo_root}/Formula/rar.rb"

# Apple Silicon only: Homebrew moved Intel macOS to Tier 3 in September 2026.
arm_url="https://www.win-rar.com/fileadmin/winrar-versions/rarmacos-arm-${compact_version}.tar.gz"

sha_for_url()
{
  local url="$1"
  if command -v shasum >/dev/null 2>&1
  then
    curl -fL "${url}" | shasum -a 256 | cut -d' ' -f1
    return
  fi

  if command -v sha256sum >/dev/null 2>&1
  then
    curl -fL "${url}" | sha256sum | cut -d' ' -f1
    return
  fi

  printf 'Need shasum or sha256sum in PATH\n' >&2
  exit 1
}

printf 'Calculating ARM checksum...\n'
arm_sha="$(sha_for_url "${arm_url}")"

FORMULA_PATH="${formula_path}" VERSION="${version}" ARM_URL="${arm_url}" ARM_SHA="${arm_sha}" ruby -e '
path = ENV.fetch("FORMULA_PATH")
version = ENV.fetch("VERSION")
arm_url = ENV.fetch("ARM_URL")
arm_sha = ENV.fetch("ARM_SHA")
raise "Refusing to write a non-sha256 checksum" unless arm_sha.match?(/\A[0-9a-f]{64}\z/)

content = File.read(path)
raise "Failed to update #{path}: version line not found" unless content =~ /^  version "[^"]+"$/
raise "Failed to update #{path}: url line not found" unless content =~ /^  url "[^"]+"$/
raise "Failed to update #{path}: sha256 line not found" unless content =~ /^  sha256 "[0-9a-f]{64}"$/

updated = content.sub(/^  version "[^"]+"$/, %(  version "#{version}"))
updated = updated.sub(/^  url "[^"]+"$/, %(  url "#{arm_url}"))
updated = updated.sub(/^  sha256 "[0-9a-f]{64}"$/, %(  sha256 "#{arm_sha}"))

raise "Failed to update #{path}: version" unless updated.include?(%(version "#{version}"))
raise "Failed to update #{path}: url" unless updated.include?(%(url "#{arm_url}"))
raise "Failed to update #{path}: sha256" unless updated.include?(%(sha256 "#{arm_sha}"))

File.write(path, updated)
'

printf 'Updated %s to version %s\n' "${formula_path}" "${version}"
printf 'ARM SHA256: %s\n' "${arm_sha}"
