---
name: fan-out
description: >
  Spawn multiple background agents in parallel git worktrees to implement
  independent slices of a larger piece of work (e.g. the same feature
  rolled out across several UI surfaces, or a multi-layer change split into
  FE + BE per slice). Each agent gets its own branch, commits locally, and
  the parent pushes + opens draft PRs once each agent returns. Use when the
  user invokes /fan-out or says "spawn parallel agents", "fan out this
  work", "split this across branches in parallel", "do X, Y, Z in
  parallel as separate PRs", or similar. Argument: optional free-text
  description of the work, or a Linear / ticket URL to pull context from.
---

# Fan Out Parallel Work Across Agents

## Overview

Take one coarse-grained piece of work (a spec, a ticket, "wire this feature
into surfaces A, B, C") and split it into **N independent slices**, each
implemented by its own background agent in its own **git worktree** on its
own branch. Each agent commits locally; the parent pushes and opens draft
PRs centrally once results come back.

This is appropriate when:

- The slices don't share files in contentious ways (same interface patch
  across slices will merge-conflict — plan the work so slices don't
  collide, or land a shared-base refactor first).
- Each slice is small enough to hand to a single-pass agent with
  self-contained context.
- The work is well enough defined that an agent can execute without
  back-and-forth with the user mid-flight.

This is **not** appropriate when:

- The slices are sequential (output of one feeds into another). Use a
  stacked-branch workflow instead (`/plan-init` → `/plan-phase` →
  `/plan-run`).
- The work requires ongoing product decisions the user has to make
  mid-execution.
- You don't yet know which slices exist. Gather context first.

---

## Step 1 — Gather context before any spawning

Do NOT start spawning agents until you understand what's being built. If
the user gave you an argument (ticket URL, free-text goal), use it; if not,
ask. The goal is to answer four questions:

1. **What is the overall piece of work?** One or two sentences. If the
   user referenced a Linear ticket, fetch it (use the linear MCP tool if
   available — it may require `/mcp` auth). If they referenced a Figma
   file, note whether design exists.
2. **Which slices does it split into?** Usually these are named up front
   (e.g. "Customer page, Rentals page, Lien page" or "payment, refund,
   export"). Confirm with the user. If slices aren't obvious, propose a
   split and ask.
3. **What's the base branch each slice should branch from?** This is
   often an integration branch, not `master`. Confirm by asking if you
   can't infer (e.g. "I'll base everything on `delinquency-data-model-
   and-endpoint` — sound right?").
4. **What scope does each slice have — FE, BE, or both?** Ask the user
   **explicitly** per slice. Defaults vary: sometimes BE is a separate
   engineer's job and agents stay FE-only; sometimes each agent owns a
   full vertical slice. Do not guess.

Also clarify:

- Who opens the PRs (parent = you, or each agent)? **Default: parent**
  opens them as drafts after agents return. Agents that push their own
  branches are harder to coordinate.
- Should each agent rebase on top of the latest base before starting?
  Usually yes, because worktrees are created from HEAD and HEAD may lag.
- Are there shared refactors that need to land on the base first to avoid
  inter-slice conflicts? If yes, do that as a separate commit/PR before
  fanning out.

Output of this step: a short written plan the user can eyeball. Confirm
before proceeding.

---

## Step 2 — Identify reference files per slice

For each slice, find the file(s) that represent the pattern to follow.
Usually there's a reference implementation elsewhere in the repo (another
surface, another feature), and each slice is "apply this pattern here".
Agents are much more effective when you hand them explicit file paths to
copy from vs. telling them to "follow the conventions".

Write these down; they go into the agent prompts.

Also note:

- Project conventions files (`CLAUDE.md` at repo root and per-app).
- Typescript / lint commands for verification.
- Any memory or user preferences to respect (React Compiler → no
  `useMemo`/`useCallback`, `??` over `||`, etc.).

---

## Step 3 — Determine the base branch and pre-flight

Before spawning any agents:

```bash
git status --porcelain   # must be clean
git branch --show-current
```

If the current branch isn't the intended base, switch to it:

```bash
git checkout <base-branch>
git pull --ff-only origin <base-branch>
```

Why: `Agent` with `isolation: "worktree"` creates a worktree based on the
current HEAD. If HEAD isn't the intended base, the agent will start from
the wrong commit and have to clean up mid-flight (has happened — worth
preventing).

Capture the base-branch SHA (`git rev-parse --short HEAD`) — you'll embed
it in every agent prompt so the agent can sanity-check its worktree.

---

## Step 4 — Confirm the plan with the user

Print a plan like this and wait for approval:

```
Fan-out plan (base = <base-branch> @ <sha>)

  Slice 1: Customer page      scope=FE      branch=eng-X/customer-page-foo
  Slice 2: Rentals page       scope=FE+BE   branch=eng-X/rentals-page-foo
  Slice 3: Lien page          scope=FE      branch=eng-X/lien-foo

  PRs: parent will push + open as drafts targeting <base-branch>.
  Worktrees: one per slice under .claude/worktrees/, cleaned up on success.
```

Include any shared pre-refactor commits you'll land first.

---

## Step 5 — Spawn background agents (ONE tool-use block, in parallel)

Use a single message with multiple `Agent` tool calls so they all run in
parallel. For each slice:

- `run_in_background: true`
- `isolation: "worktree"` — isolates the working tree
- A self-contained prompt (see Step 6)
- A descriptive `description` (3–5 words)

The worktree is auto-created based on your current HEAD. Do NOT rely on
the agent to switch branches — it should branch from the worktree's
starting commit and refuse if that commit doesn't match the expected base.

---

## Step 6 — Writing each agent prompt

