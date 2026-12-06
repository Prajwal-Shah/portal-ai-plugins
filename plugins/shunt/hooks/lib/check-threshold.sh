#!/bin/bash
# Shared threshold and PreToolUse JSON output helpers for shunt hooks.

MIN_LINES="${SHUNT_MIN_LINES:-350}"
MIN_LINES="${MIN_LINES%$'\r'}"
case "$MIN_LINES" in ''|*[!0-9]*) MIN_LINES=350 ;; esac

MAX_BYTES="${SHUNT_MAX_BYTES:-50000}"
MAX_BYTES="${MAX_BYTES%$'\r'}"
case "$MAX_BYTES" in ''|*[!0-9]*) MAX_BYTES=50000 ;; esac

shunt_allow() {
  printf '{"hookSpecificOutput":{"hookEventName":"PreToolUse","permissionDecision":"allow"}}\n'
}

shunt_deny() {
  local reason="$1"
  jq -cn --arg reason "$reason" \
    '{"hookSpecificOutput":{"hookEventName":"PreToolUse","permissionDecision":"deny","permissionDecisionReason":$reason}}'
}

# Echoes a reason if file_path exceeds MIN_LINES or MAX_BYTES, and returns 0.
# Returns 1 if within limits, missing, or unreadable.
shunt_check_file_exceeds() {
  local file_path="$1" lines bytes
  [ -n "$file_path" ] && [ -f "$file_path" ] && [ -r "$file_path" ] || return 1

  lines=$(wc -l < "$file_path" 2>/dev/null) || return 1
  lines="${lines//[[:space:]]/}"
  [ -n "$lines" ] || return 1

  bytes=$(wc -c < "$file_path" 2>/dev/null) || return 1
  bytes="${bytes//[[:space:]]/}"
  [ -n "$bytes" ] || return 1

  if [ "$lines" -gt "$MIN_LINES" ]; then
    printf 'File is %s lines (threshold: %s).' "$lines" "$MIN_LINES"
    return 0
  fi
  if [ "$bytes" -gt "$MAX_BYTES" ]; then
    printf 'File is %s bytes (threshold: %s bytes).' "$bytes" "$MAX_BYTES"
    return 0
  fi
  return 1
}
