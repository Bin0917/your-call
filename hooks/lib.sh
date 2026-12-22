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

# _yc_get KEY: sets YC_V to the value of "KEY: value" in .your-call/config (trimmed, CR stripped).
_yc_get() {
  YC_V=""; YC_F=0
  _yc_root
  local f="$YC_ROOT/.your-call/config" line rest
  [ -f "$f" ] || return 0
  while IFS= read -r line || [ -n "$line" ]; do
    line="${line%$'\r'}"
    [[ $line == "$1"* ]] || continue
    rest="${line#"$1"}"
    [[ $rest =~ ^[[:space:]]*: ]] || continue
    rest="${rest#*:}"
    rest="${rest#"${rest%%[![:space:]]*}"}"
    YC_V="${rest%"${rest##*[![:space:]]}"}"; YC_F=1
    return 0
  done < "$f"
}
yc_get() { _yc_get "$1"; [ "$YC_F" = 1 ] && printf '%s\n' "$YC_V"; return 0; }

yc_enabled() { _yc_get enabled; case "$YC_V" in [Tt][Rr][Uu][Ee]) return 0 ;; esac; return 1; }

# json_str JSON FIELD: unescaped string value of the first key FIELD whose value
# is a string; nothing if that string is never closed (truncated input).
# Keys are told from values by the following ':' (string state is tracked,
# so a quoted "FIELD": inside another string never matches).
# Returns the first matching key at any depth (callers rely on Claude Code's
# field order); \uXXXX escapes are not decoded. JSON goes via stdin, not env/args,
# to stay under the Linux 128 KiB per-string exec limit.
json_str() {
  printf '%s' "$1" | YC_FIELD="$2" awk '
    function readstr(   out, c, n) {  # at s[i]=="\"": decode string, leave i past closing quote
      out = ""; i++
      while (i <= n_) {
        c = substr(s, i, 1)
        if (c == "\\") {
          n = substr(s, i + 1, 1); i += 2
          if (n == "n") out = out "\n"
          else if (n == "t") out = out "\t"
          else if (n == "r") out = out "\r"
          else if (n == "\"" || n == "\\" || n == "/") out = out n
          else out = out "\\" n
        } else if (c == "\"") { i++; return out }
        else { out = out c; i++ }
      }
      open = 1; return ""   # input ended inside the string: truncated, so not a value
    }
    function skipws() { while (substr(s, i, 1) ~ /[ \t\r\n]/) i++ }
    { s = s (NR > 1 ? "\n" : "") $0 }
    END {
      f = ENVIRON["YC_FIELD"]; n_ = length(s); i = 1
      while (i <= n_) {
        if (substr(s, i, 1) != "\"") { i++; continue }
        k = readstr(); skipws()
        if (substr(s, i, 1) != ":") continue
        i++; skipws()
        if (k == f && substr(s, i, 1) == "\"") { v = readstr(); if (!open) printf "%s", v; exit }
      }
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

# yc_state_set APPROVED [CONFIG_OK]: config_ok is written only when given (so default is false).
yc_state_set() {
  _yc_state_file
  [ -d "${YC_FILE%/*}" ] || mkdir -p "${YC_FILE%/*}" || return 1
  printf 'approved: %s\nconfig_ok: %s\n' "$1" "${2:-false}" > "$YC_FILE"
}
