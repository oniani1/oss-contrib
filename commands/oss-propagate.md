---
description: Run stage 7 (pattern propagation) standalone. For each confirmed finding, spawn agents looking for siblings elsewhere in the repo.
---

Invoke the `oss-propagate` skill. Use this when you want to force a pattern-propagation sweep after reviewing peer-review outcomes, or to re-run propagation with different depth.

Usage:
```
/oss-propagate [<audit-id>]
```

Load `${CLAUDE_PLUGIN_ROOT}/skills/oss-propagate/SKILL.md` for full instructions.
