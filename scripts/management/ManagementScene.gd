extends Control
## 평일 내정(MANAGEMENT) 페이즈 씬 컨트롤러
## - 페이즈 시작 시 시민 사기와 계절, 시설 레벨에 따라 식량·자재 자동 생산
## - 화면 중앙 양자택일 정책 이벤트 표시 및 선택지 적용
## - 정책 선택 완료 후 '마을 관리로 이동' 버튼 활성화

signal offense_started()
signal town_started()

const RESOURCE_LABELS: Dictionary = {
	"food": "일반 식량",
	"fine_food": "고급 식량",
	"materials": "자재",
	"gold": "골드",
	"wood": "목재",
	"stone": "석재",
	"morale": "시민 사기",
	"wall_hp": "성벽 내구도",
}
const CALENDAR_SCENE: PackedScene = preload("res://scenes/ui/CalendarOverlay.tscn")
const WORKFORCE_PANEL_SCRIPT = preload("res://scripts/ui/WorkforceManagementPanel.gd")

const POLICY_EVENTS: Array[Dictionary] = [
	{
		"title": "정책 이벤트 ①: 마을 축제와 비축 식량",
		"description": "시민들이 지친 마음을 달래기 위해 소규모 마을 축제를 원하고 있습니다.\n어떻게 결정하시겠습니까?",
		"option_a": {
			"text": "축제를 열어 사기를 진작한다",
			"deltas": {"food": -10, "morale": 15},
		},
		"option_b": {
			"text": "축제를 보류하고 물자를 비축한다",
			"deltas": {"food": 10, "materials": 8, "morale": -10},
		},
	},
	{
		"title": "정책 이벤트 ②: 성벽 보수 자재 조달",
		"description": "다가올 몬스터의 습격에 대비해 추가 자재 확보가 필요합니다.\n어떤 방식으로 자재를 조달하시겠습니까?",
		"option_a": {
			"text": "상단에서 자재를 정식 매입한다",
			"deltas": {"gold": -20, "materials": 18, "morale": 5},
		},
		"option_b": {
			"text": "시민들에게 긴급 노역을 지시한다",
			"deltas": {"materials": 15, "food": -5, "morale": -12},
		},
	},
]

const EXTERNAL_SUPPLY_EVENTS: Array[Dictionary] = [
	{
		"id": "ext_supply_friendly_caravan",
		"event_category": "SUPPLY_CARAVAN",
		"title": "우호 상단의 특선 보급 마차 도착",
		"description": "인근 자유 도시의 우호 상단이 험로를 뚫고 성문 앞에 도착했습니다!\n마차에는 사냥감과 향신료로 꾸린 진귀한 고급 식량이 실려 있습니다. 어떻게 거래하시겠습니까?",
		"option_a": {
			"text": "군자금으로 특선 고급 식량 꾸러미를 매입한다",
			"deltas": {"gold": -30, "fine_food": 2, "morale": 3},
		},
		"option_b": {
			"text": "여분 목재와 석재를 건네고 보급품을 물물교환한다",
			"deltas": {"wood": -15, "stone": -12, "fine_food": 2, "food": 8},
		},
		"option_c": {
			"text": "호위대와 도로를 정비해 주고 통행 감사 예물만 받는다",
			"deltas": {"fine_food": 1, "gold": 12},
		},
	},
	{
		"id": "ext_supply_frontier_knights",
		"event_category": "SUPPLY_CARAVAN",
		"title": "변경 우호 세력의 구호 보급대",
		"description": "인접 영지의 변경 수비대가 전선 유지를 격려하며 보급 마차를 보내왔습니다.\n보급 장교가 영지에 필요한 지원 형태를 묻고 있습니다.",
		"option_a": {
			"text": "연회·사기 진작용 고급 식량 보급을 우선 요청한다",
			"deltas": {"fine_food": 2, "morale": 4},
		},
		"option_b": {
			"text": "고급 식량과 일반 비상 건량을 골고루 나눠 받는다",
			"deltas": {"fine_food": 1, "food": 14},
		},
		"option_c": {
			"text": "자재 일부를 답례로 보내고 대량 고급 식량을 확보한다",
			"deltas": {"materials": -14, "fine_food": 3, "morale": 2},
		},
	},
	{
		"id": "ext_supply_hunter_guild",
		"event_category": "SUPPLY_CARAVAN",
		"title": "왕립 사냥꾼 길드의 훈제 수레",
		"description": "외곽 산맥을 순찰하던 사냥꾼 길드 수레가 성문을 두드렸습니다.\n신선한 훈제 사슴고기와 약초 절임이 가득합니다. 어떤 제안을 수락하시겠습니까?",
		"option_a": {
			"text": "골드를 지불하고 최상급 사냥감을 대량 확보한다",
			"deltas": {"gold": -35, "fine_food": 3},
		},
		"option_b": {
			"text": "일반 식량과 약간의 자금을 보태 실속 있게 교환한다",
			"deltas": {"food": -10, "gold": -12, "fine_food": 2, "morale": 3},
		},
		"option_c": {
			"text": "성내 숙영을 허가하고 숙박 대가로 고급 식량을 받는다",
			"deltas": {"fine_food": 1, "food": 6},
		},
	},
]

const DEFENSE_DAY_PREP_EVENTS: Array[Dictionary] = [
	{
		"id": "defense_day_wall_prep",
		"event_category": "DEFENSE_PREP",
		"title": "공성전 당일: 성벽 방어선 최후 정비",
		"description": "오늘 밤 대규모 몬스터 웨이브가 성벽으로 몰려옵니다! 마을 관리로 넘어가기 전, 성벽과 수비대 중 어디에 우선 물자를 배분하시겠습니까?",
		"option_a": {
			"text": "성벽 보루 긴급 보강 및 화력 배치",
			"deltas": {"wood": -8, "materials": -6, "wall_hp": 20},
			"wall_atk_bonus": 4,
		},
		"option_b": {
			"text": "수비대 전선 배급 및 시민 결의 고취",
			"deltas": {"food": -10, "gold": 15, "morale": 8, "unrest": -1},
		},
		"option_c": {
			"text": "비상 작업 교대령 선포 및 예비 보급품 수령",
			"deltas": {"materials": 10, "morale": -5},
			"force_work_directive": "OVERTIME",
			"force_policy_days": 1,
			"grant_item_id": "item_wall_repair_kit",
		},
	},
]

