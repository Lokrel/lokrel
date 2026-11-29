#!/bin/zsh
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
APP="$ROOT/lokrel.app"

cd "$ROOT"
"$ROOT/Scripts/build-icon.sh"
ARM_SCRATCH="$ROOT/.build/arm64"
INTEL_SCRATCH="$ROOT/.build/x86_64"
INTEL_TRIPLE="x86_64-apple-macosx14.0"
RELEASE_BUILD_ARGS=(-c release)
# The macOS 27.2 Command Line Tools SDK cannot load the SwiftUI State macro.
if [[ "$(xcode-select -p)" == "/Library/Developer/CommandLineTools" &&
      "$(xcrun --sdk macosx --show-sdk-version)" == "27.2" ]] &&
   COMPAT_SDK="$(xcrun --sdk macosx26.5 --show-sdk-path 2>/dev/null)"; then
    RELEASE_BUILD_ARGS+=(--build-system native --sdk "$COMPAT_SDK")
fi
# SwiftPM uses each dependency's deployment target unless it is overridden.
# Build the Intel dependencies for lokrel's macOS 14 floor so they do not autolink older runtime shims.
INTEL_TARGET_ARGS=(--triple "$INTEL_TRIPLE" -Xswiftc -target -Xswiftc "$INTEL_TRIPLE")
swift build "${RELEASE_BUILD_ARGS[@]}" --triple arm64-apple-macosx14.0 --scratch-path "$ARM_SCRATCH"
swift build "${RELEASE_BUILD_ARGS[@]}" "${INTEL_TARGET_ARGS[@]}" --scratch-path "$INTEL_SCRATCH"
ARM_BIN_DIR="$(swift build "${RELEASE_BUILD_ARGS[@]}" --triple arm64-apple-macosx14.0 --scratch-path "$ARM_SCRATCH" --show-bin-path)"
INTEL_BIN_DIR="$(swift build "${RELEASE_BUILD_ARGS[@]}" "${INTEL_TARGET_ARGS[@]}" --scratch-path "$INTEL_SCRATCH" --show-bin-path)"
ARM_BIN="$ARM_BIN_DIR/lokrel"
INTEL_BIN="$INTEL_BIN_DIR/lokrel"
SPARKLE_FRAMEWORK="$ARM_BIN_DIR/Sparkle.framework"
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources" "$APP/Contents/Frameworks"
lipo -create "$ARM_BIN" "$INTEL_BIN" -output "$APP/Contents/MacOS/lokrel"
ditto "$SPARKLE_FRAMEWORK" "$APP/Contents/Frameworks/Sparkle.framework"
cp "$ROOT/Scripts/Info.plist" "$APP/Contents/Info.plist"
cp "$ROOT/Resources/AppIcon.icns" "$APP/Contents/Resources/AppIcon.icns"
ditto "$ARM_BIN_DIR/lokrel_lokrel.bundle" "$APP/Contents/Resources/lokrel_lokrel.bundle"

SIGN_IDENTITY="${LOKREL_CODE_SIGN_IDENTITY:-${LOKREL_DEVELOPER_ID_APPLICATION:-}}"
if [[ -z "$SIGN_IDENTITY" ]]; then
    SIGN_IDENTITY="$(security find-identity -v -p codesigning \
        | awk -F'"' '/Developer ID Application/ { print $2; exit }')"
fi
if [[ -z "$SIGN_IDENTITY" ]]; then
    SIGN_IDENTITY="-"
fi
codesign --force --deep --options runtime --sign "$SIGN_IDENTITY" \
    "$APP/Contents/Frameworks/Sparkle.framework"
codesign --force --options runtime --entitlements "$ROOT/Scripts/lokrel.entitlements" \
    --sign "$SIGN_IDENTITY" "$APP"
codesign --verify --deep --strict --verbose=2 "$APP"

ARCHS="$(lipo -archs "$APP/Contents/MacOS/lokrel")"
if [[ "$ARCHS" != *"arm64"* || "$ARCHS" != *"x86_64"* ]]; then
    echo "Expected a Universal 2 binary, got: $ARCHS" >&2
    exit 1
fi
SPARKLE_ARCHS="$(lipo -archs "$APP/Contents/Frameworks/Sparkle.framework/Versions/B/Sparkle")"
if [[ "$SPARKLE_ARCHS" != *"arm64"* || "$SPARKLE_ARCHS" != *"x86_64"* ]]; then
    echo "Expected a Universal 2 Sparkle framework, got: $SPARKLE_ARCHS" >&2
    exit 1
fi

echo "Built $APP ($ARCHS, signed by $SIGN_IDENTITY)"
