cask "quiver-launcher" do
  version "4.3.0"
  sha256 "678c918910ac42aa1e2a377ef473e26d121e549e0c7161dc7aa904c457084860"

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
