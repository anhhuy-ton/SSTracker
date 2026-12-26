# SSTracker

An iOS app that notifies you when you get close to a place you've picked on the map.

Built with SwiftUI and MapKit, with no third-party dependencies.

## Features

- **Pick a place** by tapping the map or searching for a name or address.
- **Set the alert distance** from 100 m to 2 km, shown as a circle on the map.
- **Write your own message** for the notification, such as "Buy milk".
- **Save several places** and turn each alert on or off. Up to 20 can be on at once, which is the iOS limit.
- **Move a place** by holding its pin and dragging it.
- **See how far away you are** from each saved place while the app is open.
- **Reinstall Reminder widget** for the Home Screen and Lock Screen, counting down the days until the installed build expires. This is useful with a free Apple ID, where apps stop opening after 7 days.

## Requirements

- iOS or iPadOS 26.5 or later
- A version of Xcode that includes the iOS 26.5 SDK or later

## Getting started

1. Clone the repository and open the project:

   ```bash
   git clone https://github.com/anhhuy-ton/SSTracker.git
   cd SSTracker
   open SSTracker.xcodeproj
   ```

2. To run on a device, select your own team under **Signing & Capabilities** for the `SSTracker` and `SSTrackerWidget` targets. Change the bundle identifiers if Xcode says they're taken. The widget's identifier must start with the app's.
3. Choose the `SSTracker` scheme and run.
4. Allow location access with **Precise Location** on, and allow notifications when you save your first place.

## How it works

Each active place is handed to iOS as a location-triggered notification (`UNLocationNotificationTrigger` with a `CLCircularRegion`). The system does the monitoring, so alerts don't depend on the app running, and "While Using the App" location access is enough.

An alert fires each time you enter the circle. If you're already inside when you save a place, you'll be alerted the next time you arrive.

Places are stored on the device in `UserDefaults`. The app has no server or account. Maps, search and place names come from Apple's MapKit.

## Project structure

| Path | Contents |
| --- | --- |
| `SSTracker/ContentView.swift` | The map, pins and bottom panel |
| `SSTracker/TrackerModel.swift` | Saved places, kept in sync with their alerts |
| `SSTracker/ProximityAlerts.swift` | Builds and schedules the notifications |
| `SSTracker/LocationProvider.swift` | Location permission and live position |
| `SSTrackerWidget/` | The Reinstall Reminder widget |
| `SSTrackerTests/`, `SSTrackerUITests/` | Unit and UI tests |
| `Design/` | App icon artwork |

## Tests

Press **⌘U** in Xcode, or run the unit tests from the command line with a simulator you have installed:

```bash
xcodebuild test -project SSTracker.xcodeproj -scheme SSTracker \
  -destination 'platform=iOS Simulator,name=<simulator name>' \
  -only-testing:SSTrackerTests
```
