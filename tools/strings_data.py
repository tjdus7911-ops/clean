# -*- coding: utf-8 -*-
"""All player-facing text (ko / en / ja). Generates game/data/translations/strings.csv.
Keys are referenced from scripts and data files; tools/check_strings.py verifies coverage."""

S = {}
def t(k, ko, en, ja): S[k] = (ko, en, ja)

# ---------------------------------------------------------------- titles / menu
t("TITLE_GAME", "TRACES : 흔적", "TRACES", "TRACES : 痕跡")
t("PROLOGUE_CARD", "프롤로그 — 첫 출근\n새벽환경 · 21:40", "Prologue — First Day\nSaebyeok Environment · 21:40", "プロローグ — 初出勤\nセビョク環境 · 21:40")
t("CH1_TITLE", "CHAPTER 01", "CHAPTER 01", "CHAPTER 01")
t("CH1_SUB", "아무도 살지 않는 304호", "Nobody Lives in 304", "誰も住んでいない304号室")
t("DEMO_END_TITLE", "다음 의뢰: 폐업한 미용실", "Next job: the closed hair salon", "次の依頼：閉店した美容室")
t("DEMO_END_SUB", "빌드 v1은 프롤로그와 챕터 1까지 플레이할 수 있습니다.\n챕터 2~5는 개발 중입니다.", "Build v1 contains the prologue and chapter 1.\nChapters 2–5 are in development.", "ビルドv1はプロローグと第1章までプレイできます。\n第2〜5章は開発中です。")
t("MENU_SUBTITLE", "비정상 현장 전문 특수청소 — 새벽환경", "Abnormal-site special cleaning — Saebyeok Environment", "異常現場専門の特殊清掃 — セビョク環境")
t("MENU_NEW", "새 게임", "New Game", "ニューゲーム")
t("MENU_CONTINUE", "이어하기", "Continue", "つづきから")
t("MENU_CHAPTERS", "챕터 선택", "Chapters", "チャプター選択")
t("MENU_SETTINGS", "설정", "Settings", "設定")
t("MENU_CREDITS", "제작진", "Credits", "クレジット")
t("MENU_QUIT", "종료", "Quit", "終了")
t("MENU_COMING_SOON", "개발 중", "In development", "開発中")
t("MENU_LOCKED", "잠김", "Locked", "未解放")
t("CHAPTER_prologue", "프롤로그 — 첫 출근", "Prologue — First Day", "プロローグ — 初出勤")
t("CHAPTER_ch1", "01 — 아무도 살지 않는 304호", "01 — Nobody Lives in 304", "01 — 誰も住んでいない304号室")
t("CHAPTER_ch2", "02 — 거울이 많은 가게", "02 — The Shop of Mirrors", "02 — 鏡の多い店")
t("CHAPTER_ch3", "03 — 물이 빠지지 않는 목욕탕", "03 — The Bathhouse That Won't Drain", "03 — 水が抜けない銭湯")
t("CHAPTER_ch4", "04 — 끝나지 않는 객실", "04 — The Endless Rooms", "04 — 終わらない客室")
t("CHAPTER_ch5", "05 — 회수된 것들", "05 — What Was Collected", "05 — 回収されたもの")
t("CREDITS_TEXT", "TRACES : 흔적\n\n기획 — 서연\n개발 — Claude (Anthropic) 와 함께\n\n엔진 — Godot Engine 4.3 (MIT)\n3D — Blender (bpy)\n인간형 베이스 메시 — MakeHuman (CC0)\n폰트 — Noto Sans CJK, 나눔손글씨 펜 (SIL OFL)\n텍스처·사운드 — 프로젝트 자체 절차적 생성\n\n이 게임의 인물·단체·사건은 모두 허구입니다.",
  "TRACES\n\nDesign — Seoyeon\nDevelopment — with Claude (Anthropic)\n\nEngine — Godot Engine 4.3 (MIT)\n3D — Blender (bpy)\nHuman base mesh — MakeHuman (CC0)\nFonts — Noto Sans CJK, Nanum Pen Script (SIL OFL)\nTextures & sounds — procedurally generated for this project\n\nAll characters, organisations and events are fictional.",
  "TRACES : 痕跡\n\n企画 — ソヨン\n開発 — Claude (Anthropic) と共に\n\nエンジン — Godot Engine 4.3 (MIT)\n3D — Blender (bpy)\n人体ベースメッシュ — MakeHuman (CC0)\nフォント — Noto Sans CJK, Nanum Pen Script (SIL OFL)\nテクスチャ・サウンド — 本プロジェクトで手続き生成\n\n登場する人物・団体・事件はすべて架空です。")
t("PAUSE_TITLE", "일시정지", "Paused", "一時停止")
t("PAUSE_RESUME", "계속하기", "Resume", "再開")
t("PAUSE_LOAD", "마지막 체크포인트 불러오기", "Load last checkpoint", "最後のチェックポイントをロード")
t("PAUSE_MAIN", "메인 메뉴", "Main menu", "メインメニュー")
t("UI_BACK", "뒤로", "Back", "戻る")
t("UI_CANCEL", "취소", "Cancel", "キャンセル")
t("UI_DROP", "내려놓기", "Put down", "置く")
t("UI_ROTATE", "회전", "Rotate", "回転")
t("UI_INSPECT", "자세히 보기", "Inspect", "よく見る")

# ---------------------------------------------------------------- settings
for k, ko, en, ja in [
    ("SET_FULLSCREEN", "전체 화면", "Fullscreen", "フルスクリーン"), ("SET_RESOLUTION", "해상도", "Resolution", "解像度"),
    ("SET_QUALITY", "그래픽 품질", "Graphics quality", "グラフィック品質"), ("SET_LOW", "낮음", "Low", "低"),
    ("SET_MEDIUM", "중간", "Medium", "中"), ("SET_HIGH", "높음", "High", "高"), ("SET_BRIGHTNESS", "밝기", "Brightness", "明るさ"),
    ("SET_FOV", "시야각(FOV)", "Field of view", "視野角(FOV)"), ("SET_SENS", "마우스 감도", "Mouse sensitivity", "マウス感度"),
    ("SET_INVERT_Y", "마우스 상하 반전", "Invert mouse Y", "マウス上下反転"), ("SET_VOL_MASTER", "전체 음량", "Master volume", "全体音量"),
    ("SET_VOL_SFX", "효과음 음량", "Effects volume", "効果音音量"), ("SET_VOL_VOICE", "음성 음량", "Voice volume", "音声音量"),
    ("SET_VOL_AMB", "환경음 음량", "Ambience volume", "環境音音量"), ("SET_SUB_SIZE", "자막 크기", "Subtitle size", "字幕サイズ"),
    ("SET_SMALL", "작게", "Small", "小"), ("SET_LARGE", "크게", "Large", "大"), ("SET_SHAKE", "화면 흔들림", "Camera bob/shake", "画面の揺れ"),
    ("SET_REDUCE_FLICKER", "깜빡임 효과 완화", "Reduce flicker", "点滅を軽減"), ("SET_HINTS", "단계별 힌트", "Progressive hints", "段階ヒント"),
    ("SET_MARKER", "업무 위치 표시", "Objective marker", "業務位置マーカー"), ("SET_MARKER_ALWAYS", "항상", "Always", "常に"),
    ("SET_MARKER_STUCK", "막혔을 때만 (45초)", "Only when stuck (45 s)", "詰まった時のみ（45秒）"), ("SET_MARKER_OFF", "끄기", "Off", "オフ"),
    ("SET_LANGUAGE", "언어", "Language", "言語"), ("SET_KEYS", "키 설정", "Key bindings", "キー設定"),
    ("SET_PRESS_KEY", "키를 누르세요…", "Press a key…", "キーを押してください…")]:
    t(k, ko, en, ja)
for a, ko, en, ja in [("MOVE_FORWARD", "앞으로", "Forward", "前進"), ("MOVE_BACK", "뒤로", "Back", "後退"), ("MOVE_LEFT", "왼쪽", "Left", "左"),
    ("MOVE_RIGHT", "오른쪽", "Right", "右"), ("SPRINT", "달리기", "Sprint", "走る"), ("CROUCH", "앉기", "Crouch", "しゃがむ"),
    ("INTERACT", "상호작용", "Interact", "調べる"), ("ROTATE_ITEM", "물건 회전", "Rotate item", "物を回転"), ("DROP_ITEM", "내려놓기", "Put down", "置く"),
    ("FLASHLIGHT", "손전등", "Flashlight", "懐中電灯"), ("NOTEBOOK", "업무수첩", "Notebook", "業務手帳"), ("CAMERA_TOOL", "카메라", "Camera", "カメラ"),
    ("HOLSTER", "장비 넣기", "Holster tool", "装備をしまう"), ("HELP", "조작 가이드", "Controls guide", "操作ガイド")]:
    t("KEY_" + a, ko, en, ja)

