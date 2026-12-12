extends ColorRect
class_name HelpGuideOverlay
## 초보자용 영지 수호 · 5일 주기 · 직군/기질/던전 핵심 가이드 모달

var _title_label: Label = null
var _body_rtl: RichTextLabel = null


func _ready() -> void:
	name = "HelpGuideOverlay"
	set_anchors_preset(Control.PRESET_FULL_RECT)
	color = Color(0.02, 0.03, 0.06, 0.84)
	z_index = 110
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP
	gui_input.connect(func(ev: InputEvent) -> void:
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			visible = false
	)
	_build_ui()
	visibility_changed.connect(_on_visibility_changed)


func _input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventKey:
		var ke: InputEventKey = event
		if ke.pressed and not ke.echo and ke.keycode == KEY_ESCAPE:
			visible = false
		get_viewport().set_input_as_handled()


func _on_visibility_changed() -> void:
	if visible:
		refresh_guide_content()


func _build_ui() -> void:
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(960, 640)
	panel.add_theme_stylebox_override(
		"panel",
		AssetManager.make_panel_style(Color(0.09, 0.11, 0.17, 0.98), AssetManager.COL_BORDER_GOLD, 12, 2, 20)
	)
	center.add_child(panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 12)
	panel.add_child(vbox)

	_title_label = Label.new()
	_title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_title_label.add_theme_font_size_override("font_size", 22)
	_title_label.modulate = AssetManager.COL_TEXT_GOLD
	vbox.add_child(_title_label)

	_body_rtl = RichTextLabel.new()
	_body_rtl.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_body_rtl.bbcode_enabled = false
	_body_rtl.add_theme_font_size_override("normal_font_size", 15)
	vbox.add_child(_body_rtl)

	refresh_guide_content()

	var close_btn := Button.new()
	close_btn.text = "확인 · 닫기"
	close_btn.custom_minimum_size = Vector2(180, 44)
	close_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	AssetManager.style_cta_button(close_btn, "gold", 8)
	close_btn.pressed.connect(func() -> void: visible = false)
	vbox.add_child(close_btn)


