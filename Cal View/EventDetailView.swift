//
//  EventDetailView.swift
//  Cal View
//
//  Created by Curtis Netterville on 11/20/25.
//

import SwiftUI
import AppKit
import EventKit

/// Read-only view of one event, shown in the side panel.
struct EventDetailView: View {
    let event: EKEvent
    @ObservedObject var viewModel: CalendarViewModel

    private let calendar = Calendar.current

    var body: some View {
        VStack(spacing: 0) {
            PanelHeader(title: "Event", onBack: { viewModel.screen = .main }) {
                Button(action: { event.showInCalendarApp() }) {
                    Image(systemName: "arrow.up.forward.app")
                        .font(.system(size: 14))
                        .foregroundStyle(.blue)
                }
                .buttonStyle(.plain)
                .help("Show in Calendar")
                .accessibilityLabel("Show in Calendar")
            }

            ThemedDivider()

            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    titleSection

                    if let link = MeetingLink.url(for: event) {
                        joinSection(link: link)
                    }

                    ThemedDivider()
                    timeSection

                    if let location = event.location, !location.isEmpty {
                        ThemedDivider()
                        locationSection(location: location)
                    }

                    if let url = event.url, !url.absoluteString.isEmpty {
                        ThemedDivider()
                        urlSection(url: url)
                    }

                    if let attendees = event.attendees, !attendees.isEmpty {
                        ThemedDivider()
                        attendeesSection(attendees: attendees)
                    }

                    if let notes = event.notes, !notes.isEmpty {
                        ThemedDivider()
                        notesSection(notes: notes)
                    }
                }
                .padding(16)
            }

