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
        } label: {
            Image(nsImage: iconProvider.icon)
        }
        .menuBarExtraStyle(.window)
    }
}
