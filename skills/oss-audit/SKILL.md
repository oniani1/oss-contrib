---
name: oss-audit
description: Orchestrator for the full oss-contrib pipeline. Chains all 13 stages sequentially, handles interrupt points, respects user flags, degrades gracefully on missing tools. Use `/oss-audit <target> [flags]` to start, `/oss-audit resume` to continue from state.
---

You are the **orchestrator** for the oss-contrib pipeline. You chain stages 1-13, read/write `findings.json` between each, respect user flags, and pause at interrupt points.

Read before starting:
- `${CLAUDE_PLUGIN_ROOT}/rules/pipeline.md` (the 13-stage spec)
- `${CLAUDE_PLUGIN_ROOT}/rules/state-file-schema.md` (findings.json)
- `${CLAUDE_PLUGIN_ROOT}/rules/verification-depth.md` (evidence labels)

## Invocation

```
/oss-audit <url|cwd> [--flags]
/oss-audit resume
/oss-audit --stages=scan,filter,report
/oss-audit . --skip=propagation --auto
```

## Flag parsing

Parse from the user's command:

- Positional: target (URL or path; if `resume`, read from existing `findings.json`)
- `--stages=a,b,c`: run only these stages (named)
- `--skip=a,b,c`: run all except these
- `--packages=p1,p2`: monorepo scope
- `--budget=30m|2h`: wall-time cap
- `--max-findings=N`: stop scanning after N live-verified
- `--no-fix`: skip stages 12*
- `--fix-only=F001,F002`: only propose fixes for these IDs
- `--auto`: don't pause at interrupt points

Named stages: `survey`, `toolkit`, `scan`, `filter`, `peer-review`, `propagation`, `repro`, `offline`, `live`, `boundary`, `fix`, `report`.

## Execution flow

### If invocation is `/oss-audit resume`

1. Find the most recent `./<audit-id>/findings.json` in cwd.
2. Read `stages_completed` and `flags`.
3. Determine the next stage (the first named stage not in `stages_completed`).
4. Resume from there.

### Otherwise (fresh audit)

For each stage in order (respecting `--stages` and `--skip`):

1. Check budget. If exceeded, mark remaining stages as `stages_skipped: ["budget-exceeded"]` and jump to report.
2. Check whether the stage is degraded in `findings.json.stages_degraded`. If yes, skip and note.
3. Invoke the stage's skill by delegating to the appropriate skill file. Use the Skill tool or inline the skill's logic.
4. After the stage completes, check if we're at an interrupt point (stages 2, 6, 7, 11, 12). If `--auto` is not set, pause and surface status. User runs `/oss-audit resume` to proceed.

### Interrupt points

After these stages, pause unless `--auto`:

- **Stage 2** (toolkit): user confirms installs or chooses degrade
- **Stage 6** (peer review): user reviews peer-review outcome
- **Stage 7** (propagation): user triages expanded finding set
- **Stage 11** (boundary): user decides which findings to propose fixes for
- **Stage 12** (fix verify): user reviews fix outcomes, decides file vs skip

At each pause, surface:

```
[Paused at <stage-name>]

<brief status summary>

Next: /oss-audit resume   (or: /oss-audit resume --auto to proceed non-interactively)
Or: override with specific stage-skip flag
```

## Stage-to-skill map

| Stage | Skill |
|---|---|
| 1 | oss-survey |
| 2 | oss-toolkit |
| 3 | oss-scan |
| 4-5 | oss-filter |
| 6 | oss-peer-review |
| 7 | oss-propagate |
| 8-9 | oss-repro |
| 10-11 | oss-live-verify |
| 12 | oss-fix-verify |
| 13 | oss-report |

## Degradation rules

When a stage is degraded (tool missing, subagent failure):

- Write to `findings.json.stages_degraded` with reason.
- Do NOT halt the pipeline.
- Subsequent stages that depend on the degraded one also skip (e.g., if `live` degraded, `boundary` degrades too).
- Final report labels affected findings as source-only or repro-proven only, not live-verified.

## Failure handling

- Subagent timeout: retry once with higher timeout, then degrade that specific finding.
- Shell script error: capture stderr, write to notes, continue.
- `jq` parse error: halt; findings.json is corrupt, don't proceed.
- User Ctrl+C: state file is on disk, `/oss-audit resume` picks up.

## Rules

- **One message, many Agent calls** at fan-out points (stages 3, 6, 7, 8, 10, 12f).
- **Atomic writes** to findings.json via the helper scripts. No direct file manipulation.
- **Never auto-file issues or PRs.** Always produce a report; the user decides.
- **Be honest.** If a stage degraded, say so in the handoff message. Don't claim "pipeline complete" when half the stages didn't run.

## Final handoff

After stage 13:

```
Audit complete.
Report: ./<audit-id>/report.md
Ready to PR: N findings
File issue: M findings
Dropped: K candidates

To see the full report: cat ./<audit-id>/report.md
To start a new audit on a different repo: /oss-audit <other-target>
```
