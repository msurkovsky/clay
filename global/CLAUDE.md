## RTK — Token Proxy

All bash commands route through `rtk` automatically via the PreToolUse hook. See `rtk gain` for savings analytics. RTK is a prerequisite — install separately before using this setup.

## Delegation — Keep Main Context Small

Tool-call history accumulates fast. Delegate aggressively. Named agents available:

- `explore` — codebase search spanning more than 3 queries
- `research` — multi-step investigation, 5+ tool calls, may include web sources
- `test-runner` — run tests in isolated context, return outcome only
- `committer` — `git add` + `git commit` with caller-supplied file list and message

For implementation work (more than 2 files or running tests as part of the work), use raw `Agent(isolation="worktree", model=...)` so the model can be picked per task: `model="haiku"` for mechanical changes, `model="sonnet"` for design or reasoning.

Never run tests or git commands directly — always delegate.

## Hard Rules

- If unsure or don't know: **STOP AND ASK**. Do not try to solve it at any cost.
- Never write `print` for diagnostics — use proper logging for the language.
- Never push to remote without asking.
- Never run destructive git operations (`reset --hard`, force push, branch deletion) without asking.
- One concern per commit — never bundle unrelated changes.
- **Chained shell commands bypass the allow-list.** Issue each command as a separate Bash tool call — in parallel when independent, sequentially when one depends on the previous.