            actionBar
        }
    }

    // MARK: - Sections

    private var titleSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(event.displayTitle)
                .font(.system(size: 20, weight: .bold))
                .foregroundStyle(.white)
                .textSelection(.enabled)
                .frame(maxWidth: .infinity, alignment: .leading)

            HStack(spacing: 6) {
                Circle()
                    .fill(event.tint)
                    .frame(width: 10, height: 10)

                Text(event.calendar?.title ?? "Calendar")
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(.gray)

                if !event.isEditable {
                    Label("Read-only", systemImage: "lock.fill")
                        .font(.system(size: 11))
                        .foregroundStyle(.gray)
                        .labelStyle(.titleAndIcon)
                        .padding(.leading, 4)
                }
            }
        }
    }

    private func joinSection(link: URL) -> some View {
        Button(action: { NSWorkspace.shared.open(link) }) {
            HStack(spacing: 6) {
                Image(systemName: "video.fill")
                    .font(.system(size: 13))
                Text("Join Meeting")
                    .font(.system(size: 14, weight: .semibold))
            }
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 9)
            .background(RoundedRectangle(cornerRadius: 8).fill(Color.green.opacity(0.8)))
        }
        .buttonStyle(.plain)
        .help(link.host() ?? link.absoluteString)
    }

    private var timeSection: some View {
        IconRow(icon: "clock.fill", color: .blue) {
            VStack(alignment: .leading, spacing: 4) {
                ForEach(Array(timeLines.enumerated()), id: \.offset) { index, line in
                    Text(line)
                        .font(.system(size: index == 0 ? 14 : 13, weight: index == 0 ? .medium : .regular))
                        .foregroundStyle(index == 0 ? Color.white : Color.gray)
                }

                Text(statusText)
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(event.isInProgress(at: viewModel.now) ? .green : .blue)

                if event.hasForeignTimeZone, let zone = event.timeZone {
                    Label("\(zoneTimeRange(in: zone)) \(zone.abbreviation(for: event.startDate) ?? zone.identifier)", systemImage: "globe")
                        .font(.system(size: 12))
                        .foregroundStyle(.green)
                        .labelStyle(.titleAndIcon)
                }

                if event.hasRecurrenceRules {
                    Label(recurrenceDescription, systemImage: "repeat")
                        .font(.system(size: 12))
                        .foregroundStyle(.purple)
                        .labelStyle(.titleAndIcon)
                }

                if let alarmText {
                    Label(alarmText, systemImage: "bell.fill")
                        .font(.system(size: 12))
                        .foregroundStyle(.orange)
                        .labelStyle(.titleAndIcon)
                }
            }
        }
    }

    private func locationSection(location: String) -> some View {
        IconRow(icon: "location.fill", color: .red) {
            VStack(alignment: .leading, spacing: 4) {
                Text(location)
                    .font(.system(size: 14, weight: .medium))
                    .foregroundStyle(.white)
                    .textSelection(.enabled)

                // "Microsoft Teams Meeting" or a call link is not a place
                if !isVirtual(location: location) {
                    Button("Open in Maps") { openInMaps(location: location) }
                        .buttonStyle(.plain)
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(.blue)
                }
            }
        }
    }

    private func urlSection(url: URL) -> some View {
        IconRow(icon: "link", color: .green) {
            Button(action: { NSWorkspace.shared.open(url) }) {
                Text(url.absoluteString)
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(.blue)
                    .lineLimit(2)
                    .multilineTextAlignment(.leading)
            }
            .buttonStyle(.plain)
            .help("Open link")
        }
    }

    private func notesSection(notes: String) -> some View {
        IconRow(icon: "note.text", color: .orange) {
            Text(notes)
                .font(.system(size: 13))
                .foregroundStyle(.white.opacity(0.75))
                .textSelection(.enabled)
        }
    }

    private func attendeesSection(attendees: [EKParticipant]) -> some View {
        IconRow(icon: "person.2.fill", color: .purple) {
            VStack(alignment: .leading, spacing: 6) {
                Text("\(attendees.count) \(attendees.count == 1 ? "Attendee" : "Attendees")")
                    .font(.system(size: 14, weight: .medium))
                    .foregroundStyle(.white)

                ForEach(Array(attendees.enumerated()), id: \.offset) { _, attendee in
                    HStack(spacing: 6) {
                        Circle()
                            .fill(statusColor(for: attendee))
                            .frame(width: 7, height: 7)

                        Text(attendeeName(attendee))
                            .font(.system(size: 13))
                            .foregroundStyle(.white.opacity(0.85))
                            .lineLimit(1)
                    }
                    .help(statusName(for: attendee))
                }
            }
        }
    }

    private var actionBar: some View {
        Group {
            if event.isEditable {
                HStack(spacing: 10) {
                    Button(action: { viewModel.requestDelete(event) }) {
                        Label("Delete", systemImage: "trash")
                            .font(.system(size: 13, weight: .medium))
                            .foregroundStyle(.red)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 9)
                            .background(RoundedRectangle(cornerRadius: 8).fill(Color.red.opacity(0.1)))
                            .overlay(RoundedRectangle(cornerRadius: 8).strokeBorder(Color.red.opacity(0.3), lineWidth: 1))
                    }
                    .buttonStyle(.plain)

                    Button(action: { viewModel.screen = .edit(event) }) {
                        Label("Edit", systemImage: "pencil")
                            .font(.system(size: 13, weight: .medium))
                            .foregroundStyle(.white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 9)
                            .background(RoundedRectangle(cornerRadius: 8).fill(Color.blue))
                    }
                    .buttonStyle(.plain)
                    .keyboardShortcut(.defaultAction)
                }
                .padding(12)
                .background(Color.black.opacity(0.3))
            }
        }
    }

    // MARK: - Text

    /// First line is the headline (time range or "All Day"), the rest the date(s).
    private var timeLines: [String] {
        let start: Date = event.startDate
        let end: Date = event.endDate
        let lastMoment = end > start ? end.addingTimeInterval(-1) : start
        let sameDay = calendar.isDate(start, inSameDayAs: lastMoment)
        let fullDate = Date.FormatStyle(date: .complete, time: .omitted)
        let shortDate = Date.FormatStyle.dateTime.weekday(.abbreviated).month(.abbreviated).day()

        if event.isAllDay {
            if sameDay {
                return ["All Day", start.formatted(fullDate)]
            }
            return ["All Day", "\(start.formatted(shortDate)) – \(lastMoment.formatted(shortDate.year()))"]
        }
        if sameDay {
            return ["\(TimeText.time(start)) – \(TimeText.time(end))", start.formatted(fullDate)]
        }
        return [
            "\(start.formatted(shortDate)), \(TimeText.time(start))",
            "to \(end.formatted(shortDate)), \(TimeText.time(end))"
        ]
    }

    private var statusText: String {
        let now = viewModel.now
        if event.isInProgress(at: now) {
            return "Now · ends \(TimeText.until(event.endDate, from: now))"
        }
        if event.hasEnded(at: now) {
            return "Ended"
        }
        if event.isAllDay {
            return TimeText.relativeDay(event.startDate, today: now)
        }
        let length = TimeText.duration(event.endDate.timeIntervalSince(event.startDate))
        return "\(TimeText.until(event.startDate, from: now).capitalizedFirst) · \(length) long"
    }

    private func zoneTimeRange(in zone: TimeZone) -> String {
        var style = Date.FormatStyle(date: .omitted, time: .shortened)
        style.timeZone = zone
        return "\(event.startDate.formatted(style)) – \(event.endDate.formatted(style))"
    }

    private var alarmText: String? {
        guard let alarm = event.alarms?.first else { return nil }
        if alarm.absoluteDate != nil {
            return "Alert set"
        }
        let option = AlertOption(offset: alarm.relativeOffset)
        if option == .custom {
            let before = TimeText.duration(abs(alarm.relativeOffset))
            return alarm.relativeOffset <= 0 ? "Alert \(before) before" : "Alert \(before) after"
        }
        return "Alert \(option.label.lowercased())"
    }

    private var recurrenceDescription: String {
        guard let rule = event.recurrenceRules?.first else { return "Repeats" }

        let unit: String
        switch rule.frequency {
        case .daily: unit = "day"
        case .weekly: unit = "week"
        case .monthly: unit = "month"
        case .yearly: unit = "year"
        @unknown default: return "Repeats"
        }

        var text = rule.interval > 1 ? "Repeats every \(rule.interval) \(unit)s" : "Repeats every \(unit)"
        if rule.frequency == .weekly, let days = rule.daysOfTheWeek, days.count > 1 {
            let numbers = days.map(\.dayOfTheWeek.rawValue).sorted()
            if numbers == [2, 3, 4, 5, 6], rule.interval == 1 {
                text = "Repeats every weekday"
            } else {
                let symbols = calendar.shortWeekdaySymbols
                text += " on " + numbers.compactMap { symbols.indices.contains($0 - 1) ? symbols[$0 - 1] : nil }
                    .joined(separator: ", ")
            }
        }
        if let endDate = rule.recurrenceEnd?.endDate {
            text += " until \(endDate.formatted(date: .abbreviated, time: .omitted))"
        } else if let count = rule.recurrenceEnd?.occurrenceCount, count > 0 {
            text += ", \(count) times"
        }
        return text
    }

    private func attendeeName(_ attendee: EKParticipant) -> String {
        if let name = attendee.name, !name.isEmpty {
            return name
        }
        return attendee.url.absoluteString.replacingOccurrences(of: "mailto:", with: "")
    }

    private func statusColor(for attendee: EKParticipant) -> Color {
        switch attendee.participantStatus {
        case .accepted: return .green
        case .declined: return .red
        case .tentative: return .orange
        default: return .gray
        }
    }

    private func statusName(for attendee: EKParticipant) -> String {
        switch attendee.participantStatus {
        case .accepted: return "Accepted"
        case .declined: return "Declined"
        case .tentative: return "Maybe"
        case .pending: return "No reply yet"
        default: return "Unknown"
        }
    }

    private func isVirtual(location: String) -> Bool {
        let text = location.lowercased()
        return ["teams meeting", "microsoft teams", "zoom", "webex", "google meet", "facetime", "http://", "https://"]
            .contains { text.contains($0) }
    }

    private func openInMaps(location: String) {
        var components = URLComponents(string: "https://maps.apple.com/")
        components?.queryItems = [URLQueryItem(name: "q", value: location)]
        if let url = components?.url {
            NSWorkspace.shared.open(url)
        }
    }
}

private extension String {
    var capitalizedFirst: String {
        prefix(1).uppercased() + dropFirst()
    }
}
