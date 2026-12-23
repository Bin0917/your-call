# shellcheck shell=bash
. "$ROOT/hooks/lib.sh" 2>/dev/null || true

REMINDER='your-call is ON: never decide behavior yourself; ask, don'"'"'t recommend; follow the your-call skill. Edits are blocked until the user replies "go".'
APPROVAL='your-call: the user approved implementation for THIS turn only. Implement only the agreed decisions, then record them with your-call:log and end with the your-call:explain block.'

on() { mkdir -p "$CLAUDE_PROJECT_DIR/.your-call"; printf 'enabled: true\n' > "$CLAUDE_PROJECT_DIR/.your-call/config"; }
ss() { printf '{"hook_event_name":"SessionStart"}' | bash "$ROOT/hooks/inject.sh" session-start; }
pr() { printf '{"prompt":"%s"}' "$1" | bash "$ROOT/hooks/inject.sh" prompt; }

test_ss_disabled_silent() { assert_eq "" "$(ss)" "stdout"; assert_file_absent .your-call/state; }
test_ss_enabled_prints_core() { on; assert_eq "$(cat "$ROOT/hooks/core.md")" "$(ss)" "core"; }
test_ss_resets_state() { on; yc_state_set true; ss >/dev/null; assert_eq false "$(yc_state_get)" "state"; }

test_prompt_disabled_silent() { assert_eq "" "$(pr go)" "stdout"; assert_file_absent .your-call/state; }
test_prompt_reminder() { on; assert_eq "$REMINDER" "$(pr 'what does this do')" "out"; assert_eq false "$(yc_state_get)" "state"; }
test_prompt_approval() {
  on; stp A "$ASK"
  local out; out="$(printf '{"session_id":"A","prompt":"go"}' | bash "$ROOT/hooks/inject.sh" prompt)"
  assert_eq "$REMINDER"$'\n'"$APPROVAL" "$out" "out"; assert_eq true "$(appr A)" "state"
}
test_prompt_relock() { on; yc_state_set true; pr 'B로 할게' >/dev/null; assert_eq false "$(yc_state_get)" "state"; }
test_prompt_bad_stdin() {
  on; yc_state_set true
  local out; out="$(printf 'not json' | bash "$ROOT/hooks/inject.sh" prompt)"; assert_eq 0 "$?" "exit"
  assert_eq "$REMINDER" "$out" "out"; assert_eq false "$(yc_state_get)" "state"
}
test_prompt_empty_stdin() {
  on; yc_state_set true
  printf '' | bash "$ROOT/hooks/inject.sh" prompt >/dev/null; assert_eq 0 "$?" "exit"
  assert_eq false "$(yc_state_get)" "state"
}
test_prompt_multiline_json() {
  on; stp x "$ASK"; printf '{"session_id":"x","prompt":"go\\n"}' | bash "$ROOT/hooks/inject.sh" prompt >/dev/null
  assert_eq true "$(appr x)" "go with trailing newline"
}
test_unknown_mode_silent() { on; assert_eq "" "$(echo '{}' | bash "$ROOT/hooks/inject.sh" bogus)" "out"; }

test_core_is_short() { [ "$(wc -l < "$ROOT/hooks/core.md")" -le 12 ] || fail "core.md > 12 lines"; }
test_core_has_precedence() { case "$(head -n1 "$ROOT/hooks/core.md" | tr A-Z a-z)" in *override*) ;; *) fail "line 1 lacks override";; esac; }

test_prompt_config_ok_on_exit_setup() {
  on
  pr "/your-call:exit" >/dev/null
  assert_eq false "$(yc_state_get)" "approved false"; assert_eq true "$(yc_state_key config_ok)" "exit"
  yc_state_set true; pr "/your-call:setup now" >/dev/null
  assert_eq false "$(yc_state_get)" "approved false 2"; assert_eq true "$(yc_state_key config_ok)" "setup"
  pr "  /Your-Call:Exit" >/dev/null; assert_eq true "$(yc_state_key config_ok)" "case/space"
}
test_prompt_config_ok_not_for_others() {
  on
  stp A "$ASK"; spr A go; assert_eq true "$(appr A)" "go approves"; assert_eq false "$(YC_SID=A; yc_state_key config_ok)" "go"
  pr "/your-call:setups" >/dev/null; assert_eq false "$(yc_state_key config_ok)" "lookalike"
  pr "please run /your-call:exit" >/dev/null; assert_eq false "$(yc_state_key config_ok)" "embedded"
  pr "hello" >/dev/null; assert_eq false "$(yc_state_key config_ok)" "plain"
}

