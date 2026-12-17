import XCTest
import SwiftUI
import AppKit
import Carbon.HIToolbox
@testable import SleepTimer

final class SleepManagerTests: XCTestCase {

    var sut: SleepManager!

    override func setUp() {
        super.setUp()
        sut = SleepManager()
    }

    override func tearDown() {
        sut.cancelTimer()
        sut = nil
        super.tearDown()
    }

    // MARK: - startTimer

    func testStartTimerSetsActiveState() {
        sut.startTimer(duration: 300)
        XCTAssertTrue(sut.isTimerActive)
        XCTAssertEqual(sut.selectedDuration, 300)
        XCTAssertGreaterThan(sut.remainingTime, 0)
    }

    func testStartTimerZeroDurationIsIgnored() {
        sut.startTimer(duration: 0)
        XCTAssertFalse(sut.isTimerActive)
        XCTAssertEqual(sut.remainingTime, 0)
    }

    func testStartTimerNegativeDurationIsIgnored() {
        sut.startTimer(duration: -60)
        XCTAssertFalse(sut.isTimerActive)
    }

    // MARK: - cancelTimer

    func testCancelTimerResetsState() {
        sut.startTimer(duration: 600)
        sut.cancelTimer()
        XCTAssertFalse(sut.isTimerActive)
        XCTAssertEqual(sut.remainingTime, 0)
        XCTAssertFalse(sut.showWarningDialog)
    }

    func testCancelTimerWhenNotActiveIsSafe() {
        sut.cancelTimer()
        XCTAssertFalse(sut.isTimerActive)
        XCTAssertEqual(sut.remainingTime, 0)
    }

    // MARK: - snoozeTimer

    func testSnoozeExtendsTimer() {
        sut.startTimer(duration: 300)
        let before = sut.selectedDuration
        sut.snoozeTimer()
        XCTAssertEqual(sut.selectedDuration, before + 300)
        XCTAssertFalse(sut.showWarningDialog)
    }

    func testSnoozeWhenInactiveDoesNothing() {
        sut.snoozeTimer()
        XCTAssertFalse(sut.isTimerActive)
        XCTAssertEqual(sut.selectedDuration, 1800) // default
    }

    func testSnoozeKeepsTimerActive() {
        sut.startTimer(duration: 300)
        sut.snoozeTimer()
        XCTAssertTrue(sut.isTimerActive)
    }

    // MARK: - formattedTime

    func testFormattedTimeZero() {
        sut.startTimer(duration: 1)
        sut.cancelTimer()
        // After cancel, remainingTime is 0
        XCTAssertEqual(sut.formattedTime(), "00:00")
    }

    func testFormattedTimeMinutesAndSeconds() {
        sut.startTimer(duration: 125) // 2m 5s
        // remainingTime should be ~125
        let formatted = sut.formattedTime()
        XCTAssertTrue(formatted == "02:05" || formatted == "02:04",
                       "Expected ~02:05, got \(formatted)")
    }

    // MARK: - progress

    func testProgressWhenInactive() {
        XCTAssertEqual(sut.progress, 0)
    }

    func testProgressAtStart() {
        sut.startTimer(duration: 600)
        // Just started, progress should be near 0
        XCTAssertLessThan(sut.progress, 0.01)
    }

    // MARK: - sleepAtTime

    func testSleepAtTimeEmptyWhenInactive() {
        XCTAssertEqual(sut.sleepAtTime, "")
    }

    func testSleepAtTimeFormatWhenActive() {
        sut.startTimer(duration: 3600)
        let time = sut.sleepAtTime
        // Should be HH:mm format
        let regex = try! NSRegularExpression(pattern: "^\\d{2}:\\d{2}$")
        let range = NSRange(time.startIndex..., in: time)
        XCTAssertNotNil(regex.firstMatch(in: time, range: range),
                        "sleepAtTime should be HH:mm, got: \(time)")
    }

    // MARK: - Duplicate timer safety

    func testStartTimerTwiceDoesNotDuplicate() {
        sut.startTimer(duration: 600)
        let firstRemaining = sut.remainingTime
        sut.startTimer(duration: 1800)
        // Should reset to new duration, not accumulate
        XCTAssertEqual(sut.selectedDuration, 1800)
        XCTAssertGreaterThan(sut.remainingTime, firstRemaining)
    }
}

