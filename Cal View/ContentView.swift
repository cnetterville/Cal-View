//
//  ContentView.swift
//  Cal View
//
//  Created by Curtis Netterville on 11/20/25.
//

import SwiftUI
import AppKit
internal import EventKit

struct ContentView: View {
    /// Available horizontal space from the menu bar icon to the screen's right edge.
    /// Supplied by Cal_ViewApp via IconPositionReader so the first frame is sized correctly.
    var menuBarAvailableWidth: CGFloat = 1200

    @StateObject private var viewModel = CalendarViewModel()
    @StateObject private var launchAtLoginManager = LaunchAtLoginManager()
    @StateObject private var appSettings = AppSettings.shared
    @State private var showCalendarSelection = false
    @State private var showEventDetail = false
    @State private var showCreateEvent = false
    @State private var showSettings = false
    @State private var showRecurringDeleteOptions = false
    @State private var showDeleteConfirmation = false
    @State private var eventToDelete: EKEvent?
    @State private var deleteSpan: EKSpan = .thisEvent
    @State private var currentDate = Date() // Track the current date dynamically
    private let calendar = Calendar.current
    
    var body: some View {
        Group {
            if showSettings {
                SettingsView(
                    launchAtLoginManager: launchAtLoginManager,
                    viewModel: viewModel,
                    appSettings: appSettings,
                    isPresented: $showSettings
                )
                .transition(.opacity.combined(with: .scale(scale: 0.97, anchor: .center)))
            } else if showCreateEvent {
                CreateEventView(
                    viewModel: viewModel,
                    isPresented: $showCreateEvent
                )
                .transition(.opacity.combined(with: .scale(scale: 0.97, anchor: .center)))
            } else if showEventDetail, let event = viewModel.selectedEvent {
                EventDetailView(
                    event: event,
                    isPresented: $showEventDetail,
                    viewModel: viewModel,
                    onDeleteRequest: { event in
                        eventToDelete = event
                        if event.hasRecurrenceRules {
                            showRecurringDeleteOptions = true
                        } else {
                            showDeleteConfirmation = true
                        }
                    }
                )
                .transition(.opacity.combined(with: .scale(scale: 0.97, anchor: .center)))
            } else if showCalendarSelection {
                CalendarSelectionView(
                    viewModel: viewModel,
                    isPresented: $showCalendarSelection
                )
                .transition(.opacity.combined(with: .scale(scale: 0.97, anchor: .center)))
            } else {
                mainView
                    .transition(.opacity)
            }
        }
        .frame(
            minWidth: showEventDetail || showCalendarSelection || showCreateEvent || showSettings ? 320 : calendarWidth,
            idealWidth: showEventDetail || showCalendarSelection || showCreateEvent || showSettings ? 400 : calendarWidth,
            maxWidth: showEventDetail || showCalendarSelection || showCreateEvent || showSettings ? 500 : calendarWidth,
            minHeight: showEventDetail || showCalendarSelection || showCreateEvent || showSettings ? 400 : calendarHeight,
            idealHeight: showEventDetail || showCalendarSelection || showCreateEvent || showSettings ? 500 : calendarHeight,
            maxHeight: showEventDetail || showCalendarSelection || showCreateEvent || showSettings ? 600 : calendarHeight
        )
        .animation(.easeInOut(duration: 0.2), value: showSettings)
        .animation(.easeInOut(duration: 0.2), value: showCreateEvent)
        .animation(.easeInOut(duration: 0.2), value: showEventDetail)
        .animation(.easeInOut(duration: 0.2), value: showCalendarSelection)
        .background(WindowConfigurator())
        .confirmationDialog("Delete Event", isPresented: $showRecurringDeleteOptions, titleVisibility: .visible) {
            Button("Delete This Event Only", role: .destructive) {
                deleteEvent(span: .thisEvent)
            }
            Button("Delete All Future Events", role: .destructive) {
                deleteEvent(span: .futureEvents)
            }
            Button("Cancel", role: .cancel) { }
        } message: {
            Text("This is a recurring event. Do you want to delete only this occurrence or all future occurrences?")
        }
        .alert("Delete Event", isPresented: $showDeleteConfirmation) {
            Button("Cancel", role: .cancel) { }
            Button("Delete", role: .destructive) {
                deleteEvent(span: .thisEvent)
            }
        } message: {
            Text("Are you sure you want to delete \"\(eventToDelete?.title ?? "this event")\"? This action cannot be undone.")
        }
        .task {
            if viewModel.authorizationStatus == .notDetermined {
                await viewModel.requestAccess()
            }
        }
        .onChange(of: showEventDetail) { oldValue, newValue in
            if !newValue {
                viewModel.selectedEvent = nil
            }
        }
        .onAppear {
            // Update current date whenever the view appears
            updateCurrentDate()
        }
    }
    
