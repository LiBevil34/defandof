extends Node
## 계정 단위 영구 메타 데이터 관리 싱글톤 (Autoload: AccountManager)
## - 회차 세이브(SaveManager: user://save_slot_N.json)와 완전히 분리된 user://account_data.json에 영구 저장됩니다.
## - 회차 초기화(GlobalData.reset_game) 및 슬롯 삭제 시에도 재화·보유 영웅·잠재력·원정 덱 편성이 유지됩니다.

const ACCOUNT_SAVE_PATH: String = "user://account_data.json"
const ACCOUNT_DATA_VERSION: int = 1

# --- 가챠 재화 및 비용 상수 ---
const DEFAULT_STARTING_CURRENCY: int = 1500
const GACHA_COST_SINGLE: int = 150
const GACHA_COST_TEN: int = 1500
const GACHA_SSR_PITY_LIMIT: int = 50 # 50회 SSR 확정 천장
const GACHA_SSR_SOFT_PITY_START: int = 39 # 40회차(누적 39)부터 회당 SSR 확률 +5% 가산
const GACHA_SSR_SOFT_PITY_STEP: float = 0.05

# --- 가챠 등급 확률 및 10연차 SR+ 확정 보정 ---
const GACHA_RATES: Dictionary = {
	"SSR": 0.03,
	"SR": 0.17,
	"R": 0.45,
	"N": 0.35,
}
const GACHA_SR_PLUS_RATES: Dictionary = {
	"SSR": 0.15,
	"SR": 0.85,
}
const DUPLICATE_SHARDS_BY_RARITY: Dictionary = {
	"N": 6,
	"R": 14,
	"SR": 45,
	"SSR": 100,
}

# --- 영웅 잠재력 육성 상수 ---
const MAX_POTENTIAL_LEVEL: int = 5
const POTENTIAL_STAT_BONUS_PER_LEVEL: float = 0.03 # 단계당 +3%, 5단계 최대 +15%
const POTENTIAL_BONUS_TRAIT_UNLOCK_LEVEL: int = 3  # 3단계 달성 시 초기 개방 기질(bonus_trait_id) 부여
const POTENTIAL_UPGRADE_SHARD_COSTS: Array[int] = [25, 50, 85, 130, 180]

# --- 원정 덱 풀 / 초기 선발대 편성 상수 ---
const MAX_EXPEDITION_DECK_POOL: int = 12
const MAX_EXPEDITION_VANGUARD: int = 4
const MAX_CHRONICLE_ENTRIES: int = 50

# 신규 계정 기본 해금 N 기초 직종 5종 (실제로는 1차 N 12직종 전원 해금)
const DEFAULT_STARTER_HERO_IDS: Array[String] = [
	"class_방패수호자",
	"class_검투사",
	"class_장궁병",
	"class_원소술사",
	"class_약초학자",
]
# 신규 계정 기본 1일차 선발대 4명 (반드시 DEFAULT_STARTER_HERO_IDS 부분집합)
const DEFAULT_VANGUARD_HERO_IDS: Array[String] = [
	"class_방패수호자",
	"class_검투사",
	"class_장궁병",
	"class_약초학자",
]

# 잠재력 3단계 달성 시 병과별 초기 개방 기질 우선순위 (GlobalData.TEMPERAMENT_DATA POSITIVE ID)
const CLASS_GROUP_BONUS_TRAIT_PRIORITY: Dictionary = {
	"중장": ["temp_pos_ironclad", "temp_pos_undying", "temp_pos_genius"],
	"근위": ["temp_pos_warlord", "temp_pos_undying", "temp_pos_genius"],
	"선봉": ["temp_pos_windrunner", "temp_pos_warlord", "temp_pos_genius"],
	"특수": ["temp_pos_windrunner", "temp_pos_warlord", "temp_pos_genius"],
	"보조": ["temp_pos_mana_fountain", "temp_pos_genius", "temp_pos_blessed"],
	"저격": ["temp_pos_windrunner", "temp_pos_warlord", "temp_pos_genius"],
	"술사": ["temp_pos_arcane_archon", "temp_pos_mana_fountain", "temp_pos_genius"],
	"의료": ["temp_pos_blessed", "temp_pos_mana_fountain", "temp_pos_genius"],
}

# --- 시그널 ---
signal account_data_changed()
signal currency_changed(gacha_currency: int, upgrade_shards: int)
signal gacha_rolled(results: Array)
signal hero_unlocked(hero_id: String)
signal hero_potential_upgraded(hero_id: String, new_potential: int, bonus_trait_id: String)
signal expedition_deck_changed(deck_pool: Array, vanguard: Array)

# --- 영구 저장 계정 상태 ---
var gacha_currency: int = DEFAULT_STARTING_CURRENCY
var upgrade_shards: int = 0
var gacha_pity_counter: int = 0 # 마지막 SSR 획득 이후 누적 비-SSR 소환 횟수 (0 ~ 49)
## hero_template_id -> { "unlocked": bool, "potential": int (0~5), "bonus_trait_id": String, "total_copies": int }
var owned_heroes: Dictionary = {}
## 1년차 로그라이크 원정 덱 후보 hero_template_id 목록 (최대 12명)
var expedition_deck_pool: Array[String] = []
## 1일차 시작 시 즉시 출발할 초기 선발대 (최대 3명, 반드시 expedition_deck_pool 포함)
var expedition_vanguard: Array[String] = []
## 회차 연대기 (전적 기록 — 최신순, 최대 MAX_CHRONICLE_ENTRIES건)
var run_chronicle: Array[Dictionary] = []

var _initialized: bool = false


func _ready() -> void:
	if DataManager != null and not DataManager.data_reloaded.is_connected(_on_data_reloaded):
		DataManager.data_reloaded.connect(_on_data_reloaded)
	load_account_data()


func _on_data_reloaded() -> void:
	if not _initialized:
		return
	var changed: bool = _ensure_starter_heroes_unlocked()
	if _sanitize_expedition_loadout():
		changed = true
	if changed:
		save_account_data()
		account_data_changed.emit()


# ==========================================
# 영구 저장 / 로드 (user://account_data.json)
# ==========================================
func build_account_payload() -> Dictionary:
	var serialized_heroes: Dictionary = {}
	for raw_id in owned_heroes:
		var hid: String = str(raw_id).strip_edges()
		if hid.is_empty():
			continue
		var entry: Dictionary = _normalize_owned_hero_entry(hid, owned_heroes[raw_id])
		serialized_heroes[hid] = entry

	var deck_copy: Array[String] = []
	for hid in expedition_deck_pool:
		deck_copy.append(hid)

	var vanguard_copy: Array[String] = []
	for hid in expedition_vanguard:
		vanguard_copy.append(hid)

	var chronicle_copy: Array[Dictionary] = []
	for rec in run_chronicle:
		chronicle_copy.append(_normalize_chronicle_entry(rec))

	return {
		"version": ACCOUNT_DATA_VERSION,
		"updated_at": Time.get_datetime_string_from_system(false, true),
		"gacha_currency": maxi(0, gacha_currency),
		"upgrade_shards": maxi(0, upgrade_shards),
		"gacha_pity_counter": clampi(gacha_pity_counter, 0, GACHA_SSR_PITY_LIMIT - 1),
		"owned_heroes": serialized_heroes,
		"expedition_deck_pool": deck_copy,
		"expedition_vanguard": vanguard_copy,
		"run_chronicle": chronicle_copy,
	}


func save_account_data(path: String = ACCOUNT_SAVE_PATH) -> bool:
	var payload: Dictionary = build_account_payload()
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		push_warning("AccountManager: 계정 데이터 저장 실패 -> %s" % path)
		return false
	file.store_string(JSON.stringify(payload, "\t"))
	return true


func load_account_data(path: String = ACCOUNT_SAVE_PATH) -> bool:
	if not FileAccess.file_exists(path):
		_init_new_account_defaults()
		_initialized = true
		save_account_data(path)
		_emit_all_account_signals()
		return false

	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		push_warning("AccountManager: 계정 데이터 열기 실패 -> %s" % path)
		_init_new_account_defaults()
		_initialized = true
		_emit_all_account_signals()
		return false

	var parsed: Variant = JSON.parse_string(file.get_as_text())
	if typeof(parsed) != TYPE_DICTIONARY:
		push_warning("AccountManager: 계정 데이터 JSON 손상 → 신규 기본값으로 복구 (%s)" % path)
		_init_new_account_defaults()
		_initialized = true
		save_account_data(path)
		_emit_all_account_signals()
		return false

	apply_account_payload(parsed as Dictionary)
	_initialized = true
	return true


