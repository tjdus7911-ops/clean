# CONTAINMENT_SYSTEM — 봉인

`ContainmentBox` (scripts/world/containment_box.gd)
1. 뚜껑 열기 (E, 경첩 회전 0.7초)  2. 물건을 든 채 E → 폼 위에 안착(큰 물건은 눕혀서)  3. 뚜껑 닫기  4. 잠금장치 2개 각각 E  5. 라벨 작성(물건 이름 선택, 손글씨 Label3D)
→ `sealed_item` 신호, Containment 기록(물건, 현장, 라벨, 사용 제거제, 정답 여부).
해제: 잠금 해제 → 뚜껑 → 안의 물건을 보고 E로 꺼냄(라벨 지워짐) → 퀘스트 C1-14/15 재개.
봉인된 물건은 분석기 값 8%로 감소. 덮개는 35%.
