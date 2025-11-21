//
//  EditEventView.swift
//  Cal View
//
//  Created by Curtis Netterville on 11/21/25.
//

import SwiftUI
import AppKit
internal import EventKit

struct EditEventView: View {
    @ObservedObject var viewModel: CalendarViewModel
    @Binding var isPresented: Bool
    let event: EKEvent
    
    @State private var title: String
    @State private var startDate: Date
    @State private var endDate: Date
    @State private var isAllDay: Bool
    @State private var location: String
    @State private var notes: String
    @State private var selectedCalendar: EKCalendar?
    @State private var selectedTimeZone: TimeZone
    @State private var showError: Bool = false
    @State private var errorMessage: String = ""
    @State private var showDeleteConfirmation: Bool = false
    
    private let eventStore = EKEventStore()
    
    init(viewModel: CalendarViewModel, isPresented: Binding<Bool>, event: EKEvent) {
        self.viewModel = viewModel
        self._isPresented = isPresented
        self.event = event
        
        // Initialize state from event
        _title = State(initialValue: event.title ?? "")
        _startDate = State(initialValue: event.startDate)
        _endDate = State(initialValue: event.endDate)
        _isAllDay = State(initialValue: event.isAllDay)
        _location = State(initialValue: event.location ?? "")
        _notes = State(initialValue: event.notes ?? "")
        _selectedCalendar = State(initialValue: event.calendar)
        _selectedTimeZone = State(initialValue: event.timeZone ?? TimeZone.current)
    }
    
    var body: some View {
        VStack(spacing: 0) {
            ScrollView {
                VStack(spacing: 20) {
                    // Header
                    headerView
                    
                    // Title
                    titleField
                    
                    Divider()
                        .background(Color.white.opacity(0.2))
                    
                    // Date & Time
                    dateTimeSection
                    
                    Divider()
                        .background(Color.white.opacity(0.2))
                    
                    // Time Zone Selection
                    if !isAllDay {
                        timeZoneSection
                        
                        Divider()
                            .background(Color.white.opacity(0.2))
                    }
                    
                    // Calendar Selection
                    calendarSection
                    
                    Divider()
                        .background(Color.white.opacity(0.2))
                    
                    // Location (Optional)
                    locationField
                    
                    Divider()
                        .background(Color.white.opacity(0.2))
                    
                    // Notes (Optional)
                    notesField
                    
                    Spacer()
                }
                .padding(20)
            }
            
            // Bottom buttons
            bottomButtons
        }
        .frame(width: 400, height: 500)
        .background(Color(nsColor: .controlBackgroundColor).opacity(0.95))
        .alert("Error", isPresented: $showError) {
            Button("OK", role: .cancel) { }
        } message: {
            Text(errorMessage)
        }
        .alert("Delete Event", isPresented: $showDeleteConfirmation) {
            Button("Cancel", role: .cancel) { }
            Button("Delete", role: .destructive) {
                deleteEvent()
            }
        } message: {
            Text("Are you sure you want to delete \"\(event.title ?? "this event")\"? This action cannot be undone.")
        }
    }
    
    private var headerView: some View {
        HStack {
            Button(action: { isPresented = false }) {
                HStack(spacing: 6) {
                    Image(systemName: "chevron.left")
                        .font(.system(size: 14, weight: .semibold))
                    Text("Cancel")
                        .font(.system(size: 15, weight: .medium))
                }
                .foregroundColor(.blue)
            }
            .buttonStyle(.plain)
            
            Spacer()
            
            Text("Edit Event")
                .font(.system(size: 18, weight: .semibold))
                .foregroundColor(.white)
            
            Spacer()
            
            // Delete button
            Button(action: { showDeleteConfirmation = true }) {
                Image(systemName: "trash")
                    .font(.system(size: 16))
                    .foregroundColor(.red)
            }
            .buttonStyle(.plain)
            .help("Delete Event")
        }
    }
    
