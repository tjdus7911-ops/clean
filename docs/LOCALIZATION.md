# LOCALIZATION — 다국어 (자동 생성)

- 원본: `tools/strings_data.py` → `game/data/translations/strings.csv` (keys, ko, en, ja) → Godot 가져오기로 `.translation` 생성
- 코드에는 키만 사용(`tr("KEY")`). 하드코딩 문자열 없음 (예외: 장비 화면의 숫자/REC 표기).
- 기본 언어: 한국어. 설정 → 언어에서 즉시 변경.
- 폰트: Noto Sans CJK(한·영·일 공통), 손글씨 메모는 나눔손글씨 펜(한국어) + Noto 폴백.
- 총 키 수: 504

검증: `python3 tools/check_strings.py` 가 스크립트·데이터에서 참조하는 모든 키가 3개 언어에 존재하는지 확인한다.