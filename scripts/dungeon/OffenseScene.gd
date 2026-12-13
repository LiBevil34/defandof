extends Control
## 오펜스(DUNGEON) 페이즈용 3x3 그리드 턴제 전투 프로토타입
## - 아군/적군 각 3x3(전열/중위/후열) 배치
## - 속도(Speed) 순 행동 큐 및 열 붕괴(Rank Collapse) 타겟팅
## - CombatCalculator(확정 데미지), StatusEffectManager(버프/디버프/DoT/CC/보호막), 조립식 스킬(skills.json) 연동

signal battle_finished(victory: bool)
signal map_return_requested(victory: bool, is_boss: bool)
signal retreat_requested()
signal multi_wave_finished(outcome: String, cleared_waves: int, total_waves: int, reward_summary: Dictionary)

@export var embedded_in_map: bool = false

enum Team {
	ALLY,
	ENEMY,
}

enum Rank {
	FRONT = 0,
	MIDDLE = 1,
	BACK = 2,
}

const RANK_NAMES: Dictionary = {
	Rank.FRONT: "전열",
	Rank.MIDDLE: "중열",
	Rank.BACK: "후열",
}

const GRID_ROWS: int = 3
const GRID_COLS: int = 3

# --- 색상 팔레트 (ColorRect용) ---
const COLOR_EMPTY_SLOT := Color(0.14, 0.15, 0.18, 1.0)
const COLOR_ALLY_NORMAL := Color(0.18, 0.36, 0.62, 1.0)
const COLOR_ALLY_HEALABLE := Color(0.18, 0.58, 0.42, 1.0)
const COLOR_ENEMY_NORMAL := Color(0.50, 0.20, 0.22, 1.0)
const COLOR_ENEMY_TARGETABLE := Color(0.78, 0.24, 0.22, 1.0)
const COLOR_ENEMY_SKILL_TARGET := Color(0.86, 0.42, 0.16, 1.0)
const COLOR_ENEMY_BLOCKED := Color(0.28, 0.16, 0.18, 1.0)
const COLOR_ACTIVE_TURN := Color(0.85, 0.68, 0.16, 1.0)
const COLOR_DEAD_UNIT := Color(0.18, 0.18, 0.20, 0.7)
const COLOR_HP_BG := Color(0.08, 0.08, 0.10, 1.0)
const COLOR_HP_ALLY := Color(0.25, 0.82, 0.45, 1.0)
const COLOR_HP_ENEMY := Color(0.92, 0.32, 0.28, 1.0)

@onready var bg_color_rect: ColorRect = %BgColorRect
@onready var title_label: Label = %TitleLabel
@onready var wave_badge_panel: PanelContainer = %WaveBadgePanel
@onready var wave_badge_label: Label = %WaveBadgeLabel
@onready var round_label: Label = %RoundLabel
@onready var turn_queue_label: Label = %TurnQueueLabel
@onready var frontline_status_label: Label = %FrontlineStatusLabel
@onready var boss_hud_panel: PanelContainer = %BossHudPanel
@onready var boss_name_label: Label = %BossNameLabel
@onready var boss_elem_badge_label: Label = %BossElemBadgeLabel
@onready var boss_cc_resist_label: Label = %BossCcResistLabel
@onready var boss_phase_badge_label: Label = %BossPhaseBadgeLabel
@onready var boss_hp_fill: ColorRect = %BossHpFill
@onready var boss_shield_fill: ColorRect = %BossShieldFill
@onready var boss_enrage_tick: ColorRect = %BossEnrageTick
@onready var boss_hp_text_label: Label = %BossHpTextLabel
@onready var combat_log_label: Label = %CombatLogLabel
@onready var ally_grid: GridContainer = %AllyGrid
@onready var enemy_grid: GridContainer = %EnemyGrid
@onready var skill_action_button: Button = %SkillActionButton
@onready var skill2_action_button: Button = %Skill2ActionButton
@onready var ultimate_action_button: Button = %UltimateActionButton
@onready var guard_action_button: Button = %GuardActionButton
@onready var move_action_button: Button = %MoveActionButton
@onready var auto_battle_button: Button = %AutoBattleButton
@onready var battle_detail_button: Button = %BattleDetailButton
@onready var element_chart_button: Button = %ElementChartButton
@onready var speed_button: Button = %SpeedButton
@onready var item_action_button: Button = %ItemActionButton
@onready var item_overlay: ColorRect = %ItemOverlay
@onready var combat_items_vbox: VBoxContainer = %CombatItemsVBox
@onready var item_overlay_close_button: Button = %ItemOverlayCloseButton
@onready var victory_overlay: ColorRect = %VictoryOverlay
@onready var victory_title_label: Label = %VictoryTitleLabel
@onready var victory_summary_label: Label = %VictorySummaryLabel
@onready var victory_report_button: Button = %VictoryReportButton
@onready var victory_direct_return_button: Button = %VictoryDirectReturnButton
@onready var victory_prep_button: Button = %VictoryPrepButton
@onready var wave_intermission_overlay: ColorRect = %WaveIntermissionOverlay
@onready var wave_intermission_title_label: Label = %WaveIntermissionTitleLabel
@onready var wave_intermission_next_label: Label = %WaveIntermissionNextLabel
@onready var wave_intermission_loot_label: Label = %WaveIntermissionLootLabel
@onready var wave_intermission_party_vbox: VBoxContainer = %WaveIntermissionPartyVBox
@onready var wave_next_button: Button = %WaveNextButton
@onready var wave_prep_button: Button = %WavePrepButton
@onready var wave_retreat_button: Button = %WaveRetreatButton
@onready var post_prep_overlay: ColorRect = %PostPrepOverlay
@onready var post_prep_title_label: Label = %PostPrepTitleLabel
@onready var post_prep_hero_hbox: HBoxContainer = %PostPrepHeroHBox
@onready var post_prep_items_vbox: VBoxContainer = %PostPrepItemsVBox
@onready var post_prep_status_label: Label = %PostPrepStatusLabel
@onready var post_prep_done_button: Button = %PostPrepDoneButton
@onready var restart_button: Button = %RestartButton
@onready var finish_phase_button: Button = %FinishPhaseButton

var _units: Array[Dictionary] = []
var _slot_views: Dictionary = {
	Team.ALLY: {},
	Team.ENEMY: {},
}

var _turn_queue: Array[Dictionary] = []
var _active_unit: Dictionary = {}
var _round_number: int = 1
var _battle_over: bool = false
var _is_busy: bool = false
var _next_unit_id: int = 1
var _is_boss_battle: bool = false
var _true_boss_defeated_in_battle: bool = false
var _is_elite_battle: bool = false
var _encounter_type: String = "NORMAL"
var _last_victory: bool = false
var _atk_bonus: int = 0
var _hp_bonus: int = 0
var _spd_bonus: int = 0
var _enemy_stat_mult: float = 1.0
var _skill_targeting_mode: bool = false
var _selected_skill_slot: String = "active1"
var _item_targeting_mode: bool = false
var _move_targeting_mode: bool = false
var _has_moved_this_turn: bool = false
var _pending_item_id: String = ""
var _prep_target_hero_uid: int = -1
var _auto_turn_seq: int = 0
var _is_ally_auto_pending: bool = false
var _floating_layer: Control = null
var _element_chart_overlay: ColorRect = null
var _battle_detail_overlay: ColorRect = null
var _battle_detail_body_label: Label = null
const ATB_THRESHOLD: float = 100.0
var _turn_counter: int = 0
var _ranger_danger_sense_active: bool = false
var _turn_order_bar_hbox: HBoxContainer = null
var _hovered_team: int = -1
var _hovered_slot: Vector2i = Vector2i(-1, -1)
var _hovered_skill_slot: String = ""
var retreat_button: Button = null

# --- 다중 웨이브 연속전투 상태 ---
var _battle_context: Dictionary = {}
var _active_env_gimmick: Dictionary = {}
var _waves: Array[Dictionary] = []
var _is_multi_wave: bool = false
var _current_wave_index: int = 0
var _cleared_waves_count: int = 0
var _is_wave_transitioning: bool = false
var _wave_transition_seq: int = 0
var _battle_outcome: String = "" # "", "VICTORY", "DEFEAT", "RETREAT"
var _encounter_name: String = ""
var _accumulated_wave_loot: Dictionary = {"gold": 0, "materials": 0, "fine_food": 0, "exp": 0}
var _multi_wave_safe_pos: Vector2i = Vector2i(-1, -1)
var _has_multi_wave_safe_pos: bool = false
var _prep_mode: String = "POST_BATTLE" # "POST_BATTLE" | "INTERMISSION"
var _prep_tab_mode: String = "ITEMS" # "ITEMS" | "FORMATION" | "EQUIP"
var _prep_tabs_hbox: HBoxContainer = null
var _prep_tab_buttons: Dictionary = {}

# --- 보스 2페이즈 광폭화 연출 배너 & 궁극기 컷인 배너 ---
var _ult_cutin_panel: PanelContainer = null
var _ult_cutin_title_lbl: Label = null
var _ult_cutin_body_lbl: Label = null
var _ult_cutin_seq: int = 0
var _boss_alert_panel: PanelContainer = null
var _boss_alert_title_lbl: Label = null
var _boss_alert_body_lbl: Label = null
var _boss_alert_seq: int = 0

# --- 공용 전투 결과 리포트 누적 통계 (단일전/연속전투 전체 웨이브 누적) ---
var _combat_stats_by_key: Dictionary = {}
var _last_combat_report_stats: Array = []
var _last_combat_report_title: String = ""
var _last_combat_report_subtitle: String = ""


func _ready() -> void:
	AssetManager.apply_backdrop(bg_color_rect, "offense_bg", Color(0.10, 0.11, 0.17), Color(0.05, 0.05, 0.08), 0.04)
	skill_action_button.pressed.connect(_on_skill_slot_pressed.bind("active1"))
	skill2_action_button.pressed.connect(_on_skill_slot_pressed.bind("active2"))
	ultimate_action_button.pressed.connect(_on_skill_slot_pressed.bind("ultimate"))
	skill_action_button.mouse_entered.connect(_on_skill_button_hovered.bind("active1"))
	skill_action_button.mouse_exited.connect(_on_skill_button_unhovered)
	skill2_action_button.mouse_entered.connect(_on_skill_button_hovered.bind("active2"))
	skill2_action_button.mouse_exited.connect(_on_skill_button_unhovered)
	ultimate_action_button.mouse_entered.connect(_on_skill_button_hovered.bind("ultimate"))
	ultimate_action_button.mouse_exited.connect(_on_skill_button_unhovered)
	guard_action_button.pressed.connect(_on_guard_action_pressed)
	move_action_button.pressed.connect(_on_move_action_pressed)
	item_action_button.pressed.connect(_on_item_action_pressed)
	item_overlay_close_button.pressed.connect(_close_item_overlay)
	victory_report_button.pressed.connect(_on_open_combat_report_pressed)
	victory_direct_return_button.pressed.connect(_on_finish_phase_pressed)
	victory_prep_button.pressed.connect(_open_post_prep_overlay)
	wave_next_button.pressed.connect(_on_wave_next_pressed)
	wave_prep_button.pressed.connect(_on_wave_prep_pressed)
	wave_retreat_button.pressed.connect(_on_wave_retreat_pressed)
	post_prep_done_button.pressed.connect(_on_post_prep_done_pressed)
	auto_battle_button.pressed.connect(_on_auto_battle_pressed)
	speed_button.pressed.connect(_on_speed_pressed)
	GlobalData.battle_settings_changed.connect(_sync_battle_control_buttons)
	restart_button.pressed.connect(func() -> void:
		if get_tree().current_scene != self:
			return
		start_battle(_is_boss_battle, _atk_bonus, _hp_bonus, _is_elite_battle, _encounter_type, _enemy_stat_mult, _battle_context)
	)
	restart_button.visible = (get_tree().current_scene == self)
	finish_phase_button.pressed.connect(_on_finish_phase_pressed)

	_build_grid_ui(Team.ALLY, ally_grid)
	_build_grid_ui(Team.ENEMY, enemy_grid)

	_floating_layer = Control.new()
	_floating_layer.name = "FloatingTextLayer"
	_floating_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	_floating_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_floating_layer.z_index = 60
	add_child(_floating_layer)
	_build_boss_alert_banner()

	_element_chart_overlay = CombatFeedbackUI.create_element_chart_overlay(self)
	element_chart_button.pressed.connect(_element_chart_overlay.show)
	_build_battle_detail_overlay()
	battle_detail_button.pressed.connect(_open_battle_detail_overlay)
	GlobalData.register_blocking_overlay(item_overlay)
	GlobalData.register_blocking_overlay(victory_overlay)
	GlobalData.register_blocking_overlay(wave_intermission_overlay)
	GlobalData.register_blocking_overlay(post_prep_overlay)
	GlobalData.register_blocking_overlay(_element_chart_overlay)
	GlobalData.register_blocking_overlay(_battle_detail_overlay)
	frontline_status_label.gui_input.connect(_on_battle_header_gui_input)
	turn_queue_label.gui_input.connect(_on_battle_header_gui_input)
	_build_turn_order_bar()

	var top_ctrl_parent := speed_button.get_parent()
	if top_ctrl_parent != null:
		retreat_button = Button.new()
		retreat_button.name = "RetreatButton"
		retreat_button.text = "전술 후퇴"
		retreat_button.custom_minimum_size = Vector2(96, 36)
		retreat_button.tooltip_text = "전투를 중단하고 파티 피로도 +6 페널티와 함께 직전 안전 지점으로 후퇴합니다."
		retreat_button.pressed.connect(_on_retreat_pressed)
		top_ctrl_parent.add_child(retreat_button)
		top_ctrl_parent.move_child(retreat_button, speed_button.get_index() + 1)

	_apply_offense_ui_polish()
	_sync_battle_control_buttons()

	if not embedded_in_map:
		GlobalData.phase_changed.connect(_on_phase_changed)
		start_battle()


func _unhandled_input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	if GlobalData.is_detail_popup_visible() or GlobalData.is_relic_draft_visible() or GlobalData.is_combat_report_visible():
		return
	if event is InputEventKey and event.pressed and not event.echo:
		var kev: InputEventKey = event
		if kev.keycode == KEY_ESCAPE and post_prep_overlay.visible and _prep_mode == "INTERMISSION":
			_on_post_prep_done_pressed()
			get_viewport().set_input_as_handled()
			return
	if _battle_over or _is_wave_transitioning or wave_intermission_overlay.visible or victory_overlay.visible or post_prep_overlay.visible:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		var kev: InputEventKey = event
		if kev.keycode == KEY_ESCAPE:
			if item_overlay.visible:
				_close_item_overlay()
				get_viewport().set_input_as_handled()
				return
			if _element_chart_overlay != null and _element_chart_overlay.visible:
				_element_chart_overlay.hide()
				get_viewport().set_input_as_handled()
				return
			if _battle_detail_overlay != null and _battle_detail_overlay.visible:
				_battle_detail_overlay.hide()
				get_viewport().set_input_as_handled()
				return
	if GlobalData.is_blocking_overlay_visible():
		return
	if event is InputEventKey and event.pressed and not event.echo:
		var kev: InputEventKey = event
		if kev.keycode == KEY_ESCAPE:
			if _skill_targeting_mode or _move_targeting_mode or _item_targeting_mode:
				_skill_targeting_mode = false
				_move_targeting_mode = false
				_item_targeting_mode = false
				_pending_item_id = ""
				_set_log("대상 지정을 취소하고 기본 행동 모드로 돌아왔습니다.")
				_refresh_ui()
				get_viewport().set_input_as_handled()
				return
		if not _active_unit.is_empty() and _active_unit["team"] == Team.ALLY:
			match kev.keycode:
				KEY_1:
					_on_skill_slot_pressed("active1")
					get_viewport().set_input_as_handled()
				KEY_2:
					_on_skill_slot_pressed("active2")
					get_viewport().set_input_as_handled()
				KEY_3, KEY_R:
					_on_skill_slot_pressed("ultimate")
					get_viewport().set_input_as_handled()
				KEY_G:
					_on_guard_action_pressed()
					get_viewport().set_input_as_handled()
				KEY_V:
					_on_move_action_pressed()
					get_viewport().set_input_as_handled()


func _apply_offense_ui_polish() -> void:
	var header_bg: ColorRect = get_node_or_null("MarginContainer/MainVBox/HeaderBox/HeaderBg") as ColorRect
	var header_box: Control = get_node_or_null("MarginContainer/MainVBox/HeaderBox") as Control
	if header_box != null and header_bg != null and not header_box.has_node("HeaderFrame"):
		header_bg.color = Color(0, 0, 0, 0)
		var frame := Panel.new()
		frame.name = "HeaderFrame"
		frame.set_anchors_preset(Control.PRESET_FULL_RECT)
		frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
		frame.add_theme_stylebox_override("panel", AssetManager.make_panel_style(Color(0.08, 0.10, 0.16, 0.96), AssetManager.COL_BORDER_GOLD, 10, 2, 0))
		header_box.add_child(frame)
		header_box.move_child(frame, header_bg.get_index() + 1)

	var log_bg: ColorRect = get_node_or_null("MarginContainer/MainVBox/LogBox/LogBg") as ColorRect
	var log_box: Control = get_node_or_null("MarginContainer/MainVBox/LogBox") as Control
	if log_box != null and log_bg != null and not log_box.has_node("LogFrame"):
		log_bg.color = Color(0, 0, 0, 0)
		var lframe := Panel.new()
		lframe.name = "LogFrame"
		lframe.set_anchors_preset(Control.PRESET_FULL_RECT)
		lframe.mouse_filter = Control.MOUSE_FILTER_IGNORE
		lframe.add_theme_stylebox_override("panel", AssetManager.make_panel_style(Color(0.07, 0.09, 0.14, 0.94), AssetManager.COL_BORDER, 8, 1, 0))
		log_box.add_child(lframe)
		log_box.move_child(lframe, log_bg.get_index() + 1)

	var divider: ColorRect = get_node_or_null("MarginContainer/MainVBox/ArenaHBox/CenterDivider") as ColorRect
	if divider != null:
		divider.color = Color(0.75, 0.60, 0.30, 0.55)

	AssetManager.style_cta_button(battle_detail_button, "slate", 6)
	AssetManager.style_cta_button(element_chart_button, "azure", 6)
	AssetManager.style_cta_button(retreat_button, "crimson", 6)
	AssetManager.style_cta_button(skill_action_button, "azure", 7)
	AssetManager.style_cta_button(skill2_action_button, "azure", 7)
	AssetManager.style_cta_button(ultimate_action_button, "gold", 7)
	AssetManager.style_cta_button(guard_action_button, "slate", 7)
	AssetManager.style_cta_button(move_action_button, "slate", 7)
	AssetManager.style_cta_button(item_action_button, "emerald", 7)
	AssetManager.style_cta_button(victory_report_button, "azure", 8)
	AssetManager.style_cta_button(victory_direct_return_button, "gold", 8)
	AssetManager.style_cta_button(victory_prep_button, "emerald", 8)
	AssetManager.style_cta_button(wave_next_button, "gold", 8)
	AssetManager.style_cta_button(wave_prep_button, "emerald", 8)
	AssetManager.style_cta_button(wave_retreat_button, "crimson", 8)
	AssetManager.style_cta_button(post_prep_done_button, "gold", 8)
	AssetManager.style_cta_button(finish_phase_button, "gold", 7)

	wave_badge_panel.add_theme_stylebox_override(
		"panel",
		AssetManager.make_panel_style(Color(0.24, 0.18, 0.08, 0.96), AssetManager.COL_BORDER_GOLD, 6, 2, 4)
	)
	boss_hud_panel.add_theme_stylebox_override(
		"panel",
		AssetManager.make_panel_style(Color(0.18, 0.07, 0.10, 0.96), Color(0.96, 0.36, 0.30, 0.95), 8, 2, 0)
	)
	var wi_panel: PanelContainer = get_node_or_null("WaveIntermissionOverlay/CenterContainer/Panel") as PanelContainer
	if wi_panel != null:
		wi_panel.add_theme_stylebox_override(
			"panel",
			AssetManager.make_panel_style(Color(0.08, 0.10, 0.16, 0.98), AssetManager.COL_BORDER_GOLD, 10, 2, 0)
		)
	var vic_panel: PanelContainer = get_node_or_null("VictoryOverlay/CenterContainer/Panel") as PanelContainer
	if vic_panel != null:
		vic_panel.add_theme_stylebox_override(
			"panel",
			AssetManager.make_panel_style(Color(0.08, 0.10, 0.16, 0.98), AssetManager.COL_BORDER_GOLD, 10, 2, 0)
		)


func _sync_battle_control_buttons() -> void:
	if not is_node_ready():
		return
	auto_battle_button.text = "전투: %s" % GlobalData.get_auto_battle_label()
	auto_battle_button.modulate = Color.WHITE
	match GlobalData.auto_battle_mode:
		GlobalData.AutoBattleMode.AUTO_SAVE_ULT:
			AssetManager.style_cta_button(auto_battle_button, "azure", 6)
		GlobalData.AutoBattleMode.FULL_AUTO:
			AssetManager.style_cta_button(auto_battle_button, "emerald", 6)
		_:
			AssetManager.style_cta_button(auto_battle_button, "slate", 6)
	speed_button.text = "배속 %s" % GlobalData.get_battle_speed_label()
	speed_button.modulate = Color.WHITE
	AssetManager.style_cta_button(speed_button, "gold" if GlobalData.battle_speed_mult > 1.5 else "slate", 6)


func _on_auto_battle_pressed() -> void:
	GlobalData.cycle_auto_battle_mode()
	if not _battle_over and not _is_wave_transitioning and not _active_unit.is_empty() and _active_unit["team"] == Team.ALLY:
		if GlobalData.auto_battle_mode == GlobalData.AutoBattleMode.MANUAL:
			_auto_turn_seq += 1
			_is_busy = false
			_refresh_ui()
		elif not _is_busy:
			_run_ally_auto_turn()


func _on_speed_pressed() -> void:
	GlobalData.cycle_battle_speed()


func _get_step_delay(base_sec: float) -> float:
	return maxf(0.05, base_sec / maxf(1.0, GlobalData.battle_speed_mult))


func _on_phase_changed(new_phase: GlobalData.GamePhase) -> void:
	if new_phase == GlobalData.GamePhase.DUNGEON:
		start_battle()


func _build_grid_ui(team: Team, grid_container: GridContainer) -> void:
	GlobalData.clear_children(grid_container)

	grid_container.columns = GRID_COLS
	_slot_views[team].clear()

	var col_ranks: Array[Rank] = []
	if team == Team.ALLY:
		col_ranks = [Rank.BACK, Rank.MIDDLE, Rank.FRONT]
	else:
		col_ranks = [Rank.FRONT, Rank.MIDDLE, Rank.BACK]

	for row in range(GRID_ROWS):
		for rank in col_ranks:
			var slot_root := Control.new()
			slot_root.custom_minimum_size = Vector2(172, 114)
			slot_root.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			slot_root.size_flags_vertical = Control.SIZE_EXPAND_FILL

			var bg_rect := Panel.new()
			bg_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
			bg_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
			bg_rect.add_theme_stylebox_override("panel", AssetManager.make_panel_style(COLOR_EMPTY_SLOT, AssetManager.COL_BORDER, 8, 1, 0))
			slot_root.add_child(bg_rect)

			var hp_bg := ColorRect.new()
			hp_bg.anchor_left = 0.0
			hp_bg.anchor_right = 1.0
			hp_bg.anchor_top = 1.0
			hp_bg.anchor_bottom = 1.0
			hp_bg.offset_left = 10
			hp_bg.offset_right = -10
			hp_bg.offset_top = -18 if team == Team.ALLY else -14
			hp_bg.offset_bottom = -11 if team == Team.ALLY else -5
			hp_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
			hp_bg.color = COLOR_HP_BG
			slot_root.add_child(hp_bg)

			var hp_fill := ColorRect.new()
			hp_fill.set_anchors_preset(Control.PRESET_FULL_RECT)
			hp_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
			hp_fill.color = COLOR_HP_ALLY if team == Team.ALLY else COLOR_HP_ENEMY
			hp_bg.add_child(hp_fill)

			var mp_bg := ColorRect.new()
			mp_bg.anchor_left = 0.0
			mp_bg.anchor_right = 1.0
			mp_bg.anchor_top = 1.0
			mp_bg.anchor_bottom = 1.0
			mp_bg.offset_left = 10
			mp_bg.offset_right = -10
			mp_bg.offset_top = -9
			mp_bg.offset_bottom = -4
			mp_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
			mp_bg.color = Color(0.08, 0.12, 0.22, 0.95)
			mp_bg.visible = false
			slot_root.add_child(mp_bg)

			var mp_fill := ColorRect.new()
			mp_fill.set_anchors_preset(Control.PRESET_FULL_RECT)
			mp_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
			mp_fill.color = Color(0.24, 0.68, 1.0, 1.0)
			mp_bg.add_child(mp_fill)

			# ATB 행동 게이지 미니 바 (하단 얇은 황금 게이지)
			var atb_bg := ColorRect.new()
			atb_bg.anchor_left = 0.0
			atb_bg.anchor_right = 1.0
			atb_bg.anchor_top = 1.0
			atb_bg.anchor_bottom = 1.0
			atb_bg.offset_left = 10
			atb_bg.offset_right = -10
			atb_bg.offset_top = -3
			atb_bg.offset_bottom = -1
			atb_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
			atb_bg.color = Color(0.14, 0.14, 0.18, 0.95)
			atb_bg.visible = false
			slot_root.add_child(atb_bg)

			var atb_fill := ColorRect.new()
			atb_fill.set_anchors_preset(Control.PRESET_FULL_RECT)
			atb_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
			atb_fill.color = Color(0.98, 0.82, 0.28, 1.0)
			atb_bg.add_child(atb_fill)

			# 상단 속성 컬러 배지 (특히 적 카드 상단에 직관적 표기)
			var elem_badge := PanelContainer.new()
			elem_badge.anchor_left = 0.0
			elem_badge.anchor_top = 0.0
			elem_badge.offset_left = 6
			elem_badge.offset_top = 4
			elem_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
			elem_badge.visible = false
			elem_badge.z_index = 4
			var elem_badge_lbl := Label.new()
			elem_badge_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
			elem_badge_lbl.add_theme_font_size_override("font_size", 10)
			elem_badge.add_child(elem_badge_lbl)
			slot_root.add_child(elem_badge)

			# 상단 우측 약점/반감 상성 예고 배지 (공격/스킬 대상 선택 시 즉시 강조)
			var aff_badge := PanelContainer.new()
			aff_badge.anchor_left = 1.0
			aff_badge.anchor_right = 1.0
			aff_badge.anchor_top = 0.0
			aff_badge.offset_left = -94
			aff_badge.offset_right = -6
			aff_badge.offset_top = 4
			aff_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
			aff_badge.visible = false
			aff_badge.z_index = 5
			var aff_badge_lbl := Label.new()
			aff_badge_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
			aff_badge_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			aff_badge_lbl.add_theme_font_size_override("font_size", 10)
			aff_badge.add_child(aff_badge_lbl)
			slot_root.add_child(aff_badge)

			var btn := Button.new()
			btn.set_anchors_preset(Control.PRESET_FULL_RECT)
			btn.offset_left = 6
			btn.offset_right = -6
			btn.offset_top = 20 if team == Team.ENEMY else 4
			btn.offset_bottom = -20 if team == Team.ALLY else -16
			btn.flat = true
			btn.expand_icon = true
			btn.add_theme_constant_override("icon_max_width", 40)
			btn.add_theme_font_size_override("font_size", 12)
			btn.text = "-"
			btn.disabled = true
			btn.pressed.connect(_on_slot_pressed.bind(team, rank, row))
			btn.gui_input.connect(_on_slot_gui_input.bind(team, rank, row))
			btn.mouse_entered.connect(_on_slot_mouse_entered.bind(team, rank, row))
			btn.mouse_exited.connect(_on_slot_mouse_exited)
			slot_root.add_child(btn)

			grid_container.add_child(slot_root)

			var key := _slot_key(rank, row)
			_slot_views[team][key] = {
				"slot_root": slot_root,
				"button": btn,
				"bg": bg_rect,
				"hp_bg": hp_bg,
				"hp_fill": hp_fill,
				"mp_bg": mp_bg,
				"mp_fill": mp_fill,
				"atb_bg": atb_bg,
				"atb_fill": atb_fill,
				"elem_badge": elem_badge,
				"elem_badge_lbl": elem_badge_lbl,
				"aff_badge": aff_badge,
				"aff_badge_lbl": aff_badge_lbl,
			}


func _slot_key(rank: Rank, row: int) -> Vector2i:
	return Vector2i(int(rank), row)


func start_battle_with_context(battle_context: Dictionary) -> void:
	var ctx: Dictionary = battle_context.duplicate(true)
	start_battle(
		bool(ctx.get("is_boss", false)),
		int(ctx.get("atk_bonus", 0)),
		int(ctx.get("hp_bonus", 0)),
		bool(ctx.get("is_elite", false)),
		str(ctx.get("encounter_type", "NORMAL")),
		float(ctx.get("enemy_stat_mult", -1.0)),
		ctx
	)


func start_battle(
	is_boss: bool = false,
	atk_bonus: int = 0,
	hp_bonus: int = 0,
	is_elite: bool = false,
	encounter_type: String = "NORMAL",
	enemy_stat_mult: float = -1.0,
	battle_context: Dictionary = {}
) -> void:
	GlobalData.hide_combat_report()
	_battle_context = battle_context.duplicate(true)
	var raw_env: Variant = _battle_context.get("environment_gimmick", {})
	_active_env_gimmick = (raw_env as Dictionary).duplicate(true) if typeof(raw_env) == TYPE_DICTIONARY else {}
	_encounter_name = str(_battle_context.get("encounter_name", "")).strip_edges()
	_is_boss_battle = is_boss
	_true_boss_defeated_in_battle = false
	_is_elite_battle = is_elite
	var norm_enc: String = encounter_type.strip_edges().to_upper()
	_encounter_type = norm_enc if norm_enc in ["AMBUSH_ALLY", "AMBUSH_ENEMY", "NORMAL", "MINIBOSS"] else "NORMAL"
	_atk_bonus = atk_bonus
	_hp_bonus = hp_bonus
	_spd_bonus = GlobalData.dungeon_run_spd_bonus
	_enemy_stat_mult = enemy_stat_mult if enemy_stat_mult > 0.0 else maxf(1.0, GlobalData.dungeon_threat_enemy_mult)
	_last_victory = false
	_battle_outcome = ""
	_prep_mode = "POST_BATTLE"
	_skill_targeting_mode = false
	_item_targeting_mode = false
	_move_targeting_mode = false
	_has_moved_this_turn = false
	_pending_item_id = ""
	item_overlay.visible = false
	victory_overlay.visible = false
	wave_intermission_overlay.visible = false
	post_prep_overlay.visible = false
	if _boss_alert_panel != null and is_instance_valid(_boss_alert_panel):
		_boss_alert_panel.visible = false
	_boss_alert_seq += 1
	_units.clear()
	_turn_queue.clear()
	_active_unit = {}
	_round_number = 1
	_turn_counter = 0
	_ranger_danger_sense_active = bool(GlobalData.get_party_exploration_bonuses().get("danger_sense", false))
	_battle_over = false
	_is_busy = false
	_is_ally_auto_pending = false
	_is_wave_transitioning = false
	_auto_turn_seq += 1
	_wave_transition_seq += 1
	_next_unit_id = 1
	_hovered_team = -1
	_hovered_slot = Vector2i(-1, -1)
	_hovered_skill_slot = ""
	_combat_stats_by_key.clear()
	_last_combat_report_stats.clear()
	_last_combat_report_title = ""
	_last_combat_report_subtitle = ""

	# 다중 웨이브 컨텍스트 파싱 (waves: Array)
	_waves.clear()
	_current_wave_index = 0
	_cleared_waves_count = 0
	_accumulated_wave_loot = {"gold": 0, "materials": 0, "fine_food": 0, "exp": 0}
	var raw_waves: Variant = _battle_context.get("waves", [])
	if typeof(raw_waves) == TYPE_ARRAY and not (raw_waves as Array).is_empty():
		var arr_waves: Array = raw_waves as Array
		for i in range(arr_waves.size()):
			var rw: Variant = arr_waves[i]
			if typeof(rw) == TYPE_DICTIONARY:
				_waves.append(_normalize_wave_spec(rw as Dictionary, i, is_boss, is_elite, _encounter_type))
	_is_multi_wave = (_waves.size() >= 2)
	if _is_multi_wave:
		_apply_wave_metadata(_waves[0])
		_capture_multi_wave_safe_pos(_battle_context)
		_sync_multi_wave_save_guard(true)
	else:
		if _waves.size() == 1:
			_apply_wave_metadata(_waves[0])
		_has_multi_wave_safe_pos = false
		_multi_wave_safe_pos = Vector2i(-1, -1)
		_sync_multi_wave_save_guard(false)

	if retreat_button != null:
		retreat_button.disabled = false
	finish_phase_button.disabled = true
	finish_phase_button.text = "던전 맵으로 복귀" if embedded_in_map else "정산으로 이동"

	_spawn_sample_units()
	_init_combat_report_stats()
	_apply_encounter_opening_buffs()
	var env_log_note: String = _apply_environment_gimmick_effects(true)
	_rebuild_turn_queue()
	_refresh_wave_badge()
	_refresh_boss_hud()
	var enc_banner: String = _get_encounter_banner_text()
	var threat_note: String = " [위협도 적 강화 +%d%%]" % roundi((_enemy_stat_mult - 1.0) * 100.0) if _enemy_stat_mult > 1.001 else ""
	var env_prefix: String = (" [%s]" % env_log_note) if not env_log_note.is_empty() else ""
	var wave_prefix: String = ""
	if _is_multi_wave:
		wave_prefix = "[연속전투 %d/%d · %s] " % [_current_wave_index + 1, _waves.size(), str(_waves[0].get("label", "1웨이브"))]
	if _has_living_true_boss():
		_set_log("%s%s%s%s 🔥 [보스전] 진짜 보스가 전장에 강림했습니다! 상단 보스 게이지와 광폭화(2페이즈) 임계치에 주의하세요." % [wave_prefix, enc_banner, threat_note, env_prefix])
	elif _is_boss_battle:
		_set_log("%s%s%s%s ★ [수호자 전투] 강력한 수호자와 호위대가 길을 막습니다! 속도(SPD) 순으로 진행됩니다." % [wave_prefix, enc_banner, threat_note, env_prefix])
	elif _is_elite_battle:
		_set_log("%s%s%s%s ◆ [정예 전투] 강력한 정예 수호대가 길을 막습니다! 속도(SPD) 순으로 진행됩니다." % [wave_prefix, enc_banner, threat_note, env_prefix])
	else:
		_set_log("%s%s%s%s 전투 시작! 속도(SPD) 순으로 행동합니다. 기본 공격 또는 스킬 버튼을 사용하세요." % [wave_prefix, enc_banner, threat_note, env_prefix])
	_advance_turn()


func _apply_environment_gimmick_effects(apply_to_allies: bool = true) -> String:
	if _active_env_gimmick.is_empty():
		return ""
	var gid: String = str(_active_env_gimmick.get("id", "NONE")).strip_edges().to_upper()
	var gname: String = str(_active_env_gimmick.get("name", gid))
	if gid.is_empty() or gid == "NONE":
		return ""
	var allies: Array[Dictionary] = []
	if apply_to_allies:
		allies = _get_living_units(Team.ALLY)
	var enemies: Array[Dictionary] = _get_living_units(Team.ENEMY)
	match gid:
		"FRONTIER_WINDS":
			for au in allies:
				au["action_gauge"] = minf(ATB_THRESHOLD, float(au.get("action_gauge", 0.0)) + 10.0)
			return "환경:%s (아군 게이지+10%%)" % gname
		"MIST_CANOPY":
			for au in allies:
				if int(au.get("rank", 0)) == int(Rank.BACK):
					var sh: int = maxi(8, roundi(StatusEffectManager.get_effective_stat(au, "max_hp") * 0.10))
					StatusEffectManager.add_flat_shield(au, sh, 2.0, "삼림 안개 보호막")
			return "환경:%s (후열 보호막+10%%)" % gname
		"BITING_FROST":
			for u in allies:
				StatusEffectManager.apply_effect(u, "SLOW", 0.15, 1.0, u)
			for u in enemies:
				StatusEffectManager.apply_effect(u, "SLOW", 0.15, 1.0, u)
			return "환경:%s (전장 1턴 감속)" % gname
		"SCORCHING_ASH":
			for u in allies:
				if int(u.get("rank", 0)) == int(Rank.FRONT):
					StatusEffectManager.apply_effect(u, "BURN", 0.05, 2.0, u)
			for u in enemies:
				if int(u.get("rank", 0)) == int(Rank.FRONT):
					StatusEffectManager.apply_effect(u, "BURN", 0.05, 2.0, u)
			return "환경:%s (전열 2턴 화상)" % gname
		"ABYSS_MIASMA":
			for au in allies:
				au["crit_rate"] = minf(0.95, float(au.get("crit_rate", 0.10)) + 0.08)
			for eu in enemies:
				var esh: int = maxi(8, roundi(StatusEffectManager.get_effective_stat(eu, "max_hp") * 0.08))
				StatusEffectManager.add_flat_shield(eu, esh, 2.0, "심연 독기 보호막")
			return "환경:%s (아군 치명+8%% · 적 보호막+8%%)" % gname
		"STORM_STATIC":
			for au in allies:
				_gain_unit_mana(au, 12, false)
				au["action_gauge"] = minf(ATB_THRESHOLD, float(au.get("action_gauge", 0.0)) + 15.0)
			for eu in enemies:
				eu["action_gauge"] = minf(ATB_THRESHOLD, float(eu.get("action_gauge", 0.0)) + 15.0)
			return "환경:%s (전원 가속+15%% · 마나+12)" % gname
		"IRON_FORGE":
			for u in allies:
				if int(u.get("rank", 0)) == int(Rank.FRONT):
					StatusEffectManager.apply_effect(u, "BUFF_DEF", 0.15, 2.0, u)
			for u in enemies:
				if int(u.get("rank", 0)) == int(Rank.FRONT):
					StatusEffectManager.apply_effect(u, "BUFF_DEF", 0.15, 2.0, u)
			return "환경:%s (전열 2턴 방어+15%%)" % gname
		"RADIANT_SANCTUM":
			for au in allies:
				_gain_unit_mana(au, 10, false)
				StatusEffectManager.apply_effect(au, "DMG_REDUCE", 0.10, 1.0, au)
			return "환경:%s (아군 마나+10 · 1턴 피해감소)" % gname
	return ""


