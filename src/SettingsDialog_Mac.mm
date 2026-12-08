#ifdef __APPLE__

#import <Cocoa/Cocoa.h>
#include "ConfigManager.h"
#include "Suites.h"
#include <cstdio>
#include <cstdlib>

namespace {
    struct MacKeyEntry {
        UINT vk;
        const char* name;
    };

    static const MacKeyEntry kMacSupportedKeys[] = {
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

    struct MacModEntry {
        UINT mod;
        const char* name;
    };

    static const MacModEntry kMacSupportedMods[] = {
        { 0, "None" },
        { MOD_CONTROL, "Ctrl (^)" },
        { MOD_ALT, "Opt (\xE2\x8C\xA5)" },
        { MOD_SHIFT, "Shift (\xE2\x87\xA7)" },
        { MOD_CONTROL | MOD_SHIFT, "Ctrl + Shift" },
        { MOD_CONTROL | MOD_ALT, "Ctrl + Opt" },
        { MOD_ALT | MOD_SHIFT, "Opt + Shift" },
        { MOD_CONTROL | MOD_ALT | MOD_SHIFT, "Ctrl + Opt + Shift" }
    };

    static bool IsDarkUI() {
        if (sAIUITheme && sAIUITheme->IsUIThemeDark) {
            return sAIUITheme->IsUIThemeDark() != 0;
        }
        return true;
    }
}

@interface CropMarksFlippedDialogView : NSView
@end

@implementation CropMarksFlippedDialogView
- (BOOL)isFlipped {
    return YES;
}
@end

@interface CropMarksSettingsDialogTarget : NSObject {
@public
    NSWindow* window;
    BOOL saved;
    NSPopUpButton* modOpen;
    NSPopUpButton* keyOpen;
    NSPopUpButton* modQuick;
    NSPopUpButton* keyQuick;
    NSPopUpButton* modGrid;
    NSPopUpButton* modImpose;
    NSPopUpButton* keyImpose;
    NSPopUpButton* modFullFill;
    NSPopUpButton* keyFullFill;
    NSPopUpButton* modNoRot;
    NSPopUpButton* keyNoRot;
    NSTextField* edtMargin;
    NSButton* chkCenter;
    NSButton* chkRotate;
    NSPopUpButton* cmbLayerOrder;
    NSPopUpButton* cmbCrossOrder;
    NSPopUpButton* cmbBarLen;
    NSTextField* edtBarsOff;
    NSTextField* edtCrossOff;
    NSButton* chkDocInfo;
    NSButton* chkDisable;
}
- (void)onDefaults:(id)sender;
- (void)onSave:(id)sender;
- (void)onCancel:(id)sender;
@end

@implementation CropMarksSettingsDialogTarget

- (void)selectMod:(NSPopUpButton*)btn value:(UINT)mod {
    size_t count = sizeof(kMacSupportedMods) / sizeof(kMacSupportedMods[0]);
    for (size_t i = 0; i < count; ++i) {
        if (kMacSupportedMods[i].mod == mod) {
            [btn selectItemAtIndex:(NSInteger)i];
            return;
        }
    }
    [btn selectItemAtIndex:0];
}

- (void)selectKey:(NSPopUpButton*)btn value:(UINT)vk {
    size_t count = sizeof(kMacSupportedKeys) / sizeof(kMacSupportedKeys[0]);
    for (size_t i = 0; i < count; ++i) {
        if (kMacSupportedKeys[i].vk == vk) {
            [btn selectItemAtIndex:(NSInteger)i];
            return;
        }
    }
    [btn selectItemAtIndex:0];
}

- (void)onDefaults:(id)sender {
    (void)sender;
    [self selectMod:modOpen value:MOD_CONTROL];
    [self selectKey:keyOpen value:VK_F4];
    [self selectMod:modQuick value:(MOD_CONTROL | MOD_SHIFT)];
    [self selectKey:keyQuick value:VK_F4];
    [self selectMod:modGrid value:(MOD_CONTROL | MOD_ALT)];
    [self selectMod:modImpose value:MOD_ALT];
    [self selectKey:keyImpose value:VK_F5];
    [self selectMod:modFullFill value:MOD_ALT];
    [self selectKey:keyFullFill value:VK_F6];
    [self selectMod:modNoRot value:MOD_ALT];
    [self selectKey:keyNoRot value:VK_F7];
    [edtMargin setStringValue:@"20.0"];
    [chkCenter setState:NSControlStateValueOn];
    [chkRotate setState:NSControlStateValueOn];
    [cmbLayerOrder selectItemAtIndex:0];
    [cmbCrossOrder selectItemAtIndex:0];
    [cmbBarLen selectItemAtIndex:0];
    [edtBarsOff setStringValue:@"0.00"];
    [edtCrossOff setStringValue:@"0.00"];
    [chkDocInfo setState:NSControlStateValueOff];
    [chkDisable setState:NSControlStateValueOff];
}

- (void)onSave:(id)sender {
    (void)sender;
    saved = YES;
    [NSApp stopModalWithCode:NSModalResponseOK];
    [window orderOut:nil];
}

- (void)onCancel:(id)sender {
    (void)sender;
    saved = NO;
    [NSApp stopModalWithCode:NSModalResponseCancel];
    [window orderOut:nil];
}

@end

bool ConfigManager::ShowSettingsDialog(PlatformWindowHandle parentHwnd, float currentScale) {
    (void)parentHwnd;
    (void)currentScale;
    @autoreleasepool {
        SetDialogActive(true);

        CGFloat W = 400.0;
        CGFloat H = 560.0;
        NSRect frame = NSMakeRect(0, 0, W, H);
        NSWindowStyleMask style = NSWindowStyleMaskTitled | NSWindowStyleMaskClosable;
        NSWindow* win = [[NSWindow alloc] initWithContentRect:frame
                                                    styleMask:style
                                                      backing:NSBackingStoreBuffered
                                                        defer:NO];
        [win setTitle:@"CropMarksAI - Settings & Hotkeys"];
        [win setReleasedWhenClosed:NO];
        bool isDark = IsDarkUI();
        NSColor* dlgBg = isDark
            ? [NSColor colorWithSRGBRed:0.196 green:0.196 blue:0.196 alpha:1.0]
            : [NSColor colorWithSRGBRed:0.941 green:0.941 blue:0.941 alpha:1.0];
        if (sAIUITheme && sAIUITheme->GetUIThemeColor) {
            AIUIThemeColor tc = { 0, 0, 0, 1 };
            if (sAIUITheme->GetUIThemeColor(kAIUIThemeSelectorPanel, kAIUIComponentColorBackground, tc) == kNoErr) {
                double lum = 0.299 * tc.red + 0.587 * tc.green + 0.114 * tc.blue;
                isDark = (lum < 0.50);
                dlgBg = [NSColor colorWithSRGBRed:tc.red green:tc.green blue:tc.blue alpha:1.0];
            }
        }
        [win setBackgroundColor:dlgBg];
        if (@available(macOS 10.14, *)) {
            win.appearance = [NSAppearance appearanceNamed:(isDark ? NSAppearanceNameDarkAqua : NSAppearanceNameAqua)];
        }

        CropMarksFlippedDialogView* content = [[[CropMarksFlippedDialogView alloc] initWithFrame:frame] autorelease];
        [win setContentView:content];

        CropMarksSettingsDialogTarget* target = [[[CropMarksSettingsDialogTarget alloc] init] autorelease];
        target->window = win;
        target->saved = NO;

        NSFont* regularFont = [NSFont systemFontOfSize:11.5];
        NSFont* boldFont = [NSFont boldSystemFontOfSize:11.5];
        NSFont* smallFont = [NSFont systemFontOfSize:10.5];

        auto addLabel = [&](NSString* text, CGFloat x, CGFloat y, CGFloat w, CGFloat h, NSFont* font) {
            NSTextField* lbl = [[[NSTextField alloc] initWithFrame:NSMakeRect(x, y, w, h)] autorelease];
            [lbl setStringValue:text];
            [lbl setBezeled:NO];
            [lbl setDrawsBackground:NO];
            [lbl setEditable:NO];
            [lbl setSelectable:NO];
            [lbl setFont:font];
            [content addSubview:lbl];
            return lbl;
        };

        auto addEdit = [&](NSString* val, CGFloat x, CGFloat y, CGFloat w, CGFloat h) {
            NSTextField* ed = [[[NSTextField alloc] initWithFrame:NSMakeRect(x, y, w, h)] autorelease];
            [ed setStringValue:val];
            [ed setFont:regularFont];
            [content addSubview:ed];
            return ed;
        };

        auto addCheck = [&](NSString* title, BOOL checked, CGFloat x, CGFloat y, CGFloat w, CGFloat h) {
            NSButton* btn = [[[NSButton alloc] initWithFrame:NSMakeRect(x, y, w, h)] autorelease];
            [btn setButtonType:NSButtonTypeSwitch];
            [btn setTitle:title];
            [btn setFont:regularFont];
            [btn setState:(checked ? NSControlStateValueOn : NSControlStateValueOff)];
            [content addSubview:btn];
            return btn;
        };

        auto addModCombo = [&](CGFloat x, CGFloat y, CGFloat w, BOOL forGrid) {
            NSPopUpButton* pop = [[[NSPopUpButton alloc] initWithFrame:NSMakeRect(x, y, w, 24) pullsDown:NO] autorelease];
            [pop setFont:regularFont];
            size_t count = sizeof(kMacSupportedMods) / sizeof(kMacSupportedMods[0]);
            for (size_t i = 0; i < count; ++i) {
                const char* nm = (forGrid && kMacSupportedMods[i].mod == 0) ? "Disabled" : kMacSupportedMods[i].name;
                [pop addItemWithTitle:[NSString stringWithUTF8String:nm]];
            }
            [content addSubview:pop];
            return pop;
        };

        auto addKeyCombo = [&](CGFloat x, CGFloat y, CGFloat w) {
            NSPopUpButton* pop = [[[NSPopUpButton alloc] initWithFrame:NSMakeRect(x, y, w, 24) pullsDown:NO] autorelease];
            [pop setFont:regularFont];
            size_t count = sizeof(kMacSupportedKeys) / sizeof(kMacSupportedKeys[0]);
            for (size_t i = 0; i < count; ++i) {
                [pop addItemWithTitle:[NSString stringWithUTF8String:kMacSupportedKeys[i].name]];
            }
            [content addSubview:pop];
            return pop;
        };

        CGFloat y = 14;
        addLabel(@"KEYBOARD SHORTCUTS & AUTO IMPOSE", 16, y, 360, 18, boldFont);
        y += 24;

        addLabel(@"1. Open / Toggle Panel:", 16, y + 3, 155, 18, regularFont);
        target->modOpen = addModCombo(175, y, 125, NO);
        target->keyOpen = addKeyCombo(306, y, 78);
        y += 28;

        addLabel(@"2. Quick Apply Preset:", 16, y + 3, 155, 18, regularFont);
        target->modQuick = addModCombo(175, y, 125, NO);
        target->keyQuick = addKeyCombo(306, y, 78);
        y += 28;

        addLabel(@"3. Grid Clone (+ 2 digits):", 16, y + 3, 155, 18, regularFont);
        target->modGrid = addModCombo(175, y, 209, YES);
        y += 28;

        addLabel(@"4. Auto Impose + Marks:", 16, y + 3, 155, 18, regularFont);
        target->modImpose = addModCombo(175, y, 125, NO);
        target->keyImpose = addKeyCombo(306, y, 78);
        y += 28;

        addLabel(@"5. Full Fill + Marks:", 16, y + 3, 155, 18, regularFont);
        target->modFullFill = addModCombo(175, y, 125, NO);
        target->keyFullFill = addKeyCombo(306, y, 78);
        y += 28;

        addLabel(@"6. Auto Impose NoRotate:", 16, y + 3, 155, 18, regularFont);
        target->modNoRot = addModCombo(175, y, 125, NO);
        target->keyNoRot = addKeyCombo(306, y, 78);
        y += 30;

        addLabel(@"Safe margin total (mm):", 16, y + 3, 155, 18, regularFont);
        target->edtMargin = addEdit([NSString stringWithFormat:@"%.1f", m_autoImposeMarginMm], 175, y, 70, 22);
        y += 26;

        target->chkCenter = addCheck(@"Auto Impose: group all & center on artboard", m_autoImposeGroupCenter, 16, y, 360, 20);
        y += 22;
        target->chkRotate = addCheck(@"Auto Impose: auto-rotate 90 deg for max fit", m_autoImposeAutoRotate, 16, y, 360, 20);
        y += 22;

        addLabel(@"Hint: Grid Clone = modifier + 2 digits (cols, rows), e.g. Ctrl+Opt 3 5.", 16, y, 368, 16, smallFont);
        y += 26;

        addLabel(@"PREPRESS ELEMENTS & STANDARDS", 16, y, 360, 18, boldFont);
        y += 22;

        addLabel(@"Crop marks:", 16, y + 3, 140, 18, regularFont);
        target->cmbLayerOrder = [[[NSPopUpButton alloc] initWithFrame:NSMakeRect(175, y, 209, 24) pullsDown:NO] autorelease];
        [target->cmbLayerOrder setFont:regularFont];
        [target->cmbLayerOrder addItemWithTitle:@"Above color bars"];
        [target->cmbLayerOrder addItemWithTitle:@"Below color bars"];
        [target->cmbLayerOrder selectItemAtIndex:(m_cropMarksLayerOrder == kCropMarksBelowPatches ? 1 : 0)];
        [content addSubview:target->cmbLayerOrder];
        y += 28;

        addLabel(@"Registration marks:", 16, y + 3, 140, 18, regularFont);
        target->cmbCrossOrder = [[[NSPopUpButton alloc] initWithFrame:NSMakeRect(175, y, 209, 24) pullsDown:NO] autorelease];
        [target->cmbCrossOrder setFont:regularFont];
        [target->cmbCrossOrder addItemWithTitle:@"Above color bars"];
        [target->cmbCrossOrder addItemWithTitle:@"Below color bars"];
        [target->cmbCrossOrder selectItemAtIndex:(m_crossMarksLayerOrder == kCrossMarksBelowPatches ? 1 : 0)];
        [content addSubview:target->cmbCrossOrder];
        y += 28;

        addLabel(@"Scale type:", 16, y + 3, 140, 18, regularFont);
        target->cmbBarLen = [[[NSPopUpButton alloc] initWithFrame:NSMakeRect(175, y, 209, 24) pullsDown:NO] autorelease];
        [target->cmbBarLen setFont:regularFont];
        [target->cmbBarLen addItemWithTitle:@"Short"];
        [target->cmbBarLen addItemWithTitle:@"Long"];
        [target->cmbBarLen selectItemAtIndex:(m_barLength == kColorBarLong ? 1 : 0)];
        [content addSubview:target->cmbBarLen];
        y += 28;

        addLabel(@"Bars offset (mm):", 16, y + 3, 115, 18, regularFont);
        target->edtBarsOff = addEdit([NSString stringWithFormat:@"%.2f", m_barsOffset], 132, y, 56, 22);
        addLabel(@"Cross offset:", 200, y + 3, 90, 18, regularFont);
        target->edtCrossOff = addEdit([NSString stringWithFormat:@"%.2f", m_crossOffset], 294, y, 56, 22);
        y += 26;

        target->chkDocInfo = addCheck(@"Document info (Name, Date, Time - 5pt above bar)", m_docInfo, 16, y, 368, 20);
        y += 22;
        target->chkDisable = addCheck(@"Disable plugin (disable all hotkeys)", m_disabled, 16, y, 368, 20);
        y += 30;

        NSButton* btnDefaults = [[[NSButton alloc] initWithFrame:NSMakeRect(16, H - 40, 90, 28)] autorelease];
        [btnDefaults setTitle:@"Defaults"];
        [btnDefaults setBezelStyle:NSBezelStyleRounded];
        [btnDefaults setTarget:target];
        [btnDefaults setAction:@selector(onDefaults:)];
        [content addSubview:btnDefaults];

        NSButton* btnCancel = [[[NSButton alloc] initWithFrame:NSMakeRect(W - 188, H - 40, 82, 28)] autorelease];
        [btnCancel setTitle:@"Cancel"];
        [btnCancel setBezelStyle:NSBezelStyleRounded];
        [btnCancel setKeyEquivalent:@"\x1b"];
        [btnCancel setTarget:target];
        [btnCancel setAction:@selector(onCancel:)];
        [content addSubview:btnCancel];

        NSButton* btnSave = [[[NSButton alloc] initWithFrame:NSMakeRect(W - 98, H - 40, 82, 28)] autorelease];
        [btnSave setTitle:@"Save"];
        [btnSave setBezelStyle:NSBezelStyleRounded];
        [btnSave setKeyEquivalent:@"\r"];
        [btnSave setTarget:target];
        [btnSave setAction:@selector(onSave:)];
        [content addSubview:btnSave];

        // Populate current values
        [target selectMod:target->modOpen value:m_openUiHotkey.modifiers];
        [target selectKey:target->keyOpen value:m_openUiHotkey.vkCode];
        [target selectMod:target->modQuick value:m_quickApplyHotkey.modifiers];
        [target selectKey:target->keyQuick value:m_quickApplyHotkey.vkCode];
        [target selectMod:target->modGrid value:m_gridCloneModifiers];
        [target selectMod:target->modImpose value:m_autoImposeHotkey.modifiers];
        [target selectKey:target->keyImpose value:m_autoImposeHotkey.vkCode];
        [target selectMod:target->modFullFill value:m_fullFillHotkey.modifiers];
        [target selectKey:target->keyFullFill value:m_fullFillHotkey.vkCode];
        [target selectMod:target->modNoRot value:m_autoImposeNoRotHotkey.modifiers];
        [target selectKey:target->keyNoRot value:m_autoImposeNoRotHotkey.vkCode];

        [win center];
        [NSApp runModalForWindow:win];

        bool didSave = (target->saved == YES);
        if (didSave) {
            auto readMod = [](NSPopUpButton* b) -> UINT {
                NSInteger idx = [b indexOfSelectedItem];
                size_t cnt = sizeof(kMacSupportedMods) / sizeof(kMacSupportedMods[0]);
                if (idx >= 0 && (size_t)idx < cnt) return kMacSupportedMods[idx].mod;
                return 0;
            };
            auto readKey = [](NSPopUpButton* b) -> UINT {
                NSInteger idx = [b indexOfSelectedItem];
                size_t cnt = sizeof(kMacSupportedKeys) / sizeof(kMacSupportedKeys[0]);
                if (idx >= 0 && (size_t)idx < cnt) return kMacSupportedKeys[idx].vk;
                return VK_F4;
            };
            auto readDouble = [](NSTextField* ed, double defVal) -> double {
                NSString* s = [[ed stringValue] stringByReplacingOccurrencesOfString:@"," withString:@"."];
                if ([s length] == 0) return defVal;
                return [s doubleValue];
            };

            m_openUiHotkey = { readKey(target->keyOpen), readMod(target->modOpen) };
            m_quickApplyHotkey = { readKey(target->keyQuick), readMod(target->modQuick) };
            m_gridCloneModifiers = readMod(target->modGrid);
            m_autoImposeHotkey = { readKey(target->keyImpose), readMod(target->modImpose) };
            m_fullFillHotkey = { readKey(target->keyFullFill), readMod(target->modFullFill) };
            m_autoImposeNoRotHotkey = { readKey(target->keyNoRot), readMod(target->modNoRot) };

            m_autoImposeMarginMm = readDouble(target->edtMargin, 20.0);
            if (m_autoImposeMarginMm < 0.0) m_autoImposeMarginMm = 0.0;
            m_autoImposeGroupCenter = ([target->chkCenter state] == NSControlStateValueOn);
            m_autoImposeAutoRotate = ([target->chkRotate state] == NSControlStateValueOn);
            m_disabled = ([target->chkDisable state] == NSControlStateValueOn);

            m_cropMarksLayerOrder = ([target->cmbLayerOrder indexOfSelectedItem] == 1) ? kCropMarksBelowPatches : kCropMarksAbovePatches;
            m_crossMarksLayerOrder = ([target->cmbCrossOrder indexOfSelectedItem] == 1) ? kCrossMarksBelowPatches : kCrossMarksAbovePatches;
            m_barLength = ([target->cmbBarLen indexOfSelectedItem] == 1) ? kColorBarLong : kColorBarShort;
            m_barsOffset = readDouble(target->edtBarsOff, 0.0);
            m_crossOffset = readDouble(target->edtCrossOff, 0.0);
            m_docInfo = ([target->chkDocInfo state] == NSControlStateValueOn);

            if (m_activePresetIndex >= 0 && m_activePresetIndex < (int)m_presets.size()) {
                m_presets[m_activePresetIndex].params.cropMarksLayerOrder = m_cropMarksLayerOrder;
                m_presets[m_activePresetIndex].params.crossMarksLayerOrder = m_crossMarksLayerOrder;
                m_presets[m_activePresetIndex].params.barLength = m_barLength;
                m_presets[m_activePresetIndex].params.barsOffset = m_barsOffset;
                m_presets[m_activePresetIndex].params.crossOffset = m_crossOffset;
                m_presets[m_activePresetIndex].params.docInfo = m_docInfo;
            }
            Save();
        }

        [win close];
        [win release];
        SetDialogActive(false);
        return didSave;
    }
}

#endif // __APPLE__
