//
//  SnapshotRunner.swift
//  Cal View
//
//  `Cal View --snapshots <folder>` renders every screen with sample data
//  into PNG files and quits; `--snapshots-live <folder>` does the same with
//  the real calendars (only if access was already granted — it never asks).
//  Used to check layout changes without opening the popover by hand. No
//  status item is created, nothing is saved to preferences or calendars.
//  A sandboxed build can only write inside its container, so there the
//  files go to the container's tmp folder whatever folder is named.
//

import AppKit
import SwiftUI
import EventKit

@MainActor
enum SnapshotRunner {
    static func runIfRequested() -> Bool {
        let arguments = CommandLine.arguments
        let live = arguments.contains("--snapshots-live")
        guard let flag = arguments.firstIndex(of: live ? "--snapshots-live" : "--snapshots"),
              flag + 1 < arguments.count else {
            return false
        }
        var folder = URL(fileURLWithPath: arguments[flag + 1], isDirectory: true)
        do {
            try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        } catch {
            folder = FileManager.default.temporaryDirectory.appendingPathComponent("snapshots", isDirectory: true)
            try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        }
        if live && EKEventStore.authorizationStatus(for: .event) != .fullAccess {
            try? "No calendar access; nothing rendered.\n"
                .write(to: folder.appendingPathComponent("no-access.txt"), atomically: true, encoding: .utf8)
            NSApp.terminate(nil)
            return true
        }
        Task { @MainActor in
            await run(into: folder, live: live)
            NSApp.terminate(nil)
        }
        return true
    }

    private static func run(into folder: URL, live: Bool) async {
        let viewModel = CalendarViewModel(sampleData: !live, persists: false)
        if live {
            // Give the background fetch time to finish
            try? await Task.sleep(for: .seconds(2))
        }
        let host = NSHostingView(rootView: ContentView(viewModel: viewModel))
        let window = NSWindow(
            contentRect: NSRect(x: -30000, y: -30000, width: 1064, height: 700),
            styleMask: [.borderless],
            backing: .buffered,
            defer: false
        )
        window.appearance = NSAppearance(named: .darkAqua)
        window.backgroundColor = NSColor(white: 0.12, alpha: 1)
        window.contentView = host
        window.orderFrontRegardless()

        let today = Date()
        let calendar = Calendar.current
        let meeting = viewModel.events.first { MeetingLink.url(for: $0) != nil && $0.startDate > today }
            ?? viewModel.events.first { $0.startDate > today }
        let repeating = viewModel.events.first { $0.hasRecurrenceRules && $0.startDate > today }
            ?? viewModel.events.first { $0.isEditable && $0.startDate > today }
        let busyDay = calendar.date(byAdding: .day, value: 9, to: today) ?? today

        let steps: [(String, () -> Void)] = [
            ("01-four-months", { viewModel.viewMode = .fourMonths }),
            ("02-month", { viewModel.viewMode = .oneMonth }),
            ("03-week", { viewModel.viewMode = .week }),
            ("04-month-other-day", {
                viewModel.viewMode = .oneMonth
                viewModel.select(busyDay, reveal: true)
            }),
            ("05-search", {
                viewModel.goToToday()
                viewModel.isSearching = true
            }),
            ("06-detail", {
                viewModel.isSearching = false
                viewModel.viewMode = .fourMonths
                if let meeting { viewModel.showDetail(for: meeting) }
            }),
            ("07-detail-repeating", {
                if let repeating { viewModel.showDetail(for: repeating) }
            }),
            ("08-new-event", { viewModel.screen = .create(today) }),
            ("09-edit-event", {
                if let repeating { viewModel.screen = .edit(repeating) }
            }),
            ("10-delete-dialog", {
                if let repeating {
                    viewModel.screen = .detail(repeating)
                    viewModel.pendingDelete = repeating
                }
            }),
            ("11-settings", {
                viewModel.pendingDelete = nil
                viewModel.screen = .settings
            }),
            ("12-calendars", { viewModel.screen = .calendars }),
            ("13-week-detail", {
                viewModel.viewMode = .week
                if let meeting { viewModel.showDetail(for: meeting) }
            })
        ]

        for (name, configure) in steps {
            configure()
            try? await Task.sleep(for: .milliseconds(live ? 900 : 500))
            capture(host, in: window, to: folder.appendingPathComponent("\(name).png"))
        }

        // The menu bar icon in both styles, enlarged
        for text in ["0", "3", "9+", "14"] {
            let icon = MenuBarIcon.image(text: text)
            let view = NSImageView(frame: NSRect(x: 0, y: 0, width: 88, height: 88))
            view.image = icon
            view.imageScaling = .scaleProportionallyUpOrDown
            if let rep = view.bitmapImageRepForCachingDisplay(in: view.bounds) {
                view.cacheDisplay(in: view.bounds, to: rep)
                try? rep.representation(using: .png, properties: [:])?
                    .write(to: folder.appendingPathComponent("icon-\(text.replacingOccurrences(of: "+", with: "plus")).png"))
            }
        }
    }

    private static func capture(_ host: NSView, in window: NSWindow, to url: URL) {
        window.setContentSize(host.fittingSize)
        host.layoutSubtreeIfNeeded()
        guard let rep = host.bitmapImageRepForCachingDisplay(in: host.bounds) else { return }
        host.cacheDisplay(in: host.bounds, to: rep)
        try? rep.representation(using: .png, properties: [:])?.write(to: url)
    }
}