# ---------------------------------------------------------------- HUD / prompts
# ---------------------------------------------------------------- controls guide (H)
for k, ko, en, ja in [
    ("GUIDE_TITLE", "조작 가이드", "CONTROLS", "操作ガイド"),
    ("GUIDE_HINT", "[%s] 조작 가이드", "[%s] Controls", "[%s] 操作ガイド"),
    ("GUIDE_CLOSE", "[%s] 닫기", "[%s] Close", "[%s] 閉じる"),
    ("GUIDE_BASIC", "기본 조작", "Basics", "基本操作"),
    ("GUIDE_TOOLS", "장비 꺼내기", "Tools", "装備を出す"),
    ("GUIDE_NOW", "지금 손에 든 것", "In your hand now", "今手に持っているもの"),
    ("GUIDE_NO_TOOLS", "아직 장비가 없다. 장비 가방을 챙기면 여기에 나온다.", "No tools yet. They appear here once you pick up the tool bag.", "まだ装備がない。道具バッグを持つとここに表示される。"),
    ("GUIDE_EMPTY_HANDS", "빈손. 물건을 바라보고 상호작용 키로 집거나, 숫자키로 장비를 꺼낸다.", "Empty hands. Look at an object and press Interact to pick it up, or press a number key for a tool.", "手ぶら。物を見て調べるキーで持つか、数字キーで装備を出す。"),
    ("GUIDE_LOOK", "둘러보기", "Look around", "見回す"), ("GUIDE_MOVE", "이동", "Move", "移動"),
    ("GUIDE_MOUSE", "마우스", "Mouse", "マウス"), ("GUIDE_WHEEL", "휠", "Wheel", "ホイール"),
    ("GUIDE_NEXT_TOOL", "장비 바꾸기", "Switch tool", "装備切替"),
    ("GUIDE_INTERACT", "상호작용 · 집기 · 문 열기", "Interact · pick up · open", "調べる・持つ・開ける"),
    ("MOUSE_LMB", "좌클릭", "LMB", "左クリック"), ("MOUSE_RMB", "우클릭", "RMB", "右クリック"),
    ("MOUSE_LMB_HOLD", "좌클릭 누른 채", "Hold LMB", "左クリック長押し"), ("MOUSE_RMB_HOLD", "우클릭 누른 채", "Hold RMB", "右クリック長押し"),
    ("GUIDE_TOAST_TOOLS", "장비 사용법은 [%s] 조작 가이드에서 볼 수 있다", "Press [%s] to see how to use your tools", "装備の使い方は [%s] 操作ガイドで確認できる"),
    ("PAUSE_GUIDE", "조작 가이드", "Controls", "操作ガイド"),
    # per-tool usage: "input|what it does" lines separated by ;
    ("GUIDE_rag", "LMBH+MOUSE|얼룩 위에서 문질러 닦기;LMB@BUCKET|양동이를 보고 눌러 걸레 헹구기", "LMBH+MOUSE|Scrub over a stain;LMB@BUCKET|Rinse the rag while looking at the bucket", "LMBH+MOUSE|汚れの上でこすって拭く;LMB@BUCKET|バケツを見て雑巾をすすぐ"),
    ("GUIDE_mop", "LMBH+MOUSE|바닥을 보고 밀어서 닦기;LMB@BUCKET|양동이를 보고 눌러 밀대 헹구기", "LMBH+MOUSE|Look at the floor and push to mop;LMB@BUCKET|Rinse the mop while looking at the bucket", "LMBH+MOUSE|床を見て押して拭く;LMB@BUCKET|バケツを見てモップをすすぐ"),
    ("GUIDE_spray", "LMBH|누르는 동안 분사;RMB|약품 바꾸기 (2종 이상일 때)", "LMBH|Spray while held;RMB|Switch liquid (when you have 2+)", "LMBH|押している間噴射;RMB|薬剤を切り替える（2種以上）"),
    ("GUIDE_uv", "LMB|UV 라이트 켜기 / 끄기;MOUSE|비춘 곳에 숨은 흔적이 드러난다", "LMB|UV light on / off;MOUSE|Hidden traces show where you shine it", "LMB|UVライト オン／オフ;MOUSE|照らした所に隠れた痕跡が浮かぶ"),
    ("GUIDE_thermo", "LMBH|대상을 겨누고 측정 (수치가 멈출 때까지);RMB|측정 중 수치가 안정되면 기록", "LMBH|Aim at a target and measure until it settles;RMB|Record the reading once it is steady", "LMBH|対象に向けて測定（数値が止まるまで）;RMB|数値が安定したら記録"),
    ("GUIDE_analyzer", "LMBH|대상에 대고 시료 채취 (게이지가 찰 때까지)", "LMBH|Hold against a target to take a sample (until the gauge fills)", "LMBH|対象に当てて試料採取（ゲージが満ちるまで）"),
    ("GUIDE_scraper", "LMBH+MOUSE|벽지 가장자리를 보고 잡아당겨 뜯기", "LMBH+MOUSE|Look at a wallpaper edge and drag to peel", "LMBH+MOUSE|壁紙の端を見て引っ張って剥がす"),
    ("GUIDE_recorder", "LMB|녹음 시작 / 정지;RMB|마지막 녹음 재생", "LMB|Start / stop recording;RMB|Play back the last clip", "LMB|録音開始／停止;RMB|最後の録音を再生"),
    ("GUIDE_camera", "LMB|사진 촬영 (증거로 저장);KEY:camera_tool|카메라 꺼내기 / 넣기", "LMB|Take a photo (saved as evidence);KEY:camera_tool|Take out / put away the camera", "LMB|写真撮影（証拠として保存）;KEY:camera_tool|カメラを出す／しまう"),
    ("GUIDE_held", "RMBH+MOUSE|자세히 보기 (돌려 보기);KEY:rotate_item|누른 채 마우스로 방향 돌리기;KEY:drop_item|바라보는 곳에 내려놓기", "RMBH+MOUSE|Inspect closely (turn it);KEY:rotate_item|Hold and move the mouse to rotate;KEY:drop_item|Put it down where you look", "RMBH+MOUSE|よく見る（回して見る）;KEY:rotate_item|押しながらマウスで回転;KEY:drop_item|見ている所に置く"),
    ("GUIDE_BAG_PACKED", "장비는 가방 안에 있다. 현장에서 장비 가방을 내려놓아야 꺼낼 수 있다.", "Tools are packed. Put the tool bag down on site to take them out.", "装備はバッグの中。現場で道具バッグを置くと取り出せる。"),
    ("GUIDE_BUCKET", "양동이 앞", "at bucket", "バケツで"),
    ]:
    t(k, ko, en, ja)

t("HUD_CURRENT_TASK", "현재 업무", "CURRENT TASK", "現在の業務")
t("HUD_PROGRESS", "진행률: %d%%", "Progress: %d%%", "進行率: %d%%")
t("HUD_SAVED", "체크포인트 저장됨", "Checkpoint saved", "チェックポイント保存")
t("HUD_PHOTO_SAVED", "사진 저장", "Photo saved", "写真を保存")
t("HUD_RAG", "걸레 오염 %d%%", "Rag dirt %d%%", "雑巾の汚れ %d%%")
t("HUD_MOP", "밀대 오염 %d%%", "Mop dirt %d%%", "モップの汚れ %d%%")
t("HUD_RAG_RINSE", "— 양동이에 헹구세요", "— rinse in the bucket", "— バケツですすいでください")
t("HUD_ON", "켜짐", "On", "オン")
t("HUD_OFF", "꺼짐", "Off", "オフ")
t("ACH_UNLOCKED", "도전과제 달성: %s", "Achievement: %s", "実績解除: %s")
P = [
 ("PROMPT_OPEN", "열기", "Open", "開ける"), ("PROMPT_CLOSE", "닫기", "Close", "閉める"),
 ("PROMPT_LOCKED", "잠겨 있다", "Locked", "鍵がかかっている"), ("PROMPT_NOT_MY_JOB", "다른 집이다", "Someone else's flat", "他人の部屋だ"),
 ("PROMPT_BASEMENT_LOCKED", "지하 창고 — 잠겨 있다", "Basement storage — locked", "地下倉庫 — 施錠されている"),
 ("PROMPT_PICK", "%s 집기", "Pick up %s", "%s を持つ"), ("PROMPT_COVER", "%s에 차단 천 씌우기", "Cover %s with the blocking cloth", "%s に遮断布をかぶせる"),
 ("PROMPT_UNCOVER", "%s의 천 걷기", "Remove cloth from %s", "%s の布を外す"),
 ("PROMPT_TALK_KANG", "대표와 대화", "Talk to the CEO", "代表と話す"), ("PROMPT_TAKE_NOTEBOOK", "업무수첩 챙기기", "Take the notebook", "業務手帳を取る"),
 ("PROMPT_READ_REQUEST", "의뢰서 확인", "Read the job request", "依頼書を確認"), ("PROMPT_LOCKER", "작업복 보관함 — 보호장비 챙기기", "Work locker — take PPE", "作業服ロッカー — 保護具を取る"),
 ("PROMPT_TAKE_TOOLBAG", "도구 가방 챙기기", "Take the tool bag", "道具バッグを取る"), ("PROMPT_LEAVE_SITE", "현장으로 출발", "Leave for the site", "現場へ出発"),
 ("PROMPT_NOT_YET", "아직 실습이 남았다", "Training isn't finished", "まだ実習が残っている"),
 ("PROMPT_WEAR_PPE", "보호장비 착용 (마스크·장갑·덧신)", "Put on PPE (mask, gloves, shoe covers)", "保護具を着用（マスク・手袋・シューカバー）"),
 ("PROMPT_BREAKER", "두꺼비집 — 차단기 올리기", "Fuse box — reset the breaker", "ブレーカー — 戻す"),
 ("PROMPT_SWITCH", "%s 조명 스위치", "%s light switch", "%s の照明スイッチ"), ("PROMPT_DESK_DRAWER", "책상 서랍 열기", "Open the desk drawer", "机の引き出しを開ける"),
 ("PROMPT_OPEN_LID", "봉인 용기 뚜껑 열기", "Open the container lid", "封印容器のふたを開ける"), ("PROMPT_CLOSE_LID", "뚜껑 닫기", "Close the lid", "ふたを閉める"),
 ("PROMPT_TAKE_OUT_HINT", "안의 물건을 보고 E: 꺼내기", "look at the item, E: take out", "中の物を見てE：取り出す"),
 ("PROMPT_PLACE_IN_BOX", "%s 넣기", "Place %s inside", "%s を入れる"), ("PROMPT_UNLATCH_FIRST", "잠금장치를 먼저 풀어야 한다", "Release the latches first", "先に留め具を外す"),
 ("PROMPT_LATCH", "잠금장치 잠그기", "Lock latch", "留め具をかける"), ("PROMPT_UNLATCH", "잠금장치 풀기", "Release latch", "留め具を外す"),
 ("PROMPT_WRITE_LABEL", "봉인 라벨 작성", "Write the seal label", "封印ラベルを書く"), ("PROMPT_REWRITE_LABEL", "라벨 다시 쓰기", "Rewrite the label", "ラベルを書き直す"),
 ("PROMPT_SCRUB", "문지르기", "Scrub", "こする"), ("PROMPT_SCRUB_MOVE", "마우스를 움직여 문지르세요", "Move the mouse to scrub", "マウスを動かしてこする"),
 ("PROMPT_RINSE_RAG", "걸레 헹구기", "Rinse the rag", "雑巾をすすぐ"), ("PROMPT_RINSE_MOP", "밀대 헹구기", "Rinse the mop", "モップをすすぐ"),
 ("PROMPT_MOP", "밀대질", "Mop", "モップがけ"), ("PROMPT_MOP_MOVE", "바닥을 보며 마우스·이동으로 밀기", "Look at the floor; move the mouse or walk", "床を見てマウス・移動で拭く"),
 ("PROMPT_MOP_LOOK_FLOOR", "바닥을 조준하세요", "Aim at the floor", "床に向けてください"),
 ("PROMPT_SPRAY", "분사", "Spray", "噴射"), ("PROMPT_SPRAY_ON", "%s을(를) %s에 분사", "Spray %s on %s", "%s を %s に噴射"),
 ("PROMPT_SWAP_BOTTLE", "약품 교체", "Swap bottle", "薬剤を交換"), ("PROMPT_UV_ON", "UV 켜기", "UV on", "UV オン"), ("PROMPT_UV_OFF", "UV 끄기", "UV off", "UV オフ"),
 ("PROMPT_MEASURE", "측정 (누르고 있기)", "Measure (hold)", "測定（長押し）"), ("PROMPT_HOLD_STEADY", "값이 안정될 때까지 유지", "Hold until the value settles", "値が安定するまで保持"),
 ("PROMPT_RECORD_READING", "측정값 기록", "Log reading", "測定値を記録"), ("PROMPT_SAMPLE", "정밀 측정 (2초간 고정)", "Precise sample (hold still 2 s)", "精密測定（2秒静止）"),
 ("PROMPT_SAMPLING", "측정 중… %d%%", "Sampling… %d%%", "測定中… %d%%"),
 ("PROMPT_PEEL_GRAB", "벽지 가장자리 잡기", "Grab the wallpaper edge", "壁紙の端をつかむ"),
 ("PROMPT_PEEL_DRAG", "마우스를 아래로 당기세요", "Drag the mouse down", "マウスを下へ引く"),
 ("PROMPT_PEEL_AIM_EDGE", "벽지 윗부분 가장자리를 조준하세요", "Aim at the top edge of the sheet", "壁紙の上端を狙ってください"),
 ("PROMPT_REC_START", "녹음 시작", "Start recording", "録音開始"), ("PROMPT_REC_STOP", "녹음 정지", "Stop recording", "録音停止"),
 ("PROMPT_REC_PLAY", "재생", "Play back", "再生"), ("PROMPT_PHOTO", "촬영", "Take photo", "撮影"),
]
for p in P: t(*p)

