#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
case "${1:-release}" in
  release|qa) ;;
  *) echo "Usage: $0 [release|qa]" >&2; exit 2 ;;
esac
export COPYFILE_DISABLE=1
mkdir -p Build/Release
bash Tools/fetch-ruffle.sh
stage=$(mktemp -d Build/stage.XXXXXX)
trap 'rm -rf "$stage"' EXIT
tar -xzf Vendor/ruffle-rs-ruffle-0.8.0.tgz -C "$stage"
python3 -E Tools/preflight.py "$stage/package"
app='Build/Release/拾光游戏窗.app'
name='拾光游戏窗'
id='io.github.Kshorvvv.ShiguangArcade'
flags=(-O)
if [[ "${1:-}" == qa ]]; then app="Build/ArcadeQA.app"; name="ArcadeQA"; id="$id.qa"; flags=(-D QA); fi
bundle="$stage/$name.app"
c="$bundle/Contents"
r="$c/Resources"
mkdir -p "$c/MacOS" "$r/engine" "$r/home"
cp "$stage/package"/{*.wasm,ruffle.js,LICENSE_*} "$r/engine/"
python3 -E Tools/journey-engine.py "$r/engine"
cp Sources/{channel,engine}.js "$r/"
cp Home/{index.html,keys.html,local.html,home.css,home.js,local.js,scene.svg} "$r/home/"
swift Tools/icon.swift
iconutil -c icns Build/Icon.iconset -o "$r/Icon.icns"
cp LICENSE THIRD_PARTY.md "$r/"
if [[ "${1:-}" == qa ]]; then cp Tools/report.js "$r/"; fi
cat > "$c/Info.plist" <<END
<?xml version="1.0" encoding="UTF-8"?>
<plist version="1.0"><dict>
<key>CFBundleIdentifier</key><string>$id</string>
<key>CFBundleExecutable</key><string>Shiguang</string>
<key>CFBundleName</key><string>$name</string>
<key>CFBundleIconFile</key><string>Icon</string>
<key>CFBundleVersion</key><string>4</string>
<key>CFBundleShortVersionString</key><string>1.3</string>
<key>CFBundleDevelopmentRegion</key><string>zh_CN</string>
<key>LSMinimumSystemVersion</key><string>14.0</string>
<key>CFBundlePackageType</key><string>APPL</string>
<key>NSHighResolutionCapable</key><true/>
</dict></plist>
END
cp Sources/Browser.swift "$stage/main.swift"
swiftc -target arm64-apple-macos14.0 -swift-version 5 "${flags[@]}" "$stage/main.swift" Sources/Controls.swift Sources/Journey.swift Sources/GameChannel.swift -o "$c/MacOS/Shiguang"
codesign --force --sign - --options runtime --timestamp=none "$bundle"
codesign --verify --strict "$bundle"
if [[ -e "$app" ]]; then mv "$app" "$stage/previous.app"; fi
if ! mv "$bundle" "$app"; then
    if [[ -d "$stage/previous.app" ]]; then mv "$stage/previous.app" "$app"; fi
    exit 1
fi
echo "Built $app"
