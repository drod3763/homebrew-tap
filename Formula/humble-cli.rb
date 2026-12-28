class HumbleCli < Formula
  desc "CLI for downloading your Humble Bundle purchases"
  homepage "https://github.com/smbl64/humble-cli"
  url "https://github.com/smbl64/humble-cli/archive/refs/tags/v2.1.0.tar.gz"
  sha256 "69fb406d5db6b6b45e8202cb1a96fc08d98c1b7a8b209659ac79409c77ec7016"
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
