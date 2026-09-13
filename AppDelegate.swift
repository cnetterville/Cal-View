//
//  AppDelegate.swift
//  Cal View
//

import AppKit
import SwiftUI
import Combine

@MainActor
class AppDelegate: NSObject, NSApplicationDelegate {
    private var statusItem: NSStatusItem!
    private var popover: NSPopover!
    // Owned here (instead of inside ContentView) so the menu bar icon and the
    // popover's ContentView share the same calendar data.
    private let viewModel = CalendarViewModel()
    private let iconProvider = MenuBarIconProvider()
    private var iconCancellable: AnyCancellable?

    func applicationDidFinishLaunching(_ notification: Notification) {
        // Hide from Dock and app switcher — menu bar only
        NSApp.setActivationPolicy(.accessory)

        // Status item (menu bar icon)
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        statusItem.button?.image = iconProvider.icon
        statusItem.button?.action = #selector(togglePopover)
        statusItem.button?.target = self

        // Keep the icon current as the date changes
        iconCancellable = iconProvider.$icon
            .receive(on: DispatchQueue.main)
            .sink { [weak self] newIcon in
                self?.statusItem?.button?.image = newIcon
            }

        // Show a small dot on the icon whenever today has an event
        iconProvider.observeEvents(from: viewModel)

        // Hosting controller for ContentView
        let hostingController = NSHostingController(rootView: ContentView(viewModel: viewModel))
        // Let SwiftUI drive the popover size automatically as view mode changes
        if #available(macOS 13.0, *) {
            hostingController.sizingOptions = [.preferredContentSize]
        }

        // Popover — .transient closes it when the user clicks outside
        popover = NSPopover()
        popover.behavior = .transient
        popover.animates = true
        popover.contentViewController = hostingController
    }

    @objc private func togglePopover(_ sender: AnyObject?) {
        guard let button = statusItem.button else { return }
        if popover.isShown {
            popover.performClose(sender)
        } else {
            iconProvider.refreshIcon()
            popover.show(relativeTo: button.bounds, of: button, preferredEdge: .minY)
        }
    }
}
