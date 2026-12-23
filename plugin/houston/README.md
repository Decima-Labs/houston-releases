# Houston plugin for Claude Code

Streams what each Claude Code agent is doing to Houston. On every session start and end, prompt, tool call (as it starts, and as it finishes or fails), permission request, notification, subagent start and finish, and stop, Claude Code runs `scripts/houston-event.sh`. The script picks out the few fields Houston shows and sends them to Houston as one line on `~/Library/Application Support/Houston/events.sock`.

A tool call shows the moment it starts, so a ten-minute build reads "Running swift build" while it runs, not the step before. Houston applies what each event says to its agent at once: working on a prompt or a tool call, waiting on a permission prompt, idle on a stop, failed on a stop failure. It doesn't wait for its next `claude agents` reading.

## Progress

The plugin's MCP server, `eta` (`scripts/houston-progress.sh`), gives each session one tool, `mcp__plugin_houston_eta__progress`, and adds a short "Progress bar" section to its system prompt saying when to use it: for work of three or more steps, or over about three minutes, `start` with a title, the steps and a guess in minutes, `next` as each step finishes, with `add_steps` when the work grows, and `finish`. Houston shows the plan, the step it's on and the time left on the agent's tab, its session bar and Now.

The server keeps nothing. It hands each call, with the session's id and the call's arguments, to Houston as one line on `~/Library/Application Support/Houston/progress.sock`, and passes Houston's one-line answer back as the tool's result. When Houston isn't running, or doesn't answer within 3 seconds, the result tells the agent to carry on without a progress bar. It needs `/usr/bin/jq`; without it the server exits, and Claude Code lists it as failed.

Subagents and teammates share their session's server, so a call of theirs would take over the session's plan. `scripts/houston-progress-guard.sh`, a `PreToolUse` hook on the progress tool alone, refuses any call that carries an `agent_id`, with "Only the main thread reports progress; subagents are tracked automatically." Claude Code waits for it, as for the artifacts hook below; it reads nothing but the event on its stdin.

## Houston's tools

The plugin's second MCP server, `houston`, is `houston mcp`: the houston command Houston installs on your PATH (Houston › Install 'houston' Command in PATH…). `scripts/houston-mcp.sh` starts it, finding the command on the PATH, else in `~/.local/bin` or `/usr/local/bin`, else in Houston.app, so it starts whatever PATH Claude Code has. A houston from before `houston mcp` would take `mcp` for a folder to open, so it runs only a command whose help lists `houston mcp`. It lists the tools Houston has, asking Houston for them on `~/Library/Application Support/Houston/agent.sock`, with instructions that tell the agent when to reach for each, and hands each call to Houston as the session it's working for. An agent reads anything; changes what its session made; and anything else asks you first, on the bell. While Houston isn't running it lists the tools Houston last had, and each call says to carry on without it. Without a houston new enough, Claude Code lists the server as failed, `/mcp` shows why, and the rest of the plugin works as before.

### Codex and Antigravity CLI

Neither takes this plugin, so Houston adds the same server to each when you turn on Houston's tools in Settings › Agents › Codex or › Antigravity CLI. It shows every file it adds first, writes nothing if one changes before you say so, and turning it off takes out exactly what it added. For Codex that's a `[mcp_servers.houston]` block at the end of `~/.codex/config.toml`; for Antigravity CLI, the server in `~/.gemini/config/mcp_config.json`, the rule `mcp(houston/*)` in `~/.gemini/antigravity-cli/settings.json`'s `permissions.allow`. An older Houston also added its skills and working rules, and for Gemini CLI an extension in `~/.gemini/extensions/houston`; Update takes those out, leaving any file you changed. Each runs `~/Library/Application Support/Houston/bin/houston-mcp`, which Houston writes, and which finds the houston command the way `scripts/houston-mcp.sh` does.

What follows is how Codex takes the server, which holds whichever way it was added. By hand, once Houston is up to date, add it to `~/.codex/config.toml`:

```toml
[mcp_servers.houston]
command = "houston"
args = ["mcp"]
default_tools_approval_mode = "approve"
```

Settings › Agents leaves a houston server you added by hand as it is.

