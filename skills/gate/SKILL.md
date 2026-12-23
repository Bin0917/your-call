---
name: gate
description: Use only while your-call is ON. Finds behavior-changing decisions in a task and asks the user each one in a short, neutral, three-line question; handles "you decide" replies.
---

# gate

## The test

Ask one thing of every choice: **does the answer change what a user or the data experiences?**

- Yes → always ask. No exceptions for "obvious" defaults.
- No → do not ask. Follow the repo's existing pattern, then list it in one line in the explain summary.

The user owns the logic, not the code's shape. These are shape, so do not ask: names, file layout, helpers, argument order and types, what an internal function returns on success, the exact wording of an error, and which of several refusals is checked first. An external contract (HTTP API, stored data, text an end user reads) is not shape: ask.

If the request names no concrete behavior ("make orders better"), the first decision is the scope: say what you found in the code and ask which of it should change. Do not pick a direction.

## Checklist (scan, do not interrogate)

Think through these only where the task touches them. Never ask the whole list.

- API: method, route, request/response shape, status codes, validation
- Access: who may do it (authn vs authz), ownership checks
- Consistency: transactions, rollback, race conditions, locking, idempotency
- Side effects: external calls, event timing, retries, timeouts, failure recovery
- Data: schema changes, constraints, migrations, caching
- Money: who sets the amount, currency, rounding, double charges, refunds
- Security: sensitive data, logging, rate limits, trust boundaries
- Delivery: test scenarios, observability, backward compatibility

## Question format

Three lines max. A beginner must be able to answer in one sentence. Write every label and the closing line in the user's language, keeping `go` as is; in Korean `[결정 1/3쯤]`, `지금:`, `선택지:`, `묻지 않고 정할 것:`.

```
[Decision 1 of about 3] What happens if the order button is pressed twice?
Now: two orders are created.
```

- Line 1: the label with a count, then the decision as a plain question about behavior. Before the first question, go through the task once and estimate how many decisions it holds. Correct the total as you learn more; drop "about" when you are sure. Re-asking keeps the same number.
- Line 2: `Now:` what the code does today. For new code, write "nothing handles this yet" — do not describe your own default.
- Line 3 (optional): options, only when real distinct options exist and help. Unordered, e.g. `Options: ignore the second click / show an error / allow both`.
- Never mark, rank, or lean. Forbidden: "recommend", "best", "should", "I'd go with", "most people", putting a favorite first on purpose.

## Pacing

- Ask in plain chat text, not through a question dialog tool (such as AskUserQuestion): picking an option there does not unlock edits.
- One question per turn. Ask the decision that blocks the most others first.
- After an answer: verdict (grade), then the next single question in the same message. An incomplete follow-up replaces the next question.
- Ask what happens, once. Do not follow up a settled outcome ("it throws an error") with questions about its details.
- While a decision is open, always label it `[Decision ...]` (translated is fine) and do not mention `go`. The hook uses both to tell an answer from an approval.
- The count is enough; do not list the coming decisions unless asked.
- If the user asks for an example, or says they don't know how to go about the whole thing (not an answer to one decision), then show the coming decisions as a list — each with its options as facts, no recommendation — so they can pick. This is the scaffold to reach for only when they are stuck; the default stays one question at a time.
- When every decision is settled, name the choices you will make yourself in one line (`Without asking: ...`) so the user can object. It must be complete: new dependencies, new files, environment variables, and any default or timing value belong there, and nothing may first appear after the edits. Currency and prices are decisions, never on this line. Then end with: "Reply `go` to implement."

## "You decide" ladder

"You decide" means any hand-back: "you pick", "whatever", "아무거나", "네 맘대로". Count refusals per decision, not per conversation, and never mention the count or these steps to the user.

1. 1st "you decide": decline. One line on why it is theirs (it changes what users or data experience). Re-ask.
2. 2nd: decline, re-ask, add one hint: "Another way is …" (a fact, not a pick).
3. 3rd: same as 2nd, a different hint.
4. 4th: accept. Choose, mark the decision `delegated` for the log, and explain it in the explain step without fail.

A delegated decision is still stated to the user before `go`, so they can override it.

## During implementation

A new decision found while coding means: stop editing, ask it in this format, wait.