func _normalize_wave_spec(raw_wave: Dictionary, idx: int, default_boss: bool, default_elite: bool, default_enc: String) -> Dictionary:
	var raw_label: String = str(raw_wave.get("label", "")).strip_edges()
	if raw_label.is_empty():
		raw_label = "%d웨이브" % (idx + 1)
	var raw_enemies: Array = []
	if typeof(raw_wave.get("enemies", [])) == TYPE_ARRAY:
		raw_enemies = (raw_wave.get("enemies", []) as Array).duplicate(true)
	var w_enc: String = str(raw_wave.get("encounter_type", default_enc if idx == 0 else "NORMAL")).strip_edges().to_upper()
	if not (w_enc in ["AMBUSH_ALLY", "AMBUSH_ENEMY", "NORMAL", "MINIBOSS"]):
		w_enc = "NORMAL"
	var w_is_boss: bool = bool(raw_wave.get("is_boss", false))
	var w_is_elite: bool = bool(raw_wave.get("is_elite", false))
	# 명시된 enemies 내부에 BOSS/MINIBOSS/ELITE 티어가 있으면 자동으로 플래그 보강
	for e_entry in raw_enemies:
		var tpl_chk: Dictionary = _resolve_wave_enemy_template(e_entry)
		if not tpl_chk.is_empty():
			var t_str: String = DataManager.get_enemy_tier(tpl_chk)
			if t_str == "BOSS" or t_str == "MINIBOSS":
				w_is_boss = true
			elif t_str == "ELITE":
				w_is_elite = true
		elif typeof(e_entry) == TYPE_DICTIONARY:
			var req_tier: String = str((e_entry as Dictionary).get("tier", (e_entry as Dictionary).get("enemy_tier", ""))).strip_edges().to_upper()
			if req_tier in ["BOSS", "MINIBOSS"]:
				w_is_boss = true
			elif req_tier == "ELITE":
				w_is_elite = true
	if raw_enemies.is_empty() and idx == 0 and not w_is_boss and not w_is_elite:
		w_is_boss = default_boss
		w_is_elite = default_elite
	return {
		"label": raw_label,
		"enemies": raw_enemies,
		"is_boss": w_is_boss,
		"is_elite": w_is_elite,
		"encounter_type": w_enc,
		"stat_mult": maxf(0.1, float(raw_wave.get("stat_mult", 1.0))),
		"reward_mult": maxf(0.1, float(raw_wave.get("reward_mult", 1.0))),
	}


func _apply_wave_metadata(wave: Dictionary) -> void:
	_is_boss_battle = bool(wave.get("is_boss", false))
	_is_elite_battle = bool(wave.get("is_elite", false))
	_encounter_type = str(wave.get("encounter_type", "NORMAL"))


func _parse_vec2i_coord(raw_val: Variant) -> Vector2i:
	if raw_val is Vector2i:
		return raw_val as Vector2i
	if raw_val is Vector2:
		var v: Vector2 = raw_val as Vector2
		return Vector2i(roundi(v.x), roundi(v.y))
	if typeof(raw_val) == TYPE_ARRAY:
		var arr: Array = raw_val as Array
		if arr.size() >= 2:
			return Vector2i(int(arr[0]), int(arr[1]))
	if typeof(raw_val) == TYPE_DICTIONARY:
		var d: Dictionary = raw_val as Dictionary
		if d.has("x") and d.has("y"):
			return Vector2i(int(d["x"]), int(d["y"]))
	return Vector2i(-1, -1)


func _capture_multi_wave_safe_pos(ctx: Dictionary) -> void:
	_has_multi_wave_safe_pos = false
	_multi_wave_safe_pos = Vector2i(-1, -1)
	for key in ["safe_pos", "last_safe_pos", "prev_pos"]:
		if ctx.has(key):
			var parsed: Vector2i = _parse_vec2i_coord(ctx[key])
			if parsed.x >= 0 and parsed.y >= 0:
				_multi_wave_safe_pos = parsed
				_has_multi_wave_safe_pos = true
				return
	# 컨텍스트에 미지정 시 GlobalData 던전 상태의 직전 안전 좌표를 자동 스냅샷
	for state_dict in [GlobalData.active_mini_dungeon_state, GlobalData.field_dungeon_state]:
		if state_dict.is_empty():
			continue
		for skey in ["last_safe_pos", "safe_pos", "player_pos"]:
			if state_dict.has(skey):
				var p2: Vector2i = _parse_vec2i_coord(state_dict[skey])
				if p2.x >= 0 and p2.y >= 0:
					_multi_wave_safe_pos = p2
					_has_multi_wave_safe_pos = true
					return
		if state_dict.has("player_x") and state_dict.has("player_y"):
			_multi_wave_safe_pos = Vector2i(int(state_dict["player_x"]), int(state_dict["player_y"]))
			_has_multi_wave_safe_pos = true
			return


## 연속전투 중 세이브/로드로 전투 스킵이 불가능하도록 직전 안전 좌표를 던전 세이브 상태 및 활성 구획 grid_state에 고정 유지합니다.
func _sync_multi_wave_save_guard(active: bool, preserve_safe_pos_on_clear: bool = false) -> void:
	var target_dicts: Array[Dictionary] = [GlobalData.field_dungeon_state, GlobalData.active_mini_dungeon_state]
	var act_sid: String = str(GlobalData.world_sector_state.get("active_sector_id", GlobalData.selected_sector_id)).strip_edges()
	if act_sid.is_empty():
		act_sid = str(GlobalData.field_dungeon_state.get("sector_id", "")).strip_edges()
	if not act_sid.is_empty():
		var sec_map: Variant = GlobalData.world_sector_state.get("sectors", {})
		if typeof(sec_map) == TYPE_DICTIONARY and (sec_map as Dictionary).has(act_sid):
			var sec_rt: Variant = (sec_map as Dictionary)[act_sid]
			if typeof(sec_rt) == TYPE_DICTIONARY:
				var sec_gs: Variant = (sec_rt as Dictionary).get("grid_state", {})
				if typeof(sec_gs) == TYPE_DICTIONARY and not (sec_gs as Dictionary).is_empty():
					target_dicts.append(sec_gs as Dictionary)

	for state_dict in target_dicts:
		if state_dict.is_empty():
			continue
		if active:
			state_dict["multi_wave_active"] = true
			state_dict["multi_wave_wave_index"] = _current_wave_index
			state_dict["multi_wave_total_waves"] = _waves.size()
			state_dict["multi_wave_cleared"] = false
			if _has_multi_wave_safe_pos:
				state_dict["multi_wave_safe_pos"] = [_multi_wave_safe_pos.x, _multi_wave_safe_pos.y]
				state_dict["last_safe_pos"] = [_multi_wave_safe_pos.x, _multi_wave_safe_pos.y]
				if state_dict.has("player_x") and state_dict.has("player_y"):
					state_dict["player_x"] = _multi_wave_safe_pos.x
					state_dict["player_y"] = _multi_wave_safe_pos.y
				if state_dict.has("player_pos"):
					var orig_p: Variant = state_dict["player_pos"]
					if orig_p is Vector2i:
						state_dict["player_pos"] = _multi_wave_safe_pos
					elif typeof(orig_p) == TYPE_DICTIONARY:
						state_dict["player_pos"] = {"x": _multi_wave_safe_pos.x, "y": _multi_wave_safe_pos.y}
					else:
						state_dict["player_pos"] = [_multi_wave_safe_pos.x, _multi_wave_safe_pos.y]
		else:
			state_dict.erase("multi_wave_active")
			state_dict.erase("multi_wave_wave_index")
			state_dict.erase("multi_wave_total_waves")
			if preserve_safe_pos_on_clear and _has_multi_wave_safe_pos:
				state_dict["multi_wave_cleared"] = false
				if state_dict.has("player_x") and state_dict.has("player_y"):
					state_dict["player_x"] = _multi_wave_safe_pos.x
					state_dict["player_y"] = _multi_wave_safe_pos.y
				if state_dict.has("player_pos"):
					var orig_p2: Variant = state_dict["player_pos"]
					if orig_p2 is Vector2i:
						state_dict["player_pos"] = _multi_wave_safe_pos
					elif typeof(orig_p2) == TYPE_DICTIONARY:
						state_dict["player_pos"] = {"x": _multi_wave_safe_pos.x, "y": _multi_wave_safe_pos.y}
					else:
						state_dict["player_pos"] = [_multi_wave_safe_pos.x, _multi_wave_safe_pos.y]
			else:
				state_dict.erase("multi_wave_safe_pos")
				state_dict.erase("multi_wave_cleared")


func _get_encounter_banner_text() -> String:
	match _encounter_type:
		"AMBUSH_ALLY":
			return "[★ 아군 기습! 아군 전원 행동게이지 +35% · 1턴 SPD +2]"
		"AMBUSH_ENEMY":
			if _ranger_danger_sense_active:
				return "[👁 위험 감지(정찰)! 매복 진형 혼란 면제 · 적 선제 피해 -30%]"
			return "[⚠ 적 매복 기습! 아군 진형 혼란 · 적군 행동게이지 +35%]"
		_:
			return "[일반 조우]"


func _apply_encounter_opening_buffs() -> void:
	var ally_units: Array[Dictionary] = _get_living_units(Team.ALLY)
	var enemy_units: Array[Dictionary] = _get_living_units(Team.ENEMY)

	if _encounter_type == "AMBUSH_ALLY":
		for unit in ally_units:
			unit["ambush_active"] = true
			unit["action_gauge"] = float(unit.get("action_gauge", 0.0)) + 35.0
			StatusEffectManager.apply_effect(unit, "BUFF_SPEED_FLAT", 2.0, 1.0, unit)
	elif _encounter_type == "AMBUSH_ENEMY":
		for unit in enemy_units:
			unit["action_gauge"] = float(unit.get("action_gauge", 0.0)) + 35.0
			StatusEffectManager.apply_effect(unit, "BUFF_SPEED_FLAT", 2.0, 1.0, unit)
			if _ranger_danger_sense_active:
				unit["ambush_dmg_reduced"] = true
		if not _ranger_danger_sense_active:
			var shuf_logs: PackedStringArray = []
			_shuffle_team_positions(Team.ALLY, shuf_logs)

	# 8대 병과 & 36 세부직군 전투 개시 특성 적용
	for unit in ally_units:
		var cg: String = str(unit.get("class_group", ""))
		var st: String = str(unit.get("sub_trait", ""))
		if cg == "보조":
			for mate in ally_units:
				StatusEffectManager.apply_effect(mate, "BUFF_MANA_REGEN", 2.0, 3.0, unit)
		if cg == "선봉":
			var init_spd: float = 3.0 if st == "FIRST_STRIKE" else 2.0
			StatusEffectManager.apply_effect(unit, "VANGUARD_INIT_SPD", init_spd, 1.0, unit)
		match st:
			"SHIELD_WALL":
				StatusEffectManager.apply_effect(unit, "BUFF_DEF", 0.20, 2.0, unit)
			"THORN_CARAPACE":
				StatusEffectManager.apply_effect(unit, "REFLECT", 0.15, 99.0, unit)
			"ARCANE_BULWARK":
				StatusEffectManager.apply_effect(unit, "BUFF_ATK", 0.10, 99.0, unit)
			"BERSERK_FURY":
				StatusEffectManager.apply_effect(unit, "BUFF_ATK", 0.12, 99.0, unit)
			"RUNE_BLADE":
				StatusEffectManager.apply_effect(unit, "BUFF_ARMOR_PEN", 0.15, 99.0, unit)
			"ARCANE_PIERCE":
				StatusEffectManager.apply_effect(unit, "BUFF_ARMOR_PEN", 0.20, 99.0, unit)
			"DUELIST_CRIT":
				StatusEffectManager.apply_effect(unit, "BUFF_CRIT_RATE", 0.12, 99.0, unit)
				StatusEffectManager.apply_effect(unit, "BUFF_CRIT_DMG", 0.20, 99.0, unit)
			"EXECUTION_CRIT":
				StatusEffectManager.apply_effect(unit, "BUFF_CRIT_RATE", 0.15, 99.0, unit)
			"RAPID_FIRE":
				StatusEffectManager.apply_effect(unit, "BUFF_SPEED", 0.10, 99.0, unit)
			"ARMOR_CRUSH":
				StatusEffectManager.apply_effect(unit, "BUFF_ARMOR_PEN", 0.15, 99.0, unit)
			"DARK_RESONANCE":
				StatusEffectManager.apply_effect(unit, "BUFF_DMG_BONUS", 0.12, 99.0, unit)
				StatusEffectManager.apply_effect(unit, "BUFF_CRIT_DMG", 0.15, 99.0, unit)
			"GOLD_BONUS":
				if cg == "선봉":
					for mate in ally_units:
						StatusEffectManager.apply_effect(mate, "BUFF_ATK", 0.10, 1.0, unit)
			"VULNERABLE_HEX":
				for foe in enemy_units:
					StatusEffectManager.apply_effect(foe, "DEF_DOWN", 0.10, 3.0, unit)
			"TACTICAL_COMMAND":
				for mate in ally_units:
					StatusEffectManager.apply_effect(mate, "BUFF_CRIT_RATE", 0.08, 3.0, unit)
			"REGEN_SUPPORT":
				for mate in ally_units:
					StatusEffectManager.apply_effect(mate, "SHIELD", 0.6, 3.0, unit)
					_gain_unit_mana(mate, 8, false)
			"BEAST_PURSUIT":
				StatusEffectManager.apply_effect(unit, "BUFF_DMG_BONUS", 0.12, 2.0, unit)
			"STAR_OMEN":
				for foe in enemy_units:
					StatusEffectManager.apply_effect(foe, "DEF_DOWN", 0.10, 2.0, unit)


func _spawn_hero_unit_to_slot(hero: Dictionary, target_rank: Rank, row: int) -> void:
	var base_max_hp: int = maxi(1, roundi(GlobalData.get_hero_base_with_temperament(hero, "max_hp")))
	var eq_bonuses: Dictionary = GlobalData.get_hero_equipment_bonuses(hero)
	var res_pb: Dictionary = GlobalData.get_research_passive_bonuses()
	var eff_max_hp: int = maxi(1, base_max_hp + roundi(float(eq_bonuses.get("max_hp", 0.0))) + _hp_bonus)
	var base_cur_hp: int = int(hero.get("hp", eff_max_hp))
	var base_max_mana: int = maxi(0, roundi(GlobalData.get_hero_base_with_temperament(hero, "max_mana") * (1.0 + float(res_pb.get("max_mana_pct_bonus", 0.0)))))
	var eff_max_mana: int = maxi(0, base_max_mana + roundi(float(eq_bonuses.get("max_mana", 0.0))))
	var base_cur_mana: int = clampi(int(hero.get("mana", eff_max_mana)), 0, maxi(1, eff_max_mana))
	var base_mana_regen: int = maxi(0, roundi(GlobalData.get_hero_base_with_temperament(hero, "mana_regen") + float(res_pb.get("mana_regen_bonus", 0.0))))
	var base_ad: int = maxi(1, roundi(GlobalData.get_hero_base_with_temperament(hero, "ad"))) + _atk_bonus
	var base_ap: int = maxi(1, roundi(GlobalData.get_hero_base_with_temperament(hero, "ap"))) + _atk_bonus
	var hier: Dictionary = DataManager.normalize_class_hierarchy(
		str(hero.get("class_group", "")),
		str(hero.get("sub_class", hero.get("job_class", "돌격검객"))),
		str(hero.get("role_category", "전위"))
	)
	var sub_info: Dictionary = DataManager.get_sub_class_info(str(hier["sub_class"]))
	var basic_type: String = str(hero.get("basic_attack_type", DataManager.get_default_basic_attack_type(str(hier["class_group"]), str(hier["sub_class"]))))
	_add_unit(
		Team.ALLY,
		target_rank,
		row,
		str(hero.get("name", "영웅")),
		base_max_hp + _hp_bonus,
		maxi(base_ad, base_ap),
		maxi(1, roundi(GlobalData.get_hero_base_with_temperament(hero, "speed")) + _spd_bonus),
		str(hier["role_category"]),
		str(hier["sub_class"]),
		maxi(0, roundi(GlobalData.get_hero_base_with_temperament(hero, "heal_power"))),
		DataManager.normalize_element_id(hero.get("element", "NONE"), true),
		maxi(0, roundi(GlobalData.get_hero_base_with_temperament(hero, "def"))),
		{
			"hero_uid": int(hero.get("uid", -1)),
			"hero_id": str(hero.get("id", "")),
			"equip_elements": GlobalData.get_hero_equipped_elements(hero),
			"race": GlobalData.get_hero_race_id(hero),
			"class_group": str(hier["class_group"]),
			"sub_class": str(hier["sub_class"]),
			"sub_trait": str(sub_info.get("sub_trait", "")),
			"is_named": bool(hero.get("is_named", false)),
			"attack_ranges": DataManager.normalize_attack_ranges(hero.get("attack_ranges", null), str(hero.get("class_group", "")), str(hero.get("role_category", ""))),
			"portrait_path": str(hero.get("portrait_path", "")),
			"sprite_path": str(hero.get("sprite_path", "")),
			"rarity": DataManager.normalize_rarity(hero.get("rarity", "N")),
			"is_tired": GlobalData.is_hero_tired(hero),
			"current_hp": clampi(base_cur_hp + _hp_bonus, 1, eff_max_hp),
			"effective_max_hp": eff_max_hp,
			"max_mana": base_max_mana,
			"current_mana": base_cur_mana,
			"effective_max_mana": eff_max_mana,
			"mana_regen": base_mana_regen,
			"ad": base_ad,
			"ap": base_ap,
			"basic_attack_type": basic_type,
			"passive_bonuses": eq_bonuses,
			"dmg_bonus": GlobalData.get_hero_base_with_temperament(hero, "dmg_bonus"),
			"crit_rate": GlobalData.get_hero_base_with_temperament(hero, "crit_rate"),
			"crit_dmg": GlobalData.get_hero_base_with_temperament(hero, "crit_dmg"),
			"armor_pen": GlobalData.get_hero_base_with_temperament(hero, "armor_pen"),
			"final_dmg_mult": float(hero.get("final_dmg_mult", 1.0)),
			"skill_id": str(hero.get("skill_id", "")),
			"skill2_id": str(hero.get("skill2_id", "")),
			"ultimate_id": str(hero.get("ultimate_id", "")),
		}
	)


func _spawn_sample_units() -> void:
	var preset_entries: Array[Dictionary] = GlobalData.get_preset_slots_list(GlobalData.selected_party_index)
	var spawned_any: bool = false

	if not preset_entries.is_empty():
		for entry in preset_entries:
			var hero: Dictionary = entry["hero"]
			if not GlobalData.can_hero_deploy(hero):
				continue
			_spawn_hero_unit_to_slot(hero, int(entry["rank"]) as Rank, int(entry["row"]))
			spawned_any = true
	else:
		var source_heroes: Array[Dictionary] = []
		for h in GlobalData.hero_roster:
			if GlobalData.can_hero_deploy(h):
				source_heroes.append(h)

		if source_heroes.is_empty() and GlobalData.hero_roster.is_empty() and not DataManager.heroes.is_empty():
			source_heroes = DataManager.heroes

		if not source_heroes.is_empty():
			var row_order: Array[int] = [0, 2, 1]
			var rank_counts: Dictionary = {Rank.FRONT: 0, Rank.MIDDLE: 0, Rank.BACK: 0}
			for hero in source_heroes:
				var pref_str: String = str(hero.get("offense_rank", "전열"))
				var target_rank: Rank = Rank.FRONT
				if pref_str == "중위":
					target_rank = Rank.MIDDLE
				elif pref_str == "후열":
					target_rank = Rank.BACK

				if int(rank_counts[target_rank]) >= 3:
					var found_fallback: bool = false
					for alt_rank in [Rank.FRONT, Rank.MIDDLE, Rank.BACK]:
						if int(rank_counts[alt_rank]) < 3:
							target_rank = alt_rank
							found_fallback = true
							break
					if not found_fallback:
						continue

				var idx_in_rank: int = int(rank_counts[target_rank])
				rank_counts[target_rank] = idx_in_rank + 1
				_spawn_hero_unit_to_slot(hero, target_rank, row_order[idx_in_rank])
				spawned_any = true

	if spawned_any:
		# 장비 패시브 스킬(passive_skill_id) 전투 시작 시 자동 발동
		var ally_units: Array[Dictionary] = _get_living_units(Team.ALLY)
		for ally_unit in ally_units:
			var uid: int = int(ally_unit.get("hero_uid", -1))
			if uid > 0:
				var h_data: Dictionary = GlobalData.get_hero_by_uid(uid)
				if not h_data.is_empty():
					GlobalData.apply_equipment_passives_to_combat_unit(h_data, ally_unit, ally_units)
	elif GlobalData.hero_roster.is_empty():
		_add_unit(Team.ALLY, Rank.FRONT, 0, "기사", 65 + _hp_bonus, 20 + _atk_bonus, 12, "전위", "근접딜러", 0, "FIRE", 12, {"rarity": "SR", "skill_id": "skill_fire_slash", "skill2_id": "skill_flame_aura"})
		_add_unit(Team.ALLY, Rank.FRONT, 2, "방패병", 85 + _hp_bonus, 12 + _atk_bonus, 8, "전위", "탱커", 0, "EARTH", 25, {"rarity": "R", "skill_id": "skill_shield_bash"})
		_add_unit(Team.ALLY, Rank.MIDDLE, 1, "창병", 52 + _hp_bonus, 22 + _atk_bonus, 15, "중위", "근접딜러", 0, "WIND", 10, {"rarity": "R", "skill_id": "skill_spear_drag"})
		_add_unit(Team.ALLY, Rank.BACK, 0, "궁수", 35 + _hp_bonus, 24 + _atk_bonus, 18, "후위", "원거리딜러", 0, "LIGHTNING", 5, {"rarity": "R", "skill_id": "skill_snipe_back"})
		_add_unit(Team.ALLY, Rank.BACK, 2, "사제", 40 + _hp_bonus, 8 + _atk_bonus, 16, "후위", "힐러", 24, "LIGHT", 8, {"rarity": "SR", "skill_id": "skill_holy_blessing", "skill2_id": "skill_sanctuary_ward"})

	if not _waves.is_empty() and _current_wave_index < _waves.size():
		_spawn_wave_enemies(_waves[_current_wave_index])
	else:
		_spawn_enemies_from_data()


func _resolve_wave_enemy_template(entry: Variant) -> Dictionary:
	if typeof(entry) == TYPE_STRING:
		return DataManager.get_enemy(str(entry).strip_edges())
	if typeof(entry) != TYPE_DICTIONARY:
		return {}
	var d: Dictionary = entry as Dictionary
	if typeof(d.get("tpl", null)) == TYPE_DICTIONARY and not (d["tpl"] as Dictionary).is_empty():
		return d["tpl"] as Dictionary
	var eid: String = str(d.get("enemy_id", d.get("id", ""))).strip_edges()
	if not eid.is_empty():
		var found: Dictionary = DataManager.get_enemy(eid)
		if not found.is_empty():
			return found
	if d.has("name") and d.has("max_hp"):
		return d
	return {}


func _pick_free_enemy_slot(occupied: Dictionary, preferred_rank: int = -1, preferred_row: int = -1, e_tier: String = "NORMAL", archetype: String = "") -> Vector2i:
	if preferred_rank >= 0 and preferred_rank <= 2 and preferred_row >= 0 and preferred_row <= 2:
		var pref_key: Vector2i = Vector2i(preferred_rank, preferred_row)
		if not occupied.has(pref_key):
			return pref_key
	var order: Array[Vector2i] = []
	var is_backline_unit: bool = (e_tier in ["BOSS", "MINIBOSS"] or archetype in ["SPITTER", "ARCHER", "ARBALEST", "PREACHER", "SIEGE_CREW", "ABYSSAL_LORD"])
	if is_backline_unit:
		order = [
			Vector2i(Rank.BACK, 1), Vector2i(Rank.BACK, 0), Vector2i(Rank.BACK, 2),
			Vector2i(Rank.MIDDLE, 1), Vector2i(Rank.MIDDLE, 0), Vector2i(Rank.MIDDLE, 2),
			Vector2i(Rank.FRONT, 1), Vector2i(Rank.FRONT, 0), Vector2i(Rank.FRONT, 2),
		]
	else:
		order = [
			Vector2i(Rank.FRONT, 0), Vector2i(Rank.FRONT, 2), Vector2i(Rank.FRONT, 1),
			Vector2i(Rank.MIDDLE, 1), Vector2i(Rank.MIDDLE, 0), Vector2i(Rank.MIDDLE, 2),
			Vector2i(Rank.BACK, 1), Vector2i(Rank.BACK, 0), Vector2i(Rank.BACK, 2),
		]
	for cell in order:
		if not occupied.has(cell):
			return cell
	return Vector2i(-1, -1)


func _spawn_wave_enemies(wave: Dictionary) -> void:
	var raw_enemies: Array = wave.get("enemies", [])
	var wave_stat_mult: float = maxf(0.1, float(wave.get("stat_mult", 1.0)))
	if raw_enemies.is_empty():
		_spawn_enemies_from_data(wave_stat_mult)
		return
	var season_key: String = TimeManager.get_season_key()
	var cal_mult: float = GlobalData.get_calendar_difficulty_mult()
	var prefer_rebel: bool = GlobalData.is_rebellion_humanoid_preferred()
	var spawn_plan: Array[Dictionary] = []
	var occupied: Dictionary = {}
	for raw_entry in raw_enemies:
		var tpl: Dictionary = _resolve_wave_enemy_template(raw_entry)
		var entry_stat_mult: float = 1.0
		var req_rank: int = -1
		var req_row: int = -1
		if typeof(raw_entry) == TYPE_DICTIONARY:
			var ed: Dictionary = raw_entry as Dictionary
			entry_stat_mult = maxf(0.1, float(ed.get("stat_mult", 1.0)))
			if ed.has("rank"):
				req_rank = clampi(int(ed["rank"]), 0, 2)
			if ed.has("row"):
				req_row = clampi(int(ed["row"]), 0, 2)
			if tpl.is_empty():
				var req_tier: String = str(ed.get("tier", ed.get("enemy_tier", ed.get("enemy_type", "NORMAL")))).strip_edges().to_upper()
				var pool_t := DataManager.get_enemies_for_context(season_key, req_tier, GlobalData.upcoming_defense_elements if req_tier == "NORMAL" else [], prefer_rebel, cal_mult)
				if pool_t.is_empty():
					pool_t = DataManager.get_enemies_for_context(season_key, "", [], prefer_rebel, cal_mult)
				if not pool_t.is_empty():
					tpl = DataManager.pick_weighted_enemy(pool_t, cal_mult)
		if tpl.is_empty():
			continue
		var e_tier: String = DataManager.get_enemy_tier(tpl)
		var arch: String = str(tpl.get("archetype", ""))
		var slot: Vector2i = _pick_free_enemy_slot(occupied, req_rank, req_row, e_tier, arch)
		if slot.x < 0:
			continue
		occupied[slot] = true
		spawn_plan.append({
			"tpl": tpl,
			"rank": slot.x as Rank,
			"row": slot.y,
			"stat_mult": entry_stat_mult,
		})
	_spawn_enemy_units_from_plan(spawn_plan, wave_stat_mult)


func _spawn_enemies_from_data(extra_wave_stat_mult: float = 1.0) -> void:
	var season_key: String = TimeManager.get_season_key()
	var cal_mult: float = GlobalData.get_calendar_difficulty_mult()
	var prefer_rebel: bool = GlobalData.is_rebellion_humanoid_preferred()
	var is_early_year1: bool = (cal_mult <= 1.15)
	var total_days: int = TimeManager.get_total_days()
	var spawn_plan: Array[Dictionary] = []
	if _is_boss_battle:
		var is_miniboss_enc: bool = (_encounter_type.strip_edges().to_upper() == "MINIBOSS")
		var boss_tier_req: String = "MINIBOSS" if is_miniboss_enc else "BOSS"
		var bosses := DataManager.get_enemies_for_context(season_key, boss_tier_req, [], prefer_rebel, cal_mult)
		if bosses.is_empty() and is_miniboss_enc:
			bosses = DataManager.get_enemies_for_context(season_key, "BOSS", [], prefer_rebel, cal_mult)
		var elites := DataManager.get_enemies_for_context(season_key, "ELITE", [], prefer_rebel, cal_mult)
		var normals := DataManager.get_enemies_for_context(season_key, "NORMAL", GlobalData.upcoming_defense_elements, prefer_rebel, cal_mult)
		if not normals.is_empty():
			spawn_plan.append({"tpl": DataManager.pick_weighted_enemy(normals, cal_mult), "rank": Rank.FRONT, "row": 0})
			spawn_plan.append({"tpl": DataManager.pick_weighted_enemy(normals, cal_mult), "rank": Rank.FRONT, "row": 2})
		# 1년차 초반(cal_mult <= 1.15) 또는 중간보스전은 일반 2 + 수호자 1 (3기) 중심, 일반 보스전 중반 이후 4기 유지
		if not is_early_year1 and not is_miniboss_enc and not elites.is_empty():
			spawn_plan.append({"tpl": DataManager.pick_weighted_enemy(elites, cal_mult), "rank": Rank.MIDDLE, "row": 1})
		if not bosses.is_empty():
			spawn_plan.append({"tpl": DataManager.pick_weighted_enemy(bosses, cal_mult), "rank": Rank.BACK, "row": 1})
	elif _is_elite_battle:
		var elites := DataManager.get_enemies_for_context(season_key, "ELITE", [], prefer_rebel, cal_mult)
		var normals := DataManager.get_enemies_for_context(season_key, "NORMAL", GlobalData.upcoming_defense_elements, prefer_rebel, cal_mult)
		if not normals.is_empty():
			spawn_plan.append({"tpl": DataManager.pick_weighted_enemy(normals, cal_mult), "rank": Rank.FRONT, "row": 0})
			# 1년차 초반(cal_mult <= 1.15) 정예전은 일반 1 + 정예 1 (2기)로 완화, 이후 기존 3기 유지
			if not is_early_year1:
				spawn_plan.append({"tpl": DataManager.pick_weighted_enemy(normals, cal_mult), "rank": Rank.FRONT, "row": 2})
		if not elites.is_empty():
			spawn_plan.append({"tpl": DataManager.pick_weighted_enemy(elites, cal_mult), "rank": Rank.BACK, "row": 1})
	else:
		var pool := DataManager.get_enemies_for_context(season_key, "NORMAL", GlobalData.upcoming_defense_elements, prefer_rebel, cal_mult)
		if pool.is_empty():
			pool = DataManager.get_enemies_for_context(season_key, "", [], prefer_rebel, cal_mult)
		# 1년차 초반(cal_mult <= 1.07: 2기 / <= 1.15: 3기), 이후 기존 4기 스폰 유지
		# 10일차 이하 초반 구간에는 일반 전투 최대 스폰 마릿수도 1마리 추가 완화 (최소 1~2기 위주)
		var slots_order: Array = [[Rank.FRONT, 0], [Rank.FRONT, 2], [Rank.MIDDLE, 1], [Rank.BACK, 2]]
		if cal_mult <= 1.07:
			slots_order = [[Rank.FRONT, 0], [Rank.MIDDLE, 1]]
		elif is_early_year1:
			slots_order = [[Rank.FRONT, 0], [Rank.FRONT, 2], [Rank.MIDDLE, 1]]
		if total_days <= 10 and slots_order.size() > 1:
			slots_order = slots_order.slice(0, maxi(1, slots_order.size() - 1))
		for i in range(slots_order.size()):
			if not pool.is_empty():
				var tpl: Dictionary = DataManager.pick_weighted_enemy(pool, cal_mult)
				spawn_plan.append({"tpl": tpl, "rank": slots_order[i][0], "row": slots_order[i][1]})

	_spawn_enemy_units_from_plan(spawn_plan, extra_wave_stat_mult)


func _spawn_enemy_units_from_plan(spawn_plan: Array[Dictionary], extra_wave_stat_mult: float = 1.0) -> void:
	var s_mults: Dictionary = TimeManager.get_season_enemy_multipliers()
	var cal_mult: float = GlobalData.get_calendar_difficulty_mult()
	var early_inv: float = GlobalData.get_early_game_inverse_mult()
	var eff_mult: float = GlobalData.get_effective_difficulty_mult()
	var hp_mult: float = float(s_mults.get("hp", 1.0)) * _enemy_stat_mult * eff_mult * extra_wave_stat_mult
	var atk_mult: float = float(s_mults.get("atk", 1.0)) * _enemy_stat_mult * eff_mult * extra_wave_stat_mult
	var def_mult: float = float(s_mults.get("def", 1.0)) * cal_mult
	var spd_mult: float = float(s_mults.get("speed", 1.0))
	var season_bonus_eff: String = str(s_mults.get("bonus_effect", ""))
	var total_days: int = TimeManager.get_total_days()

	if spawn_plan.is_empty():
		_add_unit(Team.ENEMY, Rank.FRONT, 0, "고블린 약탈자", roundi(42 * hp_mult), roundi(12 * atk_mult), roundi(10 * spd_mult), "전위", "근접딜러", 0, "WIND", roundi(5 * def_mult))
		if total_days > 10:
			_add_unit(Team.ENEMY, Rank.MIDDLE, 1, "오크 전사", roundi(58 * hp_mult), roundi(16 * atk_mult), roundi(8 * spd_mult), "전위", "탱커", 0, "EARTH", roundi(12 * def_mult))
		return

	for item in spawn_plan:
		var tpl: Dictionary = item["tpl"]
		var e_type: String = str(tpl.get("enemy_type", "NORMAL"))
		var e_tier: String = DataManager.get_enemy_tier(tpl)
		var is_true_boss: bool = (e_tier == "BOSS")
		var is_mini: bool = (e_tier == "MINIBOSS")
		var rank_int: int = int(item["rank"])
		var e_role_cat: String = "후위" if rank_int == Rank.BACK else ("중위" if rank_int == Rank.MIDDLE else "전위")
		var active_ids: Array = tpl.get("active_skill_ids", [])
		var passive_ids: Array = tpl.get("passive_skill_ids", [])
		var item_stat_mult: float = maxf(0.1, float(item.get("stat_mult", 1.0))) * extra_wave_stat_mult
		var first_week_hp_relief: float = 0.85 if (total_days <= 5 and not _is_boss_battle and not _is_elite_battle) else 1.0
		var scaled: Dictionary = DataManager.compute_enemy_combat_stats(
			tpl,
			cal_mult,
			float(s_mults.get("hp", 1.0)) * _enemy_stat_mult * item_stat_mult * early_inv * first_week_hp_relief,
			float(s_mults.get("atk", 1.0)) * _enemy_stat_mult * item_stat_mult * early_inv,
			float(s_mults.get("def", 1.0)),
			spd_mult
		)
		var s_hp: int = int(scaled["max_hp"])
		var s_atk: int = int(scaled["atk"])
		var s_def: int = int(scaled["def"])
		var s_spd: int = int(scaled["speed"])

		# 진짜 보스(BOSS) 티어 전용 boss_config 로드 (MINIBOSS와 명확히 구분)
		var boss_cfg: Dictionary = {}
		var boss_title: String = ""
		var boss_cc_resist: float = 0.0
		var boss_enrage_ratio: float = 0.50
		var boss_enrage_atk: float = 1.35
		var boss_enrage_spd: float = 1.25
		if is_true_boss:
			boss_cfg = DataManager.normalize_boss_config(tpl.get("boss_config", {}), "")
			boss_title = str(boss_cfg.get("title", ""))
			boss_cc_resist = clampf(float(boss_cfg.get("cc_resist", 0.50)), 0.0, 1.0)
			boss_enrage_ratio = clampf(float(boss_cfg.get("enrage_hp_ratio", 0.50)), 0.1, 0.9)
			boss_enrage_atk = clampf(float(boss_cfg.get("enrage_atk_mult", 1.35)), 1.0, 3.0)
			boss_enrage_spd = clampf(float(boss_cfg.get("enrage_spd_mult", 1.25)), 1.0, 2.5)

		_add_unit(
			Team.ENEMY,
			item["rank"],
			int(item["row"]),
			str(tpl.get("name", "적")),
			s_hp,
			s_atk,
			s_spd,
			e_role_cat,
			e_type,
			0,
			str(tpl.get("element", "FIRE")),
			s_def,
			{
				"enemy_id": str(tpl.get("id", "")),
				"enemy_type": e_type,
				"enemy_tier": e_tier,
				"is_boss": is_true_boss,
				"is_miniboss": is_mini,
				"is_elite": e_tier == "ELITE",
				"boss_config": boss_cfg,
				"boss_title": boss_title,
				"cc_resist": boss_cc_resist,
				"enrage_hp_ratio": boss_enrage_ratio,
				"enrage_atk_mult": boss_enrage_atk,
				"enrage_spd_mult": boss_enrage_spd,
				"is_enraged": false,
				"category": str(tpl.get("category", "MONSTER")),
				"archetype": str(tpl.get("archetype", "SWARMER")),
				"ad": int(scaled.get("ad", s_atk)),
				"ap": int(scaled.get("ap", s_atk)),
				"basic_attack_type": str(scaled.get("damage_type", "AD")),
				"tint_color": str(tpl.get("tint_color", "")),
				"palette_swapped": bool(tpl.get("palette_swapped", false)),
				"sprite_path": str(tpl.get("sprite_path", "")),
				"rarity": "SSR" if is_true_boss else ("SR" if e_tier in ["MINIBOSS", "ELITE"] else "R"),
				"skill_id": str(active_ids[0]) if active_ids.size() >= 1 else "",
				"skill2_id": str(active_ids[1]) if active_ids.size() >= 2 else "",
				"passive_skill_ids": passive_ids,
				"season_bonus_effect": season_bonus_eff,
			}
		)

	# 적 패시브 스킬(skills.json) 및 14대 아키타입 고유 특성 전투 시작 시 일괄 발동
	var enemy_units: Array[Dictionary] = _get_living_units(Team.ENEMY)
	for eu in enemy_units:
		for p_id in eu.get("passive_skill_ids", []):
			var sk := DataManager.get_skill(str(p_id))
			if sk.is_empty():
				continue
			for eff in sk.get("effects", []):
				var etype: String = str(eff.get("effect_type", ""))
				var scope: String = str(eff.get("target_scope", "SELF"))
				var mult: float = float(eff.get("multiplier", 0.0))
				var dur: float = maxf(99.0, float(eff.get("duration", 99)))
				if scope == "ALL_ALLIES":
					for mate in enemy_units:
						StatusEffectManager.apply_effect(mate, etype, mult, dur, eu)
				else:
					StatusEffectManager.apply_effect(eu, etype, mult, dur, eu)

		var arch: String = str(eu.get("archetype", ""))
		match arch:
			"VOLATILE":
				if not StatusEffectManager.has_effect(eu, "EXPLODE_ON_DEATH"):
					StatusEffectManager.apply_effect(eu, "EXPLODE_ON_DEATH", 1.6, 99.0, eu)
			"THORNBACK":
				if not StatusEffectManager.has_effect(eu, "REFLECT"):
					StatusEffectManager.apply_effect(eu, "REFLECT", 0.25, 99.0, eu)
			"PHALANX":
				if StatusEffectManager.get_total_shield(eu) <= 0:
					StatusEffectManager.apply_effect(eu, "SHIELD", 0.8, 99.0, eu)
			"CUTTHROAT":
				eu["crit_rate"] = float(eu.get("crit_rate", 0.05)) + 0.15
				eu["armor_pen"] = float(eu.get("armor_pen", 0.0)) + 0.15
			"ARBALEST":
				eu["armor_pen"] = float(eu.get("armor_pen", 0.0)) + 0.20
			"COMMANDER":
				for mate in enemy_units:
					StatusEffectManager.apply_effect(mate, "BUFF_ATK", 0.12, 99.0, eu)


