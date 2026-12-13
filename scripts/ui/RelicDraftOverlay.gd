class_name RelicDraftOverlay
extends CanvasLayer
## 보스·중간보스·대형야영지 어디서든 재사용하는 공용 유물 3택 1 드래프트 모달
## - 현재 모드(mode_scope)와 미보유 여부 필터링을 거친 후보 1~3종을 제시
## - 유물 선택 또는 [건너뛰기 (+골드 보상)] 지원, 카드 우클릭·더블클릭·[ⓘ] 시 공용 상세 팝업 표시

signal draft_resolved(selected_relic_id: String, skipped: bool, skip_gold: int)

var _backdrop: ColorRect = null
var _modal_panel: PanelContainer = null
var _title_label: Label = null
var _subtitle_label: Label = null
var _cards_hbox: HBoxContainer = null
var _skip_btn: Button = null
var _source_tag: String = ""
var _skip_gold: int = 35
var _on_finished_cb: Callable = Callable()


func _ready() -> void:
	layer = 92
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_ui()
	visible = false


func _build_ui() -> void:
	_backdrop = ColorRect.new()
	_backdrop.name = "RelicDraftBackdrop"
	_backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	_backdrop.color = Color(0.02, 0.03, 0.06, 0.82)
	_backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_backdrop)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_PASS
	_backdrop.add_child(center)

	_modal_panel = PanelContainer.new()
	_modal_panel.name = "RelicDraftPanel"
	_modal_panel.custom_minimum_size = Vector2(960, 500)
	_modal_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	_modal_panel.add_theme_stylebox_override(
		"panel",
		AssetManager.make_panel_style(Color(0.07, 0.09, 0.15, 0.98), AssetManager.COL_BORDER_GOLD, 12, 2, 0)
	)
	center.add_child(_modal_panel)

	var margin := MarginContainer.new()
	margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	margin.size_flags_vertical = Control.SIZE_EXPAND_FILL
	margin.add_theme_constant_override("margin_left", 22)
	margin.add_theme_constant_override("margin_top", 18)
	margin.add_theme_constant_override("margin_right", 22)
	margin.add_theme_constant_override("margin_bottom", 18)
	_modal_panel.add_child(margin)

	var root_vb := VBoxContainer.new()
	root_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root_vb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_vb.add_theme_constant_override("separation", 12)
	margin.add_child(root_vb)

	_title_label = Label.new()
	_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_title_label.add_theme_font_size_override("font_size", 22)
	_title_label.modulate = AssetManager.COL_TEXT_GOLD
	root_vb.add_child(_title_label)

	_subtitle_label = Label.new()
	_subtitle_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_subtitle_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_subtitle_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_subtitle_label.add_theme_font_size_override("font_size", 13)
	_subtitle_label.modulate = Color(0.78, 0.86, 0.96)
	root_vb.add_child(_subtitle_label)

	root_vb.add_child(HSeparator.new())

	var scroll := ScrollContainer.new()
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = false
	root_vb.add_child(scroll)

	_cards_hbox = HBoxContainer.new()
	_cards_hbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_cards_hbox.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_cards_hbox.add_theme_constant_override("separation", 14)
	_cards_hbox.alignment = BoxContainer.ALIGNMENT_CENTER
	scroll.add_child(_cards_hbox)

	root_vb.add_child(HSeparator.new())

	var footer_hb := HBoxContainer.new()
	footer_hb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	footer_hb.add_theme_constant_override("separation", 12)
	root_vb.add_child(footer_hb)

	var hint_lbl := Label.new()
	hint_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hint_lbl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hint_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint_lbl.add_theme_font_size_override("font_size", 12)
	hint_lbl.modulate = Color(0.68, 0.74, 0.84)
	hint_lbl.text = "유물 카드 우클릭·더블클릭 또는 [ⓘ] 버튼으로 상세 효과 확인 가능"
	footer_hb.add_child(hint_lbl)

	_skip_btn = Button.new()
	_skip_btn.custom_minimum_size = Vector2(220, 40)
	_skip_btn.text = "건너뛰기 (+35G)"
	AssetManager.style_cta_button(_skip_btn, "slate", 7)
	_skip_btn.pressed.connect(_on_skip_pressed)
	footer_hb.add_child(_skip_btn)


