# your-call in detail

English | [한국어](details.ko.md)

Everything the [README](../README.md) leaves out. You do not need this page to start.

- [Settings and files](#settings-and-files)
- [Approval, precisely](#approval-precisely)
- [lock and unlock](#lock-and-unlock)
- ["You decide"](#you-decide)
- [What is in the box](#what-is-in-the-box)
- [Known limits](#known-limits)
- [How it differs from similar projects](#how-it-differs-from-similar-projects)

## Settings and files

`/your-call:setup` asks three things, one per turn: level (`beginner` / `senior`), learning log (on / off), and whether to turn on now. It writes `.your-call/config` and adds `.your-call/` to `.gitignore`. The folder goes in the git root (or the working directory outside git), and sessions started in a subdirectory use it too.

`.your-call/` in your project holds:

- `config`: your settings. Claude may edit it only in a turn you start with `/your-call:setup` or `/your-call:exit`; `go` does not unlock it.
- `decisions.md`: every decision, who made it, and the line of code that carries it.
- `learning.md`: how your answers were graded and which concept each one touched. Only when the learning log is on.
- `state-<session id>`: one approval file per session, managed by the hooks, deleted after about a week.

To try the plugin from a local clone: `claude --plugin-dir /path/to/your-call`.

## Approval, precisely

Your whole message must be an approval. It can combine approval phrases with words like `ok`, `please`, `네`, or `그럼`; case, punctuation, and friendly emoji are ignored. Any other word, a `?`, or a doubtful emoji keeps edits locked. Approval counts only for the session you typed it in; other sessions in the same project keep their own lock.

- Unlocks: `go`, `ok, go ahead`, `let's do it`, `start`, `lgtm 👍`, `진행해`, `네 구현해주세요`, `시작해`, `가자`, `ㄱㄱ`, `승인`, `/your-call:go`
- Stays locked: `go?`, `ok`, `네`, `continue`, `계속해`, `B, and go`, `go but skip tests`, `구현 좋아요`, `그대로 가자`, `great start`, `/your-call:go now`

While a `[Decision]` is open, nothing unlocks: `go` gets the question again, and `yes, do it` is taken as the answer. `/your-call:go` overrides that. Once everything is settled Claude asks for `go`, and then any approval phrase works.

An approval only counts against a question. If Claude has not asked anything, even a bare `go` does not unlock — Claude starts asking the decisions instead. `/your-call:go` forces approval even then.

## lock and unlock

your-call is locked by default: that is the mode where Claude asks each decision. Two commands move between locked and open:

- `/your-call:unlock` — skip the questions for one task. Claude does what you asked directly, the way it would with your-call off. It re-locks on its own when the turn ends, so the next task asks again.
- `/your-call:lock` — return to asking right away, without waiting for a task to finish.

This is not the same as `/your-call:exit`, which turns your-call off for every session until `/your-call:setup`. `unlock` is one task; `exit` is until you turn it back on.

Approval ends when the turn does, unless work it started in the background is still running. Automatic compaction or a finished background task does not end it.

## "You decide"

Saying "you decide" is declined three times, with a hint on the second and third. The fourth time Claude chooses, marks the decision `delegated`, and explains it before you approve.

## What is in the box

- `hooks/`: `SessionStart` and `SubagentStart` inject the core rules; `UserPromptSubmit` records whether this turn is approved; `PreToolUse` blocks `Edit`, `Write`, `MultiEdit`, `NotebookEdit`, writing `Bash` and `Monitor` commands, and every `PowerShell` command until you approve, and `Agent`/`Task` delegation without a `[your-call decisions]` block at any time. Claude's own plan and memory files (`~/.claude/plans/`, `~/.claude/projects/*/memory/`) stay writable.
- `skills/`: `your-call` (the method), `gate`, `grade`, `explain`, `log`, and the commands `setup`, `go`, `unlock`, `lock`, `review`, `exit`.
- `tests/`: shell unit tests for the hooks (`bash tests/run.sh`).
- `evals/`: 90 hand-run scenarios against a small fixture.

## Known limits

- Bash write detection is a heuristic. Interpreter one-liners (`python -c ...`, or `powershell -c ...` run from Bash) and `npm run <script>` are not caught. Plain searches and reads (`rg`, `grep`, `git log`) pass whatever they search for, but an unusual read-only command that contains `>` or a word like `rm` can be blocked by mistake (`awk '$1 > 3'`); that fails safe.
- MCP tools (`mcp__*`) that write files are not guarded.
- Git commands that leave your files alone (`git add`, `git push`, `git tag`, `git config`) are not blocked while locked.
- Any directory named `.your-call` counts as the your-call folder, not only the one at the project root, so files in it other than `state*` and `config` can be edited via Edit/Write without approval.
- Shell commands that name `.your-call` and look like a write are blocked even in an approved turn, using the same heuristic, so `python -c` can still change the config or approval files. A command that hides the name (a variable, a wildcard) or never mentions it is not caught either: in an approved turn `git clean -fdx` deletes `.your-call/`, which turns the plugin off for the project.
- Some reads are blocked by mistake because they name `.your-call` next to a write word, such as `npm ci && cat .your-call/decisions.md`, or a commit message that mentions `.your-call`.
- Approval must be the whole message. "B, and go" records the answer but does not unlock; reply `go` or `/your-call:go` alone. The detector knows a fixed set of phrases, so typos (`진헹해`) and unusual wording stay locked; just send `go`.
- To tell an answer from an approval, the hook looks for a `[Decision]` label and a request for `go` in Claude's last message. If Claude asks without the label and mentions `go` in the same message, `yes, do it` still unlocks that turn. If it quotes the label with nothing open, `go` stays locked until you send `/your-call:go` or Claude asks again.
- A background task that never ends (a dev server) keeps the approval alive until your next message.
- `senior` level behaves like `beginner` for now.
- Live sessions were checked on Windows only. On Linux and macOS (bash 3.2) the hook tests pass in CI, but no live session has been tried yet. See the smoke log in [`evals/README.md`](../evals/README.md).
- The rules are instructions plus hooks. The hooks enforce the edit lock; the "ask, don't decide" behavior depends on the model following the skills.

## How it differs from similar projects

| Project | What it does | your-call |
|---------|--------------|-----------|
| [bevibing/socrates-skill](https://github.com/bevibing/socrates-skill) | Socratic teaching skill; guides you to answers by questioning | It teaches; your-call locks decisions to you and blocks edits until you approve. |
| [deniz-miro/claude-learn-skill](https://github.com/deniz-miro/claude-learn-skill) | Socratic coding tutor for vibe coders | It tutors; your-call hands you each behavior decision in your own task and blocks edits. |
| [saksham10arora-dotcom/claude-teach-me](https://github.com/saksham10arora-dotcom/claude-teach-me) | After a turn that changed code, one question about that change | It quizzes after the fact; your-call asks before the code is written, and your answer is the spec. |
