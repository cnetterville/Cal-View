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
import os

@MainActor
final class LaunchAtLoginManager: ObservableObject {
    @Published private(set) var isEnabled = false
    /// Registered, but the user still has to allow it in System Settings.
    @Published private(set) var needsApproval = false

    private let service = SMAppService.mainApp
    private let log = Logger(subsystem: "com.netterville.Cal-View", category: "login-item")

    init() {
        updateStatus()
    }

    func updateStatus() {
        let status = service.status
        isEnabled = status == .enabled
        needsApproval = status == .requiresApproval
    }

    func setEnabled(_ enabled: Bool) {
        do {
            if enabled {
                try service.register()
            } else {
                try service.unregister()
            }
        } catch {
            log.error("Launch at login change failed: \(error.localizedDescription, privacy: .public)")
        }
        // Show what the system actually did, whether or not it worked
        updateStatus()
    }
}
