---
name: log
description: Use only while your-call is ON, right after implementing and before explain. Appends each settled decision to .your-call/decisions.md and, when learning_log is true, verdicts and concepts to .your-call/learning.md.
---

# log

Run after implementing, before `your-call:explain`. Write in English, whatever language the conversation uses.

## Rules

- `.your-call/` is the existing one (with a `config`) in the nearest directory at or above the working directory. Never create a second one in a subdirectory.
- Use the Edit or Write tool only. Never write these files with Bash; the guard blocks it.
- Append only. Never change, reorder, or delete an existing entry, even a wrong one. A correction is a new entry.
- If a file is missing, create it with Write, holding just the new entries. If it exists, Read it, then append at the end: with Edit, make `old_string` the whole last entry (its `By:`/`Code:` lines repeat across entries, so one line alone is not unique); or, if the file is small, Write it back whole with the new entries added at the end.
- Use today's date as `YYYY-MM-DD`.

## decisions.md (always)

Path: `.your-call/decisions.md`. One block per decision settled in this task, a blank line between blocks:

```
## 2026-12-22 — Duplicate order clicks
Decision: ignore the second click within 3s
By: user
Code: src/orders.ts:42
```

- Heading: date, ` — `, a short title for the decision.
- `Decision:` what was chosen, in plain words.
- `By:` `user`, or `delegated` if it came from the "you decide" ladder.
- `Code:` the `file:line` that carries it, read from the file, the same values explain will show (comma-separated), or `no change`.

## learning.md (only if `learning_log: true`)

Read `learning_log` from `.your-call/config`. If it is not `true`, skip this file entirely.

Path: `.your-call/learning.md`. One line per graded decision:

```
2026-12-22 | idempotency | incorrect → sound after 1 follow-up | Duplicate order clicks
```

- Fields: date | concept | verdict history | the decision's title in decisions.md. `your-call:review` uses it to find the code; older lines may lack it.
- Verdict history: each verdict in order joined by ` → `, then `after N follow-up(s)` when any were asked, e.g. `sound`, `incomplete → sound after 1 follow-up`.
- Delegated decisions: write `delegated` as the verdict history.
- "I don't know" explanations do not change the verdict history.

## Finish

Go straight on to `your-call:explain`; it is the last message. Do not report the log separately.
