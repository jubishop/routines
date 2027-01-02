---
status: current
---

# iOS app guide

The native iPhone app in `ios/`, in Swift and SwiftUI for iOS 27, is built and
tested the way
[Pantry Dates](https://github.com/jubishop/pantrydates/blob/main/docs/ios-app.md)
is. [`ios/AGENTS.md`](../ios/AGENTS.md) holds its coding rules. Everything here
runs from the repository root on the command line, without opening Xcode. It
needs macOS 27 with Xcode 27 or later and an iOS 27 Simulator runtime, which
`xcodebuild -downloadPlatform iOS` installs.

So far a person can make, edit, and delete routines. RoutinesKit can also work
through runs of them, but no screen does that yet.
[jubishop/routines#1](https://github.com/jubishop/routines/issues/1) tracks the
rest.

## Layout

| Path | Contents |
| --- | --- |
| `ios/Routines.xcodeproj` | The Routines app, the RoutinesAppTests and RoutinesUITests targets, and the shared Routines scheme. |
| `ios/Config/` | The `.xcconfig` build settings. |
| `ios/Routines/` | The app target: the app lifecycle, its SwiftUI views, assets, and `Info.plist`. |
| `ios/Icons/` | The script that draws the [app icons](#app-icons). |
| `ios/RoutinesAppTests/` | Hosted tests, which run inside Routines Dev. |
| `ios/RoutinesUITests/` | XCUITest UI tests. |
| `ios/RoutinesKit/` | A local Swift package of everything but the views: `Sources/RoutinesKit` and `Tests/RoutinesKitTests`. |
| `ios/Routines.xctestplan` | The scheme's test plan, which the checks run. |
| `ios/ui-tests.json` | The [map](development-workflow.md#checks) from source files to UI tests. |

`Routines/`, `RoutinesAppTests/`, and `RoutinesUITests/` are synchronized
folders: a file added on disk joins its target with no `project.pbxproj` change.
RoutinesKit builds for macOS as well as iOS, so `swift test` runs its tests on
the Mac. It depends on GRDB, and by path on
[AppTelemetry](../Packages/AppTelemetry/README.md), the `ios-app` bundle's
Sentry package.

## Variants

The Debug configuration builds Routines Dev, and the Release configuration
builds Routines. Xcode builds local packages without optimization only under a
configuration named Debug, so the names stay Debug and Release.

| Setting | Routines Dev (Debug) | Routines (Release) |
| --- | --- | --- |
| Bundle ID | `com.artisanalsoftware.Routines.dev` | `com.artisanalsoftware.Routines` |
| Runs on | The Simulator | iPhones, through TestFlight and the App Store |
| Sentry | Never starts | Reports, except in the Simulator |
| [Icon](#app-icons) | `DevAppIcon`, light green | `AppIcon`, the app's deep green |

`Config/Base.xcconfig` holds the shared settings, `Dev.xcconfig` and
`Release.xcconfig` the variant values, and `Routines.xcconfig`,
`RoutinesAppTests.xcconfig`, and `RoutinesUITests.xcconfig` the target settings.
`Config/Version.xcconfig` holds the marketing version, and local builds are
build 1. The app target's Record Git Commit build phase writes the commit's full
SHA to the built `Info.plist` as `GitCommit`. `Routines/Info.plist` passes the
variant to the app, which reads it and the build's own values through
RoutinesKit's `AppConfiguration` and stops at launch when one is missing or
invalid.

## App icons

`swift ios/Icons/generate-app-icons.swift` draws both app icons into
`Routines/Assets.xcassets`: a white arrow looping around a checkmark, for
something done again and again, on the accent color's light-mode green,
`#096E53`, for Routines, and on a lighter green, `#2FA882`, for Routines Dev.
After changing the drawing, run it and commit the images. Each is one opaque
1024-pixel PNG, since App Store Connect rejects an icon with an alpha channel,
and iOS rounds the corners. `ROUTINES_APP_ICON` in each variant's `.xcconfig`
file picks the variant's icon. The drawing isn't an SF Symbol, since Apple's SF
Symbols license excludes app icons.

## Screens

`RoutinesView` lists the routines, or says what one is when there are none.
`RoutinesModel` follows the database, so each `RoutineRow` always shows
[where its routine stands](architecture.md#screens). Until the run screen exists,
tapping a routine opens its editor. Swiping or holding a row also offers that,
and deleting the routine, which asks first.

### The editor

`RoutineEditorView` is a sheet that keeps its changes in `RoutineEditorModel`
until the person saves them. It lists `StepRow`s, a flat form of the steps in
which a group is a row for its name, one for each task, and one for its end,
which shows the field that adds to the group. So what a task is dropped between
says which group it joins, if any. A tap on a row opens the task's or group's own
screen.

These held on iOS 27 on 2027-01-01, in UI tests in the Simulator:

- **No edit mode:** it makes VoiceOver read each row as its remove button, such as
  "Remove, Socks". A long press drags a row without it, and its VoiceOver actions
  move it.
- **Dropping at a group's end:** `moveDisabled()` on that row also refuses what is
  dropped just before it. So the model ignores a move of the row instead.
- **Return in a field that wraps:** it arrives as a line break in the text.
  `LineField` takes it out as the key is pressed, since by the time `onChange`
  runs, more letters may have been typed, and changing the text then mixes them
  up.
- **Return that moves the cursor:** SwiftUI moves it only after the letters that
  are already waiting, as when someone types fast while the app is busy, so those
  go to the field before. `LineField` therefore lays the window out at once, which
  moves it. That can't add a new group's field from within `onReceive`, and
  clearing the focus is late even so, so typing ends with `endEditing()`. SwiftUI
  learns as late that a tap moved the cursor, so the editor goes by the field that
  Return was pressed in, not by its focus.
- **Moving the cursor off the screen:** a list makes only the fields near the
  screen, and SwiftUI drops a move to one that it hasn't made, such as the field of
  the last of several pasted groups. So `LineField` then has the editor scroll there
  and lays the window out again. Past a name that fills the screen, even that can
  fail, so typing ends rather than go on in the wrong field.
- **The keyboard:** a field that moves down as it adds steps goes behind it, so
  each scrolls itself back into view, and the last one for tasks brings Add Group
  with it.

## Local database

RoutinesKit's `AppDatabase` opens a GRDB `DatabaseQueue` at
`Application Support/Database/db.sqlite` and runs the migrations in
`Migrations.swift` that it lacks. When it can't, the app says so in place of its
list, with another try. Dev empties its database when the schema changes, so a
migration can still change until a build that runs it ships.

| Tables | What they hold |
| --- | --- |
| `routine`, `routineStep`, `routineTask` | Each routine as it is now. |
| `run`, `runStep`, `runTask` | Each run's own copy, with its times and each task's state. `runStep.routineStepId` names the routine's step that it matches. |

A step without a `groupName` is a single task, its only one. Deleting a routine
deletes its runs too. `Run` holds the
[rules for a run](architecture.md#routines-and-runs), and `RunStorage.swift`
changes one only as they allow.

## Sentry

RoutinesKit's `SentryReporter` starts Sentry through AppTelemetry as the app
launches, in the [`routines-ios` project](running-routines.md#sentry). Only a
Release build on a device reports.

No report or log holds the text of a routine or task, which
`SentryReporterTests` and `LoggingTests` check on what the SDK would send and on
the source:

- **The app's failures:** a report and its log line hold what the app was doing,
  as `AppFailure` names it, and the error's domain and code. An error's
  description can quote a task, as a database error's does.
- **Crashes:** AppTelemetry's `crashText: .drop` removes
  [all of their text](../Packages/AppTelemetry/README.md#decisions), which can
  describe what is on screen.
- **Breadcrumbs:** screens and taps lose their titles and labels.

Reports have no ID for the person, the install, or the device.

## Run tests

`bin/check-ios` runs everything, and with `--landing`, only the UI tests a
change could affect; see [checks](development-workflow.md#checks). To run
RoutinesKit's tests on the Mac, by suite or by test:

```sh
swift test --package-path ios/RoutinesKit --filter LaunchModelTests
```

In the Simulator, name the target and suite with `-only-testing`; see
[focused runs](ios-app/README.md#focused-runs) for the other options:

```sh
bin/test-ios -only-testing:RoutinesUITests/LaunchTests
```

UI tests launch Routines Dev with environment settings that only Dev reads:

| Setting | Effect |
| --- | --- |
| `ROUTINES_DATA=fresh` | Starts from no database, as at first launch |
| `ROUTINES_DATA=sample` | Starts from made-up routines, one in each state that the list shows |
| `ROUTINES_DATA=broken` | Starts from a file that isn't a database, which can't be opened |
| `ROUTINES_ANIMATIONS=0` | Keeps UIKit's animations off, as [Pantry Dates explains](https://github.com/jubishop/pantrydates/blob/main/docs/ios-app.md#animations-in-ui-tests), and since a tap on a button that is still moving can miss it |

## Run the Dev app

Use a [muted Simulator of your own](ios-app/README.md#simulators-of-your-own)
rather than one another checkout may have booted. Add
`--device-type "iPhone Duo"` to see a screen on its inner display, which a UI
test opens with `XCUIDevice.shared.hinge?.angle = .pi`:

```sh
udid=$(bin/new-simulator routines-dev)
xcrun simctl boot "$udid"
env -u SDKROOT xcodebuild build -project ios/Routines.xcodeproj \
  -scheme Routines -destination "platform=iOS Simulator,id=$udid" \
  -derivedDataPath .build/xcode/dev
xcrun simctl install "$udid" \
  .build/xcode/dev/Build/Products/Debug-iphonesimulator/Routines.app
xcrun simctl launch "$udid" com.artisanalsoftware.Routines.dev
```

Run `xcrun simctl delete "$udid"` when you are done.
