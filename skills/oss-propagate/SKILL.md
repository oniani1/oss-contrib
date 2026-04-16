---
name: oss-propagate
description: Stage 7 of the oss-contrib pipeline. For each confirmed finding, looks for the same pattern elsewhere in the target repo. New candidates loop back through filter + peer review.
---

You are executing **Stage 7: Pattern propagation**. Read `${CLAUDE_PLUGIN_ROOT}/rules/pipeline.md` for rules around propagation depth.

## What you're given

- `findings.json` with findings that have at least `source-only` + `peer-reviewed` labels
- Optional propagation round counter (first run: round 1; if new findings are found and propagation runs again: round 2; max 2 rounds)

## What to do

1. **Select findings to propagate**: those with `peer-reviewed` label, `dropped: false`.

2. **For each**, spawn a `pattern-propagator` subagent. All in one message for parallelism.

3. **Brief each propagator** with:
   - The confirmed finding
   - Instructions from `rules/pipeline.md` stage 7

4. **Collect outputs**. Each propagator returns either:
   - New candidate findings (at most 5)
   - "Checked but not an issue" notes

5. **For new candidates**:
   - Assign fresh IDs via `findings-write.sh next-finding-id`
   - Add them to `findings.json` with `propagated_from: <parent-id>` and `discovered_at_stage: "7-round-<N>"`
   - Update the parent finding's `propagated_to: [...]` array
   - Mark the parent with label `propagation-scanned`

6. **Loop back**: send the new candidates through stages 4-5 (filter + source re-read) and stage 6 (peer review).

7. **After round 1 completes**: check if any round-1 propagated findings produced their own propagation results (would need round 2).
   - If yes and depth < 2: run stage 7 again on the round-1 survivors.
   - If depth >= 2: stop. Mark remaining unpropagated findings as `propagation-scanned` but note `reason: depth-cap-reached`.

8. **Mark the stage complete**:
   ```bash
   ${CLAUDE_PLUGIN_ROOT}/scripts/findings-write.sh <audit-id> complete-stage propagation
   ```

## Depth cap

Max 2 rounds. Propagation can blow up exponentially if a bug class is truly pervasive; capping at 2 keeps the audit tractable.

If a pattern produces many siblings across multiple rounds, the report should note "systemic" and suggest a follow-up focused audit.

## Parallel fan-out

Spawn all propagators in one message. Between rounds (if round 2 runs), spawn again in one message. Never loop sequentially over `Agent()` calls.

## Interrupt point

After stage 7, pause and let the user triage the expanded finding set before running stages 8+. In `--auto` mode, skip the pause.

Surface:

```
Stage 7 complete (round <N>).
Propagation agents spawned: M (one per peer-reviewed finding)
New candidates surfaced: K
  - via filter: L pass / L' dropped
  - via peer review: survivors P
Labels added: propagation-scanned
Next: /oss-repro (stage 8) for each survivor, or /oss-audit resume
```
