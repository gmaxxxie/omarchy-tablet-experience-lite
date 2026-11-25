import QtQuick
import qs.Commons
import qs.Ui

// The keyboard-driven tablet-mode section of the tablet-controls popup.
//
// v2.5: one pick-one-of-three group instead of two independent toggles —
//   跟随键盘  the folio keyboard decides: attach → laptop, detach → tablet
//   平板      pin tablet mode (turns auto-switch off)
//   笔记本    pin laptop mode (turns auto-switch off)
// Pinning a mode freezes it: attach/detach is ignored until 跟随键盘 is
// picked again. The header shows what tlit-kbdetect currently sees.
Column {
  id: root

  // The plugin service (maxt.tablet-lite). Null while the widget is being
  // created; every action is guarded so the section renders either way.
  property var tablet: null

  width: parent ? parent.width : 0
  spacing: Style.spacing.md

  readonly property bool attached: root.tablet ? root.tablet.kbAttached : true
  readonly property bool tabletMode: root.tablet ? root.tablet.tabletMode : true
  readonly property bool autoSwitch: root.tablet ? root.tablet.autoSwitch : true

  function label(key, fallback) {
    return root.tablet ? root.tablet.t(key) : fallback
  }

  // Which of the three chips is lit.
  readonly property string value: root.autoSwitch ? "follow" : (root.tabletMode ? "tablet" : "laptop")

  PanelSectionHeader {
    width: parent.width
    text: root.label("kb.header", "Keyboard") + " · "
      + (root.attached
         ? root.label("kb.attached", "connected")
         : root.label("kb.detached", "detached"))
  }

  ButtonGroup {
    width: parent.width
    focusable: false
    fontSize: Style.font.title
    options: [
      { value: "follow", label: root.label("mode.follow", "Follow"),
        tooltip: root.label("kb.auto.tip", "Attach → laptop, detach → tablet") },
      { value: "tablet", label: root.label("mode.tablet", "Tablet"),
        tooltip: root.label("mode.tip", "Touch-only inputs + sensor rotation") },
      { value: "laptop", label: root.label("mode.laptop", "Laptop"),
        tooltip: root.label("mode.laptop.tip", "Physical keyboard attached") }
    ]
    value: root.value
    onChanged: function(v) {
      if (!root.tablet) return
      if (v === "follow") {
        root.tablet.setAutoSwitchMode(true)
      } else {
        // Pinning a mode must actually hold: turn the auto-switch off first,
        // otherwise the next keyboard probe would flip the mode back.
        if (root.autoSwitch) root.tablet.setAutoSwitchMode(false)
        root.tablet.setTabletMode(v === "tablet")
      }
    }
  }
}
