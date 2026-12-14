//
//  MonthView.swift
//  Cal View
//
//  Created by Curtis Netterville on 11/20/25.
//

import SwiftUI
import EventKit

/// One month as a 7-column grid.
/// - `compact`: small day numbers with colored dots (the 4-month view).
/// - `expanded`: large cells that list the day's event titles (Month view).
struct MonthView: View {
    enum Style {
        case compact
        case expanded
    }

    let month: Date
    let style: Style
    @ObservedObject var viewModel: CalendarViewModel

    private let calendar = Calendar.current

    var body: some View {
        VStack(spacing: style == .compact ? 8 : 6) {
            if style == .compact {
                Text(month.formatted(.dateTime.month(.wide).year()))
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(.white)
            }

            // Day-of-week header
            HStack(spacing: 3) {
                ForEach(Array(weekdaySymbols.enumerated()), id: \.offset) { _, symbol in
                    Text(symbol)
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(.gray)
                        .frame(maxWidth: .infinity)
                }
            }

            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 3), count: 7), spacing: 3) {
                ForEach(days, id: \.self) { date in
                    cell(for: date)
                }
            }
        }
        .padding(.vertical, style == .compact ? 10 : 12)
        .padding(.horizontal, 12)
    }

    @ViewBuilder
    private func cell(for date: Date) -> some View {
        let isToday = calendar.isDate(date, inSameDayAs: viewModel.now)
        let isCurrentMonth = calendar.isDate(date, equalTo: month, toGranularity: .month)
        let isSelected = calendar.isDate(date, inSameDayAs: viewModel.selectedDate)

        Group {
            switch style {
            case .compact:
                DayCell(
                    date: date,
                    isToday: isToday,
                    isCurrentMonth: isCurrentMonth,
                    isSelected: isSelected,
                    eventColors: isCurrentMonth ? viewModel.eventColors(on: date) : []
                )
            case .expanded:
                ExpandedDayCell(
                    date: date,
                    isToday: isToday,
                    isCurrentMonth: isCurrentMonth,
                    isSelected: isSelected,
                    events: viewModel.events(on: date),
                    now: viewModel.now,
                    height: expandedCellHeight,
                    onEventTapped: { event in
                        viewModel.selectedDate = date
                        viewModel.showDetail(for: event)
                    }
                )
            }
        }
        // Simultaneous, so the first click selects without waiting to see
        // whether a second one follows.
        .gesture(TapGesture(count: 2).onEnded {
            viewModel.selectedDate = date
            viewModel.startCreatingEvent(on: date)
        })
        .simultaneousGesture(TapGesture().onEnded {
            viewModel.selectedDate = date
        })
        .help("Double-click to add an event")
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    /// Short weekday names starting on the user's first weekday.
    private var weekdaySymbols: [String] {
        let symbols = style == .compact ? calendar.veryShortWeekdaySymbols : calendar.shortWeekdaySymbols
        let first = calendar.firstWeekday - 1 // Sunday == 1 -> index 0
        return (Array(symbols[first...]) + Array(symbols[..<first])).map { $0.uppercased() }
    }

    /// Expanded cells grow when the month needs fewer rows, so the grid
    /// always fills the same space.
    private var expandedCellHeight: CGFloat {
        days.count > 35 ? 72 : 87
    }

    /// Whole weeks covering the month. The compact style always shows six
    /// rows so the four months line up; the expanded style shows only the
    /// weeks the month needs.
    private var days: [Date] {
        guard let monthInterval = calendar.dateInterval(of: .month, for: month),
              let firstWeek = calendar.dateInterval(of: .weekOfMonth, for: monthInterval.start) else {
            return []
        }

        let leading = calendar.dateComponents([.day], from: firstWeek.start, to: monthInterval.start).day ?? 0
        let length = calendar.range(of: .day, in: .month, for: month)?.count ?? 30
        let weeks = style == .compact ? 6 : Int((Double(leading + length) / 7).rounded(.up))

        return (0..<(weeks * 7)).compactMap {
            calendar.date(byAdding: .day, value: $0, to: firstWeek.start)
        }
    }
}

// MARK: - Compact day cell

struct DayCell: View {
    let date: Date
    let isToday: Bool
    let isCurrentMonth: Bool
    let isSelected: Bool
    let eventColors: [Color]

    @State private var hovered = false

