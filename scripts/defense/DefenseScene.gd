extends Control
## 5일 주기 디펜스 데이용 실시간 디펜스 씬 (DefenseScene)
## - 로스터 중 최대 10명만 성벽 위(사거리 증가·근접 면역) 또는 성벽 밖(최대 3마리 저지)에 배치
## - 우측에서 몰려오는 몬스터 100마리를 Area2D 오브젝트 풀링으로 스폰하여 방어

signal defense_finished(victory: bool)
signal battle_state_changed(is_fighting: bool)

enum ZoneType {
	ON_WALL,
	OUTSIDE_WALL,
}

enum BattleState {
	PREPARING,
	FIGHTING,
	FINISHED,
}

const MAX_DEPLOYED_UNITS: int = 10
const MAX_BLOCK_COUNT: int = 3
const ON_WALL_RANGE_MULT: float = 1.90
const TOTAL_MONSTERS: int = 100
const POOL_SIZE: int = 100
const SPAWN_INTERVAL: float = 0.22
const SPAWN_X: float = 1820.0
const WALL_X: float = 215.0
const LANE_COUNT: int = 5
const LANE_Y_START: float = 104.0
const LANE_Y_STEP: float = 136.0

# --- 색상 팔레트 ---
const COLOR_SLOT_WALL_EMPTY := Color(0.24, 0.30, 0.42, 0.9)
const COLOR_SLOT_WALL_OCCUPIED := Color(0.22, 0.50, 0.82, 1.0)
const COLOR_SLOT_OUTSIDE_EMPTY := Color(0.22, 0.28, 0.24, 0.9)
const COLOR_SLOT_OUTSIDE_OCCUPIED := Color(0.24, 0.58, 0.36, 1.0)
const COLOR_SLOT_FLASH := Color(0.95, 0.85, 0.35, 1.0)
const COLOR_SLOT_HEAL_FLASH := Color(0.30, 0.92, 0.72, 1.0)

@onready var wall_hp_label: Label = %WallHpLabel
@onready var wave_info_label: Label = %WaveInfoLabel
@onready var deploy_count_label: Label = %DeployCountLabel
@onready var status_label: Label = %StatusLabel
@onready var auto_deploy_button: Button = %AutoDeployButton
@onready var start_wave_button: Button = %StartWaveButton
@onready var element_chart_button: Button = %ElementChartButton
@onready var auto_battle_button: Button = %AutoBattleButton
@onready var cast_ultimates_button: Button = %CastUltimatesButton
@onready var defense_item_button: Button = %DefenseItemButton
@onready var defense_item_overlay: ColorRect = %DefenseItemOverlay
@onready var defense_items_vbox: VBoxContainer = %DefenseItemsVBox
@onready var defense_item_close_button: Button = %DefenseItemCloseButton
@onready var defense_victory_overlay: ColorRect = %DefenseVictoryOverlay
@onready var defense_victory_title_label: Label = %DefenseVictoryTitleLabel
@onready var defense_victory_summary_label: Label = %DefenseVictorySummaryLabel
@onready var defense_victory_next_button: Button = %DefenseVictoryNextButton
@onready var defense_victory_stay_button: Button = %DefenseVictoryStayButton
@onready var speed_button: Button = %SpeedButton
@onready var reset_button: Button = %ResetButton
@onready var finish_phase_button: Button = %FinishPhaseButton

@onready var battlefield: Control = %Battlefield
@onready var field_bg: ColorRect = %FieldBg
@onready var wall_visual: ColorRect = %WallVisual
@onready var wall_area: Area2D = %WallArea
@onready var slots_container: Control = %SlotsContainer
@onready var monster_container: Node2D = %MonsterContainer
@onready var roster_hbox: HBoxContainer = %RosterHBox

var _battle_state: BattleState = BattleState.PREPARING
var _speed_scale: float = 1.0
var _selected_roster_id: int = -1

var _roster: Array[Dictionary] = []
var _roster_buttons: Dictionary = {}
var _slots: Array[Dictionary] = []

var _monster_pool: Array[DefenseMonster] = []
var _active_monsters: Array[DefenseMonster] = []
var _spawned_count: int = 0
var _killed_count: int = 0
var _summoned_killed_count: int = 0
var _spawn_timer: float = 0.0
var _next_monster_id: int = 1
var _base_tower_cd: float = 0.0
var _custom_tower_cds: Array[float] = [0.0, 0.0, 0.0]
var _tower_overdrive_timer: float = 0.0
var _tower_visual_nodes: Array[Node] = []
var _tower_mounts_layer: Control = null
var _range_preview_overlay: Control = null
var _range_preview_active: bool = false
var _range_preview_center: Vector2 = Vector2.ZERO
var _range_preview_radius: float = 0.0
var _range_preview_color: Color = Color(0.45, 0.85, 1.0, 0.9)
var _range_preview_label: String = ""
var _lane_click_buttons: Array[Button] = []
var _wave_preview_panel: PanelContainer = null
var _wave_preview_label: Label = null
var _element_chart_overlay: ColorRect = null
const MAX_TACTICAL_SWAPS: int = 2
const TACTICAL_SWAP_COOLDOWN: float = 8.0
const FOCUS_LANE_DAMAGE_MULT: float = 1.15

var _pending_miracle_uids: Array[int] = []
var _defense_kills_by_uid: Dictionary = {}
var _defense_healed_by_uid: Dictionary = {}
var _defense_dmg_dealt_by_uid: Dictionary = {}
var _defense_dmg_taken_by_uid: Dictionary = {}
var _defense_participants: Dictionary = {} # uid -> {name, rarity, role_label}
var _wall_shield: int = 0
var _boss_defeated_this_wave: bool = false
var _active_boss: DefenseMonster = null
var _relic_bar_hbox: HBoxContainer = null
var _boss_hud_panel: PanelContainer = null
var _boss_name_label: Label = null
var _boss_elem_badge: Label = null
var _boss_phase_badge: Label = null
var _boss_hp_bg: Control = null
var _boss_hp_fill: ColorRect = null
var _boss_shield_fill: ColorRect = null
var _boss_enrage_tick: ColorRect = null
var _boss_hp_text: Label = null
var _boss_charge_bar: ProgressBar = null
var _boss_charge_label: Label = null
var _boss_banner_panel: PanelContainer = null
var _boss_banner_title: Label = null
var _boss_banner_detail: Label = null
var _boss_banner_timer: float = 0.0
var _defense_report_button: Button = null
var _victory_report_button: Button = null
var _last_combat_report_stats: Array[Dictionary] = []
var _last_combat_report_title: String = ""
var _last_combat_report_subtitle: String = ""
var _focused_lane: int = -1
var _lane_strips: Array[ColorRect] = []
var _lane_focus_labels: Array[Label] = []
var _lane_focus_buttons: Array[Button] = []
var _lane_clear_button: Button = null
var _tactical_swap_left: int = MAX_TACTICAL_SWAPS
var _tactical_swap_cd: float = 0.0
var _tactical_swap_label: Label = null


func _ready() -> void:
	GlobalData.phase_changed.connect(_on_phase_changed)
	GlobalData.wall_hp_changed.connect(_on_wall_hp_changed)
	GlobalData.roster_changed.connect(_on_global_roster_changed)
	GlobalData.towers_changed.connect(_rebuild_tower_mounts)
	GlobalData.relics_changed.connect(_refresh_relic_bar)
	GlobalData.game_reset.connect(_on_game_reset)
	wall_area.area_entered.connect(_on_wall_area_entered)

	auto_deploy_button.pressed.connect(_on_auto_deploy_pressed)
	start_wave_button.pressed.connect(_on_start_wave_pressed)
	auto_battle_button.pressed.connect(_on_auto_battle_pressed)
	cast_ultimates_button.pressed.connect(_on_cast_ultimates_pressed)
	defense_item_button.pressed.connect(_on_defense_item_button_pressed)
	defense_item_close_button.pressed.connect(_close_defense_item_overlay)
	defense_victory_next_button.pressed.connect(_on_finish_phase_pressed)
	defense_victory_stay_button.pressed.connect(_close_defense_victory_overlay)
	speed_button.pressed.connect(_on_speed_pressed)
	GlobalData.battle_settings_changed.connect(_sync_battle_control_buttons)
	GlobalData.inventory_changed.connect(_sync_defense_item_button)
	reset_button.pressed.connect(_on_reset_pressed)
	reset_button.visible = (get_tree().current_scene == self)
	finish_phase_button.pressed.connect(_on_finish_phase_pressed)

	_element_chart_overlay = CombatFeedbackUI.create_element_chart_overlay(self)
	element_chart_button.pressed.connect(_element_chart_overlay.show)
	GlobalData.register_blocking_overlay(defense_item_overlay)
	GlobalData.register_blocking_overlay(defense_victory_overlay)
	GlobalData.register_blocking_overlay(_element_chart_overlay)

	_init_roster()
	_style_battlefield()
	_build_slots()
	_rebuild_tower_mounts()
	_init_monster_pool()
	if not battlefield.resized.is_connected(_relayout_battlefield):
		battlefield.resized.connect(_relayout_battlefield)
	call_deferred("_relayout_battlefield")
	_sync_battle_control_buttons()
	_sync_defense_item_button()
	defense_item_overlay.visible = false
	defense_victory_overlay.visible = false
	_reset_battle_state(false)


func _unhandled_input(event: InputEvent) -> void:
	if not visible or _battle_state != BattleState.FIGHTING:
		return
	if GlobalData.is_blocking_overlay_visible():
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_R or event.keycode == KEY_3:
			_on_cast_ultimates_pressed()
			get_viewport().set_input_as_handled()


func _sync_battle_control_buttons() -> void:
	if not is_node_ready():
		return
	_speed_scale = GlobalData.battle_speed_mult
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


func _on_cast_ultimates_pressed() -> void:
	if _battle_state != BattleState.FIGHTING:
		return
	var triggered: int = 0
	var hero_cd_mult: float = _get_defense_hero_cd_mult()
	for slot in _slots:
		if slot["unit"].is_empty() or int(slot["hp"]) <= 0:
			continue
		if float(slot.get("ult_cd_timer", 0.0)) > 0.0:
			continue
		var rarity: String = DataManager.normalize_rarity(slot.get("rarity", "N"))
		var slot_is_named: bool = bool((slot.get("unit", {}) as Dictionary).get("is_named", false))
		var rules: Dictionary = DataManager.get_skill_slot_rules(rarity, slot_is_named)
		var ult_id: String = str(slot.get("ultimate_id", ""))
		if bool(rules["ultimate"]) and not ult_id.is_empty():
			var sk: Dictionary = DataManager.get_skill(ult_id)
			if not sk.is_empty():
				var target: DefenseMonster = _find_target_for_slot(slot)
				_execute_realtime_skill(slot, sk, target)
				slot["ult_cd_timer"] = maxf(3.0, float(sk.get("cooldown", 4)) * 2.5 * hero_cd_mult)
				triggered += 1
		elif GlobalData.auto_battle_mode == GlobalData.AutoBattleMode.MANUAL:
			var a1_id: String = str(slot.get("skill_id", ""))
			if bool(rules["active1"]) and not a1_id.is_empty() and float(slot.get("active1_cd_timer", 0.0)) <= 0.0:
				var sk1: Dictionary = DataManager.get_skill(a1_id)
				if not sk1.is_empty():
					var target1: DefenseMonster = _find_target_for_slot(slot)
					_execute_realtime_skill(slot, sk1, target1)
					slot["active1_cd_timer"] = maxf(1.8, float(sk1.get("cooldown", 2)) * 2.0 * hero_cd_mult)
					triggered += 1
	if triggered > 0:
		_set_status("수동 스킬/궁극기 발동! (%d명 시전)" % triggered)
	else:
		_set_status("발동 가능한 궁극기/스킬 쿨타임이 남아 있습니다.")


func _on_game_reset() -> void:
	_init_roster()
	_reset_battle_state(false)


func _on_phase_changed(new_phase: GlobalData.GamePhase) -> void:
	if new_phase == GlobalData.GamePhase.DEFENSE:
		_init_roster()
		_reset_battle_state(false)
	else:
		if _battle_state == BattleState.FIGHTING:
			stop_battle()
		for monster in _active_monsters.duplicate():
			_release_monster(monster)


func _on_global_roster_changed() -> void:
	if _battle_state == BattleState.PREPARING:
		_init_roster()
		_refresh_roster_ui()


func _on_wall_hp_changed(_cur: int, _max_hp: int) -> void:
	_update_hud()


func _init_roster() -> void:
	_roster.clear()

	if not GlobalData.hero_roster.is_empty():
		for hero in GlobalData.hero_roster:
			var uid: int = int(hero.get("uid", -1))
			var eq_bonuses: Dictionary = GlobalData.get_hero_equipment_bonuses(hero)
			var temp_max_hp: int = maxi(1, roundi(GlobalData.get_hero_base_with_temperament(hero, "max_hp")))
			var base_max: int = maxi(1, temp_max_hp + roundi(float(eq_bonuses.get("max_hp", 0.0))))
			var base_cur: int = clampi(int(hero.get("hp", base_max)), 0, base_max)
			var scaled_max: int = maxi(60, base_max * 2)
			var scaled_cur: int = 0 if base_cur <= 0 else maxi(1, roundi(float(base_cur) / float(base_max) * float(scaled_max)))
			var res_pb: Dictionary = GlobalData.get_research_passive_bonuses()
			var base_mp_max: int = maxi(0, roundi(GlobalData.get_hero_base_with_temperament(hero, "max_mana") * (1.0 + float(res_pb.get("max_mana_pct_bonus", 0.0)))))
			var base_mp_cur: int = clampi(int(hero.get("mana", base_mp_max)), 0, maxi(1, base_mp_max))
			var base_mp_reg: int = maxi(0, roundi(GlobalData.get_hero_base_with_temperament(hero, "mana_regen") + float(res_pb.get("mana_regen_bonus", 0.0))))
			var def_zone: String = str(hero.get("defense_zone", "성벽밖"))
			var is_wall_pref: bool = (def_zone == "성벽위")
			var slot_passives: Dictionary = eq_bonuses.duplicate(true)
			slot_passives["max_hp"] = 0.0
			slot_passives["speed"] = 0.0
			slot_passives["heal_power"] = 0.0
			var temp_spd: float = GlobalData.get_hero_base_with_temperament(hero, "speed")
			var eff_spd_val: float = temp_spd + float(eq_bonuses.get("speed", 0.0))
			var hier: Dictionary = DataManager.normalize_class_hierarchy(
				str(hero.get("class_group", "")),
				str(hero.get("sub_class", hero.get("job_class", "돌격검객"))),
				str(hero.get("role_category", "전위"))
			)
			var sub_cls_info: Dictionary = DataManager.get_sub_class_info(str(hier["sub_class"]))
			var m_ad: int = maxi(1, roundi(GlobalData.get_hero_base_with_temperament(hero, "ad")))
			var m_ap: int = maxi(1, roundi(GlobalData.get_hero_base_with_temperament(hero, "ap")))
			var b_atk_type: String = str(hero.get("basic_attack_type", DataManager.get_default_basic_attack_type(str(hier["class_group"]), str(hier["sub_class"]))))
			_roster.append({
				"id": uid,
				"uid": uid,
				"hero_id": str(hero.get("id", "")),
				"race": GlobalData.get_hero_race_id(hero),
				"is_named": bool(hero.get("is_named", false)),
				"portrait_path": str(hero.get("portrait_path", "")),
				"sprite_path": str(hero.get("sprite_path", "")),
				"name": str(hero.get("name", "영웅")),
				"rarity": DataManager.normalize_rarity(hero.get("rarity", "N")),
				"level": int(hero.get("level", 1)),
				"role_category": str(hier["role_category"]),
				"class_group": str(hier["class_group"]),
				"sub_class": str(hier["sub_class"]),
				"sub_trait": str(sub_cls_info.get("sub_trait", "")),
				"role": str(hier["sub_class"]),
				"defense_zone": def_zone,
				"element": DataManager.normalize_element_id(hero.get("element", "NONE"), true),
				"equip_elements": GlobalData.get_hero_equipped_elements(hero),
				"base_max_hp": base_max,
				"max_hp": scaled_max,
				"current_hp": scaled_cur,
				"max_mana": base_mp_max,
				"current_mana": base_mp_cur,
				"mana_regen": base_mp_reg,
				"ad": m_ad,
				"ap": m_ap,
				"atk": maxi(m_ad, m_ap),
				"basic_attack_type": b_atk_type,
				"def": maxi(0, roundi(GlobalData.get_hero_base_with_temperament(hero, "def"))),
				"heal_power": maxi(0, roundi(GlobalData.get_hero_base_with_temperament(hero, "heal_power") + float(eq_bonuses.get("heal_power", 0.0)))),
				"dmg_bonus": GlobalData.get_hero_base_with_temperament(hero, "dmg_bonus"),
				"crit_rate": GlobalData.get_hero_base_with_temperament(hero, "crit_rate"),
				"crit_dmg": GlobalData.get_hero_base_with_temperament(hero, "crit_dmg"),
				"armor_pen": GlobalData.get_hero_base_with_temperament(hero, "armor_pen"),
				"final_dmg_mult": float(hero.get("final_dmg_mult", 1.0)),
				"is_tired": GlobalData.is_hero_tired(hero),
				"is_exhausted": GlobalData.is_hero_exhausted(hero),
				"is_critically_injured": GlobalData.is_hero_critically_injured(hero),
				"fatigue": int(hero.get("fatigue", 0)),
				"passive_bonuses": slot_passives,
				"skill_id": str(hero.get("skill_id", "")),
				"skill2_id": str(hero.get("skill2_id", "")),
				"ultimate_id": str(hero.get("ultimate_id", "")),
				"atk_speed": clampf(eff_spd_val / 10.0, 0.8, 2.5),
				"range": 380.0 if is_wall_pref else 165.0,
			})
	else:
		# 폴백 기본 로스터 (단독 테스트 등 GlobalData 로스터가 비어 있을 때)
		_roster = [
			{"id": 1, "uid": -1, "name": "궁수 A", "role_category": "후위", "role": "원거리딜러", "defense_zone": "성벽위", "element": "LIGHTNING", "max_hp": 90, "current_hp": 90, "atk": 22, "def": 5, "heal_power": 0, "atk_speed": 1.6, "range": 240.0, "crit_rate": 0.25, "crit_dmg": 1.8, "skill_id": "skill_snipe_back"},
			{"id": 2, "uid": -1, "name": "마법사 A", "role_category": "후위", "role": "원거리딜러", "defense_zone": "성벽위", "element": "ICE", "max_hp": 80, "current_hp": 80, "atk": 34, "def": 4, "heal_power": 0, "atk_speed": 1.1, "range": 250.0, "dmg_bonus": 0.15, "skill_id": "skill_frost_nova"},
			{"id": 3, "uid": -1, "name": "사제 A", "role_category": "후위", "role": "힐러", "defense_zone": "성벽위", "element": "LIGHT", "max_hp": 90, "current_hp": 90, "atk": 10, "def": 8, "heal_power": 30, "atk_speed": 1.2, "range": 250.0, "skill_id": "skill_holy_blessing"},
			{"id": 4, "uid": -1, "name": "방패병 A", "role_category": "전위", "role": "탱커", "defense_zone": "성벽밖", "element": "EARTH", "max_hp": 260, "current_hp": 260, "atk": 14, "def": 25, "heal_power": 0, "atk_speed": 1.0, "range": 90.0, "skill_id": "skill_shield_bash"},
			{"id": 5, "uid": -1, "name": "기사 A", "role_category": "전위", "role": "근접딜러", "defense_zone": "성벽밖", "element": "FIRE", "max_hp": 220, "current_hp": 220, "atk": 24, "def": 12, "heal_power": 0, "atk_speed": 1.2, "range": 100.0, "dmg_bonus": 0.1, "skill_id": "skill_fire_slash"},
		]

	GlobalData.clear_children(roster_hbox)
	_roster_buttons.clear()

	for member in _roster:
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(224, 86)
		btn.add_theme_font_size_override("font_size", 12)
		btn.expand_icon = true
		btn.add_theme_constant_override("icon_max_width", 40)
		btn.icon = AssetManager.get_hero_portrait(member)
		var m_id: int = int(member["id"])
		var m_uid: int = int(member.get("uid", -1))
		btn.tooltip_text = "좌클릭: 배치 선택 | 우클릭·길게 누르기: 영웅 상세 정보"
		GlobalData.bind_inspect_interaction(
			btn,
			func() -> void: _inspect_defense_hero(m_uid, member),
			_on_roster_button_pressed.bind(m_id)
		)
		roster_hbox.add_child(btn)
		_roster_buttons[m_id] = btn


