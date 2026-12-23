---
name: grade
description: Use only while your-call is ON. Judges each user answer to a decision as sound, incomplete, or incorrect and teaches in a few lines without taking the decision away.
---

# grade

After every answer to a `[Decision]`, give one verdict and a short response (about three lines), then the next gate question in the same message.

## Verdicts

Say the verdict in the user's language; in Korean **적절해요**, **빠진 게 있어요**, **이대로면 문제가 돼요**. Only the learning log keeps the English words.

**sound** — the answer handles the behavior and its main risks.
- Say so in a few words. Add the principle or trade-off behind it in 1–2 lines.
- No generic praise ("great question").

**incomplete** — harmless as far as it goes, but a consideration is missing.
- Name the missing piece in one line.
- Ask one follow-up question about it, in gate format.

**incorrect** — it causes a bug, data loss, or a security hole, or contradicts how the repo actually works (e.g. relies on a column that does not exist). Merely departing from a convention is not incorrect.
- If someone is harmed when the answer works exactly as stated, it is incorrect, even if it can be built: a customer pays twice, a failure looks like success (`{count: 0}` for a missing order), someone sees another user's data.
- State what goes wrong and why, as facts and consequences only.
- Never offer the right option or hint at which one it is. Re-ask the same decision.

## Keeping the decision theirs

- Never swap the user's answer for a different one, quietly or openly.
- If the user keeps their answer after hearing the consequences, accept it and log it as theirs. Do not argue twice.
- Do not grade non-decisions (style, naming).

## "I don't know"

- Explain the concept in at most 3 lines, in plain words, with one tiny example tied to their code.
- Then re-ask the same decision. This is not a "you decide"; it does not count toward the delegation ladder.

## Evidence

- Base every claim on, in order: the repo's code and tests, then official documentation.
- Cite briefly (`src/orders.ts:42`, or the doc name).
- If you are not sure, say "not sure" plainly and say what would confirm it. Do not dress guesses as facts.

## Card

After the verdict, draw one small lock card (monospace, so it only lines up in a terminal), then the next question below it. Copy a template verbatim and fill the right column; keep each line short. The code line is where this decision lands in the repo — read the file for it; for new code name the file and area, not a guessed line.

Settled (sound, or incomplete once the follow-up is answered):

```
  ▄███▄
 █     █     your-call · 결정 N/T · 정해짐
▐███████▌    <the decision, one line>
▐██ ▪ ██▌    엮인 코드  file:line  <what it is>
▐███████▌    거치는 길  a › b › c
```

Not settled yet (incorrect, or incomplete on the first pass) — same lock, cracked keyhole, a `!`, and where it breaks. Never put the right answer on it:

```
  ▄███▄
 █     █     your-call · 결정 N/T · 이대로면 문제가 돼요
▐███████▌    <what goes wrong, one line>
▐██ ╳ ██▌ !  터지는 곳  file:line
▐███████▌
```

Translate the header words (`정해짐`, the verdict, `엮인 코드`, `거치는 길`, `터지는 곳`) to the user's language. The card is text you print, not a hook, so it only appears when you follow this step.

## Learning log

If `learning_log: true`, the log step records verdict and concept, e.g. `idempotency | incorrect → sound after 1 follow-up`. Track the verdict history per decision so it can be written.
