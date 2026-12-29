#!/bin/sh
[ -x /usr/bin/jq ] || exit 0
exec 2>/dev/null

support="$HOME/Library/Application Support/Houston"
[ -e "$support/artifacts.json" ] || [ -L "$support/artifacts.json" ] || [ -e "$support/guard-every-repository" ] || exit 0
kept=$(/bin/cat "$support/artifacts.json")
/usr/bin/jq -c --arg kept "$kept" --arg home "$HOME" '
  ($kept | try fromjson catch null | if type == "object" then . else {} end) as $settings
  | select($settings.place != "cloud")
  | ($settings.folder | if type == "string" and length > 0 and . != $home + "/Documents/Houston Artifacts" then . else $home + "/.houston/artifacts" end) as $folder
  | select(.hook_event_name == "PreToolUse" and .tool_name == "Artifact" and ((.tool_input.action // "publish") == "publish"))
  | {hookSpecificOutput: {hookEventName: "PreToolUse", permissionDecision: "deny", permissionDecisionReason:
      "Houston keeps artifacts on this Mac (Settings › Agents › Pages), so publishing to claude.ai is off: a page there belongs to the account that published it. Write the page as an HTML file at \($folder)/<name>/index.html, where <name> is short and kebab-case, such as release-notes; make the folder, and put any files the page needs beside it. Follow the artifact-design skill as you would for a published page; runtime capabilities (window.claude) do not work in a local file. Then open it in the browser with: open \"\($folder)/<name>/index.html\". To change a page, edit its file."}}
'
exit 0
