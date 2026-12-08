#ifdef __APPLE__

#import <Cocoa/Cocoa.h>
#include "MakeCropMarksAIPlugin.h"
#include <cstdio>
#include <cmath>
#include <cstring>
#include <strings.h>
#include <chrono>

bool MakeCropMarksAIPlugin::s_isPopulatingSpots = false;

namespace {

    static AIMenuItemHandle g_hMenuAutoImpose = nullptr;
    static AIMenuItemHandle g_hMenuFullFill   = nullptr;
    static id               g_localKeyMonitor = nil;

    // Grid Clone 2-digit sequence state
    static int  g_macGridCols = 0;
    static auto g_macGridFirstDigitTime = std::chrono::steady_clock::now();

    static bool IsIllustratorDarkUI() {
        if (sAIUITheme && sAIUITheme->IsUIThemeDark) {
            return sAIUITheme->IsUIThemeDark() != 0;
        }
        return true;
    }

    static std::string FormatTrimmedDouble(double val) {
        char buf[32];
        std::snprintf(buf, sizeof(buf), "%.2f", val);
        char* dot = std::strchr(buf, '.');
        if (dot) {
            char* end = buf + std::strlen(buf) - 1;
            while (end > dot && *end == '0') *end-- = '\0';
            if (end == dot) *end = '\0';
        }
        return std::string(buf);
    }

    static double ParseEditDouble(NSTextField* field, double defVal) {
        if (!field) return defVal;
        NSString* raw = [[field stringValue] stringByReplacingOccurrencesOfString:@"," withString:@"."];
        if (!raw || [raw length] == 0) return defVal;
        const char* utf8 = [raw UTF8String];
        if (!utf8 || !*utf8) return defVal;
        char* endPtr = nullptr;
        double val = std::strtod(utf8, &endPtr);
        if (endPtr == utf8) return defVal;
        return val;
    }

    // Hardware ANSI keyCode + Unicode FunctionKey fallback -> cross-platform VK_*
    static UINT MacEventToVK(NSEvent* event, int* outDigit1to9 = nullptr) {
        if (outDigit1to9) *outDigit1to9 = 0;
        unsigned short kc = [event keyCode];

        switch (kc) {
            // Function keys
            case 122: return VK_F1;
            case 120: return VK_F2;
            case 99:  return VK_F3;
            case 118: return VK_F4;
            case 96:  return VK_F5;
            case 97:  return VK_F6;
            case 98:  return VK_F7;
            case 100: return VK_F8;
            case 101: return VK_F9;
            case 109: return VK_F10;
            case 103: return VK_F11;
            case 111: return VK_F12;

            // Navigation keys
            case 114: return VK_INSERT;
            case 117: return VK_DELETE;
            case 115: return VK_HOME;
            case 119: return VK_END;
            case 116: return VK_PRIOR;
            case 121: return VK_NEXT;

            // Top-row digits
            case 29: return '0';
            case 18: if (outDigit1to9) *outDigit1to9 = 1; return '1';
            case 19: if (outDigit1to9) *outDigit1to9 = 2; return '2';
            case 20: if (outDigit1to9) *outDigit1to9 = 3; return '3';
            case 21: if (outDigit1to9) *outDigit1to9 = 4; return '4';
            case 23: if (outDigit1to9) *outDigit1to9 = 5; return '5';
            case 22: if (outDigit1to9) *outDigit1to9 = 6; return '6';
            case 26: if (outDigit1to9) *outDigit1to9 = 7; return '7';
            case 28: if (outDigit1to9) *outDigit1to9 = 8; return '8';
            case 25: if (outDigit1to9) *outDigit1to9 = 9; return '9';

            // Numpad digits
            case 82: return '0';
            case 83: if (outDigit1to9) *outDigit1to9 = 1; return '1';
            case 84: if (outDigit1to9) *outDigit1to9 = 2; return '2';
            case 85: if (outDigit1to9) *outDigit1to9 = 3; return '3';
            case 86: if (outDigit1to9) *outDigit1to9 = 4; return '4';
            case 87: if (outDigit1to9) *outDigit1to9 = 5; return '5';
            case 88: if (outDigit1to9) *outDigit1to9 = 6; return '6';
            case 89: if (outDigit1to9) *outDigit1to9 = 7; return '7';
            case 91: if (outDigit1to9) *outDigit1to9 = 8; return '8';
            case 92: if (outDigit1to9) *outDigit1to9 = 9; return '9';

            // ANSI letters (layout-independent: works even in Russian keyboard layout)
            case 0:  return 'A';
            case 11: return 'B';
            case 8:  return 'C';
            case 2:  return 'D';
            case 14: return 'E';
            case 3:  return 'F';
            case 5:  return 'G';
            case 4:  return 'H';
            case 34: return 'I';
            case 38: return 'J';
            case 40: return 'K';
            case 37: return 'L';
            case 46: return 'M';
            case 45: return 'N';
            case 31: return 'O';
            case 35: return 'P';
            case 12: return 'Q';
            case 15: return 'R';
            case 1:  return 'S';
            case 17: return 'T';
            case 32: return 'U';
            case 9:  return 'V';
            case 13: return 'W';
            case 7:  return 'X';
            case 16: return 'Y';
            case 6:  return 'Z';
            default: break;
        }

        NSString* chars = [event charactersIgnoringModifiers];
        if (chars && [chars length] > 0) {
            unichar ch = [chars characterAtIndex:0];
            if (ch >= NSF1FunctionKey && ch <= NSF12FunctionKey) {
                return VK_F1 + (UINT)(ch - NSF1FunctionKey);
            }
            if (ch >= '1' && ch <= '9') {
                if (outDigit1to9) *outDigit1to9 = (int)(ch - '0');
                return (UINT)ch;
            }
            if (ch >= 'a' && ch <= 'z') return (UINT)(ch - 'a' + 'A');
            if (ch >= 'A' && ch <= 'Z') return (UINT)ch;
        }
        return 0;
    }
}

// ============================================================================
// Flipped NSView container (top-left origin, matching Illustrator panel layout)
// ============================================================================
static NSColor* GetIllustratorPanelBgColor(bool* outIsDark = nullptr) {
    bool isDark = IsIllustratorDarkUI();
    if (sAIUITheme && sAIUITheme->GetUIThemeColor) {
        AIUIThemeColor c = { 0, 0, 0, 1 };
        if (sAIUITheme->GetUIThemeColor(kAIUIThemeSelectorPanel, kAIUIComponentColorBackground, c) == kNoErr) {
            double lum = 0.299 * c.red + 0.587 * c.green + 0.114 * c.blue;
            isDark = (lum < 0.50);
            if (outIsDark) *outIsDark = isDark;
            return [NSColor colorWithSRGBRed:c.red green:c.green blue:c.blue alpha:1.0];
        }
    }
    if (outIsDark) *outIsDark = isDark;
    return isDark
        ? [NSColor colorWithSRGBRed:0.196 green:0.196 blue:0.196 alpha:1.0]
        : [NSColor colorWithSRGBRed:0.941 green:0.941 blue:0.941 alpha:1.0];
}

static NSColor* GetIllustratorPanelTextColor(bool isDark) {
    if (sAIUITheme && sAIUITheme->GetUIThemeColor) {
        AIUIThemeColor c = { 0, 0, 0, 1 };
        if (sAIUITheme->GetUIThemeColor(kAIUIThemeSelectorPanel, kAIUIComponentColorText, c) == kNoErr) {
            return [NSColor colorWithSRGBRed:c.red green:c.green blue:c.blue alpha:1.0];
        }
    }
    return isDark
        ? [NSColor colorWithSRGBRed:0.92 green:0.92 blue:0.92 alpha:1.0]
        : [NSColor colorWithSRGBRed:0.15 green:0.15 blue:0.15 alpha:1.0];
}

@interface CropMarksFlippedView : NSView {
@public
    BOOL drawsPanelBg;
}
@end

@implementation CropMarksFlippedView
- (BOOL)isFlipped {
    return YES;
}
- (void)drawRect:(NSRect)dirtyRect {
    if (drawsPanelBg) {
        NSColor* bg = GetIllustratorPanelBgColor(nullptr);
        [bg setFill];
        NSRectFill(dirtyRect);
    } else {
        [super drawRect:dirtyRect];
    }
}
@end

// ============================================================================
// Cocoa Panel Controller
// ============================================================================
@interface CropMarksMacPanelController : NSObject {
@public
    CropMarksFlippedView* rootView;
    NSScrollView*         scrollView;
    CropMarksFlippedView* docContainer;

    // Header & Tabs
    NSTextField*          lblTitle;
    NSTextField*          lblVersion;
    NSButton*             btnGearSettings;
    NSSegmentedControl*   tabControl;

    // Tab containers
    CropMarksFlippedView* tabMarksView;
    CropMarksFlippedView* tabPantonesView;
    CropMarksFlippedView* tabSettingsView;

    // --- Tab 0: Marks ---
    NSButton*             presetBtns[8];
    NSTextField*          edPresetName;
    NSButton*             btnPresetSave;

    NSButton*             chkTL; NSButton* chkTC; NSButton* chkTR;
    NSButton*             chkLT;                  NSButton* chkRT;
    NSButton*             chkLC;                  NSButton* chkRC;
    NSButton*             chkLB;                  NSButton* chkRB;
    NSButton*             chkBL; NSButton* chkBC; NSButton* chkBR;

    NSButton*             btnDirAll;
    NSButton*             btnDirCorners;
    NSButton*             btnDirClear;

    NSTextField*          edLenVer;
    NSTextField*          edLenHor;
    NSPopUpButton*        cmbUnits;
    NSTextField*          edOffVer;
    NSTextField*          edOffHor;
    NSTextField*          edBleedVer;
    NSTextField*          edBleedHor;
    NSTextField*          edStroke;
    NSPopUpButton*        cmbStrokeUnits;

    NSButton*             chkPerimeterOnly;
    NSButton*             chkWhiteContour;
    NSButton*             chkRegMarks;
    NSButton*             chkBarsLong;
    NSButton*             chkBarsShort;

    NSPopUpButton*        cmbTarget;
    NSPopUpButton*        cmbBounds;
    NSPopUpButton*        cmbGroup;
    NSPopUpButton*        cmbLayer;

    NSButton*             btnCreateMarks;
    NSButton*             btnAutoImpose;
    NSButton*             btnFullFill;

    // --- Tab 1: Pantones ---
    NSButton*             chkInkC;
    NSButton*             chkInkM;
    NSButton*             chkInkY;
    NSButton*             chkInkK;
    NSButton*             btnScanSpots;
    NSButton*             btnSpotsAll;
    NSButton*             btnSpotsNone;
    NSButton*             btnSpotsFilter;
    NSTextField*          lblSpotsCount;
    NSScrollView*         spotsScrollView;
    CropMarksFlippedView* spotsListContent;
    NSMutableArray*       spotCheckboxes;
    NSButton*             btnPantonesApply;

    // --- Tab 2: Settings ---
    NSPopUpButton*        cmbBarMode;
    NSTextField*          edPatchW;
    NSTextField*          edPatchH;
    NSTextField*          edBarOffset;
    NSTextField*          edBarGap;
    NSPopUpButton*        cmbBarLen;
    NSPopUpButton*        cmbBarOrder;

    NSTextField*          edRegDiam;
    NSTextField*          edRegLen;
    NSTextField*          edRegStroke;
    NSPopUpButton*        cmbRegStrokeUn;
    NSTextField*          edRegOffH;
    NSTextField*          edRegOffV;
    NSPopUpButton*        cmbRegPos;
    NSButton*             chkRegWhite;
    NSPopUpButton*        cmbRegOrder;

    NSButton*             chkDocInfo;
    NSButton*             chkDocTranslit;
    NSButton*             chkDocWithBars;
    NSTextField*          lblHotkeySummary;
    NSButton*             btnHotkeys;
    NSButton*             btnSaveDefaults;
    NSButton*             btnExport;
    NSButton*             btnImport;
    NSButton*             btnSettingsApply;

    // --- Footer ---
    NSTextField*          lblStatus;
    NSButton*             btnLinkGitHub;
    NSButton*             btnLinkTools;
}

- (void)buildUIInParent:(NSView*)parentView;
- (void)relayoutForSize:(NSSize)size;
- (void)applyTheme;
- (void)updatePresetButtonHighlights:(int)activeIdx;
- (void)refreshHotkeySummary;
- (void)setStatusText:(const std::string&)msg;

