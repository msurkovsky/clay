---
name: cost-tracking-and-cleanup
created: 2026-05-06
status: active
---

# Cost tracking + setup cleanup

Goal: turn clay's "60–90% savings" claim into measured cost-per-LoC, refactor delegation rules into named agents, fix high-impact setup leaks.

Each task uses Analyze → Execute → Verify per `templates/project-CLAUDE.md`. Tick boxes as work completes.

---

## Phase 1 — Quick wins

Goal: stop the biggest cost leak before refactoring anything.

- [x] **Pin main-loop model.** Add `"model": "sonnet"` to `global/settings.json`. Without this, user on Opus dwarfs all Haiku savings.
  - Verify: fresh install → `claude` session shows Sonnet in statusline / `/cost`.

---

## Phase 2 — Named agents + slim CLAUDE.md

Goal: replace the delegation table with real agents Claude can invoke by name. CLAUDE.md becomes ~10 lines pointing at them.

- [x] **Inventory agents.** Decided Path A: named agents = always-mechanical roles. Implementation stays as raw `Agent(isolation="worktree", model=...)` so caller picks model per task. Final set:
  - `explore` (Haiku) — codebase search; tools: Read, Grep, Glob, Bash (read-only)
  - `research` (Haiku) — multi-step research; tools: Read, Grep, Glob, WebFetch, WebSearch
  - `test-runner` (Haiku) — run tests, return failures only; tools: Bash, Read
  - `committer` (Haiku) — git add/commit with exact files+msg; tools: Bash(git*), Read
  Names are role-based, not model-based. Model pinned in frontmatter.

- [x] **Write agent files.** One `.md` per agent in `global/agents/` (installed to `~/.claude/agents/`). Frontmatter: `name`, `description`, `model: haiku`, `tools: [...]` scoped to need. Note: test-runner does NOT re-filter output — RTK already filters at Bash hook level. Agent's value is context isolation only.

- [x] **Update `install.sh`** to copy `global/agents/*.md` → `~/.claude/agents/`.

- [ ] **Slim `global/CLAUDE.md`.** Drop delegation table. Replace with: "For exploration, research, implementation, testing, commits — use named agents (`explore-haiku`, `research-haiku`, `impl-haiku`, ...). They run on Haiku in isolated context." Keep hard rules section.

- [ ] **Mirror to `templates/project-CLAUDE.md`.** Same agent references; project-specific content stays.

- [ ] **Fix installer CLAUDE.md merge.** Currently writes to `claude-base.md` if `~/.claude/CLAUDE.md` exists and tells user to add `@import` manually — easy to skip. Auto-inject `@~/.claude/claude-base.md` line if missing, with marker comment so re-runs don't duplicate.

---

## Phase 3 — Measurement MVP

Goal: every session writes one row to `COST_RECORDS.csv`. Compute cost-per-LoC. No reporter/statusline yet — that's v2.

### Decisions (do these first, in order)

- [ ] **Pick cost data source.** Default: SessionEnd hook reads `~/.claude/projects/<slug>/<session>.jsonl` and sums `usage` blocks per message. Pros: zero API auth, per-session granularity, instant. Cons: drifts if prices change.
  - Alternative: Anthropic Admin Usage API — authoritative but lagged + auth.
  - Pick one. Document in plan.

- [ ] **Pick task boundary.** Default: one row per session (SessionEnd). Simple. PLAN.md task-level granularity → v2.
  - Alternative: per-commit row (post-commit hook diff vs HEAD~1).
  - Pick one. Document.

- [ ] **Define CSV schema.** Locked columns:
  ```
  timestamp,session_id,branch,commit_start,commit_end,model,
  input_tokens,output_tokens,cache_read_tokens,cache_create_tokens,
  tool_calls,loc_added,loc_deleted,cost_usd,cost_per_loc
  ```
  Adjust before implementation.

- [ ] **Pick CSV location.** Per-project (`./COST_RECORDS.csv`, gitignored) or central (`~/.claude/COST_RECORDS.csv`)? Per-project gives per-repo cost-per-LoC; central gives cross-repo trend. Pick one or do both.

### Implementation

- [ ] **Price table.** Write `hooks/lib/prices.json` — per-model $/Mtok input/output/cache. Source: Anthropic pricing page. Versioned in repo so price changes are diffable.

- [ ] **Transcript parser.** `hooks/cost-record.sh` (or `.js`):
  - Read latest session JSONL from `$CLAUDE_PROJECT_DIR/.claude/projects/...` (path resolution needs care).
  - Sum `message.usage.input_tokens / output_tokens / cache_*` per model.
  - Count `tool_use` blocks across all assistant messages.
  - Compute cost via prices.json.

- [ ] **LoC counter.** `git rev-parse HEAD` at session start (capture in SessionStart hook → temp file with session id) and at session end (`git diff --shortstat <start>..HEAD`). Handle "no commits during session" → loc=0.

- [ ] **CSV writer.** Append row. Create header if file doesn't exist. Use simple shell, no deps beyond `jq`.

- [ ] **Wire SessionStart hook** to capture `commit_start` + `session_id` to `/tmp/clay-session-<id>.json`.

- [ ] **Wire SessionEnd hook** (or Stop hook — verify which fires reliably) to run `cost-record.sh`.

- [ ] **Add `.gitignore` entry** for `COST_RECORDS.csv` if per-project.

### Verify

- [ ] **Test on real session.** Run a small task, end session, inspect CSV row. Sanity-check totals against `/cost` command.

- [ ] **Test edge cases.** Empty session (no commits, no tool calls), session spanning multiple models, missing transcript file.

- [ ] **Bats test.** Synthetic transcript JSONL fixture → run parser → assert CSV row matches.

---

## Phase 4 — Doc

- [ ] **Update README.** Add "Measurement" section with CSV schema example + how to interpret cost-per-LoC. Replace bare "60–90%" claim with "see COST_RECORDS.csv for measured savings."

- [ ] **Document caveman opt-out** ("stop caveman" / disable hook).

---

## Deferred (not in this plan)

From review, decided not to do now:
- Compound-cmd ban regex fix (#16) — defer until measurement shows it's actually causing extra tool calls
- Sed-ban regex fix (#24) — marginal
- gstack optional contradiction (#17) — separate decision
- caveman timeout bump (#25) — defer
- `Bash(rm*)` narrow (#23) — defer
- Strip cargo-cult allow-list (#18) — defer
- Three-layer PLAN.md orientation collapse (#19) — defer
- `autoCompactEnabled` dedup (#20) — defer
- `check-gstack.sh` reason field (#22) — defer
- COMPLIANCE_REVIEW.md cleanup (#27) — defer
- Reporter / statusline cost display — v2
- PLAN.md task-level cost granularity — v2
