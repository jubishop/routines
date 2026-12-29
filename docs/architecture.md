---
status: current
---

# Architecture

Routines is to be a native iPhone app that keeps everything in a database on the
phone, built the way [Pantry Dates](https://github.com/jubishop/pantrydates) is.
The [product brief](product-brief.md) says what it does. The owner made these
decisions on 2026-12-29, except those marked as the agent's.

## Stack

- **Like Pantry Dates:** the owner asked for the app to work much as it does. So
  it uses SwiftUI and Swift 6 for iOS 27, [GRDB](https://github.com/groue/GRDB.swift)
  over SQLite with migrations, and a Swift package for everything but the views.
- **No server, account, or sync:** each person's data stays on their iPhone, whose
  iCloud backup can cover it, so the owner has no server to pay for as
  [more people use it](product-brief.md#who-it-is-for). Adding sync later would
  mean reworking how data is stored.
- **App Store:** it is to be public there, after TestFlight, so `appStore` is
  `true`. TestFlight versions stay below 1.0, such as 0.1.0, so that the first
  public one can be 1.0 (agent).
- **Sentry (agent):** crashes and errors go to Sentry through the `ios-app`
  bundle's AppTelemetry, as in Pantry Dates, never with the names or notes of
  routines or tasks. Crash text is dropped for the same reason. Reports carry no
  ID for the person, install, or device, and a switch in the app turns them off.

## Routines and runs

A run is its own copy of the routine's steps, groups, tasks, and notes, not marks
on the routine. That is what lets the person edit a routine during a run, add a
task to one run only, and open a past run as it was. The rules for which step is
current, what can be checked, and when a run is finished belong in the package,
apart from the views, where fast tests cover them (agent).

## Clip art

Routine pictures come from Project Starter's [`clip-art`](clip-art/README.md)
bundle. On 2026-12-29 its one set held about 430 grocery and household supplies,
with no suitcase, bathtub, or car. The owner chose to split it into sets, such as
a universal one, groceries, and household tasks, so that each app takes the ones
that suit it, over giving routines emoji or Apple's symbols. That work belongs to
Project Starter, in
[jubishop/project-starter#326](https://github.com/jubishop/project-starter/issues/326)
and [#327](https://github.com/jubishop/project-starter/issues/327), and routine
pictures wait for it.

## Repository layout

The bundle settings in `.project-starter.json` already name these paths (agent):

- `ios/`: the app, its Xcode project, and its tests.
- `ios/RoutinesKit/`: the Swift package with the database, the rules for runs, and
  the views' models.
- `Packages/`: the bundles' AppTelemetry and ClipArt packages.
