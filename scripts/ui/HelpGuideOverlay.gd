extends ColorRect
class_name HelpGuideOverlay
## 영지 운영 · 영웅 성장 · 속성 · 지휘 코스트 · 유물 · 보스/연속전투 · 거대 지도 통합 도움말 오버레이
## - GEMINI.md 4대 철칙 및 1280x720 / 1920x1080 대응 (ScrollContainer follow_focus=false, ESC & 배경 클릭 닫기)

var _toc_vbox: VBoxContainer = null
var _toc_buttons: Dictionary = {}
var _section_title_label: Label = null
var _body_scroll: ScrollContainer = null
var _body_rtl: RichTextLabel = null
var _active_tab_key: String = "overview"

const GUIDE_SECTIONS: Array[Dictionary] = [
	{
		"key": "overview",
		"toc": "1. 영지 순환 · 5일 주기",
		"title": "🏰 영지 순환 · 5일 주기 & 게임 모드",
	},
	{
		"key": "promotion",
		"toc": "2. N→R 전직 · R→SR 승급",
		"title": "⚔ N→R 전직 & R→SR 승급 · 훈련/스킬 전수",
	},
	{
		"key": "temperament",
		"toc": "3. 기질 · 생환 · 일일 급여",
		"title": "💫 선천/후천 기질 · 기적적 생환 · 일일 급여",
	},
	{
		"key": "element_equip",
		"toc": "4. 속성 상성 · 장비 활용",
		"title": "🔥 속성 상성 & 장비/스킬 속성 적용 · 분해/스왑",
	},
	{
		"key": "cost_party",
		"toc": "5. 지휘 코스트 · 예비 파티",
		"title": "🛡 지휘 코스트(deploy_cost) & 예비 파티 주둔/파견",
	},
	{
		"key": "relic",
		"toc": "6. 유물 시스템",
		"title": "🏺 유물 시스템 (3택1 드래프트 & 중첩 효과)",
	},
	{
		"key": "boss_camp",
		"toc": "7. 보스 · 대형야영지 · 중간보스",
		"title": "🔥 방어전 보스 · 대형야영지(연속전투) · 중간보스",
	},
	{
		"key": "world_sector",
		"toc": "8. 거대 지도 구획 점령",
		"title": "🗺 거대 지도 2단 구조 & 구획 점령 탐사 규칙",
	},
]


func _ready() -> void:
	name = "HelpGuideOverlay"
	set_anchors_preset(Control.PRESET_FULL_RECT)
	color = Color(0.02, 0.03, 0.06, 0.82)
	mouse_filter = Control.MOUSE_FILTER_STOP
	z_index = 90
	visible = false
	gui_input.connect(func(ev: InputEvent) -> void:
		if ev is InputEventMouseButton:
			var mb: InputEventMouseButton = ev
			if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
				visible = false
				get_viewport().set_input_as_handled()
	)

	_build_ui()
	refresh_guide_content()


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventKey:
		var ke: InputEventKey = event
		if ke.pressed and not ke.echo and ke.keycode == KEY_ESCAPE:
			visible = false
			get_viewport().set_input_as_handled()


