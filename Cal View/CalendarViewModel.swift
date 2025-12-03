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
    case oneMonth = "1 Month"
    case fourMonths = "4 Months"
    case week = "Week"
}

@MainActor
class CalendarViewModel: ObservableObject {
    @Published var events: [EKEvent] = []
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
    private var cancellables = Set<AnyCancellable>()
    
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
        // Reload calendars in case they were added/removed
        loadCalendars()
        
        // Reload events to reflect changes
        loadEvents()
        
        print("📅 Calendar data refreshed due to external changes")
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
    
    var isShowingCurrentMonth: Bool {
        monthOffset == 0
    }
    
    // MARK: - Event Management
    
    func loadEvents() {
        let calendar = Calendar.current
        
        // Calculate the base date for the view (offset from today)
        let baseDate = calendar.date(byAdding: .month, value: monthOffset, to: Date()) ?? Date()
        
        // Load events from 1 month before to 3 months after the base date
        let startDate = calendar.date(byAdding: .month, value: -1, to: baseDate) ?? baseDate
        let endDate = calendar.date(byAdding: .month, value: 3, to: baseDate) ?? baseDate
        
        // Filter by selected calendars
        let selectedCalendars = availableCalendars.filter { 
            selectedCalendarIdentifiers.contains($0.calendarIdentifier) 
        }
        
        let predicate = eventStore.predicateForEvents(
            withStart: startDate, 
            end: endDate, 
            calendars: selectedCalendars.isEmpty ? nil : selectedCalendars
        )
        events = eventStore.events(matching: predicate)
        
        // Update last refresh timestamp
        lastRefreshDate = Date()
    }
    
    func hasEvents(on date: Date) -> Bool {
        let calendar = Calendar.current
        return events.contains { event in
            calendar.isDate(event.startDate, inSameDayAs: date)
        }
    }
    
    func getEventColors(for date: Date) -> [Color] {
        let calendar = Calendar.current
        let dayEvents = events.filter { event in
            calendar.isDate(event.startDate, inSameDayAs: date)
        }
        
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
        let calendar = Calendar.current
        return events.filter { event in
            calendar.isDate(event.startDate, inSameDayAs: date)
        }
    }
    
    var nextUpcomingEvent: EKEvent? {
        nextUpcomingEvent(from: Date())
    }
    
    func nextUpcomingEvent(from currentTime: Date) -> EKEvent? {
        return events
            .filter { $0.startDate > currentTime }
            .sorted { $0.startDate < $1.startDate }
            .first
    }
}