# ---------------------------------------------------------------- tools / items / liquids / targets
for k, ko, en, ja in [("TOOL_RAG", "걸레", "Rag", "雑巾"), ("TOOL_MOP", "밀대", "Flat mop", "モップ"), ("TOOL_SPRAY", "분무기", "Sprayer", "スプレー"),
    ("TOOL_UV", "UV 손전등", "UV flashlight", "UVライト"), ("TOOL_THERMO", "온도 측정기", "IR thermometer", "温度計"),
    ("TOOL_ANALYZER", "비정상 오염 분석기", "Contamination analyzer", "異常汚染分析器"), ("TOOL_SCRAPER", "벽지 스크레이퍼", "Wallpaper scraper", "壁紙スクレーパー"),
    ("TOOL_RECORDER", "녹음기", "Voice recorder", "録音機"), ("TOOL_CAMERA", "카메라", "Camera", "カメラ"),
    ("ITEM_MIRROR", "오래된 거울", "Old vanity mirror", "古い鏡"), ("ITEM_CASSETTE", "카세트 녹음기", "Cassette recorder", "カセットレコーダー"),
    ("ITEM_DOLL", "낡은 인형", "Worn doll", "古い人形"), ("ITEM_CLOTH", "반사면 차단 천", "Blocking cloth", "反射面遮断布"),
    ("ITEM_TOOLBAG", "도구 가방", "Tool bag", "道具バッグ"), ("ITEM_MUG", "연습용 머그컵", "Practice mug", "練習用マグカップ"),
    ("ITEM_SAMPLE_JAR", "시료 병", "Sample jar", "試料瓶"),
    ("LIQ_general", "일반 세정제", "General cleaner", "一般洗浄剤"), ("LIQ_A", "A형 제거제 (잔류형)", "Remover A (residual)", "A型除去剤（残留型）"),
    ("LIQ_B", "B형 제거제 (이동형)", "Remover B (moving)", "B型除去剤（移動型）"), ("LIQ_C", "C형 제거제 (반사형)", "Remover C (reflective)", "C型除去剤（反射型）"),
    ("LIQ_D", "D형 제거제 (매개체형)", "Remover D (medium)", "D型除去剤（媒介型）"),
    ("TGT_SURFACE", "표면", "surface", "表面"), ("TGT_HAND_WALL", "손자국 벽면", "handprint wall", "手形の壁"), ("TGT_AREA", "주변", "surroundings", "周辺"),
    ("TGT_LIVING", "거실", "living room", "リビング"), ("TGT_MASTER", "안방", "master bedroom", "寝室"), ("TGT_CORRIDOR", "공용 복도", "corridor", "共用廊下"),
    ("TGT_OFFICE", "사무실", "office", "事務所"),
    ("ROOM_LIVING", "거실", "Living room", "リビング"), ("ROOM_MASTER", "안방", "Master bedroom", "寝室"), ("ROOM_SMALL", "작은방", "Small room", "小部屋"),
    ("ROOM_KITCHEN", "주방", "Kitchen", "台所"), ("ROOM_BATH", "화장실", "Bathroom", "浴室"),
    ("LOC_NEAR_MIRROR", "장롱 속 거울 앞", "in front of the wardrobe mirror", "タンスの鏡の前"), ("LOC_HAND_WALL", "손자국 벽 앞", "at the handprint wall", "手形の壁の前"),
    ("LOC_NEAR_CASSETTE", "카세트 녹음기 옆", "next to the cassette recorder", "カセットレコーダーの横"),
    ("ZONE_wall", "거실 벽면", "living-room wall", "リビングの壁"), ("ZONE_master", "안방 장롱", "master-bedroom wardrobe", "寝室のタンス"), ("ZONE_floor", "거실 바닥", "living-room floor", "リビングの床"),
    ("DIR_1", "거실 벽에서 안방 쪽으로 끌린 자국", "dragged from the living-room wall toward the bedroom", "リビングの壁から寝室方向へ引きずられた跡"),
    ("DIR_2", "안방 문턱을 넘어 들어감", "crossing the bedroom threshold", "寝室の敷居を越えて入る"),
    ("DIR_3", "안방 바닥에서 장롱 쪽으로 이어짐", "continuing across the bedroom floor to the wardrobe", "寝室の床からタンスへ続く")]:
    t(k, ko, en, ja)

# ---------------------------------------------------------------- notebook
for k, ko, en, ja in [("NB_BRAND", "새벽환경 / 내부 열람용", "SAEBYEOK ENVIRONMENT / INTERNAL", "セビョク環境 / 社内閲覧用"),
    ("NB_TITLE", "현장 작업수첩", "Field Notebook", "現場作業手帳"), ("NB_CLOSE", "수첩 닫기", "Close", "手帳を閉じる"), ("NB_CLOSE_HINT", "Tab / Esc 닫기", "Tab / Esc to close", "Tab / Esc で閉じる"),
    ("NB_TAB_REQUEST", "오늘의 의뢰", "Today's job", "本日の依頼"), ("NB_TAB_CHECKLIST", "업무 체크리스트", "Checklist", "業務チェックリスト"),
    ("NB_TAB_EVIDENCE", "현장 증거", "Evidence", "現場の証拠"), ("NB_TAB_MANUAL", "비정상 현상 매뉴얼", "Anomaly manual", "異常現象マニュアル"),
    ("NB_TAB_JUDGEMENT", "현장 판단", "Judgement", "現場判断"), ("NB_TAB_PERSONAL", "개인 기록", "Personal notes", "個人記録"),
    ("NB_TAB_REPORT", "최종 보고서", "Final report", "最終報告書"), ("NB_NO_REQUEST", "확인된 의뢰가 없다.", "No job assigned.", "確認された依頼はない。"),
    ("NB_DONE_COUNT", "완료 %d / %d", "Done %d / %d", "完了 %d / %d"), ("NB_MEMO", "작업 메모:", "Work memo:", "作業メモ:"),
    ("NB_PHOTOS", "촬영 사진 (클릭하여 확대)", "Photos (click to enlarge)", "写真（クリックで拡大）"), ("NB_NONE", "아직 없음", "None yet", "まだない"),
    ("NB_RECORDINGS", "녹음 파일", "Recordings", "録音ファイル"), ("NB_NO_JUDGEMENT", "이 현장에서는 판단할 것이 없다.", "Nothing to judge here.", "この現場で判断することはない。"),
    ("NB_NO_REPORT", "보고서 양식이 없다.", "No report form.", "報告書の様式がない。"),
    ("REQ_NO", "의뢰 번호", "Job no.", "依頼番号"), ("REQ_ADDRESS", "현장 주소", "Address", "現場住所"), ("REQ_CLIENT", "의뢰인", "Client", "依頼人"),
    ("REQ_REPORT", "신고 내용", "Reported", "申告内容"), ("REQ_REQUEST", "작업 요청", "Requested work", "作業依頼"), ("REQ_PAY", "지급 예정 급여", "Pay", "支給予定"),
    ("REQ_CAUTION", "주의사항", "CAUTION", "注意事項"),
    ("REQ1_NO", "001", "001", "001"), ("REQ1_ADDR", "○○시 ○○구 새솔아파트 3동 304호", "Saesol Apartments, Bldg 3, Unit 304", "セソルアパート3棟304号室"),
    ("REQ1_CLIENT", "집주인 (성명 비공개)", "Landlord (name withheld)", "家主（氏名非公開）"),
    ("REQ1_REPORT", "세입자가 나간 뒤 집을 청소했는데 다음 날이면 벽에 손자국이 다시 생깁니다. 집 안에서 사람이 돌아다니는 소리도 들립니다. (사망 사건 없음)",
      "After the tenant moved out we cleaned the flat, but by the next day handprints are back on the wall. We also hear someone walking around inside. (No deaths.)",
      "入居者が退去した後に掃除したが、翌日には壁に手形が戻っている。家の中を人が歩き回る音も聞こえる。（死亡事案なし）"),
    ("REQ1_REQUEST", "현장 기록 → 일반 청소 → 비정상 오염 조사·판단 → 원인 물건 처리·봉인 → 잔류 검사 → 최종 청소·기록 → 보고",
      "Document → general cleaning → investigate & judge → treat & seal the cause → residual check → final cleaning & photos → report",
      "現場記録 → 一般清掃 → 異常汚染の調査・判断 → 原因物の処理・封印 → 残留検査 → 最終清掃・記録 → 報告"),
    ("REQ1_PAY", "350,000원", "₩350,000", "35万ウォン"),
    ("REQ1_CAUTION", "같은 얼룩을 계속 닦지 말 것. 두 번 이상 재발하면 매뉴얼에 따라 원인을 조사할 것. 봉인한 물건은 열지 말고 회사로 가져올 것.",
      "Do not keep scrubbing the same stain. If it returns twice, investigate the cause per the manual. Do not open sealed objects; bring them to the company.",
      "同じ汚れを拭き続けないこと。2回以上再発したらマニュアルに従い原因を調査。封印した物は開けずに会社へ持ち帰ること。"),
    ("EVCAT_REGROWTH", "재발 기록", "Recurrence", "再発記録"), ("EVCAT_OBSERVATION", "현장 관찰", "Observation", "現場観察"), ("EVCAT_UV", "UV 조사", "UV", "UV調査"),
    ("EVCAT_TEMPERATURE", "온도", "Temperature", "温度"), ("EVCAT_ANALYZER", "분석기", "Analyzer", "分析器"), ("EVCAT_PHOTO", "사진", "Photo", "写真"),
    ("EVCAT_RECORDING", "녹음", "Recording", "録音"), ("EVCAT_BLOCK_TEST", "차단 시험", "Blocking test", "遮断試験"), ("EVCAT_MOVEMENT", "움직임·작동", "Movement", "動き・作動"),
    ("EVCAT_DOCUMENT", "문서", "Document", "文書")]:
    t(k, ko, en, ja)

