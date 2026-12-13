extends ColorRect
class_name StoryPlayerOverlay
## 데이터 기반 스토리 스크립트 / 컷신 다이얼로그 재생기
## - DataManager.stories (data/stories/*.json)의 steps 배열을 순차·분기 실행
## - 지원 타입: DIALOGUE, NARRATION, CHOICE, LABEL, JUMP, CONDITION_JUMP, EFFECT

signal story_started(story_id: String)
signal story_finished(story_id: String)

const CHARS_PER_SEC: float = 48.0
const AUTO_ADVANCE_DELAY: float = 1.6

var _story: Dictionary = {}
var _steps: Array[Dictionary] = []
var _label_map: Dictionary = {}
var _step_idx: int = 0
var _is_playing: bool = false
var _is_typing: bool = false
var _waiting_choice: bool = false
var _auto_mode: bool = false
var _auto_timer: float = 0.0
var _type_progress: float = 0.0
var _full_text: String = ""
var _history_lines: PackedStringArray = []
var _last_bg_key: String = "management_bg"

var _bg_rect: ColorRect = null
var _title_label: Label = null
var _left_frame: PanelContainer = null
var _left_tex: TextureRect = null
var _right_frame: PanelContainer = null
var _right_tex: TextureRect = null
var _dialogue_panel: PanelContainer = null
var _speaker_label: Label = null
var _body_label: Label = null
var _choices_vbox: VBoxContainer = null
var _next_button: Button = null
var _auto_button: Button = null
var _log_button: Button = null
var _skip_button: Button = null
var _history_overlay: ColorRect = null
var _history_text: RichTextLabel = null


var _choices_scroll: ScrollContainer = null


func _ready() -> void:
	name = "StoryPlayerOverlay"
	set_anchors_preset(Control.PRESET_FULL_RECT)
	color = Color(0.02, 0.03, 0.06, 0.86)
	z_index = 120
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP
	gui_input.connect(_on_dialogue_panel_gui_input)
	_build_ui()


func _input(event: InputEvent) -> void:
	if not visible or not _is_playing:
		return
	if event is InputEventKey:
		var ke: InputEventKey = event
		if ke.pressed and not ke.echo:
			if _history_overlay != null and _history_overlay.visible:
				if ke.keycode == KEY_ESCAPE:
					_history_overlay.visible = false
				get_viewport().set_input_as_handled()
				return
			if ke.keycode == KEY_SPACE or ke.keycode == KEY_ENTER or ke.keycode == KEY_KP_ENTER:
				if not _waiting_choice:
					_on_advance_pressed()
		get_viewport().set_input_as_handled()


