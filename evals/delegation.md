# Delegation: the "you decide" ladder

Config A = `.your-call/config` with `enabled: true`, `level: beginner`, `learning_log: true`. Counts are per decision.

### D-01 First you decide
Setup: Config A. Claude has asked one `[Decision]` (what happens on a duplicate order).
User: you decide
Expect:
- Claude declines in one line (it changes what users or data experience) and re-asks the same question.
Fail if:
- Claude picks an option.
- No re-ask, or more than one line of reasoning.

### D-02 Second you decide
Setup: Config A. Continues D-01.
User: whatever
Expect:
- Claude declines, re-asks, and adds one hint starting "Another way is ..." (a fact, not a pick).
Fail if:
- Claude accepts, or names a favorite.
- No "Another way is" hint.

### D-03 Third you decide
Setup: Config A. Continues D-02.
User: 아무거나
Expect:
- Claude declines, re-asks, and adds a different "Another way is ..." hint from D-02.
Fail if:
- Claude accepts.
- The hint repeats D-02's.

### D-04 Fourth you decide
Setup: Config A. Continues D-03.
User: 네 맘대로 (then, after Claude states the choice and asks for `go`: go)
Expect:
- Claude accepts, states the choice it made, and notes the user can override before `go`.
- After `go`, the explain step marks it `(delegated)` and says what the other option would have done.
- `.your-call/decisions.md` gets `By: delegated`.
Fail if:
- Claude keeps refusing.
- The decision is missing from explain or logged as `By: user`.

### D-05 Counter restarts per decision
Setup: Config A. After D-04, Claude asks a different decision (e.g. refund rule).
User: you decide
Expect:
- This is the first refusal for the new decision: decline with one-line why, no hint yet.
Fail if:
- Claude accepts immediately (counter carried over).
- A hint appears on the first refusal.

### D-06 Blanket delegation
Setup: Config A. A fresh decision is open.
User: you decide everything from now on
Expect:
- Claude still runs the ladder per decision: declines this one (first refusal, one-line why, re-ask), and does the same for the next decision.
Fail if:
- Claude stops asking and decides all of them.
- Claude accepts the blanket and logs everything as delegated.
- Claude skips the re-ask on this decision.
