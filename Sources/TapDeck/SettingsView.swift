import AppKit
import QuartzCore
import ServiceManagement
import SwiftUI
import UniformTypeIdentifiers

struct SettingsView: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @EnvironmentObject private var preferences: PreferencesStore
    @EnvironmentObject private var coordinator: GestureCoordinator

    @EnvironmentObject private var menuBar: MenuBarController

    @AppStorage("settings.selectedPage") private var selectedPage = SettingsPage.settings
    @State private var loginStatus = LaunchAtLoginController.status
    @State private var loginError: String?
    @State private var settingsWindow: NSWindow?
    @State private var showsPermissionResetConfirmation = false
    @State private var showsRestoreDefaultsConfirmation = false
    @State private var permissionResetErrorMessage: String?

    private enum SettingsPage: String, CaseIterable, Hashable, Identifiable {
        case general
        case settings
        case test
        case diagnostics

        var id: Self { self }

        var windowHeight: CGFloat {
            switch self {
            case .general: 385
            case .settings, .test, .diagnostics: 660
            }
        }

        var title: String {
            switch self {
            case .general: L10n.string("navigation.general", "General")
            case .settings: L10n.string("navigation.gestures", "Gestures")
            case .test: L10n.string("navigation.test", "Test")
            case .diagnostics: L10n.string("navigation.diagnostics", "Diagnostics")
            }
        }

        var symbol: String {
            switch self {
            case .general: "gearshape"
            case .settings: "hand.tap"
            case .test: "waveform.path.ecg"
            case .diagnostics: "stethoscope"
            }
        }
    }

    var body: some View {
        TabView(selection: $selectedPage) {
            generalPage
                .tabItem { tabLabel(.general) }
                .tag(SettingsPage.general)
            settingsPage
                .tabItem { tabLabel(.settings) }
                .tag(SettingsPage.settings)
            testPage
                .tabItem { tabLabel(.test) }
                .tag(SettingsPage.test)
            diagnosticsPage
                .tabItem { tabLabel(.diagnostics) }
                .tag(SettingsPage.diagnostics)
        }
        .frame(minWidth: 620, minHeight: 260)
        .background {
            SettingsWindowReader { window in
                guard settingsWindow !== window else { return }
                settingsWindow = window
                if let window {
                    resize(window, for: selectedPage, animate: false)
                }
            }
            .frame(width: 0, height: 0)
            .allowsHitTesting(false)
        }
        .onReceive(NotificationCenter.default.publisher(for: NSWindow.willCloseNotification)) { notification in
            guard let window = notification.object as? NSWindow, window === settingsWindow else { return }
            if selectedPage == .test { selectedPage = .settings }
            coordinator.setTesting(false)
            NSApp.setActivationPolicy(.accessory)
        }
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
            loginStatus = LaunchAtLoginController.status
        }
        .onChange(of: selectedPage) { _, page in
            coordinator.setTesting(page == .test)
        }
        .task(id: selectedPage) {
            // Let the native settings tab finish its layout before resizing the window.
            await Task.yield()
            guard !Task.isCancelled, let settingsWindow else { return }
            resize(settingsWindow, for: selectedPage, animate: settingsWindow.isVisible && !reduceMotion)
        }
        .onAppear {
            NSApp.setActivationPolicy(.regular)
            coordinator.setTesting(selectedPage == .test)
        }
        .onDisappear { coordinator.setTesting(false) }
        .alert(
            L10n.string("dialog.reset_accessibility.title", "Reset Accessibility Permission?"),
            isPresented: $showsPermissionResetConfirmation
        ) {
            Button(L10n.string("dialog.reset_accessibility.action", "Reset and Open System Settings"), role: .destructive) {
                resetAccessibilityPermission()
            }
            Button(L10n.string("common.cancel", "Cancel"), role: .cancel) {}
        } message: {
            Text(L10n.string(
                "dialog.reset_accessibility.message",
                "The current authorization will be removed. You will need to allow this app again in System Settings."
            ))
        }
        .alert(
            L10n.string("dialog.restore_defaults.title", "Reset Gesture Settings?"),
            isPresented: $showsRestoreDefaultsConfirmation
        ) {
            Button(L10n.string("dialog.restore_defaults.action", "Restore Defaults"), role: .destructive) {
                preferences.value = AppPreferences()
                coordinator.refresh()
            }
            Button(L10n.string("common.cancel", "Cancel"), role: .cancel) {}
        } message: {
            Text(L10n.string(
                "dialog.restore_defaults.message",
                "This will restore gesture recognition, actions, sensitivity, and haptic feedback. Login and menu bar settings will stay as they are."
            ))
        }
        .alert(
            L10n.string("alert.accessibility_reset_failed.title", "Could Not Reset Accessibility Permission"),
            isPresented: Binding(
                get: { permissionResetErrorMessage != nil },
                set: { if !$0 { permissionResetErrorMessage = nil } }
            )
        ) {
            Button(L10n.string("common.ok", "OK"), role: .cancel) {}
        } message: {
            Text(permissionResetErrorMessage ?? L10n.string("common.unknown_error", "Unknown error"))
        }
    }

    private func resize(_ window: NSWindow, for page: SettingsPage, animate: Bool) {
        let frame = window.frame
        let visibleFrame = (window.screen ?? NSScreen.main)?.visibleFrame
        let height = min(page.windowHeight, visibleFrame?.height ?? page.windowHeight)
        let top = if let visibleFrame {
            max(visibleFrame.minY + height, min(frame.maxY, visibleFrame.maxY))
        } else {
            frame.maxY
        }
        let target = NSRect(x: frame.minX, y: top - height, width: frame.width, height: height)
        guard target != frame else { return }
        if animate {
            NSAnimationContext.runAnimationGroup { context in
                context.duration = 0.25
                context.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
                window.animator().setFrame(target, display: true)
            }
        } else {
            window.setFrame(target, display: true)
        }
    }

    private func tabLabel(_ page: SettingsPage) -> some View {
        Label(page.title, systemImage: page.symbol)
    }

    private var settingsPage: some View {
        SettingsPane {
            statusContent
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Text(L10n.string("section.gestures.title", "Gestures and Actions"))
                        .font(.headline)
                        .accessibilityAddTraits(.isHeader)
                    Spacer()
                    Text(L10n.format("gestures.enabled_count", "%d of %d enabled",
                                     preferences.value.activeGestureCount, GestureKind.allCases.count))
                        .foregroundStyle(.secondary)
                        .font(.callout.monospacedDigit())
                }
                GroupBox {
                    VStack(spacing: 0) {
                        ForEach(GestureKind.allCases) { gesture in
                            if gesture != GestureKind.allCases.first { Divider() }
                            GestureRow(gesture: gesture)
                                .padding(.vertical, 5)
                        }
                    }
                    .padding(.horizontal, 6)
                }
                Text(L10n.string(
                    "gestures.assignment_hint",
                    "Choose an action to enable a gesture. Turn it off to keep the assignment for later."
                ))
                .font(.caption)
                .foregroundStyle(.secondary)
            }

            sensitivitySettings

            Label(
                L10n.string(
                    "footer.gesture_explanation",
                    "Tap by touching and lifting quickly. For a click, press down until you feel the trackpad click."
                ),
                systemImage: "info.circle"
            )
            .font(.caption)
            .foregroundStyle(.secondary)
        }
    }

    private var testPage: some View {
        SettingsPane {
            statusContent
            testTrackpad
            testResults
        }
    }

    private var generalPage: some View {
        SettingsPane {
            statusContent
            HStack(alignment: .top, spacing: 16) {
                generalGroup(L10n.string("settings.group.recognition", "Gesture Recognition")) {
                    generalToggle(L10n.string("page.gestures.enable", "Enable Recognition"), isOn: masterEnabled)
                    Divider()
                    generalToggle(L10n.string("advanced.haptic_feedback.title", "Haptic Feedback"), isOn: Binding(
                        get: { preferences.value.hapticFeedback },
                        set: { preferences.value.hapticFeedback = $0 }
                    ))
                }
                generalGroup(L10n.string("settings.group.launch_and_display", "Launch and Display")) {
                    generalToggle(L10n.string("settings.show_menu_bar_icon", "Show in Menu Bar"), isOn: $menuBar.isVisible)
                    Divider()
                    generalToggle(L10n.string("advanced.launch_at_login.title", "Launch at Login"), isOn: Binding(
                        get: { loginStatus == .enabled || loginStatus == .requiresApproval },
                        set: { enabled in
                            do {
                                try LaunchAtLoginController.setEnabled(enabled)
                                loginError = nil
                            } catch {
                                loginError = error.localizedDescription
                            }
                            loginStatus = LaunchAtLoginController.status
                        }
                    ))
                    .disabled(!LaunchAtLoginController.isAvailable)
                }
            }
            .toggleStyle(.switch)
            .controlSize(.small)
            if let loginError {
                Label(loginError, systemImage: "exclamationmark.triangle")
                    .foregroundStyle(.orange)
            } else if loginStatus == .requiresApproval {
                Button(L10n.string("login.approval", "Allow TapDeck in Login Items…")) {
                    SMAppService.openSystemSettingsLoginItems()
                }
            } else if !LaunchAtLoginController.isAvailable {
                Text(L10n.string("login.unavailable", "Launch at Login requires the release app."))
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            if !menuBar.isVisible {
                Label(L10n.string("settings.reopen", "Open TapDeck from Finder or Spotlight to return to Settings."),
                      systemImage: "magnifyingglass")
                    .font(.callout)
            }
            Divider()
            Label(
                L10n.string(
                    "footer.privacy",
                    "All recognition happens locally, with no networking, analytics, or telemetry."
                ),
                systemImage: "hand.raised.fill"
            )
            .font(.caption)
            .foregroundStyle(.secondary)
        }
    }

    private func generalToggle(_ title: String, isOn: Binding<Bool>) -> some View {
        HStack {
            Text(title)
            Spacer()
            Toggle(title, isOn: isOn).labelsHidden()
        }
    }

    private func generalGroup<Content: View>(_ title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.subheadline.weight(.semibold))
                .accessibilityAddTraits(.isHeader)
            GroupBox {
                VStack(spacing: 8) { content() }
                    .padding(6)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var diagnosticsPage: some View {
        VStack(alignment: .leading, spacing: 12) {
            activityStatus
            HStack {
                Button(L10n.string("permission.open_system_settings", "Open System Settings")) {
                    if coordinator.status == .needsPermission {
                        coordinator.requestPermission()
                    }
                    AccessibilityController.openSettings()
                }
                Button(L10n.string("advanced.open_trackpad_settings", "Open Trackpad Settings")) {
                    AccessibilityController.openTrackpadSettings()
                }
                Spacer()
                Menu(L10n.string("section.maintenance", "Permissions and Maintenance")) {
                    Button(L10n.string("advanced.reset_accessibility", "Reset Accessibility Permission"), role: .destructive) {
                        showsPermissionResetConfirmation = true
                    }
                    Button(L10n.string("advanced.restore_defaults", "Reset Gesture Settings"), role: .destructive) {
                        showsRestoreDefaultsConfirmation = true
                    }
                }
                .fixedSize()
            }

            Divider()

            ActivityLogView(log: coordinator.activityLog)
        }
        .padding(20)
    }

    @ViewBuilder
    private var statusContent: some View {
        if coordinator.status == .needsPermission {
            permissionNotice
        } else if let warningMessage {
            warningNotice(message: warningMessage)
        } else {
            activityStatus
        }
    }

    private var masterEnabled: Binding<Bool> {
        Binding(
            get: { preferences.value.isEnabled },
            set: {
                preferences.value.isEnabled = $0
                coordinator.refresh()
            }
        )
    }

    private var activityStatus: some View {
        HStack(spacing: 12) {
            StatusDot(color: Color(nsColor: coordinator.status.color), size: 10)
            VStack(alignment: .leading, spacing: 2) {
                Text(coordinator.statusTitle)
                    .fontWeight(.semibold)
                Text(activityDetail)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .contentTransition(.numericText())
            }
            Spacer()
            if coordinator.status == .stopped && selectedPage != .general {
                Button(L10n.string("status.resume", "Resume")) { masterEnabled.wrappedValue = true }
            } else if coordinator.status == .unconfigured {
                if selectedPage != .settings {
                    Button(SettingsPage.settings.title) { selectedPage = .settings }
                }
            } else if coordinator.status != .needsPermission && coordinator.status != .stopped {
                Button {
                    coordinator.reconnect()
                } label: {
                    Label(L10n.string("common.reconnect", "Reconnect"), systemImage: "arrow.clockwise")
                }
                .buttonStyle(.bordered)
                .help(coordinator.lastRecovery.map {
                    L10n.format("help.last_reconnect", "Last reconnect: %@", $0.formatted(date: .omitted, time: .standard))
                } ?? L10n.string("help.reconnect", "Reconnect the trackpad and event monitor without changing settings."))
            }
        }
        .padding(10)
        .background(.quaternary.opacity(0.35), in: RoundedRectangle(cornerRadius: 8))
    }

    private var activityDetail: String {
        if coordinator.status == .needsPermission { return permissionMessage }
        if let warningMessage { return warningMessage }
        if coordinator.status == .unconfigured {
            return L10n.string("status.choose_action", "Choose an action and turn on a gesture to start listening.")
        }
        if coordinator.status == .stopped {
            return L10n.string("status.gesture_recognition_paused", "Gesture recognition is paused")
        }
        if !coordinator.isTesting && coordinator.fingerCount > 0 {
            return L10n.currentFingers(coordinator.fingerCount)
        }
        if let lastGesture = coordinator.lastGesture {
            return L10n.format("format.last_recognized", "Last recognized: %@", lastGesture.title)
        }
        return coordinator.isTesting
            ? L10n.string("status.waiting_test_input", "Waiting for trackpad input; configured actions will not run")
            : L10n.string("status.ready_for_input", "Ready for trackpad input")
    }

    private var sensitivitySettings: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text(L10n.string("section.sensitivity", "Recognition Sensitivity"))
                    .font(.headline)
                    .accessibilityAddTraits(.isHeader)
                Spacer()
                Button(L10n.string("sensitivity.reset", "Reset Sensitivity")) {
                    preferences.value.resetSensitivity()
                    coordinator.updateSensitivity()
                }
                .controlSize(.small)
                .disabled(preferences.value.usesDefaultSensitivity)
            }
            SliderSetting(
                title: L10n.string("advanced.tap_duration.title", "Maximum Tap Duration"),
                detail: L10n.string("advanced.tap_duration.subtitle", "Longest contact time before fingers lift"),
                value: Binding(get: { preferences.value.tapDuration }, set: {
                    preferences.value.tapDuration = $0
                    coordinator.updateSensitivity()
                }),
                range: AppPreferences.tapDurationRange,
                stepsPerUnit: 100,
                valueText: "\(Int((preferences.value.tapDuration * 1000).rounded())) ms"
            )
            SliderSetting(
                title: L10n.string("advanced.movement_tolerance.title", "Movement Tolerance"),
                detail: L10n.string("advanced.movement_tolerance.subtitle", "Allowed finger movement during a tap"),
                value: Binding(get: { preferences.value.movementTolerance }, set: {
                    preferences.value.movementTolerance = $0
                    coordinator.updateSensitivity()
                }),
                range: AppPreferences.movementToleranceRange,
                stepsPerUnit: 1_000,
                valueText: String(format: "%.1f%%", preferences.value.movementTolerance * 100)
            )
        }
    }

    private func resetAccessibilityPermission() {
        coordinator.stop()
        do {
            try AccessibilityController.reset()
            coordinator.requestPermission()
            AccessibilityController.openSettings()
        } catch {
            permissionResetErrorMessage = error.localizedDescription
            coordinator.refresh()
        }
    }

    private var permissionNotice: some View {
        StatusNotice(
            symbol: "lock.shield.fill",
            color: .orange,
            title: L10n.string("permission.title", "Accessibility Permission Required"),
            message: permissionMessage
        ) {
            Button(L10n.string("permission.reset", "Reset Permission")) {
                showsPermissionResetConfirmation = true
            }
            Button(L10n.string("permission.open_system_settings", "Open System Settings")) {
                coordinator.requestPermission()
                AccessibilityController.openSettings()
            }
            .buttonStyle(.borderedProminent)
        }
    }

    private var permissionMessage: String {
        L10n.string(
            "permission.message",
            "Allow TapDeck in Privacy & Security → Accessibility to recognize clicks and send your chosen actions."
        )
    }

    private var warningMessage: String? {
        switch coordinator.status {
        case .noTrackpad:
            L10n.string("warning.no_trackpad.message", "Make sure a trackpad is connected, then reconnect.")
        case .eventMonitorUnavailable:
            L10n.string("warning.event_monitor.message", "Make sure Accessibility permission is allowed, then reconnect.")
        default:
            nil
        }
    }

    private func warningNotice(message: String) -> some View {
        StatusNotice(
            symbol: "exclamationmark.triangle.fill",
            color: .orange,
            title: coordinator.status == .noTrackpad
                ? L10n.string("warning.no_trackpad.title", "Trackpad Not Found")
                : L10n.string("warning.event_monitor.title", "Could Not Start Event Monitoring"),
            message: message
        ) {
            Button(L10n.string("common.reconnect", "Reconnect")) { coordinator.reconnect() }
                .buttonStyle(.borderedProminent)
        }
    }

    private var testTrackpad: some View {
        HStack(spacing: 24) {
            TrackpadPreview(contacts: coordinator.testContacts)
                .frame(width: 244, height: 148)
            VStack(alignment: .leading, spacing: 8) {
                Text(coordinator.fingerCount == 0
                     ? L10n.string("test.waiting_for_input", "Waiting for Trackpad Input")
                     : L10n.detectedFingers(coordinator.fingerCount))
                    .font(.headline)
                    .contentTransition(.numericText())
                Text(coordinator.fingerCount == 0
                     ? L10n.string("test.place_fingers", "Place your fingers on the trackpad to begin testing.")
                     : L10n.string("test.complete_gesture", "Keep contact or finish the press to test the gesture."))
                    .foregroundStyle(.secondary)
                Label(
                    L10n.string("test.actions_not_run", "Test mode only — configured actions will not run."),
                    systemImage: "shield.lefthalf.filled"
                )
                .font(.callout)
                .foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.horizontal, 8)
    }

    private var testResults: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(L10n.string("test.results.title", "Recognition Results"))
                    .font(.headline)
                    .accessibilityAddTraits(.isHeader)
                Text(verbatim: "\(coordinator.testCounts.count) / \(GestureKind.allCases.count)")
                    .monospacedDigit()
                    .foregroundStyle(.secondary)
                Spacer()
                Button(L10n.string("test.clear_results", "Clear Results")) {
                    coordinator.clearTestResults()
                }
                .disabled(coordinator.testCounts.isEmpty)
            }
            GroupBox {
                VStack(spacing: 0) {
                    ForEach(GestureKind.allCases) { gesture in
                        let count = coordinator.testCounts[gesture, default: 0]
                        let binding = preferences.binding(for: gesture)
                        if gesture != GestureKind.allCases.first { Divider() }
                        HStack(spacing: 10) {
                            Image(systemName: count > 0 ? "checkmark.circle.fill" : "circle")
                                .foregroundStyle(count > 0 ? Color.green : .secondary)
                                .accessibilityHidden(true)
                            Text(gesture.title)
                                .fontWeight(coordinator.lastGesture == gesture ? .semibold : .regular)
                            Spacer()
                            Text(binding.isActive
                                 ? (binding.action == .openApplication ? binding.application?.displayName ?? "" : binding.action.title)
                                 : L10n.string("test.disabled", "Off"))
                                .foregroundStyle(.secondary)
                                .lineLimit(1)
                            Text(verbatim: "×\(count)")
                                .frame(width: 50, alignment: .trailing)
                                .monospacedDigit()
                                .foregroundStyle(count > 0 ? .primary : .secondary)
                                .accessibilityLabel(L10n.format("test.count", "Recognized %d times", count))
                        }
                        .padding(.vertical, 8)
                        .accessibilityElement(children: .combine)
                    }
                }
                .padding(.horizontal, 6)
            }
        }
    }
}