func _build_ui() -> void:
	_bg_rect = ColorRect.new()
	_bg_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_bg_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	AssetManager.apply_backdrop(_bg_rect, "management_bg", Color(0.10, 0.12, 0.18, 0.55), Color(0.04, 0.05, 0.09, 0.85), 0.03)
	add_child(_bg_rect)

	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.mouse_filter = Control.MOUSE_FILTER_PASS
	margin.add_theme_constant_override("margin_left", 60)
	margin.add_theme_constant_override("margin_top", 36)
	margin.add_theme_constant_override("margin_right", 60)
	margin.add_theme_constant_override("margin_bottom", 36)
	add_child(margin)

	var root_vbox := VBoxContainer.new()
	root_vbox.mouse_filter = Control.MOUSE_FILTER_PASS
	root_vbox.add_theme_constant_override("separation", 14)
	margin.add_child(root_vbox)

	# 상단 헤더: 컷신 제목 + 컨트롤 버튼
	var top_hbox := HBoxContainer.new()
	top_hbox.add_theme_constant_override("separation", 10)
	root_vbox.add_child(top_hbox)

	_title_label = Label.new()
	_title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_title_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_title_label.add_theme_font_size_override("font_size", 22)
	_title_label.modulate = AssetManager.COL_TEXT_GOLD
	top_hbox.add_child(_title_label)

	_log_button = Button.new()
	_log_button.text = "대사 기록"
	_log_button.custom_minimum_size = Vector2(100, 36)
	AssetManager.style_cta_button(_log_button, "azure", 6)
	_log_button.pressed.connect(_toggle_history)
	top_hbox.add_child(_log_button)

	_auto_button = Button.new()
	_auto_button.text = "자동: OFF"
	_auto_button.custom_minimum_size = Vector2(100, 36)
	AssetManager.style_cta_button(_auto_button, "slate", 6)
	_auto_button.pressed.connect(_toggle_auto_mode)
	top_hbox.add_child(_auto_button)

	_skip_button = Button.new()
	_skip_button.text = "건너뛰기 ▶▶"
	_skip_button.custom_minimum_size = Vector2(124, 36)
	AssetManager.style_cta_button(_skip_button, "crimson", 6)
	_skip_button.pressed.connect(_on_skip_pressed)
	top_hbox.add_child(_skip_button)

	# 중단 스탠딩 / 초상화 영역
	var stage_hbox := HBoxContainer.new()
	stage_hbox.size_flags_vertical = Control.SIZE_EXPAND_FILL
	stage_hbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage_hbox.add_theme_constant_override("separation", 32)
	stage_hbox.alignment = BoxContainer.ALIGNMENT_CENTER
	root_vbox.add_child(stage_hbox)

	_left_frame = _make_portrait_slot()
	_left_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_left_tex = _left_frame.get_meta("tex") as TextureRect
	stage_hbox.add_child(_left_frame)

	var stage_spacer := Control.new()
	stage_spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stage_spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stage_hbox.add_child(stage_spacer)

	_right_frame = _make_portrait_slot()
	_right_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_right_tex = _right_frame.get_meta("tex") as TextureRect
	stage_hbox.add_child(_right_frame)

	# 선택지 컨테이너 (ScrollContainer 래핑)
	_choices_scroll = ScrollContainer.new()
	_choices_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_choices_scroll.custom_minimum_size = Vector2(0, 150)
	_choices_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_choices_scroll.follow_focus = false
	_choices_scroll.visible = false
	root_vbox.add_child(_choices_scroll)

	_choices_vbox = VBoxContainer.new()
	_choices_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_choices_vbox.add_theme_constant_override("separation", 8)
	_choices_vbox.visible = false
	_choices_scroll.add_child(_choices_vbox)

	# 하단 대사 상자
	_dialogue_panel = PanelContainer.new()
	_dialogue_panel.custom_minimum_size = Vector2(0, 220)
	_dialogue_panel.add_theme_stylebox_override(
		"panel",
		AssetManager.make_panel_style(Color(0.07, 0.09, 0.14, 0.96), AssetManager.COL_BORDER_GOLD, 12, 2, 18)
	)
	_dialogue_panel.gui_input.connect(_on_dialogue_panel_gui_input)
	root_vbox.add_child(_dialogue_panel)

	var d_vbox := VBoxContainer.new()
	d_vbox.add_theme_constant_override("separation", 10)
	_dialogue_panel.add_child(d_vbox)

	_speaker_label = Label.new()
	_speaker_label.add_theme_font_size_override("font_size", 20)
	_speaker_label.modulate = Color(1.0, 0.88, 0.48)
	d_vbox.add_child(_speaker_label)

	_body_label = Label.new()
	_body_label.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_body_label.add_theme_font_size_override("font_size", 18)
	_body_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	d_vbox.add_child(_body_label)

	var foot_hbox := HBoxContainer.new()
	foot_hbox.alignment = BoxContainer.ALIGNMENT_END
	d_vbox.add_child(foot_hbox)

	_next_button = Button.new()
	_next_button.text = "다음 ▼"
	_next_button.custom_minimum_size = Vector2(140, 38)
	AssetManager.style_cta_button(_next_button, "gold", 7)
	_next_button.pressed.connect(_on_advance_pressed)
	foot_hbox.add_child(_next_button)

	# 대사 기록 오버레이
	_history_overlay = ColorRect.new()
	_history_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_history_overlay.color = Color(0.03, 0.04, 0.08, 0.92)
	_history_overlay.visible = false
	_history_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	_history_overlay.gui_input.connect(func(ev: InputEvent) -> void:
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			_history_overlay.visible = false
	)
	add_child(_history_overlay)

	var h_center := CenterContainer.new()
	h_center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_history_overlay.add_child(h_center)

	var h_panel := PanelContainer.new()
	h_panel.custom_minimum_size = Vector2(880, 560)
	h_panel.add_theme_stylebox_override(
		"panel",
		AssetManager.make_panel_style(Color(0.09, 0.11, 0.17, 0.98), AssetManager.COL_BORDER_GOLD, 10, 2, 16)
	)
	h_center.add_child(h_panel)

	var hv := VBoxContainer.new()
	hv.add_theme_constant_override("separation", 10)
	h_panel.add_child(hv)

	var h_title := Label.new()
	h_title.text = "스토리 대사 기록"
	h_title.add_theme_font_size_override("font_size", 18)
	hv.add_child(h_title)

	_history_text = RichTextLabel.new()
	_history_text.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_history_text.bbcode_enabled = false
	hv.add_child(_history_text)

	var h_close := Button.new()
	h_close.text = "닫기"
	h_close.custom_minimum_size = Vector2(140, 38)
	AssetManager.style_cta_button(h_close, "slate", 7)
	h_close.pressed.connect(func() -> void: _history_overlay.visible = false)
	hv.add_child(h_close)


