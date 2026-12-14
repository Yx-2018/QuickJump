#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")"

name=QuickJump
version=$(plutil -extract CFBundleShortVersionString raw Info.plist)
minimum=$(plutil -extract LSMinimumSystemVersion raw Info.plist)
if [[ ! $version =~ ^(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)$ ]]; then
    echo "Expected a release version in MAJOR.MINOR.PATCH format." >&2
    exit 1
fi
base="$name-$version-universal"
mkdir -p .build dist
stage=$(mktemp -d "$PWD/.build/package.XXXXXXXX")
trap 'rm -rf "$stage"' EXIT
app="$stage/installer/$name.app"
bin="$app/Contents/MacOS/$name"
resources="$app/Contents/Resources"
mkdir -p "$app/Contents/MacOS" "$resources"

for arch in arm64 x86_64; do
    xcrun --sdk macosx swiftc -parse-as-library -O -whole-module-optimization -swift-version 5 \
        -file-prefix-map "$PWD=." -module-cache-path "${SWIFT_MODULE_CACHE_PATH:-$PWD/.build/module-cache}" \
        -target "$arch-apple-macosx$minimum" -module-name "$name" Sources/*.swift -o "$stage/$arch"
done
xcrun lipo -create "$stage/arm64" "$stage/x86_64" -output "$bin"
xcrun lipo "$bin" -verify_arch arm64 x86_64
cp -X Info.plist "$app/Contents/"
cp -X QuickJump.icns "$resources/"
for strings in Sources/Resources/*.lproj/Localizable.strings; do
    lang=$(basename "$(dirname "$strings")")
    mkdir -p "$resources/$lang"
    cp -X "$strings" "$resources/$lang/"
done
plutil -lint "$app/Contents/Info.plist" "$resources"/*.lproj/*.strings
codesign --force --sign - --timestamp=none "$app"
codesign --verify --strict --all-architectures "$app"

ditto -c -k --norsrc --keepParent "$app" "$stage/$base.zip"
ln -s /Applications "$stage/installer/Applications"
hdiutil create -quiet -volname "$name" -fs HFS+ -format UDZO -srcfolder "$stage/installer" "$stage/$base.dmg"
hdiutil verify -quiet "$stage/$base.dmg"
(
    cd "$stage"
    shasum -a 256 "$base.dmg" "$base.zip" > SHA256SUMS
)
# Publish only a complete, verified build. Keep packages of previous versions intact.
if [[ -e dist/$name.app ]]; then mv "dist/$name.app" "$stage/previous.app"; fi
mv "$app" "$stage/$base.dmg" "$stage/$base.zip" "$stage/SHA256SUMS" dist/
echo "Built $name $version in dist/"
