//
//  CalendarSelectionView.swift
//  Cal View
//
//  Created by Curtis Netterville on 11/20/25.
//

import SwiftUI
import EventKit

/// Choose which calendars are shown, grouped by account.
struct CalendarSelectionView: View {
    @ObservedObject var viewModel: CalendarViewModel
    @State private var searchText = ""

    var body: some View {
        VStack(spacing: 0) {
            PanelHeader(title: "Calendars", onBack: { viewModel.screen = .main })

            ThemedDivider()

            HStack(spacing: 8) {
                Image(systemName: "magnifyingglass")
                    .foregroundStyle(.secondary)
                    .font(.system(size: 13))

                TextField("Search calendars", text: $searchText)
                    .textFieldStyle(.plain)
                    .font(.system(size: 13))

                if !searchText.isEmpty {
                    Button(action: { searchText = "" }) {
                        Image(systemName: "xmark.circle.fill")
                            .foregroundStyle(.secondary)
                            .font(.system(size: 13))
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Clear search")
                }
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 7)
            .background(RoundedRectangle(cornerRadius: 8).fill(Color.white.opacity(0.08)))
            .padding(12)

            ScrollView {
                LazyVStack(alignment: .leading, spacing: 6) {
                    ForEach(groups, id: \.source) { group in
                        Text(group.source.uppercased())
                            .font(.system(size: 10, weight: .bold))
                            .foregroundStyle(.gray)
                            .tracking(0.5)
                            .padding(.top, 6)
                            .padding(.leading, 2)

                        ForEach(group.calendars, id: \.calendarIdentifier) { item in
                            CalendarRow(calendar: item, isSelected: viewModel.isSelected(item)) {
                                viewModel.toggleCalendar(item)
                            }
                        }
                    }

                    if groups.isEmpty {
                        Text(searchText.isEmpty ? "No calendars" : "No calendars match “\(searchText)”")
                            .font(.system(size: 13))
                            .foregroundStyle(.gray)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 24)
                    }
                }
                .padding(.horizontal, 12)
                .padding(.bottom, 12)
            }

            HStack(spacing: 8) {
                Text("\(viewModel.selectedCalendarCount) of \(viewModel.availableCalendars.count) shown")
                    .font(.system(size: 12))
                    .foregroundStyle(.secondary)

                Spacer()

                Button("None") { viewModel.deselectAllCalendars() }
                Button("All") { viewModel.selectAllCalendars() }
            }
            .controlSize(.small)
            .padding(12)
            .background(Color.black.opacity(0.3))
        }
    }

    private var filteredCalendars: [EKCalendar] {
        guard !searchText.isEmpty else { return viewModel.availableCalendars }
        return viewModel.availableCalendars.filter { item in
            item.title.localizedCaseInsensitiveContains(searchText)
                || (item.source?.title.localizedCaseInsensitiveContains(searchText) ?? false)
        }
    }

    /// Calendars grouped by account ("iCloud", "Exchange", "Other"...), in
    /// account-name order.
    private var groups: [(source: String, calendars: [EKCalendar])] {
        Dictionary(grouping: filteredCalendars) { item -> String in
            let title = item.source?.title ?? ""
            return title.isEmpty ? "Other" : title
        }
        .map { (source: $0.key, calendars: $0.value) }
        .sorted { $0.source.localizedCaseInsensitiveCompare($1.source) == .orderedAscending }
    }
}

struct CalendarRow: View {
    let calendar: EKCalendar
    let isSelected: Bool
    let action: () -> Void

    @State private var hovered = false

    var body: some View {
        Button(action: action) {
            HStack(spacing: 10) {
                Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                    .font(.system(size: 17))
                    .foregroundStyle(isSelected ? calendar.tint : Color.gray)

                Text(calendar.title)
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(.white.opacity(isSelected ? 1 : 0.6))
                    .lineLimit(1)

                Spacer(minLength: 4)

                if !calendar.allowsContentModifications {
                    Image(systemName: "lock.fill")
                        .font(.system(size: 10))
                        .foregroundStyle(.gray)
                        .help("Read-only calendar")
                }
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 8)
            .card(hovered: hovered)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .onHover { hovered = $0 }
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

#Preview {
    CalendarSelectionView(viewModel: CalendarViewModel(sampleData: true))
        .frame(width: 360, height: 600)
        .background(Color.black)
}