Each agent starts fresh with no conversation history. The prompt must be
**self-contained**. Template:

````text
You are a senior <role> working on <project short description>. Implement
<slice name> of <ticket/feature>. **<SCOPE STATEMENT>** — e.g. "FRONTEND
ONLY, do NOT touch anything under api/ or cloud/" or "FULL STACK — own
both the Java BE and React FE changes". The base branch already contains
<what's already built on the base>.

## Branch

Create a fresh branch: `git checkout -b <branch-name>`. Verify your
starting commit matches `<expected-base-sha>` — if not, STOP and report.

## Seed the TypeScript incremental cache (before any typecheck)

Worktrees start without `tsconfig.tsbuildinfo`, so the first typecheck
would be a cold run (~20s, ~5.6GB RAM, all cores — N parallel agents
doing this swap-thrashes the machine). Seed the cache from the main
checkout first (skip silently if the source file doesn't exist):

```bash
cp <main-checkout>/apps/<app>/tsconfig.tsbuildinfo apps/<app>/ 2>/dev/null || true
```

## Ticket / spec excerpt

<copy the minimum relevant spec text here, not a link the agent can't
open>

## Entry points

- <file path 1> — <what it is, why relevant>
- <file path 2> — <what it is>
- <reference file to follow as a pattern> — <what to copy>
- <convention docs: web/CLAUDE.md, etc.>

## What to build

1. <concrete step 1>
2. <concrete step 2>
3. <concrete step 3>

## Out of scope

- <things the agent might assume it should do but shouldn't>

## Conventions

- React Compiler is on — do NOT add manual `useMemo` / `useCallback` /
  `memo`.
- `interface` > `type` unless a discriminated union forces `type`.
- `??` over `||` for nullish defaults.
- `import type { X }` at the top level, not inline.
- No trailing-summary comments, no JSDoc for obvious code.
- **Don't run app-wide formatters** (a workspace `format` script touches 1000s of
  files). Only format files you touched.

## Verify

- `GOMAXPROCS=3 vp run @cubby/<workspace>#tscheck` — no new errors
  (known pre-existing errors: <list them>). Typecheck ONCE at the end of
  the work, only for workspaces you touched — never repo-wide (`vp run -r`).
- `vp lint <touched files>` (run from `web/`; also type-checks) — 0 errors.

## Commit + report

- Commit locally (clear message, no Claude co-author line). DO NOT push.
- Return a single summary under 250 words:
  - Branch name + commit hash(es)
  - File list with line ranges
  - Any assumptions you made (especially re: BE shapes or unseen files)
  - Any open decisions for review
````

Anything project-specific (verification commands, permission names,
component names) gets embedded verbatim — the agent can't ask follow-up
questions.

---

## Step 7 — Wait for completion (no polling)

Background agents notify the parent on completion. Do **not** poll, sleep,
or read the output transcript. Continue other work while you wait (e.g.
land a pre-refactor commit on the base, draft the PR bodies, update memory).

If the user asks for status, tell them the agent(s) are still running.

---

## Step 8 — Per completion: review, push, draft PR

When each agent returns:

1. Read the agent's report. Trust but verify — the report describes what
   it intended to do, not necessarily what it did. If something feels off,
   spot-check the commit's diff before pushing.
2. If the worktree was provisioned off the wrong base (e.g. a sync-base
   patch commit in the log), fix locally: reset the branch to the
   expected base and cherry-pick the feature commit(s). Do this **before**
   pushing.
3. Push the branch: `git push -u origin <branch>`.
4. Open a draft PR against the intended base with `gh pr create --draft
   --base <base> --head <branch>`. Body should be concise:
   - Summary (1–3 sentences, "why" more than "what")
   - Assumptions (especially BE contract, if any)
   - Testing notes
   - `Completes ENG-<number>` when relevant
   Follow `cubby/CLAUDE.md` PR format: no default Claude template, no
   `🤖 Generated with Claude Code` footer.
5. Record the PR URL.

---

## Step 9 — Clean up worktrees

A worktree auto-cleans if the agent made zero changes. Otherwise it stays
until you remove it. Once a branch is pushed and you no longer need the
working directory:

```bash
git worktree unlock .claude/worktrees/agent-<id>
git worktree remove  .claude/worktrees/agent-<id>
```

Leave a worktree alone if its agent is still running.

---

## Step 10 — Final report

After all agents have completed, return a table:

```
| Slice         | Branch                          | PR     | Status |
|---------------|---------------------------------|--------|--------|
| Customer page | eng-X/customer-page-foo         | #1234  | draft  |
| Rentals page  | eng-X/rentals-page-foo          | #1235  | draft  |
| Lien page     | eng-X/lien-foo                  | #1236  | draft  |
```

Plus any follow-ups surfaced by the agent reports (assumptions, design
decisions worth review, refactor opportunities).

If anything went wrong (worktree base mismatch, merge conflict, failed
compile) call it out explicitly and explain what you did to recover.

---

## Safety notes

- **Don't guess scope.** FE-only vs BE-only vs full-stack is a user
  decision. Prompt for it per slice.
- **Worktrees branch from HEAD.** Switch to the intended base before
  spawning and embed the expected SHA in agent prompts.
- **Agents commit, parent pushes.** Keeps force-push risk, PR formatting,
  and PR metadata in one place.
- **No app-wide formatters in agents.** They touch thousands of files and
  poison the diff. Agents format only what they touched.
- **Pre-existing refactors first.** If slices would all need to patch the
  same file (e.g. adding a shared type), land that refactor on the base
  before fanning out.
- **One tool-use block with N `Agent` calls** — running them sequentially
  defeats the point.
- **Don't read the agent's JSONL transcript** — you get a completion
  notification with a summary; that's what you work from.