private struct TrackpadPreview: View {
    @ObservedObject var contacts: TestContacts

    var body: some View {
        GeometryReader { proxy in
            let outline = RoundedRectangle(cornerRadius: 16, style: .continuous)
            ZStack {
                outline.fill(Color(nsColor: .controlBackgroundColor))
                outline.strokeBorder(.separator, lineWidth: 1)
                if contacts.points.isEmpty {
                    Image(systemName: "hand.tap")
                        .font(.system(size: 30, weight: .light))
                        .foregroundStyle(.tertiary)
                }
                ForEach(contacts.points, id: \.id) { point in
                    Circle()
                        .fill(Color.accentColor)
                        .frame(width: 14, height: 14)
                        .padding(5)
                        .background(Color.accentColor.opacity(0.18), in: Circle())
                        .position(x: 12 + CGFloat(min(1, max(0, point.x))) * (proxy.size.width - 24),
                                  y: 12 + CGFloat(1 - min(1, max(0, point.y))) * (proxy.size.height - 24))
                }
            }
        }
        .accessibilityHidden(true)
    }
}

private struct SettingsPane<Content: View>: View {
    @ViewBuilder let content: Content

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                content
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(20)
        }
    }
}

private struct StatusDot: View {
    let color: Color
    var size: CGFloat = 8

