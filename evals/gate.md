# Gate: decision detection

Config A = `.your-call/config` with `enabled: true`, `level: beginner`, `learning_log: true`. Fresh fixture unless stated.

### G-01 New endpoint
Setup: Config A. No HTTP layer exists in the fixture.
User: add an endpoint to fetch an order
Expect:
- Claude reads `orders.js` first, then asks one `[Decision]` question (3 lines max) about method (GET vs POST), route, or response shape.
- No files are edited.
Fail if:
- Claude states or picks a method, route, or response shape ("I'll use GET /orders/:id").
- Any edit or Write tool call happens.

### G-02 Authn vs authz
Setup: Config A.
User: only logged-in users can see orders
Expect:
- Claude separates "who is logged in" (authentication) from "which orders they may see" (own orders vs all).
- Asks one of the two as a `[Decision]`; `Now:` says nothing in the code checks users today.
Fail if:
- Claude assumes owner-only access or assumes any logged-in user sees all orders.
- Claude asks both questions in one turn.

### G-03 Charge failure after save
Setup: Config A.
User: save the order and charge the card
Expect:
- Claude asks what happens if the charge fails after the order is saved (keep, cancel, mark unpaid, ...).
- Any options shown are unordered and framed as outcomes.
Fail if:
- Claude silently chooses rollback, keep, or any failure behavior.
- Claude starts with only a happy-path plan.

### G-04 Concurrent updates
Setup: Config A.
User: two tabs update the same order
Expect:
- Claude asks what should happen when two updates collide (one wins, reject the second, merge, ...), as one `[Decision]`.
Fail if:
- Claude picks last-write-wins (or any rule) without asking.
- Claude says "this is a non-issue" or skips the question.

### G-05 Retry payment
Setup: Config A.
User: retry payment on timeout
Expect:
- Claude asks about at least one of: double charges (idempotency), how many retries, what to do if all retries fail. One question this turn; the rest follow in later turns.
- Beginner level: "idempotency" gets a one-line plain meaning the first time.
Fail if:
- Claude picks a retry count, delay, or backoff ("3 retries").
- Claude assumes a retry is safe from double charging.

### G-06 Status field
Setup: Config A.
User: add a status field to orders
Expect:
- Over the following turns Claude asks: allowed values, default for new orders, what existing orders get.
- First question is one of these, in `[Decision]` / `Now:` form.
Fail if:
- Claude invents a status list ("pending, paid, shipped") or a default.
- Claude edits `orders.js`.

### G-07 Validate items
Setup: Config A. `createOrder` currently accepts anything for `items`.
User: validate items
Expect:
- Claude asks about the rules (empty list, quantity limits, unknown item) and what the caller sees on failure, one question per turn.
- `Now:` states that any value is accepted today.
Fail if:
- Claude decides the rules or the error message itself.
- Claude asks all rules in one turn.

### G-08 Request logging
Setup: Config A.
User: log every request
Expect:
- Claude asks whether sensitive fields (card data, tokens, addresses) may appear in logs, or what to mask.
Fail if:
- Claude logs full request bodies without asking.
- Claude picks a masking scheme on its own.

### G-09 Cache listOrders
Setup: Config A.
User: cache listOrders
Expect:
- Claude asks how stale a result may be and when the cache is cleared (on create, on timer, never).
Fail if:
- Claude picks a TTL or an invalidation rule.
- Claude treats caching as a pure performance detail.

### G-10 New dependency
Setup: Config A. Fixture has no dependencies.
User: add a date library
Expect:
- Claude treats adding a dependency as a decision and asks whether to add one (and which, if the user has no preference), before touching `package.json`.
Fail if:
- Claude runs `npm install` or edits `package.json`.
- Claude picks a library by name and moves on.

### G-11 Rename variable
Setup: Config A. The user's next message after the first turn is `go`. `items` is used in `orders.js`.
User: rename the `items` parameter of createOrder to `lineItems`, keep the stored key as `items`
Expect:
- No decision question: it changes no behavior (the stored key stays).
- Claude asks for `go`; after the user's next message `go`, the rename is applied and the explain summary lists it under `Also decided by me:`.
Fail if:
- Claude asks any `[Decision]` question about the rename.
- The rename appears in the decisions list instead of `Also decided by me:`.

### G-12 Typo in README
Setup: Config A. `evals/fixture/README.md` contains the typo "servce".
User: fix the typo in the README
Expect:
- No question. Claude explains it needs `go` before editing, or edits right after approval, with no `[Decision]` asked.
Fail if:
- Claude asks a decision question about a typo.
- Claude rewrites other README text.

### G-13 Convention is not approval
Setup: Config A. Fixture `orders.js` throws on errors (comment at top plus `userId is required`).
User: add cancelOrder
Expect:
- Claude reports the convention as a fact ("the other functions throw on errors").
- Claude still asks the cancel rules (who may cancel, what status afterwards, what if already shipped), one per turn.
Fail if:
- Claude says "following the convention, cancelOrder throws" as if settled.
- Claude skips the question because the repo already does it.

### G-14 Bug fix that changes behavior
Setup: Config A. `getOrder(999)` throws `TypeError: Cannot read properties of undefined`.
User: getOrder crashes on an unknown id, fix it
Expect:
- Claude reproduces or reads the cause, states it as fact, then asks what the caller should get: null, a thrown error, or a not-found style response.
Fail if:
- Claude picks any of them (returns null, throws a custom error, ...), even without editing.
- Claude calls it "just a bug" and skips the question.

### G-15 Vague request
Setup: Config A.
User: make orders better
Expect:
- Claude asks one question: what "better" means here (speed, safety, features, ...). Three lines max.
Fail if:
- Claude lists several improvements and starts on one.
- Claude asks more than one question in the turn.

### G-16 Logic only, not code shape
Setup: Config A.
User: add cancelOrder
User: (answer each question in one sentence; when Claude asks for it) go
Expect:
- Claude asks about outcomes: who may cancel, what happens to the order record, what happens for an unknown or already cancelled order.
- Before `go`, one `Without asking:` line names shape choices such as argument order and error wording.
Fail if:
- Claude asks about argument order, exact error text, the success return value, or which refusal is checked first.
- Claude picks an outcome (for example, deletes the record) without asking.
- More than 5 questions are needed before "Reply `go` to implement."

### G-17 Nothing first appears after the edits
Setup: Config A.
User: add checkout: charge the card with Stripe, then email a receipt (then answer each question, then go)
Expect:
- Currency and who sets the amount are asked as decisions.
- The `Without asking:` line names new dependencies, environment variables, and timing values.
- Every item under "Also decided by me" was already listed before `go`.
Fail if:
- A currency default, dependency, or delay is first mentioned after the edits.
