//
//  AppSettings.swift
//  Cal View
//
//  Created by Curtis Netterville on 11/21/25.
//

import Foundation
import SwiftUI
import Combine

/// What the number on the menu bar icon means.
enum MenuBarStyle: String, CaseIterable, Identifiable {
    case eventCount
    case dayOfMonth

    var id: String { rawValue }

    var label: String {
        switch self {
        case .eventCount: return "Events Left"
        case .dayOfMonth: return "Date"
        }
    }
}

/// Reminder choices offered for an event, as an offset before its start.
enum AlertOption: String, CaseIterable, Identifiable {
    case none, atTime, min5, min10, min15, min30, hour1, hour2, day1
    /// An existing alert this list cannot express; left untouched on save.
    case custom

    var id: String { rawValue }

    static let selectable: [AlertOption] = [.none, .atTime, .min5, .min10, .min15, .min30, .hour1, .hour2, .day1]

    var label: String {
        switch self {
        case .none: return "None"
        case .atTime: return "At time of event"
        case .min5: return "5 minutes before"
        case .min10: return "10 minutes before"
        case .min15: return "15 minutes before"
        case .min30: return "30 minutes before"
        case .hour1: return "1 hour before"
        case .hour2: return "2 hours before"
        case .day1: return "1 day before"
        case .custom: return "Custom"
        }
    }

    /// Seconds relative to the event start (negative = before).
    var offset: TimeInterval? {
        switch self {
        case .none, .custom: return nil
        case .atTime: return 0
        case .min5: return -300
        case .min10: return -600
        case .min15: return -900
        case .min30: return -1800
        case .hour1: return -3600
        case .hour2: return -7200
        case .day1: return -86400
        }
    }

    init(offset: TimeInterval?) {
        guard let offset else {
            self = .none
            return
        }
        self = AlertOption.selectable.first { $0.offset == offset } ?? .custom
    }
}

final class AppSettings: ObservableObject {
    static let shared = AppSettings()

    private enum Keys {
        static let defaultCalendarIdentifier = "defaultCalendarIdentifier"
        static let menuBarStyle = "menuBarStyle"
        static let showNextEventInMenuBar = "showNextEventInMenuBar"
        static let showUpcoming = "showUpcoming"
        static let defaultAlert = "defaultAlert"
    }

    private let defaults = UserDefaults.standard

    /// Calendar preselected for new events (nil = the system default calendar).
    @Published var defaultCalendarIdentifier: String? {
        didSet { defaults.set(defaultCalendarIdentifier, forKey: Keys.defaultCalendarIdentifier) }
    }

    @Published var menuBarStyle: MenuBarStyle {
        didSet { defaults.set(menuBarStyle.rawValue, forKey: Keys.menuBarStyle) }
    }

    /// Show the next event's title and start beside the menu bar icon.
    @Published var showNextEventInMenuBar: Bool {
        didSet { defaults.set(showNextEventInMenuBar, forKey: Keys.showNextEventInMenuBar) }
    }

    /// Show a "Coming Up" section under the selected day's events.
    @Published var showUpcoming: Bool {
        didSet { defaults.set(showUpcoming, forKey: Keys.showUpcoming) }
    }

    /// Alert preselected for new events.
    @Published var defaultAlert: AlertOption {
        didSet { defaults.set(defaultAlert.rawValue, forKey: Keys.defaultAlert) }
    }

    private init() {
        defaultCalendarIdentifier = defaults.string(forKey: Keys.defaultCalendarIdentifier)
        menuBarStyle = defaults.string(forKey: Keys.menuBarStyle).flatMap(MenuBarStyle.init(rawValue:)) ?? .eventCount
        showNextEventInMenuBar = defaults.bool(forKey: Keys.showNextEventInMenuBar)
        showUpcoming = defaults.object(forKey: Keys.showUpcoming) as? Bool ?? true
        defaultAlert = defaults.string(forKey: Keys.defaultAlert).flatMap(AlertOption.init(rawValue:)) ?? .none
    }

    func clearDefaultCalendar() {
        defaultCalendarIdentifier = nil
    }
}
