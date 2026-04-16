---
description: Continue an audit from the last completed stage. Reads findings.json to determine where to resume.
---

Invoke the `oss-audit` skill with the `resume` argument. Reads the latest `./<audit-id>/findings.json` and continues from the stage after the last `stages_completed`.

Usage:
```
/oss-resume
```

Equivalent to `/oss-audit resume`. This command exists as a short alias.

Load `${CLAUDE_PLUGIN_ROOT}/skills/oss-audit/SKILL.md` for full instructions.
