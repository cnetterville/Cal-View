//
//  CalendarSelectionView.swift
//  Cal View
//
//  Created by Curtis Netterville on 11/20/25.
//

import SwiftUI
internal import EventKit

struct CalendarSelectionView: View {
    @ObservedObject var viewModel: CalendarViewModel
    @Binding var isPresented: Bool
    @State private var searchText = ""
    
    var body: some View {
        VStack(spacing: 0) {
            // Header
            headerView
            
            Divider()
                .background(Color.white.opacity(0.2))
            
            // Search bar
            HStack(spacing: 8) {
                Image(systemName: "magnifyingglass")
                    .foregroundColor(.secondary)
                    .font(.system(size: 14))
                
                TextField("Search calendars...", text: $searchText)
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
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .background(
                RoundedRectangle(cornerRadius: 8)
                    .fill(Color(nsColor: .textBackgroundColor))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 8)
                    .strokeBorder(Color.gray.opacity(0.3), lineWidth: 1)
            )
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
            
            Divider()
                .background(Color.white.opacity(0.1))
            
            // Calendar list
            ScrollView(showsIndicators: false) {
                VStack(spacing: 0) {
                    // Select all/none buttons
                    controlButtons
                        .frame(maxWidth: .infinity, alignment: .leading)
                    
                    Divider()
                        .background(Color.white.opacity(0.1))
                        .padding(.vertical, 12)
                    
                    // Calendar items
                    LazyVStack(spacing: 8) {
                        ForEach(filteredCalendars, id: \.calendarIdentifier) { calendar in
                            CalendarRow(
                                calendar: calendar,
                                isSelected: viewModel.selectedCalendarIdentifiers.contains(calendar.calendarIdentifier)
                            ) {
                                viewModel.toggleCalendar(calendar)
                            }
                        }
                    }
                    .padding(.bottom, 16)
                }
                .padding(.horizontal, 16)
                .padding(.top, 16)
            }
            .scrollContentBackground(.hidden)
            
            // Footer
            footerView
        }
        .background(Color(nsColor: .controlBackgroundColor).opacity(0.95))
    }
    
    private var filteredCalendars: [EKCalendar] {
        if searchText.isEmpty {
            return viewModel.availableCalendars
        }
        return viewModel.availableCalendars.filter { calendar in
            calendar.title.localizedCaseInsensitiveContains(searchText) ||
            (calendar.source?.title.localizedCaseInsensitiveContains(searchText) ?? false)
        }
    }
    
    private var headerView: some View {
        HStack {
            Button(action: { isPresented = false }) {
                Image(systemName: "chevron.left")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundColor(.blue)
            }
            .buttonStyle(.plain)
            
            Text("Select Calendars")
                .font(.system(size: 18, weight: .semibold))
                .foregroundColor(.primary)
            
            Spacer()
            
            Button(action: { isPresented = false }) {
                Image(systemName: "xmark.circle.fill")
                    .font(.system(size: 20))
                    .foregroundColor(.secondary)
            }
            .buttonStyle(.plain)
        }
        .padding(16)
    }
    
    private var controlButtons: some View {
        HStack(spacing: 12) {
            Button(action: { viewModel.selectAllCalendars() }) {
                HStack(spacing: 6) {
                    Image(systemName: "checkmark.circle.fill")
                        .font(.system(size: 14))
                    Text("Select All")
                        .font(.system(size: 13, weight: .medium))
                }
                .foregroundColor(.blue)
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .background(
                    RoundedRectangle(cornerRadius: 6)
                        .fill(Color.blue.opacity(0.1))
                )
            }
            .buttonStyle(.plain)
            
            Button(action: { viewModel.deselectAllCalendars() }) {
                HStack(spacing: 6) {
                    Image(systemName: "xmark.circle.fill")
                        .font(.system(size: 14))
                    Text("Deselect All")
                        .font(.system(size: 13, weight: .medium))
                }
                .foregroundColor(.red)
                .padding(.horizontal, 12)
                .padding(.vertical, 6)
                .background(
                    RoundedRectangle(cornerRadius: 6)
                        .fill(Color.red.opacity(0.1))
                )
            }
            .buttonStyle(.plain)
            
            Spacer()
        }
    }
    
    private var footerView: some View {
        VStack(spacing: 0) {
            Divider()
                .background(Color.white.opacity(0.2))
            
            HStack {
                Text("\(viewModel.selectedCalendarIdentifiers.count) of \(viewModel.availableCalendars.count) selected")
                    .font(.system(size: 13))
                    .foregroundColor(.secondary)
                
                Spacer()
                
                Button("Done") {
                    isPresented = false
                }
                .buttonStyle(.borderedProminent)
            }
            .padding(16)
        }
    }
}

struct CalendarRow: View {
    let calendar: EKCalendar
    let isSelected: Bool
    let action: () -> Void
    
    var body: some View {
        Button(action: action) {
            HStack(spacing: 12) {
                // Calendar color indicator
                RoundedRectangle(cornerRadius: 4)
                    .fill(calendarColor)
                    .frame(width: 4, height: 32)
                
                // Color circle
                Circle()
                    .fill(calendarColor)
                    .frame(width: 12, height: 12)
                
                // Calendar name
                VStack(alignment: .leading, spacing: 2) {
                    Text(calendar.title)
                        .font(.system(size: 14, weight: .medium))
                        .foregroundColor(.primary)
                    
                    if let source = calendar.source?.title {
                        Text(source)
                            .font(.system(size: 12))
                            .foregroundColor(.secondary)
                    }
                }
                
                Spacer()
                
                // Checkbox
                Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                    .font(.system(size: 20))
                    .foregroundColor(isSelected ? .blue : .secondary)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 12)
            .background(
                RoundedRectangle(cornerRadius: 8)
                    .fill(isSelected ? Color.blue.opacity(0.05) : Color.clear)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 8)
                    .strokeBorder(
                        isSelected ? Color.blue.opacity(0.3) : Color.gray.opacity(0.2),
                        lineWidth: 1
                    )
            )
        }
        .buttonStyle(.plain)
    }
    
    private var calendarColor: Color {
        if let cgColor = calendar.cgColor {
            return Color(cgColor: cgColor)
        }
        return .blue
    }
}

#Preview {
    CalendarSelectionView(
        viewModel: CalendarViewModel(),
        isPresented: .constant(true)
    )
}
