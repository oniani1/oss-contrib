# Hint: Node / TypeScript

Loaded when the target repo has `package.json`. Covers pitfalls from real Supabase (storage, supabase-js), Twenty, Documenso, and Infisical sessions.

## Windows-specific

### fs-xattr doesn't build on Windows

**Detection**: `package.json` imports `fs-xattr` or `@foxglove/fs-xattr`. Native module build fails on Windows with `node-gyp` errors.

**Workaround (dev only)**: stub the module. Create `node_modules/fs-xattr/build/Release/xattr.js`:

```js
module.exports = {
  get: () => Buffer.alloc(0),
  set: () => {},
  list: () => [],
  remove: () => {}
};
```

**In tests**: use `vi.mock('fs-xattr', () => ({ ... }))` to mock.

**Source**: Supabase storage required this workaround; documented in memory reference_storage_repo_windows_setup.

### MSYS_NO_PATHCONV for Docker volume mounts

**Detection**: target uses `docker run -v /path:/in-container` or `docker compose` with volume mounts.

**Workaround**: prefix Docker commands with `MSYS_NO_PATHCONV=1` on Git Bash:

```bash
MSYS_NO_PATHCONV=1 docker run -v /c/path:/work image
```

Without it, Git Bash translates `/c/...` to `C:/Program Files/Git/c/...` which doesn't exist.

### imgproxy can't start on Windows

**Detection**: `docker-compose.yml` includes an imgproxy service.

**Workaround**: skip it with `docker compose up <other services>` instead of `docker compose up`. Integration tests that depend on imgproxy (e.g., `render-routes.test.ts` in Supabase storage) will fail with 500s; document as known-Windows-env failures, not code bugs.

### `__dirname.includes('/dist/')` breaks on Windows

**Detection**: code paths that resolve assets using `__dirname.includes('/dist/')` or similar forward-slash checks.

**Workaround**: replace with `__dirname.includes(path.sep + 'dist' + path.sep)` or use `path.normalize()`. On Windows, `__dirname` uses backslashes, so the forward-slash substring never matches.

**Source**: Twenty's seed-dependencies loader had this bug; workaround is to manually copy assets after `nx build` on Windows.

## Twenty-specific

### nx start vs nx build + node dist/main.js

**Detection**: Twenty monorepo (`packages/twenty-server`, `nx.json` present).

**Problem**: `npx nx start twenty-server` runs `rimraf dist && NODE_ENV=development nest start --watch`. Two issues on Windows:
- Inline `NODE_ENV=development` fails (Windows needs `set NODE_ENV=development &&` or `cross-env`).
- `--watch` recompiles, which loses any manually copied assets.

**Workaround**: build once, then run the compiled output directly:

```bash
npx nx build twenty-server
cd packages/twenty-server
# manually copy non-TS assets that didn't get into dist
cp -r src/engine/core-modules/workspace/seed-dependencies/* \
      dist/engine/core-modules/workspace/seed-dependencies/
NODE_ENV=development node dist/main.js
```

**Source**: `reference_twenty_dev_setup_windows.md`.

### setup-dev-env.sh resets .env

**Detection**: Twenty's `packages/twenty-server/scripts/setup-dev-env.sh`.

**Problem**: running this script regenerates all `.env` files and wipes custom settings (like `ENTERPRISE_KEY` for feature flags).

**Workaround**: back up the `.env` files before running setup-dev-env.sh, or reapply custom settings after.

## Monorepo detection

- `package.json` with `"workspaces": [...]`
- `turbo.json`, `nx.json`, `lerna.json`
- `pnpm-workspace.yaml` (pnpm workspaces)

If any are present, enumerate packages and assume findings belong to specific packages, not the monorepo root.

## Test framework detection

From `package.json`:
- `"jest"` → jest
- `"vitest"` → vitest
- `"mocha"` → mocha
- `"@playwright/test"` → playwright (E2E; may run in separate process)

## Package manager

From `package.json`:
- `"packageManager": "pnpm@..."` → use pnpm (exact version matters for Supabase)
- `"packageManager": "yarn@..."` → use yarn
- `"packageManager": "bun@..."` → use bun
- absent → npm (default; try `npm ci` first)

If lockfiles disagree (yarn.lock + package-lock.json), flag as a bug; target repo should pick one.

## Common sibling patterns to scan

When code-auditor flags one of these, propagator should check siblings:

- Missing `await` on an async call → check all async call sites in the same module
- Unescaped user input in SQL template literal → check all query construction
- Missing null check after `Object.values(x)` → check all `Object.values` call sites
- `JSON.parse` without try/catch → check all parse sites handling external input
- Timer without clearTimeout on unmount → check all setTimeout/setInterval in React components
