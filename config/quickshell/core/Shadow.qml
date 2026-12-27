pragma Singleton
import QtQuick
import "ShadowGeometry.js" as Geometry

// Shadow-spec factory. Build a spec from plain numbers; Geometry clamps them.
QtObject {
  function spec(alpha, blur, offsetY, shadowColor) {
    var s = Geometry.spec({
      "popup.shadow-alpha": alpha,
      "popup.shadow-blur": blur,
      "popup.shadow-offset-y": offsetY,
    }, "popup")
    var c = Qt.color(shadowColor || "#000000")
    s.color = Qt.rgba(c.r, c.g, c.b, c.a * s.alpha)
    s.enabled = s.enabled && s.color.a > 0
    if (!s.enabled) s.left = s.right = s.top = s.bottom = 0
    return s
  }
}