sa() { printf '{"hook_event_name":"SubagentStart"}' | bash "$ROOT/hooks/inject.sh" subagent; }
test_sa_disabled_silent() { assert_eq "" "$(sa)" "stdout"; assert_file_absent .your-call/state; }
test_sa_enabled_json() {
  on; local out first; out="$(sa)"; first="$(head -1 "$ROOT/hooks/core.md")"; first="${first//\"/\\\"}"
  case "$out" in '{"hookSpecificOutput":{"hookEventName":"SubagentStart","additionalContext":"'*'"}}') ;; *) fail "shape: $out" ;; esac
  case "$out" in *"$first"*) ;; *) fail "first core line missing" ;; esac
  case "$out" in *$'\n'*$'\n'*) fail "raw newlines in JSON" ;; esac
}
test_sa_state_untouched() { on; yc_state_set true; sa >/dev/null; assert_eq true "$(yc_state_get)" "state"; }

# --- per-session state ---
sst() { printf '{"session_id":"%s","source":"%s"}' "$1" "$2" | bash "$ROOT/hooks/inject.sh" session-start >/dev/null; }
spr() { printf '{"session_id":"%s","prompt":"%s"}' "$1" "$2" | bash "$ROOT/hooks/inject.sh" prompt >/dev/null; }
appr() { local YC_SID="$1"; yc_state_get; }
test_session_approval_is_isolated() {
  on; stp A "$ASK"; spr A go
  assert_eq true "$(appr A)" "A"; assert_eq false "$(appr B)" "B"; assert_file_absent .your-call/state
  spr B hello; assert_eq true "$(appr A)" "B's prompt leaves A alone"
  sst B startup; assert_eq true "$(appr A)" "B's start leaves A alone"
  spr A hello; assert_eq false "$(appr A)" "A relocks"
}
test_session_id_sanitized() { on; stp '../../x/y' "$ASK"; spr '../../x/y' go; assert_eq true "$(appr xy)" "sanitized name"; }
test_session_id_in_prompt_text() {
  on; printf '%s' '{"prompt":"\"session_id\":\"B\"","session_id":"A"}' | bash "$ROOT/hooks/inject.sh" prompt >/dev/null
  assert_file_absent .your-call/state-B; [ -f .your-call/state-A ] || fail "state-A missing"
}
test_prompt_without_session_locks_all() { on; spr A /your-call:go; printf garbage | bash "$ROOT/hooks/inject.sh" prompt >/dev/null; assert_eq false "$(appr A)" "A"; }
test_ss_compact_keeps_state() {
  on; spr A /your-call:go; sst A compact; assert_eq true "$(appr A)" "compact keeps"
  sst B compact; assert_eq false "$(appr B)" "compact never grants"
  local s
  for s in startup resume clear compacted ''; do spr A /your-call:go; sst A "$s"; assert_eq false "$(appr A)" "source [$s] resets"; done
  spr A /your-call:go; printf '{"session_id":"A"}' | bash "$ROOT/hooks/inject.sh" session-start >/dev/null; assert_eq false "$(appr A)" "no source"
  spr A /your-call:go; printf '{"session_id":"A","x":"\\"source\\":\\"compact\\"","source":"compact' | bash "$ROOT/hooks/inject.sh" session-start >/dev/null; assert_eq false "$(appr A)" "truncated source"
  assert_contains "$(printf '{"session_id":"A","source":"compact"}' | bash "$ROOT/hooks/inject.sh" session-start)" "OVERRIDES" "core still printed"
}
test_ss_deletes_old_session_files() {
  on; spr old /your-call:go; spr new /your-call:go; echo x > .your-call/decisions.md
  touch -t 202001010000 .your-call/state-old .your-call/decisions.md .your-call/config
  sst A startup
  assert_file_absent .your-call/state-old
  [ -f .your-call/state-new ] && [ -f .your-call/decisions.md ] && [ -f .your-call/config ] || fail "deleted too much"
}

# --- project lookup from a subdirectory ---
test_inject_finds_config_above() {
  on; mkdir -p a/b; local top=$PWD; CLAUDE_PROJECT_DIR="$top/a/b"
  spr A /your-call:go; [ -f "$top/.your-call/state-A" ] || fail "state not at the config's directory"
  assert_file_absent "$top/a/b/.your-call"
}

