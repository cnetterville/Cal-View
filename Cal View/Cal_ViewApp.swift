//
//  Cal_ViewApp.swift
//  Cal View
//
//  Created by Curtis Netterville on 11/20/25.
//

import SwiftUI

@main
struct Cal_ViewApp: App {
    var body: some Scene {
        MenuBarExtra("Calendar", systemImage: "calendar") {
            ContentView()
        }
        .menuBarExtraStyle(.window)
    }
}
