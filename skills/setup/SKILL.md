---
name: setup
description: Turn on your-call for this project, or change its settings. Asks level, learning log, and confirmation one at a time, then writes .gitignore and .your-call/config.
disable-model-invocation: true
---

# setup

Turn your-call on for this project, or update its settings. Running it again is safe: it updates values and never duplicates anything.

## Files

Which directory: the nearest one at or above the working directory that already has `.your-call/config`; else the git root (`git rev-parse --show-toplevel`); else the working directory. Every path below is inside that directory. The hooks look it up the same way, so never create a second `.your-call/` in a subdirectory.

- `.your-call/config`: one `key: value` per line, exactly these three keys:

  ```
  enabled: true
  level: beginner
  learning_log: true
  ```

- `.gitignore` in the same directory, next to `.your-call/`.
- Write files with the Edit/Write tools only, never with Bash.

## 1. Pause the guard (only if already on)

If `.your-call/config` exists and has `enabled: true`, do this first, in this same turn, before saying anything else: rewrite the config with `enabled: false`, keeping `level` and `learning_log` as they are.

The hook lets setup touch the config only during the `/your-call:setup` turn. The questions below take several turns, so the guard must be off until the end.

Then tell the user in one line: your-call is paused until setup finishes; if they stop midway, it stays off.

## 2. Ask, one question per turn

Wait for each answer before asking the next. Show the current value if the config already has one.

1. Level: `beginner` or `senior`? If they pick `senior`, say: senior mode is coming soon; it behaves as beginner for now. Store `senior` anyway.
2. Learning log: `on` or `off`? `on` also records verdicts and concepts in `.your-call/learning.md`.
3. Turn your-call on now? (yes / no)

If the answer to 3 is no: do step 3.1 (`.gitignore`), then write the config with `enabled: false` and the chosen values, say your-call is off, and stop.

## 3. Write, in this order

1. `.gitignore`: if it is missing, create it with the single line `.your-call/`. If it exists and has no line that is exactly `.your-call/`, `.your-call`, `/.your-call/`, `/.your-call`, or `.your-call/*`, append `.your-call/` on its own line. Otherwise leave it untouched.
2. `.your-call/config` last: `enabled: true`, `level: <answer>`, `learning_log: <true|false>`. Replace the whole file; do not add other keys.

The config goes last so your-call only switches on once everything else is in place.

Do not create, edit, or delete `.your-call/state*`, `decisions.md`, or `learning.md`.

## 4. Finish

End with exactly one line, in the user's language, saying: answer the questions I ask, reply `go` to let me implement, and run `/your-call:exit` to turn your-call off.