@onready var bg_rect: ColorRect = %BgRect
@onready var status_label: Label = %StatusLabel
@onready var production_label: Label = %ProductionLabel
@onready var territory_detail_button: Button = %TerritoryDetailButton
@onready var calendar_button: Button = %CalendarButton
@onready var event_title_label: Label = %EventTitleLabel
@onready var event_illustration_frame: PanelContainer = %EventIllustrationFrame
@onready var event_illustration_tex: TextureRect = %EventIllustrationTex
@onready var event_desc_label: Label = %EventDescLabel
@onready var option_a_button: Button = %OptionAButton
@onready var option_b_button: Button = %OptionBButton
var option_c_button: Button = null
@onready var event_result_label: Label = %EventResultLabel
@onready var offense_button: Button = %OffenseButton

var _current_event: Dictionary = {}
var _current_scaled_a: Dictionary = {}
var _current_scaled_b: Dictionary = {}
var _current_scaled_c: Dictionary = {}
var _last_processed_day: int = -1
var _event_resolved: bool = false
var _calendar_modal: Control = null
var _refugee_banner: PanelContainer = null
var _refugee_banner_label: Label = null
var _refugee_accept_button: Button = null
var _refugee_reject_button: Button = null
var _refugee_status_label: Label = null
var _defense_day_banner: PanelContainer = null
var _defense_day_banner_label: Label = null
var _merchant_banner: PanelContainer = null
var _merchant_banner_label: Label = null
var _workforce_panel: PanelContainer = null
var _territory_detail_overlay: ColorRect = null
var _territory_detail_body_label: Label = null
var _forecast_unity_banner: PanelContainer = null
var _forecast_unity_banner_label: Label = null


func _ready() -> void:
	AssetManager.apply_backdrop(bg_rect, "management_bg", Color(0.11, 0.13, 0.20), Color(0.05, 0.06, 0.10), 0.03)
	GlobalData.resources_changed.connect(_on_stats_changed)
	GlobalData.morale_changed.connect(_on_stats_changed)
	GlobalData.facilities_changed.connect(_on_stats_changed)
	GlobalData.phase_changed.connect(_on_phase_changed)
	GlobalData.game_reset.connect(_on_game_reset)

	var header_panel: PanelContainer = get_node_or_null("MarginContainer/MainVBox/HeaderPanel") as PanelContainer
	if header_panel != null:
		header_panel.add_theme_stylebox_override(
			"panel",
			AssetManager.make_panel_style(Color(0.08, 0.11, 0.17, 0.96), AssetManager.COL_BORDER_GOLD, 10, 2, 0)
		)
	var policy_panel: PanelContainer = get_node_or_null("MarginContainer/MainVBox/CenterContainer/PolicyEventPanel") as PanelContainer
	if policy_panel != null:
		policy_panel.add_theme_stylebox_override(
			"panel",
			AssetManager.make_panel_style(Color(0.09, 0.11, 0.17, 0.97), AssetManager.COL_BORDER_GOLD, 10, 2, 0)
		)
	AssetManager.style_cta_button(territory_detail_button, "slate", 7)
	AssetManager.style_cta_button(calendar_button, "azure", 7)
	AssetManager.style_cta_button(option_a_button, "azure", 8)
	AssetManager.style_cta_button(option_b_button, "slate", 8)
	AssetManager.style_cta_button(offense_button, "gold", 8)

	_build_option_c_button()
	_build_refugee_banner_and_workforce_ui()
	_build_territory_detail_overlay()

	_calendar_modal = CALENDAR_SCENE.instantiate()
	add_child(_calendar_modal)
	territory_detail_button.pressed.connect(_open_territory_detail_overlay)
	calendar_button.pressed.connect(_on_calendar_button_pressed)
	option_a_button.pressed.connect(_on_option_selected.bind("option_a"))
	option_b_button.pressed.connect(_on_option_selected.bind("option_b"))
	if option_c_button != null:
		option_c_button.pressed.connect(_on_option_selected.bind("option_c"))
	offense_button.pressed.connect(_on_offense_button_pressed)

	_update_status_label()
	_refresh_defense_day_banner()
	_refresh_merchant_banner()
	_refresh_refugee_banner()

	if GlobalData.current_phase == GlobalData.GamePhase.MANAGEMENT:
		start_management_phase()


func _on_calendar_button_pressed() -> void:
	if _calendar_modal != null:
		_calendar_modal.open_calendar()


func _build_territory_detail_overlay() -> void:
	if _territory_detail_overlay != null:
		return
	_territory_detail_overlay = ColorRect.new()
	_territory_detail_overlay.name = "TerritoryDetailOverlay"
	_territory_detail_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_territory_detail_overlay.color = Color(0.02, 0.03, 0.06, 0.78)
	_territory_detail_overlay.visible = false
	_territory_detail_overlay.z_index = 40
	add_child(_territory_detail_overlay)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_territory_detail_overlay.add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(700, 460)
	panel.add_theme_stylebox_override(
		"panel",
		AssetManager.make_panel_style(Color(0.09, 0.11, 0.17, 0.98), AssetManager.COL_BORDER_GOLD, 10, 2, 0)
	)
	center.add_child(panel)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 20)
	margin.add_theme_constant_override("margin_top", 18)
	margin.add_theme_constant_override("margin_right", 20)
	margin.add_theme_constant_override("margin_bottom", 18)
	panel.add_child(margin)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	margin.add_child(vb)

	var title_lbl := Label.new()
	title_lbl.text = "영지 내정 · 야간 정산 상세 내역"
	title_lbl.add_theme_font_size_override("font_size", 19)
	title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_lbl.modulate = Color(0.98, 0.86, 0.48)
	vb.add_child(title_lbl)

	vb.add_child(HSeparator.new())

	var scroll := ScrollContainer.new()
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = false
	vb.add_child(scroll)

	var body_vb := VBoxContainer.new()
	body_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(body_vb)

	_territory_detail_body_label = Label.new()
	_territory_detail_body_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_territory_detail_body_label.add_theme_font_size_override("font_size", 14)
	_territory_detail_body_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body_vb.add_child(_territory_detail_body_label)

	var close_btn := Button.new()
	close_btn.custom_minimum_size = Vector2(0, 40)
	close_btn.text = "닫기"
	AssetManager.style_cta_button(close_btn, "slate", 7)
	close_btn.pressed.connect(func() -> void: _territory_detail_overlay.visible = false)
	vb.add_child(close_btn)


