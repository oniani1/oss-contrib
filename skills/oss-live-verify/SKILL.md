---
name: oss-live-verify
description: Stages 10-11 of the oss-contrib pipeline. Runs reproducers against live infrastructure (Docker), then exercises boundary inputs to characterize scope.
---

You are executing **Stage 10 (Live verification) + Stage 11 (Boundary testing)**. Read `${CLAUDE_PLUGIN_ROOT}/agents/live-tester.md` and `${CLAUDE_PLUGIN_ROOT}/agents/boundary-tester.md`.

## Prerequisites

`findings.json.tools.docker.status == "installed"` and `findings.json.stages_degraded` does NOT include `live`. If live is degraded, skip both stages and surface to the user.

## Stage 10: live verification

For each finding with label `repro-proven` and not dropped:

1. **Spawn `live-tester` subagent** per reproducer (parallel if multiple).

2. **Brief each** with:
   - Reproducer directory path
   - Build and run commands
   - Required services (from the reproducer's docker-compose.yml if present)

3. **Collect the response**:
   - `STATUS: live-verified | not-reproduced | error`
   - Exit code, stdout/stderr snippets, service logs

4. **If live-verified**: add the label.
   ```bash
   ${CLAUDE_PLUGIN_ROOT}/scripts/findings-write.sh <audit-id> append-label <F-id> live-verified
   ```

5. **If not-reproduced at stage 10 but was repro-proven at stage 9**: this is suspicious. Usually means the bug depends on Docker networking or a real service response shape. Keep the finding alive, note `live-test-discrepancy: <details>`.

6. **Cleanup**: ensure all `docker compose down` ran. Verify no dangling containers.

## Stage 11: boundary testing

For each finding with `live-verified`:

1. **Spawn `boundary-tester` subagent** per reproducer (parallel).

2. **Brief** with:
   - Reproducer directory
   - Suggested input variations (from `agents/boundary-tester.md`)

3. **Collect**:
   - Which variations reproduced
   - Which didn't
   - Scope narrowed / widened / same

4. **Add label**:
   ```bash
   ${CLAUDE_PLUGIN_ROOT}/scripts/findings-write.sh <audit-id> append-label <F-id> boundary-tested
   ```

5. **Update finding notes** with the boundary summary.

## Rules

- **Cap wall time**: 5 min per reproducer for live + 5 min for boundary.
- **Clean up containers.** Always `docker compose down` at the end, even on error.
- **Windows**: `MSYS_NO_PATHCONV=1` on Docker volume mounts.
- **Don't claim `live-verified` if docker couldn't start**. Record as degraded.

## Interrupt point

After stage 11, pause. User decides which findings to propose fixes for. Surface:

```
Stages 10 + 11 complete.
Live-verified: N
Boundary-tested: M
Next: /oss-fix-verify <F-ids> (stage 12)
```
