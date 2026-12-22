# shellcheck shell=bash
. "$ROOT/hooks/lib.sh" 2>/dev/null || true

gon() { mkdir -p "$CLAUDE_PROJECT_DIR/.your-call"; printf 'enabled: true\n' > "$CLAUDE_PROJECT_DIR/.your-call/config"; }
gapprove() { yc_state_set true; }
# run_guard JSON -> $code, $err
run_guard() { err="$(printf '%s' "$1" | bash "$ROOT/hooks/guard.sh" 2>&1 >/dev/null)"; code=$?; }
# jq-free JSON builders (args must not contain quotes/backslashes unless pre-escaped)
tj() { printf '{"tool_name":"%s","tool_input":{"%s":"%s"}}' "$1" "$2" "$3"; }
want() { # CODE JSON MSG
  run_guard "$2"; assert_eq "$1" "$code" "$3"
}
bash_cmd() { want "$1" "$(tj Bash command "$2")" "Bash [$2]"; }

test_disabled_allows_everything() {
  want 0 "$(tj Edit file_path src/a.ts)" "edit"
  want 0 "$(tj Bash command 'rm -rf /x')" "bash"
  want 0 "$(tj Agent prompt 'build login')" "agent"
  gon; yc_state_set true; printf 'enabled: false\n' > .your-call/config
  want 0 "$(tj Edit file_path src/a.ts)" "stale approved + disabled"
}
test_bad_stdin_blocks() { gon; want 2 "garbage" "garbage"; want 2 "" "empty"; }
test_truncated_input_blocks() {
  gon
  want 2 '{"tool_name":"Bash","tool_input":{"command":"rm -rf x' "bash"
  gapprove; want 2 '{"tool_name":"Write","tool_input":{"file_path":".your-call/state' "state, approved"
}
test_missing_tool_name_blocks() { gon; want 2 '{"tool_input":{}}' "no tool_name"; }
test_read_tools_allowed() {
  gon
  for t in Read Grep Glob WebSearch mcp__x__y; do want 0 "$(tj $t pattern foo)" "$t"; done
}
test_edit_blocked_unapproved() {
  gon; run_guard "$(tj Edit file_path src/a.ts)"
  assert_eq 2 "$code" "edit"
  assert_contains "$err" "your-call blocked this: no implementation approval this turn." "prefix"
  assert_contains "$err" 'reply "go"' "go"
}
test_write_multi_notebook_blocked() {
  gon
  want 2 "$(tj Write file_path src/a.ts)" "Write"
  want 2 "$(tj MultiEdit file_path src/a.ts)" "MultiEdit"
  want 2 "$(tj NotebookEdit notebook_path n.ipynb)" "NotebookEdit"
  want 2 '{"tool_name":"Write","tool_input":{}}' "no path"
}
test_edit_allowed_approved() { gon; gapprove; want 0 "$(tj Edit file_path src/a.ts)" "edit"; }
test_log_path_allowed() { gon; want 0 "$(tj Write file_path .your-call/decisions.md)" "rel"; want 0 "$(tj Write file_path ./.your-call/decisions.md)" "dot-rel"; }
test_log_path_abs_posix() { gon; want 0 "$(tj Write file_path /home/u/p/.your-call/learning.md)" "abs"; }
test_log_path_windows() { gon; want 0 "$(tj Write file_path 'C:\\Users\\u\\p\\.your-call\\decisions.md')" "win"; }
test_log_path_traversal() {
  gon
  want 2 "$(tj Write file_path .your-call/../src/a.ts)" "trav"
  want 2 "$(tj Write file_path 'C:\\p\\.your-call\\..\\src\\a.ts')" "win trav"
  want 2 "$(tj Write file_path /p/.your-call/x/../../src/a.ts)" "deep trav"
}
test_log_lookalike() {
  gon
  want 2 "$(tj Write file_path src/.your-call-notes.md)" "dash"
  want 2 "$(tj Write file_path x.your-call/y)" "prefix"
  want 2 "$(tj Write file_path .your-call)" "dir itself"
}
test_bash_readonly_allowed() {
  gon
  local c
  for c in "ls -la" "git status" "grep -rn foo ." "npm test 2>&1 | head -50" "cat a >/dev/null" \
           "node x.js 2>/dev/null" "git log --oneline" "git diff >&2" "ls &>/dev/null" "cat a 1>/dev/null" "git add -n ."; do
    bash_cmd 0 "$c"
  done
}
test_bash_writes_blocked() {
  gon
  local c
  for c in "echo x > a.txt" "cat >> b" "echo y | tee c" "sed -i 's/a/b/' f" "sed -i.bak s/a/b/ f" "perl -pi -e s/a/b/ f" \
           "rm -rf build" "mv a b" "cp a b" "mkdir d" "touch f" "truncate -s0 f" "ln -s a b" "dd if=a of=b" \
           "npm install lodash" "npm i" "yarn add x" "pnpm add x" "pip install x" "cargo add x" "go get x" \
           "git commit -m x" "git apply p.diff" "git reset --hard" "git checkout -- f" "git restore f" \
           "ls && rm x" "ls; mv a b" "cat a 2>&1 > out" "echo x 2>/dev/null > f" "/bin/rm x"; do
    bash_cmd 2 "$c"
  done
  run_guard "$(tj Bash command 'rm x')"
  assert_contains "$err" "your-call blocked this: no implementation approval this turn." "msg"
}
test_bash_word_boundary() {
  gon
  local c
  for c in "npm run format" "echo cpu" "grep rmdir_test x" "ls ./mvn" "git add ." "cat rm.txt" "echo touched" "git status --short"; do
    bash_cmd 0 "$c"
  done
}
test_bash_allowed_approved() { gon; gapprove; bash_cmd 0 "rm -rf build"; }
test_agent_no_marker_blocked() {
  gon; gapprove
  run_guard "$(tj Agent prompt 'build login')"
  assert_eq 2 "$code" "agent"
  assert_contains "$err" "[your-call decisions]" "msg"
  assert_contains "$err" "your-call blocked this delegation:" "prefix"
}
test_agent_marker_allowed() {
  gon
  want 0 "$(tj Agent prompt '[your-call decisions]\n- none yet\nresearch x')" "marker"
  gapprove
  want 0 "$(tj Agent prompt '[your-call decisions]\n- none yet')" "marker approved"
}
test_task_legacy_name() {
  gon
  want 2 "$(tj Task prompt 'build login')" "Task no marker"
  want 0 "$(tj Task prompt '[your-call decisions]\n- none yet')" "Task marker"
}
test_state_missing_is_unapproved() { gon; want 2 "$(tj Edit file_path src/a.ts)" "no state"; }