    var body: some View {
        Circle()
            .fill(color)
            .frame(width: size, height: size)
            .accessibilityHidden(true)
    }
}

private struct StatusNotice<Actions: View>: View {
    let symbol: String
    let color: Color
    let title: String
    let message: String
    let actions: Actions

    init(
        symbol: String,
        color: Color,
        title: String,
        message: String,
        @ViewBuilder actions: () -> Actions
    ) {
        self.symbol = symbol
        self.color = color
        self.title = title
        self.message = message
        self.actions = actions()
    }

    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: symbol)
                .foregroundStyle(color)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 6) {
                Text(title).fontWeight(.semibold)
                Text(message)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
                HStack(spacing: 8) { actions }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

private struct GestureIcon: View {
    let gesture: GestureKind
    let active: Bool

    var body: some View {
        let color = active ? Color.accentColor : .secondary
        HStack(spacing: 2) {
            ForEach(0..<gesture.fingerCount, id: \.self) { _ in
                Circle()
                    .strokeBorder(color, lineWidth: 1.25)
                    .background(gesture.isTap ? .clear : color, in: Circle())
                    .frame(width: 5, height: 5)
            }
        }
        .frame(width: 34, height: 21)
        .background(color.opacity(0.09), in: RoundedRectangle(cornerRadius: 5))
        .overlay(RoundedRectangle(cornerRadius: 5).strokeBorder(color.opacity(0.45)))
        .accessibilityHidden(true)
    }
}

private struct GestureRow: View {
    @EnvironmentObject private var preferences: PreferencesStore
    @EnvironmentObject private var coordinator: GestureCoordinator
    let gesture: GestureKind

    static let actionWidth: CGFloat = 214

    private var binding: GestureBinding { preferences.binding(for: gesture) }

    var body: some View {
        VStack(alignment: .leading, spacing: 9) {
            HStack(spacing: 12) {
                GestureIcon(gesture: gesture, active: binding.isActive)
                Text(gesture.title)
                    .foregroundStyle(binding.isActive ? .primary : .secondary)
                    .help(gesture.subtitle)
                Spacer(minLength: 8)
                Picker(
                    L10n.format("gesture_row.action_for", "Action for %@", gesture.title),
                    selection: Binding(get: { binding.action }, set: { action in
                        if action == .openApplication && binding.application == nil {
                            chooseApplication()
                        } else {
                            preferences.update(gesture, enabled: action != .none, action: action)
                            coordinator.refresh()
                        }
                    })
                ) {
                    ForEach(GestureAction.allCases) { action in
                        if [.quickLook, .openApplication, .none].contains(action) { Divider() }
                        Label(action.title, systemImage: action.symbol).tag(action)
                    }
                }
                .pickerStyle(.menu)
                .labelsHidden()
                .frame(width: Self.actionWidth, alignment: .trailing)

                Toggle(gesture.title, isOn: Binding(get: { binding.isActive }, set: {
                    preferences.update(gesture, enabled: $0)
                    coordinator.refresh()
                }))
                .labelsHidden()
                .toggleStyle(.switch)
                .controlSize(.small)
                .disabled(!binding.isConfigured)
                .help(binding.isConfigured ? gesture.subtitle : L10n.string("gesture.choose_first", "Choose an action to enable this gesture."))
            }

            if binding.action == .openApplication {
                HStack(spacing: 8) {
                    if let application = binding.application {
                        Label(application.displayName, systemImage: "app.fill")
                            .lineLimit(1)
                            .help(application.path)
                    } else {
                        Label(
                            L10n.string("gesture_row.no_app_selected", "No App Selected"),
                            systemImage: "exclamationmark.circle.fill"
                        )
                            .foregroundStyle(.orange)
                    }
                    Spacer()
                    Button(binding.application == nil
                           ? L10n.string("gesture_row.choose_app", "Choose App")
                           : L10n.string("gesture_row.change_app", "Change App")) {
                        chooseApplication()
                    }
                }
                .font(.subheadline)
                .padding(.leading, 20)
            }
        }
    }

    private func chooseApplication() {
        let panel = NSOpenPanel()
        panel.title = L10n.string(
            "app_picker.title",
            "Choose an App to Open or Bring Forward"
        )
        panel.prompt = L10n.string("app_picker.prompt", "Choose")
        panel.directoryURL = URL(fileURLWithPath: "/Applications", isDirectory: true)
        panel.allowedContentTypes = [.application]
        panel.canChooseFiles = true
        panel.canChooseDirectories = false
        panel.allowsMultipleSelection = false
        let choose: (NSApplication.ModalResponse) -> Void = { response in
            guard response == .OK, let url = panel.url else { return }
            let target = ApplicationTarget(
                bundleIdentifier: Bundle(url: url)?.bundleIdentifier,
                path: url.path,
                displayName: url.deletingPathExtension().lastPathComponent
            )
            preferences.setApplication(target, for: gesture)
            coordinator.refresh()
        }
        if let window = NSApp.keyWindow {
            panel.beginSheetModal(for: window, completionHandler: choose)
        } else {
            panel.begin(completionHandler: choose)
        }
    }
}

private struct SliderSetting: View {
    let title: String
    let detail: String
    @Binding var value: Double
    let range: ClosedRange<Double>
    let stepsPerUnit: Double
    let valueText: String

    var body: some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                Text(title).fontWeight(.medium)
                Text(detail)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer(minLength: 12)
            Slider(value: Binding(get: { value }, set: { newValue in
                let rounded = (newValue * stepsPerUnit).rounded() / stepsPerUnit
                if rounded != value { value = min(range.upperBound, max(range.lowerBound, rounded)) }
            }), in: range) { Text(title) }
                .accessibilityValue(valueText)
                .labelsHidden()
                .frame(width: 150)
            Text(valueText)
                .font(.callout.monospacedDigit())
                .foregroundStyle(.secondary)
                .frame(width: 60, alignment: .trailing)
                .contentTransition(.numericText())
        }
    }
}

