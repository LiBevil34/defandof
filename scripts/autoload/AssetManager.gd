extends Node
## 전역 비주얼 테마, 에셋 자동 탐색·캐싱, 프로시저럴 SVG/배경 폴백 매니저 (Autoload: AssetManager)
## - res://assets/... 폴더에 실제 PNG/WebP/SVG 에셋을 배치하면 자동으로 우선 적용됩니다.
## - 에셋이 없는 항목은 깔끔한 벡터 SVG 아이콘/그라데이션 배경/레어도 프레임으로 자동 렌더링됩니다.

const ASSET_ROOT: String = "res://assets"
const EXTERNAL_AUDIO_ROOT: String = "res://data/audio"
const SUPPORTED_EXTS: PackedStringArray = ["png", "webp", "svg", "jpg", "jpeg"]

# --- 다크 시타델 판타지 컬러 팔레트 ---
const COL_BG_DEEP := Color(0.06, 0.07, 0.11, 1.0)
const COL_SURFACE := Color(0.10, 0.12, 0.18, 0.96)
const COL_SURFACE_ALT := Color(0.13, 0.16, 0.23, 0.96)
const COL_SURFACE_DARK := Color(0.07, 0.09, 0.13, 0.98)
const COL_BORDER := Color(0.28, 0.33, 0.45, 0.92)
const COL_BORDER_GOLD := Color(0.78, 0.62, 0.28, 0.95)
const COL_BTN_NORMAL := Color(0.15, 0.19, 0.28, 1.0)
const COL_BTN_HOVER := Color(0.21, 0.27, 0.39, 1.0)
const COL_BTN_PRESSED := Color(0.11, 0.14, 0.21, 1.0)
const COL_BTN_DISABLED := Color(0.10, 0.12, 0.16, 0.72)
const COL_TEXT_PRIMARY := Color(0.93, 0.94, 0.97, 1.0)
const COL_TEXT_MUTED := Color(0.68, 0.73, 0.82, 1.0)
const COL_TEXT_GOLD := Color(0.98, 0.84, 0.44, 1.0)

var _texture_cache: Dictionary = {} # key -> Texture2D (or null)
var _svg_cache: Dictionary = {} # key -> ImageTexture
var _backdrop_cache: Dictionary = {} # key -> ImageTexture
var _game_theme: Theme = null


func _ready() -> void:
	_game_theme = build_game_theme()
	if get_tree() != null and get_tree().root != null:
		get_tree().root.theme = _game_theme
	_ensure_audio_buses_and_players()


func get_game_theme() -> Theme:
	if _game_theme == null:
		_game_theme = build_game_theme()
	return _game_theme


