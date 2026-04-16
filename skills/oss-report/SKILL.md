---
name: oss-report
description: Stage 13 of the oss-contrib pipeline. Renders findings.json into a human-readable report with evidence labels and routing suggestions. Honest about what wasn't verified.
---

You are executing **Stage 13: Honest report**. Read `${CLAUDE_PLUGIN_ROOT}/rules/verification-depth.md` and `${CLAUDE_PLUGIN_ROOT}/rules/writing-style.md`.

## What to do

1. **Read `findings.json`**:
   ```bash
   ${CLAUDE_PLUGIN_ROOT}/scripts/findings-read.sh <audit-id> '.'
   ```

2. **Sort findings**:
   - Primary: descending label count
   - Secondary: severity (critical > high > medium > low)
   - Tertiary: alphabetical file path

3. **Write `./<audit-id>/report.md`** with the structure below.

4. **Run style-check** on the report body to catch AI-tells you might have introduced:
   ```bash
   ${CLAUDE_PLUGIN_ROOT}/scripts/style-check.sh ./<audit-id>/report.md
   ```
   If it fails, rewrite the flagged passages in plain prose.

## Report structure

```markdown
# Audit: <repo-name>

Audit ID: <audit-id>
Target commit: <sha>
Run on: <date>
Stages completed: <list>
Stages skipped: <list or "none">
Stages degraded: <list with reasons or "none">

## Summary

<N> findings: <M> ready-to-PR, <K> file-issue-with-repro, <J> file-issue-only.
<P> candidates dropped (reasons below).

## Ready to file a PR

Findings where the proposed fix earned all 6 fix labels and scope is minimal.

### F001: <title>
- File: `<path>:<line>`
- Severity: <critical|high|medium|low>
- Labels (<count>): <comma-separated>
- Routing: open-pr
- Summary: <2-3 sentences>
- Reproducer: ./<audit-id>/repro-F001/
- Proposed fix: `./<audit-id>/repro-F001/fix.patch`
- Suggested PR title: "<one-line, matches repo's commit style>"

## File issue with reproducer

Findings that are real bugs but where the fix is invasive, controversial, or needs maintainer discussion first.

### F00N: ...

## File issue only

Findings confirmed on source re-read + peer review but not reproduced (usually because the bug needs specific runtime conditions we couldn't set up).

### F00N: ...

## Dropped candidates

Candidates that didn't survive the pipeline. Listed for transparency and future learning.

### F00N: <title>
- Dropped at: <stage>
- Reason: <from dropped_reason>

## Stages not run

<If any stages were skipped or degraded, list here with reasons.>

## Next steps

<Numbered checklist: file issue for F00A, open PR for F00B, drop F00C, etc.>
```

## Rules

- **Never claim a label a finding didn't earn.** If the reproducer failed, don't list `repro-proven`. Be honest.
- **Never pad the summary.** Short and concrete beats long and rhetorical.
- **Drop reasons are for the user's learning, not apology.** Explain why the pipeline dropped, not what you wish was different.
- **Match the repo's style** for suggested PR titles. Read the target's recent commits first.
- **Don't auto-file anything.** The report ends with suggestions; the user decides.

## Mark complete

```bash
${CLAUDE_PLUGIN_ROOT}/scripts/findings-write.sh <audit-id> complete-stage report
```

## Handoff

Surface to the user:

```
Audit complete.
Report: ./<audit-id>/report.md
Ready to PR: N findings
File issue: M findings
Dropped: K candidates (with reasons)
```