# evidence texts
for k, ko, en, ja in [
    ("EV_TEMP", "온도 — %s: %s°C (실내 %s°C)", "Temperature — %s: %s°C (room %s°C)", "温度 — %s: %s°C（室内 %s°C）"),
    ("EV_ANALYZER", "분석기 — %s 부근: %s", "Analyzer — near %s: %s", "分析器 — %s 付近: %s"),
    ("EV_REGROWTH", "닦아낸 손자국이 같은 위치에 다시 나타남 (%s회)", "Cleaned handprints reappeared in the same place (x%s)", "拭き取った手形が同じ位置に再出現（%s回）"),
    ("EV_BEHIND_WALLPAPER", "벽지 뒤에서 같은 손자국 수십 개 발견. 손가락이 비정상적으로 김", "Dozens of the same prints behind the wallpaper; the fingers are abnormally long", "壁紙の裏に同じ手形が数十個。指が異常に長い"),
    ("EV_BEHIND_REGROW", "벽지 뒤 손자국은 닦는 즉시 다시 번짐", "The prints behind the paper spread back as soon as they are wiped", "壁紙裏の手形は拭いた直後に滲み戻る"),
    ("EV_UV_TRACE", "UV 흔적: %s", "UV trace: %s", "UV痕跡: %s"),
    ("EV_UV_WARDROBE", "UV 흔적이 장롱 가운데 문 안쪽으로 들어감", "UV trail goes inside the wardrobe's centre doors", "UV痕跡がタンス中央の扉の内側へ入る"),
    ("EV_UV_MIRROR", "UV 흔적이 거울 뒷면에서 시작됨", "The UV trail starts at the back of the mirror", "UV痕跡が鏡の裏面から始まっている"),
    ("EV_BLOCK_TEST", "%s을(를) 천으로 가린 동안 손자국 재발이 멈춤", "While %s was covered, the handprints stopped returning", "%s を布で覆っている間、手形の再発が止まった"),
    ("EV_CASSETTE_SELF", "카세트 녹음기가 저절로 딸깍 소리를 내며 잡음이 남", "The cassette recorder clicked on by itself and hissed", "カセットレコーダーが勝手にカチッと鳴り、雑音が出た"),
    ("EV_RECORDING_ANOMALY", "녹음 — %s: 실제로 들리지 않던 소리가 녹음됨", "Recording — %s: sounds not heard in the room were captured", "録音 — %s: 実際には聞こえなかった音が録音された"),
    ("EV_RECORDING_NORMAL", "녹음 — %s: 특이사항 없음", "Recording — %s: nothing unusual", "録音 — %s: 異常なし"),
    ("EV_WRONG_REACTION", "%s에 %s 사용 → 조명 깜빡임, 손자국 증가", "%s treated with %s → lights flickered, more handprints", "%s に %s を使用 → 照明点滅、手形増加"),
    ("EV_ENTITY_CEILING", "정전 중 천장에 붙은 형체를 목격. 손자국이 천장까지 이어짐", "During the blackout a figure clung to the ceiling; prints continue up to it", "停電中、天井に張り付く人影を目撃。手形が天井まで続く"),
    ("EV_PHOTO_ENTITY", "사진에 형체가 찍힘", "A figure appears in a photo", "写真に人影が写った")]:
    t(k, ko, en, ja)

# manual
t("MAN_INTRO", "비정상 오염은 원인이 되는 매개체 또는 공간 조건이 반드시 존재한다. 눈에 보이는 얼룩만 닦아서는 제거되지 않는다. 판단은 서로 다른 장비로 얻은 증거 두 가지 이상으로 할 것.",
  "Every abnormal contamination has a medium or spatial condition. Wiping the visible stain does not remove it. Base judgements on at least two pieces of evidence from different methods.",
  "異常汚染には必ず原因となる媒介物または空間条件がある。見える汚れを拭くだけでは除去できない。判断は異なる手段で得た2つ以上の証拠で行うこと。")
for T, title, signs, ev, proc in [
 ("A", ("TYPE A — 잔류형", "TYPE A — Residual", "TYPE A — 残留型"),
   ("특징: 제거한 얼룩이 같은 위치에 다시 나타남 / 벽지 뒤에서 동일 흔적 / 특정 구역에 오염 집중", "Signs: removed stains return in the same place / same traces behind wallpaper / contamination concentrated in one area", "特徴: 除去した汚れが同じ位置に再出現 / 壁紙裏に同じ痕跡 / 特定区域に汚染が集中"),
   ("필요한 증거: 재발 기록, UV 반응, 주변 매개체 반응", "Evidence: recurrence record, UV reaction, reaction of a nearby medium", "必要な証拠: 再発記録、UV反応、周辺媒介物の反応"),
   ("대응: 일반 청소 중단 → 오염 시작 위치 조사 → 원인 물건 식별 → A형 제거제 → 매개체 봉인", "Procedure: stop general cleaning → find where it starts → identify the object → remover A → seal the medium", "対応: 一般清掃中止 → 汚染の起点を調査 → 原因物特定 → A型除去剤 → 媒介物封印")),
 ("B", ("TYPE B — 이동형", "TYPE B — Moving", "TYPE B — 移動型"),
   ("특징: 발자국·손자국이 위치를 이동 / 작업자의 움직임에 반응 / 청소할수록 다른 위치에 나타남", "Signs: footprints/handprints change position / react to the worker's movement / appear elsewhere as you clean", "特徴: 足跡・手形が移動 / 作業者の動きに反応 / 清掃するほど別の位置に出る"),
   ("필요한 증거: 서로 다른 위치의 흔적 기록, 이동 방향, 온도 변화", "Evidence: traces at different positions, direction of travel, temperature change", "必要な証拠: 異なる位置の痕跡記録、移動方向、温度変化"),
   ("대응: 이동 경로 기록 → 시작 지점 확인 → B형 제거제 → 원인 격리", "Procedure: record the path → find the start point → remover B → isolate the cause", "対応: 移動経路記録 → 起点確認 → B型除去剤 → 原因隔離")),
 ("C", ("TYPE C — 반사형", "TYPE C — Reflective", "TYPE C — 反射型"),
   ("특징: 거울 속 공간과 실제 공간이 다름 / 반사면에서만 형체가 나타남", "Signs: the reflected space differs from the real one / figures appear only in reflections", "特徴: 鏡の中と実際の空間が異なる / 反射面にだけ人影が出る"),
   ("필요한 증거: 반사면 사진, 실제 공간과의 차이, 차단 전후 분석기 반응", "Evidence: photos of the reflection, differences from the real space, analyzer before/after blocking", "必要な証拠: 反射面の写真、実空間との差、遮断前後の分析器反応"),
   ("대응: 반사면 조사 → 원인 거울 식별 → 차단 천 → C형 제거제 → 봉인", "Procedure: survey reflections → identify the mirror → blocking cloth → remover C → seal", "対応: 反射面調査 → 原因の鏡を特定 → 遮断布 → C型除去剤 → 封印")),
 ("D", ("TYPE D — 매개체형", "TYPE D — Medium", "TYPE D — 媒介型"),
   ("특징: 특정 물건 주변에서 반복 / 전원 없이 작동하는 기기 / 녹음기에 이상 음성", "Signs: repeats around one object / devices running without power / abnormal voices on recordings", "特徴: 特定の物の周辺で反復 / 電源なしで動く機器 / 録音に異常音声"),
   ("필요한 증거: 소리 또는 움직임 기록, 분석기 반응, 물건과 현상의 연관성", "Evidence: sound or movement record, analyzer reaction, link between object and phenomenon", "必要な証拠: 音や動きの記録、分析器反応、物と現象の関連"),
   ("대응: 매개체 식별 → D형 제거제 → 지정 용기에 봉인 → 잔류 확인", "Procedure: identify the medium → remover D → seal in the container → residual check", "対応: 媒介物特定 → D型除去剤 → 指定容器に封印 → 残留確認")),
 ("E", ("TYPE E — 공간형", "TYPE E — Spatial", "TYPE E — 空間型"),
   ("특징: 동일한 공간이 반복 / 문이 다른 장소로 연결 / 구조와 물건 위치가 변함", "Signs: the same space repeats / doors lead elsewhere / layout and objects change", "特徴: 同じ空間が繰り返す / 扉が別の場所へ繋がる / 構造や物の位置が変わる"),
   ("필요한 증거: 동일 구역의 서로 다른 사진, 공간 변화 기록, 반복의 시작 조건", "Evidence: different photos of the same area, change log, the start condition", "必要な証拠: 同じ区域の異なる写真、空間変化の記録、反復の開始条件"),
   ("대응: (일부 누락) 기준점 확인 → … → 정상 출입 경로 복구", "Procedure: (partially missing) check reference points → … → restore the normal route", "対応:（一部欠落）基準点確認 → … → 正常な出入経路の復旧"))]:
    t(f"MAN_TYPE_{T}_TITLE", *title); t(f"MAN_TYPE_{T}_SIGNS", *signs); t(f"MAN_TYPE_{T}_EVIDENCE", *ev); t(f"MAN_TYPE_{T}_PROC", *proc)