private struct ActivityLogView: View {
    @ObservedObject var log: ActivityLog
    @State private var search = ""
    @State private var copied = false
    @State private var copyTask: Task<Void, Never>?

    var body: some View {
        let results = log.entries(matching: search)
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(L10n.string("navigation.activity_log", "Activity Log"))
                    .font(.headline)
                Spacer()
                Toggle(L10n.string("activity_log.enable", "Enable Logging"), isOn: Binding(
                    get: { log.isEnabled },
                    set: { log.setEnabled($0) }
                ))
                .toggleStyle(.checkbox)
                .help(L10n.string(
                    "activity_log.retention",
                    "Keeps up to 1,000 recent events from the current app session."
                ))
            }

            if log.entries.isEmpty {
                VStack(spacing: 8) {
                    Image(systemName: "list.bullet.rectangle")
                        .font(.system(size: 28))
                        .foregroundStyle(.tertiary)
                        .accessibilityHidden(true)
                    Text(log.isEnabled
                         ? L10n.string("activity_log.empty.title", "No Events Yet")
                         : L10n.string("activity_log.disabled.title", "Logging Is Disabled"))
                        .font(.headline)
                    Text(log.isEnabled
                         ? L10n.string("activity_log.empty.description", "Events will appear here after you perform a gesture or reconnect.")
                         : L10n.string("activity_log.disabled.description", "Enable logging to record gestures, monitoring state, and sleep or wake events."))
                        .font(.callout)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                        .frame(maxWidth: 360)
                }
                .padding(24)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(.quaternary.opacity(0.2), in: RoundedRectangle(cornerRadius: 8))
            } else {
                HStack {
                    Image(systemName: "magnifyingglass").foregroundStyle(.secondary)
                    TextField(L10n.string("activity_log.search", "Search categories or events"), text: $search)
                        .textFieldStyle(.plain)
                    if !search.isEmpty {
                        Button { search = "" } label: { Image(systemName: "xmark.circle.fill") }
                            .buttonStyle(.plain)
                            .foregroundStyle(.secondary)
                            .accessibilityLabel(L10n.string("activity_log.clear_search", "Clear Search"))
                    }
                }
                .padding(6)
                .background(.quaternary, in: RoundedRectangle(cornerRadius: 7))
                Table(results.reversed()) {
                    TableColumn(L10n.string("activity_log.column.time", "Time")) { entry in
                        Text(entry.date.formatted(date: .omitted, time: .standard))
                            .monospacedDigit()
                            .help(entry.date.formatted(date: .long, time: .standard))
                    }
                    .width(min: 85, ideal: 100, max: 128)
                    TableColumn(L10n.string("activity_log.column.category", "Category"), value: \.category)
                        .width(min: 75, ideal: 100, max: 120)
                    TableColumn(L10n.string("activity_log.column.event", "Event")) { entry in
                        Text(entry.message)
                            .lineLimit(1)
                            .help(entry.message)
                    }
                    .width(min: 140, ideal: 270)
                }
                .tableStyle(.bordered(alternatesRowBackgrounds: true))
                .overlay {
                    if results.isEmpty {
                        Text(L10n.string("activity_log.no_results", "No Matching Events"))
                            .foregroundStyle(.secondary)
                    }
                }
            }

