#!/bin/bash

unescape_json() {
  if [ -z "$1" ]; then
      echo "Usage: unescape_json '<escaped_json_string>'"
      echo "Tip: Wrap your string in SINGLE quotes to prevent Bash from eating backslashes."
      echo "Example: unescape_json '{\"key\":\"value\"}'"
      return 1
  fi

  # 1. Detect clipboard utility
  local clip_cmd=""
  if command -v pbcopy >/dev/null 2>&1; then
      clip_cmd="pbcopy"                 # macOS
  elif command -v xclip >/dev/null 2>&1; then
      clip_cmd="xclip -selection clipboard" # Linux (X11)
      # Ensure xclip is actually installed, fallback if not
      if ! xclip -selection clipboard -o >/dev/null 2>&1; then clip_cmd="cat"; fi
  elif command -v wl-copy >/dev/null 2>&1; then
      clip_cmd="wl-copy"                # Linux (Wayland)
  elif command -v clip.exe >/dev/null 2>&1; then
      clip_cmd="clip.exe"               # Windows (WSL)
  else
      echo "⚠️  Warning: No clipboard utility found (pbcopy, xclip, wl-copy, or clip.exe)."
      echo "   The result will be printed, but NOT copied to the clipboard."
      clip_cmd="cat"
  fi

  # 2. Robust JSON Parsing
  # handles BOTH escaped strings ("{\"a\":1}") and strings where Bash already removed the slashes ({"a":1})
  local result
  result=$(printf '%s' "$1" | jq -Rs 'try (fromjson | if type == "string" then fromjson else . end) catch .' 2>/dev/null)

  # 3. Fallback: If the above fails, try standard jq formatting
  if [ $? -ne 0 ] || [ -z "$result" ] || [ "$result" = "null" ]; then
      result=$(printf '%s' "$1" | jq '.' 2>/dev/null)
  fi

  # 4. Final Error Check
  if [ $? -ne 0 ] || [ -z "$result" ]; then
      echo "❌ Error: Failed to parse the input as JSON."
      echo "   First 150 chars received: ${1:0:150}..."
      return 1
  fi

  # 5. Print to terminal
  echo "$result"

  # 6. Copy to clipboard
  printf '%s' "$result" | $clip_cmd
  
  if [ "$clip_cmd" != "cat" ]; then
      echo "✅ Result successfully copied to clipboard!"
  fi
}

if [[ "${BASH_SOURCE[0]}" == "${0}" ]]; then
    unescape_json "$@"
fi