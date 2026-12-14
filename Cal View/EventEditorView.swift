//
//  EventEditorView.swift
//  Cal View
//
//  One form for both creating and editing an event (replaces the separate
//  CreateEventView and EditEventView, which were near-identical copies).
//

import SwiftUI
import AppKit
import EventKit

/// Repeat choices offered in the editor.
enum RepeatOption: String, CaseIterable, Identifiable {
    case never = "Never"
    case daily = "Every Day"
    case weekly = "Every Week"
    case biweekly = "Every 2 Weeks"
    case monthly = "Every Month"
    case yearly = "Every Year"
    /// An existing rule this list cannot express (e.g. "first Monday", or
    /// one with an end date); left untouched on save.
    case custom = "Custom"

    var id: String { rawValue }

    static let selectable: [RepeatOption] = [.never, .daily, .weekly, .biweekly, .monthly, .yearly]

    var rule: EKRecurrenceRule? {
        switch self {
        case .never, .custom: return nil
        case .daily: return EKRecurrenceRule(recurrenceWith: .daily, interval: 1, end: nil)
        case .weekly: return EKRecurrenceRule(recurrenceWith: .weekly, interval: 1, end: nil)
        case .biweekly: return EKRecurrenceRule(recurrenceWith: .weekly, interval: 2, end: nil)
        case .monthly: return EKRecurrenceRule(recurrenceWith: .monthly, interval: 1, end: nil)
        case .yearly: return EKRecurrenceRule(recurrenceWith: .yearly, interval: 1, end: nil)
        }
    }

    init(event: EKEvent) {
        guard let rule = event.recurrenceRules?.first else {
            self = .never
            return
        }
        let isPlain = (rule.daysOfTheWeek?.count ?? 0) <= 1
            && (rule.daysOfTheMonth?.count ?? 0) <= 1
            && (rule.monthsOfTheYear?.count ?? 0) <= 1
            && (rule.setPositions?.isEmpty ?? true)
            && rule.recurrenceEnd == nil
            && (event.recurrenceRules?.count ?? 0) == 1
        guard isPlain else {
            self = .custom
            return
        }
        switch (rule.frequency, rule.interval) {
        case (.daily, 1): self = .daily
        case (.weekly, 1): self = .weekly
        case (.weekly, 2): self = .biweekly
        case (.monthly, 1): self = .monthly
        case (.yearly, 1): self = .yearly
        default: self = .custom
        }
    }
}

struct EventEditorView: View {
    enum Mode {
        case create(Date)
        case edit(EKEvent)
    }

    @ObservedObject var viewModel: CalendarViewModel
    private let mode: Mode
    private let initialRepeat: RepeatOption
    private let initialAlert: AlertOption

    @State private var title: String
    @State private var startDate: Date
    @State private var endDate: Date
    @State private var isAllDay: Bool
    @State private var timeZone: TimeZone
    @State private var repeatOption: RepeatOption
    @State private var alertOption: AlertOption
    @State private var calendarIdentifier: String
    @State private var location: String
    @State private var urlText: String
    @State private var notes: String
    @State private var showTimeZonePicker = false
    @State private var showRecurringSaveOptions = false
    @FocusState private var titleFocused: Bool

    private let calendar = Calendar.current