@end

static CropMarksMacPanelController* g_macUI = nil;

@implementation CropMarksMacPanelController

- (instancetype)init {
    self = [super init];
    if (self) {
        spotCheckboxes = [[NSMutableArray alloc] init];
    }
    return self;
}

- (void)dealloc {
    [spotCheckboxes release];
    [rootView release];
    [super dealloc];
}

- (NSTextField*)makeLabel:(NSString*)txt frame:(NSRect)r font:(NSFont*)f parent:(NSView*)p {
    NSTextField* l = [[[NSTextField alloc] initWithFrame:r] autorelease];
    [l setStringValue:txt];
    [l setBezeled:NO];
    [l setDrawsBackground:NO];
    [l setEditable:NO];
    [l setSelectable:NO];
    [l setFont:f];
    [[l cell] setLineBreakMode:NSLineBreakByTruncatingTail];
    [p addSubview:l];
    return l;
}

- (NSTextField*)makeEdit:(NSRect)r font:(NSFont*)f parent:(NSView*)p {
    NSTextField* e = [[[NSTextField alloc] initWithFrame:r] autorelease];
    [e setFont:f];
    [e setBezeled:YES];
    [e setBezelStyle:NSTextFieldSquareBezel];
    [e setTarget:self];
    [e setAction:@selector(onEditEnter:)];
    [p addSubview:e];
    return e;
}

- (NSButton*)makeCheck:(NSString*)title frame:(NSRect)r font:(NSFont*)f action:(SEL)sel parent:(NSView*)p {
    NSButton* b = [[[NSButton alloc] initWithFrame:r] autorelease];
    [b setButtonType:NSButtonTypeSwitch];
    [b setTitle:title];
    [b setFont:f];
    if (sel) {
        [b setTarget:self];
        [b setAction:sel];
    }
    [p addSubview:b];
    return b;
}

- (NSButton*)makeBtn:(NSString*)title frame:(NSRect)r font:(NSFont*)f action:(SEL)sel primary:(BOOL)prim parent:(NSView*)p {
    NSButton* b = [[[NSButton alloc] initWithFrame:r] autorelease];
    [b setTitle:title];
    [b setBezelStyle:NSBezelStyleRounded];
    [b setFont:f];
    [b setTarget:self];
    [b setAction:sel];
    if (prim) {
        if (@available(macOS 10.14, *)) {
            [b setBezelColor:[NSColor systemBlueColor]];
        }
    }
    [p addSubview:b];
    return b;
}

- (NSPopUpButton*)makeCombo:(NSRect)r font:(NSFont*)f items:(NSArray<NSString*>*)items parent:(NSView*)p {
    NSPopUpButton* c = [[[NSPopUpButton alloc] initWithFrame:r pullsDown:NO] autorelease];
    [c setFont:f];
    [[c cell] setControlSize:NSControlSizeSmall];
    for (NSString* it in items) {
        [c addItemWithTitle:it];
    }
    [p addSubview:c];
    return c;
}