func _style_battlefield() -> void:
	AssetManager.apply_backdrop(field_bg, "defense_bg", Color(0.11, 0.14, 0.16), Color(0.05, 0.07, 0.09), 0.03)
	AssetManager.apply_backdrop(wall_visual, "wall_texture", Color(0.28, 0.31, 0.38), Color(0.18, 0.20, 0.26), 0.06)

	var wall_border := Panel.new()
	wall_border.set_anchors_preset(Control.PRESET_FULL_RECT)
	wall_border.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wall_border.add_theme_stylebox_override(
		"panel",
		AssetManager.make_panel_style(Color(0, 0, 0, 0), Color(0.62, 0.56, 0.42, 0.85), 4, 2, 0)
	)
	wall_visual.add_child(wall_border)

	var hud_panel: PanelContainer = get_node_or_null("MainVBox/HudPanel") as PanelContainer
	if hud_panel != null:
		hud_panel.add_theme_stylebox_override("panel", AssetManager.make_panel_style(Color(0.08, 0.10, 0.16, 0.97), AssetManager.COL_BORDER_GOLD, 8, 2, 0))
	var roster_panel: PanelContainer = get_node_or_null("MainVBox/RosterPanel") as PanelContainer
	if roster_panel != null:
		roster_panel.add_theme_stylebox_override("panel", AssetManager.make_panel_style(Color(0.08, 0.10, 0.15, 0.96), AssetManager.COL_BORDER, 8, 1, 0))
	AssetManager.style_cta_button(auto_deploy_button, "emerald", 6)
	AssetManager.style_cta_button(start_wave_button, "gold", 6)
	AssetManager.style_cta_button(element_chart_button, "azure", 6)
	AssetManager.style_cta_button(cast_ultimates_button, "gold", 6)
	AssetManager.style_cta_button(defense_item_button, "emerald", 6)
	AssetManager.style_cta_button(reset_button, "crimson", 6)
	AssetManager.style_cta_button(finish_phase_button, "gold", 6)
	AssetManager.style_cta_button(defense_victory_next_button, "gold", 8)
	AssetManager.style_cta_button(defense_victory_stay_button, "slate", 7)

	# 5개 진격 레인 가이드 스트라이프 + 클릭형 집중 사격 지정 오버레이 (battlefield.size 반응형)
	_lane_strips.clear()
	_lane_focus_labels.clear()
	_lane_click_buttons.clear()
	for lane in range(LANE_COUNT):
		var cy: float = _get_lane_y(lane)
		var lh: float = _get_lane_height()
		var lane_strip := ColorRect.new()
		lane_strip.position = Vector2(296.0, cy - lh * 0.5)
		lane_strip.size = Vector2(maxf(640.0, _get_field_size().x - 320.0), lh)
		lane_strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		lane_strip.color = Color(0.18, 0.21, 0.26, 0.22) if (lane % 2 == 0) else Color(0.12, 0.14, 0.18, 0.16)
		field_bg.add_child(lane_strip)
		_lane_strips.append(lane_strip)

		var lane_click_btn := Button.new()
		lane_click_btn.position = Vector2(835.0, cy - lh * 0.48)
		lane_click_btn.size = Vector2(maxf(320.0, _get_field_size().x - 860.0), lh * 0.96)
		lane_click_btn.flat = true
		lane_click_btn.tooltip_text = "%d번 레인 집중 사격 지정/해제 (포탑·성벽 원거리 영웅 최우선 타격 + 피해 +15%%)" % (lane + 1)
		lane_click_btn.pressed.connect(_on_focus_lane_pressed.bind(lane))
		field_bg.add_child(lane_click_btn)
		_lane_click_buttons.append(lane_click_btn)

		var focus_lbl := Label.new()
		focus_lbl.position = Vector2(855.0, cy - lh * 0.44)
		focus_lbl.size = Vector2(280.0, 24.0)
		focus_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		focus_lbl.add_theme_font_size_override("font_size", 12)
		focus_lbl.modulate = Color(1.0, 0.86, 0.36, 0.96)
		focus_lbl.text = ""
		focus_lbl.visible = false
		field_bg.add_child(focus_lbl)
		_lane_focus_labels.append(focus_lbl)

	if _range_preview_overlay == null:
		_range_preview_overlay = Control.new()
		_range_preview_overlay.name = "RangePreviewOverlay"
		_range_preview_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
		_range_preview_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_range_preview_overlay.z_index = 15
		_range_preview_overlay.draw.connect(_draw_range_preview)
		battlefield.add_child(_range_preview_overlay)

	# HUD 내 준비 단계 웨이브/레인 프리뷰 배너
	var hud_vbox_ref: Node = get_node_or_null("MainVBox/HudPanel/HudMargin/HudVBox")
	if hud_vbox_ref != null and hud_vbox_ref is VBoxContainer and _wave_preview_panel == null:
		_wave_preview_panel = PanelContainer.new()
		_wave_preview_panel.name = "WavePreviewPanel"
		_wave_preview_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_wave_preview_panel.add_theme_stylebox_override(
			"panel",
			AssetManager.make_panel_style(Color(0.12, 0.14, 0.22, 0.94), Color(0.92, 0.66, 0.34, 0.85), 6, 1, 6)
		)
		_wave_preview_label = Label.new()
		_wave_preview_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_wave_preview_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_wave_preview_label.add_theme_font_size_override("font_size", 12)
		_wave_preview_label.modulate = Color(0.98, 0.90, 0.72)
		_wave_preview_panel.add_child(_wave_preview_label)
		hud_vbox_ref.add_child(_wave_preview_panel)

	# HUD 내 실시간 지휘 바 (레인 집중 사격 버튼 + 전위 긴급 교대/후퇴 현황)
	var hud_vbox: Node = get_node_or_null("MainVBox/HudPanel/HudMargin/HudVBox")
	if hud_vbox != null and hud_vbox is VBoxContainer and not hud_vbox.has_node("TacticalCommandHBox"):
		var cmd_hb := HBoxContainer.new()
		cmd_hb.name = "TacticalCommandHBox"
		cmd_hb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cmd_hb.add_theme_constant_override("separation", 6)

		var cmd_title := Label.new()
		cmd_title.text = "🎯 레인 집중사격(+15%):"
		cmd_title.add_theme_font_size_override("font_size", 12)
		cmd_title.modulate = Color(1.0, 0.88, 0.45)
		cmd_hb.add_child(cmd_title)

		_lane_focus_buttons.clear()
		for lane in range(LANE_COUNT):
			var lb := Button.new()
			lb.custom_minimum_size = Vector2(64, 28)
			lb.add_theme_font_size_override("font_size", 11)
			lb.text = "%d레인" % (lane + 1)
			lb.tooltip_text = "%d번 레인 집중 사격 지정 (전장 레인 직접 클릭 가능)" % (lane + 1)
			AssetManager.style_cta_button(lb, "slate", 5)
			lb.pressed.connect(_on_focus_lane_pressed.bind(lane))
			cmd_hb.add_child(lb)
			_lane_focus_buttons.append(lb)

		_lane_clear_button = Button.new()
		_lane_clear_button.custom_minimum_size = Vector2(56, 28)
		_lane_clear_button.add_theme_font_size_override("font_size", 11)
		_lane_clear_button.text = "해제"
		AssetManager.style_cta_button(_lane_clear_button, "slate", 5)
		_lane_clear_button.pressed.connect(_on_focus_lane_pressed.bind(-1))
		cmd_hb.add_child(_lane_clear_button)

		_tactical_swap_label = Label.new()
		_tactical_swap_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_tactical_swap_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		_tactical_swap_label.add_theme_font_size_override("font_size", 12)
		_tactical_swap_label.modulate = Color(0.72, 0.94, 0.86)
		_tactical_swap_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_tactical_swap_label.tooltip_text = "전투 중 성벽 밖 전위 영웅 클릭: 대기 영웅 선택 시 즉시 교대 / 미선택 시 긴급 후퇴 (+15% 응급 처치)"
		cmd_hb.add_child(_tactical_swap_label)

		hud_vbox.add_child(cmd_hb)
		_refresh_tactical_command_ui()

	# HUD 내 보유 유물 컴팩트 아이콘 바
	if hud_vbox != null and hud_vbox is VBoxContainer and _relic_bar_hbox == null:
		var relic_scroll := ScrollContainer.new()
		relic_scroll.name = "DefenseRelicBarScroll"
		relic_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		relic_scroll.custom_minimum_size = Vector2(0, 32)
		relic_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		relic_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
		relic_scroll.follow_focus = false
		_relic_bar_hbox = HBoxContainer.new()
		_relic_bar_hbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_relic_bar_hbox.add_theme_constant_override("separation", 6)
		relic_scroll.add_child(_relic_bar_hbox)
		hud_vbox.add_child(relic_scroll)
		_refresh_relic_bar()

	# 상단 컨트롤 바 및 승리 모달에 공용 전투 리포트 버튼 추가
	var ctrl_hb: Node = finish_phase_button.get_parent()
	if ctrl_hb is HBoxContainer and _defense_report_button == null:
		_defense_report_button = Button.new()
		_defense_report_button.name = "DefenseReportButton"
		_defense_report_button.text = "📊 전투 리포트"
		_defense_report_button.visible = false
		AssetManager.style_cta_button(_defense_report_button, "azure", 6)
		_defense_report_button.pressed.connect(_on_open_combat_report_pressed)
		ctrl_hb.add_child(_defense_report_button)
		ctrl_hb.move_child(_defense_report_button, finish_phase_button.get_index())

	var vic_btn_hb: Node = defense_victory_next_button.get_parent()
	if vic_btn_hb is HBoxContainer and _victory_report_button == null:
		_victory_report_button = Button.new()
		_victory_report_button.name = "DefenseVictoryReportButton"
		_victory_report_button.custom_minimum_size = Vector2(0, 48)
		_victory_report_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_victory_report_button.add_theme_font_size_override("font_size", 15)
		_victory_report_button.text = "📊 전투 상세 리포트"
		AssetManager.style_cta_button(_victory_report_button, "azure", 7)
		_victory_report_button.pressed.connect(_on_open_combat_report_pressed)
		vic_btn_hb.add_child(_victory_report_button)

	# 전장 상단 중앙 전용 대형 보스 HP 바 + 등장/광폭 경고 배너
	_build_boss_hud_and_banner()


func _is_monthly_siege_boss_day() -> bool:
	return GlobalData.current_day > 0 and (GlobalData.current_day % 30) == 0


func _on_focus_lane_pressed(lane: int) -> void:
	if _battle_state == BattleState.FINISHED:
		return
	if lane < 0 or _focused_lane == lane:
		_focused_lane = -1
		_set_status("레인 집중 사격 지정을 해제했습니다.")
	else:
		_focused_lane = clampi(lane, 0, LANE_COUNT - 1)
		_set_status("🎯 %d번 레인 집중 사격 지정! (아군 포탑·성벽 원거리 영웅 우선 타격 + 피해 +15%%)" % (_focused_lane + 1))
	_refresh_tactical_command_ui()


func _refresh_tactical_command_ui() -> void:
	for lane in range(LANE_COUNT):
		var is_foc: bool = (lane == _focused_lane)
		if lane < _lane_strips.size() and is_instance_valid(_lane_strips[lane]):
			_lane_strips[lane].color = (
				Color(0.88, 0.36, 0.18, 0.28)
				if is_foc
				else (Color(0.18, 0.21, 0.26, 0.22) if (lane % 2 == 0) else Color(0.12, 0.14, 0.18, 0.16))
			)
		if lane < _lane_focus_labels.size() and is_instance_valid(_lane_focus_labels[lane]):
			_lane_focus_labels[lane].visible = is_foc
			_lane_focus_labels[lane].text = "🎯 %d레인 집중 사격 (+15%%)" % (lane + 1) if is_foc else ""
		if lane < _lane_focus_buttons.size() and is_instance_valid(_lane_focus_buttons[lane]):
			AssetManager.style_cta_button(_lane_focus_buttons[lane], "gold" if is_foc else "slate", 5)
	if _lane_clear_button != null and is_instance_valid(_lane_clear_button):
		_lane_clear_button.disabled = (_focused_lane < 0)
	if _tactical_swap_label != null and is_instance_valid(_tactical_swap_label):
		if _battle_state != BattleState.FIGHTING:
			_tactical_swap_label.text = "전위 긴급 교대/후퇴: 전투 중 %d회 사용 가능 (쿨타임 %.0f초)" % [MAX_TACTICAL_SWAPS, TACTICAL_SWAP_COOLDOWN]
			_tactical_swap_label.modulate = Color(0.74, 0.84, 0.94)
		elif _tactical_swap_left <= 0:
			_tactical_swap_label.text = "전위 긴급 교대/후퇴: 소진 (0/%d)" % MAX_TACTICAL_SWAPS
			_tactical_swap_label.modulate = Color(0.65, 0.65, 0.72)
		elif _tactical_swap_cd > 0.0:
			_tactical_swap_label.text = "전위 긴급 교대/후퇴: 쿨타임 %.1f초 (남은 %d회)" % [_tactical_swap_cd, _tactical_swap_left]
			_tactical_swap_label.modulate = Color(1.0, 0.78, 0.38)
		else:
			var standby_hint: String = "대기 영웅 선택됨 → 전위 클릭 시 즉시 교대!" if _selected_roster_id != -1 else "전위 영웅 클릭 시 긴급 후퇴(또는 대기 선택 후 교대)"
			_tactical_swap_label.text = "★ 전위 긴급 교대/후퇴 준비 (%d/%d) · %s" % [_tactical_swap_left, MAX_TACTICAL_SWAPS, standby_hint]
			_tactical_swap_label.modulate = Color(0.55, 0.96, 0.74)


func _apply_focus_lane_damage_bonus(base_dmg: int, victim: DefenseMonster, eligible: bool) -> int:
	if eligible and _focused_lane >= 0 and victim != null and victim.lane_index == _focused_lane:
		return maxi(1, roundi(float(base_dmg) * FOCUS_LANE_DAMAGE_MULT))
	return base_dmg


func _get_field_size() -> Vector2:
	if battlefield != null and battlefield.size.x >= 400.0 and battlefield.size.y >= 300.0:
		return battlefield.size
	return Vector2(1920.0, 680.0)


func _get_lane_step() -> float:
	var fh: float = _get_field_size().y
	return clampf((fh - 28.0) / float(LANE_COUNT), 68.0, LANE_Y_STEP)


func _get_lane_height() -> float:
	return clampf(_get_lane_step() * 0.72, 54.0, 92.0)


func _get_lane_y(lane: int) -> float:
	var fh: float = _get_field_size().y
	var step: float = _get_lane_step()
	var total_span: float = step * float(LANE_COUNT - 1)
	var start_y: float = (fh - total_span) * 0.5
	return start_y + float(lane) * step


func _get_spawn_x() -> float:
	return maxf(960.0, _get_field_size().x - 80.0)


func _get_slot_x_for_col(col_idx: int) -> float:
	match col_idx:
		0:
			return WALL_X
		1:
			return 485.0
		_:
			return 755.0


func _relayout_battlefield() -> void:
	var fsize: Vector2 = _get_field_size()
	var lh: float = _get_lane_height()
	var slot_h: float = clampf(_get_lane_step() * 0.78, 60.0, 78.0)
	var slot_size := Vector2(142.0, slot_h)

	for lane in range(LANE_COUNT):
		var cy: float = _get_lane_y(lane)
		if lane < _lane_strips.size() and is_instance_valid(_lane_strips[lane]):
			_lane_strips[lane].position = Vector2(296.0, cy - lh * 0.5)
			_lane_strips[lane].size = Vector2(maxf(520.0, fsize.x - 310.0), lh)
		if lane < _lane_click_buttons.size() and is_instance_valid(_lane_click_buttons[lane]):
			_lane_click_buttons[lane].position = Vector2(835.0, cy - lh * 0.48)
			_lane_click_buttons[lane].size = Vector2(maxf(280.0, fsize.x - 850.0), lh * 0.96)
		if lane < _lane_focus_labels.size() and is_instance_valid(_lane_focus_labels[lane]):
			_lane_focus_labels[lane].position = Vector2(855.0, cy - lh * 0.44)

	for slot in _slots:
		var lane: int = int(slot.get("lane", 0))
		var col_idx: int = int(slot.get("col_idx", 0))
		var center_pos := Vector2(_get_slot_x_for_col(col_idx), _get_lane_y(lane))
		slot["world_pos"] = center_pos
		var root_ctrl: Control = slot.get("root", null) as Control
		if root_ctrl != null and is_instance_valid(root_ctrl):
			root_ctrl.size = slot_size
			root_ctrl.position = center_pos - slot_size * 0.5
		var r_area: Area2D = slot.get("range_area", null) as Area2D
		if r_area != null and is_instance_valid(r_area):
			r_area.position = slot_size * 0.5
		var b_area: Area2D = slot.get("block_area", null) as Area2D
		if b_area != null and is_instance_valid(b_area):
			b_area.position = slot_size * 0.5

	_rebuild_tower_mounts()
	if _range_preview_overlay != null and is_instance_valid(_range_preview_overlay):
		_range_preview_overlay.queue_redraw()


func _set_range_preview(active: bool, center: Vector2 = Vector2.ZERO, radius: float = 0.0, col: Color = Color(0.45, 0.85, 1.0, 0.9), label_txt: String = "") -> void:
	_range_preview_active = active
	_range_preview_center = center
	_range_preview_radius = radius
	_range_preview_color = col
	_range_preview_label = label_txt
	if _range_preview_overlay != null and is_instance_valid(_range_preview_overlay):
		_range_preview_overlay.queue_redraw()


func _draw_range_preview() -> void:
	if not _range_preview_active or _range_preview_radius <= 1.0 or _range_preview_overlay == null:
		return
	var fill_col := Color(_range_preview_color.r, _range_preview_color.g, _range_preview_color.b, 0.14)
	var line_col := Color(_range_preview_color.r, _range_preview_color.g, _range_preview_color.b, 0.88)
	_range_preview_overlay.draw_circle(_range_preview_center, _range_preview_radius, fill_col)
	_range_preview_overlay.draw_arc(_range_preview_center, _range_preview_radius, 0.0, TAU, 64, line_col, 2.2, true)


func _inspect_defense_hero(uid: int, fallback_member: Dictionary) -> void:
	var h: Dictionary = GlobalData.get_hero_by_uid(uid) if uid > 0 else {}
	if h.is_empty():
		h = fallback_member
	if not h.is_empty():
		GlobalData.show_hero_detail_popup(h, false)


func _on_slot_hovered(slot: Dictionary) -> void:
	var center: Vector2 = slot.get("world_pos", Vector2.ZERO)
	if not (slot["unit"] as Dictionary).is_empty():
		var rc: CircleShape2D = slot.get("range_circle", null) as CircleShape2D
		var rad: float = rc.radius if rc != null else 165.0
		var col: Color = DataManager.get_element_color(str(slot.get("element", "FIRE")))
		_set_range_preview(true, center, rad, col, str(slot.get("name", "")))
	elif _selected_roster_id != -1 and _battle_state == BattleState.PREPARING:
		var member: Dictionary = _find_roster_member(_selected_roster_id)
		if not member.is_empty():
			var base_r: float = float(member.get("range", 165.0))
			var eff_r: float = base_r * ON_WALL_RANGE_MULT if slot["zone"] == ZoneType.ON_WALL else base_r
			if slot["zone"] == ZoneType.ON_WALL and str(member.get("class_group", "")) == "저격":
				eff_r *= 1.15
			var col2: Color = DataManager.get_element_color(str(member.get("element", "FIRE")))
			_set_range_preview(true, center, eff_r, col2, str(member.get("name", "")))


func _on_slot_unhovered() -> void:
	_set_range_preview(false)


func _refresh_wave_preview_banner() -> void:
	if _wave_preview_panel == null or _wave_preview_label == null:
		return
	_wave_preview_panel.visible = (_battle_state == BattleState.PREPARING)
	if not _wave_preview_panel.visible:
		return
	var wave_total: int = _get_wave_total_monsters()
	var boss_lane: int = ((wave_total - 1) % LANE_COUNT) + 1
	var is_boss_wave: bool = _is_monthly_siege_boss_day() or TimeManager.is_final_battle_day()
	var briefing: Dictionary = GlobalData.get_upcoming_defense_briefing()
	var elite_cnt: int = int(wave_total / 5)
	var siege_cnt: int = int(wave_total / 20) + (0 if is_boss_wave else 1)
	var elem_txt: String = str(briefing.get("elements_text", GlobalData.get_upcoming_defense_elements_text()))
	var types_txt: String = str(briefing.get("types_text", "일반 · 공성 병기"))
	var boss_tag: String = "%s (%d레인 말미)" % [str(briefing.get("boss_summary", "🔥 공성 보스")), boss_lane] if is_boss_wave else "🛡 공성병기 말미(%d레인)" % boss_lane
	var lane_dist: int = int(wave_total / LANE_COUNT)
	_wave_preview_label.text = "📋 방어전 브리핑 [제%d차 · %d마리 (~%d/레인 · 정예 %d · 공성 %d)]  |  주 속성: [%s]  |  주요 유형: %s  |  %s" % [
		GlobalData.defense_wave,
		wave_total,
		lane_dist,
		elite_cnt,
		siege_cnt,
		elem_txt,
		types_txt,
		boss_tag,
	]


func _build_slots() -> void:
	GlobalData.clear_children(slots_container)
	_slots.clear()

	# 성벽 위 슬롯 5개 (각 레인 1개씩)
	for lane in range(LANE_COUNT):
		var pos := Vector2(_get_slot_x_for_col(0), _get_lane_y(lane))
		_create_slot(ZoneType.ON_WALL, lane, 0, pos)

	# 성벽 밖 1차 저지선 5개
	for lane in range(LANE_COUNT):
		var pos := Vector2(_get_slot_x_for_col(1), _get_lane_y(lane))
		_create_slot(ZoneType.OUTSIDE_WALL, lane, 1, pos)

	# 성벽 밖 2차 전진 저지선 5개
	for lane in range(LANE_COUNT):
		var pos := Vector2(_get_slot_x_for_col(2), _get_lane_y(lane))
		_create_slot(ZoneType.OUTSIDE_WALL, lane, 2, pos)

	_tower_mounts_layer = Control.new()
	_tower_mounts_layer.name = "TowerMountsLayer"
	_tower_mounts_layer.set_anchors_preset(Control.PRESET_FULL_RECT)
	_tower_mounts_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	slots_container.add_child(_tower_mounts_layer)


func _create_slot(zone: ZoneType, lane: int, col_idx: int, center_pos: Vector2) -> void:
	var slot_size := Vector2(142, clampf(_get_lane_step() * 0.78, 60.0, 78.0))
	var root := Control.new()
	root.position = center_pos - slot_size * 0.5
	root.size = slot_size
	slots_container.add_child(root)

	var bg := Panel.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bg.add_theme_stylebox_override(
		"panel",
		AssetManager.make_panel_style(
			COLOR_SLOT_WALL_EMPTY if zone == ZoneType.ON_WALL else COLOR_SLOT_OUTSIDE_EMPTY,
			AssetManager.COL_BORDER,
			8,
			1,
			0
		)
	)
	root.add_child(bg)

	var btn := Button.new()
	btn.set_anchors_preset(Control.PRESET_FULL_RECT)
	btn.flat = true
	btn.expand_icon = true
	btn.add_theme_constant_override("icon_max_width", 30)
	btn.add_theme_font_size_override("font_size", 11)
	root.add_child(btn)

	# 사거리 판정용 Area2D
	var range_area := Area2D.new()
	range_area.position = slot_size * 0.5
	range_area.collision_layer = 0
	range_area.collision_mask = 2
	range_area.monitoring = true
	range_area.monitorable = false
	var range_shape := CollisionShape2D.new()
	var range_circle := CircleShape2D.new()
	range_circle.radius = 100.0
	range_shape.shape = range_circle
	range_area.add_child(range_shape)
	root.add_child(range_area)

	# 성벽 밖 저지 판정용 Area2D
	var block_area: Area2D = null
	if zone == ZoneType.OUTSIDE_WALL:
		block_area = Area2D.new()
		block_area.position = slot_size * 0.5
		block_area.collision_layer = 0
		block_area.collision_mask = 2
		block_area.monitoring = true
		block_area.monitorable = false
		var block_shape := CollisionShape2D.new()
		var block_circle := CircleShape2D.new()
		block_circle.radius = 38.0
		block_shape.shape = block_circle
		block_area.add_child(block_shape)
		root.add_child(block_area)

	var slot_data: Dictionary = {
		"index": _slots.size(),
		"zone": zone,
		"lane": lane,
		"col_idx": col_idx,
		"root": root,
		"world_pos": center_pos,
		"button": btn,
		"bg": bg,
		"range_area": range_area,
		"range_circle": range_circle,
		"block_area": block_area,
		"unit": {},
		"hp": 0,
		"max_hp": 0,
		"attack_cooldown": 0.0,
		"flash_timer": 0.0,
		"heal_flash_timer": 0.0,
		"blocked_monsters": [],
	}

	btn.mouse_entered.connect(_on_slot_hovered.bind(slot_data))
	btn.mouse_exited.connect(_on_slot_unhovered)
	var slot_inspect_cb := func() -> void:
		var u: Dictionary = slot_data.get("unit", {})
		if not u.is_empty():
			_inspect_defense_hero(int(u.get("uid", -1)), u)
	GlobalData.bind_inspect_interaction(btn, slot_inspect_cb, _on_slot_pressed.bind(slot_data))
	_slots.append(slot_data)


