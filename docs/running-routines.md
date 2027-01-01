---
status: current
---

# Running Routines

This page lists the outside records Routines runs on. The IDs and the DSN here
identify records and are not secret. Never put a private key or token in this
public repository, an issue, a pull request, or a log.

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
