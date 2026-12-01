# QUEST_MASTER — 퀘스트 마스터 (자동 생성: tools/gen_docs.py)

데이터 원본: `game/data/quests/*.json`. 완료 조건은 레벨 스크립트(`scripts/levels/*.gd`)가 실제 게임 상태로 판정한다.

## prologue

| ID | 업무 | 선행 | 목표 수 | 완료 조건(구현) | 체크포인트 | 힌트(45/90/150초) |
|---|---|---|---|---|---|---|
| P01 | 대표와 대화 | - | 1 | dialogue intro finished |  | 사무실 왼쪽 안쪽, 대표 책상 / E로 대화 / 대표에게 다가가 E |
| P02 | 업무수첩 챙기기 | P01 | 1 | notebook taken from staff desk |  | 직원 책상 — 모니터 두 대가 있는 자리 / 책상 위 초록 수첩 / 수첩을 보고 E |
| P03 | 첫 의뢰 확인 | P02 | 1 | request opened in notebook |  | 수첩 옆 종이 / 의뢰서를 보고 E / 직원 책상 위 |
| P04 | 보호장비와 도구 준비 | P03 | 2 | locker PPE + tool bag taken |  | 오른쪽 회색 보관함과 장비실 / 장비실 작업대 위 가방 / 보관함/가방을 보고 E |
| P05 | 일반 청소 실습 | P04 | 100 | coffee spill >= 90% mopped | ● | 2번 — 밀대 / 소파 앞 바닥을 보며 좌클릭 유지 / 커피 얼룩 위에서 마우스를 좌우로 |
| P06 | UV 장비 실습 | P05 | 1 | UV practice mark revealed |  | 4번 — UV 손전등, 좌클릭으로 켜기 / 장비실 입구 쪽 벽 / 작업대 위쪽 벽을 비춘 채 잠시 유지 |
| P07 | 분석기 실습 | P06 | 1 | analyzer sample recorded near sample jar |  | 6번 — 분석기 / 장비실 선반의 유리병 / 병 앞에서 좌클릭 후 2초 정지 |
| P08 | 봉인 용기 실습 | P07 | 1 | practice mug sealed in practice box |  | 작업대 위 검은 용기와 흰 컵 / 컵을 들고 열린 용기를 보며 E / 앞쪽 잠금장치 2개 → 라벨 |
| P09 | 현장 출발 | P08 | 1 | exit door used |  | 남쪽 출입문 / 문을 보고 E / 입구 쪽 |

## ch1

| ID | 업무 | 선행 | 목표 수 | 완료 조건(구현) | 체크포인트 | 힌트(45/90/150초) |
|---|---|---|---|---|---|---|
| C1-01 | 현장 진입 | - | 1 | player inside apartment |  | 304호 문 / 문을 열고 들어가기 / 복도 가운데 철문 |
| C1-02 | 보호장비 착용 | C1-01 | 1 | PPE interaction at entrance |  | 현관 타일 위에서 E / 현관 신발장 앞 / 현관 바닥을 보고 E |
| C1-03 | 도구 가방 배치 | C1-02 | 1 | tool bag dropped inside taped area | ● | 가방 E로 들기, G로 내려놓기 / 현관 안쪽 바닥의 노란 사각형 / 테이프 안에 가방을 놓기 |
| C1-04 | 청소 전 촬영 | C1-03 | 3 | 3 photo zones (wall, master, floor) framed before cleaning |  | C — 카메라 / 대상이 화면 가운데 오도록 / 손자국 벽 / 바닥 가운데 / 안방 장롱 |
| C1-05 | 일반 바닥 청소 | C1-04 | 100 | average floor grime cleaned >= 95% | ● | 2번 — 밀대. 더러워지면 양동이에 헹구기 / 남은 얼룩: 구석과 가구 주변 / 체크리스트에서 진행률 확인 |
| C1-06 | 벽면 청소 | C1-05 | 1 | hand wall + wallpaper panels cleaned >= 90% |  | 3번 분무기 → 1번 걸레 / 젖은 곳만 잘 지워진다 / 걸레가 더러우면 양동이에서 헹구기 |
| C1-07 | 재발 현상 확인 | C1-06 | 1 | regrowth happened while unobserved and the player looked at the wall again | ● | 다른 방에서 잠시 작업 / 거실 벽을 다시 보기 / 벽에서 멀어졌다가 돌아오기 |
| C1-08 | 벽지 철거 | C1-07 | 2 | 2 wallpaper panels peeled with scraper (H1-02 on first) |  | 7번 — 스크레이퍼 / 벽지 윗부분 가장자리를 조준하고 좌클릭 유지 / 마우스를 아래로 끌어당기기 |
| C1-09 | UV 흔적 조사 | C1-08 | 3 | 3 UV traces revealed (H1-03 footsteps) | ● | 4번 UV — 벽 아래 바닥부터 / 흔적의 방향을 따라 안방 쪽으로 / 안방 문턱과 안방 바닥 |
| C1-10 | 안방 장롱 조사 | C1-09 | 1 | wardrobe centre door opened |  | 안방 붉은 장롱 / 가운데 두 문 / 문 손잡이를 보고 E |
| C1-11 | 후보 물건 검사 | C1-10 | 3 | each candidate inspected with >= 2 methods |  | 5번 온도 측정기: 측정 중 우클릭으로 기록 / 6번 분석기: 물건 옆에서 2초 정지 / E로 집어서 우클릭으로 자세히 보기 |
| C1-12 | 현상 유형 판단 | C1-11 | 1 | judgement filed with >= 2 independent evidence categories | ● | Tab → 현장 판단 / 매뉴얼과 증거 페이지를 비교 / 차단 천을 씌워 보면 차이가 보일지도 |
| C1-13 | 원인 물건 처리 | C1-12 | 1 | special remover sprayed on a candidate (A on mirror triggers H1-04) |  | 3번 분무기, 우클릭으로 약품 교체 / 물건을 조준하고 좌클릭 / 수첩에 기록한 처리 방법 확인 |
| C1-13P | 전원 복구 | C1-13 | 1 | power restored at breaker (or never lost) |  | F 손전등 / 현관 오른쪽 벽의 회색 함 / 두꺼비집을 보고 E |
| C1-14 | 매개체 봉인 | C1-13P | 1 | object sealed: lid closed, 2 latches, label written | ● | 현관의 검은 봉인 용기 / 물건을 들고 열린 용기를 보며 E / 잠금장치 2개 → 라벨 |
| C1-15 | 잔류 검사 | C1-14 | 3 | analyzer samples < 0.6 at 3 residual check points |  | 6번 분석기, 각 지점에서 2초 정지 / 수치가 높으면 봉인을 다시 확인 / 거실 벽 / 안방 중앙 / 장롱 앞 |
| C1-16 | 최종 청소 | C1-15 | 100 | all remaining contamination >= 90% cleaned |  | 벽지 뒤 벽, 천장 손자국도 포함 / 분무기로 적신 뒤 걸레 / 체크리스트에서 진행률 확인 |
| C1-17 | 최종 사진 촬영 | C1-16 | 3 | 3 photo zones framed after cleaning | ● | C — 카메라 / 거실 벽 / 거실 바닥 / 안방 장롱 / 대상을 화면 가운데에 |
| C1-18 | 업무 보고 | C1-17 | 1 | report submitted from notebook |  | Tab → 최종 보고서 / 제출 버튼 / 빠진 업무가 있으면 목록에 표시된다 |
