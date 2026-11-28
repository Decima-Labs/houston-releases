# houston-skills

Engineering skills for Claude Code, and a short set of working rules added to every session. Claude Code reaches for a skill when the work calls for it, or you can call one by name: `/houston-skills:code-review`.

## Install

```bash
claude plugin install houston-skills --marketplace Decima-Labs/houston-releases
```

That adds the `houston` marketplace and installs the plugin for every project. Sessions you start afterwards load it; in a session that's already open, run `/reload-plugins`. Houston's first-run flow runs the same install in one click. To remove it: `claude plugin uninstall houston-skills@houston`.

## The skills

| Skill | Use it to |
|---|---|
| `ask` | Find which skill or flow fits: the router over the rest, from idea to shipped |
| `grill-with-docs` | Sharpen an idea by interview in a repo, keeping `CONTEXT.md` and ADRs current as decisions land |
| `grill-me` | The same interview with no repo under it, saving nothing |
| `to-spec` | Turn the conversation into a spec, kept in `.scratch/` or filed as a mission |
| `to-tickets` | Split a spec into tracer-bullet tickets with blocking edges, filed as missions |
| `implement` | Build one mission end to end: claim it, prove it with the repo's verification kit, review, open and link the PR |
| `wayfinder` | Chart a huge, foggy effort as a map of decision tickets and resolve them one at a time |
| `handoff` | Write this conversation down as a file another session, agent or person can pick up |
| `code-review` | Review a branch, a PR or work in progress against the repo's standards, the spec it came from, and its security surface, each in a sub-agent of its own |
| `diagnosing-bugs` | Work a hard bug or a performance regression from a tight feedback loop to a fix the same loop proves |
| `grilling` | Have a plan, decision or idea questioned until every branch of it is settled |
| `resolving-merge-conflicts` | Finish an in-progress merge or rebase hunk by hunk, then run the project's checks |
| `stacked-prs` | Build, update and merge a chain of dependent pull requests |
| `frontend-design` | Build interfaces that are simple, obvious to use, accessible and checked rendered |
| `apple-design` | Make motion, materials and type feel fluid: springs, gestures, translucency, reduced motion |
| `codebase-design` | Design deep modules: small interfaces, clean seams, code that is easy to test |
| `domain-modeling` | Sharpen a project's vocabulary in `CONTEXT.md`, and record hard decisions as ADRs |
| `research` | Have a background agent answer a question from primary sources and write the findings down |
| `writing-for-agents` | Write skills, `CLAUDE.md` and other documents an agent reads |
| `prototype` | Answer a design question with throwaway code: a logic demo or several UI variants |
| `improve-codebase-architecture` | Survey a codebase for deepening opportunities and report the candidates visually |
| `wizard` | Generate a bash wizard that walks a person through steps only they can take |
| `wait-what` | Have the last message re-pitched in plain words when it didn't land |
| `to-questionnaire` | Write a questionnaire for what's blocking you that only someone else knows |
| `correct` | Find the mistakes agents keep repeating in a repo and make each one impossible: architecture, then types, then a lint, then a verification loop, docs last |
| `no-comments` | Strip a diff's comments down to the few the code can't say, and fix the workarounds they defended |
| `verification-kit` | Build or audit a repo's scripted way to launch the real app, drive it as a user does and keep evidence |
| `webapp-testing` | Drive a local web app with Playwright: check a change, read its console, take screenshots |
| `macos-hig` | Design or review a Mac app's screens, controls and icons against Apple's Human Interface Guidelines |

## The working rules

A SessionStart hook adds [`rules/rules.md`](rules/rules.md) to every session as context, for a new session, a resumed one, after `/clear` and after a compaction. In short: ask the question you have, match the ceremony to the ask, finish the whole scope, answer first and briefly, keep things up, keep secrets in the environment, scale tests with the work, turn a correction into a check, add no comments, follow the repository's CONTRIBUTING.md, land through its own rules and a Reviewer's verdict, show evidence rather than claims, treat slow as a design bug, and poll shared services gently. Your own `CLAUDE.md` and instructions outrank them.

