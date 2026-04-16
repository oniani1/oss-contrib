# Node / TypeScript reproducer starter

Minimal Node+TS scaffold for reproducing bugs in Node libraries and applications.

## Fill in

1. Add target dependencies to `package.json` `devDependencies` (or `dependencies` if runtime).
2. Paste suspect code into `src/main.ts` (or split across files mirroring the target).
3. Drive the bug in the `main` function.
4. Optional: add a vitest test in `src/*.test.ts` for the regression check.

## Build and run

```bash
npm install              # or pnpm install / yarn install based on target's lockfile
npm start                # tsx runs src/main.ts directly
npm test                 # vitest for regression test, if you added one
```

## Windows note

If the target project uses `fs-xattr` or other native modules that don't build on Windows, stub them as described in `rules/hints/node-ts.md`.

## Evidence labels

- `repro-proven` — `npm start` exits non-zero with clear `BUG_REPRODUCED:` prefix.
- `live-verified` — same with services running via compose.
- `fix-verified-offline` — after applying `fix.patch`, `npm test` passes.
