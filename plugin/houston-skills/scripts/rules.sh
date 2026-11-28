#!/bin/sh

off() {
  case "$(printf '%s' "$1" | tr '[:upper:]' '[:lower:]')" in
    off | 0 | false | no) return 0 ;;
    *) return 1 ;;
  esac
}

off "${CLAUDE_PLUGIN_OPTION_RULES:-}" && exit 0
off "${HOUSTON_RULES:-}" && exit 0

root="${CLAUDE_PLUGIN_ROOT:-$(cd "$(dirname "$0")/.." && pwd)}"
rules="$root/rules/rules.md"
[ -r "$rules" ] || exit 0

awk '
  BEGIN { printf "{\"hookSpecificOutput\":{\"hookEventName\":\"SessionStart\",\"additionalContext\":\"" }
  {
    gsub(/\\/, "\\\\")
    gsub(/"/, "\\\"")
    gsub(/\t/, "\\t")
    gsub(/\r/, "")
    printf "%s%s", (NR > 1 ? "\\n" : ""), $0
  }
  END { printf "\"}}\n" }
' "$rules"
exit 0