# --- self-approval protection ---
test_state_never_writable() {
  gon; gapprove
  want 2 "$(tj Write file_path .your-call/state)" "state approved"
  want 2 "$(tj Edit file_path /p/.your-call/state)" "abs"
  want 2 "$(tj MultiEdit file_path 'C:\\p\\.your-call\\state')" "win"
  want 2 "$(tj Write file_path .your-call//state)" "double slash"
  want 2 "$(tj Write file_path ./.your-call/./state)" "dot seg"
  want 2 "$(tj Write file_path src/../.your-call/state)" "traversal approved"
  want 2 "$(tj Write file_path .YOUR-CALL/STATE)" "case"
  want 2 "$(tj Write file_path '.your-call/state::$DATA')" "ads"
  want 2 "$(tj Write file_path .your-call/state.)" "trailing dot"
  want 2 "$(tj Write file_path '.your-call/state ')" "trailing space"
  printf 'approved: false\n' > .your-call/state
  want 2 "$(tj Write file_path .your-call/state)" "state unapproved"
}
test_config_needs_config_ok() {
  gon
  want 2 "$(tj Write file_path .your-call/config)" "unapproved"
  want 2 "$(tj Write file_path 'C:\\p\\.your-call\\config')" "win unapproved"
  yc_state_set false true
  want 0 "$(tj Write file_path .your-call/config)" "config_ok"
  yc_state_set false false
  want 2 "$(tj Write file_path 'C:\\p\\.your-call\\config::$DATA')" "config ads"
  yc_state_set false true
  want 0 "$(tj Write file_path 'C:\\p\\.your-call\\config')" "win config_ok"
  want 2 "$(tj Write file_path .your-call/state)" "state still blocked with config_ok"
  want 2 "$(tj Write file_path src/a.ts)" "src still blocked with config_ok"
  yc_state_set true false
  want 2 "$(tj Write file_path .your-call/config)" "approval alone is not enough"
  assert_contains "$err" "/your-call:setup" "message points to setup"
}

