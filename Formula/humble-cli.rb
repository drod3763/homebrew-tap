class HumbleCli < Formula
  desc "CLI for downloading your Humble Bundle purchases"
  homepage "https://github.com/smbl64/humble-cli"
  url "https://github.com/smbl64/humble-cli/archive/refs/tags/v2.0.2.tar.gz"
  sha256 "7f1a4750deb6dcc9739de3220cbda036a42401905507ab2cd1f506e5d7a5dfa9"
  license "MIT"

  livecheck do
    url :stable
    strategy :github_latest
  end

  depends_on "go" => :build

  def install
    system "go", "build", *std_go_args(ldflags: "-s -w -X main.version=#{version}"), "./cmd/humble-cli"
    generate_completions_from_executable(bin/"humble-cli", "completion")
  end

  test do
    assert_match version.to_s, shell_output("#{bin}/humble-cli --version")
  end
end
