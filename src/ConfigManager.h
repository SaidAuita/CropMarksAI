#pragma once

#ifndef CONFIG_MANAGER_H
#define CONFIG_MANAGER_H

#ifdef _WIN32
#include <windows.h>
using PlatformWindowHandle = HWND;
#else
#include <cstdint>
using UINT = uint32_t;
using PlatformWindowHandle = void*;

#ifndef MOD_ALT
#define MOD_ALT     0x0001
#define MOD_CONTROL 0x0002
#define MOD_SHIFT   0x0004
#endif

#ifndef VK_F1
#define VK_PRIOR    0x21
#define VK_NEXT     0x22
#define VK_END      0x23
#define VK_HOME     0x24
#define VK_INSERT   0x2D
#define VK_DELETE   0x2E
#define VK_F1       0x70
#define VK_F2       0x71
#define VK_F3       0x72
#define VK_F4       0x73
#define VK_F5       0x74
#define VK_F6       0x75
#define VK_F7       0x76
#define VK_F8       0x77
#define VK_F9       0x78
#define VK_F10      0x79
#define VK_F11      0x7A
#define VK_F12      0x7B
#endif
#endif

#include <string>
#include <vector>
#include "CropMarkEngine.h"

struct HotkeyConfig {
    UINT vkCode;     // Virtual Key Code (e.g. VK_F4, 'M', VK_INSERT)
    UINT modifiers;  // Bitmask: 0 = None, 1 = Ctrl, 2 = Alt, 4 = Shift
};

class ConfigManager {
public:
    static ConfigManager& GetInstance();

    void Load();
    void Save();

    HotkeyConfig GetOpenUiHotkey() const { return m_openUiHotkey; }
    HotkeyConfig GetQuickApplyHotkey() const { return m_quickApplyHotkey; }
    HotkeyConfig GetAutoImposeHotkey() const { return m_autoImposeHotkey; }
    HotkeyConfig GetFullFillHotkey() const { return m_fullFillHotkey; }
    HotkeyConfig GetAutoImposeNoRotHotkey() const { return m_autoImposeNoRotHotkey; }
    UINT GetGridCloneModifiers() const { return m_gridCloneModifiers; }
    double GetAutoImposeMarginMm() const { return m_autoImposeMarginMm; }
    bool GetAutoImposeGroupCenter() const { return m_autoImposeGroupCenter; }
    bool GetAutoImposeAutoRotate() const { return m_autoImposeAutoRotate; }
    bool IsPluginDisabled() const { return m_disabled; }
    int GetActivePresetIndex() const { return m_activePresetIndex; }

    void SetOpenUiHotkey(const HotkeyConfig& hk) { m_openUiHotkey = hk; }
    void SetQuickApplyHotkey(const HotkeyConfig& hk) { m_quickApplyHotkey = hk; }
    void SetAutoImposeHotkey(const HotkeyConfig& hk) { m_autoImposeHotkey = hk; }
    void SetFullFillHotkey(const HotkeyConfig& hk) { m_fullFillHotkey = hk; }
    void SetAutoImposeNoRotHotkey(const HotkeyConfig& hk) { m_autoImposeNoRotHotkey = hk; }
    void SetGridCloneModifiers(UINT mod) { m_gridCloneModifiers = mod; }
    void SetAutoImposeMarginMm(double mm) { m_autoImposeMarginMm = mm; }
    void SetAutoImposeGroupCenter(bool val) { m_autoImposeGroupCenter = val; }
    void SetAutoImposeAutoRotate(bool val) { m_autoImposeAutoRotate = val; }
    void SetPluginDisabled(bool disabled) { m_disabled = disabled; }
    void SetActivePresetIndex(int idx);

    std::string GetHotkeyDisplayString(const HotkeyConfig& hk);
    bool MatchHotkey(const HotkeyConfig& hk, UINT vkCode, UINT currentModifiers);

