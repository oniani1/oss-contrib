# oss-contrib

A Claude Code plugin that runs a multi-round OSS contribution pipeline on any repo. Repo-agnostic. Self-provisioning. Honest about what it has and hasn't verified.

Most bug-hunt tools do one pass and declare findings. This one runs 7 to 12 rounds per finding from different angles, and labels each by the rounds it survived. A finding with all 12 labels is ready to file as a PR. A finding with 3 is "source-only" and the report says so.

## Quick start

```bash
# Clone and install (v0.1.0, local marketplace)
git clone https://github.com/oniani1/oss-contrib.git
cd oss-contrib
claude plugin marketplace add . --scope user
claude plugin install oss-contrib@oss-contrib-dev --scope user
# Restart Claude Code so skills/commands load
```

Then in any Claude Code session:

```
/oss-audit <github-url-or-cwd>
```

Walk through the 13 stages. Review findings. Decide which ones to file as PRs, which to file as issues, which to skip. The plugin never auto-files anything.

## Requirements

- **Claude Code** (the plugin host)
- **git** and **bash**
- **jq** for JSON manipulation: `apt install jq` / `brew install jq` / `winget install jqlang.jq`
- **Docker** (optional; required for stages 10-12 live verification)

Language-specific toolchains (cargo, node, python, go, ...) are probed at stage 2 and the plugin asks your consent before installing anything missing.

## The pipeline

```
RECONNAISSANCE
  1  Survey                    repo profile + existing issues/PRs + monorepo enum
  2  Toolkit + provisioning    tool probe + install consent

DISCOVERY
  3  First-pass parallel scan  4 agents concurrent: code / CI / security / ecosystem
  4  False-positive filter     6-category catalog walk
  5  Source re-read on main    verify still present and reachable
  6  Peer review               fresh agent re-examines each survivor

PATTERN PROPAGATION
  7  Propagation scan          "does this pattern exist elsewhere?" (max 2 rounds)

REPRODUCTION
  8  Reproducer build          ad-hoc per repo; byte-identical code copy
  9  Offline reproduction      build + run without live infra
  10 Live verification         Docker + real services + run
  11 Boundary testing          varied inputs, TZ, locale, concurrency

FIX VERIFICATION
  12 Fix proposal + 6 sub-stages
     12a  Behavioral           bug flips offline
     12b  Live regression      bug flips live + existing tests still pass
     12c  Boundary re-test     fix handles stage 11 inputs
     12d  Static               lint / clippy / mypy / eslint clean
     12e  Scope                diff stat minimal, no scope creep
     12f  Peer review          fresh agent reviews the fix

REPORTING
  13 Honest report             ranked + evidence labels + fix-or-issue routing
```

## Commands

| Command | Purpose |
|---|---|
| `/oss-audit <target> [flags]` | Full pipeline |
| `/oss-audit resume` | Continue from state file |
| `/oss-scan` | Stage 3 only |
| `/oss-propagate` | Stage 7 only |
| `/oss-repro <F-id>` | Stages 8-9 for one finding |
| `/oss-verify <F-id>` | Stages 10-11 for one finding |
| `/oss-fix-verify <F-id>` | Stage 12 for one finding |
| `/oss-report` | Re-render stage 13 report |
| `/oss-resume` | Alias for `/oss-audit resume` |

## Flags

```
/oss-audit <target>
   [--stages=<named,list>]    run only these stages
   [--skip=<named,list>]       run all except these
   [--packages=<list>]         monorepo: scope to these packages
   [--budget=<time>]           wall-time cap, e.g. 30m, 2h
   [--max-findings=<n>]        stop scanning after N live-verified findings
   [--no-fix]                  skip stage 12, report without proposed fixes
   [--fix-only=<F001,...>]     propose fixes only for these ids
   [--auto]                    don't pause at interrupt points
```

## Evidence labels

Each finding accumulates labels as it survives rounds:

