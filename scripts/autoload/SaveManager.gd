extends Node
## 최대 3개 슬롯의 게임 저장/불러오기 및 환경설정 관리 싱글톤 (Autoload: SaveManager)

const MAX_SLOTS: int = 3
const AUTOSAVE_SLOT_ID: int = 0
const SAVE_PATH_TEMPLATE: String = "user://save_slot_%d.json"
const AUTOSAVE_PATH: String = "user://save_autosave.json"
const LEGACY_SINGLE_SAVE_PATHS: Array[String] = [
	"user://save.json",
	"user://save_game.json",
	"user://scenario_save.json",
]
const ROGUELIKE_RUN_PATH: String = "user://roguelike_run.json"
const SETTINGS_PATH: String = "user://settings.json"

signal save_slots_updated()
signal roguelike_run_updated()
signal settings_updated()

var active_slot: int = 1

# --- 환경설정 ---
var master_volume: float = 1.0
var bgm_volume: float = 0.8
var sfx_volume: float = 0.8
var fullscreen: bool = false
var procedural_sfx_enabled: bool = true
var camera_shake_enabled: bool = true


func _ready() -> void:
	_migrate_legacy_single_save()
	load_settings()
	apply_settings()


## 기존 구버전 단일 세이브 파일이 존재하고 슬롯 1이 비어 있으면 슬롯 1로 안전하게 자동 마이그레이션합니다.
func _migrate_legacy_single_save() -> void:
	var slot1_path: String = get_slot_path(1)
	if FileAccess.file_exists(slot1_path):
		return
	for legacy_path in LEGACY_SINGLE_SAVE_PATHS:
		if not FileAccess.file_exists(legacy_path):
			continue
		var rf := FileAccess.open(legacy_path, FileAccess.READ)
		if rf == null:
			continue
		var raw_text: String = rf.get_as_text()
		rf.close()
		var parsed: Variant = JSON.parse_string(raw_text)
		if typeof(parsed) != TYPE_DICTIONARY:
			continue
		var d: Dictionary = (parsed as Dictionary).duplicate(true)
		d["slot"] = 1
		if not d.has("saved_at") or str(d.get("saved_at", "")).is_empty():
			d["saved_at"] = Time.get_datetime_string_from_system(false, true)
		var wf := FileAccess.open(slot1_path, FileAccess.WRITE)
		if wf != null:
			wf.store_string(JSON.stringify(d, "\t"))
			wf.close()
			var abs_old: String = ProjectSettings.globalize_path(legacy_path)
			var abs_bak: String = abs_old + ".migrated.bak"
			if FileAccess.file_exists(legacy_path):
				DirAccess.rename_absolute(abs_old, abs_bak)
			print("SaveManager: 기존 단일 세이브(%s)를 시나리오 슬롯 1로 자동 마이그레이션했습니다." % legacy_path)
			break


func get_slot_path(slot_index: int) -> String:
	return SAVE_PATH_TEMPLATE % clampi(slot_index, 1, MAX_SLOTS)


func has_save(slot_index: int) -> bool:
	return FileAccess.file_exists(get_slot_path(slot_index))


func has_autosave() -> bool:
	return FileAccess.file_exists(AUTOSAVE_PATH)


func has_roguelike_run() -> bool:
	return FileAccess.file_exists(ROGUELIKE_RUN_PATH)


func _read_summary_from_path(path: String, slot_index: int) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {"exists": false, "slot": slot_index}

	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return {"exists": false, "slot": slot_index}

	var parsed: Variant = JSON.parse_string(file.get_as_text())
	if typeof(parsed) != TYPE_DICTIONARY:
		return {"exists": false, "slot": slot_index}

	var data: Dictionary = parsed
	var gd: Dictionary = data.get("global_data", {})
	var tm: Dictionary = data.get("time_manager", {})
	var res: Dictionary = gd.get("resources", {})
	var roster: Variant = gd.get("hero_roster", [])
	var r_stats: Dictionary = gd.get("run_stats", {}) if typeof(gd.get("run_stats", {})) == TYPE_DICTIONARY else {}
	var raw_relics: Variant = gd.get("owned_relics", [])
	var relic_count: int = (raw_relics as Array).size() if typeof(raw_relics) == TYPE_ARRAY else 0
	var conquered_sectors: int = 0
	var total_sectors: int = 0
	var raw_ws: Variant = gd.get("world_sector_state", {})
	if typeof(raw_ws) == TYPE_DICTIONARY:
		var secs: Variant = (raw_ws as Dictionary).get("sectors", {})
		if typeof(secs) == TYPE_DICTIONARY:
			total_sectors = (secs as Dictionary).size()
			for sk in (secs as Dictionary):
				var s_rt: Variant = (secs as Dictionary)[sk]
				if typeof(s_rt) == TYPE_DICTIONARY and bool((s_rt as Dictionary).get("conquered", false)):
					conquered_sectors += 1

	return {
		"exists": true,
		"slot": slot_index,
		"is_autosave": (path == AUTOSAVE_PATH),
		"game_mode": str(gd.get("game_mode", GlobalData.GAME_MODE_SCENARIO)),
		"year": int(tm.get("current_year", 1)),
		"season": int(tm.get("current_season", TimeManager.Season.SPRING)),
		"month": int(tm.get("current_month", 1)),
		"day_of_month": int(tm.get("current_day_of_month", 1)),
		"total_day": int(gd.get("current_day", 1)),
		"phase": int(gd.get("current_phase", GlobalData.GamePhase.MANAGEMENT)),
		"gold": int(res.get("gold", 0)),
		"food": int(res.get("food", 0)),
		"fine_food": int(res.get("fine_food", 0)),
		"materials": int(res.get("materials", 0)),
		"wall_hp": int(gd.get("wall_hp", 100)),
		"wall_max_hp": int(gd.get("wall_max_hp", 100)),
		"roster_count": (roster as Array).size() if typeof(roster) == TYPE_ARRAY else 0,
		"relic_count": relic_count,
		"conquered_sectors": conquered_sectors,
		"total_sectors": total_sectors,
		"defenses_won": int(r_stats.get("defenses_won", 0)),
		"saved_at": str(data.get("saved_at", "")),
	}