## Area2D 몬스터 오브젝트 풀 사전 생성
func _init_monster_pool() -> void:
	GlobalData.clear_children(monster_container)
	_monster_pool.clear()
	_active_monsters.clear()

	for _i in range(POOL_SIZE):
		var monster := DefenseMonster.new()
		monster.died.connect(_on_monster_died)
		monster.boss_barrier_broken.connect(_on_boss_barrier_broken)
		monster.boss_charge_interrupted.connect(_on_boss_charge_interrupted)
		monster_container.add_child(monster)
		monster.deactivate()
		_monster_pool.append(monster)


func _acquire_monster() -> DefenseMonster:
	if _monster_pool.is_empty():
		return null
	var monster: DefenseMonster = _monster_pool.pop_back()
	_active_monsters.append(monster)
	return monster


func _release_monster(monster: DefenseMonster) -> void:
	if not monster.blocked_by_slot.is_empty():
		var slot: Dictionary = monster.blocked_by_slot
		var blocked: Array = slot["blocked_monsters"]
		blocked.erase(monster)
	monster.deactivate()
	_active_monsters.erase(monster)
	if not _monster_pool.has(monster):
		_monster_pool.append(monster)


func _reset_battle_state(restore_wall: bool) -> void:
	_battle_state = BattleState.PREPARING
	battle_state_changed.emit(false)
	_spawned_count = 0
	_killed_count = 0
	_summoned_killed_count = 0
	_spawn_timer = 0.0
	_next_monster_id = 1
	_base_tower_cd = 0.0
	_custom_tower_cds = [0.0, 0.0, 0.0]
	_tower_overdrive_timer = 0.0
	_selected_roster_id = -1
	_focused_lane = -1
	_tactical_swap_left = MAX_TACTICAL_SWAPS
	_tactical_swap_cd = 0.0
	_pending_miracle_uids.clear()
	_defense_kills_by_uid.clear()
	_defense_healed_by_uid.clear()
	_defense_dmg_dealt_by_uid.clear()
	_defense_dmg_taken_by_uid.clear()
	_defense_participants.clear()
	_last_combat_report_stats.clear()
	_wall_shield = 0
	_boss_defeated_this_wave = false
	_active_boss = null
	_boss_banner_timer = 0.0
	if _boss_hud_panel != null:
		_boss_hud_panel.visible = false
	if _boss_banner_panel != null:
		_boss_banner_panel.visible = false
	if _defense_report_button != null:
		_defense_report_button.visible = false
	_rebuild_tower_mounts()
	_refresh_relic_bar()
	_refresh_tactical_command_ui()
	defense_victory_overlay.visible = false
	defense_item_overlay.visible = false

	if restore_wall or GlobalData.wall_hp <= 0:
		GlobalData.repair_wall(GlobalData.wall_max_hp)

	for monster in _active_monsters.duplicate():
		_release_monster(monster)

	for slot in _slots:
		_clear_slot(slot)

	start_wave_button.disabled = false
	auto_deploy_button.disabled = false
	finish_phase_button.disabled = true
	var note_parts: PackedStringArray = []
	if TimeManager.is_final_battle_day():
		if GlobalData.is_roguelike_mode():
			note_parts.append("★ [1년차 로그라이크 최종 결전 · D-Day 120일] 겨울 최후의 보스 대공세! 이 방어전을 막아내면 원정 최종 승리!")
		else:
			note_parts.append("★ [3년차 최종 결전] 최후의 대공세! 이 방어전을 막아내면 영지 수호 최종 승리!")
	elif _is_monthly_siege_boss_day():
		note_parts.append("🔥 [월말 대공성전 · %d일차 챕터 보스] 웨이브 말미에 거대 공성 보스 출현!" % GlobalData.current_day)
	if GlobalData.outpost_weakened_stacks > 0:
		note_parts.append("전초기지 약화 x%d (적 %d마리)" % [GlobalData.outpost_weakened_stacks, _get_wave_total_monsters()])
	if GlobalData.defense_wall_atk_bonus > 0:
		note_parts.append("성벽 화력 +%d" % GlobalData.defense_wall_atk_bonus)
	if not GlobalData.upcoming_defense_elements.is_empty():
		note_parts.append("예상 적 속성: [%s]" % GlobalData.get_upcoming_defense_elements_text())
	note_parts.append(str(TimeManager.get_season_enemy_multipliers().get("trait_label", "")))
	var extra_note: String = "  |  " + ", ".join(note_parts) if not note_parts.is_empty() else ""
	_set_status("로스터에서 유닛을 선택 후 성벽 위(사거리↑·근접면역) 또는 성벽 밖(3저지)에 최대 10명 배치하세요." + extra_note)
	_refresh_wave_preview_banner()
	_refresh_all_ui()


func _get_wave_total_monsters() -> int:
	var wave_idx: int = maxi(1, GlobalData.defense_wave)
	var step_per_wave: int = 5 if GlobalData.is_roguelike_mode() else 4
	var base_total: int = clampi(55 + (wave_idx - 1) * step_per_wave, 55, 135)
	var count_red: float = minf(0.28, float(mini(4, GlobalData.outpost_weakened_stacks)) * 0.08)
	return maxi(38, roundi(float(base_total) * (1.0 - count_red)))


func _get_deployed_count() -> int:
	var count: int = 0
	for slot in _slots:
		if not slot["unit"].is_empty():
			count += 1
	return count


func _is_roster_member_deployed(roster_id: int) -> bool:
	for slot in _slots:
		var unit: Dictionary = slot["unit"]
		if not unit.is_empty() and int(unit["id"]) == roster_id:
			return true
	return false


func _on_roster_button_pressed(roster_id: int) -> void:
	if _battle_state == BattleState.FINISHED:
		return
	var member := _find_roster_member(roster_id)
	if not member.is_empty() and bool(member.get("is_critically_injured", false)):
		_set_status("[%s]은(는) [중상] 상태입니다. 여관에서 완치 후 배치하세요." % member["name"])
		return
	if not member.is_empty() and int(member.get("current_hp", 1)) <= 0:
		_set_status("[%s]은(는) 전투불능 상태입니다. 마을 관리에서 치료 후 배치하세요." % member["name"])
		return
	if not member.is_empty() and bool(member.get("is_exhausted", false)):
		_set_status("[%s]은(는) 탈진 상태(피로도 100)라 디펜스에 출전할 수 없습니다." % member["name"])
		return
	if _is_roster_member_deployed(roster_id):
		_set_status("이미 전장에 배치된 유닛입니다. 배치된 슬롯을 클릭하면 회수됩니다.")
		return
	_selected_roster_id = roster_id
	_refresh_roster_ui()
	_refresh_tactical_command_ui()


func _on_slot_pressed(slot: Dictionary) -> void:
	if _battle_state == BattleState.FINISHED:
		return

	# 전투 중 성벽 밖 전위 영웅 클릭 -> 긴급 전술 후퇴 / 대기 영웅 즉시 교대 (횟수·쿨타임 제한)
	if _battle_state == BattleState.FIGHTING and slot["zone"] == ZoneType.OUTSIDE_WALL and not slot["unit"].is_empty():
		if _tactical_swap_left <= 0:
			_set_status("전위 긴급 교대/후퇴 횟수(%d회)를 모두 소진했습니다!" % MAX_TACTICAL_SWAPS)
			return
		if _tactical_swap_cd > 0.0:
			_set_status("전위 긴급 교대/후퇴 쿨타임 중입니다 (%.1f초 남음)." % _tactical_swap_cd)
			return

		var old_unit: Dictionary = slot["unit"]
		var old_name: String = str(old_unit.get("name", "영웅"))
		var old_max: int = maxi(1, int(slot.get("max_hp", 1)))
		var triage_hp: int = mini(old_max, int(slot.get("hp", 1)) + maxi(8, roundi(float(old_max) * 0.15)))
		slot["hp"] = triage_hp
		old_unit["current_hp"] = triage_hp
		_sync_slot_hp_to_global(slot, triage_hp)

		var swap_member: Dictionary = {}
		if _selected_roster_id != -1 and not _is_roster_member_deployed(_selected_roster_id):
			var cand := _find_roster_member(_selected_roster_id)
			if not cand.is_empty() and int(cand.get("current_hp", 1)) > 0 and not bool(cand.get("is_critically_injured", false)) and not bool(cand.get("is_exhausted", false)):
				swap_member = cand

		_clear_slot(slot)
		_tactical_swap_left -= 1
		_tactical_swap_cd = TACTICAL_SWAP_COOLDOWN

		if not swap_member.is_empty():
			_deploy_unit_to_slot(swap_member, slot)
			var entry_shield: int = maxi(15, roundi(float(slot["max_hp"]) * 0.15))
			StatusEffectManager.add_flat_shield(slot, entry_shield, 4.0, "긴급 교대")
			_spawn_defense_text(slot["world_pos"], "★ 긴급 교대!", "SHIELD")
			_set_status("★ 전술 교대! [%s] 후퇴(+15%% 응급처치) ↔ [%s] 투입(보호막 +%d) [남은 %d회]" % [
				old_name, str(swap_member["name"]), entry_shield, _tactical_swap_left
			])
			_selected_roster_id = -1
		else:
			_spawn_defense_text(slot["world_pos"], "↩ 긴급 후퇴!", "HEAL")
			_set_status("↩ 전술 후퇴! [%s]이(가) 성벽 안쪽으로 긴급 철수했습니다 (+15%% 응급처치, 남은 %d회)." % [
				old_name, _tactical_swap_left
			])
		_refresh_all_ui()
		_refresh_tactical_command_ui()
		return

	# 이미 배치된 슬롯 클릭 시 회수 (준비 페이즈에서만 허용 - 전투 중 성벽 위 쿨다운/기적 리셋 방지)
	if not slot["unit"].is_empty():
		if _battle_state == BattleState.FIGHTING:
			_set_status("전투 중에는 성벽 위 영웅을 회수할 수 없습니다.")
			return
		var removed_name: String = slot["unit"]["name"]
		_clear_slot(slot)
		_set_status("[%s] 배치 해제되었습니다." % removed_name)
		_refresh_all_ui()
		return

	if _selected_roster_id == -1:
		_set_status("먼저 하단 로스터에서 배치할 유닛을 선택하세요.")
		return

	if _get_deployed_count() >= MAX_DEPLOYED_UNITS:
		_set_status("최대 %d명까지만 배치할 수 있습니다! 기존 유닛을 회수 후 배치하세요." % MAX_DEPLOYED_UNITS)
		return

	var member := _find_roster_member(_selected_roster_id)
	if member.is_empty() or _is_roster_member_deployed(_selected_roster_id):
		return
	if int(member.get("current_hp", 1)) <= 0 or bool(member.get("is_critically_injured", false)) or bool(member.get("is_exhausted", false)):
		_set_status("[%s]은(는) 전투 불능/탈진 상태라 배치할 수 없습니다." % str(member.get("name", "영웅")))
		return

	_deploy_unit_to_slot(member, slot)
	_selected_roster_id = -1
	_refresh_all_ui()


func _find_roster_member(roster_id: int) -> Dictionary:
	for m in _roster:
		if int(m["id"]) == roster_id:
			return m
	return {}


func _deploy_unit_to_slot(member: Dictionary, slot: Dictionary) -> void:
	slot["unit"] = member
	slot["name"] = str(member["name"])
	slot["race"] = str(member.get("race", "human"))
	slot["class_group"] = str(member.get("class_group", DataManager.get_class_group_for_sub_class(str(member.get("role", "근접딜러")))))
	slot["sub_class"] = str(member.get("sub_class", member.get("role", "돌격검객")))
	slot["sub_trait"] = str(member.get("sub_trait", ""))
	slot["_duration_ext"] = 2.0
	slot["max_block"] = MAX_BLOCK_COUNT + (1 if str(slot["class_group"]) == "중장" else 0)
	slot["element"] = DataManager.normalize_element_id(member.get("element", "NONE"), true)
	slot["equip_elements"] = (member.get("equip_elements", []) as Array).duplicate()
	slot["max_hp"] = int(member["max_hp"])
	slot["hp"] = clampi(int(member.get("current_hp", member["max_hp"])), 1, int(member["max_hp"]))
	var wall_b: int = GlobalData.defense_wall_atk_bonus if slot["zone"] == ZoneType.ON_WALL else 0
	var s_ad: int = int(member.get("ad", member.get("atk", 15))) + wall_b
	var s_ap: int = int(member.get("ap", member.get("atk", 15))) + wall_b
	slot["ad"] = s_ad
	slot["ap"] = s_ap
	slot["atk"] = maxi(s_ad, s_ap)
	slot["basic_attack_type"] = str(member.get("basic_attack_type", "AD"))
	slot["max_mana"] = int(member.get("max_mana", 80))
	var eff_slot_mp: int = maxi(0, slot["max_mana"] + roundi(float((member.get("passive_bonuses", {}) as Dictionary).get("max_mana", 0.0))))
	slot["mana"] = clampi(int(member.get("current_mana", eff_slot_mp)), 0, maxi(1, eff_slot_mp))
	slot["mana_accum"] = 0.0
	slot["mana_regen"] = int(member.get("mana_regen", 12))
	slot["def"] = int(member.get("def", 10))
	slot["speed"] = float(member.get("atk_speed", 1.0)) * 10.0
	slot["is_tired"] = bool(member.get("is_tired", false))
	slot["dmg_bonus"] = float(member.get("dmg_bonus", 0.0))
	slot["crit_rate"] = float(member.get("crit_rate", 0.05))
	slot["crit_dmg"] = float(member.get("crit_dmg", 1.5))
	slot["armor_pen"] = float(member.get("armor_pen", 0.0))
	slot["final_dmg_mult"] = float(member.get("final_dmg_mult", 1.0))
	slot["crit_gauge"] = 0.0
	slot["rarity"] = DataManager.normalize_rarity(member.get("rarity", "N"))
	slot["skill_id"] = str(member.get("skill_id", ""))
	slot["skill2_id"] = str(member.get("skill2_id", ""))
	slot["ultimate_id"] = str(member.get("ultimate_id", ""))
	slot["skill_rotation_idx"] = 0
	slot["attack_count"] = 0
	slot["active1_cd_timer"] = 0.0
	slot["active2_cd_timer"] = 0.0
	slot["ult_cd_timer"] = 0.0
	slot["shield"] = 0
	slot["status_effects"] = []
	slot["passive_bonuses"] = (member.get("passive_bonuses", {}) as Dictionary).duplicate(true)
	slot["attack_cooldown"] = 0.0
	slot["flash_timer"] = 0.0
	slot["heal_flash_timer"] = 0.0
	slot["_miracle_revived"] = false
	slot["blocked_monsters"] = []

	var base_range: float = float(member["range"])
	var final_range: float = (
		base_range * ON_WALL_RANGE_MULT
		if slot["zone"] == ZoneType.ON_WALL
		else base_range
	)
	if slot["zone"] == ZoneType.ON_WALL and str(slot["class_group"]) == "저격":
		final_range *= 1.15
	var circle: CircleShape2D = slot["range_circle"]
	circle.radius = final_range

	var zone_str: String = "성벽 위(사거리 %.0f, 근접면역)" % final_range if slot["zone"] == ZoneType.ON_WALL else "성벽 밖(최대 %d저지)" % int(slot["max_block"])
	if _battle_state == BattleState.FIGHTING:
		_record_defense_participant(member)
	_set_status("[%s] → %s 배치 완료!" % [member["name"], zone_str])


func _clear_slot(slot: Dictionary) -> void:
	var blocked: Array = slot["blocked_monsters"]
	for monster in blocked.duplicate():
		if is_instance_valid(monster):
			monster.blocked_by_slot = {}
	blocked.clear()

	slot["unit"] = {}
	slot["hp"] = 0
	slot["max_hp"] = 0
	slot["shield"] = 0
	slot["status_effects"] = []
	slot["attack_count"] = 0
	slot["attack_cooldown"] = 0.0
	slot["flash_timer"] = 0.0
	slot["heal_flash_timer"] = 0.0


func _on_auto_deploy_pressed() -> void:
	if _battle_state == BattleState.FINISHED:
		return

	for slot in _slots:
		_clear_slot(slot)

	var wall_candidates: Array[Dictionary] = []
	var outside_candidates: Array[Dictionary] = []
	for member in _roster:
		if int(member.get("current_hp", member.get("max_hp", 1))) <= 0 or bool(member.get("is_exhausted", false)) or bool(member.get("is_critically_injured", false)):
			continue
		if str(member.get("defense_zone", "")) == "성벽위" or DataManager.normalize_role_category(str(member.get("role_category", "")), str(member.get("role", ""))) == "후위":
			wall_candidates.append(member)
		else:
			outside_candidates.append(member)

	var deployed_total: int = 0
	for lane in range(LANE_COUNT):
		if wall_candidates.is_empty() or deployed_total >= MAX_DEPLOYED_UNITS:
			break
		_deploy_unit_to_slot(wall_candidates.pop_front(), _slots[lane])
		deployed_total += 1

	for lane in range(LANE_COUNT):
		if outside_candidates.is_empty() or deployed_total >= MAX_DEPLOYED_UNITS:
			break
		_deploy_unit_to_slot(outside_candidates.pop_front(), _slots[LANE_COUNT + lane])
		deployed_total += 1

	# 남은 빈 슬롯에 여유 인원 보충
	var leftovers: Array[Dictionary] = []
	leftovers.append_array(wall_candidates)
	leftovers.append_array(outside_candidates)
	for slot in _slots:
		if leftovers.is_empty() or deployed_total >= MAX_DEPLOYED_UNITS:
			break
		if slot["unit"].is_empty():
			_deploy_unit_to_slot(leftovers.pop_front(), slot)
			deployed_total += 1

	_selected_roster_id = -1
	_set_status("자동 배치 완료! (총 %d명 배치)" % deployed_total)
	_refresh_all_ui()


func _on_start_wave_pressed() -> void:
	if _battle_state != BattleState.PREPARING:
		return
	if _get_deployed_count() == 0:
		_set_status("최소 1명 이상 배치해야 웨이브를 시작할 수 있습니다!")
		return

	_battle_state = BattleState.FIGHTING
	battle_state_changed.emit(true)
	start_wave_button.disabled = true

	var deployed_slots: Array[Dictionary] = []
	for s in _slots:
		if not s["unit"].is_empty() and int(s["hp"]) > 0:
			deployed_slots.append(s)
	_wall_shield = maxi(0, roundi(GlobalData.get_relic_bonus("defense_start_wall_shield")))
	if _wall_shield > 0:
		_spawn_defense_text(Vector2(WALL_X + 16.0, _get_lane_y(2)), "성벽 보호막 +%d" % _wall_shield, "SHIELD")
	var ally_start_shield: int = maxi(0, roundi(GlobalData.get_relic_bonus("defense_start_ally_shield")))
	for s in deployed_slots:
		var uid: int = int(s["unit"].get("uid", -1))
		if uid > 0:
			_record_defense_participant(s["unit"])
			var h_data: Dictionary = GlobalData.get_hero_by_uid(uid)
			if not h_data.is_empty():
				GlobalData.apply_equipment_passives_to_combat_unit(h_data, s, deployed_slots)
		if ally_start_shield > 0:
			StatusEffectManager.add_flat_shield(s, ally_start_shield, 999.0, "유물 보호막")
			_spawn_defense_text(s["world_pos"], "보호막 +%d" % ally_start_shield, "SHIELD")

	var wave_total: int = _get_wave_total_monsters()
	_refresh_wave_preview_banner()
	_set_range_preview(false)
	if SoundManager != null:
		SoundManager.play_sfx("wave_start")
	_set_status("웨이브 시작! 몬스터 %d마리가 우측에서 진격합니다!" % wave_total)
	_refresh_all_ui()


func _on_speed_pressed() -> void:
	GlobalData.cycle_battle_speed()


func _on_reset_pressed() -> void:
	if get_tree().current_scene != self:
		return
	_reset_battle_state(true)


func _on_finish_phase_pressed() -> void:
	if _battle_state != BattleState.FINISHED:
		return
	if GlobalData.current_phase == GlobalData.GamePhase.DEFENSE:
		TimeManager.advance_phase()


func _physics_process(delta: float) -> void:
	if not visible or _battle_state != BattleState.FIGHTING:
		return
	if get_tree().current_scene != self and GlobalData.current_phase != GlobalData.GamePhase.DEFENSE:
		return

	var sim_dt: float = delta * _speed_scale
	if _tower_overdrive_timer > 0.0:
		_tower_overdrive_timer = maxf(0.0, _tower_overdrive_timer - sim_dt)
	if _tactical_swap_cd > 0.0:
		_tactical_swap_cd = maxf(0.0, _tactical_swap_cd - sim_dt)
	if _boss_banner_timer > 0.0:
		_boss_banner_timer = maxf(0.0, _boss_banner_timer - delta)
		if _boss_banner_timer <= 0.0 and _boss_banner_panel != null:
			_boss_banner_panel.visible = false

	_process_spawning(sim_dt)
	_process_monsters(sim_dt)
	_process_towers(sim_dt)
	_process_units(sim_dt)
	_update_boss_hud()
	_check_battle_end()
	_update_hud()
	_refresh_slots_ui()
	_refresh_tactical_command_ui()


func _get_custom_tower_mount_ys() -> Array[float]:
	return [_get_lane_y(0), _get_lane_y(3), _get_lane_y(4)]