# ==========================================
# 전역 Dark Citadel UI 테마 생성
# ==========================================
func build_game_theme() -> Theme:
	var t := Theme.new()

	# 기본 텍스트 색상 & 폰트 가독성
	t.set_color("font_color", "Label", COL_TEXT_PRIMARY)
	t.set_color("font_shadow_color", "Label", Color(0.0, 0.0, 0.0, 0.55))
	t.set_constant("shadow_offset_x", "Label", 1)
	t.set_constant("shadow_offset_y", "Label", 1)
	t.set_constant("line_spacing", "Label", 3)

	# PanelContainer / Panel (입체 베벨 + 은은한 그림자)
	var panel_sb := make_panel_style(COL_SURFACE, COL_BORDER, 8, 1, 0)
	panel_sb.border_width_top = 2
	panel_sb.border_width_bottom = 2
	panel_sb.shadow_color = Color(0.0, 0.0, 0.0, 0.42)
	panel_sb.shadow_size = 8
	panel_sb.shadow_offset = Vector2(0, 2)
	t.set_stylebox("panel", "PanelContainer", panel_sb)
	var sub_panel_sb := make_panel_style(COL_SURFACE_ALT, COL_BORDER, 6, 1, 0)
	sub_panel_sb.shadow_color = Color(0.0, 0.0, 0.0, 0.25)
	sub_panel_sb.shadow_size = 4
	t.set_stylebox("panel", "Panel", sub_panel_sb)

	# Button (상단 하이라이트 / 하단 두께 베벨)
	var btn_norm := make_button_style(COL_BTN_NORMAL, COL_BORDER)
	var btn_hover := make_button_style(COL_BTN_HOVER, COL_BORDER_GOLD)
	var btn_press := make_button_style(COL_BTN_PRESSED, COL_BORDER_GOLD)
	btn_press.border_width_top = 2
	btn_press.border_width_bottom = 1
	var btn_dis := make_button_style(COL_BTN_DISABLED, Color(0.20, 0.23, 0.30, 0.45))
	btn_dis.border_width_bottom = 1
	t.set_stylebox("normal", "Button", btn_norm)
	t.set_stylebox("hover", "Button", btn_hover)
	t.set_stylebox("pressed", "Button", btn_press)
	t.set_stylebox("focus", "Button", btn_hover)
	t.set_stylebox("disabled", "Button", btn_dis)
	t.set_color("font_color", "Button", COL_TEXT_PRIMARY)
	t.set_color("font_hover_color", "Button", Color(1.0, 0.97, 0.86, 1.0))
	t.set_color("font_pressed_color", "Button", COL_TEXT_GOLD)
	t.set_color("font_focus_color", "Button", Color(1.0, 0.97, 0.86, 1.0))
	t.set_color("font_disabled_color", "Button", Color(0.50, 0.54, 0.62, 0.68))
	t.set_constant("outline_size", "Button", 1)
	t.set_color("font_outline_color", "Button", Color(0.0, 0.0, 0.0, 0.35))

	# OptionButton / CheckButton / CheckBox
	t.set_stylebox("normal", "OptionButton", btn_norm)
	t.set_stylebox("hover", "OptionButton", btn_hover)
	t.set_stylebox("pressed", "OptionButton", btn_press)
	t.set_stylebox("disabled", "OptionButton", btn_dis)
	t.set_color("font_color", "OptionButton", COL_TEXT_PRIMARY)
	t.set_color("font_hover_color", "OptionButton", COL_TEXT_GOLD)

	t.set_stylebox("normal", "CheckButton", make_panel_style(Color(0.11, 0.14, 0.21, 0.85), COL_BORDER, 6, 1, 6))
	t.set_stylebox("hover", "CheckButton", make_panel_style(Color(0.16, 0.20, 0.30, 0.95), COL_BORDER_GOLD, 6, 1, 6))
	t.set_stylebox("pressed", "CheckButton", make_panel_style(Color(0.12, 0.15, 0.23, 0.95), COL_BORDER_GOLD, 6, 1, 6))
	t.set_color("font_color", "CheckButton", COL_TEXT_PRIMARY)
	t.set_color("font_hover_color", "CheckButton", COL_TEXT_GOLD)

	# TabContainer
	var tab_panel := make_panel_style(Color(0.08, 0.10, 0.15, 0.97), COL_BORDER, 8, 1, 12)
	tab_panel.shadow_color = Color(0.0, 0.0, 0.0, 0.35)
	tab_panel.shadow_size = 6
	var tab_sel := make_panel_style(Color(0.19, 0.25, 0.38, 1.0), COL_BORDER_GOLD, 6, 2, 0)
	tab_sel.content_margin_left = 18
	tab_sel.content_margin_right = 18
	tab_sel.content_margin_top = 8
	tab_sel.content_margin_bottom = 8
	tab_sel.corner_radius_bottom_left = 0
	tab_sel.corner_radius_bottom_right = 0
	var tab_hov := make_panel_style(Color(0.15, 0.20, 0.31, 0.96), Color(0.55, 0.65, 0.84, 0.8), 6, 1, 0)
	tab_hov.content_margin_left = 16
	tab_hov.content_margin_right = 16
	tab_hov.content_margin_top = 7
	tab_hov.content_margin_bottom = 7
	tab_hov.corner_radius_bottom_left = 0
	tab_hov.corner_radius_bottom_right = 0
	var tab_unsel := make_panel_style(Color(0.10, 0.13, 0.20, 0.92), COL_BORDER, 6, 1, 0)
	tab_unsel.content_margin_left = 16
	tab_unsel.content_margin_right = 16
	tab_unsel.content_margin_top = 7
	tab_unsel.content_margin_bottom = 7
	tab_unsel.corner_radius_bottom_left = 0
	tab_unsel.corner_radius_bottom_right = 0
	t.set_stylebox("panel", "TabContainer", tab_panel)
	t.set_stylebox("tab_selected", "TabContainer", tab_sel)
	t.set_stylebox("tab_hovered", "TabContainer", tab_hov)
	t.set_stylebox("tab_unselected", "TabContainer", tab_unsel)
	t.set_color("font_selected_color", "TabContainer", COL_TEXT_GOLD)
	t.set_color("font_unselected_color", "TabContainer", COL_TEXT_MUTED)
	t.set_color("font_hovered_color", "TabContainer", COL_TEXT_PRIMARY)

	# ItemList
	var list_bg := make_panel_style(COL_SURFACE_DARK, COL_BORDER, 6, 1, 6)
	var list_sel := make_panel_style(Color(0.22, 0.31, 0.48, 0.95), COL_BORDER_GOLD, 5, 1, 5)
	t.set_stylebox("panel", "ItemList", list_bg)
	t.set_stylebox("selected", "ItemList", list_sel)
	t.set_stylebox("selected_focus", "ItemList", list_sel)
	t.set_color("font_color", "ItemList", COL_TEXT_PRIMARY)
	t.set_color("font_selected_color", "ItemList", Color(1.0, 0.96, 0.85, 1.0))

	# LineEdit / TextEdit / PopupMenu
	var input_bg := make_panel_style(COL_SURFACE_DARK, COL_BORDER, 5, 1, 6)
	var input_focus := make_panel_style(COL_SURFACE_DARK, COL_BORDER_GOLD, 5, 1, 6)
	t.set_stylebox("normal", "LineEdit", input_bg)
	t.set_stylebox("focus", "LineEdit", input_focus)
	t.set_stylebox("normal", "TextEdit", input_bg)
	t.set_stylebox("focus", "TextEdit", input_focus)
	var pop_sb := make_panel_style(COL_SURFACE, COL_BORDER_GOLD, 7, 1, 6)
	pop_sb.shadow_color = Color(0.0, 0.0, 0.0, 0.55)
	pop_sb.shadow_size = 8
	t.set_stylebox("panel", "PopupMenu", pop_sb)
	t.set_stylebox("hover", "PopupMenu", list_sel)
	t.set_color("font_color", "PopupMenu", COL_TEXT_PRIMARY)
	t.set_color("font_hover_color", "PopupMenu", COL_TEXT_GOLD)

	# ScrollBar (VScrollBar / HScrollBar - 기본 회색 스크롤바 제거)
	var scroll_track := make_panel_style(Color(0.05, 0.06, 0.10, 0.85), Color(0.16, 0.20, 0.28, 0.6), 4, 1, 2)
	var grab_norm := make_panel_style(Color(0.26, 0.32, 0.44, 0.9), Color(0.38, 0.46, 0.62, 0.8), 4, 1, 0)
	var grab_hov := make_panel_style(Color(0.38, 0.46, 0.62, 1.0), COL_BORDER_GOLD, 4, 1, 0)
	var grab_press := make_panel_style(COL_BORDER_GOLD, Color(1.0, 0.90, 0.58, 1.0), 4, 1, 0)
	for sb_type in ["VScrollBar", "HScrollBar"]:
		t.set_stylebox("scroll", sb_type, scroll_track)
		t.set_stylebox("scroll_focus", sb_type, scroll_track)
		t.set_stylebox("grabber", sb_type, grab_norm)
		t.set_stylebox("grabber_highlight", sb_type, grab_hov)
		t.set_stylebox("grabber_pressed", sb_type, grab_press)

	# HSlider
	var slider_bg := make_panel_style(Color(0.07, 0.09, 0.14, 1.0), COL_BORDER, 4, 1, 3)
	var slider_fill := make_panel_style(Color(0.68, 0.54, 0.24, 0.95), COL_BORDER_GOLD, 4, 1, 0)
	var slider_fill_hl := make_panel_style(Color(0.86, 0.69, 0.32, 1.0), Color(1.0, 0.92, 0.58, 1.0), 4, 1, 0)
	t.set_stylebox("slider", "HSlider", slider_bg)
	t.set_stylebox("grabber_area", "HSlider", slider_fill)
	t.set_stylebox("grabber_area_highlight", "HSlider", slider_fill_hl)

	# TooltipPanel / TooltipLabel / Dialog
	var tip_sb := make_panel_style(Color(0.07, 0.09, 0.14, 0.97), COL_BORDER_GOLD, 6, 1, 8)
	tip_sb.shadow_color = Color(0.0, 0.0, 0.0, 0.6)
	tip_sb.shadow_size = 6
	t.set_stylebox("panel", "TooltipPanel", tip_sb)
	t.set_color("font_color", "TooltipLabel", Color(0.96, 0.95, 0.92, 1.0))
	t.set_stylebox("panel", "AcceptDialog", make_panel_style(COL_SURFACE, COL_BORDER_GOLD, 8, 2, 12))
	t.set_stylebox("panel", "ConfirmationDialog", make_panel_style(COL_SURFACE, COL_BORDER_GOLD, 8, 2, 12))

	# ProgressBar
	t.set_stylebox("background", "ProgressBar", make_panel_style(Color(0.06, 0.07, 0.11, 1.0), COL_BORDER, 5, 1, 0))
	t.set_stylebox("fill", "ProgressBar", make_panel_style(Color(0.24, 0.72, 0.48, 1.0), Color(0.45, 0.92, 0.68, 0.7), 4, 1, 0))

	# HSeparator / VSeparator
	var hsep := StyleBoxLine.new()
	hsep.color = Color(0.36, 0.43, 0.58, 0.55)
	hsep.thickness = 1
	t.set_stylebox("separator", "HSeparator", hsep)
	var vsep := StyleBoxLine.new()
	vsep.vertical = true
	vsep.color = Color(0.36, 0.43, 0.58, 0.55)
	vsep.thickness = 1
	t.set_stylebox("separator", "VSeparator", vsep)

	return t