func _build_ui() -> void:
	var outer_margin := MarginContainer.new()
	outer_margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	outer_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	outer_margin.add_theme_constant_override("margin_left", 56)
	outer_margin.add_theme_constant_override("margin_top", 36)
	outer_margin.add_theme_constant_override("margin_right", 56)
	outer_margin.add_theme_constant_override("margin_bottom", 36)
	add_child(outer_margin)

	var panel := PanelContainer.new()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	panel.add_theme_stylebox_override(
		"panel",
		AssetManager.make_panel_style(Color(0.08, 0.10, 0.16, 0.98), AssetManager.COL_BORDER_GOLD, 12, 2, 0)
	)
	outer_margin.add_child(panel)

	var inner := MarginContainer.new()
	inner.add_theme_constant_override("margin_left", 20)
	inner.add_theme_constant_override("margin_top", 16)
	inner.add_theme_constant_override("margin_right", 20)
	inner.add_theme_constant_override("margin_bottom", 16)
	panel.add_child(inner)

	var root_vbox := VBoxContainer.new()
	root_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root_vbox.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_vbox.add_theme_constant_override("separation", 10)
	inner.add_child(root_vbox)

	# 상단 헤더
	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 10)
	root_vbox.add_child(header)

	var title_lbl := Label.new()
	title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title_lbl.add_theme_font_size_override("font_size", 21)
	title_lbl.modulate = AssetManager.COL_TEXT_GOLD
	title_lbl.text = "📖 성벽과 던전 — 지휘관 통합 핵심 가이드"
	header.add_child(title_lbl)

	var close_btn := Button.new()
	close_btn.custom_minimum_size = Vector2(96, 36)
	close_btn.text = "닫기 [ESC]"
	AssetManager.style_cta_button(close_btn, "slate", 6)
	close_btn.pressed.connect(func() -> void: visible = false)
	header.add_child(close_btn)

	root_vbox.add_child(HSeparator.new())

	# 좌우 2단 본문 (좌측 목차 탭 + 우측 BBCode 본문 스크롤 — 1280x720 대응)
	var body_hbox := HBoxContainer.new()
	body_hbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body_hbox.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body_hbox.add_theme_constant_override("separation", 14)
	root_vbox.add_child(body_hbox)

	var toc_panel := PanelContainer.new()
	toc_panel.custom_minimum_size = Vector2(236, 0)
	toc_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	toc_panel.add_theme_stylebox_override(
		"panel",
		AssetManager.make_panel_style(Color(0.06, 0.08, 0.13, 0.96), AssetManager.COL_BORDER, 8, 1, 8)
	)
	body_hbox.add_child(toc_panel)

	var toc_scroll := ScrollContainer.new()
	toc_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	toc_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	toc_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	toc_scroll.follow_focus = false
	toc_panel.add_child(toc_scroll)

	_toc_vbox = VBoxContainer.new()
	_toc_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_toc_vbox.add_theme_constant_override("separation", 6)
	toc_scroll.add_child(_toc_vbox)

	for sec in GUIDE_SECTIONS:
		var skey: String = str(sec["key"])
		var btn := Button.new()
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.custom_minimum_size = Vector2(0, 40)
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		btn.add_theme_font_size_override("font_size", 13)
		btn.text = str(sec["toc"])
		btn.pressed.connect(_select_section.bind(skey))
		_toc_vbox.add_child(btn)
		_toc_buttons[skey] = btn

	var content_panel := PanelContainer.new()
	content_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content_panel.add_theme_stylebox_override(
		"panel",
		AssetManager.make_panel_style(Color(0.09, 0.11, 0.18, 0.96), AssetManager.COL_BORDER, 8, 1, 14)
	)
	body_hbox.add_child(content_panel)

	var content_vbox := VBoxContainer.new()
	content_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content_vbox.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content_vbox.add_theme_constant_override("separation", 8)
	content_panel.add_child(content_vbox)

	_section_title_label = Label.new()
	_section_title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_section_title_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_section_title_label.add_theme_font_size_override("font_size", 17)
	_section_title_label.modulate = Color(1.0, 0.90, 0.56)
	content_vbox.add_child(_section_title_label)

	content_vbox.add_child(HSeparator.new())

	_body_scroll = ScrollContainer.new()
	_body_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_body_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_body_scroll.follow_focus = false
	content_vbox.add_child(_body_scroll)

	var rtl_holder := VBoxContainer.new()
	rtl_holder.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body_scroll.add_child(rtl_holder)

	_body_rtl = RichTextLabel.new()
	_body_rtl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body_rtl.bbcode_enabled = true
	_body_rtl.fit_content = true
	_body_rtl.scroll_active = false
	_body_rtl.selection_enabled = true
	_body_rtl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_body_rtl.add_theme_font_size_override("normal_font_size", 14)
	_body_rtl.add_theme_font_size_override("bold_font_size", 14)
	_body_rtl.add_theme_color_override("default_color", Color(0.91, 0.94, 0.99))
	rtl_holder.add_child(_body_rtl)

	var footer_lbl := Label.new()
	footer_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	footer_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	footer_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	footer_lbl.add_theme_font_size_override("font_size", 11)
	footer_lbl.modulate = Color(0.68, 0.74, 0.84)
	footer_lbl.text = "팁: 카드 우클릭·더블클릭·길게 누르기 또는 [ⓘ] 버튼으로 영웅·장비·포탑·유물 상세 팝업을 언제든 확인할 수 있습니다.  |  ESC 또는 배경 클릭으로 닫기"
	root_vbox.add_child(footer_lbl)