t("MAN_LOCKED", "이 페이지는 아직 지급되지 않았다.", "This page hasn't been issued yet.", "このページはまだ支給されていない。")
t("MAN_REMOVERS", "특수 제거제: 분무기에서 우클릭으로 약품을 교체한다. 잘못된 제거제는 오염 강도를 높일 수 있다. (가상의 약품 — 실제 화학제품 아님)",
  "Special removers: right-click with the sprayer to swap bottles. The wrong remover can intensify contamination. (Fictional products.)",
  "特殊除去剤: スプレーを右クリックで薬剤交換。誤った除去剤は汚染を強めることがある。（架空の薬剤）")
t("MAN_SEAL", "봉인: 뚜껑 열기 → 물건 넣기 → 뚜껑 닫기 → 잠금장치 2개 → 라벨 작성. 잘못 봉인했다면 역순으로 풀 수 있다. 봉인 후 분석기로 잔류 검사.",
  "Sealing: open lid → put the object in → close lid → both latches → write the label. A wrong seal can be undone in reverse. Run the residual check with the analyzer afterwards.",
  "封印: ふたを開ける → 物を入れる → ふたを閉める → 留め具2つ → ラベル記入。誤った封印は逆の手順で解除できる。封印後は分析器で残留検査。")
t("MAN_HANDNOTE", "차가운 물건이 전부 원인은 아니다. 분석기도 이름은 안 알려준다. — 김", "Not every cold object is the cause. The analyzer won't tell you names either. — K.", "冷たい物が全部原因とは限らない。分析器も名前は教えてくれない。— キム")
for T, ko, en, ja in [("A", "TYPE A 잔류형", "TYPE A Residual", "TYPE A 残留型"), ("B", "TYPE B 이동형", "TYPE B Moving", "TYPE B 移動型"),
    ("C", "TYPE C 반사형", "TYPE C Reflective", "TYPE C 反射型"), ("D", "TYPE D 매개체형", "TYPE D Medium", "TYPE D 媒介型"), ("E", "TYPE E 공간형", "TYPE E Spatial", "TYPE E 空間型")]:
    t("TYPE_" + T, ko, en, ja)
for T, ko, en, ja in [("A", "A형 제거제 + 봉인", "Remover A + seal", "A型除去剤＋封印"), ("B", "B형 제거제 + 격리", "Remover B + isolate", "B型除去剤＋隔離"),
    ("C", "차단 천 + C형 제거제 + 봉인", "Cloth + remover C + seal", "遮断布＋C型除去剤＋封印"), ("D", "D형 제거제 + 봉인", "Remover D + seal", "D型除去剤＋封印"),
    ("CLEAN", "일반 청소만", "General cleaning only", "一般清掃のみ")]:
    t("TREAT_" + T, ko, en, ja)
for k, ko, en, ja in [
    ("DX_INTRO", "판단 결과는 알려주지 않는다. 처리 후 현장의 변화로 확인할 것.", "You will not be told whether you are right. Check the site after treatment.", "判断の正否は告げられない。処理後の現場の変化で確かめること。"),
    ("DX_TYPE", "이상 현상 유형", "Phenomenon type", "異常現象の類型"), ("DX_CAUSE", "원인 물건", "Cause object", "原因物"),
    ("DX_TREATMENT", "처리 방법", "Treatment", "処理方法"), ("DX_EVIDENCE", "판단 근거 (서로 다른 종류 2개 이상)", "Supporting evidence (2+ different kinds)", "判断根拠（異なる種類2つ以上）"),
    ("DX_SUBMIT", "판단 기록", "File judgement", "判断を記録"), ("DX_NO_CANDIDATES", "아직 조사한 물건이 없다.", "No objects examined yet.", "まだ調べた物がない。"),
    ("DX_ERR_TYPE", "유형을 선택하세요.", "Choose a type.", "類型を選んでください。"), ("DX_ERR_CAUSE", "원인 물건을 선택하세요.", "Choose the cause object.", "原因物を選んでください。"),
    ("DX_ERR_TREATMENT", "처리 방법을 선택하세요.", "Choose a treatment.", "処理方法を選んでください。"),
    ("DX_ERR_EVIDENCE", "서로 다른 종류의 증거가 두 가지 이상 필요하다.", "You need at least two different kinds of evidence.", "異なる種類の証拠が2つ以上必要だ。"),
    ("DX_FILED", "기록됨: %s / %s / %s", "Filed: %s / %s / %s", "記録済み: %s / %s / %s"),
    ("LABEL_TITLE", "봉인 라벨", "Seal label", "封印ラベル"), ("LABEL_HINT", "용기 안에 넣은 물건을 적는다.", "Write what you put inside.", "容器に入れた物を書く。"),
    ("LABEL_SITE", "의뢰", "Job", "依頼"),
    ("RPT_SITE", "현장", "Site", "現場"), ("RPT_CLEAN_RATE", "일반 오염 제거율", "General cleaning", "一般汚染除去率"),
    ("RPT_TYPE", "비정상 현상 유형", "Anomaly type", "異常現象の類型"), ("RPT_SEALED", "봉인 물건", "Sealed object", "封印物"),
    ("RPT_RESIDUAL", "잔류 검사", "Residual check", "残留検査"), ("RPT_NOTES", "특이사항", "Notes", "特記事項"),
    ("RPT_RES_PASS", "통과", "Passed", "合格"), ("RPT_RES_PENDING", "미실시 / 미통과", "Not done / failed", "未実施／不合格"),
    ("RPT_NOTE_NONE", "없음", "None", "なし"), ("RPT_NOTE_RESEAL", "잘못 봉인 후 재봉인함", "Resealed after a wrong seal", "誤封印の後に再封印"),
    ("RPT_NOTE_REGROW", "손자국 반복 재발", "Handprints recurred repeatedly", "手形が繰り返し再発"),
    ("RPT_SUBMIT", "보고서 제출", "Submit report", "報告書を提出"), ("RPT_SUBMITTED", "제출 완료.", "Submitted.", "提出済み。"),
    ("MEMO_REGROWTH", "벽면의 손자국이 제거 후 다시 나타났다.", "The handprints came back after cleaning.", "壁の手形が除去後に再び現れた。"),
    ("MEMO_STOP_CLEANING", "두 번째 재발. 닦지 말고 원인부터.", "Second recurrence. Stop wiping, find the cause.", "2回目の再発。拭くのをやめて原因から。"),
    ("MEMO_WRONG_REACTION", "처리 후 오히려 심해졌다. 판단 다시 볼 것.", "It got worse after treatment. Re-check the judgement.", "処理後かえって悪化した。判断を見直すこと。"),
    ("MEMO_RESIDUAL_FAIL", "잔류 반응이 남아 있다. 봉인을 다시 확인할 것.", "Residual readings remain. Re-check the seal.", "残留反応が残っている。封印を再確認すること。")]:
    t(k, ko, en, ja)

