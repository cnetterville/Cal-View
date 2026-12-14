//
//  CustomAlertView.swift
//  Cal View
//
//  Created by Curtis Netterville on 11/21/25.
//

import SwiftUI
import AppKit

// MARK: - Custom Alert Components

struct AlertButton {
    enum Role {
        case `default`
        case cancel
        case destructive
    }
    
    let title: String
    let role: Role
    let action: () -> Void
}

struct CustomAlertView: View {
    let title: String
    let message: String
    let buttons: [AlertButton]
    
    var body: some View {
        ZStack {
            // Dimmed background
            Color.black.opacity(0.55)
                .ignoresSafeArea()
                // Swallow clicks so nothing behind the dialog can be pressed
                .contentShape(Rectangle())
                .onTapGesture { }
            
            // Alert dialog
            VStack(spacing: 0) {
                // Title and message
                VStack(spacing: 12) {
                    Text(title)
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundColor(.white)
                    
                    Text(message)
                        .font(.system(size: 13))
                        .foregroundColor(.white.opacity(0.8))
                        .multilineTextAlignment(.center)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .padding(20)
                .padding(.bottom, 8)
                
                Divider()
                    .background(Color.white.opacity(0.2))
                
                // Buttons
                VStack(spacing: 0) {
                    ForEach(buttons.indices, id: \.self) { index in
                        Button(action: buttons[index].action) {
                            Text(buttons[index].title)
                                .font(.system(size: 14, weight: buttonWeight(for: buttons[index].role)))
                                .foregroundColor(buttonColor(for: buttons[index].role))
                                .frame(maxWidth: .infinity)
                                .frame(height: 44)
                                .background(Color.white.opacity(0.05))
                        }
                        .buttonStyle(.plain)
                        
                        if index < buttons.count - 1 {
                            Divider()
                                .background(Color.white.opacity(0.2))
                        }
                    }
                }
            }
            .frame(width: 290)
            .background(
                RoundedRectangle(cornerRadius: 12)
                    .fill(Color(nsColor: .controlBackgroundColor).opacity(0.98))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 12)
                    .strokeBorder(Color.white.opacity(0.1), lineWidth: 1)
            )
            .shadow(color: .black.opacity(0.3), radius: 20, x: 0, y: 10)
        }
    }
    
    private func buttonColor(for role: AlertButton.Role) -> Color {
        switch role {
        case .default, .cancel:
            return .white
        case .destructive:
            return .red
        }
    }
    
    private func buttonWeight(for role: AlertButton.Role) -> Font.Weight {
        switch role {
        case .default:
            return .semibold
        case .cancel:
            return .regular
        case .destructive:
            return .semibold
        }
    }
}
