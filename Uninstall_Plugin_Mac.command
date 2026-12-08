#!/usr/bin/env bash
set -euo pipefail

echo "=================================================================="
echo "   CropMarksAI Native Plugin Uninstaller for macOS"
echo "=================================================================="
echo ""

REMOVED=0
while IFS= read -r -d '' app_dir; do
    for sub in "Plug-ins.localized" "Plug-ins"; do
        for name in "CropMarksAI.aip" "MakeCropMarksAI.aip"; do
            target="$app_dir/$sub/$name"
            if [[ -e "$target" ]]; then
                echo "[*] Removing: $target"
                sudo rm -rf "$target"
                REMOVED=$((REMOVED + 1))
            fi
        done
    done
done < <(find /Applications -maxdepth 1 -type d -name "Adobe Illustrator*" -print0 2>/dev/null)

echo ""
if [[ $REMOVED -gt 0 ]]; then
    echo "[SUCCESS] Removed CropMarksAI from $REMOVED location(s)."
else
    echo "[INFO] CropMarksAI was not found in /Applications/Adobe Illustrator*."
fi
echo ""
read -n 1 -s -r -p "Press any key to close..."
echo ""
