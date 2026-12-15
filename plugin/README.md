# Houston's Claude Code plugin

This folder is a Claude Code marketplace called `houston`, published by Decima Labs, with one plugin:

| Plugin | What it does |
|---|---|
| [`houston`](houston/README.md) | Streams what each Claude Code agent is doing to Houston, the Mac app, and gives it a progress tool whose plans and time left Houston shows. Useful only with Houston running. |

## Install

```bash
claude plugin marketplace add Decima-Labs/houston-releases
claude plugin install houston@houston
```

Houston's Settings › Agents › Claude Code › Live activity plugin installs it for you. Sessions you start afterwards load it; in a session that's already open, run `/reload-plugins`.

The marketplace once carried a second plugin, `houston-skills`. When Houston next brings `houston` up to date, it uninstalls `houston-skills` and deletes its cached copy, and leaves every other plugin as it is.
