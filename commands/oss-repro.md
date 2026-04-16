---
description: Run stages 8-9 (reproducer build + offline reproduction) for one or more findings.
---

Invoke the `oss-repro` skill. Builds a standalone reproducer for each specified finding and tries to reproduce the bug offline.

Usage:
```
/oss-repro <audit-id> <F-id> [<F-id>...]
/oss-repro <audit-id>                      # all findings with peer-reviewed label
```

Load `${CLAUDE_PLUGIN_ROOT}/skills/oss-repro/SKILL.md` for full instructions.
