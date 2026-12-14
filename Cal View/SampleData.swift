//
//  SampleData.swift
//  Cal View
//
//  Made-up calendars and events for Xcode previews and UI snapshots, so
//  neither needs calendar access or shows real appointments. Nothing here is
//  ever saved to the event store.
//

import Foundation
import AppKit
import EventKit

enum SampleData {
    private static var cachedCalendars: [EKCalendar] = []
    private static var cachedEvents: [EKEvent] = []

    static func calendars(in store: EKEventStore) -> [EKCalendar] {
        if cachedCalendars.isEmpty {
            let specs: [(String, NSColor)] = [
                ("Home", .systemBlue),
                ("Work", .systemOrange),
                ("Family", .systemGreen),
                ("Travel", .systemPurple),
                ("US Holidays", .systemRed)
            ]
            cachedCalendars = specs.map { title, color in
                let calendar = EKCalendar(for: .event, eventStore: store)
                calendar.title = title
                calendar.cgColor = color.cgColor
                return calendar
            }
        }
        return cachedCalendars
    }

    /// A few weeks of events around today. Built once, so the same objects
    /// come back on every reload.
    static func events(in store: EKEventStore, calendars: [EKCalendar]) -> [EKEvent] {
        guard cachedEvents.isEmpty, calendars.count >= 5 else { return cachedEvents }

        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())
        let (home, work, family, travel, holidays) = (calendars[0], calendars[1], calendars[2], calendars[3], calendars[4])

        func at(_ dayOffset: Int, _ hour: Int, _ minute: Int = 0) -> Date {
            let day = calendar.date(byAdding: .day, value: dayOffset, to: today) ?? today
            return calendar.date(bySettingHour: hour, minute: minute, second: 0, of: day) ?? day
        }

        func timed(_ title: String, _ in: EKCalendar, day: Int, hour: Int, minute: Int = 0, minutes: Int = 60,
                   location: String? = nil, notes: String? = nil) -> EKEvent {
            let event = EKEvent(eventStore: store)
            event.title = title
            event.calendar = `in`
            event.startDate = at(day, hour, minute)
            event.endDate = event.startDate.addingTimeInterval(TimeInterval(minutes * 60))
            event.location = location
            event.notes = notes
            return event
        }

        func allDay(_ title: String, _ in: EKCalendar, day: Int, days: Int = 1) -> EKEvent {
            let event = EKEvent(eventStore: store)
            event.title = title
            event.calendar = `in`
            event.isAllDay = true
            event.startDate = at(day, 0)
            event.endDate = at(day + days, 0).addingTimeInterval(-1)
            return event
        }

        let nowHour = calendar.component(.hour, from: Date())
        var events: [EKEvent] = [
            timed("Morning run", home, day: 0, hour: 6, minute: 30, minutes: 45, location: "Memorial Park"),
            timed("Team standup", work, day: 0, hour: min(nowHour + 1, 23), minutes: 30,
                  notes: "Join: https://teams.microsoft.com/l/meetup-join/sample"),
            timed("Lunch with Sam", family, day: 0, hour: 12, minutes: 75, location: "Local Foods, Rice Village"),
            timed("Design review", work, day: 0, hour: min(nowHour + 3, 23), minutes: 60,
                  location: "https://zoom.us/j/1234567890", notes: "Agenda:\n1. Month grid\n2. Side panel\n3. Open questions"),
            allDay("Trash pickup", home, day: 0),
            timed("Dentist", home, day: 1, hour: 9, minutes: 45, location: "1200 Main St"),
            timed("1:1 with Alex", work, day: 1, hour: 14, minutes: 30),
            timed("Dinner at the Lees", family, day: 2, hour: 18, minute: 30, minutes: 120),
            allDay("Conference", travel, day: 4, days: 3),
            timed("Flight to Denver", travel, day: 4, hour: 7, minute: 15, minutes: 150, location: "IAH Terminal C"),
            timed("Quarterly planning", work, day: 6, hour: 10, minutes: 180),
            timed("Piano recital", family, day: 8, hour: 16, minutes: 90, location: "School auditorium"),
            allDay("Public holiday", holidays, day: 11),
            timed("Car service", home, day: 13, hour: 8, minutes: 60),
            timed("Budget review", work, day: 15, hour: 11, minutes: 60),
            allDay("Family visit", family, day: 18, days: 5),
            timed("Book club", home, day: 21, hour: 19, minutes: 90),
            timed("Yesterday's sync", work, day: -1, hour: 15, minutes: 30),
            timed("Haircut", home, day: -3, hour: 17, minutes: 30),
            timed("Project kickoff", work, day: 33, hour: 9, minutes: 60),
            allDay("Vacation", travel, day: 45, days: 7),
            timed("Annual checkup", home, day: 60, hour: 8, minute: 30, minutes: 45)
        ]

        // A busy day, to show the "+N more" line in the month grid
        for (index, title) in ["Workshop A", "Workshop B", "Workshop C", "Wrap-up"].enumerated() {
            events.append(timed(title, work, day: 9, hour: 9 + index * 2, minutes: 90))
        }

        // An event set in another time zone
        let call = timed("Call with Tokyo office", work, day: 2, hour: 19, minutes: 45)
        call.timeZone = TimeZone(identifier: "Asia/Tokyo")
        events.append(call)

        // A repeating event with an alert
        let weekly = timed("Weekly review", work, day: 3, hour: 15, minutes: 45)
        weekly.addRecurrenceRule(EKRecurrenceRule(recurrenceWith: .weekly, interval: 1, end: nil))
        weekly.addAlarm(EKAlarm(relativeOffset: -900))
        events.append(weekly)

        cachedEvents = events
        return cachedEvents
    }
}
