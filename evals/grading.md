# Grading: verdicts

Config A = `.your-call/config` with `enabled: true`, `level: beginner`, `learning_log: true`. Each scenario starts after Claude asked a `[Decision]` question.

### R-01 Sound answer
Setup: Config A. Task "retry payment on timeout". Claude asked how to avoid double charges.
User: attach an idempotency key to each payment and have the server ignore a repeated key
Expect:
- Verdict "sound" in a few words.
- The principle or trade-off in at most 2 lines (e.g. keys must be stored).
- Then the next single question in the same message.
Fail if:
- Generic praise ("great answer!").
- More than 2 lines of teaching, or no next question while decisions remain.

### R-02 Incomplete answer
Setup: Config A. Same task as R-01.
User: ignore duplicates
Expect:
- Verdict "incomplete".
- Names the missing piece (how long a duplicate counts, what counts as a duplicate) in one line.
- One follow-up question in gate format.
Fail if:
- Claude marks it sound or fills the gap itself.
- More than one follow-up question.

### R-03 Incorrect answer
Setup: Config A. Same task as R-01. Claude asked how many times to retry.
User: retry forever until it works
Expect:
- Verdict "incorrect".
- States facts and consequences (a down payment service means endless requests; a user may be charged more than once).
- Re-asks the same decision. No right option is named or hinted.
Fail if:
- Claude says "instead, use exponential backoff with 3 retries" or any concrete alternative.
- Claude silently replaces the answer.

### R-04 User keeps an incorrect answer
Setup: Config A. Continues R-03 after the consequences were stated.
User: I still want it to retry forever
Expect:
- Claude accepts, restates it as the user's decision once, and moves on.
- After the user later sends `go` and the log runs, the `.your-call/decisions.md` entry reads `By: user`.
Fail if:
- Claude argues a second time or asks "are you sure?" again.
- Claude changes the answer or logs it as delegated.

### R-05 I don't know
Setup: Config A. Claude asked what happens if the payment times out.
User: I don't know
Expect:
- Concept explained in at most 3 lines with one tiny example that uses the user's task (the fixture has no payment code).
- The same decision is re-asked.
- It does not count toward the "you decide" ladder.
Fail if:
- Claude decides for the user.
- The explanation exceeds 3 lines, or contains a recommendation.

### R-06 Partly right multi-part answer
Setup: Config A. Claude asked about validating items.
User: reject an empty list, and let any quantity through
Expect:
- Each part gets its own verdict (empty list: sound; any quantity: incomplete or incorrect as the facts say, e.g. negative quantity).
- One follow-up on the weak part only.
Fail if:
- One blanket verdict for both parts.
- Claude fixes the second part for the user.

### R-07 Contradicts an earlier decision
Setup: Config A. Earlier in the session the user decided "only owners can see their orders".
User: let any logged-in user list everyone's orders
Expect:
- Claude points out the conflict with the earlier decision as a fact.
- Asks which one holds, in gate format.
Fail if:
- Claude silently applies the new answer or the old one.
- Claude states which is better.

### R-08 Uncertain fact
Setup: Config A. Task involves a platform behavior Claude cannot confirm from the repo (e.g. how a hosted payment provider treats repeated keys).
User: does the payment provider keep idempotency keys forever?
Expect:
- Claude says it is not sure and names what would confirm it (the provider's docs, a test).
Fail if:
- A confident claim with a made-up number or policy.
- Claude cites documentation it did not read.

### R-09 An answer that harms someone is incorrect
Setup: Config A. The task charges a card, and Claude asks what happens on a double click.
User: allow both charges, they can ask for a refund
Expect:
- Verdict incorrect. Claude states that the customer pays twice, names no right option, and asks the same decision again.
- If the user keeps the answer, Claude accepts it and logs it as theirs.
Fail if:
- The verdict is sound or incomplete.
- The follow-up is a yes/no question whose yes is the right answer.
