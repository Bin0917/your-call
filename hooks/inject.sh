#!/usr/bin/env bash
# your-call SessionStart / UserPromptSubmit / Stop hook. Always exits 0.
HERE="${BASH_SOURCE[0]%/*}"; [ "$HERE" = "${BASH_SOURCE[0]}" ] && HERE=.
. "$HERE/lib.sh" 2>/dev/null || exit 0
yc_enabled || exit 0
export LC_ALL=C   # bytes: a CJK non-UTF-8 locale would misparse the UTF-8 in approval.sh

# Lock this session. If the input names no session, lock them all: we cannot tell whose turn it is.
# lock [ASKED]
lock() {
  local f
  yc_state_set false false "${1:-false}"
  [ -n "$YC_SID" ] || for f in "$YC_ROOT"/.your-call/state-*; do
    [ ! -f "$f" ] || printf 'approved: false\n' > "$f"
  done
}

reminder() { echo 'your-call is ON: never decide behavior yourself; ask, don'"'"'t recommend; follow the your-call skill. Edits are blocked until the user replies "go".'; }
approval() { echo 'your-call: the user approved implementation for THIS turn only. Implement only the agreed decisions, then finish with your-call:explain and your-call:log.'; }

# asks_for_go MESSAGE: it names `go` (quoted or bold, as the gate skill writes it) and has no
# "[Decision]" line, whatever language the label is in. "[text](link)" and "[ ]" are not labels.
asks_for_go() {
  local line
  local label='^[[:space:]*_#>-]*\[[^]]*[^]xX[:space:]][^]]*\]([^(]|$)'
  local go='([`"*]|“|‘|'"'"')(/your-call:)?go([`"*]|”|’|'"'"')'
  [[ $1 =~ $go ]] || return 1
  while IFS= read -r line || [ -n "$line" ]; do
    [[ ! $line =~ $label ]] || return 1
  done <<< "$1"
}

case "$1" in
  session-start)
    IFS= read -r -d '' in || true
    _yc_session "$in"; _yc_field "$in" source
    case "$YC_V" in
      compact) ;;                          # happens mid-turn: it must not revoke the approval
      resume) lock "$(yc_state_key asked)" ;;   # same conversation: Claude's last message still stands
      *) lock ;;
    esac
    find "$YC_ROOT/.your-call" -maxdepth 1 -name 'state-*' -mtime +6 -exec rm -f {} + >/dev/null 2>&1   # 7 days or older
    cat "$HERE/core.md"
    ;;
  subagent)
    s="$(cat "$HERE/core.md")"
    s="${s//\\/\\\\}"; s="${s//\"/\\\"}"; s="${s//$'\n'/\\n}"; s="${s//$'\r'/\\r}"; s="${s//$'\t'/\\t}"
    printf '{"hookSpecificOutput":{"hookEventName":"SubagentStart","additionalContext":"%s"}}\n' "$s"
    ;;
  stop)
    IFS= read -r -d '' in || true
    _yc_session "$in"; [ -n "$YC_SID" ] || exit 0
    if asks_for_go "$(json_str "$in" last_assistant_message)"; then ok=true; else ok=false; fi
    yc_state_set "$(yc_state_get)" "$(yc_state_key config_ok)" "$ok"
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
    asked="$(yc_state_key asked)"
    lock   # first: if anything below dies, last turn's approval must not survive
    p="$(json_str "$in" prompt)"
    if . "$HERE/approval.sh" 2>/dev/null && yc_is_approval "$p"; then ok=true; else ok=false; fi
    # "응 만들어줘" to an open question is an answer. Only a plain `go` needs no request before it.
    unasked=false; if [ $ok = true ] && [ "$YC_PLAIN" != 1 ] && [ "$asked" != true ]; then ok=false; unasked=true; fi
    # /your-call:setup and /your-call:exit unlock edits to .your-call/config for this turn only.
    p="${p#"${p%%[![:space:]]*}"}"; shopt -s nocasematch
    if [[ $p =~ ^/your-call:(setup|exit)([[:space:]]|$) ]]; then yc_state_set false true; else yc_state_set "$ok"; fi
    reminder
    [ "$ok" = true ] && approval
    [ $unasked = true ] && echo 'your-call: this reply sounds like an approval, but your last message did not ask for `go` (or left a decision open), so edits stay locked. Take it as the answer to what you asked. Once every decision is settled, end with: Reply `go` to implement.'
    ;;
esac
exit 0