func refresh_guide_content() -> void:
	if _title_label == null or _body_rtl == null:
		return
	var is_rogue: bool = (GlobalData != null and GlobalData.is_roguelike_mode())
	if is_rogue:
		_title_label.text = "1년차 로그라이크 원정 핵심 가이드 (사계절 · 120일)"
	else:
		_title_label.text = "영지 수호전 핵심 가이드 (3년 결전기까지)"

	var goal_block: String = (
		"• 최종 목표: 1년차 겨울 30일(총 120일)의 최후 보스 디펜스에서 승리하세요. (20일 단위 6단계 압축 진행)\n"
		+ "• 1년차 로그라이크 특전: 획득 EXP · 연구 진행 속도 · 던전 자원/장비 드랍률 1.5x 가속, 스토리 강제 재생 생략, 돌발 위기·보급 이벤트 빈도 상향!\n"
		+ "• 원정 덱 & 메타 정산: 로비에서 지정한 선발대 3인으로 출발하며, 마을 [술집]과 던전 보스 구출에서 미합류 원정 덱 풀 영웅이 로비 잠재력/기질을 계승해 최우선 등장합니다. 런 종료(클리어·패배·포기) 시 계정 소환석과 육성 조각이 정산 지급됩니다.\n\n"
		if is_rogue
		else "• 최종 목표: 3년차 겨울 30일(총 360일)의 최후 결전 디펜스에서 승리하세요.\n\n"
	)

	_body_rtl.text = (
		"1. 5일 주기 영지 순환과 목표\n"
		+ "• 매 5일(5, 10, 15, 20, 25, 30일)마다 [디펜스 데이] 공성전이 찾아옵니다.\n"
		+ "• 평일 흐름: 내정(자동생산 + 정책선택) → 마을 관리(여관/주점/시설/상점/편성) → 외곽 던전 탐험(오펜스) → 야간 정산\n"
		+ goal_block
		+ "2. 외곽 던전 탐사 & 디펜스 약화 연계\n"
		+ "• 평일 외곽 던전은 다음 디펜스 데이 전까지 지형이 유지됩니다.\n"
		+ "• 적 전초기지를 격파할 때마다 다가오는 [디펜스 웨이브 적 수]가 감소(약화 스택)하며, 보스를 쓰러뜨려 귀환 포탈을 열어야 대량 보상과 영웅 구출 기회를 얻습니다.\n"
		+ "• 파티에 [척후병] 또는 시야(VISION_UP)/감지(DANGER_SENSE) 패시브 영웅이 있으면 탐색 반경이 넓어지고 매복을 미리 간파할 수 있습니다.\n\n"
		+ "3. 8대 병과 · AD/AP · 마나(MP) · 훈련시설(적성 전수) · 승급\n"
		+ "• 모든 영웅과 장비는 물리 공격력(AD)과 마법 공격력(AP)이 분리되어 있으며, 스킬 피해 타입(AD/AP/복합)과 치유량(HEAL+AP)에 맞춰 성장·세팅해야 합니다.\n"
		+ "• 전투 중 액티브·궁극기 사용에는 마나(MP)가 소모되며, 매 턴 MP 재생량만큼 회복되고 기본 공격(+8 MP)·방어(+14 MP)·마나 물약으로도 보충할 수 있습니다.\n"
		+ "• 모든 영웅은 무작위로 받은 1번 액티브가 영구 고정되며, SR 이상 승급 후 마을 [훈련시설] 탭에서 5대 적성치(무력·마도·신성·전술·수호) 최소 요구 조건을 충족한 2번 액티브 스킬을 전수받을 수 있습니다.\n"
		+ "• 영웅 승급은 등급별 최소 레벨을 달성해야 가능하며, 비네임드 SSR 영웅은 직군당 이번 게임에 1명만 존재할 수 있습니다.\n"
		+ "• 피로도 80 이상은 [지침](AD/AP·속도 -15%), 100은 [탈진](출정 불가 및 후유증 위험)입니다. 마을 [여관] 휴식과 야간 정산(-25 피로도 · MP 전량 회복)으로 관리하세요.\n\n"
		+ "4. 3계층 기질 & 기적적 생환\n"
		+ "• 일반 영웅은 양면/희귀 기질을 최대 3개까지 얻고, 네임드/특수직군은 고유 고정 기질을 지닙니다.\n"
		+ "• 전투 중 HP가 0이 되어도 사기에 비례한 확률로 [기적적 생환]이 발동해 HP 15%로 부활하며, 대신 슬롯 외 [후유증(부정 기질)]이 남습니다. 여관의 [후유증 치료]로 제거할 수 있습니다.\n\n"
		+ "5. 돌발 내정 위기 & 보급 상점\n"
		+ "• 평소에는 별도 위험 수치가 보이지 않지만, 시민 사기 저하·가혹한 통치·예측 불가능한 난수 상황이 겹치면 [돌발 성내 위기]가 찾아올 수 있습니다.\n"
		+ "• 위기 이벤트는 막대한 자원 출혈, 강제 조례(3일 고정), 출정 통제 등 무거운 대가를 요구하는 선택지를 강제합니다.\n"
		+ "• 마을 관리 → [보급 상점] 탭에서 전투·탐사 중 쓰는 회복 물약과 강장제, [구호의 성수]를 골드로 구매할 수 있습니다.\n\n"
		+ "6. 영지 인구 · 난민 수용 · 작업장 배치 & 방침\n"
		+ "• 주거 한도(초기 14명, 증축 +6)를 초과해 난민을 수용하면 노숙 페널티(초과 1명당 매일 사기 -2)가 발생합니다.\n"
		+ "• 내정·마을 관리의 인력 패널에서 농민·채집공·장인·치안대를 배치하고 작업 강도(표준/비상 연장/구호 휴식), 세율, 식량 배급을 조절하세요.\n"
		+ "• 성벽 치안대(수비병)는 영내 질서를 지키고 디펜스 성벽 기본 포탑 피해를 1명당 +4% 지원합니다.\n\n"
		+ "7. 전투 3x3 미리보기 · 중상 · 단축키\n"
		+ "• 오펜스 스킬 타겟팅/호버 시 3x3 범위와 속성 상성([상성↑] / [반감↓])이 표시됩니다.\n"
		+ "• HP 0으로 쓰러져 기적적 생환에 실패한 영웅은 [중상] 상태가 되어 출정·훈련이 제한되며 여관 치료비가 2배가 됩니다. [구호의 성수]로 즉시 소생 및 중상 해제가 가능합니다.\n"
		+ "• 단축키 — 전투: 1(액티브1), 2(액티브2), 3/R(궁극기), G(방어), V(이동), ESC(취소) | 던전: WASD/방향키(이동), B(가방), M(내 위치 중앙)"
	)