func _rebuild_tower_mounts() -> void:
	if _tower_mounts_layer == null or not is_instance_valid(_tower_mounts_layer):
		return
	GlobalData.clear_children(_tower_mounts_layer)
	_tower_visual_nodes.clear()

	var base_stats: Dictionary = GlobalData.get_base_tower_stats()
	var base_y: float = _get_lane_y(2) - 44.0
	var base_panel := Panel.new()
	base_panel.position = Vector2(14, base_y)
	base_panel.size = Vector2(96, 88)
	base_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	base_panel.tooltip_text = "성벽 기본 포탑 (사거리 540 | 호버: 사거리 표시)"
	base_panel.add_theme_stylebox_override("panel", AssetManager.make_panel_style(Color(0.20, 0.30, 0.42, 0.96), AssetManager.COL_BORDER_GOLD, 8, 2, 4))
	var base_vb := VBoxContainer.new()
	base_vb.set_anchors_preset(Control.PRESET_FULL_RECT)
	base_vb.alignment = BoxContainer.ALIGNMENT_CENTER
	base_vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	base_panel.add_child(base_vb)
	var base_icon := TextureRect.new()
	base_icon.custom_minimum_size = Vector2(32, 32)
	base_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	base_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	base_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	base_icon.texture = AssetManager.get_tower_sprite("base_tower")
	base_icon.modulate = Color(0.85, 0.92, 1.0)
	base_vb.add_child(base_icon)
	var base_lbl := Label.new()
	base_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	base_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	base_lbl.add_theme_font_size_override("font_size", 11)
	var guard_bonus_pct: int = roundi((GlobalData.get_guard_tower_damage_mult() - 1.0) * 100.0)
	base_lbl.text = "기본포탑\nATK %d (+%d%%)" % [int(base_stats["atk"]), guard_bonus_pct] if guard_bonus_pct > 0 else "기본포탑\nATK %d" % int(base_stats["atk"])
	base_vb.add_child(base_lbl)
	var base_center := Vector2(WALL_X, _get_lane_y(2))
	base_panel.mouse_entered.connect(func() -> void: _set_range_preview(true, base_center, 540.0, Color(0.65, 0.85, 1.0), "기본포탑"))
	base_panel.mouse_exited.connect(_on_slot_unhovered)
	_tower_mounts_layer.add_child(base_panel)
	_tower_visual_nodes.append(base_panel)

	var mount_ys: Array[float] = _get_custom_tower_mount_ys()
	var mh: float = clampf(_get_lane_step() * 0.78, 62.0, 82.0)
	for idx in range(GlobalData.MAX_TOWER_SLOTS):
		var tid: String = GlobalData.equipped_tower_slots[idx] if idx < GlobalData.equipped_tower_slots.size() else ""
		var t_tpl: Dictionary = DataManager.get_tower(tid) if not tid.is_empty() else {}
		var my_center: float = mount_ys[idx]
		var mount_rect := Panel.new()
		mount_rect.position = Vector2(14, my_center - mh * 0.5)
		mount_rect.size = Vector2(96, mh)
		mount_rect.mouse_filter = Control.MOUSE_FILTER_STOP
		var vb := VBoxContainer.new()
		vb.set_anchors_preset(Control.PRESET_FULL_RECT)
		vb.alignment = BoxContainer.ALIGNMENT_CENTER
		vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		mount_rect.add_child(vb)
		var lbl := Label.new()
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lbl.add_theme_font_size_override("font_size", 11)
		if t_tpl.is_empty():
			mount_rect.add_theme_stylebox_override("panel", AssetManager.make_panel_style(Color(0.14, 0.16, 0.21, 0.88), AssetManager.COL_BORDER, 8, 1, 4))
			lbl.text = "포탑 %d\n(빈 슬롯)" % (idx + 1)
			mount_rect.tooltip_text = "커스텀 포탑 슬롯 %d (마을 [성벽] 탭에서 장착)" % (idx + 1)
		else:
			var t_col: Color = DataManager.get_element_color(str(t_tpl.get("element", "FIRE")))
			var t_scope_kr: String = DataManager.format_target_scope_korean(str(t_tpl.get("target_scope", "SINGLE_FRONT")), true)
			mount_rect.add_theme_stylebox_override("panel", AssetManager.make_panel_style(t_col.darkened(0.55), t_col, 8, 2, 4))
			var t_icon := TextureRect.new()
			t_icon.custom_minimum_size = Vector2(24, 24)
			t_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			t_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			t_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
			t_icon.texture = AssetManager.get_tower_sprite(tid, str(t_tpl.get("sprite_path", "")))
			t_icon.modulate = t_col.lightened(0.35)
			vb.add_child(t_icon)
			var t_name_full: String = str(t_tpl.get("name", "포탑"))
			lbl.text = "%s\n[%s]" % [t_name_full.left(6), t_scope_kr]
			mount_rect.tooltip_text = "%s (%s · %s)\n호버: 사거리 표시 | 우클릭·더블클릭: 상세 정보" % [
				t_name_full,
				DataManager.get_element_name(str(t_tpl.get("element", "FIRE"))),
				DataManager.format_target_scope_korean(str(t_tpl.get("target_scope", "SINGLE_FRONT"))),
			]
			var t_tpl_copy: Dictionary = t_tpl
			var t_center := Vector2(WALL_X, my_center)
			var t_rad: float = 420.0 if (str(t_tpl.get("tower_role", "ATTACK")) == "SUPPORT" or str(t_tpl.get("target_scope", "")) == "ALL_ALLIES") else 960.0
			mount_rect.mouse_entered.connect(func() -> void: _set_range_preview(true, t_center, t_rad, t_col, t_name_full))
			mount_rect.mouse_exited.connect(_on_slot_unhovered)
			GlobalData.bind_inspect_interaction(mount_rect, func() -> void: GlobalData.show_tower_detail_popup(t_tpl_copy))
		vb.add_child(lbl)
		_tower_mounts_layer.add_child(mount_rect)
		_tower_visual_nodes.append(mount_rect)


func _get_tower_haste_cooldown_mult(is_custom: bool = false) -> float:
	var haste: float = float(GlobalData.get_party_exploration_bonuses().get("tower_haste_bonus", 0.0))
	for s in _slots:
		if not s["unit"].is_empty() and int(s["hp"]) > 0:
			var st: String = str(s.get("sub_trait", ""))
			if st == "TOWER_HASTE" or st == "WALL_GUARD":
				haste = maxf(haste, 0.20)
	if _tower_overdrive_timer > 0.0:
		haste += 1.0
	if GlobalData.wall_max_hp > 0 and float(GlobalData.wall_hp) / float(GlobalData.wall_max_hp) <= 0.40:
		haste += maxf(0.0, GlobalData.get_relic_bonus("low_wall_tower_haste_pct"))
	var mult: float = 1.0 / (1.0 + haste)
	if is_custom:
		var custom_cd_red: float = clampf(GlobalData.get_relic_bonus("custom_tower_cd_reduce_pct"), 0.0, 0.55)
		mult *= (1.0 - custom_cd_red)
	return mult


func _get_defense_hero_cd_mult() -> float:
	return maxf(0.40, 1.0 - clampf(GlobalData.get_relic_bonus("defense_hero_cd_reduce_pct"), 0.0, 0.55))


func _apply_defense_damage_modifiers(base_dmg: int, victim: DefenseMonster, focus_eligible: bool) -> int:
	var dmg: int = _apply_focus_lane_damage_bonus(base_dmg, victim, focus_eligible)
	if victim != null and DataManager.is_true_boss(victim.combat_state):
		var boss_bonus: float = maxf(0.0, GlobalData.get_relic_bonus("defense_boss_dmg_pct"))
		if boss_bonus > 0.001:
			dmg = maxi(1, roundi(float(dmg) * (1.0 + boss_bonus)))
	return dmg


func _apply_wall_damage(raw_amount: float, is_siege_or_volatile: bool = false) -> int:
	var reserve_dr_mult: float = GlobalData.get_reserve_wall_damage_reduction_mult()
	var mult: float = reserve_dr_mult
	if is_siege_or_volatile:
		var sv_dr: float = clampf(GlobalData.get_relic_bonus("siege_volatile_dr_pct"), 0.0, 0.60)
		mult *= (1.0 - sv_dr)
	if GlobalData.wall_max_hp > 0 and float(GlobalData.wall_hp) / float(GlobalData.wall_max_hp) <= 0.40:
		var low_dr: float = clampf(GlobalData.get_relic_bonus("low_wall_dr_pct"), 0.0, 0.60)
		mult *= (1.0 - low_dr)
	var final_dmg: int = maxi(1, roundi(raw_amount * mult))
	if _wall_shield > 0:
		var absorbed: int = mini(_wall_shield, final_dmg)
		_wall_shield -= absorbed
		final_dmg -= absorbed
		if absorbed > 0:
			_spawn_defense_text(Vector2(WALL_X + 12.0, _get_lane_y(2) - 22.0), "성벽보호막 -%d" % absorbed, "SHIELD")
	if final_dmg > 0:
		GlobalData.damage_wall(final_dmg)
		if SoundManager != null:
			SoundManager.play_sfx("crit" if is_siege_or_volatile else "hit")
			SoundManager.trigger_camera_shake(self, 8.5 if is_siege_or_volatile else 5.0, 0.18)
	return final_dmg


func _process_towers(sim_dt: float) -> void:
	var tower_cd_mult: float = _get_tower_haste_cooldown_mult(false)
	var custom_cd_mult: float = _get_tower_haste_cooldown_mult(true)
	# 1) 성벽 기본 포탑 자동 공격
	_base_tower_cd -= sim_dt
	if _base_tower_cd <= 0.0:
		var base_stats: Dictionary = GlobalData.get_base_tower_stats()
		var target := _find_closest_monster_in_range(Vector2(WALL_X, _get_lane_y(2)), 540.0)
		if target != null:
			_base_tower_cd = float(base_stats["attack_interval"]) * tower_cd_mult
			var guard_dmg_mult: float = GlobalData.get_guard_tower_damage_mult()
			var dummy_caster: Dictionary = {
				"name": "성벽 기본 타워",
				"atk": int(base_stats["atk"]),
				"element": "EARTH",
				"dmg_bonus": 0.0,
				"crit_rate": 0.05,
				"crit_dmg": 1.5,
				"armor_pen": 0.1,
				"final_dmg_mult": guard_dmg_mult,
				"status_effects": [],
				"passive_bonuses": {},
			}
			var calc: Dictionary = CombatCalculator.calculate_skill_damage(dummy_caster, target.combat_state, {"multiplier": 1.0})
			var base_dmg: int = _apply_defense_damage_modifiers(int(calc["damage"]), target, true)
			var base_hit_pos: Vector2 = target.position
			target.take_damage(base_dmg)
			_spawn_defense_damage_float(base_hit_pos, base_dmg, bool(calc.get("is_crit", false)), float(calc.get("element_multiplier", 1.0)))

	# 2) 커스텀 타워 3슬롯 자동 공격 (단일/광역 + on_hit_effect_id)
	var mount_ys: Array[float] = _get_custom_tower_mount_ys()
	for idx in range(GlobalData.MAX_TOWER_SLOTS):
		var tid: String = GlobalData.equipped_tower_slots[idx] if idx < GlobalData.equipped_tower_slots.size() else ""
		if tid.is_empty():
			continue
		var t_tpl: Dictionary = DataManager.get_tower(tid)
		if t_tpl.is_empty():
			continue
		_custom_tower_cds[idx] -= sim_dt
		if _custom_tower_cds[idx] > 0.0:
			continue

		var t_role: String = str(t_tpl.get("tower_role", "ATTACK"))
		var t_scope: String = str(t_tpl.get("target_scope", "SINGLE_FRONT"))
		var on_hit_id: String = str(t_tpl.get("on_hit_effect_id", ""))
		var on_hit_skill: Dictionary = DataManager.get_skill(on_hit_id) if not on_hit_id.is_empty() else {}

		if t_role == "SUPPORT" or t_scope == "ALL_ALLIES":
			var deployed_allies: Array[Dictionary] = []
			for s in _slots:
				if not s["unit"].is_empty() and int(s["hp"]) > 0:
					deployed_allies.append(s)
			var wall_rep: int = int(t_tpl.get("wall_repair", 0))
			if deployed_allies.is_empty() and (wall_rep <= 0 or GlobalData.wall_hp >= GlobalData.wall_max_hp):
				continue
			_custom_tower_cds[idx] = float(t_tpl.get("attack_interval", 2.5)) * custom_cd_mult
			if wall_rep > 0 and GlobalData.wall_hp < GlobalData.wall_max_hp:
				GlobalData.repair_wall(wall_rep)
			var s_heal: int = int(t_tpl.get("support_heal", 0))
			var s_shield: int = int(t_tpl.get("support_shield", 0))
			var tower_support_caster := {"name": str(t_tpl.get("name", "지원 타워")), "atk": int(t_tpl.get("atk", 10))}
			for s in deployed_allies:
				if s_heal > 0:
					heal_deployed_slot(s, s_heal)
				if s_shield > 0:
					StatusEffectManager.add_flat_shield(s, s_shield, 4.0, str(t_tpl.get("name", "타워")))
					_spawn_defense_text(s["world_pos"], "보호막 +%d" % s_shield, "SHIELD")
				if not on_hit_skill.is_empty():
					for eff in on_hit_skill.get("effects", []):
						StatusEffectManager.apply_effect(
							s,
							str(eff.get("effect_type", "BUFF_ATK")),
							float(eff.get("multiplier", 0.2)),
							float(eff.get("duration", 2.5)),
							tower_support_caster
						)
			continue

		var anchor_m := _find_closest_monster_in_range(Vector2(WALL_X, mount_ys[idx]), 960.0)
		if anchor_m == null:
			continue

		_custom_tower_cds[idx] = float(t_tpl.get("attack_interval", 1.5)) * custom_cd_mult
		var targets: Array[DefenseMonster] = _get_monsters_in_defense_scope(t_scope, anchor_m)
		var tower_caster: Dictionary = {
			"name": str(t_tpl.get("name", "타워")),
			"atk": int(t_tpl.get("atk", 20)),
			"element": str(t_tpl.get("element", "FIRE")),
			"dmg_bonus": 0.0,
			"crit_rate": 0.10,
			"crit_dmg": 1.5,
			"armor_pen": 0.15,
			"final_dmg_mult": 1.0,
			"status_effects": [],
			"passive_bonuses": {},
		}
		var boss_siege_bonus: float = float(t_tpl.get("boss_siege_bonus", 0.0))
		for m in targets:
			if not m.is_active or m.hp <= 0:
				continue
			var calc: Dictionary = CombatCalculator.calculate_skill_damage(tower_caster, m.combat_state, {"multiplier": 1.0})
			var raw_t_dmg: int = int(calc["damage"])
			if boss_siege_bonus > 0.001 and (DataManager.is_boss_or_miniboss(m.combat_state) or m.enemy_type == "SIEGE"):
				raw_t_dmg = roundi(float(raw_t_dmg) * (1.0 + boss_siege_bonus))
			var t_dmg: int = _apply_defense_damage_modifiers(raw_t_dmg, m, true)
			var t_hit_pos: Vector2 = m.position
			m.take_damage(t_dmg)
			_spawn_defense_damage_float(t_hit_pos, t_dmg, bool(calc.get("is_crit", false)), float(calc.get("element_multiplier", 1.0)))
			if m.is_active and m.hp > 0 and not on_hit_skill.is_empty():
				for eff in on_hit_skill.get("effects", []):
					StatusEffectManager.apply_effect(
						m.combat_state,
						str(eff.get("effect_type", "SLOW")),
						float(eff.get("multiplier", 0.3)),
						float(eff.get("duration", 2.0)),
						tower_caster
					)


func _find_closest_monster_in_range(origin: Vector2, max_range: float) -> DefenseMonster:
	var best_focused: DefenseMonster = null
	var best_focused_x: float = INF
	var best: DefenseMonster = null
	var best_x: float = INF
	for m in _active_monsters:
		if not m.is_active or m.hp <= 0:
			continue
		if m.position.distance_to(origin) <= max_range:
			if _focused_lane >= 0 and m.lane_index == _focused_lane and m.position.x < best_focused_x:
				best_focused_x = m.position.x
				best_focused = m
			if m.position.x < best_x:
				best_x = m.position.x
				best = m
	return best_focused if best_focused != null else best


func _get_monsters_in_defense_scope(scope: String, anchor: DefenseMonster, slot_range_area: Area2D = null) -> Array[DefenseMonster]:
	var out: Array[DefenseMonster] = []
	match scope:
		"ALL_ENEMIES":
			for m in _active_monsters:
				if m.is_active and m.hp > 0:
					out.append(m)
		"AOE_LARGE":
			var center_l: Vector2 = anchor.position if anchor != null else Vector2(680, 376)
			for m in _active_monsters:
				if m.is_active and m.hp > 0 and m.position.distance_to(center_l) <= 290.0:
					out.append(m)
		"AOE_SMALL", "CROSS", "SQUARE_2X2":
			var center_s: Vector2 = anchor.position if anchor != null else Vector2(520, 376)
			for m in _active_monsters:
				if m.is_active and m.hp > 0 and m.position.distance_to(center_s) <= 155.0:
					out.append(m)
		"ROW", "COLUMN":
			if slot_range_area != null:
				for area in slot_range_area.get_overlapping_areas():
					if area is DefenseMonster and area.is_active and area.hp > 0:
						out.append(area)
			elif anchor != null:
				for m in _active_monsters:
					if m.is_active and m.hp > 0 and m.lane_index == anchor.lane_index:
						out.append(m)
		_:
			if anchor != null and anchor.is_active and anchor.hp > 0:
				out.append(anchor)
	return out


func _process_spawning(sim_dt: float) -> void:
	var wave_total: int = _get_wave_total_monsters()
	if _spawned_count >= wave_total:
		return

	var weaken_mult: float = maxf(0.75, 1.0 - float(mini(4, GlobalData.outpost_weakened_stacks)) * 0.07)
	var season_key: String = TimeManager.get_season_key()
	var s_mults: Dictionary = TimeManager.get_season_enemy_multipliers()
	var cal_mult: float = GlobalData.get_calendar_difficulty_mult(0.0)
	var early_inv: float = GlobalData.get_early_game_inverse_mult()
	var eff_mult: float = GlobalData.get_effective_difficulty_mult(0.0)
	var hp_mult: float = float(s_mults.get("hp", 1.0)) * eff_mult
	var atk_mult: float = float(s_mults.get("atk", 1.0)) * eff_mult
	var def_mult: float = float(s_mults.get("def", 1.0)) * cal_mult
	var spd_mult: float = float(s_mults.get("speed", 1.0))
	var season_bonus_eff: String = str(s_mults.get("bonus_effect", ""))

	_spawn_timer -= sim_dt
	while _spawn_timer <= 0.0 and _spawned_count < wave_total:
		var monster: DefenseMonster = _acquire_monster()
		if monster == null:
			_spawn_timer = 0.05
			break

		var lane: int = _spawned_count % LANE_COUNT
		var spawn_pos := Vector2(_get_spawn_x(), _get_lane_y(lane))

		var idx_1: int = _spawned_count + 1
		var is_final_day: bool = TimeManager.is_final_battle_day()
		var is_monthly_boss_spawn: bool = (_is_monthly_siege_boss_day() or is_final_day) and (idx_1 == wave_total)
		var target_type: String = "NORMAL"
		if is_monthly_boss_spawn:
			target_type = "BOSS"
		elif is_final_day and (idx_1 == wave_total - 1 or idx_1 == wave_total - 2):
			target_type = "ELITE"
		elif idx_1 == wave_total:
			target_type = "SIEGE"
		elif idx_1 % 20 == 0:
			target_type = "SIEGE"
		elif idx_1 % 5 == 0:
			target_type = "ELITE"

		var candidates: Array[Dictionary] = DataManager.get_enemies_for_context(season_key, target_type, GlobalData.upcoming_defense_elements, GlobalData.is_rebellion_humanoid_preferred(), cal_mult)
		var m_hp: int = 55
		var m_spd: float = 95.0
		var m_atk: int = 7
		var m_def: int = 5
		var m_elem: String = "FIRE"
		var m_enemy_id: String = ""
		var m_name: String = ""
		var m_boss_cfg: Dictionary = {}
		var m_sprite_path: String = ""
		var m_category: String = "MONSTER"
		var m_archetype: String = "SWARMER"
		var m_tint: String = ""
		var m_pal_swap: bool = false
		var passive_ids: Array = []
		var tpl: Dictionary = {}

		if is_monthly_boss_spawn:
			var brief_boss: Variant = GlobalData.get_upcoming_defense_briefing().get("boss_template", {})
			if typeof(brief_boss) == TYPE_DICTIONARY and not (brief_boss as Dictionary).is_empty():
				tpl = brief_boss as Dictionary
		if tpl.is_empty() and not candidates.is_empty():
			tpl = DataManager.pick_weighted_enemy(candidates, cal_mult)

		if not tpl.is_empty():
			m_enemy_id = str(tpl.get("id", ""))
			m_name = str(tpl.get("name", ""))
			m_boss_cfg = tpl.get("boss_config", {}) if typeof(tpl.get("boss_config", {})) == TYPE_DICTIONARY else {}
			m_sprite_path = str(tpl.get("sprite_path", ""))
			m_category = str(tpl.get("category", "MONSTER"))
			m_archetype = str(tpl.get("archetype", "SWARMER"))
			m_tint = str(tpl.get("tint_color", ""))
			m_pal_swap = bool(tpl.get("palette_swapped", false))
			var scaled_d: Dictionary = DataManager.compute_enemy_combat_stats(
				tpl,
				cal_mult,
				float(s_mults.get("hp", 1.0)) * 1.1 * weaken_mult * early_inv,
				float(s_mults.get("atk", 1.0)) * 0.65 * weaken_mult * early_inv,
				float(s_mults.get("def", 1.0)),
				spd_mult
			)
			m_hp = maxi(15, int(scaled_d["max_hp"]))
			m_atk = maxi(3, int(scaled_d["atk"]))
			m_def = int(scaled_d["def"])
			m_spd = clampf(float(scaled_d["speed"]) * 7.2, 55.0, 145.0)
			if m_archetype == "CUTTHROAT":
				m_spd = minf(165.0, m_spd * 1.18)
			m_elem = str(tpl.get("element", "FIRE"))
			passive_ids = tpl.get("passive_skill_ids", [])
		else:
			var is_elite: bool = (target_type != "NORMAL")
			m_hp = maxi(15, roundi(float(115 if is_elite else 55) * hp_mult * weaken_mult))
			m_spd = (68.0 if is_elite else 95.0) * spd_mult
			m_atk = maxi(3, roundi(float(12 if is_elite else 7) * atk_mult * weaken_mult))
			m_def = roundi(float(12 if is_elite else 5) * def_mult)
			var elem_ids: PackedStringArray = DataManager.get_element_ids()
			if not GlobalData.upcoming_defense_elements.is_empty():
				m_elem = GlobalData.upcoming_defense_elements[_spawned_count % GlobalData.upcoming_defense_elements.size()]
			elif not elem_ids.is_empty():
				m_elem = elem_ids[_spawned_count % elem_ids.size()]

		# 유물 효과: 침공 몬스터 이동속도 둔화
		var relic_slow: float = clampf(GlobalData.get_relic_bonus("defense_enemy_slow_pct"), 0.0, 0.45)
		if relic_slow > 0.001:
			m_spd = maxf(32.0, m_spd * (1.0 - relic_slow))

		var m_color: Color = DataManager.get_element_color(m_elem)
		if is_monthly_boss_spawn:
			var boss_hp_m: float = 3.20 if is_final_day else 2.30
			var boss_atk_m: float = 1.40 if is_final_day else 1.25
			m_hp = maxi(200, roundi(float(m_hp) * boss_hp_m))
			m_atk = maxi(12, roundi(float(m_atk) * boss_atk_m))
			m_spd = minf(m_spd, 68.0)
			m_color = Color(0.95, 0.24, 0.28, 1.0)
			if m_name.is_empty():
				m_name = "최종 결전 공성 보스" if is_final_day else "월말 공성 보스"
		elif target_type != "NORMAL":
			m_color = m_color.darkened(0.25)

		var m_tier: String = "BOSS" if is_monthly_boss_spawn else (DataManager.get_enemy_tier(tpl) if not tpl.is_empty() else DataManager.normalize_enemy_tier("", target_type))
		monster.activate(_next_monster_id, spawn_pos, lane, m_hp, m_spd, m_atk, m_color, m_def, m_elem, m_enemy_id, target_type, m_sprite_path, m_category, m_archetype, m_tint, m_pal_swap, false, m_tier, m_name, m_boss_cfg)
		if is_monthly_boss_spawn:
			_active_boss = monster
			_show_boss_entrance_banner(monster, is_final_day, lane)
			_update_boss_hud()
		monster.combat_state["season_bonus_effect"] = season_bonus_eff
		for pid in passive_ids:
			var psk := DataManager.get_skill(str(pid))
			for eff in psk.get("effects", []):
				StatusEffectManager.apply_effect(
					monster.combat_state,
					str(eff.get("effect_type", "")),
					float(eff.get("multiplier", 0.0)),
					999.0,
					monster.combat_state
				)
		if m_archetype == "VOLATILE" and not StatusEffectManager.has_effect(monster.combat_state, "EXPLODE_ON_DEATH"):
			StatusEffectManager.apply_effect(monster.combat_state, "EXPLODE_ON_DEATH", 1.6, 999.0, monster.combat_state)
		elif m_archetype == "THORNBACK" and not StatusEffectManager.has_effect(monster.combat_state, "REFLECT"):
			StatusEffectManager.apply_effect(monster.combat_state, "REFLECT", 0.25, 999.0, monster.combat_state)
		elif m_archetype == "PHALANX" and StatusEffectManager.get_total_shield(monster.combat_state) <= 0:
			StatusEffectManager.apply_effect(monster.combat_state, "SHIELD", 0.8, 999.0, monster.combat_state)
		_next_monster_id += 1
		_spawned_count += 1
		_spawn_timer += SPAWN_INTERVAL


