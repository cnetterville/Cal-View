//
//  CalendarViewModel.swift
//  Cal View
//
//  Created by Curtis Netterville on 11/20/25.
//

import Foundation
internal import EventKit
import SwiftUI
import Combine

enum CalendarViewMode: String, CaseIterable {
    case oneMonth = "Month"
    case fourMonths = "4 Mo"
    case week = "Week"
}

@MainActor
class CalendarViewModel: ObservableObject {
    @Published var events: [EKEvent] = [] {
        didSet {
            rebuildEventsByDay()
        }
    }
    @Published var authorizationStatus: EKAuthorizationStatus = .notDetermined
    @Published var selectedDate: Date = Date()
    @Published var availableCalendars: [EKCalendar] = []
    @Published var selectedCalendarIdentifiers: Set<String> = []
    @Published var monthOffset: Int = 0 // 0 means current month, positive = future, negative = past
    @Published var selectedEvent: EKEvent? = nil
    @Published var lastRefreshDate: Date = Date()
    @Published var viewMode: CalendarViewMode = .fourMonths

    private let eventStore = EKEventStore()
    private let selectedCalendarsKey = "selectedCalendarIdentifiers"

    // `events` grouped by day (keyed on the start of day for `startDate`), rebuilt
    // whenever `events` changes. Lets hasEvents(on:)/getEvents(for:)/getEventColors(for:)
    // do an O(1) dictionary lookup instead of scanning the whole array — those are
    // called for every visible day cell (up to 168 of them across the 4-month grid),
    // so the linear scans added up on every redraw.
    private var eventsByDay: [Date: [EKEvent]] = [:]

    // Guards against a slow background fetch finishing after a newer one and
    // clobbering fresher results with stale data (see loadEvents()).
    private var loadGeneration = 0

    // Coalesces bursts of EKEventStoreChanged notifications (e.g. while iCloud
    // is syncing a batch of changes) into a single reload (see eventStoreChanged).
    private var eventStoreChangeTask: Task<Void, Never>?

    // Public accessor for event store (needed for editing/deleting events)
    var store: EKEventStore {
        eventStore
    }
    
    init() {
        loadSavedCalendarSelection()
        checkAuthorizationStatus()
        setupEventStoreNotifications()
    }
    
    deinit {
        // Remove notification observers
        NotificationCenter.default.removeObserver(self)
    }
    
    func checkAuthorizationStatus() {
        authorizationStatus = EKEventStore.authorizationStatus(for: .event)
        
        if authorizationStatus == .fullAccess {
            loadCalendars()
            loadEvents()
        }
    }
    
    func requestAccess() async {
        do {
            let granted = try await eventStore.requestFullAccessToEvents()
            authorizationStatus = granted ? .fullAccess : .denied
            if granted {
                loadCalendars()
                loadEvents()
            }
        } catch {
            print("Failed to request calendar access: \(error)")
        }
    }
    
    // MARK: - Event Store Notifications
    