func apply_account_payload(data: Dictionary) -> void:
	gacha_currency = maxi(0, int(data.get("gacha_currency", DEFAULT_STARTING_CURRENCY)))
	upgrade_shards = maxi(0, int(data.get("upgrade_shards", 0)))
	gacha_pity_counter = clampi(int(data.get("gacha_pity_counter", 0)), 0, GACHA_SSR_PITY_LIMIT - 1)

	owned_heroes.clear()
	var raw_owned: Variant = data.get("owned_heroes", {})
	if typeof(raw_owned) == TYPE_DICTIONARY:
		var owned_dict: Dictionary = raw_owned
		for raw_id in owned_dict:
			var raw_hid: String = str(raw_id).strip_edges()
			if raw_hid.is_empty():
				continue
			var hid: String = _canonicalize_hero_id(raw_hid)
			var norm_entry: Dictionary = _normalize_owned_hero_entry(hid, owned_dict[raw_id])
			_merge_owned_hero_entry(hid, norm_entry)

	_ensure_starter_heroes_unlocked()

	expedition_deck_pool.clear()
	var raw_deck: Variant = data.get("expedition_deck_pool", [])
	if typeof(raw_deck) == TYPE_ARRAY:
		for item in raw_deck:
			var hid: String = _canonicalize_hero_id(str(item))
			if hid.is_empty() or expedition_deck_pool.has(hid):
				continue
			if is_hero_unlocked(hid) and _is_valid_hero_template_id(hid):
				expedition_deck_pool.append(hid)
				if expedition_deck_pool.size() >= MAX_EXPEDITION_DECK_POOL:
					break

	expedition_vanguard.clear()
	var raw_vanguard: Variant = data.get("expedition_vanguard", [])
	if typeof(raw_vanguard) == TYPE_ARRAY:
		for item in raw_vanguard:
			var hid: String = _canonicalize_hero_id(str(item))
			if hid.is_empty() or expedition_vanguard.has(hid):
				continue
			if expedition_deck_pool.has(hid) and is_hero_unlocked(hid):
				expedition_vanguard.append(hid)
				if expedition_vanguard.size() >= MAX_EXPEDITION_VANGUARD:
					break

	run_chronicle.clear()
	var raw_chron: Variant = data.get("run_chronicle", [])
	if typeof(raw_chron) == TYPE_ARRAY:
		for item in (raw_chron as Array):
			if typeof(item) == TYPE_DICTIONARY:
				run_chronicle.append(_normalize_chronicle_entry(item as Dictionary))
				if run_chronicle.size() >= MAX_CHRONICLE_ENTRIES:
					break

	_sanitize_expedition_loadout()
	_emit_all_account_signals()


func reset_account_data(save_immediately: bool = true) -> void:
	_init_new_account_defaults()
	_initialized = true
	if save_immediately:
		save_account_data()
	_emit_all_account_signals()


func _init_new_account_defaults() -> void:
	gacha_currency = DEFAULT_STARTING_CURRENCY
	upgrade_shards = 0
	gacha_pity_counter = 0
	owned_heroes.clear()
	expedition_deck_pool.clear()
	expedition_vanguard.clear()
	run_chronicle.clear()

	_ensure_starter_heroes_unlocked()

	if DataManager != null:
		for tpl in DataManager.heroes:
			var hid: String = str(tpl.get("id", "")).strip_edges()
			if hid.is_empty() or hid == "hero_test123":
				continue
			if DataManager.hero_has_obtain_type(tpl, "STARTER") and is_hero_unlocked(hid) and not expedition_deck_pool.has(hid):
				expedition_deck_pool.append(hid)
				if expedition_deck_pool.size() >= MAX_EXPEDITION_DECK_POOL:
					break
	for hid in DEFAULT_STARTER_HERO_IDS:
		if is_hero_unlocked(hid) and not expedition_deck_pool.has(hid) and expedition_deck_pool.size() < MAX_EXPEDITION_DECK_POOL:
			expedition_deck_pool.append(hid)
	if expedition_deck_pool.is_empty():
		for hid in get_unlocked_hero_ids():
			expedition_deck_pool.append(hid)
			if expedition_deck_pool.size() >= mini(5, MAX_EXPEDITION_DECK_POOL):
				break

	for hid in DEFAULT_VANGUARD_HERO_IDS:
		if expedition_deck_pool.has(hid) and not expedition_vanguard.has(hid) and expedition_vanguard.size() < MAX_EXPEDITION_VANGUARD:
			expedition_vanguard.append(hid)

	_sanitize_expedition_loadout()


func _ensure_starter_heroes_unlocked() -> bool:
	var changed: bool = false
	# 1) 모든 1차 기본 직종(N 12종)은 계정 기본 해금 (2차 R 완제품 24종 및 네임드 SR/SSR은 가챠 해금)
	if DataManager != null:
		for n_tpl in DataManager.get_all_class_hero_templates("N"):
			var cid: String = str(n_tpl.get("id", "")).strip_edges()
			if not cid.is_empty() and not is_hero_unlocked(cid):
				owned_heroes[cid] = _make_owned_hero_entry(true, 0, "", 1)
				changed = true
		for tpl in DataManager.heroes:
			var hid: String = str(tpl.get("id", "")).strip_edges()
			if hid.is_empty() or hid == "hero_test123":
				continue
			if DataManager.hero_has_obtain_type(tpl, "STARTER") and not is_hero_unlocked(hid):
				owned_heroes[hid] = _make_owned_hero_entry(true, 0, "", 1)
				changed = true

	# 2) 기본 스타터 ID 폴백 보장
	for hid in DEFAULT_STARTER_HERO_IDS:
		if not _is_valid_hero_template_id(hid):
			continue
		if not is_hero_unlocked(hid):
			owned_heroes[hid] = _make_owned_hero_entry(true, 0, "", 1)
			changed = true

	return changed


func _sanitize_expedition_loadout() -> bool:
	var changed: bool = false

	var clean_deck: Array[String] = []
	var seen_ssr_groups: Dictionary = {}
	var born_sr_count: int = 0
	for hid in expedition_deck_pool:
		if clean_deck.has(hid):
			changed = true
			continue
		if not is_hero_unlocked(hid) or not _is_valid_hero_template_id(hid):
			changed = true
			continue
		if DataManager != null:
			var tpl: Dictionary = DataManager.get_hero_template(hid)
			var r: String = DataManager.normalize_rarity(tpl.get("rarity", "N"))
			if r == "SSR":
				var cg: String = _get_hero_class_group(tpl)
				if seen_ssr_groups.has(cg):
					changed = true
					continue
				seen_ssr_groups[cg] = hid
			elif DataManager.is_born_sr_hero(tpl):
				if born_sr_count >= DataManager.MAX_BORN_SR_IN_ROSTER:
					changed = true
					continue
				born_sr_count += 1
		clean_deck.append(hid)
		if clean_deck.size() >= MAX_EXPEDITION_DECK_POOL:
			if expedition_deck_pool.size() > MAX_EXPEDITION_DECK_POOL:
				changed = true
			break

	if clean_deck.is_empty():
		for hid in get_unlocked_hero_ids():
			clean_deck.append(hid)
			changed = true
			if clean_deck.size() >= mini(5, MAX_EXPEDITION_DECK_POOL):
				break

	if clean_deck != expedition_deck_pool:
		expedition_deck_pool = clean_deck
		changed = true

	var clean_vanguard: Array[String] = []
	for hid in expedition_vanguard:
		if clean_vanguard.has(hid):
			changed = true
			continue
		if not expedition_deck_pool.has(hid) or not is_hero_unlocked(hid):
			changed = true
			continue
		clean_vanguard.append(hid)
		if clean_vanguard.size() >= MAX_EXPEDITION_VANGUARD:
			if expedition_vanguard.size() > MAX_EXPEDITION_VANGUARD:
				changed = true
			break

	if clean_vanguard.is_empty() and not expedition_deck_pool.is_empty():
		for hid in DEFAULT_VANGUARD_HERO_IDS:
			if expedition_deck_pool.has(hid) and not clean_vanguard.has(hid):
				clean_vanguard.append(hid)
				changed = true
				if clean_vanguard.size() >= MAX_EXPEDITION_VANGUARD:
					break
		for hid in expedition_deck_pool:
			if clean_vanguard.size() >= MAX_EXPEDITION_VANGUARD:
				break
			if not clean_vanguard.has(hid):
				clean_vanguard.append(hid)
				changed = true

	if clean_vanguard != expedition_vanguard:
		expedition_vanguard = clean_vanguard
		changed = true

	return changed


func _make_owned_hero_entry(unlocked: bool, potential: int, bonus_trait_id: String, total_copies: int) -> Dictionary:
	return {
		"unlocked": unlocked,
		"potential": clampi(potential, 0, MAX_POTENTIAL_LEVEL),
		"bonus_trait_id": bonus_trait_id.strip_edges(),
		"total_copies": maxi(1 if unlocked else 0, total_copies),
	}


func _normalize_owned_hero_entry(hero_id: String, raw: Variant) -> Dictionary:
	var d: Dictionary = raw if typeof(raw) == TYPE_DICTIONARY else {}
	var is_unlocked: bool = bool(d.get("unlocked", false))
	var pot: int = clampi(int(d.get("potential", 0)), 0, MAX_POTENTIAL_LEVEL)
	var copies: int = maxi(1 if is_unlocked else 0, int(d.get("total_copies", 1 if is_unlocked else 0)))
	var trait_id: String = str(d.get("bonus_trait_id", "")).strip_edges()

	if not trait_id.is_empty() and GlobalData != null and GlobalData.get_temperament_info(trait_id).is_empty():
		trait_id = ""
	if is_unlocked and pot >= POTENTIAL_BONUS_TRAIT_UNLOCK_LEVEL and trait_id.is_empty():
		trait_id = resolve_potential_bonus_trait_id(hero_id)
	elif pot < POTENTIAL_BONUS_TRAIT_UNLOCK_LEVEL:
		trait_id = ""

	return _make_owned_hero_entry(is_unlocked, pot, trait_id, copies)


func _canonicalize_hero_id(hero_id: String) -> String:
	var hid: String = hero_id.strip_edges()
	if hid.is_empty():
		return ""
	if DataManager != null:
		var mapped_cls: String = DataManager.resolve_legacy_archetype_to_class(hid)
		if not mapped_cls.is_empty():
			return DataManager.get_class_hero_id(mapped_cls)
	return hid


