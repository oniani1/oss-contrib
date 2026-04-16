---
description: Render stage 13 report from the current findings.json state. Can be re-run any time to get a fresh snapshot.
---

Invoke the `oss-report` skill. Reads `findings.json`, sorts findings by evidence labels and severity, emits `./<audit-id>/report.md`.

Usage:
```
/oss-report [<audit-id>]    # uses latest audit-id if omitted
```

Load `${CLAUDE_PLUGIN_ROOT}/skills/oss-report/SKILL.md` for full instructions.
