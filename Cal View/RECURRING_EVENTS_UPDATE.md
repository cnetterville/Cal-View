# Recurring Events Support

## Overview
Added full support for recurring events with options to modify or delete just one occurrence or all future occurrences.

## Changes Made

### EventDetailView.swift
1. **Added recurring delete options**
   - When deleting a recurring event, user is presented with a choice:
     - "Delete This Event Only" - removes just this occurrence
     - "Delete All Future Events" - removes this and all future occurrences
     - "Cancel" - cancels the operation
   
2. **Visual recurring indicator**
   - Added a purple repeat icon (↻) with description when viewing recurring events
   - Shows frequency: "Repeats daily/weekly/monthly/yearly"
   - Shows interval if greater than 1: "Repeats every 2 weeks"

3. **Smart delete button**
   - Detects if event has recurrence rules using `event.hasRecurrenceRules`
   - Shows appropriate dialog (simple confirmation vs recurring options)

### EditEventView.swift
1. **Added recurring save options**
   - When saving changes to a recurring event, user can choose:
     - "Save This Event Only" - modifies just this occurrence
     - "Save All Future Events" - modifies this and all future occurrences
     - "Cancel" - cancels the save
   
2. **Added recurring delete options**
   - Same as EventDetailView for consistency
   - Available from the trash icon in the header

3. **Separated save logic**
   - `saveChanges()` - validates and checks for recurrence
   - `performSave(span:)` - executes the actual save with specified span

## User Experience

### Non-Recurring Events
- Delete button shows simple confirmation dialog
- Save button saves immediately after validation
- No change to existing workflow

### Recurring Events

#### When Viewing (EventDetailView)
- Purple repeat icon (↻) appears below time/date
- Shows recurrence pattern description
- Delete button opens choice dialog

#### When Editing (EditEventView)
- Save button opens choice dialog for recurring events
- Trash icon (header) opens choice dialog for recurring events
- All changes are validated before showing the dialog

## Technical Details

### EventKit Spans
Uses `EKSpan` enum with two options:
- `.thisEvent` - affects only the selected occurrence
- `.futureEvents` - affects this occurrence and all future ones

**Note:** `.futureEvents` does NOT affect past occurrences, only the current one forward.

### Recurrence Detection
```swift
event.hasRecurrenceRules // Bool
event.recurrenceRules // [EKRecurrenceRule]?
```

### Recurrence Description Logic
Parses the first recurrence rule to generate user-friendly text:
- Frequency: daily, weekly, monthly, yearly
- Interval: "every 2 weeks" if interval > 1
- Falls back to "Repeats" if unable to parse

## UI Components

### Confirmation Dialogs
- Used `.confirmationDialog()` for recurring event choices
- Used `.alert()` for simple confirmations
- All dialogs have clear, descriptive titles and messages

### Visual Indicators
- **Purple color** - recurring event indicator
- **Repeat icon** - system "repeat" symbol
- **12pt font** - consistent with other metadata displays
- **Positioned** - appears after time zone info, before divider

## Testing Checklist

- ✅ Delete non-recurring event (simple confirmation)
- ✅ Delete recurring event - this occurrence only
- ✅ Delete recurring event - all future occurrences
- ✅ Save changes to non-recurring event
- ✅ Save changes to recurring event - this occurrence only
- ✅ Save changes to recurring event - all future occurrences
- ✅ Cancel delete operation
- ✅ Cancel save operation
- ✅ Visual indicator appears for recurring events
- ✅ Visual indicator shows correct description
- ✅ Non-recurring events don't show indicator

## Future Enhancements

Possible additions:
- Option to edit "All Events" (including past ones) using `.allEvents` span
- More detailed recurrence descriptions (e.g., "Weekly on Mondays and Wednesdays")
- Visual indicator in event list for recurring events
- Ability to break a single occurrence from a series (detach)
- Recurrence rule editor (create/modify recurring events)

## Known Limitations

1. **Past events not affected**: When editing "All Future Events", past occurrences remain unchanged
2. **First rule only**: Only the first recurrence rule is used for the description
3. **Basic descriptions**: Complex recurrence patterns show simplified text
4. **No detach option**: Cannot convert a single occurrence to a standalone event

---

**Implementation Date:** November 21, 2025  
**Version:** 1.2.0
