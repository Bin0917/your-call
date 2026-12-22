# shellcheck shell=bash
. "$ROOT/hooks/lib.sh" 2>/dev/null || true

REMINDER='your-call is ON: never decide behavior yourself; ask, don'"'"'t recommend; follow the your-call skill. Edits are blocked until the user replies "go".'
APPROVAL='your-call: the user approved implementation for THIS turn only. Implement only the agreed decisions, then finish with your-call:explain and your-call:log.'

on() { mkdir -p "$CLAUDE_PROJECT_DIR/.your-call"; printf 'enabled: true\n' > "$CLAUDE_PROJECT_DIR/.your-call/config"; }
ss() { printf '{"hook_event_name":"SessionStart"}' | bash "$ROOT/hooks/inject.sh" session-start; }
pr() { printf '{"prompt":"%s"}' "$1" | bash "$ROOT/hooks/inject.sh" prompt; }

test_ss_disabled_silent() { assert_eq "" "$(ss)" "stdout"; assert_file_absent .your-call/state; }
test_ss_enabled_prints_core() { on; assert_eq "$(cat "$ROOT/hooks/core.md")" "$(ss)" "core"; }
test_ss_resets_state() { on; yc_state_set true; ss >/dev/null; assert_eq false "$(yc_state_get)" "state"; }

test_prompt_disabled_silent() { assert_eq "" "$(pr go)" "stdout"; assert_file_absent .your-call/state; }
test_prompt_reminder() { on; assert_eq "$REMINDER" "$(pr 'what does this do')" "out"; assert_eq false "$(yc_state_get)" "state"; }
test_prompt_approval() {
  on; local out; out="$(pr go)"
  assert_eq "$REMINDER"$'\n'"$APPROVAL" "$out" "out"; assert_eq true "$(yc_state_get)" "state"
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
  on; printf '{"session_id":"x","prompt":"go\\n"}' | bash "$ROOT/hooks/inject.sh" prompt >/dev/null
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
  pr go >/dev/null; assert_eq true "$(yc_state_get)" "go approves"; assert_eq false "$(yc_state_key config_ok)" "go"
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
  on; spr A go
  assert_eq true "$(appr A)" "A"; assert_eq false "$(appr B)" "B"; assert_file_absent .your-call/state
  spr B hello; assert_eq true "$(appr A)" "B's prompt leaves A alone"
  sst B startup; assert_eq true "$(appr A)" "B's start leaves A alone"
  spr A hello; assert_eq false "$(appr A)" "A relocks"
}
test_session_id_sanitized() { on; spr '../../x/y' go; assert_eq true "$(appr xy)" "sanitized name"; }
test_session_id_in_prompt_text() {
  on; printf '%s' '{"prompt":"\"session_id\":\"B\"","session_id":"A"}' | bash "$ROOT/hooks/inject.sh" prompt >/dev/null
  assert_file_absent .your-call/state-B; [ -f .your-call/state-A ] || fail "state-A missing"
}
test_prompt_without_session_locks_all() { on; spr A go; printf garbage | bash "$ROOT/hooks/inject.sh" prompt >/dev/null; assert_eq false "$(appr A)" "A"; }
test_ss_compact_keeps_state() {
  on; spr A go; sst A compact; assert_eq true "$(appr A)" "compact keeps"
  sst B compact; assert_eq false "$(appr B)" "compact never grants"
  local s
  for s in startup resume clear compacted ''; do spr A go; sst A "$s"; assert_eq false "$(appr A)" "source [$s] resets"; done
  spr A go; printf '{"session_id":"A"}' | bash "$ROOT/hooks/inject.sh" session-start >/dev/null; assert_eq false "$(appr A)" "no source"
  spr A go; printf '{"session_id":"A","x":"\\"source\\":\\"compact\\"","source":"compact' | bash "$ROOT/hooks/inject.sh" session-start >/dev/null; assert_eq false "$(appr A)" "truncated source"
  assert_contains "$(printf '{"session_id":"A","source":"compact"}' | bash "$ROOT/hooks/inject.sh" session-start)" "OVERRIDES" "core still printed"
}
test_ss_deletes_old_session_files() {
  on; spr old go; spr new go; echo x > .your-call/decisions.md
  touch -t 202001010000 .your-call/state-old .your-call/decisions.md .your-call/config
  sst A startup
  assert_file_absent .your-call/state-old
  [ -f .your-call/state-new ] && [ -f .your-call/decisions.md ] && [ -f .your-call/config ] || fail "deleted too much"
}

