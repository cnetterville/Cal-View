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
    let onDeleteRequest: (EKEvent) -> Void
    
    @State private var title: String = ""
    @State private var startDate: Date = Date()
    @State private var endDate: Date = Date().addingTimeInterval(3600)
    @State private var isAllDay: Bool = false
    @State private var location: String = ""
    @State private var notes: String = ""
    @State private var selectedCalendar: EKCalendar?
    @State private var selectedTimeZone: TimeZone = TimeZone.current
    @State private var showError: Bool = false
    @State private var errorMessage: String = ""
    @State private var showRecurringSaveOptions: Bool = false
    @State private var showRecurringDeleteOptions: Bool = false
    @State private var showDeleteConfirmation: Bool = false
    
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
        .onAppear {
            loadEventData()
        }
        .overlay {
            if showError {
                CustomAlertView(
                    title: "Error Updating Event",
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
            if showRecurringSaveOptions {
                CustomAlertView(
                    title: "Save Changes",
                    message: "This is a recurring event. Do you want to save changes to only this occurrence or all future occurrences?",
                    buttons: [
                        AlertButton(title: "Save This Event Only", role: .default) {
                            showRecurringSaveOptions = false
                            performSave(span: .thisEvent)
                        },
                        AlertButton(title: "Save All Future Events", role: .default) {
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
            
            Button(action: { 
                // Check if it's a recurring event
                if event.hasRecurrenceRules {
                    showRecurringDeleteOptions = true
                } else {
                    showDeleteConfirmation = true
                }
            }) {
                Image(systemName: "trash")
                    .font(.system(size: 14, weight: .semibold))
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
                                endDate = newValue.addingTimeInterval(3600)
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
            .keyboardShortcut(.cancelAction)
            
            Spacer()
            
            Button("Save Changes") {
                saveChanges()
            }
            .buttonStyle(.borderedProminent)
            .keyboardShortcut(.defaultAction)
            .disabled(title.isEmpty || selectedCalendar == nil)
        }
        .padding(16)
        .background(Color.black.opacity(0.3))
    }
    
    // MARK: - Functions
    
    private func loadEventData() {
        title = event.title ?? ""
        startDate = event.startDate
        endDate = event.endDate
        isAllDay = event.isAllDay
        location = event.location ?? ""
        notes = event.notes ?? ""
        selectedCalendar = event.calendar
        selectedTimeZone = event.timeZone ?? TimeZone.current
    }
    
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
        
        // Check if it's a recurring event
        if event.hasRecurrenceRules {
            showRecurringSaveOptions = true
        } else {
            performSave(span: .thisEvent)
        }
    }
    
    private func performSave(span: EKSpan) {
        // Update event properties
        event.title = title
        event.calendar = selectedCalendar
        event.isAllDay = isAllDay
        event.timeZone = selectedTimeZone
        
        if isAllDay {
            // For all-day events, use start of day
            let cal = Calendar.current
            event.startDate = cal.startOfDay(for: startDate)
            event.endDate = cal.startOfDay(for: startDate).addingTimeInterval(86400) // Next day
        } else {
            event.startDate = startDate
            event.endDate = endDate
        }
        
        event.location = location.isEmpty ? nil : location
        event.notes = notes.isEmpty ? nil : notes
        
        do {
            try viewModel.store.save(event, span: span, commit: true)
            
            // Reload events in view model
            viewModel.refreshEvents()
            
            // Close the view
            isPresented = false
        } catch {
            errorMessage = "Failed to update event: \(error.localizedDescription)"
            showError = true
        }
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
}

#Preview {
    EditEventView(
        viewModel: CalendarViewModel(),
        isPresented: .constant(true),
        event: EKEvent(),
        onDeleteRequest: { _ in }
    )
}
