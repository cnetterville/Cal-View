//
//  EventListView.swift
//  Cal View
//
//  Created by Curtis Netterville on 11/20/25.
//

import SwiftUI
import AppKit
import EventKit

/// The side panel's home screen: toolbar, next-event banner, the selected
/// day's events and what is coming up after it (or search results).
struct EventListView: View {
    @ObservedObject var viewModel: CalendarViewModel
    @ObservedObject private var settings = AppSettings.shared
    @State private var searchText = ""
    @State private var refreshRotation: Double = 0
    @FocusState private var searchFocused: Bool

    private let calendar = Calendar.current

    private var isSearching: Bool { viewModel.isSearching }
    private var hasQuery: Bool { !searchText.trimmingCharacters(in: .whitespaces).isEmpty }

    var body: some View {
        VStack(spacing: 0) {
            toolbar

            if isSearching {
                searchBar
            } else if calendar.isDate(viewModel.selectedDate, inSameDayAs: viewModel.now),
                      let next = viewModel.nextUpcomingEvent {
                nextEventBanner(event: next)
            }

            title

            calendarFilterButton

            ThemedDivider()

            ScrollView {
                LazyVStack(alignment: .leading, spacing: 8) {
                    if isSearching {
                        searchResults
                    } else {
                        dayEvents
                        upcoming
                    }
                }
                .padding(12)
            }
        }
        .onChange(of: viewModel.isSearching) { _, searching in
            if searching {
                searchFocused = true
            } else {
                searchText = ""
            }
        }
    }

    // MARK: - Toolbar

    private var toolbar: some View {
        HStack(spacing: 8) {
            Button(action: { viewModel.startCreatingEvent() }) {
                HStack(spacing: 4) {
                    Image(systemName: "plus")
                        .font(.system(size: 12, weight: .semibold))
                    Text("New")
                        .font(.system(size: 12, weight: .medium))
                }
                .foregroundStyle(.white)
                .padding(.horizontal, 10)
                .frame(height: 26)
                .background(RoundedRectangle(cornerRadius: 6).fill(Color.blue))
            }
            .buttonStyle(.plain)
            .help("New event on the selected day (N)")
            .disabled(viewModel.writableCalendars.isEmpty)

            Button(action: {
                withAnimation(.linear(duration: 0.5)) {
                    refreshRotation += 360
                }
                viewModel.refreshEvents()
            }) {
                Image(systemName: "arrow.clockwise")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(.white.opacity(0.7))
                    .rotationEffect(.degrees(refreshRotation))
                    .frame(width: 26, height: 26)
                    .background(Circle().fill(Color.white.opacity(0.07)))
                    .contentShape(Circle())
            }
            .buttonStyle(.plain)
            .help("Refresh (⌘R) — updated \(TimeText.time(viewModel.lastRefreshDate))")
            .accessibilityLabel("Refresh")

            Spacer()

            CircleIconButton(systemName: "magnifyingglass", active: isSearching, help: "Search events (⌘F)") {
                withAnimation(.easeInOut(duration: 0.15)) {
                    viewModel.isSearching.toggle()
                }
            }

            CircleIconButton(systemName: "gearshape", help: "Settings (⌘,)") {
                viewModel.screen = .settings
            }
        }
        .padding(.horizontal, 12)
        .padding(.top, 12)
        .padding(.bottom, 10)
    }

