# TRACES : 흔적

비정상 현장 전문 특수청소부 — 1인칭 3D 직업 체험형 심리 공포 (Godot 4.3 + Blender)

**v1 빌드: 프롤로그 + 챕터 1 (304호) 플레이 가능.** 챕터 2~5·엔딩은 개발 중 → `docs/DEVELOPMENT_STATUS.md`

## 실행
- Windows 빌드: `TRACES_v1.zip` 압축 해제 → `TRACES.exe` (TRACES.pck 와 같은 폴더)
- 소스: Godot 4.3 으로 `game/project.godot` 열기

## 조작
WASD 이동 · Shift 달리기 · Ctrl 앉기 · E 상호작용/집기 · G 내려놓기 · R+마우스 물건 회전 · 우클릭 자세히 보기/장비 보조기능
1 걸레 · 2 밀대 · 3 분무기(우클릭 약품 교체) · 4 UV · 5 온도계 · 6 분석기 · 7 스크레이퍼 · 8 녹음기 · C 카메라 · F 랜턴 · Q 장비 넣기 · Tab 업무수첩 · Esc 일시정지

## 폴더
- `game/` Godot 프로젝트 (scripts, scenes, data, shaders, assets)
- `blender/scripts/` 모든 3D 에셋 생성 스크립트, `blender/source/` .blend 원본
- `tools/` 텍스처·사운드·번역·문서 생성기, 빠른 컴파일 검사
- `docs/` 기획·개발 문서 22종, `docs/qa_screens/` 자동 테스트 캡처
- `tests/results/` 자동 플레이 테스트 결과

## 에셋 다시 만들기
```
python3 tools/gen_textures.py && python3 tools/gen_audio.py && python3 tools/strings_data.py
python3 blender/scripts/build_props.py && python3 blender/scripts/build_levels.py
python3 blender/scripts/build_human.py <makehuman/data 경로> game/assets/characters all
```