# ---------------------------------------------------------------- messages / tips
for k, ko, en, ja in [
    ("MSG_PROLOGUE_START", "새벽환경. 오늘이 첫 출근이다.", "Saebyeok Environment. First day on the job.", "セビョク環境。今日が初出勤だ。"),
    ("TIP_NOTEBOOK", "Tab — 업무수첩. 업무와 증거, 매뉴얼이 모두 여기에 있다.", "Tab — notebook. Tasks, evidence and the manual live here.", "Tab — 業務手帳。業務・証拠・マニュアルはすべてここ。"),
    ("TIP_TOOLS", "1~8 또는 휠로 장비 선택, C 카메라, F 손전등, Q 장비 넣기. 좌클릭 사용, 우클릭 보조 기능.", "1–8 or wheel to pick tools, C camera, F flashlight, Q holster. LMB use, RMB secondary.", "1〜8またはホイールで装備選択、Cカメラ、Fライト、Qしまう。左クリック使用、右クリック補助。"),
    ("TIP_TOOLS_READY", "가방을 내려놓았다. 양동이와 봉인 용기, 차단 천을 꺼냈다.", "Bag set down. Bucket, seal container and blocking cloth are out.", "バッグを置いた。バケツ・封印容器・遮断布を出した。"),
    ("MSG_TOOL_IN_BAG", "장비는 도구 가방 안에 있다. 가방을 먼저 내려놓자.", "The tools are in the bag. Set it down first.", "装備はバッグの中だ。先にバッグを置こう。"),
    ("MSG_NEED_NOTEBOOK", "업무수첩부터 챙기자.", "Get the notebook first.", "まず業務手帳を取ろう。"),
    ("MSG_FINISH_PRACTICE", "실습을 마치고 출발하자.", "Finish the training first.", "実習を終えてから出発しよう。"),
    ("MSG_THERMO_HOLD", "측정을 유지한 채 우클릭으로 기록한다.", "Keep measuring, then right-click to log.", "測定を続けたまま右クリックで記録。"),
    ("MSG_REC_TOO_SHORT", "너무 짧다. 몇 초는 녹음해야 한다.", "Too short. Record for a few seconds.", "短すぎる。数秒は録音しないと。"),
    ("MSG_JUDGE_FIRST", "제거제는 판단을 기록한 뒤에 쓴다. (업무수첩 → 현장 판단)", "File your judgement before using removers. (Notebook → Judgement)", "除去剤は判断を記録してから使う。（手帳 → 現場判断）"),
    ("MSG_LIGHTS", "안쪽은 불이 꺼져 있다. 문 옆 벽 스위치(E)를 켜거나 F로 랜턴을 켜자.", "The rooms are dark. Use the wall switches by the doors (E) or your chest lamp (F).", "部屋は暗い。ドア横のスイッチ(E)か、Fで胸ライトを点けよう。"),
    ("MSG_NO_POWER", "전기가 나갔다.", "No power.", "電気が来ていない。"),
    ("MSG_DARK_FLASHLIGHT", "F — 손전등", "F — flashlight", "F — 懐中電灯"),
    ("MSG_FIND_BREAKER", "현관 두꺼비집을 확인하자.", "Check the fuse box by the entrance.", "玄関のブレーカーを確認しよう。"),
    ("MSG_RESIDUAL_FAIL", "잔류 반응이 기준치를 넘는다. 봉인한 물건과 처리 방법을 다시 확인해야 한다.", "Residual readings exceed the limit. Re-check what you sealed and how you treated it.", "残留反応が基準値を超えている。封印した物と処理方法を再確認する必要がある。"),
    ("MSG_FOUND_NOTE", "찢긴 수첩 한 장. 개인 기록에 옮겨 적었다.", "A torn notebook page. Copied into personal notes.", "破れた手帳の1枚。個人記録に書き写した。"),
    ("NOTE_CH1_TITLE", "작은방 책상 서랍 — 찢긴 업무수첩 (김민재)", "Small-room desk drawer — torn notebook page (Kim Minjae)", "小部屋の机の引き出し — 破れた業務手帳（キム・ミンジェ）"),
    ("NOTE_CH1_BODY", "304호는 두 번째다. 지난번에도 거울이었다.\n분명 봉인해서 회사에 넘겼는데, 왜 같은 집에서 또 의뢰가 오지?\n대표는 \"새로 생긴 거\"라고만 한다.",
      "This is my second time at 304. It was a mirror last time too.\nI sealed it and handed it to the company. So why is the same flat calling again?\nThe boss just says it's \"a new one\".",
      "304号室は2回目だ。前回も鏡だった。\n確かに封印して会社に渡したのに、なぜ同じ家からまた依頼が来る？\n代表は「新しく出たやつだ」としか言わない。")]:
    t(k, ko, en, ja)

# ---------------------------------------------------------------- dialogue
t("SPK_KANG", "강태식", "Kang Tae-sik", "カン・テシク")
t("SPK_KANG_PHONE", "강태식 (전화)", "Kang (phone)", "カン（電話）")
t("SPK_HYUNWOO", "이현우", "Lee Hyun-woo", "イ・ヒョヌ")
for k, ko, en, ja in [
    ("DLG_P_1", "특수청소는 처음이라고 했지?", "You said this is your first time in special cleaning?", "特殊清掃は初めてだって？"),
    ("DLG_P_2", "우리는 일반 청소 업체가 아니야. 좀 특이한 의뢰를 받아.", "We're not a regular cleaning company. We take… unusual jobs.", "うちは普通の清掃業者じゃない。少し変わった依頼を受ける。"),
    ("DLG_P_3", "가서 청소하고, 이상한 게 있으면 매뉴얼대로 처리해.", "Go, clean, and if something's off, handle it by the manual.", "行って掃除して、おかしなものがあればマニュアル通りに処理しろ。"),
    ("DLG_P_4", "괜히 혼자 판단하지 말고.", "Don't go making your own calls.", "勝手に判断するなよ。"),
    ("DLG_P_5", "일당은 35만 원이야.", "Pay is 350,000 won a day.", "日当は35万ウォンだ。"),
    ("DLG_P_6", "어떤 게 이상한 건데요?", "What counts as… off?", "おかしなものって、何ですか？"),
    ("DLG_P_7", "가 보면 알아.", "You'll know when you see it.", "行けばわかる。"),
    ("DLG_P_8", "수첩이랑 의뢰서는 네 책상에 있어. 장비 챙기고, 연습 한 번씩 해 보고 출발해.", "Notebook and the job sheet are on your desk. Get your gear, try each tool once, then go.", "手帳と依頼書はお前の机にある。装備を持って、一通り練習してから出発しろ。"),
    ("DLG_P_REPEAT", "수첩 봐. 다 적혀 있어.", "Check the notebook. It's all in there.", "手帳を見ろ。全部書いてある。"),
    ("DLG_P_PRACTICE_CLEAN", "소파 앞에 커피 쏟은 거 있지? 밀대로 닦아 봐. 걸레질은 손목이 아니라 마우스… 아니, 팔로 하는 거야.", "See the coffee spill by the sofa? Mop it up. Put your arm into it.", "ソファの前のコーヒー、見えるか？モップで拭いてみろ。腕で拭くんだ。"),
    ("DLG_P_PRACTICE_UV", "장비실 벽에 표시 하나 해 뒀어. UV로 찾아 봐.", "I left a mark on the equipment-room wall. Find it with the UV light.", "装備室の壁に印をつけておいた。UVで探してみろ。"),
    ("DLG_P_UV_DONE", "그래. 눈에 안 보인다고 없는 게 아니야.", "Right. Just because you can't see it doesn't mean it isn't there.", "そうだ。見えないからって、無いわけじゃない。"),
    ("DLG_P_PRACTICE_ANALYZER", "선반에 시료 병 있지. 분석기 대고 2초 가만히 있어 봐. 숫자는 이름을 안 알려줘.", "There's a sample jar on the shelf. Hold the analyzer still next to it for two seconds. Numbers don't tell you names.", "棚に試料瓶がある。分析器を2秒じっと当ててみろ。数字は名前を教えてくれない。"),
    ("DLG_P_PRACTICE_SEAL", "작업대 위 용기에 컵 넣고 봉인해 봐. 잠금 두 개, 라벨까지.", "Seal the mug in the container on the workbench. Both latches, and the label.", "作業台の容器にカップを入れて封印してみろ。留め具二つ、ラベルまで。"),
    ("DLG_P_GO", "됐어. 첫 현장은 아파트야. 차 키는 문 옆에.", "Good. First site's an apartment. Car keys by the door.", "よし。最初の現場はアパートだ。車の鍵はドアの横だ。"),
    ("DLG_C1_PHONE_1", "도착했지? 304호. 문은 열어 놨대.", "You there? Unit 304. They left it unlocked.", "着いたか？304号室。鍵は開けてあるそうだ。"),
    ("DLG_C1_PHONE_2", "청소부터 해. 이상한 게 나오면 수첩.", "Start with the cleaning. If anything strange shows up — notebook.", "まず掃除だ。変なものが出たら手帳を見ろ。"),
    ("DLG_C1_END_1", "보고서 받았어. 수고했어.", "Got your report. Good work.", "報告書、受け取った。ご苦労。"),
    ("DLG_C1_END_2", "봉인한 건 열지 말고 그대로 가져와. 회사 창고에 넣을 거야.", "Don't open what you sealed. Bring it back as is. It goes in the company storage.", "封印した物は開けずにそのまま持って来い。会社の倉庫に入れる。"),
    ("DLG_C1_END_3", "내일은 미용실이야. 거울이 좀 많아.", "Tomorrow it's a hair salon. Lots of mirrors.", "明日は美容室だ。鏡が少し多い。"),
    ("DLG_C1_END_4", "…이거, 버리는 거 아니에요?", "…We're not throwing this away?", "…これ、捨てないんですか？"),
    ("DLG_C1_END_5", "가져와.", "Bring it in.", "持って来い。")]:
    t(k, ko, en, ja)

