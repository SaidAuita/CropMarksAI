#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PLUGIN_SRC="$SCRIPT_DIR/CropMarksAI.aip"

if [[ ! -d "$PLUGIN_SRC" && -d "$SCRIPT_DIR/build/macOS/CropMarksAI.aip" ]]; then
    PLUGIN_SRC="$SCRIPT_DIR/build/macOS/CropMarksAI.aip"
fi

echo "=================================================================="
echo "   CropMarksAI Native Plugin Installer for macOS (CC 2020-2027+)"
echo "=================================================================="
echo ""

if [[ ! -d "$PLUGIN_SRC" ]]; then
    echo "[ERROR] CropMarksAI.aip bundle not found next to this installer!"
    read -n 1 -s -r -p "Press any key to exit..."
    echo ""
    exit 1
fi

FOUND_DIRS=()
while IFS= read -r -d '' app_dir; do
    if [[ -d "$app_dir/Plug-ins.localized" ]]; then
        FOUND_DIRS+=("$app_dir/Plug-ins.localized")
    elif [[ -d "$app_dir/Plug-ins" ]]; then
        FOUND_DIRS+=("$app_dir/Plug-ins")
    fi
done < <(find /Applications -maxdepth 1 -type d -name "Adobe Illustrator*" -print0 2>/dev/null)

if [[ ${#FOUND_DIRS[@]} -eq 0 ]]; then
    echo "[ERROR] No Adobe Illustrator installations found in /Applications."
    echo "You can manually copy CropMarksAI.aip into your Illustrator Plug-ins folder"
    echo "and run: sudo xattr -dr com.apple.quarantine \"/path/to/CropMarksAI.aip\""
    read -n 1 -s -r -p "Press any key to exit..."
    echo ""
    exit 1
fi

echo "Detected Adobe Illustrator Plug-ins folders:"
for d in "${FOUND_DIRS[@]}"; do
    echo "  - $d"
done
echo ""
echo "Administrator password is required to copy the plugin into /Applications"
echo "and clear macOS Gatekeeper quarantine attributes."
echo ""

for target_dir in "${FOUND_DIRS[@]}"; do
    dest="$target_dir/CropMarksAI.aip"
    legacy_dest="$target_dir/MakeCropMarksAI.aip"

    echo "[*] Installing into: $target_dir"
    sudo rm -rf "$dest" "$legacy_dest"
    sudo cp -R "$PLUGIN_SRC" "$dest"
    sudo chown -R root:wheel "$dest"
    sudo chmod -R 755 "$dest"
    sudo xattr -cr "$dest" 2>/dev/null || true
    sudo codesign --force --deep --sign - "$dest" >/dev/null 2>&1 || true
    echo "    [OK] Installed & signed: $dest"
done

echo ""
echo "=================================================================="
echo " [SUCCESS] CropMarksAI has been installed!"
echo " 1. Restart Adobe Illustrator."
echo " 2. Open Window -> CropMarksAI (or Object -> Utilities -> CropMarksAI)."
echo " 3. Default hotkeys: Ctrl+F4 (Panel), Opt+F5 (Auto Impose), Opt+F6 (Full Fill)."
echo "=================================================================="
echo ""
read -n 1 -s -r -p "Press any key to close..."
echo ""
