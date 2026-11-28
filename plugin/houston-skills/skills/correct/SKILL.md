---
name: correct
description: Find the mistakes agents keep repeating in a repo and make each one impossible, by architecture first, then types, then a lint whose error names the fix, then a verification loop, with docs last. Use for /houston-skills:correct, or when the user corrects the same mistake twice.
---

# Correct

Change the repo so the next agent can't make the mistakes the user keeps correcting. Assume every contributor is an agent that sees only the files it opened, copies the nearest example, and takes the shortest path that compiles.

## Find the classes

Read the repo's recent history:
- commits, reverts and review comments;
- its `CONTRIBUTING.md`;
- comments that justify workarounds;
- what Houston's knowledge holds on the repo (`knowledge_search`), and your memory's lessons for it;
- the user's corrections in chat, which never reach git: search the last 60 days of this repo's session transcripts for where they told an agent it was wrong.

Group the mistakes into classes. A class counts once it has happened twice.

## Fix each class at the highest level that works

1. **Architecture.** Give each piece of state one owner and each task one supported way. Hide internals so the wrong import fails, and replace hand-synced lists with one source of truth. Delete the old way and any dead code an agent would copy.
2. **Types**, so the bad state can't be written.
3. **A lint or CI check** whose error names the file, type or function to use instead.
4. **A verification loop** that drives the real app through the behaviour and goes red on the mistake, with the `verification-kit` skill (`/houston-skills:verification-kit`).
5. **Docs last**, in `CONTRIBUTING.md`, and only for judgment calls. Nothing fails when an agent skips a sentence.

## Prove and land

- **Stop the bleeding first.** Land the check at once, with today's offenders in a baseline file the check reads. The check fails if the baseline grows. Clean the offenders up in later PRs, each one shrinking the baseline.
- **One small PR per class**, most frequent class first.
- **Prove each new check fails on a real past mistake.** Run the same command locally and in CI.
- **Exceptions** go on the offending line with a reason and an expiry date.
- **Cut the prose.** Once a check enforces a rule, cut the docs or memory that stated it down to a pointer at the check.

**Reply:** each class with its evidence, the level picked, and why a higher level didn't work.

---

Copyright © 2026 Decima Labs. All rights reserved. Use through Houston and Claude Code; not for redistribution.