func _merge_owned_hero_entry(target_id: String, incoming: Dictionary) -> void:
	if not owned_heroes.has(target_id):
		owned_heroes[target_id] = incoming
		return
	var cur: Dictionary = owned_heroes[target_id] as Dictionary
	cur["unlocked"] = bool(cur.get("unlocked", false)) or bool(incoming.get("unlocked", false))
	cur["potential"] = maxi(int(cur.get("potential", 0)), int(incoming.get("potential", 0)))
	cur["obtain_count"] = maxi(int(cur.get("obtain_count", 0)), int(incoming.get("obtain_count", 0)))
	if str(cur.get("bonus_trait_id", "")).is_empty():
		cur["bonus_trait_id"] = str(incoming.get("bonus_trait_id", ""))
	owned_heroes[target_id] = cur


func _is_valid_hero_template_id(hero_id: String) -> bool:
	var hid: String = hero_id.strip_edges()
	if hid.is_empty() or hid == "hero_test123":
		return false
	if DataManager == null or (DataManager.heroes.is_empty() and DataManager.classes.is_empty()):
		return true
	return not DataManager.get_hero_template(hid).is_empty()


func _emit_all_account_signals() -> void:
	currency_changed.emit(gacha_currency, upgrade_shards)
	expedition_deck_changed.emit(expedition_deck_pool.duplicate(), expedition_vanguard.duplicate())
	account_data_changed.emit()


# ==========================================
# 재화 및 계정 정보 조회 / 변경 헬퍼
# ==========================================
func add_gacha_currency(amount: int, auto_save: bool = true) -> int:
	if amount <= 0:
		return gacha_currency
	gacha_currency += amount
	if auto_save:
		save_account_data()
	currency_changed.emit(gacha_currency, upgrade_shards)
	account_data_changed.emit()
	return gacha_currency


func spend_gacha_currency(amount: int, auto_save: bool = true) -> bool:
	if amount < 0 or gacha_currency < amount:
		return false
	if amount == 0:
		return true
	gacha_currency -= amount
	if auto_save:
		save_account_data()
	currency_changed.emit(gacha_currency, upgrade_shards)
	account_data_changed.emit()
	return true


func add_upgrade_shards(amount: int, auto_save: bool = true) -> int:
	if amount <= 0:
		return upgrade_shards
	upgrade_shards += amount
	if auto_save:
		save_account_data()
	currency_changed.emit(gacha_currency, upgrade_shards)
	account_data_changed.emit()
	return upgrade_shards


func spend_upgrade_shards(amount: int, auto_save: bool = true) -> bool:
	if amount < 0 or upgrade_shards < amount:
		return false
	if amount == 0:
		return true
	upgrade_shards -= amount
	if auto_save:
		save_account_data()
	currency_changed.emit(gacha_currency, upgrade_shards)
	account_data_changed.emit()
	return true


func is_hero_unlocked(hero_id: String) -> bool:
	var hid: String = hero_id.strip_edges()
	if not owned_heroes.has(hid):
		return false
	var entry: Variant = owned_heroes[hid]
	return typeof(entry) == TYPE_DICTIONARY and bool((entry as Dictionary).get("unlocked", false))


func get_owned_hero_data(hero_id: String) -> Dictionary:
	var hid: String = hero_id.strip_edges()
	if not owned_heroes.has(hid):
		return _make_owned_hero_entry(false, 0, "", 0)
	return (owned_heroes[hid] as Dictionary).duplicate(true)


func get_unlocked_hero_ids() -> Array[String]:
	var out: Array[String] = []
	var seen: Dictionary = {}
	for raw_id in owned_heroes:
		var hid: String = str(raw_id)
		if is_hero_unlocked(hid):
			var canon: String = _canonicalize_hero_id(hid)
			if not canon.is_empty() and not seen.has(canon):
				seen[canon] = true
				out.append(canon)
	out.sort()
	return out


func get_hero_potential(hero_id: String) -> int:
	if not is_hero_unlocked(hero_id):
		return 0
	var entry: Dictionary = owned_heroes[hero_id.strip_edges()]
	return clampi(int(entry.get("potential", 0)), 0, MAX_POTENTIAL_LEVEL)


func get_hero_bonus_trait_id(hero_id: String) -> String:
	if not is_hero_unlocked(hero_id):
		return ""
	var entry: Dictionary = owned_heroes[hero_id.strip_edges()]
	var pot: int = clampi(int(entry.get("potential", 0)), 0, MAX_POTENTIAL_LEVEL)
	if pot < POTENTIAL_BONUS_TRAIT_UNLOCK_LEVEL:
		return ""
	return str(entry.get("bonus_trait_id", "")).strip_edges()


func get_hero_potential_stat_bonus_pct(hero_id: String) -> float:
	return float(get_hero_potential(hero_id)) * POTENTIAL_STAT_BONUS_PER_LEVEL


func get_hero_potential_stat_multiplier(hero_id: String) -> float:
	return 1.0 + get_hero_potential_stat_bonus_pct(hero_id)


func get_hero_meta_bonuses(hero_id: String) -> Dictionary:
	var hid: String = hero_id.strip_edges()
	var unlocked: bool = is_hero_unlocked(hid)
	var pot: int = get_hero_potential(hid)
	var bonus_pct: float = float(pot) * POTENTIAL_STAT_BONUS_PER_LEVEL
	var trait_id: String = get_hero_bonus_trait_id(hid)
	var trait_name: String = ""
	var trait_summary: String = ""
	if not trait_id.is_empty() and GlobalData != null:
		var t_info: Dictionary = GlobalData.get_temperament_info(trait_id)
		trait_name = str(t_info.get("name", trait_id))
		trait_summary = str(t_info.get("summary", ""))
	return {
		"hero_id": hid,
		"unlocked": unlocked,
		"potential": pot,
		"max_potential": MAX_POTENTIAL_LEVEL,
		"stat_bonus_pct": bonus_pct,
		"stat_multiplier": 1.0 + bonus_pct,
		"bonus_trait_id": trait_id,
		"bonus_trait_name": trait_name,
		"bonus_trait_summary": trait_summary,
		"total_copies": int(get_owned_hero_data(hid).get("total_copies", 0)),
	}


func get_ssr_pity_remaining() -> int:
	return maxi(1, GACHA_SSR_PITY_LIMIT - clampi(gacha_pity_counter, 0, GACHA_SSR_PITY_LIMIT - 1))


func get_collection_stats_by_rarity() -> Dictionary:
	var stats: Dictionary = {
		"SSR": {"owned": 0, "total": 0},
		"SR": {"owned": 0, "total": 0},
	}
	if DataManager == null:
		return stats
	for tpl in DataManager.heroes:
		var hid: String = str(tpl.get("id", "")).strip_edges()
		if hid.is_empty() or hid == "hero_test123":
			continue
		if not DataManager.is_named_collectible_hero(tpl):
			continue
		var r: String = DataManager.normalize_rarity(tpl.get("rarity", "N"))
		if not stats.has(r):
			continue
		var entry: Dictionary = stats[r]
		entry["total"] = int(entry["total"]) + 1
		if is_hero_unlocked(hid):
			entry["owned"] = int(entry["owned"]) + 1
	return stats


func get_unlocked_named_hero_ids() -> Array[String]:
	var out: Array[String] = []
	if DataManager == null:
		return out
	for tpl in DataManager.heroes:
		var hid: String = str(tpl.get("id", "")).strip_edges()
		if hid.is_empty() or hid == "hero_test123":
			continue
		if DataManager.is_named_collectible_hero(tpl) and is_hero_unlocked(hid):
			out.append(hid)
	out.sort()
	return out


func get_account_summary() -> Dictionary:
	var total_hero_count: int = 0
	var unlocked_named_count: int = 0
	if DataManager != null:
		for tpl in DataManager.heroes:
			var hid: String = str(tpl.get("id", "")).strip_edges()
			if not hid.is_empty() and hid != "hero_test123" and DataManager.is_named_collectible_hero(tpl):
				total_hero_count += 1
				if is_hero_unlocked(hid):
					unlocked_named_count += 1
	return {
		"gacha_currency": gacha_currency,
		"upgrade_shards": upgrade_shards,
		"gacha_pity_counter": gacha_pity_counter,
		"ssr_pity_remaining": get_ssr_pity_remaining(),
		"ssr_pity_limit": GACHA_SSR_PITY_LIMIT,
		"unlocked_count": unlocked_named_count,
		"total_hero_count": total_hero_count,
		"deck_pool_count": expedition_deck_pool.size(),
		"max_deck_pool": MAX_EXPEDITION_DECK_POOL,
		"vanguard_count": expedition_vanguard.size(),
		"max_vanguard": MAX_EXPEDITION_VANGUARD,
	}


# ==========================================
# 가챠(소환) 및 중복 조각 자동 변환
# ==========================================
func get_gacha_cost(count: int) -> int:
	if count <= 0:
		return 0
	if count == 10:
		return GACHA_COST_TEN
	var ten_bundles: int = floori(float(count) / 10.0)
	var rem: int = count % 10
	return ten_bundles * GACHA_COST_TEN + rem * GACHA_COST_SINGLE


func can_afford_gacha(count: int) -> bool:
	return count > 0 and gacha_currency >= get_gacha_cost(count)


func get_duplicate_shard_amount(rarity: String) -> int:
	var norm_r: String = DataManager.normalize_rarity(rarity) if DataManager != null else rarity.strip_edges().to_upper()
	return int(DUPLICATE_SHARDS_BY_RARITY.get(norm_r, 5))