// MARK: - SettingsManager Tests

final class SettingsManagerTests: XCTestCase {

    func testDefaultDuration30Min() {
        UserDefaults.standard.set("30 min", forKey: "defaultDuration")
        XCTAssertEqual(SettingsManager.shared.defaultDurationSeconds(), 1800)
    }

    func testDefaultDuration45Min() {
        UserDefaults.standard.set("45 min", forKey: "defaultDuration")
        XCTAssertEqual(SettingsManager.shared.defaultDurationSeconds(), 2700)
    }

    func testDefaultDuration1h() {
        UserDefaults.standard.set("1h", forKey: "defaultDuration")
        XCTAssertEqual(SettingsManager.shared.defaultDurationSeconds(), 3600)
    }

    func testDefaultDurationLastUsedFallback() {
        UserDefaults.standard.set("Last used", forKey: "defaultDuration")
        UserDefaults.standard.removeObject(forKey: "lastUsedDuration")
        XCTAssertEqual(SettingsManager.shared.defaultDurationSeconds(), 1800)
    }

    func testDefaultDurationLastUsedWithValue() {
        UserDefaults.standard.set("Last used", forKey: "defaultDuration")
        UserDefaults.standard.set(Double(2700), forKey: "lastUsedDuration")
        XCTAssertEqual(SettingsManager.shared.defaultDurationSeconds(), 2700)
    }

    func testClosePopoverOnStartDefaultsToTrue() {
        // Ensure SettingsManager's register(defaults:) has run, then clear any
        // explicitly stored value. removeObject does not clear the registration
        // domain, so bool falls back to the registered default (true).
        _ = SettingsManager.shared
        UserDefaults.standard.removeObject(forKey: "closePopoverOnStart")
        XCTAssertTrue(UserDefaults.standard.bool(forKey: "closePopoverOnStart"))
    }

    func testVersionStringFormat() {
        UserDefaults.standard.set("English", forKey: "appLanguage")
        let version = SettingsManager.shared.versionString
        XCTAssertTrue(version.hasPrefix("Version "), "Got: \(version)")
        XCTAssertFalse(version.contains("Build"), "Got: \(version)")
    }

    func testVersionStringFormatSlovak() {
        UserDefaults.standard.set("Slovak", forKey: "appLanguage")
        defer { UserDefaults.standard.set("English", forKey: "appLanguage") }
        let version = SettingsManager.shared.versionString
        XCTAssertTrue(version.hasPrefix("Verzia "), "Got: \(version)")
        XCTAssertFalse(version.contains("Build"), "Got: \(version)")
    }

    func testLogCap() {
        for i in 0..<510 {
            SettingsManager.shared.log("Test entry \(i)")
        }
        // Log is capped at 500 entries (async, so wait briefly)
        let expectation = self.expectation(description: "Log capped")
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
            XCTAssertLessThanOrEqual(SettingsManager.shared.logEntries.count, 500)
            expectation.fulfill()
        }
        waitForExpectations(timeout: 2)
    }
}

// MARK: - Global Shortcut Tests

final class GlobalShortcutTests: XCTestCase {

    // MARK: isAcceptableShortcut

    func testCommandOnlyAccepted() {
        XCTAssertTrue(SettingsManager.isAcceptableShortcut(modifiers: [.command]))
    }

    func testControlOnlyAccepted() {
        XCTAssertTrue(SettingsManager.isAcceptableShortcut(modifiers: [.control]))
    }

    func testOptionOnlyRejected() {
        XCTAssertFalse(SettingsManager.isAcceptableShortcut(modifiers: [.option]))
    }

    func testShiftOnlyRejected() {
        XCTAssertFalse(SettingsManager.isAcceptableShortcut(modifiers: [.shift]))
    }

    func testOptionShiftRejected() {
        XCTAssertFalse(SettingsManager.isAcceptableShortcut(modifiers: [.option, .shift]))
    }

    func testControlOptionCommandAccepted() {
        XCTAssertTrue(SettingsManager.isAcceptableShortcut(modifiers: [.control, .option, .command]))
    }

    // MARK: Legacy shortcut migration