func refresh_guide_content() -> void:
	_select_section(_active_tab_key)


func _select_section(section_key: String) -> void:
	_active_tab_key = section_key
	var title_text: String = ""
	for sec in GUIDE_SECTIONS:
		var sk: String = str(sec["key"])
		if _toc_buttons.has(sk):
			AssetManager.style_cta_button(_toc_buttons[sk], "gold" if sk == section_key else "slate", 6)
		if sk == section_key:
			title_text = str(sec["title"])

	if _section_title_label != null:
		_section_title_label.text = title_text
	if _body_rtl != null:
		_body_rtl.text = _get_section_bbcode(section_key)
	if _body_scroll != null:
		_body_scroll.scroll_vertical = 0


func _get_section_bbcode(key: String) -> String:
	match key:
		"overview":
			return (
				"[b][color=#ffd870]■ 하루의 흐름과 5일 디펜스 주기[/color][/b]\n"
				+ "• [b]평일 (1~4일차 반복)[/b]: 내정(정책·노역·세율·배급 결정) → 마을 정비(영웅·파티·성벽·대장간·연구소·상점) → 거대 지도 던전 원정 → 일일 정산.\n"
				+ "• [b]디펜스 데이 (5·10·15·20·25·30일)[/b]: 내정 → 마을 정비 → [color=#ff9878][b]실시간 성벽 방어전[/b][/color] → 일일 정산.\n"
				+ "• [b]월말 보스전 (매달 30일)[/b]: 특수 패턴과 광폭화를 보유한 [color=#ff6666]공성 보스(BOSS)[/color]가 출현하며, 격파 시 [color=#ffd870]유물 드래프트[/color]와 고가치 전리품을 획득합니다.\n\n"
				+ "[b][color=#ffd870]■ 두 가지 게임 모드 & 분리 저장[/color][/b]\n"
				+ "• [color=#ffd870][b]3년차 시나리오 모드 (360일)[/b][/color]: 메인 스토리, 12~16개 거대 구획 확장, 장기 연구·성벽 발전을 거쳐 3년차 최종 결전까지 도전합니다. ([b]수동 3슬롯 + 자동저장 1슬롯[/b])\n"
				+ "• [color=#6ef0a8][b]1년차 로그라이크 모드 (120일)[/b][/color]: 로비 정비소에서 육성한 영웅 잠재력과 직접 편성한 [b]원정 덱 풀(최대 12명) · 선발대[/b]로 사계절 120일을 압축 돌파합니다. 종료 시 소환석·영웅 조각을 정산하며, 전용 단일 런 파일로 시나리오 슬롯과 완전히 분리 저장됩니다.\n\n"
				+ "[b][color=#ffd870]■ 휴식(출정 생략)과 패배 조건[/color][/b]\n"
				+ "• 마을에서 출정을 생략하고 [b]영지 요양 휴식[/b]을 선택하면 보유 영웅 전원의 피로도(-45)·HP(+35%)·마나(100%)가 크게 회복되고 중상 영웅이 응급 완치됩니다.\n"
				+ "• [color=#ff7870]성벽 내구도 0[/color]이 되거나 [color=#ff7870]민심 붕괴/반란 진압 실패[/color] 시 회차가 종료되며, 모든 종료 기록은 타이틀 [b][📜 연대기][/b]에 영구 보존됩니다."
			)
		"promotion":
			return (
				"[b][color=#ffd870]■ N → R 전문 전직 (직종 선택)[/color][/b]\n"
				+ "• [b]N 등급[/b] 민병대·약초꾼·견습병 등을 일정 레벨 이상 육성하고 골드·자재·고급 식량을 투자하면 [color=#6ec8ff][b]R 등급 전문 직종[/b][/color]으로 전직할 수 있습니다.\n"
				+ "• 전직 시 상위 전문 병과 중 원하는 갈래를 직접 선택할 수 있으며, [b]기본 스탯 +12% · 열 적성 +6[/b]이 상승하고 지휘 코스트가 [b]1 → 2[/b]로 변경됩니다.\n\n"
				+ "[b][color=#ffd870]■ R → SR 기사 서임 (승급)[/color][/b]\n"
				+ "• 숙련된 [b]R 등급[/b] 영웅을 [color=#d28cff][b]SR 등급[/b][/color]으로 승급할 수 있습니다.\n"
				+ "• 승급 효과: [b]기본 스탯 +15% · 열 적성 +8 · 액티브 스킬 2번 슬롯 개방 · 긍정 기질 각성[/b] (지휘 코스트 [b]2 → 3[/b]).\n\n"
				+ "[b][color=#ffd870]■ 훈련시설 & 스킬 전수[/color][/b]\n"
				+ "• 마을 [영웅 관리]의 훈련 기능으로 일일 제한 횟수 내에서 영웅 경험치를 집중 육성할 수 있습니다.\n"
				+ "• 등급이 높거나 고레벨인 영웅·훈련 과정을 통해 새로운 액티브/패시브 운용 폭이 넓어지며, 영웅 상세 팝업([ⓘ] 또는 우클릭)에서 현재 개방된 스킬 계수·마나 소모·속성을 모두 확인할 수 있습니다."
			)
		"temperament":
			return (
				"[b][color=#ffd870]■ 선천 기질 & 후천 기질 (긍정 / 부정 / 역전)[/color][/b]\n"
				+ "• 모든 영웅은 태생적 [b]선천 기질[/b]을 지니며, 전투 승리·보스 격파·위기 생환 등을 거치며 [b]후천 기질[/b]을 획득하거나 각성합니다.\n"
				+ "• [color=#6ef0a8][b]긍정·역전(베테랑) 기질[/b][/color]: 공격력·치명타·속도·마나 회복·피해 감소 등 전투력을 영구 강화합니다.\n"
				+ "• [color=#ff8878][b]부정 기질(트라우마)[/b][/color]: 치명적 위기에서 생환하거나 사기가 낮을 때 생길 수 있으며, 마을 [영웅 관리]의 [b]기질 치료[/b]로 제거할 수 있습니다.\n\n"
				+ "[b][color=#ffd870]■ 기적적 생환 & 중상 상태[/color][/b]\n"
				+ "• 전투 중 영웅의 HP가 0이 되면 일정 확률로 [color=#ffd870][b]기적적 생환[/b][/color]이 발동해 HP 1로 버티고 전투 이탈을 면합니다.\n"
				+ "• 전투 불능·중상을 입은 영웅은 출격/방어 배치에 제약이 생기며, [b]숙소 치료[/b] 또는 [b]출정 생략(영지 요양 휴식)[/b]으로 완치할 수 있습니다.\n\n"
				+ "[b][color=#ffd870]■ 영웅 일일 급여 (유지비)[/color][/b]\n"
				+ "• 보유 중인 영웅은 매일 일일 정산 시 [b]등급(N 1G · R 2G · SR 4G · SSR 6G, 네임드 +1G)과 기질 보정[/b]에 따른 고정 급여(골드)를 수령합니다.\n"
				+ "• 고등급 영웅을 무리하게 많이 유지하면 재정이 악화될 수 있으므로, 세수·장인 배치·전리품 수입에 맞춰 로스터 규모를 조절하고 불필요한 영웅은 [b]전역(방출)[/b]해 퇴직 위로금을 회수하세요."
			)
		"element_equip":
			return (
				"[b][color=#ffd870]■ 8대 속성 상성 체계[/color][/b]\n"
				+ "• [color=#ff7a59]🔥 불[/color] > [color=#5ce1e6]❄ 얼음[/color] > [color=#7ed957]🌪 바람[/color] > [color=#ff7a59]🔥 불[/color] / [color=#66c2ff]💧 물[/color] > [color=#c48a47]🪨 땅[/color] > [color=#ffe066]⚡ 번개[/color] > [color=#66c2ff]💧 물[/color] (추가: 💧 물 > 🔥 불)\n"
				+ "• [color=#fff2a6]☀ 빛[/color] ↔ [color=#c68cff]🌙 어둠[/color] (상호 약점 · 우위 1.5배 / 반감 0.75배)\n"
				+ "• 우위 속성 공격 시 피해량이 크게 증폭되며, 술사 직군은 상성 우위 타격 시 추가 마나를 회복합니다.\n\n"
				+ "[b][color=#ffd870]■ 장비·스킬 속성 적용 & 속성 공명[/color][/b]\n"
				+ "• 공격 스킬에 고유 속성이 있으면 스킬 속성이 우선 적용되고, 무속성 공격·기본 공격은 [b]영웅 본체 속성[/b] 및 [b]장착 장비 속성[/b]의 영향을 받습니다.\n"
				+ "• 영웅 속성과 장비·스킬 속성이 일치하면 [color=#6ef0a8][b]속성 공명 보너스[/b][/color]가 발동해 추가 피해가 가산됩니다.\n"
				+ "• 방어력이 극도로 높은 적이라도 확정 최소 피해 및 속성 약점·관통·고정 피해 스킬로 돌파할 수 있습니다.\n\n"
				+ "[b][color=#ffd870]■ 장비 제련 · 일괄 분해 · 영웅 간 장비 스왑[/color][/b]\n"
				+ "• [b]대장간 제련[/b]: 보유 장비를 +1 ~ +5까지 강화할 수 있습니다 (단계당 장비 스탯 +15%).\n"
				+ "• [b]미장착 N/R 일괄 분해[/b]: 대장간에서 잉여 N/R 장비를 한 번에 골드·자재로 환원합니다. [color=#6ef0a8]장착 중인 장비, SR/SSR, 잠금(🔒) 설정 장비, 네임드/전용 장비는 자동 보호[/color]됩니다.\n"
				+ "• [b][⇄ 장비 스왑][/b]: 영웅 관리 화면에서 다른 영웅(1~3군 교대 대상)과 무기·방어구·장신구를 한 번에 맞바꿀 수 있습니다. (직군 제한 장비는 가방으로 안전 복귀)"
			)
		"cost_party":
			return (
				"[b][color=#ffd870]■ 지휘 코스트 (deploy_cost) 편성 규칙[/color][/b]\n"
				+ "• 출격 파티(1군) 및 예비 파티(2·3군) 편성에는 [b]지휘 코스트 한도[/b](기본 10)가 적용됩니다. (성벽 방어전은 슬롯 기준 배치)\n"
				+ "• 기본 등급별 코스트: [b]N = 1 · R = 2 · SR = 3 · SSR = 4[/b] (특수 기질·연구·구획 점령 보상 등으로 최대 지휘 코스트 한도를 확장할 수 있습니다).\n"
				+ "• 고등급 영웅만 채우기보다 저코스트 [b]N/R 핵심 전직 영웅[/b]을 조합해야 빈 슬롯 없이 3×3 전열·중열·후열 시너지를 완성할 수 있습니다.\n\n"
				+ "[b][color=#ffd870]■ 1~3군 파티 프리셋 & 예비 파티 주둔 효과[/color][/b]\n"
				+ "• 최대 3개 파티 프리셋([b]1군 · 2군 · 3군[/b])을 미리 편성해 두고 던전 속성·피로도에 따라 즉시 교대할 수 있습니다.\n"
				+ "• [b]예비 파티 주둔 & 구획 파견[/b]: 마을에 주둔한 예비 파티는 [color=#6ef0a8]성벽 피해 경감·포탑 화력 지원·근교 자원 조달[/color]을 제공하며, 점령한 거대 지도 구획에 파견하면 매일 구획 일일 자원을 추가 수급합니다. (파견 중인 파티는 주둔 보너스와 중복 불가)\n"
				+ "• 교대 시 [영웅 관리]의 [b][⇄ 장비 스왑][/b]을 활용하면 주력 장비 세트를 1군 ↔ 2·3군으로 순식간에 옮길 수 있습니다."
			)
		"relic":
			return (
				"[b][color=#ffd870]■ 유물 (Relic) 시스템 개요[/color][/b]\n"
				+ "• 유물은 현재 회차(시나리오 360일 또는 로그라이크 120일) 동안 영구 적용되는 강력한 패시브 보물입니다.\n"
				+ "• 유물 획득 시 [color=#ffd870][b]3택1 유물 드래프트[/b][/color] 창이 열리며, 3개의 후보 중 원하는 1종을 선택하거나 [b]건너뛰기(골드 대체 수령)[/b]를 고를 수 있습니다.\n\n"
				+ "[b][color=#ffd870]■ 주요 유물 획득처[/color][/b]\n"
				+ "• [color=#ff7a66]방어전 월말/최종 공성 보스 격파[/color] (확정 드래프트)\n"
				+ "• [color=#ffbe55]대형야영지(LARGE_CAMP) 연속전투 완주[/color] (시나리오 45% / 로그라이크 60% 확률)\n"
				+ "• [color=#6ec8ff]미니던전 최종방 중간보스(MINIBOSS) 격파[/color] (시나리오 40% / 로그라이크 55% 확률)\n"
				+ "• [color=#6ef0a8]거대 지도 구획(Sector) 완전 점령 달성[/color] (확정 드래프트)\n\n"
				+ "[b][color=#ffd870]■ 중첩 및 확인 방법[/color][/b]\n"
				+ "• 유물은 기본적으로 [b]고유(중복 획득 불가)[/b]이며, 일부 중첩 가능 유물만 재획득 시 최대 중첩 한도까지 수치가 합산 적용됩니다.\n"
				+ "• 마을·던전·방어전 상단 HUD의 [b]🏺유물 바[/b]에서 아이콘을 클릭·우클릭하면 언제든 전체 효과를 열람할 수 있습니다."
			)
		"boss_camp":
			return (
				"[b][color=#ffd870]■ 적 4티어 구분 (NORMAL / ELITE / MINIBOSS / BOSS)[/color][/b]\n"
				+ "• [b]일반(NORMAL) · 정예(ELITE)[/b]: 필드 순찰 및 웨이브 주력.\n"
				+ "• [color=#ffaa55][b]중간보스(MINIBOSS)[/b][/color]: 미니던전 최종방과 대형야영지 마지막 웨이브를 지키는 강적.\n"
				+ "• [color=#ff5555][b]진짜 보스(BOSS)[/b][/color]: 월말·최종 방어전 및 핵심 관문/최심부 구획에 출현합니다. [b]상단 전용 보스 HP 바, 군중제어 내성(cc_resist), 체력 기준치 이하 2페이즈 광폭화(공격력·속도 증폭)[/b]를 보유합니다.\n\n"
				+ "[b][color=#ffd870]■ 방어전 공성 보스 특수 패턴[/color][/b]\n"
				+ "• [b]성벽 강타 차지(WALL_SLAM_CHARGE)[/b]: 3.2초 동안 강력한 일격을 준비합니다. 차지 중 일정 누적 피해를 가하면 [color=#6ef0a8][b]차지 저지 → 2.5초 그로기(받는 피해 +25%)[/b][/color]를 유발합니다!\n"
				+ "• [b]호위 소환 / 전선 포효 / 자체 보호막[/b]: 방어전 시작 전 [b]웨이브 예고 브리핑[/b]에서 출현 속성과 보스 패턴을 미리 확인하고 대응 포탑·영웅을 배치하세요.\n\n"
				+ "[b][color=#ffd870]■ 대형야영지(LARGE_CAMP) 다중 웨이브 연속전투[/color][/b]\n"
				+ "• 거대 구획 내 대형야영지에 접촉하면 정찰 미리보기에서 총 웨이브 수(3~4웨이브), 주 속성, 최종 중간보스·보상을 확인 후 [b][공략 시작 / 가방 정비 / 우회][/b]를 선택합니다.\n"
				+ "• 웨이브 간 아군 HP·MP·부상 상태는 승계되고 쿨다운·단기 디버프가 1턴 정리되며, 중간 전술 모달에서 [b][다음 웨이브 강행] / [현장 정비(가방 사용)] / [전술 철수(누적 전리품 60% 확보 · 야영지 미클리어)][/b] 중 선택할 수 있습니다.\n"
				+ "• 완주 시 고액 보상 + [color=#6ef0a8]방어전 약화 스택[/color] + [color=#ffd870]확률 유물 드래프트(시나리오 45% / 로그라이크 60%)[/color]를 획득하며, 전투 종료 후 공용 딜·힐·탱 리포트와 MVP를 확인할 수 있습니다."
			)
		"world_sector":
			return (
				"[b][color=#ffd870]■ 거대 지도 2단 구조 (전역 구획 지도 + 세부 그리드 탐사)[/color][/b]\n"
				+ "• [b]상위 [전역 구획 지도][/b]: 아군 성벽(본진)을 기점으로 외곽 → 중층 → 내곽 → 최심부 보스 구획이 그래프 형태로 연결되어 있습니다. (로그라이크 7~9구획 / 시나리오 12~16구획)\n"
				+ "• 미개방 인접 구획은 안개로 윤곽·테마·위험도만 보이며, 이전 구획의 핵심 목표를 돌파해 점령하면 연결된 다음 구획이 개방됩니다.\n"
				+ "• [b]하위 [세부 구획 그리드 탐사][/b]: 선택한 구획에 진입해 시야를 밝히며 대형야영지·미니던전·보물상자·보스 거점을 공략합니다.\n\n"
				+ "[b][color=#ffd870]■ 영속 탐사 & 잔당 순찰대 리스폰[/color][/b]\n"
				+ "• 귀환 후 재출정하거나 5일차 방어전이 지나도 [color=#6ef0a8][b]밝혀진 시야와 클리어한 대형야영지·미니던전·보물상자·보스 상태는 초기화되지 않고 영구 유지[/b][/color]됩니다.\n"
				+ "• 방어전 주기 종료 시 빈 경로에만 소수의 잔당 순찰대가 최소 리스폰되어 지속적인 자원·경험치 수급이 가능합니다.\n\n"
				+ "[b][color=#ffd870]■ 구획 점령 영구 보상[/color][/b]\n"
				+ "• 구획 내 모든 핵심 목표(대형야영지·미니던전·보스)를 돌파하면 구획이 [color=#ffd870][b]점령 완료[/b][/color] 상태가 됩니다.\n"
				+ "• 점령 시 [b]영구 일일 자원 보급, 최대 지휘 코스트 증가 또는 방어전 약화 보너스, 유물 드래프트[/b] 보상이 지급되며, 이후 인접 심층 구획으로 진격할 수 있습니다."
			)
		_:
			return ""
