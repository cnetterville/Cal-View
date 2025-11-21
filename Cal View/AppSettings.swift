//
//  AppSettings.swift
//  Cal View
//
//  Created by Curtis Netterville on 11/21/25.
//

import Foundation
import SwiftUI
import Combine

class AppSettings: ObservableObject {
    static let shared = AppSettings()
    
    // Keys for UserDefaults
    private enum Keys {
        static let defaultCalendarIdentifier = "defaultCalendarIdentifier"
    }
    
    // Default Calendar
    @Published var defaultCalendarIdentifier: String? {
        didSet {
            UserDefaults.standard.set(defaultCalendarIdentifier, forKey: Keys.defaultCalendarIdentifier)
        }
    }
    
    private init() {
        // Load saved preferences
        self.defaultCalendarIdentifier = UserDefaults.standard.string(forKey: Keys.defaultCalendarIdentifier)
    }
    
    func clearDefaultCalendar() {
        defaultCalendarIdentifier = nil
        UserDefaults.standard.removeObject(forKey: Keys.defaultCalendarIdentifier)
    }
}