    private func updateCurrentDate() {
        currentDate = Date()
        // Also reset to today if we're on a different day
        if viewModel.monthOffset == 0 {
            // Only update selectedDate if it's not the same day as today
            if !calendar.isDate(viewModel.selectedDate, inSameDayAs: currentDate) {
                viewModel.selectedDate = currentDate
            }
        }
    }
    
    private var mainView: some View {
        HStack(spacing: 0) {
            if viewModel.authorizationStatus == .notDetermined {
                authorizationView
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                // Calendar grid on the left
                calendarGrid
                    .frame(width: calendarGridWidth)
                    .padding(.leading, 12)
                    .padding(.vertical, 12)
                
                // Event list on the right
                EventListView(
                    viewModel: viewModel,
                    showCalendarSelection: $showCalendarSelection,
                    showEventDetail: $showEventDetail,
                    showCreateEvent: $showCreateEvent,
                    showSettings: $showSettings
                )
                .frame(width: 340)
                .padding(.trailing, 12)
            }
        }
        .background(Color(nsColor: .controlBackgroundColor).opacity(0.95))
    }
    
    // MARK: - Layout Helpers

    /// Visible screen area accounting for menu bar and Dock.
    private var screenBounds: CGSize {
        NSScreen.main?.visibleFrame.size ?? CGSize(width: 1200, height: 800)
    }

    private var calendarWidth: CGFloat {
        calendarGridWidth + 340
    }

    private var calendarHeight: CGFloat {
        let desired: CGFloat
        switch viewModel.viewMode {
        case .week:        desired = 400
        case .oneMonth:    desired = 550
        case .fourMonths:  desired = 700
        }
        // Leave 60pt buffer so the popover never touches the screen edge
        return min(desired, screenBounds.height - 60)
    }

    private var calendarGridWidth: CGFloat {
        // menuBarAvailableWidth is measured from the icon's screen position in Cal_ViewApp,
        // so it accurately reflects how much horizontal space the popover can use.
        // 340pt event list + 12pt leading pad + 12pt trailing pad + 20pt safety margin
        let reserved: CGFloat = 384
        return min(680, max(280, menuBarAvailableWidth - reserved))
    }
    
    private var authorizationView: some View {
        VStack(spacing: 16) {
            Image(systemName: "calendar")
                .font(.system(size: 48))
                .foregroundColor(.gray)
            
            Text("Calendar Access Required")
                .font(.headline)
            
            Text("This app needs access to your calendar to display events.")
                .font(.subheadline)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
            
            Button("Grant Access") {
                Task {
                    await viewModel.requestAccess()
                }
            }
            .buttonStyle(.borderedProminent)
        }
        .padding(40)
    }
    
    private var calendarGrid: some View {
        VStack(spacing: 0) {
            // Navigation bar
            navigationBar
            
            // Calendar content — scrollable so content is always reachable
            // on screens where the popover height is capped
            ScrollView(.vertical, showsIndicators: false) {
                Group {
                    switch viewModel.viewMode {
                    case .week:
                        weekView
                    case .oneMonth:
                        singleMonthView
                    case .fourMonths:
                        fourMonthsView
                    }
                }
                .padding(8)
            }
        }
    }
    
