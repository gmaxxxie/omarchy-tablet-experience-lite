pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Wayland
import qs.Commons
import qs.Ui

// Tablet Lite — Home: the touch launcher Omarchy does not have.
//
// Two pages, one switch: FAVOURITES (long-press a tile to add or drop one) and
// ALL APPS (search + grid). A tap launches and closes; ✕ or Escape closes.
//
// This is the plugin's `menu` entry point, and that is deliberate: Omarchy 4.5
// hands `appLibrary` (search, sorting, an icon fallback for apps installed
// after the shell started, hidden-entry filtering, terminal routing and the
// launch-feedback OSD) only to plugins whose manifest has kind "menu". Using it
// means the launcher inherits Omarchy's own app list and launch path instead of
// re-reading .desktop files here — the same reason the rest of this plugin
// calls `omarchy dictation` instead of talking to a backend.
//
// Favourites are owned by the service (Service.qml) and persisted through
// `tlit-state`, so this file never does file I/O: the service stays the single
// writer of $XDG_STATE_HOME/tablet-lite/state.
//
// Focusing the search field raises the on-screen keyboard through the service
// (`tlit-vk`), and closing Home puts it back down if Home was what raised it —
// the launcher never leaves the keyboard stranded over the app it just opened.
Item {
  id: root

  // Injected by omarchy-shell for this entry point.
  property var shell: null
  property var manifest: null

  // Panel lifecycle contract the host calls: open(payloadJson) on summon,
  // close() on hide, and it reads `opened` for `omarchy-shell shell is-open`.
  property bool opened: false
  property string page: "home"     // "home" = favourites, "apps" = everything
  property string query: ""
  property string message: ""
  // Bumped on appLibrary.appsChanged() so the model below re-evaluates: the
  // library exposes functions, not a bindable model.
  property int appsRevision: 0
  // True while Home is the reason the on-screen keyboard is up.
  property bool vkRaisedByHome: false

  readonly property var tablet: root.shell ? root.shell.serviceFor("maxt.tablet-lite") : null
  readonly property var favorites: root.tablet ? root.tablet.favorites : []

  function open(payloadJson) {
    var payload = ({})
    try { payload = JSON.parse(payloadJson || "{}") } catch (e) { payload = ({}) }
    if (payload.page === "home" || payload.page === "apps") root.page = payload.page
    root.query = ""
    root.message = ""
    // A first run has no favourites yet; an empty page would read as broken.
    if (root.page === "home" && root.favorites.length === 0) root.page = "apps"
    root.opened = true
    // The bar's ⌂ highlight follows this immediately; the service's 5 s poll is
    // only the safety net for a close it never hears about.
    if (root.tablet) root.tablet.noteHomeOpen(true)
    searchField.forceActiveFocus()
  }

  function close() {
    root.opened = false
    if (root.tablet) root.tablet.noteHomeOpen(false)
    root.hideKeyboardIfRaised()
  }

  function toggle() {
    if (root.opened) root.close()
    else root.open("{}")
  }

  // ---- app library (Omarchy owns the list, the sort and the launch) --------

  readonly property var results: {
    root.appsRevision
    if (!root.shell || !root.shell.appLibrary) return []
    var rows = root.shell.appLibrary.sortedEntries(root.query)
    var out = []
    for (var i = 0; i < rows.length; i++) out.push(rows[i].entry)
    return out
  }

  // Favourites page = favourite ids resolved against the library, in the order
  // the user arranged them; a search overrides the page and shows results
  // wherever they are.
  readonly property var shown: {
    if (root.page === "apps" || root.query.length > 0) return root.results
    var out = []
    var favs = root.favorites
    for (var i = 0; i < favs.length; i++) {
      for (var j = 0; j < root.results.length; j++) {
        if (String(root.results[j].id) === String(favs[i])) { out.push(root.results[j]); break }
      }
    }
    return out
  }

  // Introspection for the plugin's own troubleshooting:
  //   omarchy-shell shell call maxt.tablet-lite debug ""
  // Reports what the launcher believes about the library and its layout, which
  // is the pair of things a "the launcher is empty / mis-sized" report needs.
  function debug(): string {
    return JSON.stringify({
      opened: root.opened,
      page: root.page,
      library: !!(root.shell && root.shell.appLibrary),
      query: root.query,
      favorites: root.favorites,
      results: root.results.length,
      shown: root.shown.length,
      windowW: panel.width,
      windowH: panel.height,
      columnW: column.width,
      columnH: column.height,
      gridW: grid.width,
      gridH: grid.height,
      gridCount: grid.count,
      cellW: grid.cellWidth
    })
  }

  function nameFor(entry) {
    return root.shell && root.shell.appLibrary
      ? root.shell.appLibrary.entryName(entry) : String((entry && entry.name) || "")
  }

  function iconFor(entry) {
    return root.shell && root.shell.appLibrary
      ? root.shell.appLibrary.iconSource(entry && entry.icon) : ""
  }

  function launch(entry) {
    if (!entry || !root.shell || !root.shell.appLibrary) return
    var name = root.nameFor(entry)
    root.close()
    root.shell.appLibrary.launch(String(entry.id || ""), name)
  }

  function toggleFavorite(entry) {
    if (!entry || !root.tablet) return
    var added = root.tablet.toggleFavorite(String(entry.id || ""))
    root.flash(added
      ? root.label("home.fav.added", "Added to favourites")
      : root.label("home.fav.removed", "Removed from favourites"))
  }

  function flash(text) {
    root.message = String(text)
    messageTimer.restart()
  }

  function label(key, fallback) {
    return root.tablet ? root.tablet.t(key) : fallback
  }

  // ---- on-screen keyboard ------------------------------------------------

  function raiseKeyboard() {
    if (!root.tablet || root.tablet.vkVisible) return
    root.tablet.showVk()
    root.vkRaisedByHome = true
  }

  function hideKeyboardIfRaised() {
    if (!root.vkRaisedByHome) return
    root.vkRaisedByHome = false
    if (root.tablet) root.tablet.hideVk()
  }

  Connections {
    target: root.shell ? root.shell.appLibrary : null
    function onAppsChanged() { root.appsRevision++ }
  }

  Timer {
    id: messageTimer
    interval: 1800
    repeat: false
    onTriggered: root.message = ""
  }

  // Full screen on the output that had focus (OverlayWindow resolves that),
  // above the bar, holding keyboard focus while open so search typing and
  // Escape work — including the keys wvkbd injects.
  OverlayWindow {
    id: panel
    shown: root.opened
    // Named so `hyprctl layers` (and the plugin's own layer probes) can tell
    // the launcher apart from other shell surfaces while it is open.
    WlrLayershell.namespace: "maxt-tablet-home"

    // Opaque on purpose: no wallpaper blending or blur cost, and the grid
    // stays legible on a rotated, scaled tablet display.
    Rectangle {
      anchors.fill: parent
      color: Color.menu.background
    }

    ColumnLayout {
      id: column
      anchors.fill: parent
      anchors.margins: Style.spacing.panelPadding
      spacing: Style.spacing.controlGap

      focus: true
      Keys.onEscapePressed: root.close()
      Keys.onPressed: function(event) {
        if (grid.count === 0) return
        if (event.key === Qt.Key_Down) { grid.moveCurrentIndexDown(); event.accepted = true }
        else if (event.key === Qt.Key_Up) { grid.moveCurrentIndexUp(); event.accepted = true }
        else if (event.key === Qt.Key_Left) { grid.moveCurrentIndexLeft(); event.accepted = true }
        else if (event.key === Qt.Key_Right) { grid.moveCurrentIndexRight(); event.accepted = true }
        else if (event.key === Qt.Key_Return || event.key === Qt.Key_Enter) {
          root.launch(root.shown[grid.currentIndex])
          event.accepted = true
        }
      }

      // ---- header: title + close ------------------------------------------
      RowLayout {
        Layout.fillWidth: true
        Layout.preferredHeight: Math.max(44, Style.space(44))
        spacing: Style.spacing.controlGap

        Text {
          Layout.fillWidth: true
          Layout.alignment: Qt.AlignVCenter
          verticalAlignment: Text.AlignVCenter
          text: root.page === "apps"
            ? root.label("home.title.apps", "Applications")
            : root.label("home.title", "Home")
          color: Color.menu.text
          font.family: Style.font.family
          font.pixelSize: Style.font.heading
          elide: Text.ElideRight
        }

        Button {
          Layout.preferredWidth: Math.max(44, Style.space(44))
          Layout.preferredHeight: Math.max(44, Style.space(44))
          iconText: "\uF00D"        // fa-xmark
          tooltipText: root.label("home.close", "Close")
          onClicked: root.close()
        }
      }

      // ---- search ----------------------------------------------------------
      TextField {
        id: searchField
        Layout.fillWidth: true
        Layout.preferredHeight: Math.max(46, Style.space(46))
        foreground: Color.menu.text
        accent: Color.accent
        placeholderText: root.label("home.search", "Search applications")
        text: root.query
        onTextEdited: {
          root.query = text
          grid.currentIndex = 0
        }
        // Tapping the field is how a tablet user says "I want to type".
        // Deliberately NOT on activeFocus: open() focuses the field so a docked
        // physical keyboard can search immediately, and raising the on-screen
        // keyboard there would cover the grid the launcher just drew.
        onPressed: root.raiseKeyboard()
      }

      // ---- pages + the one hint the gesture needs --------------------------
      RowLayout {
        Layout.fillWidth: true
        Layout.preferredHeight: Math.max(44, Style.space(44))
        spacing: Style.spacing.controlGap

        Button {
          Layout.fillWidth: true
          Layout.preferredHeight: Math.max(44, Style.space(44))
          text: root.label("home.favorites", "Favourites")
          selected: root.page === "home" && root.query.length === 0
          bordered: true
          onClicked: { root.query = ""; root.page = "home"; grid.currentIndex = 0 }
        }

        Button {
          Layout.fillWidth: true
          Layout.preferredHeight: Math.max(44, Style.space(44))
          text: root.label("home.apps", "All apps")
          selected: root.page === "apps" && root.query.length === 0
          bordered: true
          onClicked: { root.query = ""; root.page = "apps"; grid.currentIndex = 0 }
        }

        Text {
          Layout.fillWidth: true
          Layout.alignment: Qt.AlignVCenter
          verticalAlignment: Text.AlignVCenter
          horizontalAlignment: Text.AlignRight
          // The long-press gesture is invisible; say it once, on the page
          // where favourites are actually managed.
          visible: root.page === "home" && root.query.length === 0
          text: root.label("home.hint", "Hold an app to edit favourites")
          color: Util.alpha(Color.menu.text, 0.6)
          font.family: Style.font.family
          font.pixelSize: Style.font.caption
          elide: Text.ElideRight
        }
      }

      Text {
        Layout.fillWidth: true
        Layout.preferredHeight: root.message.length > 0 ? Style.font.bodySmall + 8 : 0
        Layout.maximumHeight: root.message.length > 0 ? Style.font.bodySmall + 8 : 0
        visible: root.message.length > 0
        text: root.message
        color: Color.accent
        font.family: Style.font.family
        font.pixelSize: Style.font.bodySmall
        elide: Text.ElideRight
      }

      // ---- the grid --------------------------------------------------------
      Item {
        Layout.fillWidth: true
        Layout.fillHeight: true

        GridView {
          id: grid
          anchors.fill: parent
          clip: true
          model: root.shown
          // Roughly 120-150 px tiles: 3 columns on a portrait tablet, up to 8
          // on a wide landscape one, without a fixed breakpoint table.
          cellWidth: Math.max(120, Math.floor(width / Math.max(3, Math.min(8, Math.floor(width / 150)))))
          cellHeight: Math.floor(cellWidth * 0.94)
          boundsBehavior: Flickable.StopAtBounds
          focus: false
          onCountChanged: if (currentIndex >= count) currentIndex = Math.max(0, count - 1)

          delegate: Item {
            id: tile
            required property int index
            required property var modelData
            width: grid.cellWidth
            height: grid.cellHeight

            readonly property bool currentTile: grid.currentIndex === tile.index

            Rectangle {
              id: card
              anchors.fill: parent
              anchors.margins: 5
              radius: 14
              color: tap.pressed
                ? Util.alpha(Color.accent, 0.25)
                : Util.alpha(Color.menu.text, tile.currentTile ? 0.10 : 0.04)
              border.width: tile.currentTile ? 2 : 1
              border.color: tile.currentTile
                ? Color.accent : Util.alpha(Color.menu.border, 0.45)

              Column {
                anchors.fill: parent
                anchors.margins: 8
                spacing: 6

                Image {
                  width: Math.min(parent.width, parent.height * 0.58)
                  height: width
                  anchors.horizontalCenter: parent.horizontalCenter
                  source: root.iconFor(tile.modelData)
                  sourceSize.width: Math.max(1, Math.round(width * 2))
                  sourceSize.height: Math.max(1, Math.round(height * 2))
                  fillMode: Image.PreserveAspectFit
                  smooth: true
                  asynchronous: true
                }

                Text {
                  width: parent.width
                  horizontalAlignment: Text.AlignHCenter
                  text: root.nameFor(tile.modelData)
                  color: Color.menu.text
                  font.family: Style.font.family
                  font.pixelSize: Style.font.bodySmall
                  wrapMode: Text.Wrap
                  maximumLineCount: 2
                  elide: Text.ElideRight
                }
              }

              // Tap = launch, long-press = add/remove a favourite. One handler
              // so a long press can never also launch.
              TapHandler {
                id: tap
                onTapped: {
                  grid.currentIndex = tile.index
                  root.launch(tile.modelData)
                }
                onLongPressed: root.toggleFavorite(tile.modelData)
              }
            }
          }
        }

        // Empty state: two different reasons, two different hints.
        Text {
          anchors.centerIn: parent
          width: parent.width * 0.8
          horizontalAlignment: Text.AlignHCenter
          wrapMode: Text.Wrap
          visible: grid.count === 0
          color: Util.alpha(Color.menu.text, 0.7)
          font.family: Style.font.family
          font.pixelSize: Style.font.body
          text: {
            if (root.query.length > 0) return root.label("home.empty.search", "No application matches that search")
            if (root.page === "home") return root.label("home.empty.favorites", "No favourites yet — hold an app in All apps to add it")
            return root.label("home.empty.apps", "No applications found")
          }
        }
      }
    }
  }
}