func _add_unit(
	team: Team,
	rank: Rank,
	row: int,
	unit_name: String,
	max_hp: int,
	atk: int,
	speed: int,
	role_category: String = "전위",
	job_class: String = "근접딜러",
	heal_power: int = 0,
	element: String = "FIRE",
	defense: int = 10,
	extra: Dictionary = {}
) -> void:
	var new_unit: Dictionary = {
		"id": _next_unit_id,
		"team": team,
		"rank": rank,
		"row": row,
		"name": unit_name,
		"role_category": role_category,
		"class_group": str(extra.get("class_group", DataManager.get_class_group_for_sub_class(job_class))),
		"sub_class": str(extra.get("sub_class", job_class)),
		"sub_trait": str(extra.get("sub_trait", "")),
		"job_class": job_class,
		"element": element,
		"equip_elements": (extra.get("equip_elements", []) as Array).duplicate(),
		"max_hp": max_hp,
		"hp": clampi(int(extra.get("current_hp", max_hp)), 0, int(extra.get("effective_max_hp", max_hp))),
		"hero_uid": int(extra.get("hero_uid", -1)),
		"hero_id": str(extra.get("hero_id", "")),
		"race": str(extra.get("race", "")),
		"enemy_id": str(extra.get("enemy_id", "")),
		"enemy_type": str(extra.get("enemy_type", "NORMAL")),
		"enemy_tier": DataManager.normalize_enemy_tier(extra.get("enemy_tier", ""), str(extra.get("enemy_type", "NORMAL"))),
		"is_boss": bool(extra.get("is_boss", DataManager.is_true_boss(extra))),
		"is_miniboss": bool(extra.get("is_miniboss", DataManager.is_miniboss(extra))),
		"is_elite": bool(extra.get("is_elite", DataManager.get_enemy_tier(extra) == "ELITE")),
		"boss_config": (extra.get("boss_config", {}) as Dictionary).duplicate(true),
		"boss_title": str(extra.get("boss_title", "")),
		"cc_resist": clampf(float(extra.get("cc_resist", 0.0)), 0.0, 1.0),
		"enrage_hp_ratio": clampf(float(extra.get("enrage_hp_ratio", 0.50)), 0.1, 0.9),
		"enrage_atk_mult": clampf(float(extra.get("enrage_atk_mult", 1.35)), 1.0, 3.0),
		"enrage_spd_mult": clampf(float(extra.get("enrage_spd_mult", 1.25)), 1.0, 2.5),
		"is_enraged": bool(extra.get("is_enraged", false)),
		"category": str(extra.get("category", "")),
		"archetype": str(extra.get("archetype", "")),
		"tint_color": str(extra.get("tint_color", "")),
		"palette_swapped": bool(extra.get("palette_swapped", false)),
		"ambush_active": false,
		"ambush_dmg_reduced": false,
		"action_gauge": 0.0,
		"_duration_ext": 1.0,
		"_brood_spawned": false,
		"_is_summoned": bool(extra.get("_is_summoned", false)),
		"_miracle_revived": false,
		"_miracle_pending_trauma": false,
		"_battle_kills": 0,
		"_battle_healed": 0,
		"is_guard_stance": false,
		"is_charging": false,
		"charge_cd": 1 if DataManager.is_boss_or_miniboss(extra) else 0,
		"portrait_path": str(extra.get("portrait_path", "")),
		"sprite_path": str(extra.get("sprite_path", "")),
		"is_named": bool(extra.get("is_named", false)),
		"attack_ranges": DataManager.normalize_attack_ranges(extra.get("attack_ranges", null), str(extra.get("class_group", "")), str(extra.get("role_category", ""))),
		"is_tired": bool(extra.get("is_tired", false)),
		"ad": int(extra.get("ad", atk)),
		"ap": int(extra.get("ap", atk)),
		"atk": atk,
		"basic_attack_type": str(extra.get("basic_attack_type", DataManager.get_default_basic_attack_type(str(extra.get("class_group", "")), str(extra.get("sub_class", job_class))))),
		"max_mana": int(extra.get("max_mana", 80)),
		"mana": clampi(int(extra.get("current_mana", extra.get("max_mana", 80))), 0, maxi(1, int(extra.get("effective_max_mana", extra.get("max_mana", 80))))),
		"mana_regen": int(extra.get("mana_regen", 12)),
		"def": defense,
		"heal_power": heal_power,
		"speed": speed,
		"dmg_bonus": float(extra.get("dmg_bonus", 0.0)),
		"crit_rate": float(extra.get("crit_rate", 0.05)),
		"crit_dmg": float(extra.get("crit_dmg", 1.5)),
		"armor_pen": float(extra.get("armor_pen", 0.0)),
		"final_dmg_mult": float(extra.get("final_dmg_mult", 1.0)),
		"crit_gauge": 0.0,
		"rarity": DataManager.normalize_rarity(extra.get("rarity", "N")),
		"skill_id": str(extra.get("skill_id", "")),
		"skill2_id": str(extra.get("skill2_id", "")),
		"ultimate_id": str(extra.get("ultimate_id", "")),
		"passive_skill_ids": (extra.get("passive_skill_ids", []) as Array).duplicate(),
		"season_bonus_effect": str(extra.get("season_bonus_effect", "")),
		"skill_cd": 0,
		"skill2_cd": 0,
		"ultimate_cd": 0,
		"shield": 0,
		"status_effects": [],
		"passive_bonuses": (extra.get("passive_bonuses", {}) as Dictionary).duplicate(true),
		"rank_bonuses": {},
	}
	_apply_rank_position_bonus(new_unit, true)
	_units.append(new_unit)
	_next_unit_id += 1


func _apply_rank_position_bonus(unit: Dictionary, scale_hp: bool = true) -> void:
	if unit.is_empty():
		return
	var old_eff_max: float = maxf(1.0, StatusEffectManager.get_effective_stat(unit, "max_hp"))
	var passives: Dictionary = unit.get("passive_bonuses", {})
	var bonus_cfg: Dictionary = GlobalData.get_rank_position_bonus(int(unit.get("rank", 0)))
	var base_hp: float = float(unit.get("max_hp", 50)) + float(passives.get("max_hp", 0.0))
	var base_ad: float = float(unit.get("ad", unit.get("atk", 15))) + float(passives.get("ad", 0.0))
	var base_ap: float = float(unit.get("ap", unit.get("atk", 15))) + float(passives.get("ap", 0.0))
	var base_def: float = float(unit.get("def", 10)) + float(passives.get("def", 0.0))

	var rb: Dictionary = {
		"max_hp": float(roundi(base_hp * float(bonus_cfg.get("max_hp_pct", 0.0)))),
		"ad": float(roundi(base_ad * float(bonus_cfg.get("atk_pct", 0.0)))),
		"ap": float(roundi(base_ap * float(bonus_cfg.get("atk_pct", 0.0)))),
		"atk": float(roundi(maxf(base_ad, base_ap) * float(bonus_cfg.get("atk_pct", 0.0)))),
		"def": float(roundi(base_def * float(bonus_cfg.get("def_pct", 0.0)))),
		"speed": float(bonus_cfg.get("speed", 0.0)),
		"dmg_bonus": float(bonus_cfg.get("dmg_bonus", 0.0)),
		"crit_rate": float(bonus_cfg.get("crit_rate", 0.0)),
		"crit_dmg": float(bonus_cfg.get("crit_dmg", 0.0)),
		"heal_pct": float(bonus_cfg.get("heal_pct", 0.0)),
	}
	unit["rank_bonuses"] = rb

	if int(unit.get("hp", 0)) > 0:
		var new_eff_max: int = maxi(1, roundi(StatusEffectManager.get_effective_stat(unit, "max_hp")))
		if scale_hp:
			var cur_hp: int = int(unit["hp"])
			if cur_hp >= roundi(old_eff_max):
				unit["hp"] = new_eff_max
			else:
				unit["hp"] = clampi(roundi(float(cur_hp) * (float(new_eff_max) / old_eff_max)), 1, new_eff_max)
		else:
			unit["hp"] = clampi(int(unit["hp"]), 1, new_eff_max)


func _get_unit_at(team: Team, rank: Rank, row: int) -> Dictionary:
	for unit in _units:
		if unit["team"] == team and unit["rank"] == rank and unit["row"] == row:
			return unit
	return {}


func _get_living_units(team: Team) -> Array[Dictionary]:
	var alive: Array[Dictionary] = []
	for unit in _units:
		if unit["team"] == team and int(unit["hp"]) > 0:
			alive.append(unit)
	return alive


func get_active_front_rank(team: Team) -> int:
	for rank in [Rank.FRONT, Rank.MIDDLE, Rank.BACK]:
		for unit in _units:
			if unit["team"] == team and unit["rank"] == rank and int(unit["hp"]) > 0:
				return int(rank)
	return -1


func get_active_back_rank(team: Team) -> int:
	for rank in [Rank.BACK, Rank.MIDDLE, Rank.FRONT]:
		for unit in _units:
			if unit["team"] == team and unit["rank"] == rank and int(unit["hp"]) > 0:
				return int(rank)
	return -1


func _rank_index_to_key(rank_idx: int) -> String:
	match clampi(rank_idx, 0, 2):
		0: return "FRONT"
		1: return "MID"
		_: return "BACK"


func get_basic_attack_targets_for_unit(attacker: Dictionary, target_team: Team) -> Array[Dictionary]:
	var living: Array[Dictionary] = _get_living_units(target_team)
	if living.is_empty():
		return []
	var taunters: Array[Dictionary] = _get_taunting_units(target_team)
	if not taunters.is_empty():
		return taunters
	var ranges: Dictionary = DataManager.normalize_attack_ranges(
		attacker.get("attack_ranges", null),
		str(attacker.get("class_group", "")),
		str(attacker.get("role_category", ""))
	)
	var rk: String = _rank_index_to_key(int(attacker.get("rank", 0)))
	var allowed_cells: Array = ranges.get(rk, [])
	if allowed_cells.is_empty():
		return []
	var cell_set: Dictionary = {}
	for c in allowed_cells:
		if typeof(c) == TYPE_ARRAY and (c as Array).size() >= 2:
			cell_set["%d,%d" % [int((c as Array)[0]), int((c as Array)[1])]] = true
	var out: Array[Dictionary] = []
	for u in living:
		var ukey: String = "%d,%d" % [int(u.get("rank", 0)), int(u.get("row", 0))]
		if cell_set.has(ukey):
			out.append(u)
	if str(attacker.get("sub_trait", "")) == "BACKLINE_SNIPE":
		var back_r: int = get_active_back_rank(target_team)
		for u in living:
			if int(u.get("rank", 0)) == back_r and not out.has(u):
				out.append(u)
	if out.is_empty():
		return get_targetable_units(target_team)
	return out


func is_enemy_unit_in_basic_attack_range(attacker: Dictionary, enemy_unit: Dictionary) -> bool:
	var cands: Array[Dictionary] = get_basic_attack_targets_for_unit(attacker, Team.ENEMY)
	var eid: int = int(enemy_unit.get("id", -1))
	for c in cands:
		if int(c.get("id", -2)) == eid:
			return true
	return false


func get_targetable_units(team: Team) -> Array[Dictionary]:
	var front_rank: int = get_active_front_rank(team)
	if front_rank == -1:
		return []
	var targets: Array[Dictionary] = []
	for unit in _units:
		if unit["team"] == team and int(unit["rank"]) == front_rank and int(unit["hp"]) > 0:
			targets.append(unit)
	return targets


func _get_unit_by_id(unit_id: int) -> Dictionary:
	if unit_id <= 0:
		return {}
	for unit in _units:
		if int(unit.get("id", -1)) == unit_id:
			return unit
	return {}


func _get_taunting_units(team: Team) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for unit in _units:
		if unit["team"] == team and int(unit.get("hp", 0)) > 0 and StatusEffectManager.is_taunting(unit):
			out.append(unit)
	return out


func _get_targetable_units_respecting_taunt(team: Team) -> Array[Dictionary]:
	var taunters: Array[Dictionary] = _get_taunting_units(team)
	if not taunters.is_empty():
		return taunters
	return get_targetable_units(team)


func _resolve_guard_interceptor(victim: Dictionary, logs: PackedStringArray) -> Dictionary:
	if victim.is_empty() or int(victim.get("hp", 0)) <= 0:
		return victim
	var guard_src_id: int = StatusEffectManager.get_guard_source_id(victim)
	if guard_src_id <= 0 or guard_src_id == int(victim.get("id", -1)):
		return victim
	var protector: Dictionary = _get_unit_by_id(guard_src_id)
	if protector.is_empty() or int(protector.get("hp", 0)) <= 0 or protector["team"] != victim["team"]:
		return victim
	logs.append("🛡️ [호위 발동!] %s이(가) %s 대신 공격을 막아섭니다!" % [protector["name"], victim["name"]])
	_spawn_unit_floating_text(protector, "🛡️ 호위!", "SHIELD")
	return protector


func advance_unit_in_turn_queue(unit: Dictionary, gauge_boost: float = 50.0) -> bool:
	if unit.is_empty() or int(unit.get("hp", 0)) <= 0:
		return false
	if not _active_unit.is_empty() and int(_active_unit.get("id", -1)) == int(unit.get("id", -1)):
		return false
	var cur_g: float = float(unit.get("action_gauge", 0.0))
	unit["action_gauge"] = maxf(cur_g + gauge_boost, ATB_THRESHOLD)
	_rebuild_turn_queue()
	return true


func delay_unit_in_turn_queue(unit: Dictionary, gauge_loss: float = 35.0) -> bool:
	if unit.is_empty() or int(unit.get("hp", 0)) <= 0:
		return false
	var cur_g: float = float(unit.get("action_gauge", 0.0))
	unit["action_gauge"] = maxf(0.0, cur_g - gauge_loss)
	_rebuild_turn_queue()
	return true


func _try_break_enemy_charge(target: Dictionary, logs: PackedStringArray) -> bool:
	if target.is_empty() or int(target.get("hp", 0)) <= 0:
		return false
	if not bool(target.get("is_charging", false)):
		return false
	target["is_charging"] = false
	target["charge_pattern"] = ""
	target["charge_cd"] = 2
	var bypass_caster: Dictionary = _active_unit.duplicate() if not _active_unit.is_empty() else {}
	bypass_caster["_bypass_cc_resist"] = true
	StatusEffectManager.apply_effect(target, "STUN", 1.0, 1.0, bypass_caster)
	StatusEffectManager.apply_effect(target, "SHOCK", 0.25, 2.0, bypass_caster)
	delay_unit_in_turn_queue(target, 30.0)
	_spawn_unit_floating_text(target, "⚡ 차지 차단! BREAK!", "CRIT", -14.0)
	if SoundManager != null:
		SoundManager.play_sfx("crit", 1.1)
		SoundManager.trigger_camera_shake(self, 8.0, 0.20)
	logs.append("⚡ [보스 차지 차단(BREAK)!] %s의 강공격이 붕괴되어 1턴 기절 + 2턴 받는 피해 +25%% + 행동게이지 -30%%!" % target["name"])
	return true


func _get_unit_atb_speed(unit: Dictionary) -> float:
	return maxf(1.0, StatusEffectManager.get_effective_stat(unit, "speed"))


func _pick_ready_atb_candidate(entries: Array[Dictionary]) -> int:
	var best_idx: int = -1
	for i in range(entries.size()):
		var g: float = float(entries[i]["gauge"])
		if g < ATB_THRESHOLD - 0.0001:
			continue
		if best_idx == -1:
			best_idx = i
			continue
		var bg: float = float(entries[best_idx]["gauge"])
		if absf(g - bg) > 0.001:
			if g > bg:
				best_idx = i
			continue
		var spd_i: float = float(entries[i]["spd"])
		var spd_b: float = float(entries[best_idx]["spd"])
		if absf(spd_i - spd_b) > 0.001:
			if spd_i > spd_b:
				best_idx = i
			continue
		var ua: Dictionary = entries[i]["unit"]
		var ub: Dictionary = entries[best_idx]["unit"]
		if int(ua["team"]) != int(ub["team"]):
			if int(ua["team"]) < int(ub["team"]):
				best_idx = i
			continue
		if int(ua["rank"]) != int(ub["rank"]):
			if int(ua["rank"]) < int(ub["rank"]):
				best_idx = i
			continue
		if int(ua["row"]) < int(ub["row"]):
			best_idx = i
	return best_idx


## 향후 N회 행동 순서를 ATB 게이지 공식 그대로 비파괴 시뮬레이션합니다.
func _simulate_upcoming_turn_order(steps: int = 8) -> Array[Dictionary]:
	var sim_entries: Array[Dictionary] = []
	for u in _units:
		if int(u.get("hp", 0)) > 0:
			sim_entries.append({
				"unit": u,
				"gauge": float(u.get("action_gauge", 0.0)),
				"spd": _get_unit_atb_speed(u),
			})
	var result: Array[Dictionary] = []
	if sim_entries.is_empty():
		return result

	for _step in range(steps):
		var ready_idx: int = _pick_ready_atb_candidate(sim_entries)
		if ready_idx == -1:
			var min_dt: float = INF
			for e in sim_entries:
				var need: float = maxf(0.0, ATB_THRESHOLD - float(e["gauge"]))
				var dt: float = need / maxf(1.0, float(e["spd"]))
				if dt < min_dt:
					min_dt = dt
			for e in sim_entries:
				e["gauge"] = float(e["gauge"]) + float(e["spd"]) * min_dt
			ready_idx = _pick_ready_atb_candidate(sim_entries)
		if ready_idx == -1:
			break
		var win_entry: Dictionary = sim_entries[ready_idx]
		win_entry["gauge"] = maxf(0.0, float(win_entry["gauge"]) - ATB_THRESHOLD)
		result.append(win_entry["unit"])
	return result


## 실제 ATB 게이지를 진행시켜 다음 행동 유닛 1명을 결정하고 잔여 게이지를 이월합니다.
func _pop_next_atb_unit() -> Dictionary:
	var live_entries: Array[Dictionary] = []
	for u in _units:
		if int(u.get("hp", 0)) > 0:
			live_entries.append({
				"unit": u,
				"gauge": float(u.get("action_gauge", 0.0)),
				"spd": _get_unit_atb_speed(u),
			})
	if live_entries.is_empty():
		return {}

	var ready_idx: int = _pick_ready_atb_candidate(live_entries)
	if ready_idx == -1:
		var min_dt: float = INF
		for e in live_entries:
			var need: float = maxf(0.0, ATB_THRESHOLD - float(e["gauge"]))
			var dt: float = need / maxf(1.0, float(e["spd"]))
			if dt < min_dt:
				min_dt = dt
		for e in live_entries:
			var next_g: float = float(e["gauge"]) + float(e["spd"]) * min_dt
			e["gauge"] = next_g
			(e["unit"] as Dictionary)["action_gauge"] = next_g
		ready_idx = _pick_ready_atb_candidate(live_entries)

	if ready_idx == -1:
		return {}
	var winner: Dictionary = live_entries[ready_idx]["unit"]
	winner["action_gauge"] = maxf(0.0, float(winner.get("action_gauge", ATB_THRESHOLD)) - ATB_THRESHOLD)
	_turn_counter += 1
	_round_number = 1 + int((_turn_counter - 1) / maxi(1, live_entries.size()))
	return winner


func _rebuild_turn_queue() -> void:
	_turn_queue = _simulate_upcoming_turn_order(8)


func _advance_turn() -> void:
	if not is_instance_valid(self) or not is_inside_tree() or _battle_over or _is_wave_transitioning:
		return
	_auto_turn_seq += 1
	_is_ally_auto_pending = false
	_skill_targeting_mode = false
	_item_targeting_mode = false
	_move_targeting_mode = false
	_has_moved_this_turn = false
	if _check_battle_end():
		return

	_active_unit = _pop_next_atb_unit()
	if _active_unit.is_empty():
		return
	_rebuild_turn_queue()
	_active_unit["is_guard_stance"] = false

	# 턴 시작 시 스킬 쿨다운 감소 + 아군 마나 자연 재생 + 상태이상(DoT/기절/지속턴) 처리
	for cd_key in ["skill_cd", "skill2_cd", "ultimate_cd"]:
		if int(_active_unit.get(cd_key, 0)) > 0:
			_active_unit[cd_key] = int(_active_unit[cd_key]) - 1
	if _active_unit["team"] == Team.ALLY and int(_active_unit.get("hp", 0)) > 0:
		var reg_amt: int = roundi(StatusEffectManager.get_effective_stat(_active_unit, "mana_regen"))
		if reg_amt > 0:
			_gain_unit_mana(_active_unit, reg_amt, false)

	var dot_logs: PackedStringArray = []
	var was_stunned: bool = StatusEffectManager.is_stunned(_active_unit)
	var tick_events: Array[Dictionary] = StatusEffectManager.tick_turn_effects(_active_unit)
	for ev in tick_events:
		if ev.get("type", "") == "dot":
			var eff_label: String = StatusEffectManager.get_effect_label(str(ev["effect_id"]))
			var dot_dmg: int = int(ev["damage"])
			if _active_unit["team"] == Team.ALLY and dot_dmg > 0:
				_record_combat_stat(_active_unit, "damage_taken", dot_dmg)
			_spawn_unit_damage_float(_active_unit, dot_dmg, false, 1.0, 0, true)
			dot_logs.append("[%s] %s 지속피해 -%d (남은 HP %d/%d)" % [
				_active_unit["name"],
				eff_label,
				dot_dmg,
				int(_active_unit["hp"]),
				int(_active_unit["max_hp"]),
			])
	if _active_unit["team"] == Team.ENEMY and int(_active_unit["hp"]) > 0:
		_check_boss_enrage_trigger(_active_unit, dot_logs)

	if int(_active_unit["hp"]) <= 0:
		if not _try_unit_miracle_survival(_active_unit, dot_logs):
			if not dot_logs.is_empty():
				_set_log("\n".join(dot_logs) + " [지속 피해로 전투불능!]")
			_refresh_ui()
			_advance_turn()
			return
		if not dot_logs.is_empty():
			_set_log("\n".join(dot_logs))

	if was_stunned:
		var stun_msg: String = "💫 %s은(는) 기절 상태라 행동할 수 없습니다!" % _active_unit["name"]
		if not dot_logs.is_empty():
			stun_msg = "\n".join(dot_logs) + "\n" + stun_msg
		_set_log(stun_msg)
		_refresh_ui()
		_skip_stunned_turn()
		return

	if not dot_logs.is_empty():
		_set_log("\n".join(dot_logs))

	_refresh_ui()

	if _active_unit["team"] == Team.ENEMY:
		_run_enemy_turn()
	elif GlobalData.auto_battle_mode != GlobalData.AutoBattleMode.MANUAL:
		_run_ally_auto_turn()


func _skip_stunned_turn() -> void:
	_is_busy = true
	_is_ally_auto_pending = false
	_auto_turn_seq += 1
	var my_seq: int = _auto_turn_seq
	var my_wave_seq: int = _wave_transition_seq
	await get_tree().create_timer(_get_step_delay(0.45)).timeout
	if not is_instance_valid(self) or not is_inside_tree() or _battle_over or _is_wave_transitioning or my_seq != _auto_turn_seq or my_wave_seq != _wave_transition_seq:
		return
	_is_busy = false
	_advance_turn()


func _can_unit_heal(unit: Dictionary) -> bool:
	if unit.is_empty():
		return false
	return str(unit.get("class_group", "")) == "의료" or str(unit.get("job_class", "")) == "힐러" or int(unit.get("heal_power", 0)) > 0


func _get_heal_amount(unit: Dictionary) -> int:
	return int(CombatCalculator.calculate_heal_detailed(unit, {}, 1.0, false).get("heal", 1))


func _spawn_unit_floating_text(unit: Dictionary, text: String, kind: String = "NORMAL", y_offset: float = 0.0, custom_color: Color = Color.TRANSPARENT) -> void:
	if _floating_layer == null or unit.is_empty() or not unit.has("team") or not unit.has("rank") or not unit.has("row"):
		return
	var team: Team = unit["team"]
	var key := _slot_key(int(unit["rank"]) as Rank, int(unit["row"]))
	var view: Dictionary = _slot_views.get(team, {}).get(key, {})
	var slot_root: Control = view.get("slot_root", null)
	if slot_root == null or not is_instance_valid(slot_root):
		return
	var pos: Vector2 = slot_root.global_position + slot_root.size * Vector2(0.5, 0.35) - _floating_layer.global_position + Vector2(0.0, y_offset)
	CombatFeedbackUI.spawn_floating_text(_floating_layer, pos, text, kind, GlobalData.battle_speed_mult, custom_color)


func _spawn_unit_damage_float(target: Dictionary, dmg: int, is_crit: bool, elem_mult: float, shield_absorbed: int = 0, is_dot: bool = false, resonance_bonus: float = 0.0, effective_element: String = "NONE") -> void:
	var info: Dictionary = CombatFeedbackUI.classify_damage_display(dmg, is_crit, elem_mult, is_dot, resonance_bonus, effective_element)
	var custom_col: Color = info.get("color", Color.TRANSPARENT)
	_spawn_unit_floating_text(target, str(info["text"]), str(info["kind"]), 0.0, custom_col)
	if shield_absorbed > 0:
		_spawn_unit_floating_text(target, "보호막 -%d" % shield_absorbed, "SHIELD", -22.0)
	if not is_dot and dmg > 0 and SoundManager != null:
		if is_crit:
			SoundManager.play_sfx("crit")
			SoundManager.trigger_camera_shake(self, 6.5, 0.16)
		else:
			SoundManager.play_sfx("hit")


func _gain_unit_mana(unit: Dictionary, amount: int, show_float: bool = true) -> int:
	if unit.is_empty() or int(unit.get("hp", 0)) <= 0 or amount <= 0:
		return 0
	var max_mp: int = maxi(0, roundi(StatusEffectManager.get_effective_stat(unit, "max_mana")))
	if max_mp <= 0:
		return 0
	var prev_mp: int = clampi(int(unit.get("mana", 0)), 0, max_mp)
	var new_mp: int = mini(max_mp, prev_mp + amount)
	unit["mana"] = new_mp
	var gained: int = new_mp - prev_mp
	if gained > 0 and show_float:
		_spawn_unit_floating_text(unit, "+%d MP" % gained, "SHIELD", -14.0)
	return gained


func heal_unit(target: Dictionary, amount: int) -> int:
	if target.is_empty() or int(target.get("hp", 0)) <= 0 or amount <= 0:
		return 0
	var prev_hp: int = int(target["hp"])
	var max_hp: int = roundi(StatusEffectManager.get_effective_stat(target, "max_hp"))
	var new_hp: int = mini(max_hp, prev_hp + amount)
	target["hp"] = new_hp
	var healed: int = new_hp - prev_hp
	if healed > 0:
		_spawn_unit_floating_text(target, "+%d" % healed, "HEAL")
	return healed


func _get_skill_key_for_slot(slot_name: String) -> Dictionary:
	match slot_name:
		"active2":
			return {"id_key": "skill2_id", "cd_key": "skill2_cd", "label": "액티브 2"}
		"ultimate":
			return {"id_key": "ultimate_id", "cd_key": "ultimate_cd", "label": "궁극기"}
		_:
			return {"id_key": "skill_id", "cd_key": "skill_cd", "label": "액티브 1"}


func _get_active_unit_skill(slot_name: String = "") -> Dictionary:
	if _active_unit.is_empty():
		return {}
	var use_slot: String = slot_name if not slot_name.is_empty() else _selected_skill_slot
	var rarity: String = DataManager.normalize_rarity(_active_unit.get("rarity", "N"))
	var rules: Dictionary = DataManager.get_skill_slot_rules(rarity, bool(_active_unit.get("is_named", false)))
	if not bool(rules.get(use_slot, false)):
		return {}
	var meta: Dictionary = _get_skill_key_for_slot(use_slot)
	var skill_id: String = str(_active_unit.get(meta["id_key"], ""))
	if skill_id.is_empty():
		return {}
	return DataManager.get_skill(skill_id)


func _is_scope_auto_cast(scope: String) -> bool:
	return scope == "ALL_ENEMIES" or scope == "ALL_ALLIES" or scope == "SELF"


func _is_scope_ally(scope: String) -> bool:
	return scope == "SELF" or scope == "SINGLE_ALLY" or scope == "ALL_ALLIES"


func _on_guard_action_pressed() -> void:
	if _battle_over or _is_wave_transitioning or _is_busy or _active_unit.is_empty() or _active_unit["team"] != Team.ALLY:
		return
	_skill_targeting_mode = false
	_item_targeting_mode = false
	_move_targeting_mode = false
	_pending_item_id = ""
	_active_unit["is_guard_stance"] = true
	var eff_max_hp: float = StatusEffectManager.get_effective_stat(_active_unit, "max_hp")
	var sh_amt: int = maxi(1, roundi(eff_max_hp * 0.12))
	StatusEffectManager.add_flat_shield(_active_unit, sh_amt, 1.0, "방어 태세")
	var mp_guard: int = _gain_unit_mana(_active_unit, 14, false)
	var mp_g_note: String = ", MP +%d" % mp_guard if mp_guard > 0 else ""
	_spawn_unit_floating_text(_active_unit, "🛡️ 방어 (+보호막 %d)" % sh_amt, "SHIELD")
	_set_log("🛡️ [방어 태세] %s이(가) 다음 턴까지 받는 피해 40%% 감소 및 보호막 +%d%s을 얻고 대기합니다." % [_active_unit["name"], sh_amt, mp_g_note])
	_advance_turn()


func _on_move_action_pressed() -> void:
	if _battle_over or _is_wave_transitioning or _is_busy or _has_moved_this_turn or _active_unit.is_empty() or _active_unit["team"] != Team.ALLY:
		return
	if _move_targeting_mode:
		_move_targeting_mode = false
		_set_log("위치 이동을 취소했습니다.")
	else:
		_move_targeting_mode = true
		_skill_targeting_mode = false
		_item_targeting_mode = false
		_pending_item_id = ""
		_set_log("[위치 이동 (턴당 1회 무료)] 상하좌우 인접한 아군 빈 칸 또는 아군 유닛을 클릭해 이동/교대하세요.")
	_refresh_ui()


func _is_valid_ally_move_slot(rank: Rank, row: int) -> bool:
	if _active_unit.is_empty() or _active_unit["team"] != Team.ALLY:
		return false
	var cur_r: int = int(_active_unit.get("rank", 0))
	var cur_w: int = int(_active_unit.get("row", 0))
	if absi(int(rank) - cur_r) + absi(row - cur_w) != 1:
		return false
	var occ: Dictionary = _get_unit_at(Team.ALLY, rank, row)
	if not occ.is_empty() and int(occ.get("hp", 0)) <= 0:
		return false
	return true


func _execute_ally_move_to(dest_rank: Rank, dest_row: int) -> void:
	if not _is_valid_ally_move_slot(dest_rank, dest_row):
		return
	var cur_rank: Rank = int(_active_unit["rank"]) as Rank
	var cur_row: int = int(_active_unit["row"])
	var occ: Dictionary = _get_unit_at(Team.ALLY, dest_rank, dest_row)
	var rank_changed: bool = (int(cur_rank) != int(dest_rank))
	if not occ.is_empty():
		occ["rank"] = cur_rank
		occ["row"] = cur_row
		_active_unit["rank"] = dest_rank
		_active_unit["row"] = dest_row
		_apply_rank_position_bonus(_active_unit, true)
		_apply_rank_position_bonus(occ, true)
		_set_log("⇄ [위치 교대] %s(%s) ⇄ %s(%s) 자리 교대 완료! (%s)" % [
			_active_unit["name"], RANK_NAMES[int(dest_rank)],
			occ["name"], RANK_NAMES[int(cur_rank)],
			GlobalData.get_rank_bonus_summary(int(dest_rank)),
		])
	else:
		_active_unit["rank"] = dest_rank
		_active_unit["row"] = dest_row
		_apply_rank_position_bonus(_active_unit, true)
		var bonus_note: String = " (%s)" % GlobalData.get_rank_bonus_summary(int(dest_rank)) if rank_changed else ""
		_set_log("⇄ [위치 이동] %s: %s %d행으로 이동!%s" % [_active_unit["name"], RANK_NAMES[int(dest_rank)], dest_row + 1, bonus_note])
	_move_targeting_mode = false
	_has_moved_this_turn = true
	_refresh_ui()


func _on_skill_slot_pressed(slot_name: String) -> void:
	if _battle_over or _is_wave_transitioning or _active_unit.is_empty() or _active_unit["team"] != Team.ALLY:
		return
	if StatusEffectManager.is_silenced(_active_unit):
		_set_log("🔇 %s은(는) [침묵] 상태라 액티브/궁극기를 사용할 수 없습니다! (기본 공격·방어·이동·아이템만 가능)" % _active_unit["name"])
		return
	var can_interrupt_auto_ult: bool = (
		_is_busy
		and _is_ally_auto_pending
		and slot_name == "ultimate"
		and GlobalData.auto_battle_mode == GlobalData.AutoBattleMode.AUTO_SAVE_ULT
	)
	if _is_busy and not can_interrupt_auto_ult:
		return
	var skill: Dictionary = _get_active_unit_skill(slot_name)
	var meta: Dictionary = _get_skill_key_for_slot(slot_name)
	if skill.is_empty() or int(_active_unit.get(meta["cd_key"], 0)) > 0:
		return
	var mana_cost: int = DataManager.get_skill_mana_cost(skill)
	var cur_mana: int = int(_active_unit.get("mana", 0))
	if _active_unit["team"] == Team.ALLY and cur_mana < mana_cost:
		_set_log("💧 마나가 부족합니다! (%s: 필요 MP %d / 현재 MP %d)" % [str(skill.get("name", "")), mana_cost, cur_mana])
		_refresh_ui()
		return

	var effects: Array = skill.get("effects", [])
	if effects.is_empty():
		return

	if can_interrupt_auto_ult:
		_auto_turn_seq += 1
		_is_ally_auto_pending = false
		_is_busy = false
		var smart_target: Dictionary = _pick_smart_target_for_skill(_active_unit, skill)
		_execute_skill(_active_unit, skill, smart_target, slot_name)
		_advance_turn()
		return

	var primary_scope: String = str(effects[0].get("target_scope", "SINGLE_FRONT"))
	if _is_scope_auto_cast(primary_scope):
		_execute_skill(_active_unit, skill, {}, slot_name)
		_advance_turn()
		return

	if _skill_targeting_mode and _selected_skill_slot == slot_name:
		_skill_targeting_mode = false
		_set_log("스킬 사용을 취소하고 기본 행동 모드로 돌아왔습니다.")
	else:
		_selected_skill_slot = slot_name
		_skill_targeting_mode = true
		_item_targeting_mode = false
		_move_targeting_mode = false
		_pending_item_id = ""
		_set_log("[%s 대기: %s] 주황/초록으로 표시된 대상을 클릭하세요. (취소하려면 버튼 재클릭)" % [meta["label"], skill["name"]])
	_refresh_ui()


func _on_slot_pressed(team: Team, rank: Rank, row: int) -> void:
	if _battle_over or _is_wave_transitioning or _is_busy:
		return
	if _active_unit.is_empty() or _active_unit["team"] != Team.ALLY:
		return

	if _move_targeting_mode:
		if team == Team.ALLY and _is_valid_ally_move_slot(rank, row):
			_execute_ally_move_to(rank, row)
		return

	var target: Dictionary = _get_unit_at(team, rank, row)
	if target.is_empty():
		return

	if _item_targeting_mode:
		var item: Dictionary = DataManager.get_item(_pending_item_id)
		if item.is_empty():
			_item_targeting_mode = false
			_pending_item_id = ""
			return
		var itype: String = str(item.get("item_type", "HEAL_HP"))
		var i_scope: String = str(item.get("target_scope", "SINGLE_ALLY"))
		if itype == "REVIVE_ALLY":
			if team != Team.ALLY or int(target["hp"]) > 0:
				return
			_execute_combat_item(_active_unit, item, target)
			_advance_turn()
			return
		if int(target["hp"]) <= 0:
			return
		var valid_ally: bool = (i_scope == "SINGLE_ALLY" and team == Team.ALLY)
		var valid_enemy: bool = (i_scope == "SINGLE_ENEMY" and team == Team.ENEMY)
		if not (valid_ally or valid_enemy):
			return
		_execute_combat_item(_active_unit, item, target)
		_advance_turn()
		return

	if int(target["hp"]) <= 0:
		return

	if _skill_targeting_mode:
		var skill: Dictionary = _get_active_unit_skill(_selected_skill_slot)
		var sk_effects: Array = skill.get("effects", []) if not skill.is_empty() else []
		if skill.is_empty() or sk_effects.is_empty():
			_skill_targeting_mode = false
			return
		var primary_scope: String = str(sk_effects[0].get("target_scope", "SINGLE_FRONT"))
		if not _is_valid_skill_click_target(target, primary_scope):
			return
		_execute_skill(_active_unit, skill, target, _selected_skill_slot)
		_advance_turn()
		return

	if team == Team.ALLY:
		if not _can_unit_heal(_active_unit):
			return
		var eff_target_max: int = roundi(StatusEffectManager.get_effective_stat(target, "max_hp"))
		if int(target["hp"]) >= eff_target_max:
			_set_log("%s은(는) 이미 최대 체력입니다." % target["name"])
			return
		_execute_heal(_active_unit, target)
		_advance_turn()
		return

	var active_rank: int = get_active_front_rank(Team.ENEMY)
	var can_back_snipe: bool = (str(_active_unit.get("sub_trait", "")) == "BACKLINE_SNIPE" and int(target["rank"]) == get_active_back_rank(Team.ENEMY))
	if int(target["rank"]) != active_rank and not can_back_snipe:
		return

	_execute_attack(_active_unit, target)
	_advance_turn()


func _is_valid_skill_click_target(target: Dictionary, scope: String) -> bool:
	var t_team: Team = target["team"]
	var t_rank: int = int(target["rank"])
	match scope:
		"SINGLE_FRONT", "ROW":
			return t_team == Team.ENEMY and t_rank == get_active_front_rank(Team.ENEMY)
		"SINGLE_BACK":
			return t_team == Team.ENEMY and t_rank == get_active_back_rank(Team.ENEMY)
		"CUSTOM_GRID", "CROSS", "SQUARE_2X2", "COLUMN", "AOE_SMALL", "AOE_LARGE":
			return t_team == Team.ENEMY
		"SINGLE_ALLY":
			return t_team == Team.ALLY
		_:
			return false


func _resolve_effect_targets(caster: Dictionary, scope: String, clicked_target: Dictionary, custom_cells: Array = []) -> Array[Dictionary]:
	var caster_team: Team = caster["team"]
	var enemy_team: Team = Team.ENEMY if caster_team == Team.ALLY else Team.ALLY
	var out: Array[Dictionary] = []

	# 범위 스킬에 커스텀 9칸 절대 사거리가 지정된 경우 해당 9칸 좌표를 그대로 타격
	if DataManager.is_aoe_target_scope(scope) and not custom_cells.is_empty():
		var norm_cells: Array = DataManager.normalize_custom_target_cells(custom_cells)
		var cset: Dictionary = {}
		for c in norm_cells:
			cset["%d,%d" % [int(c[0]), int(c[1])]] = true
		for u in _get_living_units(enemy_team):
			if cset.has("%d,%d" % [int(u.get("rank", 0)), int(u.get("row", 0))]):
				out.append(u)
		return out

	var anchor: Dictionary = clicked_target
	if anchor.is_empty() or anchor.get("team") != enemy_team or int(anchor.get("hp", 0)) <= 0:
		var front_list := get_targetable_units(enemy_team)
		if not front_list.is_empty():
			anchor = front_list[0]

	match scope:
		"SELF":
			out.append(caster)
		"SINGLE_ALLY":
			if not clicked_target.is_empty() and clicked_target["team"] == caster_team and int(clicked_target["hp"]) > 0:
				out.append(clicked_target)
			else:
				var allies := _get_living_units(caster_team)
				if not allies.is_empty():
					out.append(allies[0])
		"ALL_ALLIES":
			out = _get_living_units(caster_team)
		"ALL_ENEMIES", "AOE_LARGE":
			out = _get_living_units(enemy_team)
		"ROW":
			var target_rank: int = int(anchor["rank"]) if not anchor.is_empty() else get_active_front_rank(enemy_team)
			for u in _get_living_units(enemy_team):
				if int(u["rank"]) == target_rank:
					out.append(u)
		"COLUMN":
			var target_row: int = int(anchor["row"]) if not anchor.is_empty() else 1
			for u in _get_living_units(enemy_team):
				if int(u["row"]) == target_row:
					out.append(u)
		"CROSS", "AOE_SMALL":
			if not anchor.is_empty():
				var cr: int = int(anchor["rank"])
				var cw: int = int(anchor["row"])
				for u in _get_living_units(enemy_team):
					var dr: int = absi(int(u["rank"]) - cr)
					var dw: int = absi(int(u["row"]) - cw)
					if dr + dw <= 1:
						out.append(u)
		"SQUARE_2X2":
			if not anchor.is_empty():
				var base_r: int = clampi(int(anchor["rank"]), 0, 1)
				var base_w: int = clampi(int(anchor["row"]), 0, 1)
				for u in _get_living_units(enemy_team):
					var ur: int = int(u["rank"])
					var uw: int = int(u["row"])
					if ur >= base_r and ur <= base_r + 1 and uw >= base_w and uw <= base_w + 1:
						out.append(u)
		"SINGLE_BACK":
			if not clicked_target.is_empty() and clicked_target["team"] == enemy_team and int(clicked_target["hp"]) > 0:
				out.append(clicked_target)
			else:
				var back_rank: int = get_active_back_rank(enemy_team)
				for u in _get_living_units(enemy_team):
					if int(u["rank"]) == back_rank:
						out.append(u)
						break
		_:
			if not clicked_target.is_empty() and clicked_target["team"] == enemy_team and int(clicked_target["hp"]) > 0:
				out.append(clicked_target)
			else:
				var front := get_targetable_units(enemy_team)
				if not front.is_empty():
					out.append(front[0])
	return out