func make_panel_style(
	bg_color: Color,
	border_color: Color = COL_BORDER,
	radius: int = 6,
	border_w: int = 1,
	padding: int = 0
) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg_color
	sb.border_color = border_color
	sb.set_border_width_all(border_w)
	sb.set_corner_radius_all(radius)
	if padding > 0:
		sb.set_content_margin_all(padding)
	return sb


func make_button_style(bg_color: Color, border_color: Color, radius: int = 6) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg_color
	sb.border_color = border_color
	sb.border_width_left = 1
	sb.border_width_top = 1
	sb.border_width_right = 1
	sb.border_width_bottom = 3
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = 12
	sb.content_margin_right = 12
	sb.content_margin_top = 6
	sb.content_margin_bottom = 6
	sb.shadow_color = Color(0.0, 0.0, 0.0, 0.28)
	sb.shadow_size = 3
	sb.shadow_offset = Vector2(0, 1)
	return sb


func make_pill_style(bg_color: Color, border_color: Color = COL_BORDER) -> StyleBoxFlat:
	var sb := make_panel_style(bg_color, border_color, 12, 1, 0)
	sb.content_margin_left = 10
	sb.content_margin_right = 10
	sb.content_margin_top = 3
	sb.content_margin_bottom = 3
	return sb


## 역할별 게임 버튼 스타일 적용 ("gold", "emerald", "crimson", "azure", "slate")
func style_cta_button(btn: Button, variant: String = "gold", radius: int = 7) -> void:
	if btn == null or not is_instance_valid(btn):
		return
	var norm_bg := COL_BTN_NORMAL
	var norm_bd := COL_BORDER
	var hov_bg := COL_BTN_HOVER
	var hov_bd := COL_BORDER_GOLD
	var font_col := COL_TEXT_PRIMARY

	match variant:
		"gold":
			norm_bg = Color(0.28, 0.22, 0.11, 1.0)
			norm_bd = Color(0.76, 0.60, 0.26, 0.95)
			hov_bg = Color(0.38, 0.30, 0.14, 1.0)
			hov_bd = Color(0.98, 0.84, 0.44, 1.0)
			font_col = Color(1.0, 0.94, 0.72, 1.0)
		"emerald":
			norm_bg = Color(0.11, 0.26, 0.19, 1.0)
			norm_bd = Color(0.32, 0.72, 0.50, 0.92)
			hov_bg = Color(0.15, 0.35, 0.25, 1.0)
			hov_bd = Color(0.48, 0.94, 0.68, 1.0)
			font_col = Color(0.86, 1.0, 0.90, 1.0)
		"crimson":
			norm_bg = Color(0.29, 0.11, 0.13, 1.0)
			norm_bd = Color(0.75, 0.30, 0.32, 0.92)
			hov_bg = Color(0.39, 0.15, 0.17, 1.0)
			hov_bd = Color(0.96, 0.46, 0.46, 1.0)
			font_col = Color(1.0, 0.86, 0.86, 1.0)
		"azure":
			norm_bg = Color(0.12, 0.21, 0.34, 1.0)
			norm_bd = Color(0.35, 0.60, 0.90, 0.92)
			hov_bg = Color(0.17, 0.29, 0.46, 1.0)
			hov_bd = Color(0.55, 0.82, 1.0, 1.0)
			font_col = Color(0.88, 0.95, 1.0, 1.0)
		_:
			pass

	var sb_n := make_button_style(norm_bg, norm_bd, radius)
	var sb_h := make_button_style(hov_bg, hov_bd, radius)
	var sb_p := make_button_style(norm_bg.darkened(0.22), hov_bd, radius)
	sb_p.border_width_top = 2
	sb_p.border_width_bottom = 1
	var sb_d := make_button_style(COL_BTN_DISABLED, Color(0.20, 0.23, 0.30, 0.45), radius)
	sb_d.border_width_bottom = 1
	btn.add_theme_stylebox_override("normal", sb_n)
	btn.add_theme_stylebox_override("hover", sb_h)
	btn.add_theme_stylebox_override("pressed", sb_p)
	btn.add_theme_stylebox_override("focus", sb_h)
	btn.add_theme_stylebox_override("disabled", sb_d)
	btn.add_theme_color_override("font_color", font_col)
	btn.add_theme_color_override("font_hover_color", Color.WHITE)
	btn.add_theme_color_override("font_pressed_color", COL_TEXT_GOLD)