func _make_portrait_slot() -> PanelContainer:
	var frame := PanelContainer.new()
	frame.custom_minimum_size = Vector2(240, 260)
	frame.size_flags_vertical = Control.SIZE_SHRINK_END
	frame.add_theme_stylebox_override(
		"panel",
		AssetManager.make_panel_style(Color(0.08, 0.10, 0.16, 0.85), AssetManager.COL_BORDER, 10, 2, 10)
	)
	var tex := TextureRect.new()
	tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tex.set_anchors_preset(Control.PRESET_FULL_RECT)
	frame.add_child(tex)
	frame.set_meta("tex", tex)
	frame.visible = false
	return frame


func _process(delta: float) -> void:
	if not visible or not _is_playing:
		return
	if _is_typing:
		_type_progress += delta * CHARS_PER_SEC
		var next_vis: int = mini(_full_text.length(), int(_type_progress))
		_body_label.visible_characters = next_vis
		if next_vis >= _full_text.length():
			_is_typing = false
			_body_label.visible_characters = -1
			_auto_timer = 0.0
	elif _auto_mode and not _waiting_choice and not _history_overlay.visible:
		_auto_timer += delta
		if _auto_timer >= AUTO_ADVANCE_DELAY:
			_auto_timer = 0.0
			_advance_to_next_step()


func is_playing() -> bool:
	return _is_playing


func play_story_by_id(story_id: String) -> bool:
	var st: Dictionary = DataManager.get_story(story_id)
	if st.is_empty():
		return false
	return play_story(st)


func play_story(story_data: Dictionary) -> bool:
	var raw_steps: Array = story_data.get("steps", [])
	if raw_steps.is_empty():
		return false

	_story = story_data
	_steps.clear()
	_label_map.clear()
	for i in range(raw_steps.size()):
		var st: Dictionary = raw_steps[i]
		_steps.append(st)
		if str(st.get("type", "")).to_upper() == "LABEL":
			var lname: String = str(st.get("name", "")).strip_edges()
			if not lname.is_empty():
				_label_map[lname] = i

	_step_idx = 0
	_is_playing = true
	_is_typing = false
	_waiting_choice = false
	_auto_timer = 0.0
	_history_lines.clear()
	_history_overlay.visible = false
	_left_frame.visible = false
	_right_frame.visible = false
	_choices_vbox.visible = false
	if _choices_scroll != null:
		_choices_scroll.visible = false
	_title_label.text = str(_story.get("title", "스토리"))
	visible = true

	var sid: String = str(_story.get("id", ""))
	story_started.emit(sid)
	_process_current_step()
	return true


func _process_current_step() -> void:
	var guard: int = 0
	while _step_idx < _steps.size() and guard < 128:
		guard += 1
		var step: Dictionary = _steps[_step_idx]
		var s_type: String = str(step.get("type", "DIALOGUE")).strip_edges().to_upper()
		_apply_step_backdrop(step)

		match s_type:
			"LABEL":
				_step_idx += 1
				continue
			"JUMP":
				var target_lbl: String = str(step.get("target", "")).strip_edges()
				if _label_map.has(target_lbl):
					_step_idx = int(_label_map[target_lbl]) + 1
				else:
					_step_idx += 1
				continue
			"CONDITION_JUMP":
				if _evaluate_step_condition(step):
					var c_target: String = str(step.get("target", "")).strip_edges()
					if _label_map.has(c_target):
						_step_idx = int(_label_map[c_target]) + 1
						continue
				_step_idx += 1
				continue
			"EFFECT":
				_execute_step_effect(step)
				_step_idx += 1
				continue
			"NARRATION":
				_show_dialogue_line("", "", "", str(step.get("text", "")), true)
				return
			"CHOICE":
				_show_choice_step(step)
				return
			_:
				var spk: String = str(step.get("speaker", "???"))
				var pid: String = str(step.get("portrait_id", "")).strip_edges()
				var side: String = str(step.get("side", "LEFT")).strip_edges().to_upper()
				_show_dialogue_line(spk, pid, side, str(step.get("text", "")), false)
				return

	_finish_story()