func _open_territory_detail_overlay() -> void:
	if _territory_detail_overlay == null:
		_build_territory_detail_overlay()
	if _territory_detail_body_label != null:
		var extra: String = "\n\n■ 단계 · 위협 정보\n• 현재 이벤트 단계: %d단계  |  위험 배율: %s\n• 전초기지 약화: %d스택  |  다음 디펜스 예상 속성: [%s]" % [
			TimeManager.get_event_stage(),
			GlobalData.format_effective_difficulty_text(0.0),
			GlobalData.outpost_weakened_stacks,
			GlobalData.get_upcoming_defense_elements_text(),
		]
		_territory_detail_body_label.text = GlobalData.build_territory_detail_text() + extra
	_territory_detail_overlay.visible = true


func _on_phase_changed(new_phase: GlobalData.GamePhase) -> void:
	if new_phase == GlobalData.GamePhase.MANAGEMENT:
		start_management_phase()


func _on_game_reset() -> void:
	_last_processed_day = -1
	_event_resolved = false
	if _refugee_status_label != null:
		_refugee_status_label.visible = false
		_refugee_status_label.text = ""
	if event_title_label != null:
		event_title_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_refresh_defense_day_banner()
	_refresh_merchant_banner()


func _on_stats_changed(_arg = null) -> void:
	_update_status_label()
	_refresh_defense_day_banner()
	_refresh_merchant_banner()
	_refresh_refugee_banner()
	_refresh_forecast_and_unity_banner()
	_refresh_production_forecast_label()


func _build_refugee_banner_and_workforce_ui() -> void:
	var main_vbox: Node = get_node_or_null("MarginContainer/MainVBox")
	var center_container: Control = get_node_or_null("MarginContainer/MainVBox/CenterContainer") as Control
	var policy_panel: Control = get_node_or_null("MarginContainer/MainVBox/CenterContainer/PolicyEventPanel") as Control
	if main_vbox == null or center_container == null or policy_panel == null:
		return

	# 0) 공성전 당일(D-Day) 긴급 배너
	_defense_day_banner = PanelContainer.new()
	_defense_day_banner.name = "DefenseDayBannerPanel"
	_defense_day_banner.visible = false
	_defense_day_banner.add_theme_stylebox_override(
		"panel",
		AssetManager.make_panel_style(Color(0.24, 0.09, 0.11, 0.96), Color(0.98, 0.42, 0.34, 0.95), 8, 2, 0)
	)
	var d_margin := MarginContainer.new()
	d_margin.add_theme_constant_override("margin_left", 14)
	d_margin.add_theme_constant_override("margin_top", 8)
	d_margin.add_theme_constant_override("margin_right", 14)
	d_margin.add_theme_constant_override("margin_bottom", 8)
	_defense_day_banner.add_child(d_margin)
	_defense_day_banner_label = Label.new()
	_defense_day_banner_label.add_theme_font_size_override("font_size", 14)
	_defense_day_banner_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_defense_day_banner_label.modulate = Color(1.0, 0.88, 0.78)
	d_margin.add_child(_defense_day_banner_label)
	main_vbox.add_child(_defense_day_banner)
	main_vbox.move_child(_defense_day_banner, center_container.get_index())

	# 0-B) 방문 행상인(방랑 상인) 도착 배너
	_merchant_banner = PanelContainer.new()
	_merchant_banner.name = "MerchantBannerPanel"
	_merchant_banner.visible = false
	_merchant_banner.add_theme_stylebox_override(
		"panel",
		AssetManager.make_panel_style(Color(0.11, 0.16, 0.12, 0.96), Color(0.95, 0.78, 0.34, 0.92), 8, 2, 0)
	)
	var m_margin := MarginContainer.new()
	m_margin.add_theme_constant_override("margin_left", 14)
	m_margin.add_theme_constant_override("margin_top", 7)
	m_margin.add_theme_constant_override("margin_right", 14)
	m_margin.add_theme_constant_override("margin_bottom", 7)
	_merchant_banner.add_child(m_margin)
	_merchant_banner_label = Label.new()
	_merchant_banner_label.add_theme_font_size_override("font_size", 13)
	_merchant_banner_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_merchant_banner_label.modulate = Color(1.0, 0.93, 0.68)
	m_margin.add_child(_merchant_banner_label)
	main_vbox.add_child(_merchant_banner)
	main_vbox.move_child(_merchant_banner, center_container.get_index())

	# 1) 상단 성문 앞 유랑민 도착 배너
	_refugee_banner = PanelContainer.new()
	_refugee_banner.name = "RefugeeBannerPanel"
	_refugee_banner.add_theme_stylebox_override(
		"panel",
		AssetManager.make_panel_style(Color(0.16, 0.12, 0.08, 0.96), Color(0.95, 0.72, 0.28, 0.9), 8, 2, 0)
	)
	var b_margin := MarginContainer.new()
	b_margin.add_theme_constant_override("margin_left", 14)
	b_margin.add_theme_constant_override("margin_top", 8)
	b_margin.add_theme_constant_override("margin_right", 14)
	b_margin.add_theme_constant_override("margin_bottom", 8)
	_refugee_banner.add_child(b_margin)

	var b_hbox := HBoxContainer.new()
	b_hbox.add_theme_constant_override("separation", 10)
	b_margin.add_child(b_hbox)

	_refugee_banner_label = Label.new()
	_refugee_banner_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_refugee_banner_label.add_theme_font_size_override("font_size", 14)
	_refugee_banner_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	b_hbox.add_child(_refugee_banner_label)

	_refugee_accept_button = Button.new()
	_refugee_accept_button.custom_minimum_size = Vector2(140, 34)
	_refugee_accept_button.text = "성 안으로 수용"
	AssetManager.style_cta_button(_refugee_accept_button, "emerald", 7)
	_refugee_accept_button.pressed.connect(_on_accept_refugees_pressed)
	b_hbox.add_child(_refugee_accept_button)

	_refugee_reject_button = Button.new()
	_refugee_reject_button.custom_minimum_size = Vector2(160, 34)
	_refugee_reject_button.text = "식량 부족으로 거절"
	AssetManager.style_cta_button(_refugee_reject_button, "crimson", 7)
	_refugee_reject_button.pressed.connect(_on_reject_refugees_pressed)
	b_hbox.add_child(_refugee_reject_button)

	main_vbox.add_child(_refugee_banner)
	main_vbox.move_child(_refugee_banner, center_container.get_index())

	_refugee_status_label = Label.new()
	_refugee_status_label.name = "RefugeeStatusLabel"
	_refugee_status_label.add_theme_font_size_override("font_size", 13)
	_refugee_status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_refugee_status_label.visible = false
	main_vbox.add_child(_refugee_status_label)
	main_vbox.move_child(_refugee_status_label, center_container.get_index())

	# 1.5) 단기 위기 예보 & 영지 결속 강조 배너
	_forecast_unity_banner = PanelContainer.new()
	_forecast_unity_banner.name = "ForecastUnityBanner"
	_forecast_unity_banner.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_forecast_unity_banner.visible = false
	_forecast_unity_banner.add_theme_stylebox_override(
		"panel",
		AssetManager.make_panel_style(Color(0.11, 0.14, 0.21, 0.96), Color(0.95, 0.78, 0.34, 0.88), 8, 2, 0)
	)
	var fu_margin := MarginContainer.new()
	fu_margin.add_theme_constant_override("margin_left", 14)
	fu_margin.add_theme_constant_override("margin_top", 8)
	fu_margin.add_theme_constant_override("margin_right", 14)
	fu_margin.add_theme_constant_override("margin_bottom", 8)
	_forecast_unity_banner.add_child(fu_margin)

	_forecast_unity_banner_label = Label.new()
	_forecast_unity_banner_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_forecast_unity_banner_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_forecast_unity_banner_label.add_theme_font_size_override("font_size", 13)
	fu_margin.add_child(_forecast_unity_banner_label)

	main_vbox.add_child(_forecast_unity_banner)
	main_vbox.move_child(_forecast_unity_banner, center_container.get_index())

	# 2) 중앙 2단 배치: 좌측 정책 이벤트 / 우측 영지 인력 & 작업 지시 패널
	var content_hbox := HBoxContainer.new()
	content_hbox.name = "ManagementSplitHBox"
	content_hbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content_hbox.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content_hbox.add_theme_constant_override("separation", 16)
	main_vbox.add_child(content_hbox)
	main_vbox.move_child(content_hbox, center_container.get_index())

	center_container.remove_child(policy_panel)
	center_container.visible = false

	# 좌측 정책 이벤트 패널도 ScrollContainer로 감싸 1280x720 및 3선택지/배너 표시 시 상하단 잘림 원천 차단
	var policy_scroll := ScrollContainer.new()
	policy_scroll.name = "PolicyEventScroll"
	policy_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	policy_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	policy_scroll.size_flags_stretch_ratio = 0.95
	policy_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	policy_scroll.follow_focus = false
	content_hbox.add_child(policy_scroll)

	policy_panel.custom_minimum_size = Vector2(0, 0)
	policy_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	policy_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	event_desc_label.custom_minimum_size = Vector2(0, 0)
	policy_scroll.add_child(policy_panel)

	var wf_scroll := ScrollContainer.new()
	wf_scroll.name = "WorkforceScroll"
	wf_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	wf_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	wf_scroll.size_flags_stretch_ratio = 1.15
	wf_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	wf_scroll.follow_focus = false
	content_hbox.add_child(wf_scroll)

	_workforce_panel = WORKFORCE_PANEL_SCRIPT.new()
	_workforce_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	wf_scroll.add_child(_workforce_panel)


