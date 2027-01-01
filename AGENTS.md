# Project instructions

<!-- project-starter:begin -->
Project Starter manages this block; add project rules after it. Project rules
take precedence over this block and the foundation pages wherever they differ.

- Keep durable guidance and non-derivable context in [memory](memory/README.md),
  and designs, decisions, and research in [docs](docs/README.md). Before
  non-trivial work or writing memory, look up its topic with
  `bin/knowledge query "question" --no-rerank`, or an exact name with
  `bin/knowledge search "name"`, which finds only pages that hold every word.
  Then read results with `bin/knowledge get <path> -l 80`. Markdown sources are
  authoritative.
- If configured QMD fails, follow `~/AGENTS.md` for a failed knowledge search,
  repairing it as
  [search failures](docs/foundation/knowledge-search.md#search-failures)
  describes.
- Follow the [engineering policy](docs/foundation/engineering-policy.md):
  fewer dependencies, red-green tests for behavior changes, cohesive files and
  pages, checkout-isolated validation, and the latest stable toolchains.
- Run [checks](docs/foundation/engineering-policy.md#checks) by change:
  `bin/check --documents-only` for text, the relevant checks while editing
  code, and `bin/check --full` before merging or releasing production code
  unless an enforced CI gate runs it. Reuse passing results.
- Keep accepted decisions separate from proposals, and keep generated caches
  out of Git. Keep secrets out of public repositories only; a private one may
  commit them.
- Run `bin/setup` after cloning, `bin/doctor` to diagnose setup, and
  `bin/qmd-index` after uncommitted knowledge edits. Managed files listed in
  `.project-starter.json` change only through Project Starter or a recorded
  override with its reason.
<!-- project-starter:end -->

## Project

Routines is a native iPhone app, to be public on the App Store, for running
repeatable routines and checking off their tasks, with all data on the phone and
no server. It is in `ios/`, with its own [rules](ios/AGENTS.md) and
[guide](docs/ios-app.md). Read the [product brief](docs/product-brief.md) before
product work and the [architecture](docs/architecture.md) before technical work.

- **Model:** follow [Pantry Dates](https://github.com/jubishop/pantrydates), its
  sibling app, for whatever these pages leave open, such as structure, checks,
  and release steps.
- **Shared code:** improve the synced bundles, clip art included, in Project
  Starter, never in this repository's copy.
- **Commands:** the [development workflow](docs/development-workflow.md)
  describes this project's commands. Record new ones there, not here.
- **Mac checks:** run `bin/check --full` on a Mac before every push that changes
  the app. Hosted CI passes without checking it, and the push gate refuses such
  a push without a recorded pass.
- **Private details:** this repository is public. Keep the owner's real routines
  and tasks out of commits, docs, issues, tests, and screenshots, and all text
  typed into the app out of its reports and logs.
