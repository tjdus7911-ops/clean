# ANOMALY_DATABASE — 이상 현상 데이터베이스 (자동 생성)

## ANO_CH1_RESIDUAL

- **anomaly_id**: ANO_CH1_RESIDUAL
- **anomaly_type**: A
- **chapter_id**: ch1
- **origin_object_id**: old_mirror
- **affected_surfaces**: ["STAIN_hand_wall", "WP_1", "WP_2", "BEHIND_1", "BEHIND_2", "CEILING"]
- **evidence_ids**: ["regrowth_wall", "obs_behind", "uv_1", "uv_2", "uv_3", "uv_mirror", "temp_item_mirror", "ana_item_mirror", "block_mirror", "rec_loc_near_mirror_*"]
- **required_evidence_count**: 2
- **correct_treatment**: remover A on old_mirror, then seal
- **incorrect_treatment_events**: ["instability +18", "light flicker", "handprints regrow", "master door slam", "residual check fails"]
- **instability_level**: starts 10, wrong actions +18, seal correct -> 8
- **containment_state**: box ch1 001
- **residual_state**: 3 analyzer checkpoints < 0.6
- **red_herrings**: {"doll": "cold (12.6C, stored against outer wall) - only temperature supports it", "cassette": "clicks and hisses by itself (type D look-alike), weak analyzer 0.9"}
- **recovery**: open latches -> lid -> take item out -> spray A on mirror -> reseal -> re-check residual

## 챕터 2~5

기획서 9장(TYPE B~E)의 데이터 구조는 동일하게 사용할 예정이며 아직 구현되지 않았다 (DEVELOPMENT_STATUS.md 참고).