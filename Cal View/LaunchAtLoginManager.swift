//
//  LaunchAtLoginManager.swift
//  Cal View
//
//  Created by Curtis Netterville on 11/21/25.
//

import Foundation
import ServiceManagement
import SwiftUI
import Combine

@MainActor
class LaunchAtLoginManager: ObservableObject {
    @Published var isEnabled: Bool = false
    
    private let service = SMAppService.mainApp
    
    init() {
        updateStatus()
    }
    
    func updateStatus() {
        switch service.status {
        case .enabled:
            isEnabled = true
        case .notRegistered, .notFound, .requiresApproval:
            isEnabled = false
        @unknown default:
            isEnabled = false
        }
    }
    
    func toggle() async {
        do {
            if isEnabled {
                // Disable launch at login
                try await service.unregister()
                isEnabled = false
            } else {
                // Enable launch at login
                try service.register()
                isEnabled = true
            }
        } catch {
            print("Failed to update launch at login setting: \(error.localizedDescription)")
            // Revert the UI state on error
            updateStatus()
        }
    }
}
