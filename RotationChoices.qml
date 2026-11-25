import QtQuick
import qs.Commons
import qs.Ui

// The rotation section of the tablet-controls popup.
//
// One choice among five, shown as the lit chip: Auto (sensor) is the first
// row and the default — the mode a detachable tablet is normally used in.
// Picking an angle turns sensor following off and pins the screen there. The
// four angles are the four 90° steps, so there is no separate ⟲/⟳ pair —
// SUPER+SHIFT+R and `rotationNext` / `rotationPrev` still step without
// opening the popup.
//
// The section header states the CURRENT rotation, so the popup answers
// "which way is it set" without reading the chips.
Column {
  id: root

  // The plugin service (maxt.tablet-lite). Null while the widget is being
  // created; every action is guarded so the section can render either way.
  property var tablet: null

  width: parent ? parent.width : 0
  spacing: Style.spacing.sm

  function label(key, fallback) {
    return root.tablet ? root.tablet.t(key) : fallback
  }

  // "Rotation · auto (sensor)" or "Rotation · 90°" — the state, in the header.
  readonly property string stateText: root.tablet
    ? (root.tablet.autoOrient
       ? root.label("rotate.auto", "Auto (sensor)")
       : root.tablet.rotationLabel(root.tablet.rotation))
    : ""

  PanelSectionHeader {
    width: parent.width
    text: root.label("rotate.header", "Rotation")
      + (root.stateText !== "" ? " · " + root.stateText : "")
  }

  Button {
    width: parent.width
    height: Style.space(40)
    iconText: "\uF14E"        // fa-compass
    text: root.label("rotate.auto", "Auto (sensor)")
    active: root.tablet ? root.tablet.autoOrient : false
    tooltipText: root.label("rotate.auto.tip", "Follow the accelerometer")
    onClicked: {
      if (root.tablet) root.tablet.setRotationPreset("auto")
    }
  }

  Row {
    id: angleRow
    width: parent.width
    spacing: Style.spacing.sm

    Repeater {
      model: ["0", "1", "2", "3"]

      delegate: Button {
        required property string modelData
        // Transform index -> degrees: 0/90/180/270. The old chips printed the
        // raw index ("1°", "2°", "3°") — a display bug, fixed by mapping here.
        readonly property var angleLabels: ["0°", "90°", "180°", "270°"]
        readonly property int angleIndex: Number(modelData)
        width: (angleRow.width - angleRow.spacing * 3) / 4
        height: Style.space(40)
        // Fixed labels: root.rotationLabel() answers "auto" while sensor
        // following is on, which would make all four buttons read "auto".
        text: angleLabels[angleIndex] || (modelData + "°")
        active: root.tablet
          ? (!root.tablet.autoOrient && root.tablet.rotation === modelData) : false
        onClicked: {
          if (root.tablet) root.tablet.setRotationPreset(modelData)
        }
      }
    }
  }
}
