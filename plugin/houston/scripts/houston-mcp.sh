#!/bin/sh

places=${HOUSTON_MCP_PLACES:-"/Applications/Houston.app/Contents/MacOS/houston-cli:$HOME/Applications/Houston.app/Contents/MacOS/houston-cli:/usr/local/bin/houston:$HOME/.local/bin/houston"}

found=$(command -v houston 2>/dev/null)
IFS=:
for cli in $places $found; do
  [ -x "$cli" ] || continue
  if "$cli" --help 2>/dev/null | grep -q 'houston mcp'; then
    exec "$cli" mcp
  fi
done

echo "houston mcp: no houston command new enough to serve Houston's tools. Update Houston (Houston › Check for Updates…), then install its command (Houston › Install 'houston' Command…)." >&2
exit 1