- (void)buildUIInParent:(NSView*)parentView {
    NSRect initFrame = [parentView bounds];
    if (initFrame.size.width < 220) initFrame.size.width = 248;
    if (initFrame.size.height < 300) initFrame.size.height = 610;

    rootView = [[CropMarksFlippedView alloc] initWithFrame:initFrame];
    rootView->drawsPanelBg = YES;
    [rootView setAutoresizingMask:(NSViewWidthSizable | NSViewHeightSizable)];
    [parentView addSubview:rootView];

    NSFont* uiFont     = [NSFont systemFontOfSize:11.0];
    NSFont* boldFont   = [NSFont boldSystemFontOfSize:11.0];
    NSFont* headerFont = [NSFont boldSystemFontOfSize:12.5];
    NSFont* smallFont  = [NSFont systemFontOfSize:10.0];

    // Header
    lblTitle = [self makeLabel:@"CROPMARKS AI" frame:NSMakeRect(10, 6, 130, 18) font:headerFont parent:rootView];
    lblVersion = [self makeLabel:[NSString stringWithUTF8String:CROPMARKS_VERSION_STR]
                           frame:NSMakeRect(142, 8, 52, 15) font:smallFont parent:rootView];
    btnGearSettings = [self makeBtn:@"\xE2\x9A\x99" frame:NSMakeRect(204, 4, 34, 22)
                               font:boldFont action:@selector(onOpenSettingsDialog:) primary:NO parent:rootView];
    [btnGearSettings setToolTip:@"Settings & Hotkeys"];

    // Tab Segmented Control
    tabControl = [[[NSSegmentedControl alloc] initWithFrame:NSMakeRect(10, 28, 228, 22)] autorelease];
    [tabControl setSegmentCount:3];
    [tabControl setLabel:@"Marks" forSegment:0];
    [tabControl setLabel:@"Pantones" forSegment:1];
    [tabControl setLabel:@"Settings" forSegment:2];
    [tabControl setSelectedSegment:0];
    [tabControl setFont:boldFont];
    [tabControl setTarget:self];
    [tabControl setAction:@selector(onTabChanged:)];
    [rootView addSubview:tabControl];

    // Scrollable Middle Area for Tabs
    scrollView = [[[NSScrollView alloc] initWithFrame:NSMakeRect(0, 54, initFrame.size.width, initFrame.size.height - 116)] autorelease];
    [scrollView setDrawsBackground:NO];
    [[scrollView contentView] setDrawsBackground:NO];
    [scrollView setHasVerticalScroller:YES];
    [scrollView setHasHorizontalScroller:NO];
    [scrollView setAutohidesScrollers:YES];
    [scrollView setBorderType:NSNoBorder];

    docContainer = [[[CropMarksFlippedView alloc] initWithFrame:NSMakeRect(0, 0, initFrame.size.width, 525)] autorelease];
    docContainer->drawsPanelBg = NO;
    [scrollView setDocumentView:docContainer];
    [rootView addSubview:scrollView];

    // =========================================================
    // TAB 0: MARKS
    // =========================================================
    tabMarksView = [[[CropMarksFlippedView alloc] initWithFrame:NSMakeRect(0, 0, 248, 536)] autorelease];
    tabMarksView->drawsPanelBg = NO;
    [docContainer addSubview:tabMarksView];

    for (int i = 0; i < 8; ++i) {
        NSButton* pb = [[[NSButton alloc] initWithFrame:NSMakeRect(8 + i * 28, 4, 27, 22)] autorelease];
        [pb setTitle:[NSString stringWithFormat:@"%d", i + 1]];
        [pb setBezelStyle:NSBezelStyleSmallSquare];
        [pb setButtonType:NSButtonTypePushOnPushOff];
        [pb setFont:boldFont];
        [pb setTag:i];
        [pb setTarget:self];
        [pb setAction:@selector(onPresetClicked:)];
        [tabMarksView addSubview:pb];
        presetBtns[i] = pb;
    }

    edPresetName = [self makeEdit:NSMakeRect(10, 31, 168, 22) font:uiFont parent:tabMarksView];
    btnPresetSave = [self makeBtn:@"Save" frame:NSMakeRect(182, 30, 56, 24) font:uiFont action:@selector(onSavePreset:) primary:NO parent:tabMarksView];

    // 12-Direction Grid
    chkTL = [self makeCheck:@"TL" frame:NSMakeRect(32,  60, 48, 18) font:boldFont action:nil parent:tabMarksView];
    chkTC = [self makeCheck:@"TC" frame:NSMakeRect(100, 60, 48, 18) font:boldFont action:nil parent:tabMarksView];
    chkTR = [self makeCheck:@"TR" frame:NSMakeRect(166, 60, 48, 18) font:boldFont action:nil parent:tabMarksView];

    chkLT = [self makeCheck:@"LT" frame:NSMakeRect(10,  82, 48, 18) font:boldFont action:nil parent:tabMarksView];
    chkRT = [self makeCheck:@"RT" frame:NSMakeRect(186, 82, 48, 18) font:boldFont action:nil parent:tabMarksView];

    chkLC = [self makeCheck:@"LC" frame:NSMakeRect(10,  104, 48, 18) font:boldFont action:nil parent:tabMarksView];
    chkRC = [self makeCheck:@"RC" frame:NSMakeRect(186, 104, 48, 18) font:boldFont action:nil parent:tabMarksView];

    chkLB = [self makeCheck:@"LB" frame:NSMakeRect(10,  126, 48, 18) font:boldFont action:nil parent:tabMarksView];
    chkRB = [self makeCheck:@"RB" frame:NSMakeRect(186, 126, 48, 18) font:boldFont action:nil parent:tabMarksView];

    chkBL = [self makeCheck:@"BL" frame:NSMakeRect(32,  148, 48, 18) font:boldFont action:nil parent:tabMarksView];
    chkBC = [self makeCheck:@"BC" frame:NSMakeRect(100, 148, 48, 18) font:boldFont action:nil parent:tabMarksView];
    chkBR = [self makeCheck:@"BR" frame:NSMakeRect(166, 148, 48, 18) font:boldFont action:nil parent:tabMarksView];

    btnDirAll     = [self makeBtn:@"All"     frame:NSMakeRect(22,  172, 62, 22) font:uiFont action:@selector(onDirAll:)     primary:NO parent:tabMarksView];
    btnDirCorners = [self makeBtn:@"Corners" frame:NSMakeRect(88,  172, 72, 22) font:uiFont action:@selector(onDirCorners:) primary:NO parent:tabMarksView];
    btnDirClear   = [self makeBtn:@"Clear"   frame:NSMakeRect(164, 172, 62, 22) font:uiFont action:@selector(onDirClear:)   primary:NO parent:tabMarksView];

    NSArray<NSString*>* unitItems = @[@"mm", @"cm", @"pt", @"in"];

    [self makeLabel:@"Length (V / H):" frame:NSMakeRect(10, 203, 90, 18) font:uiFont parent:tabMarksView];
    edLenVer = [self makeEdit:NSMakeRect(102, 200, 38, 21) font:uiFont parent:tabMarksView];
    edLenHor = [self makeEdit:NSMakeRect(143, 200, 38, 21) font:uiFont parent:tabMarksView];
    cmbUnits = [self makeCombo:NSMakeRect(183, 199, 56, 22) font:uiFont items:unitItems parent:tabMarksView];

    [self makeLabel:@"Offset (V / H):" frame:NSMakeRect(10, 228, 90, 18) font:uiFont parent:tabMarksView];
    edOffVer = [self makeEdit:NSMakeRect(102, 225, 38, 21) font:uiFont parent:tabMarksView];
    edOffHor = [self makeEdit:NSMakeRect(143, 225, 38, 21) font:uiFont parent:tabMarksView];

    [self makeLabel:@"Bleed (V / H):" frame:NSMakeRect(10, 253, 90, 18) font:uiFont parent:tabMarksView];
    edBleedVer = [self makeEdit:NSMakeRect(102, 250, 38, 21) font:uiFont parent:tabMarksView];
    edBleedHor = [self makeEdit:NSMakeRect(143, 250, 38, 21) font:uiFont parent:tabMarksView];

    [self makeLabel:@"Stroke Width:" frame:NSMakeRect(10, 278, 90, 18) font:uiFont parent:tabMarksView];
    edStroke       = [self makeEdit:NSMakeRect(102, 275, 38, 21) font:uiFont parent:tabMarksView];
    cmbStrokeUnits = [self makeCombo:NSMakeRect(143, 274, 62, 22) font:uiFont items:unitItems parent:tabMarksView];

    chkPerimeterOnly = [self makeCheck:@"Only perimeter (no inner marks)"        frame:NSMakeRect(10, 302, 228, 18) font:uiFont action:nil parent:tabMarksView];
    chkWhiteContour  = [self makeCheck:@"White knockout contour (+1 pt)"         frame:NSMakeRect(10, 322, 228, 18) font:uiFont action:nil parent:tabMarksView];
    chkRegMarks      = [self makeCheck:@"Registration marks (crosshairs)"        frame:NSMakeRect(10, 342, 228, 18) font:uiFont action:nil parent:tabMarksView];
    chkBarsLong      = [self makeCheck:@"Color bars (long side)"                 frame:NSMakeRect(10, 362, 228, 18) font:uiFont action:nil parent:tabMarksView];
    chkBarsShort     = [self makeCheck:@"Color bars (short side)"                frame:NSMakeRect(10, 382, 228, 18) font:uiFont action:nil parent:tabMarksView];

    [self makeLabel:@"Target:" frame:NSMakeRect(10, 407, 58, 18) font:uiFont parent:tabMarksView];
    cmbTarget = [self makeCombo:NSMakeRect(70, 404, 168, 22) font:uiFont
                          items:@[@"Each object in selection", @"Entire selection (1 box)", @"Artboard bounds"] parent:tabMarksView];

    [self makeLabel:@"Bounds:" frame:NSMakeRect(10, 431, 58, 18) font:uiFont parent:tabMarksView];
    cmbBounds = [self makeCombo:NSMakeRect(70, 428, 168, 22) font:uiFont
                          items:@[@"Geometric Bounds", @"Visible (with stroke)"] parent:tabMarksView];

    [self makeLabel:@"Grouping:" frame:NSMakeRect(10, 455, 58, 18) font:uiFont parent:tabMarksView];
    cmbGroup = [self makeCombo:NSMakeRect(70, 452, 168, 22) font:uiFont
                         items:@[@"No grouping", @"Marks only", @"Marks and selection"] parent:tabMarksView];

    [self makeLabel:@"Layer:" frame:NSMakeRect(10, 479, 58, 18) font:uiFont parent:tabMarksView];
    cmbLayer = [self makeCombo:NSMakeRect(70, 476, 168, 22) font:uiFont
                         items:@[@"[ Current Layer ]", @"[ New: Crop Marks ]"] parent:tabMarksView];

    btnCreateMarks = [self makeBtn:@"CREATE CROP MARKS" frame:NSMakeRect(10, 504, 228, 28)
                              font:boldFont action:@selector(onCreateMarks:) primary:YES parent:tabMarksView];

    btnAutoImpose  = [self makeBtn:@"Auto Impose + Marks" frame:NSMakeRect(10, 535, 118, 24)
                              font:uiFont action:@selector(onAutoImpose:) primary:NO parent:tabMarksView];
    [btnAutoImpose setToolTip:@"One-click sheet layout + crop marks (Opt+F5)"];

    btnFullFill    = [self makeBtn:@"Full Fill Sheet" frame:NSMakeRect(130, 535, 108, 24)
                              font:uiFont action:@selector(onFullFill:) primary:NO parent:tabMarksView];
    [btnFullFill setToolTip:@"Guillotine mixed-orientation max sheet fill + crop marks (Opt+F6)"];

    [tabMarksView setFrameSize:NSMakeSize(248, 566)];

    // =========================================================
    // TAB 1: PANTONES
    // =========================================================
    tabPantonesView = [[[CropMarksFlippedView alloc] initWithFrame:NSMakeRect(0, 0, 248, 500)] autorelease];
    tabPantonesView->drawsPanelBg = NO;
    [tabPantonesView setHidden:YES];
    [docContainer addSubview:tabPantonesView];

    [self makeLabel:@"PROCESS INKS (CMYK)" frame:NSMakeRect(10, 6, 228, 16) font:boldFont parent:tabPantonesView];
    chkInkC = [self makeCheck:@"C" frame:NSMakeRect(10,  26, 46, 18) font:uiFont action:@selector(onProcessInkChanged:) parent:tabPantonesView];
    chkInkM = [self makeCheck:@"M" frame:NSMakeRect(64,  26, 46, 18) font:uiFont action:@selector(onProcessInkChanged:) parent:tabPantonesView];
    chkInkY = [self makeCheck:@"Y" frame:NSMakeRect(118, 26, 46, 18) font:uiFont action:@selector(onProcessInkChanged:) parent:tabPantonesView];
    chkInkK = [self makeCheck:@"K" frame:NSMakeRect(172, 26, 46, 18) font:uiFont action:@selector(onProcessInkChanged:) parent:tabPantonesView];

    [self makeLabel:@"SPOT / PANTONE COLORS" frame:NSMakeRect(10, 52, 228, 16) font:boldFont parent:tabPantonesView];
    btnScanSpots   = [self makeBtn:@"Rescan" frame:NSMakeRect(8,   72, 58, 22) font:uiFont action:@selector(onScanSpots:)   primary:NO parent:tabPantonesView];
    btnSpotsAll    = [self makeBtn:@"All"    frame:NSMakeRect(68,  72, 52, 22) font:uiFont action:@selector(onSpotsAll:)    primary:NO parent:tabPantonesView];
    btnSpotsNone   = [self makeBtn:@"None"   frame:NSMakeRect(122, 72, 56, 22) font:uiFont action:@selector(onSpotsNone:)   primary:NO parent:tabPantonesView];
    btnSpotsFilter = [self makeBtn:@"Filter" frame:NSMakeRect(180, 72, 58, 22) font:uiFont action:@selector(onSpotsFilter:) primary:NO parent:tabPantonesView];

    lblSpotsCount = [self makeLabel:@"0 spot colors in document" frame:NSMakeRect(10, 98, 228, 16) font:smallFont parent:tabPantonesView];

    spotsScrollView = [[[NSScrollView alloc] initWithFrame:NSMakeRect(10, 118, 228, 320)] autorelease];
    [spotsScrollView setHasVerticalScroller:YES];
    [spotsScrollView setBorderType:NSBezelBorder];
    spotsListContent = [[[CropMarksFlippedView alloc] initWithFrame:NSMakeRect(0, 0, 210, 320)] autorelease];
    spotsListContent->drawsPanelBg = NO;
    [spotsScrollView setDocumentView:spotsListContent];
    [tabPantonesView addSubview:spotsScrollView];

    btnPantonesApply = [self makeBtn:@"APPLY PANTONES" frame:NSMakeRect(10, 448, 228, 28)
                                font:boldFont action:@selector(onApplyPantones:) primary:YES parent:tabPantonesView];

    // =========================================================
    // TAB 2: SETTINGS
    // =========================================================
    tabSettingsView = [[[CropMarksFlippedView alloc] initWithFrame:NSMakeRect(0, 0, 248, 520)] autorelease];
    tabSettingsView->drawsPanelBg = NO;
    [tabSettingsView setHidden:YES];
    [docContainer addSubview:tabSettingsView];

    [self makeLabel:@"COLOR BARS" frame:NSMakeRect(10, 6, 228, 16) font:boldFont parent:tabSettingsView];
    [self makeLabel:@"Mode:" frame:NSMakeRect(10, 27, 72, 18) font:uiFont parent:tabSettingsView];
    cmbBarMode = [self makeCombo:NSMakeRect(84, 24, 154, 22) font:uiFont
                           items:@[@"100% Solids (CMYK+RGB+Spots)",
                                   @"100% Primaries (CMYK+Spots)",
                                   @"ISO 12647-2 (Halftones)",
                                   @"ISO 12647-7 (Proofing)"] parent:tabSettingsView];

    [self makeLabel:@"Patch (WxH):" frame:NSMakeRect(10, 52, 72, 18) font:uiFont parent:tabSettingsView];
    edPatchW = [self makeEdit:NSMakeRect(84,  49, 72, 21) font:uiFont parent:tabSettingsView];
    edPatchH = [self makeEdit:NSMakeRect(162, 49, 74, 21) font:uiFont parent:tabSettingsView];

    [self makeLabel:@"Offset / Gap:" frame:NSMakeRect(10, 77, 72, 18) font:uiFont parent:tabSettingsView];
    edBarOffset = [self makeEdit:NSMakeRect(84,  74, 72, 21) font:uiFont parent:tabSettingsView];
    edBarGap    = [self makeEdit:NSMakeRect(162, 74, 74, 21) font:uiFont parent:tabSettingsView];

    [self makeLabel:@"Length:" frame:NSMakeRect(10, 102, 72, 18) font:uiFont parent:tabSettingsView];
    cmbBarLen = [self makeCombo:NSMakeRect(84, 99, 154, 22) font:uiFont
                          items:@[@"Short centered strip", @"Full side length"] parent:tabSettingsView];

    [self makeLabel:@"Order:" frame:NSMakeRect(10, 127, 72, 18) font:uiFont parent:tabSettingsView];
    cmbBarOrder = [self makeCombo:NSMakeRect(84, 124, 154, 22) font:uiFont
                            items:@[@"Above crop marks", @"Below crop marks"] parent:tabSettingsView];

    [self makeLabel:@"REGISTRATION MARKS" frame:NSMakeRect(10, 154, 228, 16) font:boldFont parent:tabSettingsView];
    [self makeLabel:@"Diam / Arm:" frame:NSMakeRect(10, 175, 72, 18) font:uiFont parent:tabSettingsView];
    edRegDiam = [self makeEdit:NSMakeRect(84,  172, 72, 21) font:uiFont parent:tabSettingsView];
    edRegLen  = [self makeEdit:NSMakeRect(162, 172, 74, 21) font:uiFont parent:tabSettingsView];

    [self makeLabel:@"Stroke Width:" frame:NSMakeRect(10, 200, 72, 18) font:uiFont parent:tabSettingsView];
    edRegStroke    = [self makeEdit:NSMakeRect(84, 197, 72, 21) font:uiFont parent:tabSettingsView];
    cmbRegStrokeUn = [self makeCombo:NSMakeRect(162, 196, 76, 22) font:uiFont items:unitItems parent:tabSettingsView];

    [self makeLabel:@"Offset (H/V):" frame:NSMakeRect(10, 225, 72, 18) font:uiFont parent:tabSettingsView];
    edRegOffH = [self makeEdit:NSMakeRect(84,  222, 72, 21) font:uiFont parent:tabSettingsView];
    edRegOffV = [self makeEdit:NSMakeRect(162, 222, 74, 21) font:uiFont parent:tabSettingsView];

    [self makeLabel:@"Placement:" frame:NSMakeRect(10, 250, 72, 18) font:uiFont parent:tabSettingsView];
    cmbRegPos = [self makeCombo:NSMakeRect(84, 247, 154, 22) font:uiFont
                          items:@[@"Centers (4)", @"Corners (4)", @"Centers + Corners (8)", @"All 16 Directions (16)"] parent:tabSettingsView];

    chkRegWhite = [self makeCheck:@"White knockout underlay (+1.2 pt)" frame:NSMakeRect(10, 273, 228, 18) font:uiFont action:nil parent:tabSettingsView];

    [self makeLabel:@"Order:" frame:NSMakeRect(10, 296, 72, 18) font:uiFont parent:tabSettingsView];
    cmbRegOrder = [self makeCombo:NSMakeRect(84, 293, 154, 22) font:uiFont
                            items:@[@"Above crop marks", @"Below crop marks"] parent:tabSettingsView];

    [self makeLabel:@"DOCUMENT INFO" frame:NSMakeRect(10, 322, 228, 16) font:boldFont parent:tabSettingsView];
    chkDocInfo     = [self makeCheck:@"Add document name, date & time"   frame:NSMakeRect(10, 340, 228, 18) font:uiFont action:@selector(onDocInfoChanged:) parent:tabSettingsView];
    chkDocTranslit = [self makeCheck:@"Transliterate Cyrillic to Latin"  frame:NSMakeRect(10, 360, 228, 18) font:uiFont action:@selector(onDocInfoChanged:) parent:tabSettingsView];
    chkDocWithBars = [self makeCheck:@"Place info alongside color bars"  frame:NSMakeRect(10, 380, 228, 18) font:uiFont action:@selector(onDocInfoChanged:) parent:tabSettingsView];

    [self makeLabel:@"SHORTCUTS & BACKUP" frame:NSMakeRect(10, 405, 228, 16) font:boldFont parent:tabSettingsView];
    lblHotkeySummary = [self makeLabel:@"Quick: Ctrl+Shift+F4 | Impose: Opt+F5" frame:NSMakeRect(10, 422, 228, 15) font:smallFont parent:tabSettingsView];

    btnHotkeys      = [self makeBtn:@"Hotkeys..."    frame:NSMakeRect(10,  440, 112, 24) font:uiFont action:@selector(onOpenSettingsDialog:) primary:NO parent:tabSettingsView];
    btnSaveDefaults = [self makeBtn:@"Save Defaults" frame:NSMakeRect(126, 440, 112, 24) font:uiFont action:@selector(onSaveDefaults:)       primary:NO parent:tabSettingsView];
    btnExport       = [self makeBtn:@"Export..."     frame:NSMakeRect(10,  466, 112, 24) font:uiFont action:@selector(onExportSettings:)     primary:NO parent:tabSettingsView];
    btnImport       = [self makeBtn:@"Import..."     frame:NSMakeRect(126, 466, 112, 24) font:uiFont action:@selector(onImportSettings:)     primary:NO parent:tabSettingsView];

    btnSettingsApply = [self makeBtn:@"APPLY SETTINGS" frame:NSMakeRect(10, 494, 228, 28)
                                font:boldFont action:@selector(onApplySettings:) primary:YES parent:tabSettingsView];
    [tabSettingsView setFrameSize:NSMakeSize(248, 528)];

    // =========================================================
    // PINNED FOOTER
    // =========================================================
    lblStatus = [self makeLabel:@"Ready" frame:NSMakeRect(10, initFrame.size.height - 58, 228, 26) font:smallFont parent:rootView];
    [[lblStatus cell] setWraps:YES];
    [[lblStatus cell] setLineBreakMode:NSLineBreakByWordWrapping];

    btnLinkGitHub = [[[NSButton alloc] initWithFrame:NSMakeRect(10, initFrame.size.height - 30, 228, 14)] autorelease];
    [btnLinkGitHub setTitle:@"github.com/SaidAuita/CropMarksAI"];
    [btnLinkGitHub setBordered:NO];
    [btnLinkGitHub setAlignment:NSTextAlignmentLeft];
    [btnLinkGitHub setFont:smallFont];
    [btnLinkGitHub setContentTintColor:[NSColor linkColor]];
    [btnLinkGitHub setTarget:self];
    [btnLinkGitHub setAction:@selector(onOpenGitHub:)];
    [rootView addSubview:btnLinkGitHub];

    btnLinkTools = [[[NSButton alloc] initWithFrame:NSMakeRect(10, initFrame.size.height - 16, 228, 14)] autorelease];
    [btnLinkTools setTitle:@"More tools: ph-cu-s.com/tools"];
    [btnLinkTools setBordered:NO];
    [btnLinkTools setAlignment:NSTextAlignmentLeft];
    [btnLinkTools setFont:smallFont];
    [btnLinkTools setContentTintColor:[NSColor linkColor]];
    [btnLinkTools setTarget:self];
    [btnLinkTools setAction:@selector(onOpenToolsSite:)];
    [rootView addSubview:btnLinkTools];

    [self refreshHotkeySummary];
    [self applyTheme];
    [self relayoutForSize:initFrame.size];
}