    func testLegacyMigrationRemovesOldKeys() {
        let defaults = UserDefaults.standard
        defaults.set("⌘L", forKey: "shortcutShowTimer")
        defaults.set("⌥S", forKey: "shortcutStartTimer")
        XCTAssertTrue(SettingsManager.migrateLegacyShortcuts())
        XCTAssertNil(defaults.string(forKey: "shortcutShowTimer"))
        XCTAssertNil(defaults.string(forKey: "shortcutStartTimer"))
    }

    func testLegacyMigrationSecondRunIsNoOp() {
        let defaults = UserDefaults.standard
        defaults.removeObject(forKey: "shortcutShowTimer")
        defaults.removeObject(forKey: "shortcutStartTimer")
        XCTAssertFalse(SettingsManager.migrateLegacyShortcuts())
        XCTAssertNil(defaults.string(forKey: "shortcutShowTimer"))
        XCTAssertNil(defaults.string(forKey: "shortcutStartTimer"))
    }

    // MARK: Default shortcuts

    func testShowDozeDefaultShortcutIsControlOptionCommandD() {
        XCTAssertEqual(SettingsManager.defaultShowDozeShortcutInfo?.carbonKeyCode, Int(kVK_ANSI_D))
        XCTAssertEqual(SettingsManager.defaultShowDozeShortcutInfo?.modifiers, [.control, .option, .command])
    }

    func testStartDefaultTimerDefaultShortcutIsControlOptionCommandS() {
        XCTAssertEqual(SettingsManager.defaultStartDefaultTimerShortcutInfo?.carbonKeyCode, Int(kVK_ANSI_S))
        XCTAssertEqual(SettingsManager.defaultStartDefaultTimerShortcutInfo?.modifiers, [.control, .option, .command])
    }
}

// MARK: - Localization Tests

final class LocalizationTests: XCTestCase {

    func testEnglishReturnsKey() {
        UserDefaults.standard.set("English", forKey: "appLanguage")
        XCTAssertEqual(L("Doze"), "Doze")
        XCTAssertEqual(L("Cancel"), "Cancel")
    }

    func testSlovakTranslation() {
        UserDefaults.standard.set("Slovak", forKey: "appLanguage")
        XCTAssertEqual(L("Doze"), "Doze")
        XCTAssertEqual(L("Cancel"), "Zrušiť")
    }

    func testGermanTranslation() {
        UserDefaults.standard.set("German", forKey: "appLanguage")
        XCTAssertEqual(L("Doze"), "Doze")
    }

    func testMissingKeyReturnsKey() {
        UserDefaults.standard.set("Slovak", forKey: "appLanguage")
        XCTAssertEqual(L("nonexistent_key_xyz"), "nonexistent_key_xyz")
    }

    // MARK: System language option

    func testResolveSystemLanguage() {
        XCTAssertEqual(LanguageResolver.resolveSystemLanguage(preferred: ["de-AT", "en"]), "German")
        XCTAssertEqual(LanguageResolver.resolveSystemLanguage(preferred: ["de_AT"]), "German")
        XCTAssertEqual(LanguageResolver.resolveSystemLanguage(preferred: ["pt-PT"]), "Portuguese")
        XCTAssertEqual(LanguageResolver.resolveSystemLanguage(preferred: ["pt"]), "Portuguese")
        XCTAssertEqual(LanguageResolver.resolveSystemLanguage(preferred: ["pt-BR"]), "Portuguese")
        XCTAssertEqual(LanguageResolver.resolveSystemLanguage(preferred: ["cs-CZ", "sk-SK"]), "Slovak")
        XCTAssertEqual(LanguageResolver.resolveSystemLanguage(preferred: ["cs-CZ", "en-US"]), "English")
        XCTAssertEqual(LanguageResolver.resolveSystemLanguage(preferred: ["cs-CZ"]), "English")
        XCTAssertEqual(LanguageResolver.resolveSystemLanguage(preferred: ["ja-JP", "fr-CA"]), "French")
        XCTAssertEqual(LanguageResolver.resolveSystemLanguage(preferred: ["es-419"]), "Spanish")
        XCTAssertEqual(LanguageResolver.resolveSystemLanguage(preferred: []), "English")
    }

    func testEffectiveLanguageCode() {
        XCTAssertEqual(effectiveLanguageCode(stored: nil, preferred: ["de-DE"]), "de")
        XCTAssertEqual(effectiveLanguageCode(stored: "System", preferred: ["sk-SK"]), "sk")
        XCTAssertEqual(effectiveLanguageCode(stored: "Slovak", preferred: ["de-DE"]), "sk")
        XCTAssertEqual(effectiveLanguageCode(stored: "English", preferred: ["de-DE"]), "en")
        XCTAssertEqual(effectiveLanguageCode(stored: "System", preferred: ["cs-CZ"]), "en")
    }

