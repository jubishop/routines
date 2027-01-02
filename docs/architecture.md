---
status: current
---

# Architecture

Routines is a native iPhone app that is to keep everything in a database on the
phone, built the way [Pantry Dates](https://github.com/jubishop/pantrydates) is.
The [product brief](product-brief.md) says what it is to do, and the
[iOS app guide](ios-app.md) describes what is built. The owner made these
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

A run is its own copy of the routine's name, steps, groups, tasks, and notes, not
marks on the routine. That is what lets the person edit a routine during a run,
add a task to one run only, and open a past run as it was. The rules for which step is
current, what can be checked, and when a run is finished belong in the package,
apart from the views, where fast tests cover them (agent).

These details of the [product brief](product-brief.md#runs)'s rules are the
agent's, from 2027-01-01:

- **Reopening:** any done or skipped task can be reopened, even in a step after
  the current one.
- **Adding to the run:** a task can join any group with an open task, or become a
  step at or after the current one. A finished run takes one only after its last
  step, and is then unfinished again.
- **Adding to the routine:** the task goes in the matching place as long as the
  routine has the same steps in the same order as the run, apart from those added
  for the run only. New names and notes, and changes to a group's tasks, don't
  count. Otherwise it becomes the routine's last step, even when it joined a group
  in the run.
- **Nothing to do:** a run of a routine with no tasks is finished as it starts.
- **Deleting a routine** deletes all its runs, even one in progress.

## Screens

These are the agent's, from 2027-01-01:

- **The list's order:** routines in progress come first, and each part goes by
  name.
- **Where a routine stands:** "In progress, 3 of 14 done, 1 skipped", with skipped
  tasks counted apart from done ones, as the run screen's mockup does, then
  "Finished" until the person clears the run. After that, "Last done 5 weeks ago"
  gives the age in the largest unit that it is at least two of.
- **Nothing is kept until Save** in the editor, and closing it with changes asks
  first. Saving also adds what its fields still hold.
- **Deleting a group** that holds tasks asks whether they go too.

## Clip art

Routine pictures come from Project Starter's [`clip-art`](clip-art/README.md)
bundle, whose drawings come in sets. Routines takes two, in this order:
`universal`, for things any app might picture, and `household`, for supplies and
jobs around the home. It leaves out `groceries`, whose food and drink don't suit a
routine.

On 2026-12-29 the bundle had one set of about 430 grocery and household supplies,
with no suitcase, bathtub, or car. The owner chose to split it, so that each app
takes the sets that suit it, over giving routines emoji or Apple's symbols
([jubishop/project-starter#326](https://github.com/jubishop/project-starter/issues/326)).
Project Starter 4.60.0 then drew `universal`, such as a suitcase, a car, and a
paw print, and added jobs around the home to `household`
([jubishop/project-starter#327](https://github.com/jubishop/project-starter/issues/327)).
`universal` names the checklist as the
[fallback](clip-art/README.md#using-the-drawings), which suits any routine, so the
app need not name its own.

## Repository layout

The bundle settings in `.project-starter.json` name these paths (agent):

- `ios/`: the app, its Xcode project, and its tests.
- `ios/RoutinesKit/`: the Swift package with the database, the rules for runs, and
  the views' models.
- `Packages/`: the bundles' AppTelemetry and ClipArt packages.
