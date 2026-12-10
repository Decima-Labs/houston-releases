---
name: implement
description: "Build the work described by a spec, a set of tickets, or a mission."
disable-model-invocation: true
---

# Implement

Build the work the user described in the spec, tickets or mission.

## Picking up a mission

Given a mission id, or asked for the next mission, start here, with Houston's missions tools.

1. **Choose it.** A named id is the one. Otherwise take the first `next` mission in `missions_list` whose `## Blocked by` missions are all done; when there is none, take a `backlog` one whose blockers are all done.
2. **Read it** with `missions_show`. Its body is the spec.
3. **Claim it** with `missions_move` to in-flight before the first edit. If Houston started you on it, it is already there and the move changes nothing.
4. **Link it.** `missions_link` its branch once the branch exists, and its PR once the PR is open. Houston moves it to Done when every linked PR has merged and every item under its `## Done when` is ticked: tick each with `missions_edit` as it's finished.

## Before the first edit

Work that will produce a PR has a mission before the first commit. Built from a spec or tickets with no mission yet, file one with `missions_new`, status in-flight, and link it to the branch.

Confirm the branch. Work lands on a feature branch, never `main` or `master`; if you're on the default branch, branch first. Read the repo's `CONTRIBUTING.md` for how it tests, pushes and merges.

## The loop

Work the slices you agreed in the spec, one vertical slice at a time. Typecheck often, and prove each slice by driving the real app through it with the repo's verification kit; with no kit, build one first with the `verification-kit` skill (`/houston-skills:verification-kit`).

Keep the commits in logical units: one commit per coherent change, not one per file. Most merges land as merge commits, so these stay in history permanently.

## Before you call it done

1. **Proven by the kit**: every behaviour you changed has been driven through the real app, with the evidence kept, at the bar the repo's `CONTRIBUTING.md` sets.
2. **Review the diff** with the `code-review` skill (`/houston-skills:code-review`): the three-axis review, not a built-in bug hunt of the same name. Resolve its findings or state plainly which you're accepting and why.
3. **Real UI change?** Launch it and screenshot the affected states before claiming it works.
4. **Commit and push.** Only the user's name on the commit: no co-author trailers, no tool attribution.
5. **Audit it.** A commit, push or PR needs no audit entry: GitHub and the mission board hold them. Audit only what leaves no other record, as it happens, where the user's instructions keep audits.
6. **Open the PR, link it, and watch CI.** `missions_link` the PR right after `gh pr create`. `gh pr checks` after opening; a PR is not done until CI is green. Diagnose and fix red rather than walking away from it.

Based on [mattpocock/skills](https://github.com/mattpocock/skills) (MIT, see `LICENSE`).
