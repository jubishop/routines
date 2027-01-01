---
status: current
---

# Development workflow

This page records this project's own commands and integrations. Shared rules
are in the [foundation pages](foundation/README.md).

## Setup

```sh
bin/setup
bin/doctor
bin/check --full
```

Setup needs Git, Python 3, and QMD, plus direnv when the project has an
`.envrc`, and checks also need ShellCheck; see
[required tools](foundation/knowledge-search.md#required-tools).
`bin/setup` then runs an executable `bin/setup-application`, when present, for
application dependencies such as `npm ci`; a new worktree runs it too.
Create `.envrc` only when the project needs environment settings, and review
it before running `direnv allow`; search does not need it.

## Checks

Follow the [check schedule](foundation/engineering-policy.md#checks).
`bin/check --full` runs `bin/check-application`, which on a Mac runs
`bin/check-ios --landing --reuse`, from the
[`ios-app` bundle](ios-app/README.md). That checks the Swift formatting, runs
RoutinesKit's tests on the Mac, builds the Release app, and runs the test plan on
an iPhone Simulator: its package and hosted tests, and the UI tests of the
screens a change touches. It fails on any warning, and skips all of it when the
same files passed in the last 7 days.

[`ios/ui-tests.json`](../ios/ui-tests.json) maps each UI test class to the files
it tests most directly, as [landing checks](ios-app/README.md#landing-checks)
describes. A new class needs its entry there. `bin/check-ios` alone runs every
UI test, as each release does first.

- **Push gate:** `bin/pre-push-application` refuses a push that changes the app,
  or the settings its check reads, without a recorded pass.
- **Second Mac:** `git config routines.testHost mac-mini` runs the checks on the
  Mac mini, and `bin/check-ios --here` keeps them on this one.
- **Hosted CI:** [the workflow](../.github/workflows/check.yml) runs
  `bin/check --full` on Linux, where it has only the foundation checks. The push
  gate covers the app.

## Runtime and toolchain versions

The app targets iOS 27 or later, set by `IPHONEOS_DEPLOYMENT_TARGET` in
`ios/Config/Base.xcconfig`, and its checks need macOS 27 with Xcode 27 or later.
GRDB is pinned to an exact release in `ios/RoutinesKit/Package.swift`, so move it
to each new release deliberately. Follow the
[version policy](foundation/engineering-policy.md#runtime-and-toolchain-versions).

## Deployment

Nothing deploys yet, and there is no server to deploy. The app is to ship to
TestFlight and then the App Store with the
[`ios-app` bundle](ios-app/README.md#releases)'s release commands. When the
project first deploys, describe how it deploys, how nonfunctional changes skip
deployment, and the manual override, following the
[deployment policy](foundation/engineering-policy.md#deployment-decisions).

## Sentry intake and triage

The `ios-app` bundle's
[Sentry intake](../.agents/scripts/sentry-cli/README.md) tracks each unresolved
error and feedback item of `routines-ios` in a GitHub issue, each morning or on
`gh workflow run sentry-intake.yml`, with the token that
[Running Routines](running-routines.md#sentry) records. `bin/snissue` and
`bin/snfeedback` list the unresolved items and start an agent on the one picked.
They need the [`sentry` CLI](https://cli.sentry.dev) signed in.

## Project Starter

`.project-starter.json` records the installed Project Starter release, the
hashes of its managed files, and any
[bundles](foundation/engineering-policy.md#project-starter-bundles) the
project enables, with their settings. Update them with Project Starter's
`bin/sync`, and record any intentional local change as an override with its reason.
