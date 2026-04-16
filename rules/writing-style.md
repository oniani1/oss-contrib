# Writing style

All prose this plugin produces — commit messages, PR descriptions, issue bodies, report summaries, inline comments — follows these rules. If you are drafting any text that could end up in a maintainer's inbox, re-read this file before you write.

## Banned words and phrases

Never use these. Pick a plain, specific alternative instead.

**AI vocabulary**: delve, tapestry, testament, landscape (metaphorical), pivotal, crucial, intricate, intricacies, meticulous, meticulously, vibrant, bolstered, underscore, interplay, garner, enduring, fostering, showcasing, highlighting, emphasizing, enhance, align with

**Promotional fluff**: boasts, groundbreaking, renowned, nestled, in the heart of, profound, diverse array, exemplifies, commitment to, featuring, rich (when vague)

**Fake-depth**: cultivating, encompassing, valuable insights, resonate with, ensuring (when hand-wavy), reflecting, symbolizing, contributing to

**Significance inflation**: stands/serves as, is a testament, vital/significant/crucial/pivotal/key role, underscores importance, reflects broader, setting the stage, key turning point, evolving landscape, focal point, indelible mark, deeply rooted, represents a shift

## Banned structural patterns

- "Not just X, but also Y" — say what it is, skip the rhetorical setup.
- Rule of three — don't default to three-adjective or three-phrase lists.
- Elegant variation — if "client" is the right word, say "client" again, don't cycle through "instance", "handle", "connection object".
- Trailing `-ing` analysis — "highlighting the importance of...", "underscoring the need for..." — cut it.
- "Despite its [good things], [subject] faces challenges..." — state facts without formula.
- Section summaries restating what was just said.
- Didactic disclaimers — "It is important to note that...", "It should be emphasized...".
- "Let's explore/dive into/take a look at..." — just do it.
- Vague attributions — "Experts argue", "Industry reports suggest" — name the source or drop it.
- Overuse of em dashes — one per paragraph max, prefer commas or periods.

## What to do instead

- Use "is", "are", "has" — don't replace them with "serves as", "stands as", "represents", "offers".
- State facts. No inflation.
- Be specific. Replace vague praise with concrete detail.
- One precise word beats three vague ones.
- Repeat a word if it's the right word.

## Format for artifacts

### Commit messages

- One-line summary, under 72 chars, imperative mood (`fix:`, `feat:`, `chore:`, `docs:`, `ci:`, `test:`, `refactor:`).
- Match the target repo's existing commit style. Read `git log --oneline -30` before committing.
- Optional longer body only if the "why" isn't obvious from the diff. Skip if the diff is self-explanatory.
- Never include `Co-Authored-By: Claude` or "Generated with Claude Code" footers unless the target repo has no policy against them (most do).

### PR descriptions

- Short, direct. "Closes #N" line prominent.
- Test plan section only if the repo template asks for one. Otherwise skip.
- No ASCII diagrams unless the repo convention uses them.
- No bold-for-emphasis on every other line.
- One em dash per paragraph maximum.

### Issue bodies

- Description: what, expected, actual, one to three sentences each.
- Repro: numbered steps or a code block.
- Environment: only if relevant; match the template if one exists.
- No "Hope this helps!" or "Let me know if you need more info!" closers. The issue body stands on its own.

### Report output

- Findings listed most-evidence-first.
- Each finding: title, file:line, severity, labels, one-sentence summary, suggested routing.
- Dropped candidates listed separately with their drop reason.
- No padding, no executive summary section, no "this audit found N issues" preamble.

## Match the target repo

Before drafting any artifact, read:

- 5-10 recent commit messages in the target repo
- 2-3 recently merged PRs (bodies)
- Any `CONTRIBUTING.md` or `PULL_REQUEST_TEMPLATE.md`

Mirror the register. If the repo's commits are all terse lowercase, don't submit a 3-paragraph essay. If the repo's PRs have test-plan checkboxes, include one. If they don't, don't invent.

## Specificity over generality

Bad: "This fix addresses an edge case in the codec."
Good: "RawDecoder returned Ok(None) on zero-byte frames, which tonic surfaces as 'Missing response message'. Dropped the short-circuit; empty frames now round-trip correctly."

The difference: the second one has the error message the maintainer will grep for.

## When generating code comments

Default to no comment. Only add one when the WHY is non-obvious: a hidden constraint, a subtle invariant, a workaround for a specific bug, behavior that would surprise a reader. If removing the comment wouldn't confuse a future reader, don't write it.

Never write comments that say WHAT the code does (the code does that). Never reference "the user's task" or "the current ticket" — those rot as the codebase evolves.
