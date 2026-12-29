# Houston's Claude Code plugin

This folder is a Claude Code marketplace called `houston`, published by Decima Labs, with one plugin:

| Plugin | What it does |
|---|---|
| [`houston`](houston/README.md) | Streams what each Claude Code agent is doing to Houston, the Mac app, and brings back your answers to its permission prompts. Gives it Houston's tools and browser, and a progress tool whose plans and time left Houston shows. It also refuses some commands, such as pushing straight to main or asking GitHub the same thing over and over. Useful only with Houston running. |

## Install

Houston.app carries this folder, and Settings › Agents › Claude Code › Live activity plugin installs the plugin from it. Sessions you start afterwards load it; in a session that's already open, run `/reload-plugins`.