- (void)applyTheme {
    if (!rootView) return;
    bool isDark = true;
    NSColor* bg = GetIllustratorPanelBgColor(&isDark);
    NSColor* txt = GetIllustratorPanelTextColor(isDark);

    CGFloat r = 0, g = 0, b = 0, a = 1;
    NSColor* srgbBg = [bg colorUsingColorSpace:[NSColorSpace sRGBColorSpace]];
    if (srgbBg) [srgbBg getRed:&r green:&g blue:&b alpha:&a];
    PluginLog("[Theme Mac] applyTheme isDark=%d bg_sRGB=(%.3f, %.3f, %.3f)", isDark ? 1 : 0, r, g, b);

    if (@available(macOS 10.14, *)) {
        rootView.appearance = [NSAppearance appearanceNamed:(isDark ? NSAppearanceNameDarkAqua : NSAppearanceNameAqua)];
    }

    if (scrollView) {
        [scrollView setDrawsBackground:NO];
        [[scrollView contentView] setDrawsBackground:NO];
    }
    if (spotsScrollView) {
        CGFloat delta = isDark ? -0.045 : 0.055;
        CGFloat sr = fmin(1.0, fmax(0.0, r + delta));
        CGFloat sg = fmin(1.0, fmax(0.0, g + delta));
        CGFloat sb = fmin(1.0, fmax(0.0, b + delta));
        NSColor* listBg = [NSColor colorWithSRGBRed:sr green:sg blue:sb alpha:1.0];
        [spotsScrollView setDrawsBackground:YES];
        [spotsScrollView setBackgroundColor:listBg];
        [[spotsScrollView contentView] setDrawsBackground:YES];
        [[spotsScrollView contentView] setBackgroundColor:listBg];
    }
    if (lblTitle)         [lblTitle setTextColor:txt];
    if (lblVersion)       [lblVersion setTextColor:[txt colorWithAlphaComponent:0.70]];
    if (lblStatus)        [lblStatus setTextColor:txt];
    if (lblSpotsCount)    [lblSpotsCount setTextColor:[txt colorWithAlphaComponent:0.80]];
    if (lblHotkeySummary) [lblHotkeySummary setTextColor:[txt colorWithAlphaComponent:0.80]];

    [rootView setNeedsDisplay:YES];
    if (scrollView)      [scrollView setNeedsDisplay:YES];
    if (docContainer)    [docContainer setNeedsDisplay:YES];
    if (tabMarksView)    [tabMarksView setNeedsDisplay:YES];
    if (tabPantonesView) [tabPantonesView setNeedsDisplay:YES];
    if (tabSettingsView) [tabSettingsView setNeedsDisplay:YES];
}

- (void)relayoutForSize:(NSSize)size {
    if (!rootView) return;
    CGFloat W = (size.width < 220.0) ? 220.0 : size.width;
    CGFloat H = (size.height < 260.0) ? 260.0 : size.height;

    [rootView setFrame:NSMakeRect(0, 0, W, H)];
    [btnGearSettings setFrameOrigin:NSMakePoint(W - 42, 4)];
    [tabControl setFrame:NSMakeRect(10, 28, W - 20, 22)];

    CGFloat footerH = 60.0;
    CGFloat scrollY = 54.0;
    CGFloat scrollH = H - scrollY - footerH;
    if (scrollH < 80.0) scrollH = 80.0;
    [scrollView setFrame:NSMakeRect(0, scrollY, W, scrollH)];

    int curTab = MakeCropMarksAIPlugin::GetInstance().GetCurrentTab();
    CGFloat contentH = 566.0;
    if (curTab == kTabPantones) contentH = 486.0;
    else if (curTab == kTabSettings) contentH = 528.0;

    [docContainer setFrame:NSMakeRect(0, 0, W, contentH)];
    [tabMarksView setFrame:NSMakeRect(0, 0, W, 566.0)];
    [tabPantonesView setFrame:NSMakeRect(0, 0, W, 486.0)];
    [tabSettingsView setFrame:NSMakeRect(0, 0, W, 528.0)];

    // Stretch wide controls moderately with panel width
    CGFloat innerW = W - 20.0;
    [btnCreateMarks setFrameSize:NSMakeSize(innerW, 28)];
    CGFloat halfW = (innerW - 6.0) * 0.5;
    [btnAutoImpose setFrame:NSMakeRect(10, 535, halfW, 24)];
    [btnFullFill setFrame:NSMakeRect(10 + halfW + 6.0, 535, halfW, 24)];

    [spotsScrollView setFrameSize:NSMakeSize(innerW, 320)];
    [btnPantonesApply setFrameSize:NSMakeSize(innerW, 28)];
    [btnSettingsApply setFrameSize:NSMakeSize(innerW, 28)];

    [lblStatus setFrame:NSMakeRect(10, H - 58, innerW, 26)];
    [btnLinkGitHub setFrame:NSMakeRect(10, H - 30, innerW, 14)];
    [btnLinkTools setFrame:NSMakeRect(10, H - 16, innerW, 14)];
}

- (void)updatePresetButtonHighlights:(int)activeIdx {
    for (int i = 0; i < 8; ++i) {
        if (!presetBtns[i]) continue;
        BOOL sel = (i == activeIdx);
        [presetBtns[i] setState:(sel ? NSControlStateValueOn : NSControlStateValueOff)];
        if (@available(macOS 10.14, *)) {
            [presetBtns[i] setBezelColor:(sel ? [NSColor systemBlueColor] : nil)];
        }
    }
}

- (void)refreshHotkeySummary {
    if (!lblHotkeySummary) return;
    auto& cfg = ConfigManager::GetInstance();
    std::string q = cfg.GetHotkeyDisplayString(cfg.GetQuickApplyHotkey());
    std::string a = cfg.GetHotkeyDisplayString(cfg.GetAutoImposeHotkey());
    std::string summary = "Quick: " + q + " | Impose: " + a;
    [lblHotkeySummary setStringValue:[NSString stringWithUTF8String:summary.c_str()]];
}

- (void)setStatusText:(const std::string&)msg {
    if (lblStatus) {
        [lblStatus setStringValue:[NSString stringWithUTF8String:msg.c_str()]];
    }
}

// =========================================================
// Actions
// =========================================================
- (void)onTabChanged:(id)sender {
    (void)sender;
    int idx = (int)[tabControl selectedSegment];
    MakeCropMarksAIPlugin::GetInstance().SwitchTab(idx);
}

- (void)onPresetClicked:(id)sender {
    NSButton* btn = (NSButton*)sender;
    int presetIdx = (int)[btn tag];
    ConfigManager::GetInstance().SetActivePresetIndex(presetIdx);
    PresetItem p = ConfigManager::GetInstance().GetPreset(presetIdx);
    MakeCropMarksAIPlugin::GetInstance().PopulateUIFromParams(p.params);
    [edPresetName setStringValue:[NSString stringWithUTF8String:p.name.c_str()]];
    [self updatePresetButtonHighlights:presetIdx];
}

- (void)onSavePreset:(id)sender {
    (void)sender;
    int idx = ConfigManager::GetInstance().GetActivePresetIndex();
    PresetItem p = ConfigManager::GetInstance().GetPreset(idx);
    MakeCropMarksAIPlugin::GetInstance().ReadParamsFromUI(p.params);
    NSString* nm = [edPresetName stringValue];
    if (nm && [nm length] > 0) {
        p.name = [nm UTF8String];
    }
    ConfigManager::GetInstance().SetPreset(idx, p);
    [self setStatusText:"Preset saved successfully."];
}

- (void)onEditEnter:(id)sender {
    if (sender == edPresetName) {
        [self onSavePreset:sender];
    } else if (MakeCropMarksAIPlugin::GetInstance().GetCurrentTab() == kTabMarks) {
        MakeCropMarksAIPlugin::GetInstance().ExecuteCreateMarks();
    }
}

- (void)onDirAll:(id)sender {
    (void)sender;
    NSButton* all[] = { chkTL, chkTC, chkTR, chkLT, chkRT, chkLC, chkRC, chkLB, chkRB, chkBL, chkBC, chkBR };
    for (NSButton* b : all) [b setState:NSControlStateValueOn];
}

- (void)onDirCorners:(id)sender {
    (void)sender;
    [chkTL setState:NSControlStateValueOn];  [chkTC setState:NSControlStateValueOff]; [chkTR setState:NSControlStateValueOn];
    [chkLT setState:NSControlStateValueOn];                                           [chkRT setState:NSControlStateValueOn];
    [chkLC setState:NSControlStateValueOff];                                          [chkRC setState:NSControlStateValueOff];
    [chkLB setState:NSControlStateValueOn];                                           [chkRB setState:NSControlStateValueOn];
    [chkBL setState:NSControlStateValueOn];  [chkBC setState:NSControlStateValueOff]; [chkBR setState:NSControlStateValueOn];
}

- (void)onDirClear:(id)sender {
    (void)sender;
    NSButton* all[] = { chkTL, chkTC, chkTR, chkLT, chkRT, chkLC, chkRC, chkLB, chkRB, chkBL, chkBC, chkBR };
    for (NSButton* b : all) [b setState:NSControlStateValueOff];
}

- (void)onCreateMarks:(id)sender {
    (void)sender;
    MakeCropMarksAIPlugin::GetInstance().ExecuteCreateMarks();
}

- (void)onAutoImpose:(id)sender {
    (void)sender;
    MakeCropMarksAIPlugin::GetInstance().ExecuteAutoImpose();
}

- (void)onFullFill:(id)sender {
    (void)sender;
    MakeCropMarksAIPlugin::GetInstance().ExecuteFullFillImpose();
}

- (void)onProcessInkChanged:(id)sender {
    (void)sender;
    auto& cfg = ConfigManager::GetInstance();
    cfg.SetBarCyan([chkInkC state] == NSControlStateValueOn);
    cfg.SetBarMagenta([chkInkM state] == NSControlStateValueOn);
    cfg.SetBarYellow([chkInkY state] == NSControlStateValueOn);
    cfg.SetBarBlack([chkInkK state] == NSControlStateValueOn);
}

