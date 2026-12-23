#!/usr/bin/env bash
# your-call SessionStart / UserPromptSubmit / Stop hook. Always exits 0.
HERE="${BASH_SOURCE[0]%/*}"; [ "$HERE" = "${BASH_SOURCE[0]}" ] && HERE=.
. "$HERE/lib.sh" 2>/dev/null || exit 0
yc_enabled || exit 0
export LC_ALL=C   # bytes: a CJK non-UTF-8 locale would misparse the UTF-8 in approval.sh

# Lock this session. If the input names no session, lock them all: we cannot tell whose turn it is.
# lock [LAST]
lock() {
  local f
  yc_state_set false false "$1"
  [ -n "$YC_SID" ] || for f in "$YC_ROOT"/.your-call/state-*; do
    [ ! -f "$f" ] || printf 'approved: false\n' > "$f"
  done
}

reminder() { echo 'your-call is ON: never decide behavior yourself; ask, don'"'"'t recommend; follow the your-call skill. Edits are blocked until the user replies "go".'; }
approval() { echo 'your-call: the user approved implementation for THIS turn only. Implement only the agreed decisions, then record them with your-call:log and end with the your-call:explain block.'; }
unlock_msg() { echo 'your-call: unlocked for THIS task (/your-call:unlock). Skip the questions and do what the user asked directly; do not run gate or grade. It re-locks when this turn ends: the user runs /your-call:unlock again for the next task, or /your-call:lock to return to your-call mode now.'; }
lock_msg() { echo 'your-call: locked (/your-call:lock). your-call mode is on again: ask each behavior decision one at a time and wait for the user to reply go.'; }

