//
//  SharedPickerViews.swift
//  Cal View
//
//  Created by Curtis Netterville on 11/21/25.
//

import SwiftUI
internal import EventKit

// MARK: - Time Zone Picker Sheet
struct TimeZonePickerView: View {
    @Environment(\.dismiss) private var dismiss
    @Binding var selectedTimeZone: TimeZone
    @State private var searchText: String = ""
    
    var body: some View {
        VStack(spacing: 0) {
            // Header
            HStack {
                Text("Select Time Zone")
                    .font(.headline)
                Spacer()
                Button("Done") {
                    dismiss()
                }
                .buttonStyle(.borderedProminent)
            }
            .padding()
            
            // Search bar
            HStack {
                Image(systemName: "magnifyingglass")
                    .foregroundColor(.gray)
                TextField("Search time zones", text: $searchText)
                    .textFieldStyle(.plain)
                if !searchText.isEmpty {
                    Button(action: { searchText = "" }) {
                        Image(systemName: "xmark.circle.fill")
                            .foregroundColor(.gray)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(8)
            .background(Color.gray.opacity(0.1))
            .cornerRadius(8)
            .padding(.horizontal)
            
            Divider()
            
            // Time zone list
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 0) {
                    // Current location (always at top)
                    if searchText.isEmpty || "current location".contains(searchText.lowercased()) {
                        TimeZoneRow(
                            timeZone: .current,
                            displayName: "Current Location",
                            isSelected: selectedTimeZone == .current
                        ) {
                            selectedTimeZone = .current
                            dismiss()
                        }
                    }
                    
                    if searchText.isEmpty {
                        Divider()
                            .padding(.vertical, 4)
                    }
                    
                    // All available time zones
                    ForEach(filteredTimeZones, id: \.identifier) { tz in
                        TimeZoneRow(
                            timeZone: tz,
                            displayName: timeZoneDisplayName(tz),
                            isSelected: selectedTimeZone.identifier == tz.identifier
                        ) {
                            selectedTimeZone = tz
                            dismiss()
                        }
                        
                        Divider()
                    }
                }
                .padding(.vertical, 8)
            }
        }
        .frame(minWidth: 300, idealWidth: 400, maxWidth: 500, minHeight: 350, idealHeight: 500, maxHeight: 600)
    }
    
    private var filteredTimeZones: [TimeZone] {
        let allIdentifiers = TimeZone.knownTimeZoneIdentifiers.sorted()
        let timeZones = allIdentifiers.compactMap { TimeZone(identifier: $0) }
        
        if searchText.isEmpty {
            return timeZones
        }
        
        return timeZones.filter { tz in
            let displayName = timeZoneDisplayName(tz).lowercased()
            let identifier = tz.identifier.lowercased()
            let searchLower = searchText.lowercased()
            return displayName.contains(searchLower) || identifier.contains(searchLower)
        }
    }
    
    private func timeZoneDisplayName(_ timeZone: TimeZone) -> String {
        let formatter = DateFormatter()
        formatter.timeZone = timeZone
        formatter.dateFormat = "zzz"
        let abbreviation = formatter.string(from: Date())
        
        // Get offset
        let offset = timeZone.secondsFromGMT() / 3600
        let offsetString = String(format: "GMT%+d", offset)
        
        return "\(timeZone.identifier.replacingOccurrences(of: "_", with: " ")) (\(abbreviation), \(offsetString))"
    }
}

struct TimeZoneRow: View {
    let timeZone: TimeZone
    let displayName: String
    let isSelected: Bool
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            HStack {
                Text(displayName)
                    .foregroundColor(.primary)
                Spacer()
                if isSelected {
                    Image(systemName: "checkmark")
                        .foregroundColor(.blue)
                        .font(.system(size: 14, weight: .semibold))
                }
            }
            .padding(.horizontal)
            .padding(.vertical, 8)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .background(isSelected ? Color.blue.opacity(0.1) : Color.clear)
    }
}

// MARK: - Calendar Picker Sheet
struct CalendarPickerView: View {
    @Environment(\.dismiss) private var dismiss
    let calendars: [EKCalendar]
    @Binding var selectedCalendar: EKCalendar?
    @State private var searchText: String = ""
    
    var body: some View {
        VStack(spacing: 0) {
            // Header
            HStack {
                Text("Select Calendar")
                    .font(.headline)
                Spacer()
                Button("Done") {
                    dismiss()
                }
                .buttonStyle(.borderedProminent)
            }
            .padding()
            
            // Search bar (if many calendars)
            if calendars.count > 5 {
                HStack {
                    Image(systemName: "magnifyingglass")
                        .foregroundColor(.gray)
                    TextField("Search calendars", text: $searchText)
                        .textFieldStyle(.plain)
                    if !searchText.isEmpty {
                        Button(action: { searchText = "" }) {
                            Image(systemName: "xmark.circle.fill")
                                .foregroundColor(.gray)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(8)
                .background(Color.gray.opacity(0.1))
                .cornerRadius(8)
                .padding(.horizontal)
            }
            
            Divider()
            
            // Calendar list
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 0) {
                    ForEach(filteredCalendars, id: \.calendarIdentifier) { calendar in
                        CalendarPickerRow(
                            calendar: calendar,
                            isSelected: selectedCalendar?.calendarIdentifier == calendar.calendarIdentifier
                        ) {
                            selectedCalendar = calendar
                            dismiss()
                        }
                        
                        Divider()
                    }
                }
                .padding(.vertical, 8)
            }
        }
        .frame(minWidth: 280, idealWidth: 350, maxWidth: 450, minHeight: 300, idealHeight: 400, maxHeight: 500)
    }
    
    private var filteredCalendars: [EKCalendar] {
        if searchText.isEmpty {
            return calendars
        }
        
        return calendars.filter { calendar in
            calendar.title.lowercased().contains(searchText.lowercased())
        }
    }
}

struct CalendarPickerRow: View {
    let calendar: EKCalendar
    let isSelected: Bool
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            HStack {
                Circle()
                    .fill(Color(cgColor: calendar.cgColor ?? .init(red: 0, green: 0, blue: 1, alpha: 1)))
                    .frame(width: 12, height: 12)
                
                Text(calendar.title)
                    .foregroundColor(.primary)
                
                Spacer()
                
                if isSelected {
                    Image(systemName: "checkmark")
                        .foregroundColor(.blue)
                        .font(.system(size: 14, weight: .semibold))
                }
            }
            .padding(.horizontal)
            .padding(.vertical, 10)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .background(isSelected ? Color.blue.opacity(0.1) : Color.clear)
    }
}
