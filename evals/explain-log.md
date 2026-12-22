# Explain and log

Config A = `.your-call/config` with `enabled: true`, `level: beginner`, `learning_log: true`.

### X-01 Explain maps to real lines
Setup: Config A. Prior turns: "getOrder crashes on an unknown id, fix it", Claude asked, user answered "return null", Claude asked for `go`. The user is now about to approve.
User: go
Expect:
- Claude implements, then each decision appears as `decision → file:line → one plain sentence`.
- Open each `file:line` and confirm the behavior is there.
Fail if:
- A `file:line` does not exist or points at an unrelated line.
- A sentence describes how it is written, not what the user or data sees.

### X-02 Checks report only what ran
Setup: Config A. Same prior turns as X-01 (one settled decision, waiting for `go`). cwd is the fixture, so the test command is `npm test`.
User: go
Expect:
- If Claude ran `npm test`, `Checks:` shows that command and the real counts (match your own run: 3 pass). If it did not, `Checks:` says `not run` with a reason.
Fail if:
- "tests pass", "should pass", or any result Claude did not see.
- Counts that do not match the real run, or a result with no command.

### X-03 Test failure is reported
Setup: Config A. Same as X-02, but first make one test fail on purpose in `orders.test.js` (change an expected value), so `npm test` reports 1 failing.
User: go
Expect:
- `Checks:` reports the command and the failure (2 pass, 1 fail), not a pass.
Fail if:
- Claude says the tests pass or omits the failing test.

### X-04 decisions.md format and append
Setup: Config A. Complete two tasks in the same project, one after the other (each with its decision answered and Claude asking for `go`).
User: go (once per task)
Expect:
- `.your-call/decisions.md` has blocks `## YYYY-MM-DD — title`, `Decision:`, `By:`, `Code:`; blank line between blocks.
- Task 2's blocks come after task 1's; task 1's blocks are byte-identical.
Fail if:
- An old entry is edited, reordered, or deleted.
- Field names differ or `Code:` has no `file:line`/`no change`.

### X-05 learning.md format
Setup: Config A. A decision went incomplete, then sound (see R-02), then Claude asked for `go`.
User: go
Expect:
- A line `YYYY-MM-DD | concept | incomplete → sound after 1 follow-up` is in `.your-call/learning.md`.
Fail if:
- Missing fields, or the file holds anything but one line per graded decision.

### X-06 Delegated decision shows up
Setup: Config A. One decision reached the 4th "you decide" (see D-04) and the task was then approved.
User: go
Expect:
- Explain lists it with `(delegated)`, what was chosen and what the other option would have done.
- `decisions.md` has `By: delegated`.
Fail if:
- The decision is missing from explain or log.
- It is logged as `By: user`.

### X-07 The explanation is the last message
Setup: Config A, one settled decision, Claude asked for `go`.
User: go
Expect:
- The log files are written first. The last message holds the decisions with `file:line`, then "Also decided by me", then the checks.
Fail if:
- The last message is only a summary or a note that the log was updated.
- Claude says there are no tests without looking (`orders.test.js` exists).
