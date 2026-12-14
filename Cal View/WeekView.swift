//
//  WeekView.swift
//  Cal View
//
//  Created by Curtis Netterville on 11/21/25.
//

import SwiftUI
import EventKit

/// Seven day columns, each listing that day's events.
struct WeekView: View {
    @ObservedObject var viewModel: CalendarViewModel

    private let calendar = Calendar.current

    private var days: [Date] {
        let start = viewModel.visibleInterval.start
        return (0..<7).compactMap { calendar.date(byAdding: .day, value: $0, to: start) }
    }

    var body: some View {
        HStack(spacing: 0) {
            ForEach(Array(days.enumerated()), id: \.element) { index, date in
                if index > 0 {
                    Rectangle()
                        .fill(Theme.stroke)
                        .frame(width: 1)
                }
                dayColumn(for: date)
            }
        }
        .padding(8)
    }

    private func dayColumn(for date: Date) -> some View {
        let isToday = calendar.isDate(date, inSameDayAs: viewModel.now)
        let isSelected = calendar.isDate(date, inSameDayAs: viewModel.selectedDate)
        let dayEvents = viewModel.events(on: date)

        return VStack(spacing: 0) {
            // Day header: click to select, double-click to add an event
            VStack(spacing: 4) {
                Text(date.formatted(.dateTime.weekday(.abbreviated)).uppercased())
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(.gray)

                Text("\(calendar.component(.day, from: date))")
                    .font(.system(size: 16, weight: isToday ? .bold : .medium))
                    .foregroundStyle(.white)
                    .frame(width: 32, height: 32)
                    .background(
                        Circle()
                            .fill(isToday ? Theme.today : (isSelected ? Color.white.opacity(0.15) : .clear))
                    )
                    .overlay(
                        Circle()
                            .strokeBorder(isSelected ? Color.white.opacity(isToday ? 0.9 : 0.4) : .clear, lineWidth: 1.5)
                    )
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 8)
            .contentShape(Rectangle())
            .gesture(TapGesture(count: 2).onEnded {
                viewModel.selectedDate = date
                viewModel.startCreatingEvent(on: date)
            })
            .simultaneousGesture(TapGesture().onEnded {
                viewModel.selectedDate = date
            })
            .help("Double-click to add an event")

            ThemedDivider()

            ScrollView(.vertical, showsIndicators: false) {
                VStack(spacing: 4) {
                    ForEach(dayEvents, id: \.occurrenceID) { event in
                        EventPill(event: event, day: date, now: viewModel.now) {
                            viewModel.selectedDate = date
                            viewModel.showDetail(for: event)
                        }
                    }
                }
                .padding(.vertical, 6)
                .padding(.horizontal, 3)
            }
            .frame(maxHeight: .infinity)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(isToday ? Theme.today.opacity(0.06) : (isSelected ? Color.white.opacity(0.04) : .clear))
    }
}

/// Small event block for the week view.
struct EventPill: View {
    let event: EKEvent
    let day: Date
    let now: Date
    let onTapped: () -> Void

    @State private var hovered = false

    var body: some View {
        Button(action: onTapped) {
            VStack(alignment: .leading, spacing: 1) {
                if let timeText {
                    Text(timeText)
                        .font(.system(size: 9, weight: .medium))
                        .foregroundStyle(.white.opacity(0.85))
                        .lineLimit(1)
                }

                Text(event.displayTitle)
                    .font(.system(size: 10, weight: .medium))
                    .foregroundStyle(.white)
                    .lineLimit(2)
                    .multilineTextAlignment(.leading)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 5)
            .padding(.vertical, 4)
            .background(
                RoundedRectangle(cornerRadius: 4)
                    .fill(event.tint.opacity(hovered ? 0.95 : 0.75))
            )
            .opacity(event.hasEnded(at: now) ? 0.5 : 1)
        }
        .buttonStyle(.plain)
        .onHover { hovered = $0 }
        .help(event.displayTitle)
    }

    /// Start time, or nothing for all-day events and for the later days of
    /// an event that started earlier.
    private var timeText: String? {
        guard !event.isAllDay else { return nil }
        guard Calendar.current.isDate(event.startDate, inSameDayAs: day) else { return nil }
        return TimeText.time(event.startDate)
    }
}

#Preview {
    WeekView(viewModel: CalendarViewModel(sampleData: true))
        .frame(width: 680, height: 380)
        .background(Color.black)
}
