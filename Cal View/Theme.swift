//
//  Theme.swift
//  Cal View
//
//  Shared colors, small reusable views, and EventKit/date helpers used by
//  every screen, so the look and the formatting live in one place.
//

import SwiftUI
import AppKit
import EventKit

// MARK: - Colors and metrics

enum Theme {
    static let gridWidth: CGFloat = 680
    static let sideWidth: CGFloat = 360

    static let background = Color(nsColor: .controlBackgroundColor).opacity(0.95)
    static let panel = Color.black.opacity(0.6)
    static let card = Color.white.opacity(0.05)
    static let cardHover = Color.white.opacity(0.10)
    static let stroke = Color.white.opacity(0.1)
    static let strokeHover = Color.white.opacity(0.2)
    static let divider = Color.white.opacity(0.15)
    static let today = Color.green
}

// MARK: - Reusable views

struct ThemedDivider: View {
    var body: some View {
        Rectangle()
            .fill(Theme.divider)
            .frame(height: 1)
    }
}

private struct CardBackground: ViewModifier {
    let hovered: Bool
    let radius: CGFloat

    func body(content: Content) -> some View {
        content
            .background(
                RoundedRectangle(cornerRadius: radius)
                    .fill(hovered ? Theme.cardHover : Theme.card)
            )
            .overlay(
                RoundedRectangle(cornerRadius: radius)
                    .strokeBorder(hovered ? Theme.strokeHover : Theme.stroke, lineWidth: 1)
            )
    }
}

extension View {
    /// The translucent rounded card used for rows, fields and list items.
    func card(hovered: Bool = false, radius: CGFloat = 8) -> some View {
        modifier(CardBackground(hovered: hovered, radius: radius))
    }
}

/// Round icon-only toolbar button with a hover state and a tooltip.
struct CircleIconButton: View {
    let systemName: String
    var active: Bool = false
    let help: String
    let action: () -> Void

    @State private var hovered = false

    var body: some View {
        Button(action: action) {
            Image(systemName: systemName)
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(.white.opacity(hovered || active ? 0.95 : 0.7))
                .frame(width: 26, height: 26)
                .background(
                    Circle()
                        .fill(active ? Color.blue.opacity(0.35) : Color.white.opacity(hovered ? 0.14 : 0.07))
                )
                .contentShape(Circle())
        }
        .buttonStyle(.plain)
        .help(help)
        .accessibilityLabel(help)
        .onHover { hovered = $0 }
    }
}

/// Header for the screens shown in the side panel: a back button (also bound
/// to Esc), a centered title, and optional trailing controls.
struct PanelHeader<Trailing: View>: View {
    let title: String
    var backLabel: String = "Back"
    let onBack: () -> Void
    @ViewBuilder var trailing: () -> Trailing

