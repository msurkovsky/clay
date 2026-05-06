# clay

Portable Claude Code setup — global settings, hooks, and project templates in one installer.

## What's included

| Path | Purpose |
|------|---------|
| `global/settings.json` | Global Claude settings: RTK token proxy hook, caveman terse-mode hooks, gstack session tracking, statusline |
| `global/CLAUDE.md` | Global behavioral rules: RTK usage, context-efficiency delegation, hard rules |
| `hooks/check-gstack.sh` | PreToolUse hook that blocks skill invocations when gstack isn't installed |
| `templates/project-settings.json` | Per-project settings: sed ban, compound-command ban, PLAN.md session orientation |
| `templates/project-CLAUDE.md` | Per-project CLAUDE.md starter: plan lifecycle, hard rules, permissions, workflow phases |
| `templates/commands/start.md` | `/start` slash command: reads PLAN.md and orients the session |

## Prerequisites

| Tool | Install |
|------|---------|
| [rtk](https://github.com/rtk-ai/rtk) | Token proxy — routes all bash commands through cost tracking |
| [gstack](https://github.com/garrytan/gstack) | Skill orchestration for Claude Code |
| [caveman](https://github.com/juliusbrussee/caveman) | Terse response mode for Claude |
| `jq` | `apt install jq` / `brew install jq` |

## Install

```bash
./install.sh
```

The installer:
- Copies hooks to `~/.claude/hooks/`
- Installs or merges `~/.claude/CLAUDE.md` and `~/.claude/settings.json`
- Backs up any existing settings before overwriting (`settings.json.bak`)
- Skips optional tools interactively; fails fast in non-interactive (CI) environments

## New project setup

After global install, bootstrap any project with:

```bash
mkdir -p .claude/hooks .claude/commands
cp /path/to/clay/templates/project-CLAUDE.md CLAUDE.md
cp /path/to/clay/templates/project-settings.json .claude/settings.json
cp /path/to/clay/hooks/check-gstack.sh .claude/hooks/
cp /path/to/clay/templates/commands/start.md .claude/commands/
```

## Tests

```bash
apt install bats   # one-time
bats tests/
```

11 tests covering: hook output format, settings merge logic, non-interactive install behavior.