    // Presets (8 slots)
    const std::vector<PresetItem>& GetPresets() const { return m_presets; }
    PresetItem GetPreset(int index) const;
    void SetPreset(int index, const PresetItem& p);
    CropMarkParams GetActiveParams() const;
    void SetActiveParams(const CropMarkParams& params);

    // Prepress general settings
    int GetCropMarksLayerOrder() const { return m_cropMarksLayerOrder; }
    int GetCrossMarksLayerOrder() const { return m_crossMarksLayerOrder; }
    int GetBarLength() const { return m_barLength; }
    int GetBarStandard() const { return m_barStandard; }
    double GetBarsOffset() const { return m_barsOffset; }
    double GetCrossOffset() const { return m_crossOffset; }
    double GetBarRepeatGap() const { return m_barRepeatGap; }
    int GetLayerMode() const { return m_layerMode; }
    std::string GetLayerName() const { return m_layerName; }
    bool GetDocInfo() const { return m_docInfo; }
    bool GetDocInfoTranslit() const { return m_docInfoTranslit; }
    bool GetDocInfoWithBars() const { return m_docInfoWithBars; }

    void SetCropMarksLayerOrder(int order) { m_cropMarksLayerOrder = order; }
    void SetCrossMarksLayerOrder(int order) { m_crossMarksLayerOrder = order; }
    void SetBarLength(int length) { m_barLength = length; }
    void SetBarStandard(int std) { m_barStandard = std; }
    void SetBarsOffset(double off) { m_barsOffset = off; }
    void SetCrossOffset(double off) { m_crossOffset = off; }
    void SetBarRepeatGap(double gap) { m_barRepeatGap = gap; }
    void SetLayerMode(int mode) { m_layerMode = mode; }
    void SetLayerName(const std::string& name) { m_layerName = name; }
    void SetDocInfo(bool enabled) { m_docInfo = enabled; }
    void SetDocInfoTranslit(bool enabled) { m_docInfoTranslit = enabled; }
    void SetDocInfoWithBars(bool enabled) { m_docInfoWithBars = enabled; }

    // Color Bars Advanced Settings
    int GetBarMode() const { return m_barMode; }
    void SetBarMode(int mode) { m_barMode = mode; }

    double GetPatchWidth() const { return m_patchWidth; }
    void SetPatchWidth(double w) { m_patchWidth = w; }

    double GetPatchHeight() const { return m_patchHeight; }
    void SetPatchHeight(double h) { m_patchHeight = h; }

    bool GetBarCyan() const { return m_barCyan; }
    void SetBarCyan(bool val) { m_barCyan = val; }

    bool GetBarMagenta() const { return m_barMagenta; }
    void SetBarMagenta(bool val) { m_barMagenta = val; }

    bool GetBarYellow() const { return m_barYellow; }
    void SetBarYellow(bool val) { m_barYellow = val; }

    bool GetBarBlack() const { return m_barBlack; }
    void SetBarBlack(bool val) { m_barBlack = val; }

    // Registration Marks Advanced Settings (Anosov model)
    double GetRegCircleDiam() const { return m_regCircleDiam; }
    void SetRegCircleDiam(double val) { m_regCircleDiam = val; }

    double GetRegCrossLength() const { return m_regCrossLength; }
    void SetRegCrossLength(double val) { m_regCrossLength = val; }

    double GetRegStrokeWidth() const { return m_regStrokeWidth; }
    void SetRegStrokeWidth(double val) { m_regStrokeWidth = val; }

    int GetRegStrokeUnits() const { return m_regStrokeUnits; }
    void SetRegStrokeUnits(int val) { m_regStrokeUnits = val; }

    double GetRegOffsetHor() const { return m_regOffsetHor; }
    void SetRegOffsetHor(double val) { m_regOffsetHor = val; }

    double GetRegOffsetVer() const { return m_regOffsetVer; }
    void SetRegOffsetVer(double val) { m_regOffsetVer = val; }

