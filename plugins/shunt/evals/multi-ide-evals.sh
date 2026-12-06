#!/bin/bash
# Multi-IDE manifest, rule, and Cursor hook schema checks for shunt.

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
PLUGIN_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
REPO_ROOT="$(cd "$PLUGIN_DIR/../.." && pwd)"

PASSED=0
FAILED=0

check() {
  local name="$1" expected="$2" actual="$3" msg="$4"
  if [ "$expected" = "$actual" ]; then
    printf "  \033[32mPASS\033[0m  %-32s %s\n" "$name" "$msg"
    PASSED=$((PASSED + 1))
  else
    printf "  \033[31mFAIL\033[0m  %-32s expected=[%s] got=[%s]\n" "$name" "$expected" "$actual"
    FAILED=$((FAILED + 1))
  fi
}

# 1. Host manifests exist and parse as valid JSON with name=shunt
for manifest in \
  "$PLUGIN_DIR/.claude-plugin/plugin.json" \
  "$PLUGIN_DIR/.codex-plugin/plugin.json" \
  "$PLUGIN_DIR/.cursor-plugin/plugin.json" \
  "$PLUGIN_DIR/plugin.json"; do
  rel="${manifest#"$REPO_ROOT/"}"
  if [ -f "$manifest" ] && jq -e '.name == "shunt"' "$manifest" >/dev/null 2>&1; then
    check "manifest-$rel" "ok" "ok" "valid manifest"
  else
    check "manifest-$rel" "ok" "missing-or-invalid" "valid manifest"
  fi
done

# 2. Cursor marketplace lists shunt
if jq -e '.plugins[] | select(.name == "shunt")' "$REPO_ROOT/.cursor-plugin/marketplace.json" >/dev/null 2>&1; then
  check "cursor-marketplace-shunt" "ok" "ok" "Cursor marketplace registers shunt"
else
  check "cursor-marketplace-shunt" "ok" "missing" "Cursor marketplace registers shunt"
fi

# 3. Antigravity/IDE rules file exists
if [ -f "$PLUGIN_DIR/rules/AGENTS.md" ]; then
  check "ide-rules-present" "ok" "ok" "rules/AGENTS.md present"
else
  check "ide-rules-present" "ok" "missing" "rules/AGENTS.md present"
fi

# 4. Cursor hooks.json exists, is valid JSON, and is wired in .cursor-plugin/plugin.json
if [ -f "$PLUGIN_DIR/hooks/cursor-hooks.json" ] \
  && jq empty "$PLUGIN_DIR/hooks/cursor-hooks.json" >/dev/null 2>&1 \
  && jq -e '.hooks == "./hooks/cursor-hooks.json" and .rules == "./rules/"' "$PLUGIN_DIR/.cursor-plugin/plugin.json" >/dev/null 2>&1; then
  check "cursor-hooks-json" "ok" "ok" "cursor-hooks.json valid and wired in plugin.json"
else
  check "cursor-hooks-json" "ok" "missing" "cursor-hooks.json valid and wired in plugin.json"
fi

# 5. Cursor mode (CURSOR_VERSION=1) emits Cursor permission JSON
tmp_dir=$(mktemp -d)
trap 'rm -rf "$tmp_dir"' EXIT
seq 1 400 > "$tmp_dir/big.txt"
allow_out=$(printf '{"command":"ls"}' | CURSOR_VERSION=1 bash "$PLUGIN_DIR/hooks/check-bash-read" 2>/dev/null)
deny_out=$(printf '{"command":"cat %s/big.txt"}' "$tmp_dir" | CURSOR_VERSION=1 bash "$PLUGIN_DIR/hooks/check-bash-read" 2>/dev/null)
check "cursor-allow-schema" "allow" "$(printf '%s' "$allow_out" | jq -r '.permission // empty' 2>/dev/null | tr -d '\r')" "Cursor allow emits .permission=allow"
check "cursor-deny-schema" "deny" "$(printf '%s' "$deny_out" | jq -r '.permission // empty' 2>/dev/null | tr -d '\r')" "Cursor deny emits .permission=deny"

echo "## $PASSED $FAILED"
[ "$FAILED" -gt 0 ] && exit 1
exit 0