    var body: some View {
        ZStack {
            Text(title)
                .font(.system(size: 15, weight: .semibold))
                .foregroundStyle(.white)

            HStack {
                Button(action: onBack) {
                    HStack(spacing: 4) {
                        Image(systemName: "chevron.left")
                            .font(.system(size: 13, weight: .semibold))
                        Text(backLabel)
                            .font(.system(size: 14, weight: .medium))
                    }
                    .foregroundStyle(.blue)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .keyboardShortcut(.cancelAction)

                Spacer()

                trailing()
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
    }
}

extension PanelHeader where Trailing == EmptyView {
    init(title: String, backLabel: String = "Back", onBack: @escaping () -> Void) {
        self.init(title: title, backLabel: backLabel, onBack: onBack, trailing: { EmptyView() })
    }
}

/// An icon in a fixed column followed by content — the row layout shared by
/// the event detail and event editor screens.
struct IconRow<Content: View>: View {
    let icon: String
    let color: Color
    @ViewBuilder var content: () -> Content

    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: icon)
                .font(.system(size: 13))
                .foregroundStyle(color)
                .frame(width: 20, height: 20)

            content()
                .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}

// MARK: - EventKit helpers

extension EKCalendar {
    var tint: Color {
        if let cgColor = self.cgColor {
            return Color(cgColor: cgColor)
        }
        return .blue
    }

    /// Small colored dot for menus, where SwiftUI shapes are not drawn.
    var dotImage: NSImage {
        let nsColor = self.cgColor.flatMap { NSColor(cgColor: $0) } ?? .systemBlue
        let size = NSSize(width: 10, height: 10)
        let image = NSImage(size: size, flipped: false) { rect in
            nsColor.setFill()
            NSBezierPath(ovalIn: rect.insetBy(dx: 0.5, dy: 0.5)).fill()
            return true
        }
        image.isTemplate = false
        return image
    }
}

extension EKEvent {
    var tint: Color {
        calendar?.tint ?? .blue
    }

    var displayTitle: String {
        if let title = self.title, !title.isEmpty {
            return title
        }
        return "Untitled Event"
    }

    /// Unique per occurrence. `eventIdentifier` is shared by every occurrence
    /// of a recurring event, which made SwiftUI lists see duplicate ids.
    var occurrenceID: String {
        "\(calendarItemIdentifier)|\(startDate?.timeIntervalSinceReferenceDate ?? 0)"
    }

    /// False for subscribed, holiday and birthday calendars.
    var isEditable: Bool {
        calendar?.allowsContentModifications ?? false
    }

    /// True when the event is set in a zone whose clock differs from ours.
    var hasForeignTimeZone: Bool {
        guard !isAllDay, let zone = self.timeZone, let start = self.startDate else { return false }
        return zone.secondsFromGMT(for: start) != TimeZone.current.secondsFromGMT(for: start)
    }

    func isInProgress(at now: Date) -> Bool {
        guard !isAllDay, let start = self.startDate, let end = self.endDate else { return false }
        return start <= now && now < end
    }

    func hasEnded(at now: Date) -> Bool {
        guard let end = self.endDate else { return false }
        return end <= now
    }

    /// Opens the event in Apple's Calendar app.
    func showInCalendarApp() {
        if let url = URL(string: "ical://ekevent/\(calendarItemIdentifier)?method=show&options=more") {
            NSWorkspace.shared.open(url)
        }
    }
}

// MARK: - Meeting links

/// Finds a video-call link (Zoom, Teams, Meet, Webex, FaceTime...) in an
/// event's URL, location or notes so it can be joined in one click.
enum MeetingLink {
    private static let hosts = [
        "zoom.us", "zoomgov.com", "teams.microsoft.com", "teams.live.com",
        "meet.google.com", "webex.com", "facetime.apple.com", "gotomeeting.com",
        "gotomeet.me", "whereby.com", "chime.aws", "bluejeans.com"
    ]

    private static let detector = try? NSDataDetector(types: NSTextCheckingResult.CheckingType.link.rawValue)

    // Scanning long invitation notes on every redraw would be wasteful, so
    // results are remembered per event version.
    private static var cache: [String: URL?] = [:]

    static func isMeeting(_ url: URL) -> Bool {
        guard let host = url.host()?.lowercased() else { return false }
        return hosts.contains { host == $0 || host.hasSuffix("." + $0) }
    }

    static func url(for event: EKEvent) -> URL? {
        let key = "\(event.calendarItemIdentifier)|\(event.lastModifiedDate?.timeIntervalSinceReferenceDate ?? 0)"
        if let cached = cache[key] {
            return cached
        }
        let found = find(in: event)
        if cache.count > 2000 {
            cache.removeAll()
        }
        cache.updateValue(found, forKey: key)
        return found
    }

    private static func find(in event: EKEvent) -> URL? {
        if let url = event.url, isMeeting(url) {
            return url
        }
        for text in [event.location, event.notes] {
            guard let text, !text.isEmpty, let detector else { continue }
            let range = NSRange(text.startIndex..., in: text)
            for match in detector.matches(in: text, options: [], range: range) {
                if let url = match.url, isMeeting(url) {
                    return url
                }
            }
        }
        return nil
    }
}

// MARK: - Text helpers

enum TimeText {
    static func time(_ date: Date) -> String {
        date.formatted(date: .omitted, time: .shortened)
    }

    /// "45m", "2h", "1h 30m", "3 days"
    static func duration(_ interval: TimeInterval) -> String {
        let totalMinutes = max(0, Int(interval.rounded()) / 60)
        let days = totalMinutes / 1440
        if days >= 2 {
            return "\(days) days"
        }
        let hours = totalMinutes / 60
        let minutes = totalMinutes % 60
        if hours > 0 && minutes > 0 {
            return "\(hours)h \(minutes)m"
        } else if hours > 0 {
            return "\(hours)h"
        }
        return "\(minutes)m"
    }

    /// "Starting now", "in 12m", "in 2h 5m", "in 3 days"
    static func until(_ date: Date, from now: Date) -> String {
        let interval = date.timeIntervalSince(now)
        if interval < 60 {
            return interval < 0 ? "Now" : "Starting now"
        }
        // Round up so "in 5m" does not read "in 4m" a few seconds later.
        let minutes = Int((interval / 60).rounded(.up))
        if minutes < 60 {
            return "in \(minutes)m"
        }
        let hours = minutes / 60
        if hours < 24 {
            let rest = minutes % 60
            return rest == 0 ? "in \(hours)h" : "in \(hours)h \(rest)m"
        }
        let days = hours / 24
        return "in \(days) day\(days == 1 ? "" : "s")"
    }

    /// "Today", "Tomorrow", a weekday within the next week, else "Dec 24" /
    /// "Dec 24, 2027".
    static func relativeDay(_ date: Date, today: Date) -> String {
        let calendar = Calendar.current
        let from = calendar.startOfDay(for: today)
        let to = calendar.startOfDay(for: date)
        let days = calendar.dateComponents([.day], from: from, to: to).day ?? 0
        switch days {
        case 0: return "Today"
        case 1: return "Tomorrow"
        case -1: return "Yesterday"
        case 2...6: return date.formatted(.dateTime.weekday(.wide))
        default:
            if calendar.isDate(date, equalTo: today, toGranularity: .year) {
                return date.formatted(.dateTime.weekday(.abbreviated).month(.abbreviated).day())
            }
            return date.formatted(.dateTime.month(.abbreviated).day().year())
        }
    }
}

extension TimeZone {
    /// "America/Chicago (CST, GMT-6)". Handles half-hour zones.
    var displayLabel: String {
        let seconds = secondsFromGMT()
        let sign = seconds < 0 ? "-" : "+"
        let hours = abs(seconds) / 3600
        let minutes = (abs(seconds) % 3600) / 60
        let offset = minutes == 0 ? "GMT\(sign)\(hours)" : String(format: "GMT%@%d:%02d", sign, hours, minutes)
        let name = identifier.replacingOccurrences(of: "_", with: " ")
        if let short = abbreviation(), !short.hasPrefix("GMT") {
            return "\(name) (\(short), \(offset))"
        }
        return "\(name) (\(offset))"
    }
}