- (void)onSpotCheckChanged:(id)sender {
    if (MakeCropMarksAIPlugin::IsPopulatingSpots()) return;
    NSButton* chk = (NSButton*)sender;
    int idx = (int)[chk tag];
    auto& spots = ConfigManager::GetInstance().GetDocumentSpots();
    if (idx >= 0 && idx < (int)spots.size()) {
        spots[idx].isSelected = ([chk state] == NSControlStateValueOn);
    }
}

- (void)onScanSpots:(id)sender {
    (void)sender;
    AppContext appContext(MakeCropMarksAIPlugin::GetInstance().GetPluginRef());
    MakeCropMarksAIPlugin::GetInstance().EnsureSpotsScannedForCurrentDoc(true);
    MakeCropMarksAIPlugin::GetInstance().PopulatePantonesList();
    auto& spots = ConfigManager::GetInstance().GetDocumentSpots();
    char buf[128];
    std::snprintf(buf, sizeof(buf), "Scanned: %zu spot color(s) found.", spots.size());
    [self setStatusText:buf];
}

- (void)onSpotsAll:(id)sender {
    (void)sender;
    auto& spots = ConfigManager::GetInstance().GetDocumentSpots();
    for (size_t i = 0; i < spots.size(); ++i) {
        spots[i].isSelected = true;
        if (i < [spotCheckboxes count]) {
            [(NSButton*)[spotCheckboxes objectAtIndex:i] setState:NSControlStateValueOn];
        }
    }
}

- (void)onSpotsNone:(id)sender {
    (void)sender;
    auto& spots = ConfigManager::GetInstance().GetDocumentSpots();
    for (size_t i = 0; i < spots.size(); ++i) {
        spots[i].isSelected = false;
        if (i < [spotCheckboxes count]) {
            [(NSButton*)[spotCheckboxes objectAtIndex:i] setState:NSControlStateValueOff];
        }
    }
}

- (void)onSpotsFilter:(id)sender {
    (void)sender;
    auto& spots = ConfigManager::GetInstance().GetDocumentSpots();
    for (size_t i = 0; i < spots.size(); ++i) {
        spots[i].isSelected = !spots[i].isTechnical;
        if (i < [spotCheckboxes count]) {
            [(NSButton*)[spotCheckboxes objectAtIndex:i] setState:(spots[i].isSelected ? NSControlStateValueOn : NSControlStateValueOff)];
        }
    }
    [self setStatusText:"Technical colors excluded."];
}

- (void)onApplyPantones:(id)sender {
    (void)sender;
    MakeCropMarksAIPlugin::GetInstance().UpdateSpotsFromList();
    ConfigManager::GetInstance().Save();
    [self setStatusText:"Pantone color settings applied."];
}

- (void)onDocInfoChanged:(id)sender {
    (void)sender;
    auto& cfg = ConfigManager::GetInstance();
    cfg.SetDocInfo([chkDocInfo state] == NSControlStateValueOn);
    cfg.SetDocInfoTranslit([chkDocTranslit state] == NSControlStateValueOn);
    cfg.SetDocInfoWithBars([chkDocWithBars state] == NSControlStateValueOn);
}

- (void)onOpenSettingsDialog:(id)sender {
    (void)sender;
    if (ConfigManager::GetInstance().ShowSettingsDialog(rootView, 1.0f)) {
        MakeCropMarksAIPlugin::GetInstance().PopulateSettingsToUI();
        [self refreshHotkeySummary];
        [self setStatusText:"Hotkeys & settings saved."];
    }
}

- (void)onSaveDefaults:(id)sender {
    (void)sender;
    MakeCropMarksAIPlugin::GetInstance().ReadSettingsFromUI();
    CropMarkParams p;
    MakeCropMarksAIPlugin::GetInstance().ReadParamsFromUI(p);
    ConfigManager::GetInstance().SetActiveParams(p);
    ConfigManager::GetInstance().Save();
    [self setStatusText:"Settings saved as defaults."];
}

- (void)onApplySettings:(id)sender {
    (void)sender;
    MakeCropMarksAIPlugin::GetInstance().ReadSettingsFromUI();
    CropMarkParams p;
    MakeCropMarksAIPlugin::GetInstance().ReadParamsFromUI(p);
    ConfigManager::GetInstance().SetActiveParams(p);
    ConfigManager::GetInstance().Save();
    [self setStatusText:"Settings applied successfully."];
}

- (void)onExportSettings:(id)sender {
    (void)sender;
    ConfigManager::GetInstance().SetDialogActive(true);
    NSSavePanel* panel = [NSSavePanel savePanel];
    [panel setTitle:@"Export CropMarksAI Settings & Presets"];
    [panel setNameFieldStringValue:@"CropMarksAI_Settings.json"];
#pragma clang diagnostic push
#pragma clang diagnostic ignored "-Wdeprecated-declarations"
    [panel setAllowedFileTypes:@[@"json"]];
#pragma clang diagnostic pop
    NSModalResponse resp = [panel runModal];
    ConfigManager::GetInstance().SetDialogActive(false);

    if (resp == NSModalResponseOK && [panel URL]) {
        std::string path = [[[panel URL] path] UTF8String];
        MakeCropMarksAIPlugin::GetInstance().ReadSettingsFromUI();
        CropMarkParams p;
        MakeCropMarksAIPlugin::GetInstance().ReadParamsFromUI(p);
        ConfigManager::GetInstance().SetActiveParams(p);

        if (ConfigManager::GetInstance().ExportSettingsToFile(nullptr, path)) {
            [self setStatusText:"Settings exported to JSON."];
        } else {
            [self setStatusText:"Failed to export settings."];
        }
    }
}

- (void)onImportSettings:(id)sender {
    (void)sender;
    ConfigManager::GetInstance().SetDialogActive(true);
    NSOpenPanel* panel = [NSOpenPanel openPanel];
    [panel setTitle:@"Import CropMarksAI Settings & Presets"];
    [panel setCanChooseFiles:YES];
    [panel setCanChooseDirectories:NO];
    [panel setAllowsMultipleSelection:NO];
#pragma clang diagnostic push
#pragma clang diagnostic ignored "-Wdeprecated-declarations"
    [panel setAllowedFileTypes:@[@"json"]];
#pragma clang diagnostic pop
    NSModalResponse resp = [panel runModal];
    ConfigManager::GetInstance().SetDialogActive(false);

    if (resp == NSModalResponseOK && [panel URL]) {
        std::string path = [[[panel URL] path] UTF8String];
        if (ConfigManager::GetInstance().ImportSettingsFromFile(nullptr, path)) {
            int activeIdx = ConfigManager::GetInstance().GetActivePresetIndex();
            PresetItem curPreset = ConfigManager::GetInstance().GetPreset(activeIdx);
            MakeCropMarksAIPlugin::GetInstance().PopulateUIFromParams(curPreset.params);
            MakeCropMarksAIPlugin::GetInstance().PopulateSettingsToUI();
            [edPresetName setStringValue:[NSString stringWithUTF8String:curPreset.name.c_str()]];
            [self updatePresetButtonHighlights:activeIdx];
            [self refreshHotkeySummary];
            [self setStatusText:"Settings imported successfully."];
        } else {
            [self setStatusText:"Invalid JSON settings file."];
        }
    }
}

- (void)onOpenGitHub:(id)sender {
    (void)sender;
    [[NSWorkspace sharedWorkspace] openURL:[NSURL URLWithString:@"https://github.com/SaidAuita/CropMarksAI"]];
}

- (void)onOpenToolsSite:(id)sender {
    (void)sender;
    [[NSWorkspace sharedWorkspace] openURL:[NSURL URLWithString:@"https://ph-cu-s.com/tools"]];
}

@end

// ============================================================================
// AIPanel Callbacks
// ============================================================================
static void AIAPI MacPanelVisibilityChangedProc(AIPanelRef inPanel, AIBoolean isVisible) {
    (void)inPanel;
    MakeCropMarksAIPlugin::GetInstance().OnVisibilityChanged(isVisible != 0);
    if (isVisible && g_macUI) {
        AppContext appContext(MakeCropMarksAIPlugin::GetInstance().GetPluginRef());
        MakeCropMarksAIPlugin::GetInstance().PopulateLayersCombo();
        if (MakeCropMarksAIPlugin::GetInstance().GetCurrentTab() == kTabPantones) {
            MakeCropMarksAIPlugin::GetInstance().EnsureSpotsScannedForCurrentDoc(false);
            MakeCropMarksAIPlugin::GetInstance().PopulatePantonesList();
        }
    }
}

static void AIAPI MacPanelSizeChangedProc(AIPanelRef inPanel) {
    if (!inPanel || !sAIPanel || !g_macUI) return;
    AISize sz = { 248, 580 };
    if (sAIPanel->GetSize(inPanel, sz) == kNoErr) {
        [g_macUI relayoutForSize:NSMakeSize(sz.width, sz.height)];
    }
}

static void AIAPI MacPanelClosedProc(AIPanelRef inPanel) {
    (void)inPanel;
    MakeCropMarksAIPlugin::GetInstance().OnVisibilityChanged(false);
}

// ============================================================================
// Local Keyboard Event Monitor (Hotkeys + 2-digit Grid Clone)
// ============================================================================
static void InstallMacKeyboardMonitor() {
    if (g_localKeyMonitor != nil) return;

    g_localKeyMonitor = [[NSEvent addLocalMonitorForEventsMatchingMask:NSEventMaskKeyDown
                                                               handler:^NSEvent* _Nullable(NSEvent* _Nonnull event) {
        auto& cfg = ConfigManager::GetInstance();
        if (cfg.IsDialogActive() || cfg.IsPluginDisabled()) {
            return event;
        }

        // Do not hijack Command (Cmd+C, Cmd+Z, Cmd+S, etc.)
        NSEventModifierFlags flags = [event modifierFlags];
        if ((flags & NSEventModifierFlagCommand) != 0) {
            g_macGridCols = 0;
            return event;
        }

        // Skip single-key / digit hotkeys while user is typing in any text field
        NSWindow* keyWin = [NSApp keyWindow];
        NSResponder* resp = keyWin ? [keyWin firstResponder] : nil;
        bool isTypingText = (resp != nil && [resp isKindOfClass:[NSText class]]);
        if (isTypingText) {
            return event;
        }

        // Escape cancels pending Grid Clone digit
        if ([event keyCode] == 53) {
            if (g_macGridCols > 0) {
                g_macGridCols = 0;
                if (g_macUI) [g_macUI setStatusText:"Grid Clone cancelled."];
                return nil;
            }
            return event;
        }

        UINT mod = 0;
        if ((flags & NSEventModifierFlagControl) != 0) mod |= MOD_CONTROL;
        if ((flags & NSEventModifierFlagOption)  != 0) mod |= MOD_ALT;
        if ((flags & NSEventModifierFlagShift)   != 0) mod |= MOD_SHIFT;

        int digit = 0;
        UINT vk = MacEventToVK(event, &digit);

        // 1. Two-digit Grid Clone sequence (e.g. Ctrl+Opt 3 5 -> 3x5 grid)
        UINT gridMod = cfg.GetGridCloneModifiers();
        if (gridMod != 0 && digit >= 1 && digit <= 9) {
            auto now = std::chrono::steady_clock::now();
            if (g_macGridCols > 0) {
                auto elapsedMs = std::chrono::duration_cast<std::chrono::milliseconds>(now - g_macGridFirstDigitTime).count();
                if (elapsedMs <= 4000 && (mod == gridMod || mod == 0)) {
                    int cols = g_macGridCols;
                    int rows = digit;
                    g_macGridCols = 0;
                    MakeCropMarksAIPlugin::GetInstance().ExecuteGridClone(cols, rows);
                    return nil;
                }
                g_macGridCols = 0;
            }
            if (mod == gridMod) {
                g_macGridCols = digit;
                g_macGridFirstDigitTime = now;
                char msg[64];
                std::snprintf(msg, sizeof(msg), "Grid Clone: %d x ? (press 2nd digit 1-9)", digit);
                if (g_macUI) [g_macUI setStatusText:msg];
                return nil;
            }
        } else if (g_macGridCols > 0) {
            g_macGridCols = 0;
        }

        if (vk == 0) return event;

        // 2. Standard plugin hotkeys
        if (cfg.MatchHotkey(cfg.GetOpenUiHotkey(), vk, mod)) {
            AppContext appContext(MakeCropMarksAIPlugin::GetInstance().GetPluginRef());
            MakeCropMarksAIPlugin::GetInstance().TogglePanel();
            return nil;
        }
        if (cfg.MatchHotkey(cfg.GetQuickApplyHotkey(), vk, mod)) {
            AppContext appContext(MakeCropMarksAIPlugin::GetInstance().GetPluginRef());
            MakeCropMarksAIPlugin::GetInstance().ExecuteQuickApply();
            return nil;
        }
        if (cfg.MatchHotkey(cfg.GetAutoImposeHotkey(), vk, mod)) {
            AppContext appContext(MakeCropMarksAIPlugin::GetInstance().GetPluginRef());
            MakeCropMarksAIPlugin::GetInstance().ExecuteAutoImpose();
            return nil;
        }
        if (cfg.MatchHotkey(cfg.GetFullFillHotkey(), vk, mod)) {
            AppContext appContext(MakeCropMarksAIPlugin::GetInstance().GetPluginRef());
            MakeCropMarksAIPlugin::GetInstance().ExecuteFullFillImpose();
            return nil;
        }
        if (cfg.MatchHotkey(cfg.GetAutoImposeNoRotHotkey(), vk, mod)) {
            AppContext appContext(MakeCropMarksAIPlugin::GetInstance().GetPluginRef());
            MakeCropMarksAIPlugin::GetInstance().ExecuteAutoImposeNoRotate();
            return nil;
        }

        return event;
    }] retain];
}