func _refresh_defense_day_banner() -> void:
	if _defense_day_banner == null or _defense_day_banner_label == null:
		return
	var is_def_day: bool = TimeManager.is_defense_day()
	_defense_day_banner.visible = is_def_day
	if not is_def_day:
		return
	var guards: int = int(GlobalData.pop_jobs.get("guards", 0))
	_defense_day_banner_label.mouse_filter = Control.MOUSE_FILTER_PASS
	_defense_day_banner_label.text = "⚠ [공성전 D-Day] 예상 속성 [%s]  |  위험 배율: %s  |  치안대 포탑 +%d%%" % [
		GlobalData.get_upcoming_defense_elements_text(),
		GlobalData.format_effective_difficulty_text(0.0),
		guards * 4,
	]
	_defense_day_banner_label.tooltip_text = "오늘 밤 대규모 몬스터 웨이브가 성벽을 습격합니다.\n• 예상 적 속성: [%s]\n• 실효 위험 배율: %s\n• 전초기지 약화: %d스택\n• 성벽 치안대: %d명 (기본 포탑 피해 +%d%%)" % [
		GlobalData.get_upcoming_defense_elements_text(),
		GlobalData.format_effective_difficulty_text(0.0),
		GlobalData.outpost_weakened_stacks,
		guards,
		guards * 4,
	]


func _refresh_merchant_banner() -> void:
	if _merchant_banner == null or _merchant_banner_label == null:
		return
	var present: bool = GlobalData.merchant_present
	_merchant_banner.visible = present
	if not present:
		return
	var remain_cnt: int = 0
	for mo in GlobalData.merchant_offers:
		if int((mo as Dictionary).get("stock", 0)) > 0:
			remain_cnt += 1
	_merchant_banner_label.mouse_filter = Control.MOUSE_FILTER_PASS
	_merchant_banner_label.text = "🐪 [방문 행상인 도착] 마을 [보급 상점] 거래 가능 (%d종)" % remain_cnt
	_merchant_banner_label.tooltip_text = "방랑 상인이 오늘 하루 마을에 머뭅니다. 마을 관리 → [보급 상점] 탭에서 골드·목재·석재·자재로 고급 식량 및 희귀 소모품을 거래할 수 있습니다."


