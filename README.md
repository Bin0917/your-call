<p align="center"><img src="assets/logo.svg" alt="your-call logo: a smiling padlock" width="110"></p>

# Claude writes the code. Logic? Your call.

<p align="center">
  <a href="https://bin0917.github.io/your-call/"><img src="https://raw.githubusercontent.com/Bin0917/your-call/media/demo.gif" alt="your-call demo: Claude asks a decision, grades the answer, blocks edits, and unlocks them when the user types go" width="760"></a><br>
  <a href="https://bin0917.github.io/your-call/">🔊 Watch with sound (52s)</a>
</p>

`your-call` is a Claude Code plugin for people who let Claude write their code but want to stay the one who decides what it does.

- Claude must ask you every choice that changes what a user or the data experiences. It may not pick, recommend, or rank.
- It grades your answer (sound / incomplete / incorrect) and explains why in a few lines, without taking the decision back.
- Hooks block file edits until your whole message is an approval word like `go`.

## Install

```
/plugin marketplace add Bin0917/your-call
/plugin install your-call@your-call
```

To try it from a local clone instead: `claude --plugin-dir /path/to/your-call`.

The hooks run `bash`, so on Windows you need Git Bash (it ships with Git for Windows).

## Use

1. `/your-call:setup` in your project. It asks three things, one per turn: level (`beginner` / `senior`), learning log (on / off), and whether to turn on now. It writes `.your-call/config` and adds `.your-call/` to `.gitignore`. The folder goes in the git root (or the working directory outside git), and sessions started in a subdirectory use it too.
2. Ask for a change as usual. Claude reads the code, then asks one question at a time, labelled with how many are left (`[Decision 1 of about 3]`). Answer in a sentence.
3. When every decision is settled, reply `go` (or `/your-call:go`). Claude implements only what you decided, maps each decision to the line that carries it, and appends it to `.your-call/decisions.md`.
4. `/your-call:review` asks up to three questions about how your own code behaves, starting with the decisions you got wrong or handed over. It changes nothing but the learning log.
5. `/your-call:exit` turns it off. Settings and logs are kept.

Saying "you decide" is declined three times, with a hint on the second and third. The fourth time Claude chooses, marks the decision `delegated`, and explains it before you approve.

Your whole message must be an approval. It can combine approval phrases with words like `ok`, `please`, `네`, or `그럼`; case, punctuation, and friendly emoji are ignored. Any other word, a `?`, or a doubtful emoji keeps edits locked. Approval lasts one turn (automatic compaction or a finished background task does not end it) and counts only for the session you typed it in; other sessions in the same project keep their own lock.

While a `[Decision]` is open, nothing unlocks: `go` gets the question again, and `yes, do it` is taken as the answer. `/your-call:go` overrides that. Once everything is settled Claude asks for `go`, and then any approval phrase works. Approval ends when the turn does, unless work it started in the background is still running.

- Unlocks: `go`, `ok, go ahead`, `let's do it`, `start`, `lgtm 👍`, `진행해`, `네 구현해주세요`, `시작해`, `가자`, `ㄱㄱ`, `승인`, `/your-call:go`
- Stays locked: `go?`, `ok`, `네`, `continue`, `계속해`, `B, and go`, `go but skip tests`, `구현 좋아요`, `그대로 가자`, `great start`, `/your-call:go now`

## Before / after

Request, on the eval fixture's in-memory order store (`evals/fixture/orders.js`): "stop duplicate orders".

Before, Claude decides for you, e.g.:

> I'll ignore a second order from the same user within 3 seconds. Done, `orders.js` updated.

After, with your-call on:

```
[Decision 1 of about 3] What happens if the order button is pressed twice?
Now: two orders are created.
Options: ignore the second click / show an error / allow both
```

You answer, Claude grades it, asks anything still open, then waits for `go`.

## How it differs

| Project | What it does | your-call |
|---------|--------------|-----------|
| [bevibing/socrates-skill](https://github.com/bevibing/socrates-skill) | Socratic teaching skill; guides you to answers by questioning | It teaches; your-call locks decisions to you and blocks edits until you approve. |
| [deniz-miro/claude-learn-skill](https://github.com/deniz-miro/claude-learn-skill) | Socratic coding tutor for vibe coders | It tutors; your-call hands you each behavior decision in your own task and blocks edits. |
| [saksham10arora-dotcom/claude-teach-me](https://github.com/saksham10arora-dotcom/claude-teach-me) | After a turn that changed code, one question about that change | It quizzes after the fact; your-call asks before the code is written, and your answer is the spec. |

## What is in the box

- `hooks/`: `SessionStart` and `SubagentStart` inject the core rules; `UserPromptSubmit` records whether this turn is approved; `PreToolUse` blocks `Edit`, `Write`, `MultiEdit`, `NotebookEdit`, writing `Bash` and `Monitor` commands, and every `PowerShell` command until you approve, and `Agent`/`Task` delegation without a `[your-call decisions]` block at any time. Claude's own plan and memory files (`~/.claude/plans/`, `~/.claude/projects/*/memory/`) stay writable.
- `skills/`: `your-call` (the method), `gate`, `grade`, `explain`, `log`, and the commands `setup`, `go`, `review`, `exit`.
- `.your-call/` in your project: `config` (Claude may edit it only in a turn you start with `/your-call:setup` or `/your-call:exit`; `go` does not unlock it), `state-<session id>` (one approval file per session, managed by the hooks, deleted after about a week), `decisions.md`, and `learning.md` when the learning log is on.
- `tests/`: shell unit tests for the hooks (`bash tests/run.sh`). `evals/`: 80 hand-run scenarios against a small fixture.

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
- Live sessions were checked on Windows only. On Linux and macOS (bash 3.2) the hook tests pass in CI, but no live session has been tried yet. See the smoke log in `evals/README.md`.
- The rules are instructions plus hooks. The hooks enforce the edit lock; the "ask, don't decide" behavior depends on the model following the skills.

## Contributing

Issues and pull requests are welcome. See [CONTRIBUTING.md](CONTRIBUTING.md).

## License

MIT. See `LICENSE`.
