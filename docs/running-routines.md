---
status: current
---

# Running Routines

This page lists the outside records Routines runs on. The IDs and the DSN here
identify records and are not secret. Never put a private key or token in this
public repository, an issue, a pull request, or a log.

## Apple Developer

Both App IDs belong to Apple developer team `34TKMKM889`. They were registered
on 2027-01-01 for
[jubishop/routines#3](https://github.com/jubishop/routines/issues/3), through the
App Store Connect API with the "Agents" key [below](#app-store-connect).

| Record | Purpose |
| --- | --- |
| App ID `com.artisanalsoftware.Routines`, named "Routines", resource ID `B458JN79H9` | The Release app |
| App ID `com.artisanalsoftware.Routines.dev`, named "Routines Dev", resource ID `59K62G52LW` | The Dev variant |

Their only capability is In-App Purchase, which Apple turns on for every explicit
App ID. The app sends no pushes, so it has no push key.

## App Store Connect

These were created on 2027-01-01 for the same issue, except the API key, which
the owner's other apps also use.

| Record | Purpose |
| --- | --- |
| App "Routines: Repeat Checklists", Apple ID `6855236414`, SKU `routines-ios`, primary locale `en-US` | The app record for TestFlight and the App Store, on the Release App ID, created with an empty version 1.0 |
| TestFlight internal group "Routines team", ID `52f6e933-ac0e-4d56-b475-7ff45fdb1c70` | Internal testing, with access to every build |
| API key "Agents", key ID `A9CMX47R79`, Admin role | The team key; its `.p8` file stays on the owner's Mac at the path in `ASC_KEY_PATH`, and the owner's shell exports `ASC_KEY_ID` and `ASC_ISSUER_ID` |

**App name:** Apple accepted the public name that the
[product brief](product-brief.md#who-it-is-for) gives. It can change until 1.0 is
submitted.

**Testers:** the owner is the group's only tester. Apple invites no one while a
group has no build, so the first `bin/testflight` release sends the invitation.

**Website-only steps:** the API refuses to create apps or change App Privacy, so
both went through the owner's signed-in Safari, as same-origin requests to App
Store Connect's internal `/iris/v1` API with the request bodies that
[fastlane](https://github.com/fastlane/fastlane/blob/master/spaceship/lib/spaceship/connect_api/tunes/tunes.rb)
sends. The app came from `POST /iris/v1/apps`.

### App Privacy

These answers were published on 2027-01-01. No one sees them until 1.0 is public.
Each is used for App Functionality only, not linked to the person, and not used
for tracking, as in Pantry Dates, whose
[release note](https://github.com/jubishop/pantrydates/blob/main/memory/reference-app-store-release.md#app-privacy)
says what each covers and why:

- Crash Data
- Performance Data
- Other Diagnostic Data
- Customer Support

To change them, add with `POST /iris/v1/appDataUsages` or remove with `DELETE` on
one's ID, then publish by setting `published` with
`PATCH /iris/v1/appDataUsagesPublishState/6855236414`. Read them back from
`/iris/v1/apps/6855236414/dataUsages?include=category,purpose,dataProtection`,
which without `include` names none of the answers, and whether they are published
from `/iris/v1/apps/6855236414/dataUsagePublishState`.

The privacy policy URL, which the API can set, is
`https://github.com/jubishop/routines/blob/main/PRIVACY.md`.
[jubishop/routines#12](https://github.com/jubishop/routines/issues/12) is to add
that page.

## Sentry

Routines' two records are in Sentry organization `artisanal-software`, under team
`artisanal-software`. Both were created on 2027-01-01 for
[jubishop/routines#4](https://github.com/jubishop/routines/issues/4).

| Record | Purpose |
| --- | --- |
| Project `routines-ios` (Apple iOS), ID `4512703867846656` | The app's crashes, errors, and feedback |
| Internal integration "routines GitHub Sentry intake", slug `routines-github-sentry-intake-323442`, with `org:read`, `project:read`, `event:read`, and `event:write` | Its token, ID `11419788`, is the `SENTRY_AUTH_TOKEN` secret of this repository's GitHub `sentry` environment, which accepts only `main`, for the [daily intake](development-workflow.md#sentry-intake-and-triage); no other copy exists |

The project's DSN is public, because every Release build is to contain it:

```text
https://6408eadb9337c5bd4ec9d5d9385719ec@o4508469263663104.ingest.us.sentry.io/4512703867846656
```

**Privacy:** the project has data scrubbing and IP address scrubbing on, the
rule that removes the sender's location, and AI feedback spam detection off.
Keep them so, as the bundle's
[setup](../.agents/scripts/sentry-cli/README.md#setup) explains.

**Intake token:** Sentry mints an integration's tokens only for a signed-in
session, so this one came from the owner's signed-in Safari, through Sentry's
`POST /api/0/sentry-apps/<slug>/api-tokens/`. The API, with the owner's user
token, did the rest. To replace the token, mint a new one the same way, store it
with `gh secret set SENTRY_AUTH_TOKEN --env sentry`, and delete the old one.