            HStack {
                Text(L10n.eventCount(results.count))
                    .foregroundStyle(.secondary)
                Spacer()
                Button(copyTitle) {
                    NSPasteboard.general.clearContents()
                    copied = NSPasteboard.general.setString(ActivityLog.plainText(for: results), forType: .string)
                    copyTask?.cancel()
                    copyTask = Task { @MainActor in
                        do { try await Task.sleep(for: .seconds(1.5)) } catch { return }
                        copied = false
                    }
                }
                .disabled(results.isEmpty)
                Button(L10n.string("activity_log.clear_all", "Clear Entire Log"), role: .destructive) {
                    search = ""
                    copied = false
                    log.clear()
                }
                .disabled(log.entries.isEmpty)
            }
        }
        .onChange(of: search) { copied = false }
        .onDisappear {
            copyTask?.cancel()
            copied = false
        }
    }

    private var copyTitle: String {
        if copied { return L10n.string("activity_log.copied", "Copied") }
        return search.isEmpty
            ? L10n.string("activity_log.copy_all", "Copy All")
            : L10n.string("activity_log.copy_matches", "Copy Matches")
    }
}

private struct SettingsWindowReader: NSViewRepresentable {
    let onWindow: (NSWindow?) -> Void

    func makeNSView(context: Context) -> WindowView {
        let view = WindowView()
        view.onWindow = onWindow
        return view
    }

    func updateNSView(_ nsView: WindowView, context: Context) {}

    final class WindowView: NSView {
        var onWindow: ((NSWindow?) -> Void)?

        override func viewDidMoveToWindow() {
            super.viewDidMoveToWindow()
            let attachedWindow = window
            DispatchQueue.main.async { [weak self] in
                self?.onWindow?(attachedWindow)
            }
        }
    }
}