func _refresh_refugee_banner() -> void:
	if _refugee_banner == null:
		return
	var pending: int = GlobalData.pending_refugees
	_refugee_banner.visible = (pending > 0)
	if pending <= 0:
		return
	var projected_pop: int = GlobalData.population + pending
	var projected_over: int = maxi(0, projected_pop - GlobalData.max_population)
	if projected_over > 0:
		_refugee_banner_label.text = "[성문 앞 유랑민 도착: %d명] 수용 시 %d/%d명 — ⚠ 주거 한도 %d명 초과 (노숙 디버프 발생 주의!)" % [
			pending,
			projected_pop,
			GlobalData.max_population,
			projected_over,
		]
		_refugee_banner_label.modulate = Color(1.0, 0.72, 0.42)
	else:
		_refugee_banner_label.text = "[성문 앞 유랑민 도착: %d명] 성 안으로 받아들이면 즉시 작업 배치 인력이 늘어납니다. (수용 시 %d/%d명)" % [
			pending,
			projected_pop,
			GlobalData.max_population,
		]
		_refugee_banner_label.modulate = Color(1.0, 0.92, 0.68)


func _on_accept_refugees_pressed() -> void:
	var accepted: int = GlobalData.accept_pending_refugees()
	if accepted <= 0:
		return
	var over: int = GlobalData.get_overcrowding_count()
	if _refugee_status_label != null:
		_refugee_status_label.visible = true
		if over > 0:
			_refugee_status_label.text = "⚠ 유랑민 %d명을 수용했습니다! (인구 %d/%d) — 주거 한도 초과! 노숙 디버프 발생" % [
				accepted,
				GlobalData.population,
				GlobalData.max_population,
			]
			_refugee_status_label.modulate = Color(1.0, 0.52, 0.40)
		else:
			_refugee_status_label.text = "유랑민 %d명을 성 안으로 수용했습니다! (현재 인구 %d/%d, 작업 배치가 가능합니다)" % [
				accepted,
				GlobalData.population,
				GlobalData.max_population,
			]
			_refugee_status_label.modulate = Color(0.58, 0.96, 0.68)
	_refresh_refugee_banner()
	_update_status_label()


func _on_reject_refugees_pressed() -> void:
	var rejected: int = GlobalData.reject_pending_refugees()
	if rejected <= 0:
		return
	if _refugee_status_label != null:
		_refugee_status_label.visible = true
		_refugee_status_label.text = "유랑민 %d명의 수용을 거절했습니다. (시민 사기 -5)" % rejected
		_refugee_status_label.modulate = Color(1.0, 0.65, 0.50)
	_refresh_refugee_banner()
	_update_status_label()


## 내정 페이즈 시작 시 유랑민 도착, 야간 생산 예정 안내 및 양자택일 정책/반란 이벤트를 초기화합니다.
func start_management_phase() -> void:
	if _last_processed_day == GlobalData.current_day:
		return
	_last_processed_day = GlobalData.current_day
	GlobalData.last_management_day = GlobalData.current_day
	if _refugee_status_label != null:
		_refugee_status_label.visible = false
	GlobalData.maybe_roll_daily_refugee_arrival()
	GlobalData.maybe_update_traveling_merchant_for_day()
	GlobalData.last_forecast_result_banner = ""
	GlobalData.resolve_due_short_term_forecast()
	GlobalData.maybe_roll_short_term_forecast()
	_refresh_defense_day_banner()
	_refresh_merchant_banner()
	_refresh_refugee_banner()
	_refresh_forecast_and_unity_banner()
	_refresh_production_forecast_label()
	_present_next_policy_event()


func _refresh_forecast_and_unity_banner() -> void:
	if _forecast_unity_banner == null or _forecast_unity_banner_label == null:
		return
	var lines: PackedStringArray = []
	var has_unity: bool = false
	if not GlobalData.last_forecast_result_banner.is_empty():
		lines.append(GlobalData.last_forecast_result_banner)
	var unity_txt: String = GlobalData.get_unity_buff_summary()
	if not unity_txt.is_empty():
		has_unity = true
		lines.append(unity_txt)
	var fc_txt: String = GlobalData.get_active_forecast_banner_text()
	if not fc_txt.is_empty():
		lines.append(fc_txt + " (비상 연장 교대·세율 조정 권장)")
	if lines.is_empty():
		_forecast_unity_banner.visible = false
		return
	_forecast_unity_banner.visible = true
	_forecast_unity_banner_label.text = "\n".join(lines)
	_forecast_unity_banner_label.modulate = Color(0.62, 0.98, 0.78) if (has_unity and fc_txt.is_empty()) else Color(1.0, 0.88, 0.48)


func _refresh_production_forecast_label() -> void:
	if not is_node_ready():
		return
	var s: Dictionary = GlobalData.calculate_daily_territory_summary()
	var net_food: int = int(s["food_prod"]) - int(s["food_upkeep"])
	production_label.text = "야간 예상: 식량 %+d  |  목·석 +%d/+%d  |  자재 +%d  |  작업배율 %.0f%%  (호버·[상세 내역] 확인)" % [
		net_food,
		int(s["wood_prod"]),
		int(s["stone_prod"]),
		int(s["mat_prod"]),
		float(s["work_mult"]) * 100.0,
	]
	production_label.tooltip_text = GlobalData.build_territory_detail_text()


