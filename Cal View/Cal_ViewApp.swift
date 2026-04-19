//
//  Cal_ViewApp.swift
//  Cal View
//
//  Created by Curtis Netterville on 11/20/25.
//

import SwiftUI

@main
struct Cal_ViewApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) var appDelegate

    var body: some Scene {
        // Required to satisfy the SwiftUI App protocol.
        // The actual UI is driven by AppDelegate via NSStatusItem + NSPopover.
        Settings { EmptyView() }
    }
}
