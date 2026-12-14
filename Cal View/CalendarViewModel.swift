//
//  CalendarViewModel.swift
//  Cal View
//
//  Created by Curtis Netterville on 11/20/25.
//

import Foundation
import AppKit
import EventKit
import SwiftUI
import Combine
import os

enum CalendarViewMode: String, CaseIterable {
    case oneMonth = "Month"
    case fourMonths = "4 Mo"
    case week = "Week"
}

/// What the side panel (right column of the popover) is showing.
enum Screen: Equatable {
    case main
    case settings
    case calendars
    case detail(EKEvent)
    case create(Date)
    case edit(EKEvent)

    var isEditor: Bool {
        switch self {
        case .create, .edit: return true
        default: return false
        }
    }
}

@MainActor
final class CalendarViewModel: ObservableObject {
    // MARK: Calendar data

    /// Events in the fetch window around the visible period, sorted by start.
    @Published private(set) var events: [EKEvent] = []
    /// Events from today through the next two weeks, loaded no matter which
    /// period is on screen. The menu bar icon and the "next event" banner use
    /// this, so they stay right while you browse other months.
    @Published private(set) var agenda: [EKEvent] = []
    @Published private(set) var availableCalendars: [EKCalendar] = []
    @Published private(set) var hiddenCalendarIdentifiers: Set<String> = []
    @Published private(set) var authorizationStatus: EKAuthorizationStatus = .notDetermined
    @Published private(set) var lastRefreshDate = Date()

    // MARK: Clock

    /// Updated on every minute boundary; drives countdowns and the icon badge.
    @Published private(set) var now = Date()
    /// Start of the current day; changes at midnight.
    @Published private(set) var today = Calendar.current.startOfDay(for: Date())

    // MARK: UI state

    @Published var selectedDate = Date()
    /// Any date inside the period on screen (see `visibleInterval`).
    @Published private(set) var anchorDate = Date()
    @Published var viewMode: CalendarViewMode {
        didSet {
            guard viewMode != oldValue else { return }
            if persists {
                UserDefaults.standard.set(viewMode.rawValue, forKey: Keys.viewMode)
            }
            // Keep the selected day on screen across a mode switch when it
            // was on screen before; otherwise stay on the same period.
            let previous = interval(for: oldValue, around: anchorDate)
            anchorDate = previous.contains(selectedDate) ? selectedDate : previous.start
            loadEvents()
        }
    }
    @Published var screen: Screen = .main
    @Published var isSearching = false
    /// Event awaiting a delete confirmation.
    @Published var pendingDelete: EKEvent?
    @Published var errorMessage: String?

    // MARK: Private

    private enum Keys {
        static let viewMode = "viewMode"
        static let hiddenCalendars = "hiddenCalendarIdentifiers"
        /// Pre-1.1 key: the calendars that were switched on.
        static let legacySelectedCalendars = "selectedCalendarIdentifiers"
    }

    let eventStore = EKEventStore()
    private let calendar = Calendar.current
    private let log = Logger(subsystem: "com.netterville.Cal-View", category: "calendar")
    private let persists: Bool
    private let usesSampleData: Bool

    /// Events grouped by every day they touch, so day cells do a dictionary
    /// lookup instead of scanning the whole list.
    private var eventsByDay: [Date: [EKEvent]] = [:]
    /// Guards against a slow fetch finishing after a newer one.
    private var loadGeneration = 0
    private var minuteTimer: Timer?
    private var cancellables = Set<AnyCancellable>()

    // MARK: - Setup

    /// - Parameters:
    ///   - sampleData: fill the model with made-up calendars and events
    ///     instead of reading EventKit (previews and UI snapshots).
    ///   - persists: read and write preferences. Off for snapshots, so a
    ///     test run never changes how the real app is set up.
    init(sampleData: Bool = false, persists: Bool = true) {
        usesSampleData = sampleData
        self.persists = persists && !sampleData
        let savedMode = self.persists ? UserDefaults.standard.string(forKey: Keys.viewMode) : nil
        viewMode = savedMode.flatMap(CalendarViewMode.init(rawValue:)) ?? .fourMonths

        if sampleData {
            authorizationStatus = .fullAccess
            availableCalendars = SampleData.calendars(in: eventStore)
            loadEvents()
            return
        }

        if let hidden = UserDefaults.standard.array(forKey: Keys.hiddenCalendars) as? [String] {
            hiddenCalendarIdentifiers = Set(hidden)
        }
        observeSystem()
        startMinuteTimer()
        checkAuthorizationStatus()
    }

