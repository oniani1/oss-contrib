# Hint: GitHub Actions

Loaded when `.github/workflows/` exists. Covers pitfalls from the pnpm/action-setup session and from auditing Supabase + Twenty CI configs.

## Common bugs in action repos

### Build output not rebuilt before release

**Detection**: repo has a `dist/` directory committed, but no pre-commit / pre-release hook forces rebuild. Actions run the committed `dist/index.js`, not the current source.

**Example**: pnpm/action-setup uses esbuild to bundle `src/index.ts` to `dist/index.js`. If the source changes and `dist/` isn't rebuilt, the Action runs stale code.

**Fix**: pre-commit hook that runs `pnpm build` and fails if dist is dirty.

### PATH ordering bugs

**Detection**: setup-style actions that `addPath` multiple directories, and where ordering matters.

**Example**: pnpm/action-setup PR #230. The bootstrap pnpm v11 at `$PNPM_HOME/pnpm` shadowed the self-updated target at `$PNPM_HOME/bin/pnpm` because `addPath` calls were in the wrong order.

**Pattern to flag**: two `addPath` calls to different dirs within one action run. Check the order; the later `addPath` wins (prepended).

### VERSION_FIELD extraction from packageManager

**Detection**: action reads `packageManager` field from `package.json` to determine which version to install.

**Pattern**: `packageManager: "pnpm@10.28.1"` format. The action must split on `@` and take the second part.

**Bug pattern**: action uses regex or manual parsing that returns `undefined` for certain formats (edge cases: version with build metadata, scoped package names).

## Workflow hygiene

### Matrix fail-fast

**Bug pattern**: `strategy.matrix` without `fail-fast: false`. One failure cancels all other jobs; you lose visibility into which versions actually passed.

**Fix**: always set `fail-fast: false` for matrices over PG versions, Node versions, OSes.

### Action version pinning

**Bug pattern**: `uses: actions/checkout@v6` mixed with `uses: actions/cache@v3`. Usually a migration artifact.

**Fix**: pin all third-party actions to the same major where possible. Use `@vN` for stability; `@sha256:...` for supply-chain sensitivity.

### Release workflow brittleness

**Detection**: release.yml has long chains of `cd ../../../../../..` or relative symlink paths.

**Example**: pg_grpc's release.yml packages .deb artifacts with a brittle path chain. Easy to break with directory renames.

**Fix**: extract packaging to a script in `scripts/package-deb.sh` using `$GITHUB_WORKSPACE` or `pushd`/`popd`.

### Test vs release matrix drift

**Bug pattern**: `test.yml` runs pg13 only; `release.yml` builds pg13-pg18. Regressions on pg14+ surface at release time, not PR time.

**Fix**: align the matrices. `release.yml` should depend on `test.yml` passing across the same versions.

## CI hygiene checks

- `cargo audit` / `npm audit` / `pip-audit` step on schedule or per-PR
- MSRV pinned in `Cargo.toml` / `.nvmrc`
- `cargo fmt --check` / `eslint` gated on PR
- CI status badge in README
- Bug report template asks for language/tool versions (Rust, Node, etc.)

## Common sibling patterns

- If one workflow uses an action version, check the others; version skew often appears across files.
- If one workflow runs on `push` + `pull_request`, check the others; inconsistent triggers miss events.
- If one action's `Caches Rust dependencies` is keyed by `runner.os`, check others for the same.

## What NOT to report

- Cosmetic ordering (unless it causes actual failures)
- Minor name changes between actions/checkout versions (they're compatible)
- Missing cron triggers unless the audit finding calls for scheduled runs