# --- project lookup from a subdirectory ---
test_inject_finds_config_above() {
  on; mkdir -p a/b; local top=$PWD; CLAUDE_PROJECT_DIR="$top/a/b"
  spr A go; [ -f "$top/.your-call/state-A" ] || fail "state not at the config's directory"
  assert_file_absent "$top/a/b/.your-call"
}

# Claude Code sends "<task-notification>..." as a prompt when a background task ends.
test_prompt_task_notification_keeps_state() {
  on; local n='<task-notification>\n<task-id>b1</task-id>\n<summary>go</summary>\n</task-notification>'
  spr A go; assert_contains "$(printf '{"session_id":"A","prompt":"%s"}' "$n" | bash "$ROOT/hooks/inject.sh" prompt)" "$APPROVAL" "approval still announced"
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
test_plain_go_always_approves() {
  on; local p
  for p in go 'Go!' '`go`' 'ＧＯ' '/your-call:go' '/your-call:go 🚀'; do stp A "$OPEN"; spr A "$p"; assert_eq true "$(appr A)" "[$p]"; done
  for p in 'go go' 'ok go' 'go ahead' 'go?' '/your-call:go now'; do stp A "$OPEN"; spr A "$p"; assert_eq false "$(appr A)" "[$p]"; done
}
test_what_counts_as_the_ask() {
  on; local m
  for m in "$ASK" '구현하려면 `go`라고 답해 주세요.' 'Reply \"go\" to implement.' 'Reply **go** to implement.' 'Send `/your-call:go`.' \
    '- [x] done\n- [ ] todo\nReply `go`.' '[orders.js](orders.js) changes.\nReply `go`.'; do
    stp A "$m"; spr A '진행해'; assert_eq true "$(appr A)" "asks: $m"
  done
  for m in "$OPEN" "$OPEN"'\nThen reply `go`.' '[결정] 취소하면?\n지금: 없음\n그다음 `go`' '**[Decision 2]** Which?\nReply `go` later.' '- [Decision] Which? `go`' \
    'Two ways to go. Which one?' 'Use `golang`?' '' 'I added it.'; do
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
  on; spr A go; assert_eq "" "$(stp A "$OPEN")" "silent"; assert_eq true "$(appr A)" "approval kept for background work"
  stp A "$ASK"; assert_eq true "$(appr A)" "still"
  stp C "$ASK"; assert_eq false "$(appr C)" "never grants"
  stp A "$ASK"; printf '{"session_id":"A","last_assistant_message":"Reply `go`' | bash "$ROOT/hooks/inject.sh" stop; spr A '진행해'; assert_eq false "$(appr A)" "truncated input"
  printf '{"last_assistant_message":"Reply `go`"}' | bash "$ROOT/hooks/inject.sh" stop; assert_eq 0 "$?" "no session"; assert_file_absent .your-call/state
}
test_stop_disabled_silent() { assert_eq "" "$(stp A "$ASK")" "stdout"; assert_file_absent .your-call; }
test_unasked_approval_is_explained() {
  on; stp A "$OPEN"
  assert_contains "$(printf '{"session_id":"A","prompt":"응 만들어줘"}' | bash "$ROOT/hooks/inject.sh" prompt)" "did not ask for" "told why"
  case "$(printf '{"session_id":"A","prompt":"B please"}' | bash "$ROOT/hooks/inject.sh" prompt)" in *"did not ask for"*) fail "only for approval-like replies" ;; esac
}
