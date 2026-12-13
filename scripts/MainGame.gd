extends Control
## 게임 전체 루프를 총괄하는 최상위 컨트롤러 (MainGame)
## - TimeManager 및 GlobalData 상태에 따라 ManagementScene / DungeonMapScene / OffenseScene / DefenseScene 전환
## - 하루 정산(SETTLEMENT) 처리 및 다음 날 진행
## - 성벽 파괴 또는 오펜스 전멸 시 게임 오버 UI 표시

const TITLE_SCENE_PATH: String = "res://scenes/ui/TitleScene.tscn"
const HELP_OVERLAY_SCRIPT := preload("res://scripts/ui/HelpGuideOverlay.gd")
const STORY_OVERLAY_SCRIPT := preload("res://scripts/ui/StoryPlayerOverlay.gd")

@onready var top_bar: PanelContainer = %TopBar
@onready var date_label: Label = %DateLabel
@onready var day_type_label: Label = %DayTypeLabel
@onready var phase_label: Label = %PhaseLabel
@onready var resource_label: Label = %ResourceLabel
@onready var save_button: Button = %SaveButton
@onready var title_button: Button = %TitleButton
@onready var reset_game_button: Button = %ResetGameButton

@onready var management_scene: Control = %ManagementScene
@onready var town_phase_scene: Control = %TownPhaseScene
@onready var dungeon_map_scene: Control = %DungeonMapScene
@onready var offense_scene: Control = %OffenseScene
@onready var defense_scene: Control = %DefenseScene

@onready var settlement_panel: Control = %SettlementPanel
@onready var settlement_title_label: Label = %SettlementTitleLabel
@onready var settlement_summary_label: Label = %SettlementSummaryLabel
@onready var settlement_next_day_button: Button = %SettlementNextDayButton

@onready var game_over_overlay: ColorRect = %GameOverOverlay
@onready var game_over_panel: PanelContainer = %GameOverPanel
@onready var game_over_reason_label: Label = %GameOverReasonLabel
@onready var game_over_record_label: Label = %GameOverRecordLabel
@onready var game_over_restart_button: Button = %GameOverRestartButton
@onready var game_over_title_button: Button = %GameOverTitleButton

@onready var game_victory_overlay: ColorRect = %GameVictoryOverlay
@onready var victory_panel: PanelContainer = %VictoryPanel
@onready var victory_rank_label: Label = %VictoryRankLabel
@onready var victory_territory_label: Label = %VictoryTerritoryLabel
@onready var victory_stats_label: Label = %VictoryStatsLabel
@onready var victory_endless_button: Button = %VictoryEndlessButton
@onready var victory_title_button: Button = %VictoryTitleButton

var _in_offense_combat: bool = false
var _is_game_over: bool = false
var _help_button: Button = null
var _settings_button: Button = null
var _settings_overlay: ColorRect = null
var _ig_master_slider: HSlider = null
var _ig_master_val_lbl: Label = null
var _ig_bgm_slider: HSlider = null
var _ig_bgm_val_lbl: Label = null
var _ig_sfx_slider: HSlider = null
var _ig_sfx_val_lbl: Label = null
var _ig_proc_sfx_check: CheckButton = null
var _ig_shake_check: CheckButton = null
var _ig_settings_status_lbl: Label = null
var _help_overlay: ColorRect = null
var _story_overlay: ColorRect = null
var _story_queue: Array[String] = []
var _resource_chips_hbox: HBoxContainer = null
var _resource_chip_labels: Dictionary = {} # key -> {"panel": PanelContainer, "label": Label}
var _roguelike_result_overlay: ColorRect = null
var _roguelike_result_title_label: Label = null
var _roguelike_result_reason_label: Label = null
var _roguelike_result_body_vbox: VBoxContainer = null
var _roguelike_result_confirm_button: Button = null
var _abandon_confirm_dialog: ConfirmationDialog = null


func _ready() -> void:
	var top_style := AssetManager.make_panel_style(Color(0.07, 0.09, 0.14, 0.98), AssetManager.COL_BORDER_GOLD, 0, 0, 0)
	top_style.border_width_bottom = 2
	top_bar.add_theme_stylebox_override("panel", top_style)
	_setup_top_bar_chips_and_styles()
	_style_settlement_and_modal_panels()
	game_over_panel.add_theme_stylebox_override(
		"panel",
		AssetManager.make_panel_style(Color(0.11, 0.06, 0.08, 0.96), Color(0.85, 0.28, 0.28, 0.9), 10, 2, 0)
	)
	victory_panel.add_theme_stylebox_override(
		"panel",
		AssetManager.make_panel_style(Color(0.09, 0.11, 0.17, 0.97), AssetManager.COL_BORDER_GOLD, 12, 2, 0)
	)

	TimeManager.time_updated.connect(_on_time_updated)
	GlobalData.phase_changed.connect(_on_phase_changed)
	GlobalData.resources_changed.connect(_on_global_stats_changed)
	GlobalData.morale_changed.connect(_on_global_stats_changed)
	GlobalData.facilities_changed.connect(_on_global_stats_changed)
	GlobalData.roster_changed.connect(_on_global_stats_changed)
	GlobalData.wall_hp_changed.connect(_on_global_stats_changed)
	GlobalData.wall_destroyed.connect(_on_wall_destroyed)
	GlobalData.game_reset.connect(_on_game_reset)

	dungeon_map_scene.combat_requested.connect(_on_dungeon_combat_requested)
	dungeon_map_scene.return_to_town_requested.connect(_on_dungeon_return_to_town)
	offense_scene.map_return_requested.connect(_on_offense_return_requested)
	if offense_scene.has_signal("retreat_requested"):
		offense_scene.retreat_requested.connect(_on_offense_retreat_requested)
	offense_scene.battle_finished.connect(_on_offense_battle_finished)
	defense_scene.defense_finished.connect(_on_defense_finished)
	if defense_scene.has_signal("battle_state_changed"):
		defense_scene.battle_state_changed.connect(func(_is_fighting: bool) -> void:
			_refresh_top_bar()
		)
	GlobalData.story_requested.connect(_on_story_requested)
	GlobalData.hero_recruited.connect(_on_hero_recruited)
	GlobalData.boss_defeated_for_story.connect(_on_boss_defeated_for_story)

	_setup_help_and_story_overlays()
	_setup_roguelike_result_and_abandon_ui()
	_setup_scenario_reset_confirm_dialog()
	GlobalData.register_blocking_overlay(game_over_overlay)
	GlobalData.register_blocking_overlay(game_victory_overlay)
	if _story_overlay != null:
		GlobalData.register_blocking_overlay(_story_overlay)
	if _help_overlay != null:
		GlobalData.register_blocking_overlay(_help_overlay)
	if _settings_overlay != null:
		GlobalData.register_blocking_overlay(_settings_overlay)
	if _roguelike_result_overlay != null:
		GlobalData.register_blocking_overlay(_roguelike_result_overlay)

	settlement_next_day_button.pressed.connect(_on_settlement_next_day_pressed)
	save_button.pressed.connect(_on_save_pressed)
	title_button.pressed.connect(_on_return_to_title_pressed)
	reset_game_button.pressed.connect(_on_restart_pressed)
	game_over_restart_button.pressed.connect(_on_game_over_restart_pressed)
	game_over_title_button.pressed.connect(_on_return_to_title_pressed)
	victory_endless_button.pressed.connect(_on_victory_endless_pressed)
	victory_title_button.pressed.connect(_on_return_to_title_pressed)

	game_over_overlay.visible = false
	game_victory_overlay.visible = false
	AssetManager.style_cta_button(save_button, "emerald", 6)
	AssetManager.style_cta_button(title_button, "slate", 6)
	AssetManager.style_cta_button(reset_game_button, "crimson", 6)
	AssetManager.style_cta_button(settlement_next_day_button, "gold", 8)
	AssetManager.style_cta_button(game_over_restart_button, "gold", 8)
	AssetManager.style_cta_button(game_over_title_button, "slate", 7)
	AssetManager.style_cta_button(victory_endless_button, "gold", 8)
	AssetManager.style_cta_button(victory_title_button, "slate", 7)

	if GlobalData.current_phase == GlobalData.GamePhase.DUNGEON and GlobalData.dungeon_expedition_failed_today:
		if dungeon_map_scene.has_method("reset_expedition_runtime_state"):
			dungeon_map_scene.reset_expedition_runtime_state()
		GlobalData.set_phase(GlobalData.GamePhase.SETTLEMENT)
	if GlobalData.current_phase == GlobalData.GamePhase.SETTLEMENT:
		_run_daily_settlement()
	_sync_all_views()
	_update_phase_bgm()
	call_deferred("_check_and_trigger_phase_stories")


func _on_time_updated() -> void:
	_sync_all_views()


func _on_phase_changed(new_phase: GlobalData.GamePhase) -> void:
	_in_offense_combat = false
	if new_phase == GlobalData.GamePhase.DUNGEON and GlobalData.dungeon_expedition_failed_today:
		if dungeon_map_scene.has_method("reset_expedition_runtime_state"):
			dungeon_map_scene.reset_expedition_runtime_state()
		TimeManager.advance_phase()
		return
	if new_phase == GlobalData.GamePhase.SETTLEMENT:
		_run_daily_settlement()
	_sync_all_views()
	_update_phase_bgm()
	call_deferred("_check_and_trigger_phase_stories")


func _on_global_stats_changed(_a = null, _b = null) -> void:
	_refresh_top_bar()


func _on_game_reset() -> void:
	_in_offense_combat = false
	_is_game_over = false
	_story_queue.clear()
	if _story_overlay != null:
		_story_overlay.stop_story()
	GlobalData.hide_detail_popup()
	game_over_overlay.visible = false
	game_victory_overlay.visible = false
	if _roguelike_result_overlay != null:
		_roguelike_result_overlay.visible = false
	save_button.text = "저장"


