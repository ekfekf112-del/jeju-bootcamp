# 「나만의 오름 신화」 AI 자리 — 파일 역할 그림

> 여행자가 흙을 다 모아 씨앗을 심으면 **나만의 오름**이 태어나요. 이때 오름의 **신화**를 AI(설문대할망 역할)가 지어 줘요.
> 지금은 **연결 안 함**이라 예전의 고정 문구가 나와요. 신화는 전부 "이 앱의 상상"이고, AI가 만든 글은 **확인 필요**예요.

## 한눈에 보는 흐름

```
 [여행자가 고른 것]                       [정리한 재료]
  씨앗 · 소원(40자) · 흙 줌 수 · 쉰 횟수      다녀온 오름의 신화 세계(25곳)
  걸음 유형                                  전해지는 이야기(oreums.json)
        │                                      │   (shared/halmang-extra.json · oreums.json)
        └──────────────┬───────────────────────┘
                       ▼
        할망/index.html  ACT.plant() → aiMyth()
                       │  ① prompts/halmang-myth-prompt.md 를 읽어 '고정 지시'로 붙임
                       │  ② 요청 = { system, input:{ mine, from } }
                       ▼
        shared/taste-ai.js  TasteAI.call()
                       │  config.js 설정을 읽음: enabled? endpoint? timeoutMs?
                       │
          ┌────────────┴─────────────┐
   연결 안 함 / 실패 / 시간 초과        성공
          │                            │  답 { myth, say } 검사 (길이·형식)
          ▼                            ▼
   고정 문구(예전 신화)           AI가 지은 신화 + "AI 할망이 지은 신화 · 확인 필요"
```

## 파일별 역할

| 파일 | 역할 |
| --- | --- |
| `config.js` | AI 연결 설정 한 곳 (`enabled:false` = 연결 안 함, `endpoint`, `timeoutMs`, `mythSystemPromptUrl`). **키는 절대 넣지 않아요** |
| `prompts/halmang-myth-prompt.md` | 매번 똑같이 보낼 **고정 지시**: 역할, 재료 안에서만, 말투, 답의 형식 |
| `shared/halmang-extra.json` | 재료: 오름 19곳의 신화 세계, 허용 제주어, 안내 규칙 (모두 확인 필요) |
| `oreums.json` | 재료: 오름별 전해지는 이야기 |
| `shared/taste-ai.js` | AI 호출 공용 코드 (시간 제한, 실패하면 `null`) |
| `할망/index.html` | 화면. 오름 카드에서 AI 신화 / 로딩 문구 / 대신 보여 주는 문구를 결정 |

## 요청과 답의 형식

```json
요청: { "system": "(고정 지시)",
        "input": { "mine": { "name":"소원담은오름","seed":"wish","seedLabel":"나의 소원",
                             "wish":"내년엔 엄마랑 다시 오기","soil":6,"rests":5,"walk":"beginner" },
                   "from": [ { "id":"abu-oreum","name":"아부오름","world":"…","imag":"…","story":"…" } ] } }
답:   { "myth": "할망 말투 2~3문장, 160자 이내", "say": "할망의 한마디, 50자 이내" }
```

## AI가 못 답할 때

| 상황 | 화면 |
| --- | --- |
| 연결 안 함 (지금) | 예전 고정 신화 그대로, 안내 문구 없음 |
| 기다리는 중 | "AI 할망이 네 오름의 신화를 쓰는 중이란다…" (고정 신화가 먼저 보이고 도착하면 바뀜) |
| 실패·시간 초과·이상한 답 | 고정 신화 + "AI가 답하지 못해 기본 신화를 보여 드려요." |

## 알아 둘 것
- **소원 글(최대 40자)이 AI 서버로 가요.** 개인정보를 쓰지 않도록 화면에 안내하는 문구가 아직 없어요(확인 필요).
- 시험하려면 주소 끝에 `?ai=test` 를 붙이고 테스트 서버를 켜면 돼요(`docs/AI연결구조.md` 참고).
