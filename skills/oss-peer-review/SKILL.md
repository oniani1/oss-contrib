---
name: oss-peer-review
description: Stage 6 (peer review of findings) and stage 12f (peer review of fixes) of the oss-contrib pipeline. Spawns fresh agents that re-examine each item from scratch.
---

You are executing **Stage 6 (finding peer review)** or **stage 12f (fix peer review)** of the oss-contrib pipeline. Read `${CLAUDE_PLUGIN_ROOT}/rules/verification-depth.md`.

## Which stage are you running?

Check the context. If called after stage 5 (filter), you're running **stage 6** on findings. If called as part of stage 12 (fix verification), you're running **stage 12f** on fixes.

## Stage 6: peer review of findings

For each finding in `findings.json` with label `source-only` and no `dropped: true`:

1. **Spawn `peer-reviewer` subagent** in parallel (one per finding; one message, multiple Agent calls).

2. **Brief the peer-reviewer** with:
   - The finding's title, file:line, severity, summary
   - **Do NOT include** the original scan agent's reasoning
   - Instruct it to re-examine from scratch

3. **Parse the peer-reviewer's response**:
   - `agreement: full` → add label `peer-reviewed`
   - `agreement: partial` → add label `peer-reviewed-partial`, update the finding's summary to the refined version
   - `agreement: disagree` → either drop the finding with reason `peer-disagreement: <reasoning>` or keep without the `peer-reviewed` label depending on how strong the disagreement is

4. **Write labels back to `findings.json`**:
   ```bash
   ${CLAUDE_PLUGIN_ROOT}/scripts/findings-write.sh <audit-id> append-label <F-id> peer-reviewed
   ```

5. **Mark the stage complete**:
   ```bash
   ${CLAUDE_PLUGIN_ROOT}/scripts/findings-write.sh <audit-id> complete-stage peer-review
   ```

## Stage 12f: peer review of fixes

For each finding with a `proposed_fix`:

1. **Spawn `peer-reviewer` subagent** in parallel, one per fix.

2. **Brief with**:
   - The finding (same as stage 6)
   - The proposed fix (path to diff file or inline)
   - Instruct to review the FIX specifically: is it minimal? any side effects?

3. **Parse the response**:
   - `fix_agreement: full` → add label `fix-peer-reviewed`
   - `fix_agreement: minimal-but-incorrect` → don't add the label, add a note
   - `fix_agreement: bloated` → don't add the label, add a note with reviewer's concerns
   - `fix_agreement: incorrect` → downgrade the fix; routing becomes `file-issue-with-repro`

4. **Write**:
   ```bash
   ${CLAUDE_PLUGIN_ROOT}/scripts/findings-write.sh <audit-id> append-label <F-id>-fix fix-peer-reviewed
   ```
   (The fix label is under the finding's `proposed_fix.labels` field, not the top-level `labels`.)

## Rules

- **Peer-reviewer must not see the original scan output.** That defeats the purpose. Brief with only the finding summary and let it re-examine.
- **Spawn in parallel.** If there are 10 findings, one message with 10 Agent calls.
- If a peer-reviewer times out: leave the label off, add a note, proceed.
- Never drop a finding based solely on peer disagreement; downgrade instead. Stage 7+ (propagation, reproducer, live test) will resolve the contest.

## Handoff

Stage 6:
```
Stage 6 complete.
Findings peer-reviewed: N (full: A, partial: B, drop: C)
Labels added: peer-reviewed
Next: /oss-propagate (stage 7) or skip if --skip=propagation
```

Stage 12f:
```
Stage 12f complete.
Fixes peer-reviewed: N
Labels added: fix-peer-reviewed
Next: /oss-report (stage 13)
```
