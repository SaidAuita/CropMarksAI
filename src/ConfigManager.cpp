#include "ConfigManager.h"
#include "Suites.h"
#ifdef _WIN32
#include <shlobj.h>
#pragma comment(lib, "shell32.lib")
#else
#include <sys/stat.h>
#include <cstdlib>
#include <cstring>
#endif
#include <vector>
#include <sstream>
#include <fstream>
#include <algorithm>

#ifndef _WIN32
namespace {
    std::string TrimIniStr(const std::string& s) {
        size_t start = s.find_first_not_of(" \t\r\n");
        if (start == std::string::npos) return "";
        size_t end = s.find_last_not_of(" \t\r\n");
        return s.substr(start, end - start + 1);
    }

    uint32_t GetPrivateProfileStringA(const char* section, const char* key, const char* defVal,
                                      char* outBuf, uint32_t outSize, const char* filePath) {
        if (!outBuf || outSize == 0) return 0;
        const char* safeDef = defVal ? defVal : "";
        std::strncpy(outBuf, safeDef, outSize - 1);
        outBuf[outSize - 1] = '\0';

        if (!section || !key || !filePath) return (uint32_t)std::strlen(outBuf);
        std::ifstream f(filePath);
        if (!f.is_open()) return (uint32_t)std::strlen(outBuf);

        std::string curSec;
        std::string line;
        std::string targetSec = section;
        std::string targetKey = key;

        while (std::getline(f, line)) {
            std::string t = TrimIniStr(line);
            if (t.empty() || t[0] == ';' || t[0] == '#') continue;
            if (t.front() == '[' && t.back() == ']') {
                curSec = TrimIniStr(t.substr(1, t.size() - 2));
                continue;
            }
            if (curSec == targetSec) {
                size_t eq = t.find('=');
                if (eq != std::string::npos) {
                    std::string k = TrimIniStr(t.substr(0, eq));
                    if (k == targetKey) {
                        std::string v = TrimIniStr(t.substr(eq + 1));
                        std::strncpy(outBuf, v.c_str(), outSize - 1);
                        outBuf[outSize - 1] = '\0';
                        return (uint32_t)std::strlen(outBuf);
                    }
                }
            }
        }
        return (uint32_t)std::strlen(outBuf);
    }

    int GetPrivateProfileIntA(const char* section, const char* key, int defVal, const char* filePath) {
        char buf[64] = { 0 };
        char defBuf[32] = { 0 };
        std::snprintf(defBuf, sizeof(defBuf), "%d", defVal);
        GetPrivateProfileStringA(section, key, defBuf, buf, sizeof(buf), filePath);
        try {
            return std::stoi(buf);
        } catch (...) {
            return defVal;
        }
    }

    bool WritePrivateProfileStringA(const char* section, const char* key, const char* val, const char* filePath) {
        if (!section || !key || !filePath) return false;
        std::vector<std::string> lines;
        {
            std::ifstream f(filePath);
            if (f.is_open()) {
                std::string line;
                while (std::getline(f, line)) {
                    if (!line.empty() && line.back() == '\r') line.pop_back();
                    lines.push_back(line);
                }
            }
        }

        std::string targetSec = section;
        std::string targetKey = key;
        std::string newLine = targetKey + "=" + (val ? val : "");

        int secLineIdx = -1;
        int nextSecLineIdx = (int)lines.size();
        int keyLineIdx = -1;
        std::string curSec;

        for (int i = 0; i < (int)lines.size(); ++i) {
            std::string t = TrimIniStr(lines[i]);
            if (t.size() >= 2 && t.front() == '[' && t.back() == ']') {
                curSec = TrimIniStr(t.substr(1, t.size() - 2));
                if (curSec == targetSec) {
                    secLineIdx = i;
                } else if (secLineIdx >= 0 && nextSecLineIdx == (int)lines.size()) {
                    nextSecLineIdx = i;
                }
                continue;
            }
            if (curSec == targetSec && !t.empty() && t[0] != ';' && t[0] != '#') {
                size_t eq = t.find('=');
                if (eq != std::string::npos && TrimIniStr(t.substr(0, eq)) == targetKey) {
                    keyLineIdx = i;
                    break;
                }
            }
        }

        if (keyLineIdx >= 0) {
            lines[keyLineIdx] = newLine;
        } else if (secLineIdx >= 0) {
            int insertPos = nextSecLineIdx;
            while (insertPos > secLineIdx + 1 && TrimIniStr(lines[insertPos - 1]).empty()) {
                --insertPos;
            }
            lines.insert(lines.begin() + insertPos, newLine);
        } else {
            if (!lines.empty() && !TrimIniStr(lines.back()).empty()) {
                lines.push_back("");
            }
            lines.push_back("[" + targetSec + "]");
            lines.push_back(newLine);
        }

        std::ofstream out(filePath, std::ios::trunc);
        if (!out.is_open()) return false;
        for (const auto& l : lines) {
            out << l << "\n";
        }
        return true;
    }
}
#endif

struct KeyEntry {
    UINT vk;
    const char* name;
};

static const KeyEntry g_supportedKeys[] = {
    { VK_F1,  "F1" },  { VK_F2,  "F2" },  { VK_F3,  "F3" },  { VK_F4,  "F4" },
    { VK_F5,  "F5" },  { VK_F6,  "F6" },  { VK_F7,  "F7" },  { VK_F8,  "F8" },
    { VK_F9,  "F9" },  { VK_F10, "F10" }, { VK_F11, "F11" }, { VK_F12, "F12" },
    { 'A', "A" }, { 'B', "B" }, { 'C', "C" }, { 'D', "D" }, { 'E', "E" },
    { 'F', "F" }, { 'G', "G" }, { 'H', "H" }, { 'I', "I" }, { 'J', "J" },
    { 'K', "K" }, { 'L', "L" }, { 'M', "M" }, { 'N', "N" }, { 'O', "O" },
    { 'P', "P" }, { 'Q', "Q" }, { 'R', "R" }, { 'S', "S" }, { 'T', "T" },
    { 'U', "U" }, { 'V', "V" }, { 'W', "W" }, { 'X', "X" }, { 'Y', "Y" }, { 'Z', "Z" },
    { '0', "0" }, { '1', "1" }, { '2', "2" }, { '3', "3" }, { '4', "4" },
    { '5', "5" }, { '6', "6" }, { '7', "7" }, { '8', "8" }, { '9', "9" },
    { VK_INSERT, "Insert" }, { VK_DELETE, "Delete" },
    { VK_HOME, "Home" },     { VK_END, "End" },
    { VK_PRIOR, "Page Up" }, { VK_NEXT, "Page Down" }
};

struct ModEntry {
    UINT mod;
    const char* name;
};

static const ModEntry g_supportedMods[] = {
    { 0, "None" },
    { MOD_CONTROL, "Ctrl" },
    { MOD_ALT, "Alt" },
    { MOD_SHIFT, "Shift" },
    { MOD_CONTROL | MOD_SHIFT, "Ctrl + Shift" },
    { MOD_CONTROL | MOD_ALT, "Ctrl + Alt" },
    { MOD_ALT | MOD_SHIFT, "Alt + Shift" },
    { MOD_CONTROL | MOD_ALT | MOD_SHIFT, "Ctrl + Alt + Shift" }
};

ConfigManager& ConfigManager::GetInstance() {
    static ConfigManager instance;
    return instance;
}

ConfigManager::ConfigManager() {
    m_openUiHotkey = { VK_F4, MOD_CONTROL };                 // Ctrl + F4
    m_quickApplyHotkey = { VK_F4, MOD_CONTROL | MOD_SHIFT }; // Ctrl + Shift + F4
    m_autoImposeHotkey = { VK_F5, MOD_ALT };                 // Alt + F5
    m_fullFillHotkey = { VK_F6, MOD_ALT };                   // Alt + F6
    m_autoImposeNoRotHotkey = { VK_F7, MOD_ALT };            // Alt + F7 (NoRotate)
    m_gridCloneModifiers = MOD_CONTROL | MOD_ALT;            // Ctrl + Alt (+ 2 digits)
    m_autoImposeMarginMm = 20.0;                             // 20 mm total safe margin (W & H)
    m_autoImposeGroupCenter = true;                          // Group all & center on artboard
    m_autoImposeAutoRotate = true;                           // Auto-rotate 90 deg for max fit
    m_disabled = false;
    m_activePresetIndex = 0;

    InitDefaultPresets();
    Load();
}

std::string ConfigManager::GetAppDataFolder() const {
#ifdef _WIN32
    char appData[MAX_PATH] = { 0 };
    if (SUCCEEDED(SHGetFolderPathA(NULL, CSIDL_APPDATA, NULL, 0, appData))) {
        std::string folder = std::string(appData) + "\\MakeCropMarksAI";
        CreateDirectoryA(folder.c_str(), NULL);
        return folder;
    }
    return ".";
#else
    const char* home = std::getenv("HOME");
    if (home && *home) {
        std::string libDir = std::string(home) + "/Library";
        std::string appSup = libDir + "/Application Support";
        std::string folder = appSup + "/MakeCropMarksAI";
        mkdir(libDir.c_str(), 0755);
        mkdir(appSup.c_str(), 0755);
        mkdir(folder.c_str(), 0755);
        return folder;
    }
    return "/tmp";
#endif
}

std::string ConfigManager::GetIniPath() const {
#ifdef _WIN32
    return GetAppDataFolder() + "\\settings.ini";
#else
    return GetAppDataFolder() + "/settings.ini";
#endif
}

std::string ConfigManager::GetPresetsJsonPath() const {
#ifdef _WIN32
    return GetAppDataFolder() + "\\presets.json";
#else
    return GetAppDataFolder() + "/presets.json";
#endif
}

void ConfigManager::InitDefaultPresets() {
    m_presets.clear();
    m_presets.resize(8);

    // Preset 1: Default 5/2
    m_presets[0].id = 1;
    m_presets[0].name = "Default 5/2";
    m_presets[0].params.lengthVer = 5.0;
    m_presets[0].params.lengthHor = 5.0;
    m_presets[0].params.offsetVer = 2.0;
    m_presets[0].params.offsetHor = 2.0;
    m_presets[0].params.bleedVer = 0.0;
    m_presets[0].params.bleedHor = 0.0;
    m_presets[0].params.strokeWidth = 0.25;
    m_presets[0].params.units = kUnitsMM;
    m_presets[0].params.strokeUnits = kUnitsPT;
    m_presets[0].params.regMarks = true;
    m_presets[0].params.colorBarsLong = true;

    // Preset 2: Standard 5/3/2
    m_presets[1].id = 2;
    m_presets[1].name = "Standard 5/3/2";
    m_presets[1].params.lengthVer = 5.0;
    m_presets[1].params.lengthHor = 5.0;
    m_presets[1].params.offsetVer = 3.0;
    m_presets[1].params.offsetHor = 3.0;
    m_presets[1].params.bleedVer = 2.0;
    m_presets[1].params.bleedHor = 2.0;
    m_presets[1].params.strokeWidth = 0.25;
    m_presets[1].params.regMarks = true;
    m_presets[1].params.colorBarsLong = true;

    // Preset 3: Card 90x50
    m_presets[2].id = 3;
    m_presets[2].name = "Card 90x50";
    m_presets[2].params.lengthVer = 4.0;
    m_presets[2].params.lengthHor = 4.0;
    m_presets[2].params.offsetVer = 2.0;
    m_presets[2].params.offsetHor = 2.0;
    m_presets[2].params.bleedVer = 2.0;
    m_presets[2].params.bleedHor = 2.0;
    m_presets[2].params.strokeWidth = 0.25;

    // Preset 4: Flyer A4
    m_presets[3].id = 4;
    m_presets[3].name = "Flyer A4";
    m_presets[3].params.lengthVer = 5.0;
    m_presets[3].params.lengthHor = 5.0;
    m_presets[3].params.offsetVer = 3.0;
    m_presets[3].params.offsetHor = 3.0;
    m_presets[3].params.bleedVer = 3.0;
    m_presets[3].params.bleedHor = 3.0;
    m_presets[3].params.strokeWidth = 0.25;

    // Preset 5: Offset 4/3 White
    m_presets[4].id = 5;
    m_presets[4].name = "Offset 4/3 White";
    m_presets[4].params.lengthVer = 4.0;
    m_presets[4].params.lengthHor = 4.0;
    m_presets[4].params.offsetVer = 3.0;
    m_presets[4].params.offsetHor = 3.0;
    m_presets[4].params.bleedVer = 2.0;
    m_presets[4].params.bleedHor = 2.0;
    m_presets[4].params.whiteContour = true;
    m_presets[4].params.strokeWidth = 0.25;
    m_presets[4].params.regMarks = true;
    m_presets[4].params.colorBarsLong = true;

    // Preset 6: Packaging
    m_presets[5].id = 6;
    m_presets[5].name = "Packaging";
    m_presets[5].params.lengthVer = 6.0;
    m_presets[5].params.lengthHor = 6.0;
    m_presets[5].params.offsetVer = 4.0;
    m_presets[5].params.offsetHor = 4.0;
    m_presets[5].params.bleedVer = 3.0;
    m_presets[5].params.bleedHor = 3.0;
    m_presets[5].params.strokeWidth = 0.3;
    m_presets[5].params.regMarks = true;
    m_presets[5].params.colorBarsLong = true;

    // Preset 7: Fine 0.1pt
    m_presets[6].id = 7;
    m_presets[6].name = "Fine 0.1pt";
    m_presets[6].params.lengthVer = 4.0;
    m_presets[6].params.lengthHor = 4.0;
    m_presets[6].params.offsetVer = 2.0;
    m_presets[6].params.offsetHor = 2.0;
    m_presets[6].params.bleedVer = 0.0;
    m_presets[6].params.bleedHor = 0.0;
    m_presets[6].params.strokeWidth = 0.1;

    // Preset 8: Bleed 5mm
    m_presets[7].id = 8;
    m_presets[7].name = "Bleed 5mm";
    m_presets[7].params.lengthVer = 5.0;
    m_presets[7].params.lengthHor = 5.0;
    m_presets[7].params.offsetVer = 3.0;
    m_presets[7].params.offsetHor = 3.0;
    m_presets[7].params.bleedVer = 5.0;
    m_presets[7].params.bleedHor = 5.0;
    m_presets[7].params.strokeWidth = 0.25;
}