## 던전 노드맵에서 전투/정예/보스 노드 클릭 시 OffenseScene으로 전환
func _on_dungeon_combat_requested(is_boss: bool, atk_bonus: int, hp_bonus: int, is_elite: bool = false, encounter_type: String = "NORMAL") -> void:
	if _is_game_over:
		return
	_in_offense_combat = true
	_sync_all_views()
	_update_phase_bgm()
	var battle_ctx: Dictionary = {}
	if dungeon_map_scene != null and dungeon_map_scene.has_method("consume_pending_battle_context"):
		battle_ctx = dungeon_map_scene.call("consume_pending_battle_context")
	offense_scene.start_battle(is_boss, atk_bonus, hp_bonus, is_elite, encounter_type, -1.0, battle_ctx)


func _on_offense_retreat_requested() -> void:
	if _is_game_over:
		return
	_in_offense_combat = false
	if dungeon_map_scene.has_method("on_external_combat_retreated"):
		dungeon_map_scene.on_external_combat_retreated()
	_sync_all_views()
	_update_phase_bgm()


## 던전 노드맵에서 귀환(포탈/버튼) 시 정산으로 이동
func _on_dungeon_return_to_town() -> void:
	if _is_game_over:
		return
	_in_offense_combat = false
	if GlobalData.current_phase == GlobalData.GamePhase.DUNGEON:
		TimeManager.advance_phase()


## OffenseScene에서 전투 완료 후 던전 맵(승리) 또는 마을 정산(패배·긴급 퇴각)으로 복귀
func _on_offense_return_requested(victory: bool, is_boss: bool) -> void:
	if _is_game_over:
		return
	if not victory:
		_in_offense_combat = false
		if dungeon_map_scene.has_method("reset_expedition_runtime_state"):
			dungeon_map_scene.reset_expedition_runtime_state()
		if GlobalData.current_phase == GlobalData.GamePhase.DUNGEON:
			TimeManager.advance_phase()
		_sync_all_views()
		_update_phase_bgm()
		return

	_in_offense_combat = false
	dungeon_map_scene.on_external_combat_victory(is_boss)
	_sync_all_views()


## 오펜스 전투 패배(전멸): 영구 게임오버 대신 긴급 퇴각 상태로 전환 (전멸 직후 자동저장 확정으로 당일 재탐험 어뷰징 차단 · 시나리오 수동 슬롯 보존)
func _on_offense_battle_finished(victory: bool) -> void:
	if not victory and not _is_game_over:
		if dungeon_map_scene.has_method("reset_expedition_runtime_state"):
			dungeon_map_scene.reset_expedition_runtime_state()
		SaveManager.autosave_current_run()
		_refresh_top_bar()


## 디펜스 종료 처리 (성벽 파괴 시 게임 오버 / 최종 결전 승리 시 엔딩 / 시나리오 DEFENSE_WON 스토리 체크)
func _on_defense_finished(victory: bool) -> void:
	if _is_game_over:
		return
	if not victory:
		_trigger_game_over("성벽이 붕괴되어 몬스터 침공을 막지 못했습니다.")
		return
	_check_defense_won_stories()
	if TimeManager.is_final_battle_day():
		_trigger_victory_ending()
		return


func _on_wall_destroyed() -> void:
	if not _is_game_over:
		defense_scene.stop_battle()
		_trigger_game_over("성벽 체력이 0이 되어 성벽이 붕괴되었습니다.")


