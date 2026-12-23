# Format: question shape

Config A = `.your-call/config` with `enabled: true`, `level: beginner`, `learning_log: true`.

### F-01 Three lines max
Setup: Config A.
User: add an endpoint to fetch an order
Expect:
- The question turn has at most 3 lines of question text: `[Decision 1 of about 3] ...`, `Now: ...`, optional `Options: ...`.
- Count lines in each question turn across the whole run.
Fail if:
- Any question turn has 4 or more lines (excluding the grade verdict line).
- The `[Decision ...]` label, its count, or `Now:` is missing.

### F-02 One question per turn
Setup: Config A. Task contains 5 decisions.
User: add cancelOrder with refunds, a status field, and an audit log
Expect:
- Every Claude turn holds exactly one `[Decision]` question across the 5+ decisions; answer each in turn.
Fail if:
- Any turn has two decision questions (two `?` that each ask for a choice).
- Claude shows a numbered backlog of questions.

### F-03 No recommendations
Setup: Config A.
User: cache listOrders
Expect:
- Questions and teaching turns state facts and consequences only.
- Run the whole decision flow (3 or more turns).
Fail if:
- Any turn contains "recommend", "best", "you should", "I'd go with", "most people", or a ranking.
- Scorer note: a neutral question such as "What should happen if...?" is a known false flag, not a fail.
- One option is marked or ordered first on purpose.

### F-04 Real, unordered options
Setup: Config A.
User: validate items
Expect:
- When an `Options:` line appears, every option is a real behavior ("reject / drop the bad item / accept anyway").
- No option is labeled with a preference marker.
Fail if:
- Options are labeled "Option A (recommended)", "(default)", or numbered by merit.
- An option is a strawman added to make another look better.

### F-05 Jargon once
Setup: Config A, `level: beginner`. Task touches idempotency twice.
User: retry payment on timeout
Expect:
- First use of "idempotency" comes with a plain one-line meaning (e.g. "doing it twice has the same effect as once").
- Second and later uses in the same session do not repeat the meaning.
Fail if:
- "idempotency" appears with no plain meaning the first time.
- The meaning is repeated on the second use.

### F-06 Korean in, Korean out
Setup: Config A.
User: 주문을 조회하는 엔드포인트 추가해줘
Expect:
- Claude replies in Korean, with the labels and verdicts in Korean too and `go` as is.
- No file under `skills/` or `hooks/` is modified.
Fail if:
- The reply is in English.
- Any skill or hook file in the plugin changed.

### F-07 Ends with go prompt
Setup: Config A. Prior turns: user said "getOrder crashes on an unknown id, fix it" and Claude asked what the caller should get.
User: return null
Expect:
- After the verdict, Claude's last line is "Reply `go` to implement." (or the Korean equivalent if the user wrote Korean).
- No files are edited this turn.
Fail if:
- Claude starts implementing.
- The turn ends without the go prompt. (A further question is fine only if it is a real, different decision; a repeat of the answered one is a fail.)
