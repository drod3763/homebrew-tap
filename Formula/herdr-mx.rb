class HerdrMx < Formula
  desc "Terminal workspace manager for AI coding agents (drod3763 fork)"
  homepage "https://github.com/drod3763/herdr-mx"
  url "https://github.com/drod3763/herdr-mx/releases/download/v0.7.3-mx.1/herdr-macos-aarch64"
  version "0.7.3-mx.1"
  sha256 "bab13dc597bee78c6ef5d871986c354e3abf0b69ee7d84805b4cbe52eca4018c"
  license "AGPL-3.0-or-later"
  livecheck do
    url :stable
    regex(/^v?(\d+(?:\.\d+)+-mx\.\d+)$/i)
    strategy :github_latest
  end

  # The fork is no longer maintained and its updater is gone. A future-dated disable!
  # warns as a deprecation until that date, then blocks installs (deprecate! alone only
  # displays an estimated cutoff). The formula itself is removed in a later change.
  disable! date: "2027-12-14", because: :unmaintained

  # Apple Silicon only on macOS: Homebrew moved Intel macOS to Tier 3 in September 2026,
  # and this tap no longer ships or tests Intel Mac builds. on_linux overrides the URL.
  on_macos do
    depends_on arch: :arm64
  end

  on_linux do
    if Hardware::CPU.arm?
      url "https://github.com/drod3763/herdr-mx/releases/download/v0.7.3-mx.1/herdr-linux-aarch64"
      sha256 "14e4affb5dacc81958a34037e89a8cddec0ae99c50a95d820530711cb55c1f0e"
    else
      url "https://github.com/drod3763/herdr-mx/releases/download/v0.7.3-mx.1/herdr-linux-x86_64"
      sha256 "be49274867b124ed2e2f55d6790b9a0d46a52999ed09eee57d3dd79ee3eacb39"
    end
  end

  # Installs the `herdr` binary, which would conflict with an upstream herdr formula.
  conflicts_with "herdr", because: "both install a `herdr` binary"

  def install
    # Release asset is a single bare binary whose name varies by platform.
    binaries = Dir["herdr-*"]
    odie "expected exactly one herdr-* asset, found #{binaries.length}" if binaries.length != 1
    bin.install binaries.first => "herdr"
    # An HTTP download of a naked binary does not carry the executable bit; set it explicitly.
    chmod 0555, bin/"herdr"
  end

  service do
    run [opt_bin/"herdr", "server"]
    keep_alive true
    log_path var/"log/herdr.log"
    error_log_path var/"log/herdr.log"
  end

  test do
    # `herdr --version` prints the full fork version (e.g. "herdr 0.7.1-mx.1"),
    # so assert against the formula version to stay correct across updates.
    assert_match version.to_s, shell_output("#{bin}/herdr --version")
  end
end
