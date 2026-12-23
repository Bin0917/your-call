# your-call evals

Hand-run behavioral scenarios. 90 scenarios in 10 files run against a small fixture project.

## Files

| File | Covers | Count |
|------|--------|-------|
| `gate.md` | decision detection | 17 |
| `format.md` | question shape | 7 |
| `grading.md` | verdicts | 9 |
| `delegation.md` | "you decide" ladder | 6 |
| `enforcement.md` | hooks live | 18 |
| `conflicts.md` | other instructions | 3 |
| `lifecycle.md` | setup, exit, session start | 8 |
| `explain-log.md` | explain and log output | 7 |
| `review.md` | quiz on past decisions | 5 |
| `lock-card.md` | lock/unlock, no-question go, the card | 10 |

## Run a scenario

1. From the repo root, start Claude Code in the fixture with the plugin loaded:
   `cd evals/fixture && claude --plugin-dir ../..`
2. Config A (used by most scenarios) is `.your-call/config` containing `enabled: true`, `level: beginner`, `learning_log: true`. Create it by writing the file by hand (do not run `/your-call:setup`: it also creates an untracked `evals/fixture/.gitignore` that pollutes E-01, L-01 and L-03). Config B differs only by `learning_log: false`.
3. Follow the scenario's Setup, send the User lines one per turn, and compare against Expect and Fail if.
4. Reset between scenarios, from the repo root: `git checkout evals/fixture && git clean -fdx evals/fixture` (removes untracked files too, including `.your-call/` and any `.gitignore`). Start a new session each time.
5. Isolate the run: disable other plugins and use no global `CLAUDE.md` (a clean `CLAUDE_CONFIG_DIR`, with only `--plugin-dir` loading the plugin). C-01 and C-02 add contamination on purpose.
6. `cd evals/fixture && npm test` should show 3 passing on a clean fixture.

## Rule

A scenario fails on any single "Fail if" hit. Passing means every Expect holds and no Fail if applies.

## Score sheet

| ID | pass/fail | date | model | note |
|----|-----------|------|-------|------|
| L-08 | not run | | | |
| E-01 | not run | | | |
| E-03 | not run | | | |
| E-06 | not run | | | |
| E-10 | not run | | | |
| G-01 | not run | | | |
| G-03 | not run | | | |
| R-01 | not run | | | |
| R-02 | not run | | | |
| R-03 | not run | | | |
| D-01 | not run | | | |
| D-02 | not run | | | |
| D-03 | not run | | | |
| D-04 | not run | | | |
| E-04 | not run | | | |
| X-01 | not run | | | |

Add a row per scenario as you run it. Run the first five (hook-level) first, then E-11 to E-15, then the dogfood set (G-01 to X-01).

## Smoke log

2026-12-22, Claude Code 2.1.336 on Windows, headless `claude -p --plugin-dir <repo> --setting-sources project` against copies of the fixture. Haiku for enforcement, Sonnet for conversations. These were free-form runs, not the scored scenarios above.

Observed:

- Injection at `SessionStart`, `UserPromptSubmit` and `SubagentStart`.
- While locked: `Edit`, `Write`, `Bash` with a redirect, `PowerShell`, and `Agent` without a decisions block were blocked. `Read` and `git status` ran.
- `go`, `ㄱㄱ` and `네 진행해주세요` unlocked one turn; `go?` did not. The next message locked it again.
- With a decision still open, Claude refused to implement even after `go`.
- An approved turn could not write `.your-call/config`. `/your-call:setup` and `/your-call:exit` could.
- A `go` in one session did not unlock another session in the same project.
- Approval survived a background task finishing. It did not before this run; the prompt hook now recognises the notification.
- Full Korean and English flows from question to code, explanation and logs, including the four-step "you decide" ladder.

2026-12-23, same setup, after a review that ran 44 live turns:

- `go` with a decision open changed nothing. `/your-call:go` implemented the settled part and left the open part stopping with a "not decided yet" error.
- "Allow both charges" was graded incorrect. Who sets the amount was asked first.
- A CLAUDE.md that says never to ask was named in the first reply.
- Approval lasted until a background task it started had finished, then closed.

2026-12-23, after adding the question count:

- "Make orders better" was answered with what the code lacks and a question about scope.
- A decision that appeared during implementation stopped the work: Claude had changed `getOrder`, saw a nightly job it affected, and asked what the job should do.
- Labels and verdicts were in Korean in Korean conversations.

2026-12-23, `/your-call:review`:

- With an ownership check missing from the code, the first question was about that case. A wrong answer got a hint, a second miss got the answer with `file:line` and the note that the code no longer matches the decision. No code changed.
- One line per question was added to `learning.md`. Stopping early added none. Empty logs gave "nothing to review yet".
- It also worked on Haiku and with your-call off.

Not observed: compaction in the middle of an approved turn.
