# Cal View - MenuBar Calendar

A menubar-only calendar app for macOS that displays 4 months with Calendar Events integration.

## Setup Instructions

### 1. Configure Info.plist

Add the following key to your `Info.plist` file to request calendar access:

**Key:** `NSCalendarsFullAccessUsageDescription`
**Value:** "Cal View needs access to your calendar to display your events."

Or add this to your `Info.plist` file:

```xml
<key>NSCalendarsFullAccessUsageDescription</key>
<string>Cal View needs access to your calendar to display your events.</string>
```

### 2. Hide Dock Icon (Optional but Recommended for MenuBar-Only App)

To make this a true menubar-only app without a Dock icon:

**Key:** `LSUIElement`
**Value:** `YES` (Boolean)

Or add this to your `Info.plist`:

```xml
<key>LSUIElement</key>
<true/>
```

### 3. Xcode Configuration

In Xcode:
1. Select your target
2. Go to "Signing & Capabilities"
3. Add the "App Sandbox" capability
4. Under "App Sandbox", enable "Calendars" access

## Features

- **MenuBar Integration**: Lives in your menubar, accessible anytime
- **Launch at Login**: Option to automatically start the app when you log in
- **4-Month View**: Shows current month plus next 3 months
- **Calendar Events**: Integrates with macOS Calendar to show events
- **Event Indicators**: Small dots under dates that have events
- **Today Highlight**: Current date highlighted in green
- **Dark Theme**: Matches the screenshot with a dark, modern design

## Usage

1. Click the calendar icon in your menubar
2. The app will request calendar access on first launch
3. View your calendar and events in the dropdown window
4. Click the gear icon (⚙️) to access Settings
5. Enable "Launch at Login" to have Cal View start automatically when you log in
6. Click outside to dismiss

## Architecture

- **CalendarViewModel**: Handles EventKit integration and event management
- **ContentView**: Main container with 4-month grid layout
- **MonthView**: Displays a single month with all days
- **DayCell**: Individual day cell with event indicators
