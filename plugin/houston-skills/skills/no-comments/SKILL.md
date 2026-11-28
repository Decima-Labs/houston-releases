---
name: no-comments
description: Strip the comments from a diff or files that break the no-comments rule, and turn each workaround a comment defends into a fix or a check. Use for /houston-skills:no-comments, or before opening a PR that adds comments.
---

# No comments

Scope: the files the caller names. Otherwise use the current diff against `main`, working tree included.

## What survives

A comment stays only when it is one of these:

- A licence header.
- Behaviour forced by something we cannot reshape: a platform, vendor, protocol or dependency quirk, with its issue or RFC link where one exists. Before keeping it, check the claim still holds on a live path.
- A formatter directive, or a lint suppression whose rule is style-only or faulty.

If you're unsure whether a keep applies, delete it. Everything else goes: narration, banners, commented-out code, `TODO`/`for now`, incident history, and anything saying `IMPORTANT`, `do not remove` or "rather than X".

## Steps

1. **Delete the comments.**
2. **Reshape the surprises in our own code.** Where a deleted comment explained one, rename, extract a function or add a type so the code says it.
3. **Remove the workaround a deleted comment defended.** Fix the root cause in scope. If the fix is out of scope, land the smallest in-scope fix and report the rest open.
4. **Encode the constraints.** For a constraint comment ("do not remove", "talk to X first"), add the cheapest check that enforces it, at the highest level the `correct` skill (`/houston-skills:correct`) names, then delete the comment. If nothing cheap fits, delete it and report the constraint open.
5. **Audit the suppressions in scope.** A suppression of a rule that catches real bugs goes, and the code under it is fixed.
6. **Report:**
   - comments deleted (a count);
   - comments kept, with the reason for each;
   - reshapes and fixes made;
   - checks added;
   - anything left open.

Moved prose that still matters, such as an incident or a rejected design, goes in the commit message or PR body.

---

Copyright © 2026 Decima Labs. All rights reserved. Use through Houston and Claude Code; not for redistribution.
