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
    
    var body: some View {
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
        }
        .frame(width: 400, height: 500)
        .background(Color(nsColor: .controlBackgroundColor).opacity(0.95))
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
    
    private var calendarColor: Color {
        if let cgColor = event.calendar?.cgColor {
            return Color(cgColor: cgColor)
        }
        return .blue
    }
    
    private var dateString: String {
        let formatter = DateFormatter()
        formatter.dateStyle = .full
        return formatter.string(from: event.startDate)
    }
    
    private var timeRangeString: String {
        let formatter = DateFormatter()
        formatter.timeStyle = .short
        
        let start = formatter.string(from: event.startDate)
        let end = formatter.string(from: event.endDate)
        
        return "\(start) - \(end)"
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
}

#Preview {
    EventDetailView(
        event: EKEvent(),
        isPresented: .constant(true)
    )
}