static void RemoveMacKeyboardMonitor() {
    if (g_localKeyMonitor != nil) {
        [NSEvent removeMonitor:g_localKeyMonitor];
        [g_localKeyMonitor release];
        g_localKeyMonitor = nil;
    }
}

// ============================================================================
// MakeCropMarksAIPlugin Implementation (macOS)
// ============================================================================
MakeCropMarksAIPlugin& MakeCropMarksAIPlugin::GetInstance() {
    static MakeCropMarksAIPlugin instance;
    return instance;
}

MakeCropMarksAIPlugin::MakeCropMarksAIPlugin()
    : m_pluginRef(nullptr),
      m_panelRef(nullptr),
      m_hPanelDlg(nullptr),
      m_hBrightnessNotifier(nullptr),
      m_hMenuWindow(nullptr),
      m_hMenuCreate(nullptr),
      m_hMenuQuickApply(nullptr),
      m_hMenuSettings(nullptr),
      m_hMenuAbout(nullptr) {}

MakeCropMarksAIPlugin::~MakeCropMarksAIPlugin() {}

SPErr MakeCropMarksAIPlugin::StartupPlugin(void* message) {
    (void)message;
    @autoreleasepool {
        PluginLog("[MakeCropMarksAIPlugin Mac] StartupPlugin starting...");

        CreateDockablePanel();
        AddMenuItems();

        if (sAINotifier) {
            sAINotifier->AddNotifier(m_pluginRef, "CropMarksAIPlugin",
                                     kAIUIBrightnessChangedNotifier, &m_hBrightnessNotifier);
            sAINotifier->AddNotifier(m_pluginRef, "CropMarksAIPlugin_DocNew",
                                     kAIDocumentNewNotifier, &m_hDocNewNotifier);
            sAINotifier->AddNotifier(m_pluginRef, "CropMarksAIPlugin_DocOpened",
                                     kAIDocumentOpenedNotifier, &m_hDocOpenedNotifier);
        }

        InstallMacKeyboardMonitor();
        UpdateUI();
        return kSPNoError;
    }
}

SPErr MakeCropMarksAIPlugin::ShutdownPlugin(void* message) {
    (void)message;
    @autoreleasepool {
        PluginLog("[MakeCropMarksAIPlugin Mac] ShutdownPlugin starting...");
        RemoveMacKeyboardMonitor();

        if (g_macUI) {
            if (g_macUI->rootView) {
                [g_macUI->rootView removeFromSuperview];
            }
            [g_macUI release];
            g_macUI = nil;
        }
        m_hPanelDlg = nullptr;

        if (m_panelRef && sAIPanel) {
            sAIPanel->Destroy(m_panelRef);
            m_panelRef = nullptr;
        }
        return kSPNoError;
    }
}

SPErr MakeCropMarksAIPlugin::Notify(void* message) {
    if (!message) return 1;
    @autoreleasepool {
        AINotifierMessage* notifMsg = static_cast<AINotifierMessage*>(message);
        if (notifMsg->notifier == m_hBrightnessNotifier) {
            if (g_macUI) [g_macUI applyTheme];
        } else if ((m_hDocNewNotifier && notifMsg->notifier == m_hDocNewNotifier) ||
                   (m_hDocOpenedNotifier && notifMsg->notifier == m_hDocOpenedNotifier)) {
            m_lastScannedDoc = nullptr;
            ConfigManager::GetInstance().SetDocumentSpots({});
            if (g_macUI) {
                PopulateLayersCombo();
                if (m_currentTab == kTabPantones) {
                    EnsureSpotsScannedForCurrentDoc(true);
                    PopulatePantonesList();
                }
            }
        }
        return kNoErr;
    }
}

SPErr MakeCropMarksAIPlugin::CreateDockablePanel() {
    if (!sAIPanel) {
        PluginLog("[CreateDockablePanel Mac FAIL] sAIPanel is NULL!");
        return 1;
    }

    AISize initSize = { 248, 610 };
    AIErr err = sAIPanel->Create(
        m_pluginRef,
        ai::UnicodeString("CropMarksAIPanel"),
        ai::UnicodeString("CropMarksAI"),
        1,
        initSize,
        true,
        nullptr,
        this,
        m_panelRef
    );

    if (err != kNoErr || !m_panelRef) {
        PluginLog("[CreateDockablePanel Mac FAIL] sAIPanel->Create error: %d", err);
        return 1;
    }

    AISize minS = { 236, 300 };
    AISize maxS = { 800, 1200 };
    AISize prefS = { 248, 624 };
    sAIPanel->SetSizes(m_panelRef, minS, prefS, prefS, maxS);
    sAIPanel->SetSVGIconResourceID(m_panelRef, 16300, 16301);

    sAIPanel->SetVisibilityChangedNotifyProc(m_panelRef, MacPanelVisibilityChangedProc);
    sAIPanel->SetSizeChangedNotifyProc(m_panelRef, MacPanelSizeChangedProc);
    sAIPanel->SetClosedNotifyProc(m_panelRef, MacPanelClosedProc);

    AIPanelPlatformWindow platView = nil;
    err = sAIPanel->GetPlatformWindow(m_panelRef, platView);
    if (err != kNoErr || !platView) {
        PluginLog("[CreateDockablePanel Mac FAIL] GetPlatformWindow returned nil (err=%d)!", err);
        return 1;
    }

    m_hPanelDlg = (void*)platView;

    g_macUI = [[CropMarksMacPanelController alloc] init];
    [g_macUI buildUIInParent:platView];

    int activeIdx = ConfigManager::GetInstance().GetActivePresetIndex();
    PresetItem curPreset = ConfigManager::GetInstance().GetPreset(activeIdx);
    PopulateUIFromParams(curPreset.params);
    [g_macUI->edPresetName setStringValue:[NSString stringWithUTF8String:curPreset.name.c_str()]];
    [g_macUI updatePresetButtonHighlights:activeIdx];

    SwitchTab(kTabMarks);
    PluginLog("[CreateDockablePanel Mac OK] NSView=%p", platView);
    return kSPNoError;
}

void MakeCropMarksAIPlugin::SwitchTab(int tabIndex) {
    if (tabIndex < kTabMarks || tabIndex > kTabSettings) return;
    m_currentTab = tabIndex;
    if (!g_macUI) return;

    [g_macUI->tabControl setSelectedSegment:tabIndex];
    UpdateTabVisibility();

    if (tabIndex == kTabPantones) {
        AppContext appContext(m_pluginRef);
        EnsureSpotsScannedForCurrentDoc(false);
        PopulatePantonesList();
    } else if (tabIndex == kTabSettings) {
        PopulateSettingsToUI();
        [g_macUI refreshHotkeySummary];
    }

    if (g_macUI->rootView) {
        [g_macUI relayoutForSize:[g_macUI->rootView bounds].size];
    }
}

void MakeCropMarksAIPlugin::UpdateTabVisibility() {
    if (!g_macUI) return;
    [g_macUI->tabMarksView    setHidden:(m_currentTab != kTabMarks)];
    [g_macUI->tabPantonesView setHidden:(m_currentTab != kTabPantones)];
    [g_macUI->tabSettingsView setHidden:(m_currentTab != kTabSettings)];
}

void MakeCropMarksAIPlugin::PopulateLayersCombo() {
    if (!g_macUI || !g_macUI->cmbLayer) return;
    NSPopUpButton* cmb = g_macUI->cmbLayer;

    NSString* prevTitle = [[cmb titleOfSelectedItem] retain];
    [cmb removeAllItems];
    [cmb addItemWithTitle:@"[ Current Layer ]"];
    [cmb addItemWithTitle:@"[ New: Crop Marks ]"];

    AIDocumentHandle doc = nullptr;
    if (sAIDocument && sAILayer && sAIDocument->GetDocument(&doc) == kNoErr && doc) {
        ai::int32 layerCount = 0;
        if (sAILayer->CountLayers(&layerCount) == kNoErr && layerCount > 0) {
            for (ai::int32 i = 0; i < layerCount; ++i) {
                AILayerHandle layer = nullptr;
                if (sAILayer->GetNthLayer(i, &layer) == kNoErr && layer) {
                    ai::UnicodeString title;
                    if (sAILayer->GetLayerTitle(layer, title) == kNoErr) {
                        std::string nm = title.as_UTF8();
                        if (!nm.empty()) {
                            [cmb addItemWithTitle:[NSString stringWithUTF8String:nm.c_str()]];
                        }
                    }
                }
            }
        }
    }

    if (prevTitle && [cmb indexOfItemWithTitle:prevTitle] >= 0) {
        [cmb selectItemWithTitle:prevTitle];
    } else {
        [cmb selectItemAtIndex:0];
    }
    [prevTitle release];
}

void MakeCropMarksAIPlugin::PopulatePantonesList() {
    if (!g_macUI) return;
    s_isPopulatingSpots = true;

    auto& cfg = ConfigManager::GetInstance();
    [g_macUI->chkInkC setState:(cfg.GetBarCyan()    ? NSControlStateValueOn : NSControlStateValueOff)];
    [g_macUI->chkInkM setState:(cfg.GetBarMagenta() ? NSControlStateValueOn : NSControlStateValueOff)];
    [g_macUI->chkInkY setState:(cfg.GetBarYellow()  ? NSControlStateValueOn : NSControlStateValueOff)];
    [g_macUI->chkInkK setState:(cfg.GetBarBlack()   ? NSControlStateValueOn : NSControlStateValueOff)];

    NSArray* existingSubviews = [[[g_macUI->spotsListContent subviews] copy] autorelease];
    for (NSView* sub in existingSubviews) {
        [sub removeFromSuperview];
    }
    [g_macUI->spotCheckboxes removeAllObjects];

    auto& spots = cfg.GetDocumentSpots();
    char countBuf[64];
    std::snprintf(countBuf, sizeof(countBuf), "%zu spot color(s) found in document", spots.size());
    [g_macUI->lblSpotsCount setStringValue:[NSString stringWithUTF8String:countBuf]];

    NSFont* font = [NSFont systemFontOfSize:11.0];
    CGFloat rowH = 22.0;
    CGFloat listW = [g_macUI->spotsScrollView contentSize].width;
    if (listW < 180.0) listW = 200.0;

    for (size_t i = 0; i < spots.size(); ++i) {
        const auto& sp = spots[i];
        std::string label = sp.name;
        if (sp.isTechnical) label += " [Technical / Skip]";

        NSButton* chk = [[[NSButton alloc] initWithFrame:NSMakeRect(6, 4 + i * rowH, listW - 12, 20)] autorelease];
        [chk setButtonType:NSButtonTypeSwitch];
        [chk setTitle:[NSString stringWithUTF8String:label.c_str()]];
        [chk setFont:font];
        [chk setTag:(NSInteger)i];
        [chk setState:(sp.isSelected ? NSControlStateValueOn : NSControlStateValueOff)];
        [chk setTarget:g_macUI];
        [chk setAction:@selector(onSpotCheckChanged:)];
        [g_macUI->spotsListContent addSubview:chk];
        [g_macUI->spotCheckboxes addObject:chk];
    }

    CGFloat totalH = 10.0 + spots.size() * rowH;
    if (totalH < [g_macUI->spotsScrollView contentSize].height) {
        totalH = [g_macUI->spotsScrollView contentSize].height;
    }
    [g_macUI->spotsListContent setFrameSize:NSMakeSize(listW, totalH)];

    s_isPopulatingSpots = false;
}

