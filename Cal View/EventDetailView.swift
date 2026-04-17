//
//  EventDetailView.swift
//  Cal View
//
//  Created by Curtis Netterville on 11/20/25.
//

import SwiftUI
import AppKit
internal import EventKit
import MapKit

struct EventDetailView: View {
    let event: EKEvent
    @Binding var isPresented: Bool
    @ObservedObject var viewModel: CalendarViewModel
    let onDeleteRequest: (EKEvent) -> Void
    
    @State private var showEditView = false
    @State private var showRecurringDeleteOptions: Bool = false
    @State private var showDeleteConfirmation: Bool = false
    @State private var showError: Bool = false
    @State private var errorMessage: String = ""
    
    var body: some View {
        Group {
            if showEditView {
                EditEventView(
                    viewModel: viewModel,
                    isPresented: $showEditView,
                    event: event,
                    onDeleteRequest: onDeleteRequest
                )
            } else {
                VStack(spacing: 0) {
                    ScrollView {
                        VStack(spacing: 20) {
                            // Header with back button
                            headerView
                            
                            // Event title and calendar
                            titleSection
                            
                            Divider()
                                .background(Color.white.opacity(0.2))
                            
                            // Time information
                            timeSection
                            
                            // Location (if present)
                            if let location = event.location, !location.isEmpty {
                                Divider()
                                    .background(Color.white.opacity(0.2))
                                locationSection(location: location)
                            }
                            
                            // URL (if present)
                            if let url = event.url {
                                Divider()
                                    .background(Color.white.opacity(0.2))
                                urlSection(url: url)
                            }
                            
                            // Notes (if present)
                            if let notes = event.notes, !notes.isEmpty {
                                Divider()
                                    .background(Color.white.opacity(0.2))
                                notesSection(notes: notes)
                            }
                            
                            // Attendees (if present)
                            if let attendees = event.attendees, !attendees.isEmpty {
                                Divider()
                                    .background(Color.white.opacity(0.2))
                                attendeesSection(attendees: attendees)
                            }
                            
                            Spacer()
                        }
                        .padding(20)
                    }
                    
                    // Action buttons at bottom
                    actionButtons
                }
                .frame(minWidth: 320, idealWidth: 400, maxWidth: 500, minHeight: 400, idealHeight: 500, maxHeight: 600)
                .background(Color(nsColor: .controlBackgroundColor).opacity(0.95))
            }
        }
        .overlay {
            if showError {
                CustomAlertView(
                    title: "Error Deleting Event",
                    message: errorMessage,
                    buttons: [
                        AlertButton(title: "OK", role: .cancel) {
                            showError = false
                        }
                    ]
                )
            }
        }
        .overlay {
            if showRecurringDeleteOptions {
                CustomAlertView(
                    title: "Delete Event",
                    message: "This is a recurring event. Do you want to delete only this occurrence or all future occurrences?",
                    buttons: [
                        AlertButton(title: "Delete This Event Only", role: .destructive) {
                            showRecurringDeleteOptions = false
                            deleteEvent(span: .thisEvent)
                        },
                        AlertButton(title: "Delete All Future Events", role: .destructive) {
                            showRecurringDeleteOptions = false
                            deleteEvent(span: .futureEvents)
                        },
                        AlertButton(title: "Cancel", role: .cancel) {
                            showRecurringDeleteOptions = false
                        }
                    ]
                )
            }
        }
        .overlay {
            if showDeleteConfirmation {
                CustomAlertView(
                    title: "Delete Event",
                    message: "Are you sure you want to delete \"\(event.title ?? "this event")\"? This action cannot be undone.",
                    buttons: [
                        AlertButton(title: "Delete", role: .destructive) {
                            showDeleteConfirmation = false
                            deleteEvent(span: .thisEvent)
                        },
                        AlertButton(title: "Cancel", role: .cancel) {
                            showDeleteConfirmation = false
                        }
                    ]
                )
            }
        }
    }
    
    private var headerView: some View {
        HStack {
            Button(action: { isPresented = false }) {
                HStack(spacing: 6) {
                    Image(systemName: "chevron.left")
                        .font(.system(size: 14, weight: .semibold))
                    Text("Back")
                        .font(.system(size: 15, weight: .medium))
                }
                .foregroundColor(.blue)
            }
            .buttonStyle(.plain)
            
            Spacer()
        }
    }
    
    private var titleSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            // Event title
            Text(event.title ?? "Untitled Event")
                .font(.system(size: 24, weight: .bold))
                .foregroundColor(.white)
                .frame(maxWidth: .infinity, alignment: .leading)
            