PresetItem ConfigManager::GetPreset(int index) const {
    if (index >= 0 && index < (int)m_presets.size()) {
        return m_presets[index];
    }
    return m_presets[0];
}

void ConfigManager::SetPreset(int index, const PresetItem& p) {
    if (index >= 0 && index < (int)m_presets.size()) {
        m_presets[index] = p;
        SavePresetsToJson();
    }
}

CropMarkParams ConfigManager::GetActiveParams() const {
    CropMarkParams p = GetPreset(m_activePresetIndex).params;
    p.barsOffset = m_barsOffset;
    p.crossOffset = m_crossOffset;
    p.cropMarksLayerOrder = m_cropMarksLayerOrder;
    p.crossMarksLayerOrder = m_crossMarksLayerOrder;
    p.barLength = m_barLength;
    p.barStandard = m_barStandard;
    p.docInfo = m_docInfo;
    p.docInfoTranslit = m_docInfoTranslit;
    p.docInfoWithBars = m_docInfoWithBars;

    // Advanced Color Bar settings
    p.barMode = m_barMode;
    p.patchWidth = m_patchWidth;
    p.patchHeight = m_patchHeight;
    p.barCyan = m_barCyan;
    p.barMagenta = m_barMagenta;
    p.barYellow = m_barYellow;
    p.barBlack = m_barBlack;
    p.selectedSpots = m_documentSpots;

    // Advanced Registration Marks settings
    p.regCircleDiam = m_regCircleDiam;
    p.regCrossLength = m_regCrossLength;
    p.regStrokeWidth = m_regStrokeWidth;
    p.regStrokeUnits = m_regStrokeUnits;
    p.regOffsetHor = m_regOffsetHor;
    p.regOffsetVer = m_regOffsetVer;
    p.regPositions = m_regPositions;
    p.regWhiteUnderlay = m_regWhiteUnderlay;

    return p;
}

void ConfigManager::SetActiveParams(const CropMarkParams& params) {
    if (m_activePresetIndex >= 0 && m_activePresetIndex < (int)m_presets.size()) {
        m_presets[m_activePresetIndex].params = params;
        SavePresetsToJson();
    }
}

void ConfigManager::SetActivePresetIndex(int idx) {
    if (idx >= 0 && idx < 8) {
        m_activePresetIndex = idx;
        Save();
    }
}

void ConfigManager::LoadPresetsFromJson() {
    std::string jsonPath = GetPresetsJsonPath();
    std::ifstream file(jsonPath);
    if (!file.is_open()) {
        SavePresetsToJson(); // generate default file
        return;
    }

    std::string content((std::istreambuf_iterator<char>(file)), std::istreambuf_iterator<char>());
    file.close();

    // Simple robust property extraction for the 8 presets
    for (int i = 0; i < 8; ++i) {
        std::string idTag = "\"id\": " + std::to_string(i + 1);
        size_t pos = content.find(idTag);
        if (pos == std::string::npos) idTag = "\"id\":" + std::to_string(i + 1), pos = content.find(idTag);
        if (pos == std::string::npos) continue;

        size_t blockEnd = content.find("}", pos);
        if (blockEnd == std::string::npos) blockEnd = content.length();
        std::string block = content.substr(pos, blockEnd - pos);

        auto getDouble = [&](const std::string& key, double defVal) -> double {
            size_t kp = block.find("\"" + key + "\"");
            if (kp == std::string::npos) return defVal;
            size_t colon = block.find(":", kp);
            if (colon == std::string::npos) return defVal;
            try { return std::stod(block.substr(colon + 1)); } catch (...) { return defVal; }
        };

        auto getInt = [&](const std::string& key, int defVal) -> int {
            size_t kp = block.find("\"" + key + "\"");
            if (kp == std::string::npos) return defVal;
            size_t colon = block.find(":", kp);
            if (colon == std::string::npos) return defVal;
            try { return std::stoi(block.substr(colon + 1)); } catch (...) { return defVal; }
        };

        auto getBool = [&](const std::string& key, bool defVal) -> bool {
            size_t kp = block.find("\"" + key + "\"");
            if (kp == std::string::npos) return defVal;
            size_t colon = block.find(":", kp);
            if (colon == std::string::npos) return defVal;
            std::string sub = block.substr(colon + 1, 10);
            if (sub.find("true") != std::string::npos) return true;
            if (sub.find("false") != std::string::npos) return false;
            return defVal;
        };

        auto getString = [&](const std::string& key, const std::string& defVal) -> std::string {
            size_t kp = block.find("\"" + key + "\"");
            if (kp == std::string::npos) return defVal;
            size_t q1 = block.find("\"", kp + key.length() + 2);
            if (q1 == std::string::npos) return defVal;
            size_t q2 = block.find("\"", q1 + 1);
            if (q2 == std::string::npos) return defVal;
            return block.substr(q1 + 1, q2 - q1 - 1);
        };

        m_presets[i].name = getString("name", m_presets[i].name);
        m_presets[i].params.lengthVer = getDouble("lengthVer", m_presets[i].params.lengthVer);
        m_presets[i].params.lengthHor = getDouble("lengthHor", m_presets[i].params.lengthHor);
        m_presets[i].params.offsetVer = getDouble("offsetVer", m_presets[i].params.offsetVer);
        m_presets[i].params.offsetHor = getDouble("offsetHor", m_presets[i].params.offsetHor);
        m_presets[i].params.bleedVer = getDouble("bleedVer", m_presets[i].params.bleedVer);
        m_presets[i].params.bleedHor = getDouble("bleedHor", m_presets[i].params.bleedHor);
        m_presets[i].params.strokeWidth = getDouble("strokeWidth", m_presets[i].params.strokeWidth);
        m_presets[i].params.units = getInt("units", m_presets[i].params.units);
        m_presets[i].params.strokeUnits = getInt("strokeUnits", m_presets[i].params.strokeUnits);
        m_presets[i].params.whiteContour = getBool("whiteContour", m_presets[i].params.whiteContour);
        m_presets[i].params.perimeterOnly = getBool("perimeterOnly", true);
        m_presets[i].params.regMarks = getBool("regMarks", false);
        m_presets[i].params.colorBarsLong = getBool("colorBarsLong", false);
        m_presets[i].params.colorBarsShort = getBool("colorBarsShort", false);
        m_presets[i].params.barsOffset = getDouble("barsOffset", m_presets[i].params.barsOffset);
        m_presets[i].params.crossOffset = getDouble("crossOffset", m_presets[i].params.crossOffset);
        m_presets[i].params.barRepeatGap = getDouble("barRepeatGap", 0.0);
        m_presets[i].params.layerMode = getInt("layerMode", kLayerCurrent);
        m_presets[i].params.layerName = getString("layerName", "");
        m_presets[i].params.cropMarksLayerOrder = getInt("cropMarksLayerOrder", m_cropMarksLayerOrder);
        m_presets[i].params.crossMarksLayerOrder = getInt("crossMarksLayerOrder", m_crossMarksLayerOrder);
        m_presets[i].params.barLength = getInt("barLength", m_barLength);
        m_presets[i].params.barStandard = getInt("barStandard", m_barStandard);
        m_presets[i].params.docInfo = getBool("docInfo", m_docInfo);
        m_presets[i].params.docInfoTranslit = getBool("docInfoTranslit", m_docInfoTranslit);
        m_presets[i].params.docInfoWithBars = getBool("docInfoWithBars", m_docInfoWithBars);
        m_presets[i].params.boundsMode = getInt("boundsMode", m_presets[i].params.boundsMode);
        m_presets[i].params.groupMode = getInt("groupMode", m_presets[i].params.groupMode);
        m_presets[i].params.targetMode = getInt("targetMode", m_presets[i].params.targetMode);

        m_presets[i].params.regCircleDiam = getDouble("regCircleDiam", 4.0);
        m_presets[i].params.regCrossLength = getDouble("regCrossLength", 6.0);
        m_presets[i].params.regStrokeWidth = getDouble("regStrokeWidth", 0.10);
        m_presets[i].params.regStrokeUnits = getInt("regStrokeUnits", kUnitsMM);
        m_presets[i].params.regOffsetHor = getDouble("regOffsetHor", 2.0);
        m_presets[i].params.regOffsetVer = getDouble("regOffsetVer", 2.0);
        m_presets[i].params.regPositions = getInt("regPositions", kRegPositionsCenters);
        m_presets[i].params.regWhiteUnderlay = getBool("regWhiteUnderlay", true);

        m_presets[i].params.barMode = getInt("barMode", kColorBar100Solids);
        m_presets[i].params.patchWidth = getDouble("patchWidth", 5.0);
        m_presets[i].params.patchHeight = getDouble("patchHeight", 5.0);
        m_presets[i].params.barCyan = getBool("barCyan", true);
        m_presets[i].params.barMagenta = getBool("barMagenta", true);
        m_presets[i].params.barYellow = getBool("barYellow", true);
        m_presets[i].params.barBlack = getBool("barBlack", true);

        m_presets[i].params.dirs.topLeft = getBool("tl", true);
        m_presets[i].params.dirs.topCenter = getBool("tc", false);
        m_presets[i].params.dirs.topRight = getBool("tr", true);

        m_presets[i].params.dirs.bottomLeft = getBool("bl", true);
        m_presets[i].params.dirs.bottomCenter = getBool("bc", false);
        m_presets[i].params.dirs.bottomRight = getBool("br", true);

        m_presets[i].params.dirs.leftTop = getBool("lt", true);
        m_presets[i].params.dirs.leftCenter = getBool("lc", false);
        m_presets[i].params.dirs.leftBottom = getBool("lb", true);

        m_presets[i].params.dirs.rightTop = getBool("rt", true);
        m_presets[i].params.dirs.rightCenter = getBool("rc", false);
        m_presets[i].params.dirs.rightBottom = getBool("rb", true);
    }
}