func _process_monsters(sim_dt: float) -> void:
	for monster in _active_monsters.duplicate():
		if not monster.is_active:
			continue

		# 실시간 1초 DoT(화상/독) 및 상태이상 지속시간 틱 처리
		var prev_dot_hp: int = monster.hp
		var dot_pos: Vector2 = monster.position
		StatusEffectManager.tick_realtime_effects(monster.combat_state, sim_dt)
		monster.sync_hp_from_combat_state()
		var dot_delta: int = prev_dot_hp - monster.hp
		if dot_delta > 0:
			_spawn_defense_damage_float(dot_pos, dot_delta, false, 1.0, true)
		if not monster.is_active or monster.hp <= 0:
			continue

		if StatusEffectManager.is_stunned(monster.combat_state):
			continue

		if monster.is_boss_unit:
			_process_boss_behavior(monster, sim_dt)
			if not monster.is_active or monster.hp <= 0:
				continue

		var spd_factor: float = StatusEffectManager.get_speed_factor(monster.combat_state)

		# PREACHER 아키타입: 주변 아군 적 주기적 회복 + 공격력 버프 오라
		if monster.archetype == "PREACHER":
			monster.support_aura_cd -= sim_dt * spd_factor
			if monster.support_aura_cd <= 0.0:
				monster.support_aura_cd = 3.5
				var healed_any: bool = false
				for mate in _active_monsters:
					if not mate.is_active or mate.hp <= 0:
						continue
					if mate.position.distance_to(monster.position) <= 240.0:
						StatusEffectManager.apply_effect(mate.combat_state, "BUFF_ATK", 0.15, 2.5, monster.combat_state)
						if mate.hp < mate.max_hp:
							var h_val: int = maxi(8, roundi(float(monster.atk) * 0.7))
							mate.hp = mini(mate.max_hp, mate.hp + h_val)
							mate.combat_state["hp"] = mate.hp
							mate._update_hp_bar()
							healed_any = true
				if healed_any:
					_spawn_defense_text(monster.position, "교단 치유·축복!", "HEAL")

		# 저지 중이던 유닛이 회수/사망했으면 저지 해제
		if not monster.blocked_by_slot.is_empty():
			var blocker: Dictionary = monster.blocked_by_slot
			if blocker["unit"].is_empty() or int(blocker["hp"]) <= 0:
				monster.blocked_by_slot = {}

		if monster.blocked_by_slot.is_empty() and not monster.reached_wall:
			monster.position.x -= monster.move_speed * spd_factor * sim_dt
			_try_block_monster(monster)

		if not monster.blocked_by_slot.is_empty():
			# 성벽 밖 유닛과 근접 교전
			var blocker_slot: Dictionary = monster.blocked_by_slot
			monster.attack_cooldown -= sim_dt * spd_factor
			if monster.attack_cooldown <= 0.0:
				monster.attack_cooldown = monster.attack_interval
				_damage_deployed_unit(blocker_slot, monster)
		elif monster.reached_wall:
			if monster.archetype == "VOLATILE":
				# VOLATILE 성벽 접촉 즉시 자폭
				var wall_boom: int = _apply_wall_damage(float(monster.atk) * 1.6, true)
				_spawn_defense_text(Vector2(WALL_X + 12.0, monster.position.y), "자폭! -%d" % wall_boom, "CRIT")
				monster.take_damage(monster.max_hp + 999)
				continue
			# 성벽 공격 (SIEGE_CREW는 2.5배 공성 피해!)
			monster.attack_cooldown -= sim_dt * spd_factor
			if monster.attack_cooldown <= 0.0:
				monster.attack_cooldown = monster.attack_interval
				var is_siege_hit: bool = (monster.archetype == "SIEGE_CREW" or monster.enemy_type == "SIEGE")
				var raw_wall_dmg: float = float(monster.atk) * 2.5 if monster.archetype == "SIEGE_CREW" else float(monster.atk)
				var wall_dmg: int = _apply_wall_damage(raw_wall_dmg, is_siege_hit)
				if monster.archetype == "SIEGE_CREW":
					_spawn_defense_text(Vector2(WALL_X + 12.0, monster.position.y), "공성2.5x -%d" % wall_dmg, "CRIT")
				else:
					_spawn_defense_damage_float(Vector2(WALL_X + 12.0, monster.position.y), wall_dmg)


func _try_block_monster(monster: DefenseMonster) -> void:
	for slot in _slots:
		if slot["zone"] != ZoneType.OUTSIDE_WALL:
			continue
		if slot["unit"].is_empty() or int(slot["hp"]) <= 0:
			continue
		var blocked: Array = slot["blocked_monsters"]
		var slot_max_block: int = int(slot.get("max_block", MAX_BLOCK_COUNT))
		if blocked.size() >= slot_max_block:
			continue

		var block_area: Area2D = slot["block_area"]
		if block_area.get_overlapping_areas().has(monster):
			monster.blocked_by_slot = slot
			blocked.append(monster)
			if monster.archetype == "VOLATILE":
				var sv_dr_c: float = clampf(GlobalData.get_relic_bonus("siege_volatile_dr_pct"), 0.0, 0.60)
				var contact_dmg: int = maxi(4, roundi(float(monster.atk) * 0.6 * (1.0 - sv_dr_c)))
				StatusEffectManager.apply_damage_with_shield(slot, contact_dmg)
				_record_defense_damage_taken(slot, contact_dmg)
				_spawn_defense_text(slot["world_pos"], "접촉 폭발 -%d" % contact_dmg, "CRIT")
				if int(slot["hp"]) <= 0 and not _try_slot_miracle_survival(slot):
					_sync_slot_hp_to_global(slot, 0)
					_clear_slot(slot)
					_refresh_roster_ui()
			return


func _try_slot_miracle_survival(slot: Dictionary) -> bool:
	if slot.is_empty() or slot["unit"].is_empty() or int(slot.get("hp", 0)) > 0:
		return false
	if bool(slot.get("_miracle_revived", false)):
		return false
	var unit: Dictionary = slot["unit"]
	var uid: int = int(unit.get("uid", -1))
	if not GlobalData.roll_miracle_survival(uid):
		return false
	slot["_miracle_revived"] = true
	var rev_hp: int = maxi(1, roundi(float(slot.get("max_hp", 60)) * 0.15))
	slot["hp"] = rev_hp
	if uid > 0 and not _pending_miracle_uids.has(uid):
		_pending_miracle_uids.append(uid)
	_spawn_defense_text(slot["world_pos"], "★ 기적적 생환! (+%d HP)" % rev_hp, "CRIT")
	_set_status("★ [기적적 생환!] [%s]이(가) 죽음의 문턱에서 HP %d로 다시 일어섰습니다!" % [str(unit.get("name", "영웅")), rev_hp])
	return true


func _damage_deployed_unit(slot: Dictionary, attacker_monster: DefenseMonster) -> void:
	# 성벽 위 유닛은 근접 면역
	if slot["zone"] == ZoneType.ON_WALL:
		return
	if slot["unit"].is_empty():
		return

	var calc_u: Dictionary = CombatCalculator.calculate_skill_damage(attacker_monster.combat_state, slot, {"multiplier": 1.0})
	var dmg: int = int(calc_u["damage"])
	if attacker_monster.archetype in ["SIEGE_CREW", "VOLATILE"] or attacker_monster.enemy_type == "SIEGE":
		var sv_dr_u: float = clampf(GlobalData.get_relic_bonus("siege_volatile_dr_pct"), 0.0, 0.60)
		dmg = maxi(1, roundi(float(dmg) * (1.0 - sv_dr_u)))
	var hit_res_u: Dictionary = StatusEffectManager.apply_damage_with_shield(slot, dmg)
	_record_defense_damage_taken(slot, dmg)
	_spawn_defense_damage_float(slot["world_pos"], dmg, bool(calc_u.get("is_crit", false)), float(calc_u.get("element_multiplier", 1.0)))
	if int(hit_res_u.get("shield_absorbed", 0)) > 0:
		_spawn_defense_text(slot["world_pos"] + Vector2(0, -18), "보호막 -%d" % int(hit_res_u["shield_absorbed"]), "SHIELD")
	var s_bonus_eff: String = str(attacker_monster.combat_state.get("season_bonus_effect", ""))
	if not s_bonus_eff.is_empty() and int(slot["hp"]) > 0:
		StatusEffectManager.apply_effect(slot, s_bonus_eff, 0.20, 2.0, attacker_monster.combat_state)
	if int(slot["hp"]) <= 0:
		if not _try_slot_miracle_survival(slot):
			var fallen_name: String = slot["unit"]["name"]
			_sync_slot_hp_to_global(slot, 0)
			_clear_slot(slot)
			_set_status("[전사] 성벽 밖의 [%s]이(가) 쓰러져 저지가 해제되었습니다!" % fallen_name)
			_refresh_roster_ui()


func _process_units(sim_dt: float) -> void:
	for slot in _slots:
		if slot["unit"].is_empty() or int(slot["hp"]) <= 0:
			continue

		StatusEffectManager.tick_realtime_effects(slot, sim_dt)
		if int(slot["hp"]) <= 0:
			if not _try_slot_miracle_survival(slot):
				_sync_slot_hp_to_global(slot, 0)
				_clear_slot(slot)
				_refresh_roster_ui()
				continue

		if float(slot["flash_timer"]) > 0.0:
			slot["flash_timer"] = maxf(0.0, float(slot["flash_timer"]) - sim_dt)
		if float(slot["heal_flash_timer"]) > 0.0:
			slot["heal_flash_timer"] = maxf(0.0, float(slot["heal_flash_timer"]) - sim_dt)
		for cd_key in ["active1_cd_timer", "active2_cd_timer", "ult_cd_timer"]:
			if float(slot.get(cd_key, 0.0)) > 0.0:
				slot[cd_key] = maxf(0.0, float(slot[cd_key]) - sim_dt)

		# 실시간 마나 자연 재생 (턴당 마나 재생량의 25%/초 + 유물 보너스)
		var slot_eff_max_mp: int = maxi(0, roundi(StatusEffectManager.get_effective_stat(slot, "max_mana")))
		if slot_eff_max_mp > 0 and int(slot.get("mana", 0)) < slot_eff_max_mp:
			var relic_mp_mult: float = 1.0 + maxf(0.0, GlobalData.get_relic_bonus("defense_hero_mana_regen_pct"))
			var reg_per_sec: float = StatusEffectManager.get_effective_stat(slot, "mana_regen") * 0.25 * relic_mp_mult
			var acc: float = float(slot.get("mana_accum", 0.0)) + reg_per_sec * sim_dt
			if acc >= 1.0:
				var gain_i: int = int(floor(acc))
				acc -= float(gain_i)
				slot["mana"] = mini(slot_eff_max_mp, int(slot.get("mana", 0)) + gain_i)
			slot["mana_accum"] = acc

		if StatusEffectManager.is_stunned(slot):
			continue

		var spd_factor: float = StatusEffectManager.get_speed_factor(slot)
		slot["attack_cooldown"] = maxf(0.0, float(slot["attack_cooldown"]) - sim_dt * spd_factor)
		if float(slot["attack_cooldown"]) > 0.0:
			continue

		var unit: Dictionary = slot["unit"]
		var heal_power: int = int(unit.get("heal_power", 0))
		var is_healer: bool = (str(slot.get("class_group", "")) == "의료" or str(unit.get("role", "")) == "힐러" or heal_power > 0)

		if is_healer:
			var injured_slot: Dictionary = _find_injured_ally_in_range(slot)
			if not injured_slot.is_empty():
				var heal_amount: int = heal_power if heal_power > 0 else maxi(10, roundi(StatusEffectManager.get_effective_stat(slot, "atk")))
				if str(slot.get("sub_trait", "")) == "EMERGENCY_HEAL" and float(injured_slot["hp"]) / maxf(1.0, float(injured_slot["max_hp"])) <= 0.40:
					heal_amount = roundi(float(heal_amount) * 1.40)
				var healed_rt: int = heal_deployed_slot(injured_slot, heal_amount)
				var h_uid: int = int(unit.get("uid", -1))
				if h_uid > 0 and healed_rt > 0:
					_defense_healed_by_uid[h_uid] = int(_defense_healed_by_uid.get(h_uid, 0)) + healed_rt
				if str(slot.get("class_group", "")) == "의료":
					StatusEffectManager.apply_effect(injured_slot, "DMG_REDUCE", 0.10, 2.0, slot)
				if str(slot.get("sub_trait", "")) == "WARD_PURIFY":
					StatusEffectManager.clear_debuffs(injured_slot)
				slot["attack_cooldown"] = 1.0 / float(unit["atk_speed"])
				slot["heal_flash_timer"] = 0.14
				slot["attack_count"] = int(slot.get("attack_count", 0)) + 1
				_maybe_cast_realtime_skill(slot, null)
				continue

		var target: DefenseMonster = _find_target_for_slot(slot)
		if target == null:
			continue

		slot["attack_cooldown"] = 1.0 / float(unit["atk_speed"])
		slot["flash_timer"] = 0.10
		slot["attack_count"] = int(slot.get("attack_count", 0)) + 1

		if not _maybe_cast_realtime_skill(slot, target):
			var calc: Dictionary = CombatCalculator.calculate_skill_damage(slot, target.combat_state, {"multiplier": 1.0, "damage_type": str(slot.get("basic_attack_type", "AD")), "is_skill": false})
			var max_mp_hit: int = maxi(0, roundi(StatusEffectManager.get_effective_stat(slot, "max_mana")))
			if max_mp_hit > 0:
				slot["mana"] = mini(max_mp_hit, int(slot.get("mana", 0)) + 4)
			var hit_dmg: int = _apply_defense_damage_modifiers(int(calc["damage"]), target, slot["zone"] == ZoneType.ON_WALL)
			var hit_pos: Vector2 = target.position
			var hit_reflect: float = StatusEffectManager.get_effect_value(target.combat_state, "REFLECT")
			target.take_damage(hit_dmg)
			_record_defense_damage_dealt(slot, hit_dmg)
			if target.hp <= 0:
				var k_uid: int = int(unit.get("uid", -1))
				if k_uid > 0:
					_defense_kills_by_uid[k_uid] = int(_defense_kills_by_uid.get(k_uid, 0)) + 1
				if str(slot.get("class_group", "")) == "근위":
					StatusEffectManager.apply_effect(slot, "BUFF_SPEED", 0.15, 3.0, slot)
			_spawn_defense_damage_float(hit_pos, hit_dmg, bool(calc.get("is_crit", false)), float(calc.get("element_multiplier", 1.0)), false, float(calc.get("element_resonance_bonus", 0.0)), str(calc.get("effective_element", "NONE")))
			_apply_monster_reflect_to_slot(slot, target, hit_dmg, hit_reflect)


func _maybe_cast_realtime_skill(slot: Dictionary, primary_target: DefenseMonster) -> bool:
	if GlobalData.auto_battle_mode == GlobalData.AutoBattleMode.MANUAL:
		return false
	if int(slot.get("attack_count", 0)) % 4 != 0:
		return false

	var rarity: String = DataManager.normalize_rarity(slot.get("rarity", "N"))
	var slot_is_named: bool = bool((slot.get("unit", {}) as Dictionary).get("is_named", false))
	var rules: Dictionary = DataManager.get_skill_slot_rules(rarity, slot_is_named)
	var cur_slot_mana: int = int(slot.get("mana", 0))
	var ready_actives: Array[Dictionary] = []
	if bool(rules["active1"]) and not str(slot.get("skill_id", "")).is_empty() and float(slot.get("active1_cd_timer", 0.0)) <= 0.0:
		var s1 := DataManager.get_skill(str(slot["skill_id"]))
		if not s1.is_empty() and cur_slot_mana >= DataManager.get_skill_mana_cost(s1):
			ready_actives.append({"slot": "active1", "cd_key": "active1_cd_timer", "skill": s1})
	if bool(rules["active2"]) and not str(slot.get("skill2_id", "")).is_empty() and float(slot.get("active2_cd_timer", 0.0)) <= 0.0:
		var s2 := DataManager.get_skill(str(slot["skill2_id"]))
		if not s2.is_empty() and cur_slot_mana >= DataManager.get_skill_mana_cost(s2):
			ready_actives.append({"slot": "active2", "cd_key": "active2_cd_timer", "skill": s2})

	# 아군 HP 비율 파악 (긴급 케어 <= 40% / 힐 아끼기 >= 85%)
	var lowest_ratio: float = 2.0
	var all_healthy_85: bool = true
	for a_slot in _slots:
		if a_slot["unit"].is_empty() or int(a_slot["hp"]) <= 0:
			continue
		var r: float = float(a_slot["hp"]) / maxf(1.0, float(a_slot["max_hp"]))
		if r < 0.85:
			all_healthy_85 = false
		if r < lowest_ratio:
			lowest_ratio = r

	var cd_mult: float = _get_defense_hero_cd_mult()
	# 1) 긴급 케어 (체력 40% 이하 아군 -> HEAL/SHIELD 액티브 우선)
	if lowest_ratio <= 0.40:
		for entry in ready_actives:
			var sk: Dictionary = entry["skill"]
			for eff in sk.get("effects", []):
				var et := str(eff.get("effect_type", ""))
				if et == "HEAL" or et == "SHIELD":
					slot[entry["cd_key"]] = maxf(1.2, float(sk.get("cooldown", 2)) * 1.5 * cd_mult)
					return _execute_realtime_skill(slot, sk, primary_target)

	# 2) 미적용 디버프 (STUN, SLOW, DEF_DOWN 없는 적 우선)
	if primary_target != null and primary_target.is_active and primary_target.hp > 0:
		var debuffs := PackedStringArray(["STUN", "SLOW", "DEF_DOWN"])
		for entry in ready_actives:
			var sk: Dictionary = entry["skill"]
			for eff in sk.get("effects", []):
				var et := str(eff.get("effect_type", ""))
				if debuffs.has(et) and not StatusEffectManager.has_effect(primary_target.combat_state, et):
					slot[entry["cd_key"]] = maxf(1.2, float(sk.get("cooldown", 2)) * 1.5 * cd_mult)
					return _execute_realtime_skill(slot, sk, primary_target)

	# 4) 궁극기 ([완전 자동]일 때만 즉시 발동)
	if GlobalData.auto_battle_mode == GlobalData.AutoBattleMode.FULL_AUTO and bool(rules["ultimate"]) and not str(slot.get("ultimate_id", "")).is_empty() and float(slot.get("ult_cd_timer", 0.0)) <= 0.0:
		var ult_sk := DataManager.get_skill(str(slot["ultimate_id"]))
		if not ult_sk.is_empty() and cur_slot_mana >= DataManager.get_skill_mana_cost(ult_sk):
			slot["ult_cd_timer"] = maxf(3.0, float(ult_sk.get("cooldown", 4)) * 2.0 * cd_mult)
			return _execute_realtime_skill(slot, ult_sk, primary_target)

	# 3) 고계수 공격 액티브 우선
	var best_entry: Dictionary = {}
	var best_mult: float = -1.0
	for entry in ready_actives:
		var sk: Dictionary = entry["skill"]
		var is_pure_heal: bool = true
		var max_dmg_m: float = 0.0
		for eff in sk.get("effects", []):
			if str(eff.get("effect_type", "")) == "DAMAGE":
				is_pure_heal = false
				max_dmg_m = maxf(max_dmg_m, float(eff.get("multiplier", 1.0)))
			elif str(eff.get("effect_type", "")) != "HEAL":
				is_pure_heal = false
		if all_healthy_85 and is_pure_heal:
			continue
		if max_dmg_m > best_mult:
			best_mult = max_dmg_m
			best_entry = entry

	if not best_entry.is_empty():
		var chosen_sk: Dictionary = best_entry["skill"]
		slot[best_entry["cd_key"]] = maxf(1.2, float(chosen_sk.get("cooldown", 2)) * 1.5 * cd_mult)
		return _execute_realtime_skill(slot, chosen_sk, primary_target)
	return false


