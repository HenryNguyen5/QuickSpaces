#!/bin/bash
set -euo pipefail
version=$(plutil -extract CFBundleShortVersionString raw Info.plist)
zip="QuickSpaces-$version.zip"
sha=$(shasum -a 256 "build/$zip" | cut -d' ' -f1)
hash=$(openssl dgst -sha256 -binary "build/$zip" | openssl base64 -A)
base=https://github.com/HenryNguyen5/QuickSpaces
cat > release.json <<JSON
{
  "version": "$version",
  "url": "$base/releases/download/v$version/$zip",
  "hash": "sha256-$hash"
}
JSON
mkdir -p "$1/Casks"
cat > "$1/Casks/quickspaces.rb" <<RUBY
cask "quickspaces" do
  version "$version"
  sha256 "$sha"

  url "$base/releases/download/v#{version}/QuickSpaces-#{version}.zip"
  name "QuickSpaces"
  desc "Switch macOS Spaces with Control and the arrow keys"
  homepage "$base"

  depends_on macos: :sonoma

  app "QuickSpaces.app"
end
RUBY