void ConfigManager::SavePresetsToJson() {
    std::string jsonPath = GetPresetsJsonPath();
    std::ofstream file(jsonPath);
    if (!file.is_open()) return;

    file << "{\n  \"presets\": [\n";
    for (size_t i = 0; i < m_presets.size(); ++i) {
        const auto& p = m_presets[i];
        file << "    {\n";
        file << "      \"id\": " << p.id << ",\n";
        file << "      \"name\": \"" << p.name << "\",\n";
        file << "      \"lengthVer\": " << p.params.lengthVer << ",\n";
        file << "      \"lengthHor\": " << p.params.lengthHor << ",\n";
        file << "      \"offsetVer\": " << p.params.offsetVer << ",\n";
        file << "      \"offsetHor\": " << p.params.offsetHor << ",\n";
        file << "      \"bleedVer\": " << p.params.bleedVer << ",\n";
        file << "      \"bleedHor\": " << p.params.bleedHor << ",\n";
        file << "      \"strokeWidth\": " << p.params.strokeWidth << ",\n";
        file << "      \"units\": " << p.params.units << ",\n";
        file << "      \"strokeUnits\": " << p.params.strokeUnits << ",\n";
        file << "      \"whiteContour\": " << (p.params.whiteContour ? "true" : "false") << ",\n";
        file << "      \"perimeterOnly\": " << (p.params.perimeterOnly ? "true" : "false") << ",\n";
        file << "      \"regMarks\": " << (p.params.regMarks ? "true" : "false") << ",\n";
        file << "      \"colorBarsLong\": " << (p.params.colorBarsLong ? "true" : "false") << ",\n";
        file << "      \"colorBarsShort\": " << (p.params.colorBarsShort ? "true" : "false") << ",\n";
        file << "      \"barsOffset\": " << p.params.barsOffset << ",\n";
        file << "      \"crossOffset\": " << p.params.crossOffset << ",\n";
        file << "      \"barRepeatGap\": " << p.params.barRepeatGap << ",\n";
        file << "      \"layerMode\": " << p.params.layerMode << ",\n";
        file << "      \"layerName\": \"" << p.params.layerName << "\",\n";
        file << "      \"cropMarksLayerOrder\": " << p.params.cropMarksLayerOrder << ",\n";
        file << "      \"crossMarksLayerOrder\": " << p.params.crossMarksLayerOrder << ",\n";
        file << "      \"barLength\": " << p.params.barLength << ",\n";
        file << "      \"barStandard\": " << p.params.barStandard << ",\n";
        file << "      \"docInfo\": " << (p.params.docInfo ? "true" : "false") << ",\n";
        file << "      \"docInfoTranslit\": " << (p.params.docInfoTranslit ? "true" : "false") << ",\n";
        file << "      \"docInfoWithBars\": " << (p.params.docInfoWithBars ? "true" : "false") << ",\n";
        file << "      \"boundsMode\": " << p.params.boundsMode << ",\n";
        file << "      \"groupMode\": " << p.params.groupMode << ",\n";
        file << "      \"targetMode\": " << p.params.targetMode << ",\n";
        file << "      \"regCircleDiam\": " << p.params.regCircleDiam << ",\n";
        file << "      \"regCrossLength\": " << p.params.regCrossLength << ",\n";
        file << "      \"regStrokeWidth\": " << p.params.regStrokeWidth << ",\n";
        file << "      \"regStrokeUnits\": " << p.params.regStrokeUnits << ",\n";
        file << "      \"regOffsetHor\": " << p.params.regOffsetHor << ",\n";
        file << "      \"regOffsetVer\": " << p.params.regOffsetVer << ",\n";
        file << "      \"regPositions\": " << p.params.regPositions << ",\n";
        file << "      \"regWhiteUnderlay\": " << (p.params.regWhiteUnderlay ? "true" : "false") << ",\n";
        file << "      \"barMode\": " << p.params.barMode << ",\n";
        file << "      \"patchWidth\": " << p.params.patchWidth << ",\n";
        file << "      \"patchHeight\": " << p.params.patchHeight << ",\n";
        file << "      \"barCyan\": " << (p.params.barCyan ? "true" : "false") << ",\n";
        file << "      \"barMagenta\": " << (p.params.barMagenta ? "true" : "false") << ",\n";
        file << "      \"barYellow\": " << (p.params.barYellow ? "true" : "false") << ",\n";
        file << "      \"barBlack\": " << (p.params.barBlack ? "true" : "false") << ",\n";
        file << "      \"tl\": " << (p.params.dirs.topLeft ? "true" : "false") << ", ";
        file << "\"tc\": " << (p.params.dirs.topCenter ? "true" : "false") << ", ";
        file << "\"tr\": " << (p.params.dirs.topRight ? "true" : "false") << ", ";
        file << "\"bl\": " << (p.params.dirs.bottomLeft ? "true" : "false") << ", ";
        file << "\"bc\": " << (p.params.dirs.bottomCenter ? "true" : "false") << ", ";
        file << "\"br\": " << (p.params.dirs.bottomRight ? "true" : "false") << ", ";
        file << "\"lt\": " << (p.params.dirs.leftTop ? "true" : "false") << ", ";
        file << "\"lc\": " << (p.params.dirs.leftCenter ? "true" : "false") << ", ";
        file << "\"lb\": " << (p.params.dirs.leftBottom ? "true" : "false") << ", ";
        file << "\"rt\": " << (p.params.dirs.rightTop ? "true" : "false") << ", ";
        file << "\"rc\": " << (p.params.dirs.rightCenter ? "true" : "false") << ", ";
        file << "\"rb\": " << (p.params.dirs.rightBottom ? "true" : "false") << "\n";
        file << "    }" << (i + 1 < m_presets.size() ? "," : "") << "\n";
    }
    file << "  ]\n}\n";
    file.close();
}

void ConfigManager::Load() {
    std::string ini = GetIniPath();

    m_openUiHotkey.vkCode = (UINT)GetPrivateProfileIntA("Hotkeys", "OpenUi_VK", VK_F4, ini.c_str());
    m_openUiHotkey.modifiers = (UINT)GetPrivateProfileIntA("Hotkeys", "OpenUi_Mod", 0, ini.c_str());

    m_quickApplyHotkey.vkCode = (UINT)GetPrivateProfileIntA("Hotkeys", "QuickApply_VK", VK_F4, ini.c_str());
    m_quickApplyHotkey.modifiers = (UINT)GetPrivateProfileIntA("Hotkeys", "QuickApply_Mod", MOD_SHIFT, ini.c_str());

    m_gridCloneModifiers = (UINT)GetPrivateProfileIntA("Hotkeys", "GridClone_Mod", MOD_CONTROL | MOD_ALT, ini.c_str());

    m_autoImposeHotkey.vkCode = (UINT)GetPrivateProfileIntA("Hotkeys", "AutoImpose_VK", VK_F5, ini.c_str());
    m_autoImposeHotkey.modifiers = (UINT)GetPrivateProfileIntA("Hotkeys", "AutoImpose_Mod", MOD_ALT, ini.c_str());
    m_fullFillHotkey.vkCode = (UINT)GetPrivateProfileIntA("Hotkeys", "FullFill_VK", VK_F6, ini.c_str());
    m_fullFillHotkey.modifiers = (UINT)GetPrivateProfileIntA("Hotkeys", "FullFill_Mod", MOD_ALT, ini.c_str());
    m_autoImposeNoRotHotkey.vkCode = (UINT)GetPrivateProfileIntA("Hotkeys", "AutoImposeNoRot_VK", VK_F7, ini.c_str());
    m_autoImposeNoRotHotkey.modifiers = (UINT)GetPrivateProfileIntA("Hotkeys", "AutoImposeNoRot_Mod", MOD_ALT, ini.c_str());
    char imposeBuf[64] = { 0 };
    GetPrivateProfileStringA("AutoImpose", "SafeMarginMm", "20.0", imposeBuf, sizeof(imposeBuf), ini.c_str());
    m_autoImposeMarginMm = atof(imposeBuf);
    if (m_autoImposeMarginMm < 0.0) m_autoImposeMarginMm = 0.0;
    m_autoImposeGroupCenter = (GetPrivateProfileIntA("AutoImpose", "GroupAndCenter", 1, ini.c_str()) != 0);
    m_autoImposeAutoRotate = (GetPrivateProfileIntA("AutoImpose", "AutoRotate", 1, ini.c_str()) != 0);

    m_disabled = (GetPrivateProfileIntA("General", "Disabled", 0, ini.c_str()) != 0);
    m_activePresetIndex = GetPrivateProfileIntA("General", "ActivePresetIndex", 0, ini.c_str());
    if (m_activePresetIndex < 0 || m_activePresetIndex >= 8) m_activePresetIndex = 0;

    char buf[64];
    GetPrivateProfileStringA("Prepress", "BarsOffset", "0.0", buf, sizeof(buf), ini.c_str());
    m_barsOffset = atof(buf);
    GetPrivateProfileStringA("Prepress", "CrossOffset", "0.0", buf, sizeof(buf), ini.c_str());
    m_crossOffset = atof(buf);
    GetPrivateProfileStringA("Prepress", "BarRepeatGap", "0.0", buf, sizeof(buf), ini.c_str());
    m_barRepeatGap = atof(buf);
    m_layerMode = GetPrivateProfileIntA("General", "LayerMode", kLayerCurrent, ini.c_str());
    char layBuf[256] = { 0 };
    GetPrivateProfileStringA("General", "LayerName", "", layBuf, sizeof(layBuf), ini.c_str());
    m_layerName = layBuf;
    m_cropMarksLayerOrder = GetPrivateProfileIntA("Prepress", "CropMarksLayerOrder", kCropMarksAbovePatches, ini.c_str());
    m_crossMarksLayerOrder = GetPrivateProfileIntA("Prepress", "CrossMarksLayerOrder", kCrossMarksAbovePatches, ini.c_str());
    m_barLength = GetPrivateProfileIntA("Prepress", "BarLength", kColorBarShort, ini.c_str());
    m_barStandard = GetPrivateProfileIntA("Prepress", "BarStandard", kStandardISO12647_2, ini.c_str());
    m_docInfo = (GetPrivateProfileIntA("Prepress", "DocInfo", 0, ini.c_str()) != 0);
    m_docInfoTranslit = (GetPrivateProfileIntA("Prepress", "DocInfoTranslit", 0, ini.c_str()) != 0);
    m_docInfoWithBars = (GetPrivateProfileIntA("Prepress", "DocInfoWithBars", 1, ini.c_str()) != 0);

    // Color Bar Advanced settings
    m_barMode = GetPrivateProfileIntA("ColorBars", "BarMode", kColorBar100Solids, ini.c_str());
    GetPrivateProfileStringA("ColorBars", "PatchWidth", "5.0", buf, sizeof(buf), ini.c_str());
    m_patchWidth = atof(buf);
    GetPrivateProfileStringA("ColorBars", "PatchHeight", "5.0", buf, sizeof(buf), ini.c_str());
    m_patchHeight = atof(buf);
    m_barCyan = (GetPrivateProfileIntA("ColorBars", "BarCyan", 1, ini.c_str()) != 0);
    m_barMagenta = (GetPrivateProfileIntA("ColorBars", "BarMagenta", 1, ini.c_str()) != 0);
    m_barYellow = (GetPrivateProfileIntA("ColorBars", "BarYellow", 1, ini.c_str()) != 0);
    m_barBlack = (GetPrivateProfileIntA("ColorBars", "BarBlack", 1, ini.c_str()) != 0);

    // Registration Marks Advanced settings
    GetPrivateProfileStringA("RegMarks", "CircleDiam", "4.0", buf, sizeof(buf), ini.c_str());
    m_regCircleDiam = atof(buf);
    GetPrivateProfileStringA("RegMarks", "CrossLength", "6.0", buf, sizeof(buf), ini.c_str());
    m_regCrossLength = atof(buf);
    GetPrivateProfileStringA("RegMarks", "StrokeWidth", "0.10", buf, sizeof(buf), ini.c_str());
    m_regStrokeWidth = atof(buf);
    m_regStrokeUnits = GetPrivateProfileIntA("RegMarks", "StrokeUnits", kUnitsMM, ini.c_str());
    GetPrivateProfileStringA("RegMarks", "OffsetHor", "2.0", buf, sizeof(buf), ini.c_str());
    m_regOffsetHor = atof(buf);
    GetPrivateProfileStringA("RegMarks", "OffsetVer", "2.0", buf, sizeof(buf), ini.c_str());
    m_regOffsetVer = atof(buf);
    m_regPositions = GetPrivateProfileIntA("RegMarks", "Positions", kRegPositionsCenters, ini.c_str());
    m_regWhiteUnderlay = (GetPrivateProfileIntA("RegMarks", "WhiteUnderlay", 1, ini.c_str()) != 0);

    LoadPresetsFromJson();
}