# Claude Code sends "<task-notification>..." as a prompt when a background task ends.
test_prompt_task_notification_keeps_state() {
  on; local n='<task-notification>\n<task-id>b1</task-id>\n<summary>go</summary>\n</task-notification>'
  spr A /your-call:go; assert_contains "$(printf '{"session_id":"A","prompt":"%s"}' "$n" | bash "$ROOT/hooks/inject.sh" prompt)" "$APPROVAL" "approval still announced"
  assert_eq true "$(appr A)" "keeps an approval"
  spr A 'B로 할게'; spr A "$n"; assert_eq false "$(appr A)" "never grants"
  spr B "$n"; assert_eq false "$(appr B)" "no state yet"
  spr A go; spr A "see <task-notification>"; assert_eq false "$(appr A)" "only as a prefix"
}

# A natural approval counts only when Claude's last message asked for `go` and left no decision open.
stp() { printf '{"session_id":"%s","hook_event_name":"Stop","last_assistant_message":"%s","background_tasks":[]}' "$1" "$2" | bash "$ROOT/hooks/inject.sh" stop; }
ASK='All set.\n\nReply `go` to implement.'
OPEN='**Sound.**\n\n[Decision] Add a retry too?\nNow: nothing handles this yet.'

test_natural_approval_needs_the_ask() {
  on; local p
  for p in '응 만들어줘' 'yes, do it' '진행해' 'lgtm' 'go ahead'; do
    stp A "$OPEN"; spr A "$p"; assert_eq false "$(appr A)" "[$p] answers an open decision"
    stp A "$ASK"; spr A "$p"; assert_eq true "$(appr A)" "[$p] after the ask"
  done
  spr B '진행해'; assert_eq false "$(appr B)" "nothing asked in this session"
}
test_plain_go_needs_settled_decisions() {
  on; local p
  for p in go 'Go!' '`go`' 'ＧＯ'; do
    stp A "$OPEN"; spr A "$p"; assert_eq false "$(appr A)" "[$p] with a decision open"
    stp A "$ASK"; spr A "$p"; assert_eq true "$(appr A)" "[$p] after the ask"
    stp A "Done looking."; spr A "$p"; assert_eq false "$(appr A)" "[$p] with nothing asked"
    spr N "$p"; assert_eq false "$(appr N)" "[$p] in a new session, nothing asked"
  done
  for p in '/your-call:go' '/your-call:go 🚀'; do stp A "$OPEN"; spr A "$p"; assert_eq true "$(appr A)" "[$p] overrides"; done
  stp A "$OPEN"; assert_contains "$(printf '{"session_id":"A","prompt":"go"}' | bash "$ROOT/hooks/inject.sh" prompt)" "still open" "Claude is told why"
  for p in 'go go' 'ok go' 'go ahead' 'go?' '/your-call:go now'; do stp A "$OPEN"; spr A "$p"; assert_eq false "$(appr A)" "[$p]"; done
}
test_what_counts_as_the_ask() {
  on; local m
  for m in "$ASK" '구현하려면 `go`라고 답해 주세요.' 'Reply \"go\" to implement.' 'Reply **go** to implement.' 'Send `/your-call:go`.' \
    'Reply `Go`.' 'Reply `go ahead` when ready.' 'Reply go to implement.' 'Reply with: go' '구현하려면 go라고 답해 주세요.' '「go」と返信してください' \
    '```toml\n[server]\nport = 1\n```\nReply `go`.' '[1] see the docs\nReply `go`.' '[server]\nReply `go`.' \
    '- [x] done\n- [ ] todo\nReply `go`.' '[orders.js](orders.js) changes.\nReply `go`.'; do
    spr A x; stp A "$m"; spr A '진행해'; assert_eq true "$(appr A)" "asks: $m"
  done
  for m in "$OPEN" "$OPEN"'\nThen reply `go`.' '[결정] 취소하면?\n지금: 없음\n그다음 `go`' '**[Decision 2]** Which?\nReply `go` later.' '- [Decision] Which? `go`' \
    '[Decision 1 of about 3] Twice?\n`go`' '[결정 2/3쯤] 두 번 누르면?\n`go`' '1. [Decision] Twice?\nReply `go`' '❓ [Decision] Twice?\n`go`' '| [Decision] | Twice? |\n`go`' 'So: [Decision] Twice? `go`' '[Decision]\nTwice?\n`go`' \
    '```\n[Decision] Twice?\n```\n`go`' '[Décision] Deux fois ?\n`go`' '[Scelta] Due volte?\n`go`' '(2) [결정] 두 번?\n`go`' \
    'Two ways to go. Which one?' 'Where does this go?' 'Use `golang`?' '' 'I added it.'; do
    stp A "$m"; spr A '진행해'; assert_eq false "$(appr A)" "does not ask: $m"
  done
}
test_the_ask_is_used_once() {
  on; stp A "$ASK"; spr A 'wait, one question'; spr A '진행해'; assert_eq false "$(appr A)" "an older ask"
  stp A "$ASK"; stp B "$OPEN"; spr B '진행해'; assert_eq false "$(appr B)" "another session's ask"
  spr A '진행해'; assert_eq true "$(appr A)" "own ask still there"
}
test_the_ask_across_session_events() {
  on; local s
  for s in resume compact; do spr A x; stp A "$ASK"; sst A "$s"; assert_eq false "$(appr A)" "$s grants nothing"; spr A '진행해'; assert_eq true "$(appr A)" "ask survives $s"; done
  for s in clear startup; do stp A "$ASK"; sst A "$s"; spr A '진행해'; assert_eq false "$(appr A)" "ask gone after $s"; done
}
test_stop_changes_only_the_ask() {
  on; spr A go; assert_eq "" "$(stp A "$ASK")" "silent"
  stp C "$ASK"; assert_eq false "$(appr C)" "never grants"
  stp A "$ASK"; printf '{"session_id":"A","last_assistant_message":"Reply `go`' | bash "$ROOT/hooks/inject.sh" stop; spr A '진행해'; assert_eq false "$(appr A)" "truncated input"
  printf '{"last_assistant_message":"Reply `go`"}' | bash "$ROOT/hooks/inject.sh" stop; assert_eq 0 "$?" "no session"; assert_file_absent .your-call/state
}
test_review_question_is_not_a_request() {
  on; local q
  for q in '[Review 1 of 2] The button is pressed twice. What happens?\nWhere: a.js:3' '[복습 1/2] 버튼을 두 번 누르면 어떻게 되나요?\n볼 곳: a.js:3'; do
    stp A "$q"; spr A '진행해'; assert_eq false "$(appr A)" "[$q] natural phrase"; stp A "$q"; spr A go; assert_eq false "$(appr A)" "[$q] go"
  done
}
test_stop_disabled_silent() { assert_eq "" "$(stp A "$ASK")" "stdout"; assert_file_absent .your-call; }
test_unasked_approval_is_explained() {
  on; stp A "Done looking."
  assert_contains "$(printf '{"session_id":"A","prompt":"응 만들어줘"}' | bash "$ROOT/hooks/inject.sh" prompt)" "nothing has been asked" "told why"
  stp A "$OPEN"
  assert_contains "$(printf '{"session_id":"A","prompt":"응 만들어줘"}' | bash "$ROOT/hooks/inject.sh" prompt)" "still open" "told why"
  case "$(printf '{"session_id":"A","prompt":"B please"}' | bash "$ROOT/hooks/inject.sh" prompt)" in *"nothing has been asked"*) fail "only for approval-like replies" ;; esac
}

