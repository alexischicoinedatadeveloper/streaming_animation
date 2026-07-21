#!/usr/bin/env bash
# After edits, keep the local preview server up and open/focus the page in Cursor.
# The page itself live-reloads on change, so an existing Glass tab should refresh
# instead of needing a hard reopen every time.
set -euo pipefail

export PATH="/usr/bin:/bin:/usr/sbin:/usr/local/bin:/opt/homebrew/bin:${PATH}"

input=$(cat)
PREVIEW_URL="http://localhost:8765/index.html"
PORT=8765
ROOT="$(pwd)"

file_path=$(printf '%s\n' "$input" | python3 -c '
import json, sys
raw = sys.stdin.read()
try:
    data = json.loads(raw) if raw.strip() else {}
except json.JSONDecodeError:
    data = {}
print(data.get("file_path") or "")
')

# Only react to the preview page (and related assets if added later)
case "$file_path" in
  *index.html|*.css|*.js) ;;
  *) exit 0 ;;
esac

# Ensure local static server is running
if ! curl -sf -o /dev/null --max-time 1 "http://127.0.0.1:${PORT}/index.html"; then
  python3 -m http.server "$PORT" --directory "$ROOT" >/dev/null 2>&1 &
  disown || true
  sleep 0.3
fi

# Debounce opens so batch edits don't spam tabs
stamp_file="${TMPDIR:-/tmp}/streaming-animation-preview-open"
now=$(date +%s)
if [[ -f "$stamp_file" ]]; then
  last=$(cat "$stamp_file" 2>/dev/null || echo 0)
  if (( now - last < 2 )); then
    exit 0
  fi
fi
echo "$now" > "$stamp_file"

# Open/focus in Cursor's browser when possible
osascript -e "tell application \"Cursor\" to open location \"${PREVIEW_URL}\"" >/dev/null 2>&1 || true

exit 0