# ---------------------------------------------------------------- quests
Q = {
 "P01": (("대표와 대화", "Talk to the CEO", "代表と話す"), ("대표 자리로 가서 강태식 대표와 이야기한다.", "Go to the CEO's desk and talk to Kang.", "代表の席でカン代表と話す。"),
   [("사무실 왼쪽 안쪽, 대표 책상", "Back-left of the office, the CEO's desk", "事務所の左奥、代表の机"), ("E로 대화", "Press E to talk", "Eで話す"), ("대표에게 다가가 E", "Walk up to Kang, press E", "代表に近づいてE")]),
 "P02": (("업무수첩 챙기기", "Take your notebook", "業務手帳を取る"), ("직원 책상 위 업무수첩을 챙긴다.", "Take the notebook from the staff desk.", "社員の机の上の業務手帳を取る。"),
   [("직원 책상 — 모니터 두 대가 있는 자리", "Staff desk — the one with two monitors", "社員の机 — モニター2台の席"), ("책상 위 초록 수첩", "The green notebook on the desk", "机の上の緑の手帳"), ("수첩을 보고 E", "Look at the notebook, press E", "手帳を見てE")]),
 "P03": (("첫 의뢰 확인", "Read the first job", "最初の依頼を確認"), ("책상 위 의뢰서를 읽는다.", "Read the job sheet on the desk.", "机の上の依頼書を読む。"),
   [("수첩 옆 종이", "The sheet next to the notebook", "手帳の横の紙"), ("의뢰서를 보고 E", "Look at the sheet, press E", "依頼書を見てE"), ("직원 책상 위", "On the staff desk", "社員の机の上")]),
 "P04": (("보호장비와 도구 준비", "Get PPE and tools", "保護具と道具の準備"), ("작업복 보관함에서 보호장비를, 장비실 작업대에서 도구 가방을 챙긴다.", "PPE from the locker, tool bag from the equipment-room workbench.", "ロッカーで保護具、装備室の作業台で道具バッグ。"),
   [("오른쪽 회색 보관함과 장비실", "Grey locker on the right, and the equipment room", "右の灰色ロッカーと装備室"), ("장비실 작업대 위 가방", "Bag on the equipment-room workbench", "装備室の作業台のバッグ"), ("보관함/가방을 보고 E", "Look at locker/bag, press E", "ロッカー/バッグを見てE")]),
 "P05": (("일반 청소 실습", "Cleaning practice", "一般清掃の実習"), ("소파 앞 커피 얼룩을 밀대로 닦는다. 좌클릭을 누른 채 마우스와 이동으로 문지른다.", "Mop the coffee spill by the sofa. Hold LMB and move the mouse / walk.", "ソファ前のコーヒーをモップで拭く。左クリックを押したままマウスと移動で。"),
   [("2번 — 밀대", "Key 2 — mop", "2キー — モップ"), ("소파 앞 바닥을 보며 좌클릭 유지", "Look at the floor by the sofa, hold LMB", "ソファ前の床を見て左クリック長押し"), ("커피 얼룩 위에서 마우스를 좌우로", "Move the mouse back and forth over the spill", "コーヒーの上でマウスを左右に")]),
 "P06": (("UV 장비 실습", "UV practice", "UV実習"), ("UV 손전등으로 장비실 벽의 숨겨진 표시를 찾는다.", "Find the hidden mark in the equipment room with the UV light.", "UVライトで装備室の壁の隠れた印を探す。"),
   [("4번 — UV 손전등, 좌클릭으로 켜기", "Key 4 — UV light, LMB to switch on", "4キー — UV、左クリックで点灯"), ("장비실 입구 쪽 벽", "The wall by the equipment-room entrance", "装備室入口側の壁"), ("작업대 위쪽 벽을 비춘 채 잠시 유지", "Hold the beam on the wall above the workbench", "作業台の上の壁を照らしたまま待つ")]),
 "P07": (("분석기 실습", "Analyzer practice", "分析器実習"), ("선반의 시료 병 가까이에서 분석기로 정밀 측정한다.", "Take a precise analyzer sample next to the sample jar on the shelf.", "棚の試料瓶の近くで分析器の精密測定をする。"),
   [("6번 — 분석기", "Key 6 — analyzer", "6キー — 分析器"), ("장비실 선반의 유리병", "The glass jar on the equipment shelf", "装備室の棚のガラス瓶"), ("병 앞에서 좌클릭 후 2초 정지", "LMB next to the jar and hold still 2 s", "瓶の前で左クリック後2秒静止")]),
 "P08": (("봉인 용기 실습", "Sealing practice", "封印容器の実習"), ("연습용 컵을 봉인 용기에 넣고 닫고, 잠금장치 2개를 잠그고, 라벨을 쓴다.", "Put the practice mug in the container, close it, lock both latches, write the label.", "練習用カップを容器に入れ、閉め、留め具2つ、ラベル。"),
   [("작업대 위 검은 용기와 흰 컵", "Black case and white mug on the workbench", "作業台の黒い容器と白いカップ"), ("컵을 들고 열린 용기를 보며 E", "Hold the mug, look at the open case, press E", "カップを持って開いた容器を見てE"), ("앞쪽 잠금장치 2개 → 라벨", "Two front latches → label", "前の留め具2つ → ラベル")]),
 "P09": (("현장 출발", "Leave for the site", "現場へ出発"), ("사무실 출입문으로 나간다.", "Leave through the office door.", "事務所の出入口から出る。"),
   [("남쪽 출입문", "The south door", "南の出入口"), ("문을 보고 E", "Look at the door, press E", "ドアを見てE"), ("입구 쪽", "By the entrance", "入口側")]),
 "C1-01": (("현장 진입", "Enter the flat", "現場に入る"), ("304호 현관으로 들어간다.", "Enter unit 304.", "304号室の玄関に入る。"),
   [("304호 문", "Door 304", "304号室のドア"), ("문을 열고 들어가기", "Open the door and go in", "ドアを開けて入る"), ("복도 가운데 철문", "The steel door mid-corridor", "廊下中央の鉄扉")]),
 "C1-02": (("보호장비 착용", "Put on PPE", "保護具の着用"), ("현관에서 마스크·장갑·덧신을 착용한다.", "Put on mask, gloves and shoe covers at the entrance.", "玄関でマスク・手袋・シューカバーを着用。"),
   [("현관 타일 위에서 E", "On the entrance tiles, press E", "玄関タイルの上でE"), ("현관 신발장 앞", "In front of the shoe cabinet", "靴箱の前"), ("현관 바닥을 보고 E", "Look at the entrance floor, E", "玄関の床を見てE")]),
 "C1-03": (("도구 가방 배치", "Place the tool bag", "道具バッグの設置"), ("복도에 둔 도구 가방을 들고 와서 현관 안쪽 노란 테이프 구역에 내려놓는다.", "Carry the bag in from the corridor and set it down in the yellow-taped area.", "廊下のバッグを持ってきて、黄色テープの区域に置く。"),
   [("가방 E로 들기, G로 내려놓기", "E to carry the bag, G to put it down", "Eで持つ、Gで置く"), ("현관 안쪽 바닥의 노란 사각형", "Yellow square on the floor past the entrance", "玄関奥の床の黄色い四角"), ("테이프 안에 가방을 놓기", "Put the bag inside the tape", "テープの中にバッグを置く")]),
 "C1-04": (("청소 전 촬영", "Photos before cleaning", "清掃前の撮影"), ("거실 벽면, 거실 바닥, 안방 장롱을 각각 촬영한다.", "Photograph the living-room wall, the living-room floor and the bedroom wardrobe.", "リビングの壁、床、寝室のタンスを撮影する。"),
   [("C — 카메라", "C — camera", "C — カメラ"), ("대상이 화면 가운데 오도록", "Keep the subject in the centre of the frame", "対象を画面中央に"), ("손자국 벽 / 바닥 가운데 / 안방 장롱", "Handprint wall / middle of the floor / bedroom wardrobe", "手形の壁 / 床の中央 / 寝室のタンス")]),
 "C1-05": (("일반 바닥 청소", "Clean the floors", "床の一般清掃"), ("거실·현관·안방 바닥 오염을 95% 이상 제거한다.", "Remove 95% of the grime on living room, hall and bedroom floors.", "リビング・玄関・寝室の床の汚れを95%以上除去。"),
   [("2번 — 밀대. 더러워지면 양동이에 헹구기", "Key 2 — mop. Rinse in the bucket when dirty", "2キー — モップ。汚れたらバケツで"), ("남은 얼룩: 구석과 가구 주변", "Remaining dirt: corners and around furniture", "残り：隅と家具の周り"), ("체크리스트에서 진행률 확인", "Check progress in the checklist", "チェックリストで進行率を確認")]),
 "C1-06": (("벽면 청소", "Clean the wall", "壁の清掃"), ("거실 벽의 검은 손자국을 제거한다. 마른 그을음은 분무기로 적신 뒤 걸레로.", "Remove the black handprints. Wet the dry soot with the sprayer first, then use the rag.", "リビングの壁の黒い手形を除去。乾いた煤はスプレーで湿らせてから雑巾で。"),
   [("3번 분무기 → 1번 걸레", "Key 3 sprayer → key 1 rag", "3キー スプレー → 1キー 雑巾"), ("젖은 곳만 잘 지워진다", "Only wet areas come off easily", "濡れた所だけよく落ちる"), ("걸레가 더러우면 양동이에서 헹구기", "Rinse the rag in the bucket when dirty", "雑巾が汚れたらバケツで")]),
 "C1-07": (("재발 현상 확인", "Check for recurrence", "再発の確認"), ("다른 곳을 작업하다 벽을 다시 확인한다.", "Work elsewhere, then look at the wall again.", "他の場所を作業してから壁を再確認する。"),
   [("다른 방에서 잠시 작업", "Work in another room for a while", "別の部屋でしばらく作業"), ("거실 벽을 다시 보기", "Look at the living-room wall again", "リビングの壁をもう一度見る"), ("벽에서 멀어졌다가 돌아오기", "Walk away from the wall, then come back", "壁から離れて戻る")]),
 "C1-08": (("벽지 철거", "Strip the wallpaper", "壁紙の撤去"), ("손자국이 있던 벽의 벽지 두 장을 스크레이퍼로 뜯는다.", "Peel the two sheets of wallpaper on the handprint wall with the scraper.", "手形の壁の壁紙2枚をスクレーパーで剥がす。"),
   [("7번 — 스크레이퍼", "Key 7 — scraper", "7キー — スクレーパー"), ("벽지 윗부분 가장자리를 조준하고 좌클릭 유지", "Aim at the top edge, hold LMB", "上端を狙って左クリック長押し"), ("마우스를 아래로 끌어당기기", "Drag the mouse downward", "マウスを下へ引く")]),
 "C1-09": (("UV 흔적 조사", "Follow the UV trail", "UV痕跡の調査"), ("UV 손전등으로 바닥에 이어진 흔적 3개를 찾아 기록한다.", "Find and document three connected traces with the UV light.", "UVライトで床に続く痕跡3つを見つけて記録。"),
   [("4번 UV — 벽 아래 바닥부터", "Key 4 UV — start at the floor below the wall", "4キーUV — 壁の下の床から"), ("흔적의 방향을 따라 안방 쪽으로", "Follow the direction toward the bedroom", "痕跡の向きに沿って寝室へ"), ("안방 문턱과 안방 바닥", "The bedroom threshold and floor", "寝室の敷居と床")]),
 "C1-10": (("안방 장롱 조사", "Open the wardrobe", "寝室のタンス"), ("흔적이 향하는 안방 장롱을 연다.", "Open the bedroom wardrobe the trail leads to.", "痕跡が向かう寝室のタンスを開ける。"),
   [("안방 붉은 장롱", "The red wardrobe in the bedroom", "寝室の赤いタンス"), ("가운데 두 문", "The two centre doors", "中央の扉2枚"), ("문 손잡이를 보고 E", "Look at a door ring, press E", "取っ手を見てE")]),
 "C1-11": (("후보 물건 검사", "Examine the objects", "候補物の検査"), ("장롱 속 물건 세 개를 각각 두 가지 이상의 방법(집어 보기·온도·분석기·UV·녹음)으로 조사한다.", "Examine each of the three objects with at least two methods (handle, temperature, analyzer, UV, recording).", "タンスの中の3つの物を、それぞれ2種類以上の方法（手に取る・温度・分析器・UV・録音）で調べる。"),
   [("5번 온도 측정기: 측정 중 우클릭으로 기록", "Key 5 thermometer: RMB while measuring to log", "5キー温度計：測定中に右クリックで記録"), ("6번 분석기: 물건 옆에서 2초 정지", "Key 6 analyzer: hold still next to each object", "6キー分析器：物の横で2秒静止"), ("E로 집어서 우클릭으로 자세히 보기", "Pick up with E and inspect with RMB", "Eで持って右クリックでよく見る")]),
 "C1-12": (("현상 유형 판단", "File your judgement", "現象の判断"), ("업무수첩 → 현장 판단에서 유형, 원인, 처리 방법, 근거를 기록한다.", "Notebook → Judgement: type, cause, treatment and evidence.", "手帳 → 現場判断で類型・原因・処理・根拠を記録。"),
   [("Tab → 현장 판단", "Tab → Judgement", "Tab → 現場判断"), ("매뉴얼과 증거 페이지를 비교", "Compare the manual with your evidence", "マニュアルと証拠を比べる"), ("차단 천을 씌워 보면 차이가 보일지도", "Covering something with the cloth might show a difference", "遮断布をかぶせると違いが見えるかも")]),
 "C1-13": (("원인 물건 처리", "Treat the cause", "原因物の処理"), ("판단한 처리 방법대로 제거제를 원인 물건에 직접 분사한다.", "Spray your chosen remover directly onto the cause object.", "判断した除去剤を原因物に直接噴射する。"),
   [("3번 분무기, 우클릭으로 약품 교체", "Key 3 sprayer, RMB to swap bottles", "3キー スプレー、右クリックで交換"), ("물건을 조준하고 좌클릭", "Aim at the object, LMB", "物を狙って左クリック"), ("수첩에 기록한 처리 방법 확인", "Check the treatment you filed", "記録した処理方法を確認")]),
 "C1-13P": (("전원 복구", "Restore power", "電源の復旧"), ("현관 두꺼비집의 차단기를 올린다.", "Reset the breaker in the fuse box by the entrance.", "玄関のブレーカーを戻す。"),
   [("F 손전등", "F flashlight", "Fライト"), ("현관 오른쪽 벽의 회색 함", "Grey box on the right wall of the entrance", "玄関右の壁の灰色の箱"), ("두꺼비집을 보고 E", "Look at the fuse box, press E", "ブレーカーを見てE")]),
 "C1-14": (("매개체 봉인", "Seal the medium", "媒介物の封印"), ("원인 물건을 봉인 용기에 넣고, 닫고, 잠그고, 라벨을 쓴다.", "Put the object in the container, close, latch, and label it.", "原因物を容器に入れ、閉め、留め、ラベルを書く。"),
   [("현관의 검은 봉인 용기", "Black container in the hall", "玄関の黒い封印容器"), ("물건을 들고 열린 용기를 보며 E", "Hold the object, look at the open box, E", "物を持って開いた容器を見てE"), ("잠금장치 2개 → 라벨", "Two latches → label", "留め具2つ → ラベル")]),
 "C1-15": (("잔류 검사", "Residual check", "残留検査"), ("분석기로 거실 벽 앞, 안방 가운데, 장롱 앞에서 정밀 측정한다. 모두 0.60 미만이어야 한다.", "Take analyzer samples at the living-room wall, the middle of the bedroom and the wardrobe. All must be below 0.60.", "分析器でリビングの壁前・寝室中央・タンス前を精密測定。すべて0.60未満。"),
   [("6번 분석기, 각 지점에서 2초 정지", "Key 6, hold still 2 s at each spot", "6キー、各地点で2秒静止"), ("수치가 높으면 봉인을 다시 확인", "If readings are high, re-check the seal", "数値が高ければ封印を再確認"), ("거실 벽 / 안방 중앙 / 장롱 앞", "Living wall / bedroom centre / wardrobe", "リビング壁 / 寝室中央 / タンス前")]),
 "C1-16": (("최종 청소", "Final cleaning", "最終清掃"), ("남은 손자국과 바닥 오염을 제거한다 (85% 이상).", "Remove the remaining prints and grime (85%+).", "残りの手形と床の汚れを除去（85%以上）。"),
   [("벽지 뒤 벽, 천장 손자국도 포함", "Includes behind the paper and the ceiling", "壁紙の裏と天井の手形も含む"), ("분무기로 적신 뒤 걸레", "Spray, then rag", "スプレーしてから雑巾"), ("체크리스트에서 진행률 확인", "Check progress in the checklist", "チェックリストで進行率")]),
 "C1-17": (("최종 사진 촬영", "Photos after cleaning", "最終撮影"), ("청소 전과 같은 세 구역을 다시 촬영한다.", "Photograph the same three areas again.", "清掃前と同じ3区域を再撮影。"),
   [("C — 카메라", "C — camera", "C — カメラ"), ("거실 벽 / 거실 바닥 / 안방 장롱", "Living wall / living floor / wardrobe", "リビング壁 / 床 / タンス"), ("대상을 화면 가운데에", "Centre the subject", "対象を中央に")]),
 "C1-18": (("업무 보고", "Submit the report", "業務報告"), ("업무수첩 → 최종 보고서에서 제출한다.", "Notebook → Final report → Submit.", "手帳 → 最終報告書から提出。"),
   [("Tab → 최종 보고서", "Tab → Final report", "Tab → 最終報告書"), ("제출 버튼", "The submit button", "提出ボタン"), ("빠진 업무가 있으면 목록에 표시된다", "Missing tasks are listed", "未完了は一覧に表示")]),
}
for qid, (title, desc, hints) in Q.items():
    k = qid.replace("-", "_")
    t("Q_" + k, *title); t("QD_" + k, *desc)
    for i, h in enumerate(hints):
        t(f"H_{k}_{i+1}", *h)

