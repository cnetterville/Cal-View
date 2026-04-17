//
//  MonthView.swift
//  Cal View
//
//  Created by Curtis Netterville on 11/20/25.
//

import SwiftUI

struct MonthView: View {
    let month: Date
    let today: Date
    @ObservedObject var viewModel: CalendarViewModel
    
    private let calendar = Calendar.current
    private let columns = Array(repeating: GridItem(.flexible(), spacing: 3), count: 7)
    
    var body: some View {
        VStack(spacing: 8) {
            // Month and Year Header
            Text(monthYearString)
                .font(.system(size: 18, weight: .semibold))
                .foregroundColor(.white)
            
            // Day of week headers
            HStack(spacing: 3) {
                ForEach(weekdaySymbols, id: \.self) { symbol in
                    Text(symbol)
                        .font(.system(size: 11, weight: .medium))
                        .foregroundColor(.gray)
                        .frame(maxWidth: .infinity)
                }
            }
            
            // Days grid
            LazyVGrid(columns: columns, spacing: 3) {
                ForEach(daysInMonth, id: \.self) { date in
                    DayCell(
                        date: date,
                        isToday: calendar.isDate(date, inSameDayAs: today),
                        isCurrentMonth: calendar.isDate(date, equalTo: month, toGranularity: .month),
                        hasEvents: viewModel.hasEvents(on: date),
                        isSelected: calendar.isDate(date, inSameDayAs: viewModel.selectedDate),
                        eventColors: viewModel.getEventColors(for: date)
                    )
                    .onTapGesture {
                        viewModel.selectedDate = date
                    }
                }
            }
        }
        .padding(.vertical, 8)
        .padding(.horizontal, 12)
    }
    
    private static let monthYearFormatter: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "MMMM, yyyy"
        return f
    }()

    private var monthYearString: String {
        Self.monthYearFormatter.string(from: month)
    }
    
    private var weekdaySymbols: [String] {
        let symbols = calendar.veryShortWeekdaySymbols
        // Reorder to start with Sunday
        var ordered = symbols
        if calendar.firstWeekday == 2 { // Monday first
            ordered = Array(symbols.dropFirst()) + [symbols.first!]
            ordered = [symbols.last!] + Array(symbols.dropLast())
        }
        return ordered.map { $0.uppercased() }
    }
    
    private var daysInMonth: [Date] {
        guard let monthInterval = calendar.dateInterval(of: .month, for: month),
              let monthFirstWeek = calendar.dateInterval(of: .weekOfMonth, for: monthInterval.start) else {
            return []
        }
        
        var days: [Date] = []
        var currentDate = monthFirstWeek.start
        
        // Generate 6 weeks worth of dates to cover all possible month layouts
        for _ in 0..<42 {
            days.append(currentDate)
            currentDate = calendar.date(byAdding: .day, value: 1, to: currentDate)!
        }
        
        return days
    }
}

struct DayCell: View {
    let date: Date
    let isToday: Bool
    let isCurrentMonth: Bool
    let hasEvents: Bool
    let isSelected: Bool
    let eventColors: [Color]
    
    private let calendar = Calendar.current
    
    var body: some View {
        VStack(spacing: 1) {
            Text("\(calendar.component(.day, from: date))")
                .font(.system(size: 13, weight: isToday || isSelected ? .semibold : .regular))
                .foregroundColor(textColor)
                .frame(width: 28, height: 28)
                .background(
                    RoundedRectangle(cornerRadius: 5)
                        .fill(backgroundColor)
                        .overlay(
                            RoundedRectangle(cornerRadius: 5)
                                .strokeBorder(borderColor, lineWidth: 1.5)
                        )
                )
            
            if hasEvents && isCurrentMonth && !eventColors.isEmpty {
                HStack(spacing: 2) {
                    ForEach(0..<min(eventColors.count, 3), id: \.self) { index in
                        Circle()
                            .fill(eventColors[index])
                            .frame(width: 3, height: 3)
                    }
                }
                .frame(height: 3)
            } else {
                Spacer()
                    .frame(height: 3)
            }
        }
        .frame(height: 32)
        .contentShape(Rectangle())
    }
    
    private var textColor: Color {
        if !isCurrentMonth {
            return .gray.opacity(0.5)
        }
        if isToday {
            return .white
        }
        return .white
    }
    
    private var backgroundColor: Color {
        if isSelected && !isToday {
            return .white.opacity(0.15)
        }
        if isToday {
            return .green
        }
        return .clear
    }
    
    private var borderColor: Color {
        if isSelected && !isToday {
            return .white.opacity(0.4)
        }
        return .clear
    }
}
