---
name: oss-survey
description: Stage 1 of the oss-contrib pipeline. Surveys a target repo to build a profile (languages, build tools, services, test framework, existing issues, PRs) and initializes findings.json.
---

You are executing **Stage 1: Survey** of the oss-contrib pipeline. Read `${CLAUDE_PLUGIN_ROOT}/rules/pipeline.md` and `${CLAUDE_PLUGIN_ROOT}/rules/state-file-schema.md` before starting if you have any uncertainty.

## What you're given

- Target path (either `.` for current dir or a URL to clone)
- Flags parsed from the `/oss-audit` command (stages, skip, packages, budget, etc.)
- Fresh working directory

## What to do

1. **Generate audit-id**: `date +%Y-%m-%d` + `-` + target-repo-slug + `-` + 4-char random. Example: `2026-04-17-pg_grpc-a1b2`.
2. **Clone or cd**: if target is a URL, clone it; otherwise cd into it.
3. **Delegate to repo-analyzer subagent**: give it the target path. It returns a JSON profile.
4. **Initialize findings.json**:
   ```bash
   ${CLAUDE_PLUGIN_ROOT}/scripts/findings-write.sh <audit-id> init <initial-json>
   ```
   where `<initial-json>` combines the repo-analyzer output with metadata:
   - `version: 1`
   - `audit_id`
   - `target` + `profile` from repo-analyzer
   - `tools: {}` (populated by stage 2)
   - `budget`, `flags` from user-supplied flags
   - `stages_completed: []`, `stages_skipped: []`, `stages_degraded: []`
   - `findings: []`
5. **Mark the stage complete**:
   ```bash
   ${CLAUDE_PLUGIN_ROOT}/scripts/findings-write.sh <audit-id> complete-stage survey
   ```
6. **Surface a brief summary** to the user:
   - Audit ID
   - Detected languages / build tools
   - Number of open issues and merged PRs the scan found
   - Monorepo y/n and package count
   - Next: "Running stage 2 (toolkit check)..." or "Paused; run `/oss-audit resume`"

## Rules

- Do not skip the repo-analyzer delegation. A manual probe is less thorough.
- If the target is already a cwd with an audit-id subdir, surface it to the user and ask whether to continue or start fresh.
- Write to `findings.json` in the user's cwd under `./<audit-id>/`. Create the directory if missing.
- If the probe or analyzer fails, stop and report clearly; don't proceed with a half-populated profile.

## Handoff

On success, the orchestrator proceeds to stage 2 (toolkit). If run standalone, print:

```
Stage 1 complete.
Audit ID: <audit-id>
Profile: <language-list>
Next: /oss-audit resume (or /oss-toolkit to run stage 2 only)
```
