---
description: Run stage 12 (fix verification, all 6 angles) for one or more findings with a proposed fix.
---

Invoke the `oss-fix-verify` skill. For each finding with a `proposed_fix`, runs through all 6 sub-stages: behavioral, live regression, boundary re-test, static, scope, peer review.

Usage:
```
/oss-fix-verify <audit-id> <F-id> [<F-id>...]
/oss-fix-verify <audit-id>                 # all findings with a proposed_fix
```

Load `${CLAUDE_PLUGIN_ROOT}/skills/oss-fix-verify/SKILL.md` for full instructions.
