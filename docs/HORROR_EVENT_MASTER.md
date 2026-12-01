# HORROR_EVENT_MASTER — 공포 이벤트 마스터 (자동 생성)

연출 규칙: 갑툭튀 얼굴·강제 카메라 회전 없음. 모든 이벤트는 플레이어가 하던 업무(벽 청소→벽, 벽지 철거→벽지 뒤, UV 추적→뒤쪽 발소리, 거울 처리→천장, 봉인→용기 내부)와 연결.
이벤트 중 HUD 숨김, 종료 후 안정 구간(`Horror.end(id, calm)`), 이벤트 진행 중에는 체크포인트 저장을 미룸.

| ID | 트리거 | 애니메이션 | 사운드 | 종료 | 복구 |
|---|---|---|---|---|---|
| H1-01 | C1-06 done, wall unobserved >= 9 s, player > 2.5 m away | stain mask restore 0.85 | wet_slap, wall_scratch | player looks at wall within 4.5 m | none needed (non-blocking) |
| H1-02 | first wallpaper panel peeled | behind_wall vertex press | wall_press | 3.6 s | none |
| H1-03 | first UV trace documented | none | step_jangpan (behind player, mirrors player's steps) | 7 echoed steps | ends automatically when the player stops walking (steps only echo player steps) |
| H1-04 | remover A sprayed on the mirror | entity Cling -> Crawl across ceiling | power_down, ceiling_creak, sting_entity, ceiling_crawl | entity seen in light or 14 s timeout | breaker restores power; chest light works without power |
| H1-05 | correct object sealed | none | box_knock x3 | knocks played | none |

## 무작위 환경 이벤트 (`apt304_level.gd: ambient_event`)

불안정도 단계(안정/주의/위험/임계)에 따라 주기 70/45/28/18초, 발생 확률 35/60/80/95%. 큰 이벤트 직후 안정 구간에는 발생하지 않음.
- 안정: 윗집 발소리, 배관 소리
- 주의 이상: 작은방 문이 조금 열림, 조명 깜빡임, 벽 두드림
- 위험 이상: 가까운 숨소리, 화장실 문 닫힘