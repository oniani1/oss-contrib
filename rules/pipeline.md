# Pipeline specification

The oss-contrib pipeline has 13 stages organized into 5 phases. All skills in this plugin follow this spec. Read this file before invoking any skill in the plugin.

## Phases and stages

```
RECONNAISSANCE
  Stage 1  Survey                    repo profile + issues/PRs + monorepo enum
  Stage 2  Toolkit + provisioning    tool probe + install consent

DISCOVERY
  Stage 3  First-pass parallel scan  4 agents concurrent (code/CI/security/ecosystem)
  Stage 4  False-positive filter     6-category catalog walk
  Stage 5  Source re-read on main    verify still present and reachable
  Stage 6  Peer review               fresh agent re-examines each survivor

PATTERN PROPAGATION
  Stage 7  Propagation scan          "does this pattern exist elsewhere?"
                                     max 2 rounds to avoid runaway

REPRODUCTION
  Stage 8  Reproducer build          ad-hoc per repo; starter if match
  Stage 9  Offline reproduction      build + run without live infra
  Stage 10 Live verification         Docker + real services + run
  Stage 11 Boundary testing          varied inputs, TZ, locale, concurrency

FIX VERIFICATION
  Stage 12 Fix proposal + 6 sub-stages
    12a  Behavioral        bug flips offline
    12b  Live regression   bug flips live + existing tests still pass
    12c  Boundary re-test  fix handles stage 11 inputs
    12d  Static            lint / clippy / mypy / eslint clean
    12e  Scope             diff stat minimal, no scope creep
    12f  Peer review       fresh agent reviews the fix

REPORTING
  Stage 13 Honest report             ranked + evidence labels + fix-or-issue routing
```

## Orchestrator rules

- The orchestrator is `skills/oss-audit/SKILL.md`. It runs stages sequentially, reading and writing `findings.json` between each stage.
- Parallel fan-out happens in the orchestrator via multiple Agent tool calls in one message. Subagents cannot spawn subagents.
- Each stage reads the latest `findings.json`, does its work, writes back. Never batch-defer writes; write after each subagent call so a crash mid-stage doesn't lose work.
- Interrupt points pause the pipeline and surface a summary to the user. User types `/oss-audit resume` to continue from `stages_completed` in the state file.

## Evidence labels (see verification-depth.md for full spec)

Up to 12 labels per finding. Report sorts by label count.

## Degradation

If a stage can't run (missing tool, user declined install, subagent crashed):
- Log the stage in `stages_degraded` in findings.json.
- Mark affected findings accordingly.
- Proceed with remaining stages.
- Never fail the whole pipeline for one missing capability.

## Stage skip/filter

Users can skip stages via `--skip=propagation,boundary` or select stages via `--stages=scan,filter,report`. Named stages (not indices):

`survey`, `toolkit`, `scan`, `filter`, `peer-review`, `propagation`, `repro`, `offline`, `live`, `boundary`, `fix`, `report`.

## Budget

`--budget=30m` enforces a wall-time cap. `--max-findings=N` stops scanning after N live-verified findings. The orchestrator checks budget before starting each stage; if exceeded, writes to `stages_skipped` and jumps to report.

## Interrupt points

Pipeline naturally pauses at:
1. After stage 2 (toolkit consent)
2. After stage 6 (peer review outcome, pick which to propagate)
3. After stage 7 (triage expanded finding set)
4. After stage 11 (pick which findings to propose fixes for)
5. After stage 12 (review fixes, decide file vs skip)

With `--auto`, the orchestrator runs past all interrupt points without waiting.

## What the pipeline never does

- Install host tools without explicit user consent
- Auto-file issues or PRs
- Claim findings survived rounds they didn't
- Skip the false-positive catalog to look productive
- Claim "all verified" when any stage was degraded
