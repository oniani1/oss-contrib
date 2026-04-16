---
description: Run the full oss-contrib audit pipeline on a repo. All 13 stages.
---

Invoke the `oss-audit` skill with the user's arguments. The skill orchestrates the full pipeline.

Usage:
```
/oss-audit <url|cwd> [--stages=...] [--skip=...] [--packages=...] [--budget=30m] [--max-findings=N] [--no-fix] [--fix-only=F001,...] [--auto]
/oss-audit resume
```

Parse the arguments per the skill's flag spec. Default target is `.` if no positional. Load `${CLAUDE_PLUGIN_ROOT}/skills/oss-audit/SKILL.md` for full instructions.