func get_resource_svg_icon(res_key: String) -> Texture2D:
	var cache_key := "res_ico_" + res_key
	var path_svg := ""
	match res_key:
		"food":
			path_svg = "<path d='M16 4 C19 9 21 13 18 19 L18 28 L14 28 L14 19 C11 13 13 9 16 4 Z' fill='#7FE37D'/><path d='M9 12 C12 14 13 18 13 22 L10 22 C8 19 8 15 9 12 Z' fill='#B7F7A8'/>"
		"materials":
			path_svg = "<polygon points='16,4 27,10 27,22 16,28 5,22 5,10' fill='#7EC4FF' stroke='#D7F0FF' stroke-width='1.5'/><polyline points='5,10 16,16 27,10' fill='none' stroke='#D7F0FF' stroke-width='1.5'/><line x1='16' y1='16' x2='16' y2='28' stroke='#D7F0FF' stroke-width='1.5'/>"
		"wood":
			path_svg = "<rect x='6' y='11' width='20' height='10' rx='3' fill='#B97A45' stroke='#ECC49A' stroke-width='1.4'/><circle cx='9' cy='16' r='3' fill='#7E4E28'/><line x1='14' y1='14' x2='23' y2='14' stroke='#7E4E28' stroke-width='1.4'/>"
		"fine_food":
			path_svg = "<ellipse cx='16' cy='21' rx='11' ry='5' fill='#D98A36' stroke='#FFE5A3' stroke-width='1.5'/><path d='M8 20 C8 12 24 12 24 20 Z' fill='#C85A32' stroke='#FFD49E' stroke-width='1.4'/><circle cx='16' cy='10' r='2.4' fill='#FFE28A'/><path d='M12 15 Q16 12 20 15' fill='none' stroke='#FFF2C6' stroke-width='1.3'/>"
		"stone":
			path_svg = "<polygon points='7,24 5,15 12,7 22,8 27,16 24,25' fill='#98A3B8' stroke='#D7DFEE' stroke-width='1.5'/><polyline points='12,7 15,16 24,25' fill='none' stroke='#667085' stroke-width='1.4'/>"
		"gold":
			path_svg = "<circle cx='16' cy='16' r='11' fill='#F3BE42' stroke='#FFF1B0' stroke-width='1.8'/><polygon points='16,9 21,16 16,23 11,16' fill='#C98617'/>"
		"pop":
			path_svg = "<circle cx='12' cy='11' r='4' fill='#E6ECF8'/><path d='M5 25 C5 19 19 19 19 25 Z' fill='#AFC4E8'/><circle cx='21' cy='12' r='3.2' fill='#CBD8F0'/><path d='M16 25 C17 20 26 20 27 25 Z' fill='#8DA4D0'/>"
		"morale":
			path_svg = "<path d='M16 27 L6 17 C3 13 6 7 11 7 C13.8 7 15.2 8.7 16 10.5 C16.8 8.7 18.2 7 21 7 C26 7 29 13 26 17 Z' fill='#FF7A90' stroke='#FFD4DC' stroke-width='1.4'/>"
		"rebellion":
			path_svg = "<polygon points='16,4 28,26 4,26' fill='#E85346' stroke='#FFD2CC' stroke-width='1.5'/><rect x='14.6' y='11' width='2.8' height='8' fill='#FFF5F2'/><circle cx='16' cy='22.5' r='1.6' fill='#FFF5F2'/>"
		"wall":
			path_svg = "<path d='M6 8 L10 8 L10 11 L14 11 L14 8 L18 8 L18 11 L22 11 L22 8 L26 8 L26 26 L6 26 Z' fill='#96A6C8' stroke='#DCE6FA' stroke-width='1.5'/><rect x='13' y='18' width='6' height='8' rx='2' fill='#46526B'/>"
		_:
			path_svg = "<circle cx='16' cy='16' r='9' fill='#9EB4D8'/>"
	return _svg_to_texture(cache_key, "<g transform='scale(2)'>%s</g>" % path_svg, 0.5)


# ==========================================
# 에셋 자동 탐색 (res://assets/... 우선 로드 + 캐시)
# ==========================================
func get_texture(subdir: String, asset_id: String, explicit_path: String = "") -> Texture2D:
	var clean_explicit: String = explicit_path.strip_edges()
	if not clean_explicit.is_empty():
		var exp_key: String = "path:" + clean_explicit
		if _texture_cache.has(exp_key):
			return _texture_cache[exp_key] as Texture2D
		if ResourceLoader.exists(clean_explicit):
			var loaded: Resource = ResourceLoader.load(clean_explicit)
			if loaded is Texture2D:
				_texture_cache[exp_key] = loaded
				return loaded as Texture2D
		_texture_cache[exp_key] = null

	var clean_id: String = asset_id.strip_edges()
	if clean_id.is_empty():
		return null

	var cache_key: String = subdir + "/" + clean_id
	if _texture_cache.has(cache_key):
		return _texture_cache[cache_key] as Texture2D

	for ext in SUPPORTED_EXTS:
		var candidate: String = "%s/%s/%s.%s" % [ASSET_ROOT, subdir, clean_id, ext]
		if ResourceLoader.exists(candidate):
			var res: Resource = ResourceLoader.load(candidate)
			if res is Texture2D:
				_texture_cache[cache_key] = res
				return res as Texture2D

	_texture_cache[cache_key] = null
	return null


func clear_asset_cache() -> void:
	_texture_cache.clear()


func _get_class_portrait_texture(hero: Dictionary) -> Texture2D:
	var sub_c: String = str(hero.get("sub_class", hero.get("job_class", ""))).strip_edges()
	var cg: String = str(hero.get("class_group", "")).strip_edges()
	if not sub_c.is_empty():
		var cls_info: Dictionary = DataManager.get_sub_class_info(sub_c)
		var cls_p: String = str(cls_info.get("portrait_path", "")).strip_edges()
		var tex_cls: Texture2D = get_texture("classes", sub_c, cls_p)
		if tex_cls != null:
			return tex_cls
	if not cg.is_empty():
		var tex_cg: Texture2D = get_texture("classes", cg)
		if tex_cg != null:
			return tex_cg
	return null


func has_hero_portrait_asset(hero: Dictionary) -> bool:
	var hid: String = str(hero.get("id", hero.get("hero_id", ""))).strip_edges()
	if get_texture("heroes/portraits", hid, str(hero.get("portrait_path", ""))) != null:
		return true
	if get_texture("heroes/sprites", hid, str(hero.get("sprite_path", ""))) != null:
		return true
	return _get_class_portrait_texture(hero) != null


func get_hero_portrait(hero: Dictionary) -> Texture2D:
	var hid: String = str(hero.get("id", hero.get("hero_id", ""))).strip_edges()
	var explicit_p: String = str(hero.get("portrait_path", "")).strip_edges()
	var tex: Texture2D = get_texture("heroes/portraits", hid, explicit_p)
	if tex != null:
		return tex
	tex = get_texture("heroes/sprites", hid, str(hero.get("sprite_path", "")))
	if tex != null:
		return tex
	tex = _get_class_portrait_texture(hero)
	if tex != null:
		return tex
	return get_job_emblem_texture(str(hero.get("sub_class", hero.get("job_class", hero.get("role", "근접딜러")))))


func get_hero_sprite(hero: Dictionary) -> Texture2D:
	var hid: String = str(hero.get("id", hero.get("hero_id", ""))).strip_edges()
	var explicit_s: String = str(hero.get("sprite_path", "")).strip_edges()
	var tex: Texture2D = get_texture("heroes/sprites", hid, explicit_s)
	if tex != null:
		return tex
	tex = get_texture("heroes/portraits", hid, str(hero.get("portrait_path", "")))
	if tex != null:
		return tex
	tex = _get_class_portrait_texture(hero)
	if tex != null:
		return tex
	return get_job_emblem_texture(str(hero.get("sub_class", hero.get("job_class", hero.get("role", "근접딜러")))))


func get_enemy_sprite(enemy_id: String, enemy_type: String = "NORMAL", explicit_path: String = "") -> Texture2D:
	var tex: Texture2D = get_texture("enemies", enemy_id, explicit_path)
	if tex != null:
		return tex
	var type_key: String = enemy_type.strip_edges().to_lower()
	if not type_key.is_empty():
		tex = get_texture("enemies", type_key)
		if tex != null:
			return tex
	return get_enemy_emblem_texture(enemy_type)