func _execute_realtime_skill(slot: Dictionary, skill: Dictionary, primary_target: DefenseMonster) -> bool:
	var mana_cost: int = DataManager.get_skill_mana_cost(skill)
	if mana_cost > 0:
		slot["mana"] = maxi(0, int(slot.get("mana", 0)) - mana_cost)
	var sk_dmg_type: String = DataManager.get_skill_damage_type(skill)
	var effects: Array = skill.get("effects", [])
	var dealt_skill_damage: bool = false
	for eff in effects:
		var eff_type: String = str(eff.get("effect_type", "DAMAGE"))
		var scope: String = str(eff.get("target_scope", "SINGLE_FRONT"))
		var mult: float = float(eff.get("multiplier", 1.0))
		var dur: float = float(eff.get("duration", 2))

		if scope == "SELF":
			if eff_type == "HEAL":
				heal_deployed_slot(slot, maxi(1, roundi(StatusEffectManager.get_effective_stat(slot, "atk") * mult)))
			else:
				var self_eff: Dictionary = StatusEffectManager.apply_effect(slot, eff_type, mult, dur, slot)
				if eff_type == "SHIELD" and int(self_eff.get("value", 0)) > 0:
					_spawn_defense_text(slot["world_pos"], "보호막 +%d" % int(self_eff["value"]), "SHIELD")
		elif scope == "SINGLE_ALLY" or scope == "ALL_ALLIES":
			var ally_candidates: Array[Dictionary] = []
			for ally_slot in _slots:
				if not ally_slot["unit"].is_empty() and int(ally_slot["hp"]) > 0:
					ally_candidates.append(ally_slot)
			ally_candidates.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
				return float(a["hp"]) / maxf(1.0, float(a["max_hp"])) < float(b["hp"]) / maxf(1.0, float(b["max_hp"]))
			)
			for ally_slot in ally_candidates:
				if eff_type == "HEAL":
					var h_base: float = float(slot["unit"].get("heal_power", 0))
					var amt: int = maxi(10, roundi((h_base if h_base > 0.0 else StatusEffectManager.get_effective_stat(slot, "atk")) * mult))
					if str(slot.get("sub_trait", "")) == "EMERGENCY_HEAL" and float(ally_slot["hp"]) / maxf(1.0, float(ally_slot["max_hp"])) <= 0.40:
						amt = roundi(float(amt) * 1.40)
					var healed_sk: int = heal_deployed_slot(ally_slot, amt)
					var s_huid: int = int(slot["unit"].get("uid", -1))
					if s_huid > 0 and healed_sk > 0:
						_defense_healed_by_uid[s_huid] = int(_defense_healed_by_uid.get(s_huid, 0)) + healed_sk
					if str(slot.get("class_group", "")) == "의료":
						StatusEffectManager.apply_effect(ally_slot, "DMG_REDUCE", 0.10, 2.0, slot)
					if str(slot.get("sub_trait", "")) == "WARD_PURIFY":
						StatusEffectManager.clear_debuffs(ally_slot)
				else:
					var ally_eff: Dictionary = StatusEffectManager.apply_effect(ally_slot, eff_type, mult, dur, slot)
					if eff_type == "SHIELD" and int(ally_eff.get("value", 0)) > 0:
						_spawn_defense_text(ally_slot["world_pos"], "보호막 +%d" % int(ally_eff["value"]), "SHIELD")
				if scope == "SINGLE_ALLY":
					break
		else:
			var targets: Array[DefenseMonster] = _get_monsters_in_defense_scope(scope, primary_target, slot["range_area"])

			for m in targets:
				if slot["unit"].is_empty() or int(slot["hp"]) <= 0:
					break
				if not m.is_active or m.hp <= 0:
					continue
				if eff_type == "DAMAGE":
					var eff_calc: Dictionary = eff.duplicate()
					eff_calc["damage_type"] = sk_dmg_type
					eff_calc["is_skill"] = true
					if str(eff_calc.get("element", "")).strip_edges().is_empty():
						eff_calc["element"] = str(skill.get("element", ""))
					var calc: Dictionary = CombatCalculator.calculate_skill_damage(slot, m.combat_state, eff_calc)
					var hit_dmg: int = _apply_defense_damage_modifiers(int(calc["damage"]), m, slot["zone"] == ZoneType.ON_WALL)
					var res_def_b: float = float(calc.get("element_resonance_bonus", 0.0))
					if res_def_b > 0.001 and not dealt_skill_damage:
						_spawn_defense_text(slot["world_pos"], "속성공명 +%d%%" % roundi(res_def_b * 100.0), "BUFF")
					var m_hit_pos: Vector2 = m.position
					var m_reflect: float = StatusEffectManager.get_effect_value(m.combat_state, "REFLECT")
					m.take_damage(hit_dmg)
					_record_defense_damage_dealt(slot, hit_dmg)
					if m.hp <= 0:
						var sk_uid: int = int(slot["unit"].get("uid", -1))
						if sk_uid > 0:
							_defense_kills_by_uid[sk_uid] = int(_defense_kills_by_uid.get(sk_uid, 0)) + 1
					_spawn_defense_damage_float(m_hit_pos, hit_dmg, bool(calc.get("is_crit", false)), float(calc.get("element_multiplier", 1.0)), false, res_def_b, str(calc.get("effective_element", "NONE")))
					_apply_monster_reflect_to_slot(slot, m, hit_dmg, m_reflect)
					dealt_skill_damage = true
				else:
					StatusEffectManager.apply_effect(m.combat_state, eff_type, mult, dur, slot)
			if slot["unit"].is_empty() or int(slot["hp"]) <= 0:
				break
	return dealt_skill_damage


func _apply_monster_reflect_to_slot(attacker_slot: Dictionary, victim: DefenseMonster, hit_dmg: int, cached_reflect_ratio: float = -1.0) -> void:
	if attacker_slot["zone"] == ZoneType.ON_WALL or attacker_slot["unit"].is_empty() or int(attacker_slot["hp"]) <= 0:
		return
	var reflect_ratio: float = cached_reflect_ratio if cached_reflect_ratio >= 0.0 else StatusEffectManager.get_effect_value(victim.combat_state, "REFLECT")
	if reflect_ratio > 0.0 and hit_dmg > 0:
		var ref_dmg: int = maxi(1, roundi(float(hit_dmg) * reflect_ratio))
		StatusEffectManager.apply_damage_with_shield(attacker_slot, ref_dmg)
		_record_defense_damage_taken(attacker_slot, ref_dmg)
		_spawn_defense_damage_float(attacker_slot["world_pos"], ref_dmg, false, 1.0, true)
		if int(attacker_slot["hp"]) <= 0:
			if not _try_slot_miracle_survival(attacker_slot):
				_sync_slot_hp_to_global(attacker_slot, 0)
				_clear_slot(attacker_slot)
				_refresh_roster_ui()


func _spawn_defense_text(world_pos: Vector2, text: String, kind: String = "NORMAL", custom_color: Color = Color.TRANSPARENT) -> void:
	if battlefield == null or not is_instance_valid(battlefield):
		return
	CombatFeedbackUI.spawn_floating_text(battlefield, world_pos + Vector2(0.0, -34.0), text, kind, _speed_scale, custom_color)


func _spawn_defense_damage_float(world_pos: Vector2, dmg: int, is_crit: bool = false, elem_mult: float = 1.0, is_dot: bool = false, resonance_bonus: float = 0.0, effective_element: String = "NONE") -> void:
	var info: Dictionary = CombatFeedbackUI.classify_damage_display(dmg, is_crit, elem_mult, is_dot, resonance_bonus, effective_element)
	var custom_col: Color = info.get("color", Color.TRANSPARENT)
	_spawn_defense_text(world_pos, str(info["text"]), str(info["kind"]), custom_col)
	if not is_dot and dmg > 0 and SoundManager != null:
		if is_crit:
			SoundManager.play_sfx("crit")
			SoundManager.trigger_camera_shake(self, 4.5, 0.12)
		else:
			SoundManager.play_sfx("hit", 0.72)


func heal_deployed_slot(target_slot: Dictionary, amount: int) -> int:
	if target_slot.is_empty() or target_slot["unit"].is_empty() or amount <= 0:
		return 0
	var cur_hp: int = int(target_slot["hp"])
	var max_hp: int = int(target_slot["max_hp"])
	if cur_hp <= 0 or cur_hp >= max_hp:
		return 0
	var new_hp: int = mini(max_hp, cur_hp + amount)
	target_slot["hp"] = new_hp
	target_slot["heal_flash_timer"] = 0.16
	var healed: int = new_hp - cur_hp
	if healed > 0:
		_spawn_defense_text(target_slot["world_pos"], "+%d" % healed, "HEAL")
		if SoundManager != null:
			SoundManager.play_sfx("heal", 0.75)
	return healed


func _find_injured_ally_in_range(healer_slot: Dictionary) -> Dictionary:
	var healer_pos: Vector2 = healer_slot["world_pos"]
	var range_circle: CircleShape2D = healer_slot["range_circle"]
	var max_dist: float = range_circle.radius

	var best_slot: Dictionary = {}
	var lowest_ratio: float = 1.0
	for candidate in _slots:
		if candidate["unit"].is_empty():
			continue
		var cur_hp: int = int(candidate["hp"])
		var max_hp: int = int(candidate["max_hp"])
		if cur_hp <= 0 or cur_hp >= max_hp:
			continue
		if healer_pos.distance_to(candidate["world_pos"]) > max_dist:
			continue
		var ratio: float = float(cur_hp) / float(max_hp)
		if ratio < lowest_ratio:
			lowest_ratio = ratio
			best_slot = candidate
	return best_slot


func _find_target_for_slot(slot: Dictionary) -> DefenseMonster:
	var use_smart: bool = (GlobalData.auto_battle_mode != GlobalData.AutoBattleMode.MANUAL)

	# 1순위: 자신이 저지 중인 몬스터
	var blocked: Array = slot["blocked_monsters"]
	var valid_blocked: Array[DefenseMonster] = []
	for m in blocked:
		if is_instance_valid(m) and m.is_active and m.hp > 0:
			valid_blocked.append(m)
	if not valid_blocked.is_empty():
		if not use_smart:
			return valid_blocked[0]
		return _pick_smart_defense_monster(slot, valid_blocked)

	# 2순위: 사거리(Area2D) 내 몬스터 (성벽 위 원거리 영웅은 집중 사격 레인 최우선 타격!)
	var range_area: Area2D = slot["range_area"]
	var in_range: Array[DefenseMonster] = []
	var focused_in_range: Array[DefenseMonster] = []
	var best: DefenseMonster = null
	var best_x: float = INF
	var best_foc: DefenseMonster = null
	var best_foc_x: float = INF
	var prioritize_focus: bool = (slot["zone"] == ZoneType.ON_WALL and _focused_lane >= 0)
	for area in range_area.get_overlapping_areas():
		if area is DefenseMonster:
			var monster: DefenseMonster = area
			if monster.is_active and monster.hp > 0:
				in_range.append(monster)
				if monster.position.x < best_x:
					best_x = monster.position.x
					best = monster
				if prioritize_focus and monster.lane_index == _focused_lane:
					focused_in_range.append(monster)
					if monster.position.x < best_foc_x:
						best_foc_x = monster.position.x
						best_foc = monster
	if prioritize_focus and not focused_in_range.is_empty():
		return _pick_smart_defense_monster(slot, focused_in_range) if use_smart else best_foc
	if use_smart and not in_range.is_empty():
		return _pick_smart_defense_monster(slot, in_range)
	return best


func _pick_smart_defense_monster(slot: Dictionary, monsters: Array[DefenseMonster]) -> DefenseMonster:
	var best_m: DefenseMonster = monsters[0]
	var best_score: float = -99999.0
	for m in monsters:
		var res: Dictionary = CombatCalculator.score_smart_target(slot, m.combat_state, {"multiplier": 1.0})
		var sc: float = float(res["score"])
		if sc > best_score:
			best_score = sc
			best_m = m
	return best_m


func _on_wall_area_entered(area: Area2D) -> void:
	if area is DefenseMonster:
		var monster: DefenseMonster = area
		if monster.is_active and monster.blocked_by_slot.is_empty():
			monster.reached_wall = true


func _on_monster_died(monster: DefenseMonster) -> void:
	if not monster.is_active:
		return
	# 자폭 패시브(EXPLODE_ON_DEATH) 처리
	var exp_mult: float = StatusEffectManager.get_effect_value(monster.combat_state, "EXPLODE_ON_DEATH")
	if exp_mult > 0.0:
		var sv_dr_e: float = clampf(GlobalData.get_relic_bonus("siege_volatile_dr_pct"), 0.0, 0.60)
		var exp_dmg: int = maxi(4, roundi(float(monster.atk) * exp_mult * (1.0 - sv_dr_e)))
		for s in _slots:
			if s["zone"] == ZoneType.OUTSIDE_WALL and not s["unit"].is_empty() and int(s["hp"]) > 0:
				if (s["world_pos"] as Vector2).distance_to(monster.position) <= 130.0:
					StatusEffectManager.apply_damage_with_shield(s, exp_dmg)
					_record_defense_damage_taken(s, exp_dmg)
					_spawn_defense_damage_float(s["world_pos"], exp_dmg, true, 1.0)
					if int(s["hp"]) <= 0:
						if not _try_slot_miracle_survival(s):
							_sync_slot_hp_to_global(s, 0)
							_clear_slot(s)
							_refresh_roster_ui()

	# BROODMOTHER 아키타입: 사망 시 소형 군집 유충 2기 분열 소환
	if monster.archetype == "BROODMOTHER" and not monster.is_summoned_spawn:
		var m_hp_sub: int = maxi(12, roundi(float(monster.max_hp) * 0.30))
		var m_atk_sub: int = maxi(4, roundi(float(monster.atk) * 0.55))
		var m_spd_sub: float = minf(160.0, monster.move_speed * 1.25)
		var m_col_sub: Color = DataManager.get_element_color(monster.element)
		for offset_y in [-24.0, 24.0]:
			var spawn_m: DefenseMonster = _acquire_monster()
			if spawn_m == null:
				break
			var sp_pos := Vector2(monster.position.x + 18.0, clampf(monster.position.y + offset_y, _get_lane_y(0) - 24.0, _get_lane_y(LANE_COUNT - 1) + 24.0))
			spawn_m.activate(_next_monster_id, sp_pos, monster.lane_index, m_hp_sub, m_spd_sub, m_atk_sub, m_col_sub, 3, monster.element, "enemy_feral_swarmer", "NORMAL", "", "MONSTER", "SWARMER", "", false, true)
			_next_monster_id += 1
		_spawn_defense_text(monster.position, "군체 분열!", "CRIT")

	if monster.is_boss_unit:
		_boss_defeated_this_wave = true
		if _active_boss == monster:
			_active_boss = null
			if _boss_hud_panel != null:
				_boss_hud_panel.visible = false
		_show_boss_alert_banner("★ 공성 보스 격파!", "%s을(를) 쓰러뜨렸습니다!" % monster.enemy_name, Color(0.36, 0.96, 0.64, 1.0))

	if monster.is_summoned_spawn:
		_summoned_killed_count += 1
	else:
		_killed_count += 1
	_release_monster(monster)


func is_battle_in_progress() -> bool:
	return _battle_state == BattleState.FIGHTING


func stop_battle() -> void:
	_battle_state = BattleState.FINISHED
	battle_state_changed.emit(false)
	auto_deploy_button.disabled = true


func _finalize_defense_service_and_traumas(victory: bool) -> PackedStringArray:
	var report_logs: PackedStringArray = []
	var processed_uids: Dictionary = {}

	for uid in _pending_miracle_uids:
		var hero: Dictionary = GlobalData.get_hero_by_uid(uid)
		if hero.is_empty():
			continue
		var neg_id: String = GlobalData.grant_random_negative_temperament(uid)
		if not neg_id.is_empty():
			var neg_name: String = str(GlobalData.get_temperament_info(neg_id).get("name", neg_id))
			report_logs.append("★ [기적적 생환] %s이(가) 죽음에서 돌아왔으나, 후유증 [%s] 기질을 얻었습니다!" % [str(hero.get("name", "영웅")), neg_name])

	for slot in _slots:
		if slot["unit"].is_empty():
			continue
		var uid: int = int(slot["unit"].get("uid", -1))
		if uid <= 0 or processed_uids.has(uid):
			continue
		processed_uids[uid] = true
		var survived_def: int = 1 if (victory and int(slot.get("hp", 0)) > 0) else 0
		var was_miracle: int = 1 if _pending_miracle_uids.has(uid) else 0
		var unlocked: Array[String] = GlobalData.record_hero_service(uid, {
			"defenses_survived": survived_def,
			"battles_fought": 1,
			"total_kills": int(_defense_kills_by_uid.get(uid, 0)),
			"total_healed": int(_defense_healed_by_uid.get(uid, 0)),
			"near_deaths": was_miracle,
		})
		for vid in unlocked:
			var vinfo: Dictionary = GlobalData.get_temperament_info(vid)
			report_logs.append("• [실전 습관 해금] %s → [%s] (%s)" % [
				str(slot["unit"].get("name", "영웅")),
				str(vinfo.get("name", vid)),
				str(vinfo.get("summary", "")),
			])

	# 생환 후 슬롯에서 쓰러졌거나 킬/힐 기록이 남은 나머지 영웅 이력 반영
	for uid in _pending_miracle_uids:
		if processed_uids.has(uid):
			continue
		processed_uids[uid] = true
		var hero_m: Dictionary = GlobalData.get_hero_by_uid(uid)
		var unlocked_m: Array[String] = GlobalData.record_hero_service(uid, {
			"battles_fought": 1,
			"total_kills": int(_defense_kills_by_uid.get(uid, 0)),
			"total_healed": int(_defense_healed_by_uid.get(uid, 0)),
			"near_deaths": 1,
		})
		for vid in unlocked_m:
			var vinfo_m: Dictionary = GlobalData.get_temperament_info(vid)
			report_logs.append("• [실전 습관 해금] %s → [%s] (%s)" % [
				str(hero_m.get("name", "영웅")),
				str(vinfo_m.get("name", vid)),
				str(vinfo_m.get("summary", "")),
			])

	_pending_miracle_uids.clear()
	return report_logs


func _check_battle_end() -> void:
	var wave_total: int = _get_wave_total_monsters()
	if GlobalData.wall_hp <= 0:
		_battle_state = BattleState.FINISHED
		battle_state_changed.emit(false)
		_sync_all_slots_hp_to_global()
		var lose_svc: PackedStringArray = _finalize_defense_service_and_traumas(false)
		GlobalData.outpost_weakened_stacks = 0
		GlobalData.defense_wall_atk_bonus = 0
		var lose_str: String = "패배... 성벽이 붕괴되었습니다! (처치: %d / %d)" % [_killed_count, wave_total]
		if not lose_svc.is_empty():
			lose_str += "  |  " + " / ".join(lose_svc)
		_set_status(lose_str)
		_prepare_combat_report("제%d차 성벽 방어전 패배 리포트" % GlobalData.defense_wave, "처치: %d / %d  |  성벽 붕괴" % [_killed_count, wave_total])
		if _defense_report_button != null:
			_defense_report_button.visible = true
		finish_phase_button.disabled = false
		auto_deploy_button.disabled = true
		defense_finished.emit(false)
		return

	if _spawned_count >= wave_total and _active_monsters.is_empty():
		_battle_state = BattleState.FINISHED
		battle_state_changed.emit(false)
		_sync_all_slots_hp_to_global()
		var win_svc: PackedStringArray = _finalize_defense_service_and_traumas(true)
		var def_surviving_uids: Array[int] = []
		for slot in _slots:
			if not slot["unit"].is_empty() and int(slot.get("hp", 0)) > 0:
				var suid: int = int(slot["unit"].get("uid", -1))
				if suid > 0:
					def_surviving_uids.append(suid)
		var is_monthly_boss: bool = _is_monthly_siege_boss_day()
		var wall_flawless: bool = (GlobalData.wall_hp >= GlobalData.wall_max_hp)
		var reward_mult: float = maxf(1.0, GlobalData.get_calendar_difficulty_mult(0.0))
		var base_def_exp: int = 80 + mini(120, maxi(0, GlobalData.defense_wave - 1) * 10)
		var def_exp: int = maxi(1, roundi(float(base_def_exp) * reward_mult))
		var def_gold_raw: float = (160.0 if is_monthly_boss else 110.0) * (1.0 + (reward_mult - 1.0) * 0.65)
		var def_gold_mult: float = 1.0 + maxf(0.0, GlobalData.get_relic_bonus("defense_gold_pct") + GlobalData.get_relic_bonus("loot_gold_pct"))
		var def_gold: int = maxi(1, roundi(def_gold_raw * def_gold_mult))
		var def_mat: int = 75 if is_monthly_boss else 55
		var def_fine_food: int = 2 if is_monthly_boss else 1
		var relic_wall_repair: int = maxi(0, roundi(GlobalData.get_relic_bonus("wave_end_wall_repair_flat")))
		var repaired_amt: int = 0
		if relic_wall_repair > 0 and GlobalData.wall_hp < GlobalData.wall_max_hp:
			var before_hp: int = GlobalData.wall_hp
			GlobalData.repair_wall(relic_wall_repair)
			repaired_amt = GlobalData.wall_hp - before_hp
		var eq_box: Dictionary = GlobalData.roll_defense_victory_equipment(is_monthly_boss)
		var exp_reps: Array[Dictionary] = GlobalData.grant_party_exp(def_surviving_uids, def_exp)
		var lv_notes: PackedStringArray = []
		for rep in exp_reps:
			if bool(rep.get("leveled_up", false)):
				lv_notes.append("★ %s Lv.%d 달성!" % [str(rep["hero_name"]), int(rep["new_level"])])
		GlobalData.outpost_weakened_stacks = 0
		GlobalData.defense_wall_atk_bonus = 0
		GlobalData.clear_field_dungeon_state()
		GlobalData.apply_deltas({"gold": def_gold, "materials": def_mat, "fine_food": def_fine_food})
		GlobalData.add_morale(8)
		if wall_flawless:
			GlobalData.grant_territory_unity_buff("성벽 무피해(100%) 완벽 수호", 3)
		GlobalData.record_defense_won()
		var is_final_victory: bool = TimeManager.is_final_battle_day()
		if is_monthly_boss or is_final_victory:
			GlobalData.record_boss_defeated()
		var scenario_meta_note: String = ""
		if not GlobalData.is_roguelike_mode() and (is_monthly_boss or is_final_victory):
			var meta_res: Dictionary = GlobalData.claim_scenario_monthly_boss_meta_reward(GlobalData.current_day)
			if bool(meta_res.get("granted", false)):
				SaveManager.autosave_current_run()
				scenario_meta_note = "★ [계정 메타 보상] 월말 공성 보스 격파 기념: 💎 소환석 +%d · 🧩 조각 +%d 지급! (보유: 💎 %d / 🧩 %d)" % [
					int(meta_res.get("currency", 0)),
					int(meta_res.get("shards", 0)),
					int(meta_res.get("new_gacha_currency", 0)),
					int(meta_res.get("new_upgrade_shards", 0)),
				]
		var display_def_exp: int = maxi(1, roundi(float(def_exp) * GlobalData.get_mode_exp_mult()))
		var eq_tag: String = "[%s] %s" % [str(eq_box.get("rarity", "R")), str(eq_box.get("name", "장비"))] if not eq_box.is_empty() else "없음"
		var lv_tag: String = (" | " + ", ".join(lv_notes)) if not lv_notes.is_empty() else ""
		var flawless_tag: String = " | ★ 무피해 승리(3일 영지 결속!)" if wall_flawless else ""
		var status_str: String = "디펜스 승리! 몬스터 %d마리 격퇴! (골드 +%d · 자재 +%d · 고급식량 +%d · 사기 +8 · 확정장비: %s · EXP +%d%s%s)" % [
			wave_total, def_gold, def_mat, def_fine_food, eq_tag, display_def_exp, flawless_tag, lv_tag
		]
		if not win_svc.is_empty():
			status_str += "  |  " + " / ".join(win_svc)
		_set_status(status_str)
		finish_phase_button.disabled = false
		auto_deploy_button.disabled = true
		defense_item_overlay.visible = false
		var cleared_wave: int = GlobalData.defense_wave
		GlobalData.defense_wave += 1
		defense_victory_title_label.text = (
			"🔥 제%d차 월말 공성 보스전 대승!" % cleared_wave
			if is_monthly_boss
			else "★ 제%d차 성벽 디펜스 승리!" % cleared_wave
		)
		var extra_notes: PackedStringArray = []
		if repaired_amt > 0:
			extra_notes.append("🏺 [유물 효과] 웨이브 종료 성벽 자동 수리 +%d (현재 %d/%d)" % [repaired_amt, GlobalData.wall_hp, GlobalData.wall_max_hp])
		if not scenario_meta_note.is_empty():
			extra_notes.append(scenario_meta_note)
		if wall_flawless:
			extra_notes.append("★ [성벽 무피해 100% 완벽 수호!] 3일간 영지 결속 발동 (생산 +10% · 피로도 누적 -15%)")
		if not lv_notes.is_empty():
			extra_notes.append("\n".join(lv_notes))
		if not win_svc.is_empty():
			extra_notes.append("\n".join(win_svc))
		var svc_note: String = ("\n\n" + "\n".join(extra_notes)) if not extra_notes.is_empty() else ""
		defense_victory_summary_label.text = (
			"%s (%d마리)를 완전히 격퇴했습니다!\n\n"
			+ "• 남은 성벽 내구도: %d / %d\n"
			+ "• 클라이맥스 보상: 골드 +%dG · 자재 +%d · 고급 식량 +%d · 영지 사기 +8\n"
			+ "• 확정 장비 상자: %s 즉시 획득!\n"
			+ "• 생존 영웅 EXP +%d (다음 평일 던전 지형 초기화)%s"
		) % [
			"월말 대공성전 챕터 보스 웨이브" if is_monthly_boss else "공성 웨이브",
			wave_total,
			GlobalData.wall_hp,
			GlobalData.wall_max_hp,
			def_gold,
			def_mat,
			def_fine_food,
			eq_tag,
			display_def_exp,
			svc_note,
		]
		_prepare_combat_report(
			"제%d차 %s 전투 리포트" % [cleared_wave, "월말 보스 방어전" if is_monthly_boss else "성벽 방어전"],
			"몬스터 %d마리 격퇴  |  남은 성벽 HP: %d/%d" % [wave_total, GlobalData.wall_hp, GlobalData.wall_max_hp]
		)
		if _defense_report_button != null:
			_defense_report_button.visible = true
		defense_victory_overlay.visible = not is_final_victory
		if (is_monthly_boss or _boss_defeated_this_wave) and not is_final_victory:
			GlobalData.offer_relic_draft("defense_boss")
		defense_finished.emit(true)


