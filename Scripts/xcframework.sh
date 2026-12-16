#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p .build
work=$(mktemp -d "$PWD/.build/xcframework.XXXXXXXX")
trap 'rm -rf "$work"' EXIT

slice() {
    local sdk=$1 os=$2 version=$3 suffix=$4
    shift 4
    local dir="$work/$sdk" arch
    local framework="$dir/BuddiesAnimations.framework"
    local modules="$framework/Modules/BuddiesAnimations.swiftmodule"
    mkdir -p "$modules"
    for arch in "$@"; do
        xcrun --sdk "$sdk" swiftc -swift-version 6 -module-name BuddiesAnimations \
            -target "$arch-apple-$os$version$suffix" -sdk "$(xcrun --sdk "$sdk" --show-sdk-path)" \
            -parse-as-library -Osize -whole-module-optimization -enable-library-evolution \
            -emit-module-interface-path "$dir/$arch.swiftinterface" \
            -emit-library -static Sources/BuddiesAnimations/*.swift -o "$dir/$arch.a"
        cp "$dir/$arch.swiftinterface" "$modules/$arch-apple-$os$suffix.swiftinterface"
    done
    xcrun lipo -create "$dir"/*.a -output "$framework/BuddiesAnimations"
    xcrun strip -S -x "$framework/BuddiesAnimations"
    cat > "$framework/Info.plist" <<'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<plist version="1.0"><dict>
    <key>CFBundleExecutable</key><string>BuddiesAnimations</string>
    <key>CFBundleIdentifier</key><string>com.github.KlementXV.BuddiesAnimations</string>
    <key>CFBundleName</key><string>BuddiesAnimations</string>
    <key>CFBundlePackageType</key><string>FMWK</string>
</dict></plist>
PLIST
}

slice iphoneos ios 17.0 "" arm64
slice iphonesimulator ios 17.0 -simulator arm64 x86_64
slice macosx macos 14.0 "" arm64 x86_64
xcodebuild -create-xcframework \
    -framework "$work/iphoneos/BuddiesAnimations.framework" \
    -framework "$work/iphonesimulator/BuddiesAnimations.framework" \
    -framework "$work/macosx/BuddiesAnimations.framework" \
    -output "$work/BuddiesAnimations.xcframework"

cp LICENSE "$work/"
(cd "$work" && zip -q -9 -r -X BuddiesAnimations.xcframework.zip BuddiesAnimations.xcframework LICENSE)
mv "$work/BuddiesAnimations.xcframework.zip" .build/
echo "Created .build/BuddiesAnimations.xcframework.zip"