void ConfigManager::Save() {
    std::string ini = GetIniPath();

    WritePrivateProfileStringA("Hotkeys", "OpenUi_VK", std::to_string(m_openUiHotkey.vkCode).c_str(), ini.c_str());
    WritePrivateProfileStringA("Hotkeys", "OpenUi_Mod", std::to_string(m_openUiHotkey.modifiers).c_str(), ini.c_str());

    WritePrivateProfileStringA("Hotkeys", "QuickApply_VK", std::to_string(m_quickApplyHotkey.vkCode).c_str(), ini.c_str());
    WritePrivateProfileStringA("Hotkeys", "QuickApply_Mod", std::to_string(m_quickApplyHotkey.modifiers).c_str(), ini.c_str());

    WritePrivateProfileStringA("Hotkeys", "GridClone_Mod", std::to_string(m_gridCloneModifiers).c_str(), ini.c_str());

    WritePrivateProfileStringA("Hotkeys", "AutoImpose_VK", std::to_string(m_autoImposeHotkey.vkCode).c_str(), ini.c_str());
    WritePrivateProfileStringA("Hotkeys", "AutoImpose_Mod", std::to_string(m_autoImposeHotkey.modifiers).c_str(), ini.c_str());
    WritePrivateProfileStringA("Hotkeys", "FullFill_VK", std::to_string(m_fullFillHotkey.vkCode).c_str(), ini.c_str());
    WritePrivateProfileStringA("Hotkeys", "FullFill_Mod", std::to_string(m_fullFillHotkey.modifiers).c_str(), ini.c_str());
    WritePrivateProfileStringA("Hotkeys", "AutoImposeNoRot_VK", std::to_string(m_autoImposeNoRotHotkey.vkCode).c_str(), ini.c_str());
    WritePrivateProfileStringA("Hotkeys", "AutoImposeNoRot_Mod", std::to_string(m_autoImposeNoRotHotkey.modifiers).c_str(), ini.c_str());
    {
        char impBuf[64];
        snprintf(impBuf, sizeof(impBuf), "%.2f", m_autoImposeMarginMm);
        WritePrivateProfileStringA("AutoImpose", "SafeMarginMm", impBuf, ini.c_str());
        WritePrivateProfileStringA("AutoImpose", "GroupAndCenter", m_autoImposeGroupCenter ? "1" : "0", ini.c_str());
        WritePrivateProfileStringA("AutoImpose", "AutoRotate", m_autoImposeAutoRotate ? "1" : "0", ini.c_str());
    }

    WritePrivateProfileStringA("General", "Disabled", m_disabled ? "1" : "0", ini.c_str());
    WritePrivateProfileStringA("General", "ActivePresetIndex", std::to_string(m_activePresetIndex).c_str(), ini.c_str());

    char buf[64];
    snprintf(buf, sizeof(buf), "%.2f", m_barsOffset);
    WritePrivateProfileStringA("Prepress", "BarsOffset", buf, ini.c_str());
    snprintf(buf, sizeof(buf), "%.2f", m_crossOffset);
    WritePrivateProfileStringA("Prepress", "CrossOffset", buf, ini.c_str());
    snprintf(buf, sizeof(buf), "%.2f", m_barRepeatGap);
    WritePrivateProfileStringA("Prepress", "BarRepeatGap", buf, ini.c_str());
    WritePrivateProfileStringA("General", "LayerMode", std::to_string(m_layerMode).c_str(), ini.c_str());
    WritePrivateProfileStringA("General", "LayerName", m_layerName.c_str(), ini.c_str());
    WritePrivateProfileStringA("Prepress", "CropMarksLayerOrder", std::to_string(m_cropMarksLayerOrder).c_str(), ini.c_str());
    WritePrivateProfileStringA("Prepress", "CrossMarksLayerOrder", std::to_string(m_crossMarksLayerOrder).c_str(), ini.c_str());
    WritePrivateProfileStringA("Prepress", "BarLength", std::to_string(m_barLength).c_str(), ini.c_str());
    WritePrivateProfileStringA("Prepress", "BarStandard", std::to_string(m_barStandard).c_str(), ini.c_str());
    WritePrivateProfileStringA("Prepress", "DocInfo", m_docInfo ? "1" : "0", ini.c_str());
    WritePrivateProfileStringA("Prepress", "DocInfoTranslit", m_docInfoTranslit ? "1" : "0", ini.c_str());
    WritePrivateProfileStringA("Prepress", "DocInfoWithBars", m_docInfoWithBars ? "1" : "0", ini.c_str());

    // Color Bar Advanced settings
    WritePrivateProfileStringA("ColorBars", "BarMode", std::to_string(m_barMode).c_str(), ini.c_str());
    snprintf(buf, sizeof(buf), "%.2f", m_patchWidth);
    WritePrivateProfileStringA("ColorBars", "PatchWidth", buf, ini.c_str());
    snprintf(buf, sizeof(buf), "%.2f", m_patchHeight);
    WritePrivateProfileStringA("ColorBars", "PatchHeight", buf, ini.c_str());
    WritePrivateProfileStringA("ColorBars", "BarCyan", m_barCyan ? "1" : "0", ini.c_str());
    WritePrivateProfileStringA("ColorBars", "BarMagenta", m_barMagenta ? "1" : "0", ini.c_str());
    WritePrivateProfileStringA("ColorBars", "BarYellow", m_barYellow ? "1" : "0", ini.c_str());
    WritePrivateProfileStringA("ColorBars", "BarBlack", m_barBlack ? "1" : "0", ini.c_str());

    // Registration Marks Advanced settings
    snprintf(buf, sizeof(buf), "%.2f", m_regCircleDiam);
    WritePrivateProfileStringA("RegMarks", "CircleDiam", buf, ini.c_str());
    snprintf(buf, sizeof(buf), "%.2f", m_regCrossLength);
    WritePrivateProfileStringA("RegMarks", "CrossLength", buf, ini.c_str());
    snprintf(buf, sizeof(buf), "%.2f", m_regStrokeWidth);
    WritePrivateProfileStringA("RegMarks", "StrokeWidth", buf, ini.c_str());
    WritePrivateProfileStringA("RegMarks", "StrokeUnits", std::to_string(m_regStrokeUnits).c_str(), ini.c_str());
    snprintf(buf, sizeof(buf), "%.2f", m_regOffsetHor);
    WritePrivateProfileStringA("RegMarks", "OffsetHor", buf, ini.c_str());
    snprintf(buf, sizeof(buf), "%.2f", m_regOffsetVer);
    WritePrivateProfileStringA("RegMarks", "OffsetVer", buf, ini.c_str());
    WritePrivateProfileStringA("RegMarks", "Positions", std::to_string(m_regPositions).c_str(), ini.c_str());
    WritePrivateProfileStringA("RegMarks", "WhiteUnderlay", m_regWhiteUnderlay ? "1" : "0", ini.c_str());

    SavePresetsToJson();
}

std::string ConfigManager::GetHotkeyDisplayString(const HotkeyConfig& hk) {
    std::string s;
#ifdef _WIN32
    if (hk.modifiers & MOD_CONTROL) s += "Ctrl + ";
    if (hk.modifiers & MOD_ALT)     s += "Alt + ";
    if (hk.modifiers & MOD_SHIFT)   s += "Shift + ";
#else
    if (hk.modifiers & MOD_CONTROL) s += "Ctrl + ";
    if (hk.modifiers & MOD_ALT)     s += "Opt + ";
    if (hk.modifiers & MOD_SHIFT)   s += "Shift + ";
#endif

    for (const auto& k : g_supportedKeys) {
        if (k.vk == hk.vkCode) {
            s += k.name;
            return s;
        }
    }
    s += "Key_" + std::to_string(hk.vkCode);
    return s;
}

bool ConfigManager::MatchHotkey(const HotkeyConfig& hk, UINT vkCode, UINT currentModifiers) {
    if (hk.vkCode == 0) return false;
    return (hk.vkCode == vkCode) && (hk.modifiers == currentModifiers);
}

// ----------------------------------------------------------------------------
// Win32 Settings Dialog
// ----------------------------------------------------------------------------
#ifdef _WIN32
#define IDC_MOD_OPENUI       1001
#define IDC_KEY_OPENUI       1002
#define IDC_MOD_QUICK        1003
#define IDC_KEY_QUICK        1004
#define IDC_CHK_DISABLE      1005
#define IDC_BTN_OK           1006
#define IDC_BTN_CANCEL       1007
#define IDC_BTN_DEFAULTS     1008
#define IDC_EDT_BARS_OFFSET  1009
#define IDC_EDT_CROSS_OFFSET 1010
#define IDC_CMB_LAYER_ORDER  1011
#define IDC_CMB_BAR_LENGTH   1012
#define IDC_CMB_CROSS_ORDER  1014
#define IDC_CHK_DOC_INFO           1015
#define IDC_MOD_GRIDCLONE          1016
#define IDC_MOD_AUTOIMPOSE         1017
#define IDC_KEY_AUTOIMPOSE         1018
#define IDC_EDT_AUTOIMPOSE_MARGIN  1019
#define IDC_CHK_AUTOIMPOSE_CENTER  1020
#define IDC_CHK_AUTOIMPOSE_ROTATE  1021
#define IDC_MOD_FULLFILL           1022
#define IDC_KEY_FULLFILL           1023
#define IDC_MOD_AUTOIMPOSE_NOROT   1024
#define IDC_KEY_AUTOIMPOSE_NOROT   1025

struct DlgData {
    HotkeyConfig openUiHk;
    HotkeyConfig quickHk;
    HotkeyConfig autoImposeHk;
    HotkeyConfig fullFillHk;
    HotkeyConfig autoImposeNoRotHk;
    UINT gridCloneMod;
    double autoImposeMarginMm;
    bool autoImposeGroupCenter;
    bool autoImposeAutoRotate;
    bool disabled;
    int cropMarksLayerOrder;
    int crossMarksLayerOrder;
    int barLength;
    int barStandard;
    double barsOffset;
    double crossOffset;
    bool docInfo;
    bool saved;
};

static DlgData g_dlgData;
static bool g_dialogRunning = false;
static HFONT g_hDlgFont = NULL;

