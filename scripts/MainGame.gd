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
var _help_overlay: ColorRect = null
var _story_overlay: ColorRect = null
var _story_queue: Array[String] = []
var _resource_chips_hbox: HBoxContainer = null
var _resource_chip_labels: Dictionary = {} # key -> {"panel": PanelContainer, "label": Label}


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
	GlobalData.story_requested.connect(_on_story_requested)
	GlobalData.hero_recruited.connect(_on_hero_recruited)

	_setup_help_and_story_overlays()

	settlement_next_day_button.pressed.connect(_on_settlement_next_day_pressed)
	save_button.pressed.connect(_on_save_pressed)
	title_button.pressed.connect(_on_return_to_title_pressed)
	reset_game_button.pressed.connect(_on_restart_pressed)
	game_over_restart_button.pressed.connect(_on_restart_pressed)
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

	if GlobalData.current_phase == GlobalData.GamePhase.SETTLEMENT:
		_run_daily_settlement()
	_sync_all_views()
	_update_phase_bgm()
	call_deferred("_check_and_trigger_phase_stories")


func _on_time_updated() -> void:
	_sync_all_views()


func _on_phase_changed(new_phase: GlobalData.GamePhase) -> void:
	_in_offense_combat = false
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
		_story_overlay.visible = false
	game_over_overlay.visible = false
	game_victory_overlay.visible = false
	save_button.text = "저장"


## 던전 노드맵에서 전투/정예/보스 노드 클릭 시 OffenseScene으로 전환
func _on_dungeon_combat_requested(is_boss: bool, atk_bonus: int, hp_bonus: int, is_elite: bool = false, encounter_type: String = "NORMAL") -> void:
	if _is_game_over:
		return
	_in_offense_combat = true
	_sync_all_views()
	_update_phase_bgm()
	offense_scene.start_battle(is_boss, atk_bonus, hp_bonus, is_elite, encounter_type)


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
		if GlobalData.current_phase == GlobalData.GamePhase.DUNGEON:
			TimeManager.advance_phase()
		_sync_all_views()
		_update_phase_bgm()
		return

	_in_offense_combat = false
	dungeon_map_scene.on_external_combat_victory(is_boss)
	_sync_all_views()


## 오펜스 전투 패배(전멸): 영구 게임오버 대신 긴급 퇴각 상태로 전환 (실제 마을 송환은 복귀 버튼에서 수행)
func _on_offense_battle_finished(victory: bool) -> void:
	if not victory and not _is_game_over:
		_refresh_top_bar()