    private func observeSystem() {
        // EKEventStoreChanged can fire many times in a row (an iCloud sync
        // posts one per batch), so collapse a burst into one reload.
        NotificationCenter.default.publisher(for: .EKEventStoreChanged, object: eventStore)
            .debounce(for: .milliseconds(400), scheduler: RunLoop.main)
            .sink { [weak self] _ in self?.refreshEvents() }
            .store(in: &cancellables)

        // Midnight, a time zone change, or waking from sleep can all move
        // "today" without the minute timer having fired.
        let center = NotificationCenter.default
        Publishers.Merge3(
            center.publisher(for: .NSCalendarDayChanged),
            center.publisher(for: .NSSystemTimeZoneDidChange),
            NSWorkspace.shared.notificationCenter.publisher(for: NSWorkspace.didWakeNotification)
        )
        .receive(on: RunLoop.main)
        .sink { [weak self] _ in self?.clockJumped() }
        .store(in: &cancellables)
    }

    private func startMinuteTimer() {
        let nextMinute = calendar.nextDate(
            after: Date(),
            matching: DateComponents(second: 0),
            matchingPolicy: .nextTime
        ) ?? Date().addingTimeInterval(60)

        let timer = Timer(fire: nextMinute, interval: 60, repeats: true) { [weak self] _ in
            Task { @MainActor [weak self] in
                self?.tick()
            }
        }
        timer.tolerance = 2
        RunLoop.main.add(timer, forMode: .common)
        minuteTimer = timer
    }

    private func tick() {
        now = Date()
        let startOfToday = calendar.startOfDay(for: now)
        if startOfToday != today {
            today = startOfToday
            loadEvents()
        }
    }

    private func clockJumped() {
        now = Date()
        today = calendar.startOfDay(for: now)
        refreshEvents()
    }

    // MARK: - Authorization

    var hasAccess: Bool {
        authorizationStatus == .fullAccess
    }

    func checkAuthorizationStatus() {
        guard !usesSampleData else { return }
        authorizationStatus = EKEventStore.authorizationStatus(for: .event)
        if hasAccess {
            loadCalendars()
            loadEvents()
        }
    }

    func requestAccess() async {
        guard !usesSampleData else { return }
        do {
            let granted = try await eventStore.requestFullAccessToEvents()
            authorizationStatus = granted ? .fullAccess : EKEventStore.authorizationStatus(for: .event)
            if granted {
                loadCalendars()
                loadEvents()
            }
        } catch {
            log.error("Calendar access request failed: \(error.localizedDescription, privacy: .public)")
            authorizationStatus = EKEventStore.authorizationStatus(for: .event)
        }
    }

    // MARK: - Calendars

    /// Calendars that accept new or changed events (not subscribed, holiday
    /// or birthday calendars).
    var writableCalendars: [EKCalendar] {
        availableCalendars.filter(\.allowsContentModifications)
    }

    var selectedCalendarCount: Int {
        availableCalendars.count { !hiddenCalendarIdentifiers.contains($0.calendarIdentifier) }
    }

    func isSelected(_ calendar: EKCalendar) -> Bool {
        !hiddenCalendarIdentifiers.contains(calendar.calendarIdentifier)
    }

    /// The calendar a new event starts in: the one picked in Settings, else
    /// the system default, else the first writable calendar.
    func calendarForNewEvents() -> EKCalendar? {
        let writable = writableCalendars
        if let identifier = AppSettings.shared.defaultCalendarIdentifier,
           let chosen = writable.first(where: { $0.calendarIdentifier == identifier }) {
            return chosen
        }
        if !usesSampleData, let systemDefault = eventStore.defaultCalendarForNewEvents,
           let match = writable.first(where: { $0.calendarIdentifier == systemDefault.calendarIdentifier }) {
            return match
        }
        return writable.first
    }

