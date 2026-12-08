#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "$SCRIPT_DIR"

echo "================================================================================"
echo "     CROPMARKS AI - NATIVE macOS UNIVERSAL PLUGIN (.aip) BUILD SCRIPT"
echo "================================================================================"

if [[ -z "${SDK_ROOT:-}" ]]; then
    if [[ -d "$SCRIPT_DIR/sdk/illustratorapi" ]]; then
        SDK_ROOT="$SCRIPT_DIR/sdk"
    elif [[ -d "$SCRIPT_DIR/../SDK/Adobe Illustrator 2026 SDK/illustratorapi" ]]; then
        SDK_ROOT="$SCRIPT_DIR/../SDK/Adobe Illustrator 2026 SDK"
    else
        echo "[ERROR] SDK_ROOT not set and ./sdk/illustratorapi not found!"
        exit 1
    fi
fi

echo "[*] Using Adobe Illustrator SDK at: $SDK_ROOT"

OUT_DIR="$SCRIPT_DIR/build/macOS"
BUNDLE_DIR="$OUT_DIR/CropMarksAI.aip"
CONTENTS_DIR="$BUNDLE_DIR/Contents"
MACOS_DIR="$CONTENTS_DIR/MacOS"
RES_DIR="$CONTENTS_DIR/Resources"

rm -rf "$BUNDLE_DIR"
mkdir -p "$MACOS_DIR" "$RES_DIR/pipl" "$RES_DIR/svg" "$RES_DIR/txt"

SDK_INCLUDES=(
    -I"$SCRIPT_DIR/src"
    -I"$SDK_ROOT/illustratorapi/illustrator"
    -I"$SDK_ROOT/illustratorapi/illustrator/actions"
    -I"$SDK_ROOT/illustratorapi/pica_sp"
    -I"$SDK_ROOT/illustratorapi/ate"
    -I"$SDK_ROOT/samplecode/common/includes"
)

COMMON_DEFS=(
    -DMAC_ENV=1
    -Dmacintosh=1
    -DPlatform_Carbon=1
    -DOLDP2C=1
)

OBJ_DIR="$OUT_DIR/obj"
rm -rf "$OBJ_DIR"
mkdir -p "$OBJ_DIR/x86_64" "$OBJ_DIR/arm64"

CPP_FILES=(
    "src/PluginMain.cpp"
    "src/Suites.cpp"
    "src/CropMarkEngine.cpp"
    "src/ConfigManager.cpp"
    "$SDK_ROOT/illustratorapi/illustrator/IAIUnicodeString.cpp"
    "$SDK_ROOT/illustratorapi/illustrator/IAIArtboards.cpp"
)

MM_FILES=(
    "src/MakeCropMarksAIPlugin_Mac.mm"
    "src/SettingsDialog_Mac.mm"
)

build_slice() {
    local arch="$1"
    local minver="$2"
    local slice_out="$3"
    local slice_objs=()

    echo "[*] Compiling slice $arch (min macOS $minver)..."
    for src in "${CPP_FILES[@]}"; do
        local base="$(basename "$src" .cpp)"
        local obj="$OBJ_DIR/$arch/${base}.o"
        clang++ -arch "$arch" -mmacosx-version-min="$minver" -std=c++17 -O2 -fPIC -fvisibility=hidden \
            -Wno-unknown-pragmas -Wno-deprecated-declarations \
            "${COMMON_DEFS[@]}" "${SDK_INCLUDES[@]}" \
            -c "$src" -o "$obj"
        slice_objs+=("$obj")
    done

    for src in "${MM_FILES[@]}"; do
        local base="$(basename "$src" .mm)"
        local obj="$OBJ_DIR/$arch/${base}.o"
        clang++ -arch "$arch" -mmacosx-version-min="$minver" -x objective-c++ -std=c++17 -O2 -fPIC -fvisibility=hidden \
            -fno-objc-arc -Wno-unknown-pragmas -Wno-deprecated-declarations \
            "${COMMON_DEFS[@]}" "${SDK_INCLUDES[@]}" \
            -c "$src" -o "$obj"
        slice_objs+=("$obj")
    done

    clang++ -arch "$arch" -mmacosx-version-min="$minver" -bundle \
        "${slice_objs[@]}" \
        -framework Cocoa \
        -framework CoreFoundation \
        -o "$slice_out"
}

build_slice "x86_64" "10.15" "$OBJ_DIR/CropMarksAI_x86_64"
build_slice "arm64"  "11.0"  "$OBJ_DIR/CropMarksAI_arm64"

echo "[*] Creating Universal Mach-O Bundle (x86_64 10.15+ & arm64 11.0+) -> $MACOS_DIR/CropMarksAI..."
lipo -create "$OBJ_DIR/CropMarksAI_x86_64" "$OBJ_DIR/CropMarksAI_arm64" -output "$MACOS_DIR/CropMarksAI"

echo "[*] Assembling bundle metadata & resources..."
cp -f "resources/mac/Info.plist" "$CONTENTS_DIR/Info.plist"
printf "ARPIART5" > "$CONTENTS_DIR/PkgInfo"
cp -f "resources/mac/CropMarksAI.rsrc" "$RES_DIR/CropMarksAI.rsrc"
cp -f "resources/mac/plugin.pipl" "$RES_DIR/pipl/plugin.pipl"
cp -f "resources/IDToFile.txt" "$RES_DIR/txt/IDToFile.txt"
cp -f "resources/MakeCropMarksAI_Light@2x.svg" "$RES_DIR/svg/MakeCropMarksAI_Light@2x.svg"
cp -f "resources/MakeCropMarksAI_Dark@2x.svg" "$RES_DIR/svg/MakeCropMarksAI_Dark@2x.svg"

echo "[*] Applying ad-hoc code signature..."
codesign --force --deep --sign - "$BUNDLE_DIR"

echo "[*] Verifying Universal Binary & exported _PluginMain symbol..."
file "$MACOS_DIR/CropMarksAI"
lipo -info "$MACOS_DIR/CropMarksAI"
nm -gU "$MACOS_DIR/CropMarksAI" | grep -E "PluginMain"

rm -rf "$OBJ_DIR"

echo ""
echo "================================================================================"
echo " [SUCCESS] macOS Universal Plugin Bundle Created:"
echo " $BUNDLE_DIR"
echo "================================================================================"
