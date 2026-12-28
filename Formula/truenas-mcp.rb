class TruenasMcp < Formula
  desc "MCP server enabling AI models to interact with the TrueNAS API"
  homepage "https://github.com/truenas/truenas-mcp"
  url "https://github.com/truenas/truenas-mcp/archive/refs/tags/v1.0.2.tar.gz"
  sha256 "c5c964bd44437a260b97ff9e246d310d9aee432454f9be490162ee3658d829eb"
  license "GPL-3.0-only"

  livecheck do
    url :stable
    strategy :github_latest
  end

  depends_on "go" => :build

  def install
    system "go", "build", *std_go_args(ldflags: "-s -w"), "./cmd/truenas-mcp"
  end

  test do
    assert_match "truenas-mcp version", shell_output("#{bin}/truenas-mcp --version")
  end
end
