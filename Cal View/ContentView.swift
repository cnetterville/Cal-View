//
//  ContentView.swift
//  Cal View
//
//  Created by Curtis Netterville on 11/20/25.
//

import SwiftUI
import AppKit
import EventKit

/// The popover: the calendar on the left, and a side panel on the right that
/// shows the day's events or — in the same place, so the popover never jumps
/// in size — an event's details, the event editor, the calendar list or
/// Settings.
struct ContentView: View {
    // Owned by AppDelegate and injected, so the same instance also feeds the
    // menu bar icon.
    @ObservedObject var viewModel: CalendarViewModel
    @StateObject private var launchAtLoginManager = LaunchAtLoginManager()
    @ObservedObject private var settings = AppSettings.shared
    @State private var showMonthYearPicker = false

    private let calendar = Calendar.current

    var body: some View {
        Group {
            switch viewModel.authorizationStatus {
            case .fullAccess:
                mainLayout
            case .notDetermined:
                accessPrompt
            default:
                accessDenied
            }
        }
        .frame(width: Theme.gridWidth + Theme.sideWidth + 36, height: popoverHeight)
        .background(Theme.background)
        .preferredColorScheme(.dark)
        .task {
            if viewModel.authorizationStatus == .notDetermined {
                await viewModel.requestAccess()
            }
        }
    }

    // MARK: - Layout

    private var popoverHeight: CGFloat {
        let desired: CGFloat
        switch viewModel.viewMode {
        case .week: desired = 440
        case .oneMonth: desired = 560
        case .fourMonths: desired = 656
        }
        // Stay clear of the screen edge on small displays
        let available = (NSScreen.main?.visibleFrame.height ?? 800) - 60
        return min(desired, available)
    }

    private var mainLayout: some View {
        HStack(spacing: 12) {
            calendarColumn
                .frame(width: Theme.gridWidth)

            sidePanel
                .frame(width: Theme.sideWidth)
                .background(Theme.panel)
                .overlay { dialogs }
                .clipShape(RoundedRectangle(cornerRadius: 12))
        }
        .padding(12)
    }

    private var calendarColumn: some View {
        VStack(spacing: 8) {
            navigationBar

            switch viewModel.viewMode {
            case .week:
                WeekView(viewModel: viewModel)
                    .background(RoundedRectangle(cornerRadius: 10).fill(Theme.panel))
            case .oneMonth:
                // Scrollable so the grid stays reachable when the popover
                // height is capped on a small screen
                ScrollView(.vertical, showsIndicators: false) {
                    if let month = viewModel.visibleMonths.first {
                        MonthView(month: month, style: .expanded, viewModel: viewModel)
                            .background(RoundedRectangle(cornerRadius: 10).fill(Theme.panel))
                    }
                }
            case .fourMonths:
                ScrollView(.vertical, showsIndicators: false) {
                    fourMonthsGrid
                }
            }
        }
    }

    private var fourMonthsGrid: some View {
        let months = viewModel.visibleMonths
        return VStack(spacing: 12) {
            ForEach(0..<2, id: \.self) { row in
                HStack(spacing: 12) {
                    ForEach(0..<2, id: \.self) { column in
                        let index = row * 2 + column
                        if index < months.count {
                            monthCard(months[index])
                        }
                    }
                }
            }
        }
    }

