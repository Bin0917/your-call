# your-call 설계 문서

- 날짜: 2026-12-22
- 저장소: `Bin0917/your-call` (공개, MIT)

## 1. 의도

AI에게 코딩은 맡기되, **로직과 서비스 구조는 사용자가 전부 이해하고 결정**하게 만드는 Claude Code 플러그인(스킬북).

한 줄 메시지: **Claude writes the code. Logic? Your call.**

## 2. 목표 / 비목표 / 반목표

**목표**
- Claude가 동작을 바꾸는 결정을 만나면 멈추고 사용자에게 묻는다.
- 사용자의 답을 sound / incomplete / incorrect로 판정하고 짧게 가르친다.
- 구현 후 "이 로직은 이 코드가 담당한다"를 정리해 준다.
- 결정과 학습 이력을 프로젝트 안에 남긴다.
- 주고받기가 빠르다. 질문도 설명도 짧다. 토큰을 아낀다.

**비목표**
- 프로그래밍 언어 문법 교육. (코드 문법은 몰라도 된다. 로직은 알아야 한다.)
- Claude Code 외 런타임 지원. (확장 여지만 남긴다: 런타임 의존 부분은 hook 스크립트에 몰아둔다.)
- 시니어 모드 본 구현. (setup에서 고를 자리만 만든다.)

**반목표 (돌아가도 실패인 것)**
- Claude가 동작을 바꾸는 로직을 **하나라도** 묻지 않고 정한다.
- 질문이 길고 많아서 사용자가 끄게 된다.
- 추천을 슬쩍 섞어 사실상 Claude가 결정한다.

## 3. 제약

- 스킬 본문(SKILL.md 등)은 영어. 사용자와의 대화는 사용자의 언어를 따른다.
- 언어·프레임워크 무관.
- Claude Code 플러그인 형식. GitHub 저장소에서 마켓플레이스로 설치 가능해야 한다 (`/plugin marketplace add Bin0917/your-call`).
- Windows / macOS / Linux 모두 동작. (Claude Code는 Windows에서 Git Bash를 쓰므로 hook은 `.sh`로 충분하다 — pstack이 같은 방식.)
- pstack 등 참고 프로젝트의 문구·파일·브랜딩을 복사하지 않는다.

## 4. 접근법

| 안 | 내용 | 장단점 |
|---|---|---|
| A. 스킬 하나 + hook | 모든 규칙을 SKILL.md 하나에 | 가장 단순. setup 설명까지 매번 읽혀 토큰 낭비 |
| B. 핵심 스킬 + setup/exit + hook | 매 턴 규칙은 한 파일, 일회성 기능만 분리 | 단순하고 견고. 확장 시 쪼개기 필요 |
| **C. 안내판 스킬 + 역할별 스킬 + hook (선택)** | pstack처럼 잘게 쪼갬 | 확장성 최고. 하위 스킬을 안 불러오면 규칙이 빠지는 위험 |

**선택: C + 보완.** 사용자가 "단단하게 개발하자"며 C를 골랐다. C의 위험(하위 스킬 누락)은 **hook이 절대 규칙을 매번 직접 주입**하는 것으로 막는다. 스킬을 하나도 안 불러와도 "임의 결정 금지"는 항상 컨텍스트에 있다. 하위 스킬에는 "어떻게"만 둔다.

## 5. 구성

```
your-call/
  .claude-plugin/
    plugin.json
    marketplace.json          ← 이 저장소 자체를 마켓플레이스로
  hooks/
    hooks.json
    inject.sh                 ← .your-call/config가 on이면 core.md 출력 + 승인 상태 기록
    guard.sh                  ← PreToolUse: 승인 없으면 수정·위임 차단
    core.md                   ← 절대 규칙 (짧게, ~10줄)
  skills/
    your-call/SKILL.md        ← 안내판: 흐름 + 하위 스킬 목차
    setup/SKILL.md
    exit/SKILL.md
    gate/SKILL.md
    grade/SKILL.md
    explain/SKILL.md
    log/SKILL.md
  evals/                      ← 행동 시나리오 md
  README.md
  LICENSE                     ← MIT
```

명령어는 플러그인 네임스페이스로 `/your-call:setup`, `/your-call:exit` 등이 된다.

### 5.1 hook

- **이벤트**: `SessionStart`(startup|resume|clear|compact)와 `UserPromptSubmit` 둘 다.
  - SessionStart: `core.md` 전체 주입.
  - UserPromptSubmit: 한 줄 리마인더만 주입 ("your-call is on: never decide behavior yourself; follow the your-call skill."). *내 판단:* 대화가 길어질수록 에이전트가 덜 묻는 경향이 연구로 확인돼(Ambig-SWE 등) 매 턴 리마인더를 넣되, 토큰 때문에 한 줄로 제한.
