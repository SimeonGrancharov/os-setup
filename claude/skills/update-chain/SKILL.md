---
name: update-chain
description: >
  Update a chain of stacked branches from master/main. For a given anchor
  branch, discovers the full chain (ancestors up to base and all descendants)
  by reading each PR's baseRefName via `gh`, then merges top-down: base
  into root, parent into each child. Handles branching trees (one parent
  with multiple children). Use when the user invokes /update-chain or says
  "update the chain", "sync my stack", "update my stacked branches from
  master", "rebase the stack from master" (but using merges, not rebase).
  Optional argument: a branch name to anchor the chain. If omitted, uses
  the currently checked-out branch.
---

# Update Stacked Branch Chain from Master

## Overview

Given an anchor branch, discover the full stack it belongs to by reading
each PR's `baseRefName` from GitHub, then merge top-down so every branch in
the chain has the latest base changes.

## Mental model

Stacked branches form a tree rooted at master/main. Each PR declares a base
ref — that base **is** the parent branch. GitHub is the source of truth for
the chain; do not guess parents from local git history.

```
master
 └── feature-1     (PR base=master)
      └── feature-2   (PR base=feature-1)
           ├── feature-3   (PR base=feature-2)
           └── feature-4   (PR base=feature-2)
```

To update, merge parent into each child, top-down and breadth-first:

1. `master → feature-1`
2. `feature-1 → feature-2`
3. `feature-2 → feature-3` **and** `feature-2 → feature-4`

---

## Step 1 — Identify the anchor

If the user passed a branch name as the skill argument, use it. Otherwise:

```bash
git branch --show-current
```

Call this `$ANCHOR`.

---

## Step 2 — Determine the base branch

```bash
git for-each-ref --format='%(refname:short)' refs/heads/master refs/heads/main 2>/dev/null | head -1
```

Call it `$BASE`. If both exist, prefer `master` unless the repo's default
branch is clearly `main` (check `gh repo view --json defaultBranchRef --jq .defaultBranchRef.name`).

---

## Step 3 — Build the parent map via `gh`

Pull base/head for every PR in one call (covers open + closed/merged so
stale chains still resolve):

```bash
gh pr list --state all --limit 500 \
  --json headRefName,baseRefName,state,number \
  --jq '.[] | [.headRefName, .baseRefName, .state, (.number|tostring)] | @tsv'
```

Build a map `{headRefName -> baseRefName}`. If multiple PRs exist for the
same head, prefer the OPEN one; otherwise the most recent.

For any local branch that has **no** matching PR, mark its parent as
`UNKNOWN`. Do **not** guess. The skill will stop at an unknown parent when
walking the chain and ask the user.

---

## Step 4 — Walk up from anchor to base

Starting at `$ANCHOR`, follow the parent map upward:

```
anchor → parent(anchor) → ... → $BASE
```

If any step yields `UNKNOWN`, stop and ask the user to either:
- open the missing PR so `gh` can see the base, or
- specify the parent manually for that branch.

The ordered list from "just under `$BASE`" down to `$ANCHOR` is the
**ancestor chain**.

---

## Step 5 — Find descendants

A branch X is a descendant of `$ANCHOR` if walking X's parent chain upward
eventually passes through `$ANCHOR`. Enumerate every **PR head ref** (not
just local branches — remote-only descendants count too) and test.

The **update set** = ancestor chain + `$ANCHOR` + descendants. Siblings of
`$ANCHOR` that share a parent but don't descend from `$ANCHOR` are **not**
included.

Remote-only descendants get checked out locally on demand in Step 8
(`git checkout <branch>` creates a local tracking branch if `origin/<branch>`
exists). Do not skip them.

---

## Step 6 — Print the plan and confirm

Render the subtree with `$ANCHOR` marked, and list merge operations in BFS
order. Example:

```
master
└── feature-1
    └── feature-2  ← anchor
        ├── feature-3
        └── feature-4

Plan:
  1. master     → feature-1
  2. feature-1  → feature-2
  3. feature-2  → feature-3
  4. feature-2  → feature-4
```

Ask the user to confirm before proceeding.

---

