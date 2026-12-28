cask "quiver-launcher" do
  version "4.4.1"
  sha256 "6ac527ad34723e01723b12454b28a7f5ef5eba5696be8fa6b615533760bfff9e"

  url "https://github.com/QuiverLauncher/quiver-launcher/releases/download/v#{version}/QuiverLauncher_#{version}_universal.dmg"
  name "Quiver Launcher"
  desc "Launcher for community game ports, recompilations and recreations"
  homepage "https://quiverlauncher.com/"

  livecheck do
    url :url
    strategy :github_latest
  end

  # 4.x on macOS replaces its own app bundle from the release's signed .app.tar.gz
  # (update.rs Kind::MacApp), so it updates itself between tap bumps.
  auto_updates true
  conflicts_with cask: "quiver-launcher@beta"
  # Apple Silicon only: Homebrew moved Intel macOS to Tier 3 in September 2026, and this
  # tap no longer ships or tests Intel Mac builds.
  depends_on arch: :arm64
  depends_on :macos

  app "Quiver Launcher.app"

  # Also clears what the 3.x (Velopack) launcher this cask shipped before 4.0 left behind
  # (QuiverLauncher, velopack and com.QuiverLauncher paths).
  zap trash: [
    "~/Library/Application Support/com.quiverlauncher.app",
    "~/Library/Application Support/QuiverLauncher",
    "~/Library/Caches/com.quiverlauncher.app",
    "~/Library/Caches/velopack/QuiverLauncher",
    "~/Library/Logs/velopack_QuiverLauncher.log",
    "~/Library/Preferences/com.quiverlauncher.app.plist",
    "~/Library/Preferences/com.QuiverLauncher.QuiverLauncher.plist",
    "~/Library/Saved Application State/com.quiverlauncher.app.savedState",
    "~/Library/WebKit/com.quiverlauncher.app",
  ]
end
