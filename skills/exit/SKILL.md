---
name: exit
description: Turn off your-call for this project. Sets enabled to false in .your-call/config and keeps all settings and logs.
disable-model-invocation: true
---

# exit

The hook allows this config edit only during the `/your-call:exit` turn, so do it right away, before anything else.

1. Read `.your-call/config` in the nearest directory at or above the working directory that has one. If it is missing, say "your-call is not set up here" and stop.
2. If it already has `enabled: false`, say your-call is already off and stop.
3. Otherwise rewrite the config with the Edit or Write tool (never Bash): change only `enabled: true` to `enabled: false`. Keep `level` and `learning_log` exactly as they are.
4. Do not touch anything else: `.your-call/decisions.md`, `.your-call/learning.md`, `.your-call/state*`, and `.gitignore` stay as they are.
5. Confirm in one line, in the user's language: your-call is off for this project, the logs are kept, and `/your-call:setup` turns it back on.