func _sync_all_slots_hp_to_global() -> void:
	for slot in _slots:
		if not slot["unit"].is_empty():
			_sync_slot_hp_to_global(slot, int(slot.get("hp", 0)))


func _sync_slot_hp_to_global(slot: Dictionary, slot_hp: int) -> void:
	var unit: Dictionary = slot.get("unit", {})
	if not unit.is_empty():
		unit["current_hp"] = maxi(0, slot_hp)
		if slot_hp <= 0:
			unit["is_critically_injured"] = true
	var uid: int = int(unit.get("uid", -1))
	if uid <= 0:
		return
	var hero: Dictionary = GlobalData.get_hero_by_uid(uid)
	if hero.is_empty():
		return
	var slot_max: int = maxi(1, int(slot.get("max_hp", unit.get("max_hp", 1))))
	var base_max: int = maxi(1, roundi(GlobalData.get_effective_stat(hero, "max_hp")))
	if slot_hp <= 0:
		GlobalData.set_hero_hp(uid, 0)
		GlobalData.set_hero_critically_injured(uid, true)
	else:
		var scaled: int = maxi(1, roundi(float(slot_hp) / float(slot_max) * float(base_max)))
		GlobalData.set_hero_hp(uid, mini(base_max, scaled))


func _refresh_all_ui() -> void:
	_update_hud()
	_refresh_slots_ui()
	_refresh_roster_ui()


func _update_hud() -> void:
	var wave_total: int = _get_wave_total_monsters()
	var shield_tag: String = " (+%d 보호막)" % _wall_shield if _wall_shield > 0 else ""
	wall_hp_label.text = "성벽 HP: %d / %d%s" % [GlobalData.wall_hp, GlobalData.wall_max_hp, shield_tag]
	var summon_kill_tag: String = " (+소환 %d)" % _summoned_killed_count if _summoned_killed_count > 0 else ""
	wave_info_label.text = "스폰: %d/%d  |  처치: %d/%d%s  |  활성: %d (풀 대기: %d)" % [
		_spawned_count,
		wave_total,
		_killed_count,
		wave_total,
		summon_kill_tag,
		_active_monsters.size(),
		_monster_pool.size(),
	]
	deploy_count_label.text = "배치 인원: %d / %d명" % [_get_deployed_count(), MAX_DEPLOYED_UNITS]


func _refresh_slots_ui() -> void:
	for slot in _slots:
		var btn: Button = slot["button"]
		var bg: Panel = slot["bg"]
		var unit: Dictionary = slot["unit"]
		var is_wall: bool = (slot["zone"] == ZoneType.ON_WALL)

		if unit.is_empty():
			btn.text = "성벽 위\n(사거리↑/면역)" if is_wall else "성벽 밖\n(최대 3저지)"
			btn.icon = null
			var empty_col: Color = COLOR_SLOT_WALL_EMPTY if is_wall else COLOR_SLOT_OUTSIDE_EMPTY
			bg.add_theme_stylebox_override("panel", AssetManager.make_panel_style(empty_col, Color(0.28, 0.34, 0.44, 0.7), 8, 1, 0))
			continue

		btn.icon = AssetManager.get_hero_sprite(unit)
		var flash: bool = float(slot["flash_timer"]) > 0.0
		var heal_flash: bool = float(slot["heal_flash_timer"]) > 0.0
		var fill_col: Color
		var border_col: Color = DataManager.get_rarity_color(DataManager.normalize_rarity(unit.get("rarity", "N")))
		if heal_flash:
			fill_col = COLOR_SLOT_HEAL_FLASH.darkened(0.2)
			border_col = Color(0.45, 1.0, 0.80)
		elif flash:
			fill_col = COLOR_SLOT_FLASH.darkened(0.25)
			border_col = Color(1.0, 0.90, 0.40)
		else:
			fill_col = (COLOR_SLOT_WALL_OCCUPIED if is_wall else COLOR_SLOT_OUTSIDE_OCCUPIED).darkened(0.25)
		bg.add_theme_stylebox_override("panel", AssetManager.make_panel_style(fill_col, border_col, 8, 2 if bool(unit.get("is_named", false)) else 1, 0))

		var heal_power: int = int(unit.get("heal_power", 0))
		var eff_ad: int = roundi(StatusEffectManager.get_effective_stat(slot, "ad"))
		var eff_ap: int = roundi(StatusEffectManager.get_effective_stat(slot, "ap"))
		var slot_mp: int = int(slot.get("mana", 0))
		var slot_max_mp: int = maxi(0, roundi(StatusEffectManager.get_effective_stat(slot, "max_mana")))
		var shield_val: int = StatusEffectManager.get_total_shield(slot)
		var shield_txt: String = " (+%d)" % shield_val if shield_val > 0 else ""
		var mp_tag: String = " | MP %d/%d" % [slot_mp, slot_max_mp] if slot_max_mp > 0 else ""
		var elem_short: String = DataManager.get_element_name(str(unit.get("element", "FIRE"))).left(2)
		if is_wall:
			var is_med: bool = (str(slot.get("class_group", "")) == "의료" or str(unit.get("role", "")) == "힐러")
			var stat_str: String = "HEAL %d · AP %d" % [heal_power, eff_ap] if is_med else "AD %d · AP %d" % [eff_ad, eff_ap]
			btn.text = "[%s] %s\n%s\n[성벽위·면역]%s" % [elem_short, unit["name"], stat_str, mp_tag]
		else:
			var blocked_cnt: int = (slot["blocked_monsters"] as Array).size()
			var max_blk: int = int(slot.get("max_block", MAX_BLOCK_COUNT))
			btn.text = "[%s] %s\nHP %d/%d%s\n저지 %d/%d%s" % [
				elem_short,
				unit["name"],
				slot["hp"],
				slot["max_hp"],
				shield_txt,
				blocked_cnt,
				max_blk,
				mp_tag,
			]


func _refresh_roster_ui() -> void:
	for member in _roster:
		var r_id: int = int(member["id"])
		var btn: Button = _roster_buttons[r_id]
		var deployed: bool = _is_roster_member_deployed(r_id)
		var selected: bool = (_selected_roster_id == r_id)
		var is_down: bool = int(member.get("current_hp", 1)) <= 0
		var is_crit_inj: bool = bool(member.get("is_critically_injured", false))
		var is_exhausted: bool = bool(member.get("is_exhausted", false))
		var is_tired: bool = bool(member.get("is_tired", false))

		var tag: String = ""
		if is_crit_inj:
			tag = " [중상]"
		elif is_down:
			tag = " [전투불능]"
		elif is_exhausted:
			tag = " [탈진]"
		elif deployed:
			tag = " [배치됨]"
		elif selected:
			tag = " [선택됨]"
		elif is_tired:
			tag = " [지침]"

		var stat_text: String = "HEAL %d · AP %d" % [int(member["heal_power"]), int(member.get("ap", member.get("atk", 15)))] if str(member.get("role", "")) == "힐러" or str(member.get("class_group", "")) == "의료" else "AD %d · AP %d" % [int(member.get("ad", member.get("atk", 15))), int(member.get("ap", member.get("atk", 15)))]
		var rarity: String = DataManager.normalize_rarity(member.get("rarity", "N"))
		var lv_prefix: String = "Lv.%d " % int(member.get("level", 1)) if int(member.get("level", 1)) > 1 else ""
		var elem_name: String = DataManager.get_element_name(str(member.get("element", "FIRE")))
		var zone_badge: String = str(member.get("defense_zone", "성벽밖"))
		btn.text = "[%s] %s%s%s\n[%s·%s] %s %s" % [
			rarity,
			lv_prefix,
			member["name"],
			tag,
			elem_name,
			zone_badge,
			member.get("role_category", "전위"),
			stat_text,
		]
		btn.disabled = deployed or is_down or is_exhausted or is_crit_inj
		btn.modulate = Color(1.0, 0.9, 0.45) if selected else Color.WHITE


func _set_status(msg: String) -> void:
	status_label.text = msg


# ==========================================
# 디펜스 전술 아이템 / 포션 사용
# ==========================================
func _sync_defense_item_button() -> void:
	if not is_node_ready():
		return
	var combat_items: Array[Dictionary] = GlobalData.get_owned_items(true, false)
	defense_item_button.disabled = combat_items.is_empty()
	defense_item_button.text = "아이템 (%d종)" % combat_items.size() if not combat_items.is_empty() else "아이템 (없음)"


func _on_defense_item_button_pressed() -> void:
	if _battle_state == BattleState.FINISHED:
		return
	_refresh_defense_item_overlay()
	defense_item_overlay.visible = true


func _close_defense_item_overlay() -> void:
	defense_item_overlay.visible = false


func _close_defense_victory_overlay() -> void:
	defense_victory_overlay.visible = false


func _refresh_defense_item_overlay() -> void:
	GlobalData.clear_children(defense_items_vbox)

	var owned: Array[Dictionary] = GlobalData.get_owned_items(true, false)
	if owned.is_empty():
		var empty_lbl := Label.new()
		empty_lbl.text = "전투 중 사용할 수 있는 아이템이 없습니다."
		defense_items_vbox.add_child(empty_lbl)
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
			DataManager.format_target_scope_korean(str(it.get("target_scope", "ALL_ALLIES"))),
		]
		row.add_child(lbl)
		var inspect_cb := func() -> void: GlobalData.show_item_detail_popup(it_copy, false)
		GlobalData.bind_inspect_interaction(card, inspect_cb)
		row.add_child(GlobalData.create_inspect_icon_button(inspect_cb))
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(96, 36)
		btn.text = "사용"
		AssetManager.style_cta_button(btn, "emerald", 6)
		btn.pressed.connect(_on_defense_use_item_pressed.bind(iid))
		row.add_child(btn)
		defense_items_vbox.add_child(card)


func _on_defense_use_item_pressed(item_id: String) -> void:
	var item: Dictionary = DataManager.get_item(item_id)
	if item.is_empty():
		return
	var itype: String = str(item.get("item_type", "HEAL_HP"))
	var pwr: float = float(item.get("power", 30.0))
	var dur_sec: float = float(maxi(1, int(item.get("duration", 3)))) * 3.0
	var iname: String = str(item.get("name", item_id))

	if itype == "REVIVE_ALLY":
		_set_status("[%s]은(는) 오펜스 전투 또는 던전 탐험 가방에서 쓰러진 영웅에게 사용할 수 있습니다." % iname)
		return
	if itype == "REPAIR_WALL":
		if GlobalData.wall_hp >= GlobalData.wall_max_hp:
			_set_status("성벽 내구도가 이미 최대입니다.")
			return
		if not GlobalData.consume_item(item_id, 1):
			return
		var rep_amt: int = maxi(10, int(round(pwr)))
		GlobalData.repair_wall(rep_amt)
		_set_status("[아이템: %s] 성벽 내구도 +%d 긴급 수리 완료! (%d/%d)" % [iname, rep_amt, GlobalData.wall_hp, GlobalData.wall_max_hp])
		defense_item_overlay.visible = false
		_sync_defense_item_button()
		return
	if itype == "OVERDRIVE_TOWERS":
		if not GlobalData.consume_item(item_id, 1):
			return
		_base_tower_cd = 0.0
		for i in range(_custom_tower_cds.size()):
			_custom_tower_cds[i] = 0.0
		_tower_overdrive_timer = maxf(_tower_overdrive_timer, float(maxi(4, int(round(pwr)))))
		_set_status("[아이템: %s] %.0f초간 전 성벽 포탑 과부하(공격속도 +100%%) 및 쿨타임 초기화!" % [iname, _tower_overdrive_timer])
		defense_item_overlay.visible = false
		_sync_defense_item_button()
		return
	if itype == "DAMAGE_ENEMY" or itype == "STUN_ENEMIES":
		var living_monsters: Array[DefenseMonster] = []
		for m in _active_monsters:
			if m.is_active and m.hp > 0:
				living_monsters.append(m)
		if living_monsters.is_empty():
			_set_status("현재 전장에 활성화된 적이 없어 [%s]을(를) 사용할 수 없습니다." % iname)
			return
		if not GlobalData.consume_item(item_id, 1):
			return
		var dmg_amt: int = maxi(1, int(round(pwr)))
		for m in living_monsters:
			var item_hit_pos: Vector2 = m.position
			m.take_damage(dmg_amt)
			_spawn_defense_damage_float(item_hit_pos, dmg_amt)
			if itype == "STUN_ENEMIES" and m.is_active and m.hp > 0:
				StatusEffectManager.apply_effect(m.combat_state, "SLOW", 0.40, dur_sec, {"name": iname})
				StatusEffectManager.apply_effect(m.combat_state, "STUN", 1.0, 2.5, {"name": iname})
		if itype == "STUN_ENEMIES":
			_set_status("[아이템: %s] 활성 적 %d마리에게 %d 피해 + 기절·둔화 함정 발동!" % [iname, living_monsters.size(), dmg_amt])
		else:
			_set_status("[아이템: %s] 활성 적 %d마리에게 %d 화염 폭격 피해!" % [iname, living_monsters.size(), dmg_amt])
	else:
		var deployed_slots: Array[Dictionary] = []
		for s in _slots:
			if not s["unit"].is_empty() and int(s["hp"]) > 0:
				deployed_slots.append(s)
		if deployed_slots.is_empty():
			_set_status("배치된 살아있는 아군 영웅이 없어 [%s]을(를) 사용할 수 없습니다." % iname)
			return
		if not GlobalData.consume_item(item_id, 1):
			return

		match itype:
			"HEAL_HP":
				var best_slot: Dictionary = deployed_slots[0]
				var best_ratio: float = 999.0
				for s in deployed_slots:
					var ratio: float = float(s["hp"]) / maxf(1.0, float(s["max_hp"]))
					if ratio < best_ratio:
						best_ratio = ratio
						best_slot = s
				heal_deployed_slot(best_slot, int(round(pwr)))
				if str(item.get("rarity", "N")) != "N":
					StatusEffectManager.clear_debuffs(best_slot)
				_set_status("[아이템: %s] %s 체력 +%d 회복!" % [iname, str(best_slot["name"]), int(round(pwr))])
			"HEAL_ALL_HP":
				for s in deployed_slots:
					heal_deployed_slot(s, int(round(pwr)))
				_set_status("[아이템: %s] 배치된 아군 전원(%d명) 체력 +%d 회복!" % [iname, deployed_slots.size(), int(round(pwr))])
			"RESTORE_MANA":
				var low_mp_slot: Dictionary = deployed_slots[0]
				var low_ratio: float = 999.0
				for s in deployed_slots:
					var sm: int = maxi(1, roundi(StatusEffectManager.get_effective_stat(s, "max_mana")))
					var r: float = float(s.get("mana", 0)) / float(sm)
					if r < low_ratio:
						low_ratio = r
						low_mp_slot = s
				var m_max: int = maxi(0, roundi(StatusEffectManager.get_effective_stat(low_mp_slot, "max_mana")))
				low_mp_slot["mana"] = mini(m_max, int(low_mp_slot.get("mana", 0)) + int(round(pwr)))
				_spawn_defense_text(low_mp_slot["world_pos"], "+%d MP" % int(round(pwr)), "SHIELD")
				_set_status("[아이템: %s] %s 마나 +%d 회복!" % [iname, str(low_mp_slot["name"]), int(round(pwr))])
			"RESTORE_ALL_MANA":
				for s in deployed_slots:
					var m_max: int = maxi(0, roundi(StatusEffectManager.get_effective_stat(s, "max_mana")))
					s["mana"] = mini(m_max, int(s.get("mana", 0)) + int(round(pwr)))
					_spawn_defense_text(s["world_pos"], "+%d MP" % int(round(pwr)), "SHIELD")
				_set_status("[아이템: %s] 배치된 아군 전원(%d명) 마나 +%d 회복!" % [iname, deployed_slots.size(), int(round(pwr))])
			"RESTORE_HP_MANA":
				var best_hm_slot: Dictionary = deployed_slots[0]
				heal_deployed_slot(best_hm_slot, int(round(pwr)))
				var hm_max: int = maxi(0, roundi(StatusEffectManager.get_effective_stat(best_hm_slot, "max_mana")))
				best_hm_slot["mana"] = mini(hm_max, int(best_hm_slot.get("mana", 0)) + int(round(pwr * 0.7)))
				_set_status("[아이템: %s] %s 체력·마나 회복!" % [iname, str(best_hm_slot["name"])])
			"BUFF_MANA_REGEN":
				for s in deployed_slots:
					StatusEffectManager.apply_effect(s, "BUFF_MANA_REGEN", pwr, dur_sec, s)
					StatusEffectManager.apply_effect(s, "BUFF_AP", 0.15, dur_sec, s)
				_set_status("[아이템: %s] 아군 전원 마나 재생 +%d & AP +15%% (%.0f초)!" % [iname, int(round(pwr)), dur_sec])
			"BUFF_ATK", "BUFF_DEF":
				for s in deployed_slots:
					StatusEffectManager.apply_effect(s, itype, pwr, dur_sec, s)
				_set_status("[아이템: %s] 아군 전원 %s +%.0f%% (%.0f초)!" % [iname, StatusEffectManager.get_effect_label(itype), pwr * 100.0, dur_sec])
			"SHIELD_ALL":
				for s in deployed_slots:
					StatusEffectManager.clear_debuffs(s)
					var sh_amt: int = int(round(pwr))
					StatusEffectManager.add_flat_shield(s, sh_amt, dur_sec, iname)
					_spawn_defense_text(s["world_pos"], "보호막 +%d" % sh_amt, "SHIELD")
				_set_status("[아이템: %s] 아군 전원 상태이상 정화 및 보호막 +%d!" % [iname, int(round(pwr))])
			"CLEANSE":
				for s in deployed_slots:
					StatusEffectManager.clear_debuffs(s)
					heal_deployed_slot(s, int(round(pwr)))
				_set_status("[아이템: %s] 배치된 아군 전원 상태이상 정화 완료!" % iname)

	defense_item_overlay.visible = false
	_sync_defense_item_button()


# ==========================================
# 유물 HUD 바 · 보스 전용 HUD/배너 · 4종 패턴 · 공용 전투 리포트
# ==========================================
func _refresh_relic_bar() -> void:
	if _relic_bar_hbox != null and is_instance_valid(_relic_bar_hbox):
		GlobalData.populate_relic_hud_bar(_relic_bar_hbox, "없음")


