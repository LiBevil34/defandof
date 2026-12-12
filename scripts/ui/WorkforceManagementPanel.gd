class_name WorkforceManagementPanel
extends PanelContainer
## 프로스트펑크 스타일 영지 인력 · 주거 · 작업 명령 · 세율/배급 관리 공용 패널
## ManagementScene(내정) 및 TownPhaseScene(마을 관리) 양쪽에서 동일 UI·로직으로 공유됩니다.

const JOB_DEFS: Array[Dictionary] = [
	{
		"key": "farmers",
		"title": "농장 (농민)",
		"effect_desc": "1명당 일반 식량 +2.8 (농장 Lv당 기초 +2 · +12%, 최대 Lv.8)",
	},
	{
		"key": "gatherers",
		"title": "벌목·채석장 (채집공)",
		"effect_desc": "1명당 목재 +1.15, 석재 +0.95 (제재소 Lv당 기초 +1 · +12%, 최대 Lv.8)",
	},
	{
		"key": "artisans",
		"title": "공방·시장 (장인)",
		"effect_desc": "1명당 자재 +1.4, 상업세 +5G (제재소 Lv당 공방 +6%)",
	},
	{
		"key": "guards",
		"title": "성벽 치안대 (수비병)",
		"effect_desc": "야간 정산 인원 기준 다음 날 성벽 포탑 피해 +3%/명(최대 +15%) · 반란 억제(최대 -1.4)",
	},
]

const DIRECTIVE_OPTIONS: Array[Array] = [
	["NORMAL", "표준 작업", "생산 100%, 패널티 없음"],
	["OVERTIME", "비상 연장 교대", "모든 작업장 생산 +30% / 야간 사기 -6 · 다음 날 파티 시작 피로 +8"],
	["REST", "구호 및 휴식", "생산 -30% / 야간 사기 +5"],
]

const TAX_OPTIONS: Array[Array] = [
	["LOW", "저세율", "세수 -30%, 매일 사기 +3"],
	["NORMAL", "표준 세율", "기본 세수 100%"],
	["HIGH", "중과세", "세수 +35%, 작업장 생산 -10% · 매일 사기 -4 · 반란 위험 +1.2"],
]

const RATION_OPTIONS: Array[Array] = [
	["SPARSE", "절식", "인당 일반 식량 0.85 소비, 매일 사기 -3 · 반란 위험 +0.5"],
	["NORMAL", "표준 배급", "인당 일반 식량 1.20 소비"],
	["GENEROUS", "특식", "인당 일반 식량 1.65 소비, 매일 사기 +3"],
]

var _housing_label: Label = null
var _overcrowd_warn_label: Label = null
var _housing_upgrade_button: Button = null
var _idle_label: Label = null
var _job_rows: Dictionary = {} # job_key -> {"count": Label, "yield": Label, "minus": Button, "plus": Button}
var _directive_buttons: Dictionary = {} # key -> Button
var _tax_buttons: Dictionary = {} # key -> Button
var _ration_buttons: Dictionary = {} # key -> Button
var _fine_feast_button: Button = null
var _fine_sub_check: CheckBox = null
var _preview_label: Label = null
var _feedback_label: Label = null


func _ready() -> void:
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	custom_minimum_size = Vector2(0, 490)
	add_theme_stylebox_override(
		"panel",
		AssetManager.make_panel_style(Color(0.10, 0.12, 0.18, 0.96), Color(0.58, 0.72, 0.92, 0.55), 8, 2, 0)
	)
	_build_ui()
	GlobalData.facilities_changed.connect(_on_state_changed)
	GlobalData.resources_changed.connect(_on_state_changed)
	GlobalData.morale_changed.connect(_on_state_changed)
	GlobalData.game_reset.connect(_on_state_changed)
	TimeManager.season_changed.connect(_on_state_changed)
	refresh_ui()


func _on_state_changed(_a = null, _b = null) -> void:
	if is_node_ready():
		refresh_ui()


