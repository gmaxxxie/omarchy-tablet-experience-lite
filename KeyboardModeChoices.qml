import QtQuick
import qs.Commons
import qs.Ui

// The keyboard / tablet-mode section shared by both bar popups (landscape
// rotation picker and portrait tablet controls).
//
// v2.3: the folio keyboard's presence is the tablet mode. This section shows
// what tlit-kbdetect currently sees, lets the automatic switching be turned
// off (the mode then stays where it is until the next toggle), and offers the
// manual tablet/laptop toggle for that case.
Column {
  id: root

  // The plugin service (maxt.tablet-lite). Null while the widget is being
  // created; every action is guarded so the section renders either way.
  property var tablet: null

  width: parent ? parent.width : 0
  spacing: Style.spacing.sm

  readonly property bool attached: root.tablet ? root.tablet.kbAttached : true
  readonly property bool tabletMode: root.tablet ? root.tablet.tabletMode : true
  readonly property bool autoSwitch: root.tablet ? root.tablet.autoSwitch : true

  function label(key, fallback) {
    return root.tablet ? root.tablet.t(key) : fallback
  }

  PanelSectionHeader {
    text: root.label("kb.header", "Keyboard") + " · "
      + (root.attached
         ? root.label("kb.attached", "connected")
         : root.label("kb.detached", "detached"))
  }

  Button {
    width: parent.width
    height: Style.space(40)
    iconText: "\uF11C"        // fa-keyboard
    text: root.autoSwitch
      ? root.label("kb.auto.on", "Auto switch mode · On")
      : root.label("kb.auto.off", "Auto switch mode · Off")
    active: root.autoSwitch
    tooltipText: root.label("kb.auto.tip", "Attach → laptop, detach → tablet")
    onClicked: {
      if (root.tablet) root.tablet.setAutoSwitchMode(!root.autoSwitch)
    }
  }

  Button {
    width: parent.width
    height: Style.space(40)
    iconText: "\uF10A"        // fa-tablet
    text: root.tabletMode
      ? root.label("mode.on", "Tablet mode · On")
      : root.label("mode.off", "Tablet mode · Off")
    active: root.tabletMode
    tooltipText: root.label("mode.tip", "Touch-only inputs + sensor rotation")
    onClicked: {
      if (root.tablet) root.tablet.setTabletMode(!root.tabletMode)
    }
  }
}
