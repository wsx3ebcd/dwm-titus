pragma Singleton
import QtQuick
import "BorderGeometry.js" as Geometry

// Border-spec factory for shell surfaces. A spec carries color, optional
// gradient and top/right/bottom/left widths, so renderers can choose the cheap
// Rectangle path or the Shape-ring path.
// shortcut: no theme-file lookups (omarchy shellValues); colors come from Theme. Add if themes need per-surface overrides.
QtObject {
  function none() { return flat("transparent", 0) }

  function flat(color, width) {
    return {
      color: color || "transparent",
      widths: Geometry.parseWidthSpec(width, 0),
      gradient: { colors: [], angle: 0, enabled: false },
    }
  }

  function cssColor(color, opacity) {
    var a = opacity === undefined || opacity === null ? 1 : Geometry.clampAlpha(opacity)
    if (color && typeof color === "object" && color.r !== undefined)
      return Qt.rgba(color.r, color.g, color.b, (color.a === undefined ? 1 : color.a) * a)
    var s = String(color || "").replace(/^\s+|\s+$/g, "")
    if (s.toLowerCase() === "transparent") return "transparent"
    return Geometry.canonicalColor(s, a)
  }

  function withWidth(spec, width) {
    if (!spec) return flat("transparent", 0)
    return { color: spec.color, gradient: spec.gradient, widths: Geometry.parseWidthSpec(width, 0) }
  }

  function isNone(spec) { return !spec || Geometry.maxWidth(spec.widths) <= 0 }
  function needsOverlay(spec) { return Geometry.needsOverlay(spec) }
  function canUseNative(spec) { return Geometry.canUseNative(spec) }
  function top(spec) { return spec && spec.widths ? spec.widths.top : 0 }
  function right(spec) { return spec && spec.widths ? spec.widths.right : 0 }
  function bottom(spec) { return spec && spec.widths ? spec.widths.bottom : 0 }
  function left(spec) { return spec && spec.widths ? spec.widths.left : 0 }
  function uniformWidth(spec) { return spec && spec.widths ? spec.widths.top : 0 }
  function color(spec) { return spec ? spec.color : "transparent" }
}