    private func monthCard(_ month: Date) -> some View {
        let isCurrentMonth = calendar.isDate(month, equalTo: viewModel.now, toGranularity: .month)
        return MonthView(month: month, style: .compact, viewModel: viewModel)
            .background(
                RoundedRectangle(cornerRadius: 10)
                    .fill(Color.black.opacity(isCurrentMonth ? 0.45 : 0.65))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 10)
                    .strokeBorder(Color.white.opacity(isCurrentMonth ? 0.18 : 0.07), lineWidth: 1)
            )
    }

    // MARK: - Navigation bar

    private var navigationBar: some View {
        HStack(spacing: 8) {
            HStack(spacing: 4) {
                navigationButton("chevron.left", help: previousHelp) { viewModel.page(by: -1) }
                navigationButton("chevron.right", help: nextHelp) { viewModel.page(by: 1) }
            }

            Button(action: { viewModel.goToToday() }) {
                Text("Today")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 12)
                    .frame(height: 28)
                    .background(
                        RoundedRectangle(cornerRadius: 7)
                            .fill(viewModel.isShowingToday ? Color.white.opacity(0.1) : Color.blue)
                    )
            }
            .buttonStyle(.plain)
            .help("Go to today (T)")

            // The period on screen; click to jump to any month
            Button(action: { showMonthYearPicker = true }) {
                HStack(spacing: 5) {
                    Text(periodTitle)
                        .font(.system(size: 17, weight: .semibold))
                        .foregroundStyle(.white)
                        .lineLimit(1)
                    Image(systemName: "chevron.down")
                        .font(.system(size: 10, weight: .semibold))
                        .foregroundStyle(.white.opacity(0.5))
                }
                .padding(.leading, 6)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .help("Jump to a month and year")
            .sheet(isPresented: $showMonthYearPicker) {
                MonthYearPickerView(initialDate: viewModel.visibleInterval.start) { year, month in
                    viewModel.jumpToMonth(year: year, month: month)
                }
            }

            Spacer(minLength: 8)

            Picker("View", selection: $viewModel.viewMode) {
                ForEach(CalendarViewMode.allCases, id: \.self) { mode in
                    Text(mode.rawValue).tag(mode)
                }
            }
            .pickerStyle(.segmented)
            .labelsHidden()
            .frame(width: 190)
        }
        .frame(height: 32)
        .padding(.horizontal, 4)
    }

    private func navigationButton(_ systemName: String, help: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: systemName)
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(.white)
                .frame(width: 28, height: 28)
                .background(Circle().fill(Color.white.opacity(0.1)))
                .contentShape(Circle())
        }
        .buttonStyle(.plain)
        .help(help)
        .accessibilityLabel(help)
    }

    private var previousHelp: String {
        viewModel.viewMode == .week ? "Previous week" : "Previous month"
    }

    private var nextHelp: String {
        viewModel.viewMode == .week ? "Next week" : "Next month"
    }

    private var periodTitle: String {
        let interval = viewModel.visibleInterval
        switch viewModel.viewMode {
        case .week:
            let lastDay = calendar.date(byAdding: .day, value: -1, to: interval.end) ?? interval.end
            return (interval.start..<lastDay).formatted(.interval.month(.abbreviated).day().year())
        case .oneMonth:
            return interval.start.formatted(.dateTime.month(.wide).year())
        case .fourMonths:
            let lastMonth = calendar.date(byAdding: .month, value: 3, to: interval.start) ?? interval.start
            let style = Date.FormatStyle.dateTime.month(.abbreviated).year()
            return "\(interval.start.formatted(style)) – \(lastMonth.formatted(style))"
        }
    }

    // MARK: - Side panel

    @ViewBuilder
    private var sidePanel: some View {
        switch viewModel.screen {
        case .main:
            EventListView(viewModel: viewModel)
        case .settings:
            SettingsView(launchAtLoginManager: launchAtLoginManager, viewModel: viewModel, settings: settings)
        case .calendars:
            CalendarSelectionView(viewModel: viewModel)
        case .detail(let event):
            EventDetailView(event: event, viewModel: viewModel)
                .id(event.occurrenceID)
        case .create(let date):
            EventEditorView(viewModel: viewModel, mode: .create(date))
        case .edit(let event):
            EventEditorView(viewModel: viewModel, mode: .edit(event))
                .id(event.occurrenceID)
        }
    }

    /// Delete confirmation and error messages, drawn over the side panel.
    /// (System alerts would take focus and close the transient popover.)
    @ViewBuilder
    private var dialogs: some View {
        if let message = viewModel.errorMessage {
            CustomAlertView(
                title: "Something Went Wrong",
                message: message,
                buttons: [
                    AlertButton(title: "OK", role: .cancel) { viewModel.errorMessage = nil }
                ]
            )
        } else if let event = viewModel.pendingDelete {
            if event.hasRecurrenceRules {
                CustomAlertView(
                    title: "Delete Repeating Event",
                    message: "“\(event.displayTitle)” repeats. Delete only this occurrence, or this and all future ones?",
                    buttons: [
                        AlertButton(title: "Delete This Event Only", role: .destructive) {
                            viewModel.confirmDelete(span: .thisEvent)
                        },
                        AlertButton(title: "Delete All Future Events", role: .destructive) {
                            viewModel.confirmDelete(span: .futureEvents)
                        },
                        AlertButton(title: "Cancel", role: .cancel) { viewModel.pendingDelete = nil }
                    ]
                )
            } else {
                CustomAlertView(
                    title: "Delete Event",
                    message: "Delete “\(event.displayTitle)”? This cannot be undone.",
                    buttons: [
                        AlertButton(title: "Delete", role: .destructive) {
                            viewModel.confirmDelete(span: .thisEvent)
                        },
                        AlertButton(title: "Cancel", role: .cancel) { viewModel.pendingDelete = nil }
                    ]
                )
            }
        }
    }

    // MARK: - Calendar access

    private var accessPrompt: some View {
        VStack(spacing: 16) {
            Image(systemName: "calendar")
                .font(.system(size: 48))
                .foregroundStyle(.secondary)

            Text("Calendar Access Required")
                .font(.headline)

            Text("Cal View needs access to your calendars to show your events.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)

            Button("Grant Access") {
                Task { await viewModel.requestAccess() }
            }
            .buttonStyle(.borderedProminent)
        }
        .padding(40)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private var accessDenied: some View {
        VStack(spacing: 16) {
            Image(systemName: "calendar.badge.exclamationmark")
                .font(.system(size: 48))
                .foregroundStyle(.secondary)

            Text("No Calendar Access")
                .font(.headline)

            Text("Cal View is not allowed to read your calendars. Turn on Full Access for Cal View in System Settings › Privacy & Security › Calendars.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .frame(maxWidth: 420)

            HStack(spacing: 12) {
                Button("Open System Settings") {
                    if let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Calendars") {
                        NSWorkspace.shared.open(url)
                    }
                }
                .buttonStyle(.borderedProminent)

                Button("Check Again") {
                    viewModel.checkAuthorizationStatus()
                }

                Button("Quit") {
                    NSApp.terminate(nil)
                }
            }
        }
        .padding(40)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

#Preview {
    ContentView(viewModel: CalendarViewModel(sampleData: true))
}
