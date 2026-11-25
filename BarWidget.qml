import QtQuick
import Quickshell
import qs.Commons
import qs.Ui

// Tablet Lite — bar widget (v2.5): ONE tablet button, in both orientations.
//
//   ▣  opens the tablet-controls popup; it lights up only when something is
//      actually open (keyboard layer mapped or the voice overlay showing).
//
// The popup carries every control as a pick-one-of-N group instead of
// independent toggles, so state switching reads directly:
//   Home            launcher row (opens the fullscreen Home and closes this)
//   触摸输入         [键盘][语音][关闭] — the mutual exclusion IS the group:
//                   picking one closes the other, [关闭] folds both
//   屏幕旋转        [自动（传感器）] + [0°][90°][180°][270°], current state in
//                   the section header
//   键盘            [跟随键盘][平板][笔记本] — follow the folio keyboard or
//                   pin a mode (pinning turns auto-switch off)
//
// v2.4's four separate bar icons (⌂ ⌨ 🎤 ▣) and the landscape/portrait split
// are gone: one icon to find, one popup, every state a lit chip.
Panel {
  id: root
  moduleName: "maxt.tablet-lite"
  ipcTarget: "maxt.tablet-lite-window"

  property var service: bar ? bar.shell.serviceFor("maxt.tablet-lite") : null

  // Live monitor transform from the service (1/3 = 90°/270° = portrait).
  readonly property bool portrait: root.service ? root.service.portrait : false

  // v2.3: the folio keyboard's presence is the tablet mode. The touch input
  // section only makes sense without a physical keyboard.
  readonly property bool tabletMode: root.service ? root.service.tabletMode : true

  // The bottom-strip state as ONE value for the touch-input group: which of
  // the two mutually exclusive inputs is up, or off. Derived, never written —
  // the service stays the single writer of its own state.
  readonly property string touchInput: !root.service ? "off"
    : root.service.vkVisible ? "vk"
    : root.service.voiceInputOpen ? "voice" : "off"

  implicitWidth: row.implicitWidth
  implicitHeight: row.implicitHeight

  function refresh() {
    if (root.service) root.service.pollVk()
  }

  // Labels come from the service so the bar follows the shell's language;
  // the fallbacks keep the widget readable before the service exists.
  function label(key, fallback) {
    return root.service ? root.service.t(key) : fallback
  }

  // Rotating back to landscape with the popup open would leave it anchored to
  // a hidden button; close on every such transition (the icon is mounted in
  // both orientations now, but the anchor still moves).
  onPortraitChanged: if (root.opened) root.close()

  Row {
    id: row
    anchors.centerIn: parent
    spacing: Style.spacing.xs

    // The only icon. Lit while a touch input is actually up (the keyboard
    // layer is mapped / the voice overlay is showing) or the popup is open —
    // NOT for sensor rotation: auto-rotate is the normal state and a
    // permanently lit icon says nothing.
    WidgetButton {
      id: tabletButton
      bar: root.bar
      text: "\uF10A"          // fa-tablet
      active: root.opened || root.touchInput !== "off"
      tooltipText: root.label("tablet.tip", "Tablet controls — home / keyboard / voice / rotation")
      onPressed: function() {
        root.toggle()
      }
    }
  }

  PopupCard {
    id: panel
    anchorItem: tabletButton
    owner: root
    bar: root.bar
    open: root.opened
    triggerMode: "click"
    contentWidth: panel.fittedContentWidth(Style.space(320))
    contentHeight: panel.fittedContentHeight(content.implicitHeight, Style.space(620))

    Column {
      id: content
      // The card pads its content itself (BorderSurface padding = popup
      // padding, counted by fittedContentHeight) — an extra anchors.margins
      // here double-padded the sides and overflowed the bottom edge by one
      // padding, so the last row of buttons sat on the window border.
      anchors.fill: parent
      spacing: Style.spacing.md

      // ---- Home ---------------------------------------------------------
      Button {
        width: parent.width
        height: Style.space(48)
        iconText: "\uF015"      // fa-house
        text: root.label("home.row", "Home")
        active: root.service ? root.service.homeOpen : false
        tooltipText: root.label("home.tip", "Home — touch launcher (favourites + search)")
        onClicked: {
          if (root.service) root.service.homeToggle()
          root.close()
        }
      }

      // ---- Touch input: keyboard / voice / off --------------------------
      // One group for the mutually exclusive pair: picking a chip opens that
      // input and the service folds the other; picking 关闭 folds both. The
      // lit chip IS the current state.
      PanelSectionHeader {
        width: parent.width
        visible: root.tabletMode
        text: root.label("touch.header", "Touch input")
      }

      ButtonGroup {
        width: parent.width
        visible: root.tabletMode
        focusable: false
        fontSize: Style.font.title
        options: [
          { value: "vk", label: root.label("touch.kb", "Keyboard"),
            tooltip: root.label("vk.tip.down", "On-screen keyboard") },
          { value: "voice", label: root.label("touch.voice", "Voice"),
            tooltip: root.label("voice.tip.down", "Hold to talk") },
          { value: "off", label: root.label("touch.off", "Off"),
            tooltip: root.label("touch.off.tip", "Fold both") }
        ]
        value: root.touchInput
        onChanged: function(v) {
          if (!root.service) return
          if (v === "vk") {
            if (!root.service.vkVisible) { root.service.showVk(); root.refresh() }
          } else if (v === "voice") {
            if (!root.service.voiceInputOpen) root.service.showVoiceInput()
          } else {
            if (root.service.vkVisible) { root.service.hideVk(); root.refresh() }
            if (root.service.voiceInputOpen) root.service.hideVoiceInput()
          }
        }
      }

      // ---- Rotation ------------------------------------------------------
      RotationChoices {
        tablet: root.service
      }

      // ---- Keyboard-driven mode -----------------------------------------
      KeyboardModeChoices {
        tablet: root.service
      }
    }
  }

  // The plugin service re-instantiates after every shell.json mutation
  // (plugin reload); keep the reference pointing at the CURRENT instance.
  Timer {
    id: serviceTimer
    interval: 1500
    running: true
    repeat: true
    triggeredOnStart: true
    onTriggered: {
      var current = bar ? bar.shell.serviceFor("maxt.tablet-lite") : null
      if (current !== root.service) root.service = current
    }
  }

  Component.onCompleted: console.log("MAXT-TABLET-LITE-WIDGET-ONLINE")
}
