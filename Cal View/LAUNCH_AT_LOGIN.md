# Launch at Login Feature

## Overview

Cal View now supports **Launch at Login** functionality, allowing the app to automatically start when you log into your Mac. This is perfect for a menubar app that you want to always have available.

## Implementation Details

### Files Added

1. **LaunchAtLoginManager.swift**
   - Uses Apple's modern `SMAppService` API (macOS 13+)
   - Observable class that manages the launch at login state
   - Provides async methods for enabling/disabling the feature
   - Automatically updates status to reflect current state

2. **SettingsView.swift**
   - Clean, user-friendly settings interface
   - Toggle switch for Launch at Login
   - Consistent with Cal View's dark theme design
   - Includes helpful description text

### Files Modified

1. **ContentView.swift**
   - Added `@StateObject` for `LaunchAtLoginManager`
   - Added `showSettings` state variable
   - Integrated SettingsView into the navigation flow
   - Updated frame size to accommodate settings view

2. **EventListView.swift**
   - Added `showSettings` binding parameter
   - Added gear icon button for accessing settings
   - Button placed between Refresh and Quit buttons

3. **README.md**
   - Updated features list
   - Added usage instructions for new settings feature

## How to Use

### For Users

1. **Open Settings:**
   - Click the Cal View icon in your menubar
   - Click the gear icon (⚙️) in the top-right area of the event list
   
2. **Enable Launch at Login:**
   - Toggle the "Launch at Login" switch to ON
   - The setting takes effect immediately
   
3. **Disable Launch at Login:**
   - Open Settings again
   - Toggle the switch to OFF
   - Cal View will no longer start automatically

### Technical Notes

- **API Used:** `SMAppService.mainApp` (ServiceManagement framework)
- **Minimum macOS:** macOS 13.0+ (Ventura)
- **Permissions:** No additional permissions required
- **System Integration:** Uses the official Apple API for login items

## Benefits

### User Experience
- **Always Available:** Cal View is ready when you need it
- **Zero Friction:** No need to manually launch the app
- **Native Integration:** Uses Apple's recommended API
- **Reliable:** Survives system updates and restarts

### Developer Experience
- **Modern API:** No deprecated code or workarounds
- **Type-Safe:** Swift-native implementation
- **Observable:** Uses SwiftUI's `@Published` for reactive updates
- **Error Handling:** Gracefully handles failures

## Architecture

```swift
LaunchAtLoginManager
├── @Published var isEnabled: Bool
├── private let service: SMAppService
├── func updateStatus()
└── func toggle() async
```

The manager:
1. Initializes by checking current login item status
2. Publishes state changes for SwiftUI bindings
3. Handles enable/disable operations asynchronously
4. Reverts UI state if registration fails

## UI Design

The Settings view follows Cal View's design language:
- **Dark theme** with semi-transparent backgrounds
- **White text** with opacity variations for hierarchy
- **Rounded rectangles** for cards and containers
- **Icon + text** for clear labeling
- **Helpful descriptions** for user guidance

## Testing Checklist

- ✅ Toggle switch enables launch at login
- ✅ Toggle switch disables launch at login
- ✅ Setting persists across app restarts
- ✅ App launches automatically after login (when enabled)
- ✅ Settings view opens from gear icon
- ✅ Settings view closes with X button
- ✅ UI reflects current state accurately
- ✅ Error handling prevents invalid states

## Future Enhancements

Possible additions to the Settings view:
- Calendar sync preferences
- Theme customization options
- Default calendar selection
- Notification preferences
- Keyboard shortcuts
- App behavior preferences
- About section with version info

## Troubleshooting

### Issue: Toggle doesn't stay enabled
**Solution:** Ensure your app is properly signed and has valid entitlements

### Issue: App doesn't launch at login
**Solution:** Check System Settings → General → Login Items to verify Cal View is listed

### Issue: Settings button doesn't appear
**Solution:** Make sure you've rebuilt the project after adding the new files

## Code Example

To integrate similar functionality in your own app:

```swift
import ServiceManagement

@MainActor
class LaunchAtLoginManager: ObservableObject {
    @Published var isEnabled: Bool = false
    private let service = SMAppService.mainApp
    
    init() {
        updateStatus()
    }
    
    func updateStatus() {
        isEnabled = service.status == .enabled
    }
    
    func toggle() async {
        do {
            if isEnabled {
                try await service.unregister()
            } else {
                try service.register()
            }
            updateStatus()
        } catch {
            print("Error: \(error)")
            updateStatus()
        }
    }
}
```

## Resources

- [Apple Documentation: SMAppService](https://developer.apple.com/documentation/servicemanagement/smappservice)
- [Human Interface Guidelines: Settings](https://developer.apple.com/design/human-interface-guidelines/settings)
- [ServiceManagement Framework](https://developer.apple.com/documentation/servicemanagement)

---

**Implementation Date:** November 21, 2025  
**Version:** 1.2.0