func _present_next_policy_event() -> void:
	_event_resolved = false
	var cur_stage: int = TimeManager.get_event_stage()
	var scale_mult: float = TimeManager.get_event_scale_multiplier(cur_stage)
	var is_crisis: bool = GlobalData.roll_rebellion_event_trigger()
	var is_def_day_prep: bool = (not is_crisis and TimeManager.is_defense_day() and not DEFENSE_DAY_PREP_EVENTS.is_empty())
	var is_supply_caravan: bool = (
		not is_crisis
		and not is_def_day_prep
		and not EXTERNAL_SUPPLY_EVENTS.is_empty()
		and GlobalData.current_day >= 2
		and (GlobalData.current_day - GlobalData.last_supply_caravan_day) >= 2
		and randf() < 0.26
	)

	if is_def_day_prep:
		_current_event = DEFENSE_DAY_PREP_EVENTS[randi() % DEFENSE_DAY_PREP_EVENTS.size()].duplicate(true)
	elif is_supply_caravan:
		GlobalData.last_supply_caravan_day = GlobalData.current_day
		_current_event = EXTERNAL_SUPPLY_EVENTS[randi() % EXTERNAL_SUPPLY_EVENTS.size()].duplicate(true)
	else:
		_current_event = _pick_next_shuffled_event(cur_stage, is_crisis)
	if _current_event.is_empty():
		_current_event = POLICY_EVENTS[randi() % POLICY_EVENTS.size()]

	var cat: String = str(_current_event.get("event_category", "NORMAL"))
	var stage_badge: String = "[%d단계 · %s | 강도 ×%.2f]" % [cur_stage, TimeManager.get_event_stage_label(cur_stage).split("·")[1].strip_edges(), scale_mult]
	if cat == "REBELLION":
		event_title_label.text = "⚠ [돌발 위기 · 성내 동요!] %s" % str(_current_event.get("title", "성내 위기"))
		event_title_label.modulate = Color(1.0, 0.42, 0.35)
	elif cat == "DEFENSE_PREP":
		event_title_label.text = "🛡 [공성전 D-Day 대비] %s" % str(_current_event.get("title", "공성전 대비"))
		event_title_label.modulate = Color(1.0, 0.86, 0.45)
	elif cat == "SUPPLY_CARAVAN":
		event_title_label.text = "🚚 [외부 보급 마차 도착] %s" % str(_current_event.get("title", "외부 보급 마차"))
		event_title_label.modulate = Color(1.0, 0.88, 0.52)
	else:
		event_title_label.text = "%s %s" % [stage_badge, str(_current_event.get("title", "정책 이벤트"))]
		event_title_label.modulate = Color.WHITE
	event_desc_label.text = str(_current_event.get("description", ""))
	_update_event_illustration(_current_event, cat)

	var opt_a: Dictionary = _current_event["option_a"]
	var opt_b: Dictionary = _current_event["option_b"]
	var raw_c: Variant = _current_event.get("option_c", {})
	var opt_c: Dictionary = raw_c if typeof(raw_c) == TYPE_DICTIONARY else {}
	var has_c: bool = not str(opt_c.get("text", "")).strip_edges().is_empty()

	_current_scaled_a = _scale_event_deltas(opt_a.get("deltas", {}), scale_mult)
	_current_scaled_b = _scale_event_deltas(opt_b.get("deltas", {}), scale_mult)
	_current_scaled_c = _scale_event_deltas(opt_c.get("deltas", {}), scale_mult) if has_c else {}

	option_a_button.text = "%s\n(%s)" % [opt_a["text"], _format_option_summary(opt_a, _current_scaled_a)]
	option_b_button.text = "%s\n(%s)" % [opt_b["text"], _format_option_summary(opt_b, _current_scaled_b)]
	option_a_button.disabled = false
	option_b_button.disabled = false

	if option_c_button != null:
		option_c_button.visible = has_c
		if has_c:
			option_c_button.text = "%s\n(%s)" % [str(opt_c["text"]), _format_option_summary(opt_c, _current_scaled_c)]
			option_c_button.disabled = false

	if cat == "REBELLION":
		event_result_label.text = "돌발 사태가 발생했습니다! 대가를 각오하고 수습 방안을 결단하세요."
		event_result_label.modulate = Color(1.0, 0.65, 0.45)
	else:
		event_result_label.text = "정책을 선택해야 마을 관리로 이동할 수 있습니다."
		event_result_label.modulate = Color(0.85, 0.85, 0.85)
	offense_button.disabled = true
	offense_button.text = "마을 관리로 이동"


func _pick_next_shuffled_event(cur_stage: int, crisis_mode: bool, forced_rebellion_id: String = "") -> Dictionary:
	var all_events: Array = DataManager.events if not DataManager.events.is_empty() else POLICY_EVENTS
	if crisis_mode:
		var rebellion_pool: Array[Dictionary] = []
		for ev in all_events:
			if str(ev.get("event_category", "NORMAL")) == "REBELLION":
				if not forced_rebellion_id.is_empty() and str(ev.get("id", "")) == forced_rebellion_id:
					return ev
				rebellion_pool.append(ev)
		if not rebellion_pool.is_empty():
			rebellion_pool.shuffle()
			return rebellion_pool[0]

	var stage_pool: Array[Dictionary] = []
	var fallback_pool: Array[Dictionary] = []
	for ev in all_events:
		if str(ev.get("event_category", "NORMAL")) == "REBELLION":
			continue
		var ev_id: String = str(ev.get("id", ev.get("title", "")))
		if bool(ev.get("once", false)) and GlobalData.has_resolved_once_event(ev_id):
			continue
		fallback_pool.append(ev)
		var min_s: int = int(ev.get("min_stage", 1))
		var max_s: int = int(ev.get("max_stage", 6))
		if cur_stage >= min_s and cur_stage <= max_s:
			stage_pool.append(ev)

	var use_pool: Array[Dictionary] = stage_pool if not stage_pool.is_empty() else fallback_pool
	if use_pool.is_empty():
		return {}

	var valid_ids: Array[String] = []
	var by_id: Dictionary = {}
	for ev in use_pool:
		var eid: String = str(ev.get("id", ev.get("title", "")))
		valid_ids.append(eid)
		by_id[eid] = ev

	# 현재 단계에 유효한 섞인 덱이 비었으면 새로 셔플 (연속 중복 방지 & GlobalData 세이브 동기화)
	var clean_deck: Array[String] = []
	for eid in GlobalData.policy_event_deck_ids:
		if by_id.has(eid):
			clean_deck.append(eid)
	GlobalData.policy_event_deck_ids = clean_deck

	if GlobalData.policy_event_deck_ids.is_empty():
		GlobalData.policy_event_deck_ids = valid_ids.duplicate()
		GlobalData.policy_event_deck_ids.shuffle()
		if GlobalData.policy_event_deck_ids.size() > 1 and GlobalData.policy_event_deck_ids[0] == GlobalData.last_policy_event_id:
			var first_id: String = GlobalData.policy_event_deck_ids[0]
			GlobalData.policy_event_deck_ids[0] = GlobalData.policy_event_deck_ids[GlobalData.policy_event_deck_ids.size() - 1]
			GlobalData.policy_event_deck_ids[GlobalData.policy_event_deck_ids.size() - 1] = first_id

	var picked_id: String = GlobalData.policy_event_deck_ids.pop_front()
	GlobalData.last_policy_event_id = picked_id
	return by_id.get(picked_id, use_pool[0])