func get_equipment_icon(equip: Dictionary) -> Texture2D:
	var eq_id: String = str(equip.get("id", "")).strip_edges()
	var tex: Texture2D = get_texture("equipments", eq_id, str(equip.get("icon_path", "")))
	if tex != null:
		return tex
	return get_slot_emblem_texture(str(equip.get("slot_type", "WEAPON")))


func get_item_icon(item: Dictionary) -> Texture2D:
	var item_id: String = str(item.get("id", "")).strip_edges()
	var tex: Texture2D = get_texture("items", item_id, str(item.get("icon_path", "")))
	if tex != null:
		return tex
	return get_item_emblem_texture(str(item.get("item_type", "HEAL_HP")))


func get_relic_icon(relic: Dictionary) -> Texture2D:
	var rid: String = str(relic.get("id", "")).strip_edges()
	var tex: Texture2D = get_texture("relics", rid, str(relic.get("icon_path", "")))
	if tex != null:
		return tex
	return get_relic_emblem_texture(str(relic.get("category", "DEFENSE")))


func get_tower_sprite(tower_id: String, explicit_path: String = "") -> Texture2D:
	var tex: Texture2D = get_texture("towers", tower_id, explicit_path)
	if tex != null:
		return tex
	return get_tower_emblem_texture(tower_id == "base_tower")


func get_tile_icon(tile_key: String) -> Texture2D:
	var tex: Texture2D = get_texture("tiles", tile_key)
	if tex != null:
		return tex
	return get_tile_emblem_texture(tile_key)


func get_element_icon(element_id: String) -> Texture2D:
	var key: String = element_id.strip_edges().to_lower()
	var tex: Texture2D = get_texture("elements", key)
	if tex != null:
		return tex
	return get_element_emblem_texture(element_id)


# ==========================================
# 배경 레이어 / 그라데이션 폴백
# ==========================================
func apply_backdrop(
	target_bg: Control,
	bg_key: String,
	top_color: Color,
	bottom_color: Color,
	grid_alpha: float = 0.045
) -> void:
	if target_bg == null or not is_instance_valid(target_bg):
		return

	var tex: Texture2D = get_texture("ui", bg_key)
	if tex == null:
		tex = _get_or_build_procedural_backdrop(bg_key, top_color, bottom_color, grid_alpha)

	if target_bg is TextureRect:
		var tr := target_bg as TextureRect
		tr.texture = tex
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		return

	# 기존 ColorRect 위에 TextureRect 레이어를 안전하게 삽입
	var existing := target_bg.get_node_or_null("BackdropTexture")
	var tex_rect: TextureRect
	if existing is TextureRect:
		tex_rect = existing as TextureRect
	else:
		tex_rect = TextureRect.new()
		tex_rect.name = "BackdropTexture"
		tex_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
		tex_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tex_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tex_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		target_bg.add_child(tex_rect)
	tex_rect.texture = tex

	# 실제 이미지 에셋이 있을 때는 어두운 비네팅을 살짝 얹어 UI 가독성을 유지
	var has_custom_art: bool = get_texture("ui", bg_key) != null
	tex_rect.modulate = Color(0.55, 0.58, 0.65, 1.0) if has_custom_art else Color.WHITE


func _get_or_build_procedural_backdrop(
	bg_key: String,
	top_color: Color,
	bottom_color: Color,
	grid_alpha: float
) -> ImageTexture:
	var key: String = "%s_%s_%s_%.3f_v2" % [bg_key, top_color.to_html(), bottom_color.to_html(), grid_alpha]
	if _backdrop_cache.has(key):
		return _backdrop_cache[key] as ImageTexture

	var w: int = 256
	var h: int = 144
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var center := Vector2(w * 0.5, h * 0.36)
	var max_dist: float = Vector2(w * 0.58, h * 0.62).length()
	var ember_glow := Color(0.95, 0.72, 0.32, 1.0)

	for y in range(h):
		var v_t: float = float(y) / float(h - 1)
		var base_row: Color = top_color.lerp(bottom_color, pow(v_t, 0.92))
		for x in range(w):
			var dist_ratio: float = clampf(Vector2(x, y).distance_to(center) / max_dist, 0.0, 1.0)
			var spotlight: float = pow(1.0 - dist_ratio, 2.2) * 0.09
			var c: Color = base_row.lerp(ember_glow, spotlight).darkened(dist_ratio * 0.42)
			if grid_alpha > 0.0:
				var brick_row: int = int(y / 18)
				var offset_x: int = 16 if (brick_row % 2 == 1) else 0
				if (y % 18 == 0) or ((x + offset_x) % 32 == 0):
					c = c.lightened(grid_alpha * 0.75)
			img.set_pixel(x, y, c)

	var itex := ImageTexture.create_from_image(img)
	_backdrop_cache[key] = itex
	return itex


# ==========================================
# 재사용 가능한 초상화/아이콘 프레임 빌더
# ==========================================
func create_hero_portrait(hero: Dictionary, box_size: Vector2 = Vector2(72, 72), use_sprite: bool = false) -> PanelContainer:
	var frame := PanelContainer.new()
	frame.custom_minimum_size = box_size
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var root := Control.new()
	root.name = "Inner"
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_child(root)

	var elem_bar := ColorRect.new()
	elem_bar.name = "ElementBar"
	elem_bar.anchor_left = 0.0
	elem_bar.anchor_right = 1.0
	elem_bar.anchor_top = 1.0
	elem_bar.anchor_bottom = 1.0
	elem_bar.offset_top = -5
	elem_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(elem_bar)

	var tex_rect := TextureRect.new()
	tex_rect.name = "PortraitTex"
	tex_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	tex_rect.offset_left = 6
	tex_rect.offset_top = 6
	tex_rect.offset_right = -6
	tex_rect.offset_bottom = -8
	tex_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tex_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tex_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(tex_rect)

	var named_badge := Label.new()
	named_badge.name = "NamedBadge"
	named_badge.position = Vector2(4, 2)
	named_badge.add_theme_font_size_override("font_size", 12)
	named_badge.add_theme_color_override("font_color", COL_TEXT_GOLD)
	named_badge.text = "★"
	named_badge.visible = false
	root.add_child(named_badge)

	update_hero_portrait(frame, hero, use_sprite)
	return frame


