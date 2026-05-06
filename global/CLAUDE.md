## RTK — Token Proxy

All bash commands route through `rtk` automatically via the PreToolUse hook. See `rtk gain` for savings analytics. RTK is a prerequisite — install separately before using this setup.

## Context Efficiency

Spawn subagents to keep the main context window small. Tool call history accumulates fast — delegation is the primary cost lever.

- **Codebase exploration**: any search spanning more than 3 queries → spawn `Agent(subagent_type="Explore", model="haiku")`. Results return as one message; tool calls don't accumulate.
- **Research tasks**: investigating a question that requires 5+ tool calls → delegate to `Agent(subagent_type="general-purpose", model="haiku")`.
- **Implementation tasks**: editing more than 2 files or running tests → spawn `Agent(isolation="worktree", model="haiku")` (Haiku-eligible tasks) or `Agent(isolation="worktree")` (Sonnet). The sub-agent does all file reads, edits, test runs, linting, and commits in its own isolated context.
- **Test runs**: never run tests directly — always delegate to `Agent(model="haiku")`. Pass only non-empty output (errors) back.
- **Commits**: never run git commands directly — always delegate to `Agent(model="haiku")` with the exact file list and commit message.

## Hard Rules

- If unsure or don't know: **STOP AND ASK**. Do not try to solve it at any cost.
- Never write `print` for diagnostics — use proper logging for the language.
- Never push to remote without asking.
- Never run destructive git operations (`reset --hard`, force push, branch deletion) without asking.
- One concern per commit — never bundle unrelated changes.
- **Chained shell commands bypass the allow-list.** Issue each command as a separate Bash tool call — in parallel when independent, sequentially when one depends on the previous.