            // Calendar indicator
            HStack(spacing: 8) {
                Circle()
                    .fill(calendarColor)
                    .frame(width: 12, height: 12)
                
                Text(event.calendar?.title ?? "Calendar")
                    .font(.system(size: 14, weight: .medium))
                    .foregroundColor(.gray)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
    
    private var timeSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 8) {
                Image(systemName: "clock.fill")
                    .font(.system(size: 14))
                    .foregroundColor(.blue)
                    .frame(width: 24)
                
                VStack(alignment: .leading, spacing: 4) {
                    if event.isAllDay {
                        Text("All Day")
                            .font(.system(size: 15, weight: .medium))
                            .foregroundColor(.white)
                        
                        Text(dateString)
                            .font(.system(size: 14))
                            .foregroundColor(.gray)
                    } else {
                        Text(timeRangeString)
                            .font(.system(size: 15, weight: .medium))
                            .foregroundColor(.white)
                        
                        Text(dateString)
                            .font(.system(size: 14))
                            .foregroundColor(.gray)
                        
                        // Show time zone if different from current
                        if let eventTimeZone = event.timeZone, eventTimeZone != TimeZone.current {
                            HStack(spacing: 4) {
                                Image(systemName: "globe")
                                    .font(.system(size: 11))
                                    .foregroundColor(.green)
                                Text("\(eventTimeZone.abbreviation() ?? eventTimeZone.identifier)")
                                    .font(.system(size: 12))
                                    .foregroundColor(.green)
                                
                                // Show time in current time zone
                                Text("(Local: \(timeInCurrentTimeZone))")
                                    .font(.system(size: 12))
                                    .foregroundColor(.gray)
                            }
                            .padding(.top, 2)
                        }
                        
                        // Show recurring indicator
                        if event.hasRecurrenceRules {
                            HStack(spacing: 4) {
                                Image(systemName: "repeat")
                                    .font(.system(size: 11))
                                    .foregroundColor(.purple)
                                Text(recurrenceDescription)
                                    .font(.system(size: 12))
                                    .foregroundColor(.purple)
                            }
                            .padding(.top, 2)
                        }
                    }
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
    
    private func locationSection(location: String) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 8) {
                Image(systemName: "location.fill")
                    .font(.system(size: 14))
                    .foregroundColor(.red)
                    .frame(width: 24)
                
                VStack(alignment: .leading, spacing: 4) {
                    Text(location)
                        .font(.system(size: 15, weight: .medium))
                        .foregroundColor(.white)
                    
                    Button(action: { openInMaps(location: location) }) {
                        Text("Open in Maps")
                            .font(.system(size: 13, weight: .medium))
                            .foregroundColor(.blue)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
    
    private func urlSection(url: URL) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 8) {
                Image(systemName: "link")
                    .font(.system(size: 14))
                    .foregroundColor(.green)
                    .frame(width: 24)
                
                VStack(alignment: .leading, spacing: 4) {
                    Button(action: { NSWorkspace.shared.open(url) }) {
                        Text(url.absoluteString)
                            .font(.system(size: 14, weight: .medium))
                            .foregroundColor(.blue)
                            .lineLimit(2)
                    }
                    .buttonStyle(.plain)
                    
                    // Check if it's a video call link
                    if isVideoCallURL(url) {
                        Text("Join Meeting")
                            .font(.system(size: 12))
                            .foregroundColor(.gray)
                    }
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
    
    private func notesSection(notes: String) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 8) {
                Image(systemName: "note.text")
                    .font(.system(size: 14))
                    .foregroundColor(.orange)
                    .frame(width: 24)
                
                Text("Notes")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundColor(.white)
            }
            
            Text(notes)
                .font(.system(size: 13))
                .foregroundColor(.gray)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.leading, 32)
                .textSelection(.enabled)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
    
    private func attendeesSection(attendees: [EKParticipant]) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 8) {
                Image(systemName: "person.2.fill")
                    .font(.system(size: 14))
                    .foregroundColor(.purple)
                    .frame(width: 24)
                
                Text("Attendees (\(attendees.count))")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundColor(.white)
            }
            
            VStack(alignment: .leading, spacing: 8) {
                ForEach(attendees, id: \.url) { attendee in
                    HStack(spacing: 8) {
                        Circle()
                            .fill(statusColor(for: attendee))
                            .frame(width: 8, height: 8)
                        
                        VStack(alignment: .leading, spacing: 2) {
                            Text(attendee.name ?? "Unknown")
                                .font(.system(size: 14, weight: .medium))
                                .foregroundColor(.white)
                            
                            let email = attendee.url.absoluteString.replacingOccurrences(of: "mailto:", with: "")
                            Text(email)
                                .font(.system(size: 12))
                                .foregroundColor(.gray)
                        }
                    }
                }
            }
            .padding(.leading, 32)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
    
    // MARK: - Helper Functions
    
    private var actionButtons: some View {
        HStack(spacing: 12) {
            Button(action: { 
                // Check if it's a recurring event
                if event.hasRecurrenceRules {
                    showRecurringDeleteOptions = true
                } else {
                    showDeleteConfirmation = true
                }
            }) {
                HStack(spacing: 6) {
                    Image(systemName: "trash")
                        .font(.system(size: 13))
                    Text("Delete")
                        .font(.system(size: 14, weight: .medium))
                }
                .foregroundColor(.red)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 10)
                .background(
                    RoundedRectangle(cornerRadius: 8)
                        .fill(Color.red.opacity(0.1))
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 8)
                        .strokeBorder(Color.red.opacity(0.3), lineWidth: 1)
                )
            }
            .buttonStyle(.plain)
            
            Button(action: { showEditView = true }) {
                HStack(spacing: 6) {
                    Image(systemName: "pencil")
                        .font(.system(size: 13))
                    Text("Edit")
                        .font(.system(size: 14, weight: .medium))
                }
                .foregroundColor(.white)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 10)
                .background(
                    RoundedRectangle(cornerRadius: 8)
                        .fill(Color.blue)
                )
            }
            .buttonStyle(.plain)
        }
        .padding(16)
        .background(Color.black.opacity(0.3))
    }
    
    private func deleteEvent(span: EKSpan) {
        do {
            try viewModel.store.remove(event, span: span, commit: true)
            viewModel.refreshEvents()
            
            // Delay closing to allow dialog to dismiss properly
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                isPresented = false
            }
        } catch {
            errorMessage = "Failed to delete event: \(error.localizedDescription)"
            showError = true
        }
    }
    
    private static let localTimeFormatter: DateFormatter = {
        let f = DateFormatter()
        f.timeZone = .current
        f.timeStyle = .short
        return f
    }()

    private static let fullDateFormatter: DateFormatter = {
        let f = DateFormatter()
        f.dateStyle = .full
        return f
    }()

    private static let shortTimeFormatter: DateFormatter = {
        let f = DateFormatter()
        f.timeStyle = .short
        return f
    }()

    private var timeInCurrentTimeZone: String {
        Self.localTimeFormatter.string(from: event.startDate)
    }
    
    private var calendarColor: Color {
        if let cgColor = event.calendar?.cgColor {
            return Color(cgColor: cgColor)
        }
        return .blue
    }
    
    private var dateString: String {
        Self.fullDateFormatter.string(from: event.startDate)
    }
    
    private var timeRangeString: String {
        "\(Self.shortTimeFormatter.string(from: event.startDate)) - \(Self.shortTimeFormatter.string(from: event.endDate))"
    }
    
    private func openInMaps(location: String) {
        let searchString = location.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? ""
        if let url = URL(string: "http://maps.apple.com/?q=\(searchString)") {
            NSWorkspace.shared.open(url)
        }
    }
    
    private func isVideoCallURL(_ url: URL) -> Bool {
        let host = url.host()?.lowercased() ?? ""
        return host.contains("zoom") || 
               host.contains("meet.google") || 
               host.contains("teams.microsoft") ||
               host.contains("webex")
    }
    
    private func statusColor(for attendee: EKParticipant) -> Color {
        switch attendee.participantStatus {
        case .accepted:
            return .green
        case .declined:
            return .red
        case .tentative:
            return .orange
        case .pending:
            return .gray
        default:
            return .gray
        }
    }
    
    private var recurrenceDescription: String {
        guard let recurrenceRules = event.recurrenceRules, let rule = recurrenceRules.first else {
            return "Repeats"
        }
        
        let interval = rule.interval
        
        switch rule.frequency {
        case .daily:
            if interval > 1 {
                return "Repeats every \(interval) days"
            }
            return "Repeats daily"
        case .weekly:
            if interval > 1 {
                return "Repeats every \(interval) weeks"
            }
            return "Repeats weekly"
        case .monthly:
            if interval > 1 {
                return "Repeats every \(interval) months"
            }
            return "Repeats monthly"
        case .yearly:
            if interval > 1 {
                return "Repeats every \(interval) years"
            }
            return "Repeats yearly"
        @unknown default:
            return "Repeats"
        }
    }
}

#Preview {
    EventDetailView(
        event: EKEvent(),
        isPresented: .constant(true),
        viewModel: CalendarViewModel(),
        onDeleteRequest: { _ in }
    )
}
