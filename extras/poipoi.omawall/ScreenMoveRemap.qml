import QtQuick

// Copied from Omarchy's qs.Ui (MIT, see LICENSE); Omarchy 4.6.1 removed it.
//
// Hyprland can leave an already-mapped layer surface at its old global position
// when its monitor moves within the layout. Watch the screen's origin and pulse
// `remapping` when it moves; the owning window folds that into its `visible`
// binding so the compositor re-places the surface at the monitor's new origin.
Item {
  id: root

  required property var window
  readonly property var screen: window ? window.screen : null

  property bool remapping: false

  visible: false

  // A layout reshuffle can move the monitor more than once before it lands.
  Timer {
    id: settleTimer
    interval: 200
    onTriggered: root.remapping = true
  }

  // Hold the surface unmapped for a beat so the compositor processes the
  // unmap before the remap instead of coalescing them into a no-op.
  Timer {
    interval: 50
    running: root.remapping
    onTriggered: root.remapping = false
  }

  Connections {
    target: root.screen
    function onXChanged() { settleTimer.restart() }
    function onYChanged() { settleTimer.restart() }
  }
}
