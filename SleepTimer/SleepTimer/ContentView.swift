import SwiftUI

struct ContentView: View {
    @ObservedObject var sleepManager: SleepManager
    @ObservedObject private var settings = SettingsManager.shared
    var onOpenSettings: () -> Void = {}

    // MARK: - Timer option

    enum TimerOption: String, CaseIterable {
        case thirtyMin    = "30 min"
        case fortyFiveMin = "45 min"
        case oneHour      = "1h"
        case custom       = "Custom"

        var duration: TimeInterval? {
            switch self {
            case .thirtyMin:    return 1800
            case .fortyFiveMin: return 2700
            case .oneHour:      return 3600
            case .custom:       return nil
            }
        }
    }

    // MARK: - State

    @Environment(\.colorScheme) private var colorScheme
    @AppStorage("defaultDuration") private var defaultDuration = "30 min"
    @State private var selectedOption: TimerOption = .thirtyMin
    @State private var customHours: Int = 0
    @State private var customMinutes: Int = 30
    @State private var isHoveringCancel = false

    // MARK: - Computed

    private var cancelBg: Color {
        colorScheme == .dark
            ? Color.white.opacity(isHoveringCancel ? 0.22 : 0.15)
            : Color.black.opacity(isHoveringCancel ? 0.13 : 0.08)
    }

    private var currentDuration: TimeInterval {
        if selectedOption == .custom {
            return TimeInterval((customHours * 3600) + (customMinutes * 60))
        }
        return selectedOption.duration ?? 1800
    }

    private var displayTime: String {
        if sleepManager.isTimerActive {
            let t = Int(sleepManager.remainingTime)
            if t >= 3600 {
                let h = t / 3600, m = (t % 3600) / 60, s = t % 60
                return String(format: "%d:%02d:%02d", h, m, s)
            }
            let m = t / 60, s = t % 60
            return String(format: "%02d:%02d", m, s)
        }
        let m = Int(currentDuration) / 60
        return String(format: "%02d:00", m)
    }

    private var sleepAtPreview: String {
        let f = DateFormatter(); f.dateFormat = "HH:mm"
        return f.string(from: Date().addingTimeInterval(currentDuration))
    }

    private var showCustomInput: Bool {
        selectedOption == .custom && !sleepManager.isTimerActive
    }

    // MARK: - Body

    var body: some View {
        VStack(spacing: 16) {

            // ── Header ───────────────────────────────────────────────
            HStack {
                Text(L("Doze"))
                    .font(.title3.weight(.bold))
                Spacer()
                Menu {
                    Button(L("Settings..."))           { onOpenSettings() }
                    Divider()
                    Button(L("Check for Updates..."))  { settings.checkForUpdates() }
                    Button(L("Send Feedback..."))      { settings.sendFeedback() }
                    Divider()
                    Button(L("Quit Doze"))     { NSApplication.shared.terminate(nil) }
                } label: {
                    Image(systemName: "gearshape")
                        .accessibilityLabel(L("Options"))
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(.secondary)
                }
                .menuStyle(.borderlessButton)
                .menuIndicator(.hidden)
                .fixedSize()
            }

            // ── Segmented Picker ─────────────────────────────────────
            Picker("", selection: $selectedOption) {
                ForEach(TimerOption.allCases, id: \.self) { Text(L($0.rawValue)).tag($0) }
            }
            .pickerStyle(.segmented)
            .disabled(sleepManager.isTimerActive)
            .id(settings.appLanguage)
            .accessibilityLabel(L("Duration"))

            // ── Center block ─────────────────────────────────────────
            if showCustomInput {
                customInputBlock
                    .padding(.top, 8)
                    .padding(.bottom, 12)
                    .transition(.opacity)
            } else {
                Text(displayTime)
                    .font(.system(size: 64, weight: .bold, design: .rounded))
                    .monospacedDigit()
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                    .frame(maxWidth: .infinity)
                    .padding(.bottom, 12)
                    .accessibilityLabel(sleepManager.isTimerActive ? L("Time remaining") : L("Duration"))
                    .accessibilityValue(SleepManager.accessibilityTimeValue(seconds: sleepManager.isTimerActive ? Int(sleepManager.remainingTime) : Int(currentDuration)))
                    .transition(.opacity)
            }

            // ── Progress bar (active only) ───────────────────────────
            if sleepManager.isTimerActive {
                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        RoundedRectangle(cornerRadius: 2)
                            .fill(Color.secondary.opacity(0.2))
                        RoundedRectangle(cornerRadius: 2)
                            .fill(Color.accentColor)
                            .frame(width: max(0, geo.size.width * sleepManager.progress))
                    }
                }
                .frame(height: 4)
                .accessibilityElement()
                .accessibilityLabel(L("Progress"))
                .accessibilityValue("\(min(100, max(0, Int((sleepManager.progress * 100).rounded()))))%")
                .accessibilityHidden(!sleepManager.isTimerActive)
            }