## classes.json(1차 N 12종 + 2차 R 24종)과 DataManager.heroes(네임드 SR/SSR) 중
## obtain_type에 "GACHA"가 포함된 항목을 N / R / SR / SSR 등급 풀로 분류해 반환합니다.
func get_gacha_pools_by_rarity() -> Dictionary:
	var pools: Dictionary = {
		"N": [],
		"R": [],
		"SR": [],
		"SSR": [],
	}
	if DataManager == null:
		return pools
	for tpl in DataManager.get_all_hero_and_class_templates():
		var hid: String = str(tpl.get("id", "")).strip_edges()
		if hid.is_empty() or hid == "hero_test123":
			continue
		if not DataManager.hero_has_obtain_type(tpl, "GACHA"):
			continue
		var r: String = DataManager.normalize_rarity(tpl.get("rarity", "N"))
		if pools.has(r):
			(pools[r] as Array).append(tpl)
	return pools


func _roll_rarity_from_table(rate_table: Dictionary, pools: Dictionary) -> String:
	var candidates: Array[String] = []
	var weights: Array[float] = []
	var total_weight: float = 0.0
	for r in ["SSR", "SR", "R", "N"]:
		var w: float = float(rate_table.get(r, 0.0))
		var pool: Array = pools.get(r, [])
		if w > 0.0 and not pool.is_empty():
			candidates.append(r)
			weights.append(w)
			total_weight += w

	if candidates.is_empty():
		for r in ["SR", "SSR", "R", "N"]:
			if not (pools.get(r, []) as Array).is_empty():
				return r
		return ""

	var roll: float = randf() * total_weight
	var acc: float = 0.0
	for i in range(candidates.size()):
		acc += weights[i]
		if roll <= acc:
			return candidates[i]
	return candidates[candidates.size() - 1]


## 가챠(소환) 실행:
## - count회 추첨 (1회 150 / 10연차 1,500)
## - 10연차마다 SR 이상 1명 확정 보정 포함
## - 미보유 영웅 획득 시 owned_heroes에 해금 등록, 중복 시 등급별 upgrade_shards(N:5, R:15, SR:40, SSR:100) 자동 변환
func roll_gacha(count: int) -> Array[Dictionary]:
	var results: Array[Dictionary] = []
	if count <= 0:
		return results
	var cost: int = get_gacha_cost(count)
	if gacha_currency < cost:
		return results

	var pools: Dictionary = get_gacha_pools_by_rarity()
	var has_any_hero: bool = false
	for r in pools:
		if not (pools[r] as Array).is_empty():
			has_any_hero = true
			break
	if not has_any_hero:
		push_warning("AccountManager: 가챠 영웅 풀이 비어 있어 소환을 진행할 수 없습니다.")
		return results

	gacha_currency -= cost
	var newly_unlocked_ids: Array[String] = []
	var has_sr_plus_in_ten_block: bool = false

	for i in range(count):
		var idx_in_block: int = i % 10
		if idx_in_block == 0:
			has_sr_plus_in_ten_block = false

		var is_ssr_pity_hit: bool = (
			gacha_pity_counter + 1 >= GACHA_SSR_PITY_LIMIT
			and not (pools.get("SSR", []) as Array).is_empty()
		)
		var is_guaranteed_slot: bool = (
			not is_ssr_pity_hit
			and count >= 10
			and idx_in_block == 9
			and not has_sr_plus_in_ten_block
		)
		var chosen_rarity: String = ""
		if is_ssr_pity_hit:
			chosen_rarity = "SSR"
		else:
			var rate_table: Dictionary = (GACHA_SR_PLUS_RATES if is_guaranteed_slot else GACHA_RATES).duplicate()
			# 40회차(누적 39)부터 소프트 천장 가산 (+5%/회)
			if gacha_pity_counter >= GACHA_SSR_SOFT_PITY_START and not (pools.get("SSR", []) as Array).is_empty():
				var soft_steps: int = gacha_pity_counter - GACHA_SSR_SOFT_PITY_START + 1
				var bonus_ssr: float = float(soft_steps) * GACHA_SSR_SOFT_PITY_STEP
				var base_ssr: float = float(rate_table.get("SSR", 0.03))
				var next_ssr: float = clampf(base_ssr + bonus_ssr, base_ssr, 0.95)
				var rem_scale: float = maxf(0.01, (1.0 - next_ssr) / maxf(0.01, 1.0 - base_ssr))
				for rk in rate_table:
					if rk == "SSR":
						rate_table[rk] = next_ssr
					else:
						rate_table[rk] = float(rate_table[rk]) * rem_scale
			chosen_rarity = _roll_rarity_from_table(rate_table, pools)
		if chosen_rarity.is_empty():
			continue

		if chosen_rarity == "SSR":
			gacha_pity_counter = 0
			has_sr_plus_in_ten_block = true
		else:
			gacha_pity_counter = clampi(gacha_pity_counter + 1, 0, GACHA_SSR_PITY_LIMIT - 1)
			if chosen_rarity == "SR":
				has_sr_plus_in_ten_block = true

		var r_pool: Array = pools[chosen_rarity]
		var picked_tpl: Dictionary = r_pool[randi() % r_pool.size()]
		var hero_id: String = str(picked_tpl.get("id", "")).strip_edges()
		var is_general_arch: bool = DataManager.is_general_archetype_hero(picked_tpl)
		var picked_cg: String = _get_hero_class_group(picked_tpl)
		var picked_role: String = str(picked_tpl.get("role_category", DataManager.CLASS_GROUP_TO_CATEGORY.get(picked_cg, "전위")))
		var picked_sub: String = str(picked_tpl.get("sub_class", picked_tpl.get("job_class", ""))).strip_edges()

		var is_new: bool = false
		var shards_gained: int = 0
		var total_copies_val: int = 0
		var voucher_info: Dictionary = {}
		if is_general_arch:
			# N·R(및 일반 SR/SSR) 병종 원형은 세부 직종 징집서/추천서로 표시하며,
			# 미해금 세부 직종은 원정 덱 보관함에 즉시 해금 + 육성 조각 지급 (중복 시 조각 변환)
			voucher_info = DataManager.get_gacha_voucher_info(chosen_rarity, picked_cg, picked_role, picked_sub)
			shards_gained = get_duplicate_shard_amount(chosen_rarity)
			upgrade_shards += shards_gained
			if not is_hero_unlocked(hero_id):
				owned_heroes[hero_id] = _make_owned_hero_entry(true, 0, "", 1)
				is_new = true
				newly_unlocked_ids.append(hero_id)
			else:
				var v_entry: Dictionary = owned_heroes[hero_id]
				v_entry["total_copies"] = int(v_entry.get("total_copies", 1)) + 1
			total_copies_val = int(owned_heroes[hero_id].get("total_copies", 1))
		elif not is_hero_unlocked(hero_id):
			owned_heroes[hero_id] = _make_owned_hero_entry(true, 0, "", 1)
			is_new = true
			newly_unlocked_ids.append(hero_id)
			total_copies_val = 1
		else:
			var entry: Dictionary = owned_heroes[hero_id]
			entry["total_copies"] = int(entry.get("total_copies", 1)) + 1
			shards_gained = get_duplicate_shard_amount(chosen_rarity)
			upgrade_shards += shards_gained
			total_copies_val = int(entry.get("total_copies", 1))

		results.append({
			"hero_id": hero_id,
			"name": str(voucher_info.get("title", picked_tpl.get("name", hero_id))) if is_general_arch else str(picked_tpl.get("name", hero_id)),
			"rarity": chosen_rarity,
			"race": DataManager.normalize_race_id(picked_tpl.get("race", "human")),
			"class_group": picked_cg,
			"role_category": picked_role,
			"sub_class": picked_sub,
			"element": str(picked_tpl.get("element", "FIRE")),
			"is_voucher": is_general_arch,
			"voucher_title": str(voucher_info.get("title", "")),
			"voucher_short_title": str(voucher_info.get("short_title", "")),
			"voucher_icon": str(voucher_info.get("badge_icon", "")),
			"is_new": is_new,
			"is_duplicate": not is_new,
			"shards_gained": shards_gained,
			"guaranteed_sr_plus": is_guaranteed_slot,
			"pity_ssr": is_ssr_pity_hit,
			"total_copies": total_copies_val,
			"template": picked_tpl.duplicate(true),
		})

	save_account_data()
	for new_hid in newly_unlocked_ids:
		hero_unlocked.emit(new_hid)
	gacha_rolled.emit(results)
	currency_changed.emit(gacha_currency, upgrade_shards)
	account_data_changed.emit()
	return results


# ==========================================
# 로비 영웅 잠재력 육성 (0 ~ 5단계)
# ==========================================
func get_potential_upgrade_cost(hero_id: String) -> int:
	if not is_hero_unlocked(hero_id):
		return -1
	var cur_pot: int = get_hero_potential(hero_id)
	if cur_pot >= MAX_POTENTIAL_LEVEL:
		return -1
	if cur_pot < POTENTIAL_UPGRADE_SHARD_COSTS.size():
		return int(POTENTIAL_UPGRADE_SHARD_COSTS[cur_pot])
	return int(POTENTIAL_UPGRADE_SHARD_COSTS[POTENTIAL_UPGRADE_SHARD_COSTS.size() - 1])