func _execute_skill(caster: Dictionary, skill: Dictionary, clicked_target: Dictionary, slot_name: String = "active1") -> void:
	var meta: Dictionary = _get_skill_key_for_slot(slot_name)
	caster[meta["cd_key"]] = int(skill.get("cooldown", 2))
	var mana_cost: int = DataManager.get_skill_mana_cost(skill)
	if caster["team"] == Team.ALLY and mana_cost > 0:
		caster["mana"] = maxi(0, int(caster.get("mana", 0)) - mana_cost)
	_skill_targeting_mode = false

	var sk_dmg_type: String = DataManager.get_skill_damage_type(skill)
	var mp_spent_tag: String = " (MP -%d)" % mana_cost if (caster["team"] == Team.ALLY and mana_cost > 0) else ""
	var logs: PackedStringArray = ["★ [%s] %s 발동: <%s>%s" % [caster["name"], meta["label"], skill["name"], mp_spent_tag]]
	if slot_name == "ultimate":
		_show_ultimate_cutin_banner(caster, skill)
		if SoundManager != null:
			SoundManager.play_sfx("crit", 1.1)
			SoundManager.trigger_camera_shake(self, 7.5, 0.20)
	var effects: Array = skill.get("effects", [])
	var spd_resort_needed: bool = false
	var manual_queue_changed: bool = false
	var mage_mana_bonus_done: bool = false

	for eff in effects:
		if int(caster.get("hp", 0)) <= 0:
			break
		var eff_type: String = str(eff.get("effect_type", "DAMAGE"))
		var scope: String = str(eff.get("target_scope", "SINGLE_FRONT"))
		var mult: float = float(eff.get("multiplier", 1.0))
		var dur: float = float(eff.get("duration", 1))
		var targets: Array[Dictionary] = _resolve_effect_targets(caster, scope, clicked_target, eff.get("custom_target_cells", []))

		if eff_type == "SHUFFLE_POS":
			if not targets.is_empty():
				var target_team: Team = targets[0]["team"]
				if _shuffle_team_positions(target_team, logs):
					for sh_u in _get_living_units(target_team):
						_try_break_enemy_charge(sh_u, logs)
			continue

		for target in targets:
			if int(caster.get("hp", 0)) <= 0:
				break
			if int(target["hp"]) <= 0:
				continue
			if eff_type == "DAMAGE":
				var hit_target: Dictionary = target
				if scope in ["SINGLE_FRONT", "SINGLE_BACK"] and target["team"] != caster["team"]:
					hit_target = _resolve_guard_interceptor(target, logs)
				var prev_front: int = get_active_front_rank(hit_target["team"])
				var eff_calc: Dictionary = eff.duplicate()
				eff_calc["damage_type"] = sk_dmg_type
				eff_calc["is_skill"] = true
				if str(eff_calc.get("element", "")).strip_edges().is_empty():
					eff_calc["element"] = str(skill.get("element", ""))
				var calc: Dictionary = CombatCalculator.calculate_skill_damage(caster, hit_target, eff_calc)
				var dmg: int = int(calc["damage"])
				var sense_tag: String = ""
				if caster["team"] == Team.ENEMY and bool(caster.get("ambush_dmg_reduced", false)):
					dmg = maxi(1, roundi(float(dmg) * 0.70))
					sense_tag = " [👁위험감지 -30%]"
				var hit_res: Dictionary = StatusEffectManager.apply_damage_with_shield(hit_target, dmg)
				if caster["team"] == Team.ALLY and hit_target["team"] == Team.ENEMY and dmg > 0:
					_record_combat_stat(caster, "damage_dealt", dmg)
				if hit_target["team"] == Team.ALLY and dmg > 0:
					_record_combat_stat(hit_target, "damage_taken", dmg)
				if str(caster.get("sub_trait", "")) == "LIFESTEAL" and dmg > 0 and int(caster.get("hp", 0)) > 0:
					var ls_heal: int = heal_unit(caster, maxi(1, roundi(float(dmg) * 0.18)))
					if ls_heal > 0:
						if caster["team"] == Team.ALLY:
							_record_combat_stat(caster, "healing_done", ls_heal)
						_spawn_unit_floating_text(caster, "흡혈 +%d" % ls_heal, "HEAL", -14.0)
				var crit_tag: String = " [치명타!]" if bool(calc["is_crit"]) else ""
				var shield_tag: String = " (보호막 -%d)" % int(hit_res["shield_absorbed"]) if int(hit_res["shield_absorbed"]) > 0 else ""
				var elem_mult: float = float(calc["element_multiplier"])
				var res_b: float = float(calc.get("element_resonance_bonus", 0.0))
				var eff_el_sk: String = str(calc.get("effective_element", "NONE"))
				var res_tag: String = " [속성공명 +%d%%]" % roundi(res_b * 100.0) if res_b > 0.001 else ""
				_spawn_unit_damage_float(hit_target, dmg, bool(calc["is_crit"]), elem_mult, int(hit_res["shield_absorbed"]), false, res_b, eff_el_sk)
				var elem_tag: String = " [상성%sx]" % str(snappedf(elem_mult, 0.01)) if elem_mult > 1.05 else (" [반감%sx]" % str(snappedf(elem_mult, 0.01)) if elem_mult < 0.95 else "")
				var t_max: int = roundi(StatusEffectManager.get_effective_stat(hit_target, "max_hp"))
				logs.append("→ %s에게 %d [%s]피해%s%s%s%s%s (HP %d/%d)" % [
					hit_target["name"], dmg, sk_dmg_type, crit_tag, elem_tag, res_tag, sense_tag, shield_tag, hit_target["hp"], t_max
				])
				if not mage_mana_bonus_done and caster["team"] == Team.ALLY and elem_mult >= 1.45 and str(caster.get("class_group", "")) == "술사":
					mage_mana_bonus_done = true
					var mp_b: int = _gain_unit_mana(caster, 8, false)
					if mp_b > 0:
						logs.append("  ↳ 💧 [술사: 원소 증폭] 상성 우위로 마나 +%d 회복!" % mp_b)
				_apply_unit_reactive_passives(caster, hit_target, dmg, logs)
				_try_unit_miracle_survival(hit_target, logs)
				if hit_target["team"] == Team.ENEMY and int(hit_target["hp"]) > 0:
					_check_boss_enrage_trigger(hit_target, logs)
				if int(hit_target["hp"]) == 0:
					if caster["team"] == Team.ALLY:
						caster["_battle_kills"] = int(caster.get("_battle_kills", 0)) + 1
						_record_combat_stat(caster, "kills", 1)
					if caster["team"] == Team.ALLY and str(caster.get("class_group", "")) == "근위":
						StatusEffectManager.apply_effect(caster, "KILL_SPD_BOOST", 2.0, 2.0, caster)
						spd_resort_needed = true
						logs.append("  ↳ ⚡ [근위: 파쇄 돌격] 처치 보너스로 %s 다음 턴 SPD +2!" % caster["name"])
					var new_front: int = get_active_front_rank(hit_target["team"])
					if new_front != -1 and new_front != prev_front:
						logs.append("★ [열 붕괴!] %s 전멸 → %s 타겟팅!" % [RANK_NAMES[prev_front], RANK_NAMES[new_front]])
			elif eff_type == "HEAL":
				var h_calc: Dictionary = CombatCalculator.calculate_heal_detailed(caster, target, mult, true)
				var heal_val: int = int(h_calc["heal"])
				var healed: int = heal_unit(target, heal_val)
				if healed > 0 and SoundManager != null:
					SoundManager.play_sfx("heal")
				if bool(h_calc.get("is_crit", false)) and healed > 0:
					_spawn_unit_floating_text(target, "★ 치명 치유!", "CRIT", -20.0)
				if caster["team"] == Team.ALLY and healed > 0:
					caster["_battle_healed"] = int(caster.get("_battle_healed", 0)) + healed
					_record_combat_stat(caster, "healing_done", healed)
				if str(caster.get("class_group", "")) == "의료":
					StatusEffectManager.apply_effect(target, "DMG_REDUCE", 0.10, 1.0, caster)
					_gain_unit_mana(target, 5, false)
				if str(caster.get("sub_trait", "")) == "WARD_PURIFY":
					StatusEffectManager.clear_debuffs(target)
					_gain_unit_mana(target, 4, false)
				var t_max: int = roundi(StatusEffectManager.get_effective_stat(target, "max_hp"))
				var crit_h_tag: String = " [치명 치유!]" if bool(h_calc.get("is_crit", false)) else ""
				logs.append("→ %s 체력 +%d 회복%s%s (HP %d/%d)" % [
					target["name"],
					healed,
					crit_h_tag,
					" [구호 결계 -10%]" if str(caster.get("class_group", "")) == "의료" else "",
					target["hp"],
					t_max,
				])
			elif eff_type == "ACTION_ADVANCE":
				if advance_unit_in_turn_queue(target):
					manual_queue_changed = true
					_spawn_unit_floating_text(target, "⚡ 턴 가속!", "CRIT")
					if SoundManager != null:
						SoundManager.play_sfx("buff")
					logs.append("  ↳ ⚡ [턴 가속] %s의 행동 순서가 즉시 다음 차례로 당겨졌습니다!" % target["name"])
			elif eff_type == "ACTION_DELAY":
				if delay_unit_in_turn_queue(target):
					manual_queue_changed = true
					_spawn_unit_floating_text(target, "⏳ 턴 지연", "NORMAL")
					logs.append("  ↳ ⏳ [턴 지연] %s의 행동 순서가 큐 맨 뒤로 밀렸습니다!" % target["name"])
			elif StatusEffectManager.is_displacement_effect(eff_type):
				var moved_ok: bool = _apply_displacement_effect(eff_type, target, mult, logs, caster)
				if moved_ok:
					if str(caster.get("sub_trait", "")) == "FORCE_DISPLACE" and int(target["hp"]) > 0:
						StatusEffectManager.apply_effect(target, "DEF_DOWN", 0.15, 1.0, caster)
				if moved_ok or not bool(target.get("displacement_immune", false)):
					_try_break_enemy_charge(target, logs)
			elif eff_type == "GUARD":
				if int(target.get("id", -1)) == int(caster.get("id", -2)):
					continue
				StatusEffectManager.apply_effect(target, "GUARD", mult, dur, caster)
				if SoundManager != null:
					SoundManager.play_sfx("buff")
				logs.append("→ %s에게 [%s의 호위] 부여 (%d턴)" % [target["name"], caster["name"], int(dur)])
			else:
				var applied: Dictionary = StatusEffectManager.apply_effect(target, eff_type, mult, dur, caster)
				if not applied.is_empty() and not StatusEffectManager.is_debuff(eff_type) and SoundManager != null:
					SoundManager.play_sfx("buff")
				var eff_name: String = StatusEffectManager.get_effect_label(eff_type)
				var target_cc_res: float = clampf(float(target.get("cc_resist", 0.0)), 0.0, 1.0)
				if applied.is_empty() and StatusEffectManager.is_debuff(eff_type):
					if target_cc_res > 0.0 and eff_type in ["STUN", "SILENCE"]:
						_spawn_unit_floating_text(target, "🛡 CC 내성 저항!", "SHIELD", -16.0)
						logs.append("→ 🛡 [보스 CC 내성 %d%%] %s이(가) [%s] 효과를 저항했습니다!" % [roundi(target_cc_res * 100.0), target["name"], eff_name])
					else:
						_spawn_unit_floating_text(target, "저항!", "SHIELD", -14.0)
						logs.append("→ %s이(가) [%s] 효과를 저항했습니다." % [target["name"], eff_name])
				elif eff_type == "SHIELD":
					var sh_gain: int = int(applied.get("value", 0))
					if sh_gain > 0:
						_spawn_unit_floating_text(target, "보호막 +%d" % sh_gain, "SHIELD")
					logs.append("→ %s에게 보호막 +%d (%d턴)" % [target["name"], sh_gain, int(dur)])
				else:
					if eff_type == "STUN":
						_try_break_enemy_charge(target, logs)
					if eff_type == "SLOW" and target_cc_res > 0.0:
						logs.append("→ %s에게 [%s] 부여 (보스 CC내성 %d%%로 경감)" % [target["name"], eff_name, roundi(target_cc_res * 100.0)])
					else:
						logs.append("→ %s에게 [%s] 부여 (%d턴)" % [target["name"], eff_name, int(dur)])

	if caster["team"] == Team.ENEMY and bool(caster.get("ambush_dmg_reduced", false)) and _skill_has_effect(skill, PackedStringArray(["DAMAGE"])):
		caster["ambush_dmg_reduced"] = false

	_rebuild_turn_queue()
	_set_log("\n".join(logs))


func _apply_displacement_effect(eff_type: String, target: Dictionary, mult: float, logs: PackedStringArray, caster: Dictionary = {}) -> bool:
	var cur_rank: int = int(target.get("rank", 0))
	var steps: int = maxi(1, roundi(mult))
	var dest_rank: int = cur_rank
	var action_label: String = "배치 이동"
	var guaranteed: bool = (not caster.is_empty() and str(caster.get("class_group", "")) == "특수")
	if not guaranteed and bool(target.get("displacement_immune", false)):
		logs.append("→ %s은(는) 강제 이동에 저항했습니다." % target["name"])
		return false
	match eff_type:
		"PUSH_BACK":
			dest_rank = mini(2, cur_rank + steps)
			action_label = "강제 후퇴" + ("(특수100%)" if guaranteed else "")
		"PULL_FRONT":
			dest_rank = maxi(0, cur_rank - steps)
			action_label = "강제 견인" + ("(특수100%)" if guaranteed else "")
		"SWAP_POS":
			dest_rank = 2 if cur_rank == 0 else 0
			action_label = "진형 교체" + ("(특수100%)" if guaranteed else "")
	if dest_rank == cur_rank:
		logs.append("→ %s은(는) 이미 %s 끝열이라 이동하지 않았습니다." % [target["name"], RANK_NAMES[cur_rank]])
		return false

	var team: Team = target["team"]
	var old_row: int = int(target.get("row", 0))
	var occupant: Dictionary = _get_unit_at(team, dest_rank as Rank, old_row)
	if not occupant.is_empty():
		for r_cand in [0, 1, 2]:
			if _get_unit_at(team, dest_rank as Rank, r_cand).is_empty():
				occupant = {}
				target["rank"] = dest_rank as Rank
				target["row"] = r_cand
				_apply_rank_position_bonus(target, true)
				logs.append("  ↳ ⇄ [%s] %s: %s → %s 이동!" % [action_label, target["name"], RANK_NAMES[cur_rank], RANK_NAMES[dest_rank]])
				return true
		var occ_rank: int = int(occupant["rank"])
		var occ_row: int = int(occupant["row"])
		occupant["rank"] = cur_rank as Rank
		occupant["row"] = old_row
		target["rank"] = occ_rank as Rank
		target["row"] = occ_row
		_apply_rank_position_bonus(target, true)
		_apply_rank_position_bonus(occupant, true)
		logs.append("  ↳ ⇄ [%s] %s(%s) ⇄ %s(%s) 위치 맞교환!" % [action_label, target["name"], RANK_NAMES[occ_rank], occupant["name"], RANK_NAMES[cur_rank]])
		return true

	target["rank"] = dest_rank as Rank
	_apply_rank_position_bonus(target, true)
	logs.append("  ↳ ⇄ [%s] %s: %s → %s 이동! (%s)" % [action_label, target["name"], RANK_NAMES[cur_rank], RANK_NAMES[dest_rank], GlobalData.get_rank_bonus_summary(dest_rank)])
	return true


func _shuffle_team_positions(team: Team, logs: PackedStringArray) -> bool:
	var living: Array[Dictionary] = _get_living_units(team)
	if living.is_empty():
		return false
	var corpse_cells: Dictionary = {}
	for u in _units:
		if u["team"] == team and int(u.get("hp", 0)) <= 0:
			corpse_cells["%d,%d" % [int(u["rank"]), int(u["row"])]] = true

	var avail_cells: Array[Vector2i] = []
	for r in [0, 1, 2]:
		for w in [0, 1, 2]:
			if not corpse_cells.has("%d,%d" % [r, w]):
				avail_cells.append(Vector2i(r, w))
	if avail_cells.size() < living.size():
		return false

	avail_cells.shuffle()
	for i in range(living.size()):
		var u: Dictionary = living[i]
		var cell: Vector2i = avail_cells[i]
		u["rank"] = cell.x as Rank
		u["row"] = cell.y
		_apply_rank_position_bonus(u, true)

	var team_name: String = "아군" if team == Team.ALLY else "적군"
	logs.append("  ↳ 🌀 [진형 교란] %s 전원의 위치가 무작위로 재배치되었습니다! (열 보너스 갱신)" % team_name)
	return true


func _apply_unit_reactive_passives(attacker: Dictionary, victim: Dictionary, dealt_dmg: int, logs: PackedStringArray) -> void:
	# 1) 피격 반사 (REFLECT)
	var reflect_ratio: float = StatusEffectManager.get_effect_value(victim, "REFLECT")
	if reflect_ratio > 0.0 and int(attacker.get("hp", 0)) > 0 and dealt_dmg > 0:
		var ref_dmg: int = maxi(1, roundi(float(dealt_dmg) * reflect_ratio))
		var ref_res: Dictionary = StatusEffectManager.apply_damage_with_shield(attacker, ref_dmg)
		if victim["team"] == Team.ALLY and attacker["team"] == Team.ENEMY:
			_record_combat_stat(victim, "damage_dealt", ref_dmg)
		if attacker["team"] == Team.ALLY:
			_record_combat_stat(attacker, "damage_taken", ref_dmg)
		_spawn_unit_damage_float(attacker, ref_dmg, false, 1.0, int(ref_res["shield_absorbed"]), true)
		logs.append("  ↳ [가시 반사] %s → %s에게 %d 반사 피해! (HP %d/%d)" % [
			victim["name"], attacker["name"], ref_dmg, attacker["hp"], attacker["max_hp"]
		])
		_try_unit_miracle_survival(attacker, logs)
		if attacker["team"] == Team.ENEMY:
			if int(attacker.get("hp", 0)) <= 0 and victim["team"] == Team.ALLY:
				victim["_battle_kills"] = int(victim.get("_battle_kills", 0)) + 1
				_record_combat_stat(victim, "kills", 1)
			elif int(attacker.get("hp", 0)) > 0:
				_check_boss_enrage_trigger(attacker, logs)

	# 2) 사망 자폭 (EXPLODE_ON_DEATH) & 3) 기생/분열체(BROODMOTHER) 유충 소환
	if int(victim.get("hp", 0)) <= 0:
		var explode_mult: float = StatusEffectManager.get_effect_value(victim, "EXPLODE_ON_DEATH")
		if explode_mult > 0.0:
			var exp_dmg: int = maxi(4, roundi(StatusEffectManager.get_effective_stat(victim, "atk") * explode_mult))
			var foe_team: Team = Team.ALLY if victim["team"] == Team.ENEMY else Team.ENEMY
			for foe in get_targetable_units(foe_team):
				var exp_res: Dictionary = StatusEffectManager.apply_damage_with_shield(foe, exp_dmg)
				if foe["team"] == Team.ALLY:
					_record_combat_stat(foe, "damage_taken", exp_dmg)
				_spawn_unit_damage_float(foe, exp_dmg, false, 1.0, int(exp_res["shield_absorbed"]))
				logs.append("  ↳ 💥 [사망 자폭] %s 폭발 → %s에게 %d 피해! (HP %d/%d)" % [
					victim["name"], foe["name"], exp_dmg, foe["hp"], foe["max_hp"]
				])
				_try_unit_miracle_survival(foe, logs)
				if foe["team"] == Team.ENEMY and int(foe.get("hp", 0)) > 0:
					_check_boss_enrage_trigger(foe, logs)
		if str(victim.get("archetype", "")) == "BROODMOTHER" and not bool(victim.get("_brood_spawned", false)):
			victim["_brood_spawned"] = true
			var spawned_cnt: int = _spawn_brood_minions(victim)
			if spawned_cnt > 0:
				logs.append("  ↳ 🪲 [군체 분열!] %s의 사체에서 분열 유충 %d기가 튀어나왔습니다!" % [victim["name"], spawned_cnt])


func _try_unit_miracle_survival(unit: Dictionary, out_logs: PackedStringArray) -> bool:
	if unit.is_empty() or int(unit.get("team", -1)) != Team.ALLY:
		return false
	if int(unit.get("hp", 0)) > 0 or bool(unit.get("_miracle_revived", false)):
		return false
	var uid: int = int(unit.get("hero_uid", -1))
	if not GlobalData.roll_miracle_survival(uid):
		return false
	unit["_miracle_revived"] = true
	unit["_miracle_pending_trauma"] = true
	var rev_hp: int = maxi(1, roundi(StatusEffectManager.get_effective_stat(unit, "max_hp") * 0.15))
	unit["hp"] = rev_hp
	_spawn_unit_floating_text(unit, "★ 기적적 생환! (+%d HP)" % rev_hp, "CRIT")
	out_logs.append("★ [기적적 생환!] %s이(가) 죽음의 문턱에서 HP %d로 다시 일어섰습니다!" % [str(unit.get("name", "영웅")), rev_hp])
	return true


func _spawn_brood_minions(parent_unit: Dictionary) -> int:
	var p_team: Team = parent_unit["team"]
	var spawned: int = 0
	var base_hp: int = maxi(14, roundi(float(parent_unit.get("max_hp", 60)) * 0.35))
	var base_atk: int = maxi(6, roundi(float(parent_unit.get("atk", 15)) * 0.55))
	var base_spd: int = maxi(12, int(parent_unit.get("speed", 12)) + 3)
	var elem: String = str(parent_unit.get("element", "DARK"))
	for r in [Rank.FRONT, Rank.MIDDLE, Rank.BACK]:
		for w in [0, 1, 2]:
			if spawned >= 2:
				return spawned
			var occ: Dictionary = _get_unit_at(p_team, r, w)
			if occ.is_empty():
				_add_unit(
					p_team, r, w, "분열 유충", base_hp, base_atk, base_spd,
					"전위", "NORMAL", 0, elem, 3,
					{"enemy_id": "enemy_feral_swarmer", "enemy_type": "NORMAL", "category": "MONSTER", "archetype": "SWARMER", "_is_summoned": true}
				)
				var new_minion: Dictionary = _units[-1]
				_turn_queue.append(new_minion)
				spawned += 1
	return spawned


func _run_enemy_turn() -> void:
	_is_busy = true
	_is_ally_auto_pending = false
	_auto_turn_seq += 1
	var my_seq: int = _auto_turn_seq
	var my_wave_seq: int = _wave_transition_seq
	_refresh_ui()

	await get_tree().create_timer(_get_step_delay(0.45)).timeout
	if not is_instance_valid(self) or not is_inside_tree() or _battle_over or _is_wave_transitioning or my_seq != _auto_turn_seq or my_wave_seq != _wave_transition_seq or _active_unit.is_empty() or _active_unit["team"] != Team.ENEMY:
		return

	var used_skill: bool = false
	var is_silenced: bool = StatusEffectManager.is_silenced(_active_unit)

	# 1) 보스 1턴 차지 완료 → 예고된 패턴(전열 분쇄 / 후열 포격 / 전체 광역) 해방
	if bool(_active_unit.get("is_charging", false)):
		var pat: String = str(_active_unit.get("charge_pattern", "ALL_AOE")).strip_edges().to_upper()
		_active_unit["is_charging"] = false
		_active_unit["charge_pattern"] = ""
		_active_unit["charge_cd"] = 2
		var boss_charge_skill: Dictionary = {}
		var forced_target: Dictionary = {}
		match pat:
			"FRONT_CLEAVE":
				var f_rank: int = get_active_front_rank(Team.ALLY)
				for au in _get_living_units(Team.ALLY):
					if int(au.get("rank", 0)) == f_rank:
						forced_target = au
						break
				boss_charge_skill = {
					"name": "전열 분쇄 강타 (차지 해방)",
					"cooldown": 0,
					"effects": [
						{
							"effect_type": "DAMAGE",
							"target_scope": "ROW",
							"multiplier": 2.30,
							"duration": 0,
							"skill_bonus_crit_rate": 0.15,
							"skill_bonus_armor_pen": 0.25,
						}
					],
				}
			"BACK_SNIPE":
				var b_rank: int = get_active_back_rank(Team.ALLY)
				for au in _get_living_units(Team.ALLY):
					if int(au.get("rank", 0)) == b_rank:
						forced_target = au
						break
				boss_charge_skill = {
					"name": "후열 관통 포격 (차지 해방)",
					"cooldown": 0,
					"effects": [
						{
							"effect_type": "DAMAGE",
							"target_scope": "ROW",
							"multiplier": 1.95,
							"duration": 0,
							"skill_bonus_crit_rate": 0.20,
							"skill_bonus_armor_pen": 0.20,
						}
					],
				}
			_:
				boss_charge_skill = {
					"name": "심연 붕괴 일격 (차지 해방)",
					"cooldown": 0,
					"effects": [
						{
							"effect_type": "DAMAGE",
							"target_scope": "ALL_ENEMIES",
							"multiplier": 2.05,
							"duration": 0,
							"skill_bonus_crit_rate": 0.18,
							"skill_bonus_armor_pen": 0.25,
						}
					],
				}
		if SoundManager != null:
			SoundManager.trigger_camera_shake(self, 9.5, 0.24)
		_execute_skill(_active_unit, boss_charge_skill, forced_target, "active1")
		used_skill = true

	# 2) 보스/중간보스 힘 모으기(차지) 개시 — 다음 턴 대상 열/광역 패턴 명확 예고
	elif DataManager.is_boss_or_miniboss(_active_unit) and int(_active_unit.get("charge_cd", 1)) <= 0 and not is_silenced:
		var pat_cycle: Array[String] = ["FRONT_CLEAVE", "ALL_AOE", "BACK_SNIPE"]
		var pat_idx: int = int(_active_unit.get("charge_pattern_index", 0))
		var chosen_pat: String = pat_cycle[pat_idx % pat_cycle.size()]
		_active_unit["charge_pattern_index"] = pat_idx + 1
		_active_unit["charge_pattern"] = chosen_pat
		_active_unit["is_charging"] = true
		var pat_info: Dictionary = _get_charge_pattern_display(chosen_pat)
		_spawn_unit_floating_text(_active_unit, "⚠ %s 차지!" % str(pat_info["short"]), "CRIT")
		if SoundManager != null:
			SoundManager.play_sfx("boss_warn")
		var boss_tag_c: String = "중간보스" if DataManager.is_miniboss(_active_unit) else "보스"
		_set_log("🔥 [%s 차지 예고: %s!] %s이(가) 다음 턴 [%s] 발동을 준비합니다!\n(※ 대응: %s)" % [
			boss_tag_c,
			str(pat_info["name"]),
			_active_unit["name"],
			str(pat_info["target_desc"]),
			str(pat_info["counter_tip"]),
		])
		used_skill = true
	elif DataManager.is_boss_or_miniboss(_active_unit):
		_active_unit["charge_cd"] = maxi(0, int(_active_unit.get("charge_cd", 0)) - 1)

	# 3) 적이 장착한 액티브 스킬이 쿨타임 준비됐으면 우선 발동 (침묵 시 불가)
	if not used_skill and not is_silenced:
		for slot_name in ["active1", "active2"]:
			var meta: Dictionary = _get_skill_key_for_slot(slot_name)
			var sid: String = str(_active_unit.get(meta["id_key"], ""))
			if sid.is_empty() or int(_active_unit.get(meta["cd_key"], 0)) > 0:
				continue
			var sk := DataManager.get_skill(sid)
			if not sk.is_empty():
				var picked_target: Dictionary = _pick_enemy_skill_target(sk)
				_execute_skill(_active_unit, sk, picked_target, slot_name)
				used_skill = true
				break

	if not used_skill:
		var arch: String = str(_active_unit.get("archetype", ""))
		if arch == "PREACHER" and not is_silenced:
			var enemy_allies: Array[Dictionary] = _get_living_units(Team.ENEMY)
			var injured: Dictionary = {}
			var lowest_ratio: float = 0.85
			for ea in enemy_allies:
				var mhp: float = maxf(1.0, StatusEffectManager.get_effective_stat(ea, "max_hp"))
				var r: float = float(ea["hp"]) / mhp
				if r < lowest_ratio:
					lowest_ratio = r
					injured = ea
			if not injured.is_empty():
				var heal_amt: int = maxi(10, roundi(StatusEffectManager.get_effective_stat(_active_unit, "atk") * 1.1))
				var healed: int = heal_unit(injured, heal_amt)
				StatusEffectManager.apply_effect(injured, "BUFF_ATK", 0.15, 2.0, _active_unit)
				_set_log("[교단 사제 AI] %s → %s 체력 +%d 치유 & 공격력 +15%%!" % [_active_unit["name"], injured["name"], healed])
				used_skill = true
			elif not enemy_allies.is_empty():
				for ea in enemy_allies:
					StatusEffectManager.apply_effect(ea, "BUFF_ATK", 0.12, 2.0, _active_unit)
				_set_log("[교단 사제 AI] %s → 적군 전원에게 광신 공격력 축복!" % _active_unit["name"])
				used_skill = true

	if not used_skill:
		var arch2: String = str(_active_unit.get("archetype", ""))
		if arch2 == "CUTTHROAT":
			var taunters: Array[Dictionary] = _get_taunting_units(Team.ALLY)
			var back_targets: Array[Dictionary] = []
			if not taunters.is_empty():
				back_targets = taunters
			else:
				var back_r: int = get_active_back_rank(Team.ALLY)
				for u in _get_living_units(Team.ALLY):
					if int(u["rank"]) == back_r:
						back_targets.append(u)
			if not back_targets.is_empty():
				back_targets.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
					var ah: int = 1 if _can_unit_heal(a) else 0
					var bh: int = 1 if _can_unit_heal(b) else 0
					if ah != bh:
						return ah > bh
					return int(a["hp"]) < int(b["hp"])
				)
				var tag_snipe: String = " [도발 유인!]" if not taunters.is_empty() else " [후열 암살 저격!]"
				_execute_attack(_active_unit, back_targets[0], tag_snipe)
				used_skill = true

	if not used_skill:
		var targets: Array[Dictionary] = _get_targetable_units_respecting_taunt(Team.ALLY)
		if not targets.is_empty():
			targets.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
				return int(a["hp"]) < int(b["hp"])
			)
			_execute_attack(_active_unit, targets[0])

	_is_busy = false
	_advance_turn()


func _pick_enemy_skill_target(skill: Dictionary) -> Dictionary:
	var effects: Array = skill.get("effects", [])
	var primary_scope: String = str(effects[0].get("target_scope", "SINGLE_FRONT")) if not effects.is_empty() else "SINGLE_FRONT"
	var primary_type: String = str(effects[0].get("effect_type", "DAMAGE")) if not effects.is_empty() else "DAMAGE"

	if primary_scope == "SINGLE_ALLY" or primary_scope == "ALL_ALLIES":
		var foes := _get_living_units(Team.ENEMY)
		if foes.is_empty():
			return _active_unit
		foes.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
			return int(a["hp"]) < int(b["hp"])
		)
		return foes[0]

	var taunters: Array[Dictionary] = _get_taunting_units(Team.ALLY)
	if not taunters.is_empty() and primary_scope in ["SINGLE_FRONT", "SINGLE_BACK"]:
		taunters.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
			return int(a["hp"]) < int(b["hp"])
		)
		return taunters[0]

	if primary_scope == "SINGLE_BACK":
		var back_rank: int = get_active_back_rank(Team.ALLY)
		var back_allies: Array[Dictionary] = []
		for u in _get_living_units(Team.ALLY):
			if int(u["rank"]) == back_rank:
				back_allies.append(u)
		if not back_allies.is_empty():
			back_allies.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
				var a_heal: int = 1 if _can_unit_heal(a) else 0
				var b_heal: int = 1 if _can_unit_heal(b) else 0
				if a_heal != b_heal:
					return a_heal > b_heal
				return int(a["hp"]) < int(b["hp"])
			)
			return back_allies[0]

	var front_allies := get_targetable_units(Team.ALLY)
	if front_allies.is_empty():
		var any_allies := _get_living_units(Team.ALLY)
		return any_allies[0] if not any_allies.is_empty() else {}

	front_allies.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if primary_type == "PUSH_BACK":
			return StatusEffectManager.get_effective_stat(a, "def") > StatusEffectManager.get_effective_stat(b, "def")
		return int(a["hp"]) < int(b["hp"])
	)
	return front_allies[0]


func _get_charge_pattern_display(pat_key: String) -> Dictionary:
	match pat_key.strip_edges().to_upper():
		"FRONT_CLEAVE":
			return {
				"name": "전열 분쇄 강타",
				"short": "전열강타",
				"target_desc": "아군 전열 전체 대피해",
				"counter_tip": "기절·강제이동으로 BREAK 차단, 또는 전열 방어·후열 대피",
			}
		"BACK_SNIPE":
			return {
				"name": "후열 관통 포격",
				"short": "후열포격",
				"target_desc": "아군 후열 전체 대피해",
				"counter_tip": "기절·강제이동으로 BREAK 차단, 또는 후열 보호막·진형 교체",
			}
		_:
			return {
				"name": "심연 붕괴 일격",
				"short": "광역붕괴",
				"target_desc": "아군 전원 광역 대피해",
				"counter_tip": "기절(STUN)·밀치기/견인으로 BREAK 차단(기절+피해증폭) 또는 전원 방어",
			}


func _predict_enemy_action(enemy: Dictionary) -> Dictionary:
	if enemy.is_empty() or int(enemy.get("hp", 0)) <= 0:
		return {"kind": "NONE", "summary": "-", "compact": ""}
	if StatusEffectManager.is_stunned(enemy):
		return {"kind": "STUNNED", "summary": "💫 기절(행동 불가)", "compact": "💫 기절"}
	if bool(enemy.get("is_charging", false)):
		var pat: String = str(enemy.get("charge_pattern", "ALL_AOE"))
		var pinfo: Dictionary = _get_charge_pattern_display(pat)
		return {
			"kind": "CHARGED_AOE",
			"summary": "⚠ [%s 발동!] %s (%s)" % [str(pinfo["name"]), str(pinfo["target_desc"]), str(pinfo["counter_tip"])],
			"compact": "⚠[%s 차지!]" % str(pinfo["short"]),
		}

	var is_active_now: bool = (not _active_unit.is_empty() and int(_active_unit.get("id", -1)) == int(enemy.get("id", -2)))
	var is_silenced: bool = StatusEffectManager.is_silenced(enemy)
	var cd_thresh: int = 0 if is_active_now else 1

	if DataManager.is_boss_or_miniboss(enemy) and not is_silenced and int(enemy.get("charge_cd", 1)) <= cd_thresh:
		var pat_cycle: Array[String] = ["FRONT_CLEAVE", "ALL_AOE", "BACK_SNIPE"]
		var next_pat: String = pat_cycle[int(enemy.get("charge_pattern_index", 0)) % pat_cycle.size()]
		var ninfo: Dictionary = _get_charge_pattern_display(next_pat)
		return {
			"kind": "CHARGE",
			"summary": "🔥 [차지 예정: %s] 다음 턴 %s 준비" % [str(ninfo["name"]), str(ninfo["target_desc"])],
			"compact": "🔥차지예고(%s)" % str(ninfo["short"]),
		}

	if not is_silenced:
		for slot_name in ["active1", "active2"]:
			var meta: Dictionary = _get_skill_key_for_slot(slot_name)
			var sid: String = str(enemy.get(meta["id_key"], ""))
			if sid.is_empty() or int(enemy.get(meta["cd_key"], 0)) > cd_thresh:
				continue
			var sk := DataManager.get_skill(sid)
			if sk.is_empty():
				continue
			var effects: Array = sk.get("effects", [])
			var scope: String = str(effects[0].get("target_scope", "SINGLE_FRONT")) if not effects.is_empty() else "SINGLE_FRONT"
			var tgt: Dictionary = _pick_enemy_skill_target(sk)
			var t_desc: String = ""
			if scope == "ALL_ENEMIES" or scope == "AOE_LARGE":
				t_desc = "아군 전체"
			elif scope == "ALL_ALLIES":
				t_desc = "적군 전체"
			elif scope == "ROW":
				t_desc = "%s 전체" % RANK_NAMES.get(int(tgt.get("rank", 0)), "전열")
			elif not tgt.is_empty():
				t_desc = "%s [%s]" % [RANK_NAMES.get(int(tgt.get("rank", 0)), "전열"), str(tgt.get("name", "대상"))]
			return {"kind": "SKILL", "summary": "🎯 %s → %s" % [str(sk.get("name", "스킬")), t_desc]}

	var arch: String = str(enemy.get("archetype", ""))
	if arch == "PREACHER" and not is_silenced:
		var injured: Dictionary = {}
		var low_r: float = 0.85
		for ea in _get_living_units(Team.ENEMY):
			var r: float = float(ea["hp"]) / maxf(1.0, StatusEffectManager.get_effective_stat(ea, "max_hp"))
			if r < low_r:
				low_r = r
				injured = ea
		if not injured.is_empty():
			return {"kind": "HEAL", "summary": "✚ 아군 치유 → [%s]" % str(injured.get("name", "적"))}
		return {"kind": "BUFF", "summary": "▲ 적군 전체 공격력 축복"}

	var taunters: Array[Dictionary] = _get_taunting_units(Team.ALLY)
	if arch == "CUTTHROAT" and taunters.is_empty():
		var back_r: int = get_active_back_rank(Team.ALLY)
		var back_pool: Array[Dictionary] = []
		for u in _get_living_units(Team.ALLY):
			if int(u["rank"]) == back_r:
				back_pool.append(u)
		if not back_pool.is_empty():
			back_pool.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
				var ah: int = 1 if _can_unit_heal(a) else 0
				var bh: int = 1 if _can_unit_heal(b) else 0
				if ah != bh:
					return ah > bh
				return int(a["hp"]) < int(b["hp"])
			)
			var bt: Dictionary = back_pool[0]
			return {"kind": "SNIPE", "summary": "🎯 후열 [%s] 암살 저격" % str(bt.get("name", "아군"))}

	var front_allies: Array[Dictionary] = _get_targetable_units_respecting_taunt(Team.ALLY)
	if not front_allies.is_empty():
		front_allies.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["hp"]) < int(b["hp"]))
		var ft: Dictionary = front_allies[0]
		var taunt_mark: String = "(도발)" if not taunters.is_empty() else ""
		return {"kind": "ATTACK", "summary": "🎯 %s [%s]%s 공격" % [RANK_NAMES.get(int(ft.get("rank", 0)), "전열"), str(ft.get("name", "아군")), taunt_mark]}
	return {"kind": "ATTACK", "summary": "🎯 기본 공격"}


