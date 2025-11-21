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
    private let columns = Array(repeating: GridItem(.flexible(), spacing: 4), count: 7)
    
    var body: some View {
        VStack(spacing: 12) {
            // Month and Year Header
            Text(monthYearString)
                .font(.system(size: 22, weight: .semibold))
                .foregroundColor(.white)
            
            // Day of week headers
            HStack(spacing: 4) {
                ForEach(weekdaySymbols, id: \.self) { symbol in
                    Text(symbol)
                        .font(.system(size: 14, weight: .medium))
                        .foregroundColor(.gray)
                        .frame(maxWidth: .infinity)
                }
            }
            
            // Days grid
            LazyVGrid(columns: columns, spacing: 4) {
                ForEach(daysInMonth, id: \.self) { date in
                    DayCell(
                        date: date,
                        isToday: calendar.isDate(date, inSameDayAs: today),
                        isCurrentMonth: calendar.isDate(date, equalTo: month, toGranularity: .month),
                        hasEvents: viewModel.hasEvents(on: date)
                    )
                }
            }
        }
        .padding(.vertical, 12)
        .padding(.horizontal, 16)
    }
    
    private var monthYearString: String {
        let formatter = DateFormatter()
        formatter.dateFormat = "MMMM, yyyy"
        return formatter.string(from: month)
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
    
    private let calendar = Calendar.current
    
    var body: some View {
        VStack(spacing: 2) {
            Text("\(calendar.component(.day, from: date))")
                .font(.system(size: 15, weight: isToday ? .semibold : .regular))
                .foregroundColor(textColor)
                .frame(width: 32, height: 32)
                .background(
                    RoundedRectangle(cornerRadius: 6)
                        .fill(backgroundColor)
                )
            
            if hasEvents && isCurrentMonth {
                Circle()
                    .fill(Color.white.opacity(0.5))
                    .frame(width: 3, height: 3)
            }
        }
        .frame(height: 38)
    }
    
    private var textColor: Color {
        if !isCurrentMonth {
            return .gray.opacity(0.5)
        }
        return .white
    }
    
    private var backgroundColor: Color {
        if isToday {
            return .green
        }
        return .clear
    }
}
