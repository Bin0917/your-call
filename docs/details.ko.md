# your-call 자세히 보기

[English](details.md) | 한국어

[README](../README.ko.md)에서 뺀 내용을 모두 모았습니다. 처음 쓸 때는 읽지 않아도 됩니다.

- [설정과 파일](#설정과-파일)
- [승인 규칙 자세히](#승인-규칙-자세히)
- [lock과 unlock](#lock과-unlock)
- ["네가 정해"라고 하면](#네가-정해라고-하면)
- [구성](#구성)
- [알려진 한계](#알려진-한계)
- [비슷한 프로젝트와 다른 점](#비슷한-프로젝트와-다른-점)

## 설정과 파일

`/your-call:setup`은 한 번에 하나씩 세 가지를 묻습니다. 수준(`beginner` / `senior`), 학습 기록(on / off), 지금 켤지 여부입니다. 답을 받으면 `.your-call/config`를 만들고 `.gitignore`에 `.your-call/`을 넣습니다. 폴더는 git 최상위에 생기고, git을 쓰지 않으면 작업 폴더에 생깁니다. 하위 폴더에서 연 세션도 같은 폴더를 씁니다.

프로젝트의 `.your-call/`에는 이런 파일이 있습니다.

- `config`: 설정입니다. `/your-call:setup`이나 `/your-call:exit`를 실행한 턴에만 Claude가 고칠 수 있고, `go`로는 풀리지 않습니다.
- `decisions.md`: 어떤 결정을 누가 했고 코드 몇 번째 줄에 있는지 남깁니다.
- `learning.md`: 답변 채점 결과와 관련 개념을 남깁니다. 학습 기록을 켰을 때만 생깁니다.
- `state-<세션 id>`: 세션마다 하나씩 있는 승인 상태 파일입니다. hook이 관리하고 일주일쯤 지나면 지웁니다.

내려받은 저장소로 써 보려면 `claude --plugin-dir /path/to/your-call`을 실행하세요.

## 승인 규칙 자세히

메시지 전체가 승인이어야 합니다. 승인 표현에 `ok`, `please`, `네`, `그럼` 같은 말을 붙여도 되고, 대소문자와 문장부호, 가벼운 이모지는 무시합니다. 다른 말이나 `?`, 망설이는 이모지가 섞이면 계속 잠겨 있습니다. 승인은 입력한 세션에만 적용되고, 같은 프로젝트의 다른 세션은 따로 잠겨 있습니다.

- 풀리는 말: `go`, `ok, go ahead`, `let's do it`, `start`, `lgtm 👍`, `진행해`, `네 구현해주세요`, `시작해`, `가자`, `ㄱㄱ`, `승인`, `/your-call:go`
- 안 풀리는 말: `go?`, `ok`, `네`, `continue`, `계속해`, `B, and go`, `go but skip tests`, `구현 좋아요`, `그대로 가자`, `great start`, `/your-call:go now`

`[결정]` 질문이 남아 있으면 어떤 말로도 풀리지 않습니다. `go`라고 하면 질문을 다시 하고, `응 그렇게 해`는 질문의 답으로 받아들입니다. `/your-call:go`만 예외입니다. 결정이 모두 끝나면 Claude가 `go`를 요청하고, 그때부터는 다른 승인 표현도 통합니다.

승인은 질문이 있을 때만 통합니다. Claude가 아무것도 묻지 않았으면 `go` 하나만 보내도 풀리지 않고, 대신 결정을 묻기 시작합니다. 그때도 강제로 풀려면 `/your-call:go`를 씁니다.

## lock과 unlock

your-call은 기본이 잠금(lock)입니다. 이게 Claude가 결정을 하나씩 묻는 모드예요. 두 명령으로 잠금과 열림을 오갑니다.

- `/your-call:unlock` — 이번 작업 하나만 질문 없이 진행합니다. your-call이 꺼진 것처럼 Claude가 바로 합니다. 턴이 끝나면 저절로 다시 잠겨서, 다음 작업은 또 묻습니다.
- `/your-call:lock` — 작업이 끝나길 기다리지 않고 바로 다시 묻는 모드로 돌아갑니다.

이건 `/your-call:exit`와 다릅니다. `exit`는 `/your-call:setup`으로 다시 켤 때까지 모든 세션에서 your-call을 끕니다. `unlock`은 작업 하나, `exit`는 다시 켤 때까지예요.

승인은 그 턴이 끝나면 사라집니다. 백그라운드에서 돌린 작업이 남아 있으면 그동안은 유지됩니다. 대화가 자동으로 압축되거나 백그라운드 작업 하나가 끝났다고 해서 사라지지는 않습니다.

## "네가 정해"라고 하면

세 번까지는 거절하고, 두 번째와 세 번째에는 힌트를 줍니다. 네 번째에는 Claude가 고른 뒤 `delegated`로 표시하고, 승인받기 전에 무엇을 골랐는지 설명합니다.

## 구성

- `hooks/`: `SessionStart`와 `SubagentStart`는 핵심 규칙을 넣고, `UserPromptSubmit`은 이번 턴이 승인됐는지 기록합니다. `PreToolUse`는 승인 전까지 `Edit`, `Write`, `MultiEdit`, `NotebookEdit`, 파일을 쓰는 `Bash`와 `Monitor` 명령, 모든 `PowerShell` 명령을 막습니다. `[your-call decisions]` 블록이 없는 `Agent`/`Task` 위임은 언제나 막습니다. Claude가 쓰는 계획과 메모리 파일(`~/.claude/plans/`, `~/.claude/projects/*/memory/`)은 막지 않습니다.
- `skills/`: 전체 방법을 담은 `your-call`과 `gate`, `grade`, `explain`, `log`, 그리고 명령어 `setup`, `go`, `unlock`, `lock`, `review`, `exit`입니다.
- `tests/`: hook 단위 테스트입니다(`bash tests/run.sh`).
- `evals/`: 작은 예제 프로젝트에서 직접 돌려 보는 시나리오 90개입니다.

## 알려진 한계

- Bash 명령이 파일을 쓰는지는 어림짐작으로 판단합니다. `python -c ...`, Bash에서 실행한 `powershell -c ...`, `npm run <script>`는 잡지 못합니다. `rg`, `grep`, `git log` 같은 평범한 검색과 읽기는 무엇을 찾든 통과합니다. 다만 `>`나 `rm` 같은 글자가 들어간 드문 읽기 명령(`awk '$1 > 3'`)은 잘못 막힐 수 있습니다. 안전한 쪽으로 틀리는 경우입니다.
- 파일을 쓰는 MCP 도구(`mcp__*`)는 막지 않습니다.
- 작업 파일을 건드리지 않는 git 명령(`git add`, `git push`, `git tag`, `git config`)은 잠겨 있어도 막지 않습니다.
- 이름이 `.your-call`인 폴더는 프로젝트 최상위가 아니어도 your-call 폴더로 봅니다. 그 안에서 `state*`와 `config`를 뺀 파일은 승인 없이 Edit/Write로 고칠 수 있습니다.
- `.your-call`이라는 이름이 들어 있고 쓰기로 보이는 셸 명령은 승인된 턴에도 막습니다. 같은 어림짐작을 쓰기 때문에 `python -c`로는 설정이나 승인 파일을 바꿀 수 있습니다. 변수나 와일드카드로 이름을 숨기거나 이름을 아예 쓰지 않는 명령도 잡지 못합니다. 예를 들어 승인된 턴에 `git clean -fdx`를 실행하면 `.your-call/`이 지워지고, 그 프로젝트에서는 플러그인이 꺼집니다.
- `.your-call`이 쓰기로 보이는 단어와 함께 나오면 읽기 명령도 잘못 막힐 수 있습니다. `npm ci && cat .your-call/decisions.md`나 `.your-call`을 언급한 커밋 메시지가 그렇습니다.
- 메시지 전체가 승인이어야 합니다. "B로 하고 go"는 답으로만 기록되고 잠금은 풀리지 않으니 `go`나 `/your-call:go`만 따로 보내세요. 정해진 표현만 알아듣기 때문에 `진헹해` 같은 오타나 낯선 표현도 풀리지 않습니다. 그럴 땐 `go`를 보내면 됩니다.
- hook은 Claude의 마지막 메시지에 `[결정]` 표시와 `go` 요청이 있는지 보고 답변과 승인을 구분합니다. Claude가 표시 없이 질문하면서 같은 메시지에 `go`를 언급하면 `응 그렇게 해`로도 그 턴이 풀립니다. 반대로 남은 결정이 없는데 표시를 인용하면, `/your-call:go`를 보내거나 Claude가 다시 요청할 때까지 `go`가 통하지 않습니다.
- 개발 서버처럼 끝나지 않는 백그라운드 작업이 있으면 다음 메시지를 보낼 때까지 승인이 유지됩니다.
- `senior`는 아직 `beginner`와 똑같이 동작합니다.
- 실제 세션은 Windows에서만 확인했습니다. Linux와 macOS(bash 3.2)에서는 CI에서 hook 테스트가 통과하지만 실제 세션은 아직 돌려 보지 않았습니다. 확인 기록은 [`evals/README.md`](../evals/README.md)에 있습니다.
- 규칙은 지시문과 hook으로 되어 있습니다. 수정 잠금은 hook이 강제하지만, "정하지 말고 묻기"는 모델이 skill을 잘 따라야 지켜집니다.

## 비슷한 프로젝트와 다른 점

| 프로젝트 | 하는 일 | your-call |
|---------|--------------|-----------|
| [bevibing/socrates-skill](https://github.com/bevibing/socrates-skill) | 질문을 던져 스스로 답을 찾게 하는 소크라테스식 학습 skill | 결정을 사용자에게 맡기고 승인 전까지 수정을 막습니다. |
| [deniz-miro/claude-learn-skill](https://github.com/deniz-miro/claude-learn-skill) | 바이브 코더를 위한 소크라테스식 코딩 튜터 | 지금 하는 작업에서 동작에 관한 결정을 하나씩 묻고 수정을 막습니다. |
| [saksham10arora-dotcom/claude-teach-me](https://github.com/saksham10arora-dotcom/claude-teach-me) | 코드가 바뀐 턴이 끝나면 그 변경에 대해 한 가지를 질문 | 코드를 쓰기 전에 묻고, 그 답대로 구현합니다. |
