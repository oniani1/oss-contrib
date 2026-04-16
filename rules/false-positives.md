# False-positive catalog

Six categories of "it looks like a bug but isn't". Every candidate finding from stage 3 walks through these in stage 4 before advancing.

Each category has real examples from past contribution sessions. Drop candidates that match, with an explicit reason written to `findings.json`.

## 1. Dead code

Code that looks buggy but is never executed.

**Tell**: the function, hook, or branch isn't called from anywhere in the active code path. `grep` for the identifier; count call sites.

**Real example (Supabase storage)**: a cache invalidation hook on object delete looked like a bug (wrong key), but tracing the mutation flow showed the actual delete path already refetched from scratch. The buggy hook was dead. Filing would have wasted review time.

**How to filter**: search for callers. If zero active callers, drop with reason `dead-code: no active callers found for <identifier>`.

## 2. Unreachable due to type or invariant

Code that would be buggy if reached, but the code paths that feed it guarantee it never will be.

**Tell**: a type refinement, exhaustive pattern match, or upstream validation upstream prevents the input class the buggy branch handles.

**Real example (Supabase storage)**: `fieldsToObject` had a `typeof value === 'number'` check that would return wrong results, but the call sites always pass form-data strings. The branch was syntactically wrong but functionally unreachable.

**How to filter**: identify the precondition the branch assumes. Check if upstream guarantees it never holds. Drop with reason `unreachable: upstream guarantees <invariant>`.

## 3. Impractical edge case

A real bug in some narrow configuration that nobody actually uses.

**Tell**: the bug requires setting a config to a value that's obviously wrong or unused in any real deployment.

**Real example (Supabase)**: `maxConnections=0` produced a real off-by-one, but nobody sets pool size to 0. Zero practical impact. Filing this wastes credibility for no benefit.

**How to filter**: ask "who would hit this in normal use?" If the answer is "nobody who configures this correctly," drop with reason `impractical: requires <configuration-nobody-uses>`.

## 4. Wrong component or layer

The bug exists, but it's in a different component than the one you found. The symptom is real; the fix location is wrong.

**Tell**: the user-facing issue is reported against one UI/module but the scanner pointed at sibling code with similar structure.

**Real example (Twenty #18819)**: the reported bug was a Kanban rendering issue. A bot analyzed table virtualization code (which had a superficially similar pattern) and flagged it. We almost fixed the wrong layer.

**How to filter**: re-read the issue, screenshots, error trace. Map symptom to component. If the file path in your finding isn't in that component, drop with reason `wrong-component: symptom is in <X>, finding is in <Y>`.

## 5. Already fixed on main

The bug existed in a past commit or release but has been fixed upstream.

**Tell**: the code lines referenced in the finding don't match latest main, or the fix landed in a recent commit.

**Real example (Twenty #18813)**: the scanner flagged a subdomain validation issue that had been fixed on main a week earlier. Filing it would have been embarrassing.

**How to filter**: stage 5 (source re-read on main) catches this automatically. Drop with reason `already-fixed: latest main no longer contains the referenced code` or `already-fixed: commit <sha> resolved this`.

## 6. Feature disguised as bug

An issue that's really asking for a design change, not fixing broken behavior.

**Tell**: the "bug" is that the system doesn't do X, but the current behavior is documented, tested, and intentional. A PR would need maintainer discussion first.

**Real example (Twenty #18815)**: the "bug" was that a certain flow didn't support multi-select. Fixing it was a feature request, not a bug fix. The maintainer closed the PR because it needed a Discussion first.

**How to filter**: ask "is this changing tested/documented behavior?" If yes, it's a feature. Drop with reason `feature-disguised: behavior is documented/tested as-is; needs Discussion first`.

## Applying the catalog

For each candidate in findings.json:

```
for cat in [dead-code, unreachable, impractical, wrong-component,
             already-fixed, feature-disguised]:
  if matches(candidate, cat):
    drop(candidate, reason=cat + ": " + specific_detail)
    break

if no category matched:
  advance(candidate, to_stage=5)
```

Record the category name + a one-sentence specific detail. Future audits learn from the specifics.

## Don't be over-eager

The catalog drops candidates. But a real bug that looks superficially like one of these categories can be mis-dropped. When unsure, advance. Stage 5 (source re-read) and stage 6 (peer review) will catch false-drops.

Better to let a borderline candidate reach reproducer build and then discover "can't reproduce" than to drop it prematurely and miss it.