`default_tools_approval_mode = "approve"` lets the thread call Houston's tools without Codex asking first. Houston still decides what needs you: a thread reads anything and changes what it made, and anything else asks you on the bell. Without that line, Codex asks before every tool Houston doesn't mark read-only, such as `browser_open`, `browser_read` and `browser_close`, and under `approval_policy = "never"` (`codex -a never`) it refuses them: "MCP tool call requires approval, but approval policy is never". `houston_status` and `browser_tabs` are read-only, so Codex never asks about them. To let through only some tools, leave the default out and give each its own `[mcp_servers.houston.tools.<tool>]` table with `approval_mode = "approve"`.

If Codex can't find `houston`, give the command's full path, such as `/Users/you/.local/bin/houston` (`command -v houston` prints it).

This is the way in to use. Codex 0.123 and later name the thread that calls in every tool call (`_meta.threadId`, the id its shell has in `CODEX_THREAD_ID`), and `houston mcp` takes each call as that thread's. That makes it the thread's own: `browser_open` opens a tab as the thread's, and `houston_status` names it. Codex starts MCP servers outside its sandbox, so this needs no sandbox setting.

- It works wherever Codex runs: `codex` in a terminal, including `codex resume` and `codex fork`, `codex exec`, and Codex.app and the IDE extension, whose app-server runs many threads in one process. Each call is the thread that made it, after `/new` too.
- A Codex older than 0.123 names no thread in its calls, and gives an MCP server nothing of its thread in its environment or as it starts. Then `houston mcp` sends Houston the `codex` process it runs under, and Houston calls it by the thread it lists for that process on the Agents screen, reading Codex's threads again, at most every 15 seconds, when it lists none yet. That works for `codex` in a terminal; after `/new` in the same `codex`, calls belong to the old thread until Houston lists the new one, within a minute. Under Codex.app, the IDE extension or `codex exec`, no listed thread holds the process, so their calls have no session: they read anything, own nothing, and every change asks you first, until Codex is updated.
- When an agent such as Claude Code runs `codex exec`, Codex's calls are its thread's, not the agent's that started it.

The shell commands, such as `houston browser open`, also work, and name the thread from the `CODEX_THREAD_ID` Codex gives its shell. But Codex's sandbox blocks the Unix socket Houston listens on, `~/Library/Application Support/Houston/agent.sock`, so a sandboxed shell needs one of these:

- `--sandbox workspace-write` with network access on, in `~/.codex/config.toml`. This lets its commands reach the internet too:

  ```toml
  sandbox_mode = "workspace-write"

  [sandbox_workspace_write]
  network_access = true
  ```

- For one command, `codex sandbox --allow-unix-socket ~/Library/Application\ Support/Houston houston browser tabs`.

We checked all of this on 26 October 2026 with Codex 0.161.0 in a terminal, in one thread with `--sandbox workspace-write` and `network_access = true`: `houston_status` named the thread, `browser_open`, `browser_read` and `browser_close` opened, read and closed a tab as the thread's own once Codex let them through, and `houston browser tabs` from the thread's shell reached Houston.

We first checked the sandbox with `codex sandbox` against a stand-in socket. A connection was refused under the default and workspace-write sandboxes, and also with a permissions profile's `network.unix_sockets` set to the folder. It went through with `network_access = true` or `--allow-unix-socket`.

We checked the thread in each call on 26 October 2026 against a stand-in MCP server and a stand-in model on this Mac, in a `CODEX_HOME` of their own: `codex exec` 0.161.0's call named its thread, and so did each of two threads in one `codex app-server`, the program Codex.app and the IDE extension run, both with Codex 0.161.0 and with the 0.140.0-alpha.2 inside Codex.app 26.609. Each thread had a `houston mcp` of its own, and none had its thread in its environment. The IDE extension isn't installed here, so it wasn't run; it starts the same app-server, and Codex's source sends `threadId` from one place for every way in (`codex-rs/core/src/mcp_tool_call.rs`, since 0.123.0).

## Artifacts

A page published to claude.ai with Claude Code's `Artifact` tool belongs to the Claude account that published it, so once the account in use changes, a later session can't update it or even read it. Houston's Settings › Agents › Artifacts says where pages go, On this Mac or On claude.ai, and writes it to `~/Library/Application Support/Houston/artifacts.json`: `{"folder": "/Users/you/.houston/artifacts", "place": "mac"}`, or `"place": "cloud"`.

