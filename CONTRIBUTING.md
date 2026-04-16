# Contributing to oss-contrib

Thanks for considering a contribution. A few notes before you open a PR.

## What this plugin is for

Running the 13-stage OSS contribution audit pipeline from a Claude Code session. If you're proposing a change that doesn't serve that use case, file an issue first and let's talk about scope.

## Ways to contribute

### Fix a bug

1. File an issue with a clear repro (what you ran, what you expected, what actually happened).
2. Wait for triage. Some bugs are environment-specific (Windows paths, jq version, etc.) and not worth fixing at the plugin level.
3. Open a PR that links the issue with `Closes #N`.

### Add an ecosystem hint

If the plugin doesn't know about your stack (e.g. Elixir, Kotlin, Crystal), you can add a hint file under `rules/hints/`. Follow the shape of `node-ts.md` or `rust-pgrx.md`.

An ecosystem hint is most useful when you have a real example of a bug-class that's specific to that stack. Generic "here's how you run tests in X" advice belongs elsewhere.

### Add a starter scaffold

Starter reproducer projects live at `starters/reproducers/<stack>/`. A starter should be the absolute minimum for that ecosystem. Look at `starters/reproducers/node-min/` for the expected level of detail.

### Improve a rule file

Rules in `rules/` govern how the pipeline behaves. Changes here affect every audit. Be conservative, cite real evidence (sessions where the current rule failed), and don't stack one rule on top of another without considering the interaction.

## PR discipline

- Match the existing commit style (conventional commits, lowercase subject, imperative mood)
- One fix per PR. Don't bundle.
- Link every PR to an issue.
- If you touched a shell script, test it on your host before pushing.
- Run `claude plugin validate .` before pushing.

## Style

The plugin ships a banned-words list at `templates/banned-words.txt` for prose in commits, PR descriptions, issue bodies, and any text output the skills produce. Same rules apply to contributions here.

Summary: natural, specific, no AI-tells (`delve`, `crucial`, `testament`, etc.). Read `rules/writing-style.md` for the full list.

## Testing

- `claude plugin validate /path/to/oss-contrib` — structural validation
- `bash scripts/probe-repo.sh <some-repo>` — smoke-test the probe
- `bash scripts/findings-write.sh test-audit init '{...}'` — smoke-test state writes

End-to-end tests require a running Claude Code session and a target repo. The validation plan in the project memory (`reference_validation_plan.md`) walks through it.

## License

Contributions land under the MIT license (see `LICENSE`).

## Questions

Open a discussion or an issue. This plugin is actively being dogfooded; the maintainer is in and out of real audits using it.
