//
//  WeekView.swift
//  Cal View
//
//  Created by Curtis Netterville on 11/21/25.
//

import SwiftUI
internal import EventKit

struct WeekView: View {
    let startDate: Date
    let today: Date
    @ObservedObject var viewModel: CalendarViewModel
    let onEventTapped: () -> Void
    
    private let calendar = Calendar.current
    
    var body: some View {
        VStack(spacing: 0) {
            // Week header
            weekHeader
            
            Divider()
                .background(Color.white.opacity(0.2))
            
            // Week grid
            HStack(spacing: 0) {
                ForEach(0..<7) { dayOffset in
                    dayColumn(offset: dayOffset)
                }
            }
        }
        .padding(12)
    }
    
    private var weekHeader: some View {
        HStack(spacing: 0) {
            ForEach(0..<7) { dayOffset in
                let date = calendar.date(byAdding: .day, value: dayOffset, to: startDate) ?? startDate
                let isToday = calendar.isDate(date, inSameDayAs: today)
                
                VStack(spacing: 4) {
                    Text(weekdayName(for: date))
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundColor(.gray)
                    
                    Text("\(calendar.component(.day, from: date))")
                        .font(.system(size: 16, weight: isToday ? .bold : .medium))
                        .foregroundColor(isToday ? .green : .white)
                        .frame(width: 32, height: 32)
                        .background(
                            Circle()
                                .fill(isToday ? Color.green.opacity(0.2) : Color.clear)
                        )
                }
                .frame(maxWidth: .infinity)
            }
        }
        .padding(.bottom, 12)
    }
    
    private func dayColumn(offset: Int) -> some View {
        let date = calendar.date(byAdding: .day, value: offset, to: startDate) ?? startDate
        let isToday = calendar.isDate(date, inSameDayAs: today)
        let dayEvents = eventsForDate(date)
        
        return VStack(spacing: 0) {
            // Events for this day
            ScrollView {
                VStack(spacing: 4) {
                    ForEach(dayEvents, id: \.eventIdentifier) { event in
                        EventPill(event: event, viewModel: viewModel, onTapped: onEventTapped)
                    }
                }
                .padding(.vertical, 8)
            }
            .frame(maxWidth: .infinity)
            .background(
                Rectangle()
                    .fill(isToday ? Color.green.opacity(0.05) : Color.clear)
            )
        }
        .frame(maxWidth: .infinity)
        .overlay(
            Rectangle()
                .strokeBorder(Color.white.opacity(0.1), lineWidth: 1)
        )
    }
    
    private static let weekdayFormatter: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "EEE"
        return f
    }()

    private func weekdayName(for date: Date) -> String {
        Self.weekdayFormatter.string(from: date)
    }
    
    private func eventsForDate(_ date: Date) -> [EKEvent] {
        viewModel.events.filter { event in
            calendar.isDate(event.startDate, inSameDayAs: date)
        }
        .sorted { $0.startDate < $1.startDate }
    }
}

// Small event pill for week view
struct EventPill: View {
    let event: EKEvent
    @ObservedObject var viewModel: CalendarViewModel
    let onTapped: () -> Void
    @State private var isHovered = false
    
    var body: some View {
        Button(action: {
            viewModel.selectedEvent = event
            onTapped()
        }) {
            VStack(alignment: .leading, spacing: 2) {
                if !event.isAllDay {
                    Text(timeString)
                        .font(.system(size: 9, weight: .medium))
                        .foregroundColor(.white.opacity(0.8))
                }
                
                Text(event.title ?? "Untitled")
                    .font(.system(size: 10, weight: .medium))
                    .foregroundColor(.white)
                    .lineLimit(2)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 6)
            .padding(.vertical, 4)
            .background(
                RoundedRectangle(cornerRadius: 4)
                    .fill(calendarColor.opacity(isHovered ? 1.0 : 0.8))
            )
        }
        .buttonStyle(.plain)
        .padding(.horizontal, 4)
        .onHover { isHovered = $0 }
    }
    
    private static let timeFormatter: DateFormatter = {
        let f = DateFormatter()
        f.timeStyle = .short
        return f
    }()

    private var timeString: String {
        Self.timeFormatter.string(from: event.startDate)
    }
    
    private var calendarColor: Color {
        if let cgColor = event.calendar?.cgColor {
            return Color(cgColor: cgColor)
        }
        return .blue
    }
}

#Preview {
    WeekView(
        startDate: Date(),
        today: Date(),
        viewModel: CalendarViewModel(),
        onEventTapped: {}
    )
}
