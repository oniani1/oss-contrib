# Issue and PR discipline

These rules govern how the plugin (and you, when using it) interacts with the target repo's GitHub. They exist because maintainers reject work that looks automated, untested, or scope-bloated. Every rule in this file points at one goal: the maintainer should be able to say yes in under 2 minutes without second-guessing your claims.

## Issue before PR

Every PR links to an issue with `Closes #N` in the body. If an issue doesn't exist yet, file one first, wait 2-3 minutes, then open the PR.

Exception: some repos discourage separate issues for trivial fixes (typos, one-line bug fixes). Check `CONTRIBUTING.md`. If in doubt, file an issue.

## Check for existing work before filing

Before proposing any issue or PR:

1. Search open issues for the keywords in your finding. If one already exists, add context there instead of creating a new one.
2. Search merged PRs by the same keywords. If the fix already landed on main, drop the finding.
3. Search open PRs by keyword. If someone's already working on it, don't parallel-file.
4. Read the issue comments for claim markers like "I'll take this" or "working on this". Respect them.

Running `/oss-audit` does steps 1-3 automatically at stage 1. Step 4 still requires human judgment.

## Timing (2-3 minute spacing)

Space all GitHub-visible actions apart:

- Between filing an issue and opening its PR: at least 2 minutes, ideally 3+
- Between two separate issues: at least 2 minutes
- Between two separate PRs: at least 2 minutes
- Between filing anything and commenting on anything: at least 2 minutes

Dumping a burst of GitHub activity looks like a bot run. Spacing the interactions matches how humans actually work (thinking, writing, reviewing between each). The plugin surfaces a timing check as part of stage 13 reporting; respect it.

This matters less for comments on your own PRs. It matters most for issue-file + PR-open + second-issue cadence.

## Scope: one fix per PR

- One bug → one PR
- Don't bundle "while I'm here" cleanups
- Don't reformat surrounding code
- Don't rename variables "for clarity" while fixing a separate bug
- Don't update dependencies unless the fix requires a specific version

Maintainers merge small PRs faster. All 8 Supabase storage merges were ≤50-line fixes. All 3 Twenty merges were similar. Documenso PRs that bundled scope all stalled.

## Scope: match the bug's blast radius

If the bug is in one function, fix that function. If the bug is structural (missed in 6 places across a module), you have two options:

1. **Small fix**: file separately for each instance. Maintainer may ask to bundle; they won't ask to un-bundle.
2. **Bundle**: in the PR body, explain why bundling is correct (shared root cause, atomic by nature). Maintainer decides.

Default to option 1 unless option 2 is obviously right.

## PR body format

Match the target repo's template. If there's no template:

```
Closes #N

<one paragraph: what was broken and how it failed, in specific terms>

<one paragraph: what the fix does, without restating the code>

<optional: test plan bullets, if the repo usually asks for them>
```

No "Summary" H2 heading unless the template has one. No "Generated with..." footer. No Co-Authored-By lines unless the repo explicitly welcomes them.

## Issue body format

```
## Description
<2-3 sentences>

## Steps to Reproduce
<numbered or code-block>

## Expected Behavior
<1-2 sentences>

## Actual Behavior
<1-2 sentences; include full error message if relevant>
```

If the repo has an `ISSUE_TEMPLATE/bug_report.yml`, use its structure. The plugin detects this at stage 1.

## Reproducer link

When filing an issue for a bug we reproduced, link to the reproducer in our `<audit-id>/repro-<F-id>/` directory. Either push it to a gist / branch first, or paste the key files inline.

A reproducer the maintainer can run themselves in under 30 seconds is the highest-value artifact in the entire pipeline.

## Responding to reviews

- Read every review comment carefully before responding. Don't skim.
- Address each point explicitly, either with a code change or a reasoned reply.
- If the reviewer says "rebase on main", rebase. Don't argue.
- If the reviewer asks for tests, write tests. Don't push back unless the test is truly infeasible.
- Don't add new unrelated changes in response to review comments. That's scope creep.

## Real failure modes (to avoid)

From memory:

- **charlesBochet (Twenty)** called unverified PRs "disrespectful" after we opened #18821 without running the app. Always reproduce before filing.
- **Documenso #2641** was closed as "not ours" because we filed a bug that was really a Vercel auth config on their side. Always verify the bug is in the repo, not the environment.
- **Infisical #5886** has been open 16+ days with green CI and no reviewer engagement. Some repos are just cold; don't take it personally.
- **Twenty #18815** was closed as a feature request needing a Discussion first. Check the repo's process for feature vs. bug before opening.

## When NOT to file

Drop the finding (don't file anything) if:

- It's on our false-positive catalog
- It's already fixed on main (stage 5 catches this)
- Someone else has an open PR for it
- The severity is "low" AND the evidence is "source-only"
- The fix would require a design discussion and the repo process requires Discussion-first

It's better to have 3 high-quality merged PRs than 10 filed-and-ignored issues.