func update_hero_portrait(frame: Control, hero: Dictionary, use_sprite: bool = false) -> void:
	if frame == null or not is_instance_valid(frame):
		return
	var rarity: String = DataManager.normalize_rarity(hero.get("rarity", "N"))
	var r_color: Color = DataManager.get_rarity_color(rarity)
	var elem_id: String = str(hero.get("element", "FIRE"))
	var elem_color: Color = DataManager.get_element_color(elem_id)

	if frame is PanelContainer:
		(frame as PanelContainer).add_theme_stylebox_override(
			"panel",
			make_panel_style(Color(0.08, 0.10, 0.15, 0.96), r_color, 8, 2, 0)
		)

	var inner := frame.get_node_or_null("Inner")
	if inner == null:
		return
	var elem_bar := inner.get_node_or_null("ElementBar") as ColorRect
	if elem_bar != null:
		elem_bar.color = elem_color
	var tex_rect := inner.get_node_or_null("PortraitTex") as TextureRect
	if tex_rect != null:
		var has_real_art: bool = has_hero_portrait_asset(hero)
		tex_rect.texture = get_hero_sprite(hero) if use_sprite else get_hero_portrait(hero)
		tex_rect.modulate = Color.WHITE if has_real_art else elem_color.lightened(0.32)
	var named_badge := inner.get_node_or_null("NamedBadge") as Label
	if named_badge != null:
		named_badge.visible = bool(hero.get("is_named", false))


# ==========================================
# SVG 벡터 폴백 엠블럼 생성기 (에셋 투입 전까지 사용)
# ==========================================
func _svg_to_texture(cache_key: String, svg_body: String, scale_factor: float = 1.0) -> Texture2D:
	var full_key: String = "%s_%.2f" % [cache_key, scale_factor]
	if _svg_cache.has(full_key):
		return _svg_cache[full_key] as Texture2D

	var svg_xml: String = '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 64 64">%s</svg>' % svg_body
	var img := Image.new()
	var err: Error = img.load_svg_from_string(svg_xml, scale_factor)
	if err != OK:
		return null
	var itex := ImageTexture.create_from_image(img)
	_svg_cache[full_key] = itex
	return itex


func get_job_emblem_texture(job_class: String) -> Texture2D:
	var key: String = job_class.strip_edges()
	var cg: String = key
	if not ["중장", "근위", "선봉", "특수", "보조", "저격", "술사", "의료", "탱커", "근접딜러", "원거리딜러", "마법사", "힐러"].has(key):
		cg = DataManager.get_class_group_for_sub_class(key)
	match cg:
		"탱커", "중장":
			return _svg_to_texture("job_tank", '<path d="M32 6 L54 14 V30 C54 45 42 54 32 58 C22 54 10 45 10 30 V14 Z" fill="white" fill-opacity="0.9"/><path d="M32 13 L47 19 V30 C47 40 39 47 32 51 Z" fill="#182030" fill-opacity="0.45"/>')
		"근접딜러", "근위":
			return _svg_to_texture("job_melee", '<path d="M48 10 L54 16 L26 44 L31 49 L27 53 L20 46 L13 53 L9 49 L16 42 L9 35 L13 31 L18 36 Z" fill="white" fill-opacity="0.95"/>')
		"선봉":
			return _svg_to_texture("job_vanguard", '<path d="M14 52 V12 H48 L38 22 L48 32 H20 V52 Z" fill="white" fill-opacity="0.95"/>')
		"원거리딜러", "저격":
			return _svg_to_texture("job_ranged", '<path d="M18 10 C38 14 48 24 52 46 L46 48 C42 30 34 21 16 17 Z" fill="white" fill-opacity="0.9"/><line x1="16" y1="14" x2="49" y2="47" stroke="white" stroke-width="2.5"/><path d="M12 52 L48 16 M48 16 L38 16 M48 16 L48 26" stroke="white" stroke-width="4" stroke-linecap="round" fill="none"/>')
		"마법사", "술사":
			return _svg_to_texture("job_mage", '<polygon points="32,6 38,22 54,28 38,34 32,50 26,34 10,28 26,22" fill="white" fill-opacity="0.95"/><circle cx="32" cy="28" r="5" fill="#182030" fill-opacity="0.55"/>')
		"힐러", "의료":
			return _svg_to_texture("job_healer", '<rect x="25" y="10" width="14" height="44" rx="3" fill="white" fill-opacity="0.95"/><rect x="10" y="25" width="44" height="14" rx="3" fill="white" fill-opacity="0.95"/>')
		"보조":
			return _svg_to_texture("job_supporter", '<circle cx="32" cy="32" r="18" fill="none" stroke="white" stroke-width="4"/><circle cx="32" cy="32" r="7" fill="white" fill-opacity="0.95"/><path d="M32 6 V14 M32 50 V58 M6 32 H14 M50 32 H58" stroke="white" stroke-width="4" stroke-linecap="round"/>')
		_:
			return _svg_to_texture("job_special", '<path d="M25 10 H39 V20 L50 42 C52 47 48 54 42 54 H22 C16 54 12 47 14 42 L25 20 Z" fill="white" fill-opacity="0.92"/><rect x="22" y="8" width="20" height="4" rx="2" fill="white"/>')


func get_enemy_emblem_texture(enemy_type: String) -> Texture2D:
	match enemy_type.strip_edges().to_upper():
		"BOSS":
			return _svg_to_texture("enemy_boss", '<path d="M10 46 L14 20 L25 32 L32 14 L39 32 L50 20 L54 46 Z" fill="white" fill-opacity="0.95"/><rect x="12" y="48" width="40" height="7" rx="2" fill="white"/><circle cx="32" cy="11" r="4" fill="white"/>')
		"MINIBOSS":
			return _svg_to_texture("enemy_miniboss", '<path d="M12 46 L16 22 L27 32 L32 16 L37 32 L48 22 L52 46 Z" fill="white" fill-opacity="0.92"/><polygon points="32,26 37,35 32,44 27,35" fill="#182030"/><rect x="16" y="48" width="32" height="5" rx="2" fill="white"/>')
		"SIEGE":
			return _svg_to_texture("enemy_siege", '<rect x="10" y="18" width="44" height="24" rx="4" fill="white" fill-opacity="0.92"/><circle cx="20" cy="48" r="7" fill="white"/><circle cx="44" cy="48" r="7" fill="white"/><path d="M54 24 L61 30 L54 36 Z" fill="white"/>')
		"ELITE":
			return _svg_to_texture("enemy_elite", '<path d="M14 14 L24 24 L32 12 L40 24 L50 14 L46 44 L32 54 L18 44 Z" fill="white" fill-opacity="0.92"/><circle cx="25" cy="34" r="3" fill="#182030"/><circle cx="39" cy="34" r="3" fill="#182030"/>')
		_:
			return _svg_to_texture("enemy_normal", '<circle cx="32" cy="34" r="18" fill="white" fill-opacity="0.9"/><polygon points="18,22 24,10 30,20" fill="white"/><polygon points="46,22 40,10 34,20" fill="white"/><circle cx="25" cy="33" r="3" fill="#182030"/><circle cx="39" cy="33" r="3" fill="#182030"/>')


func get_slot_emblem_texture(slot_type: String) -> Texture2D:
	match slot_type.strip_edges().to_upper():
		"WEAPON":
			return get_job_emblem_texture("근접딜러")
		"ARMOR":
			return get_job_emblem_texture("탱커")
		_:
			return _svg_to_texture("slot_acc", '<polygon points="32,8 50,24 44,52 20,52 14,24" fill="white" fill-opacity="0.92"/><polygon points="32,15 43,26 39,46 25,46 21,26" fill="#182030" fill-opacity="0.45"/>')