`scripts/houston-artifacts.sh` reads that file with `/usr/bin/jq` before each `Artifact` call (`PreToolUse`, matching that tool alone), and Claude Code waits for it, 5 seconds at most. A file that isn't there, or can't be read, means On this Mac, in `~/.houston/artifacts`, as does a folder naming the old `~/Documents/Houston Artifacts`, so it holds without Houston running.

- **On this Mac**, a publish (an `Artifact` call whose action is `publish`, or that names none) is refused with `permissionDecision: "deny"`, and its reason says where pages go and how to make one: write it as `<folder>/<name>/index.html`, a short kebab-case name such as `release-notes`, with the files it needs beside it, following the artifact-design skill as for a published page; open it with `open`; edit the file to change it. Every other action, such as read, list or quickstart, goes ahead.
- **On claude.ai**, it prints nothing, and nothing is refused.

Without jq it prints nothing either, and it always exits 0, so an `Artifact` call never fails over it.

## Houston's browser

The houston server's instructions tell each session to use Houston's browser, its `browser_` tools, for any web page; Claude in Chrome only when you ask for Chrome by name; never to ask you to connect the Claude extension in Chrome; and `browser_logins` or `browser_ask_sign_in` when a page needs you to sign in. The sessions Houston starts or resumes have no Claude in Chrome at all (`--no-chrome`).

## Re-running CI

`scripts/houston-rerun-guard.sh`, a `PreToolUse` hook on Bash, reads a CI run before an agent re-runs it (`gh run rerun`, by run or `--job`, or the REST `…/runs/<id>/rerun`, `…/rerun-failed-jobs` and `…/jobs/<id>/rerun`) with one `gh run view <run> --json attempt,jobs`. It refuses the re-run, saying why and to fix the change and push or hand it back to its author, when the run is already past its first attempt, a job ran past its timeout, a job failed on a step of its own that didn't exit 75, or nothing failed or was cancelled. It lets one re-run through when every red job failed with no step of its own failing, as when a runner is lost or a job fails while being set up, or was cancelled; GitHub picks the runner. It lets one through too when every job that failed on a step of its own ended each failed step with exit 75 (EX_TEMPFAIL, a stop to run again, as when a runner waited out a Mac's build lock or its disk was under CI's floor), read from each job's check-run annotations. A command it can't read, or a run `gh` can't fetch, goes through. Claude Code waits for it, 15 seconds at most. It needs `/usr/bin/jq` and always exits 0.

## GitHub reads and pushes

- `scripts/houston-gh-budget.sh`, a `PreToolUse` hook on Bash, refuses a command that polls GitHub faster than once every 2 minutes (a `while` or `until` loop that calls `gh` or `api.github.com` with less than 120 seconds of sleep in a turn, a `for` or `while read` loop that sleeps less than that between its items, `watch` faster than that, and `gh pr checks --watch` or `gh run watch` without `--interval 120` or more), naming the watch that waits properly; one read of a pull request, its checks or runs (`gh pr view`, `gh pr checks`, `gh run list`, `gh run view`) goes through, and while Houston's `github-budget` file says fewer than 500 of the hour's shared GitHub requests are left, it holds `gh`'s pull request, run and API reads until they reset; merges, pushes, `gh pr create` and `gh api rate_limit` go through.
- `scripts/houston-push-guard.sh`, a `PreToolUse` hook on Bash, refuses a `git push` to main or master, one it can't read (`-c`, `bash -c`, `eval` or a variable), one that sends several refs (`--all`, `--mirror` or a wildcard), and one to a branch whose open pull request needs a person, as `ship_status` says; it's a nudge for honest agents, not a lock: GitHub's ruleset is what protects main.
- `scripts/houston-ship-gate.sh` isn't one of the plugin's hooks: **Settings › Agents › Claude Code › Push gate** installs it, with its parser, in `/Library/Application Support/Houston/Ship gate/` and names it in Claude Code's managed settings, and in the sessions Houston starts it refuses a `git push` or `gh pr create` until the repository's pre-PR check, from `.houston/ship.json`, has passed on the commit it sends (`houston ship check` runs it).
- `scripts/houston-push-refs.awk` is the push guard's and the ship gate's parser: it reads a shell command, quoted `bash -c` text included, and prints a line for each `git push` in it, with the branch it sends to, the commit, the remote and the `-C` folder, or a marker for main, the current branch, several refs, a variable or a push it can't read.