    private var fourMonthsView: some View {
        LazyVGrid(columns: [
            GridItem(.flexible(), spacing: 0),
            GridItem(.flexible(), spacing: 0)
        ], spacing: 0) {
            ForEach(0..<4, id: \.self) { index in
                let month = monthDate(offsetBy: index)
                let isCurrentMonth = calendar.isDate(month, equalTo: currentDate, toGranularity: .month)
                MonthView(
                    month: month,
                    today: currentDate,
                    viewModel: viewModel
                )
                .background(
                    RoundedRectangle(cornerRadius: 10)
                        .fill(isCurrentMonth ? Color.black.opacity(0.45) : Color.black.opacity(0.65))
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 10)
                        .strokeBorder(
                            isCurrentMonth ? Color.white.opacity(0.18) : Color.white.opacity(0.07),
                            lineWidth: 1
                        )
                )
                .padding(6)
            }
        }
    }
    
    private var singleMonthView: some View {
        MonthView(
            month: monthDate(offsetBy: 0),
            today: currentDate,
            viewModel: viewModel
        )
        .background(
            RoundedRectangle(cornerRadius: 10)
                .fill(Color.black.opacity(0.6))
        )
        .padding(6)
    }
    
    private var weekView: some View {
        WeekView(
            startDate: weekStartDate,
            today: currentDate,
            viewModel: viewModel,
            onEventTapped: { showEventDetail = true }
        )
        .background(
            RoundedRectangle(cornerRadius: 10)
                .fill(Color.black.opacity(0.6))
        )
        .padding(6)
    }
    
    private var weekStartDate: Date {
        let cal = Calendar.current
        
        // Get the start of the current week
        let components = cal.dateComponents([.yearForWeekOfYear, .weekOfYear], from: currentDate)
        let currentWeekStart = cal.date(from: components) ?? currentDate
        
        // Add the offset in weeks
        return cal.date(byAdding: .weekOfYear, value: viewModel.monthOffset, to: currentWeekStart) ?? currentWeekStart
    }
    
    private var navigationBar: some View {
        ZStack {
            // Background layer with navigation buttons
            HStack(spacing: 16) {
                // Previous button
                Button(action: { 
                    switch viewModel.viewMode {
                    case .week:
                        viewModel.goToPreviousWeek()
                    case .oneMonth, .fourMonths:
                        viewModel.goToPreviousMonth()
                    }
                }) {
                    Image(systemName: "chevron.left")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundColor(.white)
                        .frame(width: 32, height: 32)
                        .background(
                            Circle()
                                .fill(Color.white.opacity(0.1))
                        )
                }
                .buttonStyle(.plain)
                
                Spacer()
                
                // Next button
                Button(action: { 
                    switch viewModel.viewMode {
                    case .week:
                        viewModel.goToNextWeek()
                    case .oneMonth, .fourMonths:
                        viewModel.goToNextMonth()
                    }
                }) {
                    Image(systemName: "chevron.right")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundColor(.white)
                        .frame(width: 32, height: 32)
                        .background(
                            Circle()
                                .fill(Color.white.opacity(0.1))
                        )
                }
                .buttonStyle(.plain)
            }
            
            // Centered picker overlay
            Picker("View", selection: $viewModel.viewMode) {
                ForEach(CalendarViewMode.allCases, id: \.self) { mode in
                    Text(mode.rawValue).tag(mode)
                }
            }
            .pickerStyle(.segmented)
            .labelsHidden()
            .frame(width: 200)
            .fixedSize()
            
            // Reset button positioned on the right
            HStack {
                Spacer()
                
                if !viewModel.isShowingCurrentMonth {
                    Button(action: { 
                        withAnimation(.easeInOut(duration: 0.3)) {
                            viewModel.resetToToday()
                        }
                    }) {
                        HStack(spacing: 6) {
                            Image(systemName: "arrow.counterclockwise")
                                .font(.system(size: 13, weight: .medium))
                            Text("Today")
                                .font(.system(size: 14, weight: .semibold))
                        }
                        .foregroundColor(.white)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 8)
                        .background(
                            RoundedRectangle(cornerRadius: 8)
                                .fill(Color.blue)
                        )
                    }
                    .buttonStyle(.plain)
                    .transition(.scale.combined(with: .opacity))
                    .padding(.trailing, 48) // Space from the right edge
                }
            }
        }
        .frame(height: 44)
        .padding(.horizontal, 20)
        .padding(.vertical, 12)
    }
    
    private func monthDate(offsetBy offset: Int) -> Date {
        let baseOffset = viewModel.monthOffset + offset
        return calendar.date(byAdding: .month, value: baseOffset, to: currentDate) ?? currentDate
    }
    
    private func deleteEvent(span: EKSpan) {
        guard let event = eventToDelete else { return }
        
        do {
            try viewModel.store.remove(event, span: span, commit: true)
            viewModel.refreshEvents()
            
            // Close the detail view after deletion
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
                showEventDetail = false
                eventToDelete = nil
            }
        } catch {
            print("Failed to delete event: \(error)")
        }
    }
}

