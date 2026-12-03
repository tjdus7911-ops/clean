# -*- coding: utf-8 -*-
"""Verifies every translation key referenced by scripts/data exists in ko/en/ja and is non-empty."""
import os, re, json, sys
sys.path.insert(0, os.path.dirname(__file__))
from strings_data import S
ROOT = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))
used = set()
NOT_KEYS = {"BUCKET", "LMBH", "MOUSE", "RMBH", "LMB", "RMB", "STOP", "PLAY", "SAVED", "SFX", "LED", "CEILING", "WP_1", "WP_2", "BEHIND_1", "BEHIND_2", "P01", "P02", "P03",
            "P04", "P05", "P06", "P07", "P08", "P09", "C1_NOTEBOOK_HINT", "TRACES"}
for dp, dn, fn in os.walk(os.path.join(ROOT, "game", "scripts")):
    for f in fn:
        if f.endswith(".gd"):
            for k in re.findall(r'"([A-Z][A-Z0-9_]{2,})"', open(os.path.join(dp, f), encoding="utf-8").read()):
                if not k.endswith("_") and k not in NOT_KEYS and not k.startswith(("STAIN_", "DOOR_", "WDOOR_", "UVT_", "FAKE_", "ACH_")) or k in ("ACH_UNLOCKED",):
                    used.add(k)
for ch in ["prologue", "ch1"]:
    d = json.load(open(os.path.join(ROOT, "game/data/quests/%s.json" % ch), encoding="utf-8"))
    for q in d["quests"]:
        used |= {q["title_key"], q["description_key"], *q["hint_keys"]}
# dynamic families
used |= {"EVCAT_" + c.upper() for c in ["regrowth", "observation", "uv", "temperature", "analyzer", "photo", "recording", "block_test", "movement", "document"]}
used |= {"LIQ_" + l for l in ["general", "A", "B", "C", "D"]} | {"TYPE_" + t for t in "ABCDE"} | {"ZONE_" + z for z in ["wall", "master", "floor"]}
used |= {f"MAN_TYPE_{t}_{p}" for t in "ABCDE" for p in ["TITLE", "SIGNS", "EVIDENCE", "PROC"]}
used |= {"ACH_%s_%s" % (a, s) for a in ["FIRST_DAY", "CH1", "CH2", "CH3", "CH4", "SECRET", "PERFECT", "HASTY", "RECHECK", "ARCHIVIST", "END_NORMAL", "END_BAD", "END_TRUE", "ALL"] for s in ["NAME", "DESC"]}
missing = sorted(k for k in used if k not in S)
empty = sorted(k for k, v in S.items() if any(not x.strip() for x in v))
print("referenced keys:", len(used), " defined:", len(S))
print("MISSING:", missing)
print("EMPTY:", empty)
sys.exit(1 if missing or empty else 0)
