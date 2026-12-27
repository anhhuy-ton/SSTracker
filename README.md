# SSTracker

An iOS app that notifies you when you get close to a place you've picked on the map.

Built with SwiftUI, MapKit and [Atlas Design](https://github.com/anhhuy-ton/atlas-design), in the black and purple of Xcode's Midnight theme.

## Features

- **Pick a place** by tapping the map or searching for a name or address.
- **Set the alert distance** from 100 m to 2 km, shown as a circle on the map.
- **Write your own message** for the notification, such as "Buy milk".
- **Save several places** and turn each alert on or off. Up to 20 can be on at once, which is the iOS limit.
- **Move a place** by holding its pin and dragging it.
- **See how far away you are** from each saved place while the app is open.
- **Settings tab** with the date the app was installed, the date it expires and the days left.
- **Daily expiry notification** at 7 pm with the days left before the installed build stops opening. Open the app once after each install to schedule it.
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

The app and widget targets only launch things. The code is in `Modules/`, a local Swift package with one module per part of the app. Screens follow MVVM: the view draws, its view model holds the state and decides what happens.

| Path | Contents |
| --- | --- |
| `SSTracker/`, `SSTrackerWidget/` | The app and widget entry points |
| `Modules/Sources/PlacesMap/` | The map screen: `PlacesMapView`, `PlacesMapViewModel`, pins and panels |
| `Modules/Sources/PlaceSearch/` | The search screen and its view model |
| `Modules/Sources/AppSettings/` | The Settings tab and its view model |
| `Modules/Sources/Tracking/` | Saved places, their alerts, and location. No UI |
| `Modules/Sources/ReinstallReminder/` | The Reinstall Reminder widget and the daily expiry notification |
| `Modules/Sources/AppTheme/` | The Midnight theme for Atlas Design |
| `SSTrackerTests/`, `SSTrackerUITests/` | Unit and UI tests |
| `Design/` | App icon artwork |

## Tests

Press **⌘U** in Xcode, or run the unit tests from the command line with a simulator you have installed:

```bash
xcodebuild test -project SSTracker.xcodeproj -scheme SSTracker \
  -destination 'platform=iOS Simulator,name=<simulator name>' \
  -only-testing:SSTrackerTests
```