    private func setupEventStoreNotifications() {
        // Listen for changes to the EventKit database
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(eventStoreChanged),
            name: .EKEventStoreChanged,
            object: eventStore
        )
    }
    
    @objc private func eventStoreChanged(notification: Notification) {
        // EKEventStoreChanged can fire many times in quick succession (e.g. a
        // large iCloud sync delivers one notification per changed batch).
        // Debounce so a burst of them triggers one reload instead of many.
        eventStoreChangeTask?.cancel()
        eventStoreChangeTask = Task { @MainActor [weak self] in
            try? await Task.sleep(nanoseconds: 400_000_000)
            guard !Task.isCancelled, let self else { return }

            // Reload calendars in case they were added/removed
            self.loadCalendars()

            // Reload events to reflect changes
            self.loadEvents()

            print("📅 Calendar data refreshed due to external changes")
        }
    }
    
    // MARK: - Manual Refresh
    
    func refreshEvents() {
        loadCalendars()
        loadEvents()
        print("🔄 Calendar data manually refreshed")
    }
    
    // MARK: - Calendar Management
    
    func loadCalendars() {
        availableCalendars = eventStore.calendars(for: .event)
            .sorted { $0.title < $1.title }
        
        // If no calendars are selected, select all by default
        if selectedCalendarIdentifiers.isEmpty {
            selectedCalendarIdentifiers = Set(availableCalendars.map { $0.calendarIdentifier })
            saveCalendarSelection()
        }
    }
    
    func toggleCalendar(_ calendar: EKCalendar) {
        if selectedCalendarIdentifiers.contains(calendar.calendarIdentifier) {
            selectedCalendarIdentifiers.remove(calendar.calendarIdentifier)
        } else {
            selectedCalendarIdentifiers.insert(calendar.calendarIdentifier)
        }
        saveCalendarSelection()
        loadEvents()
    }
    
    func selectAllCalendars() {
        selectedCalendarIdentifiers = Set(availableCalendars.map { $0.calendarIdentifier })
        saveCalendarSelection()
        loadEvents()
    }
    
    func deselectAllCalendars() {
        selectedCalendarIdentifiers.removeAll()
        saveCalendarSelection()
        loadEvents()
    }
    
    private func saveCalendarSelection() {
        UserDefaults.standard.set(Array(selectedCalendarIdentifiers), forKey: selectedCalendarsKey)
    }
    
    private func loadSavedCalendarSelection() {
        if let saved = UserDefaults.standard.array(forKey: selectedCalendarsKey) as? [String] {
            selectedCalendarIdentifiers = Set(saved)
        }
    }
    
    // MARK: - Month Navigation
    
    func goToNextMonth() {
        monthOffset += 1
        loadEvents()
    }
    
    func goToPreviousMonth() {
        monthOffset -= 1
        loadEvents()
    }
    
    func goToNextWeek() {
        // Each offset represents 1 week in week view mode
        monthOffset += 1
        loadEvents()
    }
    
    func goToPreviousWeek() {
        // Each offset represents 1 week in week view mode
        monthOffset -= 1
        loadEvents()
    }
    
    func resetToToday() {
        monthOffset = 0
        selectedDate = Date()
        loadEvents()
    }

    /// Jumps the Month/4-Month view straight to a given month/year (from the
    /// month/year picker) instead of paging one month at a time. The picked
    /// month always becomes the first month shown.
    func jumpToMonth(year: Int, month: Int) {
        let calendar = Calendar.current

        var targetComponents = DateComponents()
        targetComponents.year = year
        targetComponents.month = month
        targetComponents.day = 1

        guard let targetMonthStart = calendar.date(from: targetComponents),
              let currentMonthStart = calendar.dateInterval(of: .month, for: Date())?.start else {
            return
        }

        monthOffset = calendar.dateComponents([.month], from: currentMonthStart, to: targetMonthStart).month ?? 0
        selectedDate = targetMonthStart
        loadEvents()
    }

    var isShowingCurrentMonth: Bool {
        monthOffset == 0
    }
    
    // MARK: - Event Management
    
    func loadEvents() {
        let calendar = Calendar.current

        // Calculate the base date the current view is centered on. `monthOffset`
        // means "months" while paging Month/4-Month views but "weeks" while
        // paging Week view (see goToNextWeek/goToPreviousWeek) — treating it as
        // months unconditionally here meant the fetch window drifted further
        // out of sync with what Week view actually had on screen the more you
        // paged forward, silently missing events.
        let baseDate: Date
        switch viewMode {
        case .week:
            baseDate = calendar.date(byAdding: .weekOfYear, value: monthOffset, to: Date()) ?? Date()
        case .oneMonth, .fourMonths:
            baseDate = calendar.date(byAdding: .month, value: monthOffset, to: Date()) ?? Date()
        }

        // Anchor the fetch window to full calendar-month boundaries rather than
        // today's exact day-of-month. The 4-month grid pads each displayed month
        // with a few leading/trailing days borrowed from neighboring months, and
        // the old day-precise math could cut the window off before those padding
        // days (e.g. late in the month, the last day or two of the 4th displayed
        // month could fall outside the loaded range and silently show no events).
        // One buffer month on each side comfortably covers that padding.
        let monthStart = calendar.dateInterval(of: .month, for: baseDate)?.start ?? baseDate
        let startDate = calendar.date(byAdding: .month, value: -1, to: monthStart) ?? monthStart
        let endDate = calendar.date(byAdding: .month, value: 5, to: monthStart) ?? monthStart

        // Filter by selected calendars
        let selectedCalendars = availableCalendars.filter {
            selectedCalendarIdentifiers.contains($0.calendarIdentifier)
        }

        let predicate = eventStore.predicateForEvents(
            withStart: startDate,
            end: endDate,
            calendars: selectedCalendars.isEmpty ? nil : selectedCalendars
        )

        // `events(matching:)` walks the whole matching range and can take a
        // noticeable moment with a lot of calendars/events, so run it off the
        // main thread instead of blocking the UI. `loadGeneration` guards
        // against a slow fetch finishing after a newer one and overwriting
        // fresher results with stale data.
        loadGeneration += 1
        let generation = loadGeneration
        let store = eventStore

        Task.detached(priority: .userInitiated) { [weak self] in
            let fetched = store.events(matching: predicate)
            guard let self else { return }
            await MainActor.run {
                guard self.loadGeneration == generation else { return }
                self.events = fetched
                self.lastRefreshDate = Date()
            }
        }
    }

    private func rebuildEventsByDay() {
        let calendar = Calendar.current
        eventsByDay = Dictionary(grouping: events) { calendar.startOfDay(for: $0.startDate) }
    }

    func hasEvents(on date: Date) -> Bool {
        !(eventsByDay[Calendar.current.startOfDay(for: date)]?.isEmpty ?? true)
    }

    func getEventColors(for date: Date) -> [Color] {
        let dayEvents = getEvents(for: date)

        // Get unique calendar colors, up to 3
        var colors: [Color] = []
        var seenCalendars = Set<String>()

        for event in dayEvents {
            if let calendarId = event.calendar?.calendarIdentifier,
               !seenCalendars.contains(calendarId),
               colors.count < 3 {
                seenCalendars.insert(calendarId)
                if let cgColor = event.calendar?.cgColor {
                    colors.append(Color(cgColor: cgColor))
                }
            }
        }

        return colors
    }

    func getEvents(for date: Date) -> [EKEvent] {
        eventsByDay[Calendar.current.startOfDay(for: date)] ?? []
    }

    /// Count of `date`'s events that haven't ended yet as of `currentTime` —
    /// used for the menu bar icon badge (shown instead of the day-of-month).
    func remainingEventsCount(on date: Date, from currentTime: Date = Date()) -> Int {
        getEvents(for: date).filter { $0.endDate > currentTime }.count
    }

    var nextUpcomingEvent: EKEvent? {
        nextUpcomingEvent(from: Date())
    }
    
    func nextUpcomingEvent(from currentTime: Date) -> EKEvent? {
        events
            .filter { $0.startDate > currentTime }
            .min(by: { $0.startDate < $1.startDate })
    }
}
