class_name UiPalette
extends RefCounted
## The one table of colour tokens shared by the battle HUD, the options window and
## the tester palette, so every panel and widget reads the same value from one place
## instead of importing another class's constants.

#region Constants
## The flat panel fill shared by the tooltip slab, the options window and every popup.
const PANEL_BG: Color = Color(0.07, 0.08, 0.11, 0.97)
## The panel's accent border.
const PANEL_BORDER: Color = Color(0.45, 0.78, 0.95, 0.5)
## The fill of a heading band inside a panel.
const SECTION_BG: Color = Color(0.13, 0.19, 0.26, 1.0)
## Title ink on every panel.
const TITLE_COLOR: Color = Color(0.55, 0.86, 1.0)
## Section-heading ink inside a panel.
const SECTION_COLOR: Color = Color(0.62, 0.72, 0.85)
## Readout and body ink on a panel.
const READOUT_COLOR: Color = Color(0.80, 0.85, 0.93)
## Warning ink for a value past its cap or a destructive action.
const OVERFLOW_COLOR: Color = Color(1.0, 0.55, 0.45)
## Positive-state ink.
const READY_COLOR: Color = Color(0.55, 1.0, 0.68)
## Locked-state ink.
const LOCKED_COLOR: Color = Color(1.0, 0.72, 0.35)
## The idle fill of a keycap, a chip and a row control.
const KEYCAP_BG: Color = Color(0.11, 0.14, 0.20, 1.0)
## The hover fill of a keycap or chip.
const KEYCAP_HOVER_BG: Color = Color(0.16, 0.21, 0.29, 1.0)
## The pressed fill of a keycap or chip.
const KEYCAP_PRESSED_BG: Color = Color(0.09, 0.13, 0.19, 1.0)
## The resting border of a keycap or chip.
const KEYCAP_BORDER: Color = Color(0.34, 0.62, 0.80, 0.9)
## The accent border of a focused or active keycap.
const KEYCAP_ACTIVE_BORDER: Color = Color(0.62, 0.88, 1.0)
## The fill of a keycap or control the current choice has taken out of play.
const KEYCAP_DISABLED_BG: Color = Color(0.09, 0.10, 0.13, 1.0)
## The border of a disabled keycap or control.
const KEYCAP_DISABLED_BORDER: Color = Color(0.24, 0.27, 0.32, 0.9)
## The fill of a quick-cast bolt that is on.
const BOLT_ON_BG: Color = Color(0.10, 0.26, 0.34, 1.0)
## The border of a quick-cast bolt that is on.
const BOLT_ON_BORDER: Color = Color(0.45, 0.95, 1.0)
## The caption ink beside a control.
const CAPTION_COLOR: Color = Color(0.58, 0.66, 0.78)
## The accent ink of a toggle that is on.
const QUICK_CAST_ON_COLOR: Color = Color(0.45, 0.95, 1.0)
## The ink of a keycap waiting to capture the next press.
const CAPTURE_COLOR: Color = Color(1.0, 0.75, 0.38)
#endregion
