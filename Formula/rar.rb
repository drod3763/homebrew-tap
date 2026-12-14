class Rar < Formula
  desc "Command-line archive manager for RAR and ZIP files"
  homepage "https://www.rarlab.com/"
  url "https://www.win-rar.com/fileadmin/winrar-versions/rarmacos-arm-720.tar.gz"
  version "7.20"
  sha256 "e0e363c8f7b48f0dad54deabd1dc462a300ab740226e9eb2c091edbd2e05bd4a"
  license :cannot_represent

  # Apple Silicon only: Homebrew moved Intel macOS to Tier 3 in September 2026, and this
  # tap no longer ships or tests Intel Mac builds.
  depends_on arch: :arm64
  depends_on :macos

  def install
    bin.install "rar", "unrar"
    pkgshare.install "acknow.txt", "default.sfx", "license.txt", "order.htm"
    pkgshare.install "rar.txt", "rarfiles.lst", "readme.txt", "whatsnew.txt"
  end

  test do
    assert_path_exists bin/"rar"
    assert_path_exists bin/"unrar"
  end
end
