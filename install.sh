#!/usr/bin/env bash
set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
CLAUDE_DIR="${CLAUDE_CONFIG_DIR:-$HOME/.claude}"

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
CYAN='\033[0;36m'
NC='\033[0m'

ok()   { echo -e "${GREEN}✓${NC} $*"; }
warn() { echo -e "${YELLOW}!${NC} $*"; }
fail() { echo -e "${RED}✗${NC} $*"; exit 1; }
info() { echo -e "${CYAN}→${NC} $*"; }

echo "Installing claude setup..."
echo "Target: $CLAUDE_DIR"
echo ""

# ── Prerequisites ──────────────────────────────────────────────────────────────

# RTK — https://github.com/rtk-ai/rtk
if ! command -v rtk &>/dev/null; then
  fail "rtk not found. Install: https://github.com/rtk-ai/rtk"
fi
ok "rtk $(rtk --version 2>/dev/null || echo '(version unknown)')"

# gstack — https://github.com/garrytan/gstack
if [ ! -d "$HOME/.claude/skills/gstack/bin" ]; then
  warn "gstack not installed."
  info "Install: git clone --depth 1 https://github.com/garrytan/gstack.git ~/.claude/skills/gstack && cd ~/.claude/skills/gstack && ./setup --team"
  echo ""
  if [ ! -t 0 ]; then
    fail "Non-interactive install: gstack is required. Install it first."
  fi
  read -rp "Continue without gstack? [y/N] " ans
  [[ "$ans" =~ ^[Yy]$ ]] || exit 1
else
  ok "gstack found"
fi

# caveman — https://github.com/juliusbrussee/caveman
CAVEMAN_HOOK="$CLAUDE_DIR/hooks/caveman-activate.js"
if [ ! -f "$CAVEMAN_HOOK" ]; then
  warn "caveman not installed."
  info "Install: https://github.com/juliusbrussee/caveman"
  echo ""
  if [ ! -t 0 ]; then
    fail "Non-interactive install: caveman is required. Install it first."
  fi
  read -rp "Continue without caveman? [y/N] " ans
  [[ "$ans" =~ ^[Yy]$ ]] || exit 1
else
  ok "caveman found"
fi

# jq (needed for settings merge)
if ! command -v jq &>/dev/null; then
  fail "jq not found. Install: apt install jq / brew install jq"
fi
ok "jq $(jq --version)"

echo ""

# ── Global hooks (excludes project-only hooks like check-gstack.sh) ────────────

GLOBAL_HOOKS=()
shopt -s nullglob
for f in "$REPO_DIR/hooks/"*; do
  [[ "$(basename "$f")" == "check-gstack.sh" ]] && continue
  GLOBAL_HOOKS+=("$f")
done
shopt -u nullglob

if [ ${#GLOBAL_HOOKS[@]} -eq 0 ]; then
  warn "No global hooks to install."
else
  mkdir -p "$CLAUDE_DIR/hooks"
  for f in "${GLOBAL_HOOKS[@]}"; do
    name="$(basename "$f")"
    dest="$CLAUDE_DIR/hooks/$name"
    if [ -f "$dest" ]; then
      cp "$dest" "$dest.bak"
      warn "hooks/$name already exists — overwriting (backup at $dest.bak)"
    fi
    cp "$f" "$dest"
    [[ "$f" == *.sh ]] && chmod +x "$dest"
  done
  ok "hooks installed"
fi

# ── Global agents ──────────────────────────────────────────────────────────────

GLOBAL_AGENTS=()
shopt -s nullglob
for f in "$REPO_DIR/global/agents/"*.md; do
  GLOBAL_AGENTS+=("$f")
done
shopt -u nullglob

if [ ${#GLOBAL_AGENTS[@]} -eq 0 ]; then
  warn "No global agents to install."
else
  mkdir -p "$CLAUDE_DIR/agents"
  for f in "${GLOBAL_AGENTS[@]}"; do
    name="$(basename "$f")"
    dest="$CLAUDE_DIR/agents/$name"
    if [ -f "$dest" ]; then
      cp "$dest" "$dest.bak"
      warn "agents/$name already exists — overwriting (backup at $dest.bak)"
    fi
    cp "$f" "$dest"
  done
  ok "agents installed (${#GLOBAL_AGENTS[@]})"
fi

# ── Global CLAUDE.md ───────────────────────────────────────────────────────────

CLAUDE_BASE="$CLAUDE_DIR/claude-base.md"
USER_CLAUDE_MD="$CLAUDE_DIR/CLAUDE.md"
IMPORT_MARKER="<!-- clay-managed: claude-base import -->"

if [ -f "$USER_CLAUDE_MD" ]; then
  # claude-base.md is fully managed by clay — refresh on every install
  cp "$REPO_DIR/global/CLAUDE.md" "$CLAUDE_BASE"

  # Inject @import only if not already present (idempotent)
  if grep -qF "claude-base.md" "$USER_CLAUDE_MD"; then
    ok "~/.claude/CLAUDE.md already imports claude-base.md (refreshed)"
  else
    {
      printf '\n%s\n' "$IMPORT_MARKER"
      printf '@%s\n' "$CLAUDE_BASE"
    } >> "$USER_CLAUDE_MD"
    ok "Appended clay-base import to ~/.claude/CLAUDE.md"
  fi
else
  cp "$REPO_DIR/global/CLAUDE.md" "$USER_CLAUDE_MD"
  ok "~/.claude/CLAUDE.md installed"
fi

# ── Global settings.json ───────────────────────────────────────────────────────

SETTINGS="$CLAUDE_DIR/settings.json"
NEW_SETTINGS="$REPO_DIR/global/settings.json"

if [ ! -f "$SETTINGS" ]; then
  cp "$NEW_SETTINGS" "$SETTINGS"
  ok "~/.claude/settings.json installed"
else
  MERGED=$(jq -s '
    .[0] as $existing |
    .[1] as $new |
    $new * $existing |
    . + {
      hooks: (
        ($existing.hooks // {}) as $eh |
        ($new.hooks // {}) as $nh |
        (($eh | keys) + ($nh | keys) | unique) as $all_keys |
        $all_keys | reduce .[] as $k ({}; . + {
          ($k): (($eh[$k] // []) + ($nh[$k] // []) | unique_by(.hooks[0].command))
        })
      )
    }
  ' "$SETTINGS" "$NEW_SETTINGS")
  [ -n "$MERGED" ] || fail "jq merge produced empty output — settings.json not written"
  cp "$SETTINGS" "$SETTINGS.bak"
  printf '%s\n' "$MERGED" > "$SETTINGS"
  ok "~/.claude/settings.json merged (backup at settings.json.bak)"
fi

# ── Done ───────────────────────────────────────────────────────────────────────

echo ""
ok "Done. Restart Claude Code to apply."
echo ""
echo "New project setup:"
echo "  mkdir -p .claude/hooks .claude/commands"
echo "  cp $REPO_DIR/templates/project-CLAUDE.md CLAUDE.md"
echo "  cp $REPO_DIR/templates/project-settings.json .claude/settings.json"
echo "  cp $REPO_DIR/hooks/check-gstack.sh .claude/hooks/"
echo "  cp $REPO_DIR/templates/commands/start.md .claude/commands/"
