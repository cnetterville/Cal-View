# Default Calendar Setting Feature

## Overview

Cal View now includes a **Default Calendar** setting that allows users to choose which calendar should be automatically selected when creating new events. This eliminates the need to manually select a calendar every time you create an event.

## Implementation Details

### Files Added

1. **AppSettings.swift**
   - Singleton class to manage app-wide preferences
   - Uses `UserDefaults` for persistent storage
   - Observable class that publishes changes to SwiftUI
   - Stores the calendar identifier (string) rather than the calendar object
   - Includes method to clear/reset the default calendar

### Files Modified

1. **SettingsView.swift**
   - Added new "Calendar Preferences" section
   - Calendar picker menu showing all available calendars
   - Color-coded calendar list with visual indicators
   - Option to reset to "First Available Calendar"
   - Made content scrollable to accommodate new settings
   - Now accepts `viewModel` and `appSettings` parameters

2. **CreateEventView.swift**
   - Added reference to `AppSettings.shared`
   - Updated `onAppear` logic to check for default calendar setting
   - Falls back to first available calendar if no default is set
   - Preserves existing calendar selection UX

3. **ContentView.swift**
   - Added `@StateObject` for `AppSettings.shared`
   - Passes `appSettings` to `SettingsView`

## How It Works

### For Users

1. **Set Default Calendar:**
   - Open Cal View from the menu bar
   - Click the gear icon (⚙️) to open Settings
   - Scroll to "Calendar Preferences"
   - Click the calendar dropdown menu
   - Select your preferred default calendar
   - The checkmark indicates which calendar is selected

2. **Create Event with Default Calendar:**
   - Click the "New" button to create an event
   - The calendar picker will automatically show your default calendar
   - You can still change to a different calendar if needed

3. **Reset Default Calendar:**
   - Open Settings
   - Click the calendar dropdown
   - Select "Use First Available Calendar" at the bottom
   - This removes the saved preference

### Technical Flow

```
User selects calendar in Settings
    ↓
AppSettings stores calendar identifier in UserDefaults
    ↓
CreateEventView checks AppSettings on appear
    ↓
If default exists, finds matching calendar from available calendars
    ↓
If no default or calendar not found, uses first available
    ↓
Sets selectedCalendar state variable
```

## Data Persistence

- **Storage:** `UserDefaults` (standard macOS preferences)
- **Key:** `"defaultCalendarIdentifier"`
- **Value:** Calendar identifier string (e.g., "ABC123-456")
- **Location:** `~/Library/Preferences/com.yourcompany.Cal-View.plist`

The calendar identifier persists across:
- ✅ App restarts
- ✅ System reboots
- ✅ macOS updates
- ✅ Calendar app changes

## UI/UX Design

### Calendar Picker Menu
- Shows all available calendars from EventKit
- Each calendar displays:
  - Color circle indicator
  - Calendar name
  - Checkmark for currently selected (blue)
- Divider separates calendars from reset option
- Matches existing dark theme design

### Settings Layout
```
┌─────────────────────────────────┐
│ General                         │
│  ┌───────────────────────────┐  │
│  │ Launch at Login    [Toggle]│  │
│  └───────────────────────────┘  │
│                                 │
│ Calendar Preferences            │
│  ┌───────────────────────────┐  │
│  │ Default Calendar for New  │  │
│  │ Events                    │  │
│  │                           │  │
│  │ ● Calendar Name    ▼      │  │
│  └───────────────────────────┘  │
│                                 │
│ About Cal View                  │
└─────────────────────────────────┘
```

## Benefits

### User Experience
- **Saves Time:** No need to select calendar every time
- **Fewer Mistakes:** Always creates events in your preferred calendar
- **Flexible:** Can still override on a per-event basis
- **Intuitive:** Uses native macOS calendar picker UX

### Developer Experience
- **Singleton Pattern:** Easy access from anywhere with `AppSettings.shared`
- **Type-Safe:** Uses EventKit's calendar identifiers
- **Observable:** Automatic UI updates with `@Published`
- **Extensible:** Easy to add more settings to `AppSettings`

## Edge Cases Handled

1. **Calendar Deleted:**
   - If saved default calendar no longer exists
   - Falls back to first available calendar
   - No error shown to user

2. **No Calendars Available:**
   - Settings shows empty menu
   - Create event remains disabled until calendar exists
   - Handled by existing validation

3. **Calendar Access Denied:**
   - Settings shows no calendars
   - Handled by existing authorization flow

4. **First Launch:**
   - No default calendar saved
   - Uses first available calendar (existing behavior)
   - User can set preference anytime

## Future Enhancements

Building on this foundation, you could add:

### More Calendar Settings
- Default event duration
- Default reminder time
- Default event availability (busy/free)
- Default alert type (notification/email)

### Smart Defaults
- Remember last-used calendar per event type
- Calendar suggestions based on time of day
- Calendar recommendations based on event title

### Bulk Actions
- Apply default calendar to multiple events
- Migrate events between calendars
- Duplicate events to multiple calendars

## Testing Checklist

- ✅ Set default calendar in settings
- ✅ Create event shows selected default calendar
- ✅ Change default calendar updates immediately
- ✅ Reset to "First Available Calendar" works
- ✅ Default persists after app restart
- ✅ Can still manually change calendar in create view
- ✅ Handles deleted default calendar gracefully
- ✅ Settings scrollable on smaller screens
- ✅ Calendar color indicators display correctly
- ✅ Checkmark shows current selection

## Code Examples

### Setting a Default Calendar
```swift
// From anywhere in the app
AppSettings.shared.defaultCalendarIdentifier = calendar.calendarIdentifier
```

### Getting the Default Calendar
```swift
if let identifier = AppSettings.shared.defaultCalendarIdentifier,
   let calendar = viewModel.availableCalendars.first(where: { 
       $0.calendarIdentifier == identifier 
   }) {
    // Use default calendar
}
```

### Clearing the Default
```swift
AppSettings.shared.clearDefaultCalendar()
```

## Resources

- [Apple Documentation: EKCalendar](https://developer.apple.com/documentation/eventkit/ekcalendar)
- [UserDefaults Best Practices](https://developer.apple.com/documentation/foundation/userdefaults)
- [Property Wrappers in SwiftUI](https://developer.apple.com/documentation/swiftui/state-and-data-flow)

---

**Implementation Date:** November 21, 2025  
**Version:** 1.2.0  
**Related Features:** Launch at Login, Calendar Selection