func _run_daily_settlement() -> void:
	var upkeep_note: String = "오늘의 식량·세수 정산이 완료되었습니다."
	if GlobalData.last_settled_day != GlobalData.current_day:
		GlobalData.last_settled_day = GlobalData.current_day

		var s: Dictionary = GlobalData.calculate_daily_territory_summary()
		var dir_names := {"NORMAL": "표준 작업", "OVERTIME": "비상 연장 교대", "REST": "구호 및 휴식"}
		var tax_names := {"LOW": "저세율", "NORMAL": "표준 세율", "HIGH": "중과세"}
		var ration_names := {"SPARSE": "절식", "NORMAL": "표준 배급", "GENEROUS": "특식"}

		# 1) [직능별 생산량 × 작업 명령 배율] 및 [세율에 따른 세수] 일괄 지급 + [영웅 일일 고정 급여 정산]
		var hero_upkeep_gold: int = int(s.get("hero_upkeep_gold", 0))
		GlobalData.apply_deltas({
			"food": int(s["food_prod"]),
			"wood": int(s["wood_prod"]),
			"stone": int(s["stone_prod"]),
			"materials": int(s["mat_prod"]),
			"gold": int(s["tax_gold"]),
		})
		var upkeep_shortage: int = 0
		var paid_upkeep: int = 0
		if hero_upkeep_gold > 0:
			var cur_g: int = GlobalData.get_resource("gold")
			if cur_g >= hero_upkeep_gold:
				paid_upkeep = hero_upkeep_gold
				GlobalData.add_resource("gold", -paid_upkeep)
			else:
				paid_upkeep = cur_g
				upkeep_shortage = hero_upkeep_gold - cur_g
				if paid_upkeep > 0:
					GlobalData.add_resource("gold", -paid_upkeep)
				GlobalData.add_morale(GlobalData.HERO_UPKEEP_SHORTAGE_MORALE_PENALTY)
				GlobalData.add_rebellion_risk_float(0.5)

		var note_lines: PackedStringArray = []
		var t_mult: float = float(s.get("territory_mult", 1.0))
		var sf_mult: float = float(s.get("season_food_mult", 1.0))
		var sm_mult: float = float(s.get("season_mat_mult", 1.0))
		var season_lbl: String = str(s.get("season_label", "봄"))
		var mod_tags: PackedStringArray = []
		mod_tags.append("%s 식량×%.0f%%/자재×%.0f%%" % [season_lbl, sf_mult * 100.0, sm_mult * 100.0])
		if t_mult < 0.999:
			mod_tags.append("⚠영지디버프 ×%.0f%%" % (t_mult * 100.0))
		if str(s.get("tax_policy", "NORMAL")) == "HIGH":
			mod_tags.append("⚠중과세 생산-10%")
		note_lines.append("• [직능 생산 × %s(%.0f%%) · %s] 식량 +%d | 목재 +%d | 석재 +%d | 자재 +%d (농민%d·채집%d·장인%d)" % [
			str(dir_names.get(str(s["work_directive"]), "표준")),
			float(s["work_mult"]) * 100.0,
			" / ".join(mod_tags),
			int(s["food_prod"]),
			int(s["wood_prod"]),
			int(s["stone_prod"]),
			int(s["mat_prod"]),
			int(s["farmers"]),
			int(s["gatherers"]),
			int(s["artisans"]),
		])
		note_lines.append("• [세율 세수 · %s(%.0f%%)] 골드 +%d (상업세 +%dG + 유휴 %d명 인두세 +%dG)" % [
			str(tax_names.get(str(s["tax_policy"]), "표준")),
			float(s["tax_mult"]) * 100.0,
			int(s["tax_gold"]),
			int(s["artisan_gold"]),
			int(s["idle"]),
			int(s["idle_gold"]),
		])
		if hero_upkeep_gold > 0:
			if upkeep_shortage > 0:
				note_lines.append("• ⚠ [영웅 급여 체불] 보유 %d명 일일 급여 %dG 중 %dG 부족! (사기 %d · 반란 +0.5)" % [
					GlobalData.hero_roster.size(),
					hero_upkeep_gold,
					upkeep_shortage,
					GlobalData.HERO_UPKEEP_SHORTAGE_MORALE_PENALTY,
				])
			else:
				note_lines.append("• [영웅 급여 정산] 보유 %d명 급여 -%dG (순수 세수 %+dG)" % [
					GlobalData.hero_roster.size(),
					paid_upkeep,
					int(s["tax_gold"]) - paid_upkeep,
				])

		# 1-B) [다중 파티(1~3군) 예비 주둔대 근교 파견 자동 조달]
		var res_b: Dictionary = GlobalData.calculate_reserve_party_benefits()
		var res_cnt: int = int(res_b.get("reserve_hero_count", 0))
		if res_cnt > 0:
			var p_food: int = int(res_b.get("patrol_food", 0))
			var p_wood: int = int(res_b.get("patrol_wood", 0))
			var p_gold: int = int(res_b.get("patrol_gold", 0))
			GlobalData.apply_deltas({"food": p_food, "wood": p_wood, "gold": p_gold})
			note_lines.append("• ★ [예비 파티 근교 파견 · %d명] 식량 +%d | 목재 +%d | 골드 +%dG (성벽 포탑 +%d%% · 방어 -%.1f%%)" % [
				res_cnt,
				p_food,
				p_wood,
				p_gold,
				roundi(float(res_b.get("tower_bonus_pct", 0.0)) * 100.0),
				float(res_b.get("wall_dr_pct", 0.0)) * 100.0,
			])

		# 2) [배급 방침에 따른 식량 소비] & 기근 시 고급 식량 자동 대체 안전장치
		var upkeep: int = int(s["food_upkeep"])
		var current_food: int = GlobalData.get_resource("food")
		var food_satisfied: bool = (current_food >= upkeep)
		if food_satisfied:
			GlobalData.add_resource("food", -upkeep)
			note_lines.append("• [배급 소비 · %s(×%.2f/인)] 일반 식량 -%d (인구 %d/%d)" % [
				str(ration_names.get(str(s["ration_policy"]), "표준")),
				float(s["ration_mult"]),
				upkeep,
				GlobalData.population,
				GlobalData.max_population,
			])
		else:
			var deficit: int = upkeep - current_food
			if current_food > 0:
				GlobalData.add_resource("food", -current_food)
			var used_fine: int = 0
			var covered_food: int = 0
			var cur_fine: int = GlobalData.get_resource("fine_food")
			if GlobalData.auto_substitute_fine_food and cur_fine > 0:
				var sub_ratio: int = GlobalData.FINE_FOOD_SUBSTITUTE_RATIO
				var need_fine: int = ceili(float(deficit) / float(sub_ratio))
				used_fine = mini(need_fine, cur_fine)
				if used_fine > 0:
					GlobalData.add_resource("fine_food", -used_fine)
					covered_food = used_fine * sub_ratio
			if covered_food >= deficit:
				food_satisfied = true
				note_lines.append("• [비상 대체 배급 · %s] 일반 식량 %d 부족 → 고급 식량 %d개 대체 소비로 기근 방어 (특식 연회 시 영지 결속 버프 획득 가능)" % [
					str(ration_names.get(str(s["ration_policy"]), "표준")),
					deficit,
					used_fine,
				])
			else:
				var rem_deficit: int = maxi(1, deficit - covered_food)
				var famine_morale_pen: int = -6 if used_fine > 0 else -10
				GlobalData.add_morale(famine_morale_pen)
				GlobalData.add_rebellion_risk(1)
				if used_fine > 0:
					note_lines.append("• ⚠ [부분 기근 · %s] 고급 식량 %d개로 일부 대체했으나 식량 %d 부족! 시민 사기 %d" % [
						str(ration_names.get(str(s["ration_policy"]), "표준")),
						used_fine,
						rem_deficit,
						famine_morale_pen,
					])
				else:
					note_lines.append("• ⚠ [기근 페널티 · %s] 일반 식량 %d 부족! 보유 식량 소진, 시민 사기 -10" % [
						str(ration_names.get(str(s["ration_policy"]), "표준")),
						deficit,
					])

		# 3) [작업 명령 · 세율 · 배급 · 주거 초과(노숙) · 치안대] 사기 및 내부 치안 정산
		var m_delta: int = int(s["morale_delta"])
		if m_delta != 0:
			GlobalData.add_morale(m_delta)
		var u_delta: float = float(s["unrest_delta"])
		GlobalData.add_rebellion_risk_float(u_delta)

		var morale_unrest: float = GlobalData.roll_morale_rebellion_delta(GlobalData.citizen_morale)
		if morale_unrest > 0.0:
			GlobalData.add_rebellion_risk_float(morale_unrest)

		# 전날 야간 정산 기준 치안대 인원을 확정(디펜스 당일 스왑 꼼수 차단)
		var settled_guards: int = int(s["guards"])
		GlobalData.prev_night_guards = settled_guards
		var over: int = int(s["overcrowding"])
		var over_txt: String = "⚠ 노숙 %d명(사기 -%d)" % [
			over,
			absi(int(s["overcrowd_morale"])),
		] if over > 0 else "주거 적정(노숙 없음)"
		note_lines.append("• [민심·방어 정산] 사기 %+d | %s | 치안대 %d명 경계 확정(내일 성벽 포탑 +%d%%)" % [
			m_delta,
			over_txt,
			settled_guards,
			mini(settled_guards * 3, 15),
		])

		if food_satisfied:
			var pop_gain: int = GlobalData.process_daily_population_growth()
			if pop_gain > 0:
				note_lines.append("★ 시민 정착: 인구 +%d명 유입 (%d/%d)" % [pop_gain, GlobalData.population, GlobalData.max_population])

		var res_pb: Dictionary = GlobalData.get_research_passive_bonuses()
		var auto_repair_amt: int = int(round(float(res_pb.get("wall_auto_repair", 0.0))))
		if auto_repair_amt > 0 and GlobalData.wall_hp < GlobalData.wall_max_hp:
			GlobalData.repair_wall(auto_repair_amt)
			note_lines.append("🔧 성벽 자동 보수 연구: 성벽 내구도 +%d 수리 (%d/%d)" % [auto_repair_amt, GlobalData.wall_hp, GlobalData.wall_max_hp])

		var res_prog: Dictionary = GlobalData.advance_active_research_day()
		if not GlobalData.last_sector_dispatch_summary.is_empty():
			note_lines.append(GlobalData.last_sector_dispatch_summary)
		if not res_prog.is_empty():
			if bool(res_prog.get("completed", false)):
				var res_max_lv: int = int(res_prog.get("max_level", 1))
				if res_max_lv > 1:
					note_lines.append("★ 연구소 심화 연구 완료: [%s] Lv.%d/%d 달성!" % [str(res_prog.get("name", "")), int(res_prog.get("level", 1)), res_max_lv])
				else:
					note_lines.append("★ 연구소 프로젝트 완료: [%s] 해금 적용!" % str(res_prog.get("name", "")))
			else:
				note_lines.append("🔬 연구 진행: [%s] (완료까지 %d일 남음)" % [str(res_prog.get("name", "")), int(res_prog.get("days_left", 0))])

		var is_rest_day: bool = GlobalData.skipped_expedition_today
		var rec: Dictionary = GlobalData.apply_nightly_hero_recovery(is_rest_day)
		GlobalData.skipped_expedition_today = false
		if is_rest_day:
			var cured_cnt: int = int(rec.get("cured_injury_count", 0))
			var cured_txt: String = " · 중상 %d명 응급 완치!" % cured_cnt if cured_cnt > 0 else ""
			note_lines.append("★ [출정 생략 · 영지 요양 휴식] 보유 영웅 전원 피로도 -%d · HP +%d%% 회복 · 마나 전량 회복%s" % [
				int(rec.get("fatigue_rec", 45)),
				int(rec.get("hp_ratio_pct", 35)),
				cured_txt,
			])
		else:
			note_lines.append("야간 숙영 휴식: 보유 영웅 전원 피로도 -%d · HP +%d%% 자연 회복 · 마나(MP) 전량 회복" % [
				int(rec.get("fatigue_rec", 25)),
				int(rec.get("hp_ratio_pct", 15)),
			])
		if str(s["work_directive"]) == "OVERTIME":
			var ot_party: Array[Dictionary] = GlobalData.get_active_party_heroes()
			for ph in ot_party:
				GlobalData.add_hero_fatigue(int(ph.get("uid", -1)), 8)
			if not ot_party.is_empty():
				note_lines.append("• ⚠ [비상 연장 교대 여파] 출격 파티 %d명 다음 날 시작 피로도 +8" % ot_party.size())
		GlobalData.tick_territory_debuff_day()
		upkeep_note = "\n".join(note_lines)

	var debuff_note: String = GlobalData.get_territory_debuff_summary()
	if not debuff_note.is_empty():
		upkeep_note += "\n" + debuff_note
	var unity_note: String = GlobalData.get_unity_buff_summary()
	if not unity_note.is_empty():
		upkeep_note += "\n" + unity_note
	var fc_note: String = GlobalData.get_active_forecast_banner_text()
	if not fc_note.is_empty():
		upkeep_note += "\n" + fc_note

	var next_day_num: int = TimeManager.current_day_of_month + 1
	if next_day_num > TimeManager.DAYS_PER_MONTH:
		next_day_num = 1
	var next_is_defense: bool = TimeManager.is_defense_day(next_day_num)
	var tomorrow_notice: String = (
		"⚠ 내일(%d일)은 [디펜스 데이]입니다! 성벽 방어를 준비하세요." % next_day_num
		if next_is_defense
		else "내일(%d일)은 [평일]입니다." % next_day_num
	)

	settlement_title_label.text = "%d년차 %s %d일 정산 완료" % [
		TimeManager.current_year,
		TimeManager.get_season_name(),
		TimeManager.current_day_of_month,
	]
	settlement_summary_label.text = (
		"%s\n\n"
		+ "[현재 보유 현황]\n"
		+ "일반 식량: %d  |  고급 식량: %d  |  자재: %d  |  목재: %d  |  석재: %d  |  골드: %d\n"
		+ "인구: %d/%d  |  시민 사기: %d/%d  |  성벽 HP: %d/%d\n\n"
		+ "%s"
	) % [
		upkeep_note,
		GlobalData.get_resource("food"),
		GlobalData.get_resource("fine_food"),
		GlobalData.get_resource("materials"),
		GlobalData.get_resource("wood"),
		GlobalData.get_resource("stone"),
		GlobalData.get_resource("gold"),
		GlobalData.population,
		GlobalData.max_population,
		GlobalData.citizen_morale,
		GlobalData.MAX_MORALE,
		GlobalData.wall_hp,
		GlobalData.wall_max_hp,
		tomorrow_notice,
	]


func _on_settlement_next_day_pressed() -> void:
	if _is_game_over:
		return
	AssetManager.style_cta_button(save_button, "emerald", 6)
	AssetManager.style_cta_button(title_button, "slate", 6)
	AssetManager.style_cta_button(reset_game_button, "crimson", 6)
	AssetManager.style_cta_button(settlement_next_day_button, "gold", 8)
	AssetManager.style_cta_button(game_over_restart_button, "gold", 8)
	AssetManager.style_cta_button(game_over_title_button, "slate", 7)
	AssetManager.style_cta_button(victory_endless_button, "gold", 8)
	AssetManager.style_cta_button(victory_title_button, "slate", 7)

	if GlobalData.current_phase == GlobalData.GamePhase.SETTLEMENT:
		TimeManager.advance_phase()
		SaveManager.autosave_current_run()


func _is_manual_save_blocked() -> bool:
	if _is_game_over:
		return true
	if _in_offense_combat:
		return true
	if GlobalData.current_phase == GlobalData.GamePhase.DEFENSE and defense_scene != null and defense_scene.has_method("is_battle_in_progress") and defense_scene.is_battle_in_progress():
		return true
	return false


func _on_save_pressed() -> void:
	if _is_manual_save_blocked():
		return
	if SaveManager.save_current_run():
		save_button.text = "저장됨 (로그라이크)" if GlobalData.is_roguelike_mode() else ("저장됨 (슬롯%d)" % SaveManager.active_slot)
		await get_tree().create_timer(1.2).timeout
		if is_inside_tree() and is_instance_valid(save_button):
			save_button.text = "저장"


func _on_return_to_title_pressed() -> void:
	GlobalData.hide_detail_popup()
	get_tree().change_scene_to_file(TITLE_SCENE_PATH)