            // ── Sleep-at footer ──────────────────────────────────────
            Text("\(L("Mac will sleep at")) **\(sleepManager.isTimerActive ? sleepManager.sleepAtTime : sleepAtPreview)**")
                .font(.callout)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .frame(maxWidth: .infinity)

            // ── Start / Cancel ───────────────────────────────────────
            Button {
                if sleepManager.isTimerActive { sleepManager.cancelTimer() }
                else { sleepManager.startTimer(duration: currentDuration) }
            } label: {
                Text(sleepManager.isTimerActive ? L("Cancel") : L("Start Timer"))
                    .font(.headline.weight(.semibold))
                    .foregroundColor(sleepManager.isTimerActive ? .primary : .white)
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 13)
                    .background(
                        Capsule().fill(
                            sleepManager.isTimerActive
                                ? AnyShapeStyle(cancelBg)
                                : AnyShapeStyle(Color.accentColor)
                        )
                    )
            }
            .buttonStyle(.plain)
            .disabled(!sleepManager.isTimerActive && currentDuration <= 0)
            .opacity(!sleepManager.isTimerActive && currentDuration <= 0 ? 0.4 : 1)
            .onHover { hov in
                guard sleepManager.isTimerActive else { return }
                withAnimation(.easeInOut(duration: 0.15)) { isHoveringCancel = hov }
            }
        }
        .padding(20)
        .frame(width: 320)
        .background(.ultraThinMaterial)
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .strokeBorder(Color.white.opacity(0.15), lineWidth: 0.5)
        )
        .preferredColorScheme(settings.colorScheme)
        .animation(.easeInOut(duration: 0.2), value: showCustomInput)
        .onAppear { if !sleepManager.isTimerActive { applyDefaultDuration() } }
        .onChange(of: sleepManager.isTimerActive) { _, active in
            if !active { applyDefaultDuration() }
        }
    }

    // MARK: - Default duration sync

    private func applyDefaultDuration() {
        let seconds: TimeInterval
        switch defaultDuration {
        case "30 min": seconds = 1800
        case "45 min": seconds = 2700
        case "1h":     seconds = 3600
        case "Last used":
            let last = UserDefaults.standard.double(forKey: "lastUsedDuration")
            seconds = last > 0 ? last : 1800
        default: seconds = 1800
        }

        // Map seconds to the matching segment (or Custom)
        switch seconds {
        case 1800: selectedOption = .thirtyMin
        case 2700: selectedOption = .fortyFiveMin
        case 3600: selectedOption = .oneHour
        default:
            selectedOption = .custom
            customHours   = Int(seconds) / 3600
            customMinutes = (Int(seconds) % 3600) / 60
        }
    }

    // MARK: - Custom input block

    private var customInputBlock: some View {
        HStack(spacing: 10) {
            Spacer()
            TimeInputBox(value: $customHours, range: 0...99, label: L("HOURS"), axLabel: L("Hours"),
                         increaseLabel: L("Increase hours"), decreaseLabel: L("Decrease hours"))
            Text(":")
                .font(.system(size: 48, weight: .bold, design: .rounded))
                .foregroundStyle(.primary)
                .offset(y: -10)
                .accessibilityHidden(true)
            TimeInputBox(value: $customMinutes, range: 0...99, label: L("MINUTES"), axLabel: L("Minutes"),
                         increaseLabel: L("Increase minutes"), decreaseLabel: L("Decrease minutes"))
            Spacer()
        }
    }
}

