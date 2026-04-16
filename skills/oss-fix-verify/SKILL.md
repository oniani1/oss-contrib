---
name: oss-fix-verify
description: "Stages 12a-12f of the oss-contrib pipeline. For each finding with a proposed fix, verifies from 6 angles (behavioral, live regression, boundary, static, scope, peer review)."
---

You are executing **Stage 12: Fix verification**. The 6 sub-stages (12a-12f) all run per finding with a proposed fix.

Read:
- `${CLAUDE_PLUGIN_ROOT}/rules/verification-depth.md`
- `${CLAUDE_PLUGIN_ROOT}/rules/scope-discipline.md`
- `${CLAUDE_PLUGIN_ROOT}/agents/fix-reviewer.md`
- `${CLAUDE_PLUGIN_ROOT}/agents/peer-reviewer.md`

## Prerequisites

`proposed_fix` must already be populated on the finding (diff path or inline diff). If no fix proposal exists, skip this finding; routing is `file-issue-with-repro` or `file-issue-only`.

## Sub-stages per finding

### 12a: Behavioral (offline)

Apply the fix to the reproducer (`git apply fix.patch` or equivalent). Re-run the offline reproduction from stage 9.

- Bug no longer manifests → add label `fix-verified-offline`
- Bug still manifests → fix is incorrect; don't add label, add note

### 12b: Live regression

Re-run the live verification from stage 10 with the fix applied.

- Bug no longer manifests AND existing tests (if any) still pass → add `fix-verified-live`
- If no test framework exists in the target: label still awarded based on bug-specific check alone; note `no-test-framework: regression check skipped`

### 12c: Boundary re-test

Re-run stage 11 boundary inputs with the fix applied.

- All boundary inputs either don't manifest the bug or show expected fixed behavior → add `fix-verified-boundary`
- Fix handles some but not all boundary cases → partial; don't add label, note which inputs still fail

### 12d: Static

Run the target's lint/clippy/mypy/eslint on the patched code in the reproducer.

- Passes clean → add `fix-lint-clean`
- Warnings introduced → don't add label, note

### 12e: Scope (via fix-reviewer agent)

Spawn the `fix-reviewer` subagent with the fix.

- `SCOPE_STATUS: minimal` → add `fix-scope-minimal`
- `with-cleanup | bloated | structural` → handle per status; don't add label unless `structural` with valid reason

### 12f: Peer review (via peer-reviewer agent)

Spawn `peer-reviewer` with the finding + fix.

- `fix_agreement: full` → add `fix-peer-reviewed`
- Lower agreement → don't add label, note reviewer's concerns; may downgrade routing

## Routing decision

After all 6 sub-stages, decide routing:

- All 6 labels present → `routing: "open-pr"`
- Missing `fix-scope-minimal` or `fix-peer-reviewed` → `routing: "file-issue-with-repro"`
- Missing 3+ labels → `routing: "file-issue-with-repro"` or `"file-issue-only"` depending on how much of the fix worked

Write routing via:
```bash
${CLAUDE_PLUGIN_ROOT}/scripts/findings-write.sh <audit-id> set \
  '(.findings[] | select(.id == "F001") | .routing)' \
  '"open-pr"'
```

## Parallelism

Across findings: spawn sub-stage agents in parallel (one message, multiple Agent calls per finding-agent pair).
Within a single finding: sub-stages have some natural ordering (12a before 12b; 12c after boundary ran), but 12d-12e-12f can run concurrently once the fix is applied.

## Mark complete

```bash
${CLAUDE_PLUGIN_ROOT}/scripts/findings-write.sh <audit-id> complete-stage fix
```

## Handoff

```
Stage 12 complete.
Findings with fixes: N
Fix labels earned:
  fix-verified-offline: A
  fix-verified-live: B
  fix-verified-boundary: C
  fix-lint-clean: D
  fix-scope-minimal: E
  fix-peer-reviewed: F
Routing:
  open-pr: X
  file-issue-with-repro: Y
  file-issue-only: Z
  skip: W
Next: /oss-report (stage 13)
```