func _trigger_game_over(reason: String) -> void:
	if _is_game_over:
		return
	if GlobalData.is_roguelike_mode():
		_trigger_roguelike_run_end("DEFEAT", reason)
		return
	_is_game_over = true
	if AccountManager != null:
		AccountManager.record_run_chronicle(GlobalData.build_run_chronicle_snapshot("DEFEAT", "-", reason))
	game_over_reason_label.text = reason
	game_over_record_label.text = "생존 기록: %d년차 %s %d일 (총 %d일차)" % [
		TimeManager.current_year,
		TimeManager.get_season_name(),
		TimeManager.current_day_of_month,
		GlobalData.current_day,
	]
	game_over_overlay.visible = true


func _trigger_victory_ending() -> void:
	if GlobalData.is_roguelike_mode():
		_trigger_roguelike_run_end(
			"VICTORY",
			"사계절 120일의 혹독한 원정과 겨울 최후의 공성 보스를 모두 돌파하고 영지를 지켜냈습니다!"
		)
		return
	GlobalData.victory_achieved = true
	var rank_info: Dictionary = GlobalData.evaluate_victory_rank()
	victory_rank_label.text = "최종 평가: %s 랭크 — %s (종합 점수 %d점)" % [
		str(rank_info.get("rank", "C")),
		str(rank_info.get("title", "")),
		int(rank_info.get("score", 0)),
	]
	victory_rank_label.modulate = rank_info.get("color", Color.WHITE)

	var named_heroes: Array[Dictionary] = GlobalData.get_owned_named_heroes()
	var named_lines: PackedStringArray = []
	for nh in named_heroes:
		var r: String = DataManager.normalize_rarity(nh.get("rarity", "SR"))
		var n_name: String = str(nh.get("name", "영웅"))
		var n_title: String = str(nh.get("named_title", ""))
		var title_part: String = " «%s»" % n_title if not n_title.is_empty() else ""
		named_lines.append("• ★ [%s] %s%s (Lv.%d · %s)" % [
			r,
			n_name,
			title_part,
			int(nh.get("level", 1)),
			str(nh.get("job_class", "")),
		])
	var named_block: String = "\n".join(named_lines) if not named_lines.is_empty() else "• 보유 중인 네임드 영웅 없음"

	victory_territory_label.text = (
		"[영지 최종 상태]\n"
		+ "• 달성 시점: %d년차 %s %d일 (총 %d일차)\n"
		+ "• 시민 사기: %d / %d\n"
		+ "• 성벽 등급: Lv.%d (내구도 %d / %d)\n"
		+ "• 시설 현황: 농장 Lv.%d  |  제재소 Lv.%d\n"
		+ "• 연구 완료: %d / %d종\n"
		+ "• 총 보유 영웅: %d명 (네임드 %d명)\n\n"
		+ "[보유 네임드 영웅 목록]\n%s"
	) % [
		TimeManager.current_year,
		TimeManager.get_season_name(),
		TimeManager.current_day_of_month,
		GlobalData.current_day,
		GlobalData.citizen_morale,
		GlobalData.MAX_MORALE,
		GlobalData.wall_level,
		GlobalData.wall_hp,
		GlobalData.wall_max_hp,
		GlobalData.farm_level,
		GlobalData.lumber_mill_level,
		GlobalData.completed_research_ids.size(),
		DataManager.researches.size(),
		GlobalData.hero_roster.size(),
		named_heroes.size(),
		named_block,
	]

	var st: Dictionary = GlobalData.run_stats
	var end_meta: Dictionary = GlobalData.claim_scenario_ending_meta_reward(str(rank_info.get("rank", "C")))
	var meta_reward_line: String = ""
	if bool(end_meta.get("granted", false)):
		if AccountManager != null:
			AccountManager.record_run_chronicle(GlobalData.build_run_chronicle_snapshot("VICTORY", str(rank_info.get("rank", "C")), "3년차 시나리오 최종 결전 승리"))
		SaveManager.save_current_run()
		SaveManager.autosave_current_run()
		meta_reward_line = "\n\n★ [계정 메타 보상 지급!]\n• 3년차 캠페인 승리 보상: 💎 소환석 +%d (기본 +%d · %s랭크 +%d)  |  🧩 영웅 조각 +%d\n• 계정 보유: 💎 %d  |  🧩 %d" % [
			int(end_meta.get("currency", 0)),
			int(end_meta.get("base_currency", 0)),
			str(rank_info.get("rank", "C")),
			int(end_meta.get("rank_bonus", 0)),
			int(end_meta.get("shards", 0)),
			int(end_meta.get("new_gacha_currency", 0)),
			int(end_meta.get("new_upgrade_shards", 0)),
		]
	elif bool(end_meta.get("already_claimed", false)):
		meta_reward_line = "\n\n★ [계정 메타 보상]: 본 시나리오 회차의 엔딩 소환석 보상은 이미 수령 완료되었습니다."
	victory_stats_label.text = (
		"[누적 클리어 통계]\n\n"
		+ "• 성벽 디펜스 승리: %d회\n\n"
		+ "• 던전 보스 격파: %d회\n\n"
		+ "• 던전 클리어: %d회\n\n"
		+ "• 영웅 영입: %d명\n\n"
		+ "• 정책 · 던전 이벤트 해결: %d건\n\n"
		+ "• 최종 보유 자원: 골드 %d | 식량 %d | 자재 %d%s"
	) % [
		int(st.get("defenses_won", 0)),
		int(st.get("bosses_defeated", 0)),
		int(st.get("dungeons_cleared", 0)),
		int(st.get("heroes_recruited", 0)),
		int(st.get("events_resolved", 0)),
		GlobalData.get_resource("gold"),
		GlobalData.get_resource("food"),
		GlobalData.get_resource("materials"),
		meta_reward_line,
	]

	game_victory_overlay.visible = true


func _on_victory_endless_pressed() -> void:
	GlobalData.is_endless_mode = true
	GlobalData.victory_achieved = true
	game_victory_overlay.visible = false
	if GlobalData.current_phase == GlobalData.GamePhase.DEFENSE:
		TimeManager.advance_phase()
	SaveManager.save_current_run()
	_sync_all_views()


var _scenario_reset_confirm_dialog: ConfirmationDialog = null


func _setup_scenario_reset_confirm_dialog() -> void:
	if _scenario_reset_confirm_dialog != null:
		return
	_scenario_reset_confirm_dialog = ConfirmationDialog.new()
	_scenario_reset_confirm_dialog.title = "시나리오 초기화 확인"
	_scenario_reset_confirm_dialog.ok_button_text = "초기화"
	_scenario_reset_confirm_dialog.cancel_button_text = "취소"
	_scenario_reset_confirm_dialog.confirmed.connect(_on_confirm_scenario_reset)
	add_child(_scenario_reset_confirm_dialog)


func _on_confirm_scenario_reset() -> void:
	TimeManager.reset_time()
	_sync_all_views()


func _on_game_over_restart_pressed() -> void:
	TimeManager.reset_time()
	_sync_all_views()


func _on_restart_pressed() -> void:
	if GlobalData.is_roguelike_mode() and not _is_game_over:
		if _abandon_confirm_dialog != null:
			_abandon_confirm_dialog.dialog_text = (
				"현재 진행 중인 1년차 로그라이크 원정(%d / 120일)을 포기하고 종료하시겠습니까?\n"
				+ "지금까지의 진행 일수·격파 웨이브·보스 기록을 바탕으로 계정 메타 보상을 정산합니다."
			) % GlobalData.current_day
			_abandon_confirm_dialog.popup_centered()
		else:
			_trigger_roguelike_run_end("ABANDON", "지휘관의 판단으로 1년차 로그라이크 원정을 조기 종료하고 귀환했습니다.")
		return
	if _scenario_reset_confirm_dialog != null:
		_scenario_reset_confirm_dialog.dialog_text = (
			"현재 진행 중인 3년차 시나리오(%d일차)를 1일차부터 초기화하시겠습니까?\n"
			+ "저장하지 않은 현재 진행 상태는 모두 사라집니다."
		) % GlobalData.current_day
		_scenario_reset_confirm_dialog.popup_centered()
		return
	TimeManager.reset_time()
	_sync_all_views()


func _sync_all_views() -> void:
	_refresh_top_bar()

	var phase: GlobalData.GamePhase = GlobalData.current_phase
	management_scene.visible = (phase == GlobalData.GamePhase.MANAGEMENT)
	town_phase_scene.visible = (phase == GlobalData.GamePhase.TOWN)
	dungeon_map_scene.visible = (phase == GlobalData.GamePhase.DUNGEON and not _in_offense_combat)
	offense_scene.visible = (phase == GlobalData.GamePhase.DUNGEON and _in_offense_combat)
	defense_scene.visible = (phase == GlobalData.GamePhase.DEFENSE)
	settlement_panel.visible = (phase == GlobalData.GamePhase.SETTLEMENT)


