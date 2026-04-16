---
name: oss-toolkit
description: Stage 2 of the oss-contrib pipeline. Probes host for required tools, surfaces install commands, asks user consent. Never installs silently.
---

You are executing **Stage 2: Toolkit + provisioning**. Read `${CLAUDE_PLUGIN_ROOT}/rules/pipeline.md` for context.

## What you're given

- Existing `findings.json` with populated `target` and `profile` from stage 1
- User's flags

## What to do

1. **Read the profile**:
   ```bash
   ${CLAUDE_PLUGIN_ROOT}/scripts/findings-read.sh <audit-id> '.profile'
   ```
2. **Probe required tools**:
   ```bash
   ${CLAUDE_PLUGIN_ROOT}/scripts/detect-tools.sh --from-profile ./<audit-id>/findings.json > ./<audit-id>/tools.json
   ```
3. **Write to findings.json**:
   ```bash
   ${CLAUDE_PLUGIN_ROOT}/scripts/findings-write.sh <audit-id> set '.tools' "$(cat ./<audit-id>/tools.json)"
   ```
4. **Check for missing tools**:
   ```bash
   missing=$(${CLAUDE_PLUGIN_ROOT}/scripts/findings-read.sh <audit-id> \
     '.tools | to_entries | map(select(.value.status == "missing")) | map(.key) | join(", ")')
   ```
5. **If missing tools exist**: surface the install guide and present three options to the user:
   ```bash
   ${CLAUDE_PLUGIN_ROOT}/scripts/install-guide.sh ./<audit-id>/tools.json
   ```
   The three options are:
   - [1] I'll install manually; wait for me to confirm
   - [2] Run install now (you confirm which commands)
   - [3] Proceed degraded (skip live stages, source-only evidence)

   **Never install silently.** If user picks [2], echo each install command and ask for yes/no per command.

6. **On [1]**: pause the pipeline. Write `stages_completed += ["toolkit"]` if the probe succeeded; otherwise leave toolkit incomplete. Tell the user to run `/oss-audit resume` when installs are done.
7. **On [2]**: run each install command with user confirmation. After each, re-probe that tool. Update `findings.json` accordingly.
8. **On [3]**: mark dependent stages as degraded:
   ```bash
   ${CLAUDE_PLUGIN_ROOT}/scripts/findings-write.sh <audit-id> degrade-stage live "docker missing; user declined install"
   ${CLAUDE_PLUGIN_ROOT}/scripts/findings-write.sh <audit-id> degrade-stage boundary "depends on live"
   ${CLAUDE_PLUGIN_ROOT}/scripts/findings-write.sh <audit-id> degrade-stage fix "depends on live for regression test"
   ```
   The exact list of degraded stages depends on WHICH tool is missing (docker affects live; language runtime affects offline too).
9. **Mark the stage complete**:
   ```bash
   ${CLAUDE_PLUGIN_ROOT}/scripts/findings-write.sh <audit-id> complete-stage toolkit
   ```

## Minimum host tools

Independent of profile, always required: `git`, `jq`, `bash`. If missing, halt the whole pipeline with a clear error — nothing works without them.

## Delegation

You can delegate the tool-probing + install-guide surfacing to the `toolkit-provisioner` subagent. It handles the user interaction cleanly and returns a structured status. Use it when the tools list is long.

## Handoff

On success, the orchestrator proceeds to stage 3 (scan). Summary:

```
Stage 2 complete.
Tools installed: <list>
Tools missing: <list or "none">
Degraded stages: <list or "none">
Next: /oss-audit resume (or /oss-scan to run stage 3 only)
```