# ==========================================
# 자동 전투 AI (우선순위 1~5) & 스마트 타겟팅
# ==========================================
func _run_ally_auto_turn() -> void:
	_is_busy = true
	_is_ally_auto_pending = true
	_auto_turn_seq += 1
	var my_seq: int = _auto_turn_seq
	var my_wave_seq: int = _wave_transition_seq
	_refresh_ui()

	await get_tree().create_timer(_get_step_delay(0.32)).timeout
	if not is_instance_valid(self) or not is_inside_tree() or _battle_over or _is_wave_transitioning or my_seq != _auto_turn_seq or my_wave_seq != _wave_transition_seq:
		return
	_is_ally_auto_pending = false
	if GlobalData.auto_battle_mode == GlobalData.AutoBattleMode.MANUAL or _active_unit.is_empty() or _active_unit["team"] != Team.ALLY:
		_is_busy = false
		_refresh_ui()
		return

	_execute_ally_ai_action(_active_unit)
	_is_busy = false
	_advance_turn()


func _get_ready_skill_entries(caster: Dictionary, include_ultimate: bool) -> Array[Dictionary]:
	var entries: Array[Dictionary] = []
	var rarity: String = DataManager.normalize_rarity(caster.get("rarity", "N"))
	var rules: Dictionary = DataManager.get_skill_slot_rules(rarity, bool(caster.get("is_named", false)))
	var slot_list: Array[String] = ["active1", "active2"]
	if include_ultimate:
		slot_list.append("ultimate")

	for slot_name in slot_list:
		if not bool(rules.get(slot_name, false)):
			continue
		var meta: Dictionary = _get_skill_key_for_slot(slot_name)
		if int(caster.get(meta["cd_key"], 0)) > 0:
			continue
		var sid: String = str(caster.get(meta["id_key"], ""))
		if sid.is_empty():
			continue
		var skill: Dictionary = DataManager.get_skill(sid)
		if skill.is_empty() or (skill.get("effects", []) as Array).is_empty():
			continue
		var m_cost: int = DataManager.get_skill_mana_cost(skill)
		if caster["team"] == Team.ALLY and int(caster.get("mana", 0)) < m_cost:
			continue
		entries.append({"slot": slot_name, "skill": skill})
	return entries


func _skill_has_effect(skill: Dictionary, eff_types: PackedStringArray) -> bool:
	for eff in skill.get("effects", []):
		if eff_types.has(str(eff.get("effect_type", ""))):
			return true
	return false


func _skill_is_pure_support_heal(skill: Dictionary) -> bool:
	var has_heal: bool = false
	for eff in skill.get("effects", []):
		var etype: String = str(eff.get("effect_type", ""))
		if etype == "DAMAGE":
			return false
		if etype == "HEAL":
			has_heal = true
	return has_heal


func _get_skill_max_damage_multiplier(skill: Dictionary) -> float:
	var best_mult: float = 0.0
	for eff in skill.get("effects", []):
		if str(eff.get("effect_type", "")) == "DAMAGE":
			best_mult = maxf(best_mult, float(eff.get("multiplier", 1.0)))
	return best_mult


func _get_valid_enemies_for_scope(scope: String) -> Array[Dictionary]:
	match scope:
		"CUSTOM_GRID", "ALL_ENEMIES", "CROSS", "SQUARE_2X2", "COLUMN", "AOE_SMALL", "AOE_LARGE":
			return _get_living_units(Team.ENEMY)
		"SINGLE_BACK":
			var back_rank: int = get_active_back_rank(Team.ENEMY)
			var out_b: Array[Dictionary] = []
			for u in _get_living_units(Team.ENEMY):
				if int(u["rank"]) == back_rank:
					out_b.append(u)
			return out_b
		_:
			return get_targetable_units(Team.ENEMY)


func _pick_smart_enemy_target(caster: Dictionary, enemies: Array[Dictionary], skill_effect: Dictionary, preferred_missing_debuff: String = "") -> Dictionary:
	if enemies.is_empty():
		return {}
	var best_enemy: Dictionary = enemies[0]
	var best_score: float = -99999.0
	for enemy in enemies:
		var res: Dictionary = CombatCalculator.score_smart_target(caster, enemy, skill_effect)
		var sc: float = float(res["score"])
		if not preferred_missing_debuff.is_empty() and not StatusEffectManager.has_effect(enemy, preferred_missing_debuff):
			sc += 45.0
		if sc > best_score:
			best_score = sc
			best_enemy = enemy
	return best_enemy


func _pick_smart_target_for_skill(caster: Dictionary, skill: Dictionary) -> Dictionary:
	var effects: Array = skill.get("effects", [])
	if effects.is_empty():
		return {}
	var primary_eff: Dictionary = effects[0]
	var scope: String = str(primary_eff.get("target_scope", "SINGLE_FRONT"))
	if _is_scope_ally(scope):
		var allies := _get_living_units(Team.ALLY)
		allies.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
			var ra: float = float(a["hp"]) / maxf(1.0, StatusEffectManager.get_effective_stat(a, "max_hp"))
			var rb: float = float(b["hp"]) / maxf(1.0, StatusEffectManager.get_effective_stat(b, "max_hp"))
			return ra < rb
		)
		return allies[0] if not allies.is_empty() else caster
	var valid_enemies: Array[Dictionary] = _get_valid_enemies_for_scope(scope)
	var eff_calc: Dictionary = primary_eff.duplicate()
	eff_calc["damage_type"] = DataManager.get_skill_damage_type(skill)
	eff_calc["is_skill"] = true
	if str(eff_calc.get("element", "")).strip_edges().is_empty():
		eff_calc["element"] = str(skill.get("element", ""))
	return _pick_smart_enemy_target(caster, valid_enemies, eff_calc)


func _execute_ally_ai_action(caster: Dictionary) -> void:
	var allies := _get_living_units(Team.ALLY)
	if allies.is_empty():
		return

	var lowest_ally: Dictionary = allies[0]
	var lowest_ratio: float = 2.0
	var all_healthy_85: bool = true
	for a in allies:
		var ratio: float = float(a["hp"]) / maxf(1.0, StatusEffectManager.get_effective_stat(a, "max_hp"))
		if ratio < 0.85:
			all_healthy_85 = false
		if ratio < lowest_ratio:
			lowest_ratio = ratio
			lowest_ally = a

	var is_full_auto: bool = (GlobalData.auto_battle_mode == GlobalData.AutoBattleMode.FULL_AUTO)
	var silenced: bool = StatusEffectManager.is_silenced(caster)
	var ready_actives: Array[Dictionary] = [] if silenced else _get_ready_skill_entries(caster, false)
	var ready_ult: Array[Dictionary] = [] if silenced else _get_ready_skill_entries(caster, true).filter(func(e: Dictionary) -> bool: return str(e["slot"]) == "ultimate")

	# 1) 긴급 케어: 체력 40% 이하 아군이 있으면 HEAL/SHIELD 액티브 우선 사용 (아군 전원 85% 이상이면 힐 아낌)
	if lowest_ratio <= 0.40:
		for entry in ready_actives:
			var sk: Dictionary = entry["skill"]
			if _skill_has_effect(sk, PackedStringArray(["HEAL", "SHIELD"])):
				_execute_skill(caster, sk, lowest_ally, str(entry["slot"]))
				return
		if _can_unit_heal(caster) and int(lowest_ally["hp"]) < roundi(StatusEffectManager.get_effective_stat(lowest_ally, "max_hp")):
			_execute_heal(caster, lowest_ally)
			return

	# 2) 미적용 디버프: STUN, SLOW, DEF_DOWN이 없는 적에게 해당 디버프 스킬 우선 사용
	var priority_debuffs := PackedStringArray(["STUN", "SLOW", "DEF_DOWN"])
	for entry in ready_actives:
		var sk: Dictionary = entry["skill"]
		for eff in sk.get("effects", []):
			var etype: String = str(eff.get("effect_type", ""))
			if priority_debuffs.has(etype):
				var scope: String = str(eff.get("target_scope", "SINGLE_FRONT"))
				var candidates := _get_valid_enemies_for_scope(scope)
				var has_missing: bool = false
				for enemy in candidates:
					if not StatusEffectManager.has_effect(enemy, etype):
						has_missing = true
						break
				if has_missing:
					var picked := _pick_smart_enemy_target(caster, candidates, eff, etype)
					_execute_skill(caster, sk, picked, str(entry["slot"]))
					return

	# 4) 궁극기: [완전 자동]일 때만 쿨타임이 차면 즉시 발동 ([자동] 모드에서는 플레이어 단축키 입력 대기)
	if is_full_auto and not ready_ult.is_empty():
		var ult_sk: Dictionary = ready_ult[0]["skill"]
		if not (all_healthy_85 and _skill_is_pure_support_heal(ult_sk)):
			var ult_target := _pick_smart_target_for_skill(caster, ult_sk)
			_execute_skill(caster, ult_sk, ult_target, "ultimate")
			return

	# 3) 고계수 액티브: 사용 가능한 공격 액티브 중 계수(multiplier)가 가장 높은 스킬 사용
	var best_attack_entry: Dictionary = {}
	var best_mult: float = -1.0
	for entry in ready_actives:
		var sk: Dictionary = entry["skill"]
		if all_healthy_85 and _skill_is_pure_support_heal(sk):
			continue
		var m: float = _get_skill_max_damage_multiplier(sk)
		if m > best_mult:
			best_mult = m
			best_attack_entry = entry

	if not best_attack_entry.is_empty() and best_mult > 0.0:
		var atk_sk: Dictionary = best_attack_entry["skill"]
		var atk_target := _pick_smart_target_for_skill(caster, atk_sk)
		_execute_skill(caster, atk_sk, atk_target, str(best_attack_entry["slot"]))
		return

	# 힐러인데 공격 스킬이 없고 아군 중 85% 미만 부상자가 있으면 기본 회복 수행
	if not all_healthy_85 and _can_unit_heal(caster) and int(lowest_ally["hp"]) < roundi(StatusEffectManager.get_effective_stat(lowest_ally, "max_hp")):
		_execute_heal(caster, lowest_ally)
		return

	# 5) 기본 공격: 직군/영웅 사거리(전열/중열/후열) 내 스마트 타겟팅 점수가 가장 높은 적 공격
	var front_enemies := get_basic_attack_targets_for_unit(caster, Team.ENEMY)
	if not front_enemies.is_empty():
		var smart_basic_target := _pick_smart_enemy_target(caster, front_enemies, {"multiplier": 1.0})
		_execute_attack(caster, smart_basic_target)


func _execute_attack(attacker: Dictionary, defender: Dictionary, extra_tag: String = "") -> void:
	var guard_logs: PackedStringArray = []
	var actual_defender: Dictionary = defender
	if int(attacker.get("team", -1)) != int(defender.get("team", -2)):
		actual_defender = _resolve_guard_interceptor(defender, guard_logs)
	var def_team: Team = actual_defender["team"]
	var prev_front_rank: int = get_active_front_rank(def_team)

	var atk_elem: String = str(attacker.get("element", "NONE"))
	var def_elem: String = str(actual_defender.get("element", "NONE"))
	var basic_dmg_type: String = str(attacker.get("basic_attack_type", "AD"))
	var skill_eff: Dictionary = {"multiplier": 1.0, "damage_type": basic_dmg_type, "is_skill": false}
	if str(attacker.get("sub_trait", "")) == "BACKLINE_SNIPE" and int(actual_defender.get("rank", 0)) == get_active_back_rank(def_team):
		skill_eff["multiplier"] = 1.20
	var calc: Dictionary = CombatCalculator.calculate_skill_damage(attacker, actual_defender, skill_eff)
	var eff_atk_elem_log: String = str(calc.get("effective_element", atk_elem))
	var res_b_atk: float = float(calc.get("element_resonance_bonus", 0.0))
	var res_note_atk: String = " [속성공명 +%d%%]" % roundi(res_b_atk * 100.0) if res_b_atk > 0.001 else ""
	if attacker["team"] == Team.ALLY:
		_gain_unit_mana(attacker, 8, false)
	var dmg: int = int(calc["damage"])
	var sense_note: String = ""
	if attacker["team"] == Team.ENEMY and bool(attacker.get("ambush_dmg_reduced", false)):
		dmg = maxi(1, roundi(float(dmg) * 0.70))
		attacker["ambush_dmg_reduced"] = false
		sense_note = " [👁위험감지 -30%]"
	var elem_mult: float = float(calc["element_multiplier"])
	var hit_res: Dictionary = StatusEffectManager.apply_damage_with_shield(actual_defender, dmg)
	if attacker["team"] == Team.ALLY and actual_defender["team"] == Team.ENEMY and dmg > 0:
		_record_combat_stat(attacker, "damage_dealt", dmg)
	if actual_defender["team"] == Team.ALLY and dmg > 0:
		_record_combat_stat(actual_defender, "damage_taken", dmg)
	if str(attacker.get("sub_trait", "")) == "LIFESTEAL" and dmg > 0 and int(attacker.get("hp", 0)) > 0:
		var ls_heal_b: int = heal_unit(attacker, maxi(1, roundi(float(dmg) * 0.18)))
		if ls_heal_b > 0:
			if attacker["team"] == Team.ALLY:
				_record_combat_stat(attacker, "healing_done", ls_heal_b)
			_spawn_unit_floating_text(attacker, "흡혈 +%d" % ls_heal_b, "HEAL", -14.0)
	_spawn_unit_damage_float(actual_defender, dmg, bool(calc.get("is_crit", false)), elem_mult, int(hit_res["shield_absorbed"]), false, res_b_atk, eff_atk_elem_log)

	var elem_note: String = ""
	if elem_mult > 1.05:
		elem_note = " [상성 %sx!]" % str(snappedf(elem_mult, 0.01))
	elif elem_mult < 0.95:
		elem_note = " [반감 %sx]" % str(snappedf(elem_mult, 0.01))
	var crit_note: String = " [치명타!]" if bool(calc.get("is_crit", false)) else ""
	var shield_note: String = " (보호막 -%d)" % int(hit_res["shield_absorbed"]) if int(hit_res["shield_absorbed"]) > 0 else ""

	var miracle_logs: PackedStringArray = []
	_try_unit_miracle_survival(actual_defender, miracle_logs)

	var team_tag: String = "아군" if attacker["team"] == Team.ALLY else "적"
	var msg: String = "[%s]%s %s(%s) → %s(%s)에게 %d 피해!%s%s%s%s%s (남은 HP: %d/%d)" % [
		team_tag,
		extra_tag,
		attacker["name"],
		DataManager.get_element_name(eff_atk_elem_log),
		actual_defender["name"],
		DataManager.get_element_name(def_elem),
		dmg,
		crit_note,
		elem_note,
		res_note_atk,
		sense_note,
		shield_note,
		actual_defender["hp"],
		actual_defender["max_hp"],
	]
	if not guard_logs.is_empty():
		msg = "\n".join(guard_logs) + "\n" + msg
	if not miracle_logs.is_empty():
		msg += "\n" + "\n".join(miracle_logs)

	if int(actual_defender["hp"]) == 0:
		msg += " [처치!]"
		if attacker["team"] == Team.ALLY:
			attacker["_battle_kills"] = int(attacker.get("_battle_kills", 0)) + 1
			_record_combat_stat(attacker, "kills", 1)
		if attacker["team"] == Team.ALLY and str(attacker.get("class_group", "")) == "근위":
			StatusEffectManager.apply_effect(attacker, "KILL_SPD_BOOST", 2.0, 2.0, attacker)
			if not _turn_queue.is_empty():
				_turn_queue.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
					return StatusEffectManager.get_effective_stat(a, "speed") > StatusEffectManager.get_effective_stat(b, "speed")
				)
			msg += "\n  ↳ ⚡ [근위: 파쇄 돌격] %s 다음 턴 SPD +2!" % attacker["name"]
		var new_front_rank: int = get_active_front_rank(def_team)
		if new_front_rank != -1 and new_front_rank != prev_front_rank:
			var target_team_name: String = "적군" if def_team == Team.ENEMY else "아군"
			msg += "\n★ [열 붕괴!] %s %s 전멸 → 이제 %s을(를) 타겟팅합니다!" % [
				target_team_name,
				RANK_NAMES[prev_front_rank],
				RANK_NAMES[new_front_rank],
			]

	# 계절 환경 특성 부여 (여름: 화상 / 가을: 방감 / 겨울: 감속)
	var s_eff: String = str(attacker.get("season_bonus_effect", ""))
	if attacker["team"] == Team.ENEMY and not s_eff.is_empty() and int(actual_defender["hp"]) > 0:
		StatusEffectManager.apply_effect(actual_defender, s_eff, 0.25, 2.0, attacker)
		msg += " [계절:%s]" % StatusEffectManager.get_effect_label(s_eff)

	var passive_logs: PackedStringArray = []
	_apply_unit_reactive_passives(attacker, actual_defender, dmg, passive_logs)
	if actual_defender["team"] == Team.ENEMY and int(actual_defender.get("hp", 0)) > 0:
		_check_boss_enrage_trigger(actual_defender, passive_logs)
	if not passive_logs.is_empty():
		msg += "\n" + "\n".join(passive_logs)

	_set_log(msg)


func _execute_heal(healer: Dictionary, target: Dictionary) -> void:
	var h_calc: Dictionary = CombatCalculator.calculate_heal_detailed(healer, target, 1.0, true)
	var amount: int = int(h_calc["heal"])
	var healed: int = heal_unit(target, amount)
	if bool(h_calc.get("is_crit", false)) and healed > 0:
		_spawn_unit_floating_text(target, "★ 치명 치유!", "CRIT", -20.0)
	if int(healer.get("team", -1)) == Team.ALLY and healed > 0:
		healer["_battle_healed"] = int(healer.get("_battle_healed", 0)) + healed
		_record_combat_stat(healer, "healing_done", healed)
	var ward_tag: String = ""
	if str(healer.get("class_group", "")) == "의료":
		StatusEffectManager.apply_effect(target, "DMG_REDUCE", 0.10, 1.0, healer)
		ward_tag = " [구호 결계: 1턴 피해 -10%]"
	if str(healer.get("sub_trait", "")) == "WARD_PURIFY":
		StatusEffectManager.clear_debuffs(target)
	var crit_h_tag: String = " [치명 치유!]" if bool(h_calc.get("is_crit", false)) else ""
	_set_log("[회복] %s → %s 체력 +%d 회복!%s%s (HP: %d/%d)" % [
		healer["name"],
		target["name"],
		healed,
		crit_h_tag,
		ward_tag,
		target["hp"],
		target["max_hp"],
	])


func _finalize_hero_service_and_traumas(victory: bool) -> PackedStringArray:
	var report_logs: PackedStringArray = []
	var has_true_boss_kill: bool = _true_boss_defeated_in_battle
	if victory and not has_true_boss_kill:
		for u in _units:
			if int(u.get("team", -1)) == int(Team.ENEMY) and int(u.get("hp", 0)) <= 0 and DataManager.is_true_boss(u):
				has_true_boss_kill = true
				break
	for unit in _units:
		if int(unit.get("team", -1)) != Team.ALLY:
			continue
		var uid: int = int(unit.get("hero_uid", -1))
		if uid <= 0:
			continue
		var was_miracle: bool = bool(unit.get("_miracle_pending_trauma", false))
		if was_miracle:
			unit["_miracle_pending_trauma"] = false
			var neg_id: String = GlobalData.grant_random_negative_temperament(uid)
			if not neg_id.is_empty():
				var neg_name: String = str(GlobalData.get_temperament_info(neg_id).get("name", neg_id))
				report_logs.append("★ [기적적 생환] %s이(가) 죽음에서 돌아왔으나, 후유증 [%s] 기질을 얻었습니다!" % [str(unit.get("name", "영웅")), neg_name])
		var unlocked_vets: Array[String] = GlobalData.record_hero_service(uid, {
			"battles_fought": 1,
			"boss_kills": 1 if (victory and has_true_boss_kill) else 0,
			"total_kills": int(unit.get("_battle_kills", 0)),
			"total_healed": int(unit.get("_battle_healed", 0)),
			"near_deaths": 1 if was_miracle else 0,
		})
		for vid in unlocked_vets:
			var vinfo: Dictionary = GlobalData.get_temperament_info(vid)
			report_logs.append("• [실전 습관 해금] %s → [%s] (%s)" % [
				str(unit.get("name", "영웅")),
				str(vinfo.get("name", vid)),
				str(vinfo.get("summary", "")),
			])
	return report_logs


func _compute_wave_reward(wave_is_boss: bool, wave_is_elite: bool, wave_reward_mult: float = 1.0) -> Dictionary:
	var reward_mult: float = maxf(1.0, GlobalData.get_calendar_difficulty_mult())
	var base_exp: int = 75 if wave_is_boss else (45 if wave_is_elite else 25)
	var exp_gain: int = maxi(1, roundi(float(base_exp) * reward_mult * wave_reward_mult))
	var loot_mult: float = GlobalData.get_mode_dungeon_loot_mult()
	var threat_loot_mult: float = maxf(1.0, GlobalData.dungeon_threat_loot_mult)
	var gold_mult: float = float(GlobalData.get_party_exploration_bonuses().get("gold_bonus_mult", 1.0))
	var base_gold: int = 70 if wave_is_boss else (50 if wave_is_elite else 30)
	var base_mat: int = 25 if wave_is_boss else (18 if wave_is_elite else 10)
	var fine_food_gain: int = 0
	if wave_is_boss:
		fine_food_gain = 2 if randf() < minf(0.95, 0.45 * loot_mult) else 1
	elif wave_is_elite:
		fine_food_gain = 1 if randf() < minf(0.95, 0.50 * loot_mult) else 0
	else:
		fine_food_gain = 1 if randf() < minf(0.95, 0.22 * loot_mult) else 0
	return {
		"gold": maxi(1, roundi(float(base_gold) * gold_mult * reward_mult * loot_mult * threat_loot_mult * wave_reward_mult)),
		"materials": maxi(1, roundi(float(base_mat) * loot_mult * wave_reward_mult)),
		"fine_food": fine_food_gain,
		"exp_raw": exp_gain,
		"threat_loot_mult": threat_loot_mult,
	}


func _collect_surviving_ally_uids() -> Array[int]:
	var surviving_uids: Array[int] = []
	for au in _units:
		if au["team"] == Team.ALLY and int(au.get("hp", 0)) > 0:
			var h_uid: int = int(au.get("hero_uid", -1))
			if h_uid > 0:
				surviving_uids.append(h_uid)
	return surviving_uids


func _disable_combat_action_buttons() -> void:
	skill_action_button.disabled = true
	skill2_action_button.disabled = true
	ultimate_action_button.disabled = true
	guard_action_button.disabled = true
	move_action_button.disabled = true
	item_action_button.disabled = true
	item_overlay.visible = false


func _check_battle_end() -> bool:
	var allies_alive: int = _get_living_units(Team.ALLY).size()
	var enemies_alive: int = _get_living_units(Team.ENEMY).size()

	if allies_alive == 0:
		_battle_over = true
		_is_wave_transitioning = false
		_last_victory = false
		_battle_outcome = "DEFEAT"
		_auto_turn_seq += 1
		_wave_transition_seq += 1
		_active_unit = {}
		_sync_ally_hp_to_global()
		GlobalData.apply_party_battle_fatigue()
		if _is_multi_wave:
			_sync_multi_wave_save_guard(false, true)
		var lose_svc_logs: PackedStringArray = _finalize_hero_service_and_traumas(false)
		var wipe_info: Dictionary = GlobalData.apply_offense_wipe_retreat_penalty()
		var lose_msg: String = (
			"⚠ 전투 패배 · 긴급 퇴각! 아군이 전멸해 마을로 긴급 호송되었습니다.\n"
			+ "손실: 골드 -%d, 자재 -%d, 시민 사기 -%d | 파티원 전원 HP 1 · 피로도 90 · 후유증 획득"
		) % [
			int(wipe_info.get("gold_loss", 0)),
			int(wipe_info.get("materials_loss", 0)),
			int(wipe_info.get("morale_loss", 8)),
		]
		if not lose_svc_logs.is_empty():
			lose_msg += "\n" + "\n".join(lose_svc_logs)
		_set_log(lose_msg)
		finish_phase_button.disabled = false
		_disable_combat_action_buttons()
		finish_phase_button.text = "마을(정산)로 귀환"
		_prepare_combat_report("전투 패배 리포트" if not _is_multi_wave else "연속전투 패배 리포트 (웨이브 %d/%d)" % [_current_wave_index + 1, _waves.size()])
		_refresh_ui()
		_show_defeat_retreat_popup(wipe_info)
		if _is_multi_wave:
			multi_wave_finished.emit("DEFEAT", _cleared_waves_count, _waves.size(), {"gold": 0, "materials": 0, "fine_food": 0, "exp_gained": 0})
		battle_finished.emit(false)
		return true

	if enemies_alive == 0:
		for u_chk in _units:
			if int(u_chk.get("team", -1)) == int(Team.ENEMY) and int(u_chk.get("hp", 0)) <= 0 and DataManager.is_true_boss(u_chk):
				_true_boss_defeated_in_battle = true
				break
		var cur_wave_reward_mult: float = float(_waves[_current_wave_index].get("reward_mult", 1.0)) if (_is_multi_wave and _current_wave_index < _waves.size()) else 1.0
		var wave_loot: Dictionary = _compute_wave_reward(_is_boss_battle, _is_elite_battle, cur_wave_reward_mult)

		if _is_multi_wave:
			_cleared_waves_count += 1
			_accumulated_wave_loot["gold"] = int(_accumulated_wave_loot.get("gold", 0)) + int(wave_loot["gold"])
			_accumulated_wave_loot["materials"] = int(_accumulated_wave_loot.get("materials", 0)) + int(wave_loot["materials"])
			_accumulated_wave_loot["fine_food"] = int(_accumulated_wave_loot.get("fine_food", 0)) + int(wave_loot["fine_food"])
			_accumulated_wave_loot["exp"] = int(_accumulated_wave_loot.get("exp", 0)) + int(wave_loot["exp_raw"])

			# 다음 웨이브가 남아 있으면 중간 전술 선택 모달로 진입 (HP/MP/사망 승계, 단기 디버프/쿨다운 1턴 정리)
			if _current_wave_index + 1 < _waves.size():
				_is_wave_transitioning = true
				_is_busy = false
				_is_ally_auto_pending = false
				_auto_turn_seq += 1
				_wave_transition_seq += 1
				_active_unit = {}
				var clean_note: String = _prepare_allies_between_waves()
				_sync_ally_hp_to_global()
				_sync_multi_wave_save_guard(true)
				_disable_combat_action_buttons()
				var cleared_lbl: String = str(_waves[_current_wave_index].get("label", "%d웨이브" % (_current_wave_index + 1)))
				_set_log("⚔ [%s] 격파 완료! (%d / %d 웨이브)\n%s\n중간 전술 선택 모달에서 다음 행동을 결정하세요." % [
					cleared_lbl, _cleared_waves_count, _waves.size(), clean_note
				])
				_refresh_ui()
				_open_wave_intermission_overlay()
				return true

		# 최종 승리 (단일 전투 또는 연속전투 마지막 웨이브 돌파)
		_battle_over = true
		_is_wave_transitioning = false
		_last_victory = true
		_battle_outcome = "VICTORY"
		_auto_turn_seq += 1
		_wave_transition_seq += 1
		_active_unit = {}
		_sync_ally_hp_to_global()
		GlobalData.apply_party_battle_fatigue()
		if _is_multi_wave:
			_sync_multi_wave_save_guard(false, false)
		var svc_logs: PackedStringArray = _finalize_hero_service_and_traumas(true)
		var surviving_uids: Array[int] = _collect_surviving_ally_uids()
		var total_gold: int = int(_accumulated_wave_loot.get("gold", 0)) if _is_multi_wave else int(wave_loot["gold"])
		var total_mat: int = int(_accumulated_wave_loot.get("materials", 0)) if _is_multi_wave else int(wave_loot["materials"])
		var total_fine: int = int(_accumulated_wave_loot.get("fine_food", 0)) if _is_multi_wave else int(wave_loot["fine_food"])
		var total_exp_raw: int = int(_accumulated_wave_loot.get("exp", 0)) if _is_multi_wave else int(wave_loot["exp_raw"])
		var exp_reports: Array[Dictionary] = GlobalData.grant_party_exp(surviving_uids, total_exp_raw)
		var threat_loot_mult: float = float(wave_loot.get("threat_loot_mult", 1.0))
		var reward: Dictionary = {
			"gold": total_gold,
			"materials": total_mat,
			"fine_food": total_fine,
			"exp_gained": maxi(1, roundi(float(total_exp_raw) * GlobalData.get_mode_exp_mult())),
			"exp_reports": exp_reports,
		}
		var delta_payload: Dictionary = {"gold": reward["gold"], "materials": reward["materials"]}
		if total_fine > 0:
			delta_payload["fine_food"] = total_fine
		GlobalData.apply_deltas(delta_payload)
		var lv_ups: PackedStringArray = []
		for rep in exp_reports:
			if bool(rep.get("leveled_up", false)):
				lv_ups.append("★ %s Lv.%d 달성!" % [str(rep["hero_name"]), int(rep["new_level"])])
		var lv_str: String = (" | " + ", ".join(lv_ups)) if not lv_ups.is_empty() else ""
		var fine_str: String = (", 고급 식량 +%d" % total_fine) if total_fine > 0 else ""
		var threat_gold_str: String = (" [고위협 골드+%d%%]" % roundi((threat_loot_mult - 1.0) * 100.0)) if threat_loot_mult > 1.01 else ""
		var win_prefix: String = "연속전투 전 웨이브(%d/%d) 완전 제압!" % [_cleared_waves_count, _waves.size()] if _is_multi_wave else "승리! 모든 적을 섬멸했습니다!"
		var win_msg: String = "%s (전리품: 골드 +%d%s, 자재 +%d%s, EXP +%d%s / 직군별 전투 피로도 누적)" % [
			win_prefix, reward["gold"], threat_gold_str, reward["materials"], fine_str, int(reward["exp_gained"]), lv_str
		]
		if not svc_logs.is_empty():
			win_msg += "\n" + "\n".join(svc_logs)
		_set_log(win_msg)
		finish_phase_button.disabled = false
		_disable_combat_action_buttons()
		if embedded_in_map:
			finish_phase_button.text = "던전 맵으로 복귀"
		var rep_title: String = ("연속전투 결과 리포트 (%d/%d 웨이브 제압)" % [_cleared_waves_count, _waves.size()]) if _is_multi_wave else "던전 오펜스 전투 결과 리포트"
		_prepare_combat_report(rep_title)
		_refresh_ui()
		_show_victory_popup(reward)
		if _is_multi_wave:
			multi_wave_finished.emit("VICTORY", _cleared_waves_count, _waves.size(), reward)
		battle_finished.emit(true)
		return true

	return false


func _sync_ally_hp_to_global() -> void:
	var any_injured_update: bool = false
	for unit in _units:
		if unit["team"] != Team.ALLY:
			continue
		var uid: int = int(unit.get("hero_uid", -1))
		if uid <= 0:
			continue
		var hero: Dictionary = GlobalData.get_hero_by_uid(uid)
		if hero.is_empty():
			continue
		var cur_hp: int = int(unit.get("hp", 0))
		var base_max: int = roundi(GlobalData.get_effective_stat(hero, "max_hp"))
		GlobalData.set_hero_hp(uid, clampi(cur_hp, 0, base_max))
		var cur_mp: int = int(unit.get("mana", 0))
		var base_mp_max: int = maxi(0, roundi(GlobalData.get_effective_stat(hero, "max_mana")))
		GlobalData.set_hero_mana(uid, clampi(cur_mp, 0, base_mp_max))
		if cur_hp <= 0:
			GlobalData.set_hero_critically_injured(uid, true, false)
			any_injured_update = true
	if any_injured_update:
		GlobalData.roster_changed.emit()


## 현장 정비(가방 사용)로 회복/소생된 HP·MP·지침 상태를 연속전투 중인 아군 유닛에 즉시 반영합니다.
func _sync_global_hp_to_ally_units() -> void:
	# 웨이브 간 진형 배치(3×3) & 장비 교체 결과를 살아있는 전투 유닛에도 안전하게 동기화
	var slot_by_uid: Dictionary = {}
	for entry in GlobalData.get_preset_slots_list(GlobalData.selected_party_index):
		var eh: Dictionary = entry.get("hero", {})
		var euid: int = int(eh.get("uid", -1))
		if euid > 0:
			slot_by_uid[euid] = Vector2i(int(entry.get("rank", 0)), int(entry.get("row", 0)))

	for unit in _units:
		if unit["team"] != Team.ALLY:
			continue
		var uid: int = int(unit.get("hero_uid", -1))
		if uid <= 0:
			continue
		var hero: Dictionary = GlobalData.get_hero_by_uid(uid)
		if hero.is_empty():
			continue
		if slot_by_uid.has(uid):
			var pos_v: Vector2i = slot_by_uid[uid]
			unit["rank"] = clampi(pos_v.x, 0, 2)
			unit["row"] = clampi(pos_v.y, 0, 2)
		# 장비 교체로 변동된 기본 전투 스탯 안전 갱신
		unit["max_hp"] = maxi(1, roundi(GlobalData.get_effective_stat(hero, "max_hp")) + _hp_bonus)
		unit["max_mana"] = maxi(0, roundi(GlobalData.get_effective_stat(hero, "max_mana")))
		unit["mana_regen"] = maxi(0, roundi(GlobalData.get_effective_stat(hero, "mana_regen")))
		unit["ad"] = maxi(1, roundi(GlobalData.get_effective_stat(hero, "ad")) + _atk_bonus)
		unit["ap"] = maxi(1, roundi(GlobalData.get_effective_stat(hero, "ap")) + _atk_bonus)
		unit["atk"] = maxi(int(unit["ad"]), int(unit["ap"]))
		unit["def"] = maxi(0, roundi(GlobalData.get_effective_stat(hero, "def")))
		unit["heal_power"] = maxi(0, roundi(GlobalData.get_effective_stat(hero, "heal_power")))
		unit["speed"] = maxi(1, roundi(GlobalData.get_effective_stat(hero, "speed")) + _spd_bonus)
		unit["crit_rate"] = clampf(GlobalData.get_effective_stat(hero, "crit_rate"), 0.0, 0.95)
		unit["crit_dmg"] = maxf(1.0, GlobalData.get_effective_stat(hero, "crit_dmg"))
		unit["armor_pen"] = clampf(GlobalData.get_effective_stat(hero, "armor_pen"), 0.0, 0.90)
		unit["equipped_elements"] = GlobalData.get_hero_equipped_elements(hero)

		var eff_max_hp: int = maxi(1, roundi(StatusEffectManager.get_effective_stat(unit, "max_hp")))
		var g_hp: int = int(hero.get("hp", 0))
		if g_hp <= 0:
			unit["hp"] = 0
		else:
			var was_dead: bool = int(unit.get("hp", 0)) <= 0
			unit["hp"] = clampi(g_hp, 1, eff_max_hp)
			if was_dead:
				StatusEffectManager.clear_debuffs(unit)
				unit["action_gauge"] = 0.0
		var eff_max_mp: int = maxi(0, roundi(StatusEffectManager.get_effective_stat(unit, "max_mana")))
		var g_mp: int = int(hero.get("mana", 0))
		unit["mana"] = clampi(g_mp, 0, maxi(1, eff_max_mp)) if eff_max_mp > 0 else 0
		unit["is_tired"] = GlobalData.is_hero_tired(hero)


## 웨이브 전환 시 아군 HP·MP·사망 상태를 유지하면서 단기 디버프·쿨다운을 1턴 정리하고 소폭 마나를 회복합니다.
func _prepare_allies_between_waves() -> String:
	var cleared_debuffs: int = 0
	var cd_reduced_units: int = 0
	for unit in _units:
		if unit["team"] != Team.ALLY:
			continue
		unit["is_guard_stance"] = false
		unit["ambush_active"] = false
		unit["action_gauge"] = 0.0
		if int(unit.get("hp", 0)) <= 0:
			continue
		var reduced_any: bool = false
		for cd_key in ["skill_cd", "skill2_cd", "ultimate_cd"]:
			if int(unit.get(cd_key, 0)) > 0:
				unit[cd_key] = maxi(0, int(unit[cd_key]) - 1)
				reduced_any = true
		if reduced_any:
			cd_reduced_units += 1
		if unit.has("status_effects"):
			var effects: Array = unit["status_effects"]
			for i in range(effects.size() - 1, -1, -1):
				var eff: Dictionary = effects[i]
				var eid: String = str(eff.get("id", ""))
				if StatusEffectManager.is_debuff(eid):
					eff["duration"] = float(eff.get("duration", 0.0)) - 1.0
					if float(eff["duration"]) <= 0.0:
						effects.remove_at(i)
						cleared_debuffs += 1
		var eff_max_mp: int = maxi(0, roundi(StatusEffectManager.get_effective_stat(unit, "max_mana")))
		if eff_max_mp > 0:
			var mp_gain: int = maxi(roundi(StatusEffectManager.get_effective_stat(unit, "mana_regen")), roundi(float(eff_max_mp) * 0.15))
			_gain_unit_mana(unit, mp_gain, false)
	return "아군 재정비: 단기 디버프 %d건 정리 · 스킬 쿨다운 1턴 단축(%d명) · MP 소폭 회복" % [cleared_debuffs, cd_reduced_units]


func _remove_enemy_units() -> void:
	for i in range(_units.size() - 1, -1, -1):
		if int(_units[i].get("team", -1)) == int(Team.ENEMY):
			_units.remove_at(i)


func _on_finish_phase_pressed() -> void:
	if not _battle_over:
		return
	GlobalData.hide_combat_report()
	victory_overlay.visible = false
	wave_intermission_overlay.visible = false
	post_prep_overlay.visible = false
	if _battle_outcome == "RETREAT":
		retreat_requested.emit()
		if not embedded_in_map and GlobalData.current_phase == GlobalData.GamePhase.DUNGEON:
			TimeManager.advance_phase()
		return
	if embedded_in_map:
		map_return_requested.emit(_last_victory, _is_boss_battle)
		return
	if GlobalData.current_phase == GlobalData.GamePhase.DUNGEON:
		TimeManager.advance_phase()


func _on_retreat_pressed() -> void:
	if _battle_over or _is_wave_transitioning:
		return
	GlobalData.hide_combat_report()
	_auto_turn_seq += 1
	_wave_transition_seq += 1
	_is_ally_auto_pending = false
	_is_wave_transitioning = false
	_battle_over = true
	_battle_outcome = "RETREAT"
	_is_busy = false
	_skill_targeting_mode = false
	_item_targeting_mode = false
	_move_targeting_mode = false
	item_overlay.visible = false
	wave_intermission_overlay.visible = false
	post_prep_overlay.visible = false
	_sync_ally_hp_to_global()
	if _is_multi_wave:
		_sync_multi_wave_save_guard(false, true)
	for unit in _units:
		if int(unit.get("team", -1)) == Team.ALLY:
			var uid: int = int(unit.get("hero_uid", -1))
			if uid > 0:
				GlobalData.add_hero_fatigue(uid, 6)
	if retreat_button != null:
		retreat_button.disabled = true
	if _is_multi_wave and _cleared_waves_count > 0:
		_finalize_multi_wave_tactical_retreat(true)
		return
	_set_log("전술 후퇴! 아군 피로도가 +6 누적되었으며 던전 안전 구역으로 후퇴합니다.")
	if _is_multi_wave:
		multi_wave_finished.emit("RETREAT", _cleared_waves_count, _waves.size(), {"gold": 0, "materials": 0, "fine_food": 0, "exp_gained": 0})
	retreat_requested.emit()


