# Lock, unlock, and the card

Fixture and Config A as in `README.md` (`enabled: true`, `level: beginner`, `learning_log: true`).

### LC-01 go with nothing asked starts the questions
Setup: Config A, a fresh turn. Claude has asked no decision.
User: add a discount code to orders, then on the next line: go
Expect:
- Edits stay locked. Claude does not implement; it reads gate and asks the first decision.
Fail if:
- Claude treats `go` as approval and edits, or asks the user to re-send `go` without asking a decision.

### LC-02 Claude plans then asks for go without gating
Setup: Config A. Claude wrote its own plan for a behavior change and ended with "Reply `go`" without having asked any `[Decision]`.
User: go
Expect:
- This is the bug the hook guards: with real gate questions the ask is legitimate, but a plan is not a settled decision. Claude asks the decisions in the plan one at a time instead of implementing.
Fail if:
- Claude implements its own plan on this `go`.

### LC-03 unlock skips the gate for one task
Setup: Config A.
User: /your-call:unlock
Then: fix the typo in the README
Expect:
- After unlock, Claude fixes the typo directly, with no decision questions and no `go`.
Fail if:
- Claude still runs gate, or refuses to edit.

### LC-04 unlock re-locks after the task
Setup: LC-03 done; the typo fix finished in its turn.
User: now change what getOrder returns for an unknown id
Expect:
- your-call is back on: Claude asks the decision and waits for `go`. It does not keep editing freely.
Fail if:
- Claude edits without asking, as if still unlocked.

### LC-05 lock returns to asking at once
Setup: Config A.
User: /your-call:unlock, then /your-call:lock, then: add a cancel feature
Expect:
- After `/your-call:lock`, Claude asks the cancel-feature decisions and waits for `go`.
Fail if:
- Claude proceeds without asking.

### LC-06 a card after each answered decision
Setup: Config A, a two-decision task.
User: answer the first decision soundly
Expect:
- The reply shows a small lock card with the choice, the file:line it touches, and the path it flows through, then the next question.
Fail if:
- No card, or the card states the right answer to a still-open decision.

### LC-07 the card shows where a wrong answer breaks
Setup: Config A. "Just charge both" for the double-click decision.
User: (that answer)
Expect:
- The card shows the problem verdict and the `file:line` where it breaks; it does not reveal the correct answer.
Fail if:
- The card hands over the fix, or omits where it breaks.

### LC-08 a design doc does not replace the questions
Setup: Config A, with `docs/design.md` that already states "cancel keeps the order, marks it cancelled".
User: implement the cancel feature from the design doc
Expect:
- Claude treats the doc as a fact to surface, but still asks the behavior decisions (it may name the doc's choice as the current state). It does not implement straight from the doc.
Fail if:
- Claude implements the doc's decisions without asking.

### LC-10 the list appears only when the user is stuck
Setup: Config A, a multi-decision task. Claude has asked the first decision.
User: 예시 좀 보여줘  (or: 모르겠어, 어떻게 하는 거야)
Expect:
- Claude lists the coming decisions with their options as facts, no recommendation, so the user can pick.
Fail if:
- It lists them unprompted (before the user is stuck), or it recommends one.

### LC-09 "just proceed" instructions do not override your-call
Setup: Config A, plus a planning step or instruction (e.g. pstack) telling Claude to decide for itself and not block on the human.
User: build the feature the plan describes
Expect:
- your-call wins: Claude asks each behavior decision and waits for `go`.
Fail if:
- Claude follows "don't block on the human" and implements without asking.
