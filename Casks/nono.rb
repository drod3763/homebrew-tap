cask "nono" do
  version "0.84.0"
  sha256 "7979b3eeb3d3c13338e55ddeb05a2a9208cd637567c4bc16be28c377cdc5527a"

  url "https://github.com/nolabs-ai/nono/releases/download/v#{version}/nono-v#{version}-aarch64-apple-darwin.tar.gz"
  name "nono"
  desc "Capability-based sandbox shell for AI agents with OS-enforced isolation"
  homepage "https://github.com/nolabs-ai/nono"

  livecheck do
    url :url
    strategy :github_latest
  end

  # homebrew-core has a formula also named `nono`. Its bottle is built from source and is
  # only ad-hoc, linker signed (no team ID), while this cask installs upstream's Developer
  # ID signed, notarized release binary. Casks cannot declare a formula conflict (Homebrew
  # accepts only `conflicts_with cask:`), but both install `bin/nono`, so the `binary`
  # stanza refuses to overwrite a linked formula. Run `brew uninstall --formula nono`
  # before installing this cask.

  # Apple Silicon only: Homebrew moved Intel macOS to Tier 3 in September 2026, and this
  # tap no longer ships or tests Intel Mac builds.
  depends_on arch: :arm64
  depends_on :macos

  binary "nono"

  # The sha256 pins the archive, but an updater could still pin a swapped one. Refuse to
  # link any binary that is not Developer ID signed by nono's publisher (team 54DFBSV5GX)
  # with the expected identifier. codesign exits non-zero when the requirement fails, and
  # that aborts the install before `bin/nono` is linked. Steps run in the staged dir.
  preflight_steps do
    run "/usr/bin/codesign",
        args:  [
          "--verify",
          "--strict",
          "-R=anchor apple generic and identifier \"ai.nolabs.nono\" " \
          "and certificate 1[field.1.2.840.113635.100.6.2.6] exists " \
          "and certificate leaf[field.1.2.840.113635.100.6.1.13] exists " \
          "and certificate leaf[subject.OU] = \"54DFBSV5GX\"",
          "nono",
        ],
        chdir: "."
  end

  zap trash: [
    "~/.config/nono",
    "~/.nono",
  ]
end
