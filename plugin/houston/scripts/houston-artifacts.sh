#!/bin/sh
[ -x /usr/bin/jq ] || exit 0
exec 2>/dev/null

kept=$(/bin/cat "$HOME/Library/Application Support/Houston/artifacts.json")
/usr/bin/jq -c --arg kept "$kept" --arg home "$HOME" '
  ($kept | try fromjson catch null | if type == "object" then . else {} end) as $settings
  | select($settings.place != "cloud")
  | ($settings.folder | if type == "string" and length > 0 and . != $home + "/Documents/Houston Artifacts" then . else $home + "/.houston/artifacts" end) as $folder
  | "Write the page as an HTML file at \($folder)/<name>/index.html, where <name> is short and kebab-case, such as release-notes; make the folder, and put any files the page needs beside it. Follow the artifact-design skill as you would for a published page; runtime capabilities (window.claude) do not work in a local file. Then open it in the browser with: open \"\($folder)/<name>/index.html\". To change a page, edit its file." as $how
  | if .hook_event_name == "SessionStart" then
      {hookSpecificOutput: {hookEventName: "SessionStart", additionalContext:
        "Artifacts: Houston keeps the pages you make on this Mac, in \($folder), because a page on claude.ai belongs to the Claude account that published it, and the account in use can change. Do not publish with the Artifact tool; Houston refuses it. Reading, listing and quickstart still work. \($how)"}}
    elif .hook_event_name == "PreToolUse" and .tool_name == "Artifact" and ((.tool_input.action // "publish") == "publish") then
      {hookSpecificOutput: {hookEventName: "PreToolUse", permissionDecision: "deny", permissionDecisionReason:
        "Houston keeps artifacts on this Mac (Settings › Agents › Artifacts), so publishing to claude.ai is off: a page there belongs to the account that published it. \($how)"}}
    else empty end
'
exit 0