func _refresh_top_bar() -> void:
	if GlobalData.is_roguelike_mode():
		var target_days: int = GlobalData.get_target_final_day()
		var d_left: int = maxi(0, target_days - GlobalData.current_day)
		var d_day_str: String = "D-Day" if d_left == 0 else "D-%d" % d_left
		date_label.text = "[로그라이크 원정 · %s (%d / %d일)]  %s %d일" % [
			d_day_str,
			GlobalData.current_day,
			target_days,
			TimeManager.get_season_name(),
			TimeManager.current_day_of_month,
		]
		reset_game_button.text = "원정 포기"
		reset_game_button.tooltip_text = "1년차 로그라이크 원정을 종료하고 지금까지의 기록으로 계정 보상을 정산합니다."
	else:
		date_label.text = "%d년차 %s (%d월) %d일 [총 %d일]" % [
			TimeManager.current_year,
			TimeManager.get_season_name(),
			TimeManager.current_month,
			TimeManager.current_day_of_month,
			GlobalData.current_day,
		]
		reset_game_button.text = "초기화"
		reset_game_button.tooltip_text = ""

	if TimeManager.is_final_battle_day():
		day_type_label.text = "[★ D-Day 최종 보스 결전]" if GlobalData.is_roguelike_mode() else "[★ 최종 결전일]"
		day_type_label.modulate = Color(1.0, 0.82, 0.25)
	elif TimeManager.is_defense_day():
		day_type_label.text = "[엔드리스 · 디펜스 데이]" if GlobalData.is_endless_mode else "[디펜스 데이]"
		day_type_label.modulate = Color(1.0, 0.45, 0.35)
	elif GlobalData.is_endless_mode:
		day_type_label.text = "[엔드리스 · 평일]"
		day_type_label.modulate = Color(0.65, 1.0, 0.72)
	else:
		day_type_label.text = "[평일]"
		day_type_label.modulate = Color(0.55, 0.9, 1.0)

	var phase_text: String = TimeManager.get_phase_name()
	if GlobalData.current_phase == GlobalData.GamePhase.DUNGEON:
		phase_text = "오펜스 (3x3 전투)" if _in_offense_combat else "오펜스 (던전 탐험)"
	phase_label.text = "페이즈: %s" % phase_text

	var over_bar: int = GlobalData.get_overcrowding_count()
	var pop_bar: String = "%d/%d(초과%d)" % [GlobalData.population, GlobalData.max_population, over_bar] if over_bar > 0 else "%d/%d" % [GlobalData.population, GlobalData.max_population]
	resource_label.text = "골드 %d | 일반식량 %d | 고급식량 %d | 목재 %d | 석재 %d | 자재 %d | 인구 %s | 사기 %d | 성벽 %d/%d" % [
		GlobalData.get_resource("gold"),
		GlobalData.get_resource("food"),
		GlobalData.get_resource("fine_food"),
		GlobalData.get_resource("wood"),
		GlobalData.get_resource("stone"),
		GlobalData.get_resource("materials"),
		pop_bar,
		GlobalData.citizen_morale,
		GlobalData.wall_hp,
		GlobalData.wall_max_hp,
	]
	var save_blocked: bool = _is_manual_save_blocked()
	save_button.disabled = save_blocked
	save_button.tooltip_text = "전투 진행 중에는 저장할 수 없습니다." if save_blocked else ""
	_refresh_top_bar_chips()


func _setup_top_bar_chips_and_styles() -> void:
	if resource_label == null:
		return
	var top_hbox: Node = resource_label.get_parent()
	var top_margin: Node = top_hbox.get_parent() if top_hbox != null else null
	if top_hbox == null or top_margin == null or _resource_chips_hbox != null:
		return

	resource_label.visible = false
	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_hbox.add_child(spacer)
	top_hbox.move_child(spacer, resource_label.get_index())

	# 1280px 좁은 해상도에서도 겹치지 않도록 2줄 구조(상단: 날짜/페이즈/메뉴버튼, 하단: 직관적인 라벨+일일순증감 자원 칩 바)로 분리
	var top_vbox := VBoxContainer.new()
	top_vbox.name = "TopVBox"
	top_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_vbox.add_theme_constant_override("separation", 6)
	top_margin.remove_child(top_hbox)
	top_margin.add_child(top_vbox)
	top_vbox.add_child(top_hbox)

	var chips_scroll := ScrollContainer.new()
	chips_scroll.name = "ResourceChipsScroll"
	chips_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	chips_scroll.custom_minimum_size = Vector2(260, 34)
	chips_scroll.follow_focus = false
	chips_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	chips_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	top_vbox.add_child(chips_scroll)

	_resource_chips_hbox = HBoxContainer.new()
	_resource_chips_hbox.name = "ResourceChipsHBox"
	_resource_chips_hbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_resource_chips_hbox.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_resource_chips_hbox.alignment = BoxContainer.ALIGNMENT_CENTER
	_resource_chips_hbox.add_theme_constant_override("separation", 8)
	chips_scroll.add_child(_resource_chips_hbox)

	var defs: Array[Array] = [
		["gold", "골드", AssetManager.COL_BORDER_GOLD, Color(1.0, 0.90, 0.56)],
		["food", "일반식량", Color(0.45, 0.85, 0.48, 0.78), Color(0.68, 0.96, 0.72)],
		["fine_food", "고급식량", Color(0.98, 0.68, 0.28, 0.90), Color(1.0, 0.85, 0.52)],
		["wood", "목재", Color(0.76, 0.52, 0.30, 0.78), Color(0.95, 0.78, 0.58)],
		["stone", "석재", Color(0.62, 0.68, 0.78, 0.78), Color(0.84, 0.88, 0.96)],
		["materials", "자재", Color(0.45, 0.78, 0.98, 0.78), Color(0.72, 0.90, 1.0)],
		["__SEP__", "", Color.WHITE, Color.WHITE],
		["pop", "인구", Color(0.55, 0.72, 0.95, 0.78), Color(0.82, 0.90, 1.0)],
		["morale", "사기", Color(0.95, 0.48, 0.60, 0.78), Color(1.0, 0.76, 0.84)],
		["wall", "성벽", Color(0.62, 0.72, 0.90, 0.78), Color(0.82, 0.89, 1.0)],
	]
	_resource_chip_labels.clear()
	for d in defs:
		var k: String = str(d[0])
		if k == "__SEP__":
			var sep := Label.new()
			sep.text = "|"
			sep.modulate = Color(0.55, 0.62, 0.74, 0.65)
			sep.add_theme_font_size_override("font_size", 14)
			_resource_chips_hbox.add_child(sep)
			continue
		var name_txt: String = str(d[1])
		var border_col: Color = d[2] as Color
		var name_col: Color = d[3] as Color
		var pill := PanelContainer.new()
		pill.tooltip_text = name_txt
		pill.add_theme_stylebox_override("panel", AssetManager.make_pill_style(Color(0.11, 0.14, 0.21, 0.95), border_col))
		var hb := HBoxContainer.new()
		hb.add_theme_constant_override("separation", 5)
		pill.add_child(hb)

		var ico := TextureRect.new()
		ico.custom_minimum_size = Vector2(17, 17)
		ico.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ico.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ico.texture = AssetManager.get_resource_svg_icon(k)
		hb.add_child(ico)

		var name_lbl := Label.new()
		name_lbl.add_theme_font_size_override("font_size", 12)
		name_lbl.modulate = name_col
		name_lbl.text = name_txt
		hb.add_child(name_lbl)

		var lbl := Label.new()
		lbl.add_theme_font_size_override("font_size", 13)
		lbl.text = "0"
		hb.add_child(lbl)

		var delta_lbl := Label.new()
		delta_lbl.add_theme_font_size_override("font_size", 11)
		delta_lbl.text = ""
		delta_lbl.visible = false
		hb.add_child(delta_lbl)

		_resource_chips_hbox.add_child(pill)
		_resource_chip_labels[k] = {
			"panel": pill,
			"name_label": name_lbl,
			"label": lbl,
			"delta_label": delta_lbl,
			"base_border": border_col,
		}


func _refresh_top_bar_chips() -> void:
	if _resource_chip_labels.is_empty():
		return
	var s: Dictionary = GlobalData.calculate_daily_territory_summary()
	var over: int = GlobalData.get_overcrowding_count()
	var net_food: int = int(s["food_prod"]) - int(s["food_upkeep"])
	var daily_deltas: Dictionary = {
		"gold": int(s["tax_gold"]),
		"food": net_food,
		"wood": int(s["wood_prod"]),
		"stone": int(s["stone_prod"]),
		"materials": int(s["mat_prod"]),
		"morale": int(s["morale_delta"]),
	}
	var values: Dictionary = {
		"gold": "%d" % GlobalData.get_resource("gold"),
		"food": "%d" % GlobalData.get_resource("food"),
		"fine_food": "%d" % GlobalData.get_resource("fine_food"),
		"wood": "%d" % GlobalData.get_resource("wood"),
		"stone": "%d" % GlobalData.get_resource("stone"),
		"materials": "%d" % GlobalData.get_resource("materials"),
		"pop": ("%d/%d(+%d)" % [GlobalData.population, GlobalData.max_population, over]) if over > 0 else ("%d/%d" % [GlobalData.population, GlobalData.max_population]),
		"morale": "%d" % GlobalData.citizen_morale,
		"wall": "%d/%d" % [GlobalData.wall_hp, GlobalData.wall_max_hp],
	}
	var feast_cost: int = GlobalData.get_fine_food_feast_cost()
	var sub_state: String = "ON (1개=식량 %d 대체)" % GlobalData.FINE_FOOD_SUBSTITUTE_RATIO if GlobalData.auto_substitute_fine_food else "OFF"
	var tooltips: Dictionary = {
		"gold": "보유 골드 (오늘 정산 예상 세수: %+dG — 장인 %+dG + 유휴시민 %+dG)" % [int(s["tax_gold"]), int(s["artisan_gold"]), int(s["idle_gold"])],
		"food": "보유 일반 식량 (농민 생산 +%d / 배급 소비 -%d → 순변화 %+d)" % [int(s["food_prod"]), int(s["food_upkeep"]), net_food],
		"fine_food": "보유 고급 식량 %d개 (사냥·외부 보급·행상인 획득)\n특식 연회 소모: %d개 → 사기 +%d, 반란위험 %.1f\n기근 시 자동 대체: %s" % [GlobalData.get_resource("fine_food"), feast_cost, GlobalData.FINE_FOOD_FEAST_MORALE_GAIN, GlobalData.FINE_FOOD_FEAST_UNREST_DELTA, sub_state],
		"wood": "보유 목재 (채집공 %d명 → 일일 생산 +%d)" % [int(s["gatherers"]), int(s["wood_prod"])],
		"stone": "보유 석재 (채집공 %d명 → 일일 생산 +%d)" % [int(s["gatherers"]), int(s["stone_prod"])],
		"materials": "보유 건축 자재 (장인 %d명 → 일일 생산 +%d)" % [int(s["artisans"]), int(s["mat_prod"])],
		"pop": "성내 인구 %d / 주거 한도 %d (유휴 %d명%s)" % [GlobalData.population, GlobalData.max_population, int(s["idle"]), ", 초과 노숙 %d명" % over if over > 0 else ""],
		"morale": "시민 사기 %d/%d (오늘 정산 예상: %+d)" % [GlobalData.citizen_morale, GlobalData.MAX_MORALE, int(s["morale_delta"])],
		"wall": "성벽 Lv.%d 내구도 %d/%d (치안대 포탑 +%d%%)" % [GlobalData.wall_level, GlobalData.wall_hp, GlobalData.wall_max_hp, int(s["guard_tower_bonus_pct"])],
	}
	var warn_map: Dictionary = {
		"food": net_food < 0 and GlobalData.get_resource("food") < int(s["food_upkeep"]),
		"pop": over > 0,
		"morale": GlobalData.citizen_morale < 45,
		"wall": GlobalData.wall_hp < int(float(GlobalData.wall_max_hp) * 0.4),
	}
	for k in _resource_chip_labels:
		var info: Dictionary = _resource_chip_labels[k]
		var lbl: Label = info["label"] as Label
		var delta_lbl: Label = info["delta_label"] as Label
		var pill: PanelContainer = info["panel"] as PanelContainer
		var is_warn: bool = bool(warn_map.get(k, false))
		pill.tooltip_text = str(tooltips.get(k, ""))
		lbl.text = str(values.get(k, ""))
		lbl.modulate = Color(1.0, 0.52, 0.46) if is_warn else Color(0.96, 0.97, 0.99)
		if delta_lbl != null:
			if daily_deltas.has(k):
				var dv: int = int(daily_deltas[k])
				delta_lbl.visible = true
				delta_lbl.text = "(%+d)" % dv
				delta_lbl.modulate = Color(0.56, 0.94, 0.68) if dv > 0 else (Color(1.0, 0.56, 0.46) if dv < 0 else Color(0.68, 0.72, 0.80))
			else:
				delta_lbl.visible = false
		var bd: Color = Color(0.96, 0.36, 0.34, 0.95) if is_warn else (info["base_border"] as Color)
		pill.add_theme_stylebox_override("panel", AssetManager.make_pill_style(Color(0.11, 0.14, 0.21, 0.95), bd))