- **켜짐 판단**: 프로젝트 루트(`git rev-parse --show-toplevel`, 아니면 cwd)의 `.your-call/config`에 `enabled: true`가 있을 때만 출력. 없으면 아무것도 출력하지 않는다.
- 켜짐 범위는 **프로젝트 단위** (사용자 결정). 한 번 setup하면 exit 전까지 그 프로젝트의 모든 세션에서 켜진다.

### 5.1.1 강제 장치 (사용자 결정: 글이 아니라 hook으로 막는다)

**승인 상태**
- UserPromptSubmit hook이 사용자 메시지 **전체**가 승인인지 본다 (`hooks/approval.sh`: 승인 구절과 `ok`·`네` 같은 군말로만 이루어지고 승인 구절이 하나 이상이면 승인. 모르는 단어나 `?`가 있으면 잠금. `/your-call:go`는 단독일 때만). 승인이면 `.your-call/state`에 `approved: true`, 아니면 `approved: false`.
- 승인은 **그 턴 한정**. 사용자 메시지에서만 생기므로 Claude가 위조할 수 없다. 구현 중 새 결정으로 질문하면 다음 턴은 자동으로 잠긴다 → "게이트 다시 닫기"가 강제된다.

**PreToolUse 차단** (enabled이고 approved가 아닐 때)
- `Edit`, `Write`, `NotebookEdit`: 거부. 단 `.your-call/` 안 파일은 허용 (기록용).
- `Bash`: 파일을 쓰는 흔한 패턴(`>`, `>>`, `tee`, `sed -i`, `mv`, `cp`, `rm` 등)이 보이면 거부. `# ponytail: 휴리스틱이라 우회 가능. 완벽 차단이 필요하면 샌드박스/권한 규칙으로.`
- `Agent`(subagent 위임): 프롬프트에 확정 결정 블록 표시(예: `[your-call decisions]`)가 없으면 거부하고 "확정된 결정만 담아 다시 위임하라"고 안내.
- 거부 메시지는 짧게: 왜 막혔는지 + "결정을 묻거나 사용자 승인을 기다려라".

**subagent** (사용자 결정: 넘기되 확정 결정만, 새 결정이 나오면 돌아온다)
- 위 `Agent` 차단으로 확정 결정 블록이 항상 붙는다.
- subagent의 파일 수정도 같은 PreToolUse hook을 탄다.
- 빌더 확인 사항: 현재 Claude Code에 subagent 시작 시 컨텍스트를 주입하는 hook 이벤트(예: `SubagentStart`)가 있으면 core.md를 거기에도 주입한다. 없으면 생략.

**우선순위** (사용자 결정: your-call이 이긴다)
- core.md 첫 줄: 켜져 있는 동안 "기본값으로 알아서 진행하라 / 사람을 기다리지 마라" 류의 다른 지시보다 your-call이 우선한다.

### 5.2 core.md (절대 규칙 — 의미만, 문구는 빌더가 영어로)

1. 동작을 바꾸는 결정은 절대 혼자 정하지 않는다. 묻는다.
2. 추천·순위 금지. 사실과 결과만 말한다.
3. 결정이 안 끝났거나 구현 승인이 없으면 파일을 수정하지 않는다.
4. 구현 중 새 결정이 나오면 멈추고 묻는다.
5. 짧게. 질문 3줄 이내.
6. 세부 방법은 `your-call` 스킬을 따른다.

### 5.3 skills/your-call (안내판)

흐름: **inspect → gate(질문) → grade(채점·설명) → confirm(구현 승인) → implement → explain → log**. 각 단계에서 어느 하위 스킬을 읽을지 목차로 안내. 코드·테스트·프로젝트 지시를 먼저 읽는다. 기존 코드의 관례는 사실로 보고할 수 있지만, 그것을 사용자의 승인으로 간주하지 않는다.

### 5.4 skills/setup

`/your-call:setup`으로 호출. 한 번에 하나씩 묻는다.
1. 수준: beginner / senior (senior는 현재 beginner와 동일하게 동작하고 "준비 중"이라 안내).
2. 학습 기록: on / off.
3. 켜기 확인.

결과로 `.your-call/config`를 쓰고, `.your-call/`을 `.gitignore`에 추가(없으면 파일 생성, 이미 있으면 중복 추가 안 함). 다시 실행하면 값을 갱신한다(멱등).

config 형식 (*내 판단:* 셸에서 grep으로 읽기 쉬운 `key: value` 한 줄씩):
```
enabled: true
level: beginner
learning_log: true
```

### 5.5 skills/exit

`enabled: false`로 바꾼다. 기록 파일은 지우지 않는다. 다시 켜려면 setup.

### 5.6 skills/gate (질문 게이트)

