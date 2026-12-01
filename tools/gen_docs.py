# -*- coding: utf-8 -*-
"""Generates the data-driven design documents from the actual game data, so the docs always
match what the game loads. Run: python3 tools/gen_docs.py"""
import json, os, sys, csv
sys.path.insert(0, os.path.dirname(__file__))
from strings_data import S
ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))
D = os.path.join(ROOT, "docs")
os.makedirs(D, exist_ok=True)
ko = lambda k: S.get(k, (k,))[0]

def quests():
    out = ["# QUEST_MASTER — 퀘스트 마스터 (자동 생성: tools/gen_docs.py)", "",
           "데이터 원본: `game/data/quests/*.json`. 완료 조건은 레벨 스크립트(`scripts/levels/*.gd`)가 실제 게임 상태로 판정한다.", ""]
    for ch in ["prologue", "ch1"]:
        d = json.load(open(os.path.join(ROOT, "game/data/quests/%s.json" % ch), encoding="utf-8"))
        out += ["## %s" % ch, "", "| ID | 업무 | 선행 | 목표 수 | 완료 조건(구현) | 체크포인트 | 힌트(45/90/150초) |", "|---|---|---|---|---|---|---|"]
        for q in d["quests"]:
            k = q["id"].replace("-", "_")
            hints = " / ".join(ko(h) for h in q["hint_keys"])
            out.append("| %s | %s | %s | %s | %s | %s | %s |" % (q["id"], ko("Q_" + k), ",".join(q["prerequisites"]) or "-", q["target_count"],
                       q["completion_condition"], "●" if q["checkpoint_on_complete"] else "", hints))
        out.append("")
    open(os.path.join(D, "QUEST_MASTER.md"), "w", encoding="utf-8").write("\n".join(out))

def anomalies():
    d = json.load(open(os.path.join(ROOT, "game/data/anomalies.json"), encoding="utf-8"))
    out = ["# ANOMALY_DATABASE — 이상 현상 데이터베이스 (자동 생성)", ""]
    for a in d["anomalies"]:
        out += ["## %s" % a["anomaly_id"], ""]
        for k, v in a.items():
            out.append("- **%s**: %s" % (k, json.dumps(v, ensure_ascii=False) if not isinstance(v, str) else v))
        out.append("")
    out += ["## 챕터 2~5", "", "기획서 9장(TYPE B~E)의 데이터 구조는 동일하게 사용할 예정이며 아직 구현되지 않았다 (DEVELOPMENT_STATUS.md 참고)."]
    open(os.path.join(D, "ANOMALY_DATABASE.md"), "w", encoding="utf-8").write("\n".join(out))

def horror():
    d = json.load(open(os.path.join(ROOT, "game/data/horror_events.json"), encoding="utf-8"))
    out = ["# HORROR_EVENT_MASTER — 공포 이벤트 마스터 (자동 생성)", "",
           "연출 규칙: 갑툭튀 얼굴·강제 카메라 회전 없음. 모든 이벤트는 플레이어가 하던 업무(벽 청소→벽, 벽지 철거→벽지 뒤, UV 추적→뒤쪽 발소리, 거울 처리→천장, 봉인→용기 내부)와 연결.",
           "이벤트 중 HUD 숨김, 종료 후 안정 구간(`Horror.end(id, calm)`), 이벤트 진행 중에는 체크포인트 저장을 미룸.", "",
           "| ID | 트리거 | 애니메이션 | 사운드 | 종료 | 복구 |", "|---|---|---|---|---|---|"]
    for e in d["events"]:
        out.append("| %s | %s | %s | %s | %s | %s |" % (e["event_id"], e["trigger_condition"], e["animation"], ", ".join(e["audio"]), e["completion_condition"], e["recovery_action"]))
    out += ["", "## 무작위 환경 이벤트 (`apt304_level.gd: ambient_event`)", "",
            "불안정도 단계(안정/주의/위험/임계)에 따라 주기 70/45/28/18초, 발생 확률 35/60/80/95%. 큰 이벤트 직후 안정 구간에는 발생하지 않음.",
            "- 안정: 윗집 발소리, 배관 소리", "- 주의 이상: 작은방 문이 조금 열림, 조명 깜빡임, 벽 두드림", "- 위험 이상: 가까운 숨소리, 화장실 문 닫힘"]
    open(os.path.join(D, "HORROR_EVENT_MASTER.md"), "w", encoding="utf-8").write("\n".join(out))

def dialogue():
    out = ["# DIALOGUE_MASTER — 대사 마스터 (자동 생성)", "", "| 키 | 한국어 | English | 日本語 |", "|---|---|---|---|"]
    for k in sorted(S):
        if k.startswith(("DLG_", "SPK_", "MSG_", "TIP_", "NOTE_")):
            out.append("| %s | %s | %s | %s |" % (k, *[x.replace("\n", "<br>") for x in S[k]]))
    open(os.path.join(D, "DIALOGUE_MASTER.md"), "w", encoding="utf-8").write("\n".join(out))

def loc():
    out = ["# LOCALIZATION — 다국어 (자동 생성)", "",
           "- 원본: `tools/strings_data.py` → `game/data/translations/strings.csv` (keys, ko, en, ja) → Godot 가져오기로 `.translation` 생성",
           "- 코드에는 키만 사용(`tr(\"KEY\")`). 하드코딩 문자열 없음 (예외: 장비 화면의 숫자/REC 표기).",
           "- 기본 언어: 한국어. 설정 → 언어에서 즉시 변경.",
           "- 폰트: Noto Sans CJK(한·영·일 공통), 손글씨 메모는 나눔손글씨 펜(한국어) + Noto 폴백.",
           "- 총 키 수: %d" % len(S), "",
           "검증: `python3 tools/check_strings.py` 가 스크립트·데이터에서 참조하는 모든 키가 3개 언어에 존재하는지 확인한다."]
    open(os.path.join(D, "LOCALIZATION.md"), "w", encoding="utf-8").write("\n".join(out))

if __name__ == "__main__":
    quests(); anomalies(); horror(); dialogue(); loc()
    print("docs generated")