func open_draft(
	candidates: Array[Dictionary],
	source_tag: String,
	skip_gold: int = 35,
	on_finished: Callable = Callable()
) -> void:
	if _modal_panel == null:
		_build_ui()

	_source_tag = source_tag
	_skip_gold = maxi(10, skip_gold)
	_on_finished_cb = on_finished

	var vp_size: Vector2 = get_viewport().get_visible_rect().size if get_viewport() != null else Vector2(1280, 720)
	var target_w: float = clampf(vp_size.x * 0.82, 860.0, 1080.0)
	var target_h: float = clampf(vp_size.y * 0.76, 480.0, 590.0)
	_modal_panel.custom_minimum_size = Vector2(target_w, target_h)

	var src_label: String = _format_source_tag_korean(source_tag)
	_title_label.text = "★ 유물 선택 — %s" % src_label
	_subtitle_label.text = "이번 런 동안 영구 적용되는 유물 1종을 선택하세요. (선택하지 않고 골드 보상으로 대체 가능)"
	_skip_btn.text = "건너뛰기 (+%dG 보상)" % _skip_gold

	GlobalData.clear_children(_cards_hbox)
	if candidates.is_empty():
		var empty_lbl := Label.new()
		empty_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		empty_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		empty_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		empty_lbl.text = "획득 가능한 신규 유물이 모두 소진되었습니다. 아래 건너뛰기 버튼으로 골드 보상을 수령하세요."
		_cards_hbox.add_child(empty_lbl)
	else:
		for relic in candidates:
			_cards_hbox.add_child(_create_relic_card(relic))

	visible = true


