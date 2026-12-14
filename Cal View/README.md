# Cal View

A menu bar calendar for macOS. Click the icon for a month, four-month or week
view of your calendars with the day's events beside it.

## Features

- **Menu bar icon** showing how many of today's events are left, or the date
  (Settings › Menu Bar). Optionally the next event's title and start time
  beside it. Right-click the icon for New Event, Refresh, Settings and Quit.
- **Three views**: Month (cells list the day's event titles), 4 Months
  (compact, colored dots) and Week (a column per day). The app remembers the
  last one used.
- **Side panel** with the selected day's events, what is coming up next and a
  "next event" banner. Event details, the event editor, the calendar list and
  Settings open in the same panel, so the popover keeps its size.
- **Events**: create, edit and delete, including all-day and multi-day events,
  repeat (daily to yearly), alerts, time zones, location, URL and notes.
  Double-click a day to add an event on it. Read-only calendars (holidays,
  subscriptions) cannot be edited and are not offered for new events.
- **Join** button for Zoom, Teams, Google Meet, Webex and FaceTime links found
  in an event's URL, location or notes.
- **Search** across title, location and notes of the loaded months.
- **Calendars**: show or hide each calendar, grouped by account.
- **Launch at login**.

## Keyboard

| Keys | Action |
| --- | --- |
| ← → ↑ ↓ | Move the selected day |
| ⌘← ⌘→, Page Up/Down | Previous / next period |
| T | Today |
| N | New event on the selected day |
| ⌘F or / | Search |
| ⌘1 ⌘2 ⌘3 | Month / 4 months / week |
| ⌘R | Refresh |
| ⌘, | Settings |
| ⌘S | Save the event being edited |
| Esc | Back, or close the popover |
| ⌘Q | Quit |

## Code layout

- `AppDelegate` – status item, popover, right-click menu, keyboard handling
- `CalendarViewModel` – EventKit access, navigation, the clock, saving and deleting
- `ContentView` – popover layout: calendar column, side panel, dialogs
- `MonthView`, `WeekView` – the calendar grids
- `EventListView`, `EventDetailView`, `EventEditorView`, `CalendarSelectionView`,
  `SettingsView` – side panel screens
- `Theme` – shared colors, small views, EventKit and text helpers
- `SampleData`, `SnapshotRunner` – made-up events for previews, and
  `Cal View --snapshots <folder>` to render every screen to PNG files

## Requirements

Calendar access (Full Access) is requested on first launch. The app is
sandboxed with the Calendars entitlement and runs as a menu bar app
(`LSUIElement`).
