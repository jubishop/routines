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

Follow the [check schedule](foundation/engineering-policy.md#checks). This
project has no application yet, so it has no `bin/check-application`, and
`bin/check --full` runs only the foundation checks. When application code
arrives, add `bin/check-application` and describe what it runs here.

The [`ios-app` bundle](ios-app/README.md#adopting)'s Swift checks and push gate
aren't wired in yet, since they need the Xcode project. Its settings in
`.project-starter.json` name the planned
[layout](architecture.md#repository-layout).

## Runtime and toolchain versions

No application runtime is declared yet; the foundation tools under
[Setup](#setup) are the only requirements. When the project adds a runtime or
toolchain, list its minimum supported version and where it is declared,
following the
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
