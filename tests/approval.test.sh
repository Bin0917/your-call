# shellcheck shell=bash
. "$ROOT/hooks/approval.sh" 2>/dev/null || true

all_approved() { local m; for m in "$@"; do yc_is_approval "$m" || fail "should approve [$m]"; done; }
all_rejected() { local m; for m in "$@"; do ! yc_is_approval "$m" || fail "should reject [$m]"; done; }

# Corpus: label<TAB>message<TAB>reason; a literal \n in a message is a newline.
# APPROVE rows whose reason starts with "accepted false lock" must lock; every other row must match its label.
check_corpus() {
  local label msg reason m n=0
  while IFS=$'\t' read -r label msg reason; do
    n=$((n + 1)); m="${msg//\\n/$'\n'}"
    if yc_is_approval "$m"; then
      [ "$label" = APPROVE ] || fail "FALSE UNLOCK [$msg] ($reason)"
      [[ $reason != "accepted false lock"* ]] || fail "stale marker, now approves [$msg]"
    elif [ "$label" != LOCK ]; then
      [[ $reason == "accepted false lock"* ]] || fail "false lock [$msg] ($reason)"
    fi
  done < "$ROOT/tests/approval-corpus.tsv"
  [ "$n" -ge 1820 ] || fail "corpus has only $n rows"
}
test_approval_corpus() { check_corpus; }
test_approval_corpus_c_locale() { local LC_ALL=C; check_corpus; }

test_approval_list_all() {
  all_approved go "go ahead" "go for it" proceed implement "implement it" "do it" "ship it" lgtm approved "yes implement" \
    구현해 구현해줘 구현해요 구현해주세요 진행 진행해 진행해줘 진행해요 진행해주세요 고 고고 ㄱㄱ 승인
}
test_approval_case_punct() { all_approved "GO" "Go ahead." $'  go!  \n' "진행해요" "LGTM!!" "go   ahead~" $'go\r\n' $'\tgo'; }
test_approval_question() { all_rejected "진행해요?" "go?" "go？" "? go"; }
test_approval_slash_go() {
  all_approved "/your-call:go" "/Your-Call:GO." $' /your-call:go \r\n'
  all_rejected "/your-call:go 지금" "/your-call:go?"
}
test_approval_negations() { all_rejected "don't implement yet" "do not go" "진행하지 마" "구현해야 할까?" "no go" "go no"; }
test_approval_embedded() { all_rejected "go back and explain" "B로 하고 구현해" "implement the login" "go ahead but wait"; }
test_approval_lookalikes() { all_rejected google goal "/your-call:goal" 고민 "/your-call:go:x" "/your-call:gone"; }
test_approval_empty() { all_rejected "" "   " $'\n' "..."; }
test_approval_long_paste() {
  local s="go"; while [ ${#s} -lt 100000 ]; do s="$s $s"; done
  all_rejected "$s"
}

# End to end through the hook: approval survives non-UTF-8 locales, and failures lock.
# hook_state MESSAGE HOOKS_DIR [LOCALE]
# Before each message: a leftover approval that must not survive, and Claude has just asked for `go`.
hook_state() { printf 'approved: true\nasked: true\n' > .your-call/state; printf '{"prompt":"%s"}' "$1" | LC_ALL="${3:-C}" bash "$2/inject.sh" prompt >/dev/null 2>&1; sed -n 's/^approved: //p' .your-call/state; }
test_approval_hook_locales() {
  mkdir -p .your-call; echo 'enabled: true' > .your-call/config
  local l
  for l in C C.UTF-8 ko_KR ja_JP; do
    assert_eq true "$(hook_state '네 진행해주세요 👍🏿' "$ROOT/hooks" "$l")" "approve in $l"
    assert_eq false "$(hook_state '진행하지 마' "$ROOT/hooks" "$l")" "lock in $l"
  done
}
test_approval_fails_closed() {
  mkdir -p .your-call; echo 'enabled: true' > .your-call/config
  cp -r "$ROOT/hooks" h
  rm h/approval.sh
  assert_eq false "$(hook_state go h)" "missing approval.sh"
  echo 'yc_is_approval() { if' > h/approval.sh
  assert_eq false "$(hook_state go h)" "broken approval.sh"
  echo 'yc_is_approval() { exit 1; }' > h/approval.sh
  assert_eq false "$(hook_state go h)" "detector dies"
}
test_approval_truncated_stdin_locks() {
  mkdir -p .your-call; echo 'enabled: true' > .your-call/config; echo 'approved: true' > .your-call/state
  printf '{"prompt":"go' | bash "$ROOT/hooks/inject.sh" prompt >/dev/null 2>&1
  assert_eq 'approved: false' "$(head -n1 .your-call/state)" "no closing quote"
}