```
source-only            scan + filter + source re-read passed
peer-reviewed          independent agent confirmed
propagation-scanned    stage 7 ran (0 or N siblings surfaced)
repro-proven           reproducer compiled, bug manifested offline
live-verified          bug manifested against live infra
boundary-tested        characterized under varied inputs
fix-verified-offline   fix flips behavior offline
fix-verified-live      fix flips behavior live + no regressions
fix-verified-boundary  fix handles boundary cases
fix-lint-clean         static checks pass
fix-scope-minimal      diff stat within bounds
fix-peer-reviewed      independent agent agrees fix is minimal
```

The report sorts by label count. Drops get explicit reasons.

## State file

Every run writes `./<audit-id>/findings.json` in your cwd. The orchestrator reads and writes this between stages. If the pipeline pauses at an interrupt point, `/oss-audit resume` reads the state and continues.

Schema: `rules/state-file-schema.md`.

## Interrupt points

Pipeline pauses at 5 natural breakpoints unless `--auto` is set:

1. After stage 2 (toolkit consent)
2. After stage 6 (review peer-review outcome)
3. After stage 7 (triage expanded finding set)
4. After stage 11 (pick which findings to propose fixes for)
5. After stage 12 (review fixes, decide file vs skip)

## Graceful degradation

- No Docker? Stages 10-12 skip. Report labels findings as source-only or repro-proven only.
- No hint file for your ecosystem? Stages 1-5 still work on source alone.
- Subagent fails? Logged to `stages_degraded`, pipeline continues with other agents' output.

## Project structure

```
oss-contrib/
├── .claude-plugin/
│   ├── plugin.json            # plugin manifest
│   └── marketplace.json       # self-marketplace for local install
├── skills/                    # 11 skills (orchestrator + 10 stages)
├── agents/                    # 12 subagent definitions
├── rules/
│   ├── pipeline.md            # 13-stage spec
│   ├── false-positives.md     # 6-category catalog
│   ├── verification-depth.md  # 12-label evidence spec
│   ├── state-file-schema.md   # findings.json contract
│   ├── writing-style.md       # no AI-tells, natural prose
│   ├── issue-pr-discipline.md # issue-before-PR, Closes #, timing
│   ├── scope-discipline.md    # small fixes, no bundling
│   └── hints/                 # ecosystem-specific (node-ts, rust-pgrx, gh-actions)
├── scripts/                   # 8 shell helpers (probe, detect, findings, style-check)
├── starters/                  # reproducer scaffolds, Dockerfiles, compose files
├── commands/                  # 8 slash command definitions
└── templates/
    └── banned-words.txt       # prose style enforcement source
```

## What it does NOT do

- Automatically file issues or PRs. You decide.
- Install tools without consent.
- Claim findings are real that it couldn't verify.
- Pretend the pipeline covers every failure mode.

## Why a plugin, not a skill or service

A skill is one markdown file. We need 11 skills, 12 subagents, shell scripts, starter templates, hint files, and slash commands. A plugin is the container for all of that.

A standalone service would duplicate what Claude Code already provides: LLM access with your auth, tool orchestration (Read, Edit, Bash, Glob), memory, workspace awareness, subagent spawning. The plugin runs inside your Claude Code session and inherits all of it.

## Dogfooding

Built from lessons learned across 30+ merged OSS PRs: Supabase (storage, supabase-js, postgres-meta), Twenty, Documenso, Infisical, pnpm/action-setup, and CSenshi/pg_grpc (8 PRs + 10 issues filed in one session, one bug verified end-to-end through real Postgres + grpcbin in Docker).

The pipeline was the implicit workflow behind every successful merge. This plugin makes it explicit.

## Contributing

See [CONTRIBUTING.md](CONTRIBUTING.md). TL;DR: match existing commit style, one fix per PR, link every PR to an issue with `Closes #N`, and read `rules/writing-style.md` before drafting prose.

## License

MIT. See [LICENSE](LICENSE).

## Status

**v0.1.0 — installable, end-to-end script layer verified. AI-side pipeline (skills + subagents) pending live validation against pg_grpc pre-PR commit.**

Roadmap (v0.2, v0.3) tracked in internal project memory. Expect additional ecosystem scaffolds (Python, Go), cross-audit dashboard, and style-enforcement hooks as the dogfooding surfaces real gaps.