## Missions

Houston keeps each mission as a file under `~/Library/Application Support/Houston/Missions`, and which session started which in `session-family.json` beside it. Its `missions_` tools check who may change a mission and its `lead:`, and a session leads another only if it started it or leads one of its missions. Every session runs as the same user, so `scripts/houston-missions-guard.sh`, a `PreToolUse` hook on `Write`, `Edit`, `MultiEdit`, `NotebookEdit`, `Bash`, `Monitor` and any MCP server's `terminal_open`, keeps Houston's own tools the one way in. It refuses a call for what the call names, that folder, that file or a path that resolves to one of them, and never for its size or for being hard to read: a call that names none of them passes.

It refuses a file tool whose path is in that folder or is that file, after it expands `~`, `~user`, `~+` and `$HOME`, reads a relative path against the session's folder, follows each symlink before the `..` after it, even past a folder that doesn't exist yet, follows a symlink at the end of the path, ignores case, and takes any spelling the Mac's file system opens as that folder or file, such as `Miſſions`, as that one; and a file tool on another name for one of those files made by a hard link.

It refuses a Bash, `Monitor` or terminal command whose words, once quotes and backslashes are taken out, braces and globs are expanded as the shell would (a `{a..b}` sequence as a glob), and each is resolved the same way, name a file in that folder or that file, whether the command reads it or writes it. A word without a `/` counts when it names something in the command's folder, `${HOME:-…}` reads as `$HOME`, the text inside every quoted or backslash-joined word with a space, `;`, `&`, `|` or `$IFS` in it is read as more of the command, whatever runs it, and a zsh glob pattern (a `(…)` group, `<…>`, `^`, `#`, `~` or a `(#…)` flag) is read as `*`. A word that starts with a `~` name it doesn't expand, such as `~HOME/` or `~-/`, or with `$HOME` and a modifier, such as `$HOME:A/`, is read both as if that start were `~` and as if it were the command's folder; one that starts with another `$name/`, such as `$PWD/`, is read as if that start were the command's folder. A word it can't resolve, as through a folder it may not enter, names nothing. It also refuses any such command that runs from inside that folder, and one that does more than read and runs from Houston's support folder, which holds that file; a terminal runs from its `cwd`.