## 3년차 시나리오 슬롯 요약 정보를 반환합니다.
func get_slot_summary(slot_index: int) -> Dictionary:
	return _read_summary_from_path(get_slot_path(slot_index), slot_index)


## 3년차 시나리오 전용 자동저장 슬롯(user://save_autosave.json) 요약 정보를 반환합니다.
func get_autosave_summary() -> Dictionary:
	return _read_summary_from_path(AUTOSAVE_PATH, AUTOSAVE_SLOT_ID)


## 1년차 로그라이크 전용 단일 런 슬롯(user://roguelike_run.json) 요약 정보를 반환합니다.
func get_roguelike_run_summary() -> Dictionary:
	return _read_summary_from_path(ROGUELIKE_RUN_PATH, 0)


func build_save_payload(slot_index: int) -> Dictionary:
	var idx: int = clampi(slot_index, 1, MAX_SLOTS)
	return {
		"version": 1,
		"slot": idx,
		"saved_at": Time.get_datetime_string_from_system(false, true),
		"global_data": {
			"game_mode": GlobalData.game_mode,
			"roguelike_meta_settled": GlobalData.roguelike_meta_settled,
			"roguelike_boss_rescue_used": GlobalData.roguelike_boss_rescue_used,
			"scenario_claimed_monthly_boss_days": GlobalData.scenario_claimed_monthly_boss_days.duplicate(),
			"scenario_ending_meta_claimed": GlobalData.scenario_ending_meta_claimed,
			"current_phase": int(GlobalData.current_phase),
			"current_day": GlobalData.current_day,
			"last_management_day": GlobalData.last_management_day,
			"last_policy_event_resolved_day": GlobalData.last_policy_event_resolved_day,
			"last_settled_day": GlobalData.last_settled_day,
			"daily_train_count": GlobalData.daily_train_count,
			"daily_fine_food_expedition_buff": GlobalData.daily_fine_food_expedition_buff,
			"daily_food_trade_used": GlobalData.daily_food_trade_used,
			"skipped_expedition_today": GlobalData.skipped_expedition_today,
			"dungeon_expedition_failed_today": GlobalData.dungeon_expedition_failed_today,
			"miracle_survival_rate_override": GlobalData.miracle_survival_rate_override,
			"resources": GlobalData.resources.duplicate(true),
			"citizen_morale": GlobalData.citizen_morale,
			"population": GlobalData.population,
			"max_population": GlobalData.max_population,
			"pop_jobs": GlobalData.pop_jobs.duplicate(true),
			"prev_night_guards": GlobalData.prev_night_guards,
			"selected_field_dungeon_id": GlobalData.selected_field_dungeon_id,
			"completed_beginner_goals": GlobalData.completed_beginner_goals.duplicate(),
			"unity_buff_days": GlobalData.unity_buff_days,
			"unity_buff_reason": GlobalData.unity_buff_reason,
			"last_forecast_day": GlobalData.last_forecast_day,
			"active_forecast_crisis": GlobalData.active_forecast_crisis.duplicate(true),
			"work_directive": GlobalData.work_directive,
			"tax_policy": GlobalData.tax_policy,
			"ration_policy": GlobalData.ration_policy,
			"auto_substitute_fine_food": GlobalData.auto_substitute_fine_food,
			"last_feast_day": GlobalData.last_feast_day,
			"pending_refugees": GlobalData.pending_refugees,
			"last_refugee_arrival_day": GlobalData.last_refugee_arrival_day,
			"rebellion_risk_accum": GlobalData.rebellion_risk_accum,
			"merchant_present": GlobalData.merchant_present,
			"next_merchant_day": GlobalData.next_merchant_day,
			"merchant_last_rolled_day": GlobalData.merchant_last_rolled_day,
			"merchant_offers": GlobalData.merchant_offers.duplicate(true),
			"last_supply_caravan_day": GlobalData.last_supply_caravan_day,
			"town_ap": GlobalData.town_ap,
			"farm_level": GlobalData.farm_level,
			"lumber_mill_level": GlobalData.lumber_mill_level,
			"housing_level": GlobalData.housing_level,
			"wall_max_hp": GlobalData.wall_max_hp,
			"wall_hp": GlobalData.wall_hp,
			"wall_level": GlobalData.wall_level,
			"defense_wave": GlobalData.defense_wave,
			"outpost_weakened_stacks": GlobalData.outpost_weakened_stacks,
			"defense_wall_atk_bonus": GlobalData.defense_wall_atk_bonus,
			"base_tower_atk_level": GlobalData.base_tower_atk_level,
			"base_tower_spd_level": GlobalData.base_tower_spd_level,
			"owned_towers": GlobalData.owned_towers.duplicate(),
			"equipped_tower_slots": GlobalData.equipped_tower_slots.duplicate(),
			"completed_research_ids": GlobalData.completed_research_ids.duplicate(),
			"repeatable_research_levels": GlobalData.repeatable_research_levels.duplicate(true),
			"owned_relics": GlobalData.owned_relics.duplicate(true),
			"active_research_id": GlobalData.active_research_id,
			"active_research_days_left": GlobalData.active_research_days_left,
			"territory_debuff_name": GlobalData.territory_debuff_name,
			"territory_debuff_rate": GlobalData.territory_debuff_rate,
			"territory_debuff_days": GlobalData.territory_debuff_days,
			"rebellion_risk": GlobalData.rebellion_risk,
			"rebellion_suppression_active": GlobalData.rebellion_suppression_active,
			"uprising_cooldown_days": GlobalData.uprising_cooldown_days,
			"forced_directive_key": GlobalData.forced_directive_key,
			"forced_directive_days": GlobalData.forced_directive_days,
			"forced_tax_key": GlobalData.forced_tax_key,
			"forced_tax_days": GlobalData.forced_tax_days,
			"forced_ration_key": GlobalData.forced_ration_key,
			"forced_ration_days": GlobalData.forced_ration_days,
			"forced_schedule_mode": GlobalData.forced_schedule_mode,
			"bad_choice_streak": GlobalData.bad_choice_streak,
			"field_dungeon_state": GlobalData.field_dungeon_state.duplicate(true),
			"world_sector_state": GlobalData.world_sector_state.duplicate(true),
			"selected_sector_id": GlobalData.selected_sector_id,
			"sector_command_cost_bonus": GlobalData.sector_command_cost_bonus,
			"active_mini_dungeon_state": GlobalData.active_mini_dungeon_state.duplicate(true),
			"active_dungeon_difficulty_bonus": GlobalData.active_dungeon_difficulty_bonus,
			"dungeon_threat_enemy_mult": GlobalData.dungeon_threat_enemy_mult,
			"dungeon_run_spd_bonus": GlobalData.dungeon_run_spd_bonus,
			"upcoming_defense_elements": GlobalData.upcoming_defense_elements.duplicate(),
			"played_story_ids": GlobalData.played_story_ids.duplicate(),
			"story_flags": GlobalData.story_flags.duplicate(true),
			"resolved_once_event_ids": GlobalData.resolved_once_event_ids.duplicate(),
			"policy_event_deck_ids": GlobalData.policy_event_deck_ids.duplicate(),
			"last_policy_event_id": GlobalData.last_policy_event_id,
			"dungeon_floor": GlobalData.dungeon_floor,
			"next_hero_uid": GlobalData.next_hero_uid,
			"hero_roster": GlobalData.hero_roster.duplicate(true),
			"next_equip_inst_id": GlobalData.next_equip_inst_id,
			"equipment_inventory": GlobalData.equipment_inventory.duplicate(true),
			"item_inventory": GlobalData.item_inventory.duplicate(true),
			"party_presets": GlobalData.party_presets.duplicate(true),
			"selected_party_index": GlobalData.selected_party_index,
			"auto_battle_mode": GlobalData.auto_battle_mode,
			"battle_speed_mult": GlobalData.battle_speed_mult,
			"run_stats": GlobalData.run_stats.duplicate(true),
			"victory_achieved": GlobalData.victory_achieved,
			"is_endless_mode": GlobalData.is_endless_mode,
		},
		"time_manager": {
			"current_year": TimeManager.current_year,
			"current_month": TimeManager.current_month,
			"current_season": int(TimeManager.current_season),
			"current_day_of_month": TimeManager.current_day_of_month,
		},
	}