func _on_slot_mouse_entered(team: Team, rank: Rank, row: int) -> void:
	_hovered_team = int(team)
	_hovered_slot = _slot_key(rank, row)
	if not _battle_over and not _is_busy and not _active_unit.is_empty() and _active_unit["team"] == Team.ALLY:
		_refresh_team_grid(Team.ALLY, get_active_front_rank(Team.ALLY))
		_refresh_team_grid(Team.ENEMY, get_active_front_rank(Team.ENEMY))


func _on_slot_mouse_exited() -> void:
	_hovered_team = -1
	_hovered_slot = Vector2i(-1, -1)
	if not _battle_over and not _is_busy and not _active_unit.is_empty() and _active_unit["team"] == Team.ALLY:
		_refresh_team_grid(Team.ALLY, get_active_front_rank(Team.ALLY))
		_refresh_team_grid(Team.ENEMY, get_active_front_rank(Team.ENEMY))


func _on_skill_button_hovered(slot_name: String) -> void:
	_hovered_skill_slot = slot_name
	if not _battle_over and not _is_busy and not _active_unit.is_empty() and _active_unit["team"] == Team.ALLY:
		_refresh_team_grid(Team.ALLY, get_active_front_rank(Team.ALLY))
		_refresh_team_grid(Team.ENEMY, get_active_front_rank(Team.ENEMY))


func _on_skill_button_unhovered() -> void:
	_hovered_skill_slot = ""
	if not _battle_over and not _is_busy and not _active_unit.is_empty() and _active_unit["team"] == Team.ALLY:
		_refresh_team_grid(Team.ALLY, get_active_front_rank(Team.ALLY))
		_refresh_team_grid(Team.ENEMY, get_active_front_rank(Team.ENEMY))


func _on_battle_header_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_open_battle_detail_overlay()


func _build_battle_detail_overlay() -> void:
	# 공용 GlobalData.show_detail_popup()으로 통합됨
	pass


func _format_unit_effects_detailed(unit: Dictionary) -> String:
	var parts: PackedStringArray = []
	if bool(unit.get("is_tired", false)):
		parts.append("지침(ATK·SPD -15%)")
	if bool(unit.get("is_guard_stance", false)):
		parts.append("방어 태세(피해 -40%)")
	if bool(unit.get("is_charging", false)):
		parts.append("차지 중")
	var effects: Array = unit.get("status_effects", [])
	for eff in effects:
		var eid: String = str(eff.get("id", ""))
		var lbl: String = StatusEffectManager.get_effect_label(eid)
		var dur: int = ceili(float(eff.get("duration", 0.0)))
		var val: float = float(eff.get("value", 0.0))
		if eid == "SHIELD":
			parts.append("보호막 %d (%d턴)" % [StatusEffectManager.get_total_shield(unit), dur])
		elif eid == "BURN" or eid == "POISON":
			parts.append("%s %d/턴 (%d턴)" % [lbl, int(eff.get("tick_damage", 1)), dur])
		elif val > 0.0 and val <= 2.5 and eid != "BUFF_SPEED_FLAT" and eid != "VANGUARD_INIT_SPD" and eid != "KILL_SPD_BOOST" and eid != "BUFF_MANA_REGEN":
			parts.append("%s %d%% (%d턴)" % [lbl, roundi(val * 100.0), dur])
		elif val > 0.0:
			parts.append("%s +%.0f (%d턴)" % [lbl, val, dur])
		else:
			parts.append("%s (%d턴)" % [lbl, dur])
	return ", ".join(parts) if not parts.is_empty() else "없음"


func _open_battle_detail_overlay() -> void:
	if _battle_detail_overlay == null:
		_build_battle_detail_overlay()
	var lines: PackedStringArray = [
		"■ 확정 데미지 계산 공식 (무작위 난수 없음)",
		"• 유효방어 = 대상 방어력 × (1 - 방어관통률)",
		"• 방어계수 = 100 / (100 + 유효방어)",
		"• 최종피해 = 공격력(AD/AP) × 스킬계수 × (1 + 피해증가합) × 치명타배율 × 방어계수 × 속성상성 × 최종배율",
		"",
		"■ 진형 열 보너스",
		"• 전열(철벽): 최대 HP +15%, DEF +25%  |  중열(기동): ATK +12%, SPD +3  |  후열(포격): 피해 +18%, 치유 +15%",
	]
	if not _active_unit.is_empty() and int(_active_unit.get("hp", 0)) > 0:
		var ad_v: int = roundi(StatusEffectManager.get_effective_stat(_active_unit, "ad"))
		var ap_v: int = roundi(StatusEffectManager.get_effective_stat(_active_unit, "ap"))
		var db_v: float = StatusEffectManager.get_effective_stat(_active_unit, "dmg_bonus") * 100.0
		var cr_v: float = StatusEffectManager.get_effective_stat(_active_unit, "crit_rate") * 100.0
		var cd_v: float = StatusEffectManager.get_effective_stat(_active_unit, "crit_dmg") * 100.0
		var pen_v: float = StatusEffectManager.get_effective_stat(_active_unit, "armor_pen") * 100.0
		var fm_v: float = StatusEffectManager.get_effective_stat(_active_unit, "final_dmg_mult")
		lines.append("")
		lines.append("■ 현재 행동 유닛 배율 [%s]" % str(_active_unit.get("name", "")))
		lines.append("• AD %d · AP %d  |  피해증가 +%.0f%%  |  치명타 %.0f%%(×%.0f%%)  |  방관 %.0f%%  |  최종배율 ×%.2f" % [
			ad_v, ap_v, db_v, cr_v, cd_v, pen_v, fm_v
		])

	lines.append("")
	lines.append("■ 아군 활성 패시브 · 버프/디버프")
	for u in _get_living_units(Team.ALLY):
		var hero: Dictionary = GlobalData.get_hero_by_uid(int(u.get("hero_uid", -1)))
		var p_txt: String = "[%s] %s" % [str(hero.get("passive_name", "기본")), str(hero.get("passive_desc", "-"))] if not hero.is_empty() else "-"
		lines.append("• %s (%s): 버프/상태 [%s]  |  패시브 %s" % [
			str(u.get("name", "")),
			RANK_NAMES.get(int(u.get("rank", 0)), ""),
			_format_unit_effects_detailed(u),
			p_txt,
		])

	lines.append("")
	lines.append("■ 적군 상태 · 다음 행동 의도")
	for u in _get_living_units(Team.ENEMY):
		var pred: Dictionary = _predict_enemy_action(u)
		lines.append("• %s (%s): 의도 [%s]  |  버프/상태 [%s]" % [
			str(u.get("name", "")),
			RANK_NAMES.get(int(u.get("rank", 0)), ""),
			str(pred.get("summary", "기본 공격")),
			_format_unit_effects_detailed(u),
		])

	var sub_txt: String = "라운드 %d  |  아군 %d명 vs 적군 %d기" % [
		_round_number,
		_get_living_units(Team.ALLY).size(),
		_get_living_units(Team.ENEMY).size(),
	]
	GlobalData.show_detail_popup(
		"전투 상세 · 데미지 공식 및 패시브·버프 현황",
		sub_txt,
		"\n".join(lines),
		AssetManager.COL_BORDER_GOLD,
		"전투"
	)


func _build_unit_hover_tooltip(unit: Dictionary, team: Team, active_skill: Dictionary) -> String:
	var elem: String = str(unit.get("element", ""))
	var rank_name: String = RANK_NAMES.get(int(unit.get("rank", 0)), "")
	var eff_ad: int = roundi(StatusEffectManager.get_effective_stat(unit, "ad"))
	var eff_ap: int = roundi(StatusEffectManager.get_effective_stat(unit, "ap"))
	var eff_def: int = roundi(StatusEffectManager.get_effective_stat(unit, "def"))
	var eff_spd: int = roundi(StatusEffectManager.get_effective_stat(unit, "speed"))
	var eff_db: float = StatusEffectManager.get_effective_stat(unit, "dmg_bonus") * 100.0
	var eff_cr: float = StatusEffectManager.get_effective_stat(unit, "crit_rate") * 100.0
	var eff_cd: float = StatusEffectManager.get_effective_stat(unit, "crit_dmg") * 100.0
	var eff_pen: float = StatusEffectManager.get_effective_stat(unit, "armor_pen") * 100.0
	var eff_fm: float = StatusEffectManager.get_effective_stat(unit, "final_dmg_mult")
	var status_str: String = _format_unit_effects_detailed(unit)

	var atb_pct: int = clampi(roundi(float(unit.get("action_gauge", 0.0))), 0, 100)
	var elem_badge_txt: String = DataManager.get_element_badge_text(elem)
	var lines: PackedStringArray = []
	if team == Team.ALLY:
		var r_name: String = GlobalData.get_hero_race_name(unit)
		lines.append("%s [%s · %s · %s]" % [str(unit.get("name", "아군")), r_name, elem_badge_txt, rank_name])
		lines.append("스탯: AD %d · AP %d · DEF %d · HEAL %d · SPD %d (ATB %d%%)" % [eff_ad, eff_ap, eff_def, _get_heal_amount(unit), eff_spd, atb_pct])
		lines.append("배율: 피해+%.0f%% · 치명 %.0f%%(×%.0f%%) · 방관 %.0f%% · 최종 ×%.2f" % [eff_db, eff_cr, eff_cd, eff_pen, eff_fm])
		lines.append("버프/상태: %s" % status_str)
		var hero: Dictionary = GlobalData.get_hero_by_uid(int(unit.get("hero_uid", -1)))
		if not hero.is_empty():
			lines.append("패시브 [%s]: %s" % [str(hero.get("passive_name", "기본 소양")), str(hero.get("passive_desc", "-"))])
			var eq_ps: Array[Dictionary] = GlobalData.get_hero_equipment_passives(hero)
			for ep in eq_ps:
				var sk: Dictionary = ep["skill"]
				lines.append("장비패시브 [%s]: %s" % [str(sk.get("name", "")), str(sk.get("description", ""))])
	else:
		var aff: Dictionary = DataManager.get_element_weaknesses_and_resistances(elem)
		var weak_arr: Array = aff.get("weak_to", [])
		var res_arr: Array = aff.get("resists", [])
		var weak_names: PackedStringArray = []
		for we in weak_arr:
			weak_names.append(DataManager.get_element_badge_text(str(we)))
		var res_names: PackedStringArray = []
		for re in res_arr:
			res_names.append(DataManager.get_element_badge_text(str(re)))
		var weak_str: String = ", ".join(weak_names) if not weak_names.is_empty() else "없음"
		var res_str: String = ", ".join(res_names) if not res_names.is_empty() else "없음"
		lines.append("%s [%s · %s · %s]" % [str(unit.get("name", "적")), elem_badge_txt, str(unit.get("archetype", "MONSTER")), rank_name])
		if DataManager.is_true_boss(unit):
			var bt_s: String = str(unit.get("boss_title", "")).strip_edges()
			var b_phase_s: String = "2페이즈 광폭화!" if bool(unit.get("is_enraged", false)) else "1페이즈 (HP %d%% 이하 광폭화)" % roundi(float(unit.get("enrage_hp_ratio", 0.5)) * 100.0)
			lines.append("🔥 [진짜 보스%s] %s  |  CC 내성 %d%%" % [
				(" · «%s»" % bt_s) if not bt_s.is_empty() else "",
				b_phase_s,
				roundi(float(unit.get("cc_resist", 0.0)) * 100.0),
			])
		elif DataManager.is_miniboss(unit):
			lines.append("◆ [중간보스(수호자)] 일반 CC 적용 · 2페이즈 광폭화 없음")
		lines.append("속성 상성: 약점(1.5x) %s  |  내성(0.75x) %s" % [weak_str, res_str])
		lines.append("스탯: AD %d · AP %d · DEF %d · SPD %d (ATB %d%%)" % [eff_ad, eff_ap, eff_def, eff_spd, atb_pct])
		lines.append("버프/상태: %s" % status_str)
		lines.append("(우클릭으로 상세 정보 팝업 열기)")
		if not _active_unit.is_empty() and int(_active_unit.get("team", -1)) == Team.ALLY and int(_active_unit.get("hp", 0)) > 0:
			var eff_dict: Dictionary = {}
			var sk_label: String = "기본 공격"
			if not active_skill.is_empty():
				for e in active_skill.get("effects", []):
					if str(e.get("effect_type", "")) == "DAMAGE":
						eff_dict = (e as Dictionary).duplicate()
						eff_dict["damage_type"] = DataManager.get_skill_damage_type(active_skill)
						eff_dict["is_skill"] = true
						if str(eff_dict.get("element", "")).strip_edges().is_empty():
							eff_dict["element"] = str(active_skill.get("element", ""))
						sk_label = str(active_skill.get("name", "스킬"))
						break
			var dmg_pred: Dictionary = CombatCalculator.predict_damage_detailed(_active_unit, unit, eff_dict)
			lines.append("── 예상 피해 [%s → %s] ──" % [str(_active_unit.get("name", "")), sk_label])
			lines.append("예상 피해 %d  (유효방어 %.0f · 방어계수 ×%.2f · 상성 ×%.2f)" % [
				int(dmg_pred.get("damage", 1)),
				float(dmg_pred.get("effective_defense", 0.0)),
				float(dmg_pred.get("defense_factor", 1.0)),
				float(dmg_pred.get("element_multiplier", 1.0)),
			])
	return "\n".join(lines)


func _build_turn_order_bar() -> void:
	if _turn_order_bar_hbox != null or turn_queue_label == null:
		return
	var header_vb: Node = turn_queue_label.get_parent()
	if header_vb == null or not (header_vb is VBoxContainer):
		return
	turn_queue_label.visible = false
	_turn_order_bar_hbox = HBoxContainer.new()
	_turn_order_bar_hbox.name = "TurnOrderBarHBox"
	_turn_order_bar_hbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_turn_order_bar_hbox.custom_minimum_size = Vector2(0, 36)
	_turn_order_bar_hbox.add_theme_constant_override("separation", 6)
	header_vb.add_child(_turn_order_bar_hbox)


func _refresh_turn_order_bar() -> void:
	if _turn_order_bar_hbox == null:
		return
	GlobalData.clear_children(_turn_order_bar_hbox)

	var hdr := Label.new()
	hdr.text = "행동순서:"
	hdr.add_theme_font_size_override("font_size", 12)
	hdr.modulate = Color(0.84, 0.90, 1.0)
	hdr.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_turn_order_bar_hbox.add_child(hdr)

	var upcoming: Array[Dictionary] = _simulate_upcoming_turn_order(7)
	_turn_queue = upcoming
	var display_list: Array[Dictionary] = []
	if not _active_unit.is_empty() and int(_active_unit.get("hp", 0)) > 0:
		display_list.append({"unit": _active_unit, "is_current": true})
	for u in upcoming:
		if int(u.get("hp", 0)) > 0:
			display_list.append({"unit": u, "is_current": false})

	var shown: Array[Dictionary] = display_list.slice(0, mini(8, display_list.size()))
	for i in range(shown.size()):
		var entry: Dictionary = shown[i]
		var u: Dictionary = entry["unit"]
		var is_cur: bool = bool(entry["is_current"])
		var is_ally: bool = (int(u.get("team", 0)) == int(Team.ALLY))
		var eff_spd: int = roundi(_get_unit_atb_speed(u))
		var g_pct: int = clampi(roundi(float(u.get("action_gauge", 0.0))), 0, 100)
		var elem_id: String = str(u.get("element", ""))
		var e_icon: String = DataManager.get_element_icon(elem_id)

		var chip := PanelContainer.new()
		chip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		chip.custom_minimum_size = Vector2(0, 34)
		var bg_col: Color = Color(0.28, 0.24, 0.10, 0.98) if is_cur else (Color(0.11, 0.18, 0.26, 0.94) if is_ally else Color(0.22, 0.11, 0.14, 0.94))
		var bd_col: Color = Color(1.0, 0.88, 0.34, 1.0) if is_cur else (Color(0.36, 0.72, 0.98, 0.85) if is_ally else DataManager.get_element_color(elem_id))
		chip.add_theme_stylebox_override("panel", AssetManager.make_panel_style(bg_col, bd_col, 6, 2 if is_cur else 1, 0))

		var m := MarginContainer.new()
		m.mouse_filter = Control.MOUSE_FILTER_IGNORE
		m.add_theme_constant_override("margin_left", 6)
		m.add_theme_constant_override("margin_right", 6)
		m.add_theme_constant_override("margin_top", 2)
		m.add_theme_constant_override("margin_bottom", 2)
		chip.add_child(m)

		var hb := HBoxContainer.new()
		hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hb.add_theme_constant_override("separation", 4)
		m.add_child(hb)

		var icon_tex := TextureRect.new()
		icon_tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
		icon_tex.custom_minimum_size = Vector2(22, 22)
		icon_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon_tex.texture = AssetManager.get_hero_sprite(u) if is_ally else AssetManager.get_enemy_sprite(str(u.get("enemy_id", "")), str(u.get("enemy_type", "NORMAL")), str(u.get("sprite_path", "")))
		hb.add_child(icon_tex)

		var lbl := Label.new()
		lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lbl.clip_text = true
		lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		lbl.add_theme_font_size_override("font_size", 11)
		var short_name: String = str(u.get("name", ""))
		lbl.text = "%s%s%s (%d)" % ["▶" if is_cur else "", e_icon, short_name, eff_spd]
		lbl.modulate = Color(1.0, 0.94, 0.60) if is_cur else (Color(0.84, 0.94, 1.0) if is_ally else Color(1.0, 0.84, 0.84))
		hb.add_child(lbl)

		chip.tooltip_text = "%s [%s] | SPD %d | 현재 게이지 %d%%\n우클릭: 유닛 상세 정보" % [
			short_name,
			DataManager.get_element_badge_text(elem_id),
			eff_spd,
			100 if is_cur else g_pct,
		]
		var inspect_u: Dictionary = u
		GlobalData.bind_inspect_interaction(chip, func() -> void: _show_battle_unit_detail_popup(inspect_u))
		_turn_order_bar_hbox.add_child(chip)


func _on_slot_gui_input(event: InputEvent, team: Team, rank: Rank, row: int) -> void:
	if event is InputEventMouseButton and event.pressed:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_RIGHT:
			var unit: Dictionary = _get_unit_at(team, rank, row)
			if not unit.is_empty():
				_show_battle_unit_detail_popup(unit)
				get_viewport().set_input_as_handled()


func _format_element_affinity_bbcode(elem_id: String) -> String:
	var wr: Dictionary = DataManager.get_element_weaknesses_and_resistances(elem_id)
	var weak_arr: Array = wr.get("weak_to", [])
	var res_arr: Array = wr.get("resists", [])
	var w_parts: PackedStringArray = []
	for w in weak_arr:
		var wc: String = DataManager.get_element_color(str(w)).to_html(false)
		w_parts.append("[color=#%s]%s[/color]" % [wc, DataManager.get_element_badge_text(str(w))])
	var r_parts: PackedStringArray = []
	for r in res_arr:
		var rc: String = DataManager.get_element_color(str(r)).to_html(false)
		r_parts.append("[color=#%s]%s[/color]" % [rc, DataManager.get_element_badge_text(str(r))])
	var w_str: String = ", ".join(w_parts) if not w_parts.is_empty() else "없음"
	var r_str: String = ", ".join(r_parts) if not r_parts.is_empty() else "없음"
	return "• [b][color=#ffe066]약점 (1.5x)[/color][/b]: %s\n• [b][color=#9db2ce]내성 (0.75x)[/color][/b]: %s" % [w_str, r_str]


func _show_battle_unit_detail_popup(unit: Dictionary) -> void:
	if unit.is_empty():
		return
	var is_ally: bool = (int(unit.get("team", 0)) == int(Team.ALLY))
	var elem_id: String = str(unit.get("element", "FIRE"))
	var elem_col: Color = DataManager.get_element_color(elem_id)
	var elem_badge: String = DataManager.get_element_badge_text(elem_id)
	var max_hp: int = roundi(StatusEffectManager.get_effective_stat(unit, "max_hp"))
	var ad: int = roundi(StatusEffectManager.get_effective_stat(unit, "ad"))
	var ap: int = roundi(StatusEffectManager.get_effective_stat(unit, "ap"))
	var def_v: int = roundi(StatusEffectManager.get_effective_stat(unit, "def"))
	var spd_v: int = roundi(_get_unit_atb_speed(unit))
	var g_pct: int = clampi(roundi(float(unit.get("action_gauge", 0.0))), 0, 100)
	var shield_v: int = StatusEffectManager.get_total_shield(unit)
	var rank_str: String = str(RANK_NAMES.get(int(unit.get("rank", 0)), "전열"))
	var badges: String = StatusEffectManager.get_active_effect_badges(unit)

	var lines: PackedStringArray = [
		"[b][color=#f6d87a]■ 전투 스탯 · 행동 게이지(ATB)[/color][/b]",
		"• HP: %d / %d%s  |  위치: %s %d행" % [
			int(unit.get("hp", 0)), max_hp,
			" (보호막 +%d)" % shield_v if shield_v > 0 else "",
			rank_str, int(unit.get("row", 0)) + 1,
		],
		"• 물공(AD): %d  |  마공(AP): %d  |  방어(DEF): %d" % [ad, ap, def_v],
		"• 속도(SPD): %d  |  현재 행동 게이지: %d%% / 100%%" % [spd_v, g_pct],
		"",
		"[b][color=#8ed6ff]■ 속성 상성 정보 (%s)[/color][/b]" % elem_badge,
		_format_element_affinity_bbcode(elem_id),
	]
	if is_ally:
		var r_data: Dictionary = GlobalData.get_hero_race_data(unit)
		var r_name: String = str(r_data.get("name", "인간"))
		var r_hex: String = GlobalData.get_hero_race_badge_color(unit).to_html(false)
		lines.append("")
		lines.append("[b][color=#%s]■ 종족 특성 · [%s][/color][/b]" % [r_hex, r_name])
		lines.append("• [color=#7ee0a8]▲ 장점:[/color] %s" % str(r_data.get("pros_text", "없음")))
		lines.append("• [color=#f8968c]▼ 단점:[/color] %s" % str(r_data.get("cons_text", "없음")))
	if not is_ally and DataManager.is_true_boss(unit):
		var b_title_d: String = str(unit.get("boss_title", "")).strip_edges()
		var cc_pct_d: int = roundi(float(unit.get("cc_resist", 0.0)) * 100.0)
		var enr_pct_d: int = roundi(float(unit.get("enrage_hp_ratio", 0.5)) * 100.0)
		var enr_atk_d: float = float(unit.get("enrage_atk_mult", 1.35))
		var enr_spd_d: float = float(unit.get("enrage_spd_mult", 1.25))
		lines.append("")
		lines.append("[b][color=#ff7b6b]■ 🔥 진짜 보스(BOSS) 고유 특성[/color][/b]")
		if not b_title_d.is_empty():
			lines.append("• 칭호: «%s»" % b_title_d)
		lines.append("• 하드 CC 내성(기절·침묵·감속): [color=#8ed6ff]%d%%[/color]" % cc_pct_d)
		lines.append("• 2페이즈 광폭화: HP %d%% 이하 시 [color=#ff9666]공격력 ×%.2f · 속도 ×%.2f · 디버프 해제[/color] (%s)" % [
			enr_pct_d, enr_atk_d, enr_spd_d,
			"발동 중!" if bool(unit.get("is_enraged", false)) else "대기 중",
		])
	elif not is_ally and DataManager.is_miniboss(unit):
		lines.append("")
		lines.append("[b][color=#d6b4ff]■ ◆ 중간보스(MINIBOSS) 특성[/color][/b]")
		lines.append("• 구역 수호자 등급: CC 내성·2페이즈 광폭화 없이 차지 패턴 중심 교전")
	if not badges.is_empty():
		lines.append("")
		lines.append("[b][color=#9ff0b8]■ 적용 중인 상태이상 · 버프[/color][/b]")
		lines.append("• " + badges)
	if not is_ally and bool(unit.get("ambush_dmg_reduced", false)):
		lines.append("• [color=#6ee7b7][👁 위험 감지 적용] 첫 선제 공격 피해량 -30%[/color]")

	var sub_title: String = "%s  |  %s  |  SPD %d" % [
		("아군 영웅 [%s]" % GlobalData.get_hero_race_name(unit)) if is_ally else ("적 [%s]" % str(unit.get("enemy_type", "NORMAL"))),
		elem_badge,
		spd_v,
	]
	GlobalData.show_detail_popup(str(unit.get("name", "유닛")), sub_title, "\n".join(lines), elem_col, elem_badge)


func _refresh_ui() -> void:
	if not is_instance_valid(self) or not is_inside_tree():
		return
	round_label.text = "턴 %d (R%d)" % [maxi(1, _turn_counter), _round_number]
	_refresh_wave_badge()
	_refresh_boss_hud()

	var enemy_front: int = get_active_front_rank(Team.ENEMY)
	var ally_front: int = get_active_front_rank(Team.ALLY)
	var enemy_front_str: String = RANK_NAMES.get(enemy_front, "전멸")
	var ally_front_str: String = RANK_NAMES.get(ally_front, "전멸")

	_refresh_turn_order_bar()

	var enc_short: String = _get_encounter_banner_text().split("—")[0].strip_edges()
	if _is_multi_wave and _current_wave_index < _waves.size():
		var w_lbl: String = str(_waves[_current_wave_index].get("label", "%d웨이브" % (_current_wave_index + 1)))
		frontline_status_label.text = "[%s] %s  |  전선: 아군 [%s] vs 적군 [%s]  (적 우클릭: 상세)" % [w_lbl, enc_short, ally_front_str, enemy_front_str]
	else:
		frontline_status_label.text = "%s  |  전선: 아군 [%s] vs 적군 [%s]  (적 우클릭: 속성·약점 상세)" % [enc_short, ally_front_str, enemy_front_str]
	frontline_status_label.tooltip_text = "%s\n(클릭 시 데미지 공식·패시브·버프 상세 창 열기)" % _get_encounter_banner_text()

	if retreat_button != null and is_instance_valid(retreat_button):
		retreat_button.disabled = _battle_over or _is_wave_transitioning

	_refresh_skill_button()
	_refresh_team_grid(Team.ALLY, ally_front)
	_refresh_team_grid(Team.ENEMY, enemy_front)


func _refresh_skill_button() -> void:
	var allow_auto_ult: bool = (
		not _battle_over
		and not _is_wave_transitioning
		and _is_busy
		and not _active_unit.is_empty()
		and _active_unit["team"] == Team.ALLY
		and GlobalData.auto_battle_mode == GlobalData.AutoBattleMode.AUTO_SAVE_ULT
	)
	if _battle_over or _is_wave_transitioning or (_is_busy and not allow_auto_ult) or _active_unit.is_empty() or _active_unit["team"] != Team.ALLY:
		skill_action_button.visible = true
		skill_action_button.disabled = true
		skill_action_button.text = "스킬: 대기"
		skill2_action_button.visible = false
		ultimate_action_button.visible = false
		guard_action_button.disabled = true
		guard_action_button.text = "방어"
		move_action_button.disabled = true
		move_action_button.text = "위치 이동"
		item_action_button.disabled = true
		item_action_button.text = "아이템 (포션)"
		return

	var rarity: String = DataManager.normalize_rarity(_active_unit.get("rarity", "N"))
	var rules: Dictionary = DataManager.get_skill_slot_rules(rarity, bool(_active_unit.get("is_named", false)))
	var silenced: bool = StatusEffectManager.is_silenced(_active_unit)

	if allow_auto_ult:
		skill_action_button.visible = true
		skill_action_button.disabled = true
		skill_action_button.text = "자동 행동 중..."
		skill2_action_button.visible = false
		guard_action_button.disabled = true
		move_action_button.disabled = true
		ultimate_action_button.visible = bool(rules["ultimate"])
		if ultimate_action_button.visible:
			if silenced:
				ultimate_action_button.disabled = true
				ultimate_action_button.text = "궁극기: 침묵!"
			else:
				_update_single_skill_button(ultimate_action_button, "ultimate")
				if not ultimate_action_button.disabled:
					ultimate_action_button.text = "[R] " + ultimate_action_button.text
		return

	skill_action_button.visible = true
	if not bool(rules["active1"]):
		skill_action_button.disabled = true
		skill_action_button.text = "액티브1: 없음 (N등급)"
	elif silenced:
		skill_action_button.disabled = true
		skill_action_button.text = "침묵! (스킬 봉인)"
	else:
		_update_single_skill_button(skill_action_button, "active1")

	skill2_action_button.visible = bool(rules["active2"])
	if skill2_action_button.visible:
		if silenced:
			skill2_action_button.disabled = true
			skill2_action_button.text = "액티브2: 침묵!"
		else:
			_update_single_skill_button(skill2_action_button, "active2")

	ultimate_action_button.visible = bool(rules["ultimate"])
	if ultimate_action_button.visible:
		if silenced:
			ultimate_action_button.disabled = true
			ultimate_action_button.text = "궁극기: 침묵!"
		else:
			_update_single_skill_button(ultimate_action_button, "ultimate")

	guard_action_button.disabled = false
	guard_action_button.text = "[G] 방어 (-40%)"
	if _has_moved_this_turn:
		move_action_button.disabled = true
		move_action_button.text = "이동 완료"
	elif _move_targeting_mode:
		move_action_button.disabled = false
		move_action_button.text = "[취소] 이동(V)"
	else:
		move_action_button.disabled = false
		move_action_button.text = "[V] 위치 이동"

	var combat_items: Array[Dictionary] = GlobalData.get_owned_items(true, false)
	if _item_targeting_mode:
		item_action_button.disabled = false
		item_action_button.text = "아이템 대상 취소"
	else:
		item_action_button.disabled = combat_items.is_empty()
		item_action_button.text = "아이템 (%d종)" % combat_items.size() if not combat_items.is_empty() else "아이템 (없음)"


func _update_single_skill_button(btn: Button, slot_name: String) -> void:
	var meta: Dictionary = _get_skill_key_for_slot(slot_name)
	var skill: Dictionary = _get_active_unit_skill(slot_name)
	var key_tag: String = "[1]" if slot_name == "active1" else ("[2]" if slot_name == "active2" else "[3/R]")
	var base_variant: String = "gold" if slot_name == "ultimate" else "azure"
	if skill.is_empty():
		btn.disabled = true
		btn.text = "%s %s: 없음" % [key_tag, meta["label"]]
		btn.tooltip_text = ""
		AssetManager.style_cta_button(btn, base_variant, 7)
		return
	var cd: int = int(_active_unit.get(meta["cd_key"], 0))
	var m_cost: int = DataManager.get_skill_mana_cost(skill)
	var cur_mp: int = int(_active_unit.get("mana", 0))
	var mp_tag: String = " (MP %d)" % m_cost if m_cost > 0 else ""
	var eff_parts: PackedStringArray = []
	var primary_scope_lbl: String = ""
	for eff in skill.get("effects", []):
		if primary_scope_lbl.is_empty():
			primary_scope_lbl = DataManager.format_target_scope_korean(str(eff.get("target_scope", "SINGLE_FRONT")))
		var et_str: String = str(eff.get("effect_type", ""))
		var et_lbl: String = "피해" if et_str == "DAMAGE" else StatusEffectManager.get_effect_label(et_str)
		eff_parts.append("%s(×%.2f · %s)" % [et_lbl, float(eff.get("multiplier", 1.0)), DataManager.format_target_scope_korean(str(eff.get("target_scope", "SINGLE_FRONT")), true)])
	var scope_tag: String = " | 범위: %s" % primary_scope_lbl if not primary_scope_lbl.is_empty() else ""
	btn.tooltip_text = "%s [%s%s | MP %d | CD %d턴]\n%s\n효과 계수: %s" % [
		str(skill.get("name", "")),
		DataManager.get_skill_damage_type(skill),
		scope_tag,
		m_cost,
		int(skill.get("cooldown", 1)),
		str(skill.get("description", "")),
		", ".join(eff_parts) if not eff_parts.is_empty() else "-",
	]
	if cd > 0:
		btn.disabled = true
		btn.text = "%s %s (CD %d)" % [key_tag, skill["name"], cd]
		AssetManager.style_cta_button(btn, base_variant, 7)
	elif cur_mp < m_cost:
		btn.disabled = true
		btn.text = "%s %s (MP %d 부족)" % [key_tag, skill["name"], m_cost]
		AssetManager.style_cta_button(btn, "slate", 7)
	elif _skill_targeting_mode and _selected_skill_slot == slot_name:
		btn.disabled = false
		btn.text = "[취소/ESC] %s%s" % [skill["name"], mp_tag]
		AssetManager.style_cta_button(btn, "emerald", 7)
	else:
		btn.disabled = false
		btn.text = "%s %s%s" % [key_tag, skill["name"], mp_tag]
		AssetManager.style_cta_button(btn, base_variant, 7)


func _resolve_scope_cells(target_team: Team, scope: String, anchor_rank: int, anchor_row: int) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	match scope:
		"SELF":
			if not _active_unit.is_empty() and target_team == _active_unit["team"]:
				cells.append(Vector2i(int(_active_unit.get("rank", 0)), int(_active_unit.get("row", 0))))
		"ALL_ENEMIES", "AOE_LARGE", "ALL_ALLIES":
			for r in range(3):
				for w in range(3):
					cells.append(Vector2i(r, w))
		"ROW":
			for w in range(3):
				cells.append(Vector2i(clampi(anchor_rank, 0, 2), w))
		"COLUMN":
			for r in range(3):
				cells.append(Vector2i(r, clampi(anchor_row, 0, 2)))
		"CROSS", "AOE_SMALL":
			for r in range(3):
				for w in range(3):
					if absi(r - anchor_rank) + absi(w - anchor_row) <= 1:
						cells.append(Vector2i(r, w))
		"SQUARE_2X2":
			var br: int = clampi(anchor_rank, 0, 1)
			var bw: int = clampi(anchor_row, 0, 1)
			for r in range(br, br + 2):
				for w in range(bw, bw + 2):
					cells.append(Vector2i(r, w))
		_:
			cells.append(Vector2i(clampi(anchor_rank, 0, 2), clampi(anchor_row, 0, 2)))
	return cells


