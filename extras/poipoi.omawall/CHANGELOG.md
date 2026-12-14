# Changelog

## [1.5.4](https://github.com/poipoi/omawall-plus/compare/v1.5.3...v1.5.4) (2026-12-14)


### Bug Fixes

* load on Omarchy 4.6.1, which removed `ScreenMoveRemap`; the background service failed to start, so the wallpaper folder appeared empty. The plugin now ships its own copy

## [1.5.3](https://github.com/poipoi/omawall-plus/compare/v1.5.2...v1.5.3) (2026-11-21)


### Features

* a display restored by the dead-layer watchdog now fades its wallpaper back in instead of popping on

### Bug Fixes

* check for dead background layers every 2.5 seconds (was 10), so a blank display recovers in about 5 seconds

## [1.5.2](https://github.com/poipoi/omawall-plus/compare/v1.5.1...v1.5.2) (2026-11-15)


### Bug Fixes

* find the widget's settings in every bar section (`centerBegin`, `centerEnd` and `tray` were missed, so a widget placed there ran on defaults); reported upstream as [matjam/omawall#8](https://github.com/matjam/omawall/issues/8)

## [1.5.1](https://github.com/poipoi/omawall-plus/compare/v1.5.0...v1.5.1) (2026-11-15)


### Bug Fixes

* lock screen background now follows whichever display changed last, not only the primary display
* recover a display whose background layer is left at alpha 0 (seen after fullscreen games using tearing and direct scanout) by remapping its surface, instead of needing a shell restart

## [1.5.0](https://github.com/poipoi/omawall-plus/compare/v1.4.1...v1.5.0) (2026-11-07)

Renamed to OmaWall+. Fork of [matjam/omawall](https://github.com/matjam/omawall) 1.4.1 (plugin id `poipoi.omawall`).

### Features

* staggered shuffle: each display changes every interval, offset from the others by interval / number of displays, with a "Stagger displays" toggle
* transition styles: wipe, fade or slide, selectable on the Shuffling tab
* only displays receiving a new image take part in a transition

### Bug Fixes

* per-display deadlines keep every display's shuffle interval exact
* plugin id, IPC target and manifest links renamed to `poipoi.omawall`

## [1.4.1](https://github.com/matjam/omawall/compare/v1.4.0...v1.4.1) (2026-09-15)


### Bug Fixes

* integrate scoped shell compatibility improvements ([ff4144f](https://github.com/matjam/omawall/commit/ff4144f69798265affa24a499e032a434e4e3147))
* restore wallpaper settings with scoped shell API ([759b81f](https://github.com/matjam/omawall/commit/759b81f33c425b61198cd08cca50855d5611f668))

## [1.4.0](https://github.com/matjam/omawall/compare/v1.3.0...v1.4.0) (2026-08-12)


### Bug Fixes

* stop reshuffling when another plugin saves a setting ([39002d2](https://github.com/matjam/omawall/commit/39002d29f849c1a90443f62f79e6cd9fb97c7ebf))

## [1.3.0](https://github.com/matjam/omawall/compare/v1.2.0...v1.3.0) (2026-08-12)


### Features

* next image, and a hover card showing what is coming ([7bd5748](https://github.com/matjam/omawall/commit/7bd5748c26da15f0a29ee4b05e81c1835a2cbb03))

## [1.2.0](https://github.com/matjam/omawall/compare/v1.1.0...v1.2.0) (2026-08-11)


### Features

* add Pixabay as a wallpaper source ([862823e](https://github.com/matjam/omawall/commit/862823e60d30b887238ee627fbf2268c215b9b98))
* per-display single mode and scaling ([ce2f12e](https://github.com/matjam/omawall/commit/ce2f12e00b96a8083d4c0edb73651d91f4abf108))
* tabbed panel with per-display settings ([2102d22](https://github.com/matjam/omawall/commit/2102d224db29988eb1d46a16e74ba8edf6352388))


### Bug Fixes

* stop the advisory CI step from failing the build ([b914eaf](https://github.com/matjam/omawall/commit/b914eaf4bc03e71f235cc53963aa8b08d32af1e7))
* write display settings to the display shown as selected ([191b059](https://github.com/matjam/omawall/commit/191b059bb7bac1599618061c205d7b7c21fe3b2f))
