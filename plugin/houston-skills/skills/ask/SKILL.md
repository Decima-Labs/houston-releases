---
name: ask
description: Which skill or flow fits this situation. The router over every user-invoked skill.
disable-model-invocation: true
---

# Ask

You don't remember every skill, so ask. When to clear, compact, hand off or carry on between phases is in [PHASE-BOUNDARIES.md](PHASE-BOUNDARIES.md).

A **flow** is a path through the skills. Most work runs along one **main flow**; two **on-ramps** merge onto it. Everything else is standalone, or a vocabulary layer running underneath.

## The main flow: idea → shipped

1. **`/houston-skills:grill-with-docs`** sharpens the idea by interview, and leaves a paper trail in `CONTEXT.md` and ADRs. Start here whenever you're in a repo. No repo under you? **`/houston-skills:grill-me`** runs the same interview and saves nothing.

2. **Branch: can every question be settled in conversation?** If one needs a runnable answer (a state model, business logic, a UI you have to see), detour through **`/houston-skills:prototype`**, bridged by **`/houston-skills:handoff`** in both directions.

3. **Branch: is this a multi-session build?**
   - **Yes** → **`/houston-skills:to-spec`**, then **`/houston-skills:to-tickets`** to split it into tracer-bullet slices with blocking edges, published as missions. Then **`/houston-skills:implement`** per mission, `/clear`ing between each.
   - **No** → **`/houston-skills:implement`** right here, same context window.

   Either way `/houston-skills:implement` proves each slice with the repo's verification kit (**`/houston-skills:verification-kit`**), then closes out with **`/houston-skills:code-review`** before committing.

Keep steps 1–3 in **one unbroken context window** so the grilling, spec and tickets build on the same thinking. Each `/houston-skills:implement` then starts fresh from its mission.

## On-ramps

- **Something's broken** → **`/houston-skills:diagnosing-bugs`**. It refuses to theorise until one command already goes **red** on *this* bug. Its post-mortem hands off to `/houston-skills:improve-codebase-architecture` when the real finding is that there's no seam to lock the bug down.

- **A huge, foggy effort, too big for one session** → **`/houston-skills:wayfinder`**. Charts a map of **decision tickets** and resolves them one at a time until the way is clear. It produces decisions, not deliverables, then hands off to `/houston-skills:to-spec`. Save it for genuine fog; never a well-scoped feature.

## Codebase health

- **`/houston-skills:improve-codebase-architecture`** surveys for **deepening opportunities** and hands you candidates as a visual report. Run it every few days. It finds the candidate; `/houston-skills:codebase-design` is the bench you design it on.

## Vocabulary underneath

Model-invoked references. Reach for them when the **words**, not the process, are the problem.

- **`/houston-skills:domain-modeling`** — sharpen the project's *domain* language, resolve overloaded terms, record hard-to-reverse decisions as ADRs. Keeps `CONTEXT.md` a clean glossary.
- **`/houston-skills:codebase-design`** — the deep-module vocabulary (module, interface, depth, seam, adapter, leverage, locality) for designing a module's *shape*.
- **`/houston-skills:writing-for-agents`** — how to write anything an agent consumes: a skill, `CLAUDE.md`, a pointed-at doc. Reach for it before editing your own config.

## Standalone

- **`/houston-skills:grill-me`** — the interview, stateless. For plans, designs, writing: anything with no repo under it.
- **`/houston-skills:grilling`** — the interview primitive itself (rounds, the frontier, facts are the agent's job and decisions are yours). Reach for it directly only when you want the interview with no wrapper.
- **`/houston-skills:prototype`** — throwaway code that answers one design question. Kept as a primary source on a `prototype/<name>` branch, out of main.
- **`/houston-skills:research`** — delegate reading legwork to a background agent; it returns a cited Markdown file.
- **`/houston-skills:resolving-merge-conflicts`** — works an in-progress conflict hunk by hunk, resolving by intent. Never `--abort`.
- **`/houston-skills:handoff`** — compact this conversation into a portable file for another session, harness, or person.
- **`/houston-skills:wait-what`** — fire it the moment a message doesn't land; the agent re-pitches in plain English using `CONTEXT.md` vocabulary.
- **`/houston-skills:to-questionnaire`** — when what's blocking you is in *someone else's* head. Writes them a questionnaire; what comes back feeds `/houston-skills:grill-with-docs`.
- **`/houston-skills:wizard`** — generates an interactive bash script for steps only a human can take: provisioning, credentials, CI secrets, an unfamiliar dashboard.
- **`/houston-skills:correct`** — the user keeps correcting the same mistake in a repo: make it impossible with architecture, types or a lint, docs last.
- **`/houston-skills:no-comments`** — strip a diff's comments down to the rare why the code can't say, and fix the workarounds they defended.
- **`/houston-skills:stacked-prs`** — when change B builds on unmerged change A.
- **`/houston-skills:webapp-testing`** — launch the local app and visually verify a UI change.
- **`/houston-skills:verification-kit`** — build or audit a repo's kit for driving the real app and keeping evidence, so a review reads proof instead of the diff.
- **`/houston-skills:frontend-design`** — building a user-facing interface.
- **`/houston-skills:macos-hig`** — designing or reviewing a Mac app's screens, controls and icons against Apple's guidelines.
- **`/houston-skills:apple-design`** — making it feel fluid: springs, gestures, interruptible motion, translucent materials, UI type. Model-invoked; `frontend-design` defers to it for motion, materials and type.

Based on [mattpocock/skills](https://github.com/mattpocock/skills) (MIT, see `LICENSE`).