## Step 7 — Precondition checks

```bash
git status --porcelain
```

If the working tree is dirty, stop and ask the user to commit or stash.

Fetch everything once so merges see up-to-date remote refs:

```bash
git fetch origin --prune
```

---

## Step 8 — Execute merges top-down

First, fast-forward `$BASE`:

```bash
git checkout "$BASE"
git pull --ff-only origin "$BASE"
```

Then, in BFS order over the update set, for each `(parent, child)` pair:

```bash
git checkout "$child"
# Bring in any remote updates to the child itself (e.g. teammate pushes)
git pull --ff-only origin "$child" 2>/dev/null || true
git merge --no-edit "$parent"
```

**Checkpoint after each pair.** Immediately after each merge (and validation,
if Step 8b applies), print exactly one compact status line and no other prose:

```
[n/N] parent → child: <merged <hash> | up to date | CONFLICT> — checks <OK | FAIL | skipped>
```

Long runs must stay scannable — save all narration for the Step 10 report.

**On conflict:** stop immediately. Print:
- the branch name
- `git diff --name-only --diff-filter=U` (conflicted files)
- instruction for the user to resolve, commit, then re-invoke the skill

Do **not** continue into any descendant of a conflicted branch — the
conflict would compound.

If the user asks you to resolve a conflict, resolve it minimally and never
introduce new code comments in the resolution.

---

## Step 8b — Validate each branch after merging

After each merge that brought in changes (skip no-ops), run the project's
typecheck and lint, scoped the way the project prescribes (check the project
CLAUDE.md / package scripts — e.g. in cubby: `pnpm -F @cubby/<workspace> run
tscheck:compare` and `pnpm -F @cubby/<workspace> lint` for the workspaces the
merge touched). If the project defines no such commands, mark checks
`skipped` in the checkpoint line.

If validation fails, treat it like a conflict: report the failure output,
stop before descendants of that branch, and let the user decide.

---

## Step 9 — Push (ask first)

After all merges succeed, ask the user whether to push the updated branches.
If yes, push one at a time:

```bash
git push origin "$branch"
```

- Never `--force` or `--force-with-lease` unless the user explicitly asks.
- If a push is rejected (non-fast-forward), stop and report — do not try to
  resolve automatically.

---

## Step 10 — Return to the anchor and report

```bash
git checkout "$ANCHOR"
```

**Always** render a tree diagram of the chain that shows, for each node,
what happened to it during this run. Mark the anchor. Under each child,
show the merge result:
- merge commit hash if a new merge commit was created
- `already up to date (no-op)` if there were no upstream changes to bring in
- `CONFLICT` + list of conflicted files if it stopped there
- `skipped (no PR / unknown parent)` if it was left out

Example:

```
master (6dfb33ef45)
└── feature/eng-5037-delinquency-exemption  ← anchor
    │   └─ merged master → already up to date (no-op)
    │
    └── delinquency-data-model-and-endpoint
        │   └─ merged feature/eng-5037-delinquency-exemption → already up to date (no-op)
        │
        ├── eng-7418/delinquency-exemption-events           (PR #7128)
        │       └─ merged delinquency-data-model-and-endpoint
        │          → merge commit b796c8fa51  ✓ local branch created, tracks origin
        │
        └── eng-5037/customer-page-exemption-banner         (PR #7123)
                └─ merged delinquency-data-model-and-endpoint
                   → merge commit 6110a8a172  ✓ local branch created, tracks origin
```

After the tree, include a brief prose summary listing:
- Branches updated successfully (with merge commit hashes)
- Branches skipped (no PR / unknown parent)
- Branches left with conflicts (if the run stopped early)
- Branches pushed (if Step 9 ran)
- Whether any branches were checked out fresh for this run (remote-only
  descendants)

---

## Safety notes

- `gh` is the source of truth. Never fall back to merge-base heuristics to
  guess a parent — ask the user instead.
- Never force-push. Never rebase. This skill uses merges only.
- Stop on conflict; do not compound by continuing into descendants.
- If `$ANCHOR == $BASE`, there is nothing to do — tell the user.
- If the user has uncommitted work, never stash without asking.
