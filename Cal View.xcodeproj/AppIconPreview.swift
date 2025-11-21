//
//  AppIconPreview.swift
//  Cal View
//
//  Created by Curtis Netterville on 11/21/25.
//

import SwiftUI

/// This view shows a preview of the app icon design
/// You can screenshot this at 1024x1024 and use it to generate icon assets
struct AppIconPreview: View {
    var body: some View {
        ZStack {
            // Background gradient - modern blue to purple
            LinearGradient(
                colors: [
                    Color(red: 0.2, green: 0.4, blue: 0.95),
                    Color(red: 0.4, green: 0.2, blue: 0.85)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            
            // Main icon content
            VStack(spacing: 8) {
                // Top row - 2 mini calendars
                HStack(spacing: 8) {
                    miniCalendar(day: 15, color: .white.opacity(0.9))
                    miniCalendar(day: 23, color: .white.opacity(0.8))
                }
                
                // Bottom row - 2 mini calendars
                HStack(spacing: 8) {
                    miniCalendar(day: 7, color: .white.opacity(0.7))
                    miniCalendar(day: 31, color: .white.opacity(0.85))
                }
            }
            .padding(45)
            
            // Subtle shine effect
            LinearGradient(
                colors: [
                    Color.white.opacity(0.3),
                    Color.clear
                ],
                startPoint: .topLeading,
                endPoint: .center
            )
            .blendMode(.overlay)
        }
        .frame(width: 1024, height: 1024)
    }
    
    private func miniCalendar(day: Int, color: Color) -> some View {
        VStack(spacing: 4) {
            // Calendar header (3 dots representing days)
            HStack(spacing: 6) {
                ForEach(0..<7) { _ in
                    Circle()
                        .fill(color.opacity(0.4))
                        .frame(width: 4, height: 4)
                }
            }
            
            // Large day number
            Text("\(day)")
                .font(.system(size: 80, weight: .bold, design: .rounded))
                .foregroundColor(color)
            
            // Bottom dots (representing week)
            HStack(spacing: 4) {
                ForEach(0..<5) { index in
                    RoundedRectangle(cornerRadius: 2)
                        .fill(color.opacity(index == 2 ? 0.8 : 0.3))
                        .frame(width: index == 2 ? 28 : 20, height: 3)
                }
            }
        }
        .frame(width: 220, height: 220)
        .background(
            RoundedRectangle(cornerRadius: 32)
                .fill(Color.white.opacity(0.15))
                .overlay(
                    RoundedRectangle(cornerRadius: 32)
                        .strokeBorder(color.opacity(0.3), lineWidth: 2)
                )
        )
        .shadow(color: .black.opacity(0.2), radius: 10, x: 0, y: 5)
    }
}

/// Alternative simpler icon design - single calendar with the number "4"
struct AppIconPreviewSimple: View {
    var body: some View {
        ZStack {
            // Background gradient
            LinearGradient(
                colors: [
                    Color(red: 0.1, green: 0.5, blue: 1.0),
                    Color(red: 0.2, green: 0.3, blue: 0.9)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            
            VStack(spacing: 20) {
                // Calendar header bar
                RoundedRectangle(cornerRadius: 16)
                    .fill(Color.white.opacity(0.9))
                    .frame(height: 80)
                    .overlay(
                        HStack(spacing: 40) {
                            Circle()
                                .fill(Color.red.opacity(0.8))
                                .frame(width: 20, height: 20)
                            Circle()
                                .fill(Color.red.opacity(0.8))
                                .frame(width: 20, height: 20)
                        }
                        .offset(y: -40)
                    )
                
                // Large number "4" representing 4-month view
                Text("4")
                    .font(.system(size: 400, weight: .bold, design: .rounded))
                    .foregroundColor(.white)
                    .shadow(color: .black.opacity(0.3), radius: 20, x: 0, y: 10)
                
                // Small calendar grid icons
                HStack(spacing: 20) {
                    ForEach(0..<4) { _ in
                        RoundedRectangle(cornerRadius: 8)
                            .fill(Color.white.opacity(0.3))
                            .frame(width: 60, height: 60)
                    }
                }
            }
            .padding(80)
            
            // Shine effect
            LinearGradient(
                colors: [
                    Color.white.opacity(0.2),
                    Color.clear
                ],
                startPoint: .topLeading,
                endPoint: .center
            )
            .blendMode(.overlay)
        }
        .frame(width: 1024, height: 1024)
    }
}

/// Minimalist modern design
struct AppIconPreviewMinimal: View {
    var body: some View {
        ZStack {
            // Solid background
            Color(red: 0.15, green: 0.15, blue: 0.2)
            
            // Grid of 4 calendar months
            VStack(spacing: 16) {
                HStack(spacing: 16) {
                    calendarSquare(color: .blue)
                    calendarSquare(color: .purple)
                }
                HStack(spacing: 16) {
                    calendarSquare(color: .indigo)
                    calendarSquare(color: .cyan)
                }
            }
            .padding(100)
        }
        .frame(width: 1024, height: 1024)
    }
    
    private func calendarSquare(color: Color) -> some View {
        VStack(spacing: 12) {
            // Week day dots
            HStack(spacing: 8) {
                ForEach(0..<7) { _ in
                    Circle()
                        .fill(color.opacity(0.6))
                        .frame(width: 8, height: 8)
                }
            }
            
            // Calendar grid
            VStack(spacing: 8) {
                ForEach(0..<5) { _ in
                    HStack(spacing: 8) {
                        ForEach(0..<7) { _ in
                            RoundedRectangle(cornerRadius: 4)
                                .fill(color.opacity(0.3))
                                .frame(width: 12, height: 12)
                        }
                    }
                }
            }
        }
        .frame(width: 350, height: 350)
        .background(
            RoundedRectangle(cornerRadius: 48)
                .fill(color.opacity(0.15))
                .overlay(
                    RoundedRectangle(cornerRadius: 48)
                        .strokeBorder(
                            LinearGradient(
                                colors: [color, color.opacity(0.5)],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            ),
                            lineWidth: 4
                        )
                )
        )
        .shadow(color: color.opacity(0.5), radius: 20, x: 0, y: 10)
    }
}

#Preview("4-Grid Design") {
    AppIconPreview()
}

#Preview("Simple 4 Design") {
    AppIconPreviewSimple()
}

#Preview("Minimal Grid") {
    AppIconPreviewMinimal()
}