// MARK: - Time Input Box

// Internal (not private) so the pure helpers below are reachable from
// SleepTimerTests via @testable.
struct TimeInputBox: View {
    @Binding var value: Int
    let range: ClosedRange<Int>
    let label: String
    let axLabel: String
    let increaseLabel: String
    let decreaseLabel: String

    @State private var text = ""
    @FocusState private var isFocused: Bool

    var body: some View {
        VStack(spacing: 4) {
            HStack(spacing: 4) {
                TextField("00", text: $text)
                    .font(.system(size: 48, weight: .bold, design: .rounded))
                    .monospacedDigit()
                    .foregroundStyle(.primary)
                    .multilineTextAlignment(.center)
                    .textFieldStyle(.plain)
                    .focused($isFocused)
                    .frame(maxWidth: .infinity)
                    .onSubmit { formatText() }
                    .accessibilityLabel(axLabel)
                    .accessibilityValue("\(value)")
                    .accessibilityAdjustableAction { direction in
                        switch direction {
                        case .increment: step(+1)
                        case .decrement: step(-1)
                        @unknown default: break
                        }
                    }

                VStack(spacing: 2) {
                    stepButton("chevron.up", label: increaseLabel) { step(+1) }
                    stepButton("chevron.down", label: decreaseLabel) { step(-1) }
                }
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 10)
            .frame(width: 115)
            .background(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .fill(Color.primary.opacity(0.08))
            )

            Text(label)
                .font(.system(size: 10, weight: .medium))
                .foregroundStyle(.secondary)
                .tracking(1)
        }
        .onAppear { text = Self.displayText(for: value) }
        .onChange(of: text) { handleTextChange() }
        .onChange(of: isFocused) { _, focused in
            if !focused { formatText() }
        }
        .onChange(of: value) {
            if !isFocused { text = Self.displayText(for: value) }
        }
    }

    private func handleTextChange() {
        let filtered = Self.filteredDigits(text)
        if filtered != text { text = filtered; return }
        if let num = Int(filtered) {
            value = min(num, range.upperBound)
        } else if filtered.isEmpty {
            value = 0
        }
    }

    private func formatText() {
        text = Self.displayText(for: value)
    }

    private func stepButton(_ icon: String, label: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: icon)
                .font(.system(size: 10, weight: .semibold))
                .foregroundStyle(.secondary)
                .frame(width: 18, height: 16)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(label)
    }

    private func wrap(_ delta: Int) {
        value = Self.steppedValue(value, delta: delta, range: range)
    }

    /// Single entry point for every step interaction (stepper buttons and the
    /// accessibility adjustable action). While the field is focused, the
    /// `onChange(of: value)` sync deliberately does nothing to protect
    /// in-progress typing — so stepping must commit the edit (drop focus) and
    /// update the displayed text itself.
    private func step(_ delta: Int) {
        isFocused = false
        wrap(delta)
        text = Self.displayText(for: value)
    }

    // MARK: - Pure helpers (unit-tested)

    static func steppedValue(_ value: Int, delta: Int, range: ClosedRange<Int>) -> Int {
        let next = value + delta
        if next > range.upperBound { return range.lowerBound }
        if next < range.lowerBound { return range.upperBound }
        return next
    }

    static func displayText(for value: Int) -> String {
        String(format: "%02d", value)
    }

    static func filteredDigits(_ text: String) -> String {
        String(text.filter(\.isNumber).prefix(2))
    }
}

#Preview {
    ContentView(sleepManager: SleepManager())
}