func _build_ui() -> void:
	GlobalData.clear_children(self)
	_job_rows.clear()

	var margin := MarginContainer.new()
	margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	margin.size_flags_vertical = Control.SIZE_EXPAND_FILL
	margin.add_theme_constant_override("margin_left", 16)
	margin.add_theme_constant_override("margin_top", 16)
	margin.add_theme_constant_override("margin_right", 16)
	margin.add_theme_constant_override("margin_bottom", 16)
	add_child(margin)

	var root_vbox := VBoxContainer.new()
	root_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root_vbox.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_vbox.custom_minimum_size = Vector2(0, 456)
	root_vbox.add_theme_constant_override("separation", 8)
	margin.add_child(root_vbox)

	var title := Label.new()
	title.text = "영지 인력 & 작업 지시 패널"
	title.custom_minimum_size = Vector2(0, 24)
	title.add_theme_font_size_override("font_size", 16)
	title.modulate = Color(0.95, 0.88, 0.62)
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	root_vbox.add_child(title)

	# 1) 주거 현황 & 설비 증축
	var housing_row := HBoxContainer.new()
	housing_row.custom_minimum_size = Vector2(0, 48)
	housing_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	housing_row.add_theme_constant_override("separation", 10)
	root_vbox.add_child(housing_row)

	var h_info_vb := VBoxContainer.new()
	h_info_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h_info_vb.add_theme_constant_override("separation", 2)
	housing_row.add_child(h_info_vb)

	_housing_label = Label.new()
	_housing_label.add_theme_font_size_override("font_size", 14)
	_housing_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	h_info_vb.add_child(_housing_label)

	_overcrowd_warn_label = Label.new()
	_overcrowd_warn_label.add_theme_font_size_override("font_size", 12)
	_overcrowd_warn_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	h_info_vb.add_child(_overcrowd_warn_label)

	_housing_upgrade_button = Button.new()
	_housing_upgrade_button.custom_minimum_size = Vector2(215, 46)
	_housing_upgrade_button.add_theme_font_size_override("font_size", 12)
	AssetManager.style_cta_button(_housing_upgrade_button, "gold", 6)
	_housing_upgrade_button.pressed.connect(_on_upgrade_housing_pressed)
	housing_row.add_child(_housing_upgrade_button)

	root_vbox.add_child(HSeparator.new())

	# 2) 4대 작업장 인원 배치 + 유휴 시민
	var jobs_hdr := HBoxContainer.new()
	jobs_hdr.custom_minimum_size = Vector2(0, 24)
	jobs_hdr.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	jobs_hdr.add_theme_constant_override("separation", 8)
	root_vbox.add_child(jobs_hdr)

	var jobs_title := Label.new()
	jobs_title.text = "작업장 인원 배치 (Shift+클릭: ±5명)"
	jobs_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	jobs_title.add_theme_font_size_override("font_size", 14)
	jobs_title.modulate = Color(0.78, 0.90, 1.0)
	jobs_hdr.add_child(jobs_title)

	_idle_label = Label.new()
	_idle_label.add_theme_font_size_override("font_size", 13)
	_idle_label.modulate = Color(0.92, 0.92, 0.72)
	jobs_hdr.add_child(_idle_label)

	var jobs_vbox := VBoxContainer.new()
	jobs_vbox.name = "JobRowsVBox"
	jobs_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	jobs_vbox.custom_minimum_size = Vector2(0, 148)
	jobs_vbox.add_theme_constant_override("separation", 6)
	root_vbox.add_child(jobs_vbox)

	for jdef in JOB_DEFS:
		var jkey: String = str(jdef["key"])
		var row := HBoxContainer.new()
		row.custom_minimum_size = Vector2(0, 32)
		row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_theme_constant_override("separation", 8)
		jobs_vbox.add_child(row)

		var name_lbl := Label.new()
		name_lbl.text = str(jdef["title"])
		name_lbl.tooltip_text = "%s — %s" % [str(jdef["title"]), str(jdef["effect_desc"])]
		name_lbl.mouse_filter = Control.MOUSE_FILTER_PASS
		name_lbl.custom_minimum_size = Vector2(150, 28)
		name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		name_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		name_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		name_lbl.add_theme_font_size_override("font_size", 13)
		row.add_child(name_lbl)

		var minus_btn := Button.new()
		minus_btn.custom_minimum_size = Vector2(30, 28)
		minus_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		minus_btn.text = "-"
		minus_btn.tooltip_text = "클릭: -1명  |  Shift+클릭: -5명"
		minus_btn.pressed.connect(_on_adjust_job_pressed.bind(jkey, -1))
		row.add_child(minus_btn)

		var cnt_lbl := Label.new()
		cnt_lbl.custom_minimum_size = Vector2(40, 28)
		cnt_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cnt_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		cnt_lbl.add_theme_font_size_override("font_size", 13)
		row.add_child(cnt_lbl)

		var plus_btn := Button.new()
		plus_btn.custom_minimum_size = Vector2(30, 28)
		plus_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		plus_btn.text = "+"
		plus_btn.tooltip_text = "클릭: +1명  |  Shift+클릭: +5명"
		plus_btn.pressed.connect(_on_adjust_job_pressed.bind(jkey, 1))
		row.add_child(plus_btn)

		var yield_lbl := Label.new()
		yield_lbl.custom_minimum_size = Vector2(148, 28)
		yield_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		yield_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		yield_lbl.add_theme_font_size_override("font_size", 12)
		yield_lbl.modulate = Color(0.75, 0.95, 0.78)
		row.add_child(yield_lbl)

		_job_rows[jkey] = {
			"count": cnt_lbl,
			"yield": yield_lbl,
			"minus": minus_btn,
			"plus": plus_btn,
		}

	root_vbox.add_child(HSeparator.new())

	# 3) 작업 강도 명령 토글
	_add_toggle_group(root_vbox, "작업 강도 명령", DIRECTIVE_OPTIONS, _directive_buttons, _on_directive_pressed)

	# 4) 세율 & 식량 배급 방침 토글
	_add_toggle_group(root_vbox, "세율 방침", TAX_OPTIONS, _tax_buttons, _on_tax_pressed)
	_add_toggle_group(root_vbox, "식량 배급", RATION_OPTIONS, _ration_buttons, _on_ration_pressed)

	# 5) 고급 식량 특식 배급(연회) & 기근 대체 안전장치 (1280x720 폭 초과 방지를 위해 수직 분리)
	var feast_vbox := VBoxContainer.new()
	feast_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	feast_vbox.add_theme_constant_override("separation", 4)
	root_vbox.add_child(feast_vbox)

	_fine_feast_button = Button.new()
	_fine_feast_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_fine_feast_button.custom_minimum_size = Vector2(0, 36)
	_fine_feast_button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_fine_feast_button.add_theme_font_size_override("font_size", 12)
	AssetManager.style_cta_button(_fine_feast_button, "gold", 6)
	_fine_feast_button.pressed.connect(_on_fine_feast_pressed)
	feast_vbox.add_child(_fine_feast_button)

	_fine_sub_check = CheckBox.new()
	_fine_sub_check.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_fine_sub_check.text = "기근 시 고급 식량 자동 대체 (1개 = 일반 식량 %d 환산)" % GlobalData.FINE_FOOD_SUBSTITUTE_RATIO
	_fine_sub_check.tooltip_text = "야간 정산 시 일반 식량이 부족하면 고급 식량(1개=일반 식량 %d 환산)을 자동 대체 소비하여 기근 페널티를 방어합니다." % GlobalData.FINE_FOOD_SUBSTITUTE_RATIO
	_fine_sub_check.add_theme_font_size_override("font_size", 12)
	_fine_sub_check.toggled.connect(_on_fine_sub_toggled)
	feast_vbox.add_child(_fine_sub_check)

	root_vbox.add_child(HSeparator.new())

	_preview_label = Label.new()
	_preview_label.add_theme_font_size_override("font_size", 12)
	_preview_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_preview_label.mouse_filter = Control.MOUSE_FILTER_PASS
	_preview_label.modulate = Color(0.84, 0.90, 0.98)
	root_vbox.add_child(_preview_label)

	_feedback_label = Label.new()
	_feedback_label.add_theme_font_size_override("font_size", 12)
	_feedback_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_feedback_label.text = ""
	root_vbox.add_child(_feedback_label)