## 현재 진행 중인 모드에 따라 시나리오 수동 슬롯 또는 로그라이크 단일 런 파일에 저장합니다.
func save_current_run() -> bool:
	if GlobalData.is_roguelike_mode():
		return save_roguelike_run()
	return save_to_slot(active_slot)


## 일차 전환·디펜스 클리어 등 자동저장 시점 호출:
## - 로그라이크 모드: 전용 단일 런 파일(roguelike_run.json) 갱신
## - 시나리오 모드: 별도의 자동저장 슬롯(save_autosave.json)에 저장 (수동 슬롯 1~3 보존)
func autosave_current_run() -> bool:
	if GlobalData.is_roguelike_mode():
		return save_roguelike_run()
	return save_autosave()


func save_autosave() -> bool:
	var payload: Dictionary = build_save_payload(active_slot)
	payload["is_autosave"] = true
	var file := FileAccess.open(AUTOSAVE_PATH, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(JSON.stringify(payload, "\t"))
	save_slots_updated.emit()
	return true


func load_autosave() -> bool:
	if not FileAccess.file_exists(AUTOSAVE_PATH):
		return false
	var file := FileAccess.open(AUTOSAVE_PATH, FileAccess.READ)
	if file == null:
		return false
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	if typeof(parsed) != TYPE_DICTIONARY:
		return false
	var data: Dictionary = parsed
	var restored_slot: int = clampi(int(data.get("slot", active_slot)), 1, MAX_SLOTS)
	return apply_save_payload(data, restored_slot)


func delete_autosave() -> void:
	if FileAccess.file_exists(AUTOSAVE_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(AUTOSAVE_PATH))
		save_slots_updated.emit()


func save_roguelike_run() -> bool:
	var payload: Dictionary = build_save_payload(0)
	payload["slot"] = 0
	var file := FileAccess.open(ROGUELIKE_RUN_PATH, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(JSON.stringify(payload, "\t"))
	roguelike_run_updated.emit()
	return true


func load_roguelike_run() -> bool:
	if not FileAccess.file_exists(ROGUELIKE_RUN_PATH):
		return false
	var file := FileAccess.open(ROGUELIKE_RUN_PATH, FileAccess.READ)
	if file == null:
		return false
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	if typeof(parsed) != TYPE_DICTIONARY:
		return false
	var ok: bool = apply_save_payload(parsed as Dictionary, -1)
	if ok:
		GlobalData.set_game_mode(GlobalData.GAME_MODE_ROGUELIKE)
	return ok


func start_new_roguelike_run() -> void:
	GlobalData.set_game_mode(GlobalData.GAME_MODE_ROGUELIKE)
	TimeManager.reset_time()
	save_roguelike_run()


func delete_roguelike_run() -> void:
	if FileAccess.file_exists(ROGUELIKE_RUN_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(ROGUELIKE_RUN_PATH))
		roguelike_run_updated.emit()


func save_to_slot(slot_index: int) -> bool:
	var idx: int = clampi(slot_index, 1, MAX_SLOTS)
	active_slot = idx

	var payload: Dictionary = build_save_payload(idx)
	var file := FileAccess.open(get_slot_path(idx), FileAccess.WRITE)
	if file == null:
		return false

	file.store_string(JSON.stringify(payload, "\t"))
	save_slots_updated.emit()
	return true


func load_from_slot(slot_index: int) -> bool:
	var idx: int = clampi(slot_index, 1, MAX_SLOTS)
	var path: String = get_slot_path(idx)
	if not FileAccess.file_exists(path):
		return false

	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		return false

	var parsed: Variant = JSON.parse_string(file.get_as_text())
	if typeof(parsed) != TYPE_DICTIONARY:
		return false

	return apply_save_payload(parsed as Dictionary, idx)


func apply_save_payload(data: Dictionary, slot_index: int = -1) -> bool:
	var gd: Dictionary = data.get("global_data", {})
	var tm: Dictionary = data.get("time_manager", {})
	if slot_index >= 1:
		active_slot = clampi(slot_index, 1, MAX_SLOTS)

	TimeManager.current_year = int(tm.get("current_year", 1))
	TimeManager.current_month = int(tm.get("current_month", 1))
	TimeManager.current_season = int(tm.get("current_season", 0)) as TimeManager.Season
	TimeManager.current_day_of_month = int(tm.get("current_day_of_month", 1))

	GlobalData.set_game_mode(str(gd.get("game_mode", GlobalData.GAME_MODE_SCENARIO)))
	GlobalData.roguelike_meta_settled = bool(gd.get("roguelike_meta_settled", false))
	GlobalData.roguelike_boss_rescue_used = bool(gd.get("roguelike_boss_rescue_used", false))
	GlobalData.scenario_claimed_monthly_boss_days.clear()
	for mb_day in gd.get("scenario_claimed_monthly_boss_days", []):
		GlobalData.scenario_claimed_monthly_boss_days.append(int(mb_day))
	GlobalData.scenario_ending_meta_claimed = bool(gd.get("scenario_ending_meta_claimed", false))
	GlobalData.current_day = int(gd.get("current_day", 1))
	GlobalData.last_management_day = int(gd.get("last_management_day", -1))
	GlobalData.last_policy_event_resolved_day = int(gd.get("last_policy_event_resolved_day", -1))
	GlobalData.last_settled_day = int(gd.get("last_settled_day", -1))
	GlobalData.daily_train_count = maxi(0, int(gd.get("daily_train_count", 0)))
	GlobalData.daily_fine_food_expedition_buff = bool(gd.get("daily_fine_food_expedition_buff", false))
	GlobalData.daily_food_trade_used = bool(gd.get("daily_food_trade_used", false))
	GlobalData.skipped_expedition_today = bool(gd.get("skipped_expedition_today", false))
	GlobalData.dungeon_expedition_failed_today = bool(gd.get("dungeon_expedition_failed_today", false))
	GlobalData.miracle_survival_rate_override = float(gd.get("miracle_survival_rate_override", -1.0))
	GlobalData.resources = gd.get("resources", GlobalData.resources).duplicate(true)
	if not GlobalData.resources.has("fine_food"):
		GlobalData.resources["fine_food"] = 2
	GlobalData.citizen_morale = int(gd.get("citizen_morale", 70))
	GlobalData.population = maxi(0, int(gd.get("population", 10)))
	GlobalData.housing_level = maxi(1, int(gd.get("housing_level", 1)))
	GlobalData.max_population = int(gd.get("max_population", GlobalData.get_max_population_for_level(GlobalData.housing_level)))
	var raw_jobs: Variant = gd.get("pop_jobs", {})
	if typeof(raw_jobs) == TYPE_DICTIONARY and not (raw_jobs as Dictionary).is_empty():
		var jd: Dictionary = raw_jobs
		GlobalData.pop_jobs = {
			"farmers": maxi(0, int(jd.get("farmers", 0))),
			"gatherers": maxi(0, int(jd.get("gatherers", 0))),
			"artisans": maxi(0, int(jd.get("artisans", 0))),
			"guards": maxi(0, int(jd.get("guards", 0))),
		}
	else:
		GlobalData.pop_jobs = {"farmers": 4, "gatherers": 3, "artisans": 2, "guards": 1}
	GlobalData.normalize_pop_jobs()
	GlobalData.prev_night_guards = maxi(0, int(gd.get("prev_night_guards", int(GlobalData.pop_jobs.get("guards", 0)))))
	GlobalData.selected_field_dungeon_id = str(gd.get("selected_field_dungeon_id", ""))
	GlobalData.completed_beginner_goals.clear()
	for bgid in gd.get("completed_beginner_goals", []):
		GlobalData.completed_beginner_goals.append(str(bgid))
	GlobalData.beginner_goal_banner_text = ""
	GlobalData.unity_buff_days = maxi(0, int(gd.get("unity_buff_days", 0)))
	GlobalData.unity_buff_reason = str(gd.get("unity_buff_reason", ""))
	GlobalData.unity_banner_message = ""
	GlobalData.last_forecast_day = int(gd.get("last_forecast_day", -10))
	var raw_fc: Variant = gd.get("active_forecast_crisis", {})
	GlobalData.active_forecast_crisis = (raw_fc as Dictionary).duplicate(true) if typeof(raw_fc) == TYPE_DICTIONARY else {}
	GlobalData.last_forecast_result_banner = ""
	# 이전 세션의 강제 조례 잠금이 로드된 세이브 정책 복원을 막지 않도록 잠금 해제 후 적용
	GlobalData.forced_directive_key = ""
	GlobalData.forced_directive_days = 0
	GlobalData.forced_tax_key = ""
	GlobalData.forced_tax_days = 0
	GlobalData.forced_ration_key = ""
	GlobalData.forced_ration_days = 0
	GlobalData.set_work_directive(str(gd.get("work_directive", "NORMAL")))
	GlobalData.set_tax_policy(str(gd.get("tax_policy", "NORMAL")))
	GlobalData.set_ration_policy(str(gd.get("ration_policy", "NORMAL")))
	GlobalData.auto_substitute_fine_food = bool(gd.get("auto_substitute_fine_food", true))
	GlobalData.last_feast_day = int(gd.get("last_feast_day", -1))
	GlobalData.pending_refugees = maxi(0, int(gd.get("pending_refugees", 0)))
	GlobalData.last_refugee_arrival_day = maxi(0, int(gd.get("last_refugee_arrival_day", 0)))
	GlobalData.rebellion_risk_accum = float(gd.get("rebellion_risk_accum", 0.0))
	GlobalData.merchant_present = bool(gd.get("merchant_present", false))
	GlobalData.next_merchant_day = maxi(1, int(gd.get("next_merchant_day", GlobalData.current_day + 3)))
	GlobalData.merchant_last_rolled_day = int(gd.get("merchant_last_rolled_day", -1))
	GlobalData.merchant_offers.clear()
	var raw_moffers: Variant = gd.get("merchant_offers", [])
	if typeof(raw_moffers) == TYPE_ARRAY:
		for mo in raw_moffers:
			if typeof(mo) == TYPE_DICTIONARY:
				GlobalData.merchant_offers.append((mo as Dictionary).duplicate(true))
	GlobalData.last_supply_caravan_day = int(gd.get("last_supply_caravan_day", -10))
	GlobalData.town_ap = clampi(int(gd.get("town_ap", GlobalData.MAX_TOWN_AP)), 0, GlobalData.MAX_TOWN_AP + 2)
	GlobalData.farm_level = maxi(1, int(gd.get("farm_level", 1)))
	GlobalData.lumber_mill_level = maxi(1, int(gd.get("lumber_mill_level", 1)))
	GlobalData.wall_max_hp = int(gd.get("wall_max_hp", 100))
	GlobalData.wall_hp = int(gd.get("wall_hp", 100))
	GlobalData.wall_level = int(gd.get("wall_level", 1))
	GlobalData.defense_wave = int(gd.get("defense_wave", 1))
	GlobalData.outpost_weakened_stacks = maxi(0, int(gd.get("outpost_weakened_stacks", 0)))
	GlobalData.defense_wall_atk_bonus = maxi(0, int(gd.get("defense_wall_atk_bonus", 0)))
	GlobalData.base_tower_atk_level = maxi(1, int(gd.get("base_tower_atk_level", 1)))
	GlobalData.base_tower_spd_level = maxi(1, int(gd.get("base_tower_spd_level", 1)))

	GlobalData.owned_towers.clear()
	for tid in gd.get("owned_towers", []):
		GlobalData.owned_towers.append(str(tid))

	GlobalData.equipped_tower_slots = ["", "", ""]
	var raw_tslots: Variant = gd.get("equipped_tower_slots", [])
	if typeof(raw_tslots) == TYPE_ARRAY:
		for i in range(mini((raw_tslots as Array).size(), GlobalData.MAX_TOWER_SLOTS)):
			GlobalData.equipped_tower_slots[i] = str(raw_tslots[i])

	GlobalData.completed_research_ids.clear()
	for rid in gd.get("completed_research_ids", []):
		GlobalData.completed_research_ids.append(str(rid))
	GlobalData.repeatable_research_levels.clear()
	var raw_rep_res: Variant = gd.get("repeatable_research_levels", {})
	if typeof(raw_rep_res) == TYPE_DICTIONARY:
		for rrk in (raw_rep_res as Dictionary):
			GlobalData.repeatable_research_levels[str(rrk)] = maxi(0, int((raw_rep_res as Dictionary)[rrk]))
	GlobalData.owned_relics.clear()
	var raw_relics: Variant = gd.get("owned_relics", [])
	if typeof(raw_relics) == TYPE_ARRAY:
		for rr in (raw_relics as Array):
			if typeof(rr) == TYPE_DICTIONARY:
				var r_id: String = str((rr as Dictionary).get("id", "")).strip_edges()
				if not r_id.is_empty():
					GlobalData.owned_relics.append({
						"id": r_id,
						"stacks": maxi(1, int((rr as Dictionary).get("stacks", 1))),
						"source": str((rr as Dictionary).get("source", "")).strip_edges(),
						"acquired_day": maxi(0, int((rr as Dictionary).get("acquired_day", 0))),
					})
			elif typeof(rr) == TYPE_STRING and not str(rr).strip_edges().is_empty():
				GlobalData.owned_relics.append({
					"id": str(rr).strip_edges(),
					"stacks": 1,
					"source": "",
					"acquired_day": 0,
				})
	GlobalData.active_research_id = str(gd.get("active_research_id", ""))
	GlobalData.active_research_days_left = maxi(0, int(gd.get("active_research_days_left", 0)))

	GlobalData.territory_debuff_name = str(gd.get("territory_debuff_name", ""))
	GlobalData.territory_debuff_rate = float(gd.get("territory_debuff_rate", 0.0))
	GlobalData.territory_debuff_days = maxi(0, int(gd.get("territory_debuff_days", 0)))
	GlobalData.rebellion_risk = clampi(int(gd.get("rebellion_risk", 0)), 0, 10)
	GlobalData.rebellion_suppression_active = bool(gd.get("rebellion_suppression_active", false))
	GlobalData.uprising_cooldown_days = maxi(0, int(gd.get("uprising_cooldown_days", 0)))
	GlobalData.forced_directive_key = str(gd.get("forced_directive_key", ""))
	GlobalData.forced_directive_days = maxi(0, int(gd.get("forced_directive_days", 0)))
	GlobalData.forced_tax_key = str(gd.get("forced_tax_key", ""))
	GlobalData.forced_tax_days = maxi(0, int(gd.get("forced_tax_days", 0)))
	GlobalData.forced_ration_key = str(gd.get("forced_ration_key", ""))
	GlobalData.forced_ration_days = maxi(0, int(gd.get("forced_ration_days", 0)))
	GlobalData.forced_schedule_mode = str(gd.get("forced_schedule_mode", ""))
	GlobalData.bad_choice_streak = maxi(0, int(gd.get("bad_choice_streak", 0)))

	var raw_fstate: Variant = gd.get("field_dungeon_state", {})
	GlobalData.field_dungeon_state = (raw_fstate as Dictionary).duplicate(true) if typeof(raw_fstate) == TYPE_DICTIONARY else {}

	var raw_wstate: Variant = gd.get("world_sector_state", {})
	GlobalData.world_sector_state = (raw_wstate as Dictionary).duplicate(true) if typeof(raw_wstate) == TYPE_DICTIONARY else {}
	GlobalData.selected_sector_id = str(gd.get("selected_sector_id", "")).strip_edges()
	GlobalData.sector_command_cost_bonus = maxi(0, int(gd.get("sector_command_cost_bonus", 0)))
	if GlobalData.world_sector_state.is_empty():
		GlobalData.migrate_legacy_dungeon_state_to_sectors()
	else:
		GlobalData.ensure_world_sector_state(false)

	var raw_mstate: Variant = gd.get("active_mini_dungeon_state", {})
	GlobalData.active_mini_dungeon_state = (raw_mstate as Dictionary).duplicate(true) if typeof(raw_mstate) == TYPE_DICTIONARY else {}
	GlobalData.active_dungeon_difficulty_bonus = float(gd.get("active_dungeon_difficulty_bonus", 0.0))
	GlobalData.dungeon_threat_enemy_mult = maxf(0.5, float(gd.get("dungeon_threat_enemy_mult", 1.0)))
	GlobalData.dungeon_run_spd_bonus = int(gd.get("dungeon_run_spd_bonus", 0))

	GlobalData.played_story_ids.clear()
	for sid in gd.get("played_story_ids", []):
		GlobalData.played_story_ids.append(str(sid))

	var raw_sflags: Variant = gd.get("story_flags", {})
	GlobalData.story_flags = (raw_sflags as Dictionary).duplicate(true) if typeof(raw_sflags) == TYPE_DICTIONARY else {}

	GlobalData.resolved_once_event_ids.clear()
	for eid in gd.get("resolved_once_event_ids", []):
		GlobalData.resolved_once_event_ids.append(str(eid))

	GlobalData.policy_event_deck_ids.clear()
	for peid in gd.get("policy_event_deck_ids", []):
		GlobalData.policy_event_deck_ids.append(str(peid))
	GlobalData.last_policy_event_id = str(gd.get("last_policy_event_id", ""))

	GlobalData.upcoming_defense_elements.clear()
	for el in gd.get("upcoming_defense_elements", []):
		GlobalData.upcoming_defense_elements.append(str(el))

	GlobalData.dungeon_floor = int(gd.get("dungeon_floor", 1))
	GlobalData.next_hero_uid = maxi(1, int(gd.get("next_hero_uid", 1)))
	GlobalData.next_equip_inst_id = maxi(1, int(gd.get("next_equip_inst_id", 1)))

	var has_inv_key: bool = gd.has("equipment_inventory") and typeof(gd.get("equipment_inventory")) == TYPE_ARRAY
	GlobalData.equipment_inventory.clear()
	if has_inv_key:
		var raw_inv: Array = gd.get("equipment_inventory", [])
		var max_inst_id: int = 0
		for eq_item in raw_inv:
			if typeof(eq_item) == TYPE_DICTIONARY:
				var iid: int = int(eq_item.get("inst_id", max_inst_id + 1))
				max_inst_id = maxi(max_inst_id, iid)
				GlobalData.equipment_inventory.append({
					"inst_id": iid,
					"equip_id": str(eq_item.get("equip_id", "")),
					"upgrade_level": clampi(int(eq_item.get("upgrade_level", 0)), 0, GlobalData.MAX_EQUIP_UPGRADE_LEVEL),
					"locked": bool(eq_item.get("locked", false)),
				})
		GlobalData.next_equip_inst_id = maxi(GlobalData.next_equip_inst_id, max_inst_id + 1)
	else:
		GlobalData.init_starter_equipment()

	var has_items_key: bool = gd.has("item_inventory") and typeof(gd.get("item_inventory")) == TYPE_DICTIONARY
	GlobalData.item_inventory.clear()
	if has_items_key:
		var item_dict: Dictionary = gd.get("item_inventory", {})
		for iid in item_dict:
			var cnt: int = int(item_dict[iid])
			if cnt > 0:
				GlobalData.item_inventory[str(iid)] = cnt
	else:
		GlobalData.init_starter_items()

	var raw_roster: Variant = gd.get("hero_roster", [])
	GlobalData.hero_roster.clear()
	if typeof(raw_roster) == TYPE_ARRAY and not (raw_roster as Array).is_empty():
		var max_uid: int = 0
		for item in raw_roster:
			if typeof(item) == TYPE_DICTIONARY:
				var inst: Dictionary = GlobalData.create_hero_instance(item)
				if item.has("uid"):
					inst["uid"] = int(item["uid"])
				# 구버전 세이브 폴백: race 누락 시 템플릿 기본값 또는 human으로 보정
				if not item.has("race") or str(item.get("race", "")).strip_edges().is_empty():
					inst["race"] = GlobalData.get_hero_race_id(inst)
				else:
					inst["race"] = DataManager.normalize_race_id(item.get("race", "human"))
				max_uid = maxi(max_uid, int(inst["uid"]))
				GlobalData.hero_roster.append(inst)
		GlobalData.next_hero_uid = maxi(GlobalData.next_hero_uid, max_uid + 1)
	else:
		GlobalData.init_starter_roster()
	GlobalData.starter_initialized = true

	GlobalData.auto_battle_mode = clampi(int(gd.get("auto_battle_mode", GlobalData.AutoBattleMode.MANUAL)), 0, 2)
	GlobalData.battle_speed_mult = clampf(float(gd.get("battle_speed_mult", 1.0)), 1.0, 3.0)
	GlobalData.reset_run_stats()
	var raw_stats: Variant = gd.get("run_stats", {})
	if typeof(raw_stats) == TYPE_DICTIONARY:
		for k in GlobalData.run_stats.keys():
			GlobalData.run_stats[k] = maxi(0, int((raw_stats as Dictionary).get(k, 0)))
	GlobalData.victory_achieved = bool(gd.get("victory_achieved", false))
	GlobalData.is_endless_mode = bool(gd.get("is_endless_mode", false))
	var raw_presets: Variant = gd.get("party_presets", [])
	GlobalData._init_party_presets()
	if typeof(raw_presets) == TYPE_ARRAY and (raw_presets as Array).size() > 0:
		for i in range(mini((raw_presets as Array).size(), GlobalData.MAX_PARTY_PRESETS)):
			var raw_p: Variant = raw_presets[i]
			if typeof(raw_p) == TYPE_DICTIONARY:
				GlobalData.party_presets[i]["name"] = str(raw_p.get("name", "%d번 파티" % (i + 1)))
				var clean_slots: Dictionary = {}
				var raw_slots: Variant = raw_p.get("slots", {})
				if typeof(raw_slots) == TYPE_DICTIONARY:
					for k in (raw_slots as Dictionary):
						clean_slots[str(k)] = int(raw_slots[k])
				GlobalData.party_presets[i]["slots"] = clean_slots
	else:
		GlobalData.auto_fill_party_preset(0)
	GlobalData.select_party_preset(int(gd.get("selected_party_index", 0)))

	GlobalData.current_phase = int(gd.get("current_phase", 0)) as GlobalData.GamePhase

	GlobalData.notify_all_changed()
	TimeManager.date_changed.emit(TimeManager.current_year, TimeManager.current_season, TimeManager.current_day_of_month)
	TimeManager.season_changed.emit(TimeManager.current_season)
	TimeManager.time_updated.emit()
	return true


func start_new_game_in_slot(slot_index: int, mode: String = "") -> void:
	if mode.strip_edges().to_upper() == GlobalData.GAME_MODE_ROGUELIKE:
		start_new_roguelike_run()
		return
	var idx: int = clampi(slot_index, 1, MAX_SLOTS)
	active_slot = idx
	GlobalData.set_game_mode(GlobalData.GAME_MODE_SCENARIO)
	TimeManager.reset_time()
	save_to_slot(idx)
	save_autosave()


func delete_slot(slot_index: int) -> void:
	var path: String = get_slot_path(slot_index)
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
		save_slots_updated.emit()


# --- 설정 저장/불러오기/적용 ---
func save_settings(
	p_master: float,
	p_bgm: float,
	p_sfx: float,
	p_fullscreen: bool,
	p_procedural_sfx: bool = procedural_sfx_enabled,
	p_camera_shake: bool = camera_shake_enabled
) -> void:
	master_volume = clampf(p_master, 0.0, 1.0)
	bgm_volume = clampf(p_bgm, 0.0, 1.0)
	sfx_volume = clampf(p_sfx, 0.0, 1.0)
	fullscreen = p_fullscreen
	procedural_sfx_enabled = p_procedural_sfx
	camera_shake_enabled = p_camera_shake

	var payload: Dictionary = {
		"master_volume": master_volume,
		"bgm_volume": bgm_volume,
		"sfx_volume": sfx_volume,
		"fullscreen": fullscreen,
		"procedural_sfx_enabled": procedural_sfx_enabled,
		"camera_shake_enabled": camera_shake_enabled,
	}

	var file := FileAccess.open(SETTINGS_PATH, FileAccess.WRITE)
	if file != null:
		file.store_string(JSON.stringify(payload, "\t"))

	apply_settings()
	settings_updated.emit()


func load_settings() -> void:
	if not FileAccess.file_exists(SETTINGS_PATH):
		return
	var file := FileAccess.open(SETTINGS_PATH, FileAccess.READ)
	if file == null:
		return
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	if typeof(parsed) != TYPE_DICTIONARY:
		return
	var data: Dictionary = parsed
	master_volume = clampf(float(data.get("master_volume", 1.0)), 0.0, 1.0)
	bgm_volume = clampf(float(data.get("bgm_volume", 0.8)), 0.0, 1.0)
	sfx_volume = clampf(float(data.get("sfx_volume", 0.8)), 0.0, 1.0)
	fullscreen = bool(data.get("fullscreen", false))
	procedural_sfx_enabled = bool(data.get("procedural_sfx_enabled", true))
	camera_shake_enabled = bool(data.get("camera_shake_enabled", true))


func apply_settings() -> void:
	_apply_bus_volume("Master", master_volume)
	_apply_bus_volume("BGM", bgm_volume)
	_apply_bus_volume("SFX", sfx_volume)

	var sm: Node = get_node_or_null("/root/SoundManager")
	if sm != null and sm.has_method("apply_volume_settings"):
		sm.call("apply_volume_settings", master_volume, sfx_volume, procedural_sfx_enabled)

	var target_mode: DisplayServer.WindowMode = (
		DisplayServer.WINDOW_MODE_FULLSCREEN if fullscreen else DisplayServer.WINDOW_MODE_WINDOWED
	)
	if DisplayServer.window_get_mode() != target_mode:
		DisplayServer.window_set_mode(target_mode)


func _apply_bus_volume(bus_name: String, linear_vol: float) -> void:
	var bus_idx: int = AudioServer.get_bus_index(bus_name)
	if bus_idx == -1:
		return
	AudioServer.set_bus_mute(bus_idx, linear_vol <= 0.001)
	AudioServer.set_bus_volume_db(bus_idx, linear_to_db(maxf(linear_vol, 0.0001)))