    private var titleField: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 8) {
                Image(systemName: "pencil")
                    .font(.system(size: 14))
                    .foregroundColor(.blue)
                    .frame(width: 24)
                
                TextField("Event Title", text: $title)
                    .textFieldStyle(.plain)
                    .font(.system(size: 16, weight: .medium))
                    .foregroundColor(.white)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
    
    private var dateTimeSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 8) {
                Image(systemName: "clock.fill")
                    .font(.system(size: 14))
                    .foregroundColor(.blue)
                    .frame(width: 24)
                
                Toggle("All Day", isOn: $isAllDay)
                    .toggleStyle(.switch)
                    .tint(.blue)
            }
            
            if !isAllDay {
                VStack(spacing: 8) {
                    DatePicker("Starts", selection: $startDate)
                        .datePickerStyle(.compact)
                        .labelsHidden()
                        .padding(.leading, 32)
                        .onChange(of: startDate) { oldValue, newValue in
                            // Ensure end date is after start date
                            if endDate <= newValue {
                                endDate = newValue.addingTimeInterval(3600) // Add 1 hour
                            }
                        }
                    
                    DatePicker("Ends", selection: $endDate, in: startDate...)
                        .datePickerStyle(.compact)
                        .labelsHidden()
                        .padding(.leading, 32)
                }
            } else {
                DatePicker("Date", selection: $startDate, displayedComponents: .date)
                    .datePickerStyle(.compact)
                    .labelsHidden()
                    .padding(.leading, 32)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
    
    private var timeZoneSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 8) {
                Image(systemName: "globe")
                    .font(.system(size: 14))
                    .foregroundColor(.green)
                    .frame(width: 24)
                
                Text("Time Zone")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundColor(.white)
            }
            
            Menu {
                // Current location
                Button(action: { selectedTimeZone = TimeZone.current }) {
                    HStack {
                        Text("Current Location (\(TimeZone.current.abbreviation() ?? ""))")
                        if selectedTimeZone == TimeZone.current {
                            Image(systemName: "checkmark")
                        }
                    }
                }
                
                Divider()
                
                // Common time zones
                ForEach(commonTimeZones, id: \.identifier) { tz in
                    Button(action: { selectedTimeZone = tz }) {
                        HStack {
                            Text(timeZoneDisplayName(tz))
                            if selectedTimeZone.identifier == tz.identifier {
                                Image(systemName: "checkmark")
                            }
                        }
                    }
                }
            } label: {
                HStack {
                    Text(timeZoneDisplayName(selectedTimeZone))
                        .font(.system(size: 14))
                    Spacer()
                    Image(systemName: "chevron.up.chevron.down")
                        .font(.system(size: 10))
                        .foregroundColor(.gray)
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .background(
                    RoundedRectangle(cornerRadius: 6)
                        .fill(Color.white.opacity(0.05))
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 6)
                        .strokeBorder(Color.white.opacity(0.1), lineWidth: 1)
                )
            }
            .buttonStyle(.plain)
            .padding(.leading, 32)
            
            // Show time in selected time zone
            if selectedTimeZone != TimeZone.current {
                HStack(spacing: 4) {
                    Image(systemName: "info.circle")
                        .font(.system(size: 11))
                        .foregroundColor(.blue)
                    Text("Event time in \(selectedTimeZone.abbreviation() ?? ""): \(formatTimeInTimeZone(startDate, selectedTimeZone))")
                        .font(.system(size: 12))
                        .foregroundColor(.gray)
                }
                .padding(.leading, 32)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
    
    private var calendarSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 8) {
                Image(systemName: "calendar")
                    .font(.system(size: 14))
                    .foregroundColor(.orange)
                    .frame(width: 24)
                
                Text("Calendar")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundColor(.white)
            }
            
            Menu {
                ForEach(viewModel.availableCalendars, id: \.calendarIdentifier) { calendar in
                    Button(action: { selectedCalendar = calendar }) {
                        HStack {
                            Circle()
                                .fill(Color(cgColor: calendar.cgColor ?? .init(red: 0, green: 0, blue: 1, alpha: 1)))
                                .frame(width: 10, height: 10)
                            Text(calendar.title)
                            if selectedCalendar?.calendarIdentifier == calendar.calendarIdentifier {
                                Image(systemName: "checkmark")
                            }
                        }
                    }
                }
            } label: {
                HStack {
                    if let calendar = selectedCalendar {
                        Circle()
                            .fill(Color(cgColor: calendar.cgColor ?? .init(red: 0, green: 0, blue: 1, alpha: 1)))
                            .frame(width: 10, height: 10)
                        Text(calendar.title)
                            .font(.system(size: 14))
                    } else {
                        Text("Select Calendar")
                            .font(.system(size: 14))
                            .foregroundColor(.gray)
                    }
                    Spacer()
                    Image(systemName: "chevron.up.chevron.down")
                        .font(.system(size: 10))
                        .foregroundColor(.gray)
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .background(
                    RoundedRectangle(cornerRadius: 6)
                        .fill(Color.white.opacity(0.05))
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 6)
                        .strokeBorder(Color.white.opacity(0.1), lineWidth: 1)
                )
            }
            .buttonStyle(.plain)
            .padding(.leading, 32)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
    
    private var locationField: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 8) {
                Image(systemName: "location.fill")
                    .font(.system(size: 14))
                    .foregroundColor(.red)
                    .frame(width: 24)
                
                TextField("Location (optional)", text: $location)
                    .textFieldStyle(.plain)
                    .font(.system(size: 14))
                    .foregroundColor(.white)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
    
    private var notesField: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .top, spacing: 8) {
                Image(systemName: "note.text")
                    .font(.system(size: 14))
                    .foregroundColor(.orange)
                    .frame(width: 24)
                    .padding(.top, 4)
                
                VStack(alignment: .leading, spacing: 4) {
                    Text("Notes")
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundColor(.white)
                    
                    TextEditor(text: $notes)
                        .frame(height: 80)
                        .scrollContentBackground(.hidden)
                        .background(Color.white.opacity(0.05))
                        .foregroundColor(.white)
                        .font(.system(size: 13))
                        .cornerRadius(6)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
    
    private var bottomButtons: some View {
        HStack(spacing: 12) {
            Button("Cancel") {
                isPresented = false
            }
            .buttonStyle(.bordered)
            
            Spacer()
            
            Button("Save Changes") {
                saveChanges()
            }
            .buttonStyle(.borderedProminent)
            .disabled(title.isEmpty || selectedCalendar == nil)
        }
        .padding(16)
        .background(Color.black.opacity(0.3))
    }
    
    // MARK: - Time Zone Helpers
    
    private var commonTimeZones: [TimeZone] {
        let identifiers = [
            "America/Los_Angeles",  // PT
            "America/Denver",       // MT
            "America/Chicago",      // CT
            "America/New_York",     // ET
            "Europe/London",        // GMT
            "Europe/Paris",         // CET
            "Asia/Tokyo",           // JST
            "Asia/Shanghai",        // CST
            "Australia/Sydney"      // AEST
        ]
        return identifiers.compactMap { TimeZone(identifier: $0) }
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
    
    private func formatTimeInTimeZone(_ date: Date, _ timeZone: TimeZone) -> String {
        let formatter = DateFormatter()
        formatter.timeZone = timeZone
        formatter.timeStyle = .short
        formatter.dateStyle = .short
        return formatter.string(from: date)
    }
    
    // MARK: - Actions
    
    private func saveChanges() {
        guard let calendar = selectedCalendar else {
            errorMessage = "Please select a calendar"
            showError = true
            return
        }
        
        guard !title.isEmpty else {
            errorMessage = "Please enter an event title"
            showError = true
            return
        }
        
        // Update event properties
        event.title = title
        event.calendar = calendar
        event.isAllDay = isAllDay
        event.timeZone = selectedTimeZone
        
        if isAllDay {
            let cal = Calendar.current
            event.startDate = cal.startOfDay(for: startDate)
            event.endDate = cal.startOfDay(for: startDate).addingTimeInterval(86400)
        } else {
            event.startDate = startDate
            event.endDate = endDate
        }
        
        event.location = location.isEmpty ? nil : location
        event.notes = notes.isEmpty ? nil : notes
        
        do {
            try eventStore.save(event, span: .thisEvent)
            
            // Reload events in view model
            viewModel.refreshEvents()
            
            // Close the view
            isPresented = false
        } catch {
            errorMessage = "Failed to save changes: \(error.localizedDescription)"
            showError = true
        }
    }
    
    private func deleteEvent() {
        do {
            try eventStore.remove(event, span: .thisEvent)
            
            // Reload events in view model
            viewModel.refreshEvents()
            
            // Close the view
            isPresented = false
        } catch {
            errorMessage = "Failed to delete event: \(error.localizedDescription)"
            showError = true
        }
    }
}

#Preview {
    EditEventView(
        viewModel: CalendarViewModel(),
        isPresented: .constant(true),
        event: EKEvent()
    )
}