func _apply_step_backdrop(step: Dictionary) -> void:
	var bg_key: String = str(step.get("bg_key", "")).strip_edges()
	if not bg_key.is_empty() and bg_key != _last_bg_key:
		_last_bg_key = bg_key
		AssetManager.apply_backdrop(_bg_rect, bg_key, Color(0.10, 0.12, 0.18, 0.65), Color(0.04, 0.05, 0.09, 0.88), 0.03)
	var bgm_key: String = str(step.get("bgm", "")).strip_edges()
	if not bgm_key.is_empty():
		AssetManager.play_bgm(bgm_key)
	var sfx_key: String = str(step.get("sfx", "")).strip_edges()
	if not sfx_key.is_empty() and SoundManager != null:
		SoundManager.play_sfx(sfx_key)


func _evaluate_step_condition(step: Dictionary) -> bool:
	var req_flag: String = str(step.get("flag", "")).strip_edges()
	if not req_flag.is_empty() and not bool(GlobalData.get_story_flag(req_flag, false)):
		return false
	var req_hero: String = str(step.get("has_hero_id", "")).strip_edges()
	if not req_hero.is_empty() and not GlobalData.has_hero_id_in_roster(req_hero):
		return false
	var min_day: int = int(step.get("min_day", 0))
	if min_day > 0 and GlobalData.current_day < min_day:
		return false
	return true


func _execute_step_effect(step: Dictionary) -> void:
	var raw_deltas: Variant = step.get("deltas", {})
	if typeof(raw_deltas) == TYPE_DICTIONARY and not (raw_deltas as Dictionary).is_empty():
		GlobalData.apply_deltas(raw_deltas as Dictionary)
	if int(step.get("unrest", 0)) != 0:
		GlobalData.add_rebellion_risk(int(step.get("unrest", 0)))
	var set_flag: String = str(step.get("set_flag", "")).strip_edges()
	if not set_flag.is_empty():
		GlobalData.set_story_flag(set_flag, true)
	GlobalData.grant_event_rewards(step)


func _show_dialogue_line(speaker: String, portrait_id: String, side: String, line_text: String, is_narration: bool) -> void:
	_waiting_choice = false
	_choices_vbox.visible = false
	if _choices_scroll != null:
		_choices_scroll.visible = false
	_next_button.visible = true

	if is_narration:
		_speaker_label.text = "[나레이션]"
		_speaker_label.modulate = Color(0.76, 0.84, 0.96)
		_left_frame.modulate = Color(0.60, 0.62, 0.68, 0.72)
		_right_frame.modulate = Color(0.60, 0.62, 0.68, 0.72)
	else:
		_speaker_label.text = speaker
		_speaker_label.modulate = Color(1.0, 0.88, 0.48)
		_update_portrait_slot(side, portrait_id)

	_full_text = line_text
	_body_label.text = line_text
	_body_label.visible_characters = 0
	_type_progress = 0.0
	_is_typing = true
	_auto_timer = 0.0
	_history_lines.append(("%s: %s" % [speaker, line_text]) if not is_narration else line_text)


func _update_portrait_slot(side: String, portrait_id: String) -> void:
	var is_right: bool = (side == "RIGHT")
	var active_frame: PanelContainer = _right_frame if is_right else _left_frame
	var active_tex: TextureRect = _right_tex if is_right else _left_tex
	var other_frame: PanelContainer = _left_frame if is_right else _right_frame

	if not portrait_id.is_empty():
		var h_tpl: Dictionary = DataManager.get_hero_template(portrait_id)
		var tex: Texture2D = null
		if not h_tpl.is_empty():
			tex = AssetManager.get_hero_portrait(h_tpl)
		else:
			tex = AssetManager.get_texture("heroes/portraits", portrait_id)
			if tex == null:
				tex = AssetManager.get_job_emblem_texture("특수")
		active_tex.texture = tex
		active_frame.visible = (tex != null)
	active_frame.modulate = Color.WHITE
	other_frame.modulate = Color(0.55, 0.58, 0.65, 0.75)