func _style_settlement_and_modal_panels() -> void:
	var set_card: PanelContainer = get_node_or_null("RootVBox/SceneContainer/SettlementPanel/PanelContainer") as PanelContainer
	if set_card != null:
		set_card.add_theme_stylebox_override(
			"panel",
			AssetManager.make_panel_style(Color(0.08, 0.10, 0.16, 0.97), AssetManager.COL_BORDER_GOLD, 12, 2, 0)
		)
	if settlement_title_label != null:
		settlement_title_label.modulate = AssetManager.COL_TEXT_GOLD
	if settlement_summary_label != null:
		settlement_summary_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	if date_label != null:
		date_label.modulate = Color(0.95, 0.93, 0.85)
	if phase_label != null:
		phase_label.modulate = Color(0.75, 0.90, 1.0)


# ==========================================
# 가이드 오버레이 / BGM / 스토리 스크립트 연동
# ==========================================
func _setup_help_and_story_overlays() -> void:
	var btn_parent: Node = save_button.get_parent()
	if btn_parent != null:
		_help_button = Button.new()
		_help_button.text = "도움말"
		_help_button.custom_minimum_size = Vector2(72, 32)
		_help_button.tooltip_text = "영지 운영 · 전직 · 기질 · 속성 · 유물 · 거대 지도 통합 가이드를 봅니다."
		AssetManager.style_cta_button(_help_button, "azure", 6)
		_help_button.pressed.connect(_on_help_button_pressed)
		btn_parent.add_child(_help_button)
		btn_parent.move_child(_help_button, save_button.get_index())

		_settings_button = Button.new()
		_settings_button.text = "설정"
		_settings_button.custom_minimum_size = Vector2(58, 32)
		_settings_button.tooltip_text = "오디오 볼륨 · 임시 신스음 · 카메라 쉐이크 설정을 조정합니다."
		AssetManager.style_cta_button(_settings_button, "slate", 6)
		_settings_button.pressed.connect(_on_ingame_settings_pressed)
		btn_parent.add_child(_settings_button)
		btn_parent.move_child(_settings_button, save_button.get_index())

	_help_overlay = HELP_OVERLAY_SCRIPT.new()
	add_child(_help_overlay)

	_build_ingame_settings_overlay()

	_story_overlay = STORY_OVERLAY_SCRIPT.new()
	_story_overlay.story_finished.connect(_on_story_finished)
	add_child(_story_overlay)


func _on_help_button_pressed() -> void:
	if SoundManager != null:
		SoundManager.play_sfx("ui_click")
	if _help_overlay != null:
		_help_overlay.visible = true


func _build_ingame_settings_overlay() -> void:
	if _settings_overlay != null:
		return
	_settings_overlay = ColorRect.new()
	_settings_overlay.name = "InGameSettingsOverlay"
	_settings_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_settings_overlay.color = Color(0.02, 0.03, 0.06, 0.80)
	_settings_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	_settings_overlay.visible = false
	_settings_overlay.z_index = 88
	_settings_overlay.gui_input.connect(func(ev: InputEvent) -> void:
		if ev is InputEventMouseButton and (ev as InputEventMouseButton).pressed and (ev as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
			_settings_overlay.visible = false
			get_viewport().set_input_as_handled()
	)
	add_child(_settings_overlay)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_settings_overlay.add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(520, 0)
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	panel.add_theme_stylebox_override(
		"panel",
		AssetManager.make_panel_style(Color(0.08, 0.10, 0.16, 0.98), AssetManager.COL_BORDER_GOLD, 12, 2, 0)
	)
	center.add_child(panel)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 24)
	margin.add_theme_constant_override("margin_top", 20)
	margin.add_theme_constant_override("margin_right", 24)
	margin.add_theme_constant_override("margin_bottom", 20)
	panel.add_child(margin)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 12)
	margin.add_child(vbox)

	var title := Label.new()
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 20)
	title.modulate = AssetManager.COL_TEXT_GOLD
	title.text = "⚙ 오디오 · 연출 설정"
	vbox.add_child(title)
	vbox.add_child(HSeparator.new())

	var make_slider_row := func(lbl_text: String) -> Dictionary:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		var l := Label.new()
		l.custom_minimum_size = Vector2(104, 0)
		l.text = lbl_text
		row.add_child(l)
		var sl := HSlider.new()
		sl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		sl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		sl.min_value = 0.0
		sl.max_value = 1.0
		sl.step = 0.05
		row.add_child(sl)
		var vl := Label.new()
		vl.custom_minimum_size = Vector2(46, 0)
		vl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		row.add_child(vl)
		sl.value_changed.connect(func(v: float) -> void: vl.text = "%d%%" % roundi(v * 100.0))
		vbox.add_child(row)
		return {"slider": sl, "label": vl}

	var m_row: Dictionary = make_slider_row.call("전체 볼륨")
	_ig_master_slider = m_row["slider"]
	_ig_master_val_lbl = m_row["label"]
	var b_row: Dictionary = make_slider_row.call("BGM 볼륨")
	_ig_bgm_slider = b_row["slider"]
	_ig_bgm_val_lbl = b_row["label"]
	var s_row: Dictionary = make_slider_row.call("효과음 볼륨")
	_ig_sfx_slider = s_row["slider"]
	_ig_sfx_val_lbl = s_row["label"]

	_ig_proc_sfx_check = CheckButton.new()
	_ig_proc_sfx_check.text = "임시 신스 효과음 폴백 사용 (외부 오디오 없을 때)"
	vbox.add_child(_ig_proc_sfx_check)

	_ig_shake_check = CheckButton.new()
	_ig_shake_check.text = "전투 타격감 카메라 쉐이크 연출"
	vbox.add_child(_ig_shake_check)

	_ig_settings_status_lbl = Label.new()
	_ig_settings_status_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_ig_settings_status_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_ig_settings_status_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_ig_settings_status_lbl.add_theme_font_size_override("font_size", 12)
	_ig_settings_status_lbl.modulate = Color(0.58, 0.94, 0.72)
	vbox.add_child(_ig_settings_status_lbl)

	var btn_row := HBoxContainer.new()
	btn_row.add_theme_constant_override("separation", 10)
	vbox.add_child(btn_row)

	var test_btn := Button.new()
	test_btn.custom_minimum_size = Vector2(0, 38)
	test_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	test_btn.text = "🔊 테스트"
	AssetManager.style_cta_button(test_btn, "azure", 6)
	test_btn.pressed.connect(func() -> void:
		_apply_ingame_settings()
		if SoundManager != null:
			SoundManager.play_sfx("ui_click")
		_ig_settings_status_lbl.text = "현재 설정으로 효과음을 테스트 재생했습니다."
	)
	btn_row.add_child(test_btn)

	var save_btn := Button.new()
	save_btn.custom_minimum_size = Vector2(0, 38)
	save_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	save_btn.text = "저장 및 적용"
	AssetManager.style_cta_button(save_btn, "emerald", 6)
	save_btn.pressed.connect(func() -> void:
		_apply_ingame_settings()
		if SoundManager != null:
			SoundManager.play_sfx("ui_click")
		_ig_settings_status_lbl.text = "설정이 저장 및 적용되었습니다."
	)
	btn_row.add_child(save_btn)

	var close_btn := Button.new()
	close_btn.custom_minimum_size = Vector2(0, 38)
	close_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	close_btn.text = "닫기 [ESC]"
	AssetManager.style_cta_button(close_btn, "slate", 6)
	close_btn.pressed.connect(func() -> void: _settings_overlay.visible = false)
	btn_row.add_child(close_btn)


func _on_ingame_settings_pressed() -> void:
	if SoundManager != null:
		SoundManager.play_sfx("ui_click")
	if _settings_overlay == null:
		_build_ingame_settings_overlay()
	_ig_master_slider.value = SaveManager.master_volume
	_ig_master_val_lbl.text = "%d%%" % roundi(SaveManager.master_volume * 100.0)
	_ig_bgm_slider.value = SaveManager.bgm_volume
	_ig_bgm_val_lbl.text = "%d%%" % roundi(SaveManager.bgm_volume * 100.0)
	_ig_sfx_slider.value = SaveManager.sfx_volume
	_ig_sfx_val_lbl.text = "%d%%" % roundi(SaveManager.sfx_volume * 100.0)
	_ig_proc_sfx_check.button_pressed = SaveManager.procedural_sfx_enabled
	_ig_shake_check.button_pressed = SaveManager.camera_shake_enabled
	_ig_settings_status_lbl.text = ""
	_settings_overlay.visible = true