    private func loadCalendars() {
        guard !usesSampleData else { return }
        availableCalendars = eventStore.calendars(for: .event)
            .sorted { $0.title.localizedCaseInsensitiveCompare($1.title) == .orderedAscending }

        // 1.0 stored the calendars that were switched ON, so a calendar added
        // later stayed hidden until you noticed. Storing the hidden ones
        // instead makes new calendars show up by default.
        let defaults = UserDefaults.standard
        if defaults.object(forKey: Keys.hiddenCalendars) == nil,
           let legacy = defaults.array(forKey: Keys.legacySelectedCalendars) as? [String],
           !legacy.isEmpty, !availableCalendars.isEmpty {
            let all = Set(availableCalendars.map(\.calendarIdentifier))
            hiddenCalendarIdentifiers = all.subtracting(legacy)
            // The old key is left alone so 1.0 still works if it is run again.
            saveHiddenCalendars()
        }
    }

    func toggleCalendar(_ calendar: EKCalendar) {
        let identifier = calendar.calendarIdentifier
        if hiddenCalendarIdentifiers.contains(identifier) {
            hiddenCalendarIdentifiers.remove(identifier)
        } else {
            hiddenCalendarIdentifiers.insert(identifier)
        }
        saveHiddenCalendars()
        loadEvents()
    }

    func selectAllCalendars() {
        hiddenCalendarIdentifiers.removeAll()
        saveHiddenCalendars()
        loadEvents()
    }

    func deselectAllCalendars() {
        hiddenCalendarIdentifiers = Set(availableCalendars.map(\.calendarIdentifier))
        saveHiddenCalendars()
        loadEvents()
    }

    private func saveHiddenCalendars() {
        guard persists else { return }
        UserDefaults.standard.set(Array(hiddenCalendarIdentifiers), forKey: Keys.hiddenCalendars)
    }

    // MARK: - Navigation

    /// The period on screen: one week, one month, or four months.
    var visibleInterval: DateInterval {
        interval(for: viewMode, around: anchorDate)
    }

    private func interval(for mode: CalendarViewMode, around date: Date) -> DateInterval {
        switch mode {
        case .week:
            return calendar.dateInterval(of: .weekOfYear, for: date) ?? DateInterval(start: date, duration: 7 * 86400)
        case .oneMonth:
            return calendar.dateInterval(of: .month, for: date) ?? DateInterval(start: date, duration: 30 * 86400)
        case .fourMonths:
            let start = calendar.dateInterval(of: .month, for: date)?.start ?? date
            let end = calendar.date(byAdding: .month, value: 4, to: start) ?? start
            return DateInterval(start: start, end: end)
        }
    }

    /// First day of each month on screen (one entry in Month view, four in
    /// 4-month view).
    var visibleMonths: [Date] {
        let start = calendar.dateInterval(of: .month, for: anchorDate)?.start ?? anchorDate
        let count = viewMode == .fourMonths ? 4 : 1
        return (0..<count).compactMap { calendar.date(byAdding: .month, value: $0, to: start) }
    }

    /// True when the period on screen is the one that starts with today's
    /// week or month.
    var isShowingToday: Bool {
        let granularity: Calendar.Component = viewMode == .week ? .weekOfYear : .month
        return calendar.isDate(visibleInterval.start, equalTo: now, toGranularity: granularity)
    }

    /// Moves one week (Week view) or one month (Month and 4-month views).
    func page(by direction: Int) {
        let unit: Calendar.Component = viewMode == .week ? .weekOfYear : .month
        anchorDate = calendar.date(byAdding: unit, value: direction, to: visibleInterval.start) ?? anchorDate
        loadEvents()
    }

    func goToToday() {
        now = Date()
        today = calendar.startOfDay(for: now)
        anchorDate = now
        selectedDate = now
        loadEvents()
    }

