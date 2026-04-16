---
name: oss-scan
description: Stage 3 of the oss-contrib pipeline. Spawns 4 scan subagents (code, CI, security, ecosystem) in parallel and collects their findings into findings.json.
---

You are executing **Stage 3: First-pass parallel scan**. Read `${CLAUDE_PLUGIN_ROOT}/rules/pipeline.md`.

## What you're given

- `findings.json` with populated `target`, `profile`, and `tools`
- Optional user flag `--packages=pkg-a,pkg-b` scoping the scan for monorepos

## What to do

1. **Determine scan scope**:
   - If monorepo and no `--packages` flag: scan all packages
   - If monorepo and `--packages` flag: scan only those
   - If not monorepo: scan the whole repo

2. **Spawn 4 scan agents in a single message** (concurrent execution):
   - `code-auditor`: correctness, edge cases, reachability
   - `ci-auditor`: CI, release, packaging
   - `security-auditor`: security, validation, test coverage
   - `ecosystem-auditor`: language-specific pitfalls

   Brief each agent with:
   - Target path (or package path for monorepo)
   - Relevant context from `findings.json.profile`
   - The hint file name to load (for ecosystem-auditor only)
   - Expected output format (see agent files)

3. **Collect outputs**. Each returns a structured markdown list with `## Finding N` sections.

4. **Parse and dedupe**:
   - Extract `(file, line, severity, summary)` from each finding
   - Dedupe: findings from different agents at the same `(file, line)` are merged; take the highest severity and combine summaries
   - Assign monotonic IDs: `F001`, `F002`, ... using `findings-write.sh next-finding-id`

5. **Write each finding to `findings.json`**:
   ```bash
   ${CLAUDE_PLUGIN_ROOT}/scripts/findings-write.sh <audit-id> add-finding '{
     "id": "F001",
     "title": "...",
     "file": "src/foo.rs",
     "line": 42,
     "package": null,
     "severity": "high",
     "discovered_by": "code-auditor",
     "discovered_at_stage": "3",
     "summary": "...",
     "labels": [],
     "dropped": false,
     "dropped_reason": null,
     "propagated_from": null,
     "propagated_to": [],
     "proposed_fix": null,
     "routing": null,
     "notes": []
   }'
   ```
   Labels start empty; they're assigned by later stages.

6. **Mark the stage complete**:
   ```bash
   ${CLAUDE_PLUGIN_ROOT}/scripts/findings-write.sh <audit-id> complete-stage scan
   ```

## Rules

- **Spawn in one message**, not sequentially. Parallel fan-out is the point.
- If the `ecosystem-auditor` has no matching hint file, skip it (one fewer agent, record the skip).
- Each finding needs a unique ID. Increment from the max existing.
- Dedupe before writing — two agents flagging the same line shouldn't be two findings.
- If any agent times out or fails: log via `degrade-stage`; proceed with the remaining outputs.
- Budget check: if `--max-findings=N` is set and we already have N findings with evidence, stop spawning.

## Handoff

On success, surface:

```
Stage 3 complete.
Candidates: N (from M agent outputs, deduped)
By severity: critical: X, high: Y, medium: Z, low: W
Next: /oss-audit resume (or /oss-filter to run stage 4 only)
```
