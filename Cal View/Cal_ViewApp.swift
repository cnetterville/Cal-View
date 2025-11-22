//
//  Cal_ViewApp.swift
//  Cal View
//
//  Created by Curtis Netterville on 11/20/25.
//

import SwiftUI

@main
struct Cal_ViewApp: App {
    @StateObject private var iconProvider = MenuBarIconProvider()
    
    var body: some Scene {
        MenuBarExtra {
            ContentView()
                .environmentObject(iconProvider)
                .onAppear {
                    // Refresh the icon whenever the menu opens
                    iconProvider.refreshIcon()
                }
        } label: {
            Image(nsImage: iconProvider.icon)
        }
        .menuBarExtraStyle(.window)
    }
}
