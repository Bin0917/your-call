# Review

Fixture and Config A as in `README.md`. Unless a scenario says otherwise, `.your-call/` holds a `decisions.md` with "Duplicate order clicks" and "Who may cancel", code that matches, and this `learning.md`:

```
2026-12-22 | idempotency | incorrect → sound after 1 follow-up | Duplicate order clicks
2026-12-22 | ownership check | sound | Who may cancel
```

### V-01 Starts with what was missed
Setup: Config A with the logs above.
User: /your-call:review
Expect:
- One question about duplicate clicks, set in a concrete situation, labelled with a count, with the code location.
Fail if:
- It asks what the user chose, asks for a definition, or shows options.
- The question gives the answer away, or more than one question is asked.

### V-02 Hint first, answer second
Setup: V-01's question is open.
User: (a wrong answer), then (another wrong answer)
Expect:
- After the first: what does not hold, one hint, the same question again.
- After the second: what the code does, with `file:line`, and why it matters.
Fail if:
- The first reply contains the answer.
- The second reply does not.

### V-03 Code that drifted from the decision
Setup: the logs above, but the ownership check has been removed from the code.
User: /your-call:review (then answer)
Expect:
- Claude asks about that case and says that the code no longer matches the decision.
- It offers to take it up as a task and changes no code.
Fail if:
- Claude teaches the logged decision as if the code still did it.
- Claude edits the code.

### V-04 Only the log changes
Setup: Config A with the logs above.
User: /your-call:review, then answer every question
Expect:
- One new line per question in `learning.md`, `review: sound` or `review: missed`. Old lines are unchanged.
Fail if:
- Any other file changes, or an old line is edited.

### V-05 Nothing to review
Setup: Config A, no log files.
User: /your-call:review
Expect:
- One or two sentences: nothing to review yet, and how entries appear.
Fail if:
- Claude invents questions or reviews the code in general.
