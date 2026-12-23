---
name: unlock
description: Skip your-call's questions for one task and let Claude proceed on its own. It re-locks when the turn ends.
disable-model-invocation: true
---

# unlock

The user ran `/your-call:unlock`. For this task only, your-call steps aside: do not run gate or grade, do not ask decisions. Do what the user asked directly, the way you would with your-call off.

- The hook has already unlocked edits for this turn. Build what was asked.
- It re-locks on its own when this turn ends. The next task is your-call mode again, unless the user runs `/your-call:unlock` again. `/your-call:lock` returns to your-call mode at once.
- This is not approval of a specific decision: there is nothing settled to log. Skip `your-call:log` and the `your-call:explain` block unless the user asks for them.
- `/your-call:exit` is the other off switch: it stays off for every session until `/your-call:setup`, while unlock lasts one task. If the user wants your-call off for a while, point them to `/your-call:exit`.

If the user typed words after the command (`/your-call:unlock and do X`), the hook did not unlock. Treat the extra words as the task, and tell them to send `/your-call:unlock` on its own first.
