#!/bin/sh
# Writes the Homebrew formula of a release: packaging/formula.sh build/bloodtable-macos-arm64.zip > Formula/bloodtable.rb
# A cask would not do: Homebrew marks those as downloaded, and macOS then blocks an app without an Apple certificate.
set -eu
[ $# = 1 ] || { echo "usage: $0 ZIP" >&2; exit 2; }
version=$(sed -n 's/^pub const VERSION: str = "\(.*\)"$/\1/p' "$(dirname "$0")/../app/update.blood")
sum=$(shasum -a 256 "$1" | cut -d' ' -f1)
cat <<RUBY
class Bloodtable < Formula
  desc "Fast native database client"
  homepage "https://github.com/k11q/bloodtable"
  url "https://github.com/k11q/bloodtable/releases/download/v$version/bloodtable-macos-arm64.zip"
  sha256 "$sum"
  license "MIT"

  depends_on arch: :arm64
  depends_on macos: :sequoia

  def install
    (prefix/"bloodtable.app").install "Contents"
    bin.write_exec_script prefix/"bloodtable.app/Contents/MacOS/bloodtable"
  end

  def caveats
    <<~EOS
      To find bloodtable in Spotlight and Launchpad:
        ln -sfn #{opt_prefix}/bloodtable.app ~/Applications/bloodtable.app
      After an upgrade, macOS asks once for each saved password. Choose "Always Allow".
    EOS
  end

  test do
    assert_match version.to_s, shell_output("#{bin}/bloodtable --version")
  end
end
RUBY
