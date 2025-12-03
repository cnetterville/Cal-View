//
//  EventListView.swift
//  Cal View
//
//  Created by Curtis Netterville on 11/20/25.
//

import SwiftUI
import AppKit
import Combine
internal import EventKit

struct EventListView: View {
    @ObservedObject var viewModel: CalendarViewModel
    @Binding var showCalendarSelection: Bool
    @Binding var showEventDetail: Bool
    @Binding var showCreateEvent: Bool
    @Binding var showSettings: Bool
    @State private var searchText = ""
    @State private var isSearching = false
    @State private var currentTime = Date()
    private let calendar = Calendar.current
    
    // Timer to update the current time every minute
    private let timer = Timer.publish(every: 60, on: .main, in: .common).autoconnect()
    
    var body: some View {
        VStack(spacing: 0) {
            // Header
            headerView
            
            Divider()
                .background(Color.white.opacity(0.2))
            
            // Search bar for events
            if isSearching {
                eventSearchBar
            }
            
            // Calendar filter button
            calendarFilterButton
            
            // Events list
            ScrollView {
                if displayedEvents.isEmpty {
                    emptyStateView
                } else {
                    LazyVStack(spacing: 12) {
                        ForEach(displayedEvents, id: \.eventIdentifier) { event in
                            EventCard(event: event, showDate: isSearching)
                                .onTapGesture {
                                    viewModel.selectedEvent = event
                                    showEventDetail = true
                                }
                        }
                    }
                    .padding(16)
                }
            }
        }
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(Color.black.opacity(0.6))
        )
        .onReceive(timer) { _ in
            // Update current time every minute to refresh the next event banner
            currentTime = Date()
        }
    }
    
    private var eventSearchBar: some View {
        HStack(spacing: 8) {
            Image(systemName: "magnifyingglass")
                .foregroundColor(.secondary)
                .font(.system(size: 14))
            
            TextField("Search events...", text: $searchText)
                .textFieldStyle(.plain)
                .font(.system(size: 14))
            
            if !searchText.isEmpty {
                Button(action: { searchText = "" }) {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundColor(.secondary)
                        .font(.system(size: 14))
                }
                .buttonStyle(.plain)
            }
            
            Button(action: { 
                isSearching = false
                searchText = ""
            }) {
                Text("Cancel")
                    .font(.system(size: 13))
                    .foregroundColor(.blue)
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(
            RoundedRectangle(cornerRadius: 8)
                .fill(Color(nsColor: .textBackgroundColor))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 8)
                .strokeBorder(Color.blue.opacity(0.5), lineWidth: 1.5)
        )
        .padding(.horizontal, 16)
        .padding(.vertical, 8)
    }
    
    private var displayedEvents: [EKEvent] {
        if isSearching && !searchText.isEmpty {
            return searchedEvents
        } else if isSearching {
            // Show all events when search is active but empty
            return allUpcomingEvents
        } else {
            return todaysEvents
        }
    }
    
    private var searchedEvents: [EKEvent] {
        viewModel.events.filter { event in
            let titleMatch = event.title?.localizedCaseInsensitiveContains(searchText) ?? false
            let locationMatch = event.location?.localizedCaseInsensitiveContains(searchText) ?? false
            let notesMatch = event.notes?.localizedCaseInsensitiveContains(searchText) ?? false
            return titleMatch || locationMatch || notesMatch
        }
        .sorted { $0.startDate < $1.startDate }
    }
    
    private var allUpcomingEvents: [EKEvent] {
        let now = Date()
        return viewModel.events
            .filter { $0.startDate >= now || $0.endDate >= now }
            .sorted { $0.startDate < $1.startDate }
    }
    
    private var headerView: some View {
        VStack(spacing: 0) {
            // Top buttons: Create new event and Quit
            HStack {
                Button(action: { showCreateEvent = true }) {
                    HStack(spacing: 4) {
                        Image(systemName: "plus")
                            .font(.system(size: 12, weight: .semibold))
                        Text("New")
                            .font(.system(size: 12, weight: .medium))
                    }
                    .foregroundColor(.white)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background(
                        RoundedRectangle(cornerRadius: 6)
                            .fill(Color.blue)
                    )
                }
                .buttonStyle(.plain)
                
                // Refresh button
                Button(action: { 
                    withAnimation {
                        viewModel.refreshEvents()
                    }
                }) {
                    Image(systemName: "arrow.clockwise")
                        .font(.system(size: 11, weight: .medium))
                        .foregroundColor(.white.opacity(0.6))
                        .padding(6)
                        .background(
                            Circle()
                                .fill(Color.white.opacity(0.05))
                        )
                }
                .buttonStyle(.plain)
                .help("Refresh calendar data")
                
                Spacer()
                
                // Search button
                Button(action: { 
                    withAnimation {
                        isSearching.toggle()
                        if !isSearching {
                            searchText = ""
                        }
                    }
                }) {
                    Image(systemName: isSearching ? "xmark" : "magnifyingglass")
                        .font(.system(size: 11, weight: .medium))
                        .foregroundColor(.white.opacity(0.6))
                        .padding(6)
                        .background(
                            Circle()
                                .fill(isSearching ? Color.blue.opacity(0.3) : Color.white.opacity(0.05))
                        )
                }
                .buttonStyle(.plain)
                .help("Search events")
                
                // Settings button
                Button(action: { showSettings = true }) {
                    Image(systemName: "gearshape")
                        .font(.system(size: 11, weight: .medium))
                        .foregroundColor(.white.opacity(0.6))
                        .padding(6)
                        .background(
                            Circle()
                                .fill(Color.white.opacity(0.05))
                        )
                }
                .buttonStyle(.plain)
                .help("Settings")
                
                Button(action: {
                    NSApplication.shared.terminate(nil)
                }) {
                    HStack(spacing: 4) {
                        Image(systemName: "power")
                            .font(.system(size: 11, weight: .medium))
                        Text("Quit")
                            .font(.system(size: 12, weight: .medium))
                    }
                    .foregroundColor(.white.opacity(0.6))
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background(
                        RoundedRectangle(cornerRadius: 6)
                            .fill(Color.white.opacity(0.05))
                    )
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 16)
            .padding(.top, 12)
            .padding(.bottom, 8)
            
            // Next upcoming event banner (if exists)
            if let nextEvent = viewModel.nextUpcomingEvent(from: currentTime) {
                nextEventBanner(event: nextEvent)
            }
            
            // Date info
            VStack(spacing: 4) {
                Text(isSearching ? "Search Results" : selectedDateString)
                    .font(.system(size: 20, weight: .semibold))
                    .foregroundColor(.white)
                
                Text("\(displayedEvents.count) \(displayedEvents.count == 1 ? "event" : "events")\(isSearching && !searchText.isEmpty ? " found" : "")")
                    .font(.system(size: 14, weight: .regular))
                    .foregroundColor(.gray)
            }
            .frame(maxWidth: .infinity)
            .padding(.bottom, 12)
        }
    }
    
    private func nextEventBanner(event: EKEvent) -> some View {
        Button(action: {
            viewModel.selectedEvent = event
            showEventDetail = true
        }) {
            HStack(spacing: 12) {
                // Calendar color indicator - thicker and more prominent
                RoundedRectangle(cornerRadius: 3)
                    .fill(Color(cgColor: event.calendar?.cgColor ?? .init(red: 0, green: 0, blue: 1, alpha: 1)))
                    .frame(width: 5, height: 52)
                
                VStack(alignment: .leading, spacing: 4) {
                    Text("NEXT EVENT")
                        .font(.system(size: 9, weight: .bold))
                        .foregroundColor(.blue)
                        .tracking(0.5)
                    
                    Text(event.title ?? "Untitled")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundColor(.white)
                        .lineLimit(1)
                    
                    Text(timeUntilString(for: event.startDate, from: currentTime))
                        .font(.system(size: 13, weight: .medium))
                        .foregroundColor(.blue.opacity(0.9))
                }
                
                Spacer()
                
                Image(systemName: "chevron.right")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundColor(.blue.opacity(0.6))
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 14)
            .background(
                RoundedRectangle(cornerRadius: 10)
                    .fill(
                        LinearGradient(
                            gradient: Gradient(colors: [
                                Color.blue.opacity(0.25),
                                Color.blue.opacity(0.15)
                            ]),
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                    )
            )
            .overlay(
                RoundedRectangle(cornerRadius: 10)
                    .strokeBorder(Color.blue.opacity(0.5), lineWidth: 1.5)
            )
            .shadow(color: Color.blue.opacity(0.3), radius: 8, x: 0, y: 4)
        }
        .buttonStyle(.plain)
        .padding(.horizontal, 16)
        .padding(.bottom, 8)
    }
    
    private var calendarFilterButton: some View {
        Button(action: { showCalendarSelection = true }) {
            HStack(spacing: 12) {
                // Calendar color dots
                HStack(spacing: 6) {
                    ForEach(Array(viewModel.availableCalendars.prefix(3)), id: \.calendarIdentifier) { calendar in
                        if viewModel.selectedCalendarIdentifiers.contains(calendar.calendarIdentifier) {
                            Circle()
                                .fill(Color(cgColor: calendar.cgColor ?? .init(red: 0, green: 0, blue: 1, alpha: 1)))
                                .frame(width: 10, height: 10)
                        }
                    }
                    
                    if viewModel.selectedCalendarIdentifiers.count > 3 {
                        Text("+\(viewModel.selectedCalendarIdentifiers.count - 3)")
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundColor(.gray)
                    }
                }
                
                // Calendar count text
                Text("\(viewModel.selectedCalendarIdentifiers.count) Calendar\(viewModel.selectedCalendarIdentifiers.count == 1 ? "" : "s")")
                    .font(.system(size: 14, weight: .medium))
                    .foregroundColor(.white)
                
                Spacer()
                
                // Chevron
                Image(systemName: "chevron.right")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundColor(.gray)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
            .background(
                RoundedRectangle(cornerRadius: 8)
                    .fill(Color.white.opacity(0.05))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 8)
                    .strokeBorder(Color.white.opacity(0.1), lineWidth: 1)
            )
        }
        .buttonStyle(.plain)
        .padding(.horizontal, 16)
        .padding(.top, 4)
        .padding(.bottom, 12)
    }
    
    private var emptyStateView: some View {
        VStack(spacing: 12) {
            Image(systemName: isSearching ? "magnifyingglass" : "calendar.badge.clock")
                .font(.system(size: 48))
                .foregroundColor(.gray.opacity(0.5))
                .padding(.top, 40)
            
            Text(isSearching ? "No Results" : "No Events")
                .font(.system(size: 18, weight: .medium))
                .foregroundColor(.white.opacity(0.7))
            
            Text(isSearching ? "No events match your search" : "You have no events scheduled for this day")
                .font(.system(size: 14))
                .foregroundColor(.gray)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 20)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
    
    private var todaysEvents: [EKEvent] {
        viewModel.getEvents(for: viewModel.selectedDate)
            .sorted { $0.startDate < $1.startDate }
    }
    
    private var selectedDateString: String {
        let formatter = DateFormatter()
        formatter.dateFormat = "EEEE, MMMM d"
        return formatter.string(from: viewModel.selectedDate)
    }
    
    private func timeUntilString(for date: Date, from currentTime: Date) -> String {
        let timeInterval = date.timeIntervalSince(currentTime)
        
        if timeInterval < 0 {
            return "Now"
        }
        
        let hours = Int(timeInterval) / 3600
        let minutes = (Int(timeInterval) % 3600) / 60
        
        if hours == 0 && minutes < 1 {
            return "Starting now"
        } else if hours == 0 {
            return "in \(minutes)m"
        } else if hours < 24 {
            if minutes == 0 {
                return "in \(hours)h"
            }
            return "in \(hours)h \(minutes)m"
        } else {
            let days = hours / 24
            return "in \(days) day\(days == 1 ? "" : "s")"
        }
    }
}

struct EventCard: View {
    let event: EKEvent
    var showDate: Bool = false
    private let calendar = Calendar.current
    
    var body: some View {
        HStack(alignment: .center, spacing: 10) {
            // Time indicator
            VStack(alignment: .leading, spacing: 1) {
                Text(timeString)
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundColor(.white)
                
                if !event.isAllDay {
                    Text(durationString)
                        .font(.system(size: 11))
                        .foregroundColor(.gray)
                }
            }
            .frame(width: 70, alignment: .leading)
            
            // Color bar
            RoundedRectangle(cornerRadius: 2)
                .fill(calendarColor)
                .frame(width: 3, height: 35)
            
            // Event details
            VStack(alignment: .leading, spacing: 2) {
                Text(event.title ?? "Untitled Event")
                    .font(.system(size: 14, weight: .medium))
                    .foregroundColor(.white)
                    .lineLimit(1)
                
                // Show date when searching
                if showDate {
                    Text(dateString)
                        .font(.system(size: 12, weight: .medium))
                        .foregroundColor(.blue)
                }
                
                // Time zone indicator if different from current
                if !event.isAllDay, let eventTimeZone = event.timeZone, eventTimeZone != TimeZone.current {
                    HStack(spacing: 4) {
                        Image(systemName: "globe")
                            .font(.system(size: 10))
                        Text("\(eventTimeZone.abbreviation() ?? eventTimeZone.identifier)")
                            .font(.system(size: 11, weight: .medium))
                        Text("• Local: \(timeInCurrentTimeZone)")
                            .font(.system(size: 11))
                    }
                    .foregroundColor(.green)
                }
                
                if let location = event.location, !location.isEmpty {
                    HStack(spacing: 4) {
                        Image(systemName: "location.fill")
                            .font(.system(size: 10))
                        Text(location)
                            .font(.system(size: 13))
                            .lineLimit(1)
                    }
                    .foregroundColor(.gray)
                }
                
                if let notes = event.notes, !notes.isEmpty {
                    Text(notes)
                        .font(.system(size: 12))
                        .foregroundColor(.gray.opacity(0.8))
                        .lineLimit(2)
                        .padding(.top, 1)
                }
            }
            
            Spacer()
        }
        .padding(8)
        .background(
            RoundedRectangle(cornerRadius: 8)
                .fill(Color.white.opacity(0.05))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 8)
                .strokeBorder(Color.white.opacity(0.1), lineWidth: 1)
        )
    }
    
    private var timeInCurrentTimeZone: String {
        let formatter = DateFormatter()
        formatter.timeZone = TimeZone.current
        formatter.timeStyle = .short
        return formatter.string(from: event.startDate)
    }
    
    private var timeString: String {
        if event.isAllDay {
            return "All Day"
        }
        
        let formatter = DateFormatter()
        formatter.timeStyle = .short
        return formatter.string(from: event.startDate)
    }
    
    private var durationString: String {
        let duration = event.endDate.timeIntervalSince(event.startDate)
        let hours = Int(duration) / 3600
        let minutes = (Int(duration) % 3600) / 60
        
        if hours > 0 && minutes > 0 {
            return "\(hours)h \(minutes)m"
        } else if hours > 0 {
            return "\(hours)h"
        } else {
            return "\(minutes)m"
        }
    }
    
    private var calendarColor: Color {
        if let cgColor = event.calendar?.cgColor {
            return Color(cgColor: cgColor)
        }
        return .blue
    }
    
    private var dateString: String {
        let formatter = DateFormatter()
        let cal = Calendar.current
        
        if cal.isDateInToday(event.startDate) {
            return "Today"
        } else if cal.isDateInTomorrow(event.startDate) {
            return "Tomorrow"
        } else if cal.isDate(event.startDate, equalTo: Date(), toGranularity: .weekOfYear) {
            formatter.dateFormat = "EEEE"  // Day of week
            return formatter.string(from: event.startDate)
        } else {
            formatter.dateFormat = "MMM d, yyyy"
            return formatter.string(from: event.startDate)
        }
    }
}

#Preview {
    EventListView(
        viewModel: CalendarViewModel(),
        showCalendarSelection: .constant(false),
        showEventDetail: .constant(false),
        showCreateEvent: .constant(false),
        showSettings: .constant(false)
    )
    .frame(width: 340, height: 500)
    .background(Color.black)
}
