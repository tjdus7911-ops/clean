# EVIDENCE_DATABASE — 증거 (챕터 1)

증거 종류(카테고리)는 판단 시 '서로 다른 종류 2개 이상' 규칙에 쓰인다. `supports`는 내부 판정용이며 플레이어에게 보이지 않는다.

| ID | 종류 | 획득 방법 | 지지 |
|---|---|---|---|
| regrowth_wall | 재발 기록 | 벽 청소 후 떠났다가 돌아오기 | type:A |
| obs_behind | 현장 관찰 | 첫 벽지 철거 | type:A |
| obs_behind_regrow | 재발 기록 | 벽지 뒤 손자국을 닦기 | type:A |
| uv_1..3 | UV | UV로 흔적을 1초 이상 비춤 | type:A |
| uv_4 | UV | 장롱 문 흔적 | — |
| uv_mirror | UV | 거울 뒷면을 UV로 비춤 | item:mirror |
| temp_item_mirror | 온도 | 측정 중 우클릭 기록 (9.4°C, 실내 18.5) | item:mirror |
| temp_item_doll | 온도 | 12.6°C (함정: 외벽 보관) | item:doll |
| temp_item_cassette | 온도 | 17.9°C | — |
| ana_item_mirror | 분석기 | 거울 앞 2초 정지 (~2~3) | item:mirror |
| ana_item_cassette / doll | 분석기 | 0.5~1.0 | — |
| block_mirror | 차단 시험 | 거울을 천으로 덮고 벽을 닦은 뒤 25초 이상 비워 둠 → 재발 없음 | item:mirror, type:A |
| rec_* (거울 앞) | 녹음 | 거울 앞에서 2초 이상 녹음 → 유리 노크·속삭임 | item:mirror |
| rec_* (벽 앞) | 녹음 | 벽 안을 긁는 소리 | type:A |
| mov_cassette | 움직임 | 카세트 근처에서 저절로 작동 (40초 주기) | item:cassette, type:D (함정) |
| obs_entity | 현장 관찰 | H1-04 목격 | type:A |
| react_* | 현장 관찰 | 잘못된 처리 반응 | — |
