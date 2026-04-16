---
description: Run stage 3 (first-pass parallel scan) standalone. Requires an existing audit-id from a prior /oss-audit run.
---

Invoke the `oss-scan` skill. Useful for re-running scan after fixing a bug in an agent, or to add new findings without re-doing the survey.

Usage:
```
/oss-scan [<audit-id>]    # uses latest audit-id if omitted
```

Load `${CLAUDE_PLUGIN_ROOT}/skills/oss-scan/SKILL.md` for full instructions.