func get_item_emblem_texture(item_type: String) -> Texture2D:
	match item_type.strip_edges().to_upper():
		"DAMAGE_ENEMY":
			return _svg_to_texture("item_bomb", '<circle cx="30" cy="38" r="16" fill="white" fill-opacity="0.95"/><path d="M38 24 L46 14 M46 14 L52 12 M46 14 L48 20" stroke="white" stroke-width="4" stroke-linecap="round"/>')
		"REVIVE_ALLY":
			return get_job_emblem_texture("의료")
		"SHIELD_ALL":
			return get_job_emblem_texture("탱커")
		_:
			return get_job_emblem_texture("특수")


func get_tower_emblem_texture(is_base: bool = false) -> Texture2D:
	if is_base:
		return _svg_to_texture("tower_base", '<path d="M16 14 H24 V22 H28 V14 H36 V22 H40 V14 H48 V54 H16 Z" fill="white" fill-opacity="0.92"/><rect x="27" y="34" width="10" height="20" rx="2" fill="#182030" fill-opacity="0.55"/>')
	return _svg_to_texture("tower_custom", '<polygon points="32,8 48,26 42,54 22,54 16,26" fill="white" fill-opacity="0.92"/><circle cx="32" cy="28" r="6" fill="#182030" fill-opacity="0.5"/>')


func get_relic_emblem_texture(category: String = "DEFENSE") -> Texture2D:
	match category.strip_edges().to_upper():
		"DEFENSE":
			return _svg_to_texture("relic_defense", '<path d="M32 8 L52 16 V33 C52 46 42 54 32 58 C22 54 12 46 12 33 V16 Z" fill="white" fill-opacity="0.92"/><path d="M24 22 H29 V27 H35 V22 H40 V42 H24 Z" fill="#182030" fill-opacity="0.55"/>', 0.65)
		"ECONOMY":
			return _svg_to_texture("relic_economy", '<circle cx="32" cy="32" r="21" fill="white" fill-opacity="0.92"/><polygon points="32,17 42,32 32,47 22,32" fill="#182030" fill-opacity="0.55"/>', 0.65)
		"EXPEDITION":
			return _svg_to_texture("relic_expedition", '<circle cx="32" cy="32" r="20" fill="none" stroke="white" stroke-width="5"/><polygon points="32,12 38,32 32,52 26,32" fill="white" fill-opacity="0.95"/>', 0.65)
		_:
			return _svg_to_texture("relic_combat", '<polygon points="32,8 40,24 56,26 44,38 47,54 32,46 17,54 20,38 8,26 24,24" fill="white" fill-opacity="0.94"/>', 0.65)


func get_tile_emblem_texture(tile_key: String) -> Texture2D:
	match tile_key:
		"tile_wall":
			return _svg_to_texture("tile_wall", '<rect x="10" y="14" width="44" height="36" rx="3" fill="white" fill-opacity="0.45"/><line x1="10" y1="26" x2="54" y2="26" stroke="#10131a" stroke-width="3"/><line x1="10" y1="38" x2="54" y2="38" stroke="#10131a" stroke-width="3"/>', 0.55)
		"tile_boss":
			return get_enemy_emblem_texture("BOSS")
		"tile_outpost":
			return _svg_to_texture("tile_outpost", '<line x1="18" y1="10" x2="18" y2="54" stroke="white" stroke-width="4" stroke-linecap="round"/><polygon points="20,12 50,21 20,30" fill="white" fill-opacity="0.95"/>', 0.55)
		"tile_treasure":
			return _svg_to_texture("tile_treasure", '<rect x="12" y="22" width="40" height="28" rx="4" fill="white" fill-opacity="0.92"/><path d="M12 22 C12 13 52 13 52 22 Z" fill="white" fill-opacity="0.8"/><rect x="28" y="26" width="8" height="10" rx="2" fill="#182030"/>', 0.55)
		"tile_supply":
			return _svg_to_texture("tile_supply", '<rect x="14" y="16" width="36" height="34" rx="4" fill="white" fill-opacity="0.9"/><line x1="14" y1="28" x2="50" y2="28" stroke="#182030" stroke-width="3"/><line x1="32" y1="16" x2="32" y2="50" stroke="#182030" stroke-width="3"/>', 0.55)
		"tile_event":
			return _svg_to_texture("tile_event", '<path d="M24 22 C24 14 40 14 40 22 C40 28 32 30 32 37" stroke="white" stroke-width="6" stroke-linecap="round" fill="none"/><circle cx="32" cy="48" r="4" fill="white"/>', 0.55)
		"tile_portal":
			return _svg_to_texture("tile_portal", '<circle cx="32" cy="32" r="20" stroke="white" stroke-width="5" fill="none"/><circle cx="32" cy="32" r="10" fill="white" fill-opacity="0.85"/>', 0.55)
		"tile_trap":
			return _svg_to_texture("tile_trap", '<polygon points="10,50 18,22 26,50 32,16 38,50 46,22 54,50" fill="white" fill-opacity="0.92"/><rect x="10" y="50" width="44" height="5" fill="white"/>', 0.55)
		"tile_gather":
			return _svg_to_texture("tile_gather", '<polygon points="32,10 14,34 26,34 18,48 46,48 38,34 50,34" fill="white" fill-opacity="0.9"/><rect x="29" y="48" width="6" height="8" fill="white"/>', 0.55)
		"tile_shrine":
			return _svg_to_texture("tile_shrine", '<polygon points="32,10 44,24 38,24 38,44 26,44 26,24 20,24" fill="white" fill-opacity="0.92"/><rect x="16" y="46" width="32" height="8" rx="2" fill="white"/>', 0.55)
		"tile_vault":
			return _svg_to_texture("tile_vault", '<rect x="14" y="16" width="36" height="38" rx="4" fill="white" fill-opacity="0.9"/><circle cx="32" cy="34" r="9" fill="#182030"/><rect x="30" y="34" width="4" height="10" fill="white"/>', 0.55)
		"tile_exit":
			return _svg_to_texture("tile_exit", '<path d="M16 52 V24 C16 14 48 14 48 24 V52 Z" fill="white" fill-opacity="0.9"/><path d="M24 52 V27 C24 21 40 21 40 27 V52 Z" fill="#182030" fill-opacity="0.65"/>', 0.55)
		"tile_player":
			return _svg_to_texture("tile_player", '<polygon points="32,8 39,24 56,26 43,38 46,55 32,46 18,55 21,38 8,26 25,24" fill="white" fill-opacity="0.98"/>', 0.55)
		_:
			return null