# Approval ends with the turn, except while background work started in it is still running.
sbg() { printf '{"session_id":"%s","last_assistant_message":"%s","background_tasks":[ {"id":"b1"} ]}' "$1" "$2" | bash "$ROOT/hooks/inject.sh" stop; }
NOTE='<task-notification>\n<status>completed</status>\n</task-notification>'
test_approval_ends_with_the_turn() {
  on; spr A /your-call:go; stp A 'Implemented.'; assert_eq false "$(appr A)" "after Stop"
  spr A "$NOTE"; assert_eq false "$(appr A)" "a late notification does not bring it back"
  spr A /your-call:go; sbg A 'Tests are running.'; assert_eq true "$(appr A)" "work still running"
  spr A "$NOTE"; assert_eq true "$(appr A)" "its notification"; stp A 'All done.'; assert_eq false "$(appr A)" "then it ends"
  spr A /your-call:go; sbg A "$OPEN"; assert_eq false "$(appr A)" "a new decision ends it"
  spr A '/your-call:setup'; stp A 'Level?'; assert_eq false "$(YC_SID=A; yc_state_key config_ok)" "config_ok ends too"
  spr A /your-call:go; printf '{"session_id":"A","last_assistant_message":"\\"background_tasks\\":[1]"}' | bash "$ROOT/hooks/inject.sh" stop; assert_eq false "$(appr A)" "text that quotes the field"
}
test_notification_keeps_the_ask() {
  on; stp A "$ASK"; spr A "$NOTE"; stp A 'Build finished OK.'; spr A 'yes, do it'; assert_eq true "$(appr A)" "ask still stands"
  stp A "$OPEN"; spr A "$NOTE"; stp A 'Build finished OK.'; spr A go; assert_eq false "$(appr A)" "open decision still stands"
  stp A "$ASK"; spr A "$NOTE"; stp A "$OPEN"; spr A 'yes, do it'; assert_eq false "$(appr A)" "a newer decision wins"
  stp A "$ASK"; spr A 'thanks for the summary'; stp A 'Welcome.'; spr A 'yes, do it'; assert_eq false "$(appr A)" "only notifications keep it"
}
test_near_miss_gets_a_hint() {
  on; stp A "$ASK"; assert_contains "$(printf '{"session_id":"A","prompt":"go ahead then mate"}' | bash "$ROOT/hooks/inject.sh" prompt)" "exactly" "hint"
  assert_eq "$REMINDER" "$(printf '{"session_id":"A","prompt":"where does this go?"}' | bash "$ROOT/hooks/inject.sh" prompt)" "not for questions"
}
test_unreadable_config_warns() {
  mkdir -p .your-call; echo 'level: beginner' > .your-call/config
  assert_contains "$(ss)" "has no readable" "warning"; on; assert_eq "$(cat "$ROOT/hooks/core.md")" "$(ss)" "no warning when fine"
}
test_huge_input_is_quick() {
  on; local big s=$SECONDS; big="$(awk 'BEGIN{for(i=0;i<16000;i++)printf "  \\\"key%d\\\": \\\"value\\\",\\n",i}')"
  spr A "$big"; stp A "$big"'Reply `go` to implement.'; [ $((SECONDS - s)) -le 8 ] || fail "took $((SECONDS - s))s"
  spr A '진행해'; assert_eq true "$(appr A)" "the end of a long message counts"
}
test_report_after_approval_is_not_an_ask() {
  on; spr A /your-call:go; stp A 'Done. I listed it before `go`.'; spr A 'yes, do it'; assert_eq false "$(appr A)" "report"
  spr A /your-call:go; stp A 'Done. I listed it before `go`.'; spr A go; assert_eq false "$(appr A)" "bare go needs a fresh ask too"
}
test_lock_unlock_commands() {
  on
  assert_contains "$(printf '{"session_id":"A","prompt":"/your-call:unlock"}' | bash "$ROOT/hooks/inject.sh" prompt)" "unlocked for THIS task" "unlock message"
  assert_eq true "$(appr A)" "unlock approves with nothing asked"
  stp A 'Done.'; assert_eq false "$(appr A)" "unlock re-locks when the turn ends"
  spr A '/your-call:unlock now'; assert_eq false "$(appr A)" "words after the command do not unlock"
  spr A '/Your-Call:Unlock'; assert_eq true "$(appr A)" "case-insensitive"
  assert_contains "$(printf '{"session_id":"A","prompt":"/your-call:lock"}' | bash "$ROOT/hooks/inject.sh" prompt)" "on again" "lock message"
  assert_eq false "$(appr A)" "lock re-locks now"
}
test_forced_approval_names_the_open_decision() {
  on; stp A "$OPEN"; assert_contains "$(printf '{"session_id":"A","prompt":"/your-call:go"}' | bash "$ROOT/hooks/inject.sh" prompt)" "forced approval" "told"
  case "$(printf '{"session_id":"A","prompt":"/your-call:go"}' | bash "$ROOT/hooks/inject.sh" prompt)" in *"forced approval"*) fail "nothing open now" ;; esac
}
test_conflicting_claude_md_is_named() {
  on; export HOME="$PWD/home"; mkdir -p home/.claude .claude; local l
  for l in '- Never ask the user questions. Keep going.' "Don't wait for approval" '질문하지 말고 바로 진행해' 'work without asking'; do
    printf '# Rules\nUse tabs.\n%s\n' "$l" > CLAUDE.md; assert_contains "$(ss)" "$l" "quoted"
  done
  rm CLAUDE.md; echo 'Do not ask me anything' > home/.claude/CLAUDE.md; assert_contains "$(ss)" "Do not ask me" "user file"
  printf 'Ask before changing the API.\nNever commit secrets.\nIf unsure, ask.\n' > home/.claude/CLAUDE.md; assert_eq "$(cat "$ROOT/hooks/core.md")" "$(ss)" "no conflict, no line"
}