    /// Jumps to a month picked in the month/year picker; it becomes the
    /// first month shown.
    func jumpToMonth(year: Int, month: Int) {
        guard let target = calendar.date(from: DateComponents(year: year, month: month, day: 1)) else { return }
        anchorDate = target
        selectedDate = calendar.isDate(target, equalTo: now, toGranularity: .month) ? now : target
        loadEvents()
    }

    /// Selects a day and, when it is off screen, brings its period into view
    /// (used by keyboard navigation and after saving an event).
    func select(_ date: Date, reveal: Bool) {
        selectedDate = date
        if reveal && !visibleInterval.contains(date) {
            anchorDate = date
            loadEvents()
        }
    }

    func moveSelection(byDays days: Int) {
        guard let target = calendar.date(byAdding: .day, value: days, to: selectedDate) else { return }
        select(target, reveal: true)
    }

    /// Called just before the popover appears: start from today, unless an
    /// event is being written (so a stray click outside doesn't lose it).
    func popoverWillOpen() {
        guard !screen.isEditor else {
            now = Date()
            return
        }
        screen = .main
        isSearching = false
        pendingDelete = nil
        errorMessage = nil
        goToToday()
    }

    func startCreatingEvent(on date: Date? = nil) {
        screen = .create(date ?? selectedDate)
    }

    func showDetail(for event: EKEvent) {
        screen = .detail(event)
    }

    // MARK: - Loading events

    func refreshEvents() {
        loadCalendars()
        loadEvents()
    }

    /// The range actually fetched: the visible period padded by a month on
    /// each side (month grids borrow days from neighboring months), and at
    /// least six months forward so search and "Coming Up" have something to
    /// work with.
    private var fetchWindow: DateInterval {
        let visible = visibleInterval
        let firstMonth = calendar.dateInterval(of: .month, for: visible.start)?.start ?? visible.start
        let start = calendar.date(byAdding: .month, value: -1, to: firstMonth) ?? firstMonth
        let minimumEnd = calendar.date(byAdding: .month, value: 6, to: firstMonth) ?? visible.end
        let paddedEnd = calendar.date(byAdding: .month, value: 1, to: visible.end) ?? visible.end
        return DateInterval(start: start, end: max(minimumEnd, paddedEnd))
    }

    func loadEvents() {
        guard hasAccess else { return }

        let window = fetchWindow
        let agendaStart = calendar.startOfDay(for: Date())
        let agendaWindow = DateInterval(
            start: agendaStart,
            end: calendar.date(byAdding: .day, value: 14, to: agendaStart) ?? agendaStart
        )

        loadGeneration += 1
        let generation = loadGeneration

        if usesSampleData {
            let all = SampleData.events(in: eventStore, calendars: availableCalendars)
                .filter { isSelected($0.calendar) }
            apply(
                events: all.filter { $0.endDate > window.start && $0.startDate < window.end },
                agenda: all.filter { $0.endDate > agendaWindow.start && $0.startDate < agendaWindow.end },
                window: window
            )
            return
        }

        let selected = availableCalendars.filter { isSelected($0) }
        guard !selected.isEmpty else {
            // An empty calendar list means "all calendars" to EventKit, so
            // with nothing switched on there is simply nothing to fetch.
            apply(events: [], agenda: [], window: window)
            return
        }

        let store = eventStore
        let predicate = store.predicateForEvents(withStart: window.start, end: window.end, calendars: selected)
        let agendaPredicate = store.predicateForEvents(withStart: agendaWindow.start, end: agendaWindow.end, calendars: selected)

        // `events(matching:)` is synchronous and can take a moment with many
        // calendars, so it runs off the main thread.
        Task.detached(priority: .userInitiated) { [weak self] in
            let fetched = store.events(matching: predicate)
            let upcoming = store.events(matching: agendaPredicate)
            await MainActor.run { [weak self] in
                guard let self, self.loadGeneration == generation else { return }
                self.apply(events: fetched, agenda: upcoming, window: window)
            }
        }
    }