func can_upgrade_hero_potential(hero_id: String) -> Dictionary:
	var hid: String = hero_id.strip_edges()
	if hid.is_empty() or not _is_valid_hero_template_id(hid):
		return {
			"can_upgrade": false,
			"reason": "INVALID_HERO",
			"cost": -1,
			"current_potential": 0,
			"next_potential": 0,
			"will_unlock_bonus_trait": false,
		}
	if DataManager != null and not DataManager.is_named_collectible_hero(DataManager.get_hero_template(hid)):
		return {
			"can_upgrade": false,
			"reason": "NOT_COLLECTIBLE_NAMED",
			"cost": -1,
			"current_potential": 0,
			"next_potential": 0,
			"will_unlock_bonus_trait": false,
		}
	if not is_hero_unlocked(hid):
		return {
			"can_upgrade": false,
			"reason": "NOT_OWNED",
			"cost": -1,
			"current_potential": 0,
			"next_potential": 0,
			"will_unlock_bonus_trait": false,
		}
	var cur_pot: int = get_hero_potential(hid)
	if cur_pot >= MAX_POTENTIAL_LEVEL:
		return {
			"can_upgrade": false,
			"reason": "MAX_LEVEL",
			"cost": -1,
			"current_potential": cur_pot,
			"next_potential": cur_pot,
			"will_unlock_bonus_trait": false,
		}
	var cost: int = get_potential_upgrade_cost(hid)
	var next_pot: int = cur_pot + 1
	var cur_trait: String = str((owned_heroes[hid] as Dictionary).get("bonus_trait_id", "")).strip_edges()
	var will_unlock_trait: bool = (next_pot >= POTENTIAL_BONUS_TRAIT_UNLOCK_LEVEL and cur_trait.is_empty())
	if upgrade_shards < cost:
		return {
			"can_upgrade": false,
			"reason": "INSUFFICIENT_SHARDS",
			"cost": cost,
			"current_potential": cur_pot,
			"next_potential": next_pot,
			"will_unlock_bonus_trait": will_unlock_trait,
		}
	return {
		"can_upgrade": true,
		"reason": "OK",
		"cost": cost,
		"current_potential": cur_pot,
		"next_potential": next_pot,
		"will_unlock_bonus_trait": will_unlock_trait,
	}


## 잠재력 3단계 달성 시 영웅의 병과에 어울리는 초기 개방 긍정 기질 ID를 결정합니다.
func resolve_potential_bonus_trait_id(hero_id: String) -> String:
	var tpl: Dictionary = DataManager.get_hero_template(hero_id.strip_edges()) if DataManager != null else {}
	var cg: String = str(tpl.get("class_group", "")).strip_edges()
	if cg.is_empty() and DataManager != null:
		var sub: String = str(tpl.get("sub_class", tpl.get("job_class", ""))).strip_edges()
		cg = DataManager.get_class_group_for_sub_class(sub)

	var fixed_set: Dictionary = {}
	for ft in tpl.get("fixed_temperaments", []):
		fixed_set[str(ft).strip_edges()] = true

	var priority: Array = CLASS_GROUP_BONUS_TRAIT_PRIORITY.get(cg, ["temp_pos_genius", "temp_pos_undying", "temp_pos_windrunner"])
	for raw_tid in priority:
		var tid: String = str(raw_tid)
		if fixed_set.has(tid):
			continue
		if GlobalData == null or not GlobalData.get_temperament_info(tid).is_empty():
			return tid

	if GlobalData != null:
		var all_t: Dictionary = GlobalData.get_all_temperaments_dict()
		for tid in all_t:
			var t_info: Dictionary = all_t[tid]
			if str(t_info.get("category", "")) == "POSITIVE" and not fixed_set.has(tid):
				return str(tid)
	return "temp_pos_genius"


## upgrade_shards를 소모해 영웅의 잠재력을 1단계 강화합니다 (최대 5단계, 단계당 스탯 +3%, 3단계 시 bonus_trait_id 개방).
func upgrade_hero_potential(hero_id: String) -> Dictionary:
	var hid: String = hero_id.strip_edges()
	var check: Dictionary = can_upgrade_hero_potential(hid)
	if not bool(check.get("can_upgrade", false)):
		return {
			"ok": false,
			"reason": str(check.get("reason", "UNKNOWN")),
			"hero_id": hid,
			"prev_potential": int(check.get("current_potential", 0)),
			"new_potential": int(check.get("current_potential", 0)),
			"cost": int(check.get("cost", -1)),
			"remaining_shards": upgrade_shards,
			"stat_bonus_pct": get_hero_potential_stat_bonus_pct(hid),
			"bonus_trait_unlocked": false,
			"bonus_trait_id": get_hero_bonus_trait_id(hid),
		}

	var cost: int = int(check["cost"])
	var prev_pot: int = int(check["current_potential"])
	var new_pot: int = clampi(prev_pot + 1, 0, MAX_POTENTIAL_LEVEL)
	upgrade_shards -= cost

	var entry: Dictionary = owned_heroes[hid]
	entry["potential"] = new_pot

	var trait_unlocked: bool = false
	var bonus_trait: String = str(entry.get("bonus_trait_id", "")).strip_edges()
	if new_pot >= POTENTIAL_BONUS_TRAIT_UNLOCK_LEVEL and bonus_trait.is_empty():
		bonus_trait = resolve_potential_bonus_trait_id(hid)
		entry["bonus_trait_id"] = bonus_trait
		trait_unlocked = true

	save_account_data()
	hero_potential_upgraded.emit(hid, new_pot, bonus_trait)
	currency_changed.emit(gacha_currency, upgrade_shards)
	account_data_changed.emit()

	return {
		"ok": true,
		"reason": "OK",
		"hero_id": hid,
		"prev_potential": prev_pot,
		"new_potential": new_pot,
		"cost": cost,
		"remaining_shards": upgrade_shards,
		"stat_bonus_pct": float(new_pot) * POTENTIAL_STAT_BONUS_PER_LEVEL,
		"bonus_trait_unlocked": trait_unlocked,
		"bonus_trait_id": bonus_trait,
	}


# ==========================================
# 원정 덱 풀(최대 12명) & 초기 선발대(최대 3명) 편성 검증
# ==========================================
func get_expedition_deck_pool() -> Array[String]:
	return expedition_deck_pool.duplicate()


func get_expedition_vanguard() -> Array[String]:
	return expedition_vanguard.duplicate()


func get_expedition_deck_templates() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if DataManager == null:
		return out
	for hid in expedition_deck_pool:
		var tpl: Dictionary = DataManager.get_hero_template(hid)
		if not tpl.is_empty():
			out.append(tpl)
	return out


func get_expedition_vanguard_templates() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if DataManager == null:
		return out
	for hid in expedition_vanguard:
		var tpl: Dictionary = DataManager.get_hero_template(hid)
		if not tpl.is_empty():
			out.append(tpl)
	return out


func is_in_deck_pool(hero_id: String) -> bool:
	return expedition_deck_pool.has(hero_id.strip_edges())


func is_in_vanguard(hero_id: String) -> bool:
	return expedition_vanguard.has(hero_id.strip_edges())


func _get_hero_class_group(tpl: Dictionary) -> String:
	if tpl.is_empty() or DataManager == null:
		return ""
	var hier: Dictionary = DataManager.normalize_class_hierarchy(
		str(tpl.get("class_group", "")),
		str(tpl.get("sub_class", tpl.get("job_class", ""))),
		str(tpl.get("role_category", ""))
	)
	return str(hier.get("class_group", ""))


func find_conflicting_ssr_in_deck(hero_id: String, deck_list: Array[String] = [], use_current: bool = true) -> String:
	if DataManager == null:
		return ""
	var tpl: Dictionary = DataManager.get_hero_template(hero_id.strip_edges())
	if tpl.is_empty() or DataManager.normalize_rarity(tpl.get("rarity", "N")) != "SSR":
		return ""
	var target_cg: String = _get_hero_class_group(tpl)
	var list_ref: Array[String] = expedition_deck_pool if use_current else deck_list
	for existing_id in list_ref:
		if existing_id == hero_id:
			continue
		var ex_tpl: Dictionary = DataManager.get_hero_template(existing_id)
		if ex_tpl.is_empty():
			continue
		if DataManager.normalize_rarity(ex_tpl.get("rarity", "N")) == "SSR" and _get_hero_class_group(ex_tpl) == target_cg:
			return existing_id
	return ""


func count_born_sr_in_deck(deck_list: Array[String] = [], use_current: bool = true) -> int:
	if DataManager == null:
		return 0
	var list_ref: Array[String] = expedition_deck_pool if use_current else deck_list
	var cnt: int = 0
	for hid in list_ref:
		var tpl: Dictionary = DataManager.get_hero_template(hid)
		if DataManager.is_born_sr_hero(tpl):
			cnt += 1
	return cnt


func can_add_to_deck_pool(hero_id: String) -> Dictionary:
	var hid: String = hero_id.strip_edges()
	if hid.is_empty() or not _is_valid_hero_template_id(hid):
		return {"ok": false, "reason": "INVALID_HERO"}
	if not is_hero_unlocked(hid):
		return {"ok": false, "reason": "NOT_OWNED"}
	if expedition_deck_pool.has(hid):
		return {"ok": false, "reason": "ALREADY_IN_DECK"}
	if expedition_deck_pool.size() >= MAX_EXPEDITION_DECK_POOL:
		return {"ok": false, "reason": "DECK_FULL"}
	if DataManager != null:
		var tpl: Dictionary = DataManager.get_hero_template(hid)
		var r: String = DataManager.normalize_rarity(tpl.get("rarity", "N"))
		if r == "SSR":
			var conflict_id: String = find_conflicting_ssr_in_deck(hid)
			if not conflict_id.is_empty():
				var cg: String = _get_hero_class_group(tpl)
				var conflict_name: String = str(DataManager.get_hero_template(conflict_id).get("name", conflict_id))
				return {
					"ok": false,
					"reason": "DUPLICATE_SSR_CLASS_GROUP",
					"class_group": cg,
					"conflict_hero_id": conflict_id,
					"conflict_hero_name": conflict_name,
				}
		elif DataManager.is_born_sr_hero(tpl):
			if count_born_sr_in_deck() >= DataManager.MAX_BORN_SR_IN_ROSTER:
				return {
					"ok": false,
					"reason": "BORN_SR_LIMIT_EXCEEDED",
					"max_born_sr": DataManager.MAX_BORN_SR_IN_ROSTER,
				}
	return {"ok": true, "reason": "OK"}