static void PopulateSettingsControls(HWND hDlg) {
    HWND hModOpen = GetDlgItem(hDlg, IDC_MOD_OPENUI);
    HWND hKeyOpen = GetDlgItem(hDlg, IDC_KEY_OPENUI);
    HWND hModQuick = GetDlgItem(hDlg, IDC_MOD_QUICK);
    HWND hKeyQuick = GetDlgItem(hDlg, IDC_KEY_QUICK);
    HWND hModGrid = GetDlgItem(hDlg, IDC_MOD_GRIDCLONE);
    HWND hModImpose = GetDlgItem(hDlg, IDC_MOD_AUTOIMPOSE);
    HWND hKeyImpose = GetDlgItem(hDlg, IDC_KEY_AUTOIMPOSE);
    HWND hModFullFill = GetDlgItem(hDlg, IDC_MOD_FULLFILL);
    HWND hKeyFullFill = GetDlgItem(hDlg, IDC_KEY_FULLFILL);
    HWND hModNoRot = GetDlgItem(hDlg, IDC_MOD_AUTOIMPOSE_NOROT);
    HWND hKeyNoRot = GetDlgItem(hDlg, IDC_KEY_AUTOIMPOSE_NOROT);

    for (const auto& m : g_supportedMods) {
        SendMessageA(hModOpen, CB_ADDSTRING, 0, (LPARAM)m.name);
        SendMessageA(hModQuick, CB_ADDSTRING, 0, (LPARAM)m.name);
        if (hModGrid) {
            SendMessageA(hModGrid, CB_ADDSTRING, 0, (LPARAM)(m.mod == 0 ? "Disabled" : m.name));
        }
        if (hModImpose) {
            SendMessageA(hModImpose, CB_ADDSTRING, 0, (LPARAM)m.name);
        }
        if (hModFullFill) {
            SendMessageA(hModFullFill, CB_ADDSTRING, 0, (LPARAM)m.name);
        }
        if (hModNoRot) {
            SendMessageA(hModNoRot, CB_ADDSTRING, 0, (LPARAM)m.name);
        }
    }

    for (const auto& k : g_supportedKeys) {
        SendMessageA(hKeyOpen, CB_ADDSTRING, 0, (LPARAM)k.name);
        SendMessageA(hKeyQuick, CB_ADDSTRING, 0, (LPARAM)k.name);
        if (hKeyImpose) {
            SendMessageA(hKeyImpose, CB_ADDSTRING, 0, (LPARAM)k.name);
        }
        if (hKeyFullFill) {
            SendMessageA(hKeyFullFill, CB_ADDSTRING, 0, (LPARAM)k.name);
        }
        if (hKeyNoRot) {
            SendMessageA(hKeyNoRot, CB_ADDSTRING, 0, (LPARAM)k.name);
        }
    }

    auto selectMod = [](HWND h, UINT mod) {
        for (size_t i = 0; i < sizeof(g_supportedMods) / sizeof(g_supportedMods[0]); ++i) {
            if (g_supportedMods[i].mod == mod) {
                SendMessage(h, CB_SETCURSEL, (WPARAM)i, 0);
                return;
            }
        }
        SendMessage(h, CB_SETCURSEL, 0, 0);
    };

    auto selectKey = [](HWND h, UINT vk) {
        for (size_t i = 0; i < sizeof(g_supportedKeys) / sizeof(g_supportedKeys[0]); ++i) {
            if (g_supportedKeys[i].vk == vk) {
                SendMessage(h, CB_SETCURSEL, (WPARAM)i, 0);
                return;
            }
        }
        SendMessage(h, CB_SETCURSEL, 0, 0);
    };

    selectMod(hModOpen, g_dlgData.openUiHk.modifiers);
    selectKey(hKeyOpen, g_dlgData.openUiHk.vkCode);

    selectMod(hModQuick, g_dlgData.quickHk.modifiers);
    selectKey(hKeyQuick, g_dlgData.quickHk.vkCode);

    if (hModGrid) {
        selectMod(hModGrid, g_dlgData.gridCloneMod);
    }
    if (hModImpose) {
        selectMod(hModImpose, g_dlgData.autoImposeHk.modifiers);
    }
    if (hKeyImpose) {
        selectKey(hKeyImpose, g_dlgData.autoImposeHk.vkCode);
    }
    if (hModFullFill) {
        selectMod(hModFullFill, g_dlgData.fullFillHk.modifiers);
    }
    if (hKeyFullFill) {
        selectKey(hKeyFullFill, g_dlgData.fullFillHk.vkCode);
    }
    if (hModNoRot) {
        selectMod(hModNoRot, g_dlgData.autoImposeNoRotHk.modifiers);
    }
    if (hKeyNoRot) {
        selectKey(hKeyNoRot, g_dlgData.autoImposeNoRotHk.vkCode);
    }
    {
        char mbuf[32];
        snprintf(mbuf, sizeof(mbuf), "%.1f", g_dlgData.autoImposeMarginMm);
        SetDlgItemTextA(hDlg, IDC_EDT_AUTOIMPOSE_MARGIN, mbuf);
    }
    CheckDlgButton(hDlg, IDC_CHK_AUTOIMPOSE_CENTER, g_dlgData.autoImposeGroupCenter ? BST_CHECKED : BST_UNCHECKED);
    CheckDlgButton(hDlg, IDC_CHK_AUTOIMPOSE_ROTATE, g_dlgData.autoImposeAutoRotate ? BST_CHECKED : BST_UNCHECKED);

    HWND hCmbLayer = GetDlgItem(hDlg, IDC_CMB_LAYER_ORDER);
    if (hCmbLayer) {
        SendMessageA(hCmbLayer, CB_RESETCONTENT, 0, 0);
        SendMessageA(hCmbLayer, CB_ADDSTRING, 0, (LPARAM)"Above color bars");
        SendMessageA(hCmbLayer, CB_ADDSTRING, 0, (LPARAM)"Below color bars");
        SendMessage(hCmbLayer, CB_SETCURSEL, (WPARAM)(g_dlgData.cropMarksLayerOrder == kCropMarksBelowPatches ? 1 : 0), 0);
    }

    HWND hCmbCross = GetDlgItem(hDlg, IDC_CMB_CROSS_ORDER);
    if (hCmbCross) {
        SendMessageA(hCmbCross, CB_RESETCONTENT, 0, 0);
        SendMessageA(hCmbCross, CB_ADDSTRING, 0, (LPARAM)"Above color bars");
        SendMessageA(hCmbCross, CB_ADDSTRING, 0, (LPARAM)"Below color bars");
        SendMessage(hCmbCross, CB_SETCURSEL, (WPARAM)(g_dlgData.crossMarksLayerOrder == kCrossMarksBelowPatches ? 1 : 0), 0);
    }

    HWND hCmbLength = GetDlgItem(hDlg, IDC_CMB_BAR_LENGTH);
    if (hCmbLength) {
        SendMessageA(hCmbLength, CB_RESETCONTENT, 0, 0);
        SendMessageA(hCmbLength, CB_ADDSTRING, 0, (LPARAM)"Short");
        SendMessageA(hCmbLength, CB_ADDSTRING, 0, (LPARAM)"Long");
        SendMessage(hCmbLength, CB_SETCURSEL, (WPARAM)(g_dlgData.barLength == kColorBarLong ? 1 : 0), 0);
    }

    char buf[32];
    snprintf(buf, sizeof(buf), "%.2f", g_dlgData.barsOffset);
    SetDlgItemTextA(hDlg, IDC_EDT_BARS_OFFSET, buf);

    snprintf(buf, sizeof(buf), "%.2f", g_dlgData.crossOffset);
    SetDlgItemTextA(hDlg, IDC_EDT_CROSS_OFFSET, buf);

    CheckDlgButton(hDlg, IDC_CHK_DOC_INFO, g_dlgData.docInfo ? BST_CHECKED : BST_UNCHECKED);
    CheckDlgButton(hDlg, IDC_CHK_DISABLE, g_dlgData.disabled ? BST_CHECKED : BST_UNCHECKED);
}

static LRESULT CALLBACK SettingsDlgProc(HWND hwnd, UINT msg, WPARAM wParam, LPARAM lParam) {
    switch (msg) {
        case WM_CREATE: {
            if (!g_hDlgFont) {
                g_hDlgFont = CreateFontA(-12, 0, 0, 0, FW_NORMAL, FALSE, FALSE, FALSE,
                                         DEFAULT_CHARSET, OUT_DEFAULT_PRECIS, CLIP_DEFAULT_PRECIS,
                                         CLEARTYPE_QUALITY, DEFAULT_PITCH | FF_DONTCARE, "Segoe UI");
            }
            break;
        }

        case WM_COMMAND: {
            int id = LOWORD(wParam);
            if (id == IDC_BTN_OK) {
                HWND hModOpen = GetDlgItem(hwnd, IDC_MOD_OPENUI);
                HWND hKeyOpen = GetDlgItem(hwnd, IDC_KEY_OPENUI);
                HWND hModQuick = GetDlgItem(hwnd, IDC_MOD_QUICK);
                HWND hKeyQuick = GetDlgItem(hwnd, IDC_KEY_QUICK);

                int idxModOpen = (int)SendMessage(hModOpen, CB_GETCURSEL, 0, 0);
                int idxKeyOpen = (int)SendMessage(hKeyOpen, CB_GETCURSEL, 0, 0);
                if (idxModOpen >= 0 && idxModOpen < (int)(sizeof(g_supportedMods) / sizeof(g_supportedMods[0]))) {
                    g_dlgData.openUiHk.modifiers = g_supportedMods[idxModOpen].mod;
                }
                if (idxKeyOpen >= 0 && idxKeyOpen < (int)(sizeof(g_supportedKeys) / sizeof(g_supportedKeys[0]))) {
                    g_dlgData.openUiHk.vkCode = g_supportedKeys[idxKeyOpen].vk;
                }

                int idxModQuick = (int)SendMessage(hModQuick, CB_GETCURSEL, 0, 0);
                int idxKeyQuick = (int)SendMessage(hKeyQuick, CB_GETCURSEL, 0, 0);
                if (idxModQuick >= 0 && idxModQuick < (int)(sizeof(g_supportedMods) / sizeof(g_supportedMods[0]))) {
                    g_dlgData.quickHk.modifiers = g_supportedMods[idxModQuick].mod;
                }
                if (idxKeyQuick >= 0 && idxKeyQuick < (int)(sizeof(g_supportedKeys) / sizeof(g_supportedKeys[0]))) {
                    g_dlgData.quickHk.vkCode = g_supportedKeys[idxKeyQuick].vk;
                }

                HWND hModGrid = GetDlgItem(hwnd, IDC_MOD_GRIDCLONE);
                if (hModGrid) {
                    int idxModGrid = (int)SendMessage(hModGrid, CB_GETCURSEL, 0, 0);
                    if (idxModGrid >= 0 && idxModGrid < (int)(sizeof(g_supportedMods) / sizeof(g_supportedMods[0]))) {
                        g_dlgData.gridCloneMod = g_supportedMods[idxModGrid].mod;
                    }
                }

                HWND hModImpose = GetDlgItem(hwnd, IDC_MOD_AUTOIMPOSE);
                HWND hKeyImpose = GetDlgItem(hwnd, IDC_KEY_AUTOIMPOSE);
                if (hModImpose) {
                    int idxModImp = (int)SendMessage(hModImpose, CB_GETCURSEL, 0, 0);
                    if (idxModImp >= 0 && idxModImp < (int)(sizeof(g_supportedMods) / sizeof(g_supportedMods[0]))) {
                        g_dlgData.autoImposeHk.modifiers = g_supportedMods[idxModImp].mod;
                    }
                }
                if (hKeyImpose) {
                    int idxKeyImp = (int)SendMessage(hKeyImpose, CB_GETCURSEL, 0, 0);
                    if (idxKeyImp >= 0 && idxKeyImp < (int)(sizeof(g_supportedKeys) / sizeof(g_supportedKeys[0]))) {
                        g_dlgData.autoImposeHk.vkCode = g_supportedKeys[idxKeyImp].vk;
                    }
                }

                HWND hModFullFill = GetDlgItem(hwnd, IDC_MOD_FULLFILL);
                HWND hKeyFullFill = GetDlgItem(hwnd, IDC_KEY_FULLFILL);
                if (hModFullFill) {
                    int idxModFF = (int)SendMessage(hModFullFill, CB_GETCURSEL, 0, 0);
                    if (idxModFF >= 0 && idxModFF < (int)(sizeof(g_supportedMods) / sizeof(g_supportedMods[0]))) {
                        g_dlgData.fullFillHk.modifiers = g_supportedMods[idxModFF].mod;
                    }
                }
                if (hKeyFullFill) {
                    int idxKeyFF = (int)SendMessage(hKeyFullFill, CB_GETCURSEL, 0, 0);
                    if (idxKeyFF >= 0 && idxKeyFF < (int)(sizeof(g_supportedKeys) / sizeof(g_supportedKeys[0]))) {
                        g_dlgData.fullFillHk.vkCode = g_supportedKeys[idxKeyFF].vk;
                    }
                }

                HWND hModNoRot = GetDlgItem(hwnd, IDC_MOD_AUTOIMPOSE_NOROT);
                HWND hKeyNoRot = GetDlgItem(hwnd, IDC_KEY_AUTOIMPOSE_NOROT);
                if (hModNoRot) {
                    int idxModNR = (int)SendMessage(hModNoRot, CB_GETCURSEL, 0, 0);
                    if (idxModNR >= 0 && idxModNR < (int)(sizeof(g_supportedMods) / sizeof(g_supportedMods[0]))) {
                        g_dlgData.autoImposeNoRotHk.modifiers = g_supportedMods[idxModNR].mod;
                    }
                }
                if (hKeyNoRot) {
                    int idxKeyNR = (int)SendMessage(hKeyNoRot, CB_GETCURSEL, 0, 0);
                    if (idxKeyNR >= 0 && idxKeyNR < (int)(sizeof(g_supportedKeys) / sizeof(g_supportedKeys[0]))) {
                        g_dlgData.autoImposeNoRotHk.vkCode = g_supportedKeys[idxKeyNR].vk;
                    }
                }

                char buf[64];
                if (GetDlgItemTextA(hwnd, IDC_EDT_AUTOIMPOSE_MARGIN, buf, sizeof(buf)) > 0) {
                    double v = atof(buf);
                    if (v < 0.0) v = 0.0;
                    g_dlgData.autoImposeMarginMm = v;
                }
                g_dlgData.autoImposeGroupCenter = (IsDlgButtonChecked(hwnd, IDC_CHK_AUTOIMPOSE_CENTER) == BST_CHECKED);
                g_dlgData.autoImposeAutoRotate = (IsDlgButtonChecked(hwnd, IDC_CHK_AUTOIMPOSE_ROTATE) == BST_CHECKED);
                if (GetDlgItemTextA(hwnd, IDC_EDT_BARS_OFFSET, buf, sizeof(buf)) > 0) {
                    g_dlgData.barsOffset = atof(buf);
                }
                if (GetDlgItemTextA(hwnd, IDC_EDT_CROSS_OFFSET, buf, sizeof(buf)) > 0) {
                    g_dlgData.crossOffset = atof(buf);
                }

                HWND hCmbLayer = GetDlgItem(hwnd, IDC_CMB_LAYER_ORDER);
                if (hCmbLayer) {
                    g_dlgData.cropMarksLayerOrder = (SendMessage(hCmbLayer, CB_GETCURSEL, 0, 0) == 1) ? kCropMarksBelowPatches : kCropMarksAbovePatches;
                }

                HWND hCmbCross = GetDlgItem(hwnd, IDC_CMB_CROSS_ORDER);
                if (hCmbCross) {
                    g_dlgData.crossMarksLayerOrder = (SendMessage(hCmbCross, CB_GETCURSEL, 0, 0) == 1) ? kCrossMarksBelowPatches : kCrossMarksAbovePatches;
                }

                HWND hCmbLength = GetDlgItem(hwnd, IDC_CMB_BAR_LENGTH);
                if (hCmbLength) {
                    g_dlgData.barLength = (SendMessage(hCmbLength, CB_GETCURSEL, 0, 0) == 1) ? kColorBarLong : kColorBarShort;
                }

                g_dlgData.docInfo = (IsDlgButtonChecked(hwnd, IDC_CHK_DOC_INFO) == BST_CHECKED);
                g_dlgData.disabled = (IsDlgButtonChecked(hwnd, IDC_CHK_DISABLE) == BST_CHECKED);
                g_dlgData.saved = true;
                g_dialogRunning = false;
                PostMessageA(hwnd, WM_NULL, 0, 0);
                return 0;
            } else if (id == IDC_BTN_CANCEL) {
                g_dlgData.saved = false;
                g_dialogRunning = false;
                PostMessageA(hwnd, WM_NULL, 0, 0);
                return 0;
            } else if (id == IDC_BTN_DEFAULTS) {
                g_dlgData.openUiHk = { VK_F4, 0 };
                g_dlgData.quickHk = { VK_F4, MOD_SHIFT };
                g_dlgData.autoImposeHk = { VK_F5, MOD_ALT };
                g_dlgData.fullFillHk = { VK_F6, MOD_ALT };
                g_dlgData.autoImposeNoRotHk = { VK_F7, MOD_ALT };
                g_dlgData.gridCloneMod = MOD_CONTROL | MOD_ALT;
                g_dlgData.autoImposeMarginMm = 20.0;
                g_dlgData.autoImposeGroupCenter = true;
                g_dlgData.autoImposeAutoRotate = true;
                g_dlgData.disabled = false;
                g_dlgData.cropMarksLayerOrder = kCropMarksAbovePatches;
                g_dlgData.crossMarksLayerOrder = kCrossMarksAbovePatches;
                g_dlgData.barLength = kColorBarShort;
                g_dlgData.barStandard = kStandardISO12647_2;
                g_dlgData.barsOffset = 0.0;
                g_dlgData.crossOffset = 0.0;
                g_dlgData.docInfo = false;

                HWND hModOpen = GetDlgItem(hwnd, IDC_MOD_OPENUI);
                HWND hKeyOpen = GetDlgItem(hwnd, IDC_KEY_OPENUI);
                HWND hModQuick = GetDlgItem(hwnd, IDC_MOD_QUICK);
                HWND hKeyQuick = GetDlgItem(hwnd, IDC_KEY_QUICK);

                SendMessage(hModOpen, CB_RESETCONTENT, 0, 0);
                SendMessage(hKeyOpen, CB_RESETCONTENT, 0, 0);
                SendMessage(hModQuick, CB_RESETCONTENT, 0, 0);
                SendMessage(hKeyQuick, CB_RESETCONTENT, 0, 0);
                HWND hModGrid = GetDlgItem(hwnd, IDC_MOD_GRIDCLONE);
                if (hModGrid) SendMessage(hModGrid, CB_RESETCONTENT, 0, 0);
                HWND hModImpose = GetDlgItem(hwnd, IDC_MOD_AUTOIMPOSE);
                HWND hKeyImpose = GetDlgItem(hwnd, IDC_KEY_AUTOIMPOSE);
                if (hModImpose) SendMessage(hModImpose, CB_RESETCONTENT, 0, 0);
                if (hKeyImpose) SendMessage(hKeyImpose, CB_RESETCONTENT, 0, 0);
                HWND hModFullFill = GetDlgItem(hwnd, IDC_MOD_FULLFILL);
                HWND hKeyFullFill = GetDlgItem(hwnd, IDC_KEY_FULLFILL);
                if (hModFullFill) SendMessage(hModFullFill, CB_RESETCONTENT, 0, 0);
                if (hKeyFullFill) SendMessage(hKeyFullFill, CB_RESETCONTENT, 0, 0);
                HWND hModNoRot = GetDlgItem(hwnd, IDC_MOD_AUTOIMPOSE_NOROT);
                HWND hKeyNoRot = GetDlgItem(hwnd, IDC_KEY_AUTOIMPOSE_NOROT);
                if (hModNoRot) SendMessage(hModNoRot, CB_RESETCONTENT, 0, 0);
                if (hKeyNoRot) SendMessage(hKeyNoRot, CB_RESETCONTENT, 0, 0);

                PopulateSettingsControls(hwnd);
                return 0;
            }
            break;
        }

        case WM_CLOSE: {
            g_dlgData.saved = false;
            g_dialogRunning = false;
            PostMessageA(hwnd, WM_NULL, 0, 0);
            return 0;
        }
    }
    return DefWindowProcA(hwnd, msg, wParam, lParam);
}