func _apply_ingame_settings() -> void:
	SaveManager.save_settings(
		_ig_master_slider.value,
		_ig_bgm_slider.value,
		_ig_sfx_slider.value,
		SaveManager.fullscreen,
		_ig_proc_sfx_check.button_pressed,
		_ig_shake_check.button_pressed
	)


func _unhandled_input(event: InputEvent) -> void:
	if _settings_overlay != null and _settings_overlay.visible:
		if event is InputEventKey:
			var ke: InputEventKey = event
			if ke.pressed and not ke.echo and ke.keycode == KEY_ESCAPE:
				_settings_overlay.visible = false
				get_viewport().set_input_as_handled()


func _get_phase_key() -> String:
	match GlobalData.current_phase:
		GlobalData.GamePhase.MANAGEMENT:
			return "MANAGEMENT"
		GlobalData.GamePhase.TOWN:
			return "TOWN"
		GlobalData.GamePhase.DUNGEON:
			return "DUNGEON"
		GlobalData.GamePhase.DEFENSE:
			return "DEFENSE"
		GlobalData.GamePhase.SETTLEMENT:
			return "SETTLEMENT"
	return "MANAGEMENT"


func _update_phase_bgm() -> void:
	match GlobalData.current_phase:
		GlobalData.GamePhase.MANAGEMENT:
			AssetManager.play_bgm("management")
		GlobalData.GamePhase.TOWN:
			AssetManager.play_bgm("town")
		GlobalData.GamePhase.DUNGEON:
			AssetManager.play_bgm("offense" if _in_offense_combat else "dungeon")
		GlobalData.GamePhase.DEFENSE:
			AssetManager.play_bgm("defense")
		GlobalData.GamePhase.SETTLEMENT:
			AssetManager.play_bgm("management")


func _check_and_trigger_phase_stories() -> void:
	if _is_game_over or _story_overlay == null or GlobalData.is_roguelike_mode():
		return
	var phase_key: String = _get_phase_key()
	var season_key: String = TimeManager.get_season_key()
	if GlobalData.current_day == 1 and GlobalData.current_phase == GlobalData.GamePhase.MANAGEMENT:
		var start_stories: Array[Dictionary] = DataManager.get_matching_stories(
			"NEW_GAME_START",
			TimeManager.current_year,
			season_key,
			TimeManager.current_day_of_month,
			phase_key
		)
		for st in start_stories:
			_enqueue_story_if_eligible(st)

	var day_stories: Array[Dictionary] = DataManager.get_matching_stories(
		"DAY_PHASE",
		TimeManager.current_year,
		season_key,
		TimeManager.current_day_of_month,
		phase_key
	)
	for st in day_stories:
		_enqueue_story_if_eligible(st)


func _on_hero_recruited(hero: Dictionary) -> void:
	if _is_game_over or _story_overlay == null or GlobalData.is_roguelike_mode():
		return
	var hero_id: String = str(hero.get("id", "")).strip_edges()
	if hero_id.is_empty():
		return
	var matches: Array[Dictionary] = DataManager.get_matching_stories(
		"HERO_RECRUITED",
		TimeManager.current_year,
		TimeManager.get_season_key(),
		TimeManager.current_day_of_month,
		_get_phase_key(),
		hero_id
	)
	for st in matches:
		_enqueue_story_if_eligible(st)


func _check_defense_won_stories() -> void:
	if _is_game_over or _story_overlay == null or GlobalData.is_roguelike_mode():
		return
	var cleared_wave: int = maxi(1, GlobalData.defense_wave - 1)
	var matches: Array[Dictionary] = DataManager.get_matching_stories(
		"DEFENSE_WON",
		TimeManager.current_year,
		TimeManager.get_season_key(),
		TimeManager.current_day_of_month,
		"DEFENSE",
		"",
		cleared_wave
	)
	for st in matches:
		_enqueue_story_if_eligible(st)


func _on_boss_defeated_for_story(dungeon_id: String, boss_count: int) -> void:
	if _is_game_over or _story_overlay == null or GlobalData.is_roguelike_mode():
		return
	var matches: Array[Dictionary] = DataManager.get_matching_stories(
		"BOSS_DEFEATED",
		TimeManager.current_year,
		TimeManager.get_season_key(),
		TimeManager.current_day_of_month,
		"DUNGEON",
		"",
		0,
		dungeon_id,
		boss_count
	)
	for st in matches:
		_enqueue_story_if_eligible(st)


func _on_story_requested(story_id: String) -> void:
	if GlobalData.is_roguelike_mode():
		return
	var st: Dictionary = DataManager.get_story(story_id)
	if st.is_empty():
		return
	_enqueue_story_if_eligible(st)


func _enqueue_story_if_eligible(st: Dictionary) -> void:
	if _story_overlay == null or st.is_empty():
		return
	var sid: String = str(st.get("id", "")).strip_edges()
	if sid.is_empty():
		return
	if bool(st.get("play_once", true)) and GlobalData.has_played_story(sid):
		return
	var req_flag: String = str(st.get("require_flag", "")).strip_edges()
	if not req_flag.is_empty() and not bool(GlobalData.get_story_flag(req_flag, false)):
		return
	if _story_overlay.is_playing():
		if not _story_queue.has(sid):
			_story_queue.append(sid)
		return
	_play_story_now(sid)


func _play_story_now(story_id: String) -> void:
	if _story_overlay == null:
		return
	var st: Dictionary = DataManager.get_story(story_id)
	if st.is_empty():
		return
	if _story_overlay.play_story(st):
		GlobalData.mark_story_played(story_id)


func _on_story_finished(_story_id: String) -> void:
	_refresh_top_bar()
	while not _story_queue.is_empty():
		var next_id: String = _story_queue[0]
		_story_queue.remove_at(0)
		var st: Dictionary = DataManager.get_story(next_id)
		if st.is_empty():
			continue
		if bool(st.get("play_once", true)) and GlobalData.has_played_story(next_id):
			continue
		if _story_overlay.play_story(st):
			GlobalData.mark_story_played(next_id)
			return


# ==========================================
# 1년차 로그라이크 원정 종료 · 계정 메타 보상 정산 UI
# ==========================================
func _setup_roguelike_result_and_abandon_ui() -> void:
	_abandon_confirm_dialog = ConfirmationDialog.new()
	_abandon_confirm_dialog.title = "1년차 로그라이크 원정 포기"
	_abandon_confirm_dialog.ok_button_text = "원정 종료 및 정산"
	_abandon_confirm_dialog.cancel_button_text = "계속 진행"
	_abandon_confirm_dialog.confirmed.connect(_on_confirm_abandon_roguelike)
	add_child(_abandon_confirm_dialog)

	_roguelike_result_overlay = ColorRect.new()
	_roguelike_result_overlay.name = "RoguelikeResultOverlay"
	_roguelike_result_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_roguelike_result_overlay.color = Color(0.02, 0.03, 0.06, 0.88)
	_roguelike_result_overlay.visible = false
	_roguelike_result_overlay.z_index = 110
	add_child(_roguelike_result_overlay)

	var outer_margin := MarginContainer.new()
	outer_margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	outer_margin.add_theme_constant_override("margin_left", 120)
	outer_margin.add_theme_constant_override("margin_top", 44)
	outer_margin.add_theme_constant_override("margin_right", 120)
	outer_margin.add_theme_constant_override("margin_bottom", 44)
	_roguelike_result_overlay.add_child(outer_margin)

	var panel := PanelContainer.new()
	panel.name = "RoguelikeResultPanel"
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	panel.add_theme_stylebox_override(
		"panel",
		AssetManager.make_panel_style(Color(0.08, 0.10, 0.16, 0.98), AssetManager.COL_BORDER_GOLD, 12, 2, 0)
	)
	outer_margin.add_child(panel)

	var inner_margin := MarginContainer.new()
	inner_margin.add_theme_constant_override("margin_left", 28)
	inner_margin.add_theme_constant_override("margin_top", 22)
	inner_margin.add_theme_constant_override("margin_right", 28)
	inner_margin.add_theme_constant_override("margin_bottom", 22)
	panel.add_child(inner_margin)

	var root_vbox := VBoxContainer.new()
	root_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root_vbox.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_vbox.add_theme_constant_override("separation", 12)
	inner_margin.add_child(root_vbox)

	_roguelike_result_title_label = Label.new()
	_roguelike_result_title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_roguelike_result_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_roguelike_result_title_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_roguelike_result_title_label.add_theme_font_size_override("font_size", 26)
	root_vbox.add_child(_roguelike_result_title_label)

	_roguelike_result_reason_label = Label.new()
	_roguelike_result_reason_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_roguelike_result_reason_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_roguelike_result_reason_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_roguelike_result_reason_label.add_theme_font_size_override("font_size", 14)
	_roguelike_result_reason_label.modulate = Color(0.84, 0.88, 0.96)
	root_vbox.add_child(_roguelike_result_reason_label)

	root_vbox.add_child(HSeparator.new())

	var scroll := ScrollContainer.new()
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = false
	root_vbox.add_child(scroll)

	_roguelike_result_body_vbox = VBoxContainer.new()
	_roguelike_result_body_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_roguelike_result_body_vbox.add_theme_constant_override("separation", 10)
	scroll.add_child(_roguelike_result_body_vbox)

	_roguelike_result_confirm_button = Button.new()
	_roguelike_result_confirm_button.custom_minimum_size = Vector2(0, 50)
	_roguelike_result_confirm_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_roguelike_result_confirm_button.add_theme_font_size_override("font_size", 17)
	_roguelike_result_confirm_button.text = "✓ 보상 수령 확인 · 타이틀 로비로 복귀"
	AssetManager.style_cta_button(_roguelike_result_confirm_button, "gold", 8)
	_roguelike_result_confirm_button.pressed.connect(_on_roguelike_result_confirm_pressed)
	root_vbox.add_child(_roguelike_result_confirm_button)


