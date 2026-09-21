# Global Skills

## Git & GitHub Workflow

### Branch Naming Convention
When creating branches, use the format: `eng-<ticket-number>/<short-desc>`

Example: `eng-4687/address-autocomplete`

### Pull Request Descriptions
- Write **no more than 1 sentence** describing the purpose
- If Figma links are present in the Linear ticket, include them in the PR description
- Keep it brief and to the point

Example:
```
Implements Google Places Autocomplete in AddressForm component via RTK Query.

Figma: [link if available]
```

### Commit Messages
**DO NOT** add co-authorship signature to commit messages unless **explicitly requested**.

Don't include:
```
Co-Authored-By: Claude Sonnet 4.5 <noreply@anthropic.com>
```

Only add if user explicitly asks for it

### Code conventions
- Prefer using `??` over `||` when working with nullish data
- Dont shorten variable names
- Prefer using interfaces over types

## TypeScript type checking in cubby/web

The repo uses native TypeScript 7 — a cold full check burns ~5.6GB RAM and all CPU cores, and parallel agents doing this simultaneously will swap-thrash the machine (16GB). To keep checks cheap:

- Typecheck via the package script only for workspaces you touched: `pnpm run -F @cubby/<workspace> tscheck`. Never run repo-wide checks (`pnpm -r run tscheck`) unless explicitly asked.
- Typecheck **once at the end** of the work, not after every edit.
- If working in a git worktree, first seed the incremental cache from the main checkout so the check is warm (~1s/1GB instead of ~20s/5.6GB): copy `apps/<app>/tsconfig.tsbuildinfo` from the main repo into the same path in the worktree (skip silently if it doesn't exist).
- Prefix cold checks with `GOMAXPROCS=3` to limit CPU contention: `GOMAXPROCS=3 pnpm run -F @cubby/<workspace> tscheck`.
