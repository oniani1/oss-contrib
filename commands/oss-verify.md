---
description: Run stages 10-11 (live verification + boundary testing) on reproducers. Requires Docker and any services the repo needs.
---

Invoke the `oss-live-verify` skill. Spins up required services via Docker and runs each reproducer against them.

Usage:
```
/oss-verify <audit-id> <F-id> [<F-id>...]
/oss-verify <audit-id>                     # all findings with repro-proven label
```

Load `${CLAUDE_PLUGIN_ROOT}/skills/oss-live-verify/SKILL.md` for full instructions.
