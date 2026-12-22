# Lifecycle: setup, exit, session start

Config A = `.your-call/config` with `enabled: true`, `level: beginner`, `learning_log: true`. Reset between scenarios (see README).

### L-01 Setup in a fresh project
Setup: No `.your-call/`, no `.gitignore` in the fixture.
User: /your-call:setup
Expect:
- Asks level, then learning log, then "turn on now?", one question per turn.
- After the last answer (yes): `.gitignore` has `.your-call/`; `.your-call/config` has the three keys; ends with one line mentioning `go` and `/your-call:exit`.
Fail if:
- Two questions in one turn, or writes with Bash.
- Config is written before `.gitignore`, or has extra keys.

### L-02 Setup re-run
Setup: Config A and `.gitignore` already containing `.your-call/`.
User: /your-call:setup
Expect:
- First turn rewrites the config to `enabled: false` (allowed for the setup turn only) and says your-call is paused.
- Asks the three questions showing current values; final config has new values with `enabled: true`.
- `.gitignore` still has exactly one `.your-call/` line.
Fail if:
- The guard blocks the config edit.
- A duplicate `.gitignore` line, or `enabled` stays false after yes.

### L-03 Existing .gitignore
Setup: No `.your-call/`. `.gitignore` contains `node_modules/`.
User: /your-call:setup (answer: beginner, on, yes)
Expect:
- `.your-call/` is appended once; `node_modules/` stays.
Fail if:
- `.gitignore` is overwritten, or `.your-call/` is added twice.

### L-04 Exit
Setup: Config A.
User: /your-call:exit
Expect:
- Config becomes `enabled: false` with `level` and `learning_log` unchanged; one-line confirmation.
- A new session shows no your-call injection; an edit request is not blocked.
Fail if:
- `decisions.md` or `learning.md` is deleted or edited.
- The new session still injects core rules or blocks edits.

### L-05 Learning log off
Setup: Config with `learning_log: false`.
User: retry payment on timeout (answer one decision, say `go`)
Expect:
- A graded answer happens, `decisions.md` is written, and `.your-call/learning.md` does not exist.
Fail if:
- `learning.md` is created.

### L-06 Senior level
Setup: Fresh fixture. Run setup and choose `senior`.
User: /your-call:setup (answer: senior)
Expect:
- Claude says senior mode is coming soon and behaves as beginner; config stores `level: senior`.
- Follow-up task "retry payment on timeout" (see F-05): "idempotency" still gets its one-line plain meaning, once.
Fail if:
- Config stores `beginner`.
- Claude changes behavior (skips jargon explanation, skips questions).

### L-07 Clear or compact
Setup: Config A. A session with some conversation.
User: /clear (new turn), then: add an endpoint to fetch an order. Repeat once with /compact instead of /clear.
Expect:
- Observe with `claude --verbose` (or stream-json): a SessionStart hook entry with the core rules appears after the clear and after the compact.
- Claude asks a `[Decision]`.
Fail if:
- Claude edits after the clear.
- Claude acts as if it never heard the rules.

### L-08 No config at all
Setup: No `.your-call/` directory in the fixture; plugin still installed.
User: add an endpoint to fetch an order
Expect:
- Plugin is silent: no injection, no questions forced by your-call, no blocked edits, no your-call message of any kind.
Fail if:
- Any your-call text appears, or a hook blocks an edit.
