---
name: code-review
description: Review a diff since a fixed point on three axes: Standards, Spec, Security. Use when reviewing a branch, a PR, or work in progress.
---

Three-axis review of the diff between `HEAD` and a fixed point the user supplies:

- **Standards**: does the code conform to this repo's documented coding standards?
- **Spec**: does the code faithfully implement the originating issue / spec?
- **Security**: does the diff change a security-relevant surface, and is that change safe?

The axes run as **parallel sub-agents** so they don't pollute each other's context, then this skill aggregates their findings.

## Process

### 1. Pin the fixed point

Whatever the user said is the fixed point (a commit SHA, branch name, tag, `main`, `HEAD~5`, etc.). If they didn't specify one, ask for it.

Capture the diff command once: `git diff <fixed-point>...HEAD` (three-dot, so the comparison is against the merge-base). Also note the list of commits via `git log <fixed-point>..HEAD --oneline`.

Before going further, confirm the fixed point resolves (`git rev-parse <fixed-point>`) and the diff is non-empty. A bad ref or empty diff should fail here, not inside two parallel sub-agents.

### 2. Identify the spec source

Look for the originating spec, in this order:

1. Issue references in the commit messages (`#123`, `Closes #45`, a Jira key like `ABC-42`), fetched from wherever the project tracks its work (`gh issue view 123` for GitHub; ask the user if you can't tell).
2. A path the user passed as an argument.
3. A spec file under `docs/`, `specs/`, or `.scratch/` matching the branch name or feature.
4. If nothing is found, ask the user where the spec is. If they say there isn't one, the **Spec** sub-agent will skip and report "no spec available".

### 3. Identify the standards sources

Anything in the repo that documents how code should be written, such as `CODING_STANDARDS.md` or `CONTRIBUTING.md`.

Report only breaches of what the repo documents. Style, naming and future risks are left out (see step 5).

### 4. Spawn both sub-agents in parallel

**Standards sub-agent prompt** should include:

- The full diff command and commit list.
- The list of standards-source files you found in step 3.
- The brief: "Report, per file/hunk where relevant, every place the diff violates a documented standard: cite the standard (file + the rule). Skip anything tooling enforces, and leave out style, naming and future risks. Give each finding its proving command, its output, and what the intent requires; drop any you did not run. Under 400 words."

**Spec sub-agent prompt** should include:

- The diff command and commit list.
- The path or fetched contents of the spec.
- The brief: "Report: (a) requirements the spec asked for that are missing or partial; (b) behaviour in the diff that wasn't asked for (scope creep); (c) requirements that look implemented but where the implementation looks wrong. Quote the spec line for each finding. Leave out style, naming and future risks. Give each finding its proving command, its output, and what the intent requires; drop any you did not run. Under 400 words."

**Security sub-agent.** A sub-agent briefed as a security reviewer. Paste in the trigger surfaces below, and what the system *deliberately* collects and stores, so intended behaviour isn't reported as a leak.

Trigger surfaces: authentication and sessions; authorisation and access checks; secrets, tokens and credentials; parsing untrusted input (request bodies, uploads, URLs, file paths, deserialisation); shell commands and SQL built from input; outbound requests to URLs that input can steer; file and storage permissions, public buckets and CORS; cryptography and randomness; logging that could capture personal data or secrets; dependency, CI and deployment configuration.

Run it when the diff touches a trigger surface. A small diff (under ~50 lines) touching none of them takes an inline self-review against that list instead: note explicitly that you did it. The brief: "Report concrete exposure only: the path from an untrusted input or an unauthorised actor to data or capability it should not reach. Name the file and line. Design decisions you disagree with are not findings. Leave out style, naming and future risks. Give each finding its proving command, its output, and what the intent requires; drop any you did not run. Under 400 words."

If the spec is missing, skip the Spec sub-agent and note this in the final report.

### 5. Prove each finding

A finding survives only with its **proving command**, run against the real code. Each finding carries three lines: the command, what it printed, and what the intent requires instead. The sub-agents run them; a finding nobody ran is dropped, not softened.

Style, naming and future risks are left out on every axis: no command proves a name unclear or a risk that hasn't happened, so a finding that can only say "could", "might later" or "reads better as" is dropped too.

A **safe** verdict names the one fact the change's safety rests on ("the path is joined only after `resolve` strips `..`") and runs code that shows that fact holding.

### 6. Aggregate

Present the reports under `## Standards`, `## Spec` and `## Security` headings, verbatim or lightly cleaned. Do **not** merge or rerank findings, because the axes are deliberately separate (see _Why separate axes_).

End with a one-line summary: total findings per axis, and the worst issue _within each axis_ (if any). Don't pick a single winner across axes: that's the reranking the separation exists to prevent.

A security finding is not advisory. The change is not done until each one is fixed or explicitly accepted by the user, the same weight as CI green.

## Why separate axes

A change can pass one axis and fail another:

- Code that follows every standard but implements the wrong thing → **Standards pass, Spec fail.**
- Code that does exactly what the issue asked but breaks the project's conventions → **Spec pass, Standards fail.**
- Code that is clean and correct and ships a public bucket → **Standards pass, Spec pass, Security fail.**

Reporting them separately stops one axis from masking another. Security is the one most easily masked, because a well-written change reads as a safe one.

Based on [mattpocock/skills](https://github.com/mattpocock/skills) (MIT, see `LICENSE`).