static float GetDialogScale(HWND hwnd) {
    float aiScale = 1.0f;
    if (sAIUser && sAIUser->GetAppScaleFactor) {
        AIReal s = sAIUser->GetAppScaleFactor();
        if (s >= 0.5f && s <= 5.0f) {
            aiScale = (float)s;
        }
    }

    float winDpiScale = 1.0f;
    if (hwnd) {
        HMODULE hUser32 = GetModuleHandleW(L"user32.dll");
        if (hUser32) {
            typedef UINT (WINAPI *GetDpiForWindowProc)(HWND);
            GetDpiForWindowProc pGetDpi = (GetDpiForWindowProc)GetProcAddress(hUser32, "GetDpiForWindow");
            if (pGetDpi) {
                UINT dpi = pGetDpi(hwnd);
                if (dpi > 0) winDpiScale = (float)dpi / 96.0f;
            }
        }
        if (winDpiScale <= 0.1f) {
            HDC hdc = GetDC(hwnd);
            if (hdc) {
                int dpi = GetDeviceCaps(hdc, LOGPIXELSY);
                ReleaseDC(hwnd, hdc);
                if (dpi > 0) winDpiScale = (float)dpi / 96.0f;
            }
        }
    }

    float finalScale = (std::max)(aiScale, winDpiScale);
    if (finalScale < 0.75f) finalScale = 0.75f;
    if (finalScale > 4.0f)  finalScale = 4.0f;
    return finalScale;
}