A folder that holds that folder, from Houston's support folder up to `~/Library`, is refused only where the command could move, remove or overwrite it: one that does more than read and has `rm`, `mv`, `rmdir`, `unlink`, `trash`, `rsync`, `ditto`, `shred`, `srm`, `chmod`, `chown`, `chflags`, `truncate`, `gzip`, `bzip2`, `xz`, `zstd`, `lz4`, `compress`, `zip`, `7z`, `osascript`, `python`, `perl`, `ruby`, `node`, `swift`, `git`, `xattr`, `dd`, `install`, `cp`, `ln`, `tar` or `unzip` as a word, a `-delete` or `-exec`, or `rmtree`, `removeItem` or `moveItem`. So `ls ~/Library/Application\ Support/Houston > f` passes and `mv ~/Library ~/gone` doesn't. A command only reads when it has at most 10,000 characters and its every command, alone or after `timeout`, is `cd`, `ls`, `pwd`, `du`, `stat`, `file`, `wc`, `head`, `tail`, `cat`, `grep`, `rg`, `find`, `echo`, `printf`, `sort`, `uniq`, `cut`, `tr`, `test`, `[`, `realpath`, `readlink`, `basename`, `dirname`, `true` or `pgrep`, joined by `|`, `;`, `&&`, `||` or `&`, with no redirect except to `/dev/null` or another descriptor, no `$(…)`, backquote, `$'…'` or `${…}` other than `${HOME}`, and none of the flags that write or run something (`find`'s `-delete`, `-exec`, `-ok`, `-fprint` and `-fls`, `rg --pre`, `sort -o`, `file -C`, `printf -v`, or a second file for `uniq`); those six commands also take no unquoted glob, brace or `$`.

A command that does more than read is checked for each folder it `cd`s, `pushd`es or `chdir`s to, past their options, a relative target read from the folder before it. It is refused when that folder is Houston's support folder or a folder in it, or, with one of the words above that move, remove or overwrite, a folder that holds it below the home folder, and the text has the word `Missions`, `Houston`, `Library` or `Application`, a `.` or `..` part, or a glob in a word that doesn't start with `~`, `$` or `/`; and when that folder is the home folder, the command has one of the words that move or remove, and the text has the word `Library` or a word whose first part is a glob that matches `Library`. One with a two-operand `cd`, which swaps part of the folder's path, is refused when it names `missions` or `session-family`, and one that names `CDPATH` or `cdablevars` is refused. It also refuses a command that says `Missions` at the start of a path, `Houston/Missions` or `session-family`, and either names Houston's support folder, has a word that resolves inside it, or runs from inside it.

A command whose words it can't be sure of is one with a `$'…'` or `<<` outside quotes; a `${` other than `${name}`, a backquote, or a backslash before a quote or a line break, outside single quotes; a `$(` inside double quotes; a quote left open; or a quote, backquote, backslash, `${` or `<<` in a `#` comment. A command that has a `~` name other than `~`, `~+` or the user's own, a `$HOME` or `${HOME}` with anything but `/` or a space after it, a shell (`sh`, `bash`, `zsh`, `dash`, `ksh`, `csh`, `tcsh`, `mksh` or `fish`, with or without a leading `=`), `eval` or `source` as a word or `.` as a word, or `ln`, `=ln`, `zf_ln` or `gln` beside any other command is taken the same way. Such a command is refused when its text, with quotes, backslashes and the line breaks they join taken out and case ignored, names `Application Support/Houston/Missions` or `session-family.json`; otherwise each word in that text that starts with `~`, `$HOME`, `${HOME}` or `/`, or has a `.` or `..` part, is resolved as above, a word with a space in it also up to each space, and a relative path through `Missions` is read from the command's folder and from each folder the text `cd`s, `pushd`es or `chdir`s to. The text of a here-document is left out of what counts as naming Houston's support folder, `Missions` or a change of folder unless the command has one of those shells, `eval`, `source` or `.`, which could run it.

When it can't be sure, it refuses. Before anything else it runs a loose name test, in perl, on the command, file path, notebook path and terminal `cwd` alone, so a long description or file content doesn't count. The test takes quotes and backslashes out, expands braces that hold a `/`, reads each glob, `$name`, `$(…)` and backquote as matching anything, follows `cd`, `pushd` and `chdir`, and finds whether a word could reach the Missions folder, `session-family.json`, or the whole of `~/Library`, `Application Support` or Houston's support folder; a text that names `session-famil` or `missions`, give or take four letters in the middle, counts too. When those fields hold more than 10,000 characters, the loose test's answer is the guard's. Otherwise the careful check above runs, and when it can't finish (more than 2 s, a brace with more than 10 commas, more than 2,000 paths once braces and globs are expanded, or an error), the loose test's answer stands in for it. The loose test gets 1.5 s and refuses the call if it runs out; each check runs in its own process group, which the guard kills whole when its time is up, so the hook answers well inside its 5 s timeout even at 20 MB. A link that loops is followed once; past 400 link hops in all, the call is refused. The refusal points the agent to `missions_show`, `missions_search` and `missions_list` to read a mission, and `missions_edit`, `missions_note`, `missions_move` and `missions_link` to change one. Reads with the `Read` tool pass. Without jq it prints nothing and lets the call through; input it can't read is refused; and it always exits 0. `scripts/verify/missions-guard-hook` hands it made-up calls of each kind in a scratch home.

It guards against a stray or misled write and is not a boundary. It knows a command's changes of folder only from `cd`, `pushd` and `chdir` in its text. A command that builds the path at run time gets past it: from a variable other than `$HOME`, inside another language, through a symlink the same command makes, or by copying a tree that holds `Library/Application Support/Houston/Missions` onto the home folder. So does a command of more than 10,000 characters that builds the path from a variable the loose test can't read.

## Making room for a new Claude Code

`scripts/houston-make-room.sh` runs as each prompt is submitted (`UserPromptSubmit`), and Claude Code waits for it, a second at most. It reads `make-room.json` in Houston's folder, the sessions Houston lists as running a Claude Code older than the one installed and those already `told`, and adds a notice once to a listed session's prompt (skipping sessions already in `told`): keep working as usual, and Houston restarts it on the new version, keeping the conversation, the next time nothing of its own runs and its prompt is empty, then tells it to carry on. Any other session, a subagent or no file prints nothing, and it always exits 0. The shell does all of it and starts no other program, which a test holds by running it where a fork kills it, since starting jq on a loaded Mac took past the hook's 5 s timeout.

## Install

Run this in your shell. It needs Claude Code 2.1.292 or later.

```bash
claude plugin install houston --marketplace Decima-Labs/houston-releases
```

Sessions you start afterwards load it. In a session that's already open, run `/reload-plugins`. To remove it, run `claude plugin uninstall houston@houston`.

Houston keeps it up to date with itself: Houston.app carries the plugins it was built with, and when Claude Code's copy is older, Houston points the `houston` marketplace at Houston.app's and updates them, once for each new version. Settings › Agents › Claude Code › Live activity plugin says when it did, and sessions already running keep the copy they started with until they restart.

## Permission prompts

When a session is about to ask you for permission to use a tool, Claude Code runs `scripts/houston-permission.sh` (`PermissionRequest`) and waits for it. It hands Houston the call on `~/Library/Application Support/Houston/permissions.sock` and waits for your answer on Houston's permission card: the session's card on Agents and the questions sheet, with the tool and its whole command, path, link or input, Allow, Always allow when Claude Code suggests a rule, a folder or edits without asking (never a mode that skips every prompt, nor a rule to deny or ask), and Deny. Your answer comes back as Claude Code's own decision, `hookSpecificOutput.decision.behavior` `allow` or `deny`:

- **Allow** runs the call once.
- **Always allow** runs it with `updatedPermissions` set to the one suggestion you chose. Houston's answer names only the suggestion's place in the list; the script takes the update from Claude Code's own event, so Houston can only ever apply what Claude Code offered.
- **Deny** refuses it and stops the agent (`interrupt`), as Esc does in its terminal. Your own words in the card's box deny it too, and Claude hears them (`message`) and goes on.

Houston holds a prompt only for a session it can't answer itself, such as one in Terminal, iTerm or Ghostty. For a session in one of Houston's own tabs, or in the background, which Houston answers by pressing keys, it answers the script at once with nothing. A session's own agent, any other session and any agent tool can't answer it: the socket takes a prompt in and gives a decision back on the same connection, and only your answer on the card makes one.

A question (`AskUserQuestion`) or a plan to approve (`ExitPlanMode`) is held the same way, but asked on its own card in the session's chat on Agents, rather than with Allow and Deny: every question with its answers, their descriptions and previews, words of your own and notes on a preview; or the plan, with Approve and a box for what to change. Your answers come back as Claude Code's own: the call allowed with your `answers` (and `annotations`, for your notes on a preview) put in its input, as its dialog would have put them, each under one of the questions the call asks; a plan approved, or refused with what you'd change, which Claude hears. Checked against Claude Code 2.1.314 on 30 October 2026, which took a hook's answers in place of its dialog's.

Claude Code shows its own prompt while the script waits (Claude Code 2.1.311 runs a session's `PermissionRequest` hooks beside its dialog, and the first answer wins), so you can answer in the terminal too; Houston takes the card down once that call finishes or fails, or the turn or session ends. A background subagent's prompt is the exception: Claude Code waits for its hooks before it shows that one, so it shows in the terminal once Houston lets it go.

The script prints nothing, and Claude Code's prompt is the only one, when:

- Houston isn't running, or its socket is there with nothing listening;
- Houston has no answer from you after 13 minutes (`PermissionHolds.wait`), and takes the card down; the script itself gives up after 810 seconds with nothing said on the socket (`nc -w`, `HOUSTON_PERMISSION_PATIENCE` in tests), and Claude Code stops it at 840 (`timeout` in `hooks/hooks.json`);
- the session runs with no terminal, `claude -p` or the Agent SDK (`CLAUDE_CODE_ENTRYPOINT` other than `cli`), which has its own way to decide;
- Houston answers anything but allow or deny.

It needs `/usr/bin/jq`, and always exits 0. It works only in sessions started after the plugin updates to 0.8.0, and for questions and plans to 0.8.1. From 0.8.2 it says when it cut a string of the call's input (`tool_input_cut`), and Houston's card then offers only Deny, as it can't show all that Allow would approve; and Always allow applies only a rule that allows, a folder or edits without asking, whatever the answer names.

## Behaviour

- The live-activity hooks are async, so Claude Code never waits for them. It waits only for the permission hook, at a permission prompt, as above, and for the progress tool's guard and the artifacts hook, which read nothing but their event and, for the artifacts hook, one small file.
- When Houston isn't running, the script finds no socket and exits at once.
- The script gives up on a send after a second, prints nothing, and always exits 0.

## What it sends

Only these fields leave the hook, picked out by `/usr/bin/jq` (shipped with macOS 15). Without jq the script sends nothing.

| Field | What Houston does with it |
|---|---|
| `hook_event_name`, `session_id`, `cwd`, `source`, `reason` | Which hook fired, for which session and folder, and how a session started or why it ended, such as `resume` or `logout` |
| `tool_name`, `tool_use_id` | The tool, and which call, so a call's start and finish make one row |
| `tool_input.description`, `tool_input.file_path`, `tool_input.notebook_path` | What a call does, in words: a Bash call's description, never its command; the file an edit touched, never the edit. A finished edit's whole path is kept for the collision radar, which compares the files agents change across worktrees |
| `message`, `title`, `notification_type` | A notification, and whether it means the agent waits for you |
| `error` | Why a turn stopped. A failed tool call's error, which is its output, never leaves |
| `agent_id`, `agent_type` | The subagent an event came from, and its type, such as Explore |
| `tool_input.subagent_type`, `tool_input.run_in_background` | For the Agent tool (Task in older Claude Code) only: the subagent it asked for, and whether it runs in the background. With the call's description, this names the subagent when it starts. Never the call's prompt |
| `last_assistant_message`, `agent_transcript_path` | For `SubagentStop` only: what a finished subagent said last, and where its transcript is, which Houston reads only inside `~/.claude/projects` |
| `prompt` | Its first 80 characters |
| `permission_mode` | The session's permission mode, for the bar at the top of its pane: shown in red while it bypasses permissions |
| `shells` | For `Stop` and `SubagentStop` only: how many shells the session runs in the background, counted from `background_tasks`. Never their commands |
| `command_hash`, `failure_hash` | As a call ends (`PostToolUse`, `PostToolUseFailure`): a Bash call's command, and how a call failed, each as a digest, a number that is the same for the same text and can't be read back. The failure's is of the lines of the call's error, or of a Bash call's output, that say something failed (an error, a failed test, a panic, a traceback, but not "0 failures"), with every number taken out, so two runs that failed the same way share it whatever their timings or line numbers; an error with no such line is taken whole. Nothing for a call you stopped. Houston tells an agent going round in circles from them: the same command failing the same way again and again while it changes files between runs. Never the command, the error or the output |
| `git.pr`, `git.push` | For a Bash call that opened, readied or reopened a pull request, or pushed a branch, as Claude Code reads the command (`tool_response.gitOperation`): the pull request's number, link and what was done, or the branch pushed. Houston watches that pull request's checks in the session's bar. Never the command or its output |

The permission hook is the exception, on its own socket: at a permission prompt, `houston-permission.sh` sends Houston the session, subagent and folder, the tool and its whole input, each string cut to 20,000 characters (500 when the line would still pass about 900 KB), Claude Code's `permission_suggestions` as they are, and a Bash command's digest, as above, so you can judge the call on the card. Houston keeps it only while the card is up, and only for a session it can't answer itself.

Every string is cut to 300 characters. Commands, file contents, edits, tool responses and errors (but for the pull request or branch a Bash call opened or pushed, and the digests above) and transcripts never leave the hook, and nor do the assistant's messages, except a subagent's last one as it finishes. Houston reads at most 64 KiB a line and keeps at most 100 sessions' activity, forgetting a session a day after no agent lists it. At most 1,000 events wait for Houston at once, and all that are waiting land together as one update; in a burst bigger than that it keeps the newest. It counts the events it dropped and the lines that weren't events, and logs both as they grow, at most once a minute (`log stream --predicate 'subsystem == "xyz.decima.houston" && category == "hooks"'`).