    private func apply(events fetched: [EKEvent], agenda upcoming: [EKEvent], window: DateInterval) {
        let sorted = fetched.sorted { $0.startDate < $1.startDate }

        var index: [Date: [EKEvent]] = [:]
        for event in sorted {
            guard let start = event.startDate, let end = event.endDate else { continue }
            // An event that ends exactly at midnight does not occupy the
            // day that begins then.
            let lastMoment = end > start ? end.addingTimeInterval(-1) : start
            var day = calendar.startOfDay(for: max(start, window.start))
            let lastDay = calendar.startOfDay(for: min(lastMoment, window.end))
            while day <= lastDay {
                index[day, default: []].append(event)
                guard let next = calendar.date(byAdding: .day, value: 1, to: day) else { break }
                day = next
            }
        }
        for key in index.keys {
            index[key]?.sort(by: Self.displayOrder)
        }

        eventsByDay = index
        events = sorted
        agenda = upcoming.sorted { $0.startDate < $1.startDate }
        lastRefreshDate = Date()
        now = Date()

        // An event open in the side panel may have been changed or deleted
        // elsewhere (another device, Calendar.app).
        if case .detail(let event) = screen, !usesSampleData, !event.refresh() {
            screen = .main
        }
    }

    /// All-day events first, then by start time, then by title.
    private static func displayOrder(_ a: EKEvent, _ b: EKEvent) -> Bool {
        if a.isAllDay != b.isAllDay {
            return a.isAllDay
        }
        if a.startDate != b.startDate {
            return a.startDate < b.startDate
        }
        return (a.title ?? "") < (b.title ?? "")
    }

    // MARK: - Queries

    /// Every event that touches `date`, including the later days of a
    /// multi-day event.
    func events(on date: Date) -> [EKEvent] {
        eventsByDay[calendar.startOfDay(for: date)] ?? []
    }

    /// Up to three distinct calendar colors for a day's dots.
    func eventColors(on date: Date) -> [Color] {
        var colors: [Color] = []
        var seen = Set<String>()
        for event in events(on: date) {
            guard let eventCalendar = event.calendar else { continue }
            if seen.insert(eventCalendar.calendarIdentifier).inserted {
                colors.append(eventCalendar.tint)
                if colors.count == 3 { break }
            }
        }
        return colors
    }

    /// Today's events that have not ended yet (the menu bar badge).
    var remainingEventsToday: Int {
        guard let tomorrow = calendar.date(byAdding: .day, value: 1, to: today) else { return 0 }
        return agenda.count { $0.endDate > now && $0.startDate < tomorrow }
    }

    /// The next timed event that has not started yet.
    var nextUpcomingEvent: EKEvent? {
        agenda.first { !$0.isAllDay && $0.startDate > now }
    }

    /// Events starting after `date`'s day, soonest first.
    func events(after date: Date, limit: Int) -> [EKEvent] {
        guard let nextDay = calendar.date(byAdding: .day, value: 1, to: calendar.startOfDay(for: date)) else { return [] }
        return Array(events.lazy.filter { $0.startDate >= nextDay }.prefix(limit))
    }

    // MARK: - Changing events

    /// Saves a new or edited event. Returns false (and sets `errorMessage`)
    /// when EventKit refuses.
    @discardableResult
    func save(_ event: EKEvent, span: EKSpan) -> Bool {
        do {
            try eventStore.save(event, span: span, commit: true)
            loadEvents()
            return true
        } catch {
            event.reset()
            errorMessage = "The event could not be saved. \(error.localizedDescription)"
            return false
        }
    }

    /// Asks for confirmation (see ContentView) before deleting.
    func requestDelete(_ event: EKEvent) {
        pendingDelete = event
    }

    func confirmDelete(span: EKSpan) {
        guard let event = pendingDelete else { return }
        pendingDelete = nil
        do {
            try eventStore.remove(event, span: span, commit: true)
            screen = .main
            loadEvents()
        } catch {
            errorMessage = "The event could not be deleted. \(error.localizedDescription)"
        }
    }
}
