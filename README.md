# Omarchy Tablet Lite

**The tablet core, reduced to what a touch screen needs and Omarchy does not
already do: a Home launcher, an on-screen keyboard, a touch trigger for
Omarchy's own dictation, screen rotation, and a single-window layout.** A lite
sibling of
[omarchy-tablet-experience](https://github.com/gmaxxxie/omarchy-tablet-experience),
for a 2-in-1 where the rest (the full laptop/tablet state machine, handwriting,
window close/move, bar decluttering) is noise. Unlike the full plugin it has no
separate modes to manage: the folio keyboard's presence is the mode (v2.3).

Chinese version: [README.zh-CN.md](README.zh-CN.md)

## What it does

- **Home launcher** — the bar **⌂** button opens a full-screen touch launcher:
  a **favourites** grid and an **all-apps** grid with a search field. Tap a tile
  to launch and close; **long-press** a tile to add or drop a favourite. The app
  list, its sort order, the icons (including apps installed after the shell
  started), the terminal routing and the launch feedback are Omarchy's own —
  `Home.qml` is the plugin's `menu` entry point, so the shell hands it
  `appLibrary` rather than this plugin re-reading `.desktop` files. Tapping the
  search field raises the on-screen keyboard, and closing Home folds it back
  down if Home raised it. Favourites live in `tlit-state` and survive restarts.

- **Single window** — the bar **⛶** button turns the tablet into one app at a
  time: the focused window is maximized on the internal display (Hyprland's
  internal maximized state, so the bar stays reachable), and following a new
  focus maximizes that one instead. Tapping it again puts **every** window this
  touched back exactly where it was. `tlit-single` writes the record *before*
  it changes a window and keeps it in a session-scoped journal, so a crashed or
  reloaded shell never strands a maximized window with nothing to restore.
  External displays, floating dialogs, pinned/grouped windows and special
  workspaces are never touched, and an application's own fullscreen request is
  respected.

- **Virtual keyboard** — `wvkbd-deskintl`, a wlroots-native keyboard with
  **Ctrl / Super / Alt / Shift / AltGr**, **F1–F12**, a **number row** (Chinese
  candidate selection) and **arrows**. Built for the tablet with a visible
  **▼ collapse key** so it can be folded away anywhere. Toggle with `SUPER+U`,
  the bar **⌨** button, or
  `omarchy-shell maxt.tablet-lite keyboardToggle`. wvkbd is the **only**
  backend: when the lite build is missing the helper says so instead of
  silently switching to a keyboard with different modifiers. The bar's
  keyboard highlight follows Hyprland's `openlayer` / `closelayer` events, so
  folding the keyboard away with its own **▼** key lights up immediately.
- **Keyboard-driven tablet mode (v2.3)** — attach/detach the folio keyboard and
  the UI follows: **detached → tablet** (the ⌨ / 🎤 bar buttons are shown and
  sensor-following rotation applies), **attached → laptop** (those buttons are
  hidden, an open keyboard or voice overlay folds away, and the sensor reader
  stops — the rotation preference is kept, so detaching resumes it). The signal
  is `tlit-kbdetect` re-read on a udev USB event (two probes, plus a 5 s safety
  poll), so a detach lands in about a tenth of a second. Besides the X12 id,
  a non-virtual input device with letter keys also counts, which covers
  external USB and Bluetooth keyboards (the legacy i8042 and ydotool devices are
  ignored; pin `OMARCHY_KB_VENDOR` / `OMARCHY_KB_PRODUCT` for strict-id
  matching). Both picker popups show the detected keyboard and carry the
  **auto-switch** and manual **tablet mode** toggles, so the behaviour can be
  frozen and switched by hand.
- **Voice input** — the bar **🎤** button opens a bottom hold-to-talk overlay.
  Press & hold → `omarchy dictation start`, release → `omarchy dictation stop`.
  That is Omarchy's own dictation command — the same one the `ALT+SPACE` /
  `Alt_R` / `F9` hotkeys run — so the backend choice (voxtype, superwhisper,
  …), its lock and the typing at the cursor (CJK works in terminals and every
  toolkit) stay Omarchy's business. This plugin adds **no dictation plumbing**:
  no backend probe, no state-file polling, no `voxtype record` fallback. When no
  backend is installed or selected, one OSD line says so
  (Setup ▸ Defaults ▸ Dictation). The overlay is still the full voice pad:
  **Delete / Clear / Enter** fix or submit the dictated line, the left-side
  **← → ↑ ↓** pad moves the caret through it, and the expandable **CLI keys**
  grid sends `esc` `/` `tab` `⇧tab` `⌃C` `⌃D` `⌃J` `⌃T` for pi / codex CLI on a
  touch-only screen — no keyboard needed. Clear is terminal-aware (readline
  `Ctrl+A`+`Ctrl+K` in a terminal, select-all+delete elsewhere).
- Voice and keyboard are **mutually exclusive**: opening one closes the other.
- **CLI keys + caret pad are voice-mode only** — they appear with the
  hold-to-talk overlay, where there is no keyboard, and fold away with it.
- **Rotation** — **one** bar button (**⟳**) opens a picker: **Auto (sensor)**,
  the default, plus 0° / 90° / 180° / 270° — the four angles are the four 90°
  steps, so no second pair of ⟲/⟳ buttons. `SUPER+SHIFT+R` still steps the
  display without opening the picker.
  Picking an angle turns sensor following off; Auto hands the screen back to
  `tlit-orient` (sysfs accelerometer, calibrated for the ThinkPad X12), which
  runs as **one long-lived reader** and reports only when the posture changes
  (no per-second process spawn). Every rotation **preserves the monitor scale**
  and keeps Hyprland's **touch calibration matrix** in step (`tlit-rotate`).
  The chosen angle and the auto flag are kept by `tlit-state` and survive shell
  restarts.

- **Lock screen** — the keyboard **auto-raises when the session locks** for
  password entry (fingerprint stays available), rendered above the Omarchy
  lock surface via `above_lock`. A floating **⌨** button right of the password
  field re-invokes it after the keyboard's **▼** key folds it away, and it is
  put back down on unlock. The keyboard is pre-started hidden at shell start
  so raising it under the lock never has to connect a new Wayland client.

- **Portrait-folded bar controls** — at 90°/270° the touch icons
  (home / keyboard / voice / rotate / single window) collapse into **one tablet
  button** whose popup carries the same actions at touch size; landscape keeps
  the direct one-tap icons. This stops the icons colliding with the
  clock on the narrower portrait bar.

- **Mousehop KVM switch** (its own bar widget, `maxt.mousehop` — installed
  next to this plugin, not inside it) — shows whether the software-KVM client
  is armed and flips it in one click. ON hands the pointer and keyboard to the
  peer machine as soon as the pointer crosses that edge (an InputCapture
  session, so local input is dropped while it lasts); OFF never captures at
  all. Same action as `SUPER+SHIFT+K`.

- **Folio touchpad rescue** — the X12 Detachable folio keyboard (Darfon
  `17ef:60fe`) carries two very different devices on one HID interface: the real
  touchpad (`BTN_TOOL_FINGER`/`DOUBLETAP`/`TRIPLETAP`, `ABS_MT_SLOT`,
  `ABS_MT_TRACKING_ID`) and a legacy relative "mouse" collection. Detach the
  keyboard, snap it back, and USB re-enumerates; `hid-multitouch` sometimes comes
  back with the multitouch report channel dead. The cursor still moves and
  clicks, but **tap, clickpad press and two- and three-finger gestures silently
  stop working** — and no `ABS_MT` event ever reaches libinput, so nothing in
  Hyprland or the touchpad settings is at fault. Only a driver re-bind brings it
  back: `tlit-folio-touchpad` does that, and one udev rule plus a oneshot unit
  run it two seconds after the keyboard appears, so re-attaching the folio
  repairs itself. Manual: `sudo tlit-folio-touchpad`.

Deliberately absent: the full laptop/tablet state machine (rotation presets on
mode entry, a display reset when docking, bar decluttering), handwriting, window
management (close / move-to-workspace — the single-window layout here only
maximizes and restores), multi-touch gestures (the touch-swipe keyboard daemon is
gone — the keyboard's ▼ key, `SUPER+U` and the bar button cover it), SDDM greeter
changes (the lock screen is supported). The v2.3 keyboard mode is only what a
touch surface loses when a keyboard arrives: the on-screen inputs and sensor
rotation.

Removed in 2.0.0 because it duplicated something that already existed here:
the dictation backend/state plumbing (Omarchy owns `omarchy dictation`, its
lock and its typing). The voice pad's own keys stay: the keyboard does carry
Esc / Tab / Ctrl / arrows, but the pad is for when you are dictating with the
keyboard folded away.

## Requirements

- Omarchy 4.x (Quickshell shell) + Hyprland 0.56+ (Lua config API), Arch-based.
- A dictation backend (Omarchy 4.5's `omarchy dictation` ships voxtype support:
  AUR `voxtype-bin`, `omarchy-install-dictation-voxtype`). The backend types the
  text at the cursor; the voice pad's own keys need `wtype`.
- Build deps for the wvkbd build (`cairo pango wayland libxkbcommon`; already
  present on most Omarchy installs).
- A touchscreen helps, but nothing is hardware-specific: the keyboard and voice
  work with a mouse too.
- The folio touchpad rescue is the only hardware-specific piece: it matches the
  X12 Detachable Gen 1 folio case (`17ef:60fe`) and never fires on other
  machines.

## Install

```sh
# 1. the plugin (QML service + bar widget):
omarchy plugin add https://github.com/gmaxxxie/omarchy-tablet-experience-lite.git --enable

# 2. system side (helper scripts, wvkbd build, Hyprland hook, voxtype wiring):
~/.config/omarchy/plugins/maxt.tablet-lite/install.sh
```

The repository root is the plugin folder, so after step 1 the clone lives at
`~/.config/omarchy/plugins/maxt.tablet-lite` and `install.sh` runs from there.
It also works from a dev clone.

`install.sh` options:

| Flag | Effect |
|---|---|
| *(none)* | helpers + wvkbd build + `SUPER+U` hook + voxtype wiring |
| `--no-packages` | never invoke pacman (`wtype`) |
| `--no-system` | skip the folio touchpad rescue (no sudo, nothing outside `$HOME`) |
| `--no-wvkbd` | skip the build (the keyboard stays unavailable until built) |
| `--dry-run` | preview everything, change nothing |
| `--verify` | post-install self-check (read-only) |

Nothing outside `$HOME` is written except the folio touchpad rescue (helper in
`/usr/local/bin`, one systemd unit, one udev rule; `--no-system` skips it); only
that and the `wtype` install need sudo. Every modified file gets a
`*.bak.<timestamp>` first.

**Reload the shell once** (or re-login) so the plugin loads fresh, then
`install.sh --verify`.

## Usage

| Action | Input |
|---|---|
| Home launcher | bar **⌂** · `omarchy-shell maxt.tablet-lite homeToggle` · `omarchy-shell shell toggle maxt.tablet-lite` |
| Add / drop a favourite | long-press a tile (in **Favourites** or **All apps**) |
| Single window on/off | bar **⛶** · portrait popup row · `omarchy-shell maxt.tablet-lite singleAppToggle` |
| Toggle virtual keyboard | `SUPER+U` · bar **⌨** · `omarchy-shell maxt.tablet-lite keyboardToggle` |
| Fold the keyboard away | its **▼** key |
| Rotation | bar **⟳** → picker (Auto / 0° / 90° / 180° / 270°) · `SUPER+SHIFT+R` steps · `omarchy-shell maxt.tablet-lite rotationNext` |
| Sensor auto-rotate (default) | the picker's **Auto** row · `omarchy-shell maxt.tablet-lite autoRotateToggle` |
| Set an exact angle | the picker's angle row · `omarchy-shell maxt.tablet-lite setRotation 0|1|2|3|auto` |
| Portrait bar | the icons fold into one **tablet** button → popup with home / keyboard / voice / rotation / single window |
| Keyboard mode | automatic: detach → tablet, attach → laptop. The picker popups show the detected keyboard and toggle **auto switch** / **tablet mode**; `omarchy-shell maxt.tablet-lite setAutoSwitch off` |
| Lock screen keyboard | raises automatically on lock; floating **⌨** button right of the password field; **▼** folds it |
| Open/close voice input | bar **🎤** · `omarchy-shell maxt.tablet-lite voiceInputToggle` |
| Dictate | press & hold the big mic, release to transcribe |
| Fix the text | **Delete** (BackSpace) / **Clear** (select-all+delete; readline `Ctrl+A`+`Ctrl+K` in terminals) / **Enter** |
| Move the caret | the left-side **← → ↑ ↓** pad |
| Agent keys (pi / codex) | **CLI keys ▲** → `esc` `/` `tab` `⇧tab` `⌃C` `⌃D` `⌃J` `⌃T` |
| Mousehop KVM on/off | bar **⇄** (red = armed) · `SUPER+SHIFT+K` · `tlit-mousehop-toggle on|off|toggle|status` |
| Touchpad dead after re-attaching the folio | automatic (udev rule → `tlit-folio-touchpad`) · manual: `sudo tlit-folio-touchpad` |

IPC: `getState` · `voiceInputToggle|Show|Hide` · `keyboardToggle|Show|Hide` ·
`cliKeysToggle` · `clearNow` · `rotationNext|rotationPrev` ·
`setRotation <auto|0|1|2|3>` · `autoRotateToggle` ·
`setAutoSwitch <on|off>` · `setTabletMode <tablet|laptop>` ·
`homeToggle|Show|Hide` · `singleAppToggle|On|Off`
(`omarchy-shell maxt.tablet-lite <method>`).

`tlit-single on|off|toggle|reconcile|status` is also directly callable
(`--dry-run`, `--verbose`), and `status` prints the journal as JSON.

## Files

```
Service.qml             QML service: voice pad (mic + caret/CLI keys), VK state, rotation, favourites, single-window state
Home.qml                the launcher (plugin `menu` entry point): favourites + search + app grid
BarWidget.qml           bar buttons: ⌂ home + ⌨ keyboard + 🎤 voice + ⟳ rotation + ⛶ single window
scripts/tlit-single     single-window layout: journal + maximize + exact restore
scripts/tlit-vk         keyboard toggle/show/hide (wvkbd only)
scripts/tlit-install-wvkbd  user-local wvkbd-deskintl build (pinned v0.21 + SHA-256)
scripts/tlit-rotate     rotate display + touch matrix, preserve scale
scripts/tlit-state      rotation + auto + favourites + single-window preferences (survive restarts)
scripts/tlit-orient     IIO accelerometer posture probe (auto-rotate)
scripts/tlit-kbdetect   folio/external keyboard presence (udev-driven tablet mode)
scripts/tlit-vtext      voxtype post-processing (technical-term table)
scripts/tlit-mousehop   hand a software-KVM input capture back before typing
scripts/tlit-mousehop-toggle  mousehop on/off (releases a live capture first)
scripts/tlit-folio-touchpad  re-bind hid-multitouch on the folio keyboard (root)
mousehop/               separate bar widget: mousehop KVM state + toggle
tools/helper-drift      is the copy shared with the full plugin still the same code?
KeyboardModeChoices.qml keyboard/mode section shared by both bar popups
config/hypr/tablet-lite.lua  SUPER+U + SUPER+SHIFT+R + above_lock rule
config/hypr/mousehop.lua     SUPER+SHIFT+K (mousehop on/off)
config/systemd/tlit-folio-touchpad.service  oneshot: re-bind 2 s after attach
config/udev/99-tlit-folio-touchpad.rules    start it on 17ef:60fe add
config/wvkbd/wvkbd-hide-key.patch  ▼ collapse key
config/voxtype/replacements.tsv    default replacement table
```

Helpers are installed in `~/.local/bin` as `tlit-*`, deliberately apart from
the full plugin's `texp-*` set: both plugins can be installed side by side
without one overwriting the other's keyboard helper.

`tlit-folio-touchpad` is the exception: udev and systemd run it as root, so it
goes to `/usr/local/bin` together with its unit and rule (and `uninstall.sh`
removes them with sudo, under the same byte-match rule).

`mousehop`, `rotate` and `vtext` are literally the same program as the full
plugin's `texp-*` copies (only the prefix differs); `vk`, `orient`, `kbdetect`,
`install-wvkbd`, `state` and `mousehop-toggle` are lite-only. `tools/helper-drift` checks the three
shared ones against a full-plugin checkout (`$TEXP_UPSTREAM`, default
`../omarchy-tablet-experience`) and `--sync` copies the lite version over,
prefix renamed — so a fix is written once.

## Uninstall

```sh
~/.config/omarchy/plugins/maxt.tablet-lite/uninstall.sh
omarchy plugin remove maxt.tablet-lite
omarchy plugin remove maxt.mousehop
```

## License

MIT — see [LICENSE](LICENSE). Derived from omarchy-tablet-experience by the
same author.
