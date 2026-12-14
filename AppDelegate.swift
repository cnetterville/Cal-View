//
//  AppDelegate.swift
//  Cal View
//

import AppKit
import SwiftUI
import Combine
import EventKit

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private var statusItem: NSStatusItem!
    private var popover: NSPopover!
    // Owned here (instead of inside ContentView) so the menu bar icon and the
    // popover share the same calendar data.
    private var viewModel: CalendarViewModel!
    private let settings = AppSettings.shared
    private var cancellables = Set<AnyCancellable>()
    private var keyMonitor: Any?

    func applicationDidFinishLaunching(_ notification: Notification) {
        // Menu bar only: no Dock icon, not in the app switcher
        NSApp.setActivationPolicy(.accessory)

        // `--snapshots <folder>`: render the screens to PNG files and quit
        if SnapshotRunner.runIfRequested() {
            return
        }

        viewModel = CalendarViewModel()

        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        if let button = statusItem.button {
            button.imagePosition = .imageLeading
            button.target = self
            button.action = #selector(statusItemClicked)
            button.sendAction(on: [.leftMouseUp, .rightMouseUp])
            button.setAccessibilityLabel("Cal View")
        }

        let hostingController = NSHostingController(rootView: ContentView(viewModel: viewModel))
        // Let SwiftUI drive the popover size as the view mode changes
        hostingController.sizingOptions = [.preferredContentSize]

        popover = NSPopover()
        popover.behavior = .transient
        popover.animates = true
        // The design is dark; pin it so text stays readable in Light mode.
        popover.appearance = NSAppearance(named: .darkAqua)
        popover.contentViewController = hostingController

        // Redraw the menu bar item whenever the events, the clock or a
        // setting changes. objectWillChange fires before the new value is
        // stored, so wait a beat (this also coalesces bursts).
        Publishers.Merge(
            viewModel.objectWillChange.map { _ in () },
            settings.objectWillChange.map { _ in () }
        )
        .debounce(for: .milliseconds(50), scheduler: RunLoop.main)
        .sink { [weak self] in self?.updateStatusItem() }
        .store(in: &cancellables)
        updateStatusItem()

        keyMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
            guard let self else { return event }
            return self.handleKeyDown(event) ? nil : event
        }
    }

    // MARK: - Menu bar item

    private func updateStatusItem() {
        guard let button = statusItem?.button else { return }

        let text: String
        switch settings.menuBarStyle {
        case .eventCount:
            text = MenuBarIcon.countText(viewModel.remainingEventsToday)
        case .dayOfMonth:
            text = "\(Calendar.current.component(.day, from: viewModel.now))"
        }
        button.image = MenuBarIcon.image(text: text)

        var title = ""
        if settings.showNextEventInMenuBar, let next = viewModel.nextUpcomingEvent,
           Calendar.current.isDate(next.startDate, inSameDayAs: viewModel.now) {
            var name = next.displayTitle
            if name.count > 22 {
                name = name.prefix(21).trimmingCharacters(in: .whitespaces) + "…"
            }
            let minutes = next.startDate.timeIntervalSince(viewModel.now) / 60
            let when = minutes <= 60 ? TimeText.until(next.startDate, from: viewModel.now) : TimeText.time(next.startDate)
            title = " \(name) · \(when)"
        }
        button.title = title

        let remaining = viewModel.remainingEventsToday
        button.toolTip = remaining == 0
            ? "No more events today"
            : "\(remaining) event\(remaining == 1 ? "" : "s") left today"
    }

    @objc private func statusItemClicked(_ sender: AnyObject?) {
        let event = NSApp.currentEvent
        let isSecondaryClick = event?.type == .rightMouseUp || event?.modifierFlags.contains(.control) == true
        if isSecondaryClick {
            showContextMenu()
        } else {
            togglePopover()
        }
    }

    private func togglePopover() {
        if popover.isShown {
            popover.performClose(nil)
        } else {
            showPopover()
        }
    }

    private func showPopover() {
        guard let button = statusItem.button, !popover.isShown else { return }
        viewModel.popoverWillOpen()
        popover.show(relativeTo: button.bounds, of: button, preferredEdge: .minY)
        // Make the popover key so typing and keyboard shortcuts work at once.
        NSApp.activate(ignoringOtherApps: true)
        popover.contentViewController?.view.window?.makeKey()
    }

    private func showContextMenu() {
        let menu = NSMenu()
        menu.addItem(withTitle: "New Event…", action: #selector(menuNewEvent), keyEquivalent: "").target = self
        menu.addItem(withTitle: "Refresh", action: #selector(menuRefresh), keyEquivalent: "").target = self
        menu.addItem(.separator())
        menu.addItem(withTitle: "Settings…", action: #selector(menuSettings), keyEquivalent: "").target = self
        menu.addItem(.separator())
        menu.addItem(withTitle: "Quit Cal View", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "")

        // Attaching the menu just for this click keeps the left click free
        // for the popover.
        statusItem.menu = menu
        statusItem.button?.performClick(nil)
        statusItem.menu = nil
    }

    @objc private func menuNewEvent() {
        showPopover()
        viewModel.startCreatingEvent(on: Date())
    }

    @objc private func menuRefresh() {
        viewModel.refreshEvents()
    }

    @objc private func menuSettings() {
        showPopover()
        viewModel.screen = .settings
    }

    // MARK: - Keyboard

    /// Keyboard navigation for the calendar. Only acts while the popover is
    /// showing the calendar and no text field has the keyboard.
    private func handleKeyDown(_ event: NSEvent) -> Bool {
        guard popover.isShown,
              let window = popover.contentViewController?.view.window,
              event.window === window,
              window.attachedSheet == nil,
              !(window.firstResponder is NSText),
              viewModel.hasAccess,
              viewModel.screen == .main,
              viewModel.pendingDelete == nil,
              viewModel.errorMessage == nil
        else { return false }

        let modifiers = event.modifierFlags.intersection([.command, .option, .control, .shift])
        let key = event.charactersIgnoringModifiers?.lowercased() ?? ""

        if modifiers == .command {
            switch key {
            case "n": viewModel.startCreatingEvent()
            case "f": viewModel.isSearching = true
            case "r": viewModel.refreshEvents()
            case "t": viewModel.goToToday()
            case ",": viewModel.screen = .settings
            case "q": NSApp.terminate(nil)
            case "1": viewModel.viewMode = .oneMonth
            case "2": viewModel.viewMode = .fourMonths
            case "3": viewModel.viewMode = .week
            default:
                switch event.keyCode {
                case 123: viewModel.page(by: -1)   // ⌘←
                case 124: viewModel.page(by: 1)    // ⌘→
                default: return false
                }
            }
            return true
        }

        guard modifiers.isEmpty, !viewModel.isSearching else { return false }

        switch event.keyCode {
        case 123: viewModel.moveSelection(byDays: -1)   // ←
        case 124: viewModel.moveSelection(byDays: 1)    // →
        case 125: viewModel.moveSelection(byDays: 7)    // ↓
        case 126: viewModel.moveSelection(byDays: -7)   // ↑
        case 116: viewModel.page(by: -1)                // Page Up
        case 121: viewModel.page(by: 1)                 // Page Down
        default:
            switch key {
            case "t": viewModel.goToToday()
            case "n": viewModel.startCreatingEvent()
            case "/": viewModel.isSearching = true
            default: return false
            }
        }
        return true
    }
}
