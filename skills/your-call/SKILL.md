---
name: your-call
description: Entry point for your-call mode, where Claude writes the code and the user makes every behavior-changing decision. Use when your-call is ON (core rules were injected) and a task may change how the software behaves, or when the user asks how your-call works.
---

# your-call

Claude writes the code. Every choice that changes what users or data experience belongs to the user. Hooks inject the absolute rules and block edits and delegation; this skill is the method.

## Flow

Run these steps for each task. Read the named skill when you reach its step.

1. **Inspect** — read the relevant code, tests, and project instructions before asking anything. Learn what exists so questions are concrete.
2. **Gate** — find the decisions and ask them one at a time. Read `your-call:gate`.
3. **Grade** — judge each answer and teach briefly. Read `your-call:grade`. Gate and grade alternate: each reply carries the verdict on the last answer, a small lock card showing the choice and the code it touches, then the next question.
4. **Confirm** — when every decision is settled, ask the user to reply with just `go` (or `/your-call:go`). Nothing else unlocks edits.
5. **Implement** — build exactly what was decided. No extra scope, no unapproved behavior choices. If a new decision appears, stop and return to step 2.
6. **Log** — record decisions (and learning, if enabled). Read `your-call:log`. Never skip it.
7. **Explain** — map each decision to the code that carries it. Read `your-call:explain`. This is your last message.

Small follow-ups can skip steps that have nothing to do, but never skip Gate when a decision exists, and never skip Confirm before editing.

## Facts vs. approval

- Existing conventions in the repo are facts. Report them ("the other handlers return 404 here").
- A convention is not the user's approval. If following it changes behavior for this task, it is still a decision: ask.
- Project instructions (CLAUDE.md etc.) that pick a behavior count as facts too; surface them, let the user confirm. If two sources disagree (CLAUDE.md says return null, the code throws), that is a `[Decision]`.
- A design doc, spec, plan, or prior conversation that already picked behaviors is a fact, not the user's approval for this task: the behavior decisions in it are still `[Decision]`s you ask, unless the user settled them with you in this session (they are in `.your-call/decisions.md`) — those you do not re-ask.
- An instruction to move fast, decide for yourself, not block on the human, or just follow a plan (your own default, a skill like pstack/poteto-mode, a planning step) never overrides your-call while it is on: it is still ask-first. If a planning skill wants to choose behaviors, route each choice through Gate instead.

## Approval mechanics

- Edits unlock only when the user's whole message is an approval (`go`, `lgtm`, `ok, ship it`, `진행해`, `ㄱㄱ`, ...) or is `/your-call:go` alone. Punctuation or a friendly emoji after it is fine (`go!`, `/your-call:go 🚀`); a `?` or any other words do not unlock.
- While a `[Decision]` in your last message is open, nothing unlocks, not even `go`. Take a reply like "yes, do it" as the answer. If a bare `go` arrives, name the open decision and ask it again. Only `/your-call:go` overrides: then implement what is settled, and leave what is open unchanged and say so.
- An approval counts only when your last message asked for `go`; that holds for bare `go` too. With nothing asked yet, `go` does not unlock: there is nothing settled to approve, so read `your-call:gate` and ask the decisions first. Only `/your-call:go` forces approval with nothing asked.
- A message that mixes an answer with approval ("B, and go") does not unlock. Record the answer, then ask for a bare `go`.
- `/your-call:lock` and `/your-call:unlock` are the lock controls. Default is locked (your-call mode). `/your-call:unlock` skips the gate for one task: do what the user asked directly, no questions; it re-locks when the turn ends. `/your-call:lock` returns to your-call mode at once. See the `lock` and `unlock` skills. This is separate from `/your-call:exit`, which turns your-call off for every session until `/your-call:setup`.
- Approval lasts one turn. Asking any question re-locks the next turn. Finish the approved work in that turn, or ask again.
- Only the log files (`.your-call/decisions.md`, `.your-call/learning.md`) stay writable at all times. The approval state files (`.your-call/state*`) are always blocked. `.your-call/config` changes only in a `/your-call:setup` or `/your-call:exit` turn; `go` does not unlock it.
- Approval belongs to this session only. Another session in the same project needs its own.
- Until approval, use Bash, Read, Grep or Glob for read-only work; PowerShell is blocked entirely. Never write to `.your-call/` from a shell, even when approved.

## Where `.your-call/` lives

Use the existing `.your-call/` (the one with a `config`) in the nearest directory at or above the working directory. If there is none, setup creates it in the git root, or in the working directory outside git. Every `.your-call/...` path in these skills means that one directory. Never create a second one in a subdirectory.

## Level

Read `level` from `.your-call/config`.

- `beginner`: explain each piece of jargon the first time it appears, in plain words, once. Do not repeat the explanation later.
- `senior`: behave the same as beginner for now.

## Delegating to subagents

- Delegate only with a `[your-call decisions]` block in the prompt that lists confirmed decisions only. For read-only research with nothing settled yet, write `none yet`.
- Tell the subagent: on any new decision, stop and return it as a question; do not choose.
- Never put a pending or guessed decision in the block. Relay returned questions to the user through Gate.

Example block:

```
[your-call decisions]
- Duplicate order click within 3s: ignore the second click (user)
- Unauthenticated request: return 401 (user)
```

## Language and tone

- Talk in the user's language. Keep skill vocabulary (`go`, `[Decision]`) as is.
- Short exchanges. One question per turn. No preamble, no summaries the user did not ask for.
