<p align="center">English | <a href="README.ko.md">한국어</a></p>

<p align="center"><img src="assets/logo.svg" alt="your-call logo: a smiling padlock" width="110"></p>

# Claude writes the code. Logic? Your call.

A Claude Code plugin for learning while you build: Claude asks, you decide how your app behaves, and no file changes until you say `go`.

<p align="center">
  <a href="https://bin0917.github.io/your-call/"><img src="https://raw.githubusercontent.com/Bin0917/your-call/media/demo.gif" alt="your-call demo: Claude asks a decision, grades the answer, blocks edits, and unlocks them when the user types go" width="760"></a><br>
  <a href="https://bin0917.github.io/your-call/">🔊 Watch with sound (52s)</a>
</p>

## What it feels like

> **You:** Let people pay when they place an order.
>
> **Claude:** `[Decision 1 of about 3]` What happens if the order button is pressed twice?<br>
> Now: two orders are created.
>
> **You:** Just charge both.
>
> **Claude:** **Incorrect.** Someone who double-clicks by accident pays twice for one order.<br>
> `[Decision 1 of about 3]` What happens if the order button is pressed twice?
>
> **You:** Ignore the second click.
>
> **Claude:** **Sound.** One click or five, the customer pays once. This is called *idempotency*.

A few questions later, everything is decided:

> **Claude:** Reply `go` to implement.
>
> **You:** go

Then Claude writes the code and shows you which line carries each of your decisions.

You don't need to know the syntax. You only answer questions about what should happen. Claude won't recommend an answer; it tells you what each one leads to.

## Install

In Claude Code, run these one at a time:

```
/plugin marketplace add Bin0917/your-call
```

```
/plugin install your-call@your-call
```

On Windows you also need [Git for Windows](https://gitforwindows.org/), because the plugin runs on Git Bash.

## How to use it

1. **Turn it on.** Run `/your-call:setup` in your project and answer three short questions.
2. **Ask for something**, the way you always do: "add a cancel button to orders".
3. **Answer the questions.** One at a time, one sentence is enough. If you don't know, say "I don't know" and Claude explains the idea, then asks again.
4. **Reply `go`.** Claude builds what you decided, and nothing else.
5. **Review later.** `/your-call:review` asks you up to three questions about how your own code behaves, starting with the ones you got wrong.

| Command | What it does |
|---------|--------------|
| `/your-call:setup` | Turn it on, or change settings |
| `/your-call:go` | Approve, even if a question is still open |
| `/your-call:unlock` | Skip the questions for one task, then it re-locks |
| `/your-call:lock` | Return to asking, after an unlock |
| `/your-call:review` | A short quiz on your own decisions |
| `/your-call:exit` | Turn it off. Your settings and logs stay. |

## The approval rule

**Files stay locked until you send `go` on its own.**

| You send | What happens |
|----------|--------------|
| `go` | 🔓 Unlocked, once every question is answered |
| `let's do it`, `go ahead` | 🔓 Unlocked, once Claude has asked for `go` |
| `ok`, `go?` | 🔒 Still locked. That could mean anything. |
| `go but skip the tests` | 🔒 Still locked. Say the change first, then send `go`. |
| `go` while a question is open | 🔒 Still locked. Claude asks the question again. |
| `go` when Claude asked nothing | 🔒 Still locked. Claude starts asking instead. |

One `go` is good for one turn. The next change starts locked again.

"You decide" doesn't work right away either. Claude hands the question back three times before it chooses for you.

In a hurry? `/your-call:unlock` lets Claude just do the next task with no questions; it locks itself again when the task is done, and `/your-call:lock` switches back right away.

## Feedback welcome

Too many questions? An explanation that made no sense? Locked when it shouldn't be? [Open an issue](https://github.com/Bin0917/your-call/issues/new/choose). One sentence is enough, in English or Korean, and beginner feedback is the most useful kind.

Want to change something yourself? See [CONTRIBUTING.md](CONTRIBUTING.md).

## More

- [Details](docs/details.md): exact approval rules, files it creates, what the hooks do, similar projects
- [Known limits](docs/details.md#known-limits): what the lock does not catch
- [Security](SECURITY.md)

MIT licensed. See [LICENSE](LICENSE).
