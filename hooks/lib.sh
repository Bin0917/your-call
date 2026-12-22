#!/usr/bin/env bash
# Shared helpers for your-call hooks. Sourced; defines functions only.
# bash/awk/sed only (no jq); awk must stay POSIX (gawk and BSD awk).
# Hot-path helpers (yc_get/yc_enabled/yc_state_*) use bash builtins only: no subprocess per call.

# _yc_root: sets YC_ROOT to the nearest directory at or above the project dir that has
# .your-call/config (status 0). If there is none, YC_ROOT is the project dir itself (status 1).
_yc_root() {
  local d="${CLAUDE_PROJECT_DIR:-$PWD}"
  YC_ROOT="$d"
  case "$d" in [A-Za-z]:*|\\\\*) d="${d//\\//}" ;; esac
  while :; do
    while [[ $d == */ ]]; do d="${d%/}"; done
    if [ -f "$d/.your-call/config" ]; then YC_ROOT="$d"; return 0; fi
    [[ $d == */* ]] || return 1                          # "", "C:" or a bare name: top reached
    [[ $d == //* && ${d#//*/} != */* ]] && return 1      # //server/share: do not probe //server
    d="${d%/*}"
  done
}
yc_root() { _yc_root; printf '%s' "$YC_ROOT"; }

# _yc_field JSON KEY: sets YC_V to the raw value of the first string field KEY ("" if none).
# Quotes inside a JSON string are always escaped, so text that merely quotes "KEY": never matches.
_yc_field() {
  YC_V=""
  local re="\"$2\"[[:space:]]*:[[:space:]]*\"([^\"]*)\""
  [[ $1 =~ $re ]] && YC_V="${BASH_REMATCH[1]}"
}

# _yc_session JSON: selects this session's state file. Without a usable id: .your-call/state.
YC_SID=""
_yc_session() { local LC_ALL=C; _yc_field "$1" session_id; YC_SID="${YC_V//[!A-Za-z0-9_-]/}"; }
_yc_state_file() { _yc_root; YC_FILE="$YC_ROOT/.your-call/state${YC_SID:+-$YC_SID}"; }

# _yc_get KEY: sets YC_V to the value of "KEY: value" in .your-call/config, YC_F=1 if the key is there.
# Tolerates what editors and PowerShell add: a BOM, UTF-16 (read drops its NULs), CR, quotes, a # comment, any case.
_yc_get() {
  YC_V=""; YC_F=0
  _yc_root
  local f="$YC_ROOT/.your-call/config" line cs=0
  local re="^[[:space:]]*$1[[:space:]]*:[[:space:]]*[\"']?([^\"'#[:space:]]*)"
  [ -f "$f" ] || return 0
  shopt -q nocasematch || { cs=1; shopt -s nocasematch; }
  while IFS= read -r line || [ -n "$line" ]; do
    line="${line#$'\xef\xbb\xbf'}"; line="${line#$'\xff\xfe'}"
    if [[ $line =~ $re ]]; then YC_V="${BASH_REMATCH[1]}"; YC_F=1; break; fi
  done < "$f"
  [ $cs = 0 ] || shopt -u nocasematch
}
yc_get() { _yc_get "$1"; [ "$YC_F" = 1 ] && printf '%s\n' "$YC_V"; return 0; }

# yc_enabled: on when a config exists, unless it clearly says off. Then YC_CLEAR=0 if it says neither:
# a config nobody can read must not switch the lock off silently.
yc_enabled() {
  _yc_root || return 1
  _yc_get enabled; YC_CLEAR=1
  case "$YC_V" in
    [Ff][Aa][Ll][Ss][Ee]|[Nn][Oo]|[Oo][Ff][Ff]|0) return 1 ;;
    [Tt][Rr][Uu][Ee]|[Yy][Ee][Ss]|[Oo][Nn]|1) ;;
    *) YC_CLEAR=0 ;;
  esac
}

# json_str JSON FIELD: unescaped string value of the first key FIELD whose value
# is a string; nothing if that string is never closed (truncated input).
# Keys are told from values by the following ':' (string state is tracked,
# so a quoted "FIELD": inside another string never matches).
# Returns the first matching key at any depth (callers rely on Claude Code's
# field order); \uXXXX escapes are not decoded. JSON goes via stdin, not env/args,
# to stay under the Linux 128 KiB per-string exec limit.
json_str() {
  printf '%s\n' "$1" 2>/dev/null | YC_FIELD="$2" LC_ALL=C awk '
    # Records are the pieces between quotes, so cost grows with the input, not its square (macOS awk).
    # Prints piece by piece: no string grows with the input. An empty piece means an escaped backslash.
    function emit(v,   a, n, i, c) {
      n = split(v, a, "\\"); printf "%s", a[1]
      for (i = 2; i <= n; i++) {
        if (a[i] == "") { i++; printf "\\%s", a[i]; continue }
        c = substr(a[i], 1, 1)
        if (c == "n") printf "\n%s", substr(a[i], 2)
        else if (c == "t") printf "\t%s", substr(a[i], 2)
        else if (c == "r") printf "\r%s", substr(a[i], 2)
        else if (c == "\"" || c == "/") printf "%s", a[i]
        else printf "\\%s", a[i]
      }
    }
    BEGIN { RS = "\""; f = ENVIRON["YC_FIELD"] }
    found { emit(val); exit }   # another record: the closing quote was really there
    !instr { want = (key == f && $0 ~ /^[ \t\r\n]*:[ \t\r\n]*$/); instr = 1; buf = ""; next }
    {
      n = 0; len = length($0)
      while (n < len && substr($0, len - n, 1) == "\\") n++
      if (want || length(buf) < 256) buf = buf $0 (n % 2 ? "\"" : "")   # other long strings are only skipped
      if (n % 2) next                          # that quote was escaped: still inside the string
      instr = 0
      if (want) { val = buf; found = 1 } else key = buf
    }'
}

# _yc_state KEY: sets YC_V to true/false for "KEY: true" in the state file (first match; false if missing).
_yc_state() {
  YC_V=false
  local line
  _yc_state_file
  [ -f "$YC_FILE" ] || return 0
  while IFS= read -r line || [ -n "$line" ]; do
    line="${line%$'\r'}"
    if [[ $line =~ ^$1:[[:space:]]*([A-Za-z]*) ]]; then
      [ "${BASH_REMATCH[1]}" = true ] && YC_V=true
      return 0
    fi
  done < "$YC_FILE"
}
yc_state_key() { _yc_state "$1"; echo "$YC_V"; }
yc_state_get() { yc_state_key approved; }

# yc_state_set APPROVED [CONFIG_OK] [LAST] [NOTE]
# LAST: what Claude's last message did. "asked" = asked for `go`, "open" = left a [Decision] open.
# NOTE=true: the current turn was started by a background-task notification, not by the user.
yc_state_set() {
  _yc_state_file
  local asked=false open=false
  case "$3" in asked) asked=true ;; open) open=true ;; esac
  [ -d "${YC_FILE%/*}" ] || mkdir -p "${YC_FILE%/*}" || return 1
  printf 'approved: %s\nconfig_ok: %s\nasked: %s\nopen: %s\nnote: %s\n' "$1" "${2:-false}" "$asked" "$open" "${4:-false}" > "$YC_FILE"
}
# yc_last: prints the stored LAST.
yc_last() {
  _yc_state open; [ "$YC_V" = true ] && { echo open; return; }
  _yc_state asked; [ "$YC_V" = true ] && echo asked
}
