//
//  SettingsView.swift
//  Cal View
//
//  Created by Curtis Netterville on 11/21/25.
//

import SwiftUI
import AppKit
import EventKit

struct SettingsView: View {
    @ObservedObject var launchAtLoginManager: LaunchAtLoginManager
    @ObservedObject var viewModel: CalendarViewModel
    @ObservedObject var settings: AppSettings

    var body: some View {
        VStack(spacing: 0) {
            PanelHeader(title: "Settings", onBack: { viewModel.screen = .main })

            ThemedDivider()

            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    section("General") {
                        row(
                            "Launch at Login",
                            detail: launchAtLoginManager.needsApproval
                                ? "Waiting for approval in System Settings › General › Login Items"
                                : "Start Cal View when you log in"
                        ) {
                            Toggle("Launch at Login", isOn: Binding(
                                get: { launchAtLoginManager.isEnabled },
                                set: { launchAtLoginManager.setEnabled($0) }
                            ))
                            .labelsHidden()
                        }
                    }

                    section("Menu Bar") {
                        row("Icon Shows", detail: iconDetail) {
                            HStack(spacing: 8) {
                                MenuBarIconPreview(text: iconPreviewText)
                                Picker("Icon Shows", selection: $settings.menuBarStyle) {
                                    ForEach(MenuBarStyle.allCases) { style in
                                        Text(style.label).tag(style)
                                    }
                                }
                                .labelsHidden()
                                .fixedSize()
                            }
                        }

                        ThemedDivider()

                        row("Show Next Event", detail: "Title and start time beside the icon") {
                            Toggle("Show Next Event", isOn: $settings.showNextEventInMenuBar)
                                .labelsHidden()
                        }
                    }

                    section("Events") {
                        row("Default Calendar", detail: "For new events") {
                            Picker("Default Calendar", selection: defaultCalendarBinding) {
                                Text("System Default").tag("")
                                Divider()
                                ForEach(viewModel.writableCalendars, id: \.calendarIdentifier) { item in
                                    Label {
                                        Text(item.title)
                                    } icon: {
                                        Image(nsImage: item.dotImage)
                                    }
                                    .tag(item.calendarIdentifier)
                                }
                            }
                            .labelsHidden()
                            .frame(maxWidth: 150)
                        }

                        ThemedDivider()

                        row("Default Alert", detail: "For new events") {
                            Picker("Default Alert", selection: $settings.defaultAlert) {
                                ForEach(AlertOption.selectable) { option in
                                    Text(option.label).tag(option)
                                }
                            }
                            .labelsHidden()
                            .frame(maxWidth: 150)
                        }

                        ThemedDivider()

                        row("Show Coming Up", detail: "List the next events under the selected day") {
                            Toggle("Show Coming Up", isOn: $settings.showUpcoming)
                                .labelsHidden()
                        }
                    }

                    section("Keyboard") {
                        VStack(alignment: .leading, spacing: 5) {
                            shortcut("← → ↑ ↓", "Move the selected day")
                            shortcut("⌘← ⌘→", "Previous / next period")
                            shortcut("T", "Today")
                            shortcut("N", "New event")
                            shortcut("⌘F", "Search")
                            shortcut("⌘1 ⌘2 ⌘3", "Month / 4 months / week")
                            shortcut("Esc", "Back, or close")
                        }
                    }

                    Text("Cal View \(appVersion)")
                        .font(.caption)
                        .foregroundStyle(.white.opacity(0.4))
                        .frame(maxWidth: .infinity)
                }
                .padding(14)
            }
            .pickerStyle(.menu)
            .toggleStyle(.switch)
            .controlSize(.small)

            Button(action: { NSApplication.shared.terminate(nil) }) {
                Label("Quit Cal View", systemImage: "power")
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(.red.opacity(0.9))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 9)
                    .background(RoundedRectangle(cornerRadius: 8).fill(Color.red.opacity(0.08)))
                    .overlay(RoundedRectangle(cornerRadius: 8).strokeBorder(Color.red.opacity(0.2), lineWidth: 1))
            }
            .buttonStyle(.plain)
            .help("Quit (⌘Q)")
            .padding(12)
            .background(Color.black.opacity(0.3))
        }
        .onAppear { launchAtLoginManager.updateStatus() }
    }

    // MARK: - Building blocks

    private func section<Content: View>(_ title: String, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(title.uppercased())
                .font(.system(size: 10, weight: .bold))
                .foregroundStyle(.gray)
                .tracking(0.5)
                .padding(.leading, 2)

            VStack(alignment: .leading, spacing: 10) {
                content()
            }
            .padding(12)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(RoundedRectangle(cornerRadius: 10).fill(Color.white.opacity(0.07)))
        }
    }

    private func row<Control: View>(_ title: String, detail: String, @ViewBuilder control: () -> Control) -> some View {
        HStack(spacing: 8) {
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.system(size: 13))
                    .foregroundStyle(.white)
                Text(detail)
                    .font(.system(size: 11))
                    .foregroundStyle(.white.opacity(0.55))
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 8)
            control()
        }
    }

    private func shortcut(_ keys: String, _ meaning: String) -> some View {
        HStack(spacing: 8) {
            Text(keys)
                .font(.system(size: 11, weight: .medium, design: .monospaced))
                .foregroundStyle(.white.opacity(0.85))
                .frame(width: 92, alignment: .leading)
            Text(meaning)
                .font(.system(size: 12))
                .foregroundStyle(.white.opacity(0.6))
        }
    }

    // MARK: - Values

    private var iconDetail: String {
        switch settings.menuBarStyle {
        case .eventCount: return "How many of today's events are left"
        case .dayOfMonth: return "The day of the month"
        }
    }

    private var iconPreviewText: String {
        switch settings.menuBarStyle {
        case .eventCount: return MenuBarIcon.countText(viewModel.remainingEventsToday)
        case .dayOfMonth: return "\(Calendar.current.component(.day, from: viewModel.now))"
        }
    }

    /// "" stands for "no choice — use the system default calendar".
    private var defaultCalendarBinding: Binding<String> {
        Binding(
            get: {
                let identifier = settings.defaultCalendarIdentifier ?? ""
                return viewModel.writableCalendars.contains { $0.calendarIdentifier == identifier } ? identifier : ""
            },
            set: { settings.defaultCalendarIdentifier = $0.isEmpty ? nil : $0 }
        )
    }

    private var appVersion: String {
        let info = Bundle.main.infoDictionary
        let version = info?["CFBundleShortVersionString"] as? String ?? "?"
        let build = info?["CFBundleVersion"] as? String ?? "?"
        return "\(version) (\(build))"
    }
}

#Preview {
    SettingsView(
        launchAtLoginManager: LaunchAtLoginManager(),
        viewModel: CalendarViewModel(sampleData: true),
        settings: AppSettings.shared
    )
    .frame(width: 360, height: 640)
    .background(Color.black)
}
