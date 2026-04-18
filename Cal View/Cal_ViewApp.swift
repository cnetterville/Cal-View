//
//  Cal_ViewApp.swift
//  Cal View
//
//  Created by Curtis Netterville on 11/20/25.
//

import SwiftUI
import AppKit

@main
struct Cal_ViewApp: App {
    @StateObject private var iconProvider = MenuBarIconProvider()
    @State private var menuBarAvailableWidth: CGFloat = 1200

    var body: some Scene {
        MenuBarExtra {
            ContentView(menuBarAvailableWidth: menuBarAvailableWidth)
                .environmentObject(iconProvider)
                .onAppear {
                    // Refresh the icon whenever the menu opens
                    iconProvider.refreshIcon()
                }
        } label: {
            Image(nsImage: iconProvider.icon)
                .background(
                    // Measure the icon's screen position so ContentView knows
                    // how much horizontal space is available before it opens.
                    IconPositionReader { available in
                        menuBarAvailableWidth = available
                    }
                )
        }
        .menuBarExtraStyle(.window)
    }
}

/// Embedded in the always-visible menu bar label to read the icon's screen
/// position before the popover opens, so the popover is sized correctly on
/// its very first frame.
private struct IconPositionReader: NSViewRepresentable {
    let onMeasure: (CGFloat) -> Void

    func makeNSView(context: Context) -> NSView { NSView() }

    func updateNSView(_ nsView: NSView, context: Context) {
        DispatchQueue.main.async { [weak nsView] in
            guard let nsView,
                  let window = nsView.window,
                  let screen = window.screen ?? NSScreen.main else { return }
            // Convert the icon's bounds to screen coordinates.
            let boundsInWindow = nsView.convert(nsView.bounds, to: nil)
            let screenRect = window.convertToScreen(boundsInWindow)
            // Available width = from the icon's left edge to the screen's right edge.
            let available = screen.visibleFrame.maxX - screenRect.minX - 10
            onMeasure(available)
        }
    }
}