func _build_boss_hud_and_banner() -> void:
	var hud_vbox_slot: Node = get_node_or_null("MainVBox/HudPanel/HudMargin/HudVBox")
	if _boss_hud_panel == null:
		_boss_hud_panel = PanelContainer.new()
		_boss_hud_panel.name = "BossHudPanel"
		if hud_vbox_slot != null and hud_vbox_slot is VBoxContainer:
			_boss_hud_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		else:
			_boss_hud_panel.anchor_left = 0.5
			_boss_hud_panel.anchor_right = 0.5
			_boss_hud_panel.anchor_top = 0.0
			_boss_hud_panel.anchor_bottom = 0.0
			_boss_hud_panel.offset_left = -310.0
			_boss_hud_panel.offset_right = 310.0
			_boss_hud_panel.offset_top = 4.0
			_boss_hud_panel.offset_bottom = 70.0
			_boss_hud_panel.z_index = 25
		_boss_hud_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_boss_hud_panel.add_theme_stylebox_override(
			"panel",
			AssetManager.make_panel_style(Color(0.10, 0.05, 0.08, 0.94), Color(0.96, 0.34, 0.28, 0.96), 6, 2, 0)
		)
		var mg := MarginContainer.new()
		mg.mouse_filter = Control.MOUSE_FILTER_IGNORE
		mg.add_theme_constant_override("margin_left", 10)
		mg.add_theme_constant_override("margin_top", 4)
		mg.add_theme_constant_override("margin_right", 10)
		mg.add_theme_constant_override("margin_bottom", 4)
		_boss_hud_panel.add_child(mg)

		var vb := VBoxContainer.new()
		vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		vb.add_theme_constant_override("separation", 3)
		mg.add_child(vb)

		var hdr := HBoxContainer.new()
		hdr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hdr.add_theme_constant_override("separation", 8)
		vb.add_child(hdr)

		_boss_elem_badge = Label.new()
		_boss_elem_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_boss_elem_badge.add_theme_font_size_override("font_size", 12)
		hdr.add_child(_boss_elem_badge)

		_boss_name_label = Label.new()
		_boss_name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_boss_name_label.clip_text = true
		_boss_name_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		_boss_name_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_boss_name_label.add_theme_font_size_override("font_size", 13)
		_boss_name_label.modulate = Color(1.0, 0.88, 0.72)
		hdr.add_child(_boss_name_label)

		_boss_phase_badge = Label.new()
		_boss_phase_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_boss_phase_badge.add_theme_font_size_override("font_size", 12)
		_boss_phase_badge.modulate = Color(1.0, 0.55, 0.45)
		hdr.add_child(_boss_phase_badge)

		# 보스 대형 HP 바 + 보호막 오버레이 + 2페이즈 경계 눈금
		_boss_hp_bg = Control.new()
		_boss_hp_bg.custom_minimum_size = Vector2(0, 16)
		_boss_hp_bg.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_boss_hp_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
		vb.add_child(_boss_hp_bg)

		var bg_rect := ColorRect.new()
		bg_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
		bg_rect.color = Color(0.08, 0.06, 0.10, 0.96)
		bg_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_boss_hp_bg.add_child(bg_rect)

		_boss_hp_fill = ColorRect.new()
		_boss_hp_fill.anchor_left = 0.0
		_boss_hp_fill.anchor_top = 0.0
		_boss_hp_fill.anchor_bottom = 1.0
		_boss_hp_fill.anchor_right = 1.0
		_boss_hp_fill.color = Color(0.86, 0.18, 0.22, 1.0)
		_boss_hp_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_boss_hp_bg.add_child(_boss_hp_fill)

		_boss_shield_fill = ColorRect.new()
		_boss_shield_fill.anchor_left = 0.0
		_boss_shield_fill.anchor_top = 0.0
		_boss_shield_fill.anchor_bottom = 0.35
		_boss_shield_fill.anchor_right = 0.0
		_boss_shield_fill.color = Color(0.32, 0.88, 1.0, 0.92)
		_boss_shield_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_boss_hp_bg.add_child(_boss_shield_fill)

		_boss_enrage_tick = ColorRect.new()
		_boss_enrage_tick.anchor_left = 0.5
		_boss_enrage_tick.anchor_right = 0.5
		_boss_enrage_tick.anchor_top = 0.0
		_boss_enrage_tick.anchor_bottom = 1.0
		_boss_enrage_tick.offset_left = -1.5
		_boss_enrage_tick.offset_right = 1.5
		_boss_enrage_tick.color = Color(1.0, 0.92, 0.35, 0.95)
		_boss_enrage_tick.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_boss_hp_bg.add_child(_boss_enrage_tick)

		_boss_hp_text = Label.new()
		_boss_hp_text.set_anchors_preset(Control.PRESET_FULL_RECT)
		_boss_hp_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_boss_hp_text.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		_boss_hp_text.clip_text = true
		_boss_hp_text.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		_boss_hp_text.add_theme_font_size_override("font_size", 11)
		_boss_hp_text.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_boss_hp_bg.add_child(_boss_hp_text)

		# 다음 패턴 차지 예고 게이지
		var ch_hb := HBoxContainer.new()
		ch_hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ch_hb.add_theme_constant_override("separation", 8)
		vb.add_child(ch_hb)

		_boss_charge_label = Label.new()
		_boss_charge_label.custom_minimum_size = Vector2(210, 0)
		_boss_charge_label.clip_text = true
		_boss_charge_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		_boss_charge_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_boss_charge_label.add_theme_font_size_override("font_size", 11)
		_boss_charge_label.modulate = Color(1.0, 0.84, 0.44)
		ch_hb.add_child(_boss_charge_label)

		_boss_charge_bar = ProgressBar.new()
		_boss_charge_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_boss_charge_bar.custom_minimum_size = Vector2(0, 10)
		_boss_charge_bar.min_value = 0.0
		_boss_charge_bar.max_value = 100.0
		_boss_charge_bar.show_percentage = false
		_boss_charge_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_boss_charge_bar.add_theme_stylebox_override("background", AssetManager.make_panel_style(Color(0.06, 0.06, 0.10, 0.95), Color(0.32, 0.28, 0.36, 0.7), 3, 1, 0))
		_boss_charge_bar.add_theme_stylebox_override("fill", AssetManager.make_panel_style(Color(1.0, 0.62, 0.18, 1.0), Color(1.0, 0.85, 0.45, 1.0), 3, 0, 0))
		ch_hb.add_child(_boss_charge_bar)

		_boss_hud_panel.visible = false
		if hud_vbox_slot != null and hud_vbox_slot is VBoxContainer:
			hud_vbox_slot.add_child(_boss_hud_panel)
		else:
			battlefield.add_child(_boss_hud_panel)

	if _boss_banner_panel == null:
		_boss_banner_panel = PanelContainer.new()
		_boss_banner_panel.name = "BossAlertBannerPanel"
		_boss_banner_panel.anchor_left = 0.5
		_boss_banner_panel.anchor_right = 0.5
		_boss_banner_panel.anchor_top = 0.0
		_boss_banner_panel.anchor_bottom = 0.0
		_boss_banner_panel.offset_left = -310.0
		_boss_banner_panel.offset_right = 310.0
		_boss_banner_panel.offset_top = 6.0 if (hud_vbox_slot != null and hud_vbox_slot is VBoxContainer) else 76.0
		_boss_banner_panel.offset_bottom = 58.0 if (hud_vbox_slot != null and hud_vbox_slot is VBoxContainer) else 128.0
		_boss_banner_panel.z_index = 28
		_boss_banner_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_boss_banner_panel.add_theme_stylebox_override(
			"panel",
			AssetManager.make_panel_style(Color(0.14, 0.04, 0.06, 0.94), Color(1.0, 0.42, 0.24, 0.98), 8, 2, 0)
		)
		var bmg := MarginContainer.new()
		bmg.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bmg.add_theme_constant_override("margin_left", 12)
		bmg.add_theme_constant_override("margin_top", 5)
		bmg.add_theme_constant_override("margin_right", 12)
		bmg.add_theme_constant_override("margin_bottom", 5)
		_boss_banner_panel.add_child(bmg)
		var bvb := VBoxContainer.new()
		bvb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bvb.add_theme_constant_override("separation", 2)
		bmg.add_child(bvb)
		_boss_banner_title = Label.new()
		_boss_banner_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_boss_banner_title.clip_text = true
		_boss_banner_title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		_boss_banner_title.add_theme_font_size_override("font_size", 15)
		_boss_banner_title.modulate = Color(1.0, 0.82, 0.36)
		_boss_banner_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bvb.add_child(_boss_banner_title)
		_boss_banner_detail = Label.new()
		_boss_banner_detail.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_boss_banner_detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_boss_banner_detail.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_boss_banner_detail.add_theme_font_size_override("font_size", 11)
		_boss_banner_detail.modulate = Color(0.96, 0.88, 0.86)
		_boss_banner_detail.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bvb.add_child(_boss_banner_detail)
		_boss_banner_panel.visible = false
		battlefield.add_child(_boss_banner_panel)


func _show_boss_entrance_banner(boss: DefenseMonster, is_final_day: bool, lane: int) -> void:
	var title_prefix: String = "🔥 최종 결전 보스 강림!" if is_final_day else "🔥 월말 공성 보스 출현!"
	var full_name: String = ("«%s» %s" % [boss.boss_title, boss.enemy_name]) if not boss.boss_title.is_empty() else boss.enemy_name
	var elem_txt: String = DataManager.get_element_badge_text(boss.element)
	var pat_short: PackedStringArray = []
	for pk in boss.boss_config.get("defense_patterns", []):
		match str(pk):
			"SUMMON_ESCORT": pat_short.append("호위소환")
			"WALL_SLAM_CHARGE": pat_short.append("성벽강타(차지저지)")
			"LANE_ROAR_DEBUFF": pat_short.append("레인포효")
			"SELF_BARRIER": pat_short.append("보호막(파괴경직)")
	var detail: String = "%s [%s · %d번 레인]  |  패턴: %s  |  CC저항 %d%%" % [
		full_name,
		elem_txt,
		lane + 1,
		" · ".join(pat_short),
		roundi(float(boss.boss_config.get("cc_resist", 0.5)) * 100.0),
	]
	_show_boss_alert_banner(title_prefix, detail, Color(1.0, 0.36, 0.24, 1.0))
	_spawn_defense_text(Vector2(1480.0, boss.position.y), title_prefix, "CRIT")
	_set_status("%s %s" % [title_prefix, detail])


func _show_boss_alert_banner(title: String, detail: String, border_col: Color = Color(1.0, 0.34, 0.28, 1.0)) -> void:
	if _boss_banner_panel == null:
		return
	_boss_banner_panel.add_theme_stylebox_override(
		"panel",
		AssetManager.make_panel_style(Color(0.12, 0.05, 0.08, 0.96), border_col, 10, 2, 0)
	)
	_boss_banner_title.text = title
	_boss_banner_detail.text = detail
	_boss_banner_panel.visible = true
	_boss_banner_timer = 4.2


func _update_boss_hud() -> void:
	if _boss_hud_panel == null:
		return
	if _active_boss == null or not is_instance_valid(_active_boss) or not _active_boss.is_active or _active_boss.hp <= 0:
		_boss_hud_panel.visible = false
		return
	_boss_hud_panel.visible = true
	var boss: DefenseMonster = _active_boss
	var full_name: String = ("«%s» %s" % [boss.boss_title, boss.enemy_name]) if not boss.boss_title.is_empty() else boss.enemy_name
	_boss_name_label.text = full_name
	_boss_elem_badge.text = "[%s]" % DataManager.get_element_badge_text(boss.element)
	_boss_elem_badge.modulate = DataManager.get_element_color(boss.element).lightened(0.30)
	_boss_phase_badge.text = "🔥 2페이즈 광폭!" if boss.is_enraged else "1페이즈 · %d레인" % (boss.lane_index + 1)
	_boss_phase_badge.modulate = Color(1.0, 0.32, 0.26) if boss.is_enraged else Color(0.92, 0.82, 0.56)

	var hp_ratio: float = clampf(float(boss.hp) / float(maxi(1, boss.max_hp)), 0.0, 1.0)
	_boss_hp_fill.anchor_right = hp_ratio
	_boss_hp_fill.color = Color(0.98, 0.22, 0.16, 1.0) if boss.is_enraged else Color(0.84, 0.18, 0.26, 1.0)

	var enrage_ratio: float = clampf(float(boss.boss_config.get("enrage_hp_ratio", 0.5)), 0.1, 0.9)
	_boss_enrage_tick.anchor_left = enrage_ratio
	_boss_enrage_tick.anchor_right = enrage_ratio

	var sh: int = StatusEffectManager.get_total_shield(boss.combat_state)
	var sh_ratio: float = clampf(float(sh) / float(maxi(1, boss.max_hp)), 0.0, 1.0)
	_boss_shield_fill.anchor_right = sh_ratio
	_boss_hp_text.text = "HP %d / %d (%.0f%%)%s" % [
		boss.hp, boss.max_hp, hp_ratio * 100.0, ("  |  🛡 보호막 %d" % sh) if sh > 0 else ""
	]

	if boss.charging_pattern == "WALL_SLAM_CHARGE" and boss.charge_duration > 0.0:
		var prog: float = clampf(1.0 - (boss.charge_timer / boss.charge_duration), 0.0, 1.0) * 100.0
		_boss_charge_bar.value = prog
		_boss_charge_label.text = "⚠ 성벽 강타 차지! 저지: %d/%d" % [boss.charge_damage_taken, boss.charge_break_threshold]
		_boss_charge_label.modulate = Color(1.0, 0.38, 0.26)
	else:
		var pat_cd_max: float = maxf(1.0, float(boss.boss_config.get("defense_pattern_cooldown", 8.5)))
		var cd_prog: float = clampf(1.0 - (boss.pattern_cd / pat_cd_max), 0.0, 1.0) * 100.0
		var pats: Array = boss.boss_config.get("defense_patterns", [])
		var next_pk: String = str(pats[boss.pattern_index % pats.size()]) if not pats.is_empty() else ""
		var next_kr: String = "특수 패턴"
		match next_pk:
			"SUMMON_ESCORT": next_kr = "호위 소환"
			"WALL_SLAM_CHARGE": next_kr = "성벽 강타 차지"
			"LANE_ROAR_DEBUFF": next_kr = "전선 포효"
			"SELF_BARRIER": next_kr = "보스 보호막"
		_boss_charge_bar.value = cd_prog
		_boss_charge_label.text = "다음 패턴 예고: %s (%.1fs)" % [next_kr, maxf(0.0, boss.pattern_cd)]
		_boss_charge_label.modulate = Color(1.0, 0.84, 0.44)


func _process_boss_behavior(boss: DefenseMonster, sim_dt: float) -> void:
	# 1) 2페이즈 광폭화 체크
	var enrage_ratio: float = clampf(float(boss.boss_config.get("enrage_hp_ratio", 0.5)), 0.1, 0.9)
	if not boss.is_enraged and (float(boss.hp) / float(maxi(1, boss.max_hp))) <= enrage_ratio:
		boss.trigger_enrage()
		var atk_m: float = float(boss.boss_config.get("enrage_atk_mult", 1.35))
		var spd_m: float = float(boss.boss_config.get("enrage_spd_mult", 1.25))
		_spawn_defense_text(boss.position + Vector2(0, -28), "🔥 광폭화!", "CRIT")
		if SoundManager != null:
			SoundManager.play_sfx("boss_warn")
			SoundManager.trigger_camera_shake(self, 9.0, 0.25)
		_show_boss_alert_banner(
			"🔥 보스 2페이즈 광폭화!",
			"%s이(가) 분노했습니다! (공격력 ×%.2f · 이동속도 ×%.2f)" % [boss.enemy_name, atk_m, spd_m],
			Color(1.0, 0.18, 0.16, 1.0)
		)

	# 2) 진행 중인 차지 패턴 처리 (WALL_SLAM_CHARGE)
	if boss.charging_pattern == "WALL_SLAM_CHARGE":
		boss.charge_timer -= sim_dt
		if boss.charge_timer <= 0.0:
			boss.charging_pattern = ""
			boss.charge_timer = 0.0
			boss.charge_duration = 0.0
			boss.set_visual_charge_highlight(false)
			_execute_boss_wall_slam(boss)
			boss.pattern_cd = float(boss.boss_config.get("defense_pattern_cooldown", 8.5)) * (0.82 if boss.is_enraged else 1.0)
		return

	# 3) 주기적 보스 패턴 쿨다운
	boss.pattern_cd -= sim_dt
	if boss.pattern_cd > 0.0:
		return

	var pats: Array = boss.boss_config.get("defense_patterns", [])
	if pats.is_empty():
		boss.pattern_cd = 9.0
		return
	var pat_key: String = str(pats[boss.pattern_index % pats.size()])
	boss.pattern_index += 1
	var next_cd: float = float(boss.boss_config.get("defense_pattern_cooldown", 8.5)) * (0.82 if boss.is_enraged else 1.0)

	match pat_key:
		"SUMMON_ESCORT":
			var escort_cnt: int = 3 if boss.is_enraged else 2
			var escort_hp: int = maxi(35, roundi(float(boss.max_hp) * 0.13))
			var escort_atk: int = maxi(6, roundi(float(boss.atk) * 0.45))
			var escort_spd: float = minf(135.0, boss.move_speed * 1.25)
			var escort_col: Color = DataManager.get_element_color(boss.element)
			for i in range(escort_cnt):
				var em: DefenseMonster = _acquire_monster()
				if em == null:
					break
				var target_lane: int = clampi(boss.lane_index + (i - 1), 0, LANE_COUNT - 1)
				var sp_x: float = minf(_get_spawn_x() - 40.0, boss.position.x + 36.0 + float(i) * 18.0)
				var sp_pos := Vector2(sp_x, _get_lane_y(target_lane))
				em.activate(_next_monster_id, sp_pos, target_lane, escort_hp, escort_spd, escort_atk, escort_col, maxi(4, int(boss.def * 0.5)), boss.element, "", "NORMAL", "", boss.category, "SWARMER", "", false, true, "NORMAL", "보스 호위병")
				_next_monster_id += 1
			_spawn_defense_text(boss.position, "⚔ 호위 소환 (%d기)!" % escort_cnt, "CRIT")
			_set_status("🔥 [보스 패턴] %s이(가) 호위 몬스터 %d기를 소환했습니다!" % [boss.enemy_name, escort_cnt])
			boss.pattern_cd = next_cd
		"WALL_SLAM_CHARGE":
			boss.charging_pattern = "WALL_SLAM_CHARGE"
			boss.charge_duration = 3.2
			boss.charge_timer = 3.2
			boss.charge_damage_taken = 0
			boss.charge_break_threshold = maxi(45, roundi(float(boss.max_hp) * 0.10))
			boss.set_visual_charge_highlight(true)
			if SoundManager != null:
				SoundManager.play_sfx("boss_warn")
			_spawn_defense_text(boss.position, "⚠ 성벽 강타 차지!", "CRIT")
			_set_status("⚠ [보스 차지] %s이(가) 성벽 강타를 준비 중! 3.2초 내 피해 %d 누적으로 저지하세요!" % [boss.enemy_name, boss.charge_break_threshold])
		"LANE_ROAR_DEBUFF":
			var affected: int = 0
			for s in _slots:
				if s["unit"].is_empty() or int(s["hp"]) <= 0:
					continue
				if absi(int(s.get("lane", 0)) - boss.lane_index) <= 1:
					StatusEffectManager.apply_effect(s, "SLOW", 0.35, 4.5, boss.combat_state)
					_spawn_defense_text(s["world_pos"], "포효: 공속↓", "DEBUFF")
					affected += 1
			_spawn_defense_text(boss.position, "📢 전선 포효!", "CRIT")
			_set_status("📢 [보스 패턴] %s의 포효로 인접 레인 아군 %d명의 공격속도가 4.5초간 감소했습니다!" % [boss.enemy_name, affected])
			boss.pattern_cd = next_cd
		"SELF_BARRIER":
			var sh_amt: int = maxi(60, roundi(float(boss.max_hp) * (0.18 if boss.is_enraged else 0.15)))
			StatusEffectManager.add_flat_shield(boss.combat_state, sh_amt, 12.0, "보스 보호막")
			boss.barrier_active = true
			boss.barrier_max = sh_amt
			boss._update_hp_bar()
			_spawn_defense_text(boss.position, "🛡 보호막 +%d!" % sh_amt, "SHIELD")
			_set_status("🛡 [보스 패턴] %s이(가) 보호막 %d을 전개했습니다! 파괴 시 짧은 경직 유발!" % [boss.enemy_name, sh_amt])
			boss.pattern_cd = next_cd
		_:
			boss.pattern_cd = next_cd


func _execute_boss_wall_slam(boss: DefenseMonster) -> void:
	var slam_wall_dmg: int = _apply_wall_damage(float(boss.atk) * 2.2, true)
	if SoundManager != null:
		SoundManager.play_sfx("crit", 1.15)
		SoundManager.trigger_camera_shake(self, 13.0, 0.32)
	_spawn_defense_text(Vector2(WALL_X + 20.0, _get_lane_y(boss.lane_index)), "💥 성벽 강타 -%d!" % slam_wall_dmg, "CRIT")
	for s in _slots:
		if s["zone"] != ZoneType.OUTSIDE_WALL or s["unit"].is_empty() or int(s["hp"]) <= 0:
			continue
		if absi(int(s.get("lane", 0)) - boss.lane_index) <= 1:
			var hero_hit: int = maxi(8, roundi(float(boss.atk) * 1.05))
			StatusEffectManager.apply_damage_with_shield(s, hero_hit)
			_record_defense_damage_taken(s, hero_hit)
			StatusEffectManager.apply_effect(s, "STUN", 1.0, 1.8, boss.combat_state)
			_spawn_defense_text(s["world_pos"], "충격 경직 -%d" % hero_hit, "CRIT")
			if int(s["hp"]) <= 0 and not _try_slot_miracle_survival(s):
				_sync_slot_hp_to_global(s, 0)
				_clear_slot(s)
				_refresh_roster_ui()
	_set_status("💥 [성벽 강타!] %s의 강타로 성벽 피해 -%d 및 전열 영웅 경직!" % [boss.enemy_name, slam_wall_dmg])


func _on_boss_charge_interrupted(boss: DefenseMonster) -> void:
	StatusEffectManager.apply_effect(boss.combat_state, "STUN", 1.0, 2.5, {"name": "차지 저지", "_bypass_cc_resist": true})
	StatusEffectManager.apply_effect(boss.combat_state, "SHOCK", 0.25, 4.0, {"name": "차지 저지", "_bypass_cc_resist": true})
	_spawn_defense_text(boss.position, "★ 차지 저지! 그로기!", "BUFF")
	_set_status("★ [차지 저지 성공!] %s이(가) 2.5초간 그로기 상태에 빠졌습니다! (받는 피해 +25%%)" % boss.enemy_name)
	boss.pattern_cd = float(boss.boss_config.get("defense_pattern_cooldown", 8.5))


func _on_boss_barrier_broken(boss: DefenseMonster) -> void:
	StatusEffectManager.apply_effect(boss.combat_state, "STUN", 1.0, 2.0, {"name": "보호막 파괴", "_bypass_cc_resist": true})
	_spawn_defense_text(boss.position, "★ 보호막 파괴! 경직!", "BUFF")
	_set_status("★ [보호막 파괴!] %s의 보호막이 산산조각나 2초간 경직되었습니다!" % boss.enemy_name)


func _record_defense_participant(unit: Dictionary) -> void:
	var uid: int = int(unit.get("uid", -1))
	if uid <= 0:
		return
	if not _defense_participants.has(uid):
		_defense_participants[uid] = {
			"uid": uid,
			"name": str(unit.get("name", "영웅")),
			"rarity": DataManager.normalize_rarity(unit.get("rarity", "N")),
			"role_label": str(unit.get("sub_class", unit.get("role", ""))),
		}


func _record_defense_damage_dealt(slot: Dictionary, dmg: int) -> void:
	if dmg <= 0 or slot.is_empty() or slot["unit"].is_empty():
		return
	var uid: int = int(slot["unit"].get("uid", -1))
	if uid <= 0:
		return
	_record_defense_participant(slot["unit"])
	_defense_dmg_dealt_by_uid[uid] = int(_defense_dmg_dealt_by_uid.get(uid, 0)) + dmg


func _record_defense_damage_taken(slot: Dictionary, dmg: int) -> void:
	if dmg <= 0 or slot.is_empty() or slot["unit"].is_empty():
		return
	var uid: int = int(slot["unit"].get("uid", -1))
	if uid <= 0:
		return
	_record_defense_participant(slot["unit"])
	_defense_dmg_taken_by_uid[uid] = int(_defense_dmg_taken_by_uid.get(uid, 0)) + dmg


func _prepare_combat_report(title: String, subtitle: String) -> void:
	_last_combat_report_title = title
	_last_combat_report_subtitle = subtitle
	_last_combat_report_stats.clear()
	for s in _slots:
		if not s["unit"].is_empty():
			_record_defense_participant(s["unit"])
	for uid_v in _defense_participants:
		var uid: int = int(uid_v)
		var meta: Dictionary = _defense_participants[uid]
		_last_combat_report_stats.append({
			"uid": uid,
			"name": str(meta.get("name", "영웅")),
			"rarity": str(meta.get("rarity", "N")),
			"role_label": str(meta.get("role_label", "")),
			"damage_dealt": int(_defense_dmg_dealt_by_uid.get(uid, 0)),
			"healing_done": int(_defense_healed_by_uid.get(uid, 0)),
			"damage_taken": int(_defense_dmg_taken_by_uid.get(uid, 0)),
			"kills": int(_defense_kills_by_uid.get(uid, 0)),
		})


func _on_open_combat_report_pressed() -> void:
	if _last_combat_report_stats.is_empty():
		_prepare_combat_report("성벽 방어전 전투 리포트", "")
	GlobalData.show_combat_report(_last_combat_report_stats, _last_combat_report_title, _last_combat_report_subtitle)
