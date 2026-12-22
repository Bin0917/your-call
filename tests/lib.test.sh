# shellcheck shell=bash
. "$ROOT/hooks/lib.sh" 2>/dev/null || true

cfg() { mkdir -p "$CLAUDE_PROJECT_DIR/.your-call"; printf "$1" > "$CLAUDE_PROJECT_DIR/.your-call/config"; }

test_root_uses_project_dir() { CLAUDE_PROJECT_DIR=/x; assert_eq /x "$(yc_root)" "project dir"; }
test_root_falls_back_to_pwd() { unset CLAUDE_PROJECT_DIR; assert_eq "$PWD" "$(yc_root)" "pwd"; }
test_get_missing_file() { assert_eq "" "$(yc_get enabled)" "no file"; }
test_get_key() { cfg 'enabled: true\n'; assert_eq true "$(yc_get enabled)" "key"; }
test_get_trims_and_crlf() { cfg 'level:   beginner  \r\n'; assert_eq beginner "$(yc_get level)" "trim"; }
test_get_missing_key() { cfg 'enabled: true\n'; assert_eq "" "$(yc_get level)" "missing key"; }
test_enabled_true() { cfg 'enabled: true\n'; assert_exit 0 "enabled" -- yc_enabled; }
test_enabled_upper() { cfg 'enabled: TRUE\n'; assert_exit 0 "upper" -- yc_enabled; }
test_enabled_false() { cfg 'enabled: false\n'; assert_exit 1 "false" -- yc_enabled; }
test_enabled_no_config() { assert_exit 1 "no config" -- yc_enabled; }
test_json_simple() { assert_eq go "$(json_str '{"prompt":"go"}' prompt)" "simple"; }
test_json_escaped_quote() { assert_eq 'say "hi"' "$(json_str '{"prompt":"say \"hi\""}' prompt)" "quote"; }
test_json_windows_path() { assert_eq 'C:\a\b.md' "$(json_str '{"file_path":"C:\\a\\b.md"}' file_path)" "path"; }
test_json_korean() { assert_eq 구현해 "$(json_str '{"prompt":"구현해"}' prompt)" "korean"; }
test_json_newline() { assert_eq $'a\nb' "$(json_str '{"prompt":"a\nb"}' prompt)" "newline"; }
test_json_unterminated() {
  assert_eq "" "$(json_str '{"prompt":"go' prompt)" "no closing quote"
  assert_eq "" "$(json_str '{"prompt":"go\"' prompt)" "escaped quote at the end"
}
test_json_missing_field() { assert_eq "" "$(json_str '{"prompt":"go"}' other)" "missing"; }
test_json_field_inside_value() {
  assert_eq Bash "$(json_str '{"prompt":"x \"tool_name\":\"Edit\"","tool_name":"Bash"}' tool_name)" "inside value"
}
test_json_spaces_after_colon() { assert_eq go "$(json_str '{"prompt" : "go"}' prompt)" "spaces"; }
test_state_default_false() { assert_eq false "$(yc_state_get)" "default"; }
test_state_roundtrip() {
  yc_state_set true; assert_eq true "$(yc_state_get)" "set true"
  yc_state_set false; assert_eq false "$(yc_state_get)" "set false"
}
test_json_large_input() {
  # The JSON is built in a variable: bash 3.2 misreads \" inside "$(...)".
  local big json; big="$(head -c 300000 /dev/zero | tr '\0' 'a')"
  json='{"content":"'"$big"'","tool_name":"Bash"}'
  assert_eq Bash "$(json_str "$json" tool_name)" "large payload"
  big="$(head -c 200000 /dev/zero | tr '\0' 'a' | sed 's/aaaaaaaaaa/a\\"b\\\\c\\n/g')"   # code-like: full of escapes
  json='{"content":"'"$big"'","file_path":"x.js"}'
  assert_eq x.js "$(json_str "$json" file_path)" "large, many escapes"
}

test_state_key_roundtrip() {
  assert_eq false "$(yc_state_key config_ok)" "missing"
  yc_state_set false true; assert_eq false "$(yc_state_get)" "approved"; assert_eq true "$(yc_state_key config_ok)" "co"
  yc_state_set true; assert_eq true "$(yc_state_get)" "approved2"; assert_eq false "$(yc_state_key config_ok)" "co cleared"
}
test_state_crlf_and_config_crlf() {
  mkdir -p .your-call; printf 'approved: true\r\nconfig_ok: true\r\n' > .your-call/state
  assert_eq true "$(yc_state_get)" "crlf"; assert_eq true "$(yc_state_key config_ok)" "crlf co"
  printf 'enabled:  TRUE  \r\n' > .your-call/config; yc_enabled || fail "enabled TRUE crlf"
}

test_root_walks_up_and_terminates() {
  local d
  mkdir -p .your-call x/y; : > .your-call/config; local top=$PWD
  CLAUDE_PROJECT_DIR="$top/x/y"; assert_eq "$top" "$(yc_root)" "posix"
  if command -v cygpath >/dev/null; then
    CLAUDE_PROJECT_DIR="$(cygpath -w "$top/x/y")"; assert_eq "$(cygpath -m "$top")" "$(yc_root)" "backslashes"
    CLAUDE_PROJECT_DIR="$(cygpath -m "$top/x/y")"; assert_eq "$(cygpath -m "$top")" "$(yc_root)" "drive with slashes"
  fi
  rm -r .your-call
  for d in / // C: 'C:\' C:/ 'C:\nope\a' C:/nope/a /nope/a nope . '\\srv\share\a' //srv/share; do
    CLAUDE_PROJECT_DIR="$d"; assert_eq "$d" "$(yc_root)" "falls back to the start [$d]"
  done
}

test_json_escapes_at_string_ends() {
  assert_eq 'a\' "$(json_str '{"x":"a\\","k":"v"}' x)" "escaped backslash before the closing quote"
  assert_eq v "$(json_str '{"x":"a\\","k":"v"}' k)" "next key"
  assert_eq '"' "$(json_str '{"x":"\""}' x)" "only a quote"
  assert_eq '' "$(json_str '{"x":"","k":"v"}' x)" "empty value"
  assert_eq v "$(json_str '{"x":"","k":"v"}' k)" "after an empty value"
  assert_eq v "$(json_str '{"k":null,"a":["k","k"],"k" : "v"}' k)" "a value equal to the key name"
}

test_enabled_written_by_other_tools() {
  local v
  for v in '\xef\xbb\xbfenabled: true\r\n' '\xff\xfee\0n\0a\0b\0l\0e\0d\0:\0 \0t\0r\0u\0e\0\r\0\n\0' 'enabled: true # on\n' 'enabled: "true"\n' 'Enabled: true\n' 'enabled: yes\n' 'level: beginner\n' 'enabled: maybe\n' ''; do
    cfg "$v"; yc_enabled 2>/dev/null || fail "should be on: $v"
  done
  for v in 'enabled: false\n' 'enabled: false # later\n' 'enabled: "off"\r\n' '\xef\xbb\xbfenabled: no\n' 'ENABLED: False\n'; do cfg "$v"; yc_enabled && fail "should be off: $v"; done
  return 0
}
test_json_backslash_runs() {
  assert_eq 'a\\nb' "$(json_str '{"x":"a\\\\nb"}' x)" "two backslashes then n"
  assert_eq $'\\\n\\' "$(json_str '{"x":"\\\n\\"}' x)" "mixed run"
  assert_eq '\u00e9' "$(json_str '{"x":"\u00e9"}' x)" "unknown escape kept"
}