/// Makes the menu bar popover window draggable and persists its position across opens.
/// Embedded as a background view so it can access the hosting NSWindow via AppKit.
private struct WindowConfigurator: NSViewRepresentable {
    private static let positionKey = "calViewWindowOrigin"

    class Coordinator: NSObject {
        var configuredWindow: NSWindow?
        var moveObserver: NSObjectProtocol?
        var becomeKeyObserver: NSObjectProtocol?
        var saveTimer: Timer?

        func removeObservers() {
            [moveObserver, becomeKeyObserver].compactMap { $0 }.forEach {
                NotificationCenter.default.removeObserver($0)
            }
            moveObserver = nil
            becomeKeyObserver = nil
            saveTimer?.invalidate()
            saveTimer = nil
        }

        deinit { removeObservers() }
    }

    func makeCoordinator() -> Coordinator { Coordinator() }
    func makeNSView(context: Context) -> NSView { NSView() }

    func updateNSView(_ nsView: NSView, context: Context) {
        DispatchQueue.main.async {
            guard let window = nsView.window,
                  window !== context.coordinator.configuredWindow else { return }

            context.coordinator.configuredWindow = window
            context.coordinator.removeObservers()

            // Let the user drag the window by its background
            window.isMovableByWindowBackground = true

            // MenuBarExtra resets the window position to below the icon on every open.
            // Observe didBecomeKey and override after the system finishes placing it.
            context.coordinator.becomeKeyObserver = NotificationCenter.default.addObserver(
                forName: NSWindow.didBecomeKeyNotification,
                object: window,
                queue: .main
            ) { [weak window] _ in
                guard let window else { return }
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.05) {
                    Self.restorePosition(for: window)
                }
            }

            // Debounce position saves: only persist to UserDefaults 500 ms after the
            // last move event. This way the system-initiated placement (on open) queues
            // a save, but our restore move fires ~50 ms later and resets the timer —
            // so only the restored (correct) position is ultimately written.
            let coordinator = context.coordinator
            context.coordinator.moveObserver = NotificationCenter.default.addObserver(
                forName: NSWindow.didMoveNotification,
                object: window,
                queue: .main
            ) { [weak window, weak coordinator] _ in
                guard let window, let coordinator else { return }
                coordinator.saveTimer?.invalidate()
                coordinator.saveTimer = Timer.scheduledTimer(
                    withTimeInterval: 0.5,
                    repeats: false
                ) { [weak window] _ in
                    guard let window else { return }
                    UserDefaults.standard.set(
                        NSStringFromPoint(window.frame.origin),
                        forKey: Self.positionKey
                    )
                }
            }
        }
    }

    private static func restorePosition(for window: NSWindow) {
        guard let str = UserDefaults.standard.string(forKey: positionKey) else { return }
        let origin = NSPointFromString(str)
        let onScreen = NSScreen.screens.contains { $0.visibleFrame.contains(origin) }
        if onScreen {
            window.setFrameOrigin(origin)
        }
    }
}

#Preview {
    ContentView()
        .frame(width: 1020, height: 700)
}