    init(viewModel: CalendarViewModel, mode: Mode) {
        self.viewModel = viewModel
        self.mode = mode

        switch mode {
        case .create(let day):
            let start = Self.defaultStart(on: day)
            initialRepeat = .never
            initialAlert = AppSettings.shared.defaultAlert
            _title = State(initialValue: "")
            _startDate = State(initialValue: start)
            _endDate = State(initialValue: start.addingTimeInterval(3600))
            _isAllDay = State(initialValue: false)
            _timeZone = State(initialValue: .current)
            _calendarIdentifier = State(initialValue: viewModel.calendarForNewEvents()?.calendarIdentifier ?? "")
            _location = State(initialValue: "")
            _urlText = State(initialValue: "")
            _notes = State(initialValue: "")

        case .edit(let event):
            initialRepeat = RepeatOption(event: event)
            if let alarm = event.alarms?.first {
                initialAlert = alarm.absoluteDate == nil ? AlertOption(offset: alarm.relativeOffset) : .custom
            } else {
                initialAlert = .none
            }
            _title = State(initialValue: event.title ?? "")
            _startDate = State(initialValue: event.startDate)
            _endDate = State(initialValue: event.endDate)
            _isAllDay = State(initialValue: event.isAllDay)
            _timeZone = State(initialValue: event.timeZone ?? .current)
            _calendarIdentifier = State(initialValue: event.calendar?.calendarIdentifier ?? "")
            _location = State(initialValue: event.location ?? "")
            _urlText = State(initialValue: event.url?.absoluteString ?? "")
            _notes = State(initialValue: event.notes ?? "")
        }
        _repeatOption = State(initialValue: initialRepeat)
        _alertOption = State(initialValue: initialAlert)
    }

    /// New events start at the next full hour on today, or 9 AM on any other day.
    private static func defaultStart(on day: Date) -> Date {
        let calendar = Calendar.current
        let now = Date()
        if calendar.isDate(day, inSameDayAs: now) {
            let thisHour = calendar.dateInterval(of: .hour, for: now)?.start ?? now
            return thisHour.addingTimeInterval(3600)
        }
        return calendar.date(bySettingHour: 9, minute: 0, second: 0, of: day) ?? day
    }

    private var isEditing: Bool {
        if case .edit = mode { return true }
        return false
    }

    private var canSave: Bool {
        !title.trimmingCharacters(in: .whitespaces).isEmpty && selectedCalendar != nil
    }

    private var selectedCalendar: EKCalendar? {
        viewModel.availableCalendars.first { $0.calendarIdentifier == calendarIdentifier }
    }

    // MARK: - Body

    var body: some View {
        VStack(spacing: 0) {
            PanelHeader(title: isEditing ? "Edit Event" : "New Event", backLabel: "Cancel", onBack: cancel) {
                if case .edit(let event) = mode {
                    Button(action: { viewModel.requestDelete(event) }) {
                        Image(systemName: "trash")
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundStyle(.red)
                    }
                    .buttonStyle(.plain)
                    .help("Delete event")
                    .accessibilityLabel("Delete event")
                }
            }

            ThemedDivider()

            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    IconRow(icon: "pencil", color: .blue) {
                        TextField("Title", text: $title)
                            .textFieldStyle(.plain)
                            .font(.system(size: 16, weight: .medium))
                            .focused($titleFocused)
                            .onSubmit(save)
                    }

                    ThemedDivider()
                    dateSection

                    ThemedDivider()
                    optionsSection

                    ThemedDivider()
                    IconRow(icon: "location.fill", color: .red) {
                        TextField("Location or video call link", text: $location)
                            .textFieldStyle(.plain)
                            .font(.system(size: 13))
                    }

                    IconRow(icon: "link", color: .green) {
                        TextField("URL", text: $urlText)
                            .textFieldStyle(.plain)
                            .font(.system(size: 13))
                    }

                    ThemedDivider()
                    IconRow(icon: "note.text", color: .orange) {
                        TextEditor(text: $notes)
                            .font(.system(size: 13))
                            .scrollContentBackground(.hidden)
                            .frame(height: 70)
                            .padding(4)
                            .background(RoundedRectangle(cornerRadius: 6).fill(Color.white.opacity(0.05)))
                            .overlay(alignment: .topLeading) {
                                if notes.isEmpty {
                                    Text("Notes")
                                        .font(.system(size: 13))
                                        .foregroundStyle(.tertiary)
                                        .padding(.leading, 9)
                                        .padding(.top, 4)
                                        .allowsHitTesting(false)
                                }
                            }
                    }
                }
                .padding(16)
            }

