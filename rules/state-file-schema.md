# State file schema (findings.json)

Every `/oss-audit` run creates `./<audit-id>/findings.json` in the user's cwd. All skills in this plugin read and write it. It is the single source of truth between stages.

## Location

```
<cwd>/<audit-id>/findings.json
<cwd>/<audit-id>/repro-F001/
<cwd>/<audit-id>/repro-F002/
<cwd>/<audit-id>/report.md
```

`audit-id` format: `YYYY-MM-DD-<repo-slug>-<rand4>`, e.g. `2026-04-17-pg_grpc-a1b2`.

## Full schema

```jsonc
{
  "version": 1,
  "audit_id": "2026-04-17-pg_grpc-a1b2",

  "target": {
    "url_or_cwd": "https://github.com/CSenshi/pg_grpc",
    "local_path": "/home/dev/pg_grpc",
    "commit_sha": "abc1234...",
    "branch": "main",
    "is_monorepo": false,
    "packages": []
  },

  "profile": {
    "languages": ["rust"],
    "build_tools": ["cargo", "cargo-pgrx"],
    "test_framework": "pgrx-tests",
    "required_services": ["postgres", "grpcbin"],
    "test_commands": {
      "default": "cargo pgrx test pg15",
      "fast": "cargo pgrx test pg15 <single-test>"
    },
    "existing_issues": [
      { "number": 16, "state": "OPEN", "title": "..." }
    ],
    "recent_merged_prs": [
      { "number": 17, "title": "...", "merged_at": "..." }
    ]
  },

  "tools": {
    "docker": { "status": "installed", "version": "29.2.1" },
    "cargo": { "status": "installed", "version": "1.88.0" },
    "cargo-pgrx": { "status": "missing", "install_hint": "cargo install cargo-pgrx --version 0.17.0 --locked" }
  },

  "budget": {
    "max_findings": 10,
    "max_wall_time_minutes": 90,
    "started_at": "2026-04-17T10:00:00Z"
  },

  "flags": {
    "stages": null,
    "skip": ["propagation"],
    "packages": null,
    "no_fix": false,
    "fix_only": null,
    "auto": false
  },

  "stages_completed": ["survey", "toolkit", "scan", "filter", "peer-review"],
  "stages_skipped": ["propagation"],
  "stages_degraded": [
    { "stage": "live", "reason": "docker not installed; user declined" }
  ],

  "findings": [
    {
      "id": "F001",
      "title": "RawDecoder drops empty response bodies",
      "file": "src/call.rs",
      "line": 162,
      "package": null,
      "severity": "high",
      "discovered_by": "code-auditor",
      "discovered_at_stage": 3,
      "summary": "RawDecoder.decode returns Ok(None) on zero-byte frames, which tonic treats as 'stream ended early'. Breaks google.protobuf.Empty and default-valued responses.",
      "labels": [
        "source-only",
        "peer-reviewed",
        "propagation-scanned",
        "repro-proven",
        "live-verified",
        "boundary-tested"
      ],
      "dropped": false,
      "dropped_reason": null,
      "propagated_from": null,
      "propagated_to": ["F007"],
      "proposed_fix": {
        "summary": "remove zero-bytes short-circuit in RawDecoder::decode",
        "diff_path": "repro-F001/fix.patch",
        "labels": [
          "fix-verified-offline",
          "fix-verified-live",
          "fix-verified-boundary",
          "fix-lint-clean",
          "fix-scope-minimal",
          "fix-peer-reviewed"
        ]
      },
      "routing": "open-pr",
      "notes": []
    }
  ]
}
```

## Field semantics

### Top-level

- `version`: schema version. Always 1 for v0.1.
- `audit_id`: unique id for this audit run.
- `target`: what's being audited.
- `profile`: output of stage 1 survey.
- `tools`: output of stage 2 toolkit probe.
- `budget`: limits and start timestamp.
- `flags`: parsed user overrides.
- `stages_completed`: ordered list of completed stages (named, not numbered).
- `stages_skipped`: stages intentionally skipped by flag.
- `stages_degraded`: stages that ran partially or failed; each has a reason.
- `findings`: array.

### Finding fields

- `id`: `F` + zero-padded 3-digit sequence, monotonic per audit.
- `title`: one-line human-readable.
- `file`: relative path from target root.
- `line`: 1-indexed line number.
- `package`: null if not a monorepo, else the package path.
- `severity`: `critical | high | medium | low`.
- `discovered_by`: which agent (or "propagation") surfaced it.
- `discovered_at_stage`: stage number (string, e.g., "3", "7-round-1").
- `summary`: 2-4 sentence explanation.
- `labels`: list of evidence labels earned (see verification-depth.md).
- `dropped`: true if filtered out; otherwise false.
- `dropped_reason`: null if not dropped, else a string from the false-positive catalog (e.g., `dead-code: no active callers found for cacheInvalidate`).
- `propagated_from`: id of parent finding if this was discovered via stage 7; null otherwise.
- `propagated_to`: ids of child findings spawned from this one.
- `proposed_fix`: null if no fix proposed, else an object with summary, diff_path, labels.
- `routing`: suggested next action (`open-pr | file-issue-with-repro | file-issue-only | skip`).
- `notes`: free-form list of strings for one-off observations (e.g., "boundary test: bug widens with unicode input").

## Read/write patterns

Skills use helper scripts:

```bash
# Read a field
${CLAUDE_PLUGIN_ROOT}/scripts/findings-read.sh <audit-id> .findings[0].labels

# Append a new finding
${CLAUDE_PLUGIN_ROOT}/scripts/findings-write.sh <audit-id> add-finding '{...}'

# Update a field
${CLAUDE_PLUGIN_ROOT}/scripts/findings-write.sh <audit-id> set '.findings[?(@.id=="F001")].labels' '["source-only","peer-reviewed"]'

# Drop a finding
${CLAUDE_PLUGIN_ROOT}/scripts/findings-write.sh <audit-id> drop F001 "dead-code: no active callers"
```

Helper scripts wrap `jq` for Windows-compatibility via Git Bash.

## Concurrency

Only the orchestrator skill writes `findings.json`. Subagents return structured strings; the orchestrator parses and commits. This avoids file locks and partial writes.

Skills never hold the file open across a subagent call. Read → close → spawn → collect → write.

## Resume

`/oss-audit resume` loads the latest `findings.json`, inspects `stages_completed`, and continues from the next stage in the pipeline. Flags in `flags` are preserved.

If the file is corrupt or missing, resume fails loudly with a clear error. Don't silently start a new audit.

## Size

`findings.json` stays small (typically < 100 KB). No blob data; diffs and large outputs live in separate files under `./<audit-id>/repro-<F-id>/`. Only paths are stored in the JSON.
