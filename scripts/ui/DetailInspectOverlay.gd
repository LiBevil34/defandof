class_name DetailInspectOverlay
extends CanvasLayer
## 영웅·장비·아이템·스킬·건물 등 모든 콘텐츠 카드에서 재사용하는 공용 상세 정보 모달 팝업
## - 상단: [등급/종류 배지 + 이름] + 보조 서브타이틀 + [✕] 버튼
## - 중단: ScrollContainer + RichTextLabel(BBCode) 기반 상세 스탯·스킬·기질·부가옵션·플레이버 영역
## - 하단: [닫기] 버튼 (어두운 배경 영역 클릭 또는 ESC 키로 즉시 닫힘)

var _backdrop: ColorRect = null
var _modal_panel: PanelContainer = null
var _badge_panel: PanelContainer = null
var _badge_label: Label = null
var _title_label: Label = null
var _subtitle_label: Label = null
var _scroll: ScrollContainer = null
var _body_rt: RichTextLabel = null
var _close_btn: Button = null
var _top_close_btn: Button = null


func _ready() -> void:
	layer = 95
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_ui()
	visible = false


func _build_ui() -> void:
	_backdrop = ColorRect.new()
	_backdrop.name = "DetailInspectBackdrop"
	_backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	_backdrop.color = Color(0.02, 0.03, 0.06, 0.78)
	_backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
	_backdrop.gui_input.connect(_on_backdrop_gui_input)
	add_child(_backdrop)

	var center := CenterContainer.new()
	center.name = "CenterContainer"
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_PASS
	_backdrop.add_child(center)

	_modal_panel = PanelContainer.new()
	_modal_panel.name = "DetailInspectPanel"
	_modal_panel.custom_minimum_size = Vector2(680, 480)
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

	# 상단 헤더: 배지 + 타이틀 + 우측 닫기(✕)
	var header_hb := HBoxContainer.new()
	header_hb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header_hb.add_theme_constant_override("separation", 10)
	root_vb.add_child(header_hb)

	_badge_panel = PanelContainer.new()
	_badge_panel.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_badge_panel.visible = false
	var badge_margin := MarginContainer.new()
	badge_margin.add_theme_constant_override("margin_left", 8)
	badge_margin.add_theme_constant_override("margin_top", 3)
	badge_margin.add_theme_constant_override("margin_right", 8)
	badge_margin.add_theme_constant_override("margin_bottom", 3)
	_badge_panel.add_child(badge_margin)
	_badge_label = Label.new()
	_badge_label.add_theme_font_size_override("font_size", 13)
	badge_margin.add_child(_badge_label)
	header_hb.add_child(_badge_panel)

	_title_label = Label.new()
	_title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_title_label.add_theme_font_size_override("font_size", 20)
	_title_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	header_hb.add_child(_title_label)

	_top_close_btn = Button.new()
	_top_close_btn.custom_minimum_size = Vector2(34, 34)
	_top_close_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_top_close_btn.text = "✕"
	_top_close_btn.tooltip_text = "닫기 (ESC)"
	AssetManager.style_cta_button(_top_close_btn, "slate", 6)
	_top_close_btn.pressed.connect(close_popup)
	header_hb.add_child(_top_close_btn)

	_subtitle_label = Label.new()
	_subtitle_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_subtitle_label.add_theme_font_size_override("font_size", 13)
	_subtitle_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_subtitle_label.modulate = Color(0.76, 0.85, 0.96)
	root_vb.add_child(_subtitle_label)

	root_vb.add_child(HSeparator.new())

	# 중단: ScrollContainer + RichTextLabel (BBCode 지원)
	_scroll = ScrollContainer.new()
	_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.follow_focus = false
	root_vb.add_child(_scroll)

	var body_vb := VBoxContainer.new()
	body_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body_vb.add_theme_constant_override("separation", 6)
	_scroll.add_child(body_vb)

	_body_rt = RichTextLabel.new()
	_body_rt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_body_rt.bbcode_enabled = true
	_body_rt.fit_content = true
	_body_rt.scroll_active = false
	_body_rt.selection_enabled = true
	_body_rt.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_body_rt.add_theme_font_size_override("normal_font_size", 14)
	_body_rt.add_theme_font_size_override("bold_font_size", 14)
	_body_rt.add_theme_font_size_override("italics_font_size", 13)
	_body_rt.add_theme_color_override("default_color", AssetManager.COL_TEXT_PRIMARY)
	body_vb.add_child(_body_rt)

	root_vb.add_child(HSeparator.new())

	# 하단: 단축키 힌트 + 닫기 버튼
	var footer_hb := HBoxContainer.new()
	footer_hb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	footer_hb.add_theme_constant_override("separation", 12)
	root_vb.add_child(footer_hb)

	var hint_lbl := Label.new()
	hint_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hint_lbl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hint_lbl.add_theme_font_size_override("font_size", 12)
	hint_lbl.modulate = Color(0.62, 0.68, 0.78)
	hint_lbl.text = "어두운 배경 클릭 또는 ESC 키로 닫기"
	hint_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	footer_hb.add_child(hint_lbl)

	_close_btn = Button.new()
	_close_btn.custom_minimum_size = Vector2(140, 38)
	_close_btn.text = "닫기"
	AssetManager.style_cta_button(_close_btn, "slate", 7)
	_close_btn.pressed.connect(close_popup)
	footer_hb.add_child(_close_btn)