bool ConfigManager::ShowSettingsDialog(HWND parentHwnd, float currentScale) {
    m_dialogActive = true;

    g_dlgData.openUiHk = m_openUiHotkey;
    g_dlgData.quickHk = m_quickApplyHotkey;
    g_dlgData.autoImposeHk = m_autoImposeHotkey;
    g_dlgData.fullFillHk = m_fullFillHotkey;
    g_dlgData.autoImposeNoRotHk = m_autoImposeNoRotHotkey;
    g_dlgData.gridCloneMod = m_gridCloneModifiers;
    g_dlgData.autoImposeMarginMm = m_autoImposeMarginMm;
    g_dlgData.autoImposeGroupCenter = m_autoImposeGroupCenter;
    g_dlgData.autoImposeAutoRotate = m_autoImposeAutoRotate;
    g_dlgData.disabled = m_disabled;
    g_dlgData.cropMarksLayerOrder = m_cropMarksLayerOrder;
    g_dlgData.crossMarksLayerOrder = m_crossMarksLayerOrder;
    g_dlgData.barLength = m_barLength;
    g_dlgData.barStandard = m_barStandard;
    g_dlgData.barsOffset = m_barsOffset;
    g_dlgData.crossOffset = m_crossOffset;
    g_dlgData.docInfo = m_docInfo;
    g_dlgData.saved = false;

    float scale = currentScale;
    if (scale < 0.75f || scale > 4.0f) {
        scale = GetDialogScale(parentHwnd);
    }
    auto S = [scale](int v) -> int { return (int)(v * scale + 0.5f); };

    HINSTANCE hInst = GetModuleHandle(NULL);
    const char* className = "CropMarksAISettingsClass";

    WNDCLASSEXA wc = { sizeof(wc) };
    if (!GetClassInfoExA(hInst, className, &wc)) {
        wc.lpfnWndProc = SettingsDlgProc;
        wc.hInstance = hInst;
        wc.hbrBackground = (HBRUSH)(COLOR_BTNFACE + 1);
        wc.lpszClassName = className;
        wc.hCursor = LoadCursor(NULL, IDC_ARROW);
        RegisterClassExA(&wc);
    }

    int clientW = S(360);
    int clientH = S(576);
    RECT rc = { 0, 0, clientW, clientH };
    DWORD dwStyle = WS_POPUP | WS_CAPTION | WS_SYSMENU | WS_VISIBLE;
    DWORD dwExStyle = WS_EX_DLGMODALFRAME | WS_EX_TOPMOST;
    AdjustWindowRectEx(&rc, dwStyle, FALSE, dwExStyle);
    int dlgW = rc.right - rc.left;
    int dlgH = rc.bottom - rc.top;

    RECT pr = { 0, 0, 1024, 768 };
    if (parentHwnd && IsWindow(parentHwnd)) GetWindowRect(parentHwnd, &pr);
    int x = pr.left + ((pr.right - pr.left) - dlgW) / 2;
    int y = pr.top + ((pr.bottom - pr.top) - dlgH) / 2;
    if (x < 50) x = 50;
    if (y < 50) y = 50;

    HWND hDlg = CreateWindowExA(
        dwExStyle,
        className,
        "CropMarksAI - Settings & Hotkeys",
        dwStyle,
        x, y, dlgW, dlgH,
        parentHwnd, NULL, hInst, NULL
    );

    if (!hDlg) {
        m_dialogActive = false;
        return false;
    }

    if (g_hDlgFont) {
        DeleteObject(g_hDlgFont);
        g_hDlgFont = NULL;
    }
    int fontH = -(int)(11.0f * scale + 0.5f);
    g_hDlgFont = CreateFontA(fontH, 0, 0, 0, FW_NORMAL, FALSE, FALSE, FALSE,
                             DEFAULT_CHARSET, OUT_DEFAULT_PRECIS, CLIP_DEFAULT_PRECIS,
                             CLEARTYPE_QUALITY, DEFAULT_PITCH | FF_DONTCARE, "Segoe UI");

    auto makeStatic = [&](const char* txt, int sx, int sy, int sw, int sh) {
        HWND h = CreateWindowExA(0, "STATIC", txt, WS_CHILD | WS_VISIBLE, sx, sy, sw, sh, hDlg, NULL, hInst, NULL);
        SendMessage(h, WM_SETFONT, (WPARAM)g_hDlgFont, TRUE);
        return h;
    };

    auto makeCombo = [&](int cid, int cx, int cy, int cw) {
        HWND h = CreateWindowExA(0, "COMBOBOX", "", WS_CHILD | WS_VISIBLE | CBS_DROPDOWNLIST | WS_VSCROLL | WS_TABSTOP,
                                 cx, cy, cw, S(160), hDlg, (HMENU)(INT_PTR)cid, hInst, NULL);
        SendMessage(h, WM_SETFONT, (WPARAM)g_hDlgFont, TRUE);
        SendMessageA(h, CB_SETITEMHEIGHT, (WPARAM)-1, (LPARAM)S(20));
        SendMessageA(h, CB_SETITEMHEIGHT, (WPARAM)0,  (LPARAM)S(18));
        return h;
    };

    // UI Group: Hotkeys
    HWND hGrp1 = CreateWindowExA(0, "BUTTON", " Keyboard Shortcuts && Auto Impose ", WS_CHILD | WS_VISIBLE | BS_GROUPBOX,
                                 S(10), S(8), clientW - S(20), S(280), hDlg, NULL, hInst, NULL);
    SendMessage(hGrp1, WM_SETFONT, (WPARAM)g_hDlgFont, TRUE);

    makeStatic("1. Open / Toggle Panel:", S(20), S(26), S(140), S(18));
    makeCombo(IDC_MOD_OPENUI, S(164), S(24), S(84));
    makeCombo(IDC_KEY_OPENUI, S(252), S(24), S(78));

    makeStatic("2. Quick Apply Preset:", S(20), S(50), S(140), S(18));
    makeCombo(IDC_MOD_QUICK, S(164), S(48), S(84));
    makeCombo(IDC_KEY_QUICK, S(252), S(48), S(78));

    makeStatic("3. Grid Clone (+ 2 digits):", S(20), S(74), S(140), S(18));
    makeCombo(IDC_MOD_GRIDCLONE, S(164), S(72), S(166));

    makeStatic("4. Auto Impose + Marks:", S(20), S(98), S(140), S(18));
    makeCombo(IDC_MOD_AUTOIMPOSE, S(164), S(96), S(84));
    makeCombo(IDC_KEY_AUTOIMPOSE, S(252), S(96), S(78));

    makeStatic("5. Full Fill + Marks:", S(20), S(122), S(140), S(18));
    makeCombo(IDC_MOD_FULLFILL, S(164), S(120), S(84));
    makeCombo(IDC_KEY_FULLFILL, S(252), S(120), S(78));

    makeStatic("6. Auto Impose NoRotate:", S(20), S(146), S(140), S(18));
    makeCombo(IDC_MOD_AUTOIMPOSE_NOROT, S(164), S(144), S(84));
    makeCombo(IDC_KEY_AUTOIMPOSE_NOROT, S(252), S(144), S(78));

    makeStatic("Safe margin total (mm):", S(20), S(172), S(144), S(18));
    HWND hEdtMargin = CreateWindowExA(WS_EX_CLIENTEDGE, "EDIT", "20.0",
                                      WS_CHILD | WS_VISIBLE | ES_AUTOHSCROLL | WS_TABSTOP,
                                      S(164), S(170), S(60), S(20), hDlg, (HMENU)(INT_PTR)IDC_EDT_AUTOIMPOSE_MARGIN, hInst, NULL);
    SendMessage(hEdtMargin, WM_SETFONT, (WPARAM)g_hDlgFont, TRUE);

    HWND hChkCenter = CreateWindowExA(0, "BUTTON", "Auto Impose: group all && center on artboard",
                                      WS_CHILD | WS_VISIBLE | BS_AUTOCHECKBOX | WS_TABSTOP,
                                      S(20), S(196), clientW - S(40), S(20), hDlg, (HMENU)(INT_PTR)IDC_CHK_AUTOIMPOSE_CENTER, hInst, NULL);
    SendMessage(hChkCenter, WM_SETFONT, (WPARAM)g_hDlgFont, TRUE);

    HWND hChkRotate = CreateWindowExA(0, "BUTTON", "Auto Impose: auto-rotate 90 deg for max fit",
                                      WS_CHILD | WS_VISIBLE | BS_AUTOCHECKBOX | WS_TABSTOP,
                                      S(20), S(218), clientW - S(40), S(20), hDlg, (HMENU)(INT_PTR)IDC_CHK_AUTOIMPOSE_ROTATE, hInst, NULL);
    SendMessage(hChkRotate, WM_SETFONT, (WPARAM)g_hDlgFont, TRUE);

    makeStatic("Hint: Grid Clone = modifier + 2 digits (cols, rows), e.g. Ctrl+Alt 3 5.", S(20), S(242), S(320), S(34));

    // UI Group: Prepress Elements & Standards
    HWND hGrpPrepress = CreateWindowExA(0, "BUTTON", " Prepress Elements && Standards ",
                                        WS_CHILD | WS_VISIBLE | BS_GROUPBOX,
                                        S(10), S(294), clientW - S(20), S(180), hDlg, NULL, hInst, NULL);
    SendMessage(hGrpPrepress, WM_SETFONT, (WPARAM)g_hDlgFont, TRUE);

    makeStatic("Crop marks:", S(20), S(314), S(135), S(18));
    makeCombo(IDC_CMB_LAYER_ORDER, S(160), S(312), S(180));

    makeStatic("Registration marks:", S(20), S(340), S(135), S(18));
    makeCombo(IDC_CMB_CROSS_ORDER, S(160), S(338), S(180));

    makeStatic("Scale type:", S(20), S(366), S(135), S(18));
    makeCombo(IDC_CMB_BAR_LENGTH, S(160), S(364), S(180));

    makeStatic("Bars offset (mm):", S(20), S(392), S(96), S(18));
    HWND hEdtBars = CreateWindowExA(WS_EX_CLIENTEDGE, "EDIT", "0.0",
                                    WS_CHILD | WS_VISIBLE | ES_AUTOHSCROLL | WS_TABSTOP,
                                    S(118), S(390), S(46), S(20), hDlg, (HMENU)(INT_PTR)IDC_EDT_BARS_OFFSET, hInst, NULL);
    SendMessage(hEdtBars, WM_SETFONT, (WPARAM)g_hDlgFont, TRUE);

    makeStatic("Cross offset:", S(174), S(392), S(78), S(18));
    HWND hEdtCross = CreateWindowExA(WS_EX_CLIENTEDGE, "EDIT", "0.0",
                                     WS_CHILD | WS_VISIBLE | ES_AUTOHSCROLL | WS_TABSTOP,
                                     S(254), S(390), S(54), S(20), hDlg, (HMENU)(INT_PTR)IDC_EDT_CROSS_OFFSET, hInst, NULL);
    SendMessage(hEdtCross, WM_SETFONT, (WPARAM)g_hDlgFont, TRUE);

    HWND hChkDocInfo = CreateWindowExA(0, "BUTTON", "Document info (Name, Date, Time - 5pt above bar)",
                                       WS_CHILD | WS_VISIBLE | BS_AUTOCHECKBOX | WS_TABSTOP,
                                       S(20), S(418), clientW - S(40), S(20), hDlg, (HMENU)(INT_PTR)IDC_CHK_DOC_INFO, hInst, NULL);
    SendMessage(hChkDocInfo, WM_SETFONT, (WPARAM)g_hDlgFont, TRUE);

    makeStatic("Bars: +3mm from 1st crop, stops -3mm before last crop.", S(20), S(442), S(310), S(26));

    // UI Group: General / Status
    HWND hGrp2 = CreateWindowExA(0, "BUTTON", " Status ", WS_CHILD | WS_VISIBLE | BS_GROUPBOX,
                                 S(10), S(480), clientW - S(20), S(48), hDlg, NULL, hInst, NULL);
    SendMessage(hGrp2, WM_SETFONT, (WPARAM)g_hDlgFont, TRUE);

    HWND hChkDis = CreateWindowExA(0, "BUTTON", "Disable plugin (disable all hotkeys)",
                                   WS_CHILD | WS_VISIBLE | BS_AUTOCHECKBOX | WS_TABSTOP,
                                   S(20), S(498), clientW - S(40), S(20), hDlg, (HMENU)(INT_PTR)IDC_CHK_DISABLE, hInst, NULL);
    SendMessage(hChkDis, WM_SETFONT, (WPARAM)g_hDlgFont, TRUE);

    // Bottom Action Buttons
    int btnH = S(24);
    int btnY = S(538);
    HWND hBtnDef = CreateWindowExA(0, "BUTTON", "Defaults", WS_CHILD | WS_VISIBLE | BS_PUSHBUTTON | WS_TABSTOP,
                                   S(10), btnY, S(70), btnH, hDlg, (HMENU)(INT_PTR)IDC_BTN_DEFAULTS, hInst, NULL);
    HWND hBtnOk = CreateWindowExA(0, "BUTTON", "Save", WS_CHILD | WS_VISIBLE | BS_DEFPUSHBUTTON | WS_TABSTOP,
                                  S(208), btnY, S(66), btnH, hDlg, (HMENU)(INT_PTR)IDC_BTN_OK, hInst, NULL);
    HWND hBtnCan = CreateWindowExA(0, "BUTTON", "Cancel", WS_CHILD | WS_VISIBLE | BS_PUSHBUTTON | WS_TABSTOP,
                                  S(280), btnY, S(66), btnH, hDlg, (HMENU)(INT_PTR)IDC_BTN_CANCEL, hInst, NULL);

    SendMessage(hBtnDef, WM_SETFONT, (WPARAM)g_hDlgFont, TRUE);
    SendMessage(hBtnOk, WM_SETFONT, (WPARAM)g_hDlgFont, TRUE);
    SendMessage(hBtnCan, WM_SETFONT, (WPARAM)g_hDlgFont, TRUE);

    PopulateSettingsControls(hDlg);
    UpdateWindow(hDlg);

    if (parentHwnd) EnableWindow(parentHwnd, FALSE);

    g_dialogRunning = true;
    MSG msg;
    while (g_dialogRunning && GetMessageA(&msg, NULL, 0, 0)) {
        if (!IsDialogMessageA(hDlg, &msg)) {
            TranslateMessage(&msg);
            DispatchMessageA(&msg);
        }
    }

    if (parentHwnd) EnableWindow(parentHwnd, TRUE);
    DestroyWindow(hDlg);

    if (g_hDlgFont) {
        DeleteObject(g_hDlgFont);
        g_hDlgFont = NULL;
    }

    if (g_dlgData.saved) {
        m_openUiHotkey = g_dlgData.openUiHk;
        m_quickApplyHotkey = g_dlgData.quickHk;
        m_autoImposeHotkey = g_dlgData.autoImposeHk;
        m_fullFillHotkey = g_dlgData.fullFillHk;
        m_autoImposeNoRotHotkey = g_dlgData.autoImposeNoRotHk;
        m_gridCloneModifiers = g_dlgData.gridCloneMod;
        m_autoImposeMarginMm = g_dlgData.autoImposeMarginMm;
        m_autoImposeGroupCenter = g_dlgData.autoImposeGroupCenter;
        m_autoImposeAutoRotate = g_dlgData.autoImposeAutoRotate;
        m_disabled = g_dlgData.disabled;
        m_cropMarksLayerOrder = g_dlgData.cropMarksLayerOrder;
        m_crossMarksLayerOrder = g_dlgData.crossMarksLayerOrder;
        m_barLength = g_dlgData.barLength;
        m_barStandard = g_dlgData.barStandard;
        m_barsOffset = g_dlgData.barsOffset;
        m_crossOffset = g_dlgData.crossOffset;
        m_docInfo = g_dlgData.docInfo;
        if (m_activePresetIndex >= 0 && m_activePresetIndex < (int)m_presets.size()) {
            m_presets[m_activePresetIndex].params.cropMarksLayerOrder = m_cropMarksLayerOrder;
            m_presets[m_activePresetIndex].params.crossMarksLayerOrder = m_crossMarksLayerOrder;
            m_presets[m_activePresetIndex].params.barLength = m_barLength;
            m_presets[m_activePresetIndex].params.barStandard = m_barStandard;
            m_presets[m_activePresetIndex].params.barsOffset = m_barsOffset;
            m_presets[m_activePresetIndex].params.crossOffset = m_crossOffset;
            m_presets[m_activePresetIndex].params.docInfo = m_docInfo;
        }
        Save();
    }

    m_dialogActive = false;
    return g_dlgData.saved;
}
#endif // _WIN32

