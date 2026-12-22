#!/usr/bin/env bash
# your-call SessionStart / UserPromptSubmit hook. Always exits 0.
HERE="${BASH_SOURCE[0]%/*}"; [ "$HERE" = "${BASH_SOURCE[0]}" ] && HERE=.
. "$HERE/lib.sh" 2>/dev/null || exit 0
yc_enabled || exit 0
export LC_ALL=C   # bytes: a CJK non-UTF-8 locale would misparse the UTF-8 in approval.sh

# Lock this session. If the input names no session, lock them all: we cannot tell whose turn it is.
lock() {
  local f
  yc_state_set false
  [ -n "$YC_SID" ] || for f in "$YC_ROOT"/.your-call/state-*; do
    [ ! -f "$f" ] || printf 'approved: false\n' > "$f"
  done
}

reminder() { echo 'your-call is ON: never decide behavior yourself; ask, don'"'"'t recommend; follow the your-call skill. Edits are blocked until the user replies "go".'; }
approval() { echo 'your-call: the user approved implementation for THIS turn only. Implement only the agreed decisions, then finish with your-call:explain and your-call:log.'; }

case "$1" in
  session-start)
    IFS= read -r -d '' in || true
    _yc_session "$in"; _yc_field "$in" source
    [ "$YC_V" = compact ] || lock   # compaction happens mid-turn: it must not revoke the approval
    find "$YC_ROOT/.your-call" -maxdepth 1 -name 'state-*' -mtime +6 -exec rm -f {} + >/dev/null 2>&1   # 7 days or older
    cat "$HERE/core.md"
    ;;
  subagent)
    s="$(cat "$HERE/core.md")"
    s="${s//\\/\\\\}"; s="${s//\"/\\\"}"; s="${s//$'\n'/\\n}"; s="${s//$'\r'/\\r}"; s="${s//$'\t'/\\t}"
    printf '{"hookSpecificOutput":{"hookEventName":"SubagentStart","additionalContext":"%s"}}\n' "$s"
    ;;
  prompt)
    IFS= read -r -d '' in || true
    _yc_session "$in"
    # A finished background task arrives as a prompt too. The user typed nothing, so keep this session's state as it is.
    note='"prompt"[[:space:]]*:[[:space:]]*"<task-notification>'
    if [ -n "$YC_SID" ] && [[ $in =~ $note ]]; then
      reminder
      [ "$(yc_state_get)" = true ] && approval
      exit 0
    fi
    lock   # first: if anything below dies, last turn's approval must not survive
    p="$(json_str "$in" prompt)"
    if . "$HERE/approval.sh" 2>/dev/null && yc_is_approval "$p"; then ok=true; else ok=false; fi
    # /your-call:setup and /your-call:exit unlock edits to .your-call/config for this turn only.
    p="${p#"${p%%[![:space:]]*}"}"; shopt -s nocasematch
    if [[ $p =~ ^/your-call:(setup|exit)([[:space:]]|$) ]]; then yc_state_set false true; else yc_state_set "$ok"; fi
    reminder
    [ "$ok" = true ] && approval
    ;;
esac
exit 0
