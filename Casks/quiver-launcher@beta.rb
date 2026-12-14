cask "quiver-launcher@beta" do
  version "4.0.0-beta.7"
  sha256 "220fe4f1cbd418b3f9a29e532b00b6cc163796d9ef8e416e5c3e631488720e92"

  url "https://github.com/tgeorgiadis/quiver-launcher/releases/download/v#{version}/QuiverLauncher_#{version}_universal.dmg"
  name "Quiver Launcher Beta"
  desc "Launcher for community game ports, recompilations and recreations"
  homepage "https://quiverlauncher.com/"

  # Track prereleases too: the 4.x line only ships as GitHub prereleases for now.
  livecheck do
    url :url
    regex(/^v?(\d+(?:\.\d+)+(?:-beta\.\d+)?)$/i)
    strategy :github_releases do |json, regex|
      json.map do |release|
        next if release["draft"]

        release["tag_name"]&.[](regex, 1)
      end
    end
  end

  # Retired: 4.x is stable now, and the stable cask tracks it and updates itself. The two
  # casks conflict (same app), so the reason spells out the uninstall step the switch needs;
  # without --zap, so the app's data in com.quiverlauncher.app carries over.
  deprecate! date:             "2026-12-14",
             because:          "is replaced by quiver-launcher " \
                               "(run `brew uninstall --cask quiver-launcher@beta` first, without --zap)",
             replacement_cask: "quiver-launcher"

  # No auto_updates: on macOS the 4.0 betas only pointed at the release page
  # (update.rs Kind::Elsewhere), so updates shipped through `brew upgrade`.
  conflicts_with cask: "quiver-launcher"
  depends_on :macos

  app "Quiver Launcher.app"

  # Upstream ships an unsigned, unnotarized build, so Gatekeeper refuses to open it once
  # Homebrew quarantines the download. Strip the attribute while the bundle is still staged
  # (steps default to the staged dir); integrity is already pinned by sha256.
  preflight_steps do
    run "/usr/bin/xattr", args: ["-dr", "com.apple.quarantine", "Quiver Launcher.app"], chdir: "."
  end

  zap trash: [
    "~/Library/Application Support/com.quiverlauncher.app",
    "~/Library/Caches/com.quiverlauncher.app",
    "~/Library/WebKit/com.quiverlauncher.app",
  ]
end
