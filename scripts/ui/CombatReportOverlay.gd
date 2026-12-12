class_name CombatReportOverlay
extends CanvasLayer
## 방어전(DefenseScene) 및 향후 오펜스(OffenseScene)에서 공용 재사용하는 전투 결과 리포트 오버레이
## - 영웅별 총 피해량 · 치유량 · 받은 피해 · 처치 수를 가로 막대그래프 + 수치로 시각화
## - 종합 기여도 최상위 영웅에게 MVP 배지 자동 표시 (또는 stats 항목의 is_mvp 우선 반영)

var _backdrop: ColorRect = null
var _modal_panel: PanelContainer = null
var _title_label: Label = null
var _subtitle_label: Label = null
var _summary_label: Label = null
var _scroll: ScrollContainer = null
var _rows_vbox: VBoxContainer = null
var _close_btn: Button = null


func _ready() -> void:
	layer = 94
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_ui()
	visible = false


func _build_ui() -> void:
	_backdrop = ColorRect.new()
	_backdrop.name = "CombatReportBackdrop"
	_backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	_backdrop.color = Color(0.02, 0.03, 0.06, 0.82)
	_backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
	_backdrop.gui_input.connect(_on_backdrop_gui_input)
	add_child(_backdrop)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_PASS
	_backdrop.add_child(center)

	_modal_panel = PanelContainer.new()
	_modal_panel.name = "CombatReportPanel"
	_modal_panel.custom_minimum_size = Vector2(920, 540)
	_modal_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	_modal_panel.add_theme_stylebox_override(
		"panel",
		AssetManager.make_panel_style(Color(0.08, 0.10, 0.16, 0.98), AssetManager.COL_BORDER_GOLD, 10, 2, 0)
	)
	center.add_child(_modal_panel)

	var margin := MarginContainer.new()
	margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	margin.size_flags_vertical = Control.SIZE_EXPAND_FILL
	margin.add_theme_constant_override("margin_left", 20)
	margin.add_theme_constant_override("margin_top", 16)
	margin.add_theme_constant_override("margin_right", 20)
	margin.add_theme_constant_override("margin_bottom", 16)
	_modal_panel.add_child(margin)

	var root_vb := VBoxContainer.new()
	root_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root_vb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_vb.add_theme_constant_override("separation", 10)
	margin.add_child(root_vb)

	# 상단 헤더
	var hdr_hb := HBoxContainer.new()
	hdr_hb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr_hb.add_theme_constant_override("separation", 10)
	root_vb.add_child(hdr_hb)

	_title_label = Label.new()
	_title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_title_label.add_theme_font_size_override("font_size", 20)
	_title_label.modulate = AssetManager.COL_TEXT_GOLD
	hdr_hb.add_child(_title_label)

	var top_close := Button.new()
	top_close.custom_minimum_size = Vector2(34, 34)
	top_close.text = "✕"
	top_close.tooltip_text = "닫기 (ESC)"
	AssetManager.style_cta_button(top_close, "slate", 6)
	top_close.pressed.connect(close_report)
	hdr_hb.add_child(top_close)

	_subtitle_label = Label.new()
	_subtitle_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_subtitle_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_subtitle_label.add_theme_font_size_override("font_size", 13)
	_subtitle_label.modulate = Color(0.76, 0.86, 0.96)
	root_vb.add_child(_subtitle_label)

	_summary_label = Label.new()
	_summary_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_summary_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_summary_label.add_theme_font_size_override("font_size", 12)
	_summary_label.modulate = Color(0.86, 0.90, 0.72)
	root_vb.add_child(_summary_label)

	# 범례 행
	var legend_hb := HBoxContainer.new()
	legend_hb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	legend_hb.add_theme_constant_override("separation", 14)
	root_vb.add_child(legend_hb)
	for pair in [
		["■ 총 피해량", Color(0.96, 0.44, 0.34)],
		["■ 치유량", Color(0.32, 0.88, 0.56)],
		["■ 받은 피해", Color(0.42, 0.72, 0.98)],
		["★ 처치 수", Color(1.0, 0.84, 0.34)],
	]:
		var lg := Label.new()
		lg.add_theme_font_size_override("font_size", 12)
		lg.modulate = pair[1]
		lg.text = str(pair[0])
		legend_hb.add_child(lg)

	root_vb.add_child(HSeparator.new())

	_scroll = ScrollContainer.new()
	_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.follow_focus = false
	root_vb.add_child(_scroll)

	_rows_vbox = VBoxContainer.new()
	_rows_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_rows_vbox.add_theme_constant_override("separation", 8)
	_scroll.add_child(_rows_vbox)

	root_vb.add_child(HSeparator.new())

	var footer_hb := HBoxContainer.new()
	footer_hb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	footer_hb.add_theme_constant_override("separation", 12)
	root_vb.add_child(footer_hb)

	var hint_lbl := Label.new()
	hint_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hint_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint_lbl.add_theme_font_size_override("font_size", 12)
	hint_lbl.modulate = Color(0.64, 0.70, 0.80)
	hint_lbl.text = "어두운 배경 클릭 또는 ESC 키로 닫기"
	footer_hb.add_child(hint_lbl)

	_close_btn = Button.new()
	_close_btn.custom_minimum_size = Vector2(140, 38)
	_close_btn.text = "닫기"
	AssetManager.style_cta_button(_close_btn, "gold", 7)
	_close_btn.pressed.connect(close_report)
	footer_hb.add_child(_close_btn)


