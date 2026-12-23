#!/usr/bin/env bash
# your-call PreToolUse hook. Exit 0 = allow, exit 2 = block (reason on stderr).
# Hot path: builtins only until a guarded tool needs a field parsed.
HERE="${BASH_SOURCE[0]%/*}"; [ "$HERE" = "${BASH_SOURCE[0]}" ] && HERE=.
. "$HERE/lib.sh" 2>/dev/null || exit 0
yc_enabled || exit 0

IFS= read -r -d '' in || true
block() { printf '%s\n' "$1" >&2; exit 2; }
NOAPPROVAL='your-call blocked this: no implementation approval this turn. Ask the open decision, or ask the user to reply "go" once decisions are settled.'
UNREADABLE='your-call blocked this: could not read the tool call (fail closed).'

NOSHELL='your-call blocked this: .your-call/ (settings, approval state) cannot be changed from a shell, approved or not. Reading is fine. Write the log files with Edit or Write; ask the user to run /your-call:setup or /your-call:exit to change the config.'

# only_reads CMD: true if every part of the command is a known reader (rg, git log, ...), so words
# like "patch" or ">" in what it searches for do not count. Anything unusual returns false.
only_reads() {
  local c="$1" m seg w nl=$'\n' re="('[^']*'|\"([^\"\\]|\\\\.)*\")"
  [ ${#c} -le 4000 ] || return 1
  while [[ $c =~ $re ]]; do   # quoted text becomes Q, unless the shell would run something in it
    m="${BASH_REMATCH[1]}"
    [[ $m != \"* || ( $m != *'$('* && $m != *'`'* ) ]] || return 1
    c="${c%%"$m"*}Q${c#*"$m"}"
  done
  [[ $c != *[\>\<\`\\\'\"]* && $c != *'$('* ]] || return 1
  c="${c//[;|&]/$nl}"
  while IFS= read -r seg || [ -n "$seg" ]; do
    seg="${seg#"${seg%%[![:space:]]*}"}"; seg="${seg%$'\r'}"
    w="${seg%%[[:space:]]*}"
    case "$w" in
      ""|cd|ls|cat|head|tail|wc|cut|tr|grep|egrep|fgrep|diff|cmp|file|stat|pwd|echo|true|which|whereis|type|man|basename|dirname|realpath|jq) ;;
      rg) [[ $seg != *--pre* ]] || return 1 ;;
      git) re='^git([[:space:]]+(-C[[:space:]]+[^[:space:]]+|--no-pager|-P))*[[:space:]]+(log|show|diff|status|grep|blame|shortlog|describe|rev-parse|ls-files|stash[[:space:]]+(list|show))([[:space:]]|$)'
        [[ $seg =~ $re && $seg != *--output* && $seg != *--open-files* && $seg != *" -O"* ]] || return 1 ;;
      *) return 1 ;;
    esac
  done <<< "$c"
}

# shell_writes CMD: does this command look like it writes?
# ponytail: heuristic, listed in docs/details.md Known limits (interpreter one-liners and npm scripts are not covered;
# read-only commands with ">" in quotes are falsely blocked, which fails safe).
shell_writes() {
  local c="$1" u re
  [[ $c == *">"* ]] && return 0
  c="${c//"\\"$'\n'/ }"   # line continuations
  local S='[[:space:]]+' B='[[:blank:]]+' Q="['\"]?" L='(^|[^A-Za-z0-9_.-])'
  local A="([^[:space:]'\"|;&\\]|'[^']*'|\"[^\"]*\"|\\\\.)+"   # one shell word, so text inside quotes is never read as a flag
  local W="tee|rm|rmdir|mv|cp|mkdir|touch|truncate|ln|dd|chmod|chown|patch"
  W="$W|git(\\.exe)?($B(-C|-c|--git-dir|--work-tree|--namespace|--exec-path|--config-env)$B$A|$B-$A)*$B(commit|apply|reset|restore|stash|switch|merge|rebase|cherry-pick|checkout|clean|pull|revert|am|rm|mv|format-patch|branch$B-[dDmMcCf])"
  W="$W|npm${S}(install|i|ci|add|uninstall|remove|rm|update|up|upgrade|dedupe|audit${S}fix)|(yarn|pnpm|bun)${S}(install|i|add|remove|rm|up|update|upgrade)"
  W="$W|pip3?${S}(install|uninstall)|cargo${S}(add|remove|rm|update|install|fix)|(uv|poetry)${S}(sync|add|remove|lock|install|update|pip${S}(install|uninstall|sync))"
  W="$W|go${S}(get|fmt|generate|mod${S}tidy)|gofmt[^|;&]*[[:space:]]-w|prettier[^|;&]*[[:space:]]-w|clang-format[^|;&]*[[:space:]]-i|g?awk[^|;&]*[[:space:]]-i[[:space:]]*inplace"
  W="$W|git[^|;&]*[[:space:]]--output|rsync|robocopy|xcopy|sort[^|;&]*[[:space:]]-o|cmd(\\.exe)?${S}//?c${S}[\"']?(del|erase|rd|rmdir|md|move|copy|ren)"
  re="$L($W)([^A-Za-z0-9_.-]|\$)"
  [[ $c =~ $re ]] && return 0
  # Formatters that rewrite by default, a bare yarn, and words too common to block anywhere but as the command.
  re='(^|[^A-Za-z0-9_.-])(black|isort|rustfmt|ruff[[:space:]]+format|cargo[[:space:]]+fmt)([[:space:]]|$)'
  [[ $c =~ $re && $c != *--check* && $c != *--diff* && $c != *--version* ]] && return 0
  re='(^|[;&|(]|'$'\n'')[[:space:]]*(sudo[[:space:]]+)?(yarn[[:space:]]*($|[;&|])|install[[:space:]]|(gzip|gunzip|bzip2|bunzip2|xz|unxz)[[:space:]])'
  [[ $c =~ $re ]] && { re='zip2?[[:space:]]+-[A-Za-z0-9]*[lct]|xz[[:space:]]+-[A-Za-z0-9]*[lct]'; [[ $c =~ $re ]] || return 0; }
  re='(^|[[:space:]])(--write|--fix|-delete|--in-place)([[:space:]=]|$)'
  [[ $c =~ $re ]] && return 0
  # Flags that make a reader write. Before the letter that matters, a cluster may hold only flags without a value (curl -XPOST is not -O).
  if [[ $c == *sed* || $c == *perl* ]]; then
    re="$L(g?sed($B$A)*$B$Q(-[nErsuzal]*[iI]|--i)|perl($B$A)*$B$Q-[acnpsStTuUwWXl0-9]*i)"
    [[ $c =~ $re ]] && return 0
  fi
  if [[ $c == *curl* ]]; then
    re="${L}curl($B$A)*$B$Q(-[#0-9aBfgGiIjJklLMnNpqRsSvVZ]*[oO]|--out|--remote-n)"
    [[ $c =~ $re ]] && return 0
  fi
  if [[ $c == *wget* ]]; then   # writes a file unless told to use stdout
    u="$c"; re="wget($B$A)*$B(-[A-Za-z]*O[[:blank:]]*-|--output-document[= ]-|--spider)([[:space:]]|\$)"
    while [[ $u =~ $re ]]; do u="${u/"${BASH_REMATCH[0]}"/}"; done
    re="${L}wget$B$Q(-|\\\$|https?:|ftp:)"
    [[ $u =~ $re ]] && return 0
  fi
  if [[ $c == *unzip* || $c == *tar* ]]; then
    re="$L(unzip$B(-[^lptvzZ[:space:]]|[^-[:space:]])|(bsd)?tar(($B$A)*$B(-[A-Za-z]*[xcru]|--(extract|get|create|append|update))|$B[vzjJfpkmwShPao]*[xcru][vzjJfpkmwShPao]*$B))"
    [[ $c =~ $re ]] && return 0
  fi
  return 1
}

# touches_your_call CMD WRITES: a command that names .your-call and writes, or moves into it (later commands would not name it).
touches_your_call() {
  local re r=1
  shopt -s nocasematch
  if [[ $1 == *.your-call* || $1 == *your-c~* ]]; then   # your-c~1 is its Windows short name
    re='(^|[^A-Za-z0-9_.-])(cd|chdir|pushd|sl|set-location|push-location)[[:blank:]]+[^|;&'$'\n'']*(\.your-call|your-c~)'
    if [ "$2" = true ] || [[ $1 =~ $re ]]; then r=0
    elif [ "$tool" = PowerShell ]; then
      re='(^|[^A-Za-z0-9_.-])((set|add|clear|remove|new|move|copy|rename)-(content|item|itemproperty|acl)|out-file|tee-object|export-[a-z]+|-outfile|sc|ac|clc|ni|ri|mi|ci|cpi|rni|sp|del|erase|rd|md|ren|move|copy)([^A-Za-z0-9_.-]|$)|::[[:space:]]*(write|append|create|delete|move|copy|replace|open|set|encrypt)'
      [[ $1 =~ $re ]] && r=0
    fi
  fi
  shopt -u nocasematch
  return $r
}

_yc_field "$in" tool_name; tool="$YC_V"
[ -n "$tool" ] || block "$UNREADABLE"

case "$tool" in
  Edit|Write|MultiEdit|NotebookEdit)
    _yc_session "$in"
    _yc_state approved; approved=$YC_V
    p="$(json_str "$in" file_path)"; [ -n "$p" ] || p="$(json_str "$in" notebook_path)"
    [ -n "$p" ] || block "$UNREADABLE"
    p="${p//\\//}"
    while [[ $p == *//* ]]; do p="${p//\/\///}"; done
    while [[ $p == */./* ]]; do p="${p//\/.\///}"; done
    p="${p#./}"; p="${p%/}"
    shopt -s nocasematch   # NTFS/APFS are case-insensitive
    up='/[. ]*\.\.[. ]*/'; [[ "/$p/" =~ $up ]] && up=true || up=false
    if [[ $p == .your-call/* || $p == */.your-call/* ]]; then
      # ponytail: matches any dir named .your-call, not only the project root's; tighten if it matters.
      [ $up = true ] && block "$NOAPPROVAL"
      n="${p##*/}"; n="${n%%:*}"   # NTFS ADS: state::$DATA is state
      while [[ $n == *. || $n == *" " ]]; do n="${n%?}"; done   # Windows drops trailing dots/spaces
      case "$n" in
        state*) block 'your-call blocked this: the approval state files are managed by the hooks, not by Claude.' ;;
        config) _yc_state config_ok
          [ "$YC_V" = true ] || block 'your-call blocked this: .your-call/config changes only in a turn the user starts with /your-call:setup or /your-call:exit. "go" does not unlock it.' ;;
      esac
      exit 0
    fi
    # Other Windows spellings of the same directory (trailing dots, stream suffix, short name).
    re='(^|/)(\.your-call[. ]*(:[^/]*)?|your-c~[0-9]+[^/]*)/'
    [[ $p =~ $re ]] && block 'your-call blocked this: write the path as plain .your-call/<file>.'
    [ "$approved" = true ] && exit 0
    # Claude's own plan and memory files, only directly under the user's home.
    if [[ $up = false && $p == */.claude/* ]]; then
      drive='^/([a-z])/(.*)$'
      [[ $p =~ $drive ]] && p="${BASH_REMATCH[1]}:/${BASH_REMATCH[2]}"
      for h in "$HOME" "$USERPROFILE"; do
        h="${h//\\//}"; h="${h%/}"; [ -n "$h" ] || continue
        [[ $h =~ $drive ]] && h="${BASH_REMATCH[1]}:/${BASH_REMATCH[2]}"
        [[ $p == "$h"/.claude/* ]] || continue
        re='^(plans|projects/[^/]+/memory)/.'
        [[ ${p:${#h}+9} =~ $re ]] && exit 0
      done
    fi
    block "$NOAPPROVAL"
    ;;
  Bash|Monitor|PowerShell)
    _yc_session "$in"
    _yc_state approved; approved=$YC_V
    if [ "$approved" = true ]; then   # approved: only .your-call/ stays protected
      shopt -s nocasematch
      [[ $in == *.your-call* || $in == *your-c~* ]] || exit 0
      shopt -u nocasematch
    fi
    cmd="$(json_str "$in" command)"; [ -n "$cmd" ] || block "$UNREADABLE"
    cmd="${cmd//"2>&1"/}"; cmd="${cmd//">&2"/}"
    re='[0-9]*>[[:space:]]*/dev/null'
    [ "$tool" = PowerShell ] && re='[0-9*]*>[[:space:]]*\$[Nn][Uu][Ll][Ll]'
    while [[ $cmd =~ $re ]]; do cmd="${cmd/"${BASH_REMATCH[0]}"/}"; done
    re='([[:space:]]-[A-Za-z]*)o[[:space:]]+/dev/null'   # curl -s -o /dev/null
    if [[ $cmd == *curl* && $cmd =~ $re ]]; then   # no quotes in the replacement: bash 3.2 would keep them
      m="${BASH_REMATCH[0]}"; cmd="${cmd%%"$m"*}${BASH_REMATCH[1]}${cmd#*"$m"}"
    fi
    writes=true
    if [ "$tool" != PowerShell ] && only_reads "$cmd"; then writes=false
    elif ! shell_writes "$cmd"; then writes=false; fi
    touches_your_call "$cmd" $writes && block "$NOSHELL"
    [ "$approved" = true ] && exit 0
    [ "$tool" = PowerShell ] && block "$NOAPPROVAL PowerShell stays blocked until then; for read-only work use Bash, Read, Grep or Glob."
    [ $writes = true ] && block "$NOAPPROVAL For read-only work use Read, Grep or Glob."
    exit 0
    ;;
  Agent|Task)
    case "$(json_str "$in" prompt)" in *'[your-call decisions]'*) exit 0 ;; esac
    block 'your-call blocked this delegation: include a "[your-call decisions]" block listing only confirmed decisions (or "none yet" for read-only research), and tell the subagent to stop and return on any new decision.'
    ;;
esac
exit 0