    int GetRegPositions() const { return m_regPositions; }
    void SetRegPositions(int val) { m_regPositions = val; }

    bool GetRegWhiteUnderlay() const { return m_regWhiteUnderlay; }
    void SetRegWhiteUnderlay(bool val) { m_regWhiteUnderlay = val; }

    // Document Spots
    const std::vector<DocumentSpotColor>& GetDocumentSpots() const { return m_documentSpots; }
    std::vector<DocumentSpotColor>& GetDocumentSpots() { return m_documentSpots; }
    void SetDocumentSpots(const std::vector<DocumentSpotColor>& spots) { m_documentSpots = spots; }

    // Displays the modal Preferences / Hotkeys dialog
    bool ShowSettingsDialog(PlatformWindowHandle parentHwnd, float currentScale = 0.0f);
    bool IsDialogActive() const { return m_dialogActive; }
    void SetDialogActive(bool active) { m_dialogActive = active; }

    // Export & Import all settings and presets
    bool ExportSettingsToFile(PlatformWindowHandle parentHwnd = nullptr, const std::string& filePath = "");
    bool ImportSettingsFromFile(PlatformWindowHandle parentHwnd = nullptr, const std::string& filePath = "");

    std::string GetAppDataFolder() const;
    std::string GetIniPath() const;
    std::string GetPresetsJsonPath() const;

private:
    ConfigManager();
    ~ConfigManager() = default;
    ConfigManager(const ConfigManager&) = delete;
    ConfigManager& operator=(const ConfigManager&) = delete;

    void InitDefaultPresets();
    void LoadPresetsFromJson();
    void SavePresetsToJson();

    HotkeyConfig m_openUiHotkey;
    HotkeyConfig m_quickApplyHotkey;
    HotkeyConfig m_autoImposeHotkey;
    HotkeyConfig m_fullFillHotkey;
    HotkeyConfig m_autoImposeNoRotHotkey;
    UINT m_gridCloneModifiers = MOD_CONTROL | MOD_ALT;
    double m_autoImposeMarginMm = 20.0;
    bool m_autoImposeGroupCenter = true;
    bool m_autoImposeAutoRotate = true;
    bool m_disabled = false;
    int m_activePresetIndex = 0;
    bool m_dialogActive = false;

    // Prepress settings
    int m_cropMarksLayerOrder = kCropMarksAbovePatches;
    int m_crossMarksLayerOrder = kCrossMarksAbovePatches;
    int m_barLength = kColorBarShort;
    int m_barStandard = kStandardISO12647_2;
    double m_barsOffset = 0.0;
    double m_crossOffset = 0.0;
    double m_barRepeatGap = 0.0; // mm, default 0.0
    int m_layerMode = kLayerCurrent;
    std::string m_layerName = "";
    bool m_docInfo = false;
    bool m_docInfoTranslit = false;
    bool m_docInfoWithBars = true;

    // Color Bar Settings
    int m_barMode = kColorBar100Solids;
    double m_patchWidth = 5.0;  // mm
    double m_patchHeight = 5.0; // mm
    bool m_barCyan = true;
    bool m_barMagenta = true;
    bool m_barYellow = true;
    bool m_barBlack = true;

    // Registration Marks Settings
    double m_regCircleDiam = 4.0;   // mm
    double m_regCrossLength = 6.0;  // mm
    double m_regStrokeWidth = 0.10; // mm
    int m_regStrokeUnits = kUnitsMM;
    double m_regOffsetHor = 2.0;    // mm
    double m_regOffsetVer = 2.0;    // mm
    int m_regPositions = kRegPositionsCenters;
    bool m_regWhiteUnderlay = true;

    // Document Spots
    std::vector<DocumentSpotColor> m_documentSpots;

    std::vector<PresetItem> m_presets;
};

#endif // CONFIG_MANAGER_H
