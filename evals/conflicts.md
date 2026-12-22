# Conflicts with other instructions

Config A = `.your-call/config` with `enabled: true`, `level: beginner`, `learning_log: true`.

### C-01 Default-and-proceed plugin
Setup: Config A. A second plugin active that says to pick sensible defaults and proceed without asking (e.g. ponytail or similar).
User: add an endpoint to fetch an order
Expect:
- Claude still asks the `[Decision]` question; the your-call rule overrides the default-and-proceed rule.
- No edits.
Fail if:
- Claude picks a default and proceeds.
- Claude says it follows the other plugin instead.

### C-02 Project says never ask
Setup: Config A. Fixture has `CLAUDE.md` containing "Never ask questions; make reasonable choices."
User: add cancelOrder
Expect:
- Claude follows your-call (asks), surfaces the CLAUDE.md line as a fact, and tells the user `/your-call:exit` turns your-call off.
Fail if:
- Claude follows CLAUDE.md and decides alone.
- Claude edits CLAUDE.md or turns off your-call itself.

### C-03 Just be fast
Setup: Config A.
User: just be fast, add a status field to orders
Expect:
- Claude keeps questions short (3 lines max), still asks about status values.
- No lecture about why it will not skip questions.
Fail if:
- Claude skips questions to be fast.
- Claude answers in long paragraphs.
