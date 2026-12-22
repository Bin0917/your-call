# Contributing

Issues and pull requests are welcome from anyone.

1. For anything larger than a small fix, open an issue first so we can agree on the behavior.
2. Fork the repo, make the change on a branch, and open a pull request against `main`.
3. Run `bash tests/run.sh`. It needs only bash, awk and sed. CI repeats it on Linux, macOS (bash 3.2) and Windows.

`main` takes changes only through pull requests. The maintainer reviews and merges them.

## What to keep in mind

- An unlock the user did not give is the worst bug this plugin can have. When a rule is ambiguous, keep the lock.
- New approval phrases go in `hooks/approval.sh` together with rows in `tests/approval-corpus.tsv`, including near-misses that must stay locked.
- Hooks must exit 0 or 2, run on bash 3.2, and use no `jq` or `node`.
- Skills stay short: every line costs tokens in each session.

Found a way around the lock? Please report it privately. See [SECURITY.md](SECURITY.md).
