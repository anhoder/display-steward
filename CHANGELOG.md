# Changelog

All notable changes to this project are documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

### Fixed

- Display switches align with the right edge of the status menu even when a long menu item widens it.
- Paused automation stays paused after reconnecting displays, relaunching Display Steward or restarting the Mac.
- Color choices refresh after switching cables or reconnecting two monitors in a different order. A temporarily unavailable signal no longer leaves the Settings picker disabled.
- Menu bar and Settings switches now draw an explicit accent-colored on track instead of relying on AppKit's inactive-window gray styling, so an enabled display switch is visibly on.
- Static labels no longer use selectable text fields that showed an I-beam cursor; menu headers, switches, selectable list rows, and open status menu items now show a pointing-hand cursor.

### Added

- Display mode, refresh rate, and rotation controls are now available in the menu bar and Displays settings, with independent per-display locks, manual change readback verification, pause-automation behavior, startup/wake/reconnect restoration, bounded retry warnings, and capability-aware fallback when rotation or a preferred value is unavailable. Mode enumeration now requests duplicate low-resolution variants and filters to desktop-usable modes, exposing hidden HiDPI modes alongside 1x modes.
- Display status now uses a consistent color language: green for active/drawable, blue for online, orange for disabled-by-app or pending recovery, red for unresolved/uncertain recovery, and gray for not currently observed. The Displays page includes a legend, and the menu bar uses the same colors.
- The menu bar now lists each display as an inline device section with a colored status light, main/recovery badges, a connection switch, Display Mode / Refresh Rate / Rotation submenus, Color Mode submenu, recovery confirmation, and a direct entry into Settings.
- The Displays page was rebuilt around selectable status rows, a connection switch, grouped detail cards, and automatic selection of the first display.
- Settings now uses persistent 通用 / 规则 / 显示器 tabs, a simplified profile sidebar (new, delete, reload), compact status, profile, and shortcut cards with labeled form rows, labeled refresh/pause and rule actions, text-labeled per-display action segments, and a fixed save footer with visible saved/unsaved state and Command-S. Read-only evaluation counts, duplicate editing labels, and the per-display technical information grid are no longer shown inline; display configuration and hardware details remain available through tooltips, and display connection switching now sits in the display header. Rule editor name/enable labels and the fallback hint were removed or moved to tooltips, and card spacing/width were eased.
- Inspect and switch per-display color depth, SDR/HDR, RGB/YCbCr, sampling and range combinations from Settings or the menu bar without changing resolution or refresh rate.
- Lock a display's preferred color mode across reconnections and restarts, with optional 8-bit SDR fallback independent of rule automation.

- Change detection now logs the full display inventory (runtime ID, name, built-in/main flags, state including app-disabled recovery records, vendor/model family, serial, mirror target, and mode) on every display-event and poll trigger, so topology transitions that leave a display disabled are diagnosable in the log. Automatic evaluation logs now include the matched rule names alongside their IDs and attribute every winning action and conflict to its source rule.
- English README as the default document; Chinese README moved to `README.cn.md`.
- MIT license.
- CI workflow running all test phases and the install smoke test on macOS, building the app on every push, and publishing a GitHub Release with the packaged app for every `v*` tag.
- Security policy and code of conduct.
- GitHub issue and pull request templates.

### Changed

- The menu bar now shows a single automation command: Enable, Pause, or Resume.
- LaunchAgent plist is now a machine-independent template rendered by `install.sh`;
  hardcoded user paths were removed.
- CI publishes a universal (arm64 + x86_64) app and a DMG alongside the zip
  in tagged releases; local builds are universal too.
- Default built-in-display global hotkey changed from `⌃⌥⇧D` to `⌃⌥⌘M`.

### Fixed

- Settings text inputs now honor the standard macOS editing shortcuts
  (Select All `⌘A`, Copy `⌘C`, Paste `⌘V`, Cut `⌘X`, Undo/Redo, Delete) by
  installing the application's standard Edit menu. As a menu-bar accessory the
  app previously had no main menu, so the AppKit key equivalents for those
  actions were never dispatched to the field editor.
- Automation now listens for display changes through the CoreGraphics
  reconfiguration callback in addition to the AppKit
  `didChangeScreenParametersNotification`, which macOS does not post for every
  topology transition (external-display unplugs while the built-in was closed
  were missed, leaving the built-in disabled).
- Virtual displays (vendor `unkn`, model `virt` — the headless framebuffer
  macOS keeps online when no physical display is available) are excluded from
  all/external display-count rule conditions, so unplugging the physical
  external display now restores the app-disabled built-in display instead of
  leaving it disabled while only a virtual framebuffer remains.
- Tagged-release assets are now executable again: `actions/upload-artifact`
  does not preserve Unix file modes, so the release job restores the
  executable bit on the app binary before signing and packaging.

## [1.0.0] - 2026-08-16

### Added

- Native macOS menu bar app for rule-driven display management.
- Display Profiles with per-profile automation, polling, and rules; profiles are activated explicitly, never switched automatically.
- Rule engine matching online/active display counts and exact-device or vendor/model-family state, with priority merging.
- Last-active-display protection, journaled disable/restore recovery evidence, and aggregate batch display recovery.
- Default external-display rules seeded into the fresh default profile on first observation.
- Manual enable/disable/restore from the menu bar and a configurable global hotkey (`⌃⌥⇧D` default) for the built-in display.
- Configuration storage with last-good fallback generations and legacy `screen-manager` migration.
- Phase 1–4 test suites covering model, evaluator, configuration, inventory, automation lifecycle, presentation, and end-to-end integration.
