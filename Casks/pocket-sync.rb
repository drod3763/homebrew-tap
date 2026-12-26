cask "pocket-sync" do
  version "7.3.0"
  sha256 "ee0d7e55c02a8d4fec95a6b4695180145df1d3a6f4884f0411d68d8ec184fe09"

  url "https://github.com/neil-morrison44/pocket-sync/releases/download/v#{version}/Pocket.Sync_#{version}_universal.dmg"
  name "Pocket Sync"
  desc "Manage cores, saves, screenshots and more on an Analogue Pocket"
  homepage "https://github.com/neil-morrison44/pocket-sync"

  livecheck do
    url :url
    strategy :github_latest
  end

  # The app ships Tauri's built-in updater (signed latest.json on GitHub Releases).
  auto_updates true
  depends_on macos: :monterey

  app "Pocket Sync.app"

  zap trash: [
    "~/Library/Application Support/today.neil.pocket-sync",
    "~/Library/Caches/today.neil.pocket-sync",
    "~/Library/Preferences/today.neil.pocket-sync.plist",
    "~/Library/Saved Application State/today.neil.pocket-sync.savedState",
    "~/Library/WebKit/today.neil.pocket-sync",
  ]
end
