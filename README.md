<p align="center">
  <img src="assets/houston-icon.png" width="128" height="128" alt="Houston app icon">
</p>

# Houston — Public Beta

Houston is a native Mac terminal and mission control for Claude Code, Codex, and other coding agents, paired with Houston for iPhone for away-from-desk approvals and status.

**[Download the latest signed & notarized macOS DMG](https://github.com/Decima-Labs/houston-releases/releases/latest)** · [decimalabs.io/houston](https://decimalabs.io/houston)

This repository holds Houston’s public releases and its Claude Code plugin. Houston’s source is private.

## Requirements

- **macOS 15 or later**, on a Mac with Apple silicon or an Intel processor
- Builds are **signed and notarized** by Apple Developer team `262X2S8YKN`
- **No account or waitlist required**

To run agents, install and sign in to a coding tool such as [Claude Code](https://docs.claude.com/en/docs/claude-code) or [Codex](https://github.com/openai/codex). Optional tools light up the parts of Houston that use them: [GitHub CLI](https://cli.github.com) for pull requests and CI, git for a worktree per agent, and [Vercel CLI](https://vercel.com/docs/cli) for deployments.

## Download and install

1. Download `Houston-<version>.dmg` from the [latest release](https://github.com/Decima-Labs/houston-releases/releases/latest).
2. Open the disk image and drag Houston into Applications.
3. Open Houston. The first time, macOS asks whether to open an app downloaded from the internet.

See the [Mac guide](https://decimalabs.io/houston/support) for setup after install.

## Mac + iPhone

On the Mac, Houston runs Claude Code, Codex, and other coding agents side by side. It shows what each one is doing, keeps a short list of what is waiting on you, and lets you jump into any session.

Houston for iPhone is the companion for when you are away from the desk: status at a glance, and approvals when an agent is waiting on you. It needs Houston for Mac, running and signed in to the same Apple Account. Pairing steps are on the [support page](https://decimalabs.io/houston/support).

## Release channels

- **Public Beta** — stable signed releases published on this repository. Houston checks for a new release every hour. **Houston › Check for Updates…** checks at once.
- **Nightly builds** — turn on **Settings › Updates › Nightly builds** to follow the nightly channel after a build passes its checks. Turn the setting off to return to newer Public Beta releases.

In **Settings › Updates**, you can also turn off **Install updates automatically** if you prefer to install each update yourself. Restarting to finish an update is a separate click, because quitting Houston closes its terminals.

Before installing, Houston checks that the download matches its checksum, that Apple Developer team `262X2S8YKN` signed it, and that Apple notarized it. With Gatekeeper turned off, Houston cannot check notarization, so it does not update itself; download the new release from here instead.

## The Claude Code plugin

Houston’s plugin streams what each agent is doing to Houston as it happens: each prompt, tool call, permission request, and stop. Houston’s welcome offers to install it once Claude Code is on. **Settings › Agents › Claude Code › Live activity plugin** offers it again later.

To install it yourself:

```bash
claude plugin marketplace add Decima-Labs/houston-releases
claude plugin install houston@houston
```

Sessions you start afterwards load it. In a session that is already open, run `/reload-plugins`. To remove it, run `claude plugin uninstall houston@houston`.

## Checking a download yourself

Each release lists the SHA-256 of its disk image, and ships it beside the image as `Houston-<version>.dmg.sha256`:

```bash
shasum -a 256 -c Houston-<version>.dmg.sha256
spctl -a -vv -t open --context context:primary-signature Houston-<version>.dmg
```

`spctl` should say `accepted` and `source=Notarized Developer ID`, from Apple Developer team `262X2S8YKN`.

## Feedback

Bugs, questions, and Public Beta feedback:

- Email [sb@decima.cloud](mailto:sb@decima.cloud)
- Support: [https://decimalabs.io/houston/support](https://decimalabs.io/houston/support)