# read_last MESSAGE: sets LAST to "open" if it leaves a decision open, "asked" if it asks for `go`, else "".
read_last() {
  LAST=""
  local m="$1" line fence=false
  [ ${#m} -le 20000 ] || m="${m: -20000}"   # what is asked stands at the end
  # The label as the gate skill writes it, in any place, also inside a code block.
  local label='\[(decision|결정|decisi[^]]n|décision|decis[^]]*o|entscheidung|決定|决定)[^]]*\]([^(]|$)'
  # Any other language: a line that starts with a "[word]" and holds a question.
  local other='^[^][:alnum:]]*([0-9]+[.)])?[^][:alnum:]]*\[[^]]*[^]0-9xX[:space:]][^]]*\][^(].*(\?|？)'
  local q='([`"*_]|“|‘|「|«|'"'"')' e='([`"*_]|”|’|」|»|'"'"')'
  local go="$q(/your-call:)?go( ahead)?[.!]?$e|(reply|respond|answer|type|say|send|write)( with| back)?:?[[:space:]]+(/your-call:)?go([^a-z]|\$)|(^|[^a-z])go[[:space:]]?(라고|를|만|로)"
  shopt -s nocasematch
  if [[ $m =~ $label ]]; then LAST=open
  else
    if [[ $m == *'?'* || $m == *'？'* ]]; then
      while IFS= read -r line || [ -n "$line" ]; do
        [[ $line != *'```'* ]] || { [ $fence = true ] && fence=false || fence=true; }
        if [ $fence = false ] && [[ $line =~ $other ]]; then LAST=open; break; fi
      done <<< "$m"
    fi
    if [ -z "$LAST" ] && [[ $m =~ $go ]]; then LAST=asked; fi
  fi
  shopt -u nocasematch
}

case "$1" in
  session-start)
    IFS= read -r -d '' in || true
    _yc_session "$in"; _yc_field "$in" source
    case "$YC_V" in
      compact) ;;                          # happens mid-turn: it must not revoke the approval
      resume) lock "$(yc_last)" ;;           # same conversation: Claude's last message still stands
      *) lock ;;
    esac
    find "$YC_ROOT/.your-call" -maxdepth 1 -name 'state-*' -mtime +6 -exec rm -f {} + >/dev/null 2>&1   # 7 days or older
    cat "$HERE/core.md"
    [ "$YC_CLEAR" = 1 ] || echo 'your-call: .your-call/config has no readable "enabled: true" or "enabled: false" line, so your-call stays ON. Tell the user once; /your-call:setup or /your-call:exit fixes the file.'
    # The model notices a conflicting CLAUDE.md only sometimes, so look for the usual wordings here.
    line="$(grep -hiEm1 "(never|don'?t|do not|without) (ask|wait|stop to ask|asking|waiting)|no (clarifying )?questions|묻지 ?(마|말)|질문하지 ?(마|말)|물어보지 ?(마|말)" \
      "$YC_ROOT/CLAUDE.md" "$YC_ROOT/CLAUDE.local.md" "$YC_ROOT/.claude/CLAUDE.md" "$HOME/.claude/CLAUDE.md" 2>/dev/null | head -n1)"
    [ -z "$line" ] || printf 'your-call: a CLAUDE.md says: "%s". your-call overrides that. If it means not asking the user, start your first reply about a change with one line that says so, and that /your-call:exit turns your-call off.\n' "${line:0:200}"
    ;;
  subagent)
    s="$(cat "$HERE/core.md")"
    s="${s//\\/\\\\}"; s="${s//\"/\\\"}"; s="${s//$'\n'/\\n}"; s="${s//$'\r'/\\r}"; s="${s//$'\t'/\\t}"
    printf '{"hookSpecificOutput":{"hookEventName":"SubagentStart","additionalContext":"%s"}}\n' "$s"
    ;;
  stop)
    IFS= read -r -d '' in || true
    _yc_session "$in"; [ -n "$YC_SID" ] || exit 0
    read_last "$(json_str "$in" last_assistant_message)"
    # After an approved turn, `go` in the report ("listed before `go`") is not a new request.
    [ "$LAST" != asked ] || [ "$(yc_state_get)" != true ] || LAST=""
    # A turn started by a notification does not replace what the user was last asked.
    note="$(yc_state_key note)"
    [ -n "$LAST" ] || [ "$note" != true ] || LAST="$(yc_last)"
    # The approval ends with the turn. Exception: work it started in the background is still running.
    ok=false; busy='"background_tasks"[[:space:]]*:[[:space:]]*\[[[:space:]]*[^][:space:]]'
    if [ "$LAST" != open ] && [[ $in =~ $busy ]]; then ok="$(yc_state_get)"; fi
    yc_state_set "$ok" false "$LAST"
    ;;
  prompt)
    IFS= read -r -d '' in || true
    _yc_session "$in"
    # A finished background task arrives as a prompt too. The user typed nothing, so nothing changes for this session.
    note='"prompt"[[:space:]]*:[[:space:]]*"<task-notification>'
    if [ -n "$YC_SID" ] && [[ $in =~ $note ]]; then
      ok="$(yc_state_get)"; yc_state_set "$ok" "$(yc_state_key config_ok)" "$(yc_last)" true
      reminder
      [ "$ok" = true ] && approval
      exit 0
    fi
    last="$(yc_last)"
    lock   # first: if anything below dies, last turn's approval must not survive
    p="$(json_str "$in" prompt)"; p="${p:0:400}"   # longer than any approval; the rest does not matter here
    ptrim="${p#"${p%%[![:space:]]*}"}"; shopt -s nocasematch
    # /your-call:unlock skips the gate for this task; /your-call:lock returns to your-call mode now.
    if [[ $ptrim =~ ^/your-call:unlock[[:space:]]*$ ]]; then
      shopt -u nocasematch; yc_state_set true; reminder; unlock_msg; exit 0
    fi
    if [[ $ptrim =~ ^/your-call:lock[[:space:]]*$ ]]; then
      shopt -u nocasematch; yc_state_set false; reminder; lock_msg; exit 0
    fi
    shopt -u nocasematch
    if . "$HERE/approval.sh" 2>/dev/null && yc_is_approval "$p"; then ok=true; else ok=false; fi
    # An approval unlocks only against a question: a phrase once Claude has asked for `go`, and an open
    # [Decision] is always an answer. With nothing asked, even bare `go` re-opens the gate; the command overrides.
    why=""
    if [ $ok = true ] && [ "$YC_PLAIN" != 2 ]; then
      if [ "$last" = open ]; then ok=false; why=open
      elif [ "$last" != asked ]; then ok=false; why=unasked; fi
    elif [ $ok = false ] && [ ${#p} -le 60 ] && [[ $p != *'?'* && $p =~ (^|[^A-Za-z])[Gg][Oo]([^A-Za-z]|$) ]]; then why=near
    fi
    # /your-call:setup and /your-call:exit unlock edits to .your-call/config for this turn only.
    p="${p#"${p%%[![:space:]]*}"}"; shopt -s nocasematch
    if [[ $p =~ ^/your-call:(setup|exit)([[:space:]]|$) ]]; then yc_state_set false true; else yc_state_set "$ok"; fi
    reminder
    [ "$ok" = true ] && approval
    [ "$ok" = true ] && [ "$last" = open ] && echo 'your-call: the user forced approval while a [Decision] is open. Do not ask it again and do not answer it yourself: implement what is settled, make the open part stop with a clear "not decided yet" error or leave it as it is, and say which decision is still open.'
    case "$why" in
      open) echo 'your-call: this reply sounds like an approval, but the [Decision] in your last message is still open, so edits stay locked. If it answers the decision, take it as the answer. If not, say which decision is open and ask it again; the user can force approval with /your-call:go.' ;;
      unasked) echo 'your-call: this reply sounds like an approval, but nothing has been asked to approve, so edits stay locked. If the task has behavior decisions, read your-call:gate and ask them one at a time; once every decision is settled, end with: Reply `go` to implement. If the user wants you to skip the questions this once, they can run /your-call:unlock.' ;;
      near) echo 'your-call: this reply may be meant as an approval, but edits unlock only for an approval on its own. If the user wants you to implement, ask them to send exactly `go`.' ;;
    esac
    ;;
esac
exit 0