func open_detail(
	title: String,
	subtitle: String,
	body_bbcode: String,
	badge_color: Color = Color(0.78, 0.62, 0.28, 1.0),
	badge_text: String = ""
) -> void:
	if _modal_panel == null:
		_build_ui()

	# 뷰포트 크기에 맞춰 1280x720 / 1920x1080 모두 안전하게 수납
	var vp_size: Vector2 = get_viewport().get_visible_rect().size if get_viewport() != null else Vector2(1280, 720)
	var target_w: float = clampf(vp_size.x * 0.56, 620.0, 820.0)
	var target_h: float = clampf(vp_size.y * 0.72, 460.0, 660.0)
	_modal_panel.custom_minimum_size = Vector2(target_w, target_h)
	_modal_panel.add_theme_stylebox_override(
		"panel",
		AssetManager.make_panel_style(Color(0.08, 0.10, 0.16, 0.98), badge_color, 10, 2, 0)
	)

	var clean_badge: String = badge_text.strip_edges()
	var display_title: String = title
	if clean_badge.is_empty() and title.begins_with("["):
		var close_idx: int = title.find("]")
		if close_idx > 1 and close_idx <= 20:
			clean_badge = title.substr(1, close_idx - 1).strip_edges()
			display_title = title.substr(close_idx + 1).strip_edges()

	if not clean_badge.is_empty():
		_badge_panel.visible = true
		_badge_panel.add_theme_stylebox_override(
			"panel",
			AssetManager.make_panel_style(Color(badge_color.r * 0.22, badge_color.g * 0.22, badge_color.b * 0.22, 0.95), badge_color, 6, 1, 0)
		)
		_badge_label.text = clean_badge
		_badge_label.modulate = badge_color.lightened(0.28)
	else:
		_badge_panel.visible = false

	_title_label.text = display_title if not display_title.is_empty() else title
	_title_label.modulate = badge_color.lightened(0.35)

	var clean_sub: String = subtitle.strip_edges()
	_subtitle_label.visible = not clean_sub.is_empty()
	_subtitle_label.text = clean_sub

	_body_rt.text = body_bbcode
	_scroll.scroll_vertical = 0
	visible = true


func close_popup() -> void:
	visible = false


func _on_backdrop_gui_input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventMouseButton and event.pressed and (event.button_index == MOUSE_BUTTON_LEFT or event.button_index == MOUSE_BUTTON_RIGHT):
		if _modal_panel != null and not _modal_panel.get_global_rect().has_point(event.global_position):
			close_popup()
			get_viewport().set_input_as_handled()


func _input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		close_popup()
		get_viewport().set_input_as_handled()