void MakeCropMarksAIPlugin::UpdateSpotsFromList() {
    if (!g_macUI) return;
    auto& cfg = ConfigManager::GetInstance();
    cfg.SetBarCyan([g_macUI->chkInkC state] == NSControlStateValueOn);
    cfg.SetBarMagenta([g_macUI->chkInkM state] == NSControlStateValueOn);
    cfg.SetBarYellow([g_macUI->chkInkY state] == NSControlStateValueOn);
    cfg.SetBarBlack([g_macUI->chkInkK state] == NSControlStateValueOn);

    auto& spots = cfg.GetDocumentSpots();
    NSUInteger cnt = [g_macUI->spotCheckboxes count];
    for (NSUInteger i = 0; i < cnt && i < spots.size(); ++i) {
        NSButton* chk = (NSButton*)[g_macUI->spotCheckboxes objectAtIndex:i];
        spots[i].isSelected = ([chk state] == NSControlStateValueOn);
    }
}

void MakeCropMarksAIPlugin::PopulateSettingsToUI() {
    if (!g_macUI) return;
    auto& cfg = ConfigManager::GetInstance();

    auto setF = [](NSTextField* ed, double v) {
        if (!ed) return;
        std::string s = FormatTrimmedDouble(v);
        [ed setStringValue:[NSString stringWithUTF8String:s.c_str()]];
    };

    [g_macUI->cmbBarMode selectItemAtIndex:cfg.GetBarMode()];
    setF(g_macUI->edPatchW, cfg.GetPatchWidth());
    setF(g_macUI->edPatchH, cfg.GetPatchHeight());
    setF(g_macUI->edBarOffset, cfg.GetBarsOffset());
    setF(g_macUI->edBarGap, cfg.GetBarRepeatGap());
    [g_macUI->cmbBarLen selectItemAtIndex:cfg.GetBarLength()];
    [g_macUI->cmbBarOrder selectItemAtIndex:cfg.GetCropMarksLayerOrder()];

    setF(g_macUI->edRegDiam, cfg.GetRegCircleDiam());
    setF(g_macUI->edRegLen, cfg.GetRegCrossLength());
    setF(g_macUI->edRegStroke, cfg.GetRegStrokeWidth());
    [g_macUI->cmbRegStrokeUn selectItemAtIndex:cfg.GetRegStrokeUnits()];
    setF(g_macUI->edRegOffH, cfg.GetRegOffsetHor());
    setF(g_macUI->edRegOffV, cfg.GetRegOffsetVer());
    [g_macUI->cmbRegPos selectItemAtIndex:cfg.GetRegPositions()];
    [g_macUI->chkRegWhite setState:(cfg.GetRegWhiteUnderlay() ? NSControlStateValueOn : NSControlStateValueOff)];
    [g_macUI->cmbRegOrder selectItemAtIndex:cfg.GetCrossMarksLayerOrder()];

    [g_macUI->chkDocInfo setState:(cfg.GetDocInfo() ? NSControlStateValueOn : NSControlStateValueOff)];
    [g_macUI->chkDocTranslit setState:(cfg.GetDocInfoTranslit() ? NSControlStateValueOn : NSControlStateValueOff)];
    [g_macUI->chkDocWithBars setState:(cfg.GetDocInfoWithBars() ? NSControlStateValueOn : NSControlStateValueOff)];
    [g_macUI refreshHotkeySummary];
}

void MakeCropMarksAIPlugin::ReadSettingsFromUI() {
    if (!g_macUI) return;
    auto& cfg = ConfigManager::GetInstance();

    int bMode = (int)[g_macUI->cmbBarMode indexOfSelectedItem];
    if (bMode >= 0) {
        cfg.SetBarMode(bMode);
        if (bMode == kColorBarISO12647_7Mode) cfg.SetBarStandard(kStandardISO12647_7);
        else if (bMode == kColorBarISO12647_2Mode) cfg.SetBarStandard(kStandardISO12647_2);
    }
    cfg.SetPatchWidth(ParseEditDouble(g_macUI->edPatchW, 5.0));
    cfg.SetPatchHeight(ParseEditDouble(g_macUI->edPatchH, 5.0));
    cfg.SetBarsOffset(ParseEditDouble(g_macUI->edBarOffset, 2.0));
    cfg.SetBarRepeatGap(ParseEditDouble(g_macUI->edBarGap, 0.0));
    int bLen = (int)[g_macUI->cmbBarLen indexOfSelectedItem];
    if (bLen >= 0) cfg.SetBarLength(bLen);
    int bOrd = (int)[g_macUI->cmbBarOrder indexOfSelectedItem];
    if (bOrd >= 0) cfg.SetCropMarksLayerOrder(bOrd);

    cfg.SetRegCircleDiam(ParseEditDouble(g_macUI->edRegDiam, 4.0));
    cfg.SetRegCrossLength(ParseEditDouble(g_macUI->edRegLen, 6.0));
    cfg.SetRegStrokeWidth(ParseEditDouble(g_macUI->edRegStroke, 0.10));
    int rUn = (int)[g_macUI->cmbRegStrokeUn indexOfSelectedItem];
    if (rUn >= 0) cfg.SetRegStrokeUnits(rUn);
    cfg.SetRegOffsetHor(ParseEditDouble(g_macUI->edRegOffH, 2.0));
    cfg.SetRegOffsetVer(ParseEditDouble(g_macUI->edRegOffV, 2.0));
    int rPos = (int)[g_macUI->cmbRegPos indexOfSelectedItem];
    if (rPos >= 0) cfg.SetRegPositions(rPos);
    cfg.SetRegWhiteUnderlay([g_macUI->chkRegWhite state] == NSControlStateValueOn);
    int rOrd = (int)[g_macUI->cmbRegOrder indexOfSelectedItem];
    if (rOrd >= 0) cfg.SetCrossMarksLayerOrder(rOrd);

    cfg.SetDocInfo([g_macUI->chkDocInfo state] == NSControlStateValueOn);
    cfg.SetDocInfoTranslit([g_macUI->chkDocTranslit state] == NSControlStateValueOn);
    cfg.SetDocInfoWithBars([g_macUI->chkDocWithBars state] == NSControlStateValueOn);
}

void MakeCropMarksAIPlugin::PopulateUIFromParams(const CropMarkParams& p) {
    if (!g_macUI) return;

    auto setC = [](NSButton* b, bool v) {
        if (b) [b setState:(v ? NSControlStateValueOn : NSControlStateValueOff)];
    };
    auto setF = [](NSTextField* ed, double v) {
        if (!ed) return;
        std::string s = FormatTrimmedDouble(v);
        [ed setStringValue:[NSString stringWithUTF8String:s.c_str()]];
    };

    setC(g_macUI->chkTL, p.dirs.topLeft);     setC(g_macUI->chkTC, p.dirs.topCenter);     setC(g_macUI->chkTR, p.dirs.topRight);
    setC(g_macUI->chkBL, p.dirs.bottomLeft);  setC(g_macUI->chkBC, p.dirs.bottomCenter);  setC(g_macUI->chkBR, p.dirs.bottomRight);
    setC(g_macUI->chkLT, p.dirs.leftTop);     setC(g_macUI->chkLC, p.dirs.leftCenter);     setC(g_macUI->chkLB, p.dirs.leftBottom);
    setC(g_macUI->chkRT, p.dirs.rightTop);    setC(g_macUI->chkRC, p.dirs.rightCenter);    setC(g_macUI->chkRB, p.dirs.rightBottom);

    setF(g_macUI->edLenVer, p.lengthVer);
    setF(g_macUI->edLenHor, p.lengthHor);
    setF(g_macUI->edOffVer, p.offsetVer);
    setF(g_macUI->edOffHor, p.offsetHor);
    setF(g_macUI->edBleedVer, p.bleedVer);
    setF(g_macUI->edBleedHor, p.bleedHor);
    setF(g_macUI->edStroke, p.strokeWidth);

    [g_macUI->cmbUnits selectItemAtIndex:p.units];
    [g_macUI->cmbStrokeUnits selectItemAtIndex:p.strokeUnits];

    setC(g_macUI->chkPerimeterOnly, p.perimeterOnly);
    setC(g_macUI->chkWhiteContour, p.whiteContour);
    setC(g_macUI->chkRegMarks, p.regMarks);
    setC(g_macUI->chkBarsLong, p.colorBarsLong);
    setC(g_macUI->chkBarsShort, p.colorBarsShort);

    [g_macUI->cmbTarget selectItemAtIndex:p.targetMode];
    [g_macUI->cmbBounds selectItemAtIndex:p.boundsMode];
    [g_macUI->cmbGroup  selectItemAtIndex:p.groupMode];

    PopulateLayersCombo();
    if (p.layerMode == kLayerCurrent || p.layerName.empty()) {
        [g_macUI->cmbLayer selectItemAtIndex:0];
    } else if (p.layerName == "Crop Marks") {
        [g_macUI->cmbLayer selectItemAtIndex:1];
    } else {
        NSString* targetTitle = [NSString stringWithUTF8String:p.layerName.c_str()];
        NSInteger idx = [g_macUI->cmbLayer indexOfItemWithTitle:targetTitle];
        [g_macUI->cmbLayer selectItemAtIndex:(idx >= 0 ? idx : 0)];
    }
}

void MakeCropMarksAIPlugin::ReadParamsFromUI(CropMarkParams& p) {
    if (!g_macUI) return;

    auto getC = [](NSButton* b) -> bool {
        return b && ([b state] == NSControlStateValueOn);
    };

    p.dirs.topLeft      = getC(g_macUI->chkTL);
    p.dirs.topCenter    = getC(g_macUI->chkTC);
    p.dirs.topRight     = getC(g_macUI->chkTR);
    p.dirs.bottomLeft   = getC(g_macUI->chkBL);
    p.dirs.bottomCenter = getC(g_macUI->chkBC);
    p.dirs.bottomRight  = getC(g_macUI->chkBR);
    p.dirs.leftTop      = getC(g_macUI->chkLT);
    p.dirs.leftCenter   = getC(g_macUI->chkLC);
    p.dirs.leftBottom   = getC(g_macUI->chkLB);
    p.dirs.rightTop     = getC(g_macUI->chkRT);
    p.dirs.rightCenter  = getC(g_macUI->chkRC);
    p.dirs.rightBottom  = getC(g_macUI->chkRB);

    p.lengthVer   = ParseEditDouble(g_macUI->edLenVer, 5.0);
    p.lengthHor   = ParseEditDouble(g_macUI->edLenHor, 5.0);
    p.offsetVer   = ParseEditDouble(g_macUI->edOffVer, 2.0);
    p.offsetHor   = ParseEditDouble(g_macUI->edOffHor, 2.0);
    p.bleedVer    = ParseEditDouble(g_macUI->edBleedVer, 0.0);
    p.bleedHor    = ParseEditDouble(g_macUI->edBleedHor, 0.0);
    p.strokeWidth = ParseEditDouble(g_macUI->edStroke, 0.25);

    p.units = (int)[g_macUI->cmbUnits indexOfSelectedItem];
    if (p.units < 0) p.units = kUnitsMM;
    p.strokeUnits = (int)[g_macUI->cmbStrokeUnits indexOfSelectedItem];
    if (p.strokeUnits < 0) p.strokeUnits = kUnitsPT;

    p.perimeterOnly  = getC(g_macUI->chkPerimeterOnly);
    p.whiteContour   = getC(g_macUI->chkWhiteContour);
    p.regMarks       = getC(g_macUI->chkRegMarks);
    p.colorBarsLong  = getC(g_macUI->chkBarsLong);
    p.colorBarsShort = getC(g_macUI->chkBarsShort);

    p.targetMode = (int)[g_macUI->cmbTarget indexOfSelectedItem];
    p.boundsMode = (int)[g_macUI->cmbBounds indexOfSelectedItem];
    p.groupMode  = (int)[g_macUI->cmbGroup  indexOfSelectedItem];

    int layerSel = (int)[g_macUI->cmbLayer indexOfSelectedItem];
    if (layerSel <= 0) {
        p.layerMode = kLayerCurrent;
        p.layerName = "";
    } else {
        NSString* title = [g_macUI->cmbLayer titleOfSelectedItem];
        p.layerMode = kLayerSpecific;
        if ([title isEqualToString:@"[ New: Crop Marks ]"]) {
            p.layerName = "Crop Marks";
        } else {
            p.layerName = title ? [title UTF8String] : "";
        }
    }

    auto& cfg = ConfigManager::GetInstance();
    p.barRepeatGap         = cfg.GetBarRepeatGap();
    p.barsOffset           = cfg.GetBarsOffset();
    p.crossOffset          = cfg.GetCrossOffset();
    p.cropMarksLayerOrder  = cfg.GetCropMarksLayerOrder();
    p.crossMarksLayerOrder = cfg.GetCrossMarksLayerOrder();
    p.barLength            = cfg.GetBarLength();
    p.barStandard          = cfg.GetBarStandard();
    p.docInfo              = cfg.GetDocInfo();
    p.docInfoTranslit      = cfg.GetDocInfoTranslit();
    p.docInfoWithBars      = cfg.GetDocInfoWithBars();

    p.barMode       = cfg.GetBarMode();
    p.patchWidth    = cfg.GetPatchWidth();
    p.patchHeight   = cfg.GetPatchHeight();
    p.barCyan       = cfg.GetBarCyan();
    p.barMagenta    = cfg.GetBarMagenta();
    p.barYellow     = cfg.GetBarYellow();
    p.barBlack      = cfg.GetBarBlack();
    p.selectedSpots = cfg.GetDocumentSpots();

    p.regCircleDiam    = cfg.GetRegCircleDiam();
    p.regCrossLength   = cfg.GetRegCrossLength();
    p.regStrokeWidth   = cfg.GetRegStrokeWidth();
    p.regStrokeUnits   = cfg.GetRegStrokeUnits();
    p.regOffsetHor     = cfg.GetRegOffsetHor();
    p.regOffsetVer     = cfg.GetRegOffsetVer();
    p.regPositions     = cfg.GetRegPositions();
    p.regWhiteUnderlay = cfg.GetRegWhiteUnderlay();
}

