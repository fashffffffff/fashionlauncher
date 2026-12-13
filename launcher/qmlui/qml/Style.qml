pragma Singleton
import QtQuick

// Resolved design tokens. Everything visual reads from here, and everything here
// comes from the active theme JSON, so a theme file controls the whole look.
QtObject {
    readonly property var c: Theme.colors
    readonly property var sh: Theme.shape
    readonly property var ty: Theme.type
    readonly property var bgCfg: Theme.background
    readonly property var mo: Theme.motion
    readonly property var lay: Theme.layout

    readonly property color bg: c.bg
    readonly property color surface: c.surface
    readonly property color surfaceHi: c.surfaceHi
    readonly property color line: c.line
    readonly property color text: c.text
    readonly property color textMuted: c.textMuted
    readonly property color accent: c.accent
    readonly property color onAccent: c.onAccent
    readonly property color danger: c.danger
    readonly property color success: c.success
    readonly property color scrim: c.scrim

    readonly property real radius: sh.radius
    readonly property real slotRadius: sh.slotRadius
    readonly property real slotSize: sh.slotSize
    readonly property bool dark: Theme.dark
    // Block language: important buttons are physical blocks with a visible lower face that press down.
    // Themes can flatten it with "shape": { "blockDepth": 0 }.
    readonly property real blockDepth: px(sh.blockDepth !== undefined ? sh.blockDepth : 5)
    // The lower face of a block of colour c: same hue, much darker (like the shaded side of a Minecraft block)
    function edge(c) { return Qt.darker(c, dark ? 1.9 : 1.35) }
    // Relative luminance (WCAG) and the more readable of two inks on a fill
    function lum(c) {
        const q = Qt.lighter(c, 1.0)
        const f = v => v <= 0.03928 ? v / 12.92 : Math.pow((v + 0.055) / 1.055, 2.4)
        return 0.2126 * f(q.r) + 0.7152 * f(q.g) + 0.0722 * f(q.b)
    }
    function contrast(a, b) { const x = lum(a), y = lum(b); return (Math.max(x, y) + 0.05) / (Math.min(x, y) + 0.05) }
    // The theme's preferred ink, unless it is hard to read on this fill (user themes get this wrong)
    function inkOn(fillColor, preferred) {
        if (contrast(fillColor, preferred) >= 4.5) return preferred
        return contrast(fillColor, "#FFFFFF") >= contrast(fillColor, "#111111") ? "#FFFFFF" : "#111111"
    }

    readonly property string display: ty.display
    readonly property string ui: ty.ui
    readonly property string mono: Qt.platform.os === "windows" ? "Consolas" : Qt.platform.os === "osx" ? "Menlo" : "monospace"
    readonly property real scale: ty.scale > 0 ? ty.scale : 1

    // Layout tokens: where navigation sits and how panels are drawn
    readonly property string navPosition: lay.navPosition === "right" ? "right" : "left"
    readonly property bool navCompact: lay.navStyle === "compact"
    readonly property string panelStyle: lay.panelStyle || "glass"     // glass | solid | outline
    readonly property real panelOpacity: lay.panelOpacity > 0 ? lay.panelOpacity : 0.78
    readonly property bool showHotbar: lay.showHotbar !== false
    // Fill color of a panel/card in the current panel style
    function panel(level) {
        const base = level > 0 ? surfaceHi : surface
        if (panelStyle === "solid") return base
        if (panelStyle === "outline") return alpha(bg, 0.35)
        return alpha(base, panelOpacity)
    }
    readonly property color panelBorder: panelStyle === "outline" ? alpha(text, 0.28) : alpha(text, 0.08)

    readonly property bool motion: mo.enabled !== false
    readonly property real speed: mo.speed > 0 ? mo.speed : 1

    // Type scale (perfect fourth, 1.333), multiplied by the user's UI scale
    function px(v) { return Math.round(v * scale) }
    readonly property int fontSmall: px(12)
    readonly property int fontBody: px(14)
    readonly property int fontLead: px(17)
    readonly property int fontTitle: px(22)
    readonly property int fontPageTitle: px(28)
    readonly property int fontHero: px(lay.heroSize > 0 ? lay.heroSize : 52)

    function dur(ms) { return motion ? ms / speed : 0 }
    function alpha(col, a) { const q = Qt.lighter(col, 1.0); return Qt.rgba(q.r, q.g, q.b, a) }
    function mix(a, b, t) {
        const x = Qt.lighter(a, 1.0), y = Qt.lighter(b, 1.0)
        return Qt.rgba(x.r + (y.r - x.r) * t, x.g + (y.g - x.g) * t, x.b + (y.b - x.b) * t, 1)
    }
}