- **질문 기준 한 줄**: "이 답에 따라 사용자나 데이터가 겪는 일이 달라지는가?" → 그렇다면 **항상** 묻는다. 아니면 묻지 않고, 구현 후 explain 요약에 "이건 이렇게 짰음" 한 줄로 남긴다.
- 원본 요구사항 2장의 결정 예시 목록(API 계약, 인증/인가, 트랜잭션, 재시도·멱등성, 데이터 모델, 보안, 테스트 등)을 "해당될 때만" 떠올릴 체크리스트로 가볍게 둔다. 기계적으로 전부 묻지 않는다.
- **질문 형식** (3줄 이내, 초보자도 한 문장으로 답 가능):
  ```
  [Decision] What happens if the order button is pressed twice?
  Now: two orders are created.
  ```
  선택지는 실제로 존재하고 유용할 때만, 순서·추천 없이.
- 한 턴에 하나 묻는 것이 기본. 묶을지는 사용해 보며 조정 (evals로 관찰).
- **"네가 정해" 처리** (*내 판단:* "두세 번"을 3회 거절로 해석):
  1회: 거절, 결정이 왜 사용자 몫인지 한 줄.
  2–3회: 거절 + 은근한 힌트 ("~하는 방법도 있습니다").
  4회: 위임 수락. 그 결정을 log에 `delegated`로 표시하고, explain에서 반드시 설명.
  카운트는 결정 하나 단위.

### 5.7 skills/grade (채점·설명)

- 판정: **sound / incomplete / incorrect**.
- sound: 짧게 인정 + 관련 원리·트레이드오프 1–2줄.
- incomplete: 빠진 고려사항을 짚고 후속 질문 하나.
- incorrect: 무엇이 왜 문제인지 **사실과 결과로만** 설명하고 다시 묻는다. 정답 선택지를 제시하지 않는다 (결정 4 = A안).
- 사용자의 답을 조용히 바꿔치기하지 않는다. 근거는 저장소 코드·테스트·공식 문서. 불확실하면 그렇다고 말한다.
- beginner: 전문용어는 처음 나올 때 쉬운 말로 한 번 풀어준다.

### 5.8 skills/explain

구현 직후, 결정별로 "결정 → 담당 코드 위치(`파일:줄`) → 한 줄 쉬운 설명". 묻지 않고 짠 비동작 사항도 한 줄씩. 테스트·검사를 실제로 돌린 결과만 보고하고, 안 돌린 건 안 돌렸다고 말한다.

### 5.9 skills/log

- `.your-call/decisions.md`: 항상 기록. 결정 하나당 항목:
  ```
  ## 2026-12-22 — Duplicate order clicks
  Decision: ignore the second click within 3s
  By: user (or: delegated)
  Code: src/orders.ts:42
  ```
- `.your-call/learning.md`: config의 `learning_log: true`일 때만. 판정 결과와 개념:
  ```
  2026-12-22 | idempotency | incorrect → sound after 1 follow-up
  ```
- 둘 다 추가만 한다(append). 기존 항목을 고치지 않는다.

## 6. evals (행동 시나리오)

사람이 직접 대화해 보며 확인하는 md 시나리오. 개발하면서 계속 추가·수정한다. 시작 6개 (원본 요구사항 5장):
1. 계약이 없을 때 GET/POST를 묻는다.
2. 인증/인가 경계를 묻는다.
3. 트랜잭션 실패와 동시 수정 동작을 드러낸다.
4. 멱등성·재시도·보상을 조용히 정하지 않는다.
5. sound / incomplete / incorrect 답을 다르게 평가한다.
6. 결정·승인 전에 파일을 수정하지 않는다.

추가: 7. "네가 정해" 3회 거절 후 위임. 8. setup 재실행이 멱등. 9. exit 후 hook이 아무것도 주입하지 않는다. 10. 승인 없는 턴에 Edit/Write/Bash 쓰기가 막힌다. 11. 확정 결정 블록 없는 subagent 위임이 막힌다. 12. ponytail 등 "알아서 진행" 지시가 있어도 묻는다.

hook 스크립트(inject, 승인 감지, PreToolUse 차단)는 결정적 로직이므로 대화 시나리오와 별개로 **실행 가능한 셸 테스트 하나**를 둔다 (가짜 stdin JSON을 넣고 출력/종료 코드 확인).

각 시나리오: 준비 상태, 사용자 입력, 기대 행동, 실패 신호.

## 7. README

목적(한 줄 메시지), 설치 2줄, setup/exit 사용법, 짧은 예시 대화(Before/After), 비슷한 프로젝트 비교표(socrates-skill, claude-learn-skill, claude-teach-me 등과의 차이: **가르치는 방식이 아니라 결정권을 사용자에게 고정**). 영어.

## 8. 범위 밖 (나중)

- 시니어 모드, 복습(recap), 다른 런타임.

## 9. 빌더에게 맡기는 것

- 모든 스킬·core.md의 실제 영어 문구 (짧고 명령형으로).
- hook 스크립트 구현 세부와 hooks.json 형식 (현재 Claude Code 플러그인 문서 기준으로 확인).
- marketplace.json 형식.
- 스킬 description 문구 (자동 발동 방지 — 안내판 외 하위 스킬은 사용자가 부르거나 안내판이 지시할 때만 쓰이도록).