    func testLanguageMigrationDefaultsToSystem() {
        UserDefaults.standard.removeObject(forKey: "appLanguage")
        // No registered default may mask the "never set" state…
        XCTAssertNil(UserDefaults.standard.object(forKey: "appLanguage"))
        // …and the app's initial value resolves to System.
        XCTAssertEqual(UserDefaults.standard.string(forKey: "appLanguage") ?? "System", "System")
    }

    func testAllEntriesHaveAllLanguages() {
        let allowListedEmptyKeys: Set<String> = ["30 min", "45 min", "1h", "%d min", "%d s"]
        for (key, translations) in strings {
            if translations.isEmpty {
                XCTAssertTrue(allowListedEmptyKeys.contains(key),
                              "Key \"\(key)\" has an empty translation map but is not in the allow-list")
                continue
            }
            let missing = ["sk", "de", "fr", "es"].filter { translations[$0]?.isEmpty != false }
            XCTAssertTrue(missing.isEmpty,
                          "Key \"\(key)\" missing translations for: \(missing.joined(separator: ", "))")
        }
    }

    func testAllEntriesCoverEveryRegisteredLanguage() {
        let allowListedEmptyKeys: Set<String> = ["30 min", "45 min", "1h", "%d min", "%d s"]
        let codes = Set(langToCode.values).subtracting(["en"])
        for (key, translations) in strings {
            if translations.isEmpty {
                XCTAssertTrue(allowListedEmptyKeys.contains(key),
                              "Key \"\(key)\" has an empty translation map but is not in the allow-list")
                continue
            }
            let missing = codes.filter { translations[$0]?.isEmpty != false }
            XCTAssertTrue(missing.isEmpty,
                          "Key \"\(key)\" missing translations for: \(missing.sorted().joined(separator: ", "))")
        }
    }

    func testBundleLocalizations() {
        let localizations = Set(Bundle.main.localizations)
        for code in ["sk", "de", "fr", "es", "pt-BR"] {
            XCTAssertTrue(localizations.contains(code),
                          "Bundle is missing localization: \(code)")
        }
    }

    override func tearDown() {
        UserDefaults.standard.set("English", forKey: "appLanguage")
        super.tearDown()
    }
}

// MARK: - Color Extension Tests

final class ColorExtensionTests: XCTestCase {

    func testHex6Digit() {
        let color = Color(hex: "FF0000")
        // Just verify it doesn't crash — Color internals aren't easily inspectable
        XCTAssertNotNil(color)
    }

    func testHex3Digit() {
        let color = Color(hex: "F00")
        XCTAssertNotNil(color)
    }

    func testHex8Digit() {
        let color = Color(hex: "80FF0000")
        XCTAssertNotNil(color)
    }

    func testInvalidHex() {
        let color = Color(hex: "XYZ")
        XCTAssertNotNil(color) // Should default to black, not crash
    }
}

// MARK: - Popover Auto-Close Tests

final class PopoverAutoCloseTests: XCTestCase {

    func testFreshStartWithSettingOnCloses() {
        // idle -> running, setting ON
        XCTAssertTrue(SleepManager.shouldClosePopover(wasActive: false, isActive: true, settingEnabled: true))
    }

    func testFreshStartWithSettingOffDoesNotClose() {
        // idle -> running, setting OFF
        XCTAssertFalse(SleepManager.shouldClosePopover(wasActive: false, isActive: true, settingEnabled: false))
    }

    func testSnoozeTransitionDoesNotClose() {
        // running/warning -> running (no change)
        XCTAssertFalse(SleepManager.shouldClosePopover(wasActive: true, isActive: true, settingEnabled: true))
    }

    func testCancelTransitionDoesNotClose() {
        // running -> idle (cancel or expire)
        XCTAssertFalse(SleepManager.shouldClosePopover(wasActive: true, isActive: false, settingEnabled: true))
    }
}

// MARK: - Settings Window Geometry Tests

final class SettingsWindowGeometryTests: XCTestCase {

