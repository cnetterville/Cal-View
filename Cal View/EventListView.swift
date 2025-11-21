//
//  EventListView.swift
//  Cal View
//
//  Created by Curtis Netterville on 11/20/25.
//

import SwiftUI
import AppKit
internal import EventKit

struct EventListView: View {
    @ObservedObject var viewModel: CalendarViewModel
    @Binding var showCalendarSelection: Bool
    @Binding var showEventDetail: Bool
    @Binding var showCreateEvent: Bool
    @Binding var showSettings: Bool
    private let calendar = Calendar.current
    
    var body: some View {
        VStack(spacing: 0) {
            // Header
            headerView
            
            Divider()
                .background(Color.white.opacity(0.2))
            
            // Calendar filter button
            calendarFilterButton
            
            // Events list
            ScrollView {
                if todaysEvents.isEmpty {
                    emptyStateView
                } else {
                    LazyVStack(spacing: 12) {
                        ForEach(todaysEvents, id: \.eventIdentifier) { event in
                            EventCard(event: event)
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
            if let nextEvent = viewModel.nextUpcomingEvent {
                nextEventBanner(event: nextEvent)
            }
            
            // Date info
            VStack(spacing: 4) {
                Text(selectedDateString)
                    .font(.system(size: 20, weight: .semibold))
                    .foregroundColor(.white)
                
                Text("\(todaysEvents.count) \(todaysEvents.count == 1 ? "event" : "events")")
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
            HStack(spacing: 4) {
                // Calendar color indicator
                RoundedRectangle(cornerRadius: 1.5)
                    .fill(Color(cgColor: event.calendar?.cgColor ?? .init(red: 0, green: 0, blue: 1, alpha: 1)))
                    .frame(width: 2.5, height: 96)
                
                VStack(alignment: .leading, spacing: 0) {
                    Text("NEXT EVENT")
                        .font(.system(size: 8, weight: .bold))
                        .foregroundColor(.gray)
                    
                    Text(event.title ?? "Untitled")
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundColor(.white)
                        .lineLimit(1)
                        .padding(.top, 1)
                    
                    Text(timeUntilString(for: event.startDate))
                        .font(.system(size: 10))
                        .foregroundColor(.blue)
                        .padding(.top, 1)
                }
                
                Spacer()
                
                Image(systemName: "chevron.right")
                    .font(.system(size: 8, weight: .semibold))
                    .foregroundColor(.gray)
            }
            .frame(height: 100)
            .padding(.horizontal, 6)
            .padding(.vertical, 2)
            .background(
                RoundedRectangle(cornerRadius: 5)
                    .fill(Color.blue.opacity(0.1))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 5)
                    .strokeBorder(Color.blue.opacity(0.3), lineWidth: 1)
            )
        }
        .buttonStyle(.plain)
        .padding(.horizontal, 16)
        .padding(.bottom, 4)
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
            Image(systemName: "calendar.badge.clock")
                .font(.system(size: 48))
                .foregroundColor(.gray.opacity(0.5))
                .padding(.top, 40)
            
            Text("No Events")
                .font(.system(size: 18, weight: .medium))
                .foregroundColor(.white.opacity(0.7))
            
            Text("You have no events scheduled for this day")
                .font(.system(size: 14))
                .foregroundColor(.gray)
                .multilineTextAlignment(.center)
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
    
    private func timeUntilString(for date: Date) -> String {
        let now = Date()
        let timeInterval = date.timeIntervalSince(now)
        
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
