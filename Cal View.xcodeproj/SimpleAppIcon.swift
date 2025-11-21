//
//  SimpleAppIcon.swift
//  Cal View
//
//  Created by Curtis Netterville on 11/21/25.
//

import SwiftUI

/// Ultra-simple icon using SF Symbols
struct SimpleAppIcon: View {
    var body: some View {
        ZStack {
            // Background
            LinearGradient(
                colors: [
                    Color(red: 0.2, green: 0.5, blue: 1.0),
                    Color(red: 0.3, green: 0.3, blue: 0.95)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            
            // Calendar icon from SF Symbols
            Image(systemName: "calendar.badge.clock")
                .font(.system(size: 512, weight: .medium))
                .foregroundStyle(
                    LinearGradient(
                        colors: [.white, .white.opacity(0.8)],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
                .shadow(color: .black.opacity(0.3), radius: 20, x: 0, y: 10)
        }
        .frame(width: 1024, height: 1024)
    }
}

#Preview {
    SimpleAppIcon()
}