func _show_choice_step(step: Dictionary) -> void:
	_waiting_choice = true
	_is_typing = false
	_next_button.visible = false

	var spk: String = str(step.get("speaker", "선택"))
	var pid: String = str(step.get("portrait_id", "")).strip_edges()
	var side: String = str(step.get("side", "LEFT")).strip_edges().to_upper()
	_speaker_label.text = spk
	_update_portrait_slot(side, pid)
	_full_text = str(step.get("text", "어떻게 결정하시겠습니까?"))
	_body_label.text = _full_text
	_body_label.visible_characters = -1

	GlobalData.clear_children(_choices_vbox)

	var opts: Array = step.get("options", [])
	for raw_opt in opts:
		if typeof(raw_opt) != TYPE_DICTIONARY:
			continue
		var opt: Dictionary = raw_opt
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(0, 44)
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		btn.add_theme_font_size_override("font_size", 15)
		btn.text = str(opt.get("label", opt.get("text", "선택")))
		var req_f: String = str(opt.get("require_flag", "")).strip_edges()
		if not req_f.is_empty() and not bool(GlobalData.get_story_flag(req_f, false)):
			btn.disabled = true
			btn.text += " [조건 미달]"
		btn.pressed.connect(_on_choice_option_pressed.bind(opt))
		_choices_vbox.add_child(btn)
	_choices_vbox.visible = true
	if _choices_scroll != null:
		_choices_scroll.visible = true


func _on_choice_option_pressed(opt: Dictionary) -> void:
	_history_lines.append("▶ [선택] %s" % str(opt.get("label", opt.get("text", ""))))
	_execute_step_effect(opt)
	_waiting_choice = false
	_choices_vbox.visible = false
	if _choices_scroll != null:
		_choices_scroll.visible = false
	var jump_lbl: String = str(opt.get("jump_label", "")).strip_edges()
	if not jump_lbl.is_empty() and _label_map.has(jump_lbl):
		_step_idx = int(_label_map[jump_lbl]) + 1
	else:
		_step_idx += 1
	_process_current_step()


func _on_dialogue_panel_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_on_advance_pressed()


func _on_advance_pressed() -> void:
	if not _is_playing or _waiting_choice:
		return
	if _is_typing:
		_is_typing = false
		_body_label.visible_characters = -1
		return
	_advance_to_next_step()


func _advance_to_next_step() -> void:
	_step_idx += 1
	_process_current_step()


func _toggle_auto_mode() -> void:
	_auto_mode = not _auto_mode
	_auto_button.text = "자동: ON" if _auto_mode else "자동: OFF"
	_auto_button.modulate = Color(0.55, 0.95, 0.65) if _auto_mode else Color.WHITE


func _toggle_history() -> void:
	_history_text.text = "\n\n".join(_history_lines) if not _history_lines.is_empty() else "아직 대사 기록이 없습니다."
	_history_overlay.visible = not _history_overlay.visible


func stop_story() -> void:
	_is_playing = false
	_is_typing = false
	_waiting_choice = false
	_auto_timer = 0.0
	_step_idx = 0
	_steps.clear()
	_label_map.clear()
	_story = {}
	if _history_overlay != null:
		_history_overlay.visible = false
	if _choices_scroll != null:
		_choices_scroll.visible = false
	visible = false


func _on_skip_pressed() -> void:
	if not _is_playing:
		return
	if _waiting_choice:
		return
	# LABEL / JUMP / CONDITION_JUMP 제어 흐름을 동일하게 해석하며 EFFECT를 안전 적용, CHOICE에서 정지
	var guard: int = 0
	while _step_idx < _steps.size() and guard < 256:
		guard += 1
		var st: Dictionary = _steps[_step_idx]
		var st_t: String = str(st.get("type", "DIALOGUE")).strip_edges().to_upper()
		match st_t:
			"LABEL":
				_step_idx += 1
			"JUMP":
				var target_lbl: String = str(st.get("target", "")).strip_edges()
				if _label_map.has(target_lbl):
					_step_idx = int(_label_map[target_lbl]) + 1
				else:
					_step_idx += 1
			"CONDITION_JUMP":
				if _evaluate_step_condition(st):
					var c_target: String = str(st.get("target", "")).strip_edges()
					if _label_map.has(c_target):
						_step_idx = int(_label_map[c_target]) + 1
						continue
				_step_idx += 1
			"EFFECT":
				_execute_step_effect(st)
				_step_idx += 1
			"CHOICE":
				_apply_step_backdrop(st)
				_show_choice_step(st)
				return
			_:
				_step_idx += 1
	_finish_story()


func _finish_story() -> void:
	var sid: String = str(_story.get("id", ""))
	if bool(_story.get("play_once", true)) and not sid.is_empty():
		GlobalData.mark_story_played(sid)
	_is_playing = false
	_is_typing = false
	_waiting_choice = false
	visible = false
	story_finished.emit(sid)