func add_to_deck_pool(hero_id: String, auto_save: bool = true) -> Dictionary:
	var hid: String = hero_id.strip_edges()
	var check: Dictionary = can_add_to_deck_pool(hid)
	if not bool(check.get("ok", false)):
		return check
	expedition_deck_pool.append(hid)
	if auto_save:
		save_account_data()
	expedition_deck_changed.emit(expedition_deck_pool.duplicate(), expedition_vanguard.duplicate())
	account_data_changed.emit()
	return {"ok": true, "reason": "OK", "hero_id": hid, "deck_count": expedition_deck_pool.size()}


func remove_from_deck_pool(hero_id: String, auto_save: bool = true) -> Dictionary:
	var hid: String = hero_id.strip_edges()
	if not expedition_deck_pool.has(hid):
		return {"ok": false, "reason": "NOT_IN_DECK"}
	expedition_deck_pool.erase(hid)
	# 선발대는 반드시 원정 덱 풀에 포함된 영웅 중에서 지정되어야 하므로 연동 제거
	var removed_from_vanguard: bool = false
	if expedition_vanguard.has(hid):
		expedition_vanguard.erase(hid)
		removed_from_vanguard = true
	if auto_save:
		save_account_data()
	expedition_deck_changed.emit(expedition_deck_pool.duplicate(), expedition_vanguard.duplicate())
	account_data_changed.emit()
	return {
		"ok": true,
		"reason": "OK",
		"hero_id": hid,
		"removed_from_vanguard": removed_from_vanguard,
		"deck_count": expedition_deck_pool.size(),
		"vanguard_count": expedition_vanguard.size(),
	}


func toggle_deck_pool_hero(hero_id: String, auto_save: bool = true) -> Dictionary:
	if is_in_deck_pool(hero_id):
		return remove_from_deck_pool(hero_id, auto_save)
	return add_to_deck_pool(hero_id, auto_save)


func set_expedition_deck_pool(hero_ids: Array[String], auto_save: bool = true) -> Dictionary:
	var clean_deck: Array[String] = []
	var seen_ssr_groups: Dictionary = {}
	var born_sr_cnt: int = 0
	for raw_id in hero_ids:
		var hid: String = str(raw_id).strip_edges()
		if hid.is_empty():
			continue
		if clean_deck.has(hid):
			continue
		if not _is_valid_hero_template_id(hid):
			return {"ok": false, "reason": "INVALID_HERO", "invalid_id": hid}
		if not is_hero_unlocked(hid):
			return {"ok": false, "reason": "NOT_OWNED", "invalid_id": hid}
		if DataManager != null:
			var tpl: Dictionary = DataManager.get_hero_template(hid)
			var r: String = DataManager.normalize_rarity(tpl.get("rarity", "N"))
			if r == "SSR":
				var cg: String = _get_hero_class_group(tpl)
				if seen_ssr_groups.has(cg):
					return {"ok": false, "reason": "DUPLICATE_SSR_CLASS_GROUP", "class_group": cg, "invalid_id": hid}
				seen_ssr_groups[cg] = hid
			elif DataManager.is_born_sr_hero(tpl):
				if born_sr_cnt >= DataManager.MAX_BORN_SR_IN_ROSTER:
					return {"ok": false, "reason": "BORN_SR_LIMIT_EXCEEDED", "max_born_sr": DataManager.MAX_BORN_SR_IN_ROSTER, "invalid_id": hid}
				born_sr_cnt += 1
		if clean_deck.size() >= MAX_EXPEDITION_DECK_POOL:
			return {"ok": false, "reason": "DECK_LIMIT_EXCEEDED", "max": MAX_EXPEDITION_DECK_POOL}
		clean_deck.append(hid)

	expedition_deck_pool = clean_deck
	var pruned_vanguard: Array[String] = []
	for v_hid in expedition_vanguard:
		if expedition_deck_pool.has(v_hid):
			pruned_vanguard.append(v_hid)
	expedition_vanguard = pruned_vanguard

	if auto_save:
		save_account_data()
	expedition_deck_changed.emit(expedition_deck_pool.duplicate(), expedition_vanguard.duplicate())
	account_data_changed.emit()
	return {
		"ok": true,
		"reason": "OK",
		"deck_count": expedition_deck_pool.size(),
		"vanguard_count": expedition_vanguard.size(),
	}


func can_add_to_vanguard(hero_id: String) -> Dictionary:
	var hid: String = hero_id.strip_edges()
	if hid.is_empty() or not _is_valid_hero_template_id(hid):
		return {"ok": false, "reason": "INVALID_HERO"}
	if not is_hero_unlocked(hid):
		return {"ok": false, "reason": "NOT_OWNED"}
	if not expedition_deck_pool.has(hid):
		return {"ok": false, "reason": "NOT_IN_DECK_POOL"}
	if expedition_vanguard.has(hid):
		return {"ok": false, "reason": "ALREADY_IN_VANGUARD"}
	if expedition_vanguard.size() >= MAX_EXPEDITION_VANGUARD:
		return {"ok": false, "reason": "VANGUARD_FULL"}
	return {"ok": true, "reason": "OK"}


func add_to_vanguard(hero_id: String, auto_save: bool = true) -> Dictionary:
	var hid: String = hero_id.strip_edges()
	var check: Dictionary = can_add_to_vanguard(hid)
	if not bool(check.get("ok", false)):
		return check
	expedition_vanguard.append(hid)
	if auto_save:
		save_account_data()
	expedition_deck_changed.emit(expedition_deck_pool.duplicate(), expedition_vanguard.duplicate())
	account_data_changed.emit()
	return {"ok": true, "reason": "OK", "hero_id": hid, "vanguard_count": expedition_vanguard.size()}


func remove_from_vanguard(hero_id: String, auto_save: bool = true) -> Dictionary:
	var hid: String = hero_id.strip_edges()
	if not expedition_vanguard.has(hid):
		return {"ok": false, "reason": "NOT_IN_VANGUARD"}
	expedition_vanguard.erase(hid)
	if auto_save:
		save_account_data()
	expedition_deck_changed.emit(expedition_deck_pool.duplicate(), expedition_vanguard.duplicate())
	account_data_changed.emit()
	return {"ok": true, "reason": "OK", "hero_id": hid, "vanguard_count": expedition_vanguard.size()}


func toggle_vanguard_hero(hero_id: String, auto_save: bool = true) -> Dictionary:
	if is_in_vanguard(hero_id):
		return remove_from_vanguard(hero_id, auto_save)
	return add_to_vanguard(hero_id, auto_save)


func set_expedition_vanguard(hero_ids: Array[String], auto_save: bool = true) -> Dictionary:
	var clean_vanguard: Array[String] = []
	for raw_id in hero_ids:
		var hid: String = str(raw_id).strip_edges()
		if hid.is_empty() or clean_vanguard.has(hid):
			continue
		if not _is_valid_hero_template_id(hid):
			return {"ok": false, "reason": "INVALID_HERO", "invalid_id": hid}
		if not is_hero_unlocked(hid):
			return {"ok": false, "reason": "NOT_OWNED", "invalid_id": hid}
		if not expedition_deck_pool.has(hid):
			return {"ok": false, "reason": "NOT_IN_DECK_POOL", "invalid_id": hid}
		if clean_vanguard.size() >= MAX_EXPEDITION_VANGUARD:
			return {"ok": false, "reason": "VANGUARD_LIMIT_EXCEEDED", "max": MAX_EXPEDITION_VANGUARD}
		clean_vanguard.append(hid)

	expedition_vanguard = clean_vanguard
	if auto_save:
		save_account_data()
	expedition_deck_changed.emit(expedition_deck_pool.duplicate(), expedition_vanguard.duplicate())
	account_data_changed.emit()
	return {"ok": true, "reason": "OK", "vanguard_count": expedition_vanguard.size()}


