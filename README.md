# Routines

A native iPhone app for things you do again and again, such as packing for a
trip or cleaning a hot tub. You define a routine once, run it, and check off
each task as you go, so you can see what is done and what is left. When you
want to do it again, you clear it and start over. Your routines stay on your
phone, with no account or server. It is to be public on the App Store.

The app can't hold a routine yet.
[jubishop/routines#1](https://github.com/jubishop/routines/issues/1) tracks the
first version. The [product brief](docs/product-brief.md) says what it is to do,
the [architecture](docs/architecture.md) how it is built, and the
[iOS app guide](docs/ios-app.md) how to run it. It needs iOS 27 and Xcode 27.

## Development

Run `bin/setup` after cloning; it needs Git, Python 3, and QMD, plus direnv
when the project has an `.envrc`. See the
[development workflow](docs/development-workflow.md) for this project's
commands and the [check schedule](docs/foundation/engineering-policy.md#checks)
for when to run `bin/check --documents-only`, `bin/check`, and
`bin/check --full`. The checks need ShellCheck; `bin/doctor` diagnoses setup.

Hosted projects record their primary remote in
[Git remotes](docs/git-remotes.md); `bin/setup` never publishes repositories.

## Knowledge

- [Memory](memory/README.md): durable guidance and non-derivable context.
- [Docs](docs/README.md): designs, decisions, research, and reference guides.

Track work in the project's issue tracker. This project uses [Project Starter](https://github.com/jubishop/project-starter);
`.project-starter.json` records its release.

## License

Routines is released under the [MIT License](LICENSE). Project Starter files
keep their own license in [LICENSE.project-starter](LICENSE.project-starter).
