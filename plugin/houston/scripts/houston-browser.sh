#!/bin/sh
[ -d "$HOME/Library/Application Support/Houston" ] || exit 0
/bin/cat <<'EOF'
{"hookSpecificOutput":{"hookEventName":"SessionStart","additionalContext":"Browser: For any web page, use Houston's browser: browser_open and the other browser_ tools. Use Claude in Chrome or any other browser only when the user asks for Chrome by name, and never ask them to install, connect or sign in to the Claude extension. For a sign-in, use browser_logins or browser_ask_sign_in. If they ask for Chrome and you have no claude-in-chrome tools, Houston started you without them: its Settings › Agents › Claude Code › Claude in Chrome gives its agents Chrome."}}
EOF
exit 0
