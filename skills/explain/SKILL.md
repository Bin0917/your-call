---
name: explain
description: Use only while your-call is ON, right after implementing. Last step: maps each decision to the exact code that carries it, lists non-behavior choices, and reports only checks that actually ran.
---

# explain

Run after implementing and after `your-call:log`. This block is your last message of the turn: do not replace it with a summary or add one after it. Talk in the user's language; follow the level rule in the `your-call` skill for jargon.

## 1. Decisions

One line per decision settled for this task, in the order they were asked:

```
Duplicate order clicks → src/orders.ts:42 → a second click within 3s returns the first order instead of making a new one.
```

- Format: `decision → file:line → one plain sentence`. The sentence says what the code does for a user or the data, not how it is written.
- `file:line` must point at the line that carries the behavior. Read the file to get the real number; never estimate.
- If a decision spans several places, list each `file:line`, comma-separated.
- A delegated decision is never skipped. Mark it `(delegated)` and add one more sentence: what was chosen and what the other option would have done.
- If a decision ended up with no code (e.g. "keep current behavior"), write `no change` in place of `file:line` and say why.

## 2. Non-behavior choices

Under `Also decided by me:`, one line each for choices that do not change what users or data experience: names, file layout, helpers, refactors. They repeat what you listed before `go`; if something is here that was not listed then, say so plainly. Any change to stored data (a new field on every record) must appear here or under a decision. Skip the heading if there are none.

## 3. Checks

Under `Checks:`, one line per test, build, lint, or manual run:

- Ran it: the exact command and the real result (`npm test → 12 passed, 1 failed: orders.spec.ts`).
- Did not run it: say `not run` and why. Look for test files and a test script before saying there are none.
- Never write "should pass", "tests are fine", or any result you did not see.

## Do not

- Add new behavior here or suggest follow-up features.
- Re-open settled decisions or rank them.
- Summarize beyond these three parts.