func open_report(stats_array: Array, title: String = "전투 결과 리포트", subtitle: String = "") -> void:
	if _modal_panel == null:
		_build_ui()

	var vp_size: Vector2 = get_viewport().get_visible_rect().size if get_viewport() != null else Vector2(1280, 720)
	var target_w: float = clampf(vp_size.x * 0.78, 840.0, 1020.0)
	var target_h: float = clampf(vp_size.y * 0.78, 480.0, 620.0)
	_modal_panel.custom_minimum_size = Vector2(target_w, target_h)

	_title_label.text = "📊 " + (title if not title.strip_edges().is_empty() else "전투 결과 리포트")
	_subtitle_label.visible = not subtitle.strip_edges().is_empty()
	_subtitle_label.text = subtitle

	var normalized: Array[Dictionary] = []
	var max_dmg: int = 1
	var max_heal: int = 1
	var max_taken: int = 1
	var total_dmg: int = 0
	var total_heal: int = 0
	var total_taken: int = 0
	var total_kills: int = 0
	var has_explicit_mvp: bool = false

	for raw in stats_array:
		if typeof(raw) != TYPE_DICTIONARY:
			continue
		var d: Dictionary = raw as Dictionary
		var dmg: int = maxi(0, int(d.get("damage_dealt", 0)))
		var heal: int = maxi(0, int(d.get("healing_done", 0)))
		var taken: int = maxi(0, int(d.get("damage_taken", 0)))
		var kills: int = maxi(0, int(d.get("kills", 0)))
		var score: float = float(dmg) + float(heal) * 1.25 + float(taken) * 0.55 + float(kills) * 45.0
		var explicit_mvp: bool = bool(d.get("is_mvp", false))
		if explicit_mvp:
			has_explicit_mvp = true
		normalized.append({
			"uid": int(d.get("uid", -1)),
			"name": str(d.get("name", "영웅")),
			"role_label": str(d.get("role_label", d.get("sub_class", d.get("class_group", "")))),
			"rarity": str(d.get("rarity", "N")),
			"damage_dealt": dmg,
			"healing_done": heal,
			"damage_taken": taken,
			"kills": kills,
			"score": score,
			"is_mvp": explicit_mvp,
		})
		max_dmg = maxi(max_dmg, dmg)
		max_heal = maxi(max_heal, heal)
		max_taken = maxi(max_taken, taken)
		total_dmg += dmg
		total_heal += heal
		total_taken += taken
		total_kills += kills

	normalized.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return float(a["score"]) > float(b["score"])
	)
	if not has_explicit_mvp and not normalized.is_empty():
		normalized[0]["is_mvp"] = true

	_summary_label.text = "참전 영웅 %d명  |  아군 총 피해량: %d  |  총 치유량: %d  |  총 받은 피해: %d  |  총 처치: %d" % [
		normalized.size(), total_dmg, total_heal, total_taken, total_kills
	]

	GlobalData.clear_children(_rows_vbox)
	if normalized.is_empty():
		var empty_lbl := Label.new()
		empty_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		empty_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		empty_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		empty_lbl.text = "기록된 영웅 전투 통계가 없습니다."
		_rows_vbox.add_child(empty_lbl)
	else:
		for entry in normalized:
			_rows_vbox.add_child(_create_hero_report_row(entry, max_dmg, max_heal, max_taken))

	_scroll.scroll_vertical = 0
	visible = true


