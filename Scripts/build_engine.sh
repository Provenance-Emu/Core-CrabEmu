#!/bin/bash
# Build the static CrabEmu engine XCFramework for the supported arm64 Apple
# destinations, from the same target the app compiles in source mode.
set -euo pipefail
root=$(cd "$(dirname "$0")/.." && pwd)
name=CrabEmuEngine
out=${1:-"$root/build/engine"}
mkdir -p "$out"
out=$(cd "$out" && pwd)
stage=$(mktemp -d "$out/stage.XXXXXX")
trap 'rm -rf "$stage"' EXIT
export PV_CRABEMU_BUILD_ENGINE=1
args=()
for platform in iphoneos iphonesimulator appletvos appletvsimulator macosx maccatalyst xros xrsimulator; do
    sdk_name=$platform
    case "$platform" in
        iphoneos) triple=arm64-apple-ios17.0 ;;
        iphonesimulator) triple=arm64-apple-ios17.0-simulator ;;
        appletvos) triple=arm64-apple-tvos17.0 ;;
        appletvsimulator) triple=arm64-apple-tvos17.0-simulator ;;
        macosx) triple=arm64-apple-macosx14.0 ;;
        maccatalyst) triple=arm64-apple-ios17.0-macabi; sdk_name=macosx ;;
        xros) triple=arm64-apple-xros1.0 ;;
        xrsimulator) triple=arm64-apple-xros1.0-simulator ;;
    esac
    opts=(--build-system native --package-path "$root" --product "$name" --configuration release
          --scratch-path "$out/$platform" --triple "$triple" --sdk "$(xcrun --sdk "$sdk_name" --show-sdk-path)")
    xcrun swift build "${opts[@]}" -j "${JOBS:-4}"
    bin=$(xcrun swift build "${opts[@]}" --show-bin-path)
    mkdir "$stage/$platform"
    xcrun strip -S -o "$stage/$platform/lib$name.a" "$bin/lib$name.a"
    args+=(-library "$stage/$platform/lib$name.a")
done
xcodebuild -create-xcframework "${args[@]}" -output "$stage/$name.xcframework"
python3 - "$stage/$name.xcframework/Info.plist" <<'PYTHON'
import plistlib, sys
with open(sys.argv[1], "rb") as info:
    libraries = plistlib.load(info)["AvailableLibraries"]
expected = {(os, variant) for os in ("ios", "tvos", "xros") for variant in ("", "simulator")}
expected.update({("macos", ""), ("ios", "maccatalyst")})
actual = {(lib["SupportedPlatform"], lib.get("SupportedPlatformVariant", ""))
          for lib in libraries if "arm64" in lib["SupportedArchitectures"]}
if actual != expected:
    sys.exit(f"Unexpected arm64 platform matrix: {actual ^ expected}")
PYTHON
rm -rf "$out/$name.xcframework" "$out/$name.xcframework.zip"
cp -R "$stage/$name.xcframework" "$out/"
ditto -c -k --keepParent "$stage/$name.xcframework" "$out/$name.xcframework.zip"
swift package compute-checksum "$out/$name.xcframework.zip"