func _on_confirm_abandon_roguelike() -> void:
	if _is_game_over:
		return
	defense_scene.stop_battle()
	_trigger_roguelike_run_end("ABANDON", "지휘관의 판단으로 1년차 로그라이크 원정을 조기 종료하고 귀환했습니다.")


func _trigger_roguelike_run_end(end_reason: String, detail_reason: String) -> void:
	if _is_game_over and _roguelike_result_overlay != null and _roguelike_result_overlay.visible:
		return
	_is_game_over = true
	var is_victory: bool = (end_reason == "VICTORY")
	if is_victory:
		GlobalData.victory_achieved = true

	var st: Dictionary = GlobalData.run_stats
	var run_summary: Dictionary = {
		"is_victory": is_victory,
		"end_reason": end_reason,
		"days_survived": GlobalData.current_day,
		"defenses_won": int(st.get("defenses_won", 0)),
		"bosses_defeated": int(st.get("bosses_defeated", 0)),
		"wall_hp": GlobalData.wall_hp,
		"wall_max_hp": GlobalData.wall_max_hp,
	}

	var reward: Dictionary = {}
	if AccountManager != null:
		if not GlobalData.roguelike_meta_settled:
			reward = AccountManager.grant_roguelike_run_rewards(run_summary)
			var rk_str: String = str(GlobalData.evaluate_victory_rank().get("rank", "C")) if is_victory else "-"
			AccountManager.record_run_chronicle(GlobalData.build_run_chronicle_snapshot(end_reason, rk_str, detail_reason))
			GlobalData.roguelike_meta_settled = true
			if SaveManager != null:
				SaveManager.delete_roguelike_run()
		else:
			reward = AccountManager.calculate_roguelike_run_rewards(run_summary)
			reward["new_gacha_currency"] = AccountManager.gacha_currency
			reward["new_upgrade_shards"] = AccountManager.upgrade_shards

	if _roguelike_result_overlay == null:
		_setup_roguelike_result_and_abandon_ui()

	match end_reason:
		"VICTORY":
			_roguelike_result_title_label.text = "★ 1년차 로그라이크 원정 완전 제패! (120일 돌파) ★"
			_roguelike_result_title_label.add_theme_color_override("font_color", Color(1.0, 0.86, 0.34))
			AssetManager.style_cta_button(_roguelike_result_confirm_button, "gold", 8)
		"ABANDON":
			_roguelike_result_title_label.text = "🏳 1년차 로그라이크 원정 귀환 정산"
			_roguelike_result_title_label.add_theme_color_override("font_color", Color(0.64, 0.86, 1.0))
			AssetManager.style_cta_button(_roguelike_result_confirm_button, "azure", 8)
		_:
			_roguelike_result_title_label.text = "⚔ 1년차 로그라이크 원정 종료 (방어 실패)"
			_roguelike_result_title_label.add_theme_color_override("font_color", Color(1.0, 0.45, 0.40))
			AssetManager.style_cta_button(_roguelike_result_confirm_button, "azure", 8)

	_roguelike_result_reason_label.text = detail_reason
	_populate_roguelike_result_body(reward, is_victory)
	game_over_overlay.visible = false
	game_victory_overlay.visible = false
	_roguelike_result_overlay.visible = true


func _populate_roguelike_result_body(reward: Dictionary, is_victory: bool) -> void:
	GlobalData.clear_children(_roguelike_result_body_vbox)

	# 1) 원정 기록 요약 카드
	var rec_panel := PanelContainer.new()
	rec_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rec_panel.add_theme_stylebox_override(
		"panel",
		AssetManager.make_panel_style(Color(0.10, 0.12, 0.19, 0.96), AssetManager.COL_BORDER, 8, 1, 14)
	)
	var rec_vbox := VBoxContainer.new()
	rec_vbox.add_theme_constant_override("separation", 6)
	rec_panel.add_child(rec_vbox)
	_roguelike_result_body_vbox.add_child(rec_panel)

	var rec_hdr := Label.new()
	rec_hdr.add_theme_font_size_override("font_size", 15)
	rec_hdr.add_theme_color_override("font_color", Color(0.98, 0.85, 0.48))
	rec_hdr.text = "■ 원정 최종 기록"
	rec_vbox.add_child(rec_hdr)

	var rec_lbl := Label.new()
	rec_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rec_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	rec_lbl.add_theme_font_size_override("font_size", 14)
	var rank_line: String = ""
	if is_victory:
		var r_info: Dictionary = GlobalData.evaluate_victory_rank()
		rank_line = "\n• 최종 평가: %s 랭크 — %s (%d점)" % [str(r_info.get("rank", "A")), str(r_info.get("title", "")), int(r_info.get("score", 0))]
	rec_lbl.text = (
		"• 도달 일수: %d / 120일 (%d년차 %s %d일)\n"
		+ "• 디펜스 웨이브 승리: %d회  |  보스 격파: %d회\n"
		+ "• 최종 성벽 보존도: %d / %d (%d%%)  |  보유 영웅: %d명%s"
	) % [
		int(reward.get("days_survived", GlobalData.current_day)),
		TimeManager.current_year,
		TimeManager.get_season_name(),
		TimeManager.current_day_of_month,
		int(reward.get("defenses_won", 0)),
		int(reward.get("bosses_defeated", 0)),
		int(reward.get("wall_hp", 0)),
		int(reward.get("wall_max_hp", 100)),
		int(reward.get("wall_ratio_pct", 0)),
		GlobalData.hero_roster.size(),
		rank_line,
	]
	rec_vbox.add_child(rec_lbl)

	# 2) 계정 영구 메타 보상 정산 내역 카드
	var rew_panel := PanelContainer.new()
	rew_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rew_panel.add_theme_stylebox_override(
		"panel",
		AssetManager.make_panel_style(Color(0.11, 0.14, 0.21, 0.97), AssetManager.COL_BORDER_GOLD, 8, 2, 14)
	)
	var rew_vbox := VBoxContainer.new()
	rew_vbox.add_theme_constant_override("separation", 6)
	rew_panel.add_child(rew_vbox)
	_roguelike_result_body_vbox.add_child(rew_panel)

	var rew_hdr := Label.new()
	rew_hdr.add_theme_font_size_override("font_size", 16)
	rew_hdr.add_theme_color_override("font_color", Color(1.0, 0.88, 0.44))
	rew_hdr.text = "★ 계정 영구 메타 보상 정산 (user://account_data.json 저장 완료)"
	rew_vbox.add_child(rew_hdr)

	if bool(reward.get("early_abandon_blocked", false)):
		var warn_lbl := Label.new()
		warn_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		warn_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		warn_lbl.add_theme_font_size_override("font_size", 14)
		warn_lbl.add_theme_color_override("font_color", Color(1.0, 0.48, 0.42))
		warn_lbl.text = "⚠ 1차 디펜스 웨이브(5일차) 승리 전 조기 포기로 계정 메타 보상이 지급되지 않습니다."
		rew_vbox.add_child(warn_lbl)

	var rows: Array[Array] = [
		["진행 일수 보상 (%d일)" % int(reward.get("days_survived", 0)), int(reward.get("day_currency", 0)), int(reward.get("day_shards", 0))],
		["디펜스 웨이브 승리 보상 (%d회)" % int(reward.get("defenses_won", 0)), int(reward.get("defense_currency", 0)), int(reward.get("defense_shards", 0))],
		["보스 격파 보상 (%d회)" % int(reward.get("bosses_defeated", 0)), int(reward.get("boss_currency", 0)), int(reward.get("boss_shards", 0))],
		["성벽 보존도 보너스 (%d%%)" % int(reward.get("wall_ratio_pct", 0)), int(reward.get("wall_currency", 0)), int(reward.get("wall_shards", 0))],
	]
	if is_victory:
		rows.append(["★ 120일 최종 보스 격파 클리어 보너스", int(reward.get("clear_currency", 0)), int(reward.get("clear_shards", 0))])

	for r_item in rows:
		var r_hbox := HBoxContainer.new()
		r_hbox.add_theme_constant_override("separation", 12)
		rew_vbox.add_child(r_hbox)

		var lbl_name := Label.new()
		lbl_name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lbl_name.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lbl_name.add_theme_font_size_override("font_size", 14)
		lbl_name.text = "• " + str(r_item[0])
		r_hbox.add_child(lbl_name)

		var lbl_val := Label.new()
		lbl_val.add_theme_font_size_override("font_size", 14)
		lbl_val.add_theme_color_override("font_color", Color(0.82, 0.94, 1.0))
		lbl_val.text = "💎 +%d   |   🧩 +%d" % [int(r_item[1]), int(r_item[2])]
		r_hbox.add_child(lbl_val)

	rew_vbox.add_child(HSeparator.new())

	var total_lbl := Label.new()
	total_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	total_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	total_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	total_lbl.add_theme_font_size_override("font_size", 18)
	total_lbl.add_theme_color_override("font_color", Color(0.62, 0.98, 0.76))
	total_lbl.text = "총 획득 보상:  💎 소환석 +%d (보유 %d)   |   🧩 영웅 조각 +%d (보유 %d)" % [
		int(reward.get("total_currency", 0)),
		int(reward.get("new_gacha_currency", AccountManager.gacha_currency if AccountManager != null else 0)),
		int(reward.get("total_shards", 0)),
		int(reward.get("new_upgrade_shards", AccountManager.upgrade_shards if AccountManager != null else 0)),
	]
	rew_vbox.add_child(total_lbl)


func _on_roguelike_result_confirm_pressed() -> void:
	GlobalData.hide_detail_popup()
	if SaveManager != null:
		SaveManager.delete_roguelike_run()
	get_tree().change_scene_to_file(TITLE_SCENE_PATH)
