# clay

Portable Claude Code setup built around two goals: **cut session costs** and **ship quality the first time**.

## Cost reduction

Claude Sonnet handles reasoning (pinned globally). Haiku handles mechanical work via named subagents. RTK filters command output before it reaches the context window. Together: 60–90% cost reduction on typical dev sessions.

### Named agents (biggest lever)

Four role-based agents in `global/agents/` handle always-mechanical work. All pinned to Haiku in their frontmatter — names reflect role, not model, so a future model swap doesn't require renaming.

| Agent | Purpose |
|-------|---------|
| `explore` | Codebase search spanning more than 3 queries |
| `research` | Multi-step investigation, 5+ tool calls (may include web sources) |
| `test-runner` | Run tests in isolated context, return outcome only |
| `committer` | `git add` + `git commit` with caller-supplied files and message |

Implementation tasks intentionally stay as raw `Agent(isolation="worktree", model=...)` calls — implementation can need either Haiku (mechanical) or Sonnet (design/reasoning), so the caller picks per task.

Subagent results return as a single message. Tool call history stays out of the main context window, so it doesn't accumulate and drive up per-turn costs.

### RTK token proxy

Every bash command routes through [rtk](https://github.com/rtk-ai/rtk) via a PreToolUse hook. RTK strips redundant output before it hits the context window. Run `rtk gain` to see savings analytics.

### Context efficiency

- Caveman mode (via [caveman](https://github.com/juliusbrussee/caveman)) strips filler from responses — shorter output, smaller context
- Sed ban forces use of the `Read` tool with offset/limit instead of piping full file content
- Compound-command ban keeps each shell call minimal and auditable

## Quality

[gstack](https://github.com/garrytan/gstack) adds structured skills (`/review`, `/investigate`, `/qa`, `/plan-eng-review`, ...) that run systematic workflows Claude wouldn't run on its own. The connection to cost is indirect but real: catching design issues before implementation, or bugs before they reach production, is cheaper than fixing them after. gstack is optional — the cost-reduction setup works without it.

## What's included

| Path | Purpose |
|------|---------|
| `global/settings.json` | Sonnet model pin, RTK hook, caveman hooks, gstack session tracking, statusline |
| `global/CLAUDE.md` | Named-agent pointer, RTK usage, hard behavioral rules — installed as `~/.claude/CLAUDE.md` on a fresh setup, or as `~/.claude/claude-base.md` (auto-imported via `@`) when one already exists |
| `global/agents/*.md` | Four named Haiku agents: `explore`, `research`, `test-runner`, `committer` |
| `hooks/check-gstack.sh` | PreToolUse hook — blocks skill calls when gstack not installed |
| `templates/project-settings.json` | Per-project: sed ban, compound-command ban, PLAN.md session orientation |
| `templates/project-CLAUDE.md` | Per-project CLAUDE.md starter: plan lifecycle, hard rules, workflow phases |
| `templates/commands/start.md` | `/start` slash command: reads PLAN.md and orients the session |

## Prerequisites

| Tool | Install |
|------|---------|
| [rtk](https://github.com/rtk-ai/rtk) | Token proxy — required |
| [gstack](https://github.com/garrytan/gstack) | Skill orchestration for Claude Code |
| [caveman](https://github.com/juliusbrussee/caveman) | Terse response mode |
| `jq` | `apt install jq` / `brew install jq` |

## Install

```bash
./install.sh
```

The installer:
- Copies hooks to `~/.claude/hooks/` and named agents to `~/.claude/agents/`
- On a fresh setup: installs `~/.claude/CLAUDE.md` and `~/.claude/settings.json` directly
- On an existing setup: merges `settings.json` (jq-based, dedupes hooks); refreshes `~/.claude/claude-base.md` with clay's content and auto-injects `@import` into your existing `~/.claude/CLAUDE.md` if not already present (idempotent across re-runs)
- Backs up any existing settings before overwriting (`settings.json.bak`)
- Skips optional tools interactively; fails fast in non-interactive (CI) environments

## New project setup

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