func _add_toggle_group(
	parent_vb: VBoxContainer,
	group_title: String,
	options: Array[Array],
	target_dict: Dictionary,
	cb: Callable
) -> void:
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 6)
	parent_vb.add_child(hb)

	var lbl := Label.new()
	lbl.custom_minimum_size = Vector2(96, 0)
	lbl.text = group_title
	lbl.add_theme_font_size_override("font_size", 13)
	lbl.modulate = Color(0.85, 0.90, 1.0)
	hb.add_child(lbl)

	target_dict.clear()
	for opt in options:
		var opt_key: String = str(opt[0])
		var opt_label: String = str(opt[1])
		var opt_tip: String = str(opt[2])
		var btn := Button.new()
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.custom_minimum_size = Vector2(0, 30)
		btn.toggle_mode = true
		btn.text = opt_label
		btn.tooltip_text = opt_tip
		btn.add_theme_font_size_override("font_size", 12)
		btn.pressed.connect(cb.bind(opt_key))
		hb.add_child(btn)
		target_dict[opt_key] = btn


func _on_upgrade_housing_pressed() -> void:
	var res: Dictionary = GlobalData.try_upgrade_housing()
	if not bool(res.get("ok", false)):
		_set_feedback(str(res.get("reason", "주거 설비 증축 실패")), false)
		return
	_set_feedback(
		"주거 설비 Lv.%d 증축 완료! 수용 한도 %d명 (+6)" % [int(res["level"]), int(res["max_population"])],
		true
	)
	refresh_ui()


