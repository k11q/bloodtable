#!/bin/sh
# Writes the Homebrew cask of a release: packaging/cask.sh build/bloodtable-macos-arm64.zip > Casks/bloodtable.rb
# Not a formula: without a package made by Homebrew, those need the newest developer tools of Apple on each Mac.
set -eu
[ $# = 1 ] || { echo "usage: $0 ZIP" >&2; exit 2; }
version=$(sed -n 's/^pub const VERSION: str = "\(.*\)"$/\1/p' "$(dirname "$0")/../app/shell/update.blood")
sum=$(shasum -a 256 "$1" | cut -d' ' -f1)
cat <<RUBY
cask "bloodtable" do
  version "$version"
  sha256 "$sum"

  url "https://github.com/k11q/bloodtable/releases/download/v#{version}/bloodtable-macos-arm64.zip"
  name "bloodtable"
  desc "Native database client"
  homepage "https://github.com/k11q/bloodtable"

  depends_on arch: :arm64
  depends_on macos: :sequoia

  app "bloodtable.app"
  binary "#{appdir}/bloodtable.app/Contents/MacOS/bloodtable"

  # The app has no certificate from Apple, so macOS would block it. Homebrew has checked its checksum.
  postflight_steps do
    run "/usr/bin/xattr", args: ["-dr", "com.apple.quarantine", "{{appdir}}/bloodtable.app"]
  end

  zap launchctl: "io.github.k11q.bloodtable.clock",
      trash:     ["~/Library/Application Support/bloodtable", "~/Library/LaunchAgents/io.github.k11q.bloodtable.clock.plist"]

  caveats "After an upgrade, macOS asks once for each saved password. Choose Always Allow."
end
RUBY
