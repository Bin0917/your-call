---
name: lock
description: Return to your-call mode now, after an unlock. Ask each behavior decision again and wait for go.
disable-model-invocation: true
---

# lock

The user ran `/your-call:lock`. your-call mode is on again, starting now.

- The hook has re-locked edits. From here, follow the `your-call` skill: find the behavior decisions, ask them one at a time (gate), grade each answer, and wait for the user to reply `go` before editing.
- lock is the default. It matters only to end an `/your-call:unlock` early, so the rest of the work goes through the questions again.
- This does not turn your-call off. `/your-call:exit` does that, and it stays off for every session until `/your-call:setup`.

Confirm in one line, in the user's language: your-call mode is back on, and you will ask before changing anything.