    func testTopAnchoredFrameGrowsDownward() {
        // Growing: top edge (maxY) stays fixed, height increases, origin.y
        // decreases by the height difference.
        let current = NSRect(x: 100, y: 200, width: 500, height: 320)
        let result = AppDelegate.topAnchoredFrame(current: current,
                                                  newContentHeight: 400,
                                                  chromeHeight: 28,
                                                  width: 500)
        XCTAssertEqual(result.width, 500, accuracy: 0.001)
        XCTAssertEqual(result.height, 428, accuracy: 0.001)
        XCTAssertEqual(result.maxY, current.maxY, accuracy: 0.001)
        XCTAssertEqual(result.minY, 92, accuracy: 0.001)  // 520 - 428
        XCTAssertEqual(result.minX, 100, accuracy: 0.001)
    }

    func testTopAnchoredFrameShrinksUpwardFromBottom() {
        // Shrinking: top edge (maxY) stays fixed, height decreases, origin.y
        // increases by the height difference.
        let current = NSRect(x: 100, y: 92, width: 500, height: 428)
        let result = AppDelegate.topAnchoredFrame(current: current,
                                                  newContentHeight: 240,
                                                  chromeHeight: 28,
                                                  width: 500)
        XCTAssertEqual(result.width, 500, accuracy: 0.001)
        XCTAssertEqual(result.height, 268, accuracy: 0.001)
        XCTAssertEqual(result.maxY, current.maxY, accuracy: 0.001)
        XCTAssertEqual(result.minY, 252, accuracy: 0.001)  // 520 - 268
        XCTAssertEqual(result.minX, 100, accuracy: 0.001)
    }
}

// MARK: - Sleep Intent Logic Tests

final class SleepIntentLogicTests: XCTestCase {

    func testResolveDurationNilReturnsDefault() {
        XCTAssertEqual(SleepTimerLogic.resolveDuration(minutes: nil, defaultSeconds: 1800), 1800)
    }

    func testResolveDuration45MinutesReturns2700() {
        XCTAssertEqual(SleepTimerLogic.resolveDuration(minutes: 45, defaultSeconds: 1800), 2700)
    }

    func testRemainingMinutesRoundedUpNotActiveReturnsZero() {
        XCTAssertEqual(SleepTimerLogic.remainingMinutesRoundedUp(remaining: 100, isActive: false), 0)
    }

    func testRemainingMinutesRoundedUp61SecondsReturnsTwo() {
        XCTAssertEqual(SleepTimerLogic.remainingMinutesRoundedUp(remaining: 61, isActive: true), 2)
    }

    func testRemainingMinutesRoundedUp60SecondsReturnsOne() {
        XCTAssertEqual(SleepTimerLogic.remainingMinutesRoundedUp(remaining: 60, isActive: true), 1)
    }

    func testRemainingMinutesRoundedUp1SecondReturnsOne() {
        XCTAssertEqual(SleepTimerLogic.remainingMinutesRoundedUp(remaining: 1, isActive: true), 1)
    }
}

// MARK: - Dialog Localization Tests

final class DialogLocalizationTests: XCTestCase {

    private func languageBundle(_ code: String) -> Bundle {
        let path = Bundle.main.path(forResource: code, ofType: "lproj")!
        return Bundle(path: path)!
    }

    /// Reads the plural variant strings from the compiled Localizable.stringsdict in
    /// the language's lproj, bypassing runtime plural-rule selection (which follows
    /// the process language, not the lproj the strings were resolved from).
    private func pluralVariants(language: String, key: String) throws -> [String: String] {
        let path = Bundle.main.path(forResource: language, ofType: "lproj")!
            .appending("/Localizable.stringsdict")
        let data = try Data(contentsOf: URL(fileURLWithPath: path))
        let plist = try PropertyListSerialization.propertyList(from: data, format: nil)
        let entry = try XCTUnwrap((plist as? [String: Any])?[key] as? [String: Any])
        let variants = try XCTUnwrap(entry["value"] as? [String: Any])
        var result: [String: String] = [:]
        let categories: Set<String> = ["zero", "one", "two", "few", "many", "other"]
        for (category, value) in variants where categories.contains(category) {
            result[category] = value as? String
        }
        return result
    }

    func testStartedDialogSlovak() {
        let bundle = languageBundle("sk")
        XCTAssertEqual(
            SleepTimerLogic.startedDialog(sleepAt: "21:52", bundle: bundle),
            "Časovač spustený. Mac sa uspí o 21:52.")
    }

