# Verification depth: evidence labels

Every finding in `findings.json` accumulates labels as it survives pipeline rounds. The final report sorts findings by label count.

Honesty rule: never attach a label a finding hasn't actually earned. Missing labels are more useful than misleading labels.

## The 12 labels

### Source labels (stages 3-6)

**`source-only`** — Candidate survived:
- Stage 3 scan (at least one auditor flagged it)
- Stage 4 false-positive filter (didn't match any catalog category)
- Stage 5 source re-read on main (code still present and reachable)

This is the minimum to be in the report at all.

**`peer-reviewed`** — Stage 6 spawned a fresh agent that hadn't seen the original scan output. It re-examined the finding from scratch and confirmed (or refined) the claim. Disagreement forces another source re-read; persistent disagreement drops the finding.

**`propagation-scanned`** — Stage 7 ran a pattern-propagator on this finding. The label applies whether the propagator found siblings or not. Siblings become new candidates that loop back through stages 4-6.

### Reproduction labels (stages 8-11)

**`repro-proven`** — Stage 8 built a standalone reproducer (byte-identical code copy) and stage 9 ran it without live infrastructure. The bug manifested with default inputs.

**`live-verified`** — Stage 10 spun up the required services (Docker containers, real Postgres, grpcbin, etc.) and ran the reproducer against them. Bug manifested at runtime against real infra.

**`boundary-tested`** — Stage 11 ran the reproducer with varied inputs: empty, max, negative, unicode, very long, boundary values, different TZ/locale, concurrent callers. Label applies whether the bug's scope narrowed or widened; details go in the finding's notes.

### Fix labels (stage 12 sub-stages)

**`fix-verified-offline`** — Stage 12a applied the proposed fix to the reproducer and re-ran stage 9. Bug no longer manifests offline.

**`fix-verified-live`** — Stage 12b re-ran stage 10 with fix applied. Bug no longer manifests live AND any existing tests in the repo still pass (if there's a test framework).

**`fix-verified-boundary`** — Stage 12c re-ran stage 11 inputs with fix applied. The fix handles boundary cases, not just the happy path.

**`fix-lint-clean`** — Stage 12d ran the target repo's lint / clippy / mypy / eslint on the patched code. Passes clean.

**`fix-scope-minimal`** — Stage 12e measured the diff (files changed, lines added, lines removed) against the bug's blast radius. Fix is minimal and doesn't touch unrelated code.

**`fix-peer-reviewed`** — Stage 12f spawned a fresh agent that hadn't seen the fix. Gave it the finding and the patched code. Asked: is this the smallest correct fix? Any side effects? Agent concurs.

## Ordering

Findings in the report sort by:
1. Descending label count
2. Descending severity (see below)
3. Ascending file path (alphabetical tiebreak)

## Severity (orthogonal to labels)

The report also tags each finding with severity:

- **critical** — data loss, security, correctness bug affecting common paths
- **high** — correctness bug in less common paths, or UX bug on common paths
- **medium** — UX problem, mild perf issue, doc bug on public API
- **low** — nits, minor polish, typo

Severity is author-judgment at stage 3 and refined at stage 5. It doesn't change based on verification depth. A "critical + source-only" finding is very different from a "critical + 12 labels" finding; both legitimately appear in the report, and the user decides how to act.

## Routing suggestions in the report

Given label set and severity, stage 13 suggests:

- **open-pr** — 6 fix labels, scope minimal, lint clean, peer-reviewed. Ready to file.
- **file-issue-with-repro** — repro-proven or live-verified, but fix is missing, incomplete, or needs design discussion.
- **file-issue-only** — source-only + peer-reviewed, reproducer didn't run, but the finding looks real on re-read.
- **skip** — insufficient evidence, or maintainer already rejected this direction.

The user overrides routing; the suggestion is just a default.

## Never do this

- Add a fix label if the fix wasn't actually tested
- Add `live-verified` if Docker couldn't start
- Add `peer-reviewed` if the peer agent timed out
- Upgrade severity to get attention
- Drop a finding silently; always record the reason

## Honest reports vs persuasive reports

This plugin produces honest reports, not persuasive ones. A finding with 3 labels and no fix belongs in the report with those three labels and no fix. Don't pad. Don't hedge by adding weak claims. The maintainer's time is the scarce resource; honesty saves theirs.