bool ConfigManager::ExportSettingsToFile(PlatformWindowHandle parentHwnd, const std::string& filePath) {
    std::string path = filePath;
#ifdef _WIN32
    if (path.empty()) {
        char szFile[MAX_PATH] = "CropMarksAI_Settings.json";
        OPENFILENAMEA ofn = { 0 };
        ofn.lStructSize = sizeof(ofn);
        ofn.hwndOwner = parentHwnd;
        ofn.lpstrFilter = "JSON Files (*.json)\0*.json\0All Files (*.*)\0*.*\0";
        ofn.lpstrFile = szFile;
        ofn.nMaxFile = sizeof(szFile);
        ofn.lpstrTitle = "Export CropMarksAI Settings & Presets";
        ofn.Flags = OFN_OVERWRITEPROMPT | OFN_PATHMUSTEXIST;
        ofn.lpstrDefExt = "json";
        if (!GetSaveFileNameA(&ofn)) {
            return false;
        }
        path = szFile;
    }
#else
    (void)parentHwnd;
    if (path.empty()) return false;
#endif

    // Save current active preset state to disk first
    SavePresetsToJson();
    Save();

    std::string jsonPath = GetPresetsJsonPath();
    std::ifstream srcFile(jsonPath);
    if (!srcFile.is_open()) return false;
    std::string presetsJson((std::istreambuf_iterator<char>(srcFile)), std::istreambuf_iterator<char>());
    srcFile.close();

    std::ofstream out(path);
    if (!out.is_open()) {
#ifdef _WIN32
        if (parentHwnd) MessageBoxA(parentHwnd, "Failed to create destination file for export.", "CropMarksAI Export", MB_OK | MB_ICONERROR);
#endif
        return false;
    }

    out << "{\n";
    out << "  \"version\": \"1.32\",\n";
    out << "  \"generator\": \"CropMarksAI Prepress Plugin\",\n";
    out << "  \"activePresetIndex\": " << m_activePresetIndex << ",\n";
    out << "  \"hotkeys\": {\n";
    out << "    \"openUiVk\": " << m_openUiHotkey.vkCode << ",\n";
    out << "    \"openUiMod\": " << m_openUiHotkey.modifiers << ",\n";
    out << "    \"quickApplyVk\": " << m_quickApplyHotkey.vkCode << ",\n";
    out << "    \"quickApplyMod\": " << m_quickApplyHotkey.modifiers << ",\n";
    out << "    \"gridCloneMod\": " << m_gridCloneModifiers << ",\n";
    out << "    \"autoImposeVk\": " << m_autoImposeHotkey.vkCode << ",\n";
    out << "    \"autoImposeMod\": " << m_autoImposeHotkey.modifiers << ",\n";
    out << "    \"fullFillVk\": " << m_fullFillHotkey.vkCode << ",\n";
    out << "    \"fullFillMod\": " << m_fullFillHotkey.modifiers << ",\n";
    out << "    \"autoImposeNoRotVk\": " << m_autoImposeNoRotHotkey.vkCode << ",\n";
    out << "    \"autoImposeNoRotMod\": " << m_autoImposeNoRotHotkey.modifiers << ",\n";
    out << "    \"autoImposeMarginMm\": " << m_autoImposeMarginMm << ",\n";
    out << "    \"autoImposeGroupCenter\": " << (m_autoImposeGroupCenter ? "true" : "false") << ",\n";
    out << "    \"autoImposeAutoRotate\": " << (m_autoImposeAutoRotate ? "true" : "false") << "\n";
    out << "  },\n";
    out << "  \"prepress\": {\n";
    out << "    \"barsOffset\": " << m_barsOffset << ",\n";
    out << "    \"crossOffset\": " << m_crossOffset << ",\n";
    out << "    \"barRepeatGap\": " << m_barRepeatGap << ",\n";
    out << "    \"layerMode\": " << m_layerMode << ",\n";
    out << "    \"layerName\": \"" << m_layerName << "\",\n";
    out << "    \"cropMarksLayerOrder\": " << m_cropMarksLayerOrder << ",\n";
    out << "    \"crossMarksLayerOrder\": " << m_crossMarksLayerOrder << ",\n";
    out << "    \"barLength\": " << m_barLength << ",\n";
    out << "    \"barStandard\": " << m_barStandard << ",\n";
    out << "    \"barMode\": " << m_barMode << ",\n";
    out << "    \"patchWidth\": " << m_patchWidth << ",\n";
    out << "    \"patchHeight\": " << m_patchHeight << ",\n";
    out << "    \"barCyan\": " << (m_barCyan ? "true" : "false") << ",\n";
    out << "    \"barMagenta\": " << (m_barMagenta ? "true" : "false") << ",\n";
    out << "    \"barYellow\": " << (m_barYellow ? "true" : "false") << ",\n";
    out << "    \"barBlack\": " << (m_barBlack ? "true" : "false") << ",\n";
    out << "    \"regCircleDiam\": " << m_regCircleDiam << ",\n";
    out << "    \"regCrossLength\": " << m_regCrossLength << ",\n";
    out << "    \"regStrokeWidth\": " << m_regStrokeWidth << ",\n";
    out << "    \"regStrokeUnits\": " << m_regStrokeUnits << ",\n";
    out << "    \"regOffsetHor\": " << m_regOffsetHor << ",\n";
    out << "    \"regOffsetVer\": " << m_regOffsetVer << ",\n";
    out << "    \"regPositions\": " << m_regPositions << ",\n";
    out << "    \"regWhiteUnderlay\": " << (m_regWhiteUnderlay ? "true" : "false") << ",\n";
    out << "    \"docInfo\": " << (m_docInfo ? "true" : "false") << ",\n";
    out << "    \"docInfoTranslit\": " << (m_docInfoTranslit ? "true" : "false") << ",\n";
    out << "    \"docInfoWithBars\": " << (m_docInfoWithBars ? "true" : "false") << "\n";
    out << "  },\n";

    // Embed the presets array
    size_t presetsPos = presetsJson.find("\"presets\"");
    if (presetsPos != std::string::npos) {
        size_t closeBrace = presetsJson.rfind("}");
        if (closeBrace != std::string::npos && closeBrace > presetsPos) {
            std::string sub = presetsJson.substr(presetsPos, closeBrace - presetsPos);
            out << "  " << sub << "\n";
        } else {
            out << "  \"presets\": []\n";
        }
    } else {
        out << "  \"presets\": []\n";
    }
    out << "}\n";
    out.close();

#ifdef _WIN32
    if (parentHwnd) {
        std::string msg = "Settings and presets successfully exported to:\n" + path;
        MessageBoxA(parentHwnd, msg.c_str(), "CropMarksAI Export", MB_OK | MB_ICONINFORMATION);
    }
#endif
    return true;
}

bool ConfigManager::ImportSettingsFromFile(PlatformWindowHandle parentHwnd, const std::string& filePath) {
    std::string path = filePath;
#ifdef _WIN32
    if (path.empty()) {
        char szFile[MAX_PATH] = { 0 };
        OPENFILENAMEA ofn = { 0 };
        ofn.lStructSize = sizeof(ofn);
        ofn.hwndOwner = parentHwnd;
        ofn.lpstrFilter = "JSON Files (*.json)\0*.json\0All Files (*.*)\0*.*\0";
        ofn.lpstrFile = szFile;
        ofn.nMaxFile = sizeof(szFile);
        ofn.lpstrTitle = "Import CropMarksAI Settings & Presets";
        ofn.Flags = OFN_FILEMUSTEXIST | OFN_PATHMUSTEXIST;
        if (!GetOpenFileNameA(&ofn)) {
            return false;
        }
        path = szFile;
    }
#else
    (void)parentHwnd;
    if (path.empty()) return false;
#endif

    std::ifstream file(path);
    if (!file.is_open()) {
#ifdef _WIN32
        if (parentHwnd) MessageBoxA(parentHwnd, "Cannot open selected file for import.", "CropMarksAI Import", MB_OK | MB_ICONERROR);
#endif
        return false;
    }

    std::string content((std::istreambuf_iterator<char>(file)), std::istreambuf_iterator<char>());
    file.close();

    if (content.find("\"presets\"") == std::string::npos) {
#ifdef _WIN32
        if (parentHwnd) MessageBoxA(parentHwnd, "Invalid file format: 'presets' section not found.", "CropMarksAI Import", MB_OK | MB_ICONWARNING);
#endif
        return false;
    }

    std::string targetPresetsPath = GetPresetsJsonPath();
    std::ofstream out(targetPresetsPath);
    if (out.is_open()) {
        size_t pos = content.find("\"presets\"");
        if (pos != std::string::npos) {
            out << "{\n  " << content.substr(pos);
            if (content.rfind("}") == std::string::npos) out << "\n}\n";
        } else {
            out << content;
        }
        out.close();
    }

    LoadPresetsFromJson();

    auto getDouble = [&](const std::string& key, double defVal) -> double {
        size_t kp = content.find("\"" + key + "\"");
        if (kp == std::string::npos) return defVal;
        size_t colon = content.find(":", kp);
        if (colon == std::string::npos) return defVal;
        try { return std::stod(content.substr(colon + 1)); } catch (...) { return defVal; }
    };
    auto getInt = [&](const std::string& key, int defVal) -> int {
        size_t kp = content.find("\"" + key + "\"");
        if (kp == std::string::npos) return defVal;
        size_t colon = content.find(":", kp);
        if (colon == std::string::npos) return defVal;
        try { return std::stoi(content.substr(colon + 1)); } catch (...) { return defVal; }
    };
    auto getBool = [&](const std::string& key, bool defVal) -> bool {
        size_t kp = content.find("\"" + key + "\"");
        if (kp == std::string::npos) return defVal;
        size_t colon = content.find(":", kp);
        if (colon == std::string::npos) return defVal;
        std::string sub = content.substr(colon + 1, 10);
        if (sub.find("true") != std::string::npos) return true;
        if (sub.find("false") != std::string::npos) return false;
        return defVal;
    };
    auto getString = [&](const std::string& key, const std::string& defVal) -> std::string {
        size_t kp = content.find("\"" + key + "\"");
        if (kp == std::string::npos) return defVal;
        size_t q1 = content.find("\"", kp + key.length() + 2);
        if (q1 == std::string::npos) return defVal;
        size_t q2 = content.find("\"", q1 + 1);
        if (q2 == std::string::npos) return defVal;
        return content.substr(q1 + 1, q2 - q1 - 1);
    };

    m_barsOffset = getDouble("barsOffset", m_barsOffset);
    m_gridCloneModifiers = (UINT)getInt("gridCloneMod", (int)m_gridCloneModifiers);
    m_autoImposeHotkey.vkCode = (UINT)getInt("autoImposeVk", (int)m_autoImposeHotkey.vkCode);
    m_autoImposeHotkey.modifiers = (UINT)getInt("autoImposeMod", (int)m_autoImposeHotkey.modifiers);
    m_fullFillHotkey.vkCode = (UINT)getInt("fullFillVk", (int)m_fullFillHotkey.vkCode);
    m_fullFillHotkey.modifiers = (UINT)getInt("fullFillMod", (int)m_fullFillHotkey.modifiers);
    m_autoImposeNoRotHotkey.vkCode = (UINT)getInt("autoImposeNoRotVk", (int)m_autoImposeNoRotHotkey.vkCode);
    m_autoImposeNoRotHotkey.modifiers = (UINT)getInt("autoImposeNoRotMod", (int)m_autoImposeNoRotHotkey.modifiers);
    m_autoImposeMarginMm = getDouble("autoImposeMarginMm", m_autoImposeMarginMm);
    m_autoImposeGroupCenter = getBool("autoImposeGroupCenter", m_autoImposeGroupCenter);
    m_autoImposeAutoRotate = getBool("autoImposeAutoRotate", m_autoImposeAutoRotate);
    m_crossOffset = getDouble("crossOffset", m_crossOffset);
    m_barRepeatGap = getDouble("barRepeatGap", m_barRepeatGap);
    m_layerMode = getInt("layerMode", m_layerMode);
    m_layerName = getString("layerName", m_layerName);
    m_cropMarksLayerOrder = getInt("cropMarksLayerOrder", m_cropMarksLayerOrder);
    m_crossMarksLayerOrder = getInt("crossMarksLayerOrder", m_crossMarksLayerOrder);
    m_barLength = getInt("barLength", m_barLength);
    m_barStandard = getInt("barStandard", m_barStandard);
    m_barMode = getInt("barMode", m_barMode);
    m_patchWidth = getDouble("patchWidth", m_patchWidth);
    m_patchHeight = getDouble("patchHeight", m_patchHeight);
    m_barCyan = getBool("barCyan", m_barCyan);
    m_barMagenta = getBool("barMagenta", m_barMagenta);
    m_barYellow = getBool("barYellow", m_barYellow);
    m_barBlack = getBool("barBlack", m_barBlack);
    m_regCircleDiam = getDouble("regCircleDiam", m_regCircleDiam);
    m_regCrossLength = getDouble("regCrossLength", m_regCrossLength);
    m_regStrokeWidth = getDouble("regStrokeWidth", m_regStrokeWidth);
    m_regStrokeUnits = getInt("regStrokeUnits", m_regStrokeUnits);
    m_regOffsetHor = getDouble("regOffsetHor", m_regOffsetHor);
    m_regOffsetVer = getDouble("regOffsetVer", m_regOffsetVer);
    m_regPositions = getInt("regPositions", m_regPositions);
    m_regWhiteUnderlay = getBool("regWhiteUnderlay", m_regWhiteUnderlay);
    m_docInfo = getBool("docInfo", m_docInfo);
    m_docInfoTranslit = getBool("docInfoTranslit", m_docInfoTranslit);
    m_docInfoWithBars = getBool("docInfoWithBars", m_docInfoWithBars);

    m_activePresetIndex = getInt("activePresetIndex", m_activePresetIndex);
    if (m_activePresetIndex < 0 || m_activePresetIndex >= 8) m_activePresetIndex = 0;

    Save();

#ifdef _WIN32
    if (parentHwnd) {
        std::string msg = "Settings and presets successfully imported from:\n" + path;
        MessageBoxA(parentHwnd, msg.c_str(), "CropMarksAI Import", MB_OK | MB_ICONINFORMATION);
    }
#endif
    return true;
}