## 원정 덱 풀(1~12명)과 초기 선발대(1~3명, 덱 풀 부분집합) 무결성을 검증합니다.
func validate_expedition_loadout(
	deck_pool: Array[String] = [],
	vanguard: Array[String] = [],
	use_current: bool = true
) -> Dictionary:
	var check_deck: Array[String] = expedition_deck_pool if use_current else deck_pool
	var check_vanguard: Array[String] = expedition_vanguard if use_current else vanguard
	var errors: Array[String] = []

	var seen_deck: Dictionary = {}
	var ssr_by_group: Dictionary = {}
	var born_sr_count: int = 0
	if check_deck.is_empty():
		errors.append("원정 덱 풀에 최소 1명 이상의 영웅이 필요합니다.")
	if check_deck.size() > MAX_EXPEDITION_DECK_POOL:
		errors.append("원정 덱 풀은 최대 %d명까지 편성할 수 있습니다." % MAX_EXPEDITION_DECK_POOL)
	for raw_id in check_deck:
		var hid: String = str(raw_id).strip_edges()
		if seen_deck.has(hid):
			errors.append("원정 덱 풀에 중복된 영웅(%s)이 포함되어 있습니다." % hid)
			continue
		seen_deck[hid] = true
		if not _is_valid_hero_template_id(hid):
			errors.append("존재하지 않는 영웅 템플릿(%s)입니다." % hid)
		elif not is_hero_unlocked(hid):
			errors.append("미보유 영웅(%s)은 원정 덱 풀에 넣을 수 없습니다." % hid)
		elif DataManager != null:
			var tpl: Dictionary = DataManager.get_hero_template(hid)
			var r: String = DataManager.normalize_rarity(tpl.get("rarity", "N"))
			if r == "SSR":
				var cg: String = _get_hero_class_group(tpl)
				if ssr_by_group.has(cg):
					errors.append("동일 직업군([%s])의 SSR 영웅은 최대 1명까지만 편성할 수 있습니다." % cg)
				else:
					ssr_by_group[cg] = hid
			elif DataManager.is_born_sr_hero(tpl):
				born_sr_count += 1
				if born_sr_count > DataManager.MAX_BORN_SR_IN_ROSTER:
					errors.append("태생 SR 영웅은 원정 덱에 최대 %d명까지만 편성할 수 있습니다." % DataManager.MAX_BORN_SR_IN_ROSTER)

	var seen_vanguard: Dictionary = {}
	var required_vanguard: int = mini(MAX_EXPEDITION_VANGUARD, seen_deck.size())
	if check_vanguard.is_empty():
		errors.append("초기 선발대에 최소 1명 이상의 영웅을 지정해야 합니다.")
	elif check_vanguard.size() > MAX_EXPEDITION_VANGUARD:
		errors.append("초기 선발대는 최대 %d명까지 지정할 수 있습니다." % MAX_EXPEDITION_VANGUARD)
	for raw_id in check_vanguard:
		var hid: String = str(raw_id).strip_edges()
		if seen_vanguard.has(hid):
			errors.append("초기 선발대에 중복된 영웅(%s)이 포함되어 있습니다." % hid)
			continue
		seen_vanguard[hid] = true
		if not is_hero_unlocked(hid):
			errors.append("미보유 영웅(%s)은 초기 선발대에 지정할 수 없습니다." % hid)
		elif not seen_deck.has(hid):
			errors.append("초기 선발대 영웅(%s)은 반드시 원정 덱 풀에 포함되어 있어야 합니다." % hid)

	return {
		"valid": errors.is_empty(),
		"errors": errors,
		"deck_count": seen_deck.size(),
		"vanguard_count": seen_vanguard.size(),
		"vanguard_ready": seen_vanguard.size() == required_vanguard and errors.is_empty(),
	}


## 원정 덱 풀과 초기 선발대를 일괄 검증한 뒤 영구 저장합니다.
func save_expedition_loadout(deck_pool: Array[String], vanguard: Array[String]) -> Dictionary:
	var clean_deck: Array[String] = []
	for raw_id in deck_pool:
		var hid: String = str(raw_id).strip_edges()
		if not hid.is_empty() and not clean_deck.has(hid):
			clean_deck.append(hid)

	var clean_vanguard: Array[String] = []
	for raw_id in vanguard:
		var hid: String = str(raw_id).strip_edges()
		if not hid.is_empty() and not clean_vanguard.has(hid):
			clean_vanguard.append(hid)

	var validation: Dictionary = validate_expedition_loadout(clean_deck, clean_vanguard, false)
	if not bool(validation.get("valid", false)):
		return {
			"ok": false,
			"reason": "VALIDATION_FAILED",
			"errors": validation.get("errors", []),
		}

	expedition_deck_pool = clean_deck
	expedition_vanguard = clean_vanguard
	var saved: bool = save_account_data()
	expedition_deck_changed.emit(expedition_deck_pool.duplicate(), expedition_vanguard.duplicate())
	account_data_changed.emit()
	return {
		"ok": saved,
		"reason": "OK" if saved else "SAVE_FAILED",
		"deck_count": expedition_deck_pool.size(),
		"vanguard_count": expedition_vanguard.size(),
	}


## 지정된 영웅 ID 목록(기본값: 현재 원정 덱 풀)의 전위/중위/후위 역할 분포를 반환합니다.
func get_deck_role_counts(hero_ids: Array[String] = [], use_current: bool = true) -> Dictionary:
	var target: Array[String] = expedition_deck_pool if use_current else hero_ids
	var counts: Dictionary = {"전위": 0, "중위": 0, "후위": 0}
	if DataManager == null:
		return counts
	for hid in target:
		var tpl: Dictionary = DataManager.get_hero_template(hid)
		if tpl.is_empty():
			continue
		var hier: Dictionary = DataManager.normalize_class_hierarchy(
			str(tpl.get("class_group", "")),
			str(tpl.get("sub_class", tpl.get("job_class", ""))),
			str(tpl.get("role_category", ""))
		)
		var cat: String = str(hier.get("role_category", "전위"))
		counts[cat] = int(counts.get(cat, 0)) + 1
	return counts


## 보유 영웅 중 등급·잠재력·역할 균형(전위/중위/후위 + 선발대 탱/딜/힐)을 고려해 최대 12명 덱 풀과 선발대 3명을 자동 편성합니다.
func auto_fill_expedition_loadout(auto_save: bool = true) -> Dictionary:
	var unlocked: Array[String] = get_unlocked_hero_ids()
	if unlocked.is_empty() or DataManager == null:
		return {"ok": false, "reason": "NO_OWNED_HEROES"}

	var rarity_score := {"SSR": 400, "SR": 300, "R": 200, "N": 100}
	var scored: Array[Dictionary] = []
	for hid in unlocked:
		var tpl: Dictionary = DataManager.get_hero_template(hid)
		if tpl.is_empty():
			continue
		var r: String = DataManager.normalize_rarity(tpl.get("rarity", "N"))
		var pot: int = get_hero_potential(hid)
		var hier: Dictionary = DataManager.normalize_class_hierarchy(
			str(tpl.get("class_group", "")),
			str(tpl.get("sub_class", tpl.get("job_class", ""))),
			str(tpl.get("role_category", ""))
		)
		scored.append({
			"id": hid,
			"rarity": r,
			"is_born_sr": DataManager.is_born_sr_hero(tpl),
			"role": str(hier.get("role_category", "전위")),
			"group": str(hier.get("class_group", "근위")),
			"score": int(rarity_score.get(r, 100)) + pot * 25,
		})

	scored.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if int(a["score"]) != int(b["score"]):
			return int(a["score"]) > int(b["score"])
		return str(a["id"]) < str(b["id"])
	)

	# 1) 선발대 3명: 전위(중장 우선) 1 + 의료/보조(힐러 우선) 1 + 후위/중위 딜러 1 (SSR 동일 직업군 1명 · 태생 SR 3명 준수)
	var new_vanguard: Array[String] = []
	var used_ssr_groups: Dictionary = {}
	var used_born_sr: int = 0
	var can_pick_item := func(item: Dictionary) -> bool:
		var ir: String = str(item.get("rarity", "N"))
		var ig: String = str(item.get("group", ""))
		if ir == "SSR" and used_ssr_groups.has(ig):
			return false
		if bool(item.get("is_born_sr", false)) and used_born_sr >= DataManager.MAX_BORN_SR_IN_ROSTER:
			return false
		return true
	var mark_picked := func(item: Dictionary) -> void:
		if str(item.get("rarity", "N")) == "SSR":
			used_ssr_groups[str(item.get("group", ""))] = str(item["id"])
		elif bool(item.get("is_born_sr", false)):
			used_born_sr += 1

	var pick_first := func(pred: Callable) -> Dictionary:
		for item in scored:
			var iid: String = str(item["id"])
			if new_vanguard.has(iid):
				continue
			if not can_pick_item.call(item):
				continue
			if pred.call(item):
				return item
		return {}

	var tank_item: Dictionary = pick_first.call(func(x: Dictionary) -> bool: return str(x["group"]) == "중장")
	if tank_item.is_empty():
		tank_item = pick_first.call(func(x: Dictionary) -> bool: return str(x["role"]) == "전위")
	if not tank_item.is_empty():
		new_vanguard.append(str(tank_item["id"]))
		mark_picked.call(tank_item)

	var dps_item: Dictionary = pick_first.call(func(x: Dictionary) -> bool: return str(x["group"]) in ["저격", "술사", "근위", "특수"])
	if not dps_item.is_empty() and new_vanguard.size() < MAX_EXPEDITION_VANGUARD:
		new_vanguard.append(str(dps_item["id"]))
		mark_picked.call(dps_item)

	var heal_item: Dictionary = pick_first.call(func(x: Dictionary) -> bool: return str(x["group"]) == "의료")
	if heal_item.is_empty():
		heal_item = pick_first.call(func(x: Dictionary) -> bool: return str(x["group"]) == "보조")
	if not heal_item.is_empty() and new_vanguard.size() < MAX_EXPEDITION_VANGUARD:
		new_vanguard.append(str(heal_item["id"]))
		mark_picked.call(heal_item)

	for item in scored:
		if new_vanguard.size() >= MAX_EXPEDITION_VANGUARD:
			break
		var iid: String = str(item["id"])
		if not new_vanguard.has(iid) and can_pick_item.call(item):
			new_vanguard.append(iid)
			mark_picked.call(item)

	# 2) 원정 덱 풀 최대 12명: 선발대 포함 + 전위/중위/후위 균형 배분(각 최대 4명 우선 후 잔여 고성능 충원)
	var new_deck: Array[String] = []
	var role_counts: Dictionary = {"전위": 0, "중위": 0, "후위": 0}
	var role_by_id: Dictionary = {}
	for item in scored:
		role_by_id[str(item["id"])] = str(item["role"])

	for v_id in new_vanguard:
		new_deck.append(v_id)
		var r_cat: String = str(role_by_id.get(v_id, "전위"))
		role_counts[r_cat] = int(role_counts.get(r_cat, 0)) + 1

	for item in scored:
		if new_deck.size() >= MAX_EXPEDITION_DECK_POOL:
			break
		var iid: String = str(item["id"])
		if new_deck.has(iid) or not can_pick_item.call(item):
			continue
		var r_cat: String = str(item["role"])
		if int(role_counts.get(r_cat, 0)) < 4:
			new_deck.append(iid)
			mark_picked.call(item)
			role_counts[r_cat] = int(role_counts.get(r_cat, 0)) + 1

	for item in scored:
		if new_deck.size() >= MAX_EXPEDITION_DECK_POOL:
			break
		var iid: String = str(item["id"])
		if not new_deck.has(iid) and can_pick_item.call(item):
			new_deck.append(iid)
			mark_picked.call(item)
			var r_cat: String = str(item["role"])
			role_counts[r_cat] = int(role_counts.get(r_cat, 0)) + 1

	expedition_deck_pool = new_deck
	expedition_vanguard = new_vanguard
	if auto_save:
		save_account_data()
	expedition_deck_changed.emit(expedition_deck_pool.duplicate(), expedition_vanguard.duplicate())
	account_data_changed.emit()
	return {
		"ok": true,
		"reason": "OK",
		"deck_count": expedition_deck_pool.size(),
		"vanguard_count": expedition_vanguard.size(),
		"role_counts": role_counts,
	}


