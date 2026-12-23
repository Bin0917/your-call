<p align="center"><a href="README.md">English</a> | 한국어</p>

<p align="center"><img src="assets/logo.svg" alt="your-call 로고: 웃는 자물쇠" width="110"></p>

# 코드는 Claude가, 로직은 내가.

만들면서 배우는 Claude Code 플러그인입니다. Claude가 물으면 앱이 어떻게 동작할지 내가 정하고, `go`라고 하기 전에는 파일이 바뀌지 않습니다.

<p align="center">
  <a href="https://bin0917.github.io/your-call/"><img src="https://raw.githubusercontent.com/Bin0917/your-call/media/demo.gif" alt="your-call 데모: Claude가 결정을 묻고, 답을 채점하고, 수정을 막았다가 go를 입력하면 풀어 줍니다" width="760"></a><br>
  <a href="https://bin0917.github.io/your-call/">🔊 소리와 함께 보기 (52초, 영어)</a>
</p>

## 이런 느낌이에요

> **나:** 주문할 때 결제도 되게 해줘
>
> **Claude:** `[결정 1/3쯤]` 주문 버튼을 두 번 누르면 어떻게 되나요?<br>
> 지금: 주문이 두 개 생깁니다.
>
> **나:** 그냥 둘 다 결제해
>
> **Claude:** **이대로면 문제가 돼요.** 실수로 두 번 누른 사람은 주문 하나에 돈을 두 번 냅니다.<br>
> `[결정 1/3쯤]` 주문 버튼을 두 번 누르면 어떻게 되나요?
>
> **나:** 두 번째는 무시해
>
> **Claude:** **적절해요.** 한 번을 누르든 다섯 번을 누르든 결제는 한 번만 됩니다. 이런 성질을 *멱등성*이라고 해요.

질문 몇 개에 더 답하면 결정이 끝납니다.

> **Claude:** 구현하려면 `go`라고 답해 주세요.
>
> **나:** go

그러면 Claude가 코드를 쓰고, 내가 정한 것이 코드 몇 번째 줄에 있는지 알려 줍니다.

문법은 몰라도 됩니다. 어떻게 동작해야 하는지만 답하세요. Claude는 답을 추천하지 않고, 고르면 어떤 일이 생기는지만 알려 줍니다.

## 설치

Claude Code에서 한 줄씩 실행하세요.

```
/plugin marketplace add Bin0917/your-call
```

```
/plugin install your-call@your-call
```

Windows에서는 [Git for Windows](https://gitforwindows.org/)도 필요합니다. 플러그인이 Git Bash로 돌아가기 때문입니다.

## 사용 방법

1. **켜기.** 프로젝트에서 `/your-call:setup`을 실행하고 짧은 질문 세 개에 답하세요.
2. **평소처럼 시키기.** "주문 취소 버튼 추가해줘"처럼 말하면 됩니다.
3. **질문에 답하기.** 한 번에 하나씩 나오고 한 문장이면 충분해요. 모르면 "모르겠어"라고 하세요. 개념을 설명해 주고 다시 물어봅니다.
4. **`go` 보내기.** 내가 정한 것만 구현합니다.
5. **나중에 복습하기.** `/your-call:review`를 실행하면 내 코드가 어떻게 동작하는지 최대 세 문제를 냅니다. 틀렸던 것부터 나와요.

| 명령어 | 하는 일 |
|---------|--------------|
| `/your-call:setup` | 켜기, 설정 바꾸기 |
| `/your-call:go` | 질문이 남아 있어도 승인하기 |
| `/your-call:unlock` | 이번 작업만 질문 없이 진행, 끝나면 다시 잠김 |
| `/your-call:lock` | unlock 뒤 다시 질문하는 모드로 |
| `/your-call:review` | 내가 한 결정으로 짧은 퀴즈 풀기 |
| `/your-call:exit` | 끄기. 설정과 기록은 남습니다. |

## 승인 규칙

**`go`만 따로 보내기 전까지 파일은 잠겨 있습니다.**

| 내가 보낸 말 | 결과 |
|----------|--------------|
| `go` | 🔓 질문에 다 답했다면 풀립니다 |
| `진행해`, `ㄱㄱ` | 🔓 Claude가 `go`를 요청한 뒤라면 풀립니다 |
| `네`, `go?` | 🔒 안 풀립니다. 무슨 뜻인지 확실하지 않으니까요. |
| `go 근데 테스트는 빼고` | 🔒 안 풀립니다. 바꿀 점을 먼저 말하고 `go`를 따로 보내세요. |
| 질문이 남았는데 `go` | 🔒 안 풀립니다. 질문을 다시 합니다. |
| Claude가 아무것도 안 물었는데 `go` | 🔒 안 풀립니다. 대신 질문부터 시작합니다. |

`go` 한 번은 그 턴에만 통합니다. 다음에 고칠 때는 다시 잠긴 상태에서 시작해요.

"네가 정해"도 바로 통하지 않습니다. 세 번은 질문을 돌려주고, 그다음에야 Claude가 대신 고릅니다.

급할 땐 `/your-call:unlock`을 쓰면 다음 작업 하나는 질문 없이 진행해요. 작업이 끝나면 저절로 다시 잠기고, `/your-call:lock`으로 바로 되돌릴 수도 있습니다.

## 피드백 환영

질문이 너무 많았나요? 설명이 어려웠나요? 엉뚱한 데서 막혔나요? [이슈를 남겨 주세요](https://github.com/Bin0917/your-call/issues/new/choose). 한국어로 한 줄만 써도 됩니다. 배우는 분의 의견이 가장 큰 도움이 됩니다.

직접 고쳐 보고 싶다면 [CONTRIBUTING.md](CONTRIBUTING.md)(영어)를 봐 주세요.

## 더 보기

- [자세한 문서](docs/details.ko.md): 정확한 승인 규칙, 생기는 파일, hook이 하는 일, 비슷한 프로젝트
- [알려진 한계](docs/details.ko.md#알려진-한계): 잠금이 잡지 못하는 것
- [보안](SECURITY.md) (영어)

MIT 라이선스입니다. [LICENSE](LICENSE)를 참고하세요.
