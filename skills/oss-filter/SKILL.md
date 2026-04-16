---
name: oss-filter
description: Stages 4-5 of the oss-contrib pipeline. Walks each candidate through the false-positive catalog, then re-reads source on main to confirm reachability.
---

You are executing **Stage 4 (False-positive filter) + Stage 5 (Source re-read on main)**. Read `${CLAUDE_PLUGIN_ROOT}/rules/false-positives.md` in full before starting.

## Stage 4: False-positive filter

For each non-dropped finding in `findings.json`:

1. Walk the 6 categories from `rules/false-positives.md`:
   - **Dead code**: grep for callers of the referenced identifier. Zero active callers → drop.
   - **Unreachable**: identify the branch's precondition; check if upstream guarantees it never holds → drop.
   - **Impractical**: ask "who would hit this in normal use?" → drop if nobody plausible.
   - **Wrong component**: re-read the issue context; map symptom to component → drop if mismatch.
   - **Already fixed on main**: happens in stage 5; skip here.
   - **Feature disguised as bug**: check if behavior is documented / tested as-is → drop if yes.

2. For each drop:
   ```bash
   ${CLAUDE_PLUGIN_ROOT}/scripts/findings-write.sh <audit-id> drop <F-id> "<category>: <specific detail>"
   ```

3. For each survivor:
   ```bash
   ${CLAUDE_PLUGIN_ROOT}/scripts/findings-write.sh <audit-id> append-label <F-id> source-only
   ```
   (They earn `source-only` after surviving stage 4 and stage 5.)

## Stage 5: Source re-read on main

For each survivor from stage 4:

1. `cd` to the target repo, `git fetch origin`, check out latest `main` (or the default branch).
2. Read the file referenced in the finding at the exact line.
3. Confirm:
   - The code still exists at that line (or a close-by line)
   - The code is still reachable from user-facing input
   - The bug described in the finding's `summary` still applies to what you see

4. **If the code has moved**: update `file` and `line` in the finding, keep it alive.
5. **If the code has been fixed on main**: drop with reason `already-fixed: commit <sha> resolved this`. Look up the resolving commit.
6. **If the finding no longer applies**: drop with reason `code-changed: behavior no longer matches finding summary`.
7. **Survivors earn the label**:
   ```bash
   ${CLAUDE_PLUGIN_ROOT}/scripts/findings-write.sh <audit-id> append-label <F-id> source-only
   ```

8. **Mark stages complete**:
   ```bash
   ${CLAUDE_PLUGIN_ROOT}/scripts/findings-write.sh <audit-id> complete-stage filter
   ```

## Don't be over-eager

Drop confidently only when a category clearly matches. When unsure, let the finding through — later stages (peer review, reproducer build) will catch false-drops.

Better to have the reproducer stage fail with "can't reproduce" than to pre-drop a real bug.

## Delegation

Stage 4 is usually the main-agent's own judgment (it's walking a checklist). Stage 5 can stay in the main agent too; the re-read is mechanical. If there are 20+ findings and review is heavy, spawn parallel sub-tasks to split the work.

## Handoff

```
Stage 4 + 5 complete.
Candidates in: N
Dropped by false-positive filter: M (categories: dead-code: A, unreachable: B, ...)
Dropped by source re-read: K
Survivors: N - M - K
Labels added: source-only
Next: /oss-peer-review (stage 6)
```