## 원정 덱 풀과 초기 선발대를 모두 비웁니다.
func clear_expedition_loadout(auto_save: bool = true) -> Dictionary:
	expedition_deck_pool.clear()
	expedition_vanguard.clear()
	if auto_save:
		save_account_data()
	expedition_deck_changed.emit(expedition_deck_pool.duplicate(), expedition_vanguard.duplicate())
	account_data_changed.emit()
	return {"ok": true, "reason": "OK", "deck_count": 0, "vanguard_count": 0}


# ==========================================
# 1년차 로그라이크 런 종료 시 계정 메타 보상 정산
# ==========================================
## 진행 일수, 격파한 디펜스 웨이브/보스 수, 성벽 보존도를 바탕으로
## 계정 가챠 재화(gacha_currency) 및 육성 조각(upgrade_shards) 보상 내역을 산출합니다.
func calculate_roguelike_run_rewards(run_summary: Dictionary) -> Dictionary:
	var is_victory: bool = bool(run_summary.get("is_victory", false))
	var end_reason: String = str(run_summary.get("end_reason", "VICTORY" if is_victory else "DEFEAT")).strip_edges().to_upper()
	var days_survived: int = clampi(int(run_summary.get("days_survived", 1)), 0, 120)
	var defenses_won: int = maxi(0, int(run_summary.get("defenses_won", 0)))
	var bosses_defeated: int = maxi(0, int(run_summary.get("bosses_defeated", 0)))
	var wall_hp: int = maxi(0, int(run_summary.get("wall_hp", 0)))
	var wall_max_hp: int = maxi(1, int(run_summary.get("wall_max_hp", 100)))
	var wall_ratio: float = clampf(float(wall_hp) / float(wall_max_hp), 0.0, 1.0)

	# 무전투 조기 포기 어뷰징 방지: 최소 1웨이브(5일차) 방어 승리 또는 클리어 시에만 메타 보상 정산
	var reward_eligible: bool = is_victory or defenses_won >= 1
	if not reward_eligible:
		return {
			"is_victory": is_victory,
			"end_reason": end_reason,
			"early_abandon_blocked": true,
			"days_survived": days_survived,
			"defenses_won": defenses_won,
			"bosses_defeated": bosses_defeated,
			"wall_hp": wall_hp,
			"wall_max_hp": wall_max_hp,
			"wall_ratio": wall_ratio,
			"wall_ratio_pct": roundi(wall_ratio * 100.0),
			"day_currency": 0,
			"day_shards": 0,
			"defense_currency": 0,
			"defense_shards": 0,
			"boss_currency": 0,
			"boss_shards": 0,
			"wall_currency": 0,
			"wall_shards": 0,
			"clear_currency": 0,
			"clear_shards": 0,
			"total_currency": 0,
			"total_shards": 0,
		}

	# 1) 진행 일수 보상
	var day_currency: int = days_survived * 5
	var day_shards: int = floori(float(days_survived) / 5.0)

	# 2) 디펜스 웨이브 승리 보상
	var defense_currency: int = defenses_won * 25
	var defense_shards: int = defenses_won * 2

	# 3) 보스 격파 보상 (던전 보스 + 월말/최종 공성 보스)
	var boss_currency: int = bosses_defeated * 55
	var boss_shards: int = bosses_defeated * 7

	# 4) 성벽 보존도 보너스
	var wall_currency: int = roundi(wall_ratio * (260.0 if is_victory else 120.0))
	var wall_shards: int = roundi(wall_ratio * (20.0 if is_victory else 8.0))

	# 5) 120일 최종 보스 격파 클리어 보너스
	var clear_currency: int = 600 if is_victory else 0
	var clear_shards: int = 35 if is_victory else 0

	var total_currency: int = day_currency + defense_currency + boss_currency + wall_currency + clear_currency
	var total_shards: int = day_shards + defense_shards + boss_shards + wall_shards + clear_shards

	return {
		"is_victory": is_victory,
		"end_reason": end_reason,
		"early_abandon_blocked": false,
		"days_survived": days_survived,
		"defenses_won": defenses_won,
		"bosses_defeated": bosses_defeated,
		"wall_hp": wall_hp,
		"wall_max_hp": wall_max_hp,
		"wall_ratio": wall_ratio,
		"wall_ratio_pct": roundi(wall_ratio * 100.0),
		"day_currency": day_currency,
		"day_shards": day_shards,
		"defense_currency": defense_currency,
		"defense_shards": defense_shards,
		"boss_currency": boss_currency,
		"boss_shards": boss_shards,
		"wall_currency": wall_currency,
		"wall_shards": wall_shards,
		"clear_currency": clear_currency,
		"clear_shards": clear_shards,
		"total_currency": total_currency,
		"total_shards": total_shards,
	}


## 계산된 로그라이크 메타 보상을 계정에 영구 지급·저장하고 정산 결과 딕셔너리를 반환합니다.
func grant_roguelike_run_rewards(run_summary: Dictionary) -> Dictionary:
	var breakdown: Dictionary = calculate_roguelike_run_rewards(run_summary)
	var gain_cur: int = int(breakdown.get("total_currency", 0))
	var gain_shards: int = int(breakdown.get("total_shards", 0))
	if gain_cur > 0:
		gacha_currency += gain_cur
	if gain_shards > 0:
		upgrade_shards += gain_shards
	save_account_data()
	currency_changed.emit(gacha_currency, upgrade_shards)
	account_data_changed.emit()
	breakdown["new_gacha_currency"] = gacha_currency
	breakdown["new_upgrade_shards"] = upgrade_shards
	return breakdown


# ==========================================
# 회차 연대기 (전적 기록) 영구 저장/조회
# ==========================================
func _normalize_chronicle_entry(raw: Dictionary) -> Dictionary:
	var party_arr: Array[String] = []
	var raw_party: Variant = raw.get("party_summary", [])
	if typeof(raw_party) == TYPE_ARRAY:
		for p in (raw_party as Array):
			var ps: String = str(p).strip_edges()
			if not ps.is_empty():
				party_arr.append(ps)
	var relic_arr: Array[String] = []
	var raw_relics: Variant = raw.get("relic_names", [])
	if typeof(raw_relics) == TYPE_ARRAY:
		for r in (raw_relics as Array):
			var rs: String = str(r).strip_edges()
			if not rs.is_empty():
				relic_arr.append(rs)
	var mode_str: String = str(raw.get("game_mode", "SCENARIO")).strip_edges().to_upper()
	if mode_str != "ROGUELIKE":
		mode_str = "SCENARIO"
	var out_str: String = str(raw.get("outcome", "DEFEAT")).strip_edges().to_upper()
	if not (out_str in ["VICTORY", "DEFEAT", "ABANDON"]):
		out_str = "DEFEAT"
	return {
		"recorded_at": str(raw.get("recorded_at", Time.get_datetime_string_from_system(false, true))),
		"game_mode": mode_str,
		"outcome": out_str,
		"rank": str(raw.get("rank", "-")).strip_edges(),
		"days_reached": maxi(1, int(raw.get("days_reached", 1))),
		"date_label": str(raw.get("date_label", "")).strip_edges(),
		"reason": str(raw.get("reason", "")).strip_edges(),
		"party_summary": party_arr,
		"roster_count": maxi(0, int(raw.get("roster_count", party_arr.size()))),
		"bosses_defeated": maxi(0, int(raw.get("bosses_defeated", 0))),
		"defenses_won": maxi(0, int(raw.get("defenses_won", 0))),
		"relic_names": relic_arr,
		"relic_count": maxi(relic_arr.size(), int(raw.get("relic_count", 0))),
		"conquered_sectors": maxi(0, int(raw.get("conquered_sectors", 0))),
		"total_sectors": maxi(0, int(raw.get("total_sectors", 0))),
	}


func record_run_chronicle(entry: Dictionary, auto_save: bool = true) -> Dictionary:
	var clean: Dictionary = _normalize_chronicle_entry(entry)
	run_chronicle.push_front(clean)
	if run_chronicle.size() > MAX_CHRONICLE_ENTRIES:
		run_chronicle.resize(MAX_CHRONICLE_ENTRIES)
	if auto_save:
		save_account_data()
	account_data_changed.emit()
	return clean


func get_run_chronicle(mode_filter: String = "ALL") -> Array[Dictionary]:
	var clean_filter: String = mode_filter.strip_edges().to_upper()
	var out: Array[Dictionary] = []
	for rec in run_chronicle:
		if clean_filter != "ALL" and str(rec.get("game_mode", "")) != clean_filter:
			continue
		out.append(rec.duplicate(true))
	return out
