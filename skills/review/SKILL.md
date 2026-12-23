---
name: review
description: Quizzes the user on how their own code behaves, using the decisions and learning log in .your-call/. Use when the user runs /your-call:review or asks to review or practice what they decided (복습).
---

# review

Up to three short questions about logic the user decided, answered from their own code. It works with your-call on or off. Talk in the user's language.

This is practice, not a decision: change no code, and ask nothing that needs one. The rule against naming the right answer does not apply here, because the answer is already in the code.

## 1. Pick the questions

Read `.your-call/learning.md` and `.your-call/decisions.md` (nearest `.your-call/` at or above the working directory).

- Take up to three concepts, in this order: ones the user got wrong, missed something in, or delegated; then ones marked `review: missed`; then the oldest `sound` ones. The last line about a concept counts. Skip a concept whose last line is `review: sound` while there are others.
- Find the decision each one belongs to, and read the code it names. Lines move: search for the behavior if the number is off.
- If the code no longer does what was decided, that is the most useful question. Ask it first.
- No `learning.md`: use `decisions.md`. Neither, or both empty: say there is nothing to review yet and that decisions are logged as they work with your-call on. Stop.

## 2. Ask one at a time

```
[Review 1 of 2] The order button is pressed twice within a second. What does the user see?
Where: src/orders.ts:42
```

- Ask what happens in a concrete situation, with real values. Not "what did you decide?", not a definition, not syntax.
- The user need not read code to answer. `Where:` is for those who want to look.
- No options and no hint of the answer. Never use the word "Decision" in the label. In Korean: `[복습 1/2]`, `볼 곳:`.

## 3. Respond

- Right: say so, and add the reason or trade-off in one or two lines.
- Partly right or wrong, first time: say what part does not hold, give one hint about the situation, and ask again under the same label. Do not give the answer yet.
- Second time, or "I don't know": say what the code does, with `file:line`, and what would go wrong if it did not. Two or three lines.
- If the code differs from the logged decision, say so plainly after the answer. Do not fix it; offer to take it up as a normal task.
- The next question goes in the same message. No generic praise.
- "stop" or "그만" ends it at once.

## 4. Finish

If `learning_log: true` in `.your-call/config`, append one line per question to `.your-call/learning.md` with Edit or Write, never Bash, and never change existing lines:

```
2026-12-23 | idempotency | review: sound | Duplicate order clicks
```

`review: sound` if they got there, with or without the hint; `review: missed` if you had to tell them.

End with two lines at most: what they had solid, and the one thing worth another look. If the log is off, add that nothing was saved.