# ---------------------------------------------------------------- achievements
for k, ko, en, ja, dko, den, dja in [
 ("ACH_FIRST_DAY", "첫 출근", "First Day", "初出勤", "프롤로그 완료", "Finish the prologue", "プロローグをクリア"),
 ("ACH_CH1", "다시 생긴 흔적", "Traces That Return", "再び現れた痕跡", "챕터 1 완료", "Finish chapter 1", "第1章をクリア"),
 ("ACH_CH2", "거울 속의 손님", "The Guest in the Mirror", "鏡の中の客", "챕터 2 완료", "Finish chapter 2", "第2章をクリア"),
 ("ACH_CH3", "물이 빠진 자리", "Where the Water Was", "水が抜けた跡", "챕터 3 완료", "Finish chapter 3", "第3章をクリア"),
 ("ACH_CH4", "같은 방, 다른 공간", "Same Room, Other Space", "同じ部屋、違う空間", "챕터 4 완료", "Finish chapter 4", "第4章をクリア"),
 ("ACH_SECRET", "회사의 비밀", "Company Secret", "会社の秘密", "지하 창고 진입", "Enter the basement", "地下倉庫に入る"),
 ("ACH_PERFECT", "우수 작업자", "Model Worker", "優秀作業員", "모든 현장 올바르게 처리", "Handle every site correctly", "全現場を正しく処理"),
 ("ACH_HASTY", "성급한 판단", "Jumping to Conclusions", "早まった判断", "잘못된 물건 봉인", "Seal the wrong object", "間違った物を封印"),
 ("ACH_RECHECK", "다시 확인하세요", "Double-Check", "再確認してください", "잘못된 판단 수정", "Correct a wrong judgement", "誤った判断を修正"),
 ("ACH_ARCHIVIST", "기록하는 사람", "Archivist", "記録する者", "숨겨진 회사 기록 모두 확보", "Find all hidden company records", "隠された会社の記録をすべて入手"),
 ("ACH_END_NORMAL", "다음 의뢰", "Next Job", "次の依頼", "일반 엔딩", "Normal ending", "ノーマルエンド"),
 ("ACH_END_BAD", "회수 대상", "Collected", "回収対象", "배드 엔딩", "Bad ending", "バッドエンド"),
 ("ACH_END_TRUE", "마지막 작업", "The Last Job", "最後の作業", "진실 엔딩", "True ending", "トゥルーエンド"),
 ("ACH_ALL", "모든 흔적", "Every Trace", "すべての痕跡", "모든 엔딩 달성", "Reach every ending", "全エンディング達成")]:
    t(k + "_NAME", ko, en, ja); t(k + "_DESC", dko, den, dja)

if __name__ == "__main__":
    import csv, os, sys
    out = os.path.join(os.path.dirname(__file__), "..", "game", "data", "translations", "strings.csv")
    with open(out, "w", newline="", encoding="utf-8") as f:
        w = csv.writer(f)
        w.writerow(["keys", "ko", "en", "ja"])
        for k in sorted(S):
            w.writerow([k, *S[k]])
    print("strings:", len(S))