    var body: some View {
        VStack(spacing: 1) {
            Text("\(Calendar.current.component(.day, from: date))")
                .font(.system(size: 13, weight: isToday || isSelected ? .semibold : .regular))
                .foregroundStyle(isCurrentMonth ? Color.white : Color.gray.opacity(0.5))
                .frame(width: 28, height: 28)
                .background(
                    RoundedRectangle(cornerRadius: 5)
                        .fill(fill)
                        .overlay(
                            RoundedRectangle(cornerRadius: 5)
                                .strokeBorder(isSelected ? Color.white.opacity(isToday ? 0.9 : 0.4) : .clear, lineWidth: 1.5)
                        )
                )

            HStack(spacing: 2) {
                ForEach(Array(eventColors.enumerated()), id: \.offset) { _, color in
                    Circle()
                        .fill(color)
                        .frame(width: 3, height: 3)
                }
            }
            .frame(height: 3)
        }
        .frame(maxWidth: .infinity)
        .frame(height: 34)
        .contentShape(Rectangle())
        .onHover { hovered = $0 }
    }

    private var fill: Color {
        if isToday {
            return Theme.today
        }
        if isSelected {
            return .white.opacity(0.15)
        }
        return hovered ? .white.opacity(0.08) : .clear
    }
}

// MARK: - Expanded day cell

struct ExpandedDayCell: View {
    let date: Date
    let isToday: Bool
    let isCurrentMonth: Bool
    let isSelected: Bool
    let events: [EKEvent]
    let now: Date
    let height: CGFloat
    let onEventTapped: (EKEvent) -> Void

    @State private var hovered = false

    /// As many titles as fit; with more, the last line becomes "+N more".
    private var visibleEvents: [EKEvent] {
        let lines = height >= 85 ? 4 : 3
        return events.count <= lines ? events : Array(events.prefix(lines - 1))
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text("\(Calendar.current.component(.day, from: date))")
                .font(.system(size: 12, weight: isToday ? .bold : .medium))
                .foregroundStyle(isCurrentMonth ? Color.white : Color.gray.opacity(0.5))
                .frame(minWidth: 20, minHeight: 20)
                .background(Circle().fill(isToday ? Theme.today : .clear))

            ForEach(visibleEvents, id: \.occurrenceID) { event in
                Button(action: { onEventTapped(event) }) {
                    chip(for: event)
                }
                .buttonStyle(.plain)
                .help(event.displayTitle)
            }

            if events.count > visibleEvents.count {
                Text("+\(events.count - visibleEvents.count) more")
                    .font(.system(size: 9, weight: .medium))
                    .foregroundStyle(.gray)
                    .padding(.leading, 3)
            }

            Spacer(minLength: 0)
        }
        .padding(4)
        .frame(maxWidth: .infinity, alignment: .leading)
        .frame(height: height, alignment: .top)
        .opacity(isCurrentMonth ? 1 : 0.55)
        .background(
            RoundedRectangle(cornerRadius: 6)
                .fill(Color.white.opacity(isSelected ? 0.13 : (hovered ? 0.08 : 0.03)))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 6)
                .strokeBorder(isSelected ? Color.white.opacity(0.4) : .clear, lineWidth: 1.5)
        )
        .contentShape(Rectangle())
        .onHover { hovered = $0 }
    }

    @ViewBuilder
    private func chip(for event: EKEvent) -> some View {
        let ended = event.hasEnded(at: now)
        if event.isAllDay {
            Text(event.displayTitle)
                .font(.system(size: 10, weight: .medium))
                .foregroundStyle(.white)
                .lineLimit(1)
                .padding(.horizontal, 4)
                .frame(maxWidth: .infinity, minHeight: 13, alignment: .leading)
                .background(RoundedRectangle(cornerRadius: 3).fill(event.tint.opacity(0.75)))
                .opacity(ended ? 0.5 : 1)
        } else {
            HStack(spacing: 3) {
                RoundedRectangle(cornerRadius: 1)
                    .fill(event.tint)
                    .frame(width: 2.5, height: 10)
                Text(event.displayTitle)
                    .font(.system(size: 10))
                    .foregroundStyle(.white.opacity(0.9))
                    .lineLimit(1)
            }
            .frame(maxWidth: .infinity, minHeight: 13, alignment: .leading)
            .padding(.leading, 1)
            .contentShape(Rectangle())
            .opacity(ended ? 0.5 : 1)
        }
    }
}
