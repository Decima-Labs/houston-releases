---
name: verification-kit
description: Build or maintain a repo's verification kit, the scripted way to launch the real app, drive it as a user does, and keep evidence, plus its feature map. Use when a shipped app has no kit, when a review needs proof a feature works, or to audit a kit that may have drifted.
---

# Verification kit

A kit lets any agent prove a change by driving the real app, so the reviewer reads evidence instead of the diff. Adapted from pstack's create- and maintain-verification-skill ([cursor/plugins](https://github.com/cursor/plugins)), MIT, Copyright (c) 2026 Lauren Tan: see `LICENSE`.

The kit lives in the repo as plain docs and scripts, never in `.claude/`:
- `scripts/verify/` holds `launch`, `doctor`, `drive` and `cleanup`, all executable;
- `docs/verify/README.md` is the feature map index, with one file per user-facing feature beside it;
- `CONTRIBUTING.md` links to it.

## Create

1. **Read the repo before asking the user.** Work out:
   - the surface a user touches;
   - the documented dev command;
   - the harness that already exists, such as Playwright, XCUITest, a PTY or curl;
   - the evidence it can capture;
   - whether two instances can run side by side.

   Fix a broken checkout before writing anything.
2. **Launch** starts the app from an empty data dir and waits until it's usable, not merely up. Each run gets its own ports and data dir, and the script refuses to drive an instance it didn't start.
3. **Doctor** is one read-only check: the process is up, it's the right build, the port is ours and auth is valid. Run it before the first drive and again after any surprise.
4. **Drive** uses stable handles, such as accessibility labels, routes and prompt strings, never coordinates.
5. **Evidence** captures:
   - the action and the resulting state;
   - side effects, read back from a second view;
   - the build revision.

   It goes in a named folder that cleanup never deletes.
6. **Cleanup** kills only what this run started, never by process name.
7. **Feature map.** Seed the top 3–5 features, following `feature-map-example/`. Each file has four sections: Sub-features; How to get to it (user POV); Driving it with `<harness>`; and Gotchas. A journey that can't pass reports the failure; never weaken it to pass.
8. **Prove the kit** by running it end to end once: launch, doctor, drive one feature, cleanup. Then confirm the evidence survived. A kit that was never run is a draft.

## Maintain

1. Check the index against the files: nothing missing, extra or dead.
2. Run one read-only subagent per feature to compare the feature file with the source, citing any drift.
3. Do a live pass that drives every feature at least once. Run doctor before the first drive and after any failure.
4. Triage what you find:
   - a wrong description is drift: fix the map;
   - behaviour that works but can't be driven is a gap in the kit: fix the kit;
   - broken behaviour is a product bug: report it, and keep it out of this PR.
5. Finish as one of: clean, with no PR; changed, with one PR of proven fixes; or blocked, naming what blocked it.

Only the kit's own files change during maintenance, never product code.