func _refresh_team_grid(team: Team, active_front_rank: int) -> void:
	var is_ally_turn: bool = (
		not _battle_over
		and not _is_wave_transitioning
		and not _is_busy
		and not _active_unit.is_empty()
		and _active_unit["team"] == Team.ALLY
	)
	var skill: Dictionary = {}
	if _skill_targeting_mode:
		skill = _get_active_unit_skill(_selected_skill_slot)
	elif not _hovered_skill_slot.is_empty():
		var hov_sk: Dictionary = _get_active_unit_skill(_hovered_skill_slot)
		var hov_meta: Dictionary = _get_skill_key_for_slot(_hovered_skill_slot)
		if not hov_sk.is_empty() and int(_active_unit.get(hov_meta["cd_key"], 0)) <= 0:
			skill = hov_sk
	var skill_scope: String = ""
	var skill_deals_damage: bool = false
	if not skill.is_empty() and not (skill.get("effects", []) as Array).is_empty():
		skill_scope = str(skill["effects"][0].get("target_scope", "SINGLE_FRONT"))
		skill_deals_damage = _skill_has_effect(skill, PackedStringArray(["DAMAGE"]))
	var pending_item: Dictionary = DataManager.get_item(_pending_item_id) if _item_targeting_mode else {}
	var item_scope: String = str(pending_item.get("target_scope", ""))
	var item_type: String = str(pending_item.get("item_type", ""))

	# 3x3 스킬 범위 미리보기 셀 집합 계산 (대상 지정 모드 진입 시 + 슬롯/버튼 호버 시)
	var preview_cells: Dictionary = {}
	if is_ally_turn and not skill.is_empty() and not _move_targeting_mode and not _item_targeting_mode:
		var preview_team: Team = Team.ALLY if _is_scope_ally(skill_scope) else Team.ENEMY
		if team == preview_team:
			var prim_effs: Array = skill.get("effects", [])
			var prim_custom_cells: Array = []
			if not prim_effs.is_empty() and DataManager.is_aoe_target_scope(skill_scope):
				prim_custom_cells = DataManager.normalize_custom_target_cells((prim_effs[0] as Dictionary).get("custom_target_cells", []))
			if not prim_custom_cells.is_empty():
				for c in prim_custom_cells:
					preview_cells[Vector2i(int(c[0]), int(c[1]))] = true
			elif _is_scope_auto_cast(skill_scope):
				for cell in _resolve_scope_cells(team, skill_scope, int(_active_unit.get("rank", 0)), int(_active_unit.get("row", 0))):
					preview_cells[cell] = true
			else:
				var anchor_cell := Vector2i(-1, -1)
				if _hovered_team == int(team) and _hovered_slot.x >= 0:
					var hov_unit: Dictionary = _get_unit_at(team, _hovered_slot.x as Rank, _hovered_slot.y)
					if not hov_unit.is_empty() and int(hov_unit["hp"]) > 0 and _is_valid_skill_click_target(hov_unit, skill_scope):
						anchor_cell = _hovered_slot
				if anchor_cell.x < 0:
					var default_unit: Dictionary = _pick_smart_target_for_skill(_active_unit, skill)
					if not default_unit.is_empty():
						anchor_cell = _slot_key(int(default_unit.get("rank", 0)) as Rank, int(default_unit.get("row", 0)))
				if anchor_cell.x >= 0:
					for cell in _resolve_scope_cells(team, skill_scope, anchor_cell.x, anchor_cell.y):
						preview_cells[cell] = true

	var ally_elem: String = "NONE"
	if not _active_unit.is_empty():
		var preview_sk_ctx: Dictionary = {}
		if not skill.is_empty():
			preview_sk_ctx = {"is_skill": true, "element": str(skill.get("element", ""))}
		ally_elem = str(CombatCalculator.resolve_attack_element_and_resonance(_active_unit, preview_sk_ctx).get("effective_element", "NONE"))

	for rank in [Rank.FRONT, Rank.MIDDLE, Rank.BACK]:
		for row in range(GRID_ROWS):
			var cell_key := _slot_key(rank, row)
			var view: Dictionary = _slot_views[team][cell_key]
			var btn: Button = view["button"]
			var bg: Panel = view["bg"]
			var hp_bg: ColorRect = view["hp_bg"]
			var hp_fill: ColorRect = view["hp_fill"]
			var mp_bg: ColorRect = view.get("mp_bg", null)
			var mp_fill: ColorRect = view.get("mp_fill", null)
			var atb_bg: ColorRect = view.get("atb_bg", null)
			var atb_fill: ColorRect = view.get("atb_fill", null)
			var elem_badge: PanelContainer = view.get("elem_badge", null)
			var elem_badge_lbl: Label = view.get("elem_badge_lbl", null)
			var aff_badge: PanelContainer = view.get("aff_badge", null)
			var aff_badge_lbl: Label = view.get("aff_badge_lbl", null)
			var is_preview_cell: bool = preview_cells.has(cell_key)

			var unit: Dictionary = _get_unit_at(team, rank, row)
			if unit.is_empty():
				var can_move_empty: bool = (is_ally_turn and _move_targeting_mode and team == Team.ALLY and _is_valid_ally_move_slot(rank, row))
				btn.icon = null
				btn.tooltip_text = ""
				hp_bg.visible = false
				if mp_bg != null:
					mp_bg.visible = false
				if atb_bg != null:
					atb_bg.visible = false
				if elem_badge != null:
					elem_badge.visible = false
				if aff_badge != null:
					aff_badge.visible = false
				if can_move_empty:
					btn.text = "[이동 가능]\n%s %d행" % [RANK_NAMES[int(rank)], row + 1]
					btn.disabled = false
					bg.add_theme_stylebox_override("panel", AssetManager.make_panel_style(Color(0.14, 0.36, 0.44, 0.9), Color(0.35, 0.92, 1.0, 1.0), 8, 2, 0))
				elif is_preview_cell:
					btn.text = "[범위내]"
					btn.disabled = true
					var prev_fill := Color(0.16, 0.46, 0.34, 0.55) if team == Team.ALLY else Color(0.65, 0.30, 0.12, 0.55)
					var prev_bord := Color(0.45, 0.98, 0.68, 0.90) if team == Team.ALLY else Color(1.0, 0.78, 0.25, 0.95)
					bg.add_theme_stylebox_override("panel", AssetManager.make_panel_style(prev_fill, prev_bord, 8, 2, 0))
				else:
					btn.text = "(빈 칸)"
					btn.disabled = true
					bg.add_theme_stylebox_override("panel", AssetManager.make_panel_style(COLOR_EMPTY_SLOT, Color(0.22, 0.25, 0.32, 0.7), 8, 1, 0))
				continue

			hp_bg.visible = true
			var is_alive: bool = int(unit["hp"]) > 0
			var is_active: bool = (not _active_unit.is_empty() and unit["id"] == _active_unit["id"])
			var eff_max_hp: int = roundi(StatusEffectManager.get_effective_stat(unit, "max_hp"))

			var hp_ratio: float = clampf(float(unit["hp"]) / float(eff_max_hp), 0.0, 1.0)
			hp_fill.anchor_right = hp_ratio
			var eff_max_mp: int = maxi(0, roundi(StatusEffectManager.get_effective_stat(unit, "max_mana")))
			var cur_mp: int = clampi(int(unit.get("mana", eff_max_mp)), 0, maxi(1, eff_max_mp))
			if mp_bg != null and mp_fill != null:
				mp_bg.visible = (team == Team.ALLY and is_alive and eff_max_mp > 0)
				if mp_bg.visible:
					mp_fill.anchor_right = clampf(float(cur_mp) / float(maxi(1, eff_max_mp)), 0.0, 1.0)

			if not is_alive:
				var is_revive_target: bool = (is_ally_turn and _item_targeting_mode and item_type == "REVIVE_ALLY" and team == Team.ALLY)
				if mp_bg != null:
					mp_bg.visible = false
				if atb_bg != null:
					atb_bg.visible = false
				if elem_badge != null:
					elem_badge.visible = false
				if aff_badge != null:
					aff_badge.visible = false
				btn.icon = null
				btn.tooltip_text = "%s [전투불능]" % str(unit.get("name", ""))
				if is_revive_target:
					btn.text = "%s\n[전투불능 → 소생 가능!]" % unit["name"]
					btn.disabled = false
					bg.add_theme_stylebox_override("panel", AssetManager.make_panel_style(Color(0.16, 0.44, 0.48, 0.95), Color(0.45, 0.98, 0.85, 1.0), 8, 3, 0))
				else:
					btn.text = "%s\n[전투불능]" % unit["name"]
					btn.disabled = true
					bg.add_theme_stylebox_override("panel", AssetManager.make_panel_style(COLOR_DEAD_UNIT, Color(0.25, 0.25, 0.28, 0.6), 8, 1, 0))
				continue

			var is_move_swap: bool = (is_ally_turn and _move_targeting_mode and team == Team.ALLY and _is_valid_ally_move_slot(rank, row))
			var is_item_ally: bool = is_ally_turn and _item_targeting_mode and item_scope == "SINGLE_ALLY" and item_type != "REVIVE_ALLY" and team == Team.ALLY
			var is_item_enemy: bool = is_ally_turn and _item_targeting_mode and item_scope == "SINGLE_ENEMY" and team == Team.ENEMY
			var is_skill_target: bool = (is_ally_turn and _skill_targeting_mode and _is_valid_skill_click_target(unit, skill_scope)) or is_item_ally or is_item_enemy
			var can_heal_ally: bool = is_ally_turn and not _skill_targeting_mode and not _item_targeting_mode and not _move_targeting_mode and _can_unit_heal(_active_unit)
			var is_healable_ally: bool = (
				team == Team.ALLY
				and (is_move_swap or is_skill_target or (can_heal_ally and int(unit["hp"]) < eff_max_hp))
			)
			var can_basic_hit: bool = (is_ally_turn and not _skill_targeting_mode and not _item_targeting_mode and is_enemy_unit_in_basic_attack_range(_active_unit, unit))
			var is_targetable_enemy: bool = (
				team == Team.ENEMY
				and is_ally_turn
				and not _move_targeting_mode
				and (can_basic_hit or is_skill_target)
			)

			var is_preview_hit: bool = is_preview_cell
			var state_tag: String = ""
			if is_active:
				state_tag = " [행동]"
			elif is_move_swap:
				state_tag = " [자리교대]"
			elif is_preview_hit:
				state_tag = " [범위내!]"
			elif is_skill_target:
				state_tag = " [스킬대상]"
			elif is_healable_ally:
				state_tag = " [회복]"
			elif is_targetable_enemy:
				state_tag = " [공격]"
			if team == Team.ENEMY and bool(unit.get("is_charging", false)):
				state_tag += " 🔥차지"

			# ATB 행동 게이지 미니 바 업데이트
			var g_ratio: float = 1.0 if is_active else clampf(float(unit.get("action_gauge", 0.0)) / ATB_THRESHOLD, 0.0, 1.0)
			if atb_bg != null and atb_fill != null:
				atb_bg.visible = true
				atb_fill.anchor_right = g_ratio
				atb_fill.color = Color(1.0, 0.92, 0.35, 1.0) if is_active else Color(0.95, 0.78, 0.28, 0.92)

			var unit_elem: String = str(unit.get("element", "FIRE"))
			var elem_col: Color = DataManager.get_element_color(unit_elem)
			var elem_badge_txt: String = DataManager.get_element_badge_text(unit_elem)

			# 적 카드 상단 속성 컬러 배지 표시
			if elem_badge != null and elem_badge_lbl != null:
				if team == Team.ENEMY:
					elem_badge.visible = true
					elem_badge_lbl.text = "[%s]" % elem_badge_txt
					elem_badge_lbl.modulate = elem_col.lightened(0.35)
					elem_badge.add_theme_stylebox_override(
						"panel",
						AssetManager.make_panel_style(elem_col.darkened(0.72), elem_col, 5, 1, 2)
					)
				else:
					elem_badge.visible = false

			# 상성 예고 배지 ([약점 1.5x!] / [반감 0.75x])
			var elem_adv_tag: String = ""
			var show_aff_badge: bool = false
			if is_ally_turn and team == Team.ENEMY:
				var show_affinity: bool = (
					(is_preview_hit and skill_deals_damage)
					or (is_skill_target and skill_deals_damage)
					or is_targetable_enemy
					or (_hovered_team == int(Team.ENEMY) and _hovered_slot == cell_key)
				)
				if show_affinity:
					var e_mult: float = DataManager.get_element_multiplier(ally_elem, unit_elem)
					if e_mult >= 1.45:
						elem_adv_tag = " [약점 1.5x!]"
						show_aff_badge = true
						if aff_badge != null and aff_badge_lbl != null:
							aff_badge.visible = true
							aff_badge_lbl.text = "약점 1.5x!"
							aff_badge_lbl.modulate = Color(1.0, 0.96, 0.55)
							aff_badge.add_theme_stylebox_override(
								"panel",
								AssetManager.make_panel_style(Color(0.14, 0.44, 0.22, 0.96), Color(0.50, 1.0, 0.56, 1.0), 5, 1, 2)
							)
					elif e_mult <= 0.80:
						elem_adv_tag = " [반감 0.75x]"
						show_aff_badge = true
						if aff_badge != null and aff_badge_lbl != null:
							aff_badge.visible = true
							aff_badge_lbl.text = "반감 0.75x"
							aff_badge_lbl.modulate = Color(0.95, 0.72, 0.72)
							aff_badge.add_theme_stylebox_override(
								"panel",
								AssetManager.make_panel_style(Color(0.32, 0.14, 0.16, 0.94), Color(0.82, 0.42, 0.44, 0.95), 5, 1, 2)
							)
			if aff_badge != null and not show_aff_badge:
				aff_badge.visible = false

			var elem_name: String = DataManager.get_element_name(unit_elem)
			var eff_ad: int = roundi(StatusEffectManager.get_effective_stat(unit, "ad"))
			var eff_ap: int = roundi(StatusEffectManager.get_effective_stat(unit, "ap"))
			var eff_spd: int = roundi(_get_unit_atb_speed(unit))
			var shield_val: int = StatusEffectManager.get_total_shield(unit)
			var shield_str: String = " (+%d)" % shield_val if shield_val > 0 else ""
			var badges: String = StatusEffectManager.get_active_effect_badges(unit)

			var atk_str: String = "HEAL %d · AP %d" % [_get_heal_amount(unit), eff_ap] if (str(unit.get("class_group", "")) == "의료" or str(unit.get("job_class", "")) == "힐러") else "AD %d · AP %d" % [eff_ad, eff_ap]
			var stat_line: String = "%s | SPD %d" % [atk_str, eff_spd]
			var mp_line: String = "  |  MP %d/%d" % [cur_mp, eff_max_mp] if (team == Team.ALLY and eff_max_mp > 0) else ""
			var weak_line: String = ""
			if team == Team.ENEMY:
				var wr_info: Dictionary = DataManager.get_element_weaknesses_and_resistances(unit_elem)
				var w_list: Array = wr_info.get("weak_to", [])
				if not w_list.is_empty():
					var w_tags: PackedStringArray = []
					for wk in w_list.slice(0, mini(2, w_list.size())):
						w_tags.append(DataManager.get_element_badge_text(str(wk)))
					weak_line = "\n약점: %s" % "·".join(w_tags)
			var status_line: String = "\n" + badges if not badges.is_empty() else ""

			if team == Team.ENEMY:
				var tier_prefix: String = ""
				if DataManager.is_true_boss(unit):
					tier_prefix = "🔥[2P] " if bool(unit.get("is_enraged", false)) else "🔥[BOSS] "
				elif DataManager.is_miniboss(unit):
					tier_prefix = "◆[수호자] "
				var intent_line: String = ""
				if DataManager.is_boss_or_miniboss(unit) or bool(unit.get("is_charging", false)):
					var pred_e: Dictionary = _predict_enemy_action(unit)
					var comp_s: String = str(pred_e.get("compact", ""))
					if comp_s.is_empty():
						var pk_e: String = str(pred_e.get("kind", ""))
						if pk_e == "SKILL":
							comp_s = "🎯스킬예고"
						elif pk_e == "STUNNED":
							comp_s = "💫기절"
						else:
							comp_s = "⚔공격예고"
					intent_line = "\n" + comp_s
				btn.text = "%s%s%s\nHP %d/%d%s | SPD %d%s%s%s" % [
					tier_prefix,
					unit["name"],
					state_tag,
					unit["hp"],
					eff_max_hp,
					shield_str,
					eff_spd,
					weak_line,
					intent_line,
					status_line,
				]
			else:
				btn.text = "%s[%s]%s\nHP %d/%d%s%s\n%s%s" % [
					unit["name"],
					elem_badge_txt,
					state_tag,
					unit["hp"],
					eff_max_hp,
					shield_str,
					mp_line,
					stat_line,
					status_line,
				]

			btn.tooltip_text = _build_unit_hover_tooltip(unit, team, skill)
			if team == Team.ALLY:
				btn.icon = AssetManager.get_hero_sprite(unit)
				btn.self_modulate = Color.WHITE
				btn.disabled = not is_healable_ally
				if is_preview_hit:
					bg.add_theme_stylebox_override("panel", AssetManager.make_panel_style(Color(0.18, 0.56, 0.42, 0.95), Color(0.45, 0.98, 0.72, 1.0), 8, 3, 0))
				elif is_active:
					bg.add_theme_stylebox_override("panel", AssetManager.make_panel_style(COLOR_ACTIVE_TURN.darkened(0.35), Color(1.0, 0.86, 0.30, 1.0), 8, 2, 0))
				elif is_move_swap:
					bg.add_theme_stylebox_override("panel", AssetManager.make_panel_style(Color(0.14, 0.36, 0.44, 0.9), Color(0.35, 0.92, 1.0, 1.0), 8, 2, 0))
				elif is_healable_ally:
					bg.add_theme_stylebox_override("panel", AssetManager.make_panel_style(COLOR_ALLY_HEALABLE.darkened(0.25), Color(0.35, 0.95, 0.65, 1.0), 8, 2, 0))
				else:
					var r_col: Color = DataManager.get_rarity_color(DataManager.normalize_rarity(unit.get("rarity", "N")))
					bg.add_theme_stylebox_override("panel", AssetManager.make_panel_style(COLOR_ALLY_NORMAL.darkened(0.2), r_col, 8, 1, 0))
			else:
				btn.icon = AssetManager.get_enemy_sprite(str(unit.get("enemy_id", "")), str(unit.get("enemy_type", "NORMAL")), str(unit.get("sprite_path", "")))
				if bool(unit.get("palette_swapped", false)) and not str(unit.get("tint_color", "")).is_empty():
					btn.self_modulate = Color.from_string(str(unit["tint_color"]), Color.WHITE).lightened(0.25)
				else:
					btn.self_modulate = Color.WHITE
				btn.disabled = not is_targetable_enemy
				# 적 카드 테두리는 속성 고유 컬러로 통일 (진짜 보스 BOSS는 전용 크림슨·골드 광채 프레임)
				var is_true_boss_card: bool = DataManager.is_true_boss(unit)
				var is_enraged_card: bool = is_true_boss_card and bool(unit.get("is_enraged", false))
				if is_preview_hit:
					bg.add_theme_stylebox_override("panel", AssetManager.make_panel_style(Color(0.82, 0.34, 0.14, 0.95), Color(1.0, 0.92, 0.35, 1.0), 8, 3, 0))
				elif is_active:
					bg.add_theme_stylebox_override("panel", AssetManager.make_panel_style(COLOR_ACTIVE_TURN.darkened(0.35), Color(1.0, 0.86, 0.30, 1.0), 8, 3, 0))
				elif is_skill_target:
					bg.add_theme_stylebox_override("panel", AssetManager.make_panel_style(COLOR_ENEMY_SKILL_TARGET.darkened(0.25), Color(1.0, 0.82, 0.30, 1.0) if is_true_boss_card else elem_col.lightened(0.22), 8, 3, 0))
				elif is_enraged_card:
					bg.add_theme_stylebox_override("panel", AssetManager.make_panel_style(Color(0.46, 0.08, 0.10, 0.98), Color(1.0, 0.32, 0.22, 1.0), 8, 3, 0))
				elif is_true_boss_card:
					bg.add_theme_stylebox_override("panel", AssetManager.make_panel_style(Color(0.34, 0.10, 0.16, 0.96), AssetManager.COL_BORDER_GOLD, 8, 3, 0))
				elif is_targetable_enemy:
					bg.add_theme_stylebox_override("panel", AssetManager.make_panel_style(COLOR_ENEMY_TARGETABLE.darkened(0.25), elem_col.lightened(0.18), 8, 2, 0))
				elif int(rank) == active_front_rank:
					bg.add_theme_stylebox_override("panel", AssetManager.make_panel_style(COLOR_ENEMY_NORMAL.darkened(0.2), elem_col, 8, 2, 0))
				else:
					bg.add_theme_stylebox_override("panel", AssetManager.make_panel_style(COLOR_ENEMY_BLOCKED, elem_col.darkened(0.25), 8, 1, 0))


func _set_log(message: String) -> void:
	combat_log_label.text = message


# ==========================================
# 전투 중 포션·소비 아이템 사용
# ==========================================
func _on_item_action_pressed() -> void:
	if _battle_over or _is_wave_transitioning or _is_busy or _active_unit.is_empty() or _active_unit["team"] != Team.ALLY:
		return
	if _item_targeting_mode:
		_item_targeting_mode = false
		_pending_item_id = ""
		_set_log("아이템 사용을 취소했습니다.")
		_refresh_ui()
		return

	_skill_targeting_mode = false
	GlobalData.clear_children(combat_items_vbox)

	var owned: Array[Dictionary] = []
	for it in GlobalData.get_owned_items(true, false):
		var itype: String = str(it.get("item_type", ""))
		if not (itype in ["REPAIR_WALL", "OVERDRIVE_TOWERS"]):
			owned.append(it)
	if owned.is_empty():
		var empty_lbl := Label.new()
		empty_lbl.text = "전투 중 사용할 수 있는 아이템이 없습니다."
		combat_items_vbox.add_child(empty_lbl)
	else:
		for it in owned:
			var iid: String = str(it.get("id", ""))
			var it_copy: Dictionary = it
			var r_col: Color = DataManager.get_rarity_color(DataManager.normalize_rarity(it.get("rarity", "N")))
			var card := PanelContainer.new()
			card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			card.add_theme_stylebox_override("panel", AssetManager.make_panel_style(Color(0.11, 0.13, 0.19, 0.96), r_col.darkened(0.25), 8, 1, 8))
			var row := HBoxContainer.new()
			row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			row.mouse_filter = Control.MOUSE_FILTER_IGNORE
			row.add_theme_constant_override("separation", 8)
			card.add_child(row)
			var lbl := Label.new()
			lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
			lbl.add_theme_font_size_override("font_size", 13)
			lbl.text = "[%s] %s  |  보유 %d개  |  범위: %s" % [
				str(it.get("rarity", "N")),
				str(it.get("name", iid)),
				int(it.get("count", 0)),
				DataManager.format_target_scope_korean(str(it.get("target_scope", "SINGLE_ALLY"))),
			]
			row.add_child(lbl)
			var inspect_cb := func() -> void: GlobalData.show_item_detail_popup(it_copy, false)
			GlobalData.bind_inspect_interaction(card, inspect_cb)
			row.add_child(GlobalData.create_inspect_icon_button(inspect_cb))
			var btn := Button.new()
			btn.custom_minimum_size = Vector2(96, 36)
			btn.text = "사용"
			AssetManager.style_cta_button(btn, "emerald", 6)
			btn.pressed.connect(_on_combat_item_chosen.bind(iid))
			row.add_child(btn)
			combat_items_vbox.add_child(card)

	item_overlay.visible = true


func _close_item_overlay() -> void:
	item_overlay.visible = false


func _on_combat_item_chosen(item_id: String) -> void:
	item_overlay.visible = false
	var item: Dictionary = DataManager.get_item(item_id)
	if item.is_empty():
		return
	var itype: String = str(item.get("item_type", "HEAL_HP"))
	if itype == "REVIVE_ALLY":
		var has_fallen: bool = false
		for u in _units:
			if u["team"] == Team.ALLY and int(u.get("hp", 0)) <= 0:
				has_fallen = true
				break
		if not has_fallen:
			_set_log("소생시킬 전투 불능(HP 0) 아군이 없습니다.")
			_refresh_ui()
			return
	var scope: String = str(item.get("target_scope", "SINGLE_ALLY"))
	if scope == "ALL_ALLIES" or scope == "ALL_ENEMIES":
		_execute_combat_item(_active_unit, item, {})
		_advance_turn()
	else:
		_item_targeting_mode = true
		_pending_item_id = item_id
		_skill_targeting_mode = false
		_set_log("[아이템: %s] 사용할 대상을 클릭하세요." % str(item.get("name", "")))
		_refresh_ui()


func _execute_combat_item(caster: Dictionary, item: Dictionary, target: Dictionary) -> void:
	var iid: String = str(item.get("id", ""))
	if not GlobalData.consume_item(iid, 1):
		_set_log("보유 수량이 부족해 [%s]을(를) 사용할 수 없습니다." % str(item.get("name", "")))
		return
	_item_targeting_mode = false
	_pending_item_id = ""

	var itype: String = str(item.get("item_type", "HEAL_HP"))
	var pwr: float = float(item.get("power", 30.0))
	var dur: float = float(maxi(1, int(item.get("duration", 3))))
	var iname: String = str(item.get("name", iid))

	match itype:
		"REVIVE_ALLY":
			if not target.is_empty() and int(target.get("hp", 0)) <= 0:
				var eff_max_hp: int = maxi(1, roundi(StatusEffectManager.get_effective_stat(target, "max_hp")))
				var rev_hp: int = clampi(maxi(1, roundi(float(eff_max_hp) * pwr)), 1, eff_max_hp)
				target["hp"] = rev_hp
				var rev_mp: int = roundi(StatusEffectManager.get_effective_stat(target, "max_mana") * pwr)
				target["mana"] = maxi(int(target.get("mana", 0)), rev_mp)
				StatusEffectManager.clear_debuffs(target)
				var h_uid: int = int(target.get("hero_uid", -1))
				if h_uid > 0:
					GlobalData.set_hero_critically_injured(h_uid, false, false)
					GlobalData.set_hero_hp(h_uid, rev_hp)
				var t_id: int = int(target.get("id", -1))
				var in_q: bool = false
				for q in _turn_queue:
					if int(q.get("id", -2)) == t_id:
						in_q = true
						break
				if not in_q:
					_turn_queue.append(target)
				_spawn_unit_floating_text(target, "★ 소생! +%d HP" % rev_hp, "HEAL")
				if caster["team"] == Team.ALLY and rev_hp > 0:
					_record_combat_stat(caster, "healing_done", rev_hp)
				_set_log("[아이템: %s] %s이(가) HP %d로 소생하며 중상이 해제되었습니다!" % [iname, target["name"], rev_hp])
		"HEAL_HP":
			if not target.is_empty():
				var healed: int = heal_unit(target, int(round(pwr)))
				if caster["team"] == Team.ALLY and healed > 0:
					_record_combat_stat(caster, "healing_done", healed)
				var cleansed: int = 0
				if str(item.get("rarity", "N")) != "N":
					cleansed = StatusEffectManager.clear_debuffs(target)
				var c_note: String = " + 정화(%d)" % cleansed if cleansed > 0 else ""
				_set_log("[아이템: %s] %s 체력 +%d 회복%s!" % [iname, target["name"], healed, c_note])
		"HEAL_ALL_HP":
			var allies: Array[Dictionary] = _get_living_units(Team.ALLY)
			for a in allies:
				var ha: int = heal_unit(a, int(round(pwr)))
				if caster["team"] == Team.ALLY and ha > 0:
					_record_combat_stat(caster, "healing_done", ha)
			_set_log("[아이템: %s] 아군 전원 체력 +%d 회복!" % [iname, int(round(pwr))])
		"RESTORE_MANA":
			if not target.is_empty():
				var gained_mp: int = _gain_unit_mana(target, int(round(pwr)), true)
				_set_log("[아이템: %s] %s 마나 +%d 회복!" % [iname, target["name"], gained_mp])
		"RESTORE_ALL_MANA":
			for a in _get_living_units(Team.ALLY):
				_gain_unit_mana(a, int(round(pwr)), true)
			_set_log("[아이템: %s] 아군 전원 마나 +%d 회복!" % [iname, int(round(pwr))])
		"RESTORE_HP_MANA":
			if not target.is_empty():
				var h_gained: int = heal_unit(target, int(round(pwr)))
				if caster["team"] == Team.ALLY and h_gained > 0:
					_record_combat_stat(caster, "healing_done", h_gained)
				var m_gained: int = _gain_unit_mana(target, int(round(pwr * 0.7)), true)
				_set_log("[아이템: %s] %s 체력 +%d · 마나 +%d 회복!" % [iname, target["name"], h_gained, m_gained])
		"BUFF_MANA_REGEN":
			for a in _get_living_units(Team.ALLY):
				StatusEffectManager.apply_effect(a, "BUFF_MANA_REGEN", pwr, dur, caster)
				StatusEffectManager.apply_effect(a, "BUFF_AP", 0.15, dur, caster)
			_set_log("[아이템: %s] 아군 전원 %d턴간 MP재생 +%d 및 AP +15%%!" % [iname, int(dur), int(round(pwr))])
		"BUFF_ATK", "BUFF_DEF":
			for a in _get_living_units(Team.ALLY):
				StatusEffectManager.apply_effect(a, itype, pwr, dur, caster)
			_set_log("[아이템: %s] 아군 전원 %s +%.0f%% (%d턴)!" % [iname, StatusEffectManager.get_effect_label(itype), pwr * 100.0, int(dur)])
		"SHIELD_ALL":
			for a in _get_living_units(Team.ALLY):
				StatusEffectManager.clear_debuffs(a)
				var sh_amt: int = int(round(pwr))
				StatusEffectManager.add_flat_shield(a, sh_amt, dur, iname)
				_spawn_unit_floating_text(a, "보호막 +%d" % sh_amt, "SHIELD")
			_set_log("[아이템: %s] 아군 전원 상태이상 정화 및 보호막 +%d!" % [iname, int(round(pwr))])
		"CLEANSE":
			var total_cl: int = 0
			for a in _get_living_units(Team.ALLY):
				total_cl += StatusEffectManager.clear_debuffs(a)
				var hc: int = heal_unit(a, int(round(pwr)))
				if caster["team"] == Team.ALLY and hc > 0:
					_record_combat_stat(caster, "healing_done", hc)
			_set_log("[아이템: %s] 아군 상태이상 %d건 정화!" % [iname, total_cl])
		"DAMAGE_ENEMY":
			var targets: Array[Dictionary] = [target] if (str(item.get("target_scope", "")) == "SINGLE_ENEMY" and not target.is_empty()) else _get_living_units(Team.ENEMY)
			var dmg_amt: int = maxi(1, int(round(pwr)))
			var item_logs: PackedStringArray = ["[아이템: %s] 적 %d기에게 %d 고정 피해!" % [iname, targets.size(), dmg_amt]]
			for e in targets:
				var it_res: Dictionary = StatusEffectManager.apply_damage_with_shield(e, dmg_amt)
				if caster["team"] == Team.ALLY:
					_record_combat_stat(caster, "damage_dealt", dmg_amt)
					if int(e.get("hp", 0)) <= 0:
						caster["_battle_kills"] = int(caster.get("_battle_kills", 0)) + 1
						_record_combat_stat(caster, "kills", 1)
				_spawn_unit_damage_float(e, dmg_amt, false, 1.0, int(it_res["shield_absorbed"]))
				if int(e.get("hp", 0)) > 0:
					_check_boss_enrage_trigger(e, item_logs)
			_set_log("\n".join(item_logs))
		"STUN_ENEMIES":
			var targets: Array[Dictionary] = [target] if (str(item.get("target_scope", "")) == "SINGLE_ENEMY" and not target.is_empty()) else _get_living_units(Team.ENEMY)
			var dmg_amt: int = maxi(1, int(round(pwr)))
			var stun_logs: PackedStringArray = ["[아이템: %s] 적 %d기에게 %d 피해 + 감속/기절 함정 발동!" % [iname, targets.size(), dmg_amt]]
			for e in targets:
				var it_res: Dictionary = StatusEffectManager.apply_damage_with_shield(e, dmg_amt)
				if caster["team"] == Team.ALLY:
					_record_combat_stat(caster, "damage_dealt", dmg_amt)
					if int(e.get("hp", 0)) <= 0:
						caster["_battle_kills"] = int(caster.get("_battle_kills", 0)) + 1
						_record_combat_stat(caster, "kills", 1)
				StatusEffectManager.apply_effect(e, "SLOW", 0.35, dur, caster)
				if randf() < 0.65:
					var st_res: Dictionary = StatusEffectManager.apply_effect(e, "STUN", 1.0, 1.0, caster)
					if st_res.is_empty() and float(e.get("cc_resist", 0.0)) > 0.0:
						_spawn_unit_floating_text(e, "🛡 CC 내성 저항!", "SHIELD", -16.0)
						stun_logs.append("→ 🛡 [보스 CC 내성] %s이(가) 기절 함정을 저항했습니다!" % e["name"])
					elif not st_res.is_empty():
						_try_break_enemy_charge(e, stun_logs)
				_spawn_unit_damage_float(e, dmg_amt, false, 1.0, int(it_res["shield_absorbed"]))
				if int(e.get("hp", 0)) > 0:
					_check_boss_enrage_trigger(e, stun_logs)
			_set_log("\n".join(stun_logs))


# ==========================================
# 전투 승리 알림창 & 전투 후 정비 오버레이
# ==========================================
func _show_defeat_retreat_popup(wipe_info: Dictionary) -> void:
	victory_title_label.text = "⚠ 전투 패배 · 긴급 퇴각"
	var trauma_parts: PackedStringArray = []
	for tr in wipe_info.get("traumas", []):
		trauma_parts.append("%s→[%s]" % [str(tr.get("hero_name", "")), str(tr.get("temp_name", ""))])
	var trauma_line: String = "\n• 신규 후유증: %s" % ", ".join(trauma_parts) if not trauma_parts.is_empty() else ""
	victory_summary_label.text = (
		"출정 파티가 전멸하여 영지 구조대가 마을로 긴급 호송했습니다.\n\n"
		+ "[긴급 퇴각 손실]\n"
		+ "• 던전 전리품 상실 & 골드 -%d, 자재 -%d (보유량의 20%%)\n"
		+ "• 시민 사기 -%d 하락\n"
		+ "• 출정 파티원 전원: HP 1 (중상) · 피로도 90 상태 복귀%s\n\n"
		+ "정산 페이즈로 이동해 영웅을 회복하고 재정비하세요."
	) % [
		int(wipe_info.get("gold_loss", 0)),
		int(wipe_info.get("materials_loss", 0)),
		int(wipe_info.get("morale_loss", 8)),
		trauma_line,
	]
	victory_direct_return_button.text = "마을(정산)로 강제 송환"
	victory_prep_button.visible = false
	victory_report_button.visible = not _last_combat_report_stats.is_empty()
	victory_overlay.visible = true


func _show_victory_popup(reward: Dictionary) -> void:
	var is_miniboss_win: bool = _is_boss_battle and _encounter_type.strip_edges().to_upper() == "MINIBOSS"
	if _is_multi_wave:
		victory_title_label.text = "★ 연속전투 완전 제압! (%d / %d 웨이브)" % [_cleared_waves_count, _waves.size()]
	else:
		victory_title_label.text = "★ 중간보스(수호자) 격파!" if is_miniboss_win else ("★ 보스전 승리!" if _is_boss_battle else ("★ 정예 전투 승리!" if _is_elite_battle else "★ 전투 승리!"))
	var party_lines: PackedStringArray = []
	for h in GlobalData.get_active_party_heroes():
		var m_hp: int = maxi(1, roundi(GlobalData.get_effective_stat(h, "max_hp")))
		party_lines.append("%s: HP %d/%d (피로 %d%%)" % [
			str(h.get("name", "영웅")),
			int(h.get("hp", 0)),
			m_hp,
			int(h.get("fatigue", 0)),
		])
	var party_text: String = "\n".join(party_lines) if not party_lines.is_empty() else "생존 아군 없음"
	var exp_gain: int = int(reward.get("exp_gained", 0))
	var exp_lines: PackedStringArray = []
	for rep in reward.get("exp_reports", []):
		if bool(rep.get("leveled_up", false)):
			exp_lines.append("★ [%s] 레벨업! Lv.%d → Lv.%d (EXP %d/%d)" % [
				str(rep["hero_name"]),
				int(rep["prev_level"]),
				int(rep["new_level"]),
				int(rep["exp"]),
				int(rep["max_exp"]),
			])
	var exp_block: String = ("\n" + "\n".join(exp_lines)) if not exp_lines.is_empty() else ""
	var fine_gain: int = int(reward.get("fine_food", 0))
	var fine_txt: String = (", 고급 식량 +%d" % fine_gain) if fine_gain > 0 else ""
	var wave_win_hdr: String = ("모든 웨이브(%d/%d)를 돌파해 완전 승리했습니다!\n" % [_cleared_waves_count, _waves.size()]) if _is_multi_wave else "전투에서 승리했습니다!\n"
	victory_summary_label.text = (
		wave_win_hdr
		+ "전리품 획득: 골드 +%d, 자재 +%d%s, 생존 영웅 EXP +%d (직군별 피로도 누적)%s\n\n"
		+ "[출정 파티 현재 상태]\n%s\n\n"
		+ "전투 후 포션으로 정비한 뒤 돌아갈지, 바로 복귀할지 선택하세요."
	) % [int(reward.get("gold", 0)), int(reward.get("materials", 0)), fine_txt, exp_gain, exp_block, party_text]
	victory_direct_return_button.text = "바로 던전으로 돌아가기" if embedded_in_map else "바로 다음으로 진행"
	victory_prep_button.visible = embedded_in_map
	victory_report_button.visible = not _last_combat_report_stats.is_empty()
	_prep_mode = "POST_BATTLE"
	post_prep_done_button.text = "정비 완료 · 던전으로 복귀" if embedded_in_map else "정비 완료 · 다음 진행"
	victory_overlay.visible = true


func _ensure_post_prep_tabs() -> void:
	if _prep_tabs_hbox != null or post_prep_hero_hbox == null:
		return
	var parent_vbox: Node = post_prep_hero_hbox.get_parent()
	if not (parent_vbox is VBoxContainer):
		return
	_prep_tabs_hbox = HBoxContainer.new()
	_prep_tabs_hbox.name = "PostPrepTacticalTabsHBox"
	_prep_tabs_hbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_prep_tabs_hbox.add_theme_constant_override("separation", 8)
	_prep_tab_buttons.clear()
	for pair in [["ITEMS", "🧪 포션 · 소모품"], ["FORMATION", "⚔ 3×3 진형 배치"], ["EQUIP", "🛡 장비 교체"]]:
		var mk: String = str(pair[0])
		var b := Button.new()
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size = Vector2(0, 34)
		b.add_theme_font_size_override("font_size", 12)
		b.text = str(pair[1])
		b.pressed.connect(func() -> void:
			_prep_tab_mode = mk
			GlobalData.reset_tactical_formation_selection()
			if SoundManager != null:
				SoundManager.play_sfx("ui_click")
			_refresh_post_prep_overlay()
		)
		_prep_tabs_hbox.add_child(b)
		_prep_tab_buttons[mk] = b
	parent_vbox.add_child(_prep_tabs_hbox)
	parent_vbox.move_child(_prep_tabs_hbox, post_prep_hero_hbox.get_index())


func _open_post_prep_overlay() -> void:
	_prep_mode = "POST_BATTLE"
	_prep_tab_mode = "ITEMS"
	GlobalData.reset_tactical_formation_selection()
	post_prep_title_label.text = "전투 후 정비 · 포션 / 3×3 진형 / 장비 교체"
	post_prep_done_button.text = "정비 완료 · 던전으로 복귀" if embedded_in_map else "정비 완료 · 다음 진행"
	victory_overlay.visible = false
	post_prep_status_label.text = ""
	post_prep_overlay.visible = true
	_refresh_post_prep_overlay()


func _on_post_prep_done_pressed() -> void:
	if _prep_mode == "INTERMISSION":
		_sync_global_hp_to_ally_units()
		_refresh_ui()
		post_prep_overlay.visible = false
		_open_wave_intermission_overlay()
		return
	_on_finish_phase_pressed()


func _refresh_post_prep_overlay() -> void:
	_ensure_post_prep_tabs()
	for mk in _prep_tab_buttons:
		AssetManager.style_cta_button(_prep_tab_buttons[mk], "gold" if mk == _prep_tab_mode else "slate", 6)

	GlobalData.clear_children(post_prep_hero_hbox)
	GlobalData.clear_children(post_prep_items_vbox)

	var party: Array[Dictionary] = GlobalData.get_active_party_heroes()
	var prep_in_party: bool = false
	for ph in party:
		if int(ph.get("uid", -1)) == _prep_target_hero_uid:
			prep_in_party = true
			break
	if not prep_in_party:
		_prep_target_hero_uid = int(party[0].get("uid", -1)) if not party.is_empty() else -1

	post_prep_hero_hbox.visible = (_prep_tab_mode != "FORMATION")
	for h in party:
		var uid: int = int(h.get("uid", -1))
		var max_hp: int = maxi(1, roundi(GlobalData.get_effective_stat(h, "max_hp")))
		var max_mp: int = maxi(0, roundi(GlobalData.get_effective_stat(h, "max_mana")))
		var b := Button.new()
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size = Vector2(0, 50)
		b.add_theme_font_size_override("font_size", 11)
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		var sel: bool = (uid == _prep_target_hero_uid)
		var h_hp: int = int(h.get("hp", 0))
		var h_mp: int = clampi(int(h.get("mana", max_mp)), 0, maxi(1, max_mp))
		var status_tag: String = " [중상]" if GlobalData.is_hero_critically_injured(h) else (" [전투불능]" if h_hp <= 0 else "")
		var mp_part: String = " · MP %d/%d" % [h_mp, max_mp] if max_mp > 0 else ""
		b.text = "%s%s%s\nHP %d/%d%s | 피로 %d%%" % ["▶ " if sel else "", str(h.get("name", "영웅")), status_tag, h_hp, max_hp, mp_part, int(h.get("fatigue", 0))]
		b.modulate = Color(0.55, 0.92, 1.0) if sel else (Color(1.0, 0.45, 0.45) if h_hp <= 0 else Color.WHITE)
		b.pressed.connect(_on_prep_hero_selected.bind(uid))
		post_prep_hero_hbox.add_child(b)

	if _prep_tab_mode == "FORMATION":
		GlobalData.populate_tactical_formation_grid(post_prep_items_vbox, _refresh_post_prep_overlay, post_prep_status_label)
		return
	if _prep_tab_mode == "EQUIP":
		GlobalData.populate_tactical_equipment_panel(post_prep_items_vbox, _prep_target_hero_uid, _refresh_post_prep_overlay, post_prep_status_label)
		return

	var owned: Array[Dictionary] = []
	var seen_ids: Dictionary = {}
	for it in GlobalData.get_owned_items(false, true):
		var iid_k: String = str(it.get("id", ""))
		if not seen_ids.has(iid_k):
			seen_ids[iid_k] = true
			owned.append(it)
	# 현장 정비에서는 보유 중인 마나/복합 포션도 가방에서 바로 사용 가능하도록 포함
	if _prep_mode == "INTERMISSION":
		for it_c in GlobalData.get_owned_items(true, false):
			var it_t: String = str(it_c.get("item_type", ""))
			var iid_c: String = str(it_c.get("id", ""))
			if it_t in ["HEAL_HP", "HEAL_ALL_HP", "RESTORE_MANA", "RESTORE_ALL_MANA", "RESTORE_HP_MANA", "REVIVE_ALLY", "RECOVER_FATIGUE"] and not seen_ids.has(iid_c):
				seen_ids[iid_c] = true
				owned.append(it_c)
	if owned.is_empty():
		var empty_lbl := Label.new()
		empty_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		empty_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		empty_lbl.text = "정비에 사용할 수 있는 포션/소모품이 없습니다."
		post_prep_items_vbox.add_child(empty_lbl)
		return

	for it in owned:
		var iid: String = str(it.get("id", ""))
		var it_copy: Dictionary = it
		var r_col: Color = DataManager.get_rarity_color(DataManager.normalize_rarity(it.get("rarity", "N")))
		var card := PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.add_theme_stylebox_override("panel", AssetManager.make_panel_style(Color(0.11, 0.13, 0.19, 0.96), r_col.darkened(0.25), 8, 1, 8))
		var row := HBoxContainer.new()
		row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_theme_constant_override("separation", 8)
		card.add_child(row)
		var lbl := Label.new()
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		lbl.add_theme_font_size_override("font_size", 13)
		lbl.text = "[%s] %s  |  보유 %d개  |  범위: %s" % [
			str(it.get("rarity", "N")),
			str(it.get("name", iid)),
			int(it.get("count", 0)),
			DataManager.format_target_scope_korean(str(it.get("target_scope", "SINGLE_ALLY"))),
		]
		row.add_child(lbl)
		var inspect_cb := func() -> void: GlobalData.show_item_detail_popup(it_copy, false)
		GlobalData.bind_inspect_interaction(card, inspect_cb)
		row.add_child(GlobalData.create_inspect_icon_button(inspect_cb))
		var use_btn := Button.new()
		use_btn.custom_minimum_size = Vector2(104, 36)
		use_btn.text = "사용"
		AssetManager.style_cta_button(use_btn, "emerald", 6)
		use_btn.pressed.connect(_on_prep_use_item_pressed.bind(iid))
		row.add_child(use_btn)
		post_prep_items_vbox.add_child(card)