            HStack(spacing: 12) {
                if selectedCalendar == nil {
                    Text("No writable calendar")
                        .font(.system(size: 12))
                        .foregroundStyle(.orange)
                }

                Spacer()

                Button(isEditing ? "Save" : "Add Event", action: save)
                    .buttonStyle(.borderedProminent)
                    .keyboardShortcut("s", modifiers: .command)
                    .disabled(!canSave)
                    .help("Save (⌘S, or Return in the title)")
            }
            .padding(12)
            .background(Color.black.opacity(0.3))
        }
        .overlay {
            if showRecurringSaveOptions {
                CustomAlertView(
                    title: "Save Repeating Event",
                    message: "Apply the changes to only this occurrence, or to this and all future ones?",
                    buttons: [
                        AlertButton(title: "This Event Only", role: .default) {
                            showRecurringSaveOptions = false
                            performSave(span: .thisEvent)
                        },
                        AlertButton(title: "All Future Events", role: .default) {
                            showRecurringSaveOptions = false
                            performSave(span: .futureEvents)
                        },
                        AlertButton(title: "Cancel", role: .cancel) {
                            showRecurringSaveOptions = false
                        }
                    ]
                )
            }
        }
        .onAppear {
            if !isEditing {
                titleFocused = true
            }
        }
    }

    // MARK: - Sections

    private var dateSection: some View {
        IconRow(icon: "clock.fill", color: .blue) {
            VStack(alignment: .leading, spacing: 8) {
                Toggle("All-day", isOn: $isAllDay)
                    .toggleStyle(.switch)
                    .controlSize(.small)
                    .font(.system(size: 13))

                Grid(alignment: .leading, horizontalSpacing: 8, verticalSpacing: 6) {
                    GridRow {
                        fieldLabel("Starts")
                        DatePicker("Starts", selection: $startDate, displayedComponents: pickerComponents)
                            .labelsHidden()
                    }
                    GridRow {
                        fieldLabel("Ends")
                        DatePicker("Ends", selection: $endDate, in: startDate..., displayedComponents: pickerComponents)
                            .labelsHidden()
                    }
                }
                .datePickerStyle(.compact)
                // The pickers show the event's own zone, so "9:00" typed
                // for a Tokyo event means 9:00 in Tokyo.
                .environment(\.timeZone, isAllDay ? .current : timeZone)
                .onChange(of: startDate) { old, new in
                    // Moving the start keeps the event's length
                    endDate = endDate.addingTimeInterval(new.timeIntervalSince(old))
                }

                if !isAllDay {
                    Button(action: { showTimeZonePicker = true }) {
                        HStack(spacing: 4) {
                            Image(systemName: "globe")
                                .font(.system(size: 11))
                            Text(timeZone.displayLabel)
                                .font(.system(size: 12))
                                .lineLimit(1)
                            Image(systemName: "chevron.up.chevron.down")
                                .font(.system(size: 9))
                        }
                        .foregroundStyle(timeZoneDiffers ? .green : .gray)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .help("Change the event's time zone")
                    .sheet(isPresented: $showTimeZonePicker) {
                        TimeZonePickerView(selectedTimeZone: Binding(
                            get: { timeZone },
                            set: { changeTimeZone(to: $0) }
                        ))
                    }

                    if timeZoneDiffers {
                        Text("Your time: \(startDate.formatted(date: .abbreviated, time: .shortened))")
                            .font(.system(size: 12))
                            .foregroundStyle(.gray)
                    }
                }
            }
        }
    }

    private var optionsSection: some View {
        IconRow(icon: "calendar", color: .orange) {
            Grid(alignment: .leading, horizontalSpacing: 8, verticalSpacing: 6) {
                GridRow {
                    fieldLabel("Calendar")
                    Picker("Calendar", selection: $calendarIdentifier) {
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
                }
                GridRow {
                    fieldLabel("Repeat")
                    Picker("Repeat", selection: $repeatOption) {
                        ForEach(RepeatOption.selectable) { option in
                            Text(option.rawValue).tag(option)
                        }
                        if initialRepeat == .custom {
                            Text("Custom (keep as is)").tag(RepeatOption.custom)
                        }
                    }
                    .labelsHidden()
                }
                GridRow {
                    fieldLabel("Alert")
                    Picker("Alert", selection: $alertOption) {
                        ForEach(AlertOption.selectable) { option in
                            Text(option.label).tag(option)
                        }
                        if initialAlert == .custom {
                            Text("Custom (keep as is)").tag(AlertOption.custom)
                        }
                    }
                    .labelsHidden()
                }
            }
            .pickerStyle(.menu)
            .controlSize(.small)
        }
    }

    private func fieldLabel(_ text: String) -> some View {
        Text(text)
            .font(.system(size: 13))
            .foregroundStyle(.gray)
            .gridColumnAlignment(.leading)
    }

    private var pickerComponents: DatePickerComponents {
        isAllDay ? [.date] : [.date, .hourAndMinute]
    }

    private var timeZoneDiffers: Bool {
        timeZone.secondsFromGMT(for: startDate) != TimeZone.current.secondsFromGMT(for: startDate)
    }

    // MARK: - Actions

    private func cancel() {
        if case .edit(let event) = mode {
            viewModel.screen = .detail(event)
        } else {
            viewModel.screen = .main
        }
    }

    /// Like Calendar.app, changing the zone keeps the clock time ("9:00")
    /// and moves the actual moment.
    private func changeTimeZone(to newZone: TimeZone) {
        let shift = TimeInterval(timeZone.secondsFromGMT(for: startDate) - newZone.secondsFromGMT(for: startDate))
        timeZone = newZone
        // The end follows through onChange(of: startDate)
        startDate = startDate.addingTimeInterval(shift)
    }

    private func save() {
        guard canSave else { return }
        if case .edit(let event) = mode, event.hasRecurrenceRules {
            if repeatOption != initialRepeat {
                // A changed repeat pattern can only apply from here onward
                performSave(span: .futureEvents)
            } else {
                showRecurringSaveOptions = true
            }
        } else {
            performSave(span: .thisEvent)
        }
    }

    private func performSave(span: EKSpan) {
        guard let targetCalendar = selectedCalendar else { return }

        let event: EKEvent
        switch mode {
        case .create:
            event = EKEvent(eventStore: viewModel.eventStore)
        case .edit(let existing):
            event = existing
        }

        event.title = title.trimmingCharacters(in: .whitespaces)
        event.calendar = targetCalendar
        event.isAllDay = isAllDay

        if isAllDay {
            // All-day events run from the first day's midnight to the end of
            // the last day, and are not tied to a time zone.
            let firstDay = calendar.startOfDay(for: startDate)
            let lastDay = max(calendar.startOfDay(for: endDate), firstDay)
            event.startDate = firstDay
            event.endDate = (calendar.date(byAdding: .day, value: 1, to: lastDay) ?? lastDay).addingTimeInterval(-1)
            event.timeZone = nil
        } else {
            event.startDate = startDate
            event.endDate = max(endDate, startDate)
            event.timeZone = timeZone
        }

        let trimmedLocation = location.trimmingCharacters(in: .whitespaces)
        event.location = trimmedLocation.isEmpty ? nil : trimmedLocation
        event.notes = notes.isEmpty ? nil : notes
        event.url = normalizedURL

        // Only touch the repeat rule and alert when they were changed, so a
        // custom rule or several alerts set elsewhere survive an edit.
        if repeatOption != initialRepeat, repeatOption != .custom {
            event.recurrenceRules = repeatOption.rule.map { [$0] }
        }
        if alertOption != initialAlert || !isEditing, alertOption != .custom {
            event.alarms = alertOption.offset.map { [EKAlarm(relativeOffset: $0)] }
        }

        if viewModel.save(event, span: span) {
            viewModel.select(event.startDate, reveal: true)
            viewModel.screen = .main
        }
    }

    /// The URL field as a URL; "example.com" becomes "https://example.com".
    private var normalizedURL: URL? {
        let text = urlText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return nil }
        if text.contains("://") || text.hasPrefix("mailto:") || text.hasPrefix("tel:") {
            return URL(string: text)
        }
        return URL(string: "https://\(text)")
    }
}

#Preview {
    EventEditorView(viewModel: CalendarViewModel(sampleData: true), mode: .create(Date()))
        .frame(width: 360, height: 600)
        .background(Color.black)
}