    func testRemainingDialogSlovakPlurals() throws {
        // Runtime checks use values whose Slovak and English plural categories agree
        // (1 -> one, 5 -> other), because plural-rule selection follows the process
        // language, not the sub-bundle. The "few" form (2-4) is asserted directly
        // against the compiled stringsdict.
        let bundle = languageBundle("sk")
        XCTAssertEqual(SleepTimerLogic.remainingDialog(minutes: 1, bundle: bundle), "Zostáva 1 minúta.")
        XCTAssertEqual(SleepTimerLogic.remainingDialog(minutes: 5, bundle: bundle), "Zostáva 5 minút.")
        let variants = try pluralVariants(language: "sk", key: "%lld minutes remaining.")
        XCTAssertEqual(variants["one"], "Zostáva 1 minúta.")
        XCTAssertEqual(variants["few"], "Zostávajú %lld minúty.")
        XCTAssertEqual(variants["other"], "Zostáva %lld minút.")
    }

    func testAlreadyRunningDialogSlovak() throws {
        let bundle = languageBundle("sk")
        XCTAssertEqual(
            SleepTimerLogic.alreadyRunningDialog(minutes: 5, bundle: bundle),
            "Časovač už beží. Zostáva 5 minút.")
        let variants = try pluralVariants(
            language: "sk",
            key: "A sleep timer is already running. %lld minutes remaining.")
        XCTAssertEqual(variants["few"], "Časovač už beží. Zostávajú %lld minúty.")
    }

    func testCancelledAndNoTimerDialogSlovak() {
        let bundle = languageBundle("sk")
        XCTAssertEqual(SleepTimerLogic.cancelledDialog(bundle: bundle), "Časovač zrušený.")
        XCTAssertEqual(SleepTimerLogic.noTimerDialog(bundle: bundle), "Žiadny časovač nebeží.")
    }

    func testRemainingDialogGermanPlurals() {
        let bundle = languageBundle("de")
        XCTAssertEqual(SleepTimerLogic.remainingDialog(minutes: 1, bundle: bundle), "Noch 1 Minute.")
        XCTAssertEqual(SleepTimerLogic.remainingDialog(minutes: 2, bundle: bundle), "Noch 2 Minuten.")
    }

    func testRemainingDialogEnglishPlurals() {
        let bundle = languageBundle("en")
        XCTAssertEqual(SleepTimerLogic.remainingDialog(minutes: 1, bundle: bundle), "1 minute remaining.")
        XCTAssertEqual(SleepTimerLogic.remainingDialog(minutes: 5, bundle: bundle), "5 minutes remaining.")
    }

    func testStartedDialogPortuguese() {
        let bundle = languageBundle("pt-BR")
        XCTAssertEqual(
            SleepTimerLogic.startedDialog(sleepAt: "21:52", bundle: bundle),
            "Timer iniciado. O Mac entrará em repouso às 21:52.")
    }

    func testRemainingDialogPortuguesePlurals() throws {
        // Runtime checks use values whose Portuguese and English plural categories
        // agree (1 -> one, 5 -> other), because plural-rule selection follows the
        // process language, not the sub-bundle. The 0 case (one in pt, other in en)
        // is asserted directly against the compiled stringsdict.
        let bundle = languageBundle("pt-BR")
        XCTAssertEqual(SleepTimerLogic.remainingDialog(minutes: 1, bundle: bundle), "Resta 1 minuto.")
        XCTAssertEqual(SleepTimerLogic.remainingDialog(minutes: 5, bundle: bundle), "Restam 5 minutos.")
        let variants = try pluralVariants(language: "pt-BR", key: "%lld minutes remaining.")
        XCTAssertEqual(variants["one"], "Resta %lld minuto.")
        XCTAssertEqual(variants["many"], "Restam %lld minutos.")
        XCTAssertEqual(variants["other"], "Restam %lld minutos.")
    }

