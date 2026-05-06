# CLAUDE.md

## Start Here

At the beginning of every session, before doing anything else:

1. Check if `PLAN.md` exists in the project root.
2. If it does, read it and give the user a brief orientation:
   - Which phase is currently active and what its goal is
   - The first unchecked task within that phase (what to do next)
   - The task after that (what comes right after)
3. Ask the user if they want to continue from that point or if they have something else in mind.

If `PLAN.md` does not exist, proceed normally.

### PLAN.md lifecycle

Only one `PLAN.md` is active at any time. Each plan carries YAML frontmatter at the top:

```yaml
---
name: <slug>
created: YYYY-MM-DD
status: active
---
```

When a plan is complete, archive it: `git mv PLAN.md .archive/YYYY-MM_<name>.md`. After archival the project root has no `PLAN.md` until the next plan is written.

---

## Project Overview

<!-- TODO: what this project does, tech stack, production status -->

---

## Hard Rules

- **If unsure or don't know: STOP AND ASK. Do not try to solve it at any cost.**
- **If a test is hard to write: the design is probably wrong. Ask before forcing it.**
- **Additions are safe to proceed; modifications to existing UX or behaviour require explicit agreement first.**
- Never push to remote without asking.
- One concern per commit — never bundle unrelated changes.
- Never write `print` for diagnostics — use proper logging for the language.

---

## Permissions

**Allowed without asking:**
- Create and edit files within the project folder
- Run tests, linters, and other dev tools
- List folders and search the codebase
- Commit changes to git — always run `pwd` before `git add`, then use paths relative to that directory

**Must ask before:**
- Deleting or removing any files or directories
- Dropping entire file content or making substantial rewrites
- Installing or removing packages
- Pushing to remote
- Any destructive git operation (`reset --hard`, force push, branch deletion)

---

## Delegation — Keep Main Context Small

Named agents (defined globally in `~/.claude/agents/`):

- `explore` — codebase search spanning more than 3 queries
- `research` — multi-step investigation, 5+ tool calls
- `test-runner` — run tests in isolated context
- `committer` — `git add` + `git commit` with caller-supplied files+message

For implementation work (more than 2 files or running tests as part of the work), use raw `Agent(isolation="worktree", model=...)` so the model can be picked per task: `model="haiku"` for mechanical changes, `model="sonnet"` for design or reasoning.

Never run tests or git commands directly — always delegate.

---

## Development Workflow

Every PLAN.md task follows three phases. Do not skip phases.

### Phase 1 — Analyze

Read all relevant files. Identify decisions that are hard to reverse or affect behaviour outside the current task scope. List them in one message. Once user agrees, proceed with no further check-ins on those decisions.

### Phase 2 — Execute

Implement the agreed plan. Work incrementally. If something changes the plan, stop and surface it before continuing.

### Phase 3 — Verify

Run tests or linter. Fix failures. Commit. Report what was done and what's next on the plan.