## 디펜스 종료 처리 (성벽 파괴 시 게임 오버 / 3년차 최종 결전 승리 시 엔딩 화면)
func _on_defense_finished(victory: bool) -> void:
	if _is_game_over:
		return
	if not victory:
		_trigger_game_over("성벽이 붕괴되어 몬스터 침공을 막지 못했습니다.")
		return
	if TimeManager.is_final_battle_day():
		_trigger_victory_ending()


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

		# 1) [직능별 생산량 × 작업 명령 배율] 및 [세율에 따른 세수] 일괄 지급
		GlobalData.apply_deltas({
			"food": int(s["food_prod"]),
			"wood": int(s["wood_prod"]),
			"stone": int(s["stone_prod"]),
			"materials": int(s["mat_prod"]),
			"gold": int(s["tax_gold"]),
		})

		var note_lines: PackedStringArray = []
		var t_mult: float = float(s.get("territory_mult", 1.0))
		var sf_mult: float = float(s.get("season_food_mult", 1.0))
		var sm_mult: float = float(s.get("season_mat_mult", 1.0))
		var season_lbl: String = str(s.get("season_label", "봄"))
		var mod_tags: PackedStringArray = []
		mod_tags.append("%s 식량×%.0f%%/자재×%.0f%%" % [season_lbl, sf_mult * 100.0, sm_mult * 100.0])
		if t_mult < 0.999:
			mod_tags.append("⚠영지디버프 ×%.0f%%" % (t_mult * 100.0))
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
				GlobalData.grant_territory_unity_buff("비상 고급 식량 기근 방어", 3)
				note_lines.append("• ★ [비상 대체 배급 · %s] 일반 식량 %d 부족 → 고급 식량 %d개 대체 소비로 기근 방어! (3일간 영지 결속 발동: 생산 +10%% · 피로도 -15%%)" % [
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
			settled_guards * 4,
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
		if not res_prog.is_empty():
			if bool(res_prog.get("completed", false)):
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
		SaveManager.save_to_slot(SaveManager.active_slot)


func _on_save_pressed() -> void:
	if _is_game_over:
		return
	if SaveManager.save_to_slot(SaveManager.active_slot):
		save_button.text = "저장됨 (슬롯%d)" % SaveManager.active_slot
		await get_tree().create_timer(1.2).timeout
		if is_inside_tree():
			save_button.text = "저장"


func _on_return_to_title_pressed() -> void:
	get_tree().change_scene_to_file(TITLE_SCENE_PATH)


func _trigger_game_over(reason: String) -> void:
	_is_game_over = true
	game_over_reason_label.text = reason
	game_over_record_label.text = "생존 기록: %d년차 %s %d일 (총 %d일차)" % [
		TimeManager.current_year,
		TimeManager.get_season_name(),
		TimeManager.current_day_of_month,
		GlobalData.current_day,
	]
	game_over_overlay.visible = true


func _trigger_victory_ending() -> void:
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
	victory_stats_label.text = (
		"[누적 클리어 통계]\n\n"
		+ "• 성벽 디펜스 승리: %d회\n\n"
		+ "• 던전 보스 격파: %d회\n\n"
		+ "• 던전 클리어: %d회\n\n"
		+ "• 영웅 영입: %d명\n\n"
		+ "• 정책 · 던전 이벤트 해결: %d건\n\n"
		+ "• 최종 보유 자원: 골드 %d | 식량 %d | 자재 %d"
	) % [
		int(st.get("defenses_won", 0)),
		int(st.get("bosses_defeated", 0)),
		int(st.get("dungeons_cleared", 0)),
		int(st.get("heroes_recruited", 0)),
		int(st.get("events_resolved", 0)),
		GlobalData.get_resource("gold"),
		GlobalData.get_resource("food"),
		GlobalData.get_resource("materials"),
	]

	game_victory_overlay.visible = true


func _on_victory_endless_pressed() -> void:
	GlobalData.is_endless_mode = true
	GlobalData.victory_achieved = true
	game_victory_overlay.visible = false
	if GlobalData.current_phase == GlobalData.GamePhase.DEFENSE:
		TimeManager.advance_phase()
	SaveManager.save_to_slot(SaveManager.active_slot)
	_sync_all_views()


func _on_restart_pressed() -> void:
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
	date_label.text = "%d년차 %s (%d월) %d일 [총 %d일]" % [
		TimeManager.current_year,
		TimeManager.get_season_name(),
		TimeManager.current_month,
		TimeManager.current_day_of_month,
		GlobalData.current_day,
	]

	if TimeManager.is_final_battle_day():
		day_type_label.text = "[★ 최종 결전일]"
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
		_help_button.custom_minimum_size = Vector2(76, 32)
		_help_button.tooltip_text = "영지 운영 · 5일 주기 · 직군/기질/던전 핵심 가이드를 봅니다."
		AssetManager.style_cta_button(_help_button, "azure", 6)
		_help_button.pressed.connect(_on_help_button_pressed)
		btn_parent.add_child(_help_button)
		btn_parent.move_child(_help_button, save_button.get_index())

	_help_overlay = HELP_OVERLAY_SCRIPT.new()
	add_child(_help_overlay)

	_story_overlay = STORY_OVERLAY_SCRIPT.new()
	_story_overlay.story_finished.connect(_on_story_finished)
	add_child(_story_overlay)


func _on_help_button_pressed() -> void:
	if _help_overlay != null:
		_help_overlay.visible = true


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
	if _is_game_over or _story_overlay == null:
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
	if _is_game_over or _story_overlay == null:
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


func _on_story_requested(story_id: String) -> void:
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