func _scale_event_deltas(raw_deltas: Dictionary, scale_mult: float) -> Dictionary:
	var out: Dictionary = {}
	for key in raw_deltas:
		var val: int = int(raw_deltas[key])
		if val == 0:
			continue
		var k_str: String = str(key)
		if k_str == "unrest" or k_str == "fine_food":
			out[k_str] = val
		elif k_str == "morale":
			var m_scale: float = 1.0 + (scale_mult - 1.0) * 0.45
			var scaled_m: int = roundi(float(val) * m_scale)
			if scaled_m == 0:
				scaled_m = 1 if val > 0 else -1
			out[k_str] = scaled_m
		else:
			var scaled: int = roundi(float(val) * scale_mult)
			if scaled == 0:
				scaled = 1 if val > 0 else -1
			out[k_str] = scaled
	return out


func _on_option_selected(option_key: String) -> void:
	if _event_resolved or _current_event.is_empty():
		return

	_event_resolved = true
	var chosen: Dictionary = _current_event.get(option_key, {})
	if chosen.is_empty():
		_event_resolved = false
		return
	var deltas: Dictionary = _current_scaled_a if option_key == "option_a" else (_current_scaled_b if option_key == "option_b" else _current_scaled_c)

	GlobalData.apply_deltas(deltas)
	var extra_res: Dictionary = GlobalData.grant_event_rewards(chosen)
	GlobalData.record_event_resolved()
	var cur_ev_id: String = str(_current_event.get("id", ""))
	if bool(_current_event.get("once", false)) and not cur_ev_id.is_empty():
		GlobalData.mark_once_event_resolved(cur_ev_id)
	var trigger_sid: String = str(chosen.get("story_id", "")).strip_edges()
	if trigger_sid.is_empty():
		trigger_sid = str(_current_event.get("story_id", "")).strip_edges()
	if not trigger_sid.is_empty():
		GlobalData.request_story(trigger_sid)
	if str(_current_event.get("event_category", "NORMAL")) == "REBELLION":
		GlobalData.mark_rebellion_event_resolved()
	elif GlobalData.rebellion_risk < 4:
		GlobalData.rebellion_suppression_active = false

	# 내부 비공개 동요 가중치만 조용히 누적/완화
	if not deltas.has("unrest"):
		var morale_delta: int = int(deltas.get("morale", 0))
		if morale_delta <= -10:
			GlobalData.add_rebellion_risk(2)
		elif morale_delta <= -5:
			GlobalData.add_rebellion_risk(1)
		elif morale_delta >= 8:
			GlobalData.add_rebellion_risk(-1)

	option_a_button.disabled = true
	option_b_button.disabled = true
	if option_c_button != null:
		option_c_button.disabled = true

	var extra_msgs: PackedStringArray = extra_res.get("messages", PackedStringArray())
	var extra_text: String = ("\n" + "  |  ".join(extra_msgs)) if not extra_msgs.is_empty() else ""
	event_result_label.text = "정책 적용 완료: [%s] → %s%s" % [
		chosen["text"],
		_format_deltas(deltas),
		extra_text,
	]
	event_result_label.modulate = Color(0.55, 0.95, 0.65)
	offense_button.disabled = false


func _on_offense_button_pressed() -> void:
	if not _event_resolved:
		return
	town_started.emit()
	offense_started.emit()
	if GlobalData.current_phase == GlobalData.GamePhase.MANAGEMENT:
		TimeManager.advance_phase()


func _update_status_label() -> void:
	if not is_node_ready():
		return
	var s: Dictionary = GlobalData.calculate_daily_territory_summary()
	var over: int = GlobalData.get_overcrowding_count()
	var pop_str: String = "%d/%d(⚠+%d)" % [GlobalData.population, GlobalData.max_population, over] if over > 0 else "%d/%d" % [GlobalData.population, GlobalData.max_population]
	var debuff_tag: String = "  |  ⚠페널티" if not GlobalData.get_territory_debuff_summary().is_empty() else ""
	status_label.text = "인구 %s  |  사기 %d  |  반란 %.1f  |  예상 정산 +%dG%s" % [
		pop_str,
		GlobalData.citizen_morale,
		GlobalData.get_rebellion_risk_display(),
		int(s["tax_gold"]),
		debuff_tag,
	]
	status_label.tooltip_text = GlobalData.build_territory_detail_text()


func _update_event_illustration(ev: Dictionary, cat: String) -> void:
	var ev_id: String = str(ev.get("id", "")).strip_edges()
	var custom_tex: Texture2D = AssetManager.get_texture("events", ev_id, str(ev.get("illustration_path", "")))
	if custom_tex != null:
		event_illustration_frame.custom_minimum_size = Vector2(360, 140)
		event_illustration_tex.custom_minimum_size = Vector2(344, 128)
		event_illustration_tex.texture = custom_tex
		event_illustration_tex.modulate = Color.WHITE
		event_illustration_frame.add_theme_stylebox_override(
			"panel",
			AssetManager.make_panel_style(Color(0.07, 0.08, 0.12, 0.96), AssetManager.COL_BORDER_GOLD, 8, 2, 6)
		)
		return

	event_illustration_frame.custom_minimum_size = Vector2(140, 102)
	event_illustration_tex.custom_minimum_size = Vector2(124, 88)
	var opt_a: Dictionary = ev.get("option_a", {})
	var opt_b: Dictionary = ev.get("option_b", {})
	var hero_id: String = str(opt_a.get("recruit_hero_id", "")).strip_edges()
	if hero_id.is_empty():
		hero_id = str(opt_b.get("recruit_hero_id", "")).strip_edges()
	if not hero_id.is_empty():
		var h_tpl: Dictionary = DataManager.get_hero_template(hero_id)
		if not h_tpl.is_empty():
			var r_col: Color = DataManager.get_rarity_color(DataManager.normalize_rarity(h_tpl.get("rarity", "SR")))
			var el_col: Color = DataManager.get_element_color(str(h_tpl.get("element", "FIRE")))
			var has_art: bool = AssetManager.get_texture("heroes/portraits", hero_id, str(h_tpl.get("portrait_path", ""))) != null
			event_illustration_tex.texture = AssetManager.get_hero_portrait(h_tpl)
			event_illustration_tex.modulate = Color.WHITE if has_art else el_col.lightened(0.32)
			event_illustration_frame.add_theme_stylebox_override(
				"panel",
				AssetManager.make_panel_style(Color(0.08, 0.10, 0.16, 0.96), r_col, 8, 2, 6)
			)
			return

	var equip_id: String = str(opt_a.get("grant_equip_id", "")).strip_edges()
	if equip_id.is_empty():
		equip_id = str(opt_b.get("grant_equip_id", "")).strip_edges()
	if not equip_id.is_empty():
		var eq_tpl: Dictionary = DataManager.get_equipment(equip_id)
		if not eq_tpl.is_empty():
			var r_col: Color = DataManager.get_rarity_color(DataManager.normalize_rarity(eq_tpl.get("rarity", "SR")))
			event_illustration_tex.texture = AssetManager.get_equipment_icon(eq_tpl)
			event_illustration_tex.modulate = r_col.lightened(0.18)
			event_illustration_frame.add_theme_stylebox_override(
				"panel",
				AssetManager.make_panel_style(Color(0.08, 0.10, 0.16, 0.96), r_col, 8, 2, 6)
			)
			return

	if cat == "REBELLION":
		event_illustration_tex.texture = AssetManager.get_enemy_emblem_texture("BOSS")
		event_illustration_tex.modulate = Color(1.0, 0.45, 0.38, 0.95)
		event_illustration_frame.add_theme_stylebox_override(
			"panel",
			AssetManager.make_panel_style(Color(0.14, 0.06, 0.08, 0.96), Color(0.90, 0.32, 0.28, 0.9), 8, 2, 6)
		)
	else:
		event_illustration_tex.texture = AssetManager.get_tile_icon("tile_outpost")
		event_illustration_tex.modulate = Color(0.82, 0.88, 0.98, 0.92)
		event_illustration_frame.add_theme_stylebox_override(
			"panel",
			AssetManager.make_panel_style(Color(0.09, 0.11, 0.17, 0.96), AssetManager.COL_BORDER, 8, 1, 6)
		)