Houston's first run turns them on when `~/.claude/CLAUDE.md` doesn't exist, and writes a starter one: a line saying the rules apply, how to turn them off, and an empty **My rules** section for your own, which outrank them. It never writes over a `CLAUDE.md` you have; with one, the rules start off and the switch is yours.

To turn the rules off and keep the skills, use either:

- the plugin's **Working rules** option: the switch on the plugin's row in Houston's Toolkit › Plugins, `claude plugin configure houston-skills@houston` (or `/plugin configure houston-skills@houston` in a session), or `--config rules=false` when you install;
- `HOUSTON_RULES=off` in the environment Claude Code runs in, such as `"env": { "HOUSTON_RULES": "off" }` in `~/.claude/settings.json`. `0`, `false` and `no` work too.

Either one turns them off. The hook prints nothing then, and it always exits 0, so a session never fails to start over it.

## In Codex, Gemini CLI and Antigravity CLI

This folder is also the one source of the skills and rules Houston gives Codex, Gemini CLI and Antigravity CLI, which take no Claude Code plugin. Houston.app carries a copy, and Settings › Agents › Codex, › Gemini CLI or › Antigravity CLI translates it for that agent as you turn Houston's tools and skills on: each skill is `houston-<name>`, so it never takes the place of one of yours, a skill named in another is called the agent's way (`$houston-grilling` in Codex, `/houston-grilling` in Antigravity CLI), and Claude Code's name, CLAUDE.md and AskUserQuestion become the agent's own. Codex gets the skills in `~/.codex/skills` and the rules at the end of `~/.codex/AGENTS.md`; Gemini CLI gets both in an extension of Houston's, `~/.gemini/extensions/houston`, and Antigravity CLI in a plugin of Houston's, `~/.gemini/config/plugins/houston`. Change a skill here and every agent's copy follows; Houston's tests fail on a change its translation doesn't cover.

## Where the skills come from, and their licences

| Skills | Source | Licence |
|---|---|---|
| `code-review`, `diagnosing-bugs`, `grilling`, `resolving-merge-conflicts`, `codebase-design`, `domain-modeling`, `research`, `writing-for-agents`, `prototype`, `ask`, `grill-me`, `grill-with-docs`, `handoff`, `wait-what`, `to-questionnaire`, `to-spec`, `to-tickets`, `implement`, `wayfinder`, `improve-codebase-architecture`, `wizard` | [mattpocock/skills](https://github.com/mattpocock/skills), adapted | MIT, Copyright (c) 2026 Matt Pocock: each folder's `LICENSE` |
| `apple-design` | [emilkowalski/skills](https://github.com/emilkowalski/skills), adapted | MIT, Copyright (c) 2026 Emil Kowalski: `apple-design/LICENSE` |
| `frontend-design` | [anthropics/skills](https://github.com/anthropics/skills/tree/main/skills/frontend-design), rewritten | Apache License 2.0: `frontend-design/LICENSE.txt` |
| `webapp-testing` | [anthropics/skills](https://github.com/anthropics/skills/tree/main/skills/webapp-testing), adapted | Apache License 2.0: `webapp-testing/LICENSE.txt` |
| `verification-kit` | pstack in [cursor/plugins](https://github.com/cursor/plugins), adapted | MIT, Copyright (c) 2026 Lauren Tan: `verification-kit/LICENSE` |
| `stacked-prs`, `correct`, `no-comments`, `macos-hig`, the working rules | Decima Labs | All rights reserved |

The adapted skills keep their own licences: each of those folders carries its MIT or Apache License 2.0 text, and what that licence allows still applies to it here. They are changed to stand on their own: references to tools and skills that don't ship here are gone or point at the skill that does.

`stacked-prs`, `correct`, `no-comments`, `macos-hig` and the working rules are Decima Labs' own, and each carries this notice:

Copyright © 2026 Decima Labs. All rights reserved. Use through Houston and Claude Code; not for redistribution.