    /// Every localization of every App Shortcuts phrase must differ from the
    /// English key — guards against phrases shipping untranslated.
    func testAppShortcutsTranslatedInAllLanguages() {
        let keys = [
            "Start ${applicationName}",
            "Start a ${applicationName} sleep timer",
            "Cancel ${applicationName}",
            "Stop the ${applicationName} timer",
            "${applicationName} status",
            "How long until ${applicationName} sleeps",
            "Start Doze",
            "Cancel Doze",
            "Doze Status",
        ]
        for code in ["sk", "de", "fr", "es", "pt-BR"] {
            let bundle = languageBundle(code)
            for key in keys {
                XCTAssertNotEqual(
                    bundle.localizedString(forKey: key, value: key, table: "AppShortcuts"),
                    key,
                    "AppShortcuts key untranslated in \(code): \(key)")
            }
        }
    }
}

// MARK: - Accessibility Time Value Tests

final class AccessibilityTimeValueTests: XCTestCase {

    func testMinutesAboveMinute() {
        XCTAssertEqual(SleepManager.accessibilityTimeValue(seconds: 1799), "29 min")
    }

    func testExactlyOneMinute() {
        XCTAssertEqual(SleepManager.accessibilityTimeValue(seconds: 60), "1 min")
    }

    func test59RoundsUpTo60Seconds() {
        XCTAssertEqual(SleepManager.accessibilityTimeValue(seconds: 59), "60 s")
    }

    func test45RoundsUpTo50Seconds() {
        XCTAssertEqual(SleepManager.accessibilityTimeValue(seconds: 45), "50 s")
    }

    func test10SecondsStays10() {
        XCTAssertEqual(SleepManager.accessibilityTimeValue(seconds: 10), "10 s")
    }

    func test1RoundsUpTo10Seconds() {
        XCTAssertEqual(SleepManager.accessibilityTimeValue(seconds: 1), "10 s")
    }

    func testZero() {
        XCTAssertEqual(SleepManager.accessibilityTimeValue(seconds: 0), "0 s")
    }

    // Additional boundary coverage

    func test41RoundsUpTo50Seconds() {
        XCTAssertEqual(SleepManager.accessibilityTimeValue(seconds: 41), "50 s")
    }

    func test51RoundsUpTo60Seconds() {
        XCTAssertEqual(SleepManager.accessibilityTimeValue(seconds: 51), "60 s")
    }

    func test61IsOneMinute() {
        XCTAssertEqual(SleepManager.accessibilityTimeValue(seconds: 61), "1 min")
    }
}

// MARK: - TimeInputBox Helper Tests (Custom timer stepper fix)
//
// The @FocusState / first-responder half of the fix (stepping while the field
// is focused must update the displayed text) is view-runtime behaviour and
// cannot be exercised with plain XCTest; it is covered by the helpers below,
// which are everything `TimeInputBox.step(_:)` is built from.

final class TimeInputBoxHelperTests: XCTestCase {

    private let range = 0...99

    // Stepping

    func testStepIncrementsAndDecrements() {
        XCTAssertEqual(TimeInputBox.steppedValue(0, delta: +1, range: range), 1)
        XCTAssertEqual(TimeInputBox.steppedValue(1, delta: -1, range: range), 0)
    }

    func testStepWrapsAroundRangeBounds() {
        XCTAssertEqual(TimeInputBox.steppedValue(99, delta: +1, range: range), 0)
        XCTAssertEqual(TimeInputBox.steppedValue(0, delta: -1, range: range), 99)
    }

    // Display formatting (what the stepper writes back into the field)

    func testDisplayTextIsZeroPadded() {
        XCTAssertEqual(TimeInputBox.displayText(for: 0), "00")
        XCTAssertEqual(TimeInputBox.displayText(for: 1), "01")
        XCTAssertEqual(TimeInputBox.displayText(for: 9), "09")
        XCTAssertEqual(TimeInputBox.displayText(for: 99), "99")
    }

    // Typing (handleTextChange digit filtering)

    func testFilteredDigitsKeepTwoDigitTyping() {
        XCTAssertEqual(TimeInputBox.filteredDigits("1"), "1")
        XCTAssertEqual(TimeInputBox.filteredDigits("12"), "12")
    }

    func testFilteredDigitsDropNonDigitsAndExtraDigits() {
        XCTAssertEqual(TimeInputBox.filteredDigits("1a"), "1")
        XCTAssertEqual(TimeInputBox.filteredDigits("1a2b"), "12")
        XCTAssertEqual(TimeInputBox.filteredDigits("012"), "01")
        XCTAssertEqual(TimeInputBox.filteredDigits(""), "")
    }
}
