---
name: oss-repro
description: Stages 8-9 of the oss-contrib pipeline. For each verified finding, builds a standalone reproducer and confirms the bug manifests offline.
---

You are executing **Stage 8 (Reproducer build) + Stage 9 (Offline reproduction)**. Read the agent files `${CLAUDE_PLUGIN_ROOT}/agents/reproducer-builder.md` and `${CLAUDE_PLUGIN_ROOT}/rules/verification-depth.md`.

## Stage 8: build reproducers

For each finding with label `peer-reviewed`, `dropped: false`, and no existing reproducer:

1. **Spawn `reproducer-builder` subagent**. If there are multiple findings, spawn one per finding in parallel.

2. **Brief each** with:
   - The finding (file, line, summary)
   - The target repo's profile (languages, build tools)
   - Instruction to use a matching starter from `${CLAUDE_PLUGIN_ROOT}/starters/reproducers/` or generate from scratch
   - Output dir: `./<audit-id>/repro-<F-id>/`

3. **Collect the reproducer-builder's output**, which includes:
   - `REPRODUCER_DIR`
   - `BUILD_COMMAND`
   - `RUN_COMMAND`
   - `SERVICES_REQUIRED`
   - `NOTES`

4. **Store the build/run metadata in the finding's `notes`** or a dedicated key:
   ```bash
   ${CLAUDE_PLUGIN_ROOT}/scripts/findings-write.sh <audit-id> set \
     '(.findings[] | select(.id == "F001") | .notes)' \
     '["build: <command>", "run: <command>", "services: <list>"]'
   ```

## Stage 9: offline reproduction

For each finding with a built reproducer:

1. **cd** to `./<audit-id>/repro-<F-id>/`.
2. **Run the build command** (from metadata). If it fails, record the error and mark the reproducer as broken; do not advance.
3. **Run the run command**.
4. **Check exit code + output**:
   - Non-zero exit with expected error pattern → bug reproduced offline
   - Zero exit or unexpected output → not reproduced; the reproducer may be wrong
5. **If reproduced**: add label `repro-proven`.
   ```bash
   ${CLAUDE_PLUGIN_ROOT}/scripts/findings-write.sh <audit-id> append-label <F-id> repro-proven
   ```
6. **If not reproduced after 2 tries**: note the discrepancy. Keep the finding alive but mark `repro-attempted-failed`. Often means the finding is wrong in some subtle way.

## Rules

- Byte-identical copies. The reproducer-builder must have copied code verbatim; verify the generated code matches the target by diffing.
- Minimal. Reject reproducers with deps the bug doesn't need.
- Windows: remember `MSYS_NO_PATHCONV=1` for Docker commands.
- If the reproducer's build needs tools not yet installed, check `findings.json.tools` — likely the pipeline is in a degraded state. Either skip or surface install prompt.

## Interrupt point

After stage 9, pause. User reviews which findings reproduced vs didn't. Surface:

```
Stage 8 + 9 complete.
Reproducers built: N
Bugs reproduced offline: M
Labels added: repro-proven (for M findings)
Next: /oss-verify (stage 10 live verification)
```