func get_element_emblem_texture(element_id: String) -> Texture2D:
	match element_id.strip_edges().to_upper():
		"FIRE":
			return _svg_to_texture("el_fire", '<path d="M32 8 C42 20 50 28 48 42 C46 52 38 56 32 56 C22 56 16 48 16 38 C16 28 24 22 32 8 Z" fill="white" fill-opacity="0.95"/>', 0.5)
		"ICE":
			return _svg_to_texture("el_ice", '<polygon points="32,8 48,22 48,42 32,56 16,42 16,22" fill="white" fill-opacity="0.92"/>', 0.5)
		"LIGHTNING":
			return _svg_to_texture("el_lightning", '<polygon points="36,8 16,35 30,35 26,56 48,28 34,28" fill="white" fill-opacity="0.95"/>', 0.5)
		"EARTH":
			return _svg_to_texture("el_earth", '<polygon points="10,50 26,18 38,34 46,24 54,50" fill="white" fill-opacity="0.92"/>', 0.5)
		"WIND":
			return _svg_to_texture("el_wind", '<path d="M12 24 H44 C50 24 50 14 42 14 M10 34 H50 C56 34 56 44 48 44 M16 44 H36" stroke="white" stroke-width="4.5" stroke-linecap="round" fill="none"/>', 0.5)
		"LIGHT":
			return _svg_to_texture("el_light", '<circle cx="32" cy="32" r="13" fill="white"/><polygon points="32,6 36,16 28,16" fill="white"/><polygon points="32,58 36,48 28,48" fill="white"/><polygon points="6,32 16,28 16,36" fill="white"/><polygon points="58,32 48,28 48,36" fill="white"/>', 0.5)
		"DARK":
			return _svg_to_texture("el_dark", '<path d="M40 12 C24 14 16 28 20 42 C24 52 38 56 48 50 C36 50 28 42 28 30 C28 20 34 15 40 12 Z" fill="white" fill-opacity="0.95"/>', 0.5)
		_:
			return _svg_to_texture("el_none", '<circle cx="32" cy="32" r="14" fill="white" fill-opacity="0.8"/>', 0.5)


# ==========================================
# 오디오(BGM / SFX) 재생 기반 (에셋 배치 시 자동 재생)
# ==========================================
const AUDIO_EXTS: PackedStringArray = ["ogg", "wav", "mp3"]
var _bgm_player: AudioStreamPlayer = null
var _audio_cache: Dictionary = {}
var _current_bgm_key: String = ""


func _ensure_audio_buses_and_players() -> void:
	for bus_name in ["BGM", "SFX"]:
		if AudioServer.get_bus_index(bus_name) == -1:
			var idx: int = AudioServer.bus_count
			AudioServer.add_bus(idx)
			AudioServer.set_bus_name(idx, bus_name)
			AudioServer.set_bus_send(idx, "Master")

	if _bgm_player == null:
		_bgm_player = AudioStreamPlayer.new()
		_bgm_player.name = "GlobalBGMPlayer"
		_bgm_player.bus = "BGM"
		add_child(_bgm_player)


func load_audio_stream(subfolder: String, key: String) -> AudioStream:
	var clean_key: String = key.strip_edges()
	if clean_key.is_empty():
		return null
	var cache_id: String = "%s/%s" % [subfolder, clean_key]
	if _audio_cache.has(cache_id):
		return _audio_cache[cache_id] as AudioStream

	# 1) 외부 교체 표준 경로 우선 탐색 (user://mods/audio -> <실행파일>/data/audio -> res://data/audio)
	var ext_roots: Array[String] = [ProjectSettings.globalize_path("user://mods/audio")]
	if not OS.has_feature("editor"):
		var exe_dir: String = OS.get_executable_path().get_base_dir()
		if not exe_dir.is_empty():
			ext_roots.append(exe_dir.path_join("data/audio"))
	ext_roots.append(ProjectSettings.globalize_path(EXTERNAL_AUDIO_ROOT))

	for root_dir in ext_roots:
		var fs_dirs: PackedStringArray = [root_dir.path_join(subfolder), root_dir] if not subfolder.is_empty() else PackedStringArray([root_dir])
		for d in fs_dirs:
			for ext in AUDIO_EXTS:
				var abs_fp: String = d.path_join("%s.%s" % [clean_key, ext])
				if FileAccess.file_exists(abs_fp):
					var ext_stream: AudioStream = _load_external_audio_stream(abs_fp, ext)
					if ext_stream != null:
						_audio_cache[cache_id] = ext_stream
						return ext_stream

	# 2) 임포트된 리소스 폴백 (res://data/audio -> res://assets/audio)
	var res_dirs: PackedStringArray = [
		EXTERNAL_AUDIO_ROOT.path_join(subfolder),
		EXTERNAL_AUDIO_ROOT,
		ASSET_ROOT.path_join("audio").path_join(subfolder),
		ASSET_ROOT.path_join("audio"),
	]
	for dir_path in res_dirs:
		for ext in AUDIO_EXTS:
			var fp: String = dir_path.path_join("%s.%s" % [clean_key, ext])
			if FileAccess.file_exists(fp) or ResourceLoader.exists(fp):
				var res: Resource = ResourceLoader.load(fp)
				if res is AudioStream:
					_audio_cache[cache_id] = res
					return res as AudioStream
	_audio_cache[cache_id] = null
	return null


func _load_external_audio_stream(abs_path: String, ext: String) -> AudioStream:
	if ext == "ogg" and AudioStreamOggVorbis.has_method("load_from_file"):
		var ogg: Variant = AudioStreamOggVorbis.call("load_from_file", abs_path)
		if ogg is AudioStream:
			return ogg as AudioStream
	elif ext == "wav" and AudioStreamWAV.has_method("load_from_file"):
		var wav: Variant = AudioStreamWAV.call("load_from_file", abs_path)
		if wav is AudioStream:
			return wav as AudioStream
	elif ext == "mp3":
		var f: FileAccess = FileAccess.open(abs_path, FileAccess.READ)
		if f != null:
			var mp3 := AudioStreamMP3.new()
			mp3.data = f.get_buffer(f.get_length())
			f.close()
			return mp3
	return null


func play_bgm(track_key: String) -> void:
	_ensure_audio_buses_and_players()
	if track_key == _current_bgm_key and _bgm_player.playing:
		return
	_current_bgm_key = track_key
	var stream: AudioStream = load_audio_stream("bgm", track_key)
	if stream == null:
		return
	_bgm_player.stream = stream
	_bgm_player.play()


func stop_bgm() -> void:
	_current_bgm_key = ""
	if _bgm_player != null:
		_bgm_player.stop()


func play_sfx(sfx_key: String) -> void:
	var sm: Node = get_node_or_null("/root/SoundManager")
	if sm != null and sm.has_method("play_sfx"):
		sm.call("play_sfx", sfx_key)
