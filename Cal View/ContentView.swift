//
//  ContentView.swift
//  Cal View
//
//  Created by Curtis Netterville on 11/20/25.
//

import SwiftUI
internal import EventKit

struct ContentView: View {
    @StateObject private var viewModel = CalendarViewModel()
    @State private var showCalendarSelection = false
    @State private var showEventDetail = false
    @State private var showCreateEvent = false
    @State private var showRecurringDeleteOptions = false
    @State private var showDeleteConfirmation = false
    @State private var eventToDelete: EKEvent?
    @State private var deleteSpan: EKSpan = .thisEvent
    private let calendar = Calendar.current
    private let eventStore = EKEventStore()
    
    var body: some View {
        Group {
            if showCreateEvent {
                CreateEventView(
                    viewModel: viewModel,
                    isPresented: $showCreateEvent
                )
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
            } else if showCalendarSelection {
                CalendarSelectionView(
                    viewModel: viewModel,
                    isPresented: $showCalendarSelection
                )
            } else {
                mainView
            }
        }
        .frame(
            width: showEventDetail || showCalendarSelection || showCreateEvent ? 400 : 1020, 
            height: showEventDetail || showCalendarSelection || showCreateEvent ? 500 : 700
        )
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
    }
    
    private var mainView: some View {
        HStack(spacing: 0) {
            if viewModel.authorizationStatus == .notDetermined {
                authorizationView
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                // Calendar grid on the left
                calendarGrid
                    .frame(width: 680)
                
                // Event list on the right
                EventListView(
                    viewModel: viewModel,
                    showCalendarSelection: $showCalendarSelection,
                    showEventDetail: $showEventDetail,
                    showCreateEvent: $showCreateEvent
                )
                .frame(width: 340)
                .padding(12)
            }
        }
        .background(Color(nsColor: .controlBackgroundColor).opacity(0.95))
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
            
            // Calendar grid
            LazyVGrid(columns: [
                GridItem(.flexible(), spacing: 0),
                GridItem(.flexible(), spacing: 0)
            ], spacing: 0) {
                ForEach(0..<4, id: \.self) { index in
                    MonthView(
                        month: monthDate(offsetBy: index),
                        today: Date(),
                        viewModel: viewModel
                    )
                    .background(
                        RoundedRectangle(cornerRadius: 10)
                            .fill(Color.black.opacity(0.6))
                    )
                    .padding(6)
                }
            }
            .padding(.horizontal, 8)
            .padding(.bottom, 8)
        }
    }
    
    private var navigationBar: some View {
        HStack(spacing: 16) {
            // Previous button
            Button(action: { viewModel.goToPreviousMonth() }) {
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
            
            // Reset button (only show if not on current month)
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
            }
            
            Spacer()
            
            // Next button
            Button(action: { viewModel.goToNextMonth() }) {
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
        .padding(.horizontal, 20)
        .padding(.vertical, 12)
    }
    
    private func monthDate(offsetBy offset: Int) -> Date {
        let baseOffset = viewModel.monthOffset + offset
        return calendar.date(byAdding: .month, value: baseOffset, to: Date()) ?? Date()
    }
    
    private func deleteEvent(span: EKSpan) {
        guard let event = eventToDelete else { return }
        
        do {
            try eventStore.remove(event, span: span)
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

#Preview {
    ContentView()
        .frame(width: 1020, height: 700)
}