    private var searchBar: some View {
        HStack(spacing: 8) {
            Image(systemName: "magnifyingglass")
                .foregroundStyle(.secondary)
                .font(.system(size: 13))

            TextField("Search title, location, notes", text: $searchText)
                .textFieldStyle(.plain)
                .font(.system(size: 13))
                .focused($searchFocused)
                .onExitCommand { viewModel.isSearching = false }

            if !searchText.isEmpty {
                Button(action: { searchText = "" }) {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundStyle(.secondary)
                        .font(.system(size: 13))
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Clear search")
            }

            Button("Cancel") {
                viewModel.isSearching = false
            }
            .buttonStyle(.plain)
            .font(.system(size: 13))
            .foregroundStyle(.blue)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 7)
        .background(RoundedRectangle(cornerRadius: 8).fill(Color.white.opacity(0.08)))
        .overlay(RoundedRectangle(cornerRadius: 8).strokeBorder(Color.blue.opacity(0.5), lineWidth: 1.5))
        .padding(.horizontal, 12)
        .padding(.bottom, 10)
        .onAppear { searchFocused = true }
    }

    // MARK: - Header

    private func nextEventBanner(event: EKEvent) -> some View {
        HStack(spacing: 10) {
            Button(action: { viewModel.showDetail(for: event) }) {
                HStack(spacing: 10) {
                    RoundedRectangle(cornerRadius: 3)
                        .fill(event.tint)
                        .frame(width: 5, height: 44)

                    VStack(alignment: .leading, spacing: 2) {
                        Text("NEXT EVENT")
                            .font(.system(size: 9, weight: .bold))
                            .foregroundStyle(.blue)
                            .tracking(0.5)

                        Text(event.displayTitle)
                            .font(.system(size: 15, weight: .semibold))
                            .foregroundStyle(.white)
                            .lineLimit(1)

                        Text("\(TimeText.until(event.startDate, from: viewModel.now)) · \(nextEventWhen(event))")
                            .font(.system(size: 12, weight: .medium))
                            .foregroundStyle(.blue.opacity(0.95))
                            .lineLimit(1)
                    }

                    Spacer(minLength: 0)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)

            if let link = MeetingLink.url(for: event) {
                JoinButton(url: link)
            } else {
                Image(systemName: "chevron.right")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(.blue.opacity(0.6))
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .background(
            RoundedRectangle(cornerRadius: 10)
                .fill(LinearGradient(
                    colors: [Color.blue.opacity(0.25), Color.blue.opacity(0.15)],
                    startPoint: .leading,
                    endPoint: .trailing
                ))
        )
        .overlay(RoundedRectangle(cornerRadius: 10).strokeBorder(Color.blue.opacity(0.5), lineWidth: 1.5))
        .padding(.horizontal, 12)
        .padding(.bottom, 10)
    }

    private func nextEventWhen(_ event: EKEvent) -> String {
        let time = TimeText.time(event.startDate)
        if calendar.isDate(event.startDate, inSameDayAs: viewModel.now) {
            return time
        }
        return "\(TimeText.relativeDay(event.startDate, today: viewModel.now)) \(time)"
    }

    private var title: some View {
        VStack(spacing: 3) {
            Text(isSearching ? "Search" : viewModel.selectedDate.formatted(.dateTime.weekday(.wide).month(.wide).day()))
                .font(.system(size: 18, weight: .semibold))
                .foregroundStyle(.white)

            Text(subtitle)
                .font(.system(size: 13))
                .foregroundStyle(.gray)
        }
        .frame(maxWidth: .infinity)
        .padding(.bottom, 10)
    }

    private var subtitle: String {
        if isSearching {
            let count = searchResultEvents.count
            if hasQuery {
                return "\(count) \(count == 1 ? "match" : "matches") in the loaded months"
            }
            return "\(count) upcoming \(count == 1 ? "event" : "events")"
        }
        let count = selectedDayEvents.count
        let countText = count == 0 ? "No events" : "\(count) \(count == 1 ? "event" : "events")"
        let days = calendar.dateComponents(
            [.day],
            from: calendar.startOfDay(for: viewModel.now),
            to: calendar.startOfDay(for: viewModel.selectedDate)
        ).day ?? 0
        switch days {
        case 0: return "Today · \(countText)"
        case 1: return "Tomorrow · \(countText)"
        case -1: return "Yesterday · \(countText)"
        default: return countText
        }
    }

    private var calendarFilterButton: some View {
        Button(action: { viewModel.screen = .calendars }) {
            HStack(spacing: 10) {
                HStack(spacing: 4) {
                    ForEach(shownCalendars.prefix(5), id: \.calendarIdentifier) { item in
                        Circle()
                            .fill(item.tint)
                            .frame(width: 9, height: 9)
                    }
                }

                Text(calendarSummary)
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(.white)

                Spacer()

                Image(systemName: "chevron.right")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(.gray)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 9)
            .card()
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .help("Choose which calendars are shown")
        .padding(.horizontal, 12)
        .padding(.bottom, 10)
    }

    private var shownCalendars: [EKCalendar] {
        viewModel.availableCalendars.filter { viewModel.isSelected($0) }
    }

    private var calendarSummary: String {
        let shown = viewModel.selectedCalendarCount
        let total = viewModel.availableCalendars.count
        if shown == total {
            return total == 1 ? "1 Calendar" : "All \(total) Calendars"
        }
        return "\(shown) of \(total) Calendars"
    }

    // MARK: - Lists

    private var selectedDayEvents: [EKEvent] {
        viewModel.events(on: viewModel.selectedDate)
    }

    private var searchResultEvents: [EKEvent] {
        let query = searchText.trimmingCharacters(in: .whitespaces)
        guard !query.isEmpty else {
            // Search is open but empty: everything from now on
            return viewModel.events.filter { $0.endDate >= viewModel.now }
        }
        return viewModel.events.filter { event in
            (event.title?.localizedCaseInsensitiveContains(query) ?? false)
                || (event.location?.localizedCaseInsensitiveContains(query) ?? false)
                || (event.notes?.localizedCaseInsensitiveContains(query) ?? false)
        }
    }

    @ViewBuilder
    private var dayEvents: some View {
        let dayEvents = selectedDayEvents
        if dayEvents.isEmpty {
            emptyState(
                icon: "calendar.badge.clock",
                title: "No Events",
                message: viewModel.selectedCalendarCount == 0
                    ? "No calendars are switched on"
                    : "Nothing scheduled for this day"
            )
        } else {
            ForEach(dayEvents, id: \.occurrenceID) { event in
                EventCard(event: event, day: viewModel.selectedDate, viewModel: viewModel)
            }
        }
    }

    @ViewBuilder
    private var upcoming: some View {
        if settings.showUpcoming {
            let later = viewModel.events(after: viewModel.selectedDate, limit: 5)
            if !later.isEmpty {
                Text("COMING UP")
                    .font(.system(size: 10, weight: .bold))
                    .foregroundStyle(.gray)
                    .tracking(0.5)
                    .padding(.top, 8)
                    .padding(.leading, 2)

                ForEach(later, id: \.occurrenceID) { event in
                    EventCard(event: event, day: nil, viewModel: viewModel)
                        .id("upcoming|\(event.occurrenceID)")
                }
            }
        }
    }

    @ViewBuilder
    private var searchResults: some View {
        let results = searchResultEvents
        if results.isEmpty {
            emptyState(
                icon: "magnifyingglass",
                title: "No Results",
                message: hasQuery ? "No events match “\(searchText)”" : "No upcoming events"
            )
        } else {
            // Long result lists stay quick: the stack is lazy. The explicit id
            // keeps a row from being reused from the day list, which shows
            // the same event without its date.
            ForEach(results, id: \.occurrenceID) { event in
                EventCard(event: event, day: nil, viewModel: viewModel)
                    .id("search|\(event.occurrenceID)")
            }
        }
    }

    private func emptyState(icon: String, title: String, message: String) -> some View {
        VStack(spacing: 8) {
            Image(systemName: icon)
                .font(.system(size: 36))
                .foregroundStyle(.gray.opacity(0.5))

            Text(title)
                .font(.system(size: 16, weight: .medium))
                .foregroundStyle(.white.opacity(0.7))

            Text(message)
                .font(.system(size: 13))
                .foregroundStyle(.gray)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 24)
    }
}

// MARK: - Join button

struct JoinButton: View {
    let url: URL
    var compact: Bool = false

    var body: some View {
        Button(action: { NSWorkspace.shared.open(url) }) {
            HStack(spacing: 4) {
                Image(systemName: "video.fill")
                    .font(.system(size: compact ? 10 : 11))
                if !compact {
                    Text("Join")
                        .font(.system(size: 12, weight: .semibold))
                }
            }
            .foregroundStyle(.white)
            .padding(.horizontal, compact ? 7 : 10)
            .frame(height: compact ? 22 : 26)
            .background(Capsule().fill(Color.green.opacity(0.85)))
        }
        .buttonStyle(.plain)
        .help("Join the meeting (\(url.host() ?? "link"))")
        .accessibilityLabel("Join meeting")
    }
}

// MARK: - Event card

struct EventCard: View {
    let event: EKEvent
    /// The day this card is listed under; nil in search and "Coming Up",
    /// where the card shows its own date instead.
    let day: Date?
    @ObservedObject var viewModel: CalendarViewModel

    @State private var hovered = false
    private let calendar = Calendar.current

    var body: some View {
        let now = viewModel.now
        let ended = event.hasEnded(at: now)

        HStack(alignment: .center, spacing: 10) {
            Button(action: { viewModel.showDetail(for: event) }) {
                HStack(alignment: .center, spacing: 10) {
                    VStack(alignment: .leading, spacing: 1) {
                        Text(timeText)
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundStyle(.white)

                        if event.isInProgress(at: now) {
                            Text("Now")
                                .font(.system(size: 10, weight: .bold))
                                .foregroundStyle(.green)
                        } else if let secondary = secondaryTimeText {
                            Text(secondary)
                                .font(.system(size: 11))
                                .foregroundStyle(.gray)
                        }
                    }
                    .frame(width: 66, alignment: .leading)

                    RoundedRectangle(cornerRadius: 2)
                        .fill(event.tint)
                        .frame(width: 3)
                        .frame(minHeight: 32)

                    VStack(alignment: .leading, spacing: 2) {
                        Text(event.displayTitle)
                            .font(.system(size: 14, weight: .medium))
                            .foregroundStyle(.white)
                            .lineLimit(2)
                            .multilineTextAlignment(.leading)

                        if day == nil {
                            Text(TimeText.relativeDay(event.startDate, today: now))
                                .font(.system(size: 12, weight: .medium))
                                .foregroundStyle(.blue)
                        }

                        if event.hasForeignTimeZone, let zone = event.timeZone {
                            Label {
                                Text("\(zoneTime(in: zone)) \(zone.abbreviation(for: event.startDate) ?? zone.identifier)")
                            } icon: {
                                Image(systemName: "globe")
                            }
                            .font(.system(size: 11))
                            .foregroundStyle(.green)
                            .labelStyle(.titleAndIcon)
                        }

                        if let location = event.location, !location.isEmpty {
                            Label {
                                Text(location).lineLimit(1)
                            } icon: {
                                Image(systemName: "location.fill")
                            }
                            .font(.system(size: 12))
                            .foregroundStyle(.gray)
                            .labelStyle(.titleAndIcon)
                        }
                    }

                    Spacer(minLength: 0)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)

            if !ended, let link = MeetingLink.url(for: event) {
                JoinButton(url: link, compact: true)
            }
        }
        .padding(8)
        .fixedSize(horizontal: false, vertical: true)
        .card(hovered: hovered)
        .opacity(ended ? 0.55 : 1)
        .onHover { hovered = $0 }
        .contextMenu { menu }
    }

    @ViewBuilder
    private var menu: some View {
        Button("Show Details") { viewModel.showDetail(for: event) }
        if event.isEditable {
            Button("Edit…") { viewModel.screen = .edit(event) }
        }
        if let link = MeetingLink.url(for: event) {
            Button("Join Meeting") { NSWorkspace.shared.open(link) }
        }
        Divider()
        Button("Copy Title") {
            NSPasteboard.general.clearContents()
            NSPasteboard.general.setString(event.displayTitle, forType: .string)
        }
        Button("Show in Calendar") { event.showInCalendarApp() }
        if event.isEditable {
            Divider()
            Button("Delete…", role: .destructive) { viewModel.requestDelete(event) }
        }
    }

    private var startsOnListedDay: Bool {
        guard let day else { return true }
        return calendar.isDate(event.startDate, inSameDayAs: day)
    }

    private var endsOnListedDay: Bool {
        guard let day else { return true }
        return calendar.isDate(event.endDate.addingTimeInterval(-1), inSameDayAs: day)
    }

    /// Start time; for a multi-day event listed on a later day, when it ends
    /// (or "All Day" when it runs through the whole day).
    private var timeText: String {
        if event.isAllDay {
            return "All Day"
        }
        if startsOnListedDay {
            return TimeText.time(event.startDate)
        }
        return endsOnListedDay ? "Until" : "All Day"
    }

    private var secondaryTimeText: String? {
        if event.isAllDay {
            let days = (calendar.dateComponents([.day], from: event.startDate, to: event.endDate).day ?? 0) + 1
            return days > 1 ? "\(days) days" : nil
        }
        if startsOnListedDay {
            return TimeText.duration(event.endDate.timeIntervalSince(event.startDate))
        }
        return endsOnListedDay ? TimeText.time(event.endDate) : nil
    }

    private func zoneTime(in zone: TimeZone) -> String {
        var style = Date.FormatStyle(date: .omitted, time: .shortened)
        style.timeZone = zone
        return event.startDate.formatted(style)
    }
}

#Preview {
    EventListView(viewModel: CalendarViewModel(sampleData: true))
        .frame(width: 360, height: 600)
        .background(Color.black)
}