func _create_hero_report_row(entry: Dictionary, max_dmg: int, max_heal: int, max_taken: int) -> PanelContainer:
	var is_mvp: bool = bool(entry.get("is_mvp", false))
	var border_col: Color = Color(1.0, 0.82, 0.28, 1.0) if is_mvp else Color(0.28, 0.34, 0.46, 0.9)
	var bg_col: Color = Color(0.14, 0.13, 0.10, 0.96) if is_mvp else Color(0.10, 0.12, 0.18, 0.95)

	var card := PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	card.add_theme_stylebox_override("panel", AssetManager.make_panel_style(bg_col, border_col, 8, 2 if is_mvp else 1, 0))

	var mg := MarginContainer.new()
	mg.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mg.add_theme_constant_override("margin_left", 12)
	mg.add_theme_constant_override("margin_top", 8)
	mg.add_theme_constant_override("margin_right", 12)
	mg.add_theme_constant_override("margin_bottom", 8)
	card.add_child(mg)

	var hb := HBoxContainer.new()
	hb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hb.add_theme_constant_override("separation", 12)
	mg.add_child(hb)

	# 좌측 영웅 정보 + MVP 배지 + 처치 수
	var left_vb := VBoxContainer.new()
	left_vb.custom_minimum_size = Vector2(200, 0)
	left_vb.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	left_vb.add_theme_constant_override("separation", 3)
	hb.add_child(left_vb)

	var name_hb := HBoxContainer.new()
	name_hb.add_theme_constant_override("separation", 6)
	left_vb.add_child(name_hb)

	if is_mvp:
		var mvp_lbl := Label.new()
		mvp_lbl.text = "★MVP"
		mvp_lbl.add_theme_font_size_override("font_size", 12)
		mvp_lbl.modulate = Color(1.0, 0.85, 0.25)
		name_hb.add_child(mvp_lbl)

	var name_lbl := Label.new()
	name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	name_lbl.add_theme_font_size_override("font_size", 14)
	name_lbl.modulate = DataManager.get_rarity_color(str(entry.get("rarity", "N"))).lightened(0.2)
	name_lbl.text = "[%s] %s" % [str(entry.get("rarity", "N")), str(entry.get("name", "영웅"))]
	name_hb.add_child(name_lbl)

	var sub_lbl := Label.new()
	sub_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sub_lbl.add_theme_font_size_override("font_size", 12)
	sub_lbl.modulate = Color(0.76, 0.84, 0.94)
	var role_s: String = str(entry.get("role_label", "")).strip_edges()
	var kills_v: int = int(entry.get("kills", 0))
	sub_lbl.text = "%s%s★ 처치 %d" % [role_s, "  ·  " if not role_s.is_empty() else "", kills_v]
	left_vb.add_child(sub_lbl)

	# 우측 3종 가로 막대그래프 (피해 / 치유 / 받은 피해)
	var bars_vb := VBoxContainer.new()
	bars_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bars_vb.add_theme_constant_override("separation", 4)
	hb.add_child(bars_vb)

	bars_vb.add_child(_make_stat_bar_row("피해량", int(entry["damage_dealt"]), max_dmg, Color(0.92, 0.36, 0.28, 1.0)))
	bars_vb.add_child(_make_stat_bar_row("치유량", int(entry["healing_done"]), max_heal, Color(0.24, 0.82, 0.50, 1.0)))
	bars_vb.add_child(_make_stat_bar_row("받은피해", int(entry["damage_taken"]), max_taken, Color(0.32, 0.64, 0.94, 1.0)))

	return card


func _make_stat_bar_row(label_text: String, val: int, max_val: int, bar_color: Color) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override("separation", 8)

	var lbl := Label.new()
	lbl.custom_minimum_size = Vector2(64, 0)
	lbl.add_theme_font_size_override("font_size", 11)
	lbl.modulate = bar_color.lightened(0.28)
	lbl.text = label_text
	row.add_child(lbl)

	var bar := ProgressBar.new()
	bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.custom_minimum_size = Vector2(0, 14)
	bar.min_value = 0.0
	bar.max_value = float(maxi(1, max_val))
	bar.value = float(val)
	bar.show_percentage = false
	bar.add_theme_stylebox_override("background", AssetManager.make_panel_style(Color(0.05, 0.07, 0.11, 0.95), Color(0.22, 0.26, 0.34, 0.7), 4, 1, 0))
	bar.add_theme_stylebox_override("fill", AssetManager.make_panel_style(bar_color, bar_color.lightened(0.2), 4, 0, 0))
	row.add_child(bar)

	var val_lbl := Label.new()
	val_lbl.custom_minimum_size = Vector2(72, 0)
	val_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	val_lbl.add_theme_font_size_override("font_size", 12)
	val_lbl.modulate = Color(0.95, 0.96, 0.98) if val > 0 else Color(0.50, 0.54, 0.62)
	val_lbl.text = "%d" % val
	row.add_child(val_lbl)

	return row


func close_report() -> void:
	visible = false


func _on_backdrop_gui_input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventMouseButton and event.pressed and (event.button_index == MOUSE_BUTTON_LEFT or event.button_index == MOUSE_BUTTON_RIGHT):
		if _modal_panel != null and not _modal_panel.get_global_rect().has_point(event.global_position):
			close_report()
			get_viewport().set_input_as_handled()


func _input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		close_report()
		get_viewport().set_input_as_handled()
