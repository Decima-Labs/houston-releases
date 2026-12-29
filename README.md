# Houston

Houston is a Mac + iPhone duo. On the Mac, Houston is both your terminal and mission control for your coding agents. Claude Code and Codex sessions run side by side in it. Houston shows what each one is doing, keeps a short list of what's blocked on you, and lets you jump into any session, take it over, and hand it back. Houston for iPhone is the companion: it shows that Mac's board and carries what you ask of its agents back to the Mac.

This repository holds Houston's releases and its Claude Code plugins. Houston's source is private.

## Download

Download Houston for Mac directly from [decimalabs.io/houston/download](https://decimalabs.io/houston/download) (or learn more at [decimalabs.io/houston](https://decimalabs.io/houston); checksums and older builds are on the [releases list](https://github.com/Decima-Labs/houston-releases/releases)), open the disk image, and drag Houston into Applications. Open Houston from Applications and confirm the first time macOS asks. Apple Developer team 262X2S8YKN signs Houston and Apple notarizes it. No Houston account is required to install or run the Mac app.

See the [Mac guide](https://decimalabs.io/houston/support#mac) for setup and layout examples.

## Mac + iPhone

The Mac runs the agents. The iPhone companion needs that Mac.

Sign in to the same Houston account on both devices and turn on **Settings › Account › Work with my other devices**. They link by themselves. What they share goes through Houston's service, sealed on your devices first. A device your account doesn't list waits until you allow it, after comparing the code both screens show.

Houston ships for Mac and iPhone.

## What you need

- macOS 15 or later, on a Mac with Apple silicon or an Intel processor.
- To run agents, install and sign in to the command-line tool you want to use. Houston supports [Claude Code](https://docs.claude.com/en/docs/claude-code), [Codex](https://github.com/openai/codex), Antigravity CLI, Cursor, Grok and [GitHub Copilot](https://github.com/github/copilot-cli). You can start with one provider.
- Git lets agents work in separate worktrees. Moving a project between Macs requires checkouts of the same Git repository with an origin remote.
- [GitHub CLI](https://cli.github.com) provides pull requests, checks and CI. [Vercel CLI](https://vercel.com/docs/cli) provides deployment information.

Houston finds tools through your login shell. Sign in to each provider on each Mac where you run agents. A Houston account connects your devices. It does not include a model subscription.

Houston includes `cc-acct` for Claude usage and account switching. It uses your Mac’s Keychain. Switching changes the account for all Claude Code sessions on that Mac. Custom Claude profiles need a separate account store before you can check usage or switch accounts.

## Start your first chat

1. Open **Settings › General › Tools on this Mac** to check that Houston can find your provider's command-line tool. Enable the provider under **Settings › Agents**.
2. Choose **File › New Agent…** and pick a repository and model. If you have several Macs connected, check **Run on** and choose **This Mac** to work locally.
3. Enter a task such as “Where does this project start, and how do I run it? Explain without changing any files.” Start the agent. Select it in the sidebar to return to the chat.

To check your allowance, open **Account options** at the bottom of the sidebar and click the **Usage** meter. The figures and reset times depend on what your provider reports.

## Ask an agent to change the layout

For Codex or Antigravity CLI, open **Settings › Agents**, choose your provider and turn on **Houston's tools**. Review the proposed changes before confirming. For Claude Code, use the [Houston plugin](#the-claude-code-plugin). This connects the full set of Houston tools. Houston applies its own approval rules. Start a new session and ask the agent to check for `chatTitle` and `toolOrder` with `settings_list`. Try the matching requests if your version supports them.

> Show the project name above my chat in Houston.

> Put Terminal first in Houston's right sidebar, then Browser and Files. Keep the other tools in order.

These changes appear immediately on the Mac running the Houston tools. Ask “Undo the last Houston settings change” to go back one change at a time. Houston won't undo a setting you've since changed yourself.

### Use the command line or MCP

Choose **Houston › Install 'houston' Command…** to use the CLI. With Houston open, run `houston help settings` to see the available commands. An MCP client can instead start `houston mcp` and call the tools below.

| Action | Terminal command | MCP tool and arguments |
| --- | --- | --- |
| Read the title setting | `houston settings list --name chatTitle` | `settings_list` `{"name":"chatTitle"}` |
| Show the project name | `houston settings set --name chatTitle --value project` | `settings_set` `{"name":"chatTitle","value":"project"}` |
| Reorder tools | `houston settings set --name toolOrder --value terminal,browser,files` | `settings_set` `{"name":"toolOrder","value":"terminal,browser,files"}` |
| Undo the latest change | `houston settings undo` | `settings_undo` `{}` |

- `chatTitle` accepts `hidden` (default), `agent` or `project`.
- `toolOrder` accepts a comma-separated list of `files`, `changes`, `terminal`, `browser`, `desktop`, `info` and `missions`. Omitted tools follow in their usual order. Use `standard` to restore the default.

Houston's settings tools can't change your accounts, sign-ins, keys, permissions, paired Macs or where work runs. Keep credentials out of chat.

## Updates

Houston checks for releases hourly. Choose **Houston › Check for Updates…** to check now. In **Settings › Updates**, turn off **Install updates automatically** if you prefer to install each update yourself. Automatic updates can restart Houston when you’re away. Restarting closes Houston’s terminals.

Houston 0.5.8 and later check houston.decima.cloud for updates. See [decimalabs.io/houston/releases](https://decimalabs.io/houston/releases). Houston 0.5.7 and older check GitHub.

In **Settings › Updates**, **Update channel** is **Public** or **Beta**. Public gets finished versions. Beta gets new features first, on Macs with Apple silicon.

Before installing an update, Houston checks the download's checksum, signing team and Apple notarization. If Gatekeeper is off, Houston can't check notarization. Download the [latest release](https://github.com/Decima-Labs/houston-releases/releases/latest) manually instead.

## The Claude Code plugin

The optional Houston plugin reports prompts, tool activity, permission requests and stops to Houston on your Mac. It also adds command checks. These can block Git pushes if GitHub CLI is missing or cannot check a pull request, and restrict commands that list workflow runs or pull request checks. [Review the plugin](plugin/houston/README.md) before enabling it.

Install it from Houston’s Claude Code settings or run these commands.

```bash
claude plugin marketplace add Decima-Labs/houston-releases
claude plugin install houston@houston
```

New sessions load the plugin automatically. Run `/reload-plugins` in an existing session. To remove it, run `claude plugin uninstall houston@houston`.

## Your data

The provider you choose processes your prompts. Crash reports are on until you turn them off in **Settings › Permissions & Privacy**. When **Work with my other devices** is on, Houston sends board data to your Houston account for your other devices. See the [privacy policy](https://decimalabs.io/houston/privacy) for details.

## Checking a download yourself

Download the disk image and its matching `.sha256` file into the same folder. In Terminal, open that folder and replace `<version>` with the version you downloaded.

```bash
image='Houston-<version>.dmg'
shasum -a 256 -c "$image.sha256"
spctl -a -vv -t open --context context:primary-signature "$image"
```

`spctl` should say `accepted` and `source=Notarized Developer ID`, from Apple Developer team 262X2S8YKN.