func _on_adjust_job_pressed(job_key: String, delta: int) -> void:
	var step: int = 5 if Input.is_key_pressed(KEY_SHIFT) else 1
	var moved: int = 0
	for _i in range(step):
		if GlobalData.adjust_pop_job(job_key, delta):
			moved += 1
		else:
			break
	if moved > 0:
		_feedback_label.text = ""


func _on_directive_pressed(key: String) -> void:
	GlobalData.set_work_directive(key)
	_feedback_label.text = ""


func _on_tax_pressed(key: String) -> void:
	GlobalData.set_tax_policy(key)
	_feedback_label.text = ""


func _on_ration_pressed(key: String) -> void:
	GlobalData.set_ration_policy(key)
	_feedback_label.text = ""


func _on_fine_feast_pressed() -> void:
	var res: Dictionary = GlobalData.hold_fine_food_feast()
	if not bool(res.get("ok", false)):
		_set_feedback(str(res.get("reason", "고급 식량 특식 배급 실패")), false)
		return
	_set_feedback("★ " + str(res.get("message", "고급 식량 특식 배급 완료!")), true)
	refresh_ui()


func _on_fine_sub_toggled(toggled_on: bool) -> void:
	GlobalData.set_auto_substitute_fine_food(toggled_on)
	_set_feedback(
		"기근 시 고급 식량 자동 대체 안전장치: %s" % ("활성화 (1개=식량 %d)" % GlobalData.FINE_FOOD_SUBSTITUTE_RATIO if toggled_on else "비활성화"),
		true
	)


func _set_feedback(msg: String, is_ok: bool) -> void:
	if _feedback_label == null:
		return
	_feedback_label.text = msg
	_feedback_label.modulate = Color(0.55, 0.95, 0.65) if is_ok else Color(1.0, 0.50, 0.45)


func _sync_toggle_buttons(btn_dict: Dictionary, active_key: String, locked: bool = false, lock_days: int = 0) -> void:
	for k in btn_dict:
		var btn: Button = btn_dict[k] as Button
		if btn == null:
			continue
		var on: bool = (str(k) == active_key)
		btn.button_pressed = on
		btn.disabled = (locked and not on)
		var base_txt: String = btn.text.split(" 🔒")[0]
		btn.text = "%s 🔒(%d일)" % [base_txt, lock_days] if (locked and on and lock_days > 0) else base_txt
		AssetManager.style_cta_button(btn, "gold" if on else "slate", 6)


