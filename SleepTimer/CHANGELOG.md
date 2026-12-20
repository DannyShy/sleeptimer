# Changelog

All notable changes to Doze are documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

Dates are the day the version went live on the Mac App Store.

## [Unreleased]

### Fixed
- The hour and minute arrows in the Custom timer now update the number right away, even while the field is selected.

## [1.2.0] - 2026-10-28

- Now available in Portuguese (Brazil).
- Doze now follows your Mac's language automatically. If you have chosen a language in Settings, your choice is kept.
- Improved VoiceOver support in the menu bar popover, Settings, and the sleep warning.
- The sleep warning now gets keyboard focus even when another app is in front - press Return or Esc to cancel the timer.
- Fixed: the popover now closes when you click outside it.
- Smaller fixes and improvements.

## [1.1.0] - 2026-10-13

### Added
- Shortcuts app and Siri support: start and cancel your sleep timer from your own automations.
- Default global keyboard shortcuts: ⌃⌥⌘D shows Doze, ⌃⌥⌘S starts the default timer.
- Option to close the popover automatically when you start a timer (on by default).

### Changed
- Global keyboard shortcuts now work from any app and no longer need the Accessibility permission.
- Languages are shown in their own language in the language picker.

### Fixed
- Exporting logs and sending feedback no longer fail.
- Text that was cut off in Settings now fits in every language.
- Remaining untranslated texts are now translated.

## [1.0.1] - 2026-09-28

### Added
- Doze now explains how to grant the Accessibility permission when a keyboard shortcut needs it.

### Fixed
- The Settings window is restored correctly after quitting and reopening Doze.

## [1.0.0] - 2026-05-15

### Added
- Initial release of Doze, a menu bar sleep timer: pick a preset or enter a custom time, and your Mac goes to sleep when it runs out.
- Countdown warning before the Mac goes to sleep, with the option to cancel.
- Settings window with timer defaults, warning behaviour and a feedback link.
- Languages: English, Slovak, German, French, Spanish.
- Global keyboard shortcuts.