func _format_option_summary(opt: Dictionary, deltas: Dictionary) -> String:
	var parts: PackedStringArray = []
	var delta_txt: String = _format_deltas(deltas)
	if delta_txt != "변동 없음":
		parts.append(delta_txt)

	var hero_id: String = str(opt.get("recruit_hero_id", "")).strip_edges()
	if not hero_id.is_empty():
		var h_tpl: Dictionary = DataManager.get_hero_template(hero_id)
		if not h_tpl.is_empty():
			if GlobalData.can_recruit_hero(h_tpl):
				parts.append("★영웅 영입: [%s] %s" % [DataManager.normalize_rarity(h_tpl.get("rarity", "R")), str(h_tpl.get("name", hero_id))])
			else:
				parts.append("★%s 보유중(한계훈련+자원)" % str(h_tpl.get("name", hero_id)))

	var equip_id: String = str(opt.get("grant_equip_id", "")).strip_edges()
	if not equip_id.is_empty():
		var eq_tpl: Dictionary = DataManager.get_equipment(equip_id)
		if not eq_tpl.is_empty():
			if GlobalData.can_obtain_equipment(equip_id):
				parts.append("★장비: [%s] %s" % [DataManager.normalize_rarity(eq_tpl.get("rarity", "N")), str(eq_tpl.get("name", equip_id))])
			else:
				parts.append("★장비 중복→골드·자재 대체")

	var item_id: String = str(opt.get("grant_item_id", "")).strip_edges()
	if not item_id.is_empty():
		var it_tpl: Dictionary = DataManager.get_item(item_id)
		if not it_tpl.is_empty():
			parts.append("아이템: %s x1" % str(it_tpl.get("name", item_id)))

	var wall_atk: int = int(opt.get("wall_atk_bonus", 0))
	if wall_atk > 0:
		parts.append("★성벽 추가 화력 +%d" % wall_atk)

	var pop_d: int = int(opt.get("population", 0))
	if pop_d != 0:
		parts.append("인구 %+d명" % pop_d)

	var ap_d: int = int(opt.get("ap_delta", 0))
	if ap_d != 0:
		parts.append("AP %+d" % ap_d)

	var lock_days: int = maxi(1, int(opt.get("force_policy_days", 1)))
	var f_dir: String = str(opt.get("force_work_directive", "")).strip_edges().to_upper()
	if not f_dir.is_empty():
		var dir_kr := {"NORMAL": "표준작업", "OVERTIME": "연장교대", "REST": "구호휴식"}
		parts.append("🔒작업:%s(%d일)" % [str(dir_kr.get(f_dir, f_dir)), lock_days])
	var f_tax: String = str(opt.get("force_tax_policy", "")).strip_edges().to_upper()
	if not f_tax.is_empty():
		var tax_kr := {"LOW": "저세율", "NORMAL": "표준세율", "HIGH": "중과세"}
		parts.append("🔒세율:%s(%d일)" % [str(tax_kr.get(f_tax, f_tax)), lock_days])
	var f_rat: String = str(opt.get("force_ration_policy", "")).strip_edges().to_upper()
	if not f_rat.is_empty():
		var rat_kr := {"SPARSE": "절식", "NORMAL": "표준배급", "GENEROUS": "특식"}
		parts.append("🔒배급:%s(%d일)" % [str(rat_kr.get(f_rat, f_rat)), lock_days])
	if str(opt.get("forced_schedule", "")).strip_edges().to_upper() == "TOWN_LOCKDOWN":
		parts.append("🔒금일 출정 통제(영내 대기)")

	return " | ".join(parts) if not parts.is_empty() else "변동 없음"


func _build_option_c_button() -> void:
	if option_c_button != null:
		return
	var choice_hbox := option_b_button.get_parent()
	if choice_hbox == null:
		return
	option_c_button = Button.new()
	option_c_button.name = "OptionCButton"
	option_c_button.custom_minimum_size = Vector2(0, 72)
	option_c_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	option_c_button.add_theme_font_size_override("font_size", 15)
	option_c_button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	option_c_button.text = "선택지 C"
	option_c_button.visible = false
	AssetManager.style_cta_button(option_c_button, "emerald", 8)
	choice_hbox.add_child(option_c_button)


func _format_deltas(deltas: Dictionary) -> String:
	var parts: PackedStringArray = []
	for key in deltas:
		if str(key) == "unrest":
			continue
		var val: int = int(deltas[key])
		if val == 0:
			continue
		var label: String = RESOURCE_LABELS.get(key, key)
		var sign_str: String = "+" if val > 0 else ""
		parts.append("%s %s%d" % [label, sign_str, val])
	return ", ".join(parts) if not parts.is_empty() else "변동 없음"