# --- extended bash write list ---
test_bash_more_writes_blocked() {
  gon
  local c
  for c in "pip3 install x" "npm ci" "npm add x" "npm uninstall x" "npm remove x" "npm rm x" "bun add x" "rmdir d" \
           "git stash" "git switch main" "git merge x" "git rebase main" "git cherry-pick abc" "git checkout main" "git checkout -b x" \
           "chmod +x f" "chown u f" "patch -p1 < x" "go mod tidy" "gofmt -w ." "gofmt -l -w ." \
           "prettier --write ." "eslint --fix src" "find . -delete" "sed --in-place s/a/b/ f" \
           "curl http://x -o f" "curl -O http://x" "wget -O f http://x" "curl http://x --output f"; do
    bash_cmd 2 "$c"
  done
}
test_bash_more_reads_allowed() {
  gon
  local c
  for c in "git status" "git diff" "git log -3" "git branch" "ls -la" "grep -rn foo ." "npm test" "find . -name x" \
           "curl http://x" "npm run build" "gofmt -l ." "git show HEAD" "cat package.json | head" "echo --writeable"; do
    bash_cmd 0 "$c"
  done
}

# --- PowerShell and Monitor ---
test_hooks_json_matches_shell_tools() {
  local m t; m="$(sed -n 's/.*"matcher": "\(Edit[^"]*\)".*/\1/p' "$ROOT/hooks/hooks.json")"
  for t in Edit Write MultiEdit NotebookEdit Bash PowerShell Monitor Agent Task; do
    [[ $t =~ ^($m)$ ]] || fail "matcher misses $t"
  done
}
test_powershell_blocked_unapproved() {
  gon; run_guard "$(tj PowerShell command 'Get-ChildItem')"
  assert_eq 2 "$code" "read-only PowerShell"
  assert_contains "$err" "use Bash, Read, Grep or Glob" "msg"
  gapprove; want 0 "$(tj PowerShell command 'Set-Content a.txt x')" "approved"
}
test_monitor_same_as_bash() {
  gon
  want 0 "$(tj Monitor command 'tail -f app.log')" "read"
  want 2 "$(tj Monitor command 'echo x > a')" "write"
  gapprove; want 0 "$(tj Monitor command 'echo x > a')" "approved"
}
test_bash_block_message_names_read_tools() {
  gon; run_guard "$(tj Bash command 'rm x')"; assert_contains "$err" "use Read, Grep or Glob" "msg"
}

# --- per-session state ---
sj() { printf '{"session_id":"%s","tool_name":"Edit","tool_input":{"file_path":"src/a.ts"}}' "$1"; }
test_guard_reads_own_session_only() {
  gon; echo 'approved: true' > .your-call/state-A
  want 0 "$(sj A)" "own"
  want 2 "$(sj B)" "other session"
  want 2 "$(tj Edit file_path src/a.ts)" "no session_id"
  want 2 "$(sj '../state-A')" "sanitized to a different name"
  rm .your-call/state-A; echo 'approved: true' > .your-call/state
  want 2 "$(sj A)" "shared file is ignored"
  want 0 "$(sj './')" "unusable id falls back"
}
test_guard_session_id_not_fooled_by_content() {
  gon; echo 'approved: true' > .your-call/state-A
  want 2 '{"tool_name":"Edit","tool_input":{"file_path":"a","new_string":"\"session_id\":\"A\" , \\\"session_id\\\":\\\"A\\\""},"session_id":"B"}' "id inside a string"
}
test_session_state_never_writable() {
  gon; echo 'approved: true' > .your-call/state-A
  local f
  for f in .your-call/state-A .your-call/state-new 'C:\\p\\.your-call\\STATE-A' '.your-call/state-A::$DATA' '.your-call/state-A. ' \
           .your-call//state-A .your-call/x/../state-A '.your-call./state-A' '.your-call::$INDEX_ALLOCATION/state-A' 'C:\\p\\YOUR-C~1\\state-A'; do
    want 2 "{\"session_id\":\"A\",\"tool_name\":\"Write\",\"tool_input\":{\"file_path\":\"$f\"}}" "$f"
  done
}

# --- your-call files from a shell, approved or not ---
test_shell_cannot_touch_your_call_files() {
  gon
  local c
  for ok in false true; do
    yc_state_set $ok true
    for c in "echo 'enabled: false' > .your-call/config" "cat x >> .your-call/state-A" "rm -rf .your-call" "rm -r .YOUR-CALL" "sed -i s/true/false/ .your-call/config" \
             "sed -E -i s/true/false/ .your-call/config" "mv .your-call x" "cd .your-call && ls" "rm YOUR-C~1/config" "echo x | tee .your-call/state"; do
      bash_cmd 2 "$c"
      want 2 "$(tj Monitor command "$c")" "Monitor [$c]"
    done
    bash_cmd 0 "cat .your-call/decisions.md"
    bash_cmd 0 "grep -n go .your-call/decisions.md 2>/dev/null | head -5"
    bash_cmd 0 "cd /p && cat .your-call/config"
  done
  run_guard "$(tj Bash command 'rm .your-call/config')"; assert_contains "$err" "/your-call:setup" "msg"
  want 2 '{"tool_name":"Bash","tool_input":{"command":"rm .your-call/config' "truncated, approved"
}
test_powershell_cannot_touch_your_call_files() {
  gon; gapprove
  local c
  for c in "'x' > .your-call/config" 'Set-Content .your-call\\config x' 'set-content .your-call\\config x' 'Remove-Item -Recurse .your-call' 'del .your-call\\config' \
           'ni .your-call\\state-A' '\"x\" | Out-File .your-call\\config' "[IO.File]::WriteAllText('.your-call/config','x')" 'Set-Location .your-call' 'rm .your-call\\config'; do
    want 2 "$(tj PowerShell command "$c")" "PowerShell [$c]"
  done
  want 0 "$(tj PowerShell command 'Get-Content .your-call\\decisions.md')" "read"
  want 0 "$(tj PowerShell command 'Get-Content .your-call\\decisions.md 2>$null')" "read, stderr dropped"
}

# --- writes that used to pass ---
test_bash_hidden_writes_blocked() {
  gon
  local c
  for c in "sed -E -i s/a/b/ f" "sed -n -i p f" "sed -ni p f" "sed 's/a/b/' -i f" "sed -e 's/a b/c/' -i.bak f" "sed -E --in-place=.b s/a/b/ f" "sed '-i' s/a/b/ f" \
           "perl -p -i -e s/a/b/ f" "perl -pi.bak -e s/a/b/ f" "perl -0777pi -e s/a/b/ f" "perl -pe 's/a/b/' -i f" "cat x | sed -E -i s/a/b/ f" 'sed \\\n  -i s/a/b/ f' \
           "git clean -fd" "git pull" "git revert HEAD" "git am x" "git rm x" "git mv a b" \
           "git -C dir commit -m x" "git -C 'my dir' reset --hard" "git -c user.name=x commit -m y" "git --no-pager -C d checkout x" "git --git-dir d/.git clean -f" "git --git-dir=d pull" \
           "curl -sSo f http://x" "curl -sSLo f http://x" "curl -sO http://x" "curl -ofile http://x" "curl -H 'a: b' -Lo f http://x" "curl --remote-name http://x" \
           "wget -qO f http://x" "wget -qOf http://x" "wget http://x" "wget -q http://x" "wget --output-document=f http://x" \
           "unzip a.zip" "unzip -o a.zip -d x" "tar xf a.tar" "tar -xzf a.tgz" "tar zxvf a.tgz" "tar -C d -xf a.tar" "tar --extract -f a.tar" "tar -czf a.tgz d"; do
    bash_cmd 2 "$c"
  done
}
test_bash_lookalike_reads_allowed() {
  gon
  local c
  for c in "sed -n 's/a/b/p' f" "sed -n 's/a -i b/c/p' f" "sed -E 's/x/ -i /' f" "sed -n 5p f | grep -i foo" 'sed -n 5p f\ngrep -i foo f' "sed -es/hi/x/ f" "perl -ne 'print if /-i /' f" "perl -MList::Util -e 1" \
           "git -C dir status" "git --no-pager log -3" "git -c color.ui=never diff" "git merge-base a b" "git log --grep clean-up" \
           "curl -s http://x" "curl -sSL http://x" "curl --compressed http://x" "curl --oauth2-bearer t http://x" "curl -XPOST http://x" "curl -H 'x -o y' http://x" "curl -dfoo http://x" \
           "wget -qO- http://x" "wget -O - http://x" "wget -q -O - http://x | head" "wget --spider http://x" \
           "unzip -l a.zip" "unzip -p a.zip f" "tar -tf a.tar" "tar tzf a.tgz" "tar -tvf x.tar" "grep tar src"; do
    bash_cmd 0 "$c"
  done
}
test_bash_large_command() {
  gon
  local s="sed -n 's/a/b/p' f"; while [ ${#s} -lt 60000 ]; do s="$s it is a -n 'word' x"; done
  bash_cmd 0 "$s"; bash_cmd 2 "$s; rm x"
}

# --- project lookup from a subdirectory ---
test_guard_finds_config_above() {
  gon; mkdir -p a/b
  local top=$PWD
  CLAUDE_PROJECT_DIR="$top/a/b"; want 2 "$(tj Edit file_path x)" "subdirectory"
  CLAUDE_PROJECT_DIR="$top/a/b/"; want 2 "$(tj Edit file_path x)" "trailing slash"
  echo 'approved: true' > "$top/.your-call/state"; want 0 "$(tj Edit file_path x)" "same state file"
  mkdir -p a/.your-call; echo 'enabled: false' > a/.your-call/config
  want 0 "$(tj Edit file_path x)" "nearest wins"
}

# --- Claude's own files ---
test_claude_own_files_allowed() {
  gon; export HOME=/c/Users/u USERPROFILE='C:\Users\u'
  want 0 "$(tj Write file_path 'C:\\Users\\u\\.claude\\plans\\x.md')" "plan, win"
  want 0 "$(tj Edit file_path /c/Users/u/.claude/projects/C--p/memory/MEMORY.md)" "memory, msys"
  want 2 "$(tj Write file_path /c/Users/u/.claude/plans/../settings.json)" "traversal"
  want 2 "$(tj Write file_path /c/Users/u/.claude/projects/p/memory/../x)" "memory traversal"
  want 2 "$(tj Write file_path /c/Users/u/.claude/settings.json)" "settings"
  want 2 "$(tj Write file_path /c/Users/u/.claude/projects/p/x.jsonl)" "not memory"
  want 2 "$(tj Write file_path /c/Users/u/.claude/projects/a/b/memory/x)" "deeper"
  want 2 "$(tj Write file_path /c/Users/v/.claude/plans/x.md)" "other home"
  want 2 "$(tj Write file_path /c/Users/u/proj/.claude/plans/x.md)" "inside a project"
  want 2 "$(tj Write file_path .claude/plans/x.md)" "relative"
  want 2 "$(tj Write file_path /c/Users/u/.claude/plans/.your-call/config)" "your-call rules first"
  export HOME=/home/u USERPROFILE=
  want 0 "$(tj Write file_path /home/u/.claude/plans/x.md)" "posix"
  export HOME=
  want 2 "$(tj Write file_path /.claude/plans/x.md)" "no home"
}

test_reading_about_writes_allowed() {
  gon; local c
  for c in 'grep -rn \"patch\" src' 'grep -rn patch src' 'rg -n touch src' "rg 'rm -rf' ." 'rg \"=>\" src' "grep -rn '->' src | head -20" 'git log --grep=cp' "git log --format='%an <%ae>'" \
    'which patch' 'man cp' 'cat docs/patch-notes.md && ls mv' 'curl -s -o /dev/null -w \"%{http_code}\" http://x' 'git stash list' 'git diff | grep rm' 'cd src && rg cp' 'git -C sub log -S \"rm x\"'; do
    want 0 "$(tj Bash command "$c")" "$c"
  done
}
test_reader_fast_path_is_not_a_hole() {
  gon; local c
  for c in 'grep x f > out' 'grep \"$(rm f)\" x' 'grep \"`rm f`\" x' 'cat a; rm b' 'cat a | tee b' 'git diff --output=f' 'git log --output f' 'sort -o f f' 'echo x >> f' 'cat <(rm f)' "grep 'x' f; cp a b" \
    'git grep x || git clean -f' 'rg x --pre \"rm\" && mv a b' 'cat a\nrm b' 'git -C sub checkout f' 'curl -o /dev/null -o f http://x' 'git stash drop' 'git stash' 'cat a & rm b' '! rm b' 'time rm b'; do
    want 2 "$(tj Bash command "$c")" "$c"
  done
}
test_more_file_writers_blocked() {
  gon; local c
  for c in 'prettier -w .' 'npx prettier -w src' 'go fmt ./...' 'cargo fmt' 'cargo fix' 'npm update' 'npm audit fix' 'pnpm install' 'pnpm i' 'yarn install' 'yarn' 'uv sync' 'uv add x' 'poetry add x' 'cmd /c del x' 'cmd //c \"del x\"' \
    'robocopy a b' 'xcopy a b' 'rsync -a a/ b/' 'gzip f' 'gunzip f.gz' 'git branch -D x' 'isort .' 'black src' 'ruff format .' 'ruff check --fix' 'clang-format -i a.c' 'rustfmt a.rs' 'install a b' 'gawk -i inplace x f' 'git format-patch HEAD~1'; do
    want 2 "$(tj Bash command "$c")" "$c"
  done
  for c in 'git branch' 'git branch -a' 'yarn test' 'pnpm test' 'cargo test' 'cargo fmt --check' 'prettier --check .' 'black --check .' 'go test ./...' 'npm run build' 'uv run pytest' 'gzip -l f.gz' 'npm ls' 'npm audit'; do
    want 0 "$(tj Bash command "$c")" "$c"
  done
}