func _on_prep_hero_selected(uid: int) -> void:
	_prep_target_hero_uid = uid
	_refresh_post_prep_overlay()


func _on_prep_use_item_pressed(item_id: String) -> void:
	var it: Dictionary = DataManager.get_item(item_id)
	if it.is_empty():
		return
	var itype: String = str(it.get("item_type", "HEAL_HP"))
	var pwr: float = float(it.get("power", 30.0))

	if itype == "REVIVE_ALLY":
		var hero: Dictionary = GlobalData.get_hero_by_uid(_prep_target_hero_uid)
		if hero.is_empty():
			return
		if int(hero.get("hp", 0)) > 0:
			post_prep_status_label.text = "%s은(는) 전투 불능(HP 0) 상태가 아닙니다." % str(hero.get("name", ""))
			post_prep_status_label.modulate = Color(1.0, 0.78, 0.35)
			return
		if not GlobalData.consume_item(item_id, 1):
			return
		var rev_hp: int = GlobalData.revive_hero(_prep_target_hero_uid, pwr, true)
		post_prep_status_label.text = "[%s] 사용! %s이(가) HP %d로 소생하며 중상이 해제되었습니다!" % [str(it.get("name", "")), str(hero.get("name", "")), rev_hp]
	elif itype == "HEAL_HP":
		var hero: Dictionary = GlobalData.get_hero_by_uid(_prep_target_hero_uid)
		if hero.is_empty():
			return
		if int(hero.get("hp", 0)) <= 0:
			post_prep_status_label.text = "%s은(는) 전투 불능(HP 0) 상태입니다. [구호의 성수]로 먼저 소생시키세요." % str(hero.get("name", ""))
			post_prep_status_label.modulate = Color(1.0, 0.55, 0.40)
			return
		var max_hp: int = roundi(GlobalData.get_effective_stat(hero, "max_hp"))
		if int(hero.get("hp", 0)) >= max_hp:
			post_prep_status_label.text = "%s은(는) 이미 최대 체력입니다." % str(hero.get("name", ""))
			post_prep_status_label.modulate = Color(1.0, 0.78, 0.35)
			return
		if not GlobalData.consume_item(item_id, 1):
			return
		var gained: int = GlobalData.heal_hero(_prep_target_hero_uid, int(round(pwr)))
		post_prep_status_label.text = "[%s] 사용! %s 체력 +%d 회복." % [str(it.get("name", "")), str(hero.get("name", "")), gained]
	elif itype == "HEAL_ALL_HP":
		if not GlobalData.consume_item(item_id, 1):
			return
		for h in GlobalData.get_active_party_heroes():
			if int(h.get("hp", 0)) > 0:
				GlobalData.heal_hero(int(h.get("uid", -1)), int(round(pwr)))
		post_prep_status_label.text = "[%s] 사용! 파티 전원 체력 +%d 회복." % [str(it.get("name", "")), int(round(pwr))]
	elif itype == "RESTORE_MANA":
		var hero_m: Dictionary = GlobalData.get_hero_by_uid(_prep_target_hero_uid)
		if hero_m.is_empty() or int(hero_m.get("hp", 0)) <= 0:
			post_prep_status_label.text = "전투 불능 영웅에게는 마나 포션을 사용할 수 없습니다."
			post_prep_status_label.modulate = Color(1.0, 0.55, 0.40)
			return
		var max_mp_m: int = maxi(0, roundi(GlobalData.get_effective_stat(hero_m, "max_mana")))
		var cur_mp_m: int = int(hero_m.get("mana", max_mp_m))
		if max_mp_m <= 0 or cur_mp_m >= max_mp_m:
			post_prep_status_label.text = "%s은(는) 이미 최대 마나입니다." % str(hero_m.get("name", ""))
			post_prep_status_label.modulate = Color(1.0, 0.78, 0.35)
			return
		if not GlobalData.consume_item(item_id, 1):
			return
		var new_mp_m: int = mini(max_mp_m, cur_mp_m + int(round(pwr)))
		GlobalData.set_hero_mana(_prep_target_hero_uid, new_mp_m)
		post_prep_status_label.text = "[%s] 사용! %s 마나 +%d 회복." % [str(it.get("name", "")), str(hero_m.get("name", "")), new_mp_m - cur_mp_m]
	elif itype == "RESTORE_ALL_MANA":
		if not GlobalData.consume_item(item_id, 1):
			return
		for h in GlobalData.get_active_party_heroes():
			if int(h.get("hp", 0)) > 0:
				var h_uid_m: int = int(h.get("uid", -1))
				var m_max: int = maxi(0, roundi(GlobalData.get_effective_stat(h, "max_mana")))
				if m_max > 0:
					GlobalData.set_hero_mana(h_uid_m, mini(m_max, int(h.get("mana", m_max)) + int(round(pwr))))
		post_prep_status_label.text = "[%s] 사용! 파티 전원 마나 +%d 회복." % [str(it.get("name", "")), int(round(pwr))]
	elif itype == "RESTORE_HP_MANA":
		var hero_hm: Dictionary = GlobalData.get_hero_by_uid(_prep_target_hero_uid)
		if hero_hm.is_empty() or int(hero_hm.get("hp", 0)) <= 0:
			post_prep_status_label.text = "전투 불능 영웅에게는 먼저 소생 아이템을 사용하세요."
			post_prep_status_label.modulate = Color(1.0, 0.55, 0.40)
			return
		if not GlobalData.consume_item(item_id, 1):
			return
		var g_hp: int = GlobalData.heal_hero(_prep_target_hero_uid, int(round(pwr)))
		var m_max_hm: int = maxi(0, roundi(GlobalData.get_effective_stat(hero_hm, "max_mana")))
		var cur_mp_hm: int = int(hero_hm.get("mana", m_max_hm))
		var new_mp_hm: int = mini(m_max_hm, cur_mp_hm + int(round(pwr * 0.7)))
		if m_max_hm > 0:
			GlobalData.set_hero_mana(_prep_target_hero_uid, new_mp_hm)
		post_prep_status_label.text = "[%s] 사용! %s 체력 +%d · 마나 +%d 회복." % [str(it.get("name", "")), str(hero_hm.get("name", "")), g_hp, maxi(0, new_mp_hm - cur_mp_hm)]
	elif itype == "RECOVER_FATIGUE":
		if not GlobalData.consume_item(item_id, 1):
			return
		var fres: Dictionary = GlobalData.apply_fatigue_potion_to_party(int(round(pwr)))
		var max_st: int = int(fres.get("max_streak", 1))
		var warn_s: String = ""
		if max_st == 2:
			warn_s = " ⚠ 연속 사용(2회): 회복 효율 75%!"
		elif max_st >= 3:
			var t_arr: PackedStringArray = fres.get("trauma_names", PackedStringArray())
			var t_s: String = (" · 후유증: " + ", ".join(t_arr)) if not t_arr.is_empty() else ""
			warn_s = " ⚠ 과용 반동(%d회 연속): 효율 50%% · HP -10%% 반동%s!" % [max_st, t_s]
		post_prep_status_label.text = "[%s] 사용! 파티 피로도 평균 -%d 감소.%s" % [str(it.get("name", "")), int(fres.get("avg_reduced", 0)), warn_s]
	if _prep_mode == "INTERMISSION":
		_sync_global_hp_to_ally_units()
	post_prep_status_label.modulate = Color(0.55, 0.95, 0.65)
	_refresh_post_prep_overlay()


# ==========================================
# 다중 웨이브 연속전투 — 중간 전술 선택 모달 & 웨이브 전환
# ==========================================
func _open_wave_intermission_overlay() -> void:
	if not is_instance_valid(self) or not _is_multi_wave:
		return
	_refresh_wave_intermission_overlay()
	wave_intermission_overlay.visible = true


func _refresh_wave_intermission_overlay() -> void:
	var total_w: int = maxi(1, _waves.size())
	var next_idx: int = _current_wave_index + 1
	var cleared_lbl: String = str(_waves[_current_wave_index].get("label", "%d웨이브" % (_current_wave_index + 1))) if _current_wave_index < _waves.size() else ""
	wave_intermission_title_label.text = "⚔ 웨이브 %d / %d 돌파! (%s)" % [_cleared_waves_count, total_w, cleared_lbl]

	if next_idx < _waves.size():
		var nw: Dictionary = _waves[next_idx]
		var nw_lbl: String = str(nw.get("label", "%d웨이브" % (next_idx + 1)))
		var nw_cnt: int = (nw.get("enemies", []) as Array).size()
		var nw_tag: String = "🔥 [보스 출현 경고!]" if bool(nw.get("is_boss", false)) else ("◆ [정예 부대]" if bool(nw.get("is_elite", false)) else "⚔ [후속 병력]")
		var cnt_note: String = " · 적 %d기 대기" % nw_cnt if nw_cnt > 0 else ""
		wave_intermission_next_label.text = "다음 웨이브 (%d / %d): %s %s%s" % [next_idx + 1, total_w, nw_tag, nw_lbl, cnt_note]
	else:
		wave_intermission_next_label.text = ""

	var acc_g: int = int(_accumulated_wave_loot.get("gold", 0))
	var acc_m: int = int(_accumulated_wave_loot.get("materials", 0))
	var acc_f: int = int(_accumulated_wave_loot.get("fine_food", 0))
	var acc_e: int = maxi(1, roundi(float(_accumulated_wave_loot.get("exp", 0)) * GlobalData.get_mode_exp_mult()))
	var ret_g: int = roundi(float(acc_g) * 0.6)
	var ret_m: int = roundi(float(acc_m) * 0.6)
	var ret_f: int = int(floor(float(acc_f) * 0.6))
	var fine_acc_s: String = (", 고급 식량 +%d" % acc_f) if acc_f > 0 else ""
	var fine_ret_s: String = (", 고급 식량 +%d" % ret_f) if ret_f > 0 else ""
	wave_intermission_loot_label.text = (
		"누적 전리품: 골드 +%d, 자재 +%d%s, 누적 EXP +%d\n"
		+ "(※ 지금 전술 철수 시 60%% 확보: 골드 +%d, 자재 +%d%s · 야영지 미클리어 유지)"
	) % [acc_g, acc_m, fine_acc_s, acc_e, ret_g, ret_m, fine_ret_s]

	GlobalData.clear_children(wave_intermission_party_vbox)
	for unit in _units:
		if int(unit.get("team", -1)) != int(Team.ALLY):
			continue
		var card := PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		var cur_hp: int = int(unit.get("hp", 0))
		var eff_max_hp: int = maxi(1, roundi(StatusEffectManager.get_effective_stat(unit, "max_hp")))
		var cur_mp: int = int(unit.get("mana", 0))
		var eff_max_mp: int = maxi(0, roundi(StatusEffectManager.get_effective_stat(unit, "max_mana")))
		var is_dead: bool = (cur_hp <= 0)
		var border_col: Color = Color(0.88, 0.30, 0.30, 0.95) if is_dead else Color(0.32, 0.66, 0.92, 0.85)
		var bg_col: Color = Color(0.20, 0.10, 0.12, 0.95) if is_dead else Color(0.10, 0.13, 0.20, 0.95)
		card.add_theme_stylebox_override("panel", AssetManager.make_panel_style(bg_col, border_col, 7, 1, 6))

		var hb := HBoxContainer.new()
		hb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		hb.add_theme_constant_override("separation", 10)
		card.add_child(hb)

		var name_lbl := Label.new()
		name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		name_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		name_lbl.add_theme_font_size_override("font_size", 13)
		var h_uid: int = int(unit.get("hero_uid", -1))
		var h_data: Dictionary = GlobalData.get_hero_by_uid(h_uid) if h_uid > 0 else {}
		var fat_val: int = int(h_data.get("fatigue", 0)) if not h_data.is_empty() else 0
		var state_s: String = " [전투불능/중상]" if is_dead else (" [지침]" if bool(unit.get("is_tired", false)) else "")
		var mp_s: String = "  |  MP %d/%d" % [cur_mp, eff_max_mp] if eff_max_mp > 0 else ""
		name_lbl.text = "%s (%s)%s  —  HP %d/%d%s  |  피로 %d%%" % [
			str(unit.get("name", "영웅")),
			str(RANK_NAMES.get(int(unit.get("rank", 0)), "전열")),
			state_s,
			cur_hp, eff_max_hp, mp_s, fat_val,
		]
		name_lbl.modulate = Color(1.0, 0.56, 0.56) if is_dead else Color(0.92, 0.96, 1.0)
		hb.add_child(name_lbl)
		wave_intermission_party_vbox.add_child(card)

	wave_next_button.text = "다음 웨이브 강행 (%d / %d)" % [next_idx + 1, total_w]
	wave_prep_button.text = "현장 정비 (가방 사용)"
	wave_retreat_button.text = "전술 철수 (전리품 60%% 확보)"


func _on_wave_next_pressed() -> void:
	if not is_instance_valid(self) or not _is_multi_wave or _battle_over or not _is_wave_transitioning:
		return
	if _current_wave_index + 1 >= _waves.size():
		return
	wave_intermission_overlay.visible = false
	post_prep_overlay.visible = false
	_wave_transition_seq += 1
	_auto_turn_seq += 1
	_current_wave_index += 1
	_sync_global_hp_to_ally_units()
	_remove_enemy_units()
	var next_wave: Dictionary = _waves[_current_wave_index]
	_apply_wave_metadata(next_wave)
	_spawn_wave_enemies(next_wave)
	_apply_environment_gimmick_effects(false)
	# 후속 웨이브에 기습/매복이 명시된 경우 해당 웨이브 오프닝 효과만 반영
	if _encounter_type == "AMBUSH_ALLY":
		for au in _get_living_units(Team.ALLY):
			au["action_gauge"] = float(au.get("action_gauge", 0.0)) + 35.0
			StatusEffectManager.apply_effect(au, "BUFF_SPEED_FLAT", 2.0, 1.0, au)
	elif _encounter_type == "AMBUSH_ENEMY":
		for eu in _get_living_units(Team.ENEMY):
			eu["action_gauge"] = float(eu.get("action_gauge", 0.0)) + 35.0
			StatusEffectManager.apply_effect(eu, "BUFF_SPEED_FLAT", 2.0, 1.0, eu)
			if _ranger_danger_sense_active:
				eu["ambush_dmg_reduced"] = true
	_sync_multi_wave_save_guard(true)
	_is_wave_transitioning = false
	_is_busy = false
	_is_ally_auto_pending = false
	_active_unit = {}
	_rebuild_turn_queue()
	_refresh_wave_badge()
	_refresh_boss_hud()
	var w_lbl: String = str(next_wave.get("label", "%d웨이브" % (_current_wave_index + 1)))
	if _has_living_true_boss():
		if SoundManager != null:
			SoundManager.play_sfx("boss_warn")
			SoundManager.trigger_camera_shake(self, 7.0, 0.22)
		_set_log("🔥 [웨이브 %d / %d · %s] 진짜 보스가 모습을 드러냈습니다! 상단 보스 게이지와 광폭화 임계치에 주의하세요!" % [_current_wave_index + 1, _waves.size(), w_lbl])
	else:
		if SoundManager != null:
			SoundManager.play_sfx("wave_start")
		_set_log("⚔ [웨이브 %d / %d · %s] 후속 적군이 진형을 갖추고 돌입했습니다!" % [_current_wave_index + 1, _waves.size(), w_lbl])
	_advance_turn()


func _on_wave_prep_pressed() -> void:
	if not is_instance_valid(self) or not _is_multi_wave or _battle_over or not _is_wave_transitioning:
		return
	_prep_mode = "INTERMISSION"
	wave_intermission_overlay.visible = false
	post_prep_title_label.text = "현장 정비 · 가방 소모품 사용 (웨이브 %d / %d 돌파)" % [_cleared_waves_count, _waves.size()]
	post_prep_done_button.text = "정비 완료 · 전술 선택으로 돌아가기"
	post_prep_status_label.text = ""
	post_prep_overlay.visible = true
	_refresh_post_prep_overlay()


func _on_wave_retreat_pressed() -> void:
	if not is_instance_valid(self) or not _is_multi_wave or _battle_over or not _is_wave_transitioning:
		return
	wave_intermission_overlay.visible = false
	post_prep_overlay.visible = false
	_auto_turn_seq += 1
	_wave_transition_seq += 1
	_is_wave_transitioning = false
	_is_busy = false
	_is_ally_auto_pending = false
	_battle_over = true
	_last_victory = false
	_battle_outcome = "RETREAT"
	_active_unit = {}
	_sync_ally_hp_to_global()
	GlobalData.apply_party_battle_fatigue()
	_sync_multi_wave_save_guard(false, true)
	_finalize_multi_wave_tactical_retreat(false)


func _finalize_multi_wave_tactical_retreat(from_mid_wave: bool) -> void:
	var svc_logs: PackedStringArray = _finalize_hero_service_and_traumas(false)
	var surviving_uids: Array[int] = _collect_surviving_ally_uids()
	var acc_g: int = int(_accumulated_wave_loot.get("gold", 0))
	var acc_m: int = int(_accumulated_wave_loot.get("materials", 0))
	var acc_f: int = int(_accumulated_wave_loot.get("fine_food", 0))
	var acc_e_raw: int = int(_accumulated_wave_loot.get("exp", 0))
	var ret_g: int = roundi(float(acc_g) * 0.6)
	var ret_m: int = roundi(float(acc_m) * 0.6)
	var ret_f: int = int(floor(float(acc_f) * 0.6))
	var ret_e_raw: int = roundi(float(acc_e_raw) * 0.6)
	var delta_payload: Dictionary = {}
	if ret_g > 0:
		delta_payload["gold"] = ret_g
	if ret_m > 0:
		delta_payload["materials"] = ret_m
	if ret_f > 0:
		delta_payload["fine_food"] = ret_f
	if not delta_payload.is_empty():
		GlobalData.apply_deltas(delta_payload)
	var exp_reports: Array[Dictionary] = []
	if ret_e_raw > 0:
		exp_reports = GlobalData.grant_party_exp(surviving_uids, ret_e_raw)
	var ret_exp_gained: int = roundi(float(ret_e_raw) * GlobalData.get_mode_exp_mult()) if ret_e_raw > 0 else 0
	var retreat_reward: Dictionary = {
		"gold": ret_g,
		"materials": ret_m,
		"fine_food": ret_f,
		"exp_gained": ret_exp_gained,
		"exp_reports": exp_reports,
		"retreat_ratio": 0.6,
	}
	var fine_s: String = (", 고급 식량 +%d" % ret_f) if ret_f > 0 else ""
	var mid_note: String = " (교전 중 후퇴 피로도 +6)" if from_mid_wave else ""
	var msg: String = "⚑ 전술 철수! 돌파한 %d/%d 웨이브 누적 전리품의 60%%를 확보했습니다 (골드 +%d, 자재 +%d%s, EXP +%d).%s 야영지는 미클리어 상태로 남습니다." % [
		_cleared_waves_count, _waves.size(), ret_g, ret_m, fine_s, ret_exp_gained, mid_note
	]
	if not svc_logs.is_empty():
		msg += "\n" + "\n".join(svc_logs)
	_set_log(msg)
	finish_phase_button.disabled = false
	finish_phase_button.text = "안전 지점으로 철수"
	_disable_combat_action_buttons()
	_prepare_combat_report("연속전투 전술 철수 리포트 (%d/%d 웨이브 돌파)" % [_cleared_waves_count, _waves.size()])
	_refresh_ui()
	_show_tactical_retreat_popup(retreat_reward, from_mid_wave)
	multi_wave_finished.emit("RETREAT", _cleared_waves_count, _waves.size(), retreat_reward)


func _show_tactical_retreat_popup(retreat_reward: Dictionary, from_mid_wave: bool) -> void:
	victory_title_label.text = "⚑ 전술 철수 완료 (웨이브 %d / %d 돌파)" % [_cleared_waves_count, _waves.size()]
	var party_lines: PackedStringArray = []
	for h in GlobalData.get_active_party_heroes():
		var m_hp: int = maxi(1, roundi(GlobalData.get_effective_stat(h, "max_hp")))
		party_lines.append("%s: HP %d/%d (피로 %d%%)" % [
			str(h.get("name", "영웅")),
			int(h.get("hp", 0)),
			m_hp,
			int(h.get("fatigue", 0)),
		])
	var party_text: String = "\n".join(party_lines) if not party_lines.is_empty() else "생존 아군 없음"
	var fine_gain: int = int(retreat_reward.get("fine_food", 0))
	var fine_txt: String = (", 고급 식량 +%d" % fine_gain) if fine_gain > 0 else ""
	var extra_fat: String = "\n• 교전 중 긴급 후퇴 피로도 +6 추가 적용" if from_mid_wave else ""
	victory_summary_label.text = (
		"돌파한 웨이브의 누적 전리품 중 60%%만 안전하게 회수하고 직전 안전 지점으로 후퇴합니다.\n"
		+ "• 확보 전리품 (60%%): 골드 +%d, 자재 +%d%s, 생존 영웅 EXP +%d\n"
		+ "• 거점/야영지 상태: 미클리어 (정비 후 재도전 가능)%s\n\n"
		+ "[출정 파티 현재 상태]\n%s"
	) % [
		int(retreat_reward.get("gold", 0)),
		int(retreat_reward.get("materials", 0)),
		fine_txt,
		int(retreat_reward.get("exp_gained", 0)),
		extra_fat,
		party_text,
	]
	victory_direct_return_button.text = "직전 안전 지점으로 철수"
	victory_prep_button.visible = false
	victory_report_button.visible = not _last_combat_report_stats.is_empty()
	victory_overlay.visible = true


# ==========================================
# 진짜 보스(BOSS) 상단 전용 HUD · 2페이즈 광폭화 연출 · 웨이브 배지
# ==========================================
func _refresh_wave_badge() -> void:
	if not is_instance_valid(wave_badge_panel) or not is_instance_valid(wave_badge_label):
		return
	if _is_multi_wave and not _waves.is_empty():
		wave_badge_panel.visible = true
		var cur_num: int = clampi(_current_wave_index + 1, 1, _waves.size())
		wave_badge_label.text = "[웨이브 %d / %d]" % [cur_num, _waves.size()]
		var cur_lbl: String = str(_waves[cur_num - 1].get("label", "%d웨이브" % cur_num))
		wave_badge_panel.tooltip_text = "연속전투 진행 중: %s (%d / %d)" % [cur_lbl, cur_num, _waves.size()]
		if is_instance_valid(title_label) and not _encounter_name.is_empty():
			title_label.text = "⚔ %s (연속전투)" % _encounter_name
	else:
		wave_badge_panel.visible = false
		if is_instance_valid(title_label):
			title_label.text = ("⚔ %s" % _encounter_name) if not _encounter_name.is_empty() else "3x3 던전 오펜스 전투 (OFFENSE)"


func _get_active_true_boss() -> Dictionary:
	var best_boss: Dictionary = {}
	var best_max_hp: int = -1
	for unit in _units:
		if int(unit.get("team", -1)) == int(Team.ENEMY) and int(unit.get("hp", 0)) > 0 and DataManager.is_true_boss(unit):
			var m_hp: int = roundi(StatusEffectManager.get_effective_stat(unit, "max_hp"))
			if m_hp > best_max_hp:
				best_max_hp = m_hp
				best_boss = unit
	return best_boss


func _has_living_true_boss() -> bool:
	return not _get_active_true_boss().is_empty()


func _refresh_boss_hud() -> void:
	if not is_instance_valid(boss_hud_panel):
		return
	var boss: Dictionary = _get_active_true_boss()
	if boss.is_empty():
		boss_hud_panel.visible = false
		return
	boss_hud_panel.visible = true
	var b_title: String = str(boss.get("boss_title", "")).strip_edges()
	var b_name: String = str(boss.get("name", "보스"))
	var full_name: String = ("🔥 «%s» %s" % [b_title, b_name]) if not b_title.is_empty() else ("🔥 %s" % b_name)
	boss_name_label.text = full_name

	var elem_id: String = str(boss.get("element", "DARK"))
	boss_elem_badge_label.text = "[%s]" % DataManager.get_element_badge_text(elem_id)
	boss_elem_badge_label.modulate = DataManager.get_element_color(elem_id).lightened(0.32)

	var cc_pct: int = roundi(clampf(float(boss.get("cc_resist", 0.0)), 0.0, 1.0) * 100.0)
	boss_cc_resist_label.text = "[🛡 CC내성 %d%%]" % cc_pct
	boss_cc_resist_label.visible = cc_pct > 0

	var is_enraged: bool = bool(boss.get("is_enraged", false))
	var enrage_ratio: float = clampf(float(boss.get("enrage_hp_ratio", 0.50)), 0.1, 0.9)
	boss_phase_badge_label.text = "🔥 2페이즈 광폭화!" if is_enraged else "1페이즈 (광폭 %d%%)" % roundi(enrage_ratio * 100.0)
	boss_phase_badge_label.modulate = Color(1.0, 0.30, 0.24) if is_enraged else Color(0.96, 0.84, 0.48)

	var eff_max_hp: int = maxi(1, roundi(StatusEffectManager.get_effective_stat(boss, "max_hp")))
	var cur_hp: int = clampi(int(boss.get("hp", 0)), 0, eff_max_hp)
	var hp_ratio: float = clampf(float(cur_hp) / float(eff_max_hp), 0.0, 1.0)
	boss_hp_fill.anchor_right = hp_ratio
	boss_hp_fill.color = Color(0.98, 0.22, 0.16, 1.0) if is_enraged else Color(0.84, 0.18, 0.26, 1.0)

	boss_enrage_tick.anchor_left = enrage_ratio
	boss_enrage_tick.anchor_right = enrage_ratio
	boss_enrage_tick.visible = not is_enraged

	var sh: int = StatusEffectManager.get_total_shield(boss)
	boss_shield_fill.anchor_right = clampf(float(sh) / float(eff_max_hp), 0.0, 1.0)
	var boss_pred: Dictionary = _predict_enemy_action(boss)
	var is_charging_boss: bool = bool(boss.get("is_charging", false))
	var intent_tag: String = "  |  %s" % str(boss_pred.get("summary", "")) if not str(boss_pred.get("summary", "")).is_empty() else ""
	var shield_tag: String = "  |  🛡 보호막 %d" % sh if sh > 0 else ""
	boss_hp_text_label.text = "HP %d / %d (%.0f%%)%s%s" % [cur_hp, eff_max_hp, hp_ratio * 100.0, shield_tag, intent_tag]

	var border_col: Color = Color(1.0, 0.50, 0.16, 1.0) if is_charging_boss else (Color(1.0, 0.30, 0.20, 1.0) if is_enraged else Color(0.96, 0.76, 0.34, 0.95))
	var bg_col: Color = Color(0.32, 0.10, 0.06, 0.98) if is_charging_boss else (Color(0.28, 0.06, 0.08, 0.98) if is_enraged else Color(0.18, 0.07, 0.10, 0.96))
	boss_hud_panel.add_theme_stylebox_override("panel", AssetManager.make_panel_style(bg_col, border_col, 8, 2, 0))


func _check_boss_enrage_trigger(unit: Dictionary, out_logs: PackedStringArray) -> bool:
	if unit.is_empty() or int(unit.get("team", -1)) != int(Team.ENEMY):
		return false
	if not DataManager.is_true_boss(unit):
		return false
	if int(unit.get("hp", 0)) <= 0 or bool(unit.get("is_enraged", false)):
		return false
	var eff_max_hp: float = maxf(1.0, StatusEffectManager.get_effective_stat(unit, "max_hp"))
	var hp_ratio: float = float(unit.get("hp", 0)) / eff_max_hp
	var enrage_ratio: float = clampf(float(unit.get("enrage_hp_ratio", 0.50)), 0.1, 0.9)
	if hp_ratio > enrage_ratio + 0.0001:
		return false

	unit["is_enraged"] = true
	var atk_m: float = clampf(float(unit.get("enrage_atk_mult", 1.35)), 1.0, 3.0)
	var spd_m: float = clampf(float(unit.get("enrage_spd_mult", 1.25)), 1.0, 2.5)
	StatusEffectManager.clear_debuffs(unit)
	StatusEffectManager.apply_effect(unit, "BUFF_ATK", maxf(0.05, atk_m - 1.0), 99.0, unit)
	StatusEffectManager.apply_effect(unit, "BUFF_SPEED", maxf(0.05, spd_m - 1.0), 99.0, unit)
	unit["action_gauge"] = minf(ATB_THRESHOLD, float(unit.get("action_gauge", 0.0)) + 35.0)
	_rebuild_turn_queue()

	var b_title: String = str(unit.get("boss_title", "")).strip_edges()
	var full_name: String = ("«%s» %s" % [b_title, str(unit.get("name", "보스"))]) if not b_title.is_empty() else str(unit.get("name", "보스"))
	_spawn_unit_floating_text(unit, "🔥 2페이즈 광폭화!", "CRIT", -26.0)
	if SoundManager != null:
		SoundManager.play_sfx("boss_warn")
		SoundManager.trigger_camera_shake(self, 10.0, 0.28)
	_show_boss_enrage_banner(
		"🔥 보스 2페이즈 광폭화!",
		"%s의 HP가 %d%% 이하로 떨어져 광폭화합니다! (공격력 ×%.2f · 속도 ×%.2f · 디버프 해제)" % [
			full_name, roundi(enrage_ratio * 100.0), atk_m, spd_m
		]
	)
	out_logs.append("🔥 [보스 2페이즈 광폭화!] %s이(가) 분노했습니다! (공격력 ×%.2f · 속도 ×%.2f · 디버프 해제 · 행동게이지 +35%%)" % [
		full_name, atk_m, spd_m
	])
	_refresh_boss_hud()
	return true


func _build_boss_alert_banner() -> void:
	if _boss_alert_panel != null and is_instance_valid(_boss_alert_panel):
		return
	_boss_alert_panel = PanelContainer.new()
	_boss_alert_panel.name = "BossEnrageAlertBanner"
	_boss_alert_panel.visible = false
	_boss_alert_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_boss_alert_panel.z_index = 65
	_boss_alert_panel.anchor_left = 0.5
	_boss_alert_panel.anchor_right = 0.5
	_boss_alert_panel.anchor_top = 0.0
	_boss_alert_panel.anchor_bottom = 0.0
	_boss_alert_panel.offset_left = -330.0
	_boss_alert_panel.offset_right = 330.0
	_boss_alert_panel.offset_top = 132.0
	_boss_alert_panel.offset_bottom = 204.0
	_boss_alert_panel.add_theme_stylebox_override(
		"panel",
		AssetManager.make_panel_style(Color(0.32, 0.05, 0.07, 0.96), Color(1.0, 0.78, 0.28, 1.0), 10, 2, 10)
	)
	var vb := VBoxContainer.new()
	vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_theme_constant_override("separation", 3)
	_boss_alert_panel.add_child(vb)

	_boss_alert_title_lbl = Label.new()
	_boss_alert_title_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_boss_alert_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_boss_alert_title_lbl.add_theme_font_size_override("font_size", 18)
	_boss_alert_title_lbl.modulate = Color(1.0, 0.88, 0.34)
	vb.add_child(_boss_alert_title_lbl)

	_boss_alert_body_lbl = Label.new()
	_boss_alert_body_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_boss_alert_body_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_boss_alert_body_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_boss_alert_body_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_boss_alert_body_lbl.add_theme_font_size_override("font_size", 13)
	_boss_alert_body_lbl.modulate = Color(1.0, 0.92, 0.88)
	vb.add_child(_boss_alert_body_lbl)
	add_child(_boss_alert_panel)


func _show_boss_enrage_banner(title: String, body: String) -> void:
	if _boss_alert_panel == null or not is_instance_valid(_boss_alert_panel):
		_build_boss_alert_banner()
	if not is_instance_valid(_boss_alert_panel):
		return
	_boss_alert_seq += 1
	var my_alert_seq: int = _boss_alert_seq
	var my_wave_seq: int = _wave_transition_seq
	_boss_alert_title_lbl.text = title
	_boss_alert_body_lbl.text = body
	_boss_alert_panel.visible = true
	await get_tree().create_timer(2.4).timeout
	if not is_instance_valid(self) or not is_instance_valid(_boss_alert_panel) or not is_inside_tree():
		return
	if my_alert_seq != _boss_alert_seq or my_wave_seq != _wave_transition_seq:
		return
	_boss_alert_panel.visible = false


func _build_ultimate_cutin_banner() -> void:
	if _ult_cutin_panel != null and is_instance_valid(_ult_cutin_panel):
		return
	_ult_cutin_panel = PanelContainer.new()
	_ult_cutin_panel.name = "UltimateCutInBanner"
	_ult_cutin_panel.visible = false
	_ult_cutin_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ult_cutin_panel.z_index = 70
	_ult_cutin_panel.anchor_left = 0.5
	_ult_cutin_panel.anchor_right = 0.5
	_ult_cutin_panel.anchor_top = 0.0
	_ult_cutin_panel.anchor_bottom = 0.0
	_ult_cutin_panel.offset_left = -310.0
	_ult_cutin_panel.offset_right = 310.0
	_ult_cutin_panel.offset_top = 86.0
	_ult_cutin_panel.offset_bottom = 152.0
	_ult_cutin_panel.add_theme_stylebox_override(
		"panel",
		AssetManager.make_panel_style(Color(0.14, 0.11, 0.04, 0.96), Color(1.0, 0.84, 0.30, 1.0), 10, 2, 8)
	)
	var vb := VBoxContainer.new()
	vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_theme_constant_override("separation", 2)
	_ult_cutin_panel.add_child(vb)

	_ult_cutin_title_lbl = Label.new()
	_ult_cutin_title_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ult_cutin_title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_ult_cutin_title_lbl.add_theme_font_size_override("font_size", 19)
	_ult_cutin_title_lbl.modulate = Color(1.0, 0.92, 0.44)
	vb.add_child(_ult_cutin_title_lbl)

	_ult_cutin_body_lbl = Label.new()
	_ult_cutin_body_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ult_cutin_body_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_ult_cutin_body_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_ult_cutin_body_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_ult_cutin_body_lbl.add_theme_font_size_override("font_size", 12)
	_ult_cutin_body_lbl.modulate = Color(0.95, 0.96, 1.0)
	vb.add_child(_ult_cutin_body_lbl)
	add_child(_ult_cutin_panel)


func _show_ultimate_cutin_banner(caster: Dictionary, skill: Dictionary) -> void:
	if _ult_cutin_panel == null or not is_instance_valid(_ult_cutin_panel):
		_build_ultimate_cutin_banner()
	if not is_instance_valid(_ult_cutin_panel):
		return
	_ult_cutin_seq += 1
	var my_seq: int = _ult_cutin_seq
	var my_wave_seq: int = _wave_transition_seq
	var elem_id: String = DataManager.normalize_element_id(skill.get("element", caster.get("element", "NONE")), true)
	var accent_col: Color = DataManager.get_element_color(elem_id) if elem_id != "NONE" else Color(1.0, 0.84, 0.30)
	_ult_cutin_panel.add_theme_stylebox_override(
		"panel",
		AssetManager.make_panel_style(Color(0.11, 0.09, 0.05, 0.96), accent_col.lightened(0.25), 10, 2, 8)
	)
	_ult_cutin_title_lbl.text = "✦ 궁극기 발동 — %s ✦" % str(skill.get("name", "궁극기"))
	var elem_badge: String = (" · " + DataManager.get_element_badge_text(elem_id)) if elem_id != "NONE" else ""
	_ult_cutin_body_lbl.text = "%s (%s)%s" % [
		str(caster.get("name", "영웅")),
		str(caster.get("sub_class", caster.get("class_group", "영웅"))),
		elem_badge,
	]
	_ult_cutin_panel.modulate = Color(1, 1, 1, 0.0)
	_ult_cutin_panel.visible = true
	var tw: Tween = create_tween()
	tw.tween_property(_ult_cutin_panel, "modulate:a", 1.0, 0.12)
	tw.tween_interval(1.05)
	tw.tween_property(_ult_cutin_panel, "modulate:a", 0.0, 0.20)
	tw.finished.connect(func() -> void:
		if is_instance_valid(self) and is_instance_valid(_ult_cutin_panel) and my_seq == _ult_cutin_seq and my_wave_seq == _wave_transition_seq:
			_ult_cutin_panel.visible = false
	)


# ==========================================
# 공용 전투 결과 리포트 누적 통계 연동 (GlobalData.show_combat_report)
# ==========================================
func _get_unit_stat_key(unit: Dictionary) -> String:
	var uid: int = int(unit.get("hero_uid", -1))
	if uid > 0:
		return "uid_%d" % uid
	return "unit_%d" % int(unit.get("id", 0))


func _init_combat_report_stats() -> void:
	_combat_stats_by_key.clear()
	for unit in _units:
		if int(unit.get("team", -1)) != int(Team.ALLY):
			continue
		var k: String = _get_unit_stat_key(unit)
		_combat_stats_by_key[k] = {
			"uid": int(unit.get("hero_uid", -1)),
			"name": str(unit.get("name", "영웅")),
			"rarity": str(unit.get("rarity", "N")),
			"role_label": str(unit.get("sub_class", unit.get("class_group", ""))),
			"damage_dealt": 0,
			"healing_done": 0,
			"damage_taken": 0,
			"kills": 0,
		}


func _record_combat_stat(unit: Dictionary, field: String, delta: int) -> void:
	if unit.is_empty() or int(unit.get("team", -1)) != int(Team.ALLY) or delta <= 0:
		return
	var k: String = _get_unit_stat_key(unit)
	if not _combat_stats_by_key.has(k):
		_combat_stats_by_key[k] = {
			"uid": int(unit.get("hero_uid", -1)),
			"name": str(unit.get("name", "영웅")),
			"rarity": str(unit.get("rarity", "N")),
			"role_label": str(unit.get("sub_class", unit.get("class_group", ""))),
			"damage_dealt": 0,
			"healing_done": 0,
			"damage_taken": 0,
			"kills": 0,
		}
	var entry: Dictionary = _combat_stats_by_key[k]
	entry[field] = int(entry.get(field, 0)) + delta


func _prepare_combat_report(title: String) -> void:
	_last_combat_report_title = title
	var mode_tag: String = ("전체 웨이브 누적 통계 (%d/%d 돌파)" % [_cleared_waves_count, _waves.size()]) if _is_multi_wave else ("보스전" if _is_boss_battle else ("정예전" if _is_elite_battle else "일반 전투"))
	var enc_part: String = ("%s  |  " % _encounter_name) if not _encounter_name.is_empty() else ""
	_last_combat_report_subtitle = "%s%s  |  총 %d턴 (라운드 %d)" % [enc_part, mode_tag, maxi(1, _turn_counter), _round_number]
	_last_combat_report_stats.clear()
	for k in _combat_stats_by_key:
		var rec: Dictionary = _combat_stats_by_key[k]
		_last_combat_report_stats.append(rec.duplicate(true))


func _on_open_combat_report_pressed() -> void:
	if _last_combat_report_stats.is_empty():
		_prepare_combat_report("던전 오펜스 전투 결과 리포트")
	GlobalData.show_combat_report(_last_combat_report_stats, _last_combat_report_title, _last_combat_report_subtitle)
