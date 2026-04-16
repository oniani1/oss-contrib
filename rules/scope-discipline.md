# Scope discipline

Small, targeted fixes merge fastest. This file captures the evidence and the rules.

## Evidence from real sessions

| Session | Scope | Outcome |
|---|---|---|
| Supabase storage, 8 merged PRs | Each ≤50 lines, single file | All merged within hours to days |
| Twenty, 2 merged PRs (subdomain validation, null filter) | Under 20 lines each | Both merged same week |
| Twenty #18815 | New feature | Closed, "needs Discussion first" |
| Documenso #2642, #2640 | Medium-scope fixes | Ghosted 2+ weeks |
| Infisical #5886 | Small targeted fix | Open 16 days, green CI, still no reviewer |
| pg_grpc Empty-decoder fix | 2 lines removed | Merged within hours |

Pattern: minimal = merges fast. Ambitious = stalls or closes.

## Rules

### One fix, one PR

Never bundle two independent fixes into one PR, even if they're in the same file. The reviewer wants to validate one claim at a time. Two fixes in one PR = two claims they have to validate before approving.

If you find two bugs while investigating one, file the first, then the second. Don't fold them into a single branch.

### No "while I'm here" refactors

You might notice that the surrounding function has ugly variable names, or that the module could use a helper extraction, or that a comment is wrong. Do not touch any of that in a bug-fix PR.

Refactors belong in refactor PRs. Bug fixes belong in bug-fix PRs. Mixing them slows both down.

### Don't update deps unless forced

A bug fix PR shouldn't bump `react` from 18.1 to 18.2 "because we're here". Dependency updates are their own type of PR with their own review considerations.

Exception: the fix requires a specific version (e.g., new API in the latest release). Document why in the PR body.

### Don't reformat

Whitespace-only changes adjacent to your fix bloat the diff and obscure the real change. Leave formatting alone even if it's inconsistent with the rest of the file. If the repo has auto-formatting CI, it'll catch anything that matters; otherwise the maintainer will address it in a separate pass.

### Diff stat as a sanity check

Stage 12e in the pipeline runs `git diff --stat` on the proposed fix and compares it to the bug's blast radius. If the fix is:

- Under 10 lines: likely correct scope
- 10-50 lines: check each hunk; is every line necessary for the fix?
- 50-200 lines: be suspicious; ask "is this really minimal?"
- 200+ lines: almost certainly scope creep; file as issue first

The `fix-scope-minimal` label only applies if the diff stat matches the bug's blast radius.

### Structural bugs: file separately

If a single root cause manifests in 6 places (e.g., missing input validation across 6 endpoints), don't file one PR that touches all 6.

Options:

1. File 6 separate PRs. Title: `fix: validate X in endpoint A (1/6)`, etc. Maintainer can batch-review and merge as a group.
2. File one PR with all 6 IF you can explain in the body why bundling is the correct atomic unit (shared helper extraction, single pattern, tests that span them).

Default to option 1. The pipeline's propagation stage (7) flags candidates for option-1-style fan-out.

### Tests

Add tests when:

- The target repo has a test framework with existing tests
- There's a sibling test that exercises similar code (mirror its pattern)
- The reviewer will likely ask for them (check `CONTRIBUTING.md`)

Don't add tests for:

- Repos with no test framework (obvious: nothing to add them to)
- Trivial fixes (typo, one-char) where the test cost exceeds the fix cost
- Fixes where the existing test suite already covers the code path (as long as an existing test fails pre-fix and passes post-fix)

### When in doubt, file issue first

If you're unsure whether the fix scope is right, file an issue with the repro and ask. "I think this should be fixed in X; another option is Y; happy to PR whichever you prefer." Maintainers appreciate being asked.

This is especially true for:

- Fixes that touch public API shape
- Fixes that change error messages (breaking for users who match on them)
- Fixes that affect performance characteristics
- Any fix touching more than one module

### Don't clean up adjacent code

Found an unused import next to your fix? Leave it. Found a comment that refers to removed code? Leave it. Found a function that could be async? Leave it.

A bug-fix PR should have the property: "if you blame every changed line, all blame entries are about the one bug". Cleanup lines break that property.

### Rebase rather than merge

When the target repo's main has moved, rebase your branch, don't merge main in. Merge commits pollute the PR's history and make review harder. The plugin's rule-of-thumb commit style is linear; match it.

## How this interacts with evidence labels

A fix with 6 labels but `fix-scope-minimal` missing is suspect. Either:

- The fix is genuinely large because the bug is structural (rare; check)
- The fix has scope creep (more common; re-examine)

The report's suggested routing drops to `file-issue-with-repro` when `fix-scope-minimal` is missing, even if other labels are present. The reviewer needs to buy into the scope before we file.