func refresh_ui() -> void:
	var s: Dictionary = GlobalData.calculate_daily_territory_summary()
	var pop: int = int(s["population"])
	var cap: int = int(s["max_population"])
	var over: int = int(s["overcrowding"])
	var idle: int = int(s["idle"])

	_housing_label.mouse_filter = Control.MOUSE_FILTER_PASS
	_housing_label.text = "인구 %d/%d  ·  주거 Lv.%d" % [pop, cap, GlobalData.housing_level]
	_housing_label.tooltip_text = "성내 인구 %d명 / 최대 수용 %d명 (초과 %d명)" % [pop, cap, over]
	if over > 0:
		_overcrowd_warn_label.text = "⚠ 노숙 초과 %d명 (매일 사기 -%d)" % [over, over * 2]
		_overcrowd_warn_label.modulate = Color(1.0, 0.46, 0.40)
	else:
		_overcrowd_warn_label.text = "주거 여유 %d석" % maxi(0, cap - pop)
		_overcrowd_warn_label.modulate = Color(0.65, 0.90, 0.72)

	var h_cost: Dictionary = GlobalData.get_housing_upgrade_cost()
	_housing_upgrade_button.text = "주거 설비 증축 (+6)\n목재 %d · 석재 %d · 골드 %d" % [
		int(h_cost.get("wood", 0)),
		int(h_cost.get("stone", 0)),
		int(h_cost.get("gold", 0)),
	]
	_housing_upgrade_button.disabled = not GlobalData.can_afford(h_cost)

	_idle_label.text = "유휴 시민: %d명 (인두세 +%dG)" % [idle, int(s["idle_gold"])]

	var farm_pct: int = roundi((float(s.get("farm_mult", 1.0)) - 1.0) * 100.0)
	var mill_pct: int = roundi((float(s.get("mill_mult", 1.0)) - 1.0) * 100.0)
	var f_tag: String = " (+%d%%)" % farm_pct if farm_pct > 0 else ""
	var m_tag: String = " (+%d%%)" % mill_pct if mill_pct > 0 else ""
	var yield_texts: Dictionary = {
		"farmers": "일반 식량 +%d%s" % [int(s["food_prod"]), f_tag],
		"gatherers": "목재 +%d · 석재 +%d%s" % [int(s["wood_prod"]), int(s["stone_prod"]), m_tag],
		"artisans": "자재 +%d · 상업세 +%dG" % [int(s["mat_prod"]), int(s["artisan_gold"])],
		"guards": "포탑 +%d%%(적용) · 내일 +%d%%" % [int(s["guard_tower_bonus_pct"]), int(s.get("next_guard_tower_bonus_pct", 0))],
	}
	for jkey in _job_rows:
		var row_info: Dictionary = _job_rows[jkey]
		var cnt: int = int(s.get(jkey, 0))
		(row_info["count"] as Label).text = "%d명" % cnt
		(row_info["yield"] as Label).text = str(yield_texts.get(jkey, ""))
		(row_info["minus"] as Button).disabled = (cnt <= 0)
		(row_info["plus"] as Button).disabled = (idle <= 0)

	_sync_toggle_buttons(_directive_buttons, str(s["work_directive"]), GlobalData.is_directive_locked(), GlobalData.forced_directive_days)
	_sync_toggle_buttons(_tax_buttons, str(s["tax_policy"]), GlobalData.is_tax_locked(), GlobalData.forced_tax_days)
	_sync_toggle_buttons(_ration_buttons, str(s["ration_policy"]), GlobalData.is_ration_locked(), GlobalData.forced_ration_days)

	if _fine_feast_button != null:
		var feast_chk: Dictionary = GlobalData.can_hold_fine_food_feast()
		var f_cost: int = int(feast_chk.get("cost", 1))
		var cur_fine: int = GlobalData.get_resource("fine_food")
		var done_today: bool = (GlobalData.last_feast_day == GlobalData.current_day)
		if done_today:
			_fine_feast_button.text = "✓ 금일 고급 식량 특식 연회 완료 (보유: %d개)" % cur_fine
		else:
			_fine_feast_button.text = "고급 식량 특식 배급(연회) [소모 %d / 보유 %d] → 사기 +%d · 반란위험 %.1f" % [
				f_cost,
				cur_fine,
				GlobalData.FINE_FOOD_FEAST_MORALE_GAIN,
				GlobalData.FINE_FOOD_FEAST_UNREST_DELTA,
			]
		_fine_feast_button.disabled = not bool(feast_chk.get("ok", false))
		_fine_feast_button.tooltip_text = str(feast_chk.get("reason", "인구 규모 비례 1~3개 소모 (≤12명:1개, ≤22명:2개, 23명+:3개)"))
	if _fine_sub_check != null:
		_fine_sub_check.set_pressed_no_signal(GlobalData.auto_substitute_fine_food)

	var net_food: int = int(s["food_prod"]) - int(s["food_upkeep"])
	var t_mult: float = float(s.get("territory_mult", 1.0))
	var upkeep_gold: int = int(s.get("hero_upkeep_gold", 0))
	var gold_str: String = "세수 +%dG(급여-%dG)" % [int(s["tax_gold"]), upkeep_gold] if upkeep_gold > 0 else "세수 +%dG" % int(s["tax_gold"])
	var mod_tag: String = ""
	if GlobalData.is_unity_buff_active() and t_mult >= 1.05:
		mod_tag += "  |  ★결속+10%"
	elif t_mult < 0.999:
		mod_tag += "  |  ⚠생산%.0f%%" % (t_mult * 100.0)
	if str(s.get("tax_policy", "NORMAL")) == "HIGH":
		mod_tag += "  |  ⚠중과세 생산-10%"
	_preview_label.text = "예상 정산(%s): 식량 %+d  |  %s  |  사기 %+d  |  반란 %+.1f%s" % [
		TimeManager.get_season_name(),
		net_food,
		gold_str,
		int(s["morale_delta"]),
		float(s["unrest_delta"]),
		mod_tag,
	]
	_preview_label.tooltip_text = GlobalData.build_territory_detail_text()