func _create_relic_card(relic: Dictionary) -> PanelContainer:
	var rid: String = str(relic.get("id", ""))
	var rarity: String = str(relic.get("rarity", "COMMON"))
	var r_col: Color = DataManager.get_relic_rarity_color(rarity)
	var cat_lbl: String = DataManager.get_relic_category_label(str(relic.get("category", "DEFENSE")))

	var card := PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	card.custom_minimum_size = Vector2(240, 310)
	card.add_theme_stylebox_override(
		"panel",
		AssetManager.make_panel_style(Color(0.10, 0.13, 0.21, 0.96), r_col, 10, 2, 0)
	)

	var mg := MarginContainer.new()
	mg.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mg.size_flags_vertical = Control.SIZE_EXPAND_FILL
	mg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mg.add_theme_constant_override("margin_left", 14)
	mg.add_theme_constant_override("margin_top", 12)
	mg.add_theme_constant_override("margin_right", 14)
	mg.add_theme_constant_override("margin_bottom", 12)
	card.add_child(mg)

	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_theme_constant_override("separation", 8)
	mg.add_child(vb)

	# 상단 배지 + [ⓘ]
	var top_hb := HBoxContainer.new()
	top_hb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_hb.add_theme_constant_override("separation", 6)
	vb.add_child(top_hb)

	var badge_lbl := Label.new()
	badge_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	badge_lbl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	badge_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	badge_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	badge_lbl.add_theme_font_size_override("font_size", 12)
	badge_lbl.modulate = r_col.lightened(0.25)
	badge_lbl.text = "[%s] %s" % [rarity, cat_lbl.split(" ")[0]]
	top_hb.add_child(badge_lbl)

	var inspect_cb := func() -> void:
		GlobalData.show_relic_detail_popup(relic, {"source": _source_tag})
	top_hb.add_child(GlobalData.create_inspect_icon_button(inspect_cb))

	# 아이콘
	var icon_box := CenterContainer.new()
	icon_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(icon_box)

	var icon_frame := PanelContainer.new()
	icon_frame.custom_minimum_size = Vector2(64, 64)
	icon_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon_frame.add_theme_stylebox_override(
		"panel",
		AssetManager.make_panel_style(Color(r_col.r * 0.18, r_col.g * 0.18, r_col.b * 0.18, 0.92), r_col, 10, 2, 6)
	)
	icon_box.add_child(icon_frame)

	var icon_tr := TextureRect.new()
	icon_tr.custom_minimum_size = Vector2(48, 48)
	icon_tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon_tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon_tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon_tr.texture = AssetManager.get_relic_icon(relic)
	icon_tr.modulate = Color.WHITE if not str(relic.get("icon_path", "")).strip_edges().is_empty() else r_col.lightened(0.25)
	icon_frame.add_child(icon_tr)

	# 이름
	var name_lbl := Label.new()
	name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	name_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	name_lbl.add_theme_font_size_override("font_size", 16)
	name_lbl.modulate = Color(0.98, 0.95, 0.86)
	name_lbl.text = str(relic.get("name", rid))
	vb.add_child(name_lbl)

	# 핵심 효과 요약
	var eff_panel := PanelContainer.new()
	eff_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	eff_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	eff_panel.add_theme_stylebox_override(
		"panel",
		AssetManager.make_panel_style(Color(0.06, 0.08, 0.14, 0.92), r_col.darkened(0.3), 6, 1, 8)
	)
	vb.add_child(eff_panel)

	var eff_lbl := Label.new()
	eff_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	eff_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	eff_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	eff_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	eff_lbl.add_theme_font_size_override("font_size", 13)
	eff_lbl.modulate = Color(0.62, 0.96, 0.72)
	eff_lbl.text = DataManager.format_relic_effects_summary(relic, 1, "\n")
	eff_panel.add_child(eff_lbl)

	# 간략 설명
	var desc_lbl := Label.new()
	desc_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	desc_lbl.size_flags_vertical = Control.SIZE_EXPAND_FILL
	desc_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc_lbl.add_theme_font_size_override("font_size", 12)
	desc_lbl.modulate = Color(0.76, 0.82, 0.92)
	desc_lbl.text = str(relic.get("description", ""))
	vb.add_child(desc_lbl)

	var choose_btn := Button.new()
	choose_btn.custom_minimum_size = Vector2(0, 40)
	choose_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	choose_btn.text = "이 유물 선택"
	AssetManager.style_cta_button(choose_btn, "gold" if rarity == "LEGENDARY" else ("emerald" if rarity == "EPIC" else "azure"), 7)
	choose_btn.pressed.connect(_on_relic_chosen.bind(rid))
	vb.add_child(choose_btn)

	GlobalData.bind_inspect_interaction(card, inspect_cb)
	return card


func _on_relic_chosen(relic_id: String) -> void:
	visible = false
	GlobalData.add_relic(relic_id, _source_tag)
	var cb: Callable = _on_finished_cb
	_on_finished_cb = Callable()
	draft_resolved.emit(relic_id, false, 0)
	if cb.is_valid():
		cb.call({"id": relic_id, "skipped": false, "skip_gold": 0})


func _on_skip_pressed() -> void:
	visible = false
	GlobalData.add_resource("gold", _skip_gold)
	var cb: Callable = _on_finished_cb
	_on_finished_cb = Callable()
	draft_resolved.emit("", true, _skip_gold)
	if cb.is_valid():
		cb.call({"id": "", "skipped": true, "skip_gold": _skip_gold})


func _format_source_tag_korean(tag: String) -> String:
	match tag.strip_edges().to_lower():
		"defense_boss":
			return "월말 공성 보스 격파 보상"
		"miniboss", "mini_dungeon", "mini_dungeon_boss":
			return "중간보스 / 미니던전 정복 보상"
		"large_camp", "camp":
			return "대형 야영지 발굴 유물"
		"sector_clear":
			return "거대 지도 구획 점령 보상"
		"debug":
			return "테스트 유물 드래프트"
		_:
			return "특수 전리품 유물" if tag.strip_edges().is_empty() else tag
