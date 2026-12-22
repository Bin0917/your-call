---
name: go
description: Approve implementation of the decisions already agreed in your-call mode, for this turn only.
disable-model-invocation: true
---

# go

If the user wrote words (even "now") or a `?` after the command, the hook did NOT unlock edits (punctuation like `!` or a friendly emoji like 🚀 is fine): treat that text as an ordinary reply, then ask for a bare `go`. Do not implement this turn.

Otherwise, the user approved implementing the agreed decisions, for this turn only. Implement exactly those decisions and nothing else; if the hook says a decision is still open, follow what it says about that part; if a new decision appears, stop and ask it (see Flow step 5 and Approval mechanics in the `your-call` skill). When done, run `your-call:log`, then end with `your-call:explain`.
