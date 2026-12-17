class Osewa < Formula
  desc "Persistent remote terminals over QUIC and TLS WebSocket"
  homepage "https://osewa.dev"
  url "https://github.com/rjyo/osewa/releases/download/v0.1.9/osewa-darwin-arm64.gz"
  sha256 "1a99f0df139ee9003384c2db44b72938acba02d25f82908dc19155efaf273340"
  license "Apache-2.0"
  revision 1

  livecheck do
    url :stable
    strategy :github_latest
  end

  # Apple Silicon only on macOS: Homebrew moved Intel macOS to Tier 3 in September 2026,
  # and this tap no longer ships or tests Intel Mac builds. on_linux overrides the URL.
  on_macos do
    depends_on arch: :arm64
  end

  on_linux do
    if Hardware::CPU.arm?
      url "https://github.com/rjyo/osewa/releases/download/v0.1.9/osewa-linux-arm64.gz"
      sha256 "f24e56717137de202e8fe577a72a1654ddd9f782f969a24df1d2d9c33ab31a3b"
    else
      url "https://github.com/rjyo/osewa/releases/download/v0.1.9/osewa-linux-amd64.gz"
      sha256 "c11a96b378621d0db5ae8bcde38ccbdd0c9c8ba05a706bed0ba5bc79fd6bb012"
    end
  end

  # Every shipped platform's build, so `osewa login` can install osewa on a host whose
  # OS/arch differs from this one (it looks for them in $OSEWA_DIST). No Intel Mac build:
  # for such a host, a released osewa downloads the matching build itself at login.
  resource "osewa-darwin-arm64" do
    url "https://github.com/rjyo/osewa/releases/download/v0.1.9/osewa-darwin-arm64.gz"
    sha256 "1a99f0df139ee9003384c2db44b72938acba02d25f82908dc19155efaf273340"
  end

  resource "osewa-linux-amd64" do
    url "https://github.com/rjyo/osewa/releases/download/v0.1.9/osewa-linux-amd64.gz"
    sha256 "c11a96b378621d0db5ae8bcde38ccbdd0c9c8ba05a706bed0ba5bc79fd6bb012"
  end

  resource "osewa-linux-arm64" do
    url "https://github.com/rjyo/osewa/releases/download/v0.1.9/osewa-linux-arm64.gz"
    sha256 "f24e56717137de202e8fe577a72a1654ddd9f782f969a24df1d2d9c33ab31a3b"
  end

  def install
    # Each release asset is a single gzipped binary; Homebrew gunzips it to its
    # asset name minus ".gz", which varies by platform.
    binaries = Dir["osewa-*"]
    odie "expected exactly one osewa-* asset, found #{binaries.length}" if binaries.length != 1
    libexec.install binaries.first => "osewa"
    chmod 0555, libexec/"osewa"

    resources.each do |r|
      r.stage do
        (libexec/"dist").install Dir["osewa-*"].first => r.name
        chmod 0555, libexec/"dist"/r.name
      end
    end

    # bin/osewa must be the binary itself, not a write_env_script wrapper. moshi-hook
    # (Moshi's host daemon) keeps a running osewa server only when it has the same
    # content as the osewa it finds on PATH. A wrapper script never matches, so
    # moshi-hook restarts the server on every device enroll, fights the brew service,
    # and Moshi hangs at "Setting up Osewa on the host". Self-update stays off for the
    # server through the service env below; for the CLI, see the caveats.
    bin.install_symlink libexec/"osewa"
  end

  def caveats
    <<~EOS
      To run the osewa server on this host (and start it at login):
        brew services start osewa
      or in a Brewfile:
        brew "drod3763/tap/osewa", start_service: true, restart_service: :changed

      Use that instead of `osewa service install`, which writes its own launchd/systemd
      unit. Upgrade with `brew upgrade osewa`, not `osewa update` (which would replace the
      Homebrew-managed binary). The brew service runs with self-update off; to turn off
      the CLI's update checks too:
        osewa set auto-update off

      To let `osewa login` install on a host of another OS/arch without downloading
      that build, point it at the bundled builds:
        export OSEWA_DIST=#{opt_libexec}/dist

      When logging in to a host where osewa came from Homebrew, pass --no-install so
      login uses that osewa instead of uploading one to ~/.local/bin:
        osewa login --no-install <host>
      Its non-interactive ssh PATH must include #{HOMEBREW_PREFIX}/bin.
    EOS
  end

  service do
    run [opt_bin/"osewa", "server"]
    keep_alive true
    # Matches upstream's own launchd agent: launchd's default tier throttles the server
    # and the shells it starts below ones started over sshd.
    process_type :interactive
    environment_variables OSEWA_AUTO_UPDATE: "off"
    log_path var/"log/osewa.log"
    error_log_path var/"log/osewa.log"
  end

  test do
    assert_match "osewa #{version}", shell_output("#{bin}/osewa --version")
    %w[darwin-arm64 linux-amd64 linux-arm64].each do |platform|
      assert_predicate libexec/"dist/osewa-#{platform}", :executable?
    end
  end
end