void MakeCropMarksAIPlugin::EnsureSpotsScannedForCurrentDoc(bool forceRescan) {
    AIDocumentHandle curDoc = nullptr;
    if (sAIDocument) sAIDocument->GetDocument(&curDoc);
    if (!curDoc && sAIDocumentList) {
        ai::int32 docCount = 0;
        if (sAIDocumentList->Count(&docCount) == kNoErr && docCount > 0) {
            sAIDocumentList->GetNthDocument(&curDoc, 0);
        }
    }
    if (!forceRescan && curDoc && curDoc == m_lastScannedDoc) {
        return;
    }

    bool sameDoc = (curDoc != nullptr && curDoc == m_lastScannedDoc);
    auto prevSpots = ConfigManager::GetInstance().GetDocumentSpots();
    auto spots = CropMarkEngine::GetInstance().ScanDocumentPantones();

    if (sameDoc && !prevSpots.empty()) {
        for (auto& sp : spots) {
            for (const auto& old : prevSpots) {
                if (strcasecmp(sp.name.c_str(), old.name.c_str()) == 0) {
                    sp.isSelected = old.isSelected;
                    break;
                }
            }
        }
    }
    ConfigManager::GetInstance().SetDocumentSpots(spots);
    m_lastScannedDoc = curDoc;
}

void MakeCropMarksAIPlugin::ExecuteCreateMarks() {
    AppContext appContext(m_pluginRef);
    EnsureSpotsScannedForCurrentDoc(false);
    CropMarkParams p;
    ReadParamsFromUI(p);
    ConfigManager::GetInstance().SetActiveParams(p);

    CropMarkResult res = CropMarkEngine::GetInstance().CreateCropMarks(p);
    if (g_macUI) [g_macUI setStatusText:res.message];
}

void MakeCropMarksAIPlugin::ExecuteQuickApply() {
    if (g_macUI) {
        ExecuteCreateMarks();
        return;
    }
    AppContext appContext(m_pluginRef);
    EnsureSpotsScannedForCurrentDoc(false);
    auto p = ConfigManager::GetInstance().GetActiveParams();
    p.selectedSpots = ConfigManager::GetInstance().GetDocumentSpots();
    CropMarkResult res = CropMarkEngine::GetInstance().CreateCropMarks(p);
    if (g_macUI) [g_macUI setStatusText:res.message];
}

void MakeCropMarksAIPlugin::ExecuteGridClone(int cols, int rows) {
    AppContext appContext(m_pluginRef);
    int boundsMode = ConfigManager::GetInstance().GetActiveParams().boundsMode;
    if (g_macUI && g_macUI->cmbBounds) {
        int bSel = (int)[g_macUI->cmbBounds indexOfSelectedItem];
        if (bSel == 0 || bSel == 1) boundsMode = bSel;
    }
    CropMarkResult res = CropMarkEngine::GetInstance().CloneSelectionGrid(cols, rows, boundsMode);
    if (g_macUI) [g_macUI setStatusText:res.message];
}

void MakeCropMarksAIPlugin::ExecuteAutoImpose() {
    AppContext appContext(m_pluginRef);
    EnsureSpotsScannedForCurrentDoc(false);
    auto& cfg = ConfigManager::GetInstance();
    CropMarkParams p;
    if (g_macUI) {
        ReadParamsFromUI(p);
        cfg.SetActiveParams(p);
    } else {
        p = cfg.GetActiveParams();
        p.selectedSpots = cfg.GetDocumentSpots();
    }
    CropMarkResult res = CropMarkEngine::GetInstance().AutoImposeAndMarks(
        p, cfg.GetAutoImposeMarginMm(), cfg.GetAutoImposeAutoRotate(), cfg.GetAutoImposeGroupCenter());
    if (g_macUI) [g_macUI setStatusText:res.message];
}

void MakeCropMarksAIPlugin::ExecuteFullFillImpose() {
    AppContext appContext(m_pluginRef);
    EnsureSpotsScannedForCurrentDoc(false);
    auto& cfg = ConfigManager::GetInstance();
    CropMarkParams p;
    if (g_macUI) {
        ReadParamsFromUI(p);
        cfg.SetActiveParams(p);
    } else {
        p = cfg.GetActiveParams();
        p.selectedSpots = cfg.GetDocumentSpots();
    }
    CropMarkResult res = CropMarkEngine::GetInstance().FullFillImposeAndMarks(
        p, cfg.GetAutoImposeMarginMm(), cfg.GetAutoImposeGroupCenter());
    if (g_macUI) [g_macUI setStatusText:res.message];
}

void MakeCropMarksAIPlugin::ExecuteAutoImposeNoRotate() {
    AppContext appContext(m_pluginRef);
    EnsureSpotsScannedForCurrentDoc(false);
    auto& cfg = ConfigManager::GetInstance();
    CropMarkParams p;
    if (g_macUI) {
        ReadParamsFromUI(p);
        cfg.SetActiveParams(p);
    } else {
        p = cfg.GetActiveParams();
        p.selectedSpots = cfg.GetDocumentSpots();
    }
    CropMarkResult res = CropMarkEngine::GetInstance().AutoImposeAndMarks(
        p, cfg.GetAutoImposeMarginMm(), false, cfg.GetAutoImposeGroupCenter());
    if (g_macUI) [g_macUI setStatusText:res.message];
}

void MakeCropMarksAIPlugin::TogglePanel() {
    if (!m_panelRef || !sAIPanel) return;
    AIBoolean isShown = false;
    sAIPanel->IsShown(m_panelRef, isShown);
    sAIPanel->Show(m_panelRef, !isShown);
}

void MakeCropMarksAIPlugin::UpdateUI() {
    if (g_macUI && g_macUI->rootView) {
        [g_macUI->rootView setNeedsDisplay:YES];
    }
}

SPErr MakeCropMarksAIPlugin::AddMenuItems() {
    if (!sAIMenu) return 1;

    AIPlatformAddMenuItemDataUS windowData;
    windowData.groupName = kToolPalettesMenuGroup;
    windowData.itemText = ai::UnicodeString("CropMarksAI");
    sAIMenu->AddMenuItem(m_pluginRef, "CropMarksAI_Window", &windowData, kMenuItemWantsUpdateOption, &m_hMenuWindow);

    AIPlatformAddMenuItemDataUS objCreateData;
    objCreateData.groupName = kObjectUtilsMenuGroup;
    objCreateData.itemText = ai::UnicodeString("Create Crop Marks...");
    sAIMenu->AddMenuItem(m_pluginRef, "CropMarksAI_Create", &objCreateData, kMenuItemNoOptions, &m_hMenuCreate);

    AIPlatformAddMenuItemDataUS objQuickData;
    objQuickData.groupName = kObjectUtilsMenuGroup;
    objQuickData.itemText = ai::UnicodeString("Quick Apply Crop Marks");
    sAIMenu->AddMenuItem(m_pluginRef, "CropMarksAI_Quick", &objQuickData, kMenuItemNoOptions, &m_hMenuQuickApply);

    AIPlatformAddMenuItemDataUS objAutoImpData;
    objAutoImpData.groupName = kObjectUtilsMenuGroup;
    objAutoImpData.itemText = ai::UnicodeString("Auto Impose + Crop Marks");
    sAIMenu->AddMenuItem(m_pluginRef, "CropMarksAI_AutoImpose", &objAutoImpData, kMenuItemNoOptions, &g_hMenuAutoImpose);

    AIPlatformAddMenuItemDataUS objFullFillData;
    objFullFillData.groupName = kObjectUtilsMenuGroup;
    objFullFillData.itemText = ai::UnicodeString("Full Fill Sheet + Crop Marks");
    sAIMenu->AddMenuItem(m_pluginRef, "CropMarksAI_FullFill", &objFullFillData, kMenuItemNoOptions, &g_hMenuFullFill);

    AIPlatformAddMenuItemDataUS objSettingsData;
    objSettingsData.groupName = kObjectUtilsMenuGroup;
    objSettingsData.itemText = ai::UnicodeString("CropMarksAI Settings...");
    sAIMenu->AddMenuItem(m_pluginRef, "CropMarksAI_Settings", &objSettingsData, kMenuItemNoOptions, &m_hMenuSettings);

    return kSPNoError;
}

SPErr MakeCropMarksAIPlugin::GoMenuItem(void* message) {
    AIMenuMessage* menuMsg = static_cast<AIMenuMessage*>(message);
    if (!menuMsg) return 1;

    if (menuMsg->menuItem == m_hMenuWindow) {
        TogglePanel();
    } else if (menuMsg->menuItem == m_hMenuCreate) {
        if (m_panelRef && sAIPanel) sAIPanel->Show(m_panelRef, true);
    } else if (menuMsg->menuItem == m_hMenuQuickApply) {
        ExecuteQuickApply();
    } else if (g_hMenuAutoImpose && menuMsg->menuItem == g_hMenuAutoImpose) {
        ExecuteAutoImpose();
    } else if (g_hMenuFullFill && menuMsg->menuItem == g_hMenuFullFill) {
        ExecuteFullFillImpose();
    } else if (menuMsg->menuItem == m_hMenuSettings) {
        if (ConfigManager::GetInstance().ShowSettingsDialog(m_hPanelDlg, 1.0f) && g_macUI) {
            PopulateSettingsToUI();
            [g_macUI refreshHotkeySummary];
        }
    }
    return kSPNoError;
}

SPErr MakeCropMarksAIPlugin::UpdateMenuItem(void* message) {
    AIMenuMessage* menuMsg = static_cast<AIMenuMessage*>(message);
    if (!menuMsg || !sAIMenu) return 1;

    if (menuMsg->menuItem == m_hMenuWindow && m_panelRef && sAIPanel) {
        AIBoolean isShown = false;
        sAIPanel->IsShown(m_panelRef, isShown);
        sAIMenu->CheckItem(m_hMenuWindow, isShown != 0);
    }
    return kSPNoError;
}

void MakeCropMarksAIPlugin::OnVisibilityChanged(bool isVisible) {
    if (m_hMenuWindow && sAIMenu) {
        sAIMenu->CheckItem(m_hMenuWindow, isVisible);
    }
}

#endif // __APPLE__
