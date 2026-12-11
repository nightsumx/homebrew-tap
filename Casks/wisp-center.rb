cask "wisp-center" do
  version "0.2.0"
  sha256 "1b76bee274d6c4d8a74d373a5166f0c02aea0e93f5367d189b6af57317f70566"

  url "https://github.com/nightsumx/wisp/releases/download/v#{version}/WispCenter-#{version}-darwin-arm64.zip"
  name "WispCenter"
  desc "Native macOS menu bar & dashboard for Wisp OS sandboxes"
  homepage "https://github.com/nightsumx/wisp"

  depends_on arch: :arm64
  depends_on macos: ">= :ventura"

  app "WispCenter.app"
end
