//
//  SettingsView.swift
//  Cal View
//
//  Created by Curtis Netterville on 11/21/25.
//

import SwiftUI
internal import EventKit

struct SettingsView: View {
    @ObservedObject var launchAtLoginManager: LaunchAtLoginManager
    @ObservedObject var viewModel: CalendarViewModel
    @ObservedObject var appSettings: AppSettings
    @Binding var isPresented: Bool
    
    private var defaultCalendar: EKCalendar? {
        if let identifier = appSettings.defaultCalendarIdentifier {
            return viewModel.availableCalendars.first { $0.calendarIdentifier == identifier }
        }
        return nil
    }
    
    var body: some View {
        VStack(spacing: 0) {
            // Header
            HStack {
                Text("Settings")
                    .font(.title2)
                    .fontWeight(.bold)
                    .foregroundColor(.white)
                
                Spacer()
                
                Button(action: { isPresented = false }) {
                    Image(systemName: "xmark.circle.fill")
                        .font(.system(size: 22))
                        .foregroundColor(.white.opacity(0.6))
                }
                .buttonStyle(.plain)
            }
            .padding(20)
            .background(Color.black.opacity(0.4))
            
            // Settings content (scrollable)
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                // General section
                VStack(alignment: .leading, spacing: 12) {
                    Text("General")
                        .font(.headline)
                        .foregroundColor(.white.opacity(0.8))
                    
                    // Launch at Login
                    HStack {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("Launch at Login")
                                .font(.body)
                                .foregroundColor(.white)
                            
                            Text("Automatically start Cal View when you log in")
                                .font(.caption)
                                .foregroundColor(.white.opacity(0.6))
                        }
                        
                        Spacer()
                        
                        Toggle("", isOn: Binding(
                            get: { launchAtLoginManager.isEnabled },
                            set: { newValue in
                                Task {
                                    await launchAtLoginManager.toggle()
                                }
                            }
                        ))
                        .toggleStyle(.switch)
                        .labelsHidden()
                    }
                    .padding(16)
                    .background(
                        RoundedRectangle(cornerRadius: 10)
                            .fill(Color.white.opacity(0.08))
                    )
                }
                
                // Calendar Preferences section
                VStack(alignment: .leading, spacing: 12) {
                    Text("Calendar Preferences")
                        .font(.headline)
                        .foregroundColor(.white.opacity(0.8))
                    
                    // Default Calendar
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Default Calendar for New Events")
                            .font(.body)
                            .foregroundColor(.white)
                        
                        Text("Choose which calendar to use when creating events")
                            .font(.caption)
                            .foregroundColor(.white.opacity(0.6))
                        
                        Menu {
                            ForEach(viewModel.availableCalendars, id: \.calendarIdentifier) { calendar in
                                Button(action: {
                                    appSettings.defaultCalendarIdentifier = calendar.calendarIdentifier
                                }) {
                                    HStack {
                                        Circle()
                                            .fill(Color(cgColor: calendar.cgColor ?? .init(red: 0, green: 0, blue: 1, alpha: 1)))
                                            .frame(width: 10, height: 10)
                                        Text(calendar.title)
                                        
                                        if appSettings.defaultCalendarIdentifier == calendar.calendarIdentifier {
                                            Spacer()
                                            Image(systemName: "checkmark")
                                                .foregroundColor(.blue)
                                        }
                                    }
                                }
                            }
                            
                            Divider()
                            
                            Button("Use First Available Calendar") {
                                appSettings.clearDefaultCalendar()
                            }
                        } label: {
                            HStack {
                                if let defaultCalendar = defaultCalendar {
                                    Circle()
                                        .fill(Color(cgColor: defaultCalendar.cgColor ?? .init(red: 0, green: 0, blue: 1, alpha: 1)))
                                        .frame(width: 10, height: 10)
                                    Text(defaultCalendar.title)
                                        .font(.system(size: 14))
                                        .foregroundColor(.white)
                                } else {
                                    Text("First Available Calendar")
                                        .font(.system(size: 14))
                                        .foregroundColor(.white.opacity(0.7))
                                }
                                
                                Spacer()
                                
                                Image(systemName: "chevron.up.chevron.down")
                                    .font(.system(size: 12))
                                    .foregroundColor(.gray)
                            }
                            .padding(12)
                            .background(
                                RoundedRectangle(cornerRadius: 8)
                                    .fill(Color.white.opacity(0.05))
                            )
                            .overlay(
                                RoundedRectangle(cornerRadius: 8)
                                    .strokeBorder(Color.white.opacity(0.1), lineWidth: 1)
                            )
                        }
                        .buttonStyle(.plain)
                    }
                    .padding(16)
                    .background(
                        RoundedRectangle(cornerRadius: 10)
                            .fill(Color.white.opacity(0.08))
                    )
                }
                
                // Info text
                VStack(alignment: .leading, spacing: 8) {
                    Text("About Cal View")
                        .font(.caption)
                        .foregroundColor(.white.opacity(0.5))
                    
                    Text("A menubar calendar app for macOS")
                        .font(.caption)
                        .foregroundColor(.white.opacity(0.4))
                }
                .padding(.top, 8)
                
                // Quit button
                Button(action: { NSApplication.shared.terminate(nil) }) {
                    HStack(spacing: 8) {
                        Image(systemName: "power")
                            .font(.system(size: 13, weight: .medium))
                        Text("Quit Cal View")
                            .font(.system(size: 14, weight: .medium))
                    }
                    .foregroundColor(.red.opacity(0.8))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
                    .background(
                        RoundedRectangle(cornerRadius: 10)
                            .fill(Color.red.opacity(0.08))
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 10)
                            .strokeBorder(Color.red.opacity(0.2), lineWidth: 1)
                    )
                }
                .buttonStyle(.plain)
                .padding(.top, 4)
            }
            .padding(20)
            }
            
        }
        .frame(minWidth: 320, idealWidth: 400, maxWidth: 500, minHeight: 400, idealHeight: 500, maxHeight: 600)
        .background(Color(nsColor: .controlBackgroundColor).opacity(0.95))
    }
}

#Preview {
    SettingsView(
        launchAtLoginManager: LaunchAtLoginManager(),
        viewModel: CalendarViewModel(),
        appSettings: AppSettings.shared,
        isPresented: .constant(true)
    )
}
