extends Node
## 전역 게임 데이터 및 상태 관리 싱글톤 (Autoload: GlobalData)
## 성벽 디펜스, 3x3 던전 오펜스, 내정 경영 간의 공유 상태를 관리합니다.

const DETAIL_INSPECT_OVERLAY_SCRIPT := preload("res://scripts/ui/DetailInspectOverlay.gd")
const RELIC_DRAFT_OVERLAY_SCRIPT := preload("res://scripts/ui/RelicDraftOverlay.gd")
const COMBAT_REPORT_OVERLAY_SCRIPT := preload("res://scripts/ui/CombatReportOverlay.gd")

enum GamePhase {
	MANAGEMENT, ## 내정 경영 페이즈
	TOWN,       ## 마을 관리 페이즈
	DUNGEON,    ## 3x3 던전 오펜스 페이즈
	DEFENSE,    ## 성벽 디펜스 페이즈
	SETTLEMENT, ## 하루 정산 페이즈
}

# --- 시그널 ---
signal resources_changed(resources: Dictionary)
signal morale_changed(current_morale: int)
signal wall_hp_changed(current_hp: int, max_hp: int)
signal phase_changed(new_phase: GamePhase)
signal day_changed(new_day: int)
signal wall_destroyed()
signal game_reset()
signal roster_changed()
signal facilities_changed()
signal inventory_changed()
signal party_presets_changed()
signal battle_settings_changed()
signal towers_changed()
signal research_changed()
signal dungeon_state_changed()
signal run_stats_changed()
signal story_requested(story_id: String)
signal hero_recruited(hero: Dictionary)
signal beginner_goal_completed(goal_id: String, title: String, reward_text: String)
signal unity_buff_activated(reason: String, days: int)
signal boss_defeated_for_story(dungeon_id: String, boss_count: int)
signal relics_changed()
signal relic_draft_completed(relic_id: String, skipped: bool, skip_gold: int)

enum AutoBattleMode {
	MANUAL = 0,        ## 수동
	AUTO_SAVE_ULT = 1, ## 자동 (궁극기 수동)
	FULL_AUTO = 2,     ## 완전 자동 (궁극기 포함)
}

# --- 게임 진행 상태 ---
const GAME_MODE_SCENARIO: String = "SCENARIO_3Y"
const GAME_MODE_ROGUELIKE: String = "ROGUELIKE_1Y"
const ROGUELIKE_TEMPO_MULT: float = 1.5
const ROGUELIKE_EXP_MULT: float = 1.75
const SCENARIO_MONTHLY_BOSS_GACHA_REWARD: int = 300
const SCENARIO_MONTHLY_BOSS_SHARD_REWARD: int = 22
const SCENARIO_YEARLY_MILESTONE_GACHA_BONUS: int = 200
const SCENARIO_YEARLY_MILESTONE_SHARD_BONUS: int = 15
const SCENARIO_ENDING_BASE_GACHA_REWARD: int = 1500
const SCENARIO_ENDING_BASE_SHARD_REWARD: int = 120
const MAX_FACILITY_LEVEL: int = 8
const MAX_BASE_TOWER_LEVEL: int = 6
## 영웅 일일 고정 급여(유지비) 튜닝 상수 — 플레이 중 수치를 손쉽게 조정 가능
const HERO_DAILY_UPKEEP_BY_RARITY: Dictionary = {"N": 1, "R": 2, "SR": 4, "SSR": 6}
const HERO_NAMED_UPKEEP_BONUS: int = 1
const HERO_UPKEEP_SHORTAGE_MORALE_PENALTY: int = -5
## 원정대 기본 지휘 코스트 상한 & 다중 파티(1~3군) 예비 주둔·근교 파견 상수
const BASE_MAX_DEPLOY_COST: int = 10
const RESERVE_PARTY_SLOTS: int = 3
const RESERVE_MAX_COUNTED_HEROES: int = 8
const RESERVE_TOWER_BONUS_PER_HERO: float = 0.02
const RESERVE_WALL_DR_PER_HERO: float = 0.015
const RESERVE_PATROL_FOOD_PER_HERO: int = 2
const RESERVE_PATROL_WOOD_PER_HERO: int = 1
const RESERVE_PATROL_GOLD_PER_HERO: int = 3
var game_mode: String = GAME_MODE_SCENARIO
var roguelike_meta_settled: bool = false
var roguelike_boss_rescue_used: bool = false
var scenario_claimed_monthly_boss_days: Array[int] = []
var scenario_ending_meta_claimed: bool = false
var current_phase: GamePhase = GamePhase.MANAGEMENT
var current_day: int = 1
var last_management_day: int = -1
var last_policy_event_resolved_day: int = -1
var last_settled_day: int = -1

const MAX_GENERAL_TEMPERAMENTS: int = 3
const MAX_VETERAN_TEMPERAMENTS: int = 3
const MAX_NEGATIVE_TEMPERAMENTS: int = 3
const TRAUMA_CURE_COST: Dictionary = {"gold": 60, "food": 25}
const EXHAUSTION_TRAUMA_CHANCE: float = 0.25

## 테스트 결정성용 오버라이드 (< 0 이면 기본 45% + 사기 보정 확률 적용)
var miracle_survival_rate_override: float = -1.0

## 영웅 4대 기질 데이터베이스
## category: "MIXED"(양면 · 일반), "POSITIVE"(순수 긍정 · 희귀), "NEGATIVE"(순수 부정 · 후유증), "VETERAN"(경험 · 소소한 습관)
const TEMPERAMENT_DATA: Dictionary = {
	# --- 1) MIXED (양면 기질 · 최소 10종+) ---
	"temp_mixed_berserk": {
		"id": "temp_mixed_berserk", "name": "광포한", "category": "MIXED",
		"summary": "ATK +14%, DEF -10%",
		"stats": {"atk_pct": 0.14, "def_pct": -0.10},
	},
	"temp_mixed_heavy": {
		"id": "temp_mixed_heavy", "name": "육중한", "category": "MIXED",
		"summary": "최대HP +16%, SPD -2",
		"stats": {"max_hp_pct": 0.16, "speed_flat": -2.0},
	},
	"temp_mixed_hasty": {
		"id": "temp_mixed_hasty", "name": "성급한", "category": "MIXED",
		"summary": "SPD +3, DEF -10%",
		"stats": {"speed_flat": 3.0, "def_pct": -0.10},
	},
	"temp_mixed_perfectionist": {
		"id": "temp_mixed_perfectionist", "name": "완벽주의", "category": "MIXED",
		"summary": "치명타율 +10%, 피로 누적 +20%",
		"stats": {"crit_rate": 0.10, "fatigue_mult": 0.20},
	},
	"temp_mixed_dull": {
		"id": "temp_mixed_dull", "name": "둔감한", "category": "MIXED",
		"summary": "피로 경감 -25%, SPD -2",
		"stats": {"fatigue_mult": -0.25, "speed_flat": -2.0},
	},
	"temp_mixed_devoted": {
		"id": "temp_mixed_devoted", "name": "헌신적인", "category": "MIXED",
		"summary": "HEAL +16%, 최대HP -10%",
		"stats": {"heal_pct": 0.16, "max_hp_pct": -0.10},
	},
	"temp_mixed_reckless": {
		"id": "temp_mixed_reckless", "name": "무모한", "category": "MIXED",
		"summary": "치명피해 +25%, 최대HP -12%",
		"stats": {"crit_dmg": 0.25, "max_hp_pct": -0.12},
	},
	"temp_mixed_cautious": {
		"id": "temp_mixed_cautious", "name": "신중한", "category": "MIXED",
		"summary": "DEF +14%, ATK -8%",
		"stats": {"def_pct": 0.14, "atk_pct": -0.08},
	},
	"temp_mixed_greedy": {
		"id": "temp_mixed_greedy", "name": "집요한", "category": "MIXED",
		"origin_type": "INNATE", "curable": false, "incompatible_group": "",
		"summary": "피해증가 +12%, 피로 누적 +20%",
		"stats": {"dmg_bonus": 0.12, "fatigue_mult": 0.20},
	},
	"temp_mixed_stubborn": {
		"id": "temp_mixed_stubborn", "name": "완고한", "category": "MIXED",
		"summary": "방어관통 +10%, SPD -2",
		"stats": {"armor_pen": 0.10, "speed_flat": -2.0},
	},
	"temp_mixed_agile": {
		"id": "temp_mixed_agile", "name": "예민한 감각", "category": "MIXED",
		"summary": "SPD +2, 치명타율 +6%, 피로 누적 +15%",
		"stats": {"speed_flat": 2.0, "crit_rate": 0.06, "fatigue_mult": 0.15},
	},
	"temp_mixed_mana_surge": {
		"id": "temp_mixed_mana_surge", "name": "마력 과부하", "category": "MIXED",
		"summary": "AP +14%, 최대MP +15%, 피로 누적 +15%",
		"stats": {"ap_pct": 0.14, "max_mana_pct": 0.15, "fatigue_mult": 0.15},
	},
	"temp_mixed_arcane_thirst": {
		"id": "temp_mixed_arcane_thirst", "name": "마력 갈증", "category": "MIXED",
		"summary": "MP재생 +6, 최대MP -15%",
		"stats": {"mana_regen_flat": 6.0, "max_mana_pct": -0.15},
	},
	"temp_mixed_pure_martial": {
		"id": "temp_mixed_pure_martial", "name": "강직한 무인", "category": "MIXED",
		"summary": "AD +12%, 최대MP -20%",
		"stats": {"ad_pct": 0.12, "max_mana_pct": -0.20},
	},
	"temp_mixed_avarice": {
		"id": "temp_mixed_avarice", "name": "탐욕스러운", "category": "MIXED",
		"summary": "AD/AP +10%, 일일 급여 +30%, 전리품 골드 -10%",
		"stats": {"atk_pct": 0.10, "upkeep_mult": 0.30, "loot_gold_mult": -0.10},
	},
	"temp_mixed_plutocratic": {
		"id": "temp_mixed_plutocratic", "name": "황금만능주의", "category": "MIXED",
		"summary": "일일 급여 +40%, 보유 골드 비례 AD/AP (300G+:+15% / 150G+:+7% / 50G미만:-15%)",
		"stats": {"upkeep_mult": 0.40, "gold_scale_atk": 1.0},
	},

	# --- 2) POSITIVE (순수 긍정 기질 · 최소 8종) ---
	"temp_pos_genius": {
		"id": "temp_pos_genius", "name": "천재적인", "category": "POSITIVE",
		"summary": "전 스탯(HP/MP/AD/AP/DEF/HEAL/SPD) +8%",
		"stats": {"max_hp_pct": 0.08, "max_mana_pct": 0.08, "atk_pct": 0.08, "def_pct": 0.08, "heal_pct": 0.08, "speed_pct": 0.08},
	},
	"temp_pos_undying": {
		"id": "temp_pos_undying", "name": "불사신의 활력", "category": "POSITIVE",
		"summary": "최대HP +15%, 피로 경감 -15%",
		"stats": {"max_hp_pct": 0.15, "fatigue_mult": -0.15},
	},
	"temp_pos_warlord": {
		"id": "temp_pos_warlord", "name": "전장의 지배자", "category": "POSITIVE",
		"summary": "AD +14%, 치명피해 +20%",
		"stats": {"ad_pct": 0.14, "crit_dmg": 0.20},
	},
	"temp_pos_ironclad": {
		"id": "temp_pos_ironclad", "name": "철벽의 화신", "category": "POSITIVE",
		"summary": "DEF +15%, 최대HP +10%",
		"stats": {"def_pct": 0.15, "max_hp_pct": 0.10},
	},
	"temp_pos_blessed": {
		"id": "temp_pos_blessed", "name": "축복받은 손길", "category": "POSITIVE",
		"summary": "HEAL +18%, SPD +2, MP재생 +3",
		"stats": {"heal_pct": 0.18, "speed_flat": 2.0, "mana_regen_flat": 3.0},
	},
	"temp_pos_windrunner": {
		"id": "temp_pos_windrunner", "name": "질풍의 축복", "category": "POSITIVE",
		"summary": "SPD +3, 치명타율 +8%",
		"stats": {"speed_flat": 3.0, "crit_rate": 0.08},
	},
	"temp_pos_mana_fountain": {
		"id": "temp_pos_mana_fountain", "name": "마나의 샘", "category": "POSITIVE",
		"summary": "최대MP +25%, MP재생 +6",
		"stats": {"max_mana_pct": 0.25, "mana_regen_flat": 6.0},
	},
	"temp_pos_arcane_archon": {
		"id": "temp_pos_arcane_archon", "name": "비전의 화신", "category": "POSITIVE",
		"summary": "AP +14%, 최대MP +15%, MP재생 +4",
		"stats": {"ap_pct": 0.14, "max_mana_pct": 0.15, "mana_regen_flat": 4.0},
	},

	# --- 3) NEGATIVE (순수 부정 기질 · 후유증/트라우마 · 최소 7종) ---
	"temp_neg_trauma": {
		"id": "temp_neg_trauma", "name": "전장의 트라우마", "category": "NEGATIVE",
		"summary": "AD/AP -12%, 피로 누적 +25%",
		"stats": {"atk_pct": -0.12, "fatigue_mult": 0.25},
	},
	"temp_neg_injury": {
		"id": "temp_neg_injury", "name": "고질적인 부상", "category": "NEGATIVE",
		"summary": "최대HP -15%, DEF -8%",
		"stats": {"max_hp_pct": -0.15, "def_pct": -0.08},
	},
	"temp_neg_weak_heart": {
		"id": "temp_neg_weak_heart", "name": "쇠약한 심장", "category": "NEGATIVE",
		"summary": "SPD -3, 피로 누적 +20%",
		"stats": {"speed_flat": -3.0, "fatigue_mult": 0.20},
	},
	"temp_neg_fragile_mind": {
		"id": "temp_neg_fragile_mind", "name": "유리 멘탈", "category": "NEGATIVE",
		"summary": "DEF -12%, 치명타율 -5%",
		"stats": {"def_pct": -0.12, "crit_rate": -0.05},
	},
	"temp_neg_chronic_fatigue": {
		"id": "temp_neg_chronic_fatigue", "name": "만성 피로", "category": "NEGATIVE",
		"summary": "피로 누적 +35%",
		"stats": {"fatigue_mult": 0.35},
	},
	"temp_neg_extravagant": {
		"id": "temp_neg_extravagant", "name": "사치스러운", "category": "NEGATIVE",
		"origin_type": "INNATE", "curable": false, "incompatible_group": "money_attitude",
		"summary": "일일 급여 +50%",
		"stats": {"upkeep_mult": 0.50},
	},
	"temp_neg_trembling_hand": {
		"id": "temp_neg_trembling_hand", "name": "떨리는 손", "category": "NEGATIVE",
		"summary": "AD/AP -10%, HEAL -12%",
		"stats": {"atk_pct": -0.10, "heal_pct": -0.12},
	},
	"temp_neg_mana_burnout": {
		"id": "temp_neg_mana_burnout", "name": "마력 고갈증", "category": "NEGATIVE",
		"summary": "최대MP -20%, MP재생 -4",
		"stats": {"max_mana_pct": -0.20, "mana_regen_flat": -4.0},
	},

	# --- 4) VETERAN (경험 기질 · 실전 습관/요령 · 최소 8종) ---
	"temp_vet_wall_familiar": {
		"id": "temp_vet_wall_familiar", "name": "성벽 위가 익숙한", "category": "VETERAN",
		"summary": "DEF +3%, 최대HP +2%",
		"unlock_hint": "디펜스 2회 이상 생존",
		"stats": {"def_pct": 0.03, "max_hp_pct": 0.02},
	},
	"temp_vet_night_march": {
		"id": "temp_vet_night_march", "name": "야간 행군 요령", "category": "VETERAN",
		"summary": "피로 경감 -5%",
		"unlock_hint": "던전 탐사 15걸음 이상",
		"stats": {"fatigue_mult": -0.05},
	},
	"temp_vet_vital_spot": {
		"id": "temp_vet_vital_spot", "name": "급소 노리기", "category": "VETERAN",
		"summary": "치명타율 +2%, 치명피해 +4%",
		"unlock_hint": "누적 적 12기 이상 처치",
		"stats": {"crit_rate": 0.02, "crit_dmg": 0.04},
	},
	"temp_vet_first_aid": {
		"id": "temp_vet_first_aid", "name": "상처 소독 습관", "category": "VETERAN",
		"summary": "최대HP +3%, HEAL +3%",
		"unlock_hint": "누적 치유량 80 이상 또는 5회 이상 교전",
		"stats": {"max_hp_pct": 0.03, "heal_pct": 0.03},
	},
	"temp_vet_giant_slayer": {
		"id": "temp_vet_giant_slayer", "name": "큰 덩치 상대법", "category": "VETERAN",
		"summary": "AD/AP +3%",
		"unlock_hint": "보스전 1회 이상 승리",
		"stats": {"atk_pct": 0.03},
	},
	"temp_vet_tenacious_life": {
		"id": "temp_vet_tenacious_life", "name": "질긴 생명력", "category": "VETERAN",
		"summary": "최대HP +4%, DEF +2%",
		"unlock_hint": "죽음의 문턱(기적적 생환) 1회 이상 극복",
		"stats": {"max_hp_pct": 0.04, "def_pct": 0.02},
	},
	"temp_vet_worn_weapon": {
		"id": "temp_vet_worn_weapon", "name": "손에 익은 무기", "category": "VETERAN",
		"summary": "AD +3%, SPD +1",
		"unlock_hint": "실전 전투 4회 이상 참전",
		"stats": {"ad_pct": 0.03, "speed_flat": 1.0},
	},
	"temp_vet_mana_control": {
		"id": "temp_vet_mana_control", "name": "마력 호흡법", "category": "VETERAN",
		"summary": "최대MP +8%, MP재생 +3",
		"unlock_hint": "실전 전투 6회 이상 참전",
		"stats": {"max_mana_pct": 0.08, "mana_regen_flat": 3.0},
	},
}

# --- 내정 경영 자원 ---
const MAX_MORALE: int = 100
const FINE_FOOD_SUBSTITUTE_RATIO: int = 12
const FINE_FOOD_FEAST_MORALE_GAIN: int = 14
const FINE_FOOD_FEAST_UNREST_DELTA: float = -1.5
var resources: Dictionary = {
	"gold": 100,
	"wood": 50,
	"stone": 30,
	"food": 50,
	"fine_food": 3,
	"materials": 40,
}
var citizen_morale: int = 70
var population: int = 10
var max_population: int = 14
var pop_jobs: Dictionary = {
	"farmers": 4,
	"gatherers": 3,
	"artisans": 2,
	"guards": 1,
}
var work_directive: String = "NORMAL" # "NORMAL", "OVERTIME", "REST"
var tax_policy: String = "NORMAL" # "LOW", "NORMAL", "HIGH"
var ration_policy: String = "NORMAL" # "SPARSE", "NORMAL", "GENEROUS"
var auto_substitute_fine_food: bool = true # 기근 시 일반 식량 부족분을 고급 식량으로 자동 대체
var last_feast_day: int = -1 # 고급 식량 특식 배급(연회) 마지막 실행일
var daily_fine_food_expedition_buff: bool = false # 당일 출정 전 특식 버프 (전 스탯 +8%, 이동 피로 -20%)
var daily_food_trade_used: bool = false # 당일 잉여 식량 교역 사용 여부
var pending_refugees: int = 0
var last_refugee_arrival_day: int = 0
var rebellion_risk_accum: float = 0.0

# --- 방문 행상인(방랑 상인) & 외부 보급 마차 상태 ---
var merchant_present: bool = false
var next_merchant_day: int = 3
var merchant_last_rolled_day: int = -1
var merchant_offers: Array[Dictionary] = []
var last_supply_caravan_day: int = -10

# --- 마을 생산 시설 레벨 & 영지 행동력(AP) ---
const MAX_TOWN_AP: int = 4
var town_ap: int = MAX_TOWN_AP
var farm_level: int = 1
var lumber_mill_level: int = 1
var housing_level: int = 1

# --- 성벽 디펜스 데이터 ---
const MAX_TOWER_SLOTS: int = 3
var wall_max_hp: int = 100
var wall_hp: int = 100
var wall_level: int = 1
var defense_wave: int = 1
var outpost_weakened_stacks: int = 0
var defense_wall_atk_bonus: int = 0
var base_tower_atk_level: int = 1
var base_tower_spd_level: int = 1
var owned_towers: Array[String] = []
var equipped_tower_slots: Array[String] = ["", "", ""]
var completed_research_ids: Array[String] = []
var repeatable_research_levels: Dictionary = {} # research_id -> int (후반 반복 심화 연구 레벨)
var owned_relics: Array[Dictionary] = [] # [{ "id": String, "stacks": int, "source": String, "acquired_day": int }]
var active_research_id: String = ""
var active_research_days_left: int = 0

# --- 영지 단기 생산 디버프 & 반란 위험도 ---
var territory_debuff_name: String = ""
var territory_debuff_rate: float = 0.0
var territory_debuff_days: int = 0
var rebellion_risk: int = 0
var bad_choice_streak: int = 0
var rebellion_suppression_active: bool = false
var uprising_cooldown_days: int = 0

# --- 시민 건의 / 강제 조례 · 강제 일정 잠금 상태 ---
var forced_directive_key: String = ""
var forced_directive_days: int = 0
var forced_tax_key: String = ""
var forced_tax_days: int = 0
var forced_ration_key: String = ""
var forced_ration_days: int = 0
var forced_schedule_mode: String = "" # "", "TOWN_LOCKDOWN"

# --- 대형 던전(FIELD_GRID) 및 2단 전역 구획 지도(World Sectors) 영속 상태 ---
var field_dungeon_state: Dictionary = {}
var world_sector_state: Dictionary = {}
var selected_sector_id: String = ""
var sector_command_cost_bonus: int = 0
var upcoming_defense_elements: Array[String] = []
var dungeon_threat_enemy_mult: float = 1.0
var dungeon_threat_loot_mult: float = 1.0
var dungeon_threat_equip_bonus: float = 0.0
var dungeon_run_spd_bonus: int = 0
var active_dungeon_difficulty_bonus: float = 0.0

# --- 누적 플레이 통계 & 엔딩/무한 모드 상태 ---
var run_stats: Dictionary = {
	"defenses_won": 0,
	"bosses_defeated": 0,
	"dungeons_cleared": 0,
	"heroes_recruited": 0,
	"events_resolved": 0,
}
var victory_achieved: bool = false
var is_endless_mode: bool = false

# --- 스토리 스크립트 / 일회성 이벤트 / 미니 던전 세이브 상태 ---
var played_story_ids: Array[String] = []
var story_flags: Dictionary = {}
var resolved_once_event_ids: Array[String] = []
var active_mini_dungeon_state: Dictionary = {}
var policy_event_deck_ids: Array[String] = []
var last_policy_event_id: String = ""

# --- 영웅 피로도 & 훈련/제련 상수 ---
const MAX_FATIGUE: int = 100
const FATIGUE_TIRED_THRESHOLD: int = 80
const DAILY_TRAIN_LIMIT: int = 2
const MAX_EQUIP_UPGRADE_LEVEL: int = 5
const EQUIP_UPGRADE_MULT_PER_LEVEL: float = 0.15
const PROMOTION_COST_BY_RARITY: Dictionary = {
	"N": {"gold": 160, "materials": 65, "fine_food": 1},
	"R": {"gold": 360, "materials": 150, "fine_food": 2},
}
const TEMPERAMENT_RERANDOM_COST: Dictionary = {"gold": 55, "food": 20}
const SKILL_TEACH_COST: Dictionary = {"gold": 100, "food": 22}
const NON_NAMED_HERO_NAMES: Array[String] = [
	"아론", "카일", "레이나", "도리안", "세라", "브랜든", "릴리안", "마르쿠스",
	"이리스", "루카스", "베라", "가렛", "노아", "미라", "테오", "에밀리",
	"로완", "헬레나", "다몬", "클라라", "발렌", "유나", "오웬", "프레야",
	"카시안", "레오", "하워드", "실비아", "에단", "니나", "조슈아", "아델",
	"율리안", "소피아", "펠릭스", "로라", "빅터", "카밀", "트리스탄", "아리아",
	"던컨", "셀린", "제라드", "노라", "헤이든", "올리비아", "루시안", "디아나",
]
var daily_train_count: int = 0
var skipped_expedition_today: bool = false
var dungeon_expedition_failed_today: bool = false
var starter_initialized: bool = false
var prev_night_guards: int = 1

## 초반 1~10일차 초임 지휘관 가이드 목표
const BEGINNER_GOALS: Array[Dictionary] = [
	{"id": "goal_workforce", "title": "작업장 인력 배치 조정", "reward": {"food": 8}, "reward_text": "일반 식량 +8"},
	{"id": "goal_research", "title": "연구소 첫 연구 착수", "reward": {"materials": 12}, "reward_text": "자재 +12"},
	{"id": "goal_outpost", "title": "외곽 던전 전초기지 1곳 파괴", "reward": {"gold": 40}, "reward_text": "골드 +40G"},
	{"id": "goal_tower", "title": "성벽 커스텀 포탑 1기 제작·장착", "reward": {"materials": 15}, "reward_text": "자재 +15"},
	{"id": "goal_defense1", "title": "5일차 첫 디펜스 승리", "reward": {"fine_food": 1}, "reward_text": "고급 식량 +1"},
]
var completed_beginner_goals: Array[String] = []
var beginner_goal_banner_text: String = ""

## 위기 극복 '영지 결속' 버프 (3일간 생산 +10%, 영웅 피로도 누적 -15%)
var unity_buff_days: int = 0
var unity_buff_reason: String = ""
var unity_banner_message: String = ""

## 단기 압박 예보 (10~15일 간격으로 3일 뒤 비축 목표 예보)
var last_forecast_day: int = -10
var active_forecast_crisis: Dictionary = {}
var last_forecast_result_banner: String = ""

## 계절별 영지 생산 배율 (봄=0, 여름=1, 가을=2, 겨울=3)
const SEASON_PRODUCTION_MULTIPLIERS: Dictionary = {
	0: {"food": 1.2, "materials": 1.0, "label": "봄 (파종기)"},
	1: {"food": 1.3, "materials": 1.1, "label": "여름 (성장기)"},
	2: {"food": 1.5, "materials": 1.2, "label": "가을 (수확기)"},
	3: {"food": 0.6, "materials": 0.8, "label": "겨울 (혹한기)"},
}

# --- 보유 영웅 로스터 ---
const STARTER_HERO_IDS: Array[String] = [
	"class_방패수호자",
	"class_검투사",
	"class_장궁병",
	"class_원소술사",
	"class_약초학자",
]
var hero_roster: Array[Dictionary] = []
var next_hero_uid: int = 1

# --- 보유 장비 & 소비 아이템 인벤토리 ---
var equipment_inventory: Array[Dictionary] = []
var next_equip_inst_id: int = 1
var item_inventory: Dictionary = {} # item_id -> count: int

# --- 3x3 던전 오펜스 데이터 ---
const DUNGEON_GRID_SIZE: Vector2i = Vector2i(3, 3)
const MAX_PARTY_PRESETS: int = 5
const MAX_PARTY_SIZE: int = 5
const RANK_POSITION_BONUSES: Dictionary = {
	0: {
		"name": "전열",
		"tag": "선봉·철벽",
		"max_hp_pct": 0.15,
		"def_pct": 0.25,
		"summary": "전열 [선봉·철벽]: 최대HP +15%, 방어력 +25%",
	},
	1: {
		"name": "중열",
		"tag": "돌격·기동",
		"atk_pct": 0.12,
		"speed": 1.0,
		"crit_rate": 0.08,
		"summary": "중열 [돌격·기동]: 공격력 +12%, 속도 +1, 치명타 +8%",
	},
	2: {
		"name": "후열",
		"tag": "포격·지원",
		"dmg_bonus": 0.18,
		"crit_dmg": 0.25,
		"heal_pct": 0.15,
		"summary": "후열 [포격·지원]: 피해량 +18%, 치명피해 +25%, 치유량 +15%",
	},
}
var dungeon_floor: int = 1
## 3x3 그리드(인덱스 0~8)에 배치된 아군 유닛 데이터
var dungeon_party_grid: Array = []
## 최대 5개 오펜스 파티 프리셋: [{"name": "제1원정대", "slots": {"rank,row": uid}}]
var party_presets: Array[Dictionary] = []
var selected_party_index: int = 0

# --- 전투 자동/배속 설정 (전역 유지) ---
var auto_battle_mode: int = AutoBattleMode.MANUAL
var battle_speed_mult: float = 1.0


func _ready() -> void:
	_init_dungeon_grid()
	ensure_world_sector_state(true)
	_init_party_presets()
	call_deferred("_init_starter_roster_if_empty")


func _init_dungeon_grid() -> void:
	dungeon_party_grid.resize(DUNGEON_GRID_SIZE.x * DUNGEON_GRID_SIZE.y)
	dungeon_party_grid.fill(null)


func _init_party_presets() -> void:
	party_presets.clear()
	for i in range(MAX_PARTY_PRESETS):
		party_presets.append({
			"name": "%d번 파티" % (i + 1),
			"slots": {},
		})
	selected_party_index = 0


# --- 공용 동적 UI 안전 초기화 헬퍼 ---
## 컨테이너의 기존 자식 노드를 동일 프레임 내에서 즉시 분리(remove_child) 후 해제(queue_free)하여
## 레이아웃 높이 계산 꼬임과 순간 겹침을 원천 차단합니다.
var _detail_inspect_overlay: CanvasLayer = null
var _relic_draft_overlay: CanvasLayer = null
var _combat_report_overlay: CanvasLayer = null

func clear_children(node: Node) -> void:
	if not is_instance_valid(node):
		return
	for child in node.get_children():
		node.remove_child(child)
		child.queue_free()


# --- 공용 상세 정보 팝업(DetailInspectOverlay) 및 통합 카드 상호작용 헬퍼 ---
func _ensure_detail_inspect_overlay() -> CanvasLayer:
	if _detail_inspect_overlay != null and is_instance_valid(_detail_inspect_overlay):
		return _detail_inspect_overlay
	_detail_inspect_overlay = DETAIL_INSPECT_OVERLAY_SCRIPT.new()
	_detail_inspect_overlay.name = "GlobalDetailInspectOverlay"
	add_child(_detail_inspect_overlay)
	return _detail_inspect_overlay


## 영웅·장비·아이템·스킬·건물 등 모든 콘텐츠에서 재사용 가능한 공용 상세 팝업을 표시합니다.
func show_detail_popup(
	title: String,
	subtitle: String,
	body_bbcode: String,
	badge_color: Color = Color(0.78, 0.62, 0.28, 1.0),
	badge_text: String = ""
) -> void:
	var overlay: CanvasLayer = _ensure_detail_inspect_overlay()
	overlay.call("open_detail", title, subtitle, body_bbcode, badge_color, badge_text)


func hide_detail_popup() -> void:
	if _detail_inspect_overlay != null and is_instance_valid(_detail_inspect_overlay):
		_detail_inspect_overlay.call("close_popup")


var _blocking_overlays: Array[Control] = []


func register_blocking_overlay(ctrl: Control) -> void:
	if ctrl == null or not is_instance_valid(ctrl):
		return
	if not _blocking_overlays.has(ctrl):
		_blocking_overlays.append(ctrl)


func is_blocking_overlay_visible() -> bool:
	if is_detail_popup_visible() or is_relic_draft_visible() or is_combat_report_visible():
		return true
	var alive: Array[Control] = []
	var any_visible: bool = false
	for ctrl in _blocking_overlays:
		if ctrl != null and is_instance_valid(ctrl):
			alive.append(ctrl)
			if ctrl.visible:
				any_visible = true
	_blocking_overlays = alive
	return any_visible


func is_detail_popup_visible() -> bool:
	return _detail_inspect_overlay != null and is_instance_valid(_detail_inspect_overlay) and _detail_inspect_overlay.visible


func is_relic_draft_visible() -> bool:
	return _relic_draft_overlay != null and is_instance_valid(_relic_draft_overlay) and _relic_draft_overlay.visible


func is_combat_report_visible() -> bool:
	return _combat_report_overlay != null and is_instance_valid(_combat_report_overlay) and _combat_report_overlay.visible


## 우측 소형 [ⓘ] 상세 버튼 생성 유틸리티
func create_inspect_icon_button(
	inspect_callback: Callable,
	tooltip: String = "상세 정보 보기 (우클릭 · 더블클릭 · 길게 누르기)"
) -> Button:
	var btn := Button.new()
	btn.custom_minimum_size = Vector2(36, 36)
	btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	btn.add_theme_font_size_override("font_size", 14)
	btn.text = "ⓘ"
	btn.tooltip_text = tooltip
	AssetManager.style_cta_button(btn, "slate", 6)
	if inspect_callback.is_valid():
		btn.pressed.connect(inspect_callback)
	return btn


## 카드/버튼 통합 상호작용 바인딩:
## - 우클릭 / 0.45초 길게 누르기(Long-Press) / 더블클릭 -> inspect_callback 실행
## - 일반 좌클릭 -> primary_action_callback 실행 (길게 누르기·더블클릭과 충돌 없음)
func bind_inspect_interaction(
	control_node: Control,
	inspect_callback: Callable,
	primary_action_callback: Callable = Callable(),
	long_press_sec: float = 0.45
) -> void:
	if control_node == null or not is_instance_valid(control_node):
		return
	if control_node.mouse_filter == Control.MOUSE_FILTER_IGNORE:
		control_node.mouse_filter = Control.MOUSE_FILTER_STOP

	if control_node.has_meta("_inspect_bind_state"):
		var existing: Dictionary = control_node.get_meta("_inspect_bind_state")
		existing["inspect_cb"] = inspect_callback
		existing["primary_cb"] = primary_action_callback
		var ex_timer: Timer = existing.get("timer", null) as Timer
		if ex_timer != null and is_instance_valid(ex_timer):
			ex_timer.wait_time = maxf(0.15, long_press_sec)
		return

	var hold_timer := Timer.new()
	hold_timer.name = "InspectLongPressTimer"
	hold_timer.one_shot = true
	hold_timer.wait_time = maxf(0.15, long_press_sec)
	control_node.add_child(hold_timer)

	var state: Dictionary = {
		"inspect_cb": inspect_callback,
		"primary_cb": primary_action_callback,
		"timer": hold_timer,
		"pressing_left": false,
		"press_pos": Vector2.ZERO,
		"long_press_fired": false,
		"suppress_release": false,
		"suppress_pressed": false,
	}
	control_node.set_meta("_inspect_bind_state", state)

	hold_timer.timeout.connect(func() -> void:
		if not is_instance_valid(control_node) or not bool(state["pressing_left"]):
			return
		state["long_press_fired"] = true
		state["suppress_release"] = true
		state["suppress_pressed"] = true
		var icb: Callable = state["inspect_cb"]
		if icb.is_valid():
			icb.call()
	)

	control_node.mouse_exited.connect(func() -> void:
		state["pressing_left"] = false
		if is_instance_valid(hold_timer):
			hold_timer.stop()
	)

	if control_node is BaseButton:
		(control_node as BaseButton).pressed.connect(func() -> void:
			if bool(state["suppress_pressed"]):
				state["suppress_pressed"] = false
				return
			var pcb: Callable = state["primary_cb"]
			if pcb.is_valid():
				pcb.call()
		)

	control_node.gui_input.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseButton:
			var mb: InputEventMouseButton = event
			if mb.button_index == MOUSE_BUTTON_RIGHT and mb.pressed:
				state["pressing_left"] = false
				if is_instance_valid(hold_timer):
					hold_timer.stop()
				var icb_r: Callable = state["inspect_cb"]
				if icb_r.is_valid():
					icb_r.call()
				control_node.accept_event()
				return
			if mb.button_index == MOUSE_BUTTON_LEFT:
				if mb.pressed:
					if mb.double_click:
						state["pressing_left"] = false
						state["suppress_release"] = true
						state["suppress_pressed"] = true
						if is_instance_valid(hold_timer):
							hold_timer.stop()
						var icb_d: Callable = state["inspect_cb"]
						if icb_d.is_valid():
							icb_d.call()
						control_node.accept_event()
						return
					state["pressing_left"] = true
					state["press_pos"] = mb.position
					state["long_press_fired"] = false
					state["suppress_release"] = false
					state["suppress_pressed"] = false
					if is_instance_valid(hold_timer):
						hold_timer.start()
				else:
					var was_pressing: bool = bool(state["pressing_left"])
					state["pressing_left"] = false
					if is_instance_valid(hold_timer):
						hold_timer.stop()
					if bool(state["long_press_fired"]) or bool(state["suppress_release"]):
						state["long_press_fired"] = false
						state["suppress_release"] = false
						control_node.accept_event()
						control_node.call_deferred("set_meta", "_inspect_clear_flag", true)
						return
					if was_pressing and not (control_node is BaseButton):
						var pcb_c: Callable = state["primary_cb"]
						if pcb_c.is_valid():
							pcb_c.call()
		elif event is InputEventMouseMotion and bool(state["pressing_left"]):
			var mm: InputEventMouseMotion = event
			if mm.position.distance_to(state["press_pos"] as Vector2) > 12.0:
				state["pressing_left"] = false
				if is_instance_valid(hold_timer):
					hold_timer.stop()
	)


func format_allowed_classes_korean(allowed: Array) -> String:
	if allowed.is_empty():
		return "전체 병과 장착 가능"
	var map_kr: Dictionary = {
		"ALL": "전체 병과",
		"WARRIOR": "전사",
		"KNIGHT": "기사",
		"TANK": "탱커/방패병",
		"ARCHER": "궁수",
		"RANGED": "원거리딜러",
		"MAGE": "마법사",
		"MAGIC": "마법계열",
		"HEALER": "힐러/의료",
		"PRIEST": "사제",
		"SUPPORT": "지원가",
		"ASSASSIN": "암살자",
		"SCOUT": "척후병",
		"ROGUE": "도적",
		"SPEAR": "창병",
		"LANCER": "창기병",
		"ENGINEER": "공병/포병",
	}
	var out: PackedStringArray = []
	for raw_c in allowed:
		var raw_s: String = str(raw_c).strip_edges()
		if raw_s.is_empty():
			continue
		var up: String = raw_s.to_upper()
		if up == "ALL":
			return "전체 병과 장착 가능"
		var mapped: String = str(map_kr.get(up, raw_s))
		if not out.has(mapped):
			out.append(mapped)
	return ", ".join(out) if not out.is_empty() else "전체 병과 장착 가능"


func format_equipment_compact_stats(tpl: Dictionary, upgrade_level: int = 0, max_items: int = 3) -> String:
	var bonuses: Dictionary = get_equipment_scaled_bonuses(tpl, upgrade_level) if upgrade_level > 0 else tpl.get("stat_bonuses", {})
	var labels: Dictionary = {
		"ad": "AD",
		"ap": "AP",
		"max_hp": "HP",
		"def": "DEF",
		"heal_power": "HEAL",
		"speed": "SPD",
		"crit_rate": "치명",
		"crit_dmg": "치피",
		"dmg_bonus": "피해",
		"armor_pen": "방관",
		"final_dmg_mult": "최종",
		"max_mana": "MP",
		"mana_regen": "MP재생",
	}
	var order: PackedStringArray = [
		"ad", "ap", "def", "max_hp", "heal_power", "speed",
		"crit_rate", "dmg_bonus", "armor_pen", "crit_dmg", "final_dmg_mult", "max_mana", "mana_regen"
	]
	var parts: PackedStringArray = []
	var eq_elem: String = DataManager.normalize_element_id(tpl.get("element", "NONE"), true) if DataManager != null else "NONE"
	if eq_elem != "NONE":
		parts.append(DataManager.get_element_badge_text(eq_elem))
	for k in order:
		var v: float = float(bonuses.get(k, 0.0))
		if absf(v) < 0.0001:
			continue
		if k in ["dmg_bonus", "crit_rate", "crit_dmg", "armor_pen", "final_dmg_mult"]:
			parts.append("%s %+.0f%%" % [labels.get(k, k), v * 100.0])
		else:
			parts.append("%s %+d" % [labels.get(k, k), roundi(v)])
		if parts.size() >= max_items:
			break
	if not str(tpl.get("passive_skill_id", "")).strip_edges().is_empty():
		parts.append("★패시브")
	return " · ".join(parts) if not parts.is_empty() else "특수 옵션"


## 영웅(보유 영웅 또는 술집 모집 후보) 공용 상세 정보 팝업 표시
func show_hero_detail_popup(hero_or_tpl: Dictionary, is_candidate: bool = false, cost: Dictionary = {}) -> void:
	if hero_or_tpl.is_empty():
		return
	var rarity: String = DataManager.normalize_rarity(hero_or_tpl.get("rarity", "N"))
	var r_col: Color = DataManager.get_rarity_color(rarity)
	var is_named: bool = bool(hero_or_tpl.get("is_named", false))
	var badge_txt: String = "★네임드·%s" % rarity if is_named else rarity
	var h_name: String = str(hero_or_tpl.get("name", "영웅"))
	var named_title: String = str(hero_or_tpl.get("named_title", ""))
	var title_str: String = "%s «%s»" % [h_name, named_title] if is_named and not named_title.is_empty() else h_name
	var elem_id: String = DataManager.normalize_element_id(hero_or_tpl.get("element", "NONE"), true)
	var elem_name: String = DataManager.get_element_name(elem_id)
	var race_data: Dictionary = get_hero_race_data(hero_or_tpl)
	var race_name: String = str(race_data.get("name", "인간"))
	var race_hex: String = get_hero_race_badge_color(hero_or_tpl).to_html(false)
	var t_info: Dictionary = get_hero_trait_summary(hero_or_tpl)
	var lv: int = int(hero_or_tpl.get("level", 1))
	var deploy_cost_v: int = DataManager.normalize_deploy_cost(hero_or_tpl.get("deploy_cost", null), rarity)
	var daily_upkeep_v: int = get_hero_daily_upkeep_gold(hero_or_tpl)
	var subtitle: String = "Lv.%d  |  코스트 %d  |  급여 %dG/일  |  [%s]  |  %s · %s - %s  |  속성: %s  |  배치: 오펜스 %s / 디펜스 %s" % [
		lv,
		deploy_cost_v,
		daily_upkeep_v,
		race_name,
		str(t_info["role_category"]),
		str(t_info["class_group"]),
		str(t_info["sub_class"]),
		elem_name,
		str(hero_or_tpl.get("offense_rank", "전열")),
		str(hero_or_tpl.get("defense_zone", "성벽밖")),
	]

	var max_hp: int = roundi(get_effective_stat(hero_or_tpl, "max_hp")) if not is_candidate else roundi(get_hero_base_with_temperament(hero_or_tpl, "max_hp"))
	var cur_hp: int = int(hero_or_tpl.get("hp", max_hp)) if not is_candidate else max_hp
	var max_mp: int = roundi(get_effective_stat(hero_or_tpl, "max_mana")) if not is_candidate else roundi(get_hero_base_with_temperament(hero_or_tpl, "max_mana"))
	var mp_reg: int = roundi(get_effective_stat(hero_or_tpl, "mana_regen")) if not is_candidate else roundi(get_hero_base_with_temperament(hero_or_tpl, "mana_regen"))
	var ad_v: int = roundi(get_effective_stat(hero_or_tpl, "ad")) if not is_candidate else roundi(get_hero_base_with_temperament(hero_or_tpl, "ad"))
	var ap_v: int = roundi(get_effective_stat(hero_or_tpl, "ap")) if not is_candidate else roundi(get_hero_base_with_temperament(hero_or_tpl, "ap"))
	var def_v: int = roundi(get_effective_stat(hero_or_tpl, "def")) if not is_candidate else roundi(get_hero_base_with_temperament(hero_or_tpl, "def"))
	var heal_v: int = roundi(get_effective_stat(hero_or_tpl, "heal_power")) if not is_candidate else roundi(get_hero_base_with_temperament(hero_or_tpl, "heal_power"))
	var spd_v: int = roundi(get_effective_stat(hero_or_tpl, "speed")) if not is_candidate else roundi(get_hero_base_with_temperament(hero_or_tpl, "speed"))
	var dmg_b: float = (get_effective_stat(hero_or_tpl, "dmg_bonus") if not is_candidate else get_hero_base_with_temperament(hero_or_tpl, "dmg_bonus")) * 100.0
	var crit_r: float = (get_effective_stat(hero_or_tpl, "crit_rate") if not is_candidate else get_hero_base_with_temperament(hero_or_tpl, "crit_rate")) * 100.0
	var crit_d: float = (get_effective_stat(hero_or_tpl, "crit_dmg") if not is_candidate else get_hero_base_with_temperament(hero_or_tpl, "crit_dmg")) * 100.0
	var pen_v: float = (get_effective_stat(hero_or_tpl, "armor_pen") if not is_candidate else get_hero_base_with_temperament(hero_or_tpl, "armor_pen")) * 100.0
	var final_m: float = get_effective_stat(hero_or_tpl, "final_dmg_mult") if not is_candidate else float(hero_or_tpl.get("final_dmg_mult", 1.0))
	var f_costs: Dictionary = DataManager.get_class_fatigue_costs(str(hero_or_tpl.get("job_class", "")))

	var lines: PackedStringArray = []
	lines.append("[b][color=#f6d87a]■ 전투 스탯 · 성장 잠재력[/color][/b]")
	if is_candidate:
		lines.append("• HP: %d  |  MP: %d (재생 +%d/턴)  |  AD %d · AP %d" % [max_hp, max_mp, mp_reg, ad_v, ap_v])
	else:
		lines.append("• HP: %d / %d  |  MP: %d (재생 +%d/턴)  |  AD %d · AP %d" % [cur_hp, max_hp, max_mp, mp_reg, ad_v, ap_v])
	lines.append("• DEF: %d  |  HEAL: %d  |  SPD: %d  |  피로 소모: 이동 +%d / 전투 +%d" % [
		def_v, heal_v, spd_v, int(f_costs.get("move", 4)), int(f_costs.get("battle", 10))
	])
	lines.append("• 피해증가 +%.0f%%  |  치명타 %.0f%% (×%.0f%%)  |  방관 %.0f%%  |  최종배율 ×%.2f" % [
		dmg_b, crit_r, crit_d, pen_v, final_m
	])
	lines.append("• 전투 적성: %s" % format_hero_aptitudes_summary(hero_or_tpl))
	var pot_desc: String = {
		"N": "기본 성장형 (패시브 + 액티브1 / 승급 시 잠재력 확장)",
		"R": "숙련 성장형 (패시브 + 액티브1 / 높은 기본 스탯)",
		"SR": "정예 성장형 (패시브 + 액티브1 + 액티브2 전수 슬롯 해금)",
		"SSR": "최상위 성장형 (패시브 + 액티브1·2 + 전용 궁극기 해금)",
	}.get(rarity, "표준 성장형")
	lines.append("• 등급 잠재력 [%s]: %s" % [rarity, pot_desc])
	var hero_tpl_id: String = str(hero_or_tpl.get("id", "")).strip_edges()
	var acc_pot_lv: int = int(hero_or_tpl.get("account_potential", 0))
	var acc_trait_id: String = str(hero_or_tpl.get("account_bonus_trait_id", "")).strip_edges()
	if acc_pot_lv <= 0 and AccountManager != null and not hero_tpl_id.is_empty():
		acc_pot_lv = AccountManager.get_hero_potential(hero_tpl_id)
		acc_trait_id = AccountManager.get_hero_bonus_trait_id(hero_tpl_id)
	if acc_pot_lv > 0:
		var pot_pct: int = roundi(float(acc_pot_lv) * AccountManager.POTENTIAL_STAT_BONUS_PER_LEVEL * 100.0) if AccountManager != null else acc_pot_lv * 3
		var pot_line: String = "• [color=#ffd56b]★ 계정 잠재력 Lv.%d / 5:[/color] 초기 스탯 +%d%%" % [acc_pot_lv, pot_pct]
		if not acc_trait_id.is_empty():
			var bt_info: Dictionary = get_temperament_info(acc_trait_id)
			pot_line += " · 개방 기질 [%s]" % str(bt_info.get("name", acc_trait_id))
		lines.append(pot_line)
	var obtain_guide: String = DataManager.format_obtain_types_korean(hero_or_tpl, true)
	if not obtain_guide.is_empty():
		lines.append("• [color=#9cd4ff]획득 경로:[/color] %s" % obtain_guide)
	if is_candidate and AccountManager != null and not hero_tpl_id.is_empty() and not AccountManager.is_hero_unlocked(hero_tpl_id):
		lines.append("• [color=#f6b26b]계정 보유 상태:[/color] 🔒 미보유 — %s" % obtain_guide)

	lines.append("")
	lines.append("[b][color=#%s]■ 종족 특성 · [%s][/color][/b]" % [race_hex, race_name])
	var r_desc: String = str(race_data.get("description", ""))
	if not r_desc.is_empty():
		lines.append("• %s" % r_desc)
	var r_cm: Dictionary = race_data.get("conditional_modifiers", {})
	var morale_state_tag: String = ""
	if int(r_cm.get("high_morale_threshold", 0)) > 0 and float(r_cm.get("high_morale_all_stats_pct", 0.0)) > 0.0:
		var m_th: int = int(r_cm.get("high_morale_threshold", 70))
		morale_state_tag = " [현재 사기 %d: %s]" % [citizen_morale, "발동 중!" if citizen_morale >= m_th else "미발동"]
	lines.append("• [color=#7ee0a8]▲ 장점:[/color] %s%s" % [str(race_data.get("pros_text", "없음")), morale_state_tag])
	lines.append("• [color=#f8968c]▼ 단점:[/color] %s" % str(race_data.get("cons_text", "없음")))

	lines.append("")
	lines.append("[b][color=#8ed6ff]■ 병과 · 세부직군 특성[/color][/b]")
	lines.append("• 병과 [%s - %s]: %s" % [str(t_info["class_group"]), str(t_info["class_trait_name"]), str(t_info["class_trait_desc"])])
	lines.append("• 직군 [%s - %s]: %s" % [str(t_info["sub_class"]), str(t_info["sub_trait_label"]), str(t_info["sub_trait_desc"])])

	lines.append("")
	lines.append("[b][color=#9ff0b8]■ 보유 스킬 · 패시브 전체 효과[/color][/b]")
	var rules: Dictionary = DataManager.get_skill_slot_rules(rarity, is_named)
	if bool(rules["passive"]):
		var pas_id_d: String = str(hero_or_tpl.get("passive_skill_id", "")).strip_edges()
		var pas_sk: Dictionary = DataManager.get_skill(pas_id_d) if not pas_id_d.is_empty() else {}
		if not pas_sk.is_empty():
			lines.append("• [b][패시브][/b] %s: %s" % [str(pas_sk.get("name", pas_id_d)), str(pas_sk.get("description", "-"))])
		else:
			lines.append("• [b][패시브][/b] %s: %s" % [str(hero_or_tpl.get("passive_name", "기본 소양")), str(hero_or_tpl.get("passive_desc", "-"))])
	else:
		lines.append("• [b][패시브][/b] [color=#9aa4b6]잠금 (R 전직 시 개방)[/color]")
	var skill_slots: Array[Array] = [
		["active1", "액티브 1", str(hero_or_tpl.get("skill_id", "")), str(hero_or_tpl.get("skill_description", ""))],
		["active2", "액티브 2", str(hero_or_tpl.get("skill2_id", "")), ""],
		["ultimate", "궁극기", str(hero_or_tpl.get("ultimate_id", "")), str(hero_or_tpl.get("ultimate_desc", ""))],
	]
	for ss in skill_slots:
		if not bool(rules.get(str(ss[0]), false)):
			continue
		var sk_id: String = str(ss[2])
		var sk: Dictionary = DataManager.get_skill(sk_id) if not sk_id.is_empty() else {}
		if not sk.is_empty():
			var eff_parts: PackedStringArray = []
			for eff in sk.get("effects", []):
				eff_parts.append("%s(×%.2f)" % [StatusEffectManager.get_effect_label(str(eff.get("effect_type", ""))), float(eff.get("multiplier", 1.0))])
			var mp_c: int = DataManager.get_skill_mana_cost(sk)
			var mp_s: String = "MP %d | " % mp_c if mp_c > 0 else ""
			lines.append("• [b][%s][/b] %s [%s | %sCD %d턴]: %s (%s)" % [
				str(ss[1]), str(sk.get("name", sk_id)), DataManager.get_skill_damage_type(sk),
				mp_s, int(sk.get("cooldown", 1)), str(sk.get("description", "")), ", ".join(eff_parts)
			])
		elif not str(ss[3]).is_empty():
			lines.append("• [b][%s][/b] %s" % [str(ss[1]), str(ss[3])])
		else:
			lines.append("• [b][%s][/b] 미장착 (훈련시설 전수 가능)" % str(ss[1]))

	if not is_candidate:
		var eq_ps: Array[Dictionary] = get_hero_equipment_passives(hero_or_tpl)
		for ep in eq_ps:
			var sk_ep: Dictionary = ep["skill"]
			var ep_tag: String = "★전용 공명" if bool(ep.get("is_resonance", false)) else "장비 패시브"
			lines.append("• [color=#8ee8ff][%s · %s][/color] %s: %s" % [
				ep_tag, str(ep["equipment_name"]), str(sk_ep.get("name", "")), str(sk_ep.get("description", ""))
			])

	lines.append("")
	lines.append("[b][color=#ffd27d]■ 기질 · 보정 내역[/color][/b]")
	var grouped_t: Dictionary = get_hero_temperaments_by_category(hero_or_tpl)
	var gen_ids: Array[String] = grouped_t["general"]
	var vet_ids: Array[String] = grouped_t["veteran"]
	var neg_ids: Array[String] = grouped_t["negative"]
	lines.append("• 고유/일반 기질: %s" % _format_temperament_list_bbcode(gen_ids, "없음", hero_or_tpl))
	lines.append("• 경험·습관 기질 (%d/%d): %s" % [vet_ids.size(), MAX_VETERAN_TEMPERAMENTS, _format_temperament_list_bbcode(vet_ids, "아직 없음 (실전 습득)", hero_or_tpl)])
	lines.append("• 후유증/부정 기질: %s" % _format_temperament_list_bbcode(neg_ids, "없음", hero_or_tpl))
	lines.append("• 기질 종합 보정: %s" % format_temperament_summary_text(hero_or_tpl))
	if not is_candidate:
		var eq_elems: Array[String] = get_hero_equipped_elements(hero_or_tpl)
		if not eq_elems.is_empty():
			var eq_e_parts: PackedStringArray = []
			for ee in eq_elems:
				eq_e_parts.append(DataManager.get_element_badge_text(ee))
			lines.append("• [color=#9ee7ff]장착 장비 속성:[/color] %s (스킬/영웅 속성 일치 시 속성 공명 피해 보너스 발동)" % ", ".join(eq_e_parts))
		var vet_prog: Array[Dictionary] = get_veteran_temperament_progress(hero_or_tpl)
		var pend: PackedStringArray = []
		for vp in vet_prog:
			if not bool(vp.get("unlocked", false)):
				pend.append("%s(%s)" % [str(vp.get("name", "")), str(vp.get("progress_text", ""))])
		if not pend.is_empty():
			lines.append("• [color=#a8b8cc]미해금 경험 기질 진행도: %s[/color]" % " | ".join(pend))

	var sig_id: String = str(hero_or_tpl.get("signature_equip_id", ""))
	if not sig_id.is_empty():
		var sig_tpl: Dictionary = DataManager.get_equipment(sig_id)
		lines.append("")
		lines.append("[b][color=#ffe082]■ 전용 장비 공명[/color][/b]")
		lines.append("• 전용 장비: [%s] 장착 시 고유 공명 패시브 활성화" % str(sig_tpl.get("name", sig_id)))

	var lore_str: String = str(hero_or_tpl.get("lore", "")).strip_edges()
	if not lore_str.is_empty():
		lines.append("")
		lines.append("[i][color=#b8c2d6]\"%s\"[/color][/i]" % lore_str)

	if is_candidate and not cost.is_empty():
		var g_req: int = int(cost.get("gold", 0))
		var f_req: int = int(cost.get("food", 0))
		lines.append("")
		lines.append("[b][color=#f6d87a]■ 고용 비용[/color][/b]")
		lines.append("• 골드 %dG (보유 %dG)  |  식량 %d (보유 %d)" % [g_req, get_resource("gold"), f_req, get_resource("food")])

	show_detail_popup(title_str, subtitle, "\n".join(lines), r_col, badge_txt)


func _format_temperament_list_bbcode(temp_ids: Array[String], empty_text: String, hero_ctx: Dictionary = {}) -> String:
	if temp_ids.is_empty():
		return empty_text
	var parts: PackedStringArray = []
	for tid in temp_ids:
		var info: Dictionary = get_temperament_info(tid)
		if info.is_empty():
			continue
		var cat: String = str(info.get("category", ""))
		var star: String = "★" if cat == "POSITIVE" else ""
		var origin_tag: String = ""
		if not hero_ctx.is_empty():
			origin_tag = "[후천]" if is_hero_temperament_curable(hero_ctx, tid) else "[선천]"
		parts.append("%s%s%s(%s)" % [origin_tag, star, str(info.get("name", tid)), str(info.get("summary", ""))])
	return " / ".join(parts) if not parts.is_empty() else empty_text


## 장비(제작 카탈로그 / 보유 인벤토리 / 장착 슬롯) 공용 상세 정보 팝업 표시
func show_equipment_detail_popup(
	tpl: Dictionary,
	inst_id: int = -1,
	upgrade_level: int = 0,
	craft_cost: Dictionary = {},
	hero_context: Dictionary = {}
) -> void:
	if tpl.is_empty():
		return
	var rarity: String = DataManager.normalize_rarity(tpl.get("rarity", "N"))
	var r_col: Color = DataManager.get_rarity_color(rarity)
	var is_named_eq: bool = bool(tpl.get("is_named", false))
	var slot_lbl: String = DataManager.get_slot_label(str(tpl.get("slot_type", "WEAPON")))
	var eff_lv: int = get_equipment_upgrade_level(inst_id) if inst_id != -1 else clampi(upgrade_level, 0, MAX_EQUIP_UPGRADE_LEVEL)
	var lv_tag: String = " (+%d강)" % eff_lv if eff_lv > 0 else ""
	var eq_name: String = str(tpl.get("name", "장비"))
	var badge_txt: String = "★%s · %s" % [rarity, slot_lbl] if is_named_eq else "%s · %s" % [rarity, slot_lbl]

	var sub_parts: PackedStringArray = ["강화 +%d / +%d" % [eff_lv, MAX_EQUIP_UPGRADE_LEVEL]]
	var eq_elem_id: String = DataManager.normalize_element_id(tpl.get("element", "NONE"), true)
	if eq_elem_id != "NONE":
		sub_parts.append("속성: %s" % DataManager.get_element_badge_text(eq_elem_id))
	if inst_id != -1:
		var owner_uid: int = get_equipment_owner_uid(inst_id)
		if owner_uid != -1:
			var oh: Dictionary = get_hero_by_uid(owner_uid)
			sub_parts.append("장착 중: %s" % str(oh.get("name", "영웅")))
		else:
			sub_parts.append("인벤토리 보관 중")
	else:
		var req_res_id: String = DataManager.get_required_research_for_equip(str(tpl.get("id", "")))
		if not req_res_id.is_empty():
			var unlocked_r: bool = is_equipment_research_unlocked(str(tpl.get("id", "")))
			var req_res: Dictionary = DataManager.get_research(req_res_id)
			sub_parts.append("연구 %s (%s)" % ["해금 완료" if unlocked_r else "필요", str(req_res.get("name", req_res_id))])

	var stat_labels: Dictionary = {
		"max_hp": "최대 HP",
		"max_mana": "최대 MP",
		"mana_regen": "MP 재생",
		"ad": "물리 공격(AD)",
		"ap": "마법 공격(AP)",
		"def": "방어력(DEF)",
		"heal_power": "치유력(HEAL)",
		"speed": "속도(SPD)",
		"dmg_bonus": "피해 증가",
		"crit_rate": "치명타 확률",
		"crit_dmg": "치명타 피해",
		"armor_pen": "방어 관통",
		"final_dmg_mult": "최종 피해 배율",
	}
	var cur_bonuses: Dictionary = get_equipment_scaled_bonuses(tpl, eff_lv) if eff_lv > 0 else tpl.get("stat_bonuses", {})
	var can_next: bool = eff_lv < MAX_EQUIP_UPGRADE_LEVEL
	var next_bonuses: Dictionary = get_equipment_scaled_bonuses(tpl, eff_lv + 1) if can_next else {}

	var lines: PackedStringArray = []
	lines.append("[b][color=#f6d87a]■ 현재 스탯 및 다음 강화(+%d) 비교[/color][/b]" % mini(MAX_EQUIP_UPGRADE_LEVEL, eff_lv + 1))
	var any_stat: bool = false
	for k in DataManager.EQUIP_STAT_KEYS:
		var cv: float = float(cur_bonuses.get(k, 0.0))
		if absf(cv) < 0.0001:
			continue
		any_stat = true
		var is_pct: bool = k in ["dmg_bonus", "crit_rate", "crit_dmg", "armor_pen", "final_dmg_mult"]
		var cur_str: String = "%+.0f%%" % (cv * 100.0) if is_pct else "%+d" % roundi(cv)
		if can_next:
			var nv: float = float(next_bonuses.get(k, cv))
			var dv: float = nv - cv
			var next_str: String = "%+.0f%%" % (nv * 100.0) if is_pct else "%+d" % roundi(nv)
			var delta_str: String = "%+.0f%%" % (dv * 100.0) if is_pct else "%+d" % roundi(dv)
			lines.append("• %s: [b]%s[/b]  →  [color=#7ff2a4]%s (%s)[/color]" % [stat_labels.get(k, k), cur_str, next_str, delta_str])
		else:
			lines.append("• %s: [b]%s[/b]  [color=#ffd966](최대 제련)[/color]" % [stat_labels.get(k, k), cur_str])
	if not any_stat:
		lines.append("• 기본 스탯 보정 없음")

	# 부가 옵션 / 특수 패시브 / 전용 공명
	lines.append("")
	lines.append("[b][color=#8ed6ff]■ 부가 옵션 · 특수 패시브[/color][/b]")
	var has_special: bool = false
	if eq_elem_id != "NONE":
		has_special = true
		var eq_e_hex: String = DataManager.get_element_color(eq_elem_id).to_html(false)
		lines.append("• [color=#%s][장비 속성] %s[/color]: 무속성 영웅에게 속성을 부여하며, 동일 속성 스킬/영웅과 조합 시 속성 공명 피해 보너스(스킬 +10%%~+22%%, 평타 +8%%) 발동" % [
			eq_e_hex, DataManager.get_element_badge_text(eq_elem_id)
		])
	var passive_id: String = str(tpl.get("passive_skill_id", "")).strip_edges()
	if not passive_id.is_empty():
		var p_sk: Dictionary = DataManager.get_skill(passive_id)
		has_special = true
		if not p_sk.is_empty():
			lines.append("• [b][장비 패시브][/b] %s: %s" % [str(p_sk.get("name", passive_id)), str(p_sk.get("description", ""))])
		else:
			lines.append("• [b][장비 패시브][/b] %s" % passive_id)
	var excl_id: String = str(tpl.get("exclusive_hero_id", "")).strip_edges()
	var res_sk_id: String = str(tpl.get("resonance_skill_id", "")).strip_edges()
	if not excl_id.is_empty():
		has_special = true
		var eh: Dictionary = DataManager.get_hero_template(excl_id)
		var eh_name: String = str(eh.get("name", excl_id)) if not eh.is_empty() else excl_id
		var active_mark: String = " [color=#ffe066](공명 활성!)[/color]" if (not hero_context.is_empty() and is_signature_resonance_active(hero_context, tpl)) else ""
		lines.append("• [b][전용 영웅][/b] %s 전용 장비%s" % [eh_name, active_mark])
		if not res_sk_id.is_empty():
			var r_sk: Dictionary = DataManager.get_skill(res_sk_id)
			lines.append("• [color=#ffe066][전용 공명][/color] %s: %s" % [str(r_sk.get("name", res_sk_id)), str(r_sk.get("description", ""))])
	if not has_special:
		lines.append("• 추가 패시브 없음 (제련 시 단계당 기본 스탯 +15% 강화)")

	# 장착 가능 병과
	lines.append("")
	lines.append("[b][color=#9ff0b8]■ 장착 가능 병과[/color][/b]")
	lines.append("• 허용 병과: %s" % format_allowed_classes_korean(tpl.get("allowed_classes", [])))
	if is_named_eq:
		lines.append("• 희귀도 특성: 유일 네임드 장비 (분해 보호 · 중복 획득 불가)")

	# 제작 / 제련 / 분해 비용 안내
	if inst_id != -1:
		var up_chk: Dictionary = can_upgrade_equipment(inst_id)
		var dis_rew: Dictionary = get_equipment_disassemble_reward(tpl)
		lines.append("")
		lines.append("[b][color=#ffd27d]■ 제련 · 분해 정보[/color][/b]")
		if can_next:
			var ucost: Dictionary = get_equipment_upgrade_cost(inst_id)
			lines.append("• 다음 제련(+%d → +%d) 비용: 골드 %dG (보유 %dG) · 자재 %d (보유 %d) [%s]" % [
				eff_lv, eff_lv + 1,
				int(ucost.get("gold", 0)), get_resource("gold"),
				int(ucost.get("materials", 0)), get_resource("materials"),
				"가능" if bool(up_chk.get("ok", false)) else "자원 부족",
			])
		else:
			lines.append("• 최대 제련 단계(+%d)에 도달했습니다." % MAX_EQUIP_UPGRADE_LEVEL)
		lines.append("• 분해 시 환급: 자재 +%d, 골드 +%dG" % [int(dis_rew["materials"]), int(dis_rew["gold"])])
	elif not craft_cost.is_empty():
		lines.append("")
		lines.append("[b][color=#ffd27d]■ 대장간 제작 비용[/color][/b]")
		var c_parts: PackedStringArray = []
		var c_names := {"gold": "골드", "materials": "자재", "wood": "목재", "stone": "석재", "food": "식량"}
		for ck in craft_cost:
			var rv: int = int(craft_cost[ck])
			if rv > 0:
				c_parts.append("%s %d (보유 %d)" % [str(c_names.get(str(ck), str(ck))), rv, get_resource(str(ck))])
		lines.append("• " + "  |  ".join(c_parts))

	var desc_str: String = str(tpl.get("description", "")).strip_edges()
	if not desc_str.is_empty():
		lines.append("")
		lines.append("[i][color=#b8c2d6]\"%s\"[/color][/i]" % desc_str)

	show_detail_popup(eq_name + lv_tag, "  |  ".join(sub_parts), "\n".join(lines), r_col, badge_txt)


## 커스텀 타워 상세 정보 팝업 표시
func show_tower_detail_popup(t_tpl: Dictionary) -> void:
	if t_tpl.is_empty():
		return
	var tid: String = str(t_tpl.get("id", ""))
	var elem_id: String = str(t_tpl.get("element", "FIRE"))
	var elem_col: Color = DataManager.get_element_color(elem_id)
	var elem_name: String = DataManager.get_element_name(elem_id)
	var cost: Dictionary = t_tpl.get("build_cost", {"materials": 20, "gold": 30})
	var req_res_id: String = DataManager.get_required_research_for_tower(tid)
	var req_res: Dictionary = DataManager.get_research(req_res_id) if not req_res_id.is_empty() else {}
	var unlocked: bool = is_tower_unlocked(tid)
	var owned: bool = has_owned_tower(tid)

	var lines: PackedStringArray = [
		"[b][color=#f6d87a]■ 포탑 전투 제원[/color][/b]",
		"• 속성: %s  |  공격 주기: %.2f초  |  사격 범위: %s" % [elem_name, float(t_tpl.get("attack_interval", 1.5)), DataManager.format_target_scope_korean(str(t_tpl.get("target_scope", "SINGLE_FRONT")))],
		"• 기본 화력(ATK): %d  |  지원 치유/보호막/성벽수리: %d / %d / %d" % [
			int(t_tpl.get("atk", 0)),
			int(t_tpl.get("support_heal", 0)),
			int(t_tpl.get("support_shield", 0)),
			int(t_tpl.get("wall_repair", 0)),
		],
		"",
		"[b][color=#8ed6ff]■ 제작 · 해금 조건[/color][/b]",
		"• 상태: %s" % ("보유 중 (성벽 탭에서 장착 가능)" if owned else ("제작 가능" if unlocked else "미해금 (연구소: %s 필요)" % str(req_res.get("name", req_res_id)))),
		"• 제작 비용: 자재 %d (보유 %d)  |  골드 %dG (보유 %dG)" % [
			int(cost.get("materials", 0)), get_resource("materials"),
			int(cost.get("gold", 0)), get_resource("gold"),
		],
	]
	var desc_str: String = str(t_tpl.get("description", "")).strip_edges()
	if not desc_str.is_empty():
		lines.append("")
		lines.append("[i][color=#b8c2d6]\"%s\"[/color][/i]" % desc_str)

	show_detail_popup(
		str(t_tpl.get("name", tid)),
		"성벽 커스텀 포탑  |  %s 속성" % elem_name,
		"\n".join(lines),
		elem_col,
		"커스텀 포탑"
	)


## 소비 아이템 상세 정보 팝업 표시 (보급 상점 / 던전 가방 공용)
func show_item_detail_popup(
	it: Dictionary,
	owned_count: int = -1,
	buy_cost: Dictionary = {},
	scope_label: String = ""
) -> void:
	if it.is_empty():
		return
	var iid: String = str(it.get("id", ""))
	var r: String = DataManager.normalize_rarity(it.get("rarity", "N"))
	var r_col: Color = DataManager.get_rarity_color(r)
	var owned: int = owned_count if owned_count >= 0 else get_item_count(iid)
	var itype: String = str(it.get("item_type", "HEAL_HP"))
	var pwr: float = float(it.get("power", 0.0))
	var scope_txt: String = scope_label
	if scope_txt.is_empty():
		var is_def_only: bool = (itype in ["REPAIR_WALL", "OVERDRIVE_TOWERS"])
		var u_combat: bool = bool(it.get("usable_in_combat", true))
		var u_dungeon: bool = bool(it.get("usable_in_dungeon", false))
		var u_defense: bool = is_def_only or (u_combat and not (itype in ["REVIVE_ALLY", "RECOVER_FATIGUE"]))
		if is_def_only:
			scope_txt = "디펜스 전용"
		elif u_defense and u_dungeon:
			scope_txt = "오펜스·던전·디펜스 공용"
		elif u_defense:
			scope_txt = "오펜스·디펜스 공용"
		elif u_combat and u_dungeon:
			scope_txt = "오펜스·던전 전용"
		elif u_dungeon:
			scope_txt = "던전 전용"
		else:
			scope_txt = "오펜스 전용"
	var type_kr: Dictionary = {
		"HEAL_HP": "단일 체력 회복",
		"HEAL_ALL_HP": "아군 전체 체력 회복",
		"RESTORE_MANA": "단일 마나 회복",
		"RESTORE_ALL_MANA": "아군 전체 마나 회복",
		"RESTORE_HP_MANA": "체력·마나 동시 회복",
		"RECOVER_FATIGUE": "파티 피로도 회복",
		"REVIVE_ALLY": "전투불능 아군 부활",
		"DAMAGE_ALL_ENEMIES": "적 전체 피해 투척",
		"BUFF_ALL_ATK": "아군 전체 공격력 강화",
		"REPAIR_WALL": "성벽 내구도 긴급 수리",
		"OVERDRIVE_TOWERS": "성벽 포탑 과부하 가속",
		"PLACE_SAFE_ZONE": "던전 영구 안전지대(결계) 설치",
	}
	var lines: PackedStringArray = [
		"[b][color=#f6d87a]■ 아이템 효과 · 제원[/color][/b]",
		"• 효과 유형: %s  |  효과 위력: %s" % [str(type_kr.get(itype, itype)), str(roundi(pwr)) if pwr >= 1.0 else "%.2f" % pwr],
		"• 사용 가능 범위: %s" % scope_txt,
		"• 현재 보유 수량: %d개" % owned,
	]
	if not buy_cost.is_empty():
		var c_parts: PackedStringArray = []
		var c_names := {"gold": "골드", "materials": "자재", "wood": "목재", "stone": "석재", "food": "식량"}
		for ck in buy_cost:
			var rv: int = int(buy_cost[ck])
			if rv > 0:
				c_parts.append("%s %d (보유 %d)" % [str(c_names.get(str(ck), str(ck))), rv, get_resource(str(ck))])
		if not c_parts.is_empty():
			lines.append("")
			lines.append("[b][color=#ffd27d]■ 구매 비용[/color][/b]")
			lines.append("• " + "  |  ".join(c_parts))
	var desc_str: String = str(it.get("description", "")).strip_edges()
	if not desc_str.is_empty():
		lines.append("")
		lines.append("[b][color=#8ed6ff]■ 상세 설명[/color][/b]")
		lines.append(desc_str)
	show_detail_popup(str(it.get("name", iid)), "등급: %s  |  %s  |  보유 %d개" % [r, scope_txt, owned], "\n".join(lines), r_col, r)


## 방문 행상인 거래 상품 상세 팝업 표시
func show_merchant_offer_detail_popup(offer: Dictionary) -> void:
	if offer.is_empty():
		return
	var title: String = str(offer.get("title", "행상인 거래 품목"))
	var stock: int = int(offer.get("stock", 0))
	var cost: Dictionary = offer.get("cost", {})
	var reward: Dictionary = offer.get("reward", {})
	var c_names := {"gold": "골드", "materials": "자재", "wood": "목재", "stone": "석재", "food": "일반 식량", "fine_food": "고급 식량"}
	var c_parts: PackedStringArray = []
	for ck in cost:
		var rv: int = int(cost[ck])
		if rv > 0:
			c_parts.append("%s %d (보유 %d)" % [str(c_names.get(str(ck), str(ck))), rv, get_resource(str(ck))])
	var r_parts: PackedStringArray = []
	var granted_item_desc: String = ""
	for rk in reward:
		if str(rk) == "grant_item_id":
			var iid: String = str(reward[rk])
			var it_tpl: Dictionary = DataManager.get_item(iid)
			r_parts.append("아이템 [%s] x1" % str(it_tpl.get("name", iid)))
			granted_item_desc = str(it_tpl.get("description", ""))
		else:
			r_parts.append("%s +%d" % [str(c_names.get(str(rk), str(rk))), int(reward[rk])])
	var lines: PackedStringArray = [
		"[b][color=#f6d87a]■ 거래 조건 · 남은 재고[/color][/b]",
		"• 남은 재고: %d회  |  거래 가능 여부: %s" % [stock, "가능" if (stock > 0 and can_afford(cost)) else ("품절" if stock <= 0 else "자원 부족")],
		"• 지불 비용: %s" % (" · ".join(c_parts) if not c_parts.is_empty() else "무료"),
		"• 획득 보상: %s" % (" · ".join(r_parts) if not r_parts.is_empty() else "-"),
		"",
		"[b][color=#8ed6ff]■ 상품 안내[/color][/b]",
		str(offer.get("desc", "방문 행상인의 한정 거래 상품입니다.")),
	]
	if not granted_item_desc.is_empty():
		lines.append("")
		lines.append("[b][color=#9ff0b8]■ 포함 아이템 효과[/color][/b]")
		lines.append(granted_item_desc)
	show_detail_popup(title, "방문 행상인 한정 거래  |  재고 %d" % stock, "\n".join(lines), Color(0.95, 0.78, 0.34, 1.0), "행상인")


## 스킬 상세 정보 팝업 표시 (훈련시설 스승 전수 / 영웅 스킬 공용)
func show_skill_detail_popup(
	sk: Dictionary,
	extra_subtitle: String = "",
	extra_lines: PackedStringArray = []
) -> void:
	if sk.is_empty():
		return
	var sid: String = str(sk.get("id", ""))
	var d_type: String = DataManager.get_skill_damage_type(sk)
	var m_cost: int = DataManager.get_skill_mana_cost(sk)
	var cd: float = float(sk.get("cooldown", 1.0))
	var effects: Array = sk.get("effects", [])
	var primary_eff: Dictionary = effects[0] if (not effects.is_empty() and typeof(effects[0]) == TYPE_DICTIONARY) else {}
	var mult: float = float(primary_eff.get("multiplier", sk.get("multiplier", 1.0)))
	var primary_type: String = str(primary_eff.get("effect_type", sk.get("skill_type", "DAMAGE")))
	var primary_scope: String = str(primary_eff.get("target_scope", sk.get("target_scope", "SINGLE_FRONT")))
	var is_passive_sk: bool = bool(sk.get("is_passive", false)) or sid.begins_with("skill_passive_")
	var elem_id: String = DataManager.normalize_element_id(sk.get("element", "NONE"), true)
	var has_elem: bool = (elem_id != "NONE")
	var elem_col: Color = DataManager.get_element_color(elem_id) if has_elem else Color(0.86, 0.74, 0.38, 1.0)
	var elem_badge: String = DataManager.get_element_badge_text(elem_id) if has_elem else "◇ 무속성 (장비·영웅 속성 추종)"
	var sub_parts: PackedStringArray = ["패시브 스킬" if is_passive_sk else ("%s 스킬" % d_type)]
	if has_elem:
		sub_parts.append("속성: %s" % elem_badge)
	if not is_passive_sk:
		sub_parts.append("MP %d" % m_cost)
		sub_parts.append("쿨다운 %.0f턴" % cd)
	if not extra_subtitle.is_empty():
		sub_parts.append(extra_subtitle)
	var lines: PackedStringArray = [
		"[b][color=#f6d87a]■ 스킬 제원[/color][/b]",
		"• 주 효과: %s  |  속성: %s" % [StatusEffectManager.get_effect_label(primary_type) if primary_type != "DAMAGE" else "피해", elem_badge],
		"• 주 배율: ×%.2f  |  대상 범위: %s  |  소모 MP: %d  |  재사용: %.0f턴" % [
			mult,
			DataManager.format_target_scope_korean(primary_scope),
			m_cost,
			cd,
		],
	]
	if has_elem and not is_passive_sk:
		var e_hex: String = elem_col.to_html(false)
		lines.append("• [color=#%s]속성 공명 안내:[/color] 동일 속성 영웅 또는 장비와 사용 시 피해 +10%%, 영웅+장비+스킬 3중 일치 시 +22%% 적용" % e_hex)
	if effects.size() > 1:
		var eff_parts: PackedStringArray = []
		for raw_e in effects:
			if typeof(raw_e) != TYPE_DICTIONARY:
				continue
			var e: Dictionary = raw_e
			var et: String = str(e.get("effect_type", "DAMAGE"))
			var et_lbl: String = "피해" if et == "DAMAGE" else StatusEffectManager.get_effect_label(et)
			var es: String = DataManager.format_target_scope_korean(str(e.get("target_scope", "SINGLE_FRONT")))
			var em: float = float(e.get("multiplier", 1.0))
			var ed: int = int(e.get("duration", 0))
			var dur_tag: String = " (%d턴)" % ed if ed > 0 else ""
			eff_parts.append("  - %s ×%.2f [%s]%s" % [et_lbl, em, es, dur_tag])
		if not eff_parts.is_empty():
			lines.append("• 세부 효과 구성:")
			for ep in eff_parts:
				lines.append(ep)
	lines.append("")
	lines.append("[b][color=#8ed6ff]■ 상세 효과[/color][/b]")
	lines.append(str(sk.get("description", "스킬 설명이 없습니다.")))
	if not extra_lines.is_empty():
		lines.append("")
		lines.append("[b][color=#9ff0b8]■ 전수 · 요구 적성 정보[/color][/b]")
		for el in extra_lines:
			lines.append(el)
	show_detail_popup(str(sk.get("name", sid)), "  |  ".join(sub_parts), "\n".join(lines), elem_col, d_type)


## 외곽 던전 상세 정보 팝업 표시
func show_dungeon_detail_popup(d_tpl: Dictionary, is_unlocked: bool = true) -> void:
	if d_tpl.is_empty():
		return
	var d_name: String = str(d_tpl.get("name", d_tpl.get("id", "외곽 던전")))
	var min_s: int = int(d_tpl.get("min_stage", 1))
	var d_bonus: float = float(d_tpl.get("difficulty_bonus", 0.0))
	var eff_m: float = get_effective_difficulty_mult(d_bonus)
	var cal_m: float = get_calendar_difficulty_mult(d_bonus)
	var gw: int = int(d_tpl.get("grid_width", 19))
	var gh: int = int(d_tpl.get("grid_height", 13))
	var drops: Array = d_tpl.get("drop_equipment_ids", [])
	var drop_names: PackedStringArray = []
	for eid in drops:
		var eq_tpl: Dictionary = DataManager.get_equipment(str(eid))
		if not eq_tpl.is_empty():
			var r_str: String = DataManager.normalize_rarity(eq_tpl.get("rarity", "N"))
			drop_names.append("[%s] %s" % [r_str, str(eq_tpl.get("name", eid))])
	var lines: PackedStringArray = [
		"[b][color=#f6d87a]■ 던전 제원 · 난이도[/color][/b]",
		"• 해금 조건: %d단계 이상 (%s)" % [min_s, "✔ 출정 가능" if is_unlocked else "🔒 미해금 (현재 %d단계)" % TimeManager.get_event_stage()],
		"• 맵 규모: %d × %d 외곽 격자  |  던전 난이도 보너스: +%d%%" % [gw, gh, roundi(d_bonus * 100.0)],
		"• 실효 적 전투력 배율: ×%.2f  |  클리어 보상 배율: ×%.2f" % [eff_m, maxf(1.0, cal_m)],
		"",
		"[b][color=#8ed6ff]■ 지역 특징[/color][/b]",
		str(d_tpl.get("description", "")),
	]
	if not drop_names.is_empty():
		lines.append("")
		lines.append("[b][color=#9ff0b8]■ 주요 획득 가능 장비[/color][/b]")
		lines.append("• " + ", ".join(drop_names))
	var col: Color = Color(0.95, 0.72, 0.34, 1.0) if d_bonus >= 0.15 else Color(0.42, 0.78, 0.96, 1.0)
	show_detail_popup(d_name, "권장 Stage %d+  |  보상 ×%.2f" % [min_s, maxf(1.0, cal_m)], "\n".join(lines), col, "Stage %d+" % min_s)


## 영웅 종합 전투력 수치 계산 (여관 로스터 정렬용)
func compute_hero_combat_power(hero: Dictionary) -> int:
	if hero.is_empty():
		return 0
	var max_hp: float = get_effective_stat(hero, "max_hp")
	var ad: float = get_effective_stat(hero, "ad")
	var ap: float = get_effective_stat(hero, "ap")
	var def_v: float = get_effective_stat(hero, "def")
	var heal_v: float = get_effective_stat(hero, "heal_power")
	var spd: float = get_effective_stat(hero, "speed")
	return roundi(max_hp * 0.25 + maxf(ad, ap) * 2.5 + def_v * 1.8 + heal_v * 1.5 + spd * 2.0)


## 장비 종합 스탯 점수 계산 (대장간 정렬용)
func compute_equipment_power_score(eq: Dictionary, upgrade_level: int = 0) -> int:
	if eq.is_empty():
		return 0
	var up_mult: float = 1.0 + float(clampi(upgrade_level, 0, MAX_EQUIP_UPGRADE_LEVEL)) * EQUIP_UPGRADE_MULT_PER_LEVEL
	var sb: Dictionary = eq.get("stat_bonuses", {}) if typeof(eq.get("stat_bonuses", {})) == TYPE_DICTIONARY else {}
	var score: float = 0.0
	score += float(sb.get("max_hp", eq.get("max_hp_bonus", 0))) * 0.3
	score += float(sb.get("ad", sb.get("atk", eq.get("ad_bonus", eq.get("atk_bonus", 0))))) * 2.6
	score += float(sb.get("ap", eq.get("ap_bonus", 0))) * 2.6
	score += float(sb.get("def", eq.get("def_bonus", 0))) * 2.0
	score += float(sb.get("heal_power", eq.get("heal_bonus", 0))) * 1.8
	score += float(sb.get("speed", eq.get("speed_bonus", 0))) * 2.4
	score += float(sb.get("crit_rate", eq.get("crit_rate_bonus", 0.0))) * 180.0
	score += float(sb.get("dmg_bonus", eq.get("dmg_bonus", 0.0))) * 160.0
	return roundi(score * up_mult)


## 현재 단계에서 해금된 외곽(FIELD_GRID) 던전 목록 반환
func get_unlocked_field_dungeons() -> Array[Dictionary]:
	var all_list: Array[Dictionary] = DataManager.get_dungeons_by_type("FIELD_GRID")
	var cur_stage: int = TimeManager.get_event_stage() if TimeManager != null else 1
	var unlocked: Array[Dictionary] = []
	for d in all_list:
		var min_s: int = int(d.get("min_stage", 1))
		var max_s: int = int(d.get("max_stage", 99))
		if cur_stage >= min_s and cur_stage <= max_s:
			unlocked.append(d)
	if unlocked.is_empty() and not all_list.is_empty():
		unlocked.append(all_list[0])
	return unlocked


# --- 자원 관리 ---
func get_resource(resource_key: String) -> int:
	return resources.get(resource_key, 0)


func add_resource(resource_key: String, amount: int) -> void:
	if amount == 0:
		return
	var current: int = resources.get(resource_key, 0)
	resources[resource_key] = max(0, current + amount)
	resources_changed.emit(resources.duplicate())


func can_afford(costs: Dictionary) -> bool:
	for key in costs:
		if get_resource(key) < costs[key]:
			return false
	return true


func spend_resources(costs: Dictionary) -> bool:
	if not can_afford(costs):
		return false
	for key in costs:
		resources[key] = get_resource(key) - costs[key]
	resources_changed.emit(resources.duplicate())
	return true


func add_morale(amount: int) -> void:
	if amount == 0:
		return
	citizen_morale = clampi(citizen_morale + amount, 0, MAX_MORALE)
	_evaluate_morale_territory_debuff()
	morale_changed.emit(citizen_morale)


## 자원, 사기("morale"), 성벽("wall_hp"), 반란위험("unrest") 증감 딕셔너리를 한 번에 적용합니다.
func apply_deltas(deltas: Dictionary) -> void:
	var res_changed: bool = false
	for key in deltas:
		var amount: int = int(deltas[key])
		if amount == 0:
			continue
		if key == "morale":
			add_morale(amount)
		elif key == "wall_hp":
			if amount > 0:
				repair_wall(amount)
			else:
				damage_wall(-amount)
		elif key == "unrest":
			add_rebellion_risk(amount)
		else:
			var current: int = resources.get(key, 0)
			resources[key] = max(0, current + amount)
			res_changed = true
	if res_changed:
		resources_changed.emit(resources.duplicate())


# --- 성벽 관리 ---
func damage_wall(amount: int) -> void:
	if amount <= 0 or wall_hp <= 0:
		return
	wall_hp = max(0, wall_hp - amount)
	wall_hp_changed.emit(wall_hp, wall_max_hp)
	if wall_hp == 0:
		wall_destroyed.emit()


func repair_wall(amount: int) -> void:
	if amount <= 0 or wall_hp >= wall_max_hp:
		return
	wall_hp = min(wall_max_hp, wall_hp + amount)
	wall_hp_changed.emit(wall_hp, wall_max_hp)


func upgrade_wall_max_hp(hp_gain: int = 30) -> void:
	if hp_gain <= 0:
		return
	wall_level += 1
	wall_max_hp += hp_gain
	wall_hp = min(wall_max_hp, wall_hp + hp_gain)
	wall_hp_changed.emit(wall_hp, wall_max_hp)
	facilities_changed.emit()


func upgrade_farm() -> void:
	if farm_level >= MAX_FACILITY_LEVEL:
		return
	farm_level += 1
	facilities_changed.emit()


func upgrade_lumber_mill() -> void:
	if lumber_mill_level >= MAX_FACILITY_LEVEL:
		return
	lumber_mill_level += 1
	facilities_changed.emit()


func upgrade_housing(pop_cap_gain: int = 6) -> void:
	housing_level += 1
	if pop_cap_gain == 6:
		sync_max_population()
	else:
		max_population += maxi(1, pop_cap_gain)
	facilities_changed.emit()


func get_max_population_for_level(lv: int = housing_level) -> int:
	return 8 + maxi(1, lv) * 6


func sync_max_population() -> void:
	max_population = get_max_population_for_level(housing_level)


func get_overcrowding_count() -> int:
	return maxi(0, population - max_population)


func get_housing_upgrade_cost() -> Dictionary:
	var lv: int = maxi(1, housing_level)
	return {
		"wood": 22 * lv,
		"stone": 18 * lv,
		"gold": 20 * lv,
	}


func try_upgrade_housing() -> Dictionary:
	var cost: Dictionary = get_housing_upgrade_cost()
	if not spend_resources(cost):
		return {"ok": false, "reason": "목재/석재/골드가 부족합니다.", "cost": cost}
	upgrade_housing(6)
	return {
		"ok": true,
		"level": housing_level,
		"max_population": max_population,
		"cost": cost,
	}


func normalize_pop_jobs() -> void:
	var keys: PackedStringArray = ["farmers", "gatherers", "artisans", "guards"]
	var total: int = 0
	for k in keys:
		var v: int = maxi(0, int(pop_jobs.get(k, 0)))
		pop_jobs[k] = v
		total += v
	if total > population:
		var excess: int = total - maxi(0, population)
		var trim_order: PackedStringArray = ["guards", "artisans", "gatherers", "farmers"]
		for k in trim_order:
			if excess <= 0:
				break
			var cur: int = int(pop_jobs.get(k, 0))
			var cut: int = mini(cur, excess)
			pop_jobs[k] = cur - cut
			excess -= cut


func get_total_assigned_workers() -> int:
	return (
		maxi(0, int(pop_jobs.get("farmers", 0)))
		+ maxi(0, int(pop_jobs.get("gatherers", 0)))
		+ maxi(0, int(pop_jobs.get("artisans", 0)))
		+ maxi(0, int(pop_jobs.get("guards", 0)))
	)


func get_idle_population() -> int:
	normalize_pop_jobs()
	return maxi(0, population - get_total_assigned_workers())


func adjust_pop_job(job_key: String, delta: int) -> bool:
	if not (job_key in ["farmers", "gatherers", "artisans", "guards"]) or delta == 0:
		return false
	normalize_pop_jobs()
	var cur: int = int(pop_jobs.get(job_key, 0))
	var next_val: int = cur + delta
	if next_val < 0:
		return false
	if delta > 0 and get_idle_population() < delta:
		return false
	pop_jobs[job_key] = next_val
	complete_beginner_goal("goal_workforce")
	facilities_changed.emit()
	return true


func is_directive_locked() -> bool:
	return forced_directive_days > 0 and not forced_directive_key.is_empty()


func is_tax_locked() -> bool:
	return forced_tax_days > 0 and not forced_tax_key.is_empty()


func is_ration_locked() -> bool:
	return forced_ration_days > 0 and not forced_ration_key.is_empty()


func has_forced_town_lockdown() -> bool:
	return forced_schedule_mode == "TOWN_LOCKDOWN"


func set_work_directive(directive: String) -> void:
	var clean: String = directive.strip_edges().to_upper()
	if not (clean in ["NORMAL", "OVERTIME", "REST"]):
		clean = "NORMAL"
	if is_directive_locked() and clean != forced_directive_key:
		return
	if work_directive == clean:
		return
	work_directive = clean
	facilities_changed.emit()


func set_tax_policy(policy: String) -> void:
	var clean: String = policy.strip_edges().to_upper()
	if not (clean in ["LOW", "NORMAL", "HIGH"]):
		clean = "NORMAL"
	if is_tax_locked() and clean != forced_tax_key:
		return
	if tax_policy == clean:
		return
	tax_policy = clean
	facilities_changed.emit()


func set_ration_policy(policy: String) -> void:
	var clean: String = policy.strip_edges().to_upper()
	if not (clean in ["SPARSE", "NORMAL", "GENEROUS"]):
		clean = "NORMAL"
	if is_ration_locked() and clean != forced_ration_key:
		return
	if ration_policy == clean:
		return
	ration_policy = clean
	facilities_changed.emit()


func add_population(delta: int, allow_over_cap: bool = true) -> int:
	if delta == 0:
		return population
	var next_pop: int = maxi(0, population + delta)
	if not allow_over_cap:
		next_pop = mini(next_pop, max_population)
	population = next_pop
	normalize_pop_jobs()
	facilities_changed.emit()
	return population


func maybe_roll_daily_refugee_arrival() -> int:
	if pending_refugees > 0:
		return pending_refugees
	if current_day < 2:
		return 0
	var days_since: int = current_day - last_refugee_arrival_day
	if days_since < 2:
		return 0
	if days_since >= 3 or randf() < 0.65:
		pending_refugees = randi_range(2, 4)
		last_refugee_arrival_day = current_day
		facilities_changed.emit()
		return pending_refugees
	return 0


func accept_pending_refugees() -> int:
	if pending_refugees <= 0:
		return 0
	var count: int = pending_refugees
	pending_refugees = 0
	add_population(count, true)
	return count


func reject_pending_refugees() -> int:
	if pending_refugees <= 0:
		return 0
	var count: int = pending_refugees
	pending_refugees = 0
	add_morale(-5)
	add_rebellion_risk(1)
	facilities_changed.emit()
	return count


func get_daily_max_town_ap() -> int:
	return MAX_TOWN_AP + (1 if is_unity_buff_active() else 0)


func get_work_directive_multiplier() -> float:
	match work_directive:
		"OVERTIME":
			return 1.30
		"REST":
			return 0.70
		_:
			return 1.0


func get_tax_policy_multiplier() -> float:
	match tax_policy:
		"LOW":
			return 0.70
		"HIGH":
			return 1.35
		_:
			return 1.0


func get_ration_food_per_pop() -> float:
	match ration_policy:
		"SPARSE":
			return 0.85
		"GENEROUS":
			return 1.65
		_:
			return 1.20


func activate_fine_food_expedition_buff() -> Dictionary:
	if daily_fine_food_expedition_buff:
		return {"ok": false, "reason": "오늘 이미 출정 전 특식 버프가 활성화되어 있습니다."}
	if not spend_resources({"fine_food": 1}):
		return {"ok": false, "reason": "고급 식량이 부족합니다. (필요: 1개)"}
	daily_fine_food_expedition_buff = true
	roster_changed.emit()
	facilities_changed.emit()
	return {"ok": true, "message": "★ 고급 식량 1개로 출정 특식 지급! 오늘 하루 전 영웅 전투 스탯 +8% · 던전 피로 -20%!"}


func get_hero_daily_upkeep_gold(hero: Dictionary) -> int:
	if hero.is_empty():
		return 0
	var r: String = DataManager.normalize_rarity(hero.get("rarity", "N"))
	var base_g: float = float(HERO_DAILY_UPKEEP_BY_RARITY.get(r, 1))
	if bool(hero.get("is_named", false)):
		base_g += float(HERO_NAMED_UPKEEP_BONUS)
	var tb: Dictionary = get_hero_temperament_bonuses(hero)
	var relic_disc: float = clampf(get_relic_bonus("hero_upkeep_discount_pct"), 0.0, 0.70)
	var mult: float = maxf(0.20, (1.0 + float(tb.get("upkeep_mult", 0.0))) * (1.0 - relic_disc))
	return maxi(1, roundi(base_g * mult))


func get_total_hero_daily_upkeep_gold() -> int:
	var total: int = 0
	for h in hero_roster:
		total += get_hero_daily_upkeep_gold(h)
	return total


func get_fine_food_feast_cost() -> int:
	if population <= 12:
		return 1
	if population <= 22:
		return 2
	return 3


func can_hold_fine_food_feast() -> Dictionary:
	var cost_qty: int = get_fine_food_feast_cost()
	if last_feast_day == current_day:
		return {"ok": false, "cost": cost_qty, "reason": "오늘 이미 고급 식량 특식 배급(연회)을 열었습니다."}
	if get_resource("fine_food") < cost_qty:
		return {"ok": false, "cost": cost_qty, "reason": "고급 식량이 부족합니다. (필요: %d개)" % cost_qty}
	return {"ok": true, "cost": cost_qty, "reason": ""}


func hold_fine_food_feast() -> Dictionary:
	var chk: Dictionary = can_hold_fine_food_feast()
	if not bool(chk.get("ok", false)):
		return chk
	var cost_qty: int = int(chk.get("cost", 1))
	if not spend_resources({"fine_food": cost_qty}):
		return {"ok": false, "cost": cost_qty, "reason": "고급 식량이 부족합니다."}
	last_feast_day = current_day
	add_morale(FINE_FOOD_FEAST_MORALE_GAIN)
	add_rebellion_risk_float(FINE_FOOD_FEAST_UNREST_DELTA)
	grant_territory_unity_buff("고급 식량 특식 연회", 2)
	facilities_changed.emit()
	return {
		"ok": true,
		"cost": cost_qty,
		"morale_gain": FINE_FOOD_FEAST_MORALE_GAIN,
		"unrest_delta": FINE_FOOD_FEAST_UNREST_DELTA,
		"message": "고급 식량 %d개로 특식 배급(연회)을 열어 시민 사기 +%d, 반란 위험도 %.1f 하락 · 2일간 영지 결속 발동!" % [
			cost_qty, FINE_FOOD_FEAST_MORALE_GAIN, FINE_FOOD_FEAST_UNREST_DELTA
		],
	}


func set_auto_substitute_fine_food(enabled: bool) -> void:
	auto_substitute_fine_food = enabled
	facilities_changed.emit()


func maybe_update_traveling_merchant_for_day() -> void:
	if merchant_last_rolled_day == current_day:
		return
	merchant_last_rolled_day = current_day
	if merchant_present:
		merchant_present = false
		merchant_offers.clear()
		next_merchant_day = current_day + randi_range(3, 4)
		facilities_changed.emit()
		return
	if current_day >= next_merchant_day:
		merchant_present = true
		_roll_traveling_merchant_offers()
		facilities_changed.emit()


func _roll_traveling_merchant_offers() -> void:
	merchant_offers.clear()
	var barter_wood: bool = (randi() % 2 == 0)
	merchant_offers.append({
		"id": "merch_fine_gold_1",
		"title": "엄선된 고급 식자재 (고급 식량 x1)",
		"desc": "훈제 사슴고기와 향신료 꾸러미입니다. 특식 연회나 비상 식량으로 활용하세요.",
		"cost": {"gold": 32},
		"reward": {"fine_food": 1},
		"stock": 2,
	})
	merchant_offers.append({
		"id": "merch_fine_gold_2",
		"title": "상단 특선 연회 세트 (고급 식량 x2)",
		"desc": "행상인이 아껴둔 최상급 식자재 2묶음을 할인 가격에 판매합니다.",
		"cost": {"gold": 58},
		"reward": {"fine_food": 2},
		"stock": 1,
	})
	if barter_wood:
		merchant_offers.append({
			"id": "merch_fine_barter_wood",
			"title": "목재 물물교환 (고급 식량 x1)",
			"desc": "수레 보수용 목재를 내어주고 귀한 고급 식자재와 교환합니다.",
			"cost": {"wood": 22},
			"reward": {"fine_food": 1},
			"stock": 2,
		})
	else:
		merchant_offers.append({
			"id": "merch_fine_barter_stone",
			"title": "석재 물물교환 (고급 식량 x1)",
			"desc": "가공 석재를 내어주고 귀한 고급 식자재와 교환합니다.",
			"cost": {"stone": 20},
			"reward": {"fine_food": 1},
			"stock": 2,
		})
	merchant_offers.append({
		"id": "merch_fine_barter_mat",
		"title": "자재 보급 교환 (고급 식량 x1 + 일반 식량 +6)",
		"desc": "여분 공방 자재를 건네고 고급 식량과 비상 건량을 함께 받습니다.",
		"cost": {"materials": 16},
		"reward": {"fine_food": 1, "food": 6},
		"stock": 1,
	})
	var rare_pool: Array[String] = ["item_party_elixir", "item_revive_elixir", "item_stamina_tonic", "item_holy_scroll", "item_ether_incense"]
	var valid_rare: Array[Dictionary] = []
	for rid in rare_pool:
		var it: Dictionary = DataManager.get_item(rid)
		if not it.is_empty():
			valid_rare.append(it)
	if not valid_rare.is_empty():
		var picked: Dictionary = valid_rare[randi() % valid_rare.size()]
		var iid: String = str(picked.get("id", ""))
		var iname: String = str(picked.get("name", iid))
		var irar: String = str(picked.get("rarity", "R"))
		var bc_raw: Variant = picked.get("buy_cost", {})
		var base_price: int = maxi(28, int((bc_raw as Dictionary).get("gold", 45)) if typeof(bc_raw) == TYPE_DICTIONARY else int(bc_raw))
		var disc_price: int = maxi(22, roundi(float(base_price) * 0.85))
		merchant_offers.append({
			"id": "merch_rare_item_" + iid,
			"title": "행상인 희귀품 [%s] %s x1" % [irar, iname],
			"desc": str(picked.get("description", "희귀 탐험 소모품입니다.")),
			"cost": {"gold": disc_price},
			"reward": {"grant_item_id": iid},
			"stock": 1,
		})
	# 중후반(15일차+) 골드 싱크 고급 상품 (영구 성벽 보강재 / 전술 교본 / SR 장비 보급 상자)
	if current_day >= 15:
		merchant_offers.append({
			"id": "merch_wall_reinforce",
			"title": "공성 보강 철재 꾸러미 (성벽 최대 내구도 +25)",
			"desc": "영구적으로 성벽 최대 내구도와 현재 내구도를 +25 보강합니다.",
			"cost": {"gold": 180},
			"reward": {"wall_max_hp": 25},
			"stock": 1,
		})
		merchant_offers.append({
			"id": "merch_tactical_manual",
			"title": "고대 전술 교본 (활성 파티 전원 EXP +220)",
			"desc": "현재 편성된 원정 파티 영웅 전원에게 즉시 경험치 +220을 부여합니다.",
			"cost": {"gold": 220},
			"reward": {"party_exp": 220},
			"stock": 1,
		})
		merchant_offers.append({
			"id": "merch_sr_equip_box",
			"title": "상단 특제 SR 무구 상자 (해금된 SR 장비 1종)",
			"desc": "현재 획득 가능한 SR 등급 장비 1종을 즉시 무기고에 지급합니다.",
			"cost": {"gold": 280},
			"reward": {"grant_sr_equip": 1},
			"stock": 1,
		})
		merchant_offers.append({
			"id": "merch_siege_blueprint",
			"title": "공성 포대 강화 설계도 (성벽 기본 포탑 피해 +2)",
			"desc": "성벽 기본 포탑의 공격력을 영구적으로 +2 강화하는 희귀 공성 설계도입니다.",
			"cost": {"gold": 240},
			"reward": {"wall_atk_bonus": 2},
			"stock": 1,
		})


func buy_merchant_offer(offer_index: int) -> Dictionary:
	if not merchant_present:
		return {"ok": false, "reason": "현재 마을에 방문한 행상인이 없습니다."}
	if offer_index < 0 or offer_index >= merchant_offers.size():
		return {"ok": false, "reason": "잘못된 거래 항목입니다."}
	var offer: Dictionary = merchant_offers[offer_index]
	var stock: int = int(offer.get("stock", 0))
	if stock <= 0:
		return {"ok": false, "reason": "이미 품절된 상품입니다."}
	var cost: Dictionary = offer.get("cost", {})
	if not spend_resources(cost):
		return {"ok": false, "reason": "교환에 필요한 자원/골드가 부족합니다."}
	offer["stock"] = stock - 1
	var reward: Dictionary = offer.get("reward", {})
	var res_deltas: Dictionary = {}
	var extra_notes: PackedStringArray = []
	for k in reward:
		if k == "grant_item_id":
			var iid: String = str(reward[k]).strip_edges()
			if not iid.is_empty():
				add_item(iid, 1)
				var tpl: Dictionary = DataManager.get_item(iid)
				extra_notes.append("인벤토리에 %s 추가" % str(tpl.get("name", iid)))
		elif k == "wall_max_hp":
			var whp_add: int = maxi(1, int(reward[k]))
			wall_max_hp += whp_add
			wall_hp = mini(wall_max_hp, wall_hp + whp_add)
			wall_hp_changed.emit(wall_hp, wall_max_hp)
			extra_notes.append("성벽 최대 내구도 +%d" % whp_add)
		elif k == "wall_atk_bonus":
			var watk_add: int = maxi(1, int(reward[k]))
			defense_wall_atk_bonus += watk_add
			towers_changed.emit()
			extra_notes.append("성벽 기본 포탑 피해 영구 +%d" % watk_add)
		elif k == "party_exp":
			var p_exp: int = maxi(1, int(reward[k]))
			var uids: Array[int] = []
			for h in get_active_party_heroes():
				var uid: int = int(h.get("uid", -1))
				if uid > 0:
					uids.append(uid)
			if not uids.is_empty():
				grant_party_exp(uids, p_exp)
			extra_notes.append("파티 전원 EXP +%d" % p_exp)
		elif k == "grant_sr_equip":
			var sr_pool: Array[Dictionary] = []
			for eq in DataManager.equipments:
				var eid: String = str(eq.get("id", ""))
				if DataManager.normalize_rarity(eq.get("rarity", "N")) == "SR" and can_obtain_equipment(eid):
					sr_pool.append(eq)
			if not sr_pool.is_empty():
				var picked_eq: Dictionary = sr_pool[randi() % sr_pool.size()]
				add_equipment_to_inventory(str(picked_eq.get("id", "")), true)
				extra_notes.append("장비 [SR] %s 획득" % str(picked_eq.get("name", "")))
			else:
				res_deltas["gold"] = int(res_deltas.get("gold", 0)) + 280
				extra_notes.append("획득 가능 SR 장비 없음 (280G 환급)")
		else:
			res_deltas[k] = int(reward[k])
	if not res_deltas.is_empty():
		apply_deltas(res_deltas)
	facilities_changed.emit()
	var msg: String = "행상인 거래 완료! [%s]" % str(offer.get("title", ""))
	if not extra_notes.is_empty():
		msg += " (%s)" % " · ".join(extra_notes)
	return {"ok": true, "message": msg}


func get_guard_tower_damage_mult() -> float:
	var eff_guards: int = maxi(0, prev_night_guards)
	var guard_bonus: float = minf(0.15, float(eff_guards) * 0.03)
	var res_b: Dictionary = calculate_reserve_party_benefits()
	var reserve_bonus: float = float(res_b.get("tower_bonus_pct", 0.0))
	return 1.0 + guard_bonus + reserve_bonus


func get_reserve_wall_damage_reduction_mult() -> float:
	var res_b: Dictionary = calculate_reserve_party_benefits()
	var dr: float = clampf(float(res_b.get("wall_dr_pct", 0.0)), 0.0, 0.38)
	return maxf(0.5, 1.0 - dr)


func get_season_production_multipliers() -> Dictionary:
	var s_idx: int = int(TimeManager.current_season) if TimeManager != null else 0
	var entry: Dictionary = SEASON_PRODUCTION_MULTIPLIERS.get(s_idx, {"food": 1.0, "materials": 1.0, "label": "봄 (파종기)"})
	return {
		"food": float(entry.get("food", 1.0)),
		"materials": float(entry.get("materials", 1.0)),
		"label": str(entry.get("label", "봄 (파종기)")),
	}


func calculate_daily_territory_summary() -> Dictionary:
	normalize_pop_jobs()
	var farmers: int = int(pop_jobs.get("farmers", 0))
	var gatherers: int = int(pop_jobs.get("gatherers", 0))
	var artisans: int = int(pop_jobs.get("artisans", 0))
	var guards: int = int(pop_jobs.get("guards", 0))
	var eff_prev_guards: int = maxi(0, prev_night_guards)
	var idle: int = get_idle_population()
	var work_mult: float = get_work_directive_multiplier()
	var tax_mult: float = get_tax_policy_multiplier()
	var ration_mult: float = get_ration_food_per_pop()
	var overcrowding: int = get_overcrowding_count()

	var res_pb: Dictionary = get_research_passive_bonuses()
	var farm_mult: float = 1.0 + float(maxi(0, farm_level - 1)) * 0.12 + float(res_pb.get("farm_yield_bonus", 0.0))
	var mill_mult: float = 1.0 + float(maxi(0, lumber_mill_level - 1)) * 0.12 + float(res_pb.get("mill_yield_bonus", 0.0))
	var artisan_mill_mult: float = 1.0 + float(maxi(0, lumber_mill_level - 1)) * 0.06 + float(res_pb.get("mill_yield_bonus", 0.0)) * 0.5
	var farm_flat_bonus: float = float(maxi(0, farm_level - 1) * 2)
	var mill_flat_bonus: float = float(maxi(0, lumber_mill_level - 1) * 1)
	var territory_mult: float = get_territory_production_multiplier()
	var tax_prod_mult: float = 0.90 if tax_policy == "HIGH" else 1.0
	var eff_prod_mult: float = work_mult * territory_mult * tax_prod_mult
	var season_mults: Dictionary = get_season_production_multipliers()
	var season_food_mult: float = float(season_mults.get("food", 1.0))
	var season_mat_mult: float = float(season_mults.get("materials", 1.0))
	var season_label: String = str(season_mults.get("label", "봄 (파종기)"))

	var food_prod: int = roundi((float(farmers) * 2.8 * farm_mult + farm_flat_bonus) * eff_prod_mult * season_food_mult)
	var wood_prod: int = roundi((float(gatherers) * 1.15 * mill_mult + mill_flat_bonus) * eff_prod_mult * season_mat_mult)
	var stone_prod: int = roundi((float(gatherers) * 0.95 * mill_mult + mill_flat_bonus) * eff_prod_mult * season_mat_mult)
	var mat_prod: int = roundi(float(artisans) * 1.4 * artisan_mill_mult * eff_prod_mult * season_mat_mult)
	var pop_gold: float = float(population) * 2.0
	var artisan_gold: float = float(artisans) * 5.0 * work_mult
	var idle_gold: float = float(idle) * 1.5
	var tax_gold: int = roundi((pop_gold + artisan_gold + idle_gold) * tax_mult)
	var hero_upkeep_gold: int = get_total_hero_daily_upkeep_gold()
	var food_upkeep: int = maxi(1, roundi(float(population) * ration_mult)) if population > 0 else 0

	var dir_morale: int = -6 if work_directive == "OVERTIME" else (5 if work_directive == "REST" else 0)
	var tax_morale: int = 3 if tax_policy == "LOW" else (-4 if tax_policy == "HIGH" else 0)
	var ration_morale: int = -3 if ration_policy == "SPARSE" else (3 if ration_policy == "GENEROUS" else 0)
	var overcrowd_morale: int = -overcrowding * 2
	var total_morale_delta: int = dir_morale + tax_morale + ration_morale + overcrowd_morale

	var dir_unrest: float = 1.5 if work_directive == "OVERTIME" else (-1.5 if work_directive == "REST" else 0.0)
	var tax_unrest: float = 1.2 if tax_policy == "HIGH" else 0.0
	var ration_unrest: float = 0.5 if ration_policy == "SPARSE" else 0.0
	var overcrowd_unrest: float = float(overcrowding) * 0.5
	var guard_unrest: float = -minf(1.4, float(guards) * 0.35)
	var total_unrest_delta: float = dir_unrest + tax_unrest + ration_unrest + overcrowd_unrest + guard_unrest

	return {
		"farmers": farmers,
		"gatherers": gatherers,
		"artisans": artisans,
		"guards": guards,
		"prev_night_guards": eff_prev_guards,
		"idle": idle,
		"population": population,
		"max_population": max_population,
		"overcrowding": overcrowding,
		"work_directive": work_directive,
		"work_mult": work_mult,
		"territory_mult": territory_mult,
		"tax_prod_mult": tax_prod_mult,
		"season_food_mult": season_food_mult,
		"season_mat_mult": season_mat_mult,
		"season_label": season_label,
		"tax_policy": tax_policy,
		"tax_mult": tax_mult,
		"ration_policy": ration_policy,
		"ration_mult": ration_mult,
		"food_prod": food_prod,
		"wood_prod": wood_prod,
		"stone_prod": stone_prod,
		"mat_prod": mat_prod,
		"farm_flat_bonus": int(farm_flat_bonus),
		"mill_flat_bonus": int(mill_flat_bonus),
		"pop_gold": roundi(pop_gold),
		"artisan_gold": roundi(artisan_gold),
		"idle_gold": roundi(idle_gold),
		"tax_gold": tax_gold,
		"hero_upkeep_gold": hero_upkeep_gold,
		"net_gold": tax_gold - hero_upkeep_gold,
		"food_upkeep": food_upkeep,
		"farm_mult": farm_mult,
		"mill_mult": mill_mult,
		"dir_morale": dir_morale,
		"tax_morale": tax_morale,
		"ration_morale": ration_morale,
		"overcrowd_morale": overcrowd_morale,
		"morale_delta": total_morale_delta,
		"dir_unrest": dir_unrest,
		"tax_unrest": tax_unrest,
		"ration_unrest": ration_unrest,
		"overcrowd_unrest": overcrowd_unrest,
		"guard_unrest": guard_unrest,
		"unrest_delta": total_unrest_delta,
		"guard_tower_bonus_pct": mini(15, eff_prev_guards * 3),
		"next_guard_tower_bonus_pct": mini(15, guards * 3),
	}


func get_rebellion_risk_display() -> float:
	return clampf(float(rebellion_risk) + rebellion_risk_accum, 0.0, 10.0)


func build_territory_detail_text() -> String:
	var s: Dictionary = calculate_daily_territory_summary()
	var farm_pct: int = roundi((float(s.get("farm_mult", 1.0)) - 1.0) * 100.0)
	var mill_pct: int = roundi((float(s.get("mill_mult", 1.0)) - 1.0) * 100.0)
	var net_food: int = int(s["food_prod"]) - int(s["food_upkeep"])
	var dir_kr := {"NORMAL": "표준 작업", "OVERTIME": "비상 연장 교대", "REST": "구호 및 휴식"}
	var tax_kr := {"LOW": "저세율", "NORMAL": "표준 세율", "HIGH": "중과세"}
	var rat_kr := {"SPARSE": "절식", "NORMAL": "표준 배급", "GENEROUS": "특식"}
	var debuff_txt: String = get_territory_debuff_summary()
	var lines: PackedStringArray = [
		"■ 영지 핵심 지표",
		"• 인구 / 주거: %d / %d명 (주거 Lv.%d · 초과 %d명 · 유휴 %d명)" % [
			int(s["population"]), int(s["max_population"]), housing_level, int(s["overcrowding"]), int(s["idle"])
		],
		"• 시민 사기: %d / %d (일일 변동 %+d)  |  반란 위험: %.1f / 10.0 (일일 %+.1f)" % [
			citizen_morale, MAX_MORALE, int(s["morale_delta"]), get_rebellion_risk_display(), float(s["unrest_delta"])
		],
		"• 영지 생산 배율: %.0f%%  |  작업 배율: %.0f%% (%s)" % [
			float(s.get("territory_mult", 1.0)) * 100.0,
			float(s["work_mult"]) * 100.0,
			str(dir_kr.get(str(s["work_directive"]), str(s["work_directive"]))),
		],
		"• 계절 보정 [%s]: 식량 ×%.0f%%  |  목재·석재·자재 ×%.0f%%" % [
			str(s.get("season_label", "봄 (파종기)")),
			float(s.get("season_food_mult", 1.0)) * 100.0,
			float(s.get("season_mat_mult", 1.0)) * 100.0,
		],
		"",
		"■ 시설 · 작업장 배치 및 예상 야간 정산",
		"• 농장 Lv.%d (기초 +%d · 효율 +%d%%) · 농민 %d명 → 일반 식량 +%d (배급 -%d / 순변동 %+d)" % [
			farm_level, int(s.get("farm_flat_bonus", 0)), farm_pct, int(s["farmers"]), int(s["food_prod"]), int(s["food_upkeep"]), net_food
		],
		"• 제재소 Lv.%d (기초 +%d · 효율 +%d%%) · 채집공 %d명 → 목재 +%d · 석재 +%d" % [
			lumber_mill_level, int(s.get("mill_flat_bonus", 0)), mill_pct, int(s["gatherers"]), int(s["wood_prod"]), int(s["stone_prod"])
		],
		"• 공방·시장 장인 %d명 → 자재 +%d · 상업세 +%dG  |  유휴 인두세 +%dG" % [
			int(s["artisans"]), int(s["mat_prod"]), int(s["artisan_gold"]), int(s["idle_gold"])
		],
		"• 총 세수 정산: +%dG (%s ×%.0f%%)  |  영웅 급여 -%dG (순수 %+dG)  |  배급 방침: %s (인당 %.2f%s)" % [
			int(s["tax_gold"]),
			str(tax_kr.get(str(s["tax_policy"]), str(s["tax_policy"]))),
			float(s["tax_mult"]) * 100.0,
			int(s.get("hero_upkeep_gold", 0)),
			int(s.get("net_gold", int(s["tax_gold"]))),
			str(rat_kr.get(str(s["ration_policy"]), str(s["ration_policy"]))),
			float(s["ration_mult"]),
			" · 반란 +0.5" if str(s["ration_policy"]) == "SPARSE" else "",
		],
		"• 성벽 치안대: 금일 적용 %d명(전날 야간 경계 → 포탑 +%d%%)  |  금일 배치 %d명(야간 억제 %.1f · 내일 포탑 +%d%%)" % [
			int(s.get("prev_night_guards", 0)), int(s["guard_tower_bonus_pct"]), int(s["guards"]), float(s["guard_unrest"]), int(s.get("next_guard_tower_bonus_pct", 0))
		],
		"• %s" % str(calculate_reserve_party_benefits().get("summary_text", "")),
		"",
		"■ 보유 자원 현황",
		"• 골드 %dG  |  일반 식량 %d  |  고급 식량 %d개  |  목재 %d  |  석재 %d  |  자재 %d" % [
			get_resource("gold"), get_resource("food"), get_resource("fine_food"),
			get_resource("wood"), get_resource("stone"), get_resource("materials"),
		],
	]
	if not debuff_txt.is_empty():
		lines.append("• 활성 페널티: %s" % debuff_txt)
	var unity_txt: String = get_unity_buff_summary()
	if not unity_txt.is_empty():
		lines.append("• 활성 결속: %s" % unity_txt)
	var forecast_txt: String = get_active_forecast_banner_text()
	if not forecast_txt.is_empty():
		lines.append("• 단기 예보: %s" % forecast_txt)
	return "\n".join(lines)


func add_rebellion_risk_float(delta: float) -> int:
	if is_zero_approx(delta):
		return 0
	rebellion_risk_accum += delta
	var int_delta: int = 0
	if rebellion_risk_accum >= 1.0:
		int_delta = int(floor(rebellion_risk_accum))
		rebellion_risk_accum -= float(int_delta)
	elif rebellion_risk_accum <= -1.0:
		int_delta = -int(floor(-rebellion_risk_accum))
		rebellion_risk_accum -= float(int_delta)
	if int_delta != 0:
		add_rebellion_risk(int_delta)
	if rebellion_risk <= 0 and rebellion_risk_accum < 0.0:
		rebellion_risk_accum = 0.0
	elif rebellion_risk >= 10 and rebellion_risk_accum > 0.0:
		rebellion_risk_accum = 0.0
	return int_delta


## 내부(비공개) 시민 사기 기반 미세 동요 가중치 계산
func roll_morale_rebellion_delta(morale: int = citizen_morale) -> float:
	if morale >= 65:
		return 0.0
	elif morale >= 45:
		return randf_range(0.0, 0.35)
	elif morale >= 25:
		return randf_range(0.25, 0.85)
	return randf_range(0.6, 1.4)


## 드문 난수 반란 이벤트 발생 후 내부 상태 완화 및 장기 쿨타임(8~12일) 부여
func mark_rebellion_event_resolved() -> void:
	rebellion_suppression_active = true
	uprising_cooldown_days = randi_range(8, 12)
	rebellion_risk = maxi(0, rebellion_risk - 4)
	rebellion_risk_accum = 0.0
	bad_choice_streak = 0
	grant_territory_unity_buff("반란 위기 진압 성공", 3)
	morale_changed.emit(citizen_morale)


## 하위 호환/직접 봉기 피해 적용용 헬퍼 (장기 쿨타임 부여)
func apply_uprising_outbreak_penalty() -> Dictionary:
	var wall_dmg: int = mini(maxi(0, wall_hp - 1), maxi(10, roundi(float(wall_max_hp) * 0.15)))
	if wall_dmg > 0:
		damage_wall(wall_dmg)
	var food_loss: int = mini(get_resource("food"), 15)
	var gold_loss: int = mini(get_resource("gold"), 25)
	var mat_loss: int = mini(get_resource("materials"), 10)
	if food_loss > 0 or gold_loss > 0 or mat_loss > 0:
		apply_deltas({"food": -food_loss, "gold": -gold_loss, "materials": -mat_loss})
	var pop_loss: int = 1 if population > 2 else 0
	if pop_loss > 0:
		add_population(-pop_loss, true)
	rebellion_suppression_active = true
	uprising_cooldown_days = 10
	rebellion_risk = maxi(0, rebellion_risk - 4)
	rebellion_risk_accum = 0.0
	morale_changed.emit(citizen_morale)
	return {
		"wall_loss": wall_dmg,
		"food_loss": food_loss,
		"gold_loss": gold_loss,
		"materials_loss": mat_loss,
		"pop_loss": pop_loss,
	}


func can_spend_town_ap(amount: int = 1) -> bool:
	return town_ap >= amount


func spend_town_ap(amount: int = 1) -> bool:
	if amount <= 0 or town_ap < amount:
		return false
	town_ap -= amount
	facilities_changed.emit()
	return true


## 시민 사기가 70 이상이고 주거 여유가 있을 때 일일 정산에서 자연 인구 유입 처리
func process_daily_population_growth() -> int:
	if citizen_morale < 70 or population >= max_population:
		return 0
	var gain: int = 2 if (citizen_morale >= 90 and max_population - population >= 2) else 1
	population = clampi(population + gain, 0, max_population)
	facilities_changed.emit()
	return gain


# --- 영웅 로스터 관리 ---
func _init_starter_roster_if_empty() -> void:
	ensure_starter_initialized()


func ensure_starter_initialized() -> void:
	if starter_initialized:
		return
	if hero_roster.is_empty():
		init_starter_roster()
	if equipment_inventory.is_empty():
		init_starter_equipment()
	if item_inventory.is_empty():
		init_starter_items()
	starter_initialized = true


func set_game_mode(mode: String) -> void:
	var norm: String = mode.strip_edges().to_upper()
	game_mode = GAME_MODE_ROGUELIKE if norm == GAME_MODE_ROGUELIKE else GAME_MODE_SCENARIO


func is_roguelike_mode() -> bool:
	return game_mode == GAME_MODE_ROGUELIKE


func get_game_mode_label(mode: String = "") -> String:
	var target: String = game_mode if mode.strip_edges().is_empty() else mode.strip_edges().to_upper()
	if target == GAME_MODE_ROGUELIKE:
		return "1년차 로그라이크 (120일)"
	return "3년차 시나리오 (360일)"


func get_target_final_year() -> int:
	return 1 if is_roguelike_mode() else 3


func get_target_final_day() -> int:
	return 120 if is_roguelike_mode() else 360


func get_mode_exp_mult() -> float:
	return ROGUELIKE_EXP_MULT if is_roguelike_mode() else 1.0


func get_mode_research_speed_mult() -> float:
	return ROGUELIKE_TEMPO_MULT if is_roguelike_mode() else 1.0


func get_mode_dungeon_loot_mult() -> float:
	return ROGUELIKE_TEMPO_MULT if is_roguelike_mode() else 1.0


func get_effective_research_duration_days(base_days: int) -> int:
	var b: int = maxi(1, base_days)
	if is_roguelike_mode():
		return maxi(1, roundi(float(b) / ROGUELIKE_TEMPO_MULT))
	return b


func init_starter_roster() -> void:
	hero_roster.clear()
	next_hero_uid = 1

	var added_ids: Dictionary = {}
	var target_starter_ids: Array[String] = []
	var using_account_vanguard: bool = false
	if is_roguelike_mode() and AccountManager != null:
		var acc_vanguard: Array[String] = AccountManager.get_expedition_vanguard()
		if not acc_vanguard.is_empty():
			target_starter_ids = acc_vanguard
			using_account_vanguard = true
	if target_starter_ids.is_empty():
		target_starter_ids = STARTER_HERO_IDS.duplicate()

	if DataManager != null:
		for target_id in target_starter_ids:
			if added_ids.has(target_id):
				continue
			var h: Dictionary = DataManager.get_hero_template(target_id)
			if h.is_empty():
				continue
			var spawn_tpl: Dictionary = h
			if DataManager.is_general_archetype_hero(h):
				var rolled_merc: Dictionary = DataManager.generate_random_mercenary(str(h.get("id", target_id)))
				if not rolled_merc.is_empty():
					spawn_tpl = rolled_merc
			hero_roster.append(create_hero_instance(spawn_tpl))
			added_ids[target_id] = true
		# AccountManager 초기 선발대(최대 3명) 적용 시 해당 인원 유지, 미적용 폴백 시 최대 5명까지 N 기본 직종에서 보충
		var min_fallback_count: int = target_starter_ids.size() if using_account_vanguard else 5
		if hero_roster.size() < min_fallback_count:
			for h in DataManager.get_all_class_hero_templates("N"):
				var hid: String = str(h.get("id", ""))
				if added_ids.has(hid):
					continue
				if not can_recruit_hero(h):
					continue
				var rolled_merc: Dictionary = DataManager.generate_random_mercenary(hid)
				var spawn_tpl: Dictionary = rolled_merc if not rolled_merc.is_empty() else h
				hero_roster.append(create_hero_instance(spawn_tpl))
				added_ids[hid] = true
				if hero_roster.size() >= min_fallback_count:
					break

	if hero_roster.is_empty():
		var fallbacks: Array[Dictionary] = [
			{"id": "hero_militia", "name": "민병대", "rarity": "N", "deploy_cost": 1, "role_category": "전위", "class_group": "중장", "sub_class": "방패수호자", "job_class": "방패수호자", "element": "EARTH", "max_hp": 58, "atk": 11, "def": 16, "heal_power": 0, "speed": 9, "offense_rank": "전열", "defense_zone": "성벽밖", "skill_id": ""},
			{"id": "hero_shieldbearer", "name": "방패병", "rarity": "R", "deploy_cost": 2, "role_category": "전위", "class_group": "중장", "sub_class": "방패수호자", "job_class": "방패수호자", "element": "EARTH", "max_hp": 85, "atk": 12, "def": 25, "heal_power": 0, "speed": 8, "offense_rank": "전열", "defense_zone": "성벽밖", "skill_id": "skill_shield_bash"},
			{"id": "hero_archer", "name": "궁수", "rarity": "R", "deploy_cost": 2, "role_category": "후위", "class_group": "저격", "sub_class": "장궁병", "job_class": "장궁병", "element": "LIGHTNING", "max_hp": 35, "atk": 24, "def": 5, "heal_power": 0, "speed": 12, "offense_rank": "후열", "defense_zone": "성벽위", "skill_id": "skill_snipe_back"},
			{"id": "hero_knight", "name": "기사", "rarity": "R", "deploy_cost": 2, "role_category": "전위", "class_group": "근위", "sub_class": "검투사", "job_class": "검투사", "element": "FIRE", "max_hp": 62, "atk": 19, "def": 12, "heal_power": 0, "speed": 10, "offense_rank": "전열", "defense_zone": "성벽밖", "skill_id": "skill_fire_slash"},
			{"id": "hero_priest", "name": "사제", "rarity": "R", "deploy_cost": 2, "role_category": "후위", "class_group": "의료", "sub_class": "대사제", "job_class": "대사제", "element": "LIGHT", "max_hp": 42, "atk": 10, "def": 8, "heal_power": 24, "speed": 9, "offense_rank": "후열", "defense_zone": "성벽위", "skill_id": "skill_holy_blessing"},
		]
		for fb in fallbacks:
			hero_roster.append(create_hero_instance(fb))

	roster_changed.emit()
	if party_presets.is_empty():
		_init_party_presets()
	if _is_preset_empty(0):
		auto_fill_party_preset(0)


## 현재 모드의 모집 가능 영웅/직업 템플릿 목록을 반환합니다.
## - 스토리(3년차 시나리오): 가챠 해금 예외 — 전체 N/R 직종 + 네임드 영웅 사용 가능
## - 로그라이크(1년차): 1차 N 직종 전체 + 계정 가챠 해금된 원정 덱(R 완제품·네임드)
func get_expedition_deck_templates() -> Array[Dictionary]:
	if DataManager == null:
		return []
	if not is_roguelike_mode():
		return DataManager.get_all_hero_and_class_templates()
	if AccountManager != null:
		var deck_tpls: Array[Dictionary] = AccountManager.get_expedition_deck_templates()
		if not deck_tpls.is_empty():
			return deck_tpls
	return DataManager.get_all_class_hero_templates("N")


func create_hero_instance(template: Dictionary) -> Dictionary:
	var uid: int = next_hero_uid
	next_hero_uid += 1
	var max_hp: int = maxi(1, int(template.get("max_hp", 50)))
	var raw_sub: String = str(template.get("sub_class", template.get("job_class", "돌격검객")))
	var raw_group: String = str(template.get("class_group", ""))
	var hier: Dictionary = DataManager.normalize_class_hierarchy(raw_group, raw_sub, str(template.get("role_category", "")))
	var role_category: String = str(hier["role_category"])
	var class_group: String = str(hier["class_group"])
	var sub_class: String = str(hier["sub_class"])
	var class_info: Dictionary = DataManager.get_sub_class_info(sub_class)
	var traits: Dictionary = _default_skill_traits_for_job(class_group)
	var rarity: String = DataManager.normalize_rarity(template.get("rarity", "N"))
	var is_named_hero: bool = bool(template.get("is_named", false))
	var slots: Dictionary = DataManager.get_skill_slot_rules(rarity, is_named_hero)
	var explicit_given: String = str(template.get("given_name", "")).strip_edges()
	var hero_name: String = str(template.get("name", "이름 없는 영웅")).strip_edges()
	var given_name: String = explicit_given
	if not is_named_hero:
		if not explicit_given.is_empty():
			hero_name = explicit_given
		elif not template.has("uid"):
			given_name = roll_non_named_hero_name()
			hero_name = given_name
		else:
			given_name = hero_name

	# 고정 기질 및 잠금 여부 결정 (템플릿 우선, 없으면 직군 설정 참조)
	var fixed_list: Array[String] = []
	for ft in template.get("fixed_temperaments", []):
		var fts: String = str(ft).strip_edges()
		if not get_temperament_info(fts).is_empty() and not fixed_list.has(fts):
			fixed_list.append(fts)
	if fixed_list.is_empty():
		for cft in class_info.get("fixed_temperaments", []):
			var cfts: String = str(cft).strip_edges()
			if not get_temperament_info(cfts).is_empty() and not fixed_list.has(cfts):
				fixed_list.append(cfts)

	var lock_general: bool = (
		is_named_hero
		or bool(template.get("lock_general_temperaments", false))
		or bool(class_info.get("lock_general_temperaments", false))
		or not fixed_list.is_empty()
	)

	var final_temps: Array[String] = []
	var has_saved_temps: bool = template.has("temperaments") and typeof(template.get("temperaments")) == TYPE_ARRAY
	if has_saved_temps:
		for tid in template.get("temperaments", []):
			var tids: String = str(tid).strip_edges()
			if not get_temperament_info(tids).is_empty() and not final_temps.has(tids):
				final_temps.append(tids)
	elif lock_general:
		if not fixed_list.is_empty():
			for ft in fixed_list:
				final_temps.append(ft)
		else:
			# 고정 기질이 지정되지 않은 네임드/잠금 영웅은 직군 성향에 맞는 긍정/고유 기질 1개 자동 부여
			final_temps.append(_fallback_fixed_temperament_for_class(class_group, sub_class))
	else:
		# 일반 영웅 생성 시 1~2개 선천(INNATE) 기질 무작위 추첨 (병과 필터 없음 · 상호배타 적용)
		var roll_count: int = randi_range(1, 2)
		for _i in range(roll_count):
			var rc: float = randf()
			var cat_pick: String = "POSITIVE" if rc < 0.08 else ("NEGATIVE" if rc < 0.18 else "MIXED")
			var picked: String = roll_random_temperament_id(cat_pick, final_temps, "INNATE")
			if picked.is_empty() and cat_pick != "MIXED":
				picked = roll_random_temperament_id("MIXED", final_temps, "INNATE")
			if not picked.is_empty():
				final_temps.append(picked)

	var acquired_temps: Array[String] = []
	for atid in template.get("acquired_temperaments", []):
		var ats: String = str(atid).strip_edges()
		if not ats.is_empty() and final_temps.has(ats) and not acquired_temps.has(ats):
			acquired_temps.append(ats)
	for tid_chk in final_temps:
		var t_inf: Dictionary = get_temperament_info(tid_chk)
		if (str(t_inf.get("origin_type", "INNATE")) == "ACQUIRED" or bool(t_inf.get("curable", false))) and not acquired_temps.has(tid_chk):
			acquired_temps.append(tid_chk)

	var svc: Dictionary = _normalize_service_record(template.get("service_record", {}))

	var active1_id: String = str(template.get("skill_id", "")).strip_edges()
	var already_locked_s1: bool = bool(template.get("skill1_locked", false))
	if slots["active1"]:
		if not template.has("uid") and not already_locked_s1:
			if not is_named_hero or active1_id.is_empty():
				active1_id = roll_random_active1_skill(class_group, role_category)
	else:
		active1_id = ""

	var leg_atk_val: int = int(template.get("atk", 15))
	var split_atk: Dictionary = DataManager.split_legacy_atk(leg_atk_val, class_group, sub_class)
	var ad_val: int = maxi(1, int(template.get("ad", split_atk["ad"])))
	var ap_val: int = maxi(1, int(template.get("ap", split_atk["ap"])))
	var mp_def: Dictionary = DataManager.get_default_mana_profile(class_group, sub_class, rarity)
	var base_max_mana: int = maxi(0, int(template.get("max_mana", int(class_info.get("base_max_mana", mp_def["max_mana"])))))
	var base_mana_regen: int = maxi(0, int(template.get("mana_regen", int(class_info.get("base_mana_regen", mp_def["mana_regen"])))))
	var apt_map: Dictionary = DataManager.normalize_aptitudes_dict(template.get("aptitudes", {}), class_group, sub_class, rarity)
	if not is_named_hero and not template.has("uid") and not template.has("aptitudes"):
		for ak in DataManager.APTITUDE_KEYS:
			apt_map[ak] = clampi(int(apt_map.get(ak, 25)) + randi_range(-4, 7), 0, 100)
	var basic_atk_type: String = str(template.get("basic_attack_type", DataManager.get_default_basic_attack_type(class_group, sub_class))).strip_edges().to_upper()
	if not (basic_atk_type in ["AD", "AP"]):
		basic_atk_type = DataManager.get_default_basic_attack_type(class_group, sub_class)

	var race_raw: String = str(template.get("race", "")).strip_edges()
	if race_raw.is_empty():
		var ref_tpl: Dictionary = DataManager.get_hero_template(str(template.get("id", "")))
		race_raw = str(ref_tpl.get("race", "human"))
	var race_id: String = DataManager.normalize_race_id(race_raw)

	var hero_id_str: String = str(template.get("id", "hero_%d" % uid))
	var deploy_cost_val: int = DataManager.normalize_deploy_cost(template.get("deploy_cost", null), rarity)
	var origin_rarity_val: String = str(template.get("origin_rarity", "")).strip_edges().to_upper()
	if origin_rarity_val.is_empty():
		var base_ref: Dictionary = DataManager.get_hero_template(hero_id_str)
		origin_rarity_val = DataManager.normalize_rarity(base_ref.get("rarity", rarity)) if not base_ref.is_empty() else rarity
	var def_val: int = int(template.get("def", 10))
	var heal_val: int = int(template.get("heal_power", 0))

	# 계정 영구 잠재력 보너스 적용 (네임드/수집 대상 영웅: 단계당 초기 스탯 +3%, 5단계 최대 +15%, 3단계 시 bonus_trait_id 초기 개방)
	var already_applied_potential: bool = template.has("uid") or bool(template.get("account_potential_applied", false))
	var acc_potential: int = clampi(int(template.get("account_potential", 0)), 0, 5)
	var acc_bonus_trait_id: String = str(template.get("account_bonus_trait_id", "")).strip_edges()
	if not already_applied_potential and AccountManager != null and DataManager.is_named_collectible_hero(template):
		var meta_b: Dictionary = AccountManager.get_hero_meta_bonuses(hero_id_str)
		acc_potential = int(meta_b.get("potential", 0))
		acc_bonus_trait_id = str(meta_b.get("bonus_trait_id", "")).strip_edges()
		if acc_potential > 0:
			var pot_mult: float = float(meta_b.get("stat_multiplier", 1.0))
			max_hp = maxi(1, roundi(float(max_hp) * pot_mult))
			ad_val = maxi(1, roundi(float(ad_val) * pot_mult))
			ap_val = maxi(1, roundi(float(ap_val) * pot_mult))
			def_val = roundi(float(def_val) * pot_mult)
			heal_val = roundi(float(heal_val) * pot_mult)
		if not acc_bonus_trait_id.is_empty() and not get_temperament_info(acc_bonus_trait_id).is_empty() and not final_temps.has(acc_bonus_trait_id):
			final_temps.append(acc_bonus_trait_id)

	var inst: Dictionary = {
		"uid": uid,
		"id": hero_id_str,
		"name": hero_name,
		"given_name": given_name,
		"race": race_id,
		"deploy_cost": deploy_cost_val,
		"origin_rarity": origin_rarity_val,
		"is_procedural_mercenary": bool(template.get("is_procedural_mercenary", false)),
		"archetype_id": str(template.get("archetype_id", hero_id_str)),
		"archetype_name": str(template.get("archetype_name", "")),
		"stat_variance_pct": int(template.get("stat_variance_pct", 0)),
		"account_potential": acc_potential,
		"account_bonus_trait_id": acc_bonus_trait_id,
		"account_potential_applied": true,
		"is_named": is_named_hero,
		"named_source": str(template.get("named_source", "NONE")),
		"named_title": str(template.get("named_title", "")).strip_edges(),
		"lore": str(template.get("lore", "")).strip_edges(),
		"signature_equip_id": str(template.get("signature_equip_id", "")).strip_edges(),
		"fixed_temperaments": fixed_list,
		"lock_general_temperaments": lock_general,
		"temperaments": final_temps,
		"acquired_temperaments": acquired_temps,
		"service_record": svc,
		"rarity": rarity,
		"level": maxi(1, int(template.get("level", 1))),
		"exp": maxi(0, int(template.get("exp", 0))),
		"max_exp": get_required_exp_for_level(maxi(1, int(template.get("level", 1)))),
		"fatigue": clampi(int(template.get("fatigue", 0)), 0, MAX_FATIGUE),
		"role_category": role_category,
		"class_group": class_group,
		"sub_class": sub_class,
		"job_class": sub_class,
		"element": DataManager.normalize_element_id(template.get("element", "NONE"), true),
		"max_hp": max_hp,
		"hp": max_hp,
		"max_mana": base_max_mana,
		"mana": clampi(int(template.get("mana", base_max_mana)), 0, maxi(1, base_max_mana)),
		"mana_regen": base_mana_regen,
		"ad": ad_val,
		"ap": ap_val,
		"atk": maxi(ad_val, ap_val),
		"basic_attack_type": basic_atk_type,
		"aptitudes": apt_map,
		"def": def_val,
		"heal_power": heal_val,
		"speed": int(template.get("speed", 10)),
		"dmg_bonus": float(template.get("dmg_bonus", 0.0)),
		"crit_rate": maxf(0.15, float(template.get("crit_rate", 0.15))),
		"crit_dmg": float(template.get("crit_dmg", 1.5)),
		"armor_pen": float(template.get("armor_pen", 0.0)),
		"final_dmg_mult": float(template.get("final_dmg_mult", 1.0)),
		"offense_rank": str(template.get("offense_rank", "전열")),
		"defense_zone": str(template.get("defense_zone", "성벽밖")),
		"skill_id": active1_id,
		"skill1_locked": true,
		"skill2_id": str(template.get("skill2_id", "")) if slots["active2"] else "",
		"skill2_mentor": str(template.get("skill2_mentor", "")).strip_edges(),
		"ultimate_id": str(template.get("ultimate_id", "")) if slots["ultimate"] else "",
		"passive_skill_id": str(template.get("passive_skill_id", "")).strip_edges() if bool(slots["passive"]) else "",
		"attack_ranges": DataManager.normalize_attack_ranges(template.get("attack_ranges", class_info.get("attack_ranges", null)), class_group, role_category),
		"skill_description": str(template.get("skill_description", "")),
		"passive_name": str(template.get("passive_name", traits["passive_name"])),
		"passive_desc": str(template.get("passive_desc", traits["passive_desc"])),
		"ultimate_name": str(template.get("ultimate_name", traits["ultimate_name"])),
		"ultimate_desc": str(template.get("ultimate_desc", traits["ultimate_desc"])),
		"portrait_path": str(template.get("portrait_path", "")).strip_edges(),
		"sprite_path": str(template.get("sprite_path", "")).strip_edges(),
		"is_critically_injured": bool(template.get("is_critically_injured", false)),
		"resting_today": bool(template.get("resting_today", false)),
		"fatigue_potion_streak": maxi(0, int(template.get("fatigue_potion_streak", 0))),
		"equipped_items": _normalize_equipped_items(template.get("equipped_items", {})),
	}

	var eff_max: int = maxi(1, roundi(get_effective_stat(inst, "max_hp")))
	if template.has("hp"):
		inst["hp"] = clampi(int(template.get("hp", eff_max)), 0, eff_max)
	else:
		inst["hp"] = eff_max
	var eff_mp_max: int = maxi(0, roundi(get_effective_stat(inst, "max_mana")))
	if template.has("mana"):
		inst["mana"] = clampi(int(template.get("mana", eff_mp_max)), 0, eff_mp_max)
	else:
		inst["mana"] = eff_mp_max
	return inst


func _normalize_equipped_items(raw_eq: Variant) -> Dictionary:
	var out: Dictionary = {"WEAPON": null, "ARMOR": null, "ACCESSORY": null}
	if typeof(raw_eq) != TYPE_DICTIONARY:
		return out
	var d: Dictionary = raw_eq
	for slot in DataManager.SLOT_TYPES:
		var v: Variant = d.get(slot, null)
		out[slot] = int(v) if v != null else null
	return out


func _default_skill_traits_for_job(job_class: String) -> Dictionary:
	var cg: String = job_class if DataManager.CLASS_GROUPS.has(job_class) else DataManager.get_class_group_for_sub_class(job_class)
	match cg:
		"중장":
			return {
				"passive_name": "철벽 방진",
				"passive_desc": "디펜스 성벽 밖 기본 저지 수 +1(총 4저지), 전열 배치 시 받는 피해 -10%.",
				"ultimate_name": "불굴의 요새",
				"ultimate_desc": "아군 전체에 강력한 보호막과 방어력 증가를 부여하는 궁극기입니다.",
			}
		"근위":
			return {
				"passive_name": "파쇄 돌격",
				"passive_desc": "근접 공격 시 방어력 10% 무시, 적 처치 시 다음 턴 속도 +2.",
				"ultimate_name": "파멸의 일격",
				"ultimate_desc": "적 전열에 치명적인 속성 연격을 퍼붓는 궁극기입니다.",
			}
		"선봉":
			return {
				"passive_name": "선봉 기동",
				"passive_desc": "던전 이동 피로도 -1 경감, 전투 첫 턴 속도(SPD) +3.",
				"ultimate_name": "기습 신호탄",
				"ultimate_desc": "적의 헛점을 찔러 아군 전체의 기동력을 끌어올리는 정찰 궁극기입니다.",
			}
		"특수":
			return {
				"passive_name": "변칙 기동",
				"passive_desc": "진형 이동(밀치기/당기기/교환) 성공률 100%, 기습 공격 시 치명피해 +20%.",
				"ultimate_name": "비술 개방",
				"ultimate_desc": "전장에 강력한 디버프와 버프를 동시에 전개하는 궁극기입니다.",
			}
		"보조":
			return {
				"passive_name": "전술 공명",
				"passive_desc": "부여하는 버프·디버프 지속시간 +1턴(디펜스 +2초) 연장.",
				"ultimate_name": "승리의 교향곡",
				"ultimate_desc": "아군 전선의 화력과 방어를 동시에 극대화하는 지원 궁극기입니다.",
			}
		"저격":
			return {
				"passive_name": "고지 사격",
				"passive_desc": "디펜스 성벽 위 배치 시 사거리 추가 +15% 및 근접 공격 면역.",
				"ultimate_name": "폭풍 일제사격",
				"ultimate_desc": "전장의 모든 적에게 속성 광역 피해를 가하는 궁극기입니다.",
			}
		"술사":
			return {
				"passive_name": "원소 증폭",
				"passive_desc": "속성 상성 우위(1.5x) 공격 시 최종 피해 +15%.",
				"ultimate_name": "비전 폭풍",
				"ultimate_desc": "전장의 모든 적에게 거대한 마법 속성 폭격을 가하는 궁극기입니다.",
			}
		"의료":
			return {
				"passive_name": "구호 결계",
				"passive_desc": "치유 실행 시 대상에게 1턴(디펜스 2초)간 받는 피해 -10% 보호 가호 부여.",
				"ultimate_name": "대천사의 은총",
				"ultimate_desc": "아군 전체의 체력을 대폭 회복하고 상태이상을 정화하는 궁극기입니다.",
			}
		_:
			return {
				"passive_name": "전술 응용",
				"passive_desc": "병과와 세부직군 특성을 결합해 전장을 지원합니다.",
				"ultimate_name": "비술 개방",
				"ultimate_desc": "전장에 강력한 디버프와 버프를 동시에 전개하는 궁극기입니다.",
			}


## 영웅의 2계층 직군 정보(병과 특성 + 세부직군 고유 특성)를 함께 반환
func get_hero_trait_summary(hero: Dictionary) -> Dictionary:
	var hier: Dictionary = DataManager.normalize_class_hierarchy(
		str(hero.get("class_group", "")),
		str(hero.get("sub_class", hero.get("job_class", ""))),
		str(hero.get("role_category", ""))
	)
	var cg: String = str(hier["class_group"])
	var sub: String = str(hier["sub_class"])
	var cg_info: Dictionary = DataManager.get_class_group_info(cg)
	var sub_info: Dictionary = DataManager.get_sub_class_info(sub)
	return {
		"role_category": str(hier["role_category"]),
		"class_group": cg,
		"sub_class": sub,
		"class_trait_name": str(cg_info.get("trait_name", cg)),
		"class_trait_desc": str(cg_info.get("trait_desc", "")),
		"sub_trait": str(sub_info.get("sub_trait", "")),
		"sub_trait_label": str(sub_info.get("sub_trait_label", sub)),
		"sub_trait_desc": str(sub_info.get("sub_trait_desc", str(sub_info.get("description", "")))),
	}


func has_hero_id_in_roster(hero_id: String) -> bool:
	if hero_id.is_empty():
		return false
	for h in hero_roster:
		if str(h.get("id", "")) == hero_id:
			return true
	return false


func roll_non_named_hero_name(exclude_names: Array[String] = []) -> String:
	var used: Dictionary = {}
	for h in hero_roster:
		used[str(h.get("name", ""))] = true
	for n in exclude_names:
		used[n] = true
	var candidates: Array[String] = []
	for nm in NON_NAMED_HERO_NAMES:
		if not used.has(nm):
			candidates.append(nm)
	if not candidates.is_empty():
		return candidates[randi() % candidates.size()]
	var base: String = NON_NAMED_HERO_NAMES[randi() % NON_NAMED_HERO_NAMES.size()]
	return "%s %d세" % [base, hero_roster.size() + 1]


func roll_random_active1_skill(class_group: String = "", role_category: String = "") -> String:
	var pool: Array[Dictionary] = DataManager.get_hero_active_skill_pool()
	if pool.is_empty():
		return ""
	var preferred: Array[String] = []
	var fallback: Array[String] = []
	var is_healer_role: bool = (class_group == "의료")
	var is_support_role: bool = (class_group in ["의료", "보조"])
	var is_backline: bool = (role_category == "후위")
	for s in pool:
		var sid: String = str(s.get("id", ""))
		fallback.append(sid)
		var effs: Array = s.get("effects", [])
		var has_heal: bool = false
		var has_dmg: bool = false
		var has_buff_or_shield: bool = false
		var has_back_snipe: bool = false
		for ef in effs:
			var et: String = str((ef as Dictionary).get("effect_type", ""))
			var sc: String = str((ef as Dictionary).get("target_scope", ""))
			if et == "HEAL":
				has_heal = true
			elif et == "DAMAGE":
				has_dmg = true
			elif et in ["SHIELD", "BUFF_ATK", "BUFF_DEF", "BUFF_SPEED", "DEF_DOWN", "POISON", "BURN"]:
				has_buff_or_shield = true
			if sc in ["SINGLE_BACK", "ALL_ENEMIES", "SQUARE_2X2", "COLUMN"]:
				has_back_snipe = true
		if is_healer_role and (has_heal or has_buff_or_shield):
			preferred.append(sid)
		elif is_support_role and (has_heal or has_buff_or_shield or has_dmg):
			preferred.append(sid)
		elif is_backline and (has_dmg or has_back_snipe):
			preferred.append(sid)
		elif not is_healer_role and not is_backline and (has_dmg or has_buff_or_shield):
			preferred.append(sid)
	var use_pool: Array[String] = preferred if not preferred.is_empty() else fallback
	return use_pool[randi() % use_pool.size()]


func has_ssr_of_class_group(class_group: String, exclude_uid: int = -1) -> bool:
	var target_cg: String = class_group.strip_edges()
	if target_cg.is_empty():
		return false
	for h in hero_roster:
		if int(h.get("uid", -1)) == exclude_uid:
			continue
		if DataManager.normalize_rarity(h.get("rarity", "N")) != "SSR":
			continue
		var hier: Dictionary = DataManager.normalize_class_hierarchy(
			str(h.get("class_group", "")),
			str(h.get("sub_class", h.get("job_class", ""))),
			str(h.get("role_category", ""))
		)
		if str(hier.get("class_group", "")) == target_cg:
			return true
	return false


func count_born_sr_in_roster(exclude_uid: int = -1) -> int:
	var cnt: int = 0
	for h in hero_roster:
		if int(h.get("uid", -1)) == exclude_uid:
			continue
		if DataManager.is_born_sr_hero(h):
			cnt += 1
	return cnt


func has_non_named_ssr_of_class(sub_class: String, exclude_uid: int = -1) -> bool:
	var cg: String = DataManager.get_class_group_for_sub_class(sub_class)
	return has_ssr_of_class_group(cg, exclude_uid)


func get_recruit_block_reason(template: Dictionary) -> String:
	if template.is_empty():
		return "영웅 정보가 없습니다."
	var hid: String = str(template.get("id", "")).strip_edges()
	var rarity: String = DataManager.normalize_rarity(template.get("rarity", "N"))
	if bool(template.get("is_named", false)) and has_hero_id_in_roster(hid):
		return "이미 보유 중인 네임드 영웅입니다."
	if rarity == "SSR":
		var hier: Dictionary = DataManager.normalize_class_hierarchy(
			str(template.get("class_group", "")),
			str(template.get("sub_class", template.get("job_class", ""))),
			str(template.get("role_category", ""))
		)
		var cg: String = str(hier.get("class_group", ""))
		if has_ssr_of_class_group(cg):
			return "[%s] 직업군 SSR 영웅은 한 회차에 최대 %d명까지만 합류할 수 있습니다." % [cg, DataManager.MAX_SSR_PER_CLASS_GROUP]
	elif DataManager.is_born_sr_hero(template):
		if count_born_sr_in_roster() >= DataManager.MAX_BORN_SR_IN_ROSTER:
			return "태생 SR 영웅은 한 회차에 최대 %d명까지만 합류할 수 있습니다." % DataManager.MAX_BORN_SR_IN_ROSTER
	return ""


func can_recruit_hero(template: Dictionary) -> bool:
	return get_recruit_block_reason(template).is_empty()


func can_recruit_hero_in_tavern(template: Dictionary) -> bool:
	if not can_recruit_hero(template):
		return false
	if DataManager.hero_has_obtain_type(template, "TAVERN_COMMON"):
		return true
	if DataManager.hero_has_obtain_type(template, "STORY"):
		return false
	if bool(template.get("is_named", false)) and str(template.get("named_source", "NON_STORY")) == "STORY":
		return false
	return true


func recruit_hero(template: Dictionary) -> Dictionary:
	if not can_recruit_hero(template):
		return {}
	var spawn_tpl: Dictionary = template
	if (
		DataManager.is_general_archetype_hero(template)
		and not bool(template.get("is_procedural_mercenary", false))
		and not template.has("uid")
	):
		var rolled: Dictionary = DataManager.generate_random_mercenary(str(template.get("id", "")))
		if not rolled.is_empty():
			spawn_tpl = rolled
	var hero_inst: Dictionary = create_hero_instance(spawn_tpl)
	hero_roster.append(hero_inst)
	record_hero_recruited()
	roster_changed.emit()
	hero_recruited.emit(hero_inst)
	return hero_inst


func recruit_hero_by_id(hero_id: String) -> Dictionary:
	var tpl: Dictionary = DataManager.get_hero_template(hero_id)
	if tpl.is_empty():
		return {}
	return recruit_hero(tpl)


func find_hero_by_id_in_roster(hero_id: String) -> Dictionary:
	if hero_id.is_empty():
		return {}
	for h in hero_roster:
		if str(h.get("id", "")) == hero_id:
			return h
	return {}


func get_owned_named_heroes() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for h in hero_roster:
		if bool(h.get("is_named", false)):
			out.append(h)
	return out


func get_unowned_story_heroes() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for h in DataManager.heroes:
		var is_story_hero: bool = (
			DataManager.hero_has_obtain_type(h, "STORY")
			or (bool(h.get("is_named", false)) and str(h.get("named_source", "")) == "STORY")
		)
		if is_story_hero and not has_hero_id_in_roster(str(h.get("id", ""))):
			out.append(h)
	return out


## 이벤트 선택지(option_a/option_b)의 영웅 영입 / 장비 지급 / 아이템 지급 보상을 안전하게 적용합니다.
## 이미 보유 중인 네임드 영웅 또는 네임드 장비일 경우 자원 및 한계훈련 보상으로 자동 대체합니다.
func grant_event_rewards(opt_data: Dictionary) -> Dictionary:
	var messages: PackedStringArray = []
	var recruited_hero: Dictionary = {}
	var granted_equip: Dictionary = {}
	var granted_item: Dictionary = {}

	var hero_id: String = str(opt_data.get("recruit_hero_id", "")).strip_edges()
	if not hero_id.is_empty():
		var tpl: Dictionary = DataManager.get_hero_template(hero_id)
		if not tpl.is_empty():
			if can_recruit_hero(tpl):
				recruited_hero = recruit_hero(tpl)
				if not recruited_hero.is_empty():
					messages.append("★ 스토리 네임드 영웅 합류: [%s] %s" % [
						DataManager.normalize_rarity(tpl.get("rarity", "R")),
						str(tpl.get("name", hero_id)),
					])
			else:
				var existing: Dictionary = find_hero_by_id_in_roster(hero_id)
				var bonus_gold: int = 60
				var bonus_mat: int = 25
				apply_deltas({"gold": bonus_gold, "materials": bonus_mat})
				if not existing.is_empty():
					var lv_res: Dictionary = level_up_hero(int(existing.get("uid", -1)))
					messages.append("★ [%s] 이미 보유 중 → 대체 보상: Lv.%d 한계훈련 강화 + 골드 +%d, 자재 +%d" % [
						str(tpl.get("name", hero_id)),
						int(lv_res.get("level", existing.get("level", 1))),
						bonus_gold,
						bonus_mat,
					])
				else:
					messages.append("★ [%s] 이미 보유 중 → 대체 보상: 골드 +%d, 자재 +%d" % [
						str(tpl.get("name", hero_id)),
						bonus_gold,
						bonus_mat,
					])

	var equip_id: String = str(opt_data.get("grant_equip_id", "")).strip_edges()
	if not equip_id.is_empty():
		var eq_tpl: Dictionary = DataManager.get_equipment(equip_id)
		if not eq_tpl.is_empty():
			if can_obtain_equipment(equip_id):
				granted_equip = add_equipment_to_inventory(equip_id)
				if not granted_equip.is_empty():
					messages.append("★ 장비 획득: [%s] %s" % [
						DataManager.normalize_rarity(eq_tpl.get("rarity", "N")),
						str(eq_tpl.get("name", equip_id)),
					])
			else:
				var eq_rw: Dictionary = get_equipment_disassemble_reward(eq_tpl)
				var g_amt: int = int(eq_rw.get("gold", 30)) + 25
				var m_amt: int = int(eq_rw.get("materials", 20)) + 15
				apply_deltas({"gold": g_amt, "materials": m_amt})
				messages.append("★ 장비 [%s] 이미 보유 중 → 대체 보상: 골드 +%d, 자재 +%d" % [
					str(eq_tpl.get("name", equip_id)),
					g_amt,
					m_amt,
				])

	var item_id: String = str(opt_data.get("grant_item_id", "")).strip_edges()
	if not item_id.is_empty():
		var it_tpl: Dictionary = DataManager.get_item(item_id)
		if not it_tpl.is_empty():
			add_item(item_id, 1)
			granted_item = it_tpl
			messages.append("★ 아이템 획득: [%s] %s x1" % [
				DataManager.normalize_rarity(it_tpl.get("rarity", "N")),
				str(it_tpl.get("name", item_id)),
			])

	var wall_atk_gain: int = int(opt_data.get("wall_atk_bonus", 0))
	if wall_atk_gain > 0:
		defense_wall_atk_bonus += wall_atk_gain
		facilities_changed.emit()
		messages.append("★ 성벽 방어 추가 화력 +%d (누적 +%d)" % [wall_atk_gain, defense_wall_atk_bonus])

	var pop_delta: int = int(opt_data.get("population", 0))
	if pop_delta != 0:
		add_population(pop_delta, true)
		messages.append("★ 영지 인구 %+d명 (현재 %d/%d)" % [pop_delta, population, max_population])

	var ap_delta_val: int = int(opt_data.get("ap_delta", 0))
	if ap_delta_val != 0:
		town_ap = clampi(town_ap + ap_delta_val, 0, MAX_TOWN_AP + 2)
		facilities_changed.emit()
		messages.append("★ 금일 마을 행동력(AP) %+d (현재 %d/%d)" % [ap_delta_val, town_ap, MAX_TOWN_AP])

	var lock_days: int = maxi(1, int(opt_data.get("force_policy_days", 1)))
	var f_dir: String = str(opt_data.get("force_work_directive", "")).strip_edges().to_upper()
	if f_dir in ["NORMAL", "OVERTIME", "REST"]:
		forced_directive_key = f_dir
		forced_directive_days = lock_days
		work_directive = f_dir
		facilities_changed.emit()
		var dir_kr := {"NORMAL": "표준 작업", "OVERTIME": "비상 연장 교대", "REST": "구호 및 휴식"}
		messages.append("🔒 강제 작업 명령: [%s] (%d일간 고정)" % [str(dir_kr.get(f_dir, f_dir)), lock_days])

	var f_tax: String = str(opt_data.get("force_tax_policy", "")).strip_edges().to_upper()
	if f_tax in ["LOW", "NORMAL", "HIGH"]:
		forced_tax_key = f_tax
		forced_tax_days = lock_days
		tax_policy = f_tax
		facilities_changed.emit()
		var tax_kr := {"LOW": "저세율", "NORMAL": "표준 세율", "HIGH": "중과세"}
		messages.append("🔒 강제 세율 조례: [%s] (%d일간 고정)" % [str(tax_kr.get(f_tax, f_tax)), lock_days])

	var f_rat: String = str(opt_data.get("force_ration_policy", "")).strip_edges().to_upper()
	if f_rat in ["SPARSE", "NORMAL", "GENEROUS"]:
		forced_ration_key = f_rat
		forced_ration_days = lock_days
		ration_policy = f_rat
		facilities_changed.emit()
		var rat_kr := {"SPARSE": "절식", "NORMAL": "표준 배급", "GENEROUS": "특식"}
		messages.append("🔒 강제 배급 조례: [%s] (%d일간 고정)" % [str(rat_kr.get(f_rat, f_rat)), lock_days])

	var f_sched: String = str(opt_data.get("forced_schedule", "")).strip_edges().to_upper()
	if f_sched == "TOWN_LOCKDOWN":
		forced_schedule_mode = "TOWN_LOCKDOWN"
		facilities_changed.emit()
		messages.append("🔒 강제 일정: 금일 평일 던전 출정이 통제되고 영내 수습·휴식으로 고정됩니다.")

	return {
		"messages": messages,
		"hero": recruited_hero,
		"equip": granted_equip,
		"item": granted_item,
	}


func get_hero_by_uid(uid: int) -> Dictionary:
	for h in hero_roster:
		if int(h.get("uid", -1)) == uid:
			return h
	return {}


func heal_hero(uid: int, amount: int = -1) -> int:
	var hero: Dictionary = get_hero_by_uid(uid)
	if hero.is_empty():
		return 0
	var max_hp: int = roundi(get_effective_stat(hero, "max_hp"))
	var prev_hp: int = int(hero.get("hp", max_hp))
	var was_injured: bool = bool(hero.get("is_critically_injured", false))
	var target_hp: int = max_hp if amount < 0 else mini(max_hp, prev_hp + amount)
	hero["hp"] = target_hp
	if amount < 0:
		var max_mp: int = maxi(0, roundi(get_effective_stat(hero, "max_mana")))
		hero["mana"] = max_mp
	if amount < 0 or target_hp >= max_hp:
		hero["is_critically_injured"] = false
	if target_hp > prev_hp or was_injured != bool(hero.get("is_critically_injured", false)) or amount < 0:
		roster_changed.emit()
	return maxi(0, target_hp - prev_hp)


func set_hero_hp(uid: int, new_hp: int) -> void:
	var hero: Dictionary = get_hero_by_uid(uid)
	if hero.is_empty():
		return
	var max_hp: int = roundi(get_effective_stat(hero, "max_hp"))
	hero["hp"] = clampi(new_hp, 0, max_hp)
	roster_changed.emit()


func restore_hero_mana(uid: int, amount: int = -1) -> int:
	var hero: Dictionary = get_hero_by_uid(uid)
	if hero.is_empty():
		return 0
	var max_mp: int = maxi(0, roundi(get_effective_stat(hero, "max_mana")))
	var prev_mp: int = clampi(int(hero.get("mana", max_mp)), 0, max_mp)
	var target_mp: int = max_mp if amount < 0 else mini(max_mp, prev_mp + amount)
	hero["mana"] = target_mp
	if target_mp != prev_mp:
		roster_changed.emit()
	return maxi(0, target_mp - prev_mp)


func set_hero_mana(uid: int, new_mana: int) -> void:
	var hero: Dictionary = get_hero_by_uid(uid)
	if hero.is_empty():
		return
	var max_mp: int = maxi(0, roundi(get_effective_stat(hero, "max_mana")))
	hero["mana"] = clampi(new_mana, 0, max_mp)
	roster_changed.emit()


func restore_all_roster_mana() -> void:
	for h in hero_roster:
		var max_mp: int = maxi(0, roundi(get_effective_stat(h, "max_mana")))
		h["mana"] = max_mp
	roster_changed.emit()


func is_hero_critically_injured(hero: Dictionary) -> bool:
	if hero.is_empty():
		return false
	return bool(hero.get("is_critically_injured", false))


func set_hero_critically_injured(uid: int, injured: bool, emit_sig: bool = true) -> void:
	var hero: Dictionary = get_hero_by_uid(uid)
	if hero.is_empty():
		return
	hero["is_critically_injured"] = injured
	if emit_sig:
		roster_changed.emit()


func revive_hero(uid: int, hp_ratio: float = 0.30, clear_injury: bool = true) -> int:
	var hero: Dictionary = get_hero_by_uid(uid)
	if hero.is_empty():
		return 0
	var eff_max: int = maxi(1, roundi(get_effective_stat(hero, "max_hp")))
	var rev_hp: int = clampi(maxi(1, roundi(float(eff_max) * hp_ratio)), 1, eff_max)
	if int(hero.get("hp", 0)) <= 0:
		hero["hp"] = rev_hp
	var eff_mp_max: int = maxi(0, roundi(get_effective_stat(hero, "max_mana")))
	hero["mana"] = maxi(int(hero.get("mana", 0)), roundi(float(eff_mp_max) * hp_ratio))
	if clear_injury:
		hero["is_critically_injured"] = false
	roster_changed.emit()
	return int(hero.get("hp", rev_hp))


# ==========================================
# 장비 인벤토리 · 장착 유효성 · 스탯 합산
# ==========================================
const CLASS_ALIAS_MAP: Dictionary = {
	"탱커": ["TANK", "WARRIOR", "KNIGHT", "GUARD", "DEFENDER", "중장", "탱커", "근거리"],
	"근접딜러": ["WARRIOR", "KNIGHT", "MELEE", "GUARD", "근위", "근접딜러", "근거리"],
	"원거리딜러": ["ARCHER", "SNIPER", "RANGER", "RANGED", "저격", "원거리딜러", "원거리"],
	"마법사": ["MAGE", "WIZARD", "SORCERER", "CASTER", "술사", "마법사", "원거리"],
	"힐러": ["HEALER", "PRIEST", "CLERIC", "MEDIC", "의료", "힐러", "원거리"],
	"특수": ["SPECIAL", "ALCHEMIST", "ASSASSIN", "SCOUT", "SPECIALIST", "특수"],
}

const CLASS_GROUP_ALIAS_MAP: Dictionary = {
	"중장": ["TANK", "WARRIOR", "KNIGHT", "GUARD", "DEFENDER", "중장", "탱커", "전사", "기사", "근거리", "전위"],
	"근위": ["WARRIOR", "KNIGHT", "MELEE", "GUARD", "근위", "근접딜러", "전사", "기사", "근거리", "전위"],
	"선봉": ["VANGUARD", "WARRIOR", "KNIGHT", "SCOUT", "MELEE", "선봉", "근접딜러", "전사", "척후", "근거리", "전위", "중위"],
	"특수": ["SPECIAL", "ALCHEMIST", "ASSASSIN", "SCOUT", "RANGER", "SPECIALIST", "특수", "암살자", "척후", "중위"],
	"보조": ["SUPPORT", "SUPPORTER", "ALCHEMIST", "BARD", "특수", "보조", "서포터", "중위"],
	"저격": ["ARCHER", "SNIPER", "RANGER", "RANGED", "저격", "원거리딜러", "궁수", "사수", "원거리", "후위"],
	"술사": ["MAGE", "WIZARD", "SORCERER", "CASTER", "술사", "마법사", "원거리", "후위"],
	"의료": ["HEALER", "PRIEST", "CLERIC", "MEDIC", "의료", "힐러", "사제", "원거리", "후위"],
}


func init_starter_equipment() -> void:
	equipment_inventory.clear()
	next_equip_inst_id = 1
	for eq_id in ["eq_iron_sword", "eq_leather_armor", "eq_swift_charm"]:
		if not DataManager.get_equipment(eq_id).is_empty():
			add_equipment_to_inventory(eq_id, false)
	inventory_changed.emit()


func has_equipment_id_in_inventory(equip_id: String) -> bool:
	if equip_id.is_empty():
		return false
	for item in equipment_inventory:
		if str(item.get("equip_id", "")) == equip_id:
			return true
	return false


func can_obtain_equipment(equip_id: String) -> bool:
	var tpl: Dictionary = DataManager.get_equipment(equip_id)
	if tpl.is_empty():
		return false
	if not is_equipment_research_unlocked(equip_id):
		return false
	if bool(tpl.get("is_named", false)) and has_equipment_id_in_inventory(equip_id):
		return false
	return true


func add_equipment_to_inventory(equip_id: String, emit_sig: bool = true, upgrade_level: int = 0) -> Dictionary:
	if not can_obtain_equipment(equip_id):
		return {}
	var inst: Dictionary = {
		"inst_id": next_equip_inst_id,
		"equip_id": equip_id,
		"upgrade_level": clampi(upgrade_level, 0, MAX_EQUIP_UPGRADE_LEVEL),
		"locked": false,
	}
	next_equip_inst_id += 1
	equipment_inventory.append(inst)
	if emit_sig:
		inventory_changed.emit()
	return inst


func is_equipment_locked(inst_id: int) -> bool:
	var inst: Dictionary = get_equipment_instance(inst_id)
	if inst.is_empty():
		return false
	return bool(inst.get("locked", false))


func set_equipment_locked(inst_id: int, locked: bool) -> bool:
	var inst: Dictionary = get_equipment_instance(inst_id)
	if inst.is_empty():
		return false
	inst["locked"] = locked
	inventory_changed.emit()
	return true


func toggle_equipment_lock(inst_id: int) -> bool:
	var inst: Dictionary = get_equipment_instance(inst_id)
	if inst.is_empty():
		return false
	var next_state: bool = not bool(inst.get("locked", false))
	inst["locked"] = next_state
	inventory_changed.emit()
	return next_state


func get_equipment_upgrade_level(inst_id: int) -> int:
	var inst: Dictionary = get_equipment_instance(inst_id)
	if inst.is_empty():
		return 0
	return clampi(int(inst.get("upgrade_level", 0)), 0, MAX_EQUIP_UPGRADE_LEVEL)


func get_equipment_upgrade_cost(inst_id: int) -> Dictionary:
	var inst: Dictionary = get_equipment_instance(inst_id)
	var tpl: Dictionary = get_equipment_template_for_instance(inst_id)
	if inst.is_empty() or tpl.is_empty():
		return {"gold": 99999, "materials": 99999}
	var cur_lv: int = get_equipment_upgrade_level(inst_id)
	var next_lv: int = cur_lv + 1
	var rarity: String = DataManager.normalize_rarity(tpl.get("rarity", "N"))
	var r_mult_map := {"N": 1.0, "R": 1.6, "SR": 2.3, "SSR": 3.2}
	var r_mult: float = float(r_mult_map.get(rarity, 1.0))
	return {
		"gold": roundi(40.0 * pow(float(next_lv), 1.4) * r_mult),
		"materials": roundi(16.0 * pow(float(next_lv), 1.25) * r_mult),
	}


func can_upgrade_equipment(inst_id: int) -> Dictionary:
	var inst: Dictionary = get_equipment_instance(inst_id)
	if inst.is_empty():
		return {"ok": false, "reason": "장비를 찾을 수 없습니다."}
	var cur_lv: int = get_equipment_upgrade_level(inst_id)
	if cur_lv >= MAX_EQUIP_UPGRADE_LEVEL:
		return {"ok": false, "reason": "최대 제련(+%d)에 도달했습니다." % MAX_EQUIP_UPGRADE_LEVEL}
	var cost: Dictionary = get_equipment_upgrade_cost(inst_id)
	if not can_afford(cost):
		return {"ok": false, "reason": "골드 또는 자재가 부족합니다."}
	return {"ok": true, "cost": cost, "next_level": cur_lv + 1}


func upgrade_equipment(inst_id: int) -> Dictionary:
	var chk: Dictionary = can_upgrade_equipment(inst_id)
	if not bool(chk.get("ok", false)):
		return chk
	var cost: Dictionary = chk["cost"]
	if not spend_resources(cost):
		return {"ok": false, "reason": "자원이 부족합니다."}
	var inst: Dictionary = get_equipment_instance(inst_id)
	var tpl: Dictionary = get_equipment_template_for_instance(inst_id)
	var new_lv: int = clampi(int(inst.get("upgrade_level", 0)) + 1, 1, MAX_EQUIP_UPGRADE_LEVEL)
	inst["upgrade_level"] = new_lv
	var owner_uid: int = get_equipment_owner_uid(inst_id)
	if owner_uid != -1:
		var owner: Dictionary = get_hero_by_uid(owner_uid)
		if not owner.is_empty():
			var eff_max: int = maxi(1, roundi(get_effective_stat(owner, "max_hp")))
			owner["hp"] = clampi(int(owner.get("hp", eff_max)), 0, eff_max)
		roster_changed.emit()
	inventory_changed.emit()
	return {
		"ok": true,
		"name": str(tpl.get("name", "장비")),
		"upgrade_level": new_lv,
		"cost": cost,
	}


func get_equipment_scaled_bonuses(tpl: Dictionary, upgrade_level: int = 0) -> Dictionary:
	var out: Dictionary = {}
	var mult: float = 1.0 + float(clampi(upgrade_level, 0, MAX_EQUIP_UPGRADE_LEVEL)) * EQUIP_UPGRADE_MULT_PER_LEVEL
	var bonuses: Dictionary = tpl.get("stat_bonuses", {})
	for key in DataManager.EQUIP_STAT_KEYS:
		var raw_v: float = float(bonuses.get(key, 0.0))
		if raw_v > 0.0 and upgrade_level > 0:
			if key in ["max_hp", "max_mana", "mana_regen", "ad", "ap", "def", "heal_power", "speed"]:
				out[key] = float(roundi(raw_v * mult))
			else:
				out[key] = raw_v * mult
		else:
			out[key] = raw_v
	return out


func get_equipment_instance(inst_id: int) -> Dictionary:
	for item in equipment_inventory:
		if int(item.get("inst_id", -1)) == inst_id:
			return item
	return {}


func get_equipment_template_for_instance(inst_id: int) -> Dictionary:
	var inst: Dictionary = get_equipment_instance(inst_id)
	if inst.is_empty():
		return {}
	return DataManager.get_equipment(str(inst.get("equip_id", "")))


func get_equipment_owner_uid(inst_id: int) -> int:
	for hero in hero_roster:
		var equipped: Dictionary = hero.get("equipped_items", {})
		for slot in DataManager.SLOT_TYPES:
			var eq_val: Variant = equipped.get(slot, null)
			if eq_val != null and int(eq_val) == inst_id:
				return int(hero.get("uid", -1))
	return -1


## 영웅이 해당 장비를 장착할 수 있는지 검사합니다. (전용 영웅 ID + 직업군 제한)
func can_equip(hero: Dictionary, equipment: Dictionary) -> bool:
	return get_equip_block_reason(hero, equipment).is_empty()


func get_equip_block_reason(hero: Dictionary, equipment: Dictionary) -> String:
	if hero.is_empty() or equipment.is_empty():
		return "유효하지 않은 대상입니다."

	var exclusive_id: String = str(equipment.get("exclusive_hero_id", "")).strip_edges()
	if not exclusive_id.is_empty() and str(hero.get("id", "")) != exclusive_id:
		return "전용 장비 제한 (%s 전용)" % exclusive_id

	var allowed: Array = equipment.get("allowed_classes", [])
	if allowed.is_empty():
		return ""
	for a in allowed:
		if str(a).strip_edges().to_upper() == "ALL":
			return ""

	var hero_sub: String = str(hero.get("sub_class", hero.get("job_class", hero.get("hero_class", "")))).strip_edges()
	var hero_group: String = str(hero.get("class_group", DataManager.get_class_group_for_sub_class(hero_sub))).strip_edges()
	var hero_cat: String = str(hero.get("role_category", "")).strip_edges()
	var hero_aliases: Array = [hero_sub, hero_group, hero_cat]
	for al in CLASS_ALIAS_MAP.get(hero_sub, []):
		hero_aliases.append(al)
	for gal in CLASS_GROUP_ALIAS_MAP.get(hero_group, []):
		hero_aliases.append(gal)

	for raw_req in allowed:
		var req_upper: String = str(raw_req).strip_edges().to_upper()
		if req_upper.is_empty():
			continue
		for alias in hero_aliases:
			var a_str: String = str(alias).strip_edges().to_upper()
			if not a_str.is_empty() and a_str == req_upper:
				return ""

	return "직업군 제한 (%s)" % ", ".join(PackedStringArray(allowed))


func equip_item(hero_uid: int, equip_inst_id: int) -> bool:
	var hero: Dictionary = get_hero_by_uid(hero_uid)
	var eq_tpl: Dictionary = get_equipment_template_for_instance(equip_inst_id)
	if hero.is_empty() or eq_tpl.is_empty():
		return false
	if not can_equip(hero, eq_tpl):
		return false

	var slot_type: String = str(eq_tpl.get("slot_type", "WEAPON"))
	# 다른 영웅이 장착 중이면 해제
	var prev_owner_uid: int = get_equipment_owner_uid(equip_inst_id)
	if prev_owner_uid != -1 and prev_owner_uid != hero_uid:
		unequip_slot(prev_owner_uid, slot_type)

	if not hero.has("equipped_items"):
		hero["equipped_items"] = {"WEAPON": null, "ARMOR": null, "ACCESSORY": null}
	hero["equipped_items"][slot_type] = equip_inst_id

	var eff_max_hp: int = roundi(get_effective_stat(hero, "max_hp"))
	hero["hp"] = clampi(int(hero.get("hp", eff_max_hp)), 0, eff_max_hp)
	var eff_max_mp: int = maxi(0, roundi(get_effective_stat(hero, "max_mana")))
	hero["mana"] = clampi(int(hero.get("mana", eff_max_mp)), 0, eff_max_mp)
	roster_changed.emit()
	inventory_changed.emit()
	return true


func unequip_slot(hero_uid: int, slot_type: String) -> bool:
	var hero: Dictionary = get_hero_by_uid(hero_uid)
	if hero.is_empty():
		return false
	var equipped: Dictionary = hero.get("equipped_items", {})
	if equipped.get(slot_type, null) == null:
		return false
	equipped[slot_type] = null

	var eff_max_hp: int = roundi(get_effective_stat(hero, "max_hp"))
	hero["hp"] = clampi(int(hero.get("hp", eff_max_hp)), 0, eff_max_hp)
	var eff_max_mp: int = maxi(0, roundi(get_effective_stat(hero, "max_mana")))
	hero["mana"] = clampi(int(hero.get("mana", eff_max_mp)), 0, eff_max_mp)
	roster_changed.emit()
	inventory_changed.emit()
	return true


const HERO_DISMISS_REFUND_BY_RARITY: Dictionary = {
	"N": 12,
	"R": 25,
	"SR": 55,
	"SSR": 110,
}

const EQUIP_DISASSEMBLE_REWARDS: Dictionary = {
	"N": {"materials": 8, "gold": 5},
	"R": {"materials": 16, "gold": 12},
	"SR": {"materials": 35, "gold": 25},
	"SSR": {"materials": 70, "gold": 50},
}


func get_hero_dismiss_refund(hero: Dictionary) -> int:
	if hero.is_empty():
		return 0
	var rarity: String = DataManager.normalize_rarity(hero.get("rarity", "N"))
	var base_gold: int = int(HERO_DISMISS_REFUND_BY_RARITY.get(rarity, 12))
	var lv: int = maxi(1, int(hero.get("level", 1)))
	return base_gold + (lv - 1) * 6


func dismiss_hero(hero_uid: int) -> Dictionary:
	if hero_roster.size() <= 1:
		return {"ok": false, "reason": "로스터에 최소 1명의 영웅은 남겨야 합니다."}
	var target_idx: int = -1
	for i in range(hero_roster.size()):
		if int(hero_roster[i].get("uid", -1)) == hero_uid:
			target_idx = i
			break
	if target_idx == -1:
		return {"ok": false, "reason": "전역시킬 영웅을 찾을 수 없습니다."}

	var hero: Dictionary = hero_roster[target_idx]
	var h_name: String = str(hero.get("name", "영웅"))
	var rarity: String = DataManager.normalize_rarity(hero.get("rarity", "N"))
	var gold_refund: int = get_hero_dismiss_refund(hero)

	# 장착 중이던 장비 자동 해제 (equipment_inventory에 인스턴스 그대로 보존)
	var unequipped_cnt: int = 0
	var equipped: Dictionary = hero.get("equipped_items", {})
	for slot in DataManager.SLOT_TYPES:
		if equipped.get(slot, null) != null:
			equipped[slot] = null
			unequipped_cnt += 1

	# 모든 파티 프리셋 슬롯에서 해당 영웅 제거
	for preset in party_presets:
		var slots: Dictionary = preset.get("slots", {})
		for k in slots.keys().duplicate():
			if int(slots[k]) == hero_uid:
				slots.erase(k)

	hero_roster.remove_at(target_idx)
	_sync_dungeon_party_grid_from_preset()
	apply_deltas({"gold": gold_refund})
	roster_changed.emit()
	party_presets_changed.emit()
	if unequipped_cnt > 0:
		inventory_changed.emit()

	return {
		"ok": true,
		"name": h_name,
		"rarity": rarity,
		"gold": gold_refund,
		"unequipped_count": unequipped_cnt,
	}


func get_equipment_disassemble_reward(tpl: Dictionary) -> Dictionary:
	var rarity: String = DataManager.normalize_rarity(tpl.get("rarity", "N"))
	var reward: Dictionary = EQUIP_DISASSEMBLE_REWARDS.get(rarity, EQUIP_DISASSEMBLE_REWARDS["N"])
	return {
		"materials": int(reward.get("materials", 8)),
		"gold": int(reward.get("gold", 5)),
	}


func can_disassemble_equipment(inst_id: int) -> Dictionary:
	var inst: Dictionary = get_equipment_instance(inst_id)
	if inst.is_empty():
		return {"ok": false, "reason": "장비를 찾을 수 없습니다."}
	var tpl: Dictionary = DataManager.get_equipment(str(inst.get("equip_id", "")))
	if tpl.is_empty():
		return {"ok": false, "reason": "장비 데이터가 유효하지 않습니다."}
	if get_equipment_owner_uid(inst_id) != -1:
		return {"ok": false, "reason": "영웅이 장착 중인 장비는 분해할 수 없습니다."}
	if bool(inst.get("locked", false)):
		return {"ok": false, "reason": "잠금 보호된 장비는 분해할 수 없습니다."}
	if bool(tpl.get("is_named", false)) or bool(tpl.get("is_unique", false)) or not str(tpl.get("exclusive_hero_id", "")).strip_edges().is_empty():
		return {"ok": false, "reason": "네임드·유일 전용 장비는 실수 방지를 위해 분해할 수 없습니다."}
	return {"ok": true}


func disassemble_equipment(inst_id: int) -> Dictionary:
	var check: Dictionary = can_disassemble_equipment(inst_id)
	if not bool(check.get("ok", false)):
		return check
	var target_idx: int = -1
	for i in range(equipment_inventory.size()):
		if int(equipment_inventory[i].get("inst_id", -1)) == inst_id:
			target_idx = i
			break
	if target_idx == -1:
		return {"ok": false, "reason": "장비를 찾을 수 없습니다."}

	var tpl: Dictionary = DataManager.get_equipment(str(equipment_inventory[target_idx].get("equip_id", "")))
	var reward: Dictionary = get_equipment_disassemble_reward(tpl)
	equipment_inventory.remove_at(target_idx)
	apply_deltas(reward)
	inventory_changed.emit()

	return {
		"ok": true,
		"name": str(tpl.get("name", "장비")),
		"rarity": DataManager.normalize_rarity(tpl.get("rarity", "N")),
		"materials": int(reward["materials"]),
		"gold": int(reward["gold"]),
	}


func get_hero_equipped_templates(hero: Dictionary) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var equipped: Dictionary = hero.get("equipped_items", {})
	for slot in DataManager.SLOT_TYPES:
		var inst_val: Variant = equipped.get(slot, null)
		if inst_val == null:
			continue
		var tpl: Dictionary = get_equipment_template_for_instance(int(inst_val))
		if not tpl.is_empty():
			out.append(tpl)
	return out


func get_hero_equipment_bonuses(hero: Dictionary) -> Dictionary:
	var totals: Dictionary = {}
	for key in DataManager.EQUIP_STAT_KEYS:
		totals[key] = 0.0
	var equipped: Dictionary = hero.get("equipped_items", {})
	for slot in DataManager.SLOT_TYPES:
		var inst_val: Variant = equipped.get(slot, null)
		if inst_val == null:
			continue
		var inst_id: int = int(inst_val)
		var eq_tpl: Dictionary = get_equipment_template_for_instance(inst_id)
		if eq_tpl.is_empty():
			continue
		var up_lv: int = get_equipment_upgrade_level(inst_id)
		var scaled: Dictionary = get_equipment_scaled_bonuses(eq_tpl, up_lv)
		for key in scaled:
			totals[key] = float(totals.get(key, 0.0)) + float(scaled[key])
	return totals


func get_bulk_dismantle_preview(target_rarities: Array = ["N", "R"]) -> Dictionary:
	var eligible_ids: Array[int] = []
	var n_count: int = 0
	var r_count: int = 0
	var total_materials: int = 0
	var total_gold: int = 0
	var excluded_equipped: int = 0
	var excluded_locked: int = 0
	var excluded_high: int = 0
	var excluded_special: int = 0
	for inst in equipment_inventory:
		var inst_id: int = int(inst.get("inst_id", -1))
		if get_equipment_owner_uid(inst_id) != -1:
			excluded_equipped += 1
			continue
		var tpl: Dictionary = DataManager.get_equipment(str(inst.get("equip_id", "")))
		if tpl.is_empty():
			continue
		var rr: String = DataManager.normalize_rarity(tpl.get("rarity", "N"))
		if not target_rarities.has(rr):
			excluded_high += 1
			continue
		if bool(inst.get("locked", false)):
			excluded_locked += 1
			continue
		var chk: Dictionary = can_disassemble_equipment(inst_id)
		if not bool(chk.get("ok", false)):
			excluded_special += 1
			continue
		var rw: Dictionary = get_equipment_disassemble_reward(tpl)
		eligible_ids.append(inst_id)
		if rr == "N":
			n_count += 1
		elif rr == "R":
			r_count += 1
		total_materials += int(rw["materials"])
		total_gold += int(rw["gold"])
	return {
		"count": eligible_ids.size(),
		"inst_ids": eligible_ids,
		"n_count": n_count,
		"r_count": r_count,
		"materials": total_materials,
		"gold": total_gold,
		"excluded_equipped": excluded_equipped,
		"excluded_locked": excluded_locked,
		"excluded_high": excluded_high,
		"excluded_special": excluded_special,
	}


func disassemble_all_unequipped_low_rarity(target_rarities: Array = ["N", "R"]) -> Dictionary:
	var removed_count: int = 0
	var total_materials: int = 0
	var total_gold: int = 0
	for i in range(equipment_inventory.size() - 1, -1, -1):
		var inst: Dictionary = equipment_inventory[i]
		var inst_id: int = int(inst.get("inst_id", -1))
		if get_equipment_owner_uid(inst_id) != -1:
			continue
		var chk: Dictionary = can_disassemble_equipment(inst_id)
		if not bool(chk.get("ok", false)):
			continue
		var tpl: Dictionary = DataManager.get_equipment(str(inst.get("equip_id", "")))
		var r: String = DataManager.normalize_rarity(tpl.get("rarity", "N"))
		if not target_rarities.has(r):
			continue
		var rw: Dictionary = get_equipment_disassemble_reward(tpl)
		total_materials += int(rw["materials"])
		total_gold += int(rw["gold"])
		equipment_inventory.remove_at(i)
		removed_count += 1
	if removed_count > 0:
		apply_deltas({"materials": total_materials, "gold": total_gold})
		inventory_changed.emit()
	return {
		"count": removed_count,
		"materials": total_materials,
		"gold": total_gold,
	}


## 두 영웅의 장착 장비(무기·방어구·장신구)를 통째로 맞바꿉니다.
## 직업군/전용 제한으로 상대가 착용할 수 없는 장비는 안전하게 가방(미장착)으로 반환됩니다.
func swap_heroes_equipment(uid_a: int, uid_b: int) -> Dictionary:
	if uid_a == uid_b:
		return {"ok": false, "reason": "같은 영웅끼리는 장비를 스왑할 수 없습니다."}
	var hero_a: Dictionary = get_hero_by_uid(uid_a)
	var hero_b: Dictionary = get_hero_by_uid(uid_b)
	if hero_a.is_empty() or hero_b.is_empty():
		return {"ok": false, "reason": "대상 영웅을 찾을 수 없습니다."}
	if not hero_a.has("equipped_items") or typeof(hero_a["equipped_items"]) != TYPE_DICTIONARY:
		hero_a["equipped_items"] = {"WEAPON": null, "ARMOR": null, "ACCESSORY": null}
	if not hero_b.has("equipped_items") or typeof(hero_b["equipped_items"]) != TYPE_DICTIONARY:
		hero_b["equipped_items"] = {"WEAPON": null, "ARMOR": null, "ACCESSORY": null}

	var eq_a: Dictionary = hero_a["equipped_items"]
	var eq_b: Dictionary = hero_b["equipped_items"]
	var old_a: Dictionary = eq_a.duplicate()
	var old_b: Dictionary = eq_b.duplicate()
	var swapped_count: int = 0
	var returned_to_bag: Array[String] = []

	for slot in DataManager.SLOT_TYPES:
		var a_val: Variant = old_a.get(slot, null)
		var b_val: Variant = old_b.get(slot, null)
		eq_a[slot] = null
		eq_b[slot] = null

		if b_val != null:
			var b_id: int = int(b_val)
			var b_tpl: Dictionary = get_equipment_template_for_instance(b_id)
			if not b_tpl.is_empty():
				if can_equip(hero_a, b_tpl):
					eq_a[slot] = b_id
					swapped_count += 1
				else:
					returned_to_bag.append("%s → 가방(%s)" % [str(b_tpl.get("name", "장비")), get_equip_block_reason(hero_a, b_tpl)])

		if a_val != null:
			var a_id: int = int(a_val)
			var a_tpl: Dictionary = get_equipment_template_for_instance(a_id)
			if not a_tpl.is_empty():
				if can_equip(hero_b, a_tpl):
					eq_b[slot] = a_id
					swapped_count += 1
				else:
					returned_to_bag.append("%s → 가방(%s)" % [str(a_tpl.get("name", "장비")), get_equip_block_reason(hero_b, a_tpl)])

	for h in [hero_a, hero_b]:
		var eff_max_hp: int = maxi(1, roundi(get_effective_stat(h, "max_hp")))
		h["hp"] = clampi(int(h.get("hp", eff_max_hp)), 0, eff_max_hp)
		var eff_max_mp: int = maxi(0, roundi(get_effective_stat(h, "max_mana")))
		h["mana"] = clampi(int(h.get("mana", eff_max_mp)), 0, eff_max_mp)

	roster_changed.emit()
	inventory_changed.emit()
	return {
		"ok": true,
		"hero_a_name": str(hero_a.get("name", "영웅 A")),
		"hero_b_name": str(hero_b.get("name", "영웅 B")),
		"swapped_count": swapped_count,
		"returned_to_bag": returned_to_bag,
	}


func _score_equipment_for_hero(hero: Dictionary, inst: Dictionary, tpl: Dictionary) -> float:
	var rarity_scores := {"N": 10.0, "R": 30.0, "SR": 65.0, "SSR": 110.0}
	var r: String = DataManager.normalize_rarity(tpl.get("rarity", "N"))
	var up_lv: int = clampi(int(inst.get("upgrade_level", 0)), 0, MAX_EQUIP_UPGRADE_LEVEL)
	var score: float = float(rarity_scores.get(r, 10.0)) + float(up_lv) * 20.0
	if is_signature_resonance_active(hero, tpl):
		score += 5000.0
	var cg: String = str(hero.get("class_group", ""))
	var sub_c: String = str(hero.get("sub_class", hero.get("job_class", "")))
	var scaled: Dictionary = get_equipment_scaled_bonuses(tpl, up_lv)
	if cg == "의료":
		score += float(scaled.get("heal_power", 0.0)) * 4.0 + float(scaled.get("ap", 0.0)) * 2.2 + float(scaled.get("max_mana", 0.0)) * 0.6 + float(scaled.get("mana_regen", 0.0)) * 2.5 + float(scaled.get("speed", 0.0)) * 2.0 + float(scaled.get("max_hp", 0.0)) * 0.6
	elif cg == "중장":
		score += float(scaled.get("max_hp", 0.0)) * 1.2 + float(scaled.get("def", 0.0)) * 3.5 + float(scaled.get("ad", 0.0)) * 1.0 + float(scaled.get("ap", 0.0)) * (1.2 if sub_c == "성기사" else 0.3)
	elif cg in ["술사", "보조"]:
		score += float(scaled.get("ap", 0.0)) * 3.2 + float(scaled.get("max_mana", 0.0)) * 0.8 + float(scaled.get("mana_regen", 0.0)) * 3.0 + float(scaled.get("dmg_bonus", 0.0)) * 120.0 + float(scaled.get("speed", 0.0)) * 2.0
	else:
		var ad_w: float = float(scaled.get("ad", 0.0)) * 3.0
		var ap_w: float = float(scaled.get("ap", 0.0)) * (2.2 if DataManager.HYBRID_SUB_CLASSES.has(sub_c) else 0.4)
		score += ad_w + ap_w + float(scaled.get("dmg_bonus", 0.0)) * 120.0 + float(scaled.get("crit_rate", 0.0)) * 100.0 + float(scaled.get("speed", 0.0)) * 2.0
	return score


func auto_equip_best_for_hero(uid: int) -> Dictionary:
	var hero: Dictionary = get_hero_by_uid(uid)
	if hero.is_empty():
		return {"equipped_count": 0, "equipped_names": []}
	var equipped_count: int = 0
	var equipped_names: PackedStringArray = []
	for slot_type in DataManager.SLOT_TYPES:
		var best_inst_id: int = -1
		var best_score: float = -99999.0
		var best_name: String = ""
		for inst in equipment_inventory:
			var inst_id: int = int(inst.get("inst_id", -1))
			var owner_uid: int = get_equipment_owner_uid(inst_id)
			if owner_uid != -1 and owner_uid != uid:
				continue
			var tpl: Dictionary = DataManager.get_equipment(str(inst.get("equip_id", "")))
			if tpl.is_empty() or str(tpl.get("slot_type", "")) != slot_type:
				continue
			if not can_equip(hero, tpl):
				continue
			var sc: float = _score_equipment_for_hero(hero, inst, tpl)
			if sc > best_score:
				best_score = sc
				best_inst_id = inst_id
				best_name = str(tpl.get("name", ""))
		if best_inst_id != -1:
			var cur_val: Variant = (hero.get("equipped_items", {}) as Dictionary).get(slot_type, null)
			if cur_val == null or int(cur_val) != best_inst_id:
				if equip_item(uid, best_inst_id):
					equipped_count += 1
					equipped_names.append(best_name)
	return {"equipped_count": equipped_count, "equipped_names": equipped_names}


## 네임드 영웅과 전용 네임드 장비가 짝을 이뤄 공명이 발동되는지 확인합니다.
func is_signature_resonance_active(hero: Dictionary, eq_tpl: Dictionary) -> bool:
	if hero.is_empty() or eq_tpl.is_empty():
		return false
	if not bool(eq_tpl.get("is_named", false)):
		return false
	var hero_id: String = str(hero.get("id", ""))
	var eq_id: String = str(eq_tpl.get("id", ""))
	var sig_id: String = str(hero.get("signature_equip_id", ""))
	var excl_id: String = str(eq_tpl.get("exclusive_hero_id", ""))
	return (not sig_id.is_empty() and sig_id == eq_id) or (not excl_id.is_empty() and excl_id == hero_id)


func get_hero_equipment_passives(hero: Dictionary) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for eq_tpl in get_hero_equipped_templates(hero):
		var eq_name: String = str(eq_tpl.get("name", ""))
		var pid: String = str(eq_tpl.get("passive_skill_id", "")).strip_edges()
		if not pid.is_empty():
			var skill: Dictionary = DataManager.get_skill(pid)
			if not skill.is_empty():
				out.append({
					"equipment_name": eq_name,
					"skill": skill,
					"is_resonance": false,
				})
		if is_signature_resonance_active(hero, eq_tpl):
			var rid: String = str(eq_tpl.get("resonance_skill_id", "")).strip_edges()
			if not rid.is_empty():
				var res_skill: Dictionary = DataManager.get_skill(rid)
				if not res_skill.is_empty():
					out.append({
						"equipment_name": eq_name,
						"skill": res_skill,
						"is_resonance": true,
					})
	return out


# ==========================================
# 영웅 3계층 다중 기질(Temperament) & 실전 이력 시스템
# ==========================================
func get_all_temperaments_dict() -> Dictionary:
	if DataManager != null and not DataManager.temperament_map.is_empty():
		return DataManager.temperament_map
	return TEMPERAMENT_DATA


func get_temperament_info(temp_id: String) -> Dictionary:
	var tid: String = temp_id.strip_edges()
	if tid.is_empty():
		return {}
	if DataManager != null and DataManager.temperament_map.has(tid):
		return DataManager.temperament_map[tid]
	return TEMPERAMENT_DATA.get(tid, {})


func has_incompatible_temperament(existing_ids: Array, candidate_id: String) -> bool:
	var c_info: Dictionary = get_temperament_info(candidate_id)
	if c_info.is_empty():
		return false
	var c_group: String = str(c_info.get("incompatible_group", "")).strip_edges()
	if c_group.is_empty():
		return false
	for raw_id in existing_ids:
		var e_id: String = str(raw_id).strip_edges()
		if e_id.is_empty() or e_id == candidate_id:
			continue
		var e_info: Dictionary = get_temperament_info(e_id)
		if str(e_info.get("incompatible_group", "")).strip_edges() == c_group:
			return true
	return false


func is_hero_temperament_curable(hero: Dictionary, temp_id: String) -> bool:
	var tid: String = temp_id.strip_edges()
	if tid.is_empty() or hero.is_empty():
		return false
	var fixed_arr: Array = hero.get("fixed_temperaments", [])
	if fixed_arr.has(tid):
		return false
	if str(hero.get("account_bonus_trait_id", "")).strip_edges() == tid:
		return false
	var info: Dictionary = get_temperament_info(tid)
	if info.is_empty():
		return false
	if bool(info.get("curable", false)) or str(info.get("origin_type", "INNATE")) == "ACQUIRED":
		return true
	var acq: Array = hero.get("acquired_temperaments", [])
	return acq.has(tid)


func get_hero_curable_temperaments(hero: Dictionary) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if hero.is_empty():
		return out
	for raw_tid in hero.get("temperaments", []):
		var tid: String = str(raw_tid).strip_edges()
		if not is_hero_temperament_curable(hero, tid):
			continue
		var info: Dictionary = get_temperament_info(tid)
		if info.is_empty():
			continue
		var entry: Dictionary = info.duplicate(true)
		var cat: String = str(info.get("category", "MIXED"))
		match cat:
			"NEGATIVE":
				entry["origin_label"] = "후천 트라우마"
			"VETERAN":
				entry["origin_label"] = "후천 경험"
			"POSITIVE":
				entry["origin_label"] = "후천 긍정"
			_:
				entry["origin_label"] = "후천 기질"
		out.append(entry)
	return out


## 영웅이 장착 중인 장비(무기 → 장신구 → 방어구 순)의 유효 속성 목록(무속성 제외)을 반환합니다.
func get_hero_equipped_elements(hero: Dictionary) -> Array[String]:
	var out: Array[String] = []
	if hero.is_empty() or DataManager == null:
		return out
	var eq_map: Dictionary = hero.get("equipped_items", {})
	for slot in ["WEAPON", "ACCESSORY", "ARMOR"]:
		var inst_val: Variant = eq_map.get(slot, null)
		if inst_val == null:
			continue
		var inst: Dictionary = get_equipment_instance(int(inst_val))
		if inst.is_empty():
			continue
		var tpl: Dictionary = DataManager.get_equipment(str(inst.get("equip_id", "")))
		if tpl.is_empty():
			continue
		var elem_id: String = DataManager.normalize_element_id(tpl.get("element", "NONE"), true)
		if elem_id != "NONE" and not out.has(elem_id):
			out.append(elem_id)
	return out


func _fallback_fixed_temperament_for_class(class_group: String, _sub_class: String) -> String:
	match class_group:
		"중장":
			return "temp_pos_ironclad"
		"근위", "선봉":
			return "temp_pos_warlord"
		"저격", "특수":
			return "temp_pos_windrunner"
		"의료":
			return "temp_pos_blessed"
		_:
			return "temp_pos_genius"


func _normalize_service_record(raw: Variant) -> Dictionary:
	var d: Dictionary = raw if typeof(raw) == TYPE_DICTIONARY else {}
	return {
		"defenses_survived": maxi(0, int(d.get("defenses_survived", 0))),
		"dungeon_steps": maxi(0, int(d.get("dungeon_steps", 0))),
		"boss_kills": maxi(0, int(d.get("boss_kills", 0))),
		"near_deaths": maxi(0, int(d.get("near_deaths", 0))),
		"total_kills": maxi(0, int(d.get("total_kills", 0))),
		"total_healed": maxi(0, int(d.get("total_healed", 0))),
		"battles_fought": maxi(0, int(d.get("battles_fought", 0))),
	}


func get_temperaments_by_category(category: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var src: Dictionary = get_all_temperaments_dict()
	for tid in src:
		var t: Dictionary = src[tid]
		if str(t.get("category", "")) == category:
			out.append(t)
	return out


func roll_random_temperament_id(category: String, exclude_ids: Array = [], origin_filter: String = "") -> String:
	var pool: Array[String] = []
	var src: Dictionary = get_all_temperaments_dict()
	var orig_req: String = origin_filter.strip_edges().to_upper()
	for tid in src:
		var t: Dictionary = src[tid]
		if str(t.get("category", "")) != category:
			continue
		if exclude_ids.has(tid):
			continue
		if not orig_req.is_empty():
			var t_orig: String = str(t.get("origin_type", "ACQUIRED" if category in ["VETERAN", "NEGATIVE"] else "INNATE")).strip_edges().to_upper()
			if t_orig != orig_req:
				continue
		if has_incompatible_temperament(exclude_ids, str(tid)):
			continue
		pool.append(str(tid))
	if pool.is_empty():
		return ""
	return pool[randi() % pool.size()]


func get_hero_temperaments_by_category(hero: Dictionary) -> Dictionary:
	var general: Array[String] = []
	var veteran: Array[String] = []
	var negative: Array[String] = []
	for tid in hero.get("temperaments", []):
		var tids: String = str(tid)
		var info: Dictionary = get_temperament_info(tids)
		if info.is_empty():
			continue
		match str(info.get("category", "")):
			"MIXED", "POSITIVE":
				if not general.has(tids):
					general.append(tids)
			"VETERAN":
				if not veteran.has(tids):
					veteran.append(tids)
			"NEGATIVE":
				if not negative.has(tids):
					negative.append(tids)
	return {
		"general": general,
		"veteran": veteran,
		"negative": negative,
	}


func get_hero_temperament_bonuses(hero: Dictionary) -> Dictionary:
	var totals: Dictionary = {
		"max_hp_pct": 0.0,
		"max_mana_pct": 0.0,
		"mana_regen_flat": 0.0,
		"atk_pct": 0.0,
		"ad_pct": 0.0,
		"ap_pct": 0.0,
		"def_pct": 0.0,
		"heal_pct": 0.0,
		"speed_pct": 0.0,
		"speed_flat": 0.0,
		"dmg_bonus": 0.0,
		"crit_rate": 0.0,
		"crit_dmg": 0.0,
		"armor_pen": 0.0,
		"fatigue_mult": 0.0,
		"upkeep_mult": 0.0,
		"loot_gold_mult": 0.0,
		"gold_scale_atk": 0.0,
	}
	for tid in hero.get("temperaments", []):
		var info: Dictionary = get_temperament_info(str(tid))
		if info.is_empty():
			continue
		var stats: Dictionary = info.get("stats", {})
		for k in stats:
			if totals.has(k):
				totals[k] = float(totals[k]) + float(stats[k])
	if float(totals["gold_scale_atk"]) > 0.0:
		var cur_gold: int = get_resource("gold")
		if cur_gold >= 300:
			totals["atk_pct"] = float(totals["atk_pct"]) + 0.15
		elif cur_gold >= 150:
			totals["atk_pct"] = float(totals["atk_pct"]) + 0.07
		elif cur_gold < 50:
			totals["atk_pct"] = float(totals["atk_pct"]) - 0.15
	return totals


func get_hero_fatigue_multiplier(hero: Dictionary) -> float:
	var tb: Dictionary = get_hero_temperament_bonuses(hero)
	var res_pb: Dictionary = get_research_passive_bonuses()
	var fat_red: float = clampf(float(res_pb.get("fatigue_reduce_bonus", 0.0)), 0.0, 0.45)
	var unity_fat_mult: float = 0.85 if is_unity_buff_active() else 1.0
	var fine_food_fat_mult: float = 0.80 if daily_fine_food_expedition_buff else 1.0
	var race_id: String = str(hero.get("race", "human"))
	var r_tpl: Dictionary = DataManager.get_race(race_id) if DataManager != null else {}
	var r_cond: Dictionary = r_tpl.get("conditional_modifiers", {}) if typeof(r_tpl.get("conditional_modifiers", {})) == TYPE_DICTIONARY else {}
	var race_fat_bonus: float = float(r_cond.get("fatigue_mult_bonus", 0.0))
	return maxf(0.35, (1.0 + float(tb.get("fatigue_mult", 0.0)) + race_fat_bonus) * (1.0 - fat_red) * unity_fat_mult * fine_food_fat_mult)


func add_hero_temperament(uid_or_hero: Variant, temp_id: String, emit_change: bool = true, mark_acquired: bool = false) -> Dictionary:
	var hero: Dictionary = uid_or_hero if typeof(uid_or_hero) == TYPE_DICTIONARY else get_hero_by_uid(int(uid_or_hero))
	if hero.is_empty():
		return {"added": false, "reason": "NO_HERO"}
	var info: Dictionary = get_temperament_info(temp_id)
	if info.is_empty():
		return {"added": false, "reason": "INVALID_ID"}

	if not hero.has("temperaments") or typeof(hero.get("temperaments")) != TYPE_ARRAY:
		hero["temperaments"] = []
	var t_list: Array = hero["temperaments"]
	if t_list.has(temp_id):
		return {"added": false, "reason": "DUPLICATE"}
	if has_incompatible_temperament(t_list, temp_id):
		return {"added": false, "reason": "INCOMPATIBLE"}

	var cat: String = str(info.get("category", ""))
	var grouped: Dictionary = get_hero_temperaments_by_category(hero)
	if cat == "MIXED" or cat == "POSITIVE":
		if bool(hero.get("lock_general_temperaments", false)) and not mark_acquired:
			return {"added": false, "reason": "LOCKED"}
		if (grouped["general"] as Array).size() >= MAX_GENERAL_TEMPERAMENTS:
			return {"added": false, "reason": "FULL"}
	elif cat == "VETERAN":
		if (grouped["veteran"] as Array).size() >= MAX_VETERAN_TEMPERAMENTS:
			return {"added": false, "reason": "VETERAN_FULL"}
	elif cat == "NEGATIVE":
		if (grouped["negative"] as Array).size() >= MAX_NEGATIVE_TEMPERAMENTS:
			return {"added": false, "reason": "NEGATIVE_FULL"}

	t_list.append(temp_id)
	var is_acq: bool = mark_acquired or str(info.get("origin_type", "INNATE")) == "ACQUIRED" or bool(info.get("curable", false))
	if is_acq:
		if not hero.has("acquired_temperaments") or typeof(hero.get("acquired_temperaments")) != TYPE_ARRAY:
			hero["acquired_temperaments"] = []
		var acq_list: Array = hero["acquired_temperaments"]
		if not acq_list.has(temp_id):
			acq_list.append(temp_id)

	# 최대 체력·마나 기질 변동 시 현재 HP/MP 상한 보정
	var eff_max: int = maxi(1, roundi(get_effective_stat(hero, "max_hp")))
	hero["hp"] = clampi(int(hero.get("hp", eff_max)), 0, eff_max)
	var eff_mp: int = maxi(0, roundi(get_effective_stat(hero, "max_mana")))
	hero["mana"] = clampi(int(hero.get("mana", eff_mp)), 0, eff_mp)
	if emit_change:
		roster_changed.emit()
	return {"added": true, "reason": "OK", "temperament": info}


func grant_random_general_temperament(uid: int, positive_chance: float = 0.08) -> String:
	var hero: Dictionary = get_hero_by_uid(uid)
	if hero.is_empty() or bool(hero.get("lock_general_temperaments", false)):
		return ""
	var grouped: Dictionary = get_hero_temperaments_by_category(hero)
	if (grouped["general"] as Array).size() >= MAX_GENERAL_TEMPERAMENTS:
		return ""
	var cur_list: Array = hero.get("temperaments", [])
	var cat: String = "POSITIVE" if randf() < positive_chance else "MIXED"
	var picked: String = roll_random_temperament_id(cat, cur_list)
	if picked.is_empty():
		picked = roll_random_temperament_id("MIXED" if cat == "POSITIVE" else "POSITIVE", cur_list)
	if picked.is_empty():
		return ""
	var res: Dictionary = add_hero_temperament(hero, picked, true, true)
	return picked if bool(res.get("added", false)) else ""


func grant_random_negative_temperament(uid: int) -> String:
	var hero: Dictionary = get_hero_by_uid(uid)
	if hero.is_empty():
		return ""
	var grouped: Dictionary = get_hero_temperaments_by_category(hero)
	if (grouped["negative"] as Array).size() >= MAX_NEGATIVE_TEMPERAMENTS:
		return ""
	var cur_list: Array = hero.get("temperaments", [])
	# 전투/피로 후유증은 반드시 후천(ACQUIRED) 트라우마에서만 추첨 (선천 결함 '사치스러운' 제외)
	var picked: String = roll_random_temperament_id("NEGATIVE", cur_list, "ACQUIRED")
	if picked.is_empty():
		return ""
	var res: Dictionary = add_hero_temperament(hero, picked, true, true)
	return picked if bool(res.get("added", false)) else ""


## 후천적으로 획득한 기질(트라우마·경험·후천 긍정 등) 1개를 지정하여 치료(제거)합니다.
func cure_hero_temperament_by_id(uid: int, temp_id: String, cost: Dictionary = TRAUMA_CURE_COST) -> Dictionary:
	var hero: Dictionary = get_hero_by_uid(uid)
	if hero.is_empty():
		return {"cured": false, "reason": "NO_HERO"}
	var target_tid: String = temp_id.strip_edges()
	var t_list: Array = hero.get("temperaments", [])
	if target_tid.is_empty() or not t_list.has(target_tid):
		return {"cured": false, "reason": "NOT_FOUND"}
	if not is_hero_temperament_curable(hero, target_tid):
		return {"cured": false, "reason": "INNATE_LOCKED"}
	if not cost.is_empty() and not spend_resources(cost):
		return {"cured": false, "reason": "NO_RESOURCES"}

	t_list.erase(target_tid)
	if hero.has("acquired_temperaments") and typeof(hero.get("acquired_temperaments")) == TYPE_ARRAY:
		(hero["acquired_temperaments"] as Array).erase(target_tid)
	var eff_max: int = maxi(1, roundi(get_effective_stat(hero, "max_hp")))
	hero["hp"] = clampi(int(hero.get("hp", eff_max)), 0, eff_max)
	var eff_mp: int = maxi(0, roundi(get_effective_stat(hero, "max_mana")))
	hero["mana"] = clampi(int(hero.get("mana", eff_mp)), 0, eff_mp)
	roster_changed.emit()
	return {
		"cured": true,
		"reason": "OK",
		"removed_id": target_tid,
		"removed_name": str(get_temperament_info(target_tid).get("name", target_tid)),
	}


func cure_hero_negative_temperament(uid: int, cost: Dictionary = TRAUMA_CURE_COST) -> Dictionary:
	var hero: Dictionary = get_hero_by_uid(uid)
	if hero.is_empty():
		return {"cured": false, "reason": "NO_HERO"}
	var curables: Array[Dictionary] = get_hero_curable_temperaments(hero)
	if curables.is_empty():
		return {"cured": false, "reason": "NO_TRAUMA"}
	var target_tid: String = ""
	for c in curables:
		if str(c.get("category", "")) == "NEGATIVE":
			target_tid = str(c.get("id", ""))
			break
	if target_tid.is_empty():
		target_tid = str(curables[0].get("id", ""))
	return cure_hero_temperament_by_id(uid, target_tid, cost)


func reroll_hero_general_temperament(uid: int, cost: Dictionary = TEMPERAMENT_RERANDOM_COST) -> Dictionary:
	var hero: Dictionary = get_hero_by_uid(uid)
	if hero.is_empty():
		return {"ok": false, "reason": "NO_HERO"}
	if bool(hero.get("lock_general_temperaments", false)):
		return {"ok": false, "reason": "고정 기질이 잠긴 네임드·특수 영웅은 교정할 수 없습니다."}
	if not cost.is_empty() and not spend_resources(cost):
		return {"ok": false, "reason": "NO_RESOURCES"}

	var grouped: Dictionary = get_hero_temperaments_by_category(hero)
	var gens: Array = grouped["general"]
	var t_list: Array = hero.get("temperaments", [])
	var removed_name: String = ""
	if not gens.is_empty():
		var remove_idx: int = randi() % gens.size()
		var remove_id: String = str(gens[remove_idx])
		removed_name = str(get_temperament_info(remove_id).get("name", remove_id))
		t_list.erase(remove_id)

	var exclude: Array = t_list.duplicate()
	var cat_pick: String = "POSITIVE" if randf() < 0.15 else "MIXED"
	var added_id: String = roll_random_temperament_id(cat_pick, exclude)
	if added_id.is_empty():
		added_id = roll_random_temperament_id("MIXED" if cat_pick == "POSITIVE" else "POSITIVE", exclude)
	var added_info: Dictionary = {}
	if not added_id.is_empty():
		t_list.append(added_id)
		added_info = get_temperament_info(added_id)

	var eff_max: int = maxi(1, roundi(get_effective_stat(hero, "max_hp")))
	hero["hp"] = clampi(int(hero.get("hp", eff_max)), 0, eff_max)
	roster_changed.emit()
	return {
		"ok": true,
		"removed_name": removed_name,
		"added_id": added_id,
		"added_name": str(added_info.get("name", added_id)),
		"added_summary": str(added_info.get("summary", "")),
	}


func get_veteran_temperament_progress(hero: Dictionary) -> Array[Dictionary]:
	var svc: Dictionary = hero.get("service_record", {})
	var t_list: Array = hero.get("temperaments", [])
	var defs: Array[Array] = [
		["temp_vet_wall_familiar", "방어참전", int(svc.get("defenses_survived", 0)), 4],
		["temp_vet_night_march", "던전이동", int(svc.get("dungeon_steps", 0)), 30],
		["temp_vet_vital_spot", "처치", int(svc.get("total_kills", 0)), 25],
		["temp_vet_first_aid", "누적치유", int(svc.get("total_healed", 0)), 180],
		["temp_vet_giant_slayer", "보스처치", int(svc.get("boss_kills", 0)), 2],
		["temp_vet_tenacious_life", "기적생환", int(svc.get("near_deaths", 0)), 1],
		["temp_vet_worn_weapon", "실전참전", int(svc.get("battles_fought", 0)), 8],
		["temp_vet_mana_control", "실전참전", int(svc.get("battles_fought", 0)), 12],
	]
	var out: Array[Dictionary] = []
	for d in defs:
		var vid: String = str(d[0])
		var label: String = str(d[1])
		var cur: int = int(d[2])
		var req: int = int(d[3])
		var unlocked: bool = t_list.has(vid)
		var vname: String = str(get_temperament_info(vid).get("name", vid))
		out.append({
			"id": vid,
			"name": vname,
			"unlocked": unlocked,
			"current": mini(cur, req),
			"required": req,
			"progress_text": "%s: %s %d/%d" % [vname, label, mini(cur, req), req],
		})
	return out


## 전투 중 치명타/죽음(HP 0) 도달 시 기적적 생환 확률 판정 (기본 45% + 사기 보정)
func roll_miracle_survival(_hero_uid: int = -1) -> bool:
	if miracle_survival_rate_override >= 0.0:
		return randf() < clampf(miracle_survival_rate_override, 0.0, 1.0)
	var morale_bonus: float = clampf(float(citizen_morale - 50) / 200.0, -0.15, 0.25)
	var chance: float = clampf(0.45 + morale_bonus, 0.15, 0.80)
	return randf() < chance


func record_hero_service(uid: int, deltas: Dictionary, emit_change: bool = true) -> Array[String]:
	var unlocked_ids: Array[String] = []
	var hero: Dictionary = get_hero_by_uid(uid)
	if hero.is_empty():
		return unlocked_ids
	if not hero.has("service_record") or typeof(hero.get("service_record")) != TYPE_DICTIONARY:
		hero["service_record"] = _normalize_service_record({})
	var svc: Dictionary = hero["service_record"]
	for key in ["defenses_survived", "dungeon_steps", "boss_kills", "near_deaths", "total_kills", "total_healed", "battles_fought"]:
		var d: int = int(deltas.get(key, 0))
		if d > 0:
			svc[key] = int(svc.get(key, 0)) + d

	unlocked_ids = _evaluate_veteran_temperaments(hero, false)
	if emit_change and (not unlocked_ids.is_empty()):
		roster_changed.emit()
	return unlocked_ids


func record_party_service(deltas: Dictionary) -> Array[Dictionary]:
	var unlocked_reports: Array[Dictionary] = []
	for hero in get_deployable_party_heroes():
		var uid: int = int(hero.get("uid", -1))
		if uid <= 0:
			continue
		var new_vets: Array[String] = record_hero_service(uid, deltas, false)
		for vid in new_vets:
			unlocked_reports.append({
				"uid": uid,
				"hero_name": str(hero.get("name", "영웅")),
				"temp_id": vid,
				"temp_name": str(get_temperament_info(vid).get("name", vid)),
				"summary": str(get_temperament_info(vid).get("summary", "")),
			})
	if not unlocked_reports.is_empty():
		roster_changed.emit()
	return unlocked_reports


func _evaluate_veteran_temperaments(hero: Dictionary, emit_change: bool = false) -> Array[String]:
	var unlocked: Array[String] = []
	var grouped: Dictionary = get_hero_temperaments_by_category(hero)
	if (grouped["veteran"] as Array).size() >= MAX_VETERAN_TEMPERAMENTS:
		return unlocked
	var svc: Dictionary = hero.get("service_record", {})
	var checks: Array[Array] = [
		["temp_vet_wall_familiar", int(svc.get("defenses_survived", 0)) >= 4],
		["temp_vet_night_march", int(svc.get("dungeon_steps", 0)) >= 30],
		["temp_vet_vital_spot", int(svc.get("total_kills", 0)) >= 25],
		["temp_vet_first_aid", int(svc.get("total_healed", 0)) >= 180 or int(svc.get("battles_fought", 0)) >= 10],
		["temp_vet_giant_slayer", int(svc.get("boss_kills", 0)) >= 2],
		["temp_vet_tenacious_life", int(svc.get("near_deaths", 0)) >= 1],
		["temp_vet_worn_weapon", int(svc.get("battles_fought", 0)) >= 8],
		["temp_vet_mana_control", int(svc.get("battles_fought", 0)) >= 12],
	]
	for pair in checks:
		if (get_hero_temperaments_by_category(hero)["veteran"] as Array).size() >= MAX_VETERAN_TEMPERAMENTS:
			break
		var vid: String = str(pair[0])
		var cond: bool = bool(pair[1])
		if cond and not (hero.get("temperaments", []) as Array).has(vid):
			var res: Dictionary = add_hero_temperament(hero, vid, false, true)
			if bool(res.get("added", false)):
				unlocked.append(vid)
	if emit_change and not unlocked.is_empty():
		roster_changed.emit()
	return unlocked


func format_temperament_summary_text(hero: Dictionary) -> String:
	var tb: Dictionary = get_hero_temperament_bonuses(hero)
	var parts: PackedStringArray = []
	if absf(float(tb["max_hp_pct"])) > 0.001:
		parts.append("HP %+d%%" % roundi(float(tb["max_hp_pct"]) * 100.0))
	if absf(float(tb["max_mana_pct"])) > 0.001:
		parts.append("MP %+d%%" % roundi(float(tb["max_mana_pct"]) * 100.0))
	if absf(float(tb["mana_regen_flat"])) > 0.05:
		parts.append("MP재생 %+d" % roundi(float(tb["mana_regen_flat"])))
	if absf(float(tb["atk_pct"])) > 0.001:
		parts.append("AD/AP %+d%%" % roundi(float(tb["atk_pct"]) * 100.0))
	if absf(float(tb["ad_pct"])) > 0.001:
		parts.append("AD %+d%%" % roundi(float(tb["ad_pct"]) * 100.0))
	if absf(float(tb["ap_pct"])) > 0.001:
		parts.append("AP %+d%%" % roundi(float(tb["ap_pct"]) * 100.0))
	if absf(float(tb["def_pct"])) > 0.001:
		parts.append("DEF %+d%%" % roundi(float(tb["def_pct"]) * 100.0))
	if absf(float(tb["heal_pct"])) > 0.001:
		parts.append("HEAL %+d%%" % roundi(float(tb["heal_pct"]) * 100.0))
	if absf(float(tb["speed_pct"])) > 0.001:
		parts.append("SPD %+d%%" % roundi(float(tb["speed_pct"]) * 100.0))
	if absf(float(tb["speed_flat"])) > 0.05:
		parts.append("SPD %+d" % roundi(float(tb["speed_flat"])))
	if absf(float(tb["crit_rate"])) > 0.001:
		parts.append("치명 %+d%%" % roundi(float(tb["crit_rate"]) * 100.0))
	if absf(float(tb["crit_dmg"])) > 0.001:
		parts.append("치명피해 %+d%%" % roundi(float(tb["crit_dmg"]) * 100.0))
	if absf(float(tb["dmg_bonus"])) > 0.001:
		parts.append("피해증가 %+d%%" % roundi(float(tb["dmg_bonus"]) * 100.0))
	if absf(float(tb["armor_pen"])) > 0.001:
		parts.append("방관 %+d%%" % roundi(float(tb["armor_pen"]) * 100.0))
	if absf(float(tb["fatigue_mult"])) > 0.001:
		parts.append("피로누적 %+d%%" % roundi(float(tb["fatigue_mult"]) * 100.0))
	if absf(float(tb.get("upkeep_mult", 0.0))) > 0.001:
		parts.append("급여 %+d%%" % roundi(float(tb["upkeep_mult"]) * 100.0))
	if absf(float(tb.get("loot_gold_mult", 0.0))) > 0.001:
		parts.append("전리품골드 %+d%%" % roundi(float(tb["loot_gold_mult"]) * 100.0))
	return ", ".join(parts) if not parts.is_empty() else "변동 없음"


# ==========================================
# 종족 (Race) 패시브 특성 계산 헬퍼 (data/races.json 데이터 드리븐)
# ==========================================
func get_hero_race_id(hero_or_tpl: Dictionary) -> String:
	var raw_r: String = str(hero_or_tpl.get("race", "")).strip_edges()
	if not raw_r.is_empty():
		return DataManager.normalize_race_id(raw_r)
	var hid: String = str(hero_or_tpl.get("id", hero_or_tpl.get("hero_id", ""))).strip_edges()
	if not hid.is_empty():
		var tpl: Dictionary = DataManager.get_hero_template(hid)
		if not tpl.is_empty():
			return DataManager.normalize_race_id(tpl.get("race", "human"))
	return "human"


func get_hero_race_data(hero_or_tpl: Dictionary) -> Dictionary:
	return DataManager.get_race(get_hero_race_id(hero_or_tpl))


func get_hero_race_name(hero_or_tpl: Dictionary) -> String:
	return DataManager.get_race_name(get_hero_race_id(hero_or_tpl))


func get_hero_race_badge_color(hero_or_tpl: Dictionary) -> Color:
	return DataManager.get_race_badge_color(get_hero_race_id(hero_or_tpl))


func get_hero_race_stat_modifiers(hero_or_tpl: Dictionary) -> Dictionary:
	var rdata: Dictionary = get_hero_race_data(hero_or_tpl)
	var sm: Dictionary = rdata.get("stat_modifiers", {})
	var cm: Dictionary = rdata.get("conditional_modifiers", {})
	var morale_th: int = int(cm.get("high_morale_threshold", 0))
	var morale_pct: float = float(cm.get("high_morale_all_stats_pct", 0.0))
	var morale_active: bool = (morale_th > 0 and morale_pct > 0.0 and citizen_morale >= morale_th)
	var all_pct: float = morale_pct if morale_active else 0.0
	return {
		"max_hp_pct": float(sm.get("max_hp_pct", 0.0)) + all_pct,
		"max_mana_pct": float(sm.get("max_mana_pct", 0.0)) + all_pct,
		"ad_pct": float(sm.get("ad_pct", 0.0)) + all_pct,
		"ap_pct": float(sm.get("ap_pct", 0.0)) + all_pct,
		"def_pct": float(sm.get("def_pct", 0.0)) + all_pct,
		"heal_pct": all_pct,
		"speed_flat": clampf(float(sm.get("speed_flat", 0)), -1.0, 1.0),
		"speed_morale_pct": all_pct,
		"high_morale_active": morale_active,
	}


func get_hero_exp_gain_mult(hero: Dictionary) -> float:
	var cm: Dictionary = get_hero_race_data(hero).get("conditional_modifiers", {})
	return maxf(0.1, 1.0 + float(cm.get("exp_gain_pct", 0.0)))


func get_hero_inn_heal_cost_mult(hero: Dictionary) -> float:
	var cm: Dictionary = get_hero_race_data(hero).get("conditional_modifiers", {})
	return maxf(0.5, 1.0 + float(cm.get("inn_heal_cost_pct", 0.0)))


func get_unit_status_resist_chance(unit_or_hero: Dictionary, effect_id: String) -> float:
	if unit_or_hero.is_empty():
		return 0.0
	if not unit_or_hero.has("race") and int(unit_or_hero.get("hero_uid", -1)) <= 0 and not unit_or_hero.has("uid"):
		return 0.0
	var cm: Dictionary = get_hero_race_data(unit_or_hero).get("conditional_modifiers", {})
	var sr: Dictionary = cm.get("status_resist", {})
	return clampf(float(sr.get(effect_id.strip_edges().to_upper(), 0.0)), 0.0, 0.80)


func get_unit_low_hp_damage_mult(unit: Dictionary) -> float:
	if unit.is_empty():
		return 1.0
	if not unit.has("race") and int(unit.get("hero_uid", -1)) <= 0 and not unit.has("uid"):
		return 1.0
	var cm: Dictionary = get_hero_race_data(unit).get("conditional_modifiers", {})
	var th: float = float(cm.get("low_hp_threshold", 0.0))
	var bonus: float = float(cm.get("low_hp_dmg_bonus_pct", 0.0))
	if th <= 0.0 or bonus <= 0.0:
		return 1.0
	var max_hp: float = maxf(1.0, float(unit.get("max_hp", 1)))
	var cur_hp: float = float(unit.get("hp", max_hp))
	if cur_hp > 0.0 and (cur_hp / max_hp) <= th + 0.0001:
		return 1.0 + bonus
	return 1.0


## 전투 씬에 넘기기 위해 장비/피로도를 제외하고 영웅 기본 스탯 + 종족 + 기질 보정만 반영한 값을 반환합니다.
func get_hero_base_with_temperament(hero: Dictionary, stat_name: String) -> float:
	if hero.is_empty():
		return 0.0
	var tb: Dictionary = get_hero_temperament_bonuses(hero)
	var rm: Dictionary = get_hero_race_stat_modifiers(hero)
	var base_val: float = float(hero.get(stat_name, 0.0))
	match stat_name:
		"max_hp":
			return maxf(1.0, base_val * maxf(0.20, 1.0 + float(tb["max_hp_pct"]) + float(rm["max_hp_pct"])))
		"max_mana":
			var mp_b: float = float(hero.get("max_mana", 80))
			return maxf(0.0, mp_b * maxf(0.20, 1.0 + float(tb["max_mana_pct"]) + float(rm["max_mana_pct"])))
		"mana_regen":
			var reg_b: float = float(hero.get("mana_regen", 12))
			return maxf(0.0, reg_b + float(tb["mana_regen_flat"]))
		"ad":
			var ad_b: float = float(hero.get("ad", hero.get("atk", 15)))
			return maxf(1.0, ad_b * maxf(0.10, 1.0 + float(tb["atk_pct"]) + float(tb["ad_pct"]) + float(rm["ad_pct"])))
		"ap":
			var ap_b: float = float(hero.get("ap", hero.get("atk", 15)))
			return maxf(1.0, ap_b * maxf(0.10, 1.0 + float(tb["atk_pct"]) + float(tb["ap_pct"]) + float(rm["ap_pct"])))
		"atk":
			return maxf(get_hero_base_with_temperament(hero, "ad"), get_hero_base_with_temperament(hero, "ap"))
		"def":
			return maxf(0.0, base_val * maxf(0.0, 1.0 + float(tb["def_pct"]) + float(rm["def_pct"])))
		"heal_power":
			return maxf(0.0, base_val * maxf(0.10, 1.0 + float(tb["heal_pct"]) + float(rm["heal_pct"])))
		"speed":
			var race_spd: float = float(rm["speed_flat"])
			var race_base_spd: float = base_val
			if race_spd < -0.001:
				race_base_spd = maxf(5.0, base_val + race_spd)
			elif race_spd > 0.001:
				race_base_spd = base_val + race_spd
			var out_spd: float = (race_base_spd + float(tb["speed_flat"])) * maxf(0.15, 1.0 + float(tb["speed_pct"]) + float(rm["speed_morale_pct"]))
			return maxf(5.0, out_spd) if race_spd < -0.001 else maxf(1.0, out_spd)
		"dmg_bonus":
			return base_val + float(tb["dmg_bonus"])
		"crit_rate":
			return clampf(base_val + float(tb["crit_rate"]), 0.0, 1.0)
		"crit_dmg":
			return maxf(1.0, base_val + float(tb["crit_dmg"]))
		"armor_pen":
			return clampf(base_val + float(tb["armor_pen"]), 0.0, 1.0)
		_:
			return base_val


## 영웅의 기본 스탯 + 종족 보정 + 기질 보정 + 장착 장비 stat_bonuses + 장비 패시브(SELF 버프) + 연구 보너스를 합산한 최종 유효 스탯을 반환합니다.
func get_effective_stat(hero: Dictionary, stat_name: String) -> float:
	if hero.is_empty():
		return 0.0
	if stat_name == "atk":
		return maxf(get_effective_stat(hero, "ad"), get_effective_stat(hero, "ap"))
	var eq_bonuses: Dictionary = get_hero_equipment_bonuses(hero)
	var tb: Dictionary = get_hero_temperament_bonuses(hero)
	var rm: Dictionary = get_hero_race_stat_modifiers(hero)
	var res_pb: Dictionary = get_research_passive_bonuses()
	var hero_raw_val: float = float(hero.get(stat_name, 0.0))
	if stat_name == "ad":
		hero_raw_val = float(hero.get("ad", hero.get("atk", 15)))
	elif stat_name == "ap":
		hero_raw_val = float(hero.get("ap", hero.get("atk", 15)))
	elif stat_name == "max_mana":
		hero_raw_val = float(hero.get("max_mana", 80))
	elif stat_name == "mana_regen":
		hero_raw_val = float(hero.get("mana_regen", 12)) + float(res_pb.get("mana_regen_bonus", 0.0))
	elif stat_name == "speed":
		var r_spd: float = float(rm["speed_flat"])
		if r_spd < -0.001:
			hero_raw_val = maxf(5.0, hero_raw_val + r_spd)
		elif r_spd > 0.001:
			hero_raw_val = hero_raw_val + r_spd
	var base_val: float = hero_raw_val + float(eq_bonuses.get(stat_name, 0.0))

	# 장비의 passive_skill_id 중 SELF 즉시 스탯 버프 반영
	var pct_add: float = 0.0
	var flat_add: float = 0.0
	var mult_factor: float = 1.0
	for entry in get_hero_equipment_passives(hero):
		var skill: Dictionary = entry["skill"]
		for eff in skill.get("effects", []):
			var scope: String = str(eff.get("target_scope", "SELF"))
			if scope != "SELF" and scope != "ALL_ALLIES":
				continue
			var etype: String = str(eff.get("effect_type", ""))
			var mult: float = float(eff.get("multiplier", 0.0))
			match stat_name:
				"ad":
					if etype == "BUFF_AD" or etype == "BUFF_ATK":
						pct_add += mult
				"ap":
					if etype == "BUFF_AP" or etype == "BUFF_ATK":
						pct_add += mult
				"mana_regen":
					if etype == "BUFF_MANA_REGEN":
						flat_add += mult
				"def":
					if etype == "BUFF_DEF":
						pct_add += mult
				"speed":
					if etype == "BUFF_SPEED":
						pct_add += mult
				"dmg_bonus":
					if etype == "BUFF_DMG_BONUS":
						flat_add += mult
				"crit_rate":
					if etype == "BUFF_CRIT_RATE":
						flat_add += mult
				"crit_dmg":
					if etype == "BUFF_CRIT_DMG":
						flat_add += mult
				"armor_pen":
					if etype == "BUFF_ARMOR_PEN":
						flat_add += mult
				"final_dmg_mult":
					if etype == "BUFF_FINAL_DMG":
						mult_factor *= maxf(0.1, 1.0 + mult)

	var fatigue_mult: float = 0.85 if is_hero_tired(hero) else 1.0
	var fine_buff_mult: float = 1.08 if daily_fine_food_expedition_buff else 1.0

	match stat_name:
		"max_hp":
			return maxf(1.0, base_val * maxf(0.20, 1.0 + float(tb["max_hp_pct"]) + float(rm["max_hp_pct"])) * fine_buff_mult)
		"max_mana":
			return maxf(0.0, base_val * maxf(0.20, 1.0 + float(tb["max_mana_pct"]) + float(rm["max_mana_pct"]) + float(res_pb.get("max_mana_pct_bonus", 0.0))))
		"mana_regen":
			return maxf(0.0, base_val + flat_add + float(tb["mana_regen_flat"]))
		"ad":
			return maxf(1.0, base_val * maxf(0.1, 1.0 + pct_add + float(tb["atk_pct"]) + float(tb["ad_pct"]) + float(rm["ad_pct"])) * fatigue_mult * fine_buff_mult)
		"ap":
			return maxf(1.0, base_val * maxf(0.1, 1.0 + pct_add + float(tb["atk_pct"]) + float(tb["ap_pct"]) + float(rm["ap_pct"])) * fatigue_mult * fine_buff_mult)
		"def":
			return maxf(0.0, base_val * maxf(0.0, 1.0 + pct_add + float(tb["def_pct"]) + float(rm["def_pct"])) * fine_buff_mult)
		"heal_power":
			return maxf(0.0, base_val * maxf(0.1, 1.0 + pct_add + float(tb["heal_pct"]) + float(rm["heal_pct"])) * fine_buff_mult)
		"speed":
			var eff_spd_raw: float = (base_val + float(tb["speed_flat"])) * maxf(0.15, 1.0 + pct_add + float(tb["speed_pct"]) + float(rm["speed_morale_pct"])) * fatigue_mult * fine_buff_mult
			if float(rm["speed_flat"]) < -0.001:
				return maxf(5.0, eff_spd_raw)
			return maxf(1.0, eff_spd_raw)
		"dmg_bonus":
			return base_val + flat_add + float(tb["dmg_bonus"])
		"crit_rate":
			return clampf(base_val + flat_add + float(tb["crit_rate"]), 0.0, 1.0)
		"crit_dmg":
			return maxf(1.0, base_val + flat_add + float(tb["crit_dmg"]))
		"armor_pen":
			return clampf(base_val + flat_add + float(tb["armor_pen"]), 0.0, 1.0)
		"final_dmg_mult":
			return maxf(0.1, base_val * mult_factor)
		_:
			return base_val + flat_add


# --- 영웅 피로도 (0 = 최상, >= 80 지침, 100 = 탈진) ---
func is_hero_tired(hero: Dictionary) -> bool:
	var f: int = int(hero.get("fatigue", 0))
	return f >= FATIGUE_TIRED_THRESHOLD and f < MAX_FATIGUE


func is_hero_exhausted(hero: Dictionary) -> bool:
	return int(hero.get("fatigue", 0)) >= MAX_FATIGUE


func get_hero_fatigue_state_label(hero: Dictionary) -> String:
	var f: int = int(hero.get("fatigue", 0))
	if f >= MAX_FATIGUE:
		return "탈진"
	if f >= FATIGUE_TIRED_THRESHOLD:
		return "지침"
	if f >= 50:
		return "피곤"
	return "양호"


func _check_exhaustion_trauma(hero: Dictionary, prev_f: int, next_f: int) -> String:
	if prev_f < MAX_FATIGUE and next_f >= MAX_FATIGUE and randf() < EXHAUSTION_TRAUMA_CHANCE:
		return grant_random_negative_temperament(int(hero.get("uid", -1)))
	return ""


func add_hero_fatigue(uid: int, amount: int) -> Dictionary:
	var hero: Dictionary = get_hero_by_uid(uid)
	if hero.is_empty():
		return {}
	var prev_f: int = int(hero.get("fatigue", 0))
	var scaled_amount: int = amount
	if amount > 0:
		scaled_amount = maxi(1, roundi(float(amount) * get_hero_fatigue_multiplier(hero)))
	var next_f: int = clampi(prev_f + scaled_amount, 0, MAX_FATIGUE)
	hero["fatigue"] = next_f
	var trauma_id: String = _check_exhaustion_trauma(hero, prev_f, next_f)
	roster_changed.emit()
	return {"prev": prev_f, "next": next_f, "hero": hero, "trauma_id": trauma_id}


func recover_hero_fatigue(uid: int, amount: int) -> int:
	if amount <= 0:
		return 0
	var hero: Dictionary = get_hero_by_uid(uid)
	if hero.is_empty():
		return 0
	var prev_f: int = int(hero.get("fatigue", 0))
	var next_f: int = maxi(0, prev_f - amount)
	hero["fatigue"] = next_f
	roster_changed.emit()
	return prev_f - next_f


func recover_all_roster_fatigue(amount: int) -> void:
	if amount <= 0:
		return
	var changed: bool = false
	for hero in hero_roster:
		var prev_f: int = int(hero.get("fatigue", 0))
		if prev_f > 0:
			hero["fatigue"] = maxi(0, prev_f - amount)
			changed = true
	if changed:
		roster_changed.emit()


## 던전 야영·이벤트 회복용: 현재 원정 출정 파티 영웅들의 피로도만 경감합니다.
func recover_party_fatigue(amount: int) -> void:
	if amount <= 0:
		return
	var targets: Array[Dictionary] = get_active_party_heroes()
	if targets.is_empty():
		targets = hero_roster
	var changed: bool = false
	for hero in targets:
		var prev_f: int = int(hero.get("fatigue", 0))
		if prev_f > 0:
			hero["fatigue"] = maxi(0, prev_f - amount)
			changed = true
	if changed:
		roster_changed.emit()


## 보유 영웅 중 현재 던전/전투에 출정 가능한 영웅이 1명 이상 있는지 반환
func has_any_deployable_hero() -> bool:
	for hero in hero_roster:
		if can_hero_deploy(hero):
			return true
	return false


func is_hero_resting_today(hero: Dictionary) -> bool:
	return bool(hero.get("resting_today", false))


func set_hero_resting_today(uid: int, resting: bool) -> void:
	for hero in hero_roster:
		if int(hero.get("uid", -1)) == uid:
			hero["resting_today"] = resting
			if resting:
				hero["fatigue_potion_streak"] = 0
			roster_changed.emit()
			return


func set_all_roster_resting_today(resting: bool) -> void:
	for hero in hero_roster:
		hero["resting_today"] = resting
		if resting:
			hero["fatigue_potion_streak"] = 0
	roster_changed.emit()


## 피로 회복 물약 연속 사용 처리:
## - 1회차: 100% 정상 회복
## - 2회차 연속: 회복 효율 75% (내성 발동)
## - 3회차 이상 연속: 회복 효율 50% + 체력 10% 반동(최소 HP 1) + 35% 확률 부정 기질(과용 후유증)
func apply_fatigue_potion_to_party(base_amount: int) -> Dictionary:
	var party: Array[Dictionary] = get_active_party_heroes()
	var total_reduced: int = 0
	var max_streak: int = 0
	var hp_recoil_count: int = 0
	var trauma_names: PackedStringArray = []
	for h in party:
		var uid: int = int(h.get("uid", -1))
		var streak: int = int(h.get("fatigue_potion_streak", 0)) + 1
		h["fatigue_potion_streak"] = streak
		max_streak = maxi(max_streak, streak)

		var eff_mult: float = 1.0 if streak <= 1 else (0.75 if streak == 2 else 0.50)
		var eff_amt: int = maxi(1, roundi(float(base_amount) * eff_mult))
		total_reduced += recover_hero_fatigue(uid, eff_amt)

		if streak >= 3:
			var max_hp: int = maxi(1, roundi(get_effective_stat(h, "max_hp")))
			var recoil: int = maxi(1, roundi(float(max_hp) * 0.10))
			var cur_hp: int = int(h.get("hp", max_hp))
			if cur_hp > 1:
				h["hp"] = maxi(1, cur_hp - recoil)
				hp_recoil_count += 1
			if randf() < 0.35:
				var neg_id: String = grant_random_negative_temperament(uid)
				if not neg_id.is_empty():
					var neg_n: String = str(get_temperament_info(neg_id).get("name", neg_id))
					trauma_names.append("%s(%s)" % [str(h.get("name", "영웅")), neg_n])
	roster_changed.emit()
	return {
		"party_count": party.size(),
		"max_streak": max_streak,
		"avg_reduced": roundi(float(total_reduced) / float(maxi(1, party.size()))),
		"hp_recoil_count": hp_recoil_count,
		"trauma_names": trauma_names,
	}


## 야간 숙영 휴식 회복 (출정 생략 · 영지 요양 휴식 시 HP/피로도 추가 회복 + 전원 중상 응급 완치로 소프트락 차단)
func apply_nightly_hero_recovery(rest_day_bonus: bool = false) -> Dictionary:
	var fatigue_rec: int = 45 if rest_day_bonus else 25
	var hp_ratio: float = 0.35 if rest_day_bonus else 0.15
	var healed_count: int = 0
	var cured_injury_count: int = 0
	var changed: bool = false

	for hero in hero_roster:
		var prev_f: int = int(hero.get("fatigue", 0))
		var next_f: int = maxi(0, prev_f - fatigue_rec)
		if next_f != prev_f:
			hero["fatigue"] = next_f
			changed = true

		var max_hp: int = maxi(1, roundi(get_effective_stat(hero, "max_hp")))
		var cur_hp: int = int(hero.get("hp", max_hp))
		if cur_hp < max_hp:
			var hp_gain: int = maxi(5, roundi(float(max_hp) * hp_ratio))
			var next_hp: int = mini(max_hp, maxi(1, cur_hp) + hp_gain)
			if next_hp != cur_hp:
				hero["hp"] = next_hp
				healed_count += 1
				changed = true

		var max_mp: int = maxi(0, roundi(get_effective_stat(hero, "max_mana")))
		if int(hero.get("mana", max_mp)) != max_mp:
			hero["mana"] = max_mp
			changed = true

		if rest_day_bonus and bool(hero.get("is_critically_injured", false)):
			hero["is_critically_injured"] = false
			cured_injury_count += 1
			changed = true

		# 다음 날 숙소 휴식 해제 및 피로 물약 연속 사용 내성 완화
		var was_resting: bool = bool(hero.get("resting_today", false))
		if was_resting:
			hero["resting_today"] = false
			changed = true
		var cur_streak: int = int(hero.get("fatigue_potion_streak", 0))
		if cur_streak > 0:
			hero["fatigue_potion_streak"] = 0 if (rest_day_bonus or was_resting) else maxi(0, cur_streak - 1)
			changed = true

	if changed:
		roster_changed.emit()
	return {
		"rest_day_bonus": rest_day_bonus,
		"fatigue_rec": fatigue_rec,
		"hp_ratio_pct": roundi(hp_ratio * 100.0),
		"healed_count": healed_count,
		"cured_injury_count": cured_injury_count,
	}


## 오펜스 전투 전멸 시 영구 게임오버 대신 [전투 패배 · 긴급 퇴각] 완충 페널티 적용
func apply_offense_wipe_retreat_penalty() -> Dictionary:
	var gold_loss: int = floori(float(get_resource("gold")) * 0.20)
	var mat_loss: int = floori(float(get_resource("materials")) * 0.20)
	if gold_loss > 0:
		add_resource("gold", -gold_loss)
	if mat_loss > 0:
		add_resource("materials", -mat_loss)
	var prev_morale: int = citizen_morale
	add_morale(-8)
	var morale_loss: int = prev_morale - citizen_morale

	var party: Array[Dictionary] = get_active_party_heroes()
	var injured_names: PackedStringArray = []
	var new_traumas: Array[Dictionary] = []
	for hero in party:
		var uid: int = int(hero.get("uid", -1))
		hero["hp"] = 1
		hero["is_critically_injured"] = true
		hero["fatigue"] = clampi(maxi(int(hero.get("fatigue", 0)), 90), 0, MAX_FATIGUE)
		injured_names.append(str(hero.get("name", "영웅")))
		var tid: String = grant_random_negative_temperament(uid)
		if not tid.is_empty():
			var tinfo: Dictionary = get_temperament_info(tid)
			new_traumas.append({
				"hero_name": str(hero.get("name", "영웅")),
				"temp_id": tid,
				"temp_name": str(tinfo.get("name", tid)),
			})

	# 전투 중 HP 0으로 남은 로스터 영웅도 최소 HP 1 중상 복귀 보장
	for hero in hero_roster:
		if int(hero.get("hp", 0)) <= 0:
			hero["hp"] = 1
			hero["is_critically_injured"] = true
			hero["fatigue"] = clampi(maxi(int(hero.get("fatigue", 0)), 90), 0, MAX_FATIGUE)

	dungeon_expedition_failed_today = true
	clear_field_dungeon_state()
	roster_changed.emit()
	return {
		"gold_loss": gold_loss,
		"materials_loss": mat_loss,
		"morale_loss": morale_loss,
		"injured_names": injured_names,
		"traumas": new_traumas,
	}


## 던전 이동 1칸마다 활성 원정 파티(또는 로스터) 영웅들의 직군별 이동 피로도를 누적합니다.
func apply_party_move_fatigue() -> Array[Dictionary]:
	var changes: Array[Dictionary] = []
	for hero in get_active_party_heroes():
		if not can_hero_deploy(hero):
			continue
		var sub_or_job: String = str(hero.get("sub_class", hero.get("job_class", "")))
		var costs: Dictionary = DataManager.get_class_fatigue_costs(sub_or_job)
		var cost: int = int(costs.get("move", 4))
		# 선봉 병과 공통 특성: 던전 이동 피로도 -1 경감
		if str(hero.get("class_group", "")) == "선봉":
			cost = maxi(0, cost - 1)
		if cost > 0:
			var relic_move_red: float = clampf(get_relic_bonus("dungeon_move_fatigue_reduce_pct"), 0.0, 0.70)
			cost = maxi(1, roundi(float(cost) * get_hero_fatigue_multiplier(hero) * (1.0 - relic_move_red)))
		var prev_f: int = int(hero.get("fatigue", 0))
		var next_f: int = clampi(prev_f + cost, 0, MAX_FATIGUE)
		hero["fatigue"] = next_f
		var trauma_id: String = _check_exhaustion_trauma(hero, prev_f, next_f)
		changes.append({
			"uid": int(hero.get("uid", 0)),
			"name": str(hero.get("name", "")),
			"cost": cost,
			"fatigue": next_f,
			"trauma_id": trauma_id,
		})
	if not changes.is_empty():
		roster_changed.emit()
	return changes


## 던전 전투 1회 완료 시 활성 원정 파티(또는 로스터) 영웅들의 직군별 전투 피로도를 누적합니다.
func apply_party_battle_fatigue() -> Array[Dictionary]:
	var changes: Array[Dictionary] = []
	for hero in get_active_party_heroes():
		if not can_hero_deploy(hero):
			continue
		var sub_or_job: String = str(hero.get("sub_class", hero.get("job_class", "")))
		var costs: Dictionary = DataManager.get_class_fatigue_costs(sub_or_job)
		var cost: int = int(costs.get("battle", 10))
		if cost > 0:
			cost = maxi(1, roundi(float(cost) * get_hero_fatigue_multiplier(hero)))
		var prev_f: int = int(hero.get("fatigue", 0))
		var next_f: int = clampi(prev_f + cost, 0, MAX_FATIGUE)
		hero["fatigue"] = next_f
		var trauma_id: String = _check_exhaustion_trauma(hero, prev_f, next_f)
		changes.append({
			"uid": int(hero.get("uid", 0)),
			"name": str(hero.get("name", "")),
			"cost": cost,
			"fatigue": next_f,
			"trauma_id": trauma_id,
		})
	if not changes.is_empty():
		roster_changed.emit()
	return changes


# ==========================================
# 파티 편성 프리셋 & 탈진 안전장치 & 전투 배속/자동 모드
# ==========================================
func can_hero_deploy(hero: Dictionary) -> bool:
	if hero.is_empty():
		return false
	return int(hero.get("hp", 0)) > 0 and not is_hero_exhausted(hero) and not is_hero_critically_injured(hero) and not is_hero_resting_today(hero)


## 달력 경과 일수(1일차 기본 1.0) 및 현재 던전 기본 계수를 합산한 동적 2차 난이도 상수를 반환합니다.
## - 3년차 시나리오: 120일 ~1.77x / 240일 ~2.77x / 360일 ~4.01x
## - 1년차 로그라이크: 30일 ~1.39x / 60일 ~1.86x / 120일 ~3.07x
func get_calendar_difficulty_mult(dungeon_base_bonus: float = -1.0) -> float:
	var d: float = float(maxi(0, current_day - 1))
	var base_bonus: float = active_dungeon_difficulty_bonus if dungeon_base_bonus < 0.0 else maxf(0.0, dungeon_base_bonus)
	if is_roguelike_mode():
		return 1.0 + d * 0.012 + d * d * 0.000045 + base_bonus
	return 1.0 + d * 0.0055 + d * d * 0.000008 + base_bonus


## 게임 초반부에만 적용되는 초반 역상수(약화 보정 계수)를 반환합니다.
## - 3년차 시나리오: 1~20일차 (0.65 -> 하루당 +0.0175 -> 21일차 1.0)
## - 1년차 로그라이크: 1~15일차 보호 확장 (0.65 -> 하루당 +0.025 -> 16일차 1.0)
func get_early_game_inverse_mult() -> float:
	var total_days: int = maxi(1, current_day)
	if is_roguelike_mode():
		if total_days >= 16:
			return 1.0
		return clampf(0.65 + float(total_days - 1) * 0.025, 0.65, 1.0)
	if total_days >= 21:
		return 1.0
	return clampf(0.65 + float(total_days - 1) * 0.0175, 0.65, 1.0)


## 기존 달력 난이도 상수에 초반 역상수를 곱한 실효 난이도 배율을 반환합니다.
func get_effective_difficulty_mult(dungeon_base_bonus: float = -1.0) -> float:
	return get_calendar_difficulty_mult(dungeon_base_bonus) * get_early_game_inverse_mult()


## 초반 보호 보정(1~20일차) 활성 여부를 반환합니다.
func is_early_game_protection_active() -> bool:
	return get_early_game_inverse_mult() < 0.999


## UI 표시용 실효 위험 배율 문자열을 반환합니다. (초반 보호 구간에는 안내 문구 병기)
func format_effective_difficulty_text(dungeon_base_bonus: float = -1.0) -> String:
	var eff: float = get_effective_difficulty_mult(dungeon_base_bonus)
	if is_early_game_protection_active():
		return "x%.2f (초반 보호 보정)" % eff
	return "x%.2f" % eff


func get_hero_combat_power(hero: Dictionary) -> float:
	if hero.is_empty():
		return 0.0
	var hp_s: float = get_effective_stat(hero, "max_hp") * 0.5
	var atk_s: float = get_effective_stat(hero, "atk") * 3.0
	var def_s: float = get_effective_stat(hero, "def") * 1.5
	var heal_s: float = get_effective_stat(hero, "heal_power") * 2.5
	var spd_s: float = get_effective_stat(hero, "speed") * 1.5
	var rarity_order := {"N": 0.0, "R": 15.0, "SR": 35.0, "SSR": 65.0}
	var r_bonus: float = float(rarity_order.get(DataManager.normalize_rarity(hero.get("rarity", "N")), 0.0))
	return hp_s + atk_s + def_s + heal_s + spd_s + r_bonus


func _slot_key_str(rank: int, row: int) -> String:
	return "%d,%d" % [rank, row]


func _is_preset_empty(preset_idx: int) -> bool:
	var preset: Dictionary = get_party_preset(preset_idx)
	var slots: Dictionary = preset.get("slots", {})
	return slots.is_empty()


func get_party_preset(preset_idx: int = -1) -> Dictionary:
	if party_presets.is_empty():
		_init_party_presets()
	var idx: int = selected_party_index if preset_idx < 0 else clampi(preset_idx, 0, MAX_PARTY_PRESETS - 1)
	return party_presets[idx]


func select_party_preset(preset_idx: int) -> void:
	if party_presets.is_empty():
		_init_party_presets()
	selected_party_index = clampi(preset_idx, 0, MAX_PARTY_PRESETS - 1)
	# 주력 출격 파티로 선택된 부대가 점령 구획에 파견 중이면 충돌 방지를 위해 자동 복귀
	var prev_sec: String = get_party_assigned_sector_id(selected_party_index)
	if not prev_sec.is_empty():
		unassign_party_from_sector(prev_sec)
	_sync_dungeon_party_grid_from_preset()
	party_presets_changed.emit()


func get_rank_position_bonus(rank: int) -> Dictionary:
	return RANK_POSITION_BONUSES.get(clampi(rank, 0, 2), {})


func get_rank_bonus_summary(rank: int) -> String:
	var info: Dictionary = get_rank_position_bonus(rank)
	return str(info.get("summary", ""))


func get_max_deploy_cost() -> int:
	var res_pb: Dictionary = get_research_passive_bonuses()
	return BASE_MAX_DEPLOY_COST + int(round(float(res_pb.get("deploy_cost_bonus", 0.0)))) + int(round(get_relic_bonus("max_deploy_cost_flat"))) + maxi(0, sector_command_cost_bonus)


func get_hero_deploy_cost(hero: Dictionary) -> int:
	if hero.is_empty():
		return 0
	var rarity: String = DataManager.normalize_rarity(hero.get("rarity", "N"))
	return DataManager.normalize_deploy_cost(hero.get("deploy_cost", null), rarity)


func get_party_deploy_cost(preset_idx: int = -1) -> int:
	var total: int = 0
	for entry in get_preset_slots_list(preset_idx):
		total += get_hero_deploy_cost(entry["hero"])
	return total


func is_party_within_deploy_cost(preset_idx: int = -1) -> bool:
	return get_party_deploy_cost(preset_idx) <= get_max_deploy_cost()


func can_set_party_slot_with_cost(preset_idx: int, rank: int, row: int, hero_uid: int) -> Dictionary:
	var max_cost: int = get_max_deploy_cost()
	var cur_cost: int = get_party_deploy_cost(preset_idx)
	if hero_uid <= 0:
		return {"ok": true, "current_cost": cur_cost, "next_cost": cur_cost, "max_cost": max_cost, "reason": ""}
	var hero: Dictionary = get_hero_by_uid(hero_uid)
	if not can_hero_deploy(hero):
		return {"ok": false, "current_cost": cur_cost, "next_cost": cur_cost, "max_cost": max_cost, "reason": "UNDEPLOYABLE"}
	var preset: Dictionary = get_party_preset(preset_idx)
	var slots: Dictionary = preset["slots"]
	var target_key: String = _slot_key_str(clampi(rank, 0, 2), clampi(row, 0, 2))
	var already_in_preset: bool = false
	for k in slots.keys():
		if int(slots[k]) == hero_uid:
			already_in_preset = true
			break
	if not already_in_preset and not slots.has(target_key) and slots.size() >= MAX_PARTY_SIZE:
		return {"ok": false, "current_cost": cur_cost, "next_cost": cur_cost, "max_cost": max_cost, "reason": "MAX_SIZE"}
	var delta: int = 0
	if not already_in_preset:
		delta += get_hero_deploy_cost(hero)
	if slots.has(target_key):
		var old_uid: int = int(slots[target_key])
		if old_uid != hero_uid:
			delta -= get_hero_deploy_cost(get_hero_by_uid(old_uid))
	var next_cost: int = maxi(0, cur_cost + delta)
	if next_cost > max_cost:
		return {
			"ok": false,
			"current_cost": cur_cost,
			"next_cost": next_cost,
			"max_cost": max_cost,
			"reason": "OVER_COST",
		}
	return {"ok": true, "current_cost": cur_cost, "next_cost": next_cost, "max_cost": max_cost, "reason": ""}


## 1~3번 파티 중 출정하지 않고 마을에 대기 중인 예비 파티(2군·3군)의 주둔 수비 보너스 및 근교 파견 자동 조달 계산
func calculate_reserve_party_benefits() -> Dictionary:
	var active_uids: Dictionary = {}
	for entry in get_preset_slots_list(selected_party_index):
		var h: Dictionary = entry["hero"]
		active_uids[int(h.get("uid", -1))] = true

	var reserve_uids: Dictionary = {}
	var reserve_party_nums: Array[int] = []
	var max_cost: int = get_max_deploy_cost()
	var slot_limit: int = mini(RESERVE_PARTY_SLOTS, MAX_PARTY_PRESETS)
	for pidx in range(slot_limit):
		if pidx == selected_party_index:
			continue
		if not get_party_assigned_sector_id(pidx).is_empty():
			continue
		var entries: Array[Dictionary] = get_preset_slots_list(pidx)
		if entries.is_empty():
			continue
		if get_party_deploy_cost(pidx) > max_cost:
			continue
		var contributed_here: bool = false
		for entry in entries:
			var h: Dictionary = entry["hero"]
			var uid: int = int(h.get("uid", -1))
			if uid <= 0 or active_uids.has(uid) or reserve_uids.has(uid):
				continue
			if int(h.get("hp", 0)) <= 0 or is_hero_critically_injured(h):
				continue
			reserve_uids[uid] = true
			contributed_here = true
		if contributed_here:
			reserve_party_nums.append(pidx + 1)

	var r_cnt: int = mini(reserve_uids.size(), RESERVE_MAX_COUNTED_HEROES)
	var has_leyline: bool = false
	for ruid in reserve_uids:
		var rh: Dictionary = get_hero_by_uid(int(ruid))
		var rsub: String = str(rh.get("sub_class", rh.get("job_class", "")))
		var rinfo: Dictionary = DataManager.get_sub_class_info(rsub)
		if str(rinfo.get("sub_trait", "")) == "LEYLINE_HARVEST":
			has_leyline = true
			break
	var patrol_mult: float = 1.50 if has_leyline else 1.0
	var relic_garrison_mult: float = 1.0 + maxf(0.0, get_relic_bonus("reserve_garrison_bonus_mult"))
	var tower_pct: float = float(r_cnt) * RESERVE_TOWER_BONUS_PER_HERO * relic_garrison_mult
	var wall_dr: float = float(r_cnt) * RESERVE_WALL_DR_PER_HERO * relic_garrison_mult
	var p_food: int = roundi(float(r_cnt * RESERVE_PATROL_FOOD_PER_HERO) * patrol_mult * relic_garrison_mult)
	var p_wood: int = roundi(float(r_cnt * RESERVE_PATROL_WOOD_PER_HERO) * patrol_mult * relic_garrison_mult)
	var p_gold: int = roundi(float(r_cnt * RESERVE_PATROL_GOLD_PER_HERO) * patrol_mult * relic_garrison_mult)
	var summary_txt: String = ""
	if r_cnt > 0:
		var p_labels: PackedStringArray = []
		for pn in reserve_party_nums:
			p_labels.append("%d군" % pn)
		var ley_tag: String = " · ★지맥+50%" if has_leyline else ""
		summary_txt = "예비 주둔(%s · %d명%s): 성벽 포탑 +%d%% · 성벽 피해경감 -%.1f%% · 야간 근교 조달(식량+%d/목재+%d/골드+%dG)" % [
			"+".join(p_labels),
			r_cnt,
			ley_tag,
			roundi(tower_pct * 100.0),
			wall_dr * 100.0,
			p_food,
			p_wood,
			p_gold,
		]
	else:
		summary_txt = "예비 주둔 없음 — 1~3번 파티에 출정대 외 예비 부대를 편성하면 성벽 수비 보너스와 야간 근교 자원 조달을 받습니다."
	return {
		"reserve_hero_count": r_cnt,
		"reserve_party_nums": reserve_party_nums,
		"tower_bonus_pct": tower_pct,
		"wall_dr_pct": wall_dr,
		"patrol_food": p_food,
		"patrol_wood": p_wood,
		"patrol_gold": p_gold,
		"summary_text": summary_txt,
	}


func set_party_slot(preset_idx: int, rank: int, row: int, hero_uid: int) -> bool:
	if hero_uid <= 0:
		clear_party_slot(preset_idx, rank, row)
		return true
	var chk: Dictionary = can_set_party_slot_with_cost(preset_idx, rank, row, hero_uid)
	if not bool(chk.get("ok", false)):
		return false
	var preset: Dictionary = get_party_preset(preset_idx)
	var slots: Dictionary = preset["slots"]
	var target_key: String = _slot_key_str(clampi(rank, 0, 2), clampi(row, 0, 2))
	for k in slots.keys().duplicate():
		if int(slots[k]) == hero_uid:
			slots.erase(k)
	slots[target_key] = hero_uid
	if clampi(preset_idx, 0, MAX_PARTY_PRESETS - 1) == selected_party_index:
		_sync_dungeon_party_grid_from_preset()
	party_presets_changed.emit()
	return true


func clear_party_slot(preset_idx: int, rank: int, row: int) -> void:
	var preset: Dictionary = get_party_preset(preset_idx)
	var slots: Dictionary = preset["slots"]
	slots.erase(_slot_key_str(clampi(rank, 0, 2), clampi(row, 0, 2)))
	if clampi(preset_idx, 0, MAX_PARTY_PRESETS - 1) == selected_party_index:
		_sync_dungeon_party_grid_from_preset()
	party_presets_changed.emit()


## 같은 파티 프리셋 내에서 두 3×3 슬롯의 영웅 위치를 맞바꾸거나 빈 슬롯으로 이동합니다.
func swap_party_slots(preset_idx: int, rank_a: int, row_a: int, rank_b: int, row_b: int) -> bool:
	var ra: int = clampi(rank_a, 0, 2)
	var rwa: int = clampi(row_a, 0, 2)
	var rb: int = clampi(rank_b, 0, 2)
	var rwb: int = clampi(row_b, 0, 2)
	if ra == rb and rwa == rwb:
		return false
	var preset: Dictionary = get_party_preset(preset_idx)
	var slots: Dictionary = preset["slots"]
	var ka: String = _slot_key_str(ra, rwa)
	var kb: String = _slot_key_str(rb, rwb)
	var has_a: bool = slots.has(ka)
	var has_b: bool = slots.has(kb)
	if not has_a and not has_b:
		return false
	var uid_a: int = int(slots.get(ka, -1))
	var uid_b: int = int(slots.get(kb, -1))
	if has_a:
		slots.erase(ka)
	if has_b:
		slots.erase(kb)
	if has_a and uid_a > 0:
		slots[kb] = uid_a
	if has_b and uid_b > 0:
		slots[ka] = uid_b
	if clampi(preset_idx, 0, MAX_PARTY_PRESETS - 1) == selected_party_index:
		_sync_dungeon_party_grid_from_preset()
	party_presets_changed.emit()
	return true


func clear_party_preset(preset_idx: int) -> void:
	var preset: Dictionary = get_party_preset(preset_idx)
	(preset["slots"] as Dictionary).clear()
	if clampi(preset_idx, 0, MAX_PARTY_PRESETS - 1) == selected_party_index:
		_sync_dungeon_party_grid_from_preset()
	party_presets_changed.emit()


func get_party_slot_hero(preset_idx: int, rank: int, row: int) -> Dictionary:
	var preset: Dictionary = get_party_preset(preset_idx)
	var slots: Dictionary = preset.get("slots", {})
	var key: String = _slot_key_str(rank, row)
	if not slots.has(key):
		return {}
	return get_hero_by_uid(int(slots[key]))


func get_preset_slots_list(preset_idx: int = -1) -> Array[Dictionary]:
	var preset: Dictionary = get_party_preset(preset_idx)
	var slots: Dictionary = preset.get("slots", {})
	var out: Array[Dictionary] = []
	for rank in range(3):
		for row in range(3):
			var key: String = _slot_key_str(rank, row)
			if not slots.has(key):
				continue
			var hero: Dictionary = get_hero_by_uid(int(slots[key]))
			if not hero.is_empty():
				out.append({"rank": rank, "row": row, "hero": hero})
	return out


func get_active_party_heroes() -> Array[Dictionary]:
	var entries: Array[Dictionary] = get_preset_slots_list(selected_party_index)
	var out: Array[Dictionary] = []
	for entry in entries:
		out.append(entry["hero"])
		if out.size() >= MAX_PARTY_SIZE:
			break
	if out.is_empty() and not hero_roster.is_empty():
		var lim: int = mini(MAX_PARTY_SIZE, hero_roster.size())
		for i in range(lim):
			out.append(hero_roster[i])
		return out
	return out


func get_deployable_party_heroes(preset_idx: int = -1) -> Array[Dictionary]:
	var entries: Array[Dictionary] = get_preset_slots_list(preset_idx)
	var out: Array[Dictionary] = []
	for entry in entries:
		var hero: Dictionary = entry["hero"]
		if can_hero_deploy(hero):
			out.append(hero)
	return out


## 현재 활성 파티의 던전 탐색 보너스(시야 반경 증가 + 매복 사전 감지 + 세부직군 탐험/보상/타워 특성) 계산
func get_party_exploration_bonuses() -> Dictionary:
	var party: Array[Dictionary] = get_active_party_heroes()
	var total_vision_bonus: int = 0
	var has_danger_sense: bool = false
	var has_scout: bool = false
	var has_trap_disarm: bool = false
	var disarm_hero_name: String = ""
	var camp_bonus_mult: float = 1.0
	var gold_bonus_mult: float = 1.0
	var supply_bonus_mult: float = 1.0
	var tower_haste_bonus: float = 0.0
	var race_ambush_reduce_pct: float = 0.0
	var race_gather_hunt_bonus_pct: float = 0.0
	var race_bonus_sources: PackedStringArray = PackedStringArray()
	var sources: PackedStringArray = PackedStringArray()

	for hero in party:
		if int(hero.get("hp", 0)) <= 0:
			continue
		var h_name: String = str(hero.get("name", "영웅"))
		var h_tb: Dictionary = get_hero_temperament_bonuses(hero)
		var temp_gold_d: float = float(h_tb.get("loot_gold_mult", 0.0))
		if absf(temp_gold_d) > 0.001:
			gold_bonus_mult = maxf(0.50, gold_bonus_mult + temp_gold_d)
		var rdata: Dictionary = get_hero_race_data(hero)
		var r_cm: Dictionary = rdata.get("conditional_modifiers", {})
		var r_amb: float = float(r_cm.get("ambush_chance_reduce_pct", 0.0))
		if r_amb > 0.001:
			race_ambush_reduce_pct = maxf(race_ambush_reduce_pct, r_amb)
			var amb_src: String = "%s[%s]: 매복-%d%%" % [h_name, str(rdata.get("name", "")), roundi(r_amb * 100.0)]
			if not race_bonus_sources.has(amb_src):
				race_bonus_sources.append(amb_src)
		var r_gath: float = float(r_cm.get("gather_hunt_bonus_pct", 0.0))
		if r_gath > 0.001:
			race_gather_hunt_bonus_pct = maxf(race_gather_hunt_bonus_pct, r_gath)
			var g_src: String = "%s[%s]: 사냥·채집+%d%%" % [h_name, str(rdata.get("name", "")), roundi(r_gath * 100.0)]
			if not race_bonus_sources.has(g_src):
				race_bonus_sources.append(g_src)
		var sub_or_job: String = str(hero.get("sub_class", hero.get("job_class", "")))
		var cg: String = str(hero.get("class_group", DataManager.get_class_group_for_sub_class(sub_or_job)))
		var cls_info: Dictionary = DataManager.get_sub_class_info(sub_or_job)
		var sub_trait: String = str(cls_info.get("sub_trait", ""))
		var cls_vision: int = maxi(0, int(cls_info.get("vision_bonus", 1 if (sub_or_job == "척후병" or sub_trait == "VISION_UP" or sub_trait == "STAR_OMEN") else 0)))
		var cls_sense: bool = bool(cls_info.get("danger_sense", sub_or_job == "척후병" or sub_trait == "DANGER_SENSE" or sub_trait == "BOSS_HUNTER"))

		if sub_trait == "CAMP_BONUS":
			camp_bonus_mult = maxf(camp_bonus_mult, 1.50)
		elif sub_trait == "BEAST_PURSUIT":
			camp_bonus_mult = maxf(camp_bonus_mult, 1.25)
		elif sub_trait == "GOLD_BONUS":
			gold_bonus_mult = maxf(gold_bonus_mult, 1.30)
		elif sub_trait == "LEYLINE_HARVEST":
			supply_bonus_mult = maxf(supply_bonus_mult, 1.25)
		elif sub_trait == "TRAP_DISARM":
			supply_bonus_mult = maxf(supply_bonus_mult, 1.25)
			has_trap_disarm = true
			if disarm_hero_name.is_empty():
				disarm_hero_name = h_name
		elif sub_trait == "TOWER_HASTE":
			tower_haste_bonus = maxf(tower_haste_bonus, 0.20)

		if sub_or_job in ["공병대장", "연금술사", "의적"]:
			has_trap_disarm = true
			if disarm_hero_name.is_empty():
				disarm_hero_name = h_name
		if sub_or_job == "척후병":
			has_scout = true

		var skill_vision: int = 0
		var skill_sense: bool = false
		var h_slot_rules: Dictionary = DataManager.get_skill_slot_rules(str(hero.get("rarity", "N")), bool(hero.get("is_named", false)))
		var hero_skill_ids: Array[String] = [
			str(hero.get("passive_skill_id", "")) if bool(h_slot_rules.get("passive", false)) else "",
			str(hero.get("skill_id", "")),
			str(hero.get("skill2_id", "")) if bool(h_slot_rules.get("active2", false)) else "",
			str(hero.get("ultimate_id", "")) if bool(h_slot_rules.get("ultimate", false)) else "",
		]
		var seen_skills: Dictionary = {}
		for sid in hero_skill_ids:
			if sid.is_empty() or seen_skills.has(sid):
				continue
			seen_skills[sid] = true
			var sk: Dictionary = DataManager.get_skill(sid)
			for eff in sk.get("effects", []):
				if typeof(eff) != TYPE_DICTIONARY:
					continue
				var etype: String = str((eff as Dictionary).get("effect_type", ""))
				if etype == "VISION_UP":
					skill_vision += maxi(1, int(round(float((eff as Dictionary).get("multiplier", 1.0)))))
				elif etype == "DANGER_SENSE":
					skill_sense = true

		var equip_vision: int = 0
		var equip_sense: bool = false
		var hero_id: String = str(hero.get("id", ""))
		for eq_tmpl in get_hero_equipped_templates(hero):
			var eq_skill_ids: Array[String] = [str(eq_tmpl.get("passive_skill_id", ""))]
			var excl_id: String = str(eq_tmpl.get("exclusive_hero_id", "")).strip_edges()
			if excl_id.is_empty() or excl_id == hero_id:
				eq_skill_ids.append(str(eq_tmpl.get("resonance_skill_id", "")))
			for eq_sid in eq_skill_ids:
				if eq_sid.is_empty():
					continue
				var eq_sk: Dictionary = DataManager.get_skill(eq_sid)
				for eff in eq_sk.get("effects", []):
					if typeof(eff) != TYPE_DICTIONARY:
						continue
					var etype: String = str((eff as Dictionary).get("effect_type", ""))
					if etype == "VISION_UP":
						equip_vision += maxi(1, int(round(float((eff as Dictionary).get("multiplier", 1.0)))))
					elif etype == "DANGER_SENSE":
						equip_sense = true

		var hero_vis: int = maxi(cls_vision, skill_vision) + equip_vision
		var hero_sense: bool = cls_sense or skill_sense or equip_sense
		if hero_vis > 0:
			total_vision_bonus += hero_vis
		if hero_sense:
			has_danger_sense = true
		if hero_vis > 0 or hero_sense:
			var tag: String = "%s(%s-%s)" % [h_name, cg, sub_or_job]
			if not sources.has(tag):
				sources.append(tag)

	var res_pb: Dictionary = get_research_passive_bonuses()
	total_vision_bonus += int(round(float(res_pb.get("dungeon_vision_bonus", 0.0))))
	tower_haste_bonus += float(res_pb.get("tower_haste_bonus", 0.0))
	gold_bonus_mult += maxf(0.0, get_relic_bonus("loot_gold_pct"))
	camp_bonus_mult += maxf(0.0, get_relic_bonus("camp_bonus_pct"))
	var clamped_bonus: int = clampi(total_vision_bonus, 0, 3)
	return {
		"base_vision": 1,
		"vision_bonus": clamped_bonus,
		"vision_radius": 1 + clamped_bonus,
		"danger_sense": has_danger_sense,
		"has_scout": has_scout,
		"trap_disarm": has_trap_disarm,
		"disarm_hero_name": disarm_hero_name,
		"camp_bonus_mult": camp_bonus_mult,
		"gold_bonus_mult": gold_bonus_mult,
		"supply_bonus_mult": supply_bonus_mult,
		"tower_haste_bonus": tower_haste_bonus,
		"race_ambush_reduce_pct": race_ambush_reduce_pct,
		"race_gather_hunt_bonus_pct": race_gather_hunt_bonus_pct,
		"race_bonus_sources": race_bonus_sources,
		"sources": sources,
	}


## 빠른 편성: 출전 가능한 영웅 중 전투력 상위 영웅을 전열(탱커/전사)과 후열(원거리/힐러) 역할에 맞게 빈칸 자동 배치
func auto_fill_party_preset(preset_idx: int = -1) -> int:
	var target_idx: int = selected_party_index if preset_idx < 0 else clampi(preset_idx, 0, MAX_PARTY_PRESETS - 1)
	var preset: Dictionary = get_party_preset(target_idx)
	var slots: Dictionary = preset["slots"]

	var already_uids: Dictionary = {}
	for k in slots.keys().duplicate():
		var uid: int = int(slots[k])
		var h: Dictionary = get_hero_by_uid(uid)
		if not can_hero_deploy(h):
			slots.erase(k)
		else:
			already_uids[uid] = true

	var candidates: Array[Dictionary] = []
	for h in hero_roster:
		var uid: int = int(h.get("uid", -1))
		if can_hero_deploy(h) and not already_uids.has(uid):
			candidates.append(h)

	candidates.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return get_hero_combat_power(a) > get_hero_combat_power(b)
	)

	var max_cost: int = get_max_deploy_cost()
	var cur_cost: int = get_party_deploy_cost(target_idx)
	var added_count: int = 0
	var row_order: Array[int] = [1, 0, 2]
	for hero in candidates:
		if slots.size() >= MAX_PARTY_SIZE:
			break
		var h_cost: int = get_hero_deploy_cost(hero)
		if cur_cost + h_cost > max_cost:
			continue
		var cat: String = DataManager.normalize_role_category(str(hero.get("role_category", "")), str(hero.get("job_class", "")))
		var off_rank: String = str(hero.get("offense_rank", "전열"))
		var rank_priority: Array[int] = []
		if cat == "전위" or off_rank == "전열":
			rank_priority = [0, 1, 2]
		elif cat == "후위" or off_rank == "후열":
			rank_priority = [2, 1, 0]
		else:
			rank_priority = [1, 0, 2]

		var placed: bool = false
		for r in rank_priority:
			for rw in row_order:
				var key: String = _slot_key_str(r, rw)
				if not slots.has(key):
					slots[key] = int(hero["uid"])
					cur_cost += h_cost
					added_count += 1
					placed = true
					break
			if placed:
				break

	if target_idx == selected_party_index:
		_sync_dungeon_party_grid_from_preset()
	party_presets_changed.emit()
	return added_count


func _sync_dungeon_party_grid_from_preset() -> void:
	_init_dungeon_grid()
	var preset: Dictionary = get_party_preset(selected_party_index)
	var slots: Dictionary = preset.get("slots", {})
	for rank in range(3):
		for row in range(3):
			var key: String = _slot_key_str(rank, row)
			if slots.has(key):
				var hero: Dictionary = get_hero_by_uid(int(slots[key]))
				if not hero.is_empty():
					dungeon_party_grid[rank * 3 + row] = hero


func cycle_auto_battle_mode() -> int:
	auto_battle_mode = (auto_battle_mode + 1) % 3
	battle_settings_changed.emit()
	return auto_battle_mode


func cycle_battle_speed() -> float:
	if battle_speed_mult < 1.5:
		battle_speed_mult = 2.0
	elif battle_speed_mult < 2.5:
		battle_speed_mult = 3.0
	else:
		battle_speed_mult = 1.0
	battle_settings_changed.emit()
	return battle_speed_mult


func get_auto_battle_label() -> String:
	match auto_battle_mode:
		AutoBattleMode.AUTO_SAVE_ULT:
			return "자동 (궁극기 수동)"
		AutoBattleMode.FULL_AUTO:
			return "완전 자동 (궁극기 포함)"
		_:
			return "수동"


func get_battle_speed_label() -> String:
	return "%.0fx" % battle_speed_mult


## 전투 시작 시 영웅이 장착한 장비의 passive_skill_id 효과들을 전투 유닛(들)에 자동 발동합니다.
func apply_equipment_passives_to_combat_unit(hero: Dictionary, combat_unit: Dictionary, all_allies: Array = []) -> PackedStringArray:
	var logs: PackedStringArray = []
	for entry in get_hero_equipment_passives(hero):
		var skill: Dictionary = entry["skill"]
		var eq_name: String = str(entry["equipment_name"])
		for eff in skill.get("effects", []):
			var etype: String = str(eff.get("effect_type", ""))
			var scope: String = str(eff.get("target_scope", "SELF"))
			var mult: float = float(eff.get("multiplier", 0.0))
			var dur: float = maxf(99.0, float(eff.get("duration", 99)))
			if StatusEffectManager.is_buff(etype):
				if scope == "ALL_ALLIES" and not all_allies.is_empty():
					for ally in all_allies:
						StatusEffectManager.apply_effect(ally, etype, mult, dur, combat_unit)
				else:
					StatusEffectManager.apply_effect(combat_unit, etype, mult, dur, combat_unit)
		logs.append("[%s] 장비 패시브 발동: <%s>" % [eq_name, str(skill.get("name", ""))])
	return logs


func get_required_exp_for_level(level: int) -> int:
	var lv: int = maxi(1, level)
	return roundi(55.0 * float(lv) + 12.0 * float(lv * lv))


func can_train_today() -> bool:
	return daily_train_count < DAILY_TRAIN_LIMIT


func get_remaining_train_count() -> int:
	return maxi(0, DAILY_TRAIN_LIMIT - daily_train_count)


func record_daily_train() -> void:
	daily_train_count += 1


func grant_hero_exp(uid: int, exp_amount: int, emit_sig: bool = true) -> Dictionary:
	var hero: Dictionary = get_hero_by_uid(uid)
	if hero.is_empty() or exp_amount <= 0:
		return {}
	var prev_lv: int = maxi(1, int(hero.get("level", 1)))
	var eff_exp: int = maxi(1, roundi(float(exp_amount) * get_hero_exp_gain_mult(hero) * get_mode_exp_mult()))
	var cur_exp: int = maxi(0, int(hero.get("exp", 0))) + eff_exp
	var req: int = get_required_exp_for_level(prev_lv)
	var levels_gained: int = 0
	var last_lv_res: Dictionary = {}
	while cur_exp >= req:
		cur_exp -= req
		last_lv_res = level_up_hero(uid, false)
		levels_gained += 1
		req = get_required_exp_for_level(int(hero.get("level", prev_lv + levels_gained)))
	hero["exp"] = cur_exp
	hero["max_exp"] = req
	if levels_gained > 0 and SoundManager != null:
		SoundManager.play_sfx("level_up")
	if emit_sig:
		roster_changed.emit()
	return {
		"uid": uid,
		"hero_name": str(hero.get("name", "영웅")),
		"exp_gained": eff_exp,
		"leveled_up": levels_gained > 0,
		"levels_gained": levels_gained,
		"prev_level": prev_lv,
		"new_level": int(hero.get("level", prev_lv)),
		"exp": cur_exp,
		"max_exp": req,
		"last_gains": last_lv_res,
	}


func grant_party_exp(uids: Array[int], exp_amount: int) -> Array[Dictionary]:
	var reports: Array[Dictionary] = []
	if exp_amount <= 0:
		return reports
	var seen: Dictionary = {}
	for uid in uids:
		if uid <= 0 or seen.has(uid):
			continue
		seen[uid] = true
		var rep: Dictionary = grant_hero_exp(uid, exp_amount, false)
		if not rep.is_empty():
			reports.append(rep)
	if not reports.is_empty():
		roster_changed.emit()
	return reports


func level_up_hero(uid: int, emit_sig: bool = true) -> Dictionary:
	var hero: Dictionary = get_hero_by_uid(uid)
	if hero.is_empty():
		return {}
	var cur_lv: int = int(hero.get("level", 1))
	var new_lv: int = cur_lv + 1
	var sub_c: String = str(hero.get("sub_class", hero.get("job_class", "")))
	var cg: String = str(hero.get("class_group", DataManager.get_class_group_for_sub_class(sub_c)))
	var rarity: String = DataManager.normalize_rarity(hero.get("rarity", "N"))
	var rarity_growth_map := {"N": 0.85, "R": 1.00, "SR": 1.12, "SSR": 1.22}
	var stat_scale: float = float(rarity_growth_map.get(rarity, 1.0))

	var hp_gain: int = 8
	var ad_gain: int = 2
	var ap_gain: int = 1
	var mp_gain: int = 4
	var mp_reg_gain: int = 0
	var def_gain: int = 2
	var heal_gain: int = 0
	var spd_gain: int = 0
	var crit_rate_gain: float = 0.0
	var crit_dmg_gain: float = 0.0
	var armor_pen_gain: float = 0.0
	var primary_apts: Array = ["martial"]

	match cg:
		"중장":
			hp_gain = 14
			def_gain = 4
			ad_gain = 2
			ap_gain = 2 if sub_c == "성기사" else 0
			mp_gain = 5 if sub_c == "성기사" else 3
			primary_apts = ["guard", "faith"] if sub_c == "성기사" else ["guard", "martial"]
		"근위":
			hp_gain = 9
			ad_gain = 4 if sub_c != "마검사" else 3
			ap_gain = 3 if sub_c == "마검사" else 1
			mp_gain = 6 if sub_c == "마검사" else 3
			def_gain = 2
			primary_apts = ["martial", "arcane"] if sub_c == "마검사" else ["martial", "guard"]
		"선봉":
			hp_gain = 8
			ad_gain = 3
			ap_gain = 1
			mp_gain = 4
			def_gain = 2
			spd_gain = 1 if (new_lv % 5 == 0) else 0
			primary_apts = ["martial", "tactics"]
		"특수":
			hp_gain = 7
			ad_gain = 3
			ap_gain = 1
			mp_gain = 4
			def_gain = 0
			spd_gain = 1 if (new_lv % 5 == 0) else 0
			crit_rate_gain = 0.01 if (new_lv % 2 == 0 and new_lv <= 20) else 0.0
			primary_apts = ["tactics", "martial"]
		"보조":
			hp_gain = 8
			ad_gain = 1
			ap_gain = 3
			mp_gain = 6
			mp_reg_gain = 1 if (new_lv % 2 == 0) else 0
			def_gain = 2
			spd_gain = 1 if (new_lv % 3 == 0) else 0
			primary_apts = ["tactics", "arcane"]
		"저격":
			hp_gain = 6
			ad_gain = 5
			ap_gain = 2 if sub_c == "포격수" else 1
			mp_gain = 4
			def_gain = 1
			crit_dmg_gain = 0.03 if (new_lv % 2 == 0 and new_lv <= 20) else 0.0
			primary_apts = ["martial", "tactics"]
		"술사":
			hp_gain = 6
			ad_gain = 1
			ap_gain = 5
			mp_gain = 8
			mp_reg_gain = 1 if (new_lv % 2 == 0) else 0
			def_gain = 1
			armor_pen_gain = 0.01 if (new_lv % 2 == 0 and new_lv <= 20) else 0.0
			primary_apts = ["arcane", "tactics"]
		"의료":
			hp_gain = 7
			ad_gain = 2 if sub_c == "전투사제" else 0
			ap_gain = 3
			mp_gain = 7
			mp_reg_gain = 1 if (new_lv % 2 == 0) else 0
			heal_gain = 5
			def_gain = 2
			primary_apts = ["faith", "arcane"]

	hp_gain = maxi(1, roundi(float(hp_gain) * stat_scale))
	ad_gain = maxi(1 if ad_gain > 0 else 0, roundi(float(ad_gain) * stat_scale))
	ap_gain = maxi(1 if ap_gain > 0 else 0, roundi(float(ap_gain) * stat_scale))
	def_gain = maxi(1 if def_gain > 0 else 0, roundi(float(def_gain) * stat_scale))
	heal_gain = maxi(1 if heal_gain > 0 else 0, roundi(float(heal_gain) * stat_scale))
	mp_gain = maxi(1, roundi(float(mp_gain) * stat_scale))

	var prev_ad: int = int(hero.get("ad", hero.get("atk", 15)))
	var prev_ap: int = int(hero.get("ap", hero.get("atk", 15)))
	hero["level"] = new_lv
	hero["max_exp"] = get_required_exp_for_level(new_lv)
	hero["max_hp"] = int(hero.get("max_hp", 50)) + hp_gain
	hero["max_mana"] = int(hero.get("max_mana", 80)) + mp_gain
	hero["mana_regen"] = int(hero.get("mana_regen", 12)) + mp_reg_gain
	hero["ad"] = prev_ad + ad_gain
	hero["ap"] = prev_ap + ap_gain
	hero["atk"] = maxi(int(hero["ad"]), int(hero["ap"]))
	hero["def"] = int(hero.get("def", 10)) + def_gain
	hero["heal_power"] = int(hero.get("heal_power", 0)) + heal_gain
	hero["speed"] = int(hero.get("speed", 10)) + spd_gain
	if crit_rate_gain > 0.0:
		hero["crit_rate"] = clampf(float(hero.get("crit_rate", 0.05)) + crit_rate_gain, 0.0, 1.0)
	if crit_dmg_gain > 0.0:
		hero["crit_dmg"] = float(hero.get("crit_dmg", 1.5)) + crit_dmg_gain
	if armor_pen_gain > 0.0:
		hero["armor_pen"] = clampf(float(hero.get("armor_pen", 0.0)) + armor_pen_gain, 0.0, 1.0)

	# 레벨업 시 적성치 소폭 상승 (주 적성 +2, 기타 +1)
	var cur_apts: Dictionary = get_hero_aptitudes(hero)
	for ak in DataManager.APTITUDE_KEYS:
		var bump: int = 2 if primary_apts.has(ak) else 1
		cur_apts[ak] = clampi(int(cur_apts.get(ak, 25)) + bump, 0, 100)
	hero["aptitudes"] = cur_apts

	var eff_max: int = maxi(1, roundi(get_effective_stat(hero, "max_hp")))
	hero["hp"] = mini(eff_max, int(hero.get("hp", 0)) + hp_gain)
	var eff_mp_max: int = maxi(0, roundi(get_effective_stat(hero, "max_mana")))
	hero["mana"] = mini(eff_mp_max, int(hero.get("mana", eff_mp_max)) + mp_gain)
	if emit_sig:
		roster_changed.emit()
	return {
		"level": new_lv,
		"class_group": cg,
		"hp_gain": hp_gain,
		"mp_gain": mp_gain,
		"ad_gain": ad_gain,
		"ap_gain": ap_gain,
		"atk_gain": maxi(ad_gain, ap_gain),
		"def_gain": def_gain,
		"heal_gain": heal_gain,
		"spd_gain": spd_gain,
		"crit_rate_gain": crit_rate_gain,
		"crit_dmg_gain": crit_dmg_gain,
		"armor_pen_gain": armor_pen_gain,
	}


## 인게임 승급 상한은 SR까지 고정 (N → R → SR, SSR은 고유 네임드 전용 등급)
func get_next_rarity(cur_rarity: String) -> String:
	match DataManager.normalize_rarity(cur_rarity):
		"N":
			return "R"
		"R":
			return "SR"
		_:
			return ""


func can_promote_hero(hero: Dictionary) -> Dictionary:
	if hero.is_empty():
		return {"ok": false, "reason": "영웅 정보가 없습니다."}
	var cur_r: String = DataManager.normalize_rarity(hero.get("rarity", "N"))
	var next_r: String = get_next_rarity(cur_r)
	if next_r.is_empty():
		var cap_msg: String = "이미 최고 등급(SSR)입니다." if cur_r == "SSR" else "최고 승급 등급(SR)에 도달했습니다. (SSR은 고유 네임드 전용)"
		return {"ok": false, "reason": cap_msg, "prev_rarity": cur_r, "next_rarity": ""}

	var preq: Dictionary = DataManager.get_promotion_requirements(cur_r)
	var cost: Dictionary = {
		"gold": int(preq.get("gold", (PROMOTION_COST_BY_RARITY.get(cur_r, {}) as Dictionary).get("gold", 160))),
		"materials": int(preq.get("materials", (PROMOTION_COST_BY_RARITY.get(cur_r, {}) as Dictionary).get("materials", 65))),
		"fine_food": int(preq.get("fine_food", (PROMOTION_COST_BY_RARITY.get(cur_r, {}) as Dictionary).get("fine_food", 1))),
	}
	var req_lv: int = int(preq.get("min_level", DataManager.get_promotion_min_level(cur_r)))
	var req_ap: int = maxi(0, int(preq.get("ap", 1)))
	var cur_lv: int = int(hero.get("level", 1))
	var svc: Dictionary = hero.get("service_record", {})
	var battles_cnt: int = int(svc.get("battles_fought", 0))
	var def_cnt: int = int(svc.get("defenses_survived", 0))
	var boss_cnt: int = int(svc.get("boss_kills", 0))

	var cur_sub: String = str(hero.get("sub_class", hero.get("job_class", ""))).strip_edges()
	var prom_targets: Array[String] = []
	if cur_r == "N":
		prom_targets = DataManager.get_class_promotion_targets(cur_sub)

	var lv_ok: bool = cur_lv >= req_lv
	var svc_ok: bool = true
	var svc_text: String = ""
	if cur_r == "N":
		var need_b: int = int(preq.get("min_battles", 4))
		var or_d: int = int(preq.get("or_defenses", 1))
		svc_ok = (battles_cnt >= need_b) or (def_cnt >= or_d)
		svc_text = "전투 %d/%d회 또는 디펜스 %d/%d회" % [battles_cnt, need_b, def_cnt, or_d]
	else:
		var need_b2: int = int(preq.get("min_battles", 10))
		var need_d2: int = int(preq.get("min_defenses", 2))
		var or_boss: int = int(preq.get("or_boss_kills", 1))
		svc_ok = (battles_cnt >= need_b2) and ((def_cnt >= need_d2) or (boss_cnt >= or_boss))
		svc_text = "전투 %d/%d회 & (디펜스 %d/%d회 또는 보스 %d/%d처치)" % [battles_cnt, need_b2, def_cnt, need_d2, boss_cnt, or_boss]

	var req_res_id: String = str(preq.get("require_research", "")).strip_edges()
	var res_ok: bool = req_res_id.is_empty() or (get_research_level(req_res_id) >= 1)
	var req_res_name: String = ""
	if not req_res_id.is_empty():
		var rtpl: Dictionary = DataManager.get_research(req_res_id)
		req_res_name = str(rtpl.get("name", req_res_id))

	var cond_ok: bool = (not is_hero_critically_injured(hero)) and (not is_hero_exhausted(hero))
	var ap_ok: bool = (req_ap <= 0) or can_spend_town_ap(req_ap)
	var res_cost_ok: bool = can_afford(cost)

	var check_lines: PackedStringArray = [
		"%s 최소 레벨 Lv.%d (현재 Lv.%d)" % ["✔" if lv_ok else "✖", req_lv, cur_lv],
		"%s 실전 경력: %s" % ["✔" if svc_ok else "✖", svc_text],
		"%s 컨디션 정상 (중상/탈진 불가)" % ["✔" if cond_ok else "✖"],
	]
	if not req_res_id.is_empty():
		check_lines.append("%s 선행 연구 [%s]" % ["✔" if res_ok else "✖", req_res_name])
	if req_ap > 0:
		check_lines.append("%s 영지 행동력 AP %d (보유 %d)" % ["✔" if ap_ok else "✖", req_ap, town_ap])
	check_lines.append("%s 비용: 골드 %d · 자재 %d · 고급식량 %d" % ["✔" if res_cost_ok else "✖", int(cost["gold"]), int(cost["materials"]), int(cost["fine_food"])])
	var checks_summary: String = "\n".join(check_lines)

	var fail_reason: String = ""
	if not cond_ok:
		fail_reason = "중상 또는 탈진 상태인 영웅은 승급할 수 없습니다."
	elif not lv_ok:
		fail_reason = "승급 최소 레벨 미달 (필요 Lv.%d / 현재 Lv.%d)" % [req_lv, cur_lv]
	elif not svc_ok:
		fail_reason = "실전 경력 미달 (%s)" % svc_text
	elif not res_ok:
		fail_reason = "연구소 [%s] 완료가 필요합니다." % req_res_name
	elif not ap_ok:
		fail_reason = "영지 행동력(AP %d)이 부족합니다." % req_ap
	elif not res_cost_ok:
		fail_reason = "승급 자원 부족 (골드 %d · 자재 %d · 고급식량 %d)" % [int(cost["gold"]), int(cost["materials"]), int(cost["fine_food"])]

	return {
		"ok": fail_reason.is_empty(),
		"reason": fail_reason if not fail_reason.is_empty() else checks_summary,
		"checks_text": checks_summary,
		"prev_rarity": cur_r,
		"next_rarity": next_r,
		"req_level": req_lv,
		"req_ap": req_ap,
		"cost": cost,
		"service_ok": svc_ok,
		"service_text": svc_text,
		"research_ok": res_ok,
		"research_name": req_res_name,
		"promotion_targets": prom_targets,
	}


func _pick_promotion_skill(hero: Dictionary, slot_name: String) -> String:
	var cg: String = str(hero.get("class_group", DataManager.get_class_group_for_sub_class(str(hero.get("sub_class", hero.get("job_class", ""))))))
	var candidates: Array[String] = []
	if slot_name == "ultimate":
		match cg:
			"의료", "보조", "중장":
				candidates = ["skill_ult_philosopher_elixir", "skill_ult_absolute_zero"]
			_:
				candidates = ["skill_ult_absolute_zero", "skill_ult_philosopher_elixir"]
	elif slot_name == "active2":
		match cg:
			"중장":
				candidates = ["skill_sanctuary_ward", "skill_shield_charge_push"]
			"근위":
				candidates = ["skill_flame_aura", "skill_armor_pierce"]
			"선봉":
				candidates = ["skill_gale_scatter", "skill_spear_drag"]
			"특수":
				candidates = ["skill_gale_scatter", "skill_eclipse_burst"]
			"보조":
				candidates = ["skill_poison_alchemy", "skill_sanctuary_ward"]
			"저격":
				candidates = ["skill_storm_barrage", "skill_aoe_pierce_col"]
			"술사":
				candidates = ["skill_frost_nova", "skill_aoe_meteor_2x2"]
			"의료":
				candidates = ["skill_sanctuary_ward", "skill_holy_blessing"]
	else:
		match cg:
			"중장":
				candidates = ["skill_shield_bash", "skill_shield_charge_push"]
			"근위":
				candidates = ["skill_fire_slash", "skill_armor_pierce"]
			"선봉":
				candidates = ["skill_spear_drag", "skill_armor_pierce"]
			"특수":
				candidates = ["skill_shadow_step_swap", "skill_gale_scatter"]
			"보조":
				candidates = ["skill_acid_flask", "skill_holy_blessing"]
			"저격":
				candidates = ["skill_snipe_back", "skill_storm_barrage"]
			"술사":
				candidates = ["skill_arcane_bolt", "skill_frost_nova"]
			"의료":
				candidates = ["skill_holy_blessing", "skill_sanctuary_ward"]

	for sid in candidates:
		if not DataManager.get_skill(sid).is_empty():
			return sid
	return ""


func promote_hero(uid: int, target_sub_class: String = "") -> Dictionary:
	var hero: Dictionary = get_hero_by_uid(uid)
	var chk: Dictionary = can_promote_hero(hero)
	if not bool(chk.get("ok", false)):
		return chk
	var req_ap: int = int(chk.get("req_ap", 1))
	if req_ap > 0 and not can_spend_town_ap(req_ap):
		return {"ok": false, "reason": "영지 행동력(AP %d)이 부족합니다." % req_ap}
	var cost: Dictionary = chk["cost"]
	if not spend_resources(cost):
		return {"ok": false, "reason": "자원이 부족합니다."}
	if req_ap > 0:
		spend_town_ap(req_ap)

	var prev_r: String = str(chk["prev_rarity"])
	var next_r: String = str(chk["next_rarity"])
	var prev_sub: String = str(hero.get("sub_class", hero.get("job_class", ""))).strip_edges()
	var promoted_sub: String = prev_sub
	var did_class_advance: bool = false

	# N → R 전직: 지정된 상위 R 세부 직종으로 전직 반영
	var clean_target_sub: String = target_sub_class.strip_edges()
	if prev_r == "N" and next_r == "R" and not clean_target_sub.is_empty():
		var allowed_targets: Array = chk.get("promotion_targets", [])
		if allowed_targets.has(clean_target_sub):
			var new_cls_info: Dictionary = DataManager.get_sub_class_info(clean_target_sub)
			if not new_cls_info.is_empty():
				hero["sub_class"] = clean_target_sub
				hero["job_class"] = clean_target_sub
				hero["class_group"] = str(new_cls_info.get("class_group", hero.get("class_group", "")))
				hero["role_category"] = str(new_cls_info.get("role_category", hero.get("role_category", "")))
				hero["attack_ranges"] = DataManager.normalize_attack_ranges(new_cls_info.get("attack_ranges", null), str(hero["class_group"]), str(hero["role_category"]))
				var new_fixed_elem: String = DataManager.get_sub_class_fixed_element(clean_target_sub)
				if not new_fixed_elem.is_empty() and new_fixed_elem != "NONE":
					hero["element"] = new_fixed_elem
				promoted_sub = clean_target_sub
				did_class_advance = (promoted_sub != prev_sub)

	hero["rarity"] = next_r
	# N -> R 전직 시 코스트 상승(1->2), R -> SR 승급 시 지휘 코스트 동결(기존 코스트 유지)
	if prev_r == "N" and next_r == "R":
		hero["deploy_cost"] = maxi(int(hero.get("deploy_cost", 1)), DataManager.get_default_deploy_cost("R"))

	var stat_pct: float = 0.12 if next_r == "R" else 0.15
	var apt_gain: int = 6 if next_r == "R" else 8
	var hp_bonus: int = maxi(5, roundi(float(hero.get("max_hp", 50)) * stat_pct))
	var cur_ad: int = int(hero.get("ad", hero.get("atk", 15)))
	var cur_ap: int = int(hero.get("ap", hero.get("atk", 15)))
	var ad_bonus: int = maxi(1, roundi(float(cur_ad) * stat_pct))
	var ap_bonus: int = maxi(1, roundi(float(cur_ap) * stat_pct))
	var mp_bonus: int = maxi(6, roundi(float(hero.get("max_mana", 80)) * stat_pct))
	var mp_reg_bonus: int = 1 if next_r == "R" else 2
	var def_bonus: int = maxi(1, roundi(float(hero.get("def", 10)) * stat_pct))
	var spd_bonus: int = maxi(1, roundi(float(hero.get("speed", 10)) * 0.10))
	var heal_cur: int = int(hero.get("heal_power", 0))
	var heal_bonus: int = maxi(2, roundi(float(heal_cur) * stat_pct)) if heal_cur > 0 else 0
	if did_class_advance and promoted_sub in ["성기사", "전투사제", "대사제", "점성술사"] and heal_cur <= 0:
		heal_bonus = 14

	hero["max_hp"] = int(hero.get("max_hp", 50)) + hp_bonus
	hero["max_mana"] = int(hero.get("max_mana", 80)) + mp_bonus
	hero["mana_regen"] = int(hero.get("mana_regen", 12)) + mp_reg_bonus
	hero["ad"] = cur_ad + ad_bonus
	hero["ap"] = cur_ap + ap_bonus
	hero["atk"] = maxi(int(hero["ad"]), int(hero["ap"]))
	hero["def"] = int(hero.get("def", 10)) + def_bonus
	hero["speed"] = int(hero.get("speed", 10)) + spd_bonus
	if heal_bonus > 0:
		hero["heal_power"] = heal_cur + heal_bonus

	# 승급 시 전 적성치 상승 (전직 시 신규 R 직종 기본 적성치도 반영)
	var p_apts: Dictionary = get_hero_aptitudes(hero)
	var new_cls_apts: Dictionary = DataManager.get_sub_class_info(promoted_sub).get("aptitudes", {}) if did_class_advance else {}
	for ak in DataManager.APTITUDE_KEYS:
		var base_a: int = int(p_apts.get(ak, 25))
		if not new_cls_apts.is_empty():
			base_a = maxi(base_a, int(new_cls_apts.get(ak, base_a)))
		p_apts[ak] = clampi(base_a + apt_gain, 0, 100)
	hero["aptitudes"] = p_apts

	var rules: Dictionary = DataManager.get_skill_slot_rules(next_r, bool(hero.get("is_named", false)))
	var unlocked_skills: PackedStringArray = []
	if bool(rules["passive"]) and str(hero.get("passive_skill_id", "")).is_empty():
		var new_cls_pas: String = str(DataManager.get_sub_class_info(promoted_sub).get("default_passive_id", "")).strip_edges()
		if new_cls_pas.is_empty():
			new_cls_pas = DataManager._get_default_passive_for_class_group(str(hero.get("class_group", "")))
		if not new_cls_pas.is_empty():
			hero["passive_skill_id"] = new_cls_pas
			unlocked_skills.append("패시브:" + str(DataManager.get_skill(new_cls_pas).get("name", new_cls_pas)))
	if bool(rules["active1"]) and str(hero.get("skill_id", "")).is_empty():
		var s1: String = roll_random_active1_skill(str(hero.get("class_group", "")), str(hero.get("role_category", "")))
		if not s1.is_empty():
			hero["skill_id"] = s1
			hero["skill1_locked"] = true
			unlocked_skills.append("액티브1:" + str(DataManager.get_skill(s1).get("name", s1)))
	if bool(rules["active2"]) and str(hero.get("skill2_id", "")).is_empty():
		var s2: String = _pick_promotion_skill(hero, "active2")
		if not s2.is_empty():
			hero["skill2_id"] = s2
			unlocked_skills.append("액티브2:" + str(DataManager.get_skill(s2).get("name", s2)))

	# R → SR 기사 서임 보너스: 후천 긍정 기질 1개 각성 시도
	var awakened_temp_name: String = ""
	if next_r == "SR":
		var existing_t: Array = hero.get("temperaments", [])
		var pos_pick: String = roll_random_temperament_id("POSITIVE", existing_t)
		if not pos_pick.is_empty():
			var t_res: Dictionary = add_hero_temperament(hero, pos_pick, false, true)
			if bool(t_res.get("added", false)):
				awakened_temp_name = str(get_temperament_info(pos_pick).get("name", pos_pick))

	# 코스트 상승으로 초과된 파티 프리셋 감지
	var over_cost_presets: Array[int] = []
	var max_dc: int = get_max_deploy_cost()
	for pidx in range(MAX_PARTY_PRESETS):
		var has_u: bool = false
		for ent in get_preset_slots_list(pidx):
			if int((ent["hero"] as Dictionary).get("uid", -1)) == uid:
				has_u = true
				break
		if has_u and get_party_deploy_cost(pidx) > max_dc:
			over_cost_presets.append(pidx + 1)

	var eff_max: int = maxi(1, roundi(get_effective_stat(hero, "max_hp")))
	hero["hp"] = mini(eff_max, int(hero.get("hp", 0)) + hp_bonus)
	var eff_mp_max: int = maxi(0, roundi(get_effective_stat(hero, "max_mana")))
	hero["mana"] = mini(eff_mp_max, int(hero.get("mana", eff_mp_max)) + mp_bonus)
	roster_changed.emit()
	party_presets_changed.emit()
	return {
		"ok": true,
		"name": str(hero.get("name", "영웅")),
		"prev_rarity": prev_r,
		"next_rarity": next_r,
		"prev_sub_class": prev_sub,
		"new_sub_class": promoted_sub,
		"did_class_advance": did_class_advance,
		"stat_pct": roundi(stat_pct * 100.0),
		"hp_bonus": hp_bonus,
		"mp_bonus": mp_bonus,
		"ad_bonus": ad_bonus,
		"ap_bonus": ap_bonus,
		"atk_bonus": maxi(ad_bonus, ap_bonus),
		"def_bonus": def_bonus,
		"spd_bonus": spd_bonus,
		"heal_bonus": heal_bonus,
		"unlocked_skills": unlocked_skills,
		"awakened_temp_name": awakened_temp_name,
		"over_cost_presets": over_cost_presets,
	}


func get_hero_aptitudes(hero: Dictionary) -> Dictionary:
	if hero.is_empty():
		return DataManager.normalize_aptitudes_dict({}, "근위", "검투사", "N")
	var sub_c: String = str(hero.get("sub_class", hero.get("job_class", "")))
	var cg: String = str(hero.get("class_group", DataManager.get_class_group_for_sub_class(sub_c)))
	var rr: String = DataManager.normalize_rarity(hero.get("rarity", "N"))
	var out: Dictionary = DataManager.normalize_aptitudes_dict(hero.get("aptitudes", {}), cg, sub_c, rr)
	if not hero.has("aptitudes"):
		hero["aptitudes"] = out
	return out


func format_hero_aptitudes_summary(hero: Dictionary) -> String:
	var apts: Dictionary = get_hero_aptitudes(hero)
	var parts: PackedStringArray = []
	for ak in DataManager.APTITUDE_KEYS:
		var val: int = int(apts.get(ak, 25))
		var gr: String = DataManager.get_aptitude_grade(val)
		parts.append("%s %d(%s)" % [DataManager.get_aptitude_label(ak), val, gr])
	return " · ".join(parts)


func check_skill_aptitude_requirements(hero: Dictionary, skill: Dictionary) -> Dictionary:
	var reqs: Dictionary = DataManager.get_skill_required_aptitudes(skill)
	var apts: Dictionary = get_hero_aptitudes(hero)
	var checks: Array[Dictionary] = []
	var failed_parts: PackedStringArray = []
	var all_met: bool = true
	for ak in DataManager.APTITUDE_KEYS:
		var req_v: int = int(reqs.get(ak, 0))
		if req_v <= 0:
			continue
		var cur_v: int = int(apts.get(ak, 0))
		var met: bool = cur_v >= req_v
		if not met:
			all_met = false
			failed_parts.append("%s %d/%d" % [DataManager.get_aptitude_label(ak), cur_v, req_v])
		checks.append({
			"key": ak,
			"label": DataManager.get_aptitude_label(ak),
			"current": cur_v,
			"required": req_v,
			"met": met,
		})
	var reason_str: String = "" if all_met else ("적성 부족: " + ", ".join(failed_parts))
	return {
		"ok": all_met,
		"checks": checks,
		"required_aptitudes": reqs,
		"reason": reason_str,
	}


func get_teachable_skill_entries_for_trainee(trainee_uid: int) -> Array[Dictionary]:
	var trainee: Dictionary = get_hero_by_uid(trainee_uid)
	if trainee.is_empty():
		return []
	var owned_s1: String = str(trainee.get("skill_id", "")).strip_edges()
	var owned_s2: String = str(trainee.get("skill2_id", "")).strip_edges()
	var out: Array[Dictionary] = []
	for h in hero_roster:
		var m_uid: int = int(h.get("uid", -1))
		if m_uid == trainee_uid:
			continue
		var slot_skills: Array[Array] = [
			["skill_id", str(h.get("skill_id", "")).strip_edges(), "액티브1"],
			["skill2_id", str(h.get("skill2_id", "")).strip_edges(), "액티브2"],
		]
		for item in slot_skills:
			var sid: String = str(item[1])
			if sid.is_empty():
				continue
			if sid == owned_s1 or sid == owned_s2:
				continue
			var s_tpl: Dictionary = DataManager.get_skill(sid)
			if s_tpl.is_empty() or bool(s_tpl.get("is_passive", false)):
				continue
			var apt_chk: Dictionary = check_skill_aptitude_requirements(trainee, s_tpl)
			out.append({
				"mentor": h,
				"mentor_uid": m_uid,
				"mentor_name": str(h.get("name", "스승")),
				"mentor_slot_label": str(item[2]),
				"skill_id": sid,
				"skill": s_tpl,
				"aptitude_check": apt_chk,
				"can_learn": bool(apt_chk.get("ok", true)),
			})
	return out


func teach_hero_active2_skill(trainee_uid: int, mentor_uid: int, skill_id: String) -> Dictionary:
	var trainee: Dictionary = get_hero_by_uid(trainee_uid)
	var mentor: Dictionary = get_hero_by_uid(mentor_uid)
	if trainee.is_empty() or mentor.is_empty():
		return {"ok": false, "reason": "수강 영웅 또는 스승 영웅을 찾을 수 없습니다."}
	if trainee_uid == mentor_uid:
		return {"ok": false, "reason": "자기 자신에게서는 스킬을 전수받을 수 없습니다."}
	if is_hero_critically_injured(trainee):
		return {"ok": false, "reason": "[중상] 상태인 영웅은 치료 후 전수받을 수 있습니다."}
	var rules: Dictionary = DataManager.get_skill_slot_rules(str(trainee.get("rarity", "N")), bool(trainee.get("is_named", false)))
	if not bool(rules.get("active2", false)):
		return {"ok": false, "reason": "액티브 2 슬롯은 SR 등급 이상 승급 시 해금됩니다."}
	if skill_id.is_empty() or (str(mentor.get("skill_id", "")) != skill_id and str(mentor.get("skill2_id", "")) != skill_id):
		return {"ok": false, "reason": "스승 영웅이 해당 스킬을 보유하고 있지 않습니다."}
	if str(trainee.get("skill_id", "")) == skill_id:
		return {"ok": false, "reason": "이미 1번 액티브(고정)로 보유 중인 스킬입니다."}
	if str(trainee.get("skill2_id", "")) == skill_id:
		return {"ok": false, "reason": "이미 2번 액티브에 장착된 스킬입니다."}
	var s_tpl: Dictionary = DataManager.get_skill(skill_id)
	var apt_chk: Dictionary = check_skill_aptitude_requirements(trainee, s_tpl)
	if not bool(apt_chk.get("ok", true)):
		return {"ok": false, "reason": str(apt_chk.get("reason", "스킬 요구 적성치가 부족합니다."))}
	if not can_spend_town_ap(1):
		return {"ok": false, "reason": "영지 행동력(AP)이 부족합니다."}
	if not spend_resources(SKILL_TEACH_COST):
		return {"ok": false, "reason": "자원이 부족합니다. (골드 %d, 식량 %d 필요)" % [int(SKILL_TEACH_COST["gold"]), int(SKILL_TEACH_COST["food"])]}

	spend_town_ap(1)
	trainee["skill2_id"] = skill_id
	trainee["skill2_mentor"] = str(mentor.get("name", ""))
	roster_changed.emit()
	return {
		"ok": true,
		"trainee_name": str(trainee.get("name", "영웅")),
		"mentor_name": str(mentor.get("name", "스승")),
		"skill_id": skill_id,
		"skill_name": str(s_tpl.get("name", skill_id)),
	}


# --- 페이즈 / 날짜 전환 ---
func set_phase(new_phase: GamePhase) -> void:
	if current_phase == new_phase:
		return
	current_phase = new_phase
	if current_phase != GamePhase.DUNGEON:
		active_dungeon_difficulty_bonus = 0.0
	phase_changed.emit(current_phase)


func advance_day() -> void:
	current_day += 1
	daily_train_count = 0
	skipped_expedition_today = false
	dungeon_expedition_failed_today = false
	daily_fine_food_expedition_buff = false
	daily_food_trade_used = false
	town_ap = get_daily_max_town_ap()
	apply_conquered_sectors_daily_income()
	day_changed.emit(current_day)


# --- 게임 초기화 ---
func reset_game() -> void:
	current_phase = GamePhase.MANAGEMENT
	current_day = 1
	last_management_day = -1
	last_policy_event_resolved_day = -1
	hide_detail_popup()
	hide_combat_report()
	if _relic_draft_overlay != null and is_instance_valid(_relic_draft_overlay):
		_relic_draft_overlay.visible = false
	last_settled_day = -1
	daily_train_count = 0
	skipped_expedition_today = false
	dungeon_expedition_failed_today = false
	daily_fine_food_expedition_buff = false
	daily_food_trade_used = false
	miracle_survival_rate_override = -1.0
	next_hero_uid = 1
	next_equip_inst_id = 1
	resources = {
		"gold": 100,
		"wood": 50,
		"stone": 30,
		"food": 50,
		"fine_food": 3,
		"materials": 40,
	}
	citizen_morale = 70
	population = 10
	housing_level = 1
	max_population = 14
	pop_jobs = {
		"farmers": 4,
		"gatherers": 3,
		"artisans": 2,
		"guards": 1,
	}
	prev_night_guards = 1
	completed_beginner_goals.clear()
	beginner_goal_banner_text = ""
	unity_buff_days = 0
	unity_buff_reason = ""
	unity_banner_message = ""
	last_forecast_day = -10
	active_forecast_crisis.clear()
	last_forecast_result_banner = ""
	work_directive = "NORMAL"
	tax_policy = "NORMAL"
	ration_policy = "NORMAL"
	auto_substitute_fine_food = true
	last_feast_day = -1
	pending_refugees = 0
	last_refugee_arrival_day = 0
	rebellion_risk_accum = 0.0
	merchant_present = false
	next_merchant_day = 3
	merchant_last_rolled_day = -1
	merchant_offers.clear()
	last_supply_caravan_day = -10
	town_ap = MAX_TOWN_AP
	farm_level = 1
	lumber_mill_level = 1
	wall_max_hp = 100
	wall_hp = 100
	wall_level = 1
	defense_wave = 1
	outpost_weakened_stacks = 0
	defense_wall_atk_bonus = 0
	base_tower_atk_level = 1
	base_tower_spd_level = 1
	owned_towers.clear()
	equipped_tower_slots = ["", "", ""]
	completed_research_ids.clear()
	repeatable_research_levels.clear()
	owned_relics.clear()
	active_research_id = ""
	active_research_days_left = 0
	territory_debuff_name = ""
	territory_debuff_rate = 0.0
	territory_debuff_days = 0
	rebellion_risk = 0
	bad_choice_streak = 0
	rebellion_suppression_active = false
	uprising_cooldown_days = 0
	forced_directive_key = ""
	forced_directive_days = 0
	forced_tax_key = ""
	forced_tax_days = 0
	forced_ration_key = ""
	forced_ration_days = 0
	forced_schedule_mode = ""
	field_dungeon_state.clear()
	world_sector_state.clear()
	selected_sector_id = ""
	sector_command_cost_bonus = 0
	upcoming_defense_elements.clear()
	dungeon_threat_enemy_mult = 1.0
	dungeon_threat_loot_mult = 1.0
	dungeon_threat_equip_bonus = 0.0
	dungeon_run_spd_bonus = 0
	active_dungeon_difficulty_bonus = 0.0
	dungeon_floor = 1
	auto_battle_mode = AutoBattleMode.MANUAL
	battle_speed_mult = 1.0
	reset_run_stats()
	victory_achieved = false
	is_endless_mode = false
	roguelike_meta_settled = false
	roguelike_boss_rescue_used = false
	scenario_claimed_monthly_boss_days.clear()
	scenario_ending_meta_claimed = false
	played_story_ids.clear()
	story_flags.clear()
	resolved_once_event_ids.clear()
	active_mini_dungeon_state.clear()
	policy_event_deck_ids.clear()
	last_policy_event_id = ""
	_init_dungeon_grid()
	ensure_world_sector_state(true)
	_init_party_presets()
	init_starter_roster()
	init_starter_equipment()
	init_starter_items()
	starter_initialized = true

	game_reset.emit()
	notify_all_changed()


func notify_all_changed() -> void:
	resources_changed.emit(resources.duplicate())
	morale_changed.emit(citizen_morale)
	wall_hp_changed.emit(wall_hp, wall_max_hp)
	day_changed.emit(current_day)
	phase_changed.emit(current_phase)
	roster_changed.emit()
	facilities_changed.emit()
	inventory_changed.emit()
	party_presets_changed.emit()
	battle_settings_changed.emit()
	towers_changed.emit()
	research_changed.emit()
	relics_changed.emit()
	dungeon_state_changed.emit()
	run_stats_changed.emit()


# ==========================================
# 누적 플레이 통계 & 최종 랭크 평가
# ==========================================
func reset_run_stats() -> void:
	run_stats = {
		"defenses_won": 0,
		"bosses_defeated": 0,
		"dungeons_cleared": 0,
		"heroes_recruited": 0,
		"events_resolved": 0,
	}
	run_stats_changed.emit()


func record_run_stat(stat_key: String, delta: int = 1) -> void:
	var k: String = stat_key.strip_edges()
	if k.is_empty():
		return
	run_stats[k] = maxi(0, int(run_stats.get(k, 0)) + delta)
	run_stats_changed.emit()


func record_defense_won() -> void:
	run_stats["defenses_won"] = int(run_stats.get("defenses_won", 0)) + 1
	complete_beginner_goal("goal_defense1")
	run_stats_changed.emit()


func record_boss_defeated() -> void:
	run_stats["bosses_defeated"] = int(run_stats.get("bosses_defeated", 0)) + 1
	run_stats_changed.emit()


func record_dungeon_cleared() -> void:
	run_stats["dungeons_cleared"] = int(run_stats.get("dungeons_cleared", 0)) + 1
	run_stats_changed.emit()


func record_hero_recruited() -> void:
	run_stats["heroes_recruited"] = int(run_stats.get("heroes_recruited", 0)) + 1
	run_stats_changed.emit()


func record_event_resolved() -> void:
	run_stats["events_resolved"] = int(run_stats.get("events_resolved", 0)) + 1
	run_stats_changed.emit()


## 3년차 시나리오 월말 보스(30일 주기, 120·240·360일 연말 보너스 포함) 격파 시 계정 소환석·영웅 조각을 1회 정산 지급합니다.
func claim_scenario_monthly_boss_meta_reward(day_num: int = -1) -> Dictionary:
	if is_roguelike_mode() or AccountManager == null:
		return {"granted": false, "currency": 0, "shards": 0}
	var target_day: int = current_day if day_num <= 0 else day_num
	if scenario_claimed_monthly_boss_days.has(target_day):
		return {"granted": false, "currency": 0, "shards": 0, "already_claimed": true}
	scenario_claimed_monthly_boss_days.append(target_day)
	var is_yearly: bool = (target_day > 0 and (target_day % 120) == 0)
	var cur_gain: int = SCENARIO_MONTHLY_BOSS_GACHA_REWARD + (SCENARIO_YEARLY_MILESTONE_GACHA_BONUS if is_yearly else 0)
	var sh_gain: int = SCENARIO_MONTHLY_BOSS_SHARD_REWARD + (SCENARIO_YEARLY_MILESTONE_SHARD_BONUS if is_yearly else 0)
	var new_cur: int = AccountManager.add_gacha_currency(cur_gain, false)
	var new_sh: int = AccountManager.add_upgrade_shards(sh_gain, true)
	return {
		"granted": true,
		"is_yearly": is_yearly,
		"currency": cur_gain,
		"shards": sh_gain,
		"new_gacha_currency": new_cur,
		"new_upgrade_shards": new_sh,
	}


## 3년차 시나리오 최종 캠페인 엔딩(360일 승리) 시 랭크 비례 계정 소환석·영웅 조각을 1회 정산 지급합니다.
func claim_scenario_ending_meta_reward(rank_str: String) -> Dictionary:
	if is_roguelike_mode() or AccountManager == null:
		return {"granted": false, "currency": 0, "shards": 0}
	if scenario_ending_meta_claimed:
		return {
			"granted": false,
			"currency": 0,
			"shards": 0,
			"already_claimed": true,
			"new_gacha_currency": AccountManager.gacha_currency,
			"new_upgrade_shards": AccountManager.upgrade_shards,
		}
	scenario_ending_meta_claimed = true
	var rk: String = rank_str.strip_edges().to_upper()
	var rank_bonus_map := {"S": 900, "A": 600, "B": 350, "C": 150}
	var rank_shard_map := {"S": 80, "A": 55, "B": 30, "C": 15}
	var bonus: int = int(rank_bonus_map.get(rk, 0))
	var shard_bonus: int = int(rank_shard_map.get(rk, 0))
	var total_cur: int = SCENARIO_ENDING_BASE_GACHA_REWARD + bonus
	var total_sh: int = SCENARIO_ENDING_BASE_SHARD_REWARD + shard_bonus
	var new_cur: int = AccountManager.add_gacha_currency(total_cur, false)
	var new_sh: int = AccountManager.add_upgrade_shards(total_sh, true)
	return {
		"granted": true,
		"base_currency": SCENARIO_ENDING_BASE_GACHA_REWARD,
		"rank_bonus": bonus,
		"currency": total_cur,
		"base_shards": SCENARIO_ENDING_BASE_SHARD_REWARD,
		"rank_shard_bonus": shard_bonus,
		"shards": total_sh,
		"new_gacha_currency": new_cur,
		"new_upgrade_shards": new_sh,
	}


func evaluate_victory_rank() -> Dictionary:
	var named_count: int = get_owned_named_heroes().size()
	var score: int = (
		int(run_stats.get("defenses_won", 0)) * 12
		+ int(run_stats.get("bosses_defeated", 0)) * 35
		+ int(run_stats.get("dungeons_cleared", 0)) * 25
		+ int(run_stats.get("heroes_recruited", 0)) * 25
		+ int(run_stats.get("events_resolved", 0)) * 2
		+ citizen_morale * 2
		+ wall_level * 40
		+ named_count * 70
		+ completed_research_ids.size() * 30
	)

	if is_roguelike_mode():
		if score >= 950:
			return {"rank": "S", "title": "불멸의 원정 사령관", "score": score, "color": Color(1.0, 0.84, 0.25)}
		if score >= 650:
			return {"rank": "A", "title": "위대한 원정 지휘관", "score": score, "color": Color(0.68, 0.58, 1.0)}
		if score >= 380:
			return {"rank": "B", "title": "숙련된 사계절 돌파자", "score": score, "color": Color(0.45, 0.88, 1.0)}
		return {"rank": "C", "title": "끈질긴 원정의 생존자", "score": score, "color": Color(0.70, 0.90, 0.72)}

	if score >= 1600:
		return {"rank": "S", "title": "불멸의 성채 수호자", "score": score, "color": Color(1.0, 0.84, 0.25)}
	if score >= 1000:
		return {"rank": "A", "title": "위대한 영지 사령관", "score": score, "color": Color(0.68, 0.58, 1.0)}
	if score >= 550:
		return {"rank": "B", "title": "숙련된 변방의 수호자", "score": score, "color": Color(0.45, 0.88, 1.0)}
	return {"rank": "C", "title": "끈질긴 개척의 생존자", "score": score, "color": Color(0.70, 0.90, 0.72)}


# ==========================================
# 성벽 기본 타워, 커스텀 타워(3슬롯), 대형 던전 주기 상태 관리
# ==========================================
func get_base_tower_stats() -> Dictionary:
	var res_pb: Dictionary = get_research_passive_bonuses()
	var eff_atk_lv: int = clampi(base_tower_atk_level, 1, MAX_BASE_TOWER_LEVEL)
	var eff_spd_lv: int = clampi(base_tower_spd_level, 1, MAX_BASE_TOWER_LEVEL)
	var base_atk_raw: int = 14 + (eff_atk_lv - 1) * 5 + int(round(float(res_pb.get("tower_atk_bonus", 0.0))))
	var atk_val: int = maxi(1, roundi(float(base_atk_raw) * (1.0 + maxf(0.0, get_relic_bonus("base_tower_atk_pct")))))
	var base_interval: float = maxf(0.70, 1.35 - float(eff_spd_lv - 1) * 0.11)
	var interval_val: float = maxf(0.35, base_interval / (1.0 + maxf(0.0, get_relic_bonus("base_tower_spd_pct"))))
	return {
		"atk": atk_val,
		"attack_interval": interval_val,
		"atk_level": eff_atk_lv,
		"spd_level": eff_spd_lv,
		"max_level": MAX_BASE_TOWER_LEVEL,
		"range": 330.0,
	}


func upgrade_base_tower_atk() -> void:
	if base_tower_atk_level >= MAX_BASE_TOWER_LEVEL:
		return
	base_tower_atk_level += 1
	towers_changed.emit()
	facilities_changed.emit()


func upgrade_base_tower_spd() -> void:
	if base_tower_spd_level >= MAX_BASE_TOWER_LEVEL:
		return
	base_tower_spd_level += 1
	towers_changed.emit()
	facilities_changed.emit()


func has_owned_tower(tower_id: String) -> bool:
	return owned_towers.has(tower_id)


func add_owned_tower(tower_id: String) -> void:
	if not tower_id.is_empty() and not owned_towers.has(tower_id):
		owned_towers.append(tower_id)
		# 빈 타워 슬롯이 있으면 자동 장착 편의 제공
		for i in range(equipped_tower_slots.size()):
			if equipped_tower_slots[i].is_empty():
				equipped_tower_slots[i] = tower_id
				break
		towers_changed.emit()


func equip_tower_to_slot(slot_idx: int, tower_id: String) -> void:
	if slot_idx < 0 or slot_idx >= MAX_TOWER_SLOTS:
		return
	if equipped_tower_slots.size() < MAX_TOWER_SLOTS:
		equipped_tower_slots.resize(MAX_TOWER_SLOTS)
	equipped_tower_slots[slot_idx] = tower_id
	if not tower_id.is_empty():
		complete_beginner_goal("goal_tower")
	towers_changed.emit()


func unequip_tower_slot(slot_idx: int) -> void:
	equip_tower_to_slot(slot_idx, "")


func set_field_dungeon_state(state: Dictionary) -> void:
	field_dungeon_state = state.duplicate(true)
	dungeon_state_changed.emit()


func clear_field_dungeon_state() -> void:
	field_dungeon_state.clear()
	dungeon_threat_enemy_mult = 1.0
	dungeon_threat_loot_mult = 1.0
	dungeon_threat_equip_bonus = 0.0
	dungeon_run_spd_bonus = 0
	active_dungeon_difficulty_bonus = 0.0
	active_mini_dungeon_state.clear()
	upcoming_defense_elements.clear()
	dungeon_state_changed.emit()


func set_active_mini_dungeon_state(state: Dictionary) -> void:
	active_mini_dungeon_state = state.duplicate(true)


func clear_active_mini_dungeon_state() -> void:
	active_mini_dungeon_state.clear()


# ==========================================
# 전역 구획 지도(World Sectors) 영속 상태 · 점령 보상 · 방어전 주기 순찰 리스폰
# ==========================================
func ensure_world_sector_state(force_reset: bool = false) -> void:
	var mode_key: String = game_mode
	var templates: Array[Dictionary] = DataManager.get_world_sectors_for_mode(mode_key)
	if templates.is_empty():
		return

	if force_reset or world_sector_state.is_empty() or str(world_sector_state.get("mode", "")) != mode_key:
		world_sector_state = {
			"version": 1,
			"mode": mode_key,
			"active_sector_id": "",
			"sectors": {},
		}
		sector_command_cost_bonus = 0

	if typeof(world_sector_state.get("sectors", null)) != TYPE_DICTIONARY:
		world_sector_state["sectors"] = {}
	var sectors_dict: Dictionary = world_sector_state["sectors"]

	for tpl in templates:
		var sid: String = str(tpl.get("id", ""))
		if sid.is_empty():
			continue
		var plc: Dictionary = tpl.get("placement", {})
		if not sectors_dict.has(sid) or typeof(sectors_dict[sid]) != TYPE_DICTIONARY:
			sectors_dict[sid] = {
				"status": "UNLOCKED" if bool(tpl.get("is_starting_sector", false)) else "HIDDEN",
				"conquered": false,
				"conquest_reward_claimed": false,
				"explored_ratio": 0.0,
				"cleared_large_camps": 0,
				"total_large_camps": int(plc.get("large_camp_count", 1)),
				"cleared_mini_dungeons": 0,
				"total_mini_dungeons": int(plc.get("mini_dungeon_count", 0)),
				"boss_defeated": false,
				"has_sector_boss": bool(plc.get("has_sector_boss", false)),
				"assigned_party_index": -1,
				"patrol_respawn_cycle": 0,
				"grid_state": {},
			}
		else:
			var st: Dictionary = sectors_dict[sid]
			if not st.has("assigned_party_index"):
				st["assigned_party_index"] = -1
			if not st.has("patrol_respawn_cycle"):
				st["patrol_respawn_cycle"] = 0
			if not st.has("grid_state") or typeof(st["grid_state"]) != TYPE_DICTIONARY:
				st["grid_state"] = {}
			if not st.has("total_large_camps"):
				st["total_large_camps"] = int(plc.get("large_camp_count", 1))
			if not st.has("total_mini_dungeons"):
				st["total_mini_dungeons"] = int(plc.get("mini_dungeon_count", 0))
			if not st.has("has_sector_boss"):
				st["has_sector_boss"] = bool(plc.get("has_sector_boss", false))

	recompute_world_sector_unlocks()

	# 선택 구획이 비어 있거나 잠겨 있으면 첫 개방 구획으로 자동 지정
	var cur_sel_rt: Dictionary = sectors_dict.get(selected_sector_id, {})
	if selected_sector_id.is_empty() or str(cur_sel_rt.get("status", "HIDDEN")) != "UNLOCKED":
		for tpl in templates:
			var sid2: String = str(tpl.get("id", ""))
			if str((sectors_dict.get(sid2, {}) as Dictionary).get("status", "HIDDEN")) == "UNLOCKED":
				selected_sector_id = sid2
				break


func recompute_world_sector_unlocks() -> Array[String]:
	var newly_unlocked: Array[String] = []
	var mode_key: String = str(world_sector_state.get("mode", game_mode))
	var templates: Array[Dictionary] = DataManager.get_world_sectors_for_mode(mode_key)
	var sectors_dict: Dictionary = world_sector_state.get("sectors", {})
	if templates.is_empty() or sectors_dict.is_empty():
		return newly_unlocked

	# 1) 개방 상태 판정 및 지휘 코스트 보너스 재계산
	var total_cost_bonus: int = 0
	for tpl in templates:
		var sid: String = str(tpl.get("id", ""))
		if not sectors_dict.has(sid):
			continue
		var st: Dictionary = sectors_dict[sid]
		var was_status: String = str(st.get("status", "HIDDEN"))
		if bool(st.get("conquered", false)):
			st["status"] = "UNLOCKED"
			var rew: Dictionary = tpl.get("conquest_rewards", {})
			total_cost_bonus += maxi(0, int(rew.get("max_deploy_cost_bonus", 0)))
			continue
		if bool(tpl.get("is_starting_sector", false)) or was_status == "UNLOCKED":
			st["status"] = "UNLOCKED"
			continue
		var req_any: Array = tpl.get("unlock_requires_any", [])
		var unlocked_now: bool = req_any.is_empty()
		for req_id in req_any:
			var req_st: Dictionary = sectors_dict.get(str(req_id), {})
			if bool(req_st.get("conquered", false)):
				unlocked_now = true
				break
		if unlocked_now:
			st["status"] = "UNLOCKED"
			if was_status != "UNLOCKED":
				newly_unlocked.append(sid)

	sector_command_cost_bonus = total_cost_bonus

	# 2) 미개방 구획 중 UNLOCKED 구획과 인접한 구획은 안개(FOG_VISIBLE), 그 너머는 숨김(HIDDEN)
	var adjacent_to_unlocked: Dictionary = {}
	for tpl in templates:
		var sid: String = str(tpl.get("id", ""))
		var st: Dictionary = sectors_dict.get(sid, {})
		if str(st.get("status", "HIDDEN")) == "UNLOCKED":
			for cid in tpl.get("connected_sector_ids", []):
				adjacent_to_unlocked[str(cid)] = true
	for tpl in templates:
		var sid: String = str(tpl.get("id", ""))
		var st: Dictionary = sectors_dict.get(sid, {})
		if str(st.get("status", "HIDDEN")) == "UNLOCKED":
			continue
		var is_adj: bool = adjacent_to_unlocked.has(sid)
		if not is_adj:
			for req_id in tpl.get("unlock_requires_any", []):
				var rst: Dictionary = sectors_dict.get(str(req_id), {})
				if str(rst.get("status", "HIDDEN")) == "UNLOCKED":
					is_adj = true
					break
		st["status"] = "FOG_VISIBLE" if is_adj else "HIDDEN"

	return newly_unlocked


func get_world_sector_runtime(sector_id: String) -> Dictionary:
	ensure_world_sector_state(false)
	var sectors_dict: Dictionary = world_sector_state.get("sectors", {})
	return sectors_dict.get(sector_id.strip_edges(), {})


func get_unlocked_world_sectors() -> Array[Dictionary]:
	ensure_world_sector_state(false)
	var out: Array[Dictionary] = []
	var mode_key: String = str(world_sector_state.get("mode", game_mode))
	var sectors_dict: Dictionary = world_sector_state.get("sectors", {})
	for tpl in DataManager.get_world_sectors_for_mode(mode_key):
		var sid: String = str(tpl.get("id", ""))
		var rt: Dictionary = sectors_dict.get(sid, {})
		if str(rt.get("status", "HIDDEN")) == "UNLOCKED":
			out.append({"template": tpl, "runtime": rt})
	return out


func save_sector_grid_state(sector_id: String, grid_state: Dictionary, progress: Dictionary = {}) -> void:
	ensure_world_sector_state(false)
	var sid: String = sector_id.strip_edges()
	var sectors_dict: Dictionary = world_sector_state.get("sectors", {})
	if sid.is_empty() or not sectors_dict.has(sid):
		return
	var st: Dictionary = sectors_dict[sid]
	st["status"] = "UNLOCKED"
	st["grid_state"] = grid_state.duplicate(true)
	if progress.has("explored_ratio"):
		st["explored_ratio"] = clampf(float(progress["explored_ratio"]), 0.0, 1.0)
	if progress.has("cleared_large_camps"):
		st["cleared_large_camps"] = maxi(0, int(progress["cleared_large_camps"]))
	if progress.has("total_large_camps"):
		st["total_large_camps"] = maxi(0, int(progress["total_large_camps"]))
	if progress.has("cleared_mini_dungeons"):
		st["cleared_mini_dungeons"] = maxi(0, int(progress["cleared_mini_dungeons"]))
	if progress.has("total_mini_dungeons"):
		st["total_mini_dungeons"] = maxi(0, int(progress["total_mini_dungeons"]))
	if progress.has("boss_defeated"):
		st["boss_defeated"] = bool(progress["boss_defeated"])
	if progress.has("has_sector_boss"):
		st["has_sector_boss"] = bool(progress["has_sector_boss"])
	world_sector_state["active_sector_id"] = sid
	selected_sector_id = sid
	# 레거시 필드 참조(OffenseScene 세이브 가드 등)와도 호환되도록 미러링 유지
	field_dungeon_state = grid_state.duplicate(true)
	field_dungeon_state["sector_id"] = sid
	dungeon_state_changed.emit()


func is_sector_objectives_complete(sector_id: String) -> bool:
	var tpl: Dictionary = DataManager.get_world_sector(sector_id, game_mode)
	var st: Dictionary = get_world_sector_runtime(sector_id)
	if tpl.is_empty() or st.is_empty():
		return false
	var obj: Dictionary = tpl.get("objectives", {})
	if bool(obj.get("require_large_camps", false)):
		if int(st.get("total_large_camps", 0)) > 0 and int(st.get("cleared_large_camps", 0)) < int(st.get("total_large_camps", 0)):
			return false
	if bool(obj.get("require_mini_dungeons", false)):
		if int(st.get("total_mini_dungeons", 0)) > 0 and int(st.get("cleared_mini_dungeons", 0)) < int(st.get("total_mini_dungeons", 0)):
			return false
	if bool(obj.get("require_sector_boss", false)):
		if bool(st.get("has_sector_boss", false)) and not bool(st.get("boss_defeated", false)):
			return false
	return true


func try_conquer_world_sector(sector_id: String) -> Dictionary:
	ensure_world_sector_state(false)
	var sid: String = sector_id.strip_edges()
	var tpl: Dictionary = DataManager.get_world_sector(sid, game_mode)
	var sectors_dict: Dictionary = world_sector_state.get("sectors", {})
	if tpl.is_empty() or not sectors_dict.has(sid):
		return {"conquered_now": false}
	var st: Dictionary = sectors_dict[sid]
	if bool(st.get("conquered", false)):
		return {"conquered_now": false, "already_conquered": true}
	if not is_sector_objectives_complete(sid):
		return {"conquered_now": false}

	st["conquered"] = true
	st["conquest_reward_claimed"] = true
	var rew: Dictionary = tpl.get("conquest_rewards", {})
	var weaken_add: int = maxi(0, int(rew.get("defense_weaken_stacks", 0)))
	if weaken_add > 0:
		outpost_weakened_stacks += weaken_add
	var daily_inc: Dictionary = rew.get("daily_income", {})
	if not daily_inc.is_empty():
		apply_deltas(daily_inc)
	var newly_unlocked_ids: Array[String] = recompute_world_sector_unlocks()
	var newly_unlocked_names: Array[String] = []
	for nid in newly_unlocked_ids:
		var ntpl: Dictionary = DataManager.get_world_sector(nid, game_mode)
		newly_unlocked_names.append(str(ntpl.get("name", nid)))
	var tuning: Dictionary = DataManager.get_world_sector_tuning()
	var should_relic: bool = bool(rew.get("offer_relic", true)) and bool(tuning.get("sector_clear_relic_guaranteed", true))
	record_run_stat("dungeons_cleared", 1)
	dungeon_state_changed.emit()
	return {
		"conquered_now": true,
		"sector_name": str(tpl.get("name", sid)),
		"daily_income": daily_inc.duplicate(true),
		"max_deploy_cost_bonus": int(rew.get("max_deploy_cost_bonus", 0)),
		"defense_weaken_stacks": weaken_add,
		"newly_unlocked_ids": newly_unlocked_ids,
		"newly_unlocked_names": newly_unlocked_names,
		"offer_relic": should_relic,
	}


var last_sector_dispatch_summary: String = ""


func get_party_assigned_sector_id(party_index: int) -> String:
	if party_index < 0 or world_sector_state.is_empty():
		return ""
	var sectors_dict: Dictionary = world_sector_state.get("sectors", {})
	for sid in sectors_dict:
		var st: Variant = sectors_dict[sid]
		if typeof(st) == TYPE_DICTIONARY and int((st as Dictionary).get("assigned_party_index", -1)) == party_index:
			return str(sid)
	return ""


func _get_valid_dispatched_heroes_for_party(party_index: int) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if party_index < 0 or party_index >= MAX_PARTY_PRESETS or party_index == selected_party_index:
		return out
	if not is_party_within_deploy_cost(party_index):
		return out
	var active_uids: Dictionary = {}
	for a_entry in get_preset_slots_list(selected_party_index):
		var ah: Dictionary = a_entry.get("hero", {})
		var auid: int = int(ah.get("uid", -1))
		if auid > 0:
			active_uids[auid] = true
	var seen_uids: Dictionary = {}
	for entry in get_preset_slots_list(party_index):
		var h: Dictionary = entry.get("hero", {})
		var uid: int = int(h.get("uid", -1))
		if uid <= 0 or active_uids.has(uid) or seen_uids.has(uid):
			continue
		if int(h.get("hp", 0)) > 0 and can_hero_deploy(h):
			seen_uids[uid] = true
			out.append(h)
	return out


func assign_party_to_sector(sector_id: String, party_index: int) -> Dictionary:
	ensure_world_sector_state(false)
	var sid: String = sector_id.strip_edges()
	var sectors_dict: Dictionary = world_sector_state.get("sectors", {})
	if sid.is_empty() or not sectors_dict.has(sid):
		return {"ok": false, "reason": "유효하지 않은 구획입니다."}
	var st: Dictionary = sectors_dict[sid]
	if not bool(st.get("conquered", false)):
		return {"ok": false, "reason": "점령을 완료한 구획에만 예비 파티를 파견할 수 있습니다."}
	if party_index < 0 or party_index >= MAX_PARTY_PRESETS:
		return {"ok": false, "reason": "유효하지 않은 파티 번호입니다."}
	if party_index == selected_party_index:
		return {"ok": false, "reason": "현재 주력 출격 파티(%d군)는 파견할 수 없습니다. 예비 파티(2·3군)를 배정하세요." % (party_index + 1)}
	if not is_party_within_deploy_cost(party_index):
		return {"ok": false, "reason": "%d군의 지휘 코스트(%d/%d)가 한도를 초과해 파견할 수 없습니다." % [party_index + 1, get_party_deploy_cost(party_index), get_max_deploy_cost()]}
	var valid_heroes: Array[Dictionary] = _get_valid_dispatched_heroes_for_party(party_index)
	if valid_heroes.is_empty():
		return {"ok": false, "reason": "%d군에 주력 파티와 겹치지 않는 건강한 예비 영웅이 없습니다. 마을 파티 편성에서 예비 파티를 구성하세요." % (party_index + 1)}

	# 기존 다른 구획에 배정돼 있던 동일 파티는 자동 이동
	for other_sid in sectors_dict:
		var ost: Dictionary = sectors_dict[other_sid]
		if int(ost.get("assigned_party_index", -1)) == party_index:
			ost["assigned_party_index"] = -1
	st["assigned_party_index"] = party_index
	dungeon_state_changed.emit()
	party_presets_changed.emit()
	var tpl: Dictionary = DataManager.get_world_sector(sid, game_mode)
	return {
		"ok": true,
		"sector_name": str(tpl.get("name", sid)),
		"party_num": party_index + 1,
		"hero_count": valid_heroes.size(),
	}


func unassign_party_from_sector(sector_id: String) -> bool:
	if world_sector_state.is_empty():
		return false
	var sectors_dict: Dictionary = world_sector_state.get("sectors", {})
	var sid: String = sector_id.strip_edges()
	if not sectors_dict.has(sid):
		return false
	var st: Dictionary = sectors_dict[sid]
	if int(st.get("assigned_party_index", -1)) == -1:
		return false
	st["assigned_party_index"] = -1
	dungeon_state_changed.emit()
	party_presets_changed.emit()
	return true


func get_conquered_sectors_daily_income() -> Dictionary:
	ensure_world_sector_state(false)
	var total: Dictionary = {}
	var mode_key: String = str(world_sector_state.get("mode", game_mode))
	var sectors_dict: Dictionary = world_sector_state.get("sectors", {})
	for tpl in DataManager.get_world_sectors_for_mode(mode_key):
		var sid: String = str(tpl.get("id", ""))
		var st: Dictionary = sectors_dict.get(sid, {})
		if not bool(st.get("conquered", false)):
			continue
		var assigned_p: int = int(st.get("assigned_party_index", -1))
		var dispatch_mult: float = 1.5 if not _get_valid_dispatched_heroes_for_party(assigned_p).is_empty() else 1.0
		var inc: Dictionary = (tpl.get("conquest_rewards", {}) as Dictionary).get("daily_income", {})
		for rk in inc:
			var amt: int = maxi(0, roundi(float(inc[rk]) * dispatch_mult))
			total[str(rk)] = int(total.get(str(rk), 0)) + amt
	return total


func apply_conquered_sectors_daily_income() -> Dictionary:
	var inc: Dictionary = get_conquered_sectors_daily_income()
	if not inc.is_empty():
		apply_deltas(inc)

	# 파견된 예비 파티 일일 자동 순찰 EXP 및 디펜스 전날 정찰 약화(+1, 상한 3) 적용
	var dispatch_notes: PackedStringArray = []
	var mode_key: String = str(world_sector_state.get("mode", game_mode))
	var sectors_dict: Dictionary = world_sector_state.get("sectors", {})
	var scout_weaken_added: bool = false
	for tpl in DataManager.get_world_sectors_for_mode(mode_key):
		var sid: String = str(tpl.get("id", ""))
		var st: Dictionary = sectors_dict.get(sid, {})
		if not bool(st.get("conquered", false)):
			continue
		var assigned_p: int = int(st.get("assigned_party_index", -1))
		var heroes: Array[Dictionary] = _get_valid_dispatched_heroes_for_party(assigned_p)
		if heroes.is_empty():
			continue
		var tier: int = clampi(int(tpl.get("danger_tier", 1)), 1, 5)
		var patrol_exp: int = 12 + tier * 6
		for h in heroes:
			grant_hero_exp(int(h.get("uid", -1)), patrol_exp, false)
		if not scout_weaken_added and (current_day % 5 == 0) and outpost_weakened_stacks < 3:
			outpost_weakened_stacks += 1
			scout_weaken_added = true
		dispatch_notes.append("%s(%d군·EXP+%d)" % [str(tpl.get("name", sid)), assigned_p + 1, patrol_exp])
	if not dispatch_notes.is_empty():
		roster_changed.emit()
		var weak_s: String = " · 방어전 정찰 약화 +1" if scout_weaken_added else ""
		last_sector_dispatch_summary = "🛡 [구획 파견 순찰] %s — 점령 보급 ×1.5%s" % [", ".join(dispatch_notes), weak_s]
	else:
		last_sector_dispatch_summary = ""
	return inc


## 5일차 방어전 주기 종료 시: 모든 구획의 시야·구조물·점령 상태를 영속 유지하고,
## 이미 생성된 구획의 빈 경로(EMPTY)에만 잔당 순찰대(ambush_armed)를 소수(1~2기) 최소 리스폰합니다.
func refresh_world_sectors_after_defense() -> int:
	ensure_world_sector_state(false)
	var tuning: Dictionary = DataManager.get_world_sector_tuning()
	var min_p: int = clampi(int(tuning.get("defense_cycle_patrol_respawn_min", 1)), 0, 4)
	var max_p: int = clampi(int(tuning.get("defense_cycle_patrol_respawn_max", 2)), min_p, 5)
	var sectors_dict: Dictionary = world_sector_state.get("sectors", {})
	var total_spawned: int = 0

	for sid in sectors_dict:
		var st: Dictionary = sectors_dict[sid]
		if typeof(st) != TYPE_DICTIONARY:
			continue
		var gs: Dictionary = st.get("grid_state", {})
		if typeof(gs) != TYPE_DICTIONARY or gs.is_empty():
			continue
		var raw_tiles: Variant = gs.get("tiles", [])
		if typeof(raw_tiles) != TYPE_ARRAY or (raw_tiles as Array).is_empty():
			continue
		var tiles_arr: Array = raw_tiles as Array
		var px: int = int(gs.get("player_x", -1))
		var py: int = int(gs.get("player_y", -1))
		var candidates: Array[int] = []
		for i in range(tiles_arr.size()):
			var td: Variant = tiles_arr[i]
			if typeof(td) != TYPE_DICTIONARY:
				continue
			var tile_d: Dictionary = td as Dictionary
			# FieldTileType.EMPTY == 1
			if int(tile_d.get("type", -1)) == 1 and not bool(tile_d.get("ambush_armed", false)):
				if int(tile_d.get("x", -1)) == px and int(tile_d.get("y", -1)) == py:
					continue
				candidates.append(i)
		if not candidates.is_empty():
			candidates.shuffle()
			var want: int = randi_range(min_p, max_p)
			var spawn_n: int = mini(want, candidates.size())
			for j in range(spawn_n):
				(tiles_arr[candidates[j]] as Dictionary)["ambush_armed"] = true
			total_spawned += spawn_n
		gs["threat_level"] = maxi(0, int(gs.get("threat_level", 0)) - 25)
		st["patrol_respawn_cycle"] = int(st.get("patrol_respawn_cycle", 0)) + 1

	# 활성 구획 미러링 동기화
	var act_id: String = str(world_sector_state.get("active_sector_id", ""))
	if not act_id.is_empty() and sectors_dict.has(act_id):
		var act_gs: Dictionary = (sectors_dict[act_id] as Dictionary).get("grid_state", {})
		if not act_gs.is_empty():
			field_dungeon_state = act_gs.duplicate(true)
			field_dungeon_state["sector_id"] = act_id
	dungeon_threat_enemy_mult = 1.0
	dungeon_threat_loot_mult = 1.0
	dungeon_threat_equip_bonus = 0.0
	dungeon_run_spd_bonus = 0
	dungeon_state_changed.emit()
	return total_spawned


## 구형 세이브(단일 field_dungeon_state) 로드 시 크래시 없이 새 2단 구획 구조로 안전 마이그레이션합니다.
func migrate_legacy_dungeon_state_to_sectors() -> void:
	ensure_world_sector_state(false)
	var mode_key: String = str(world_sector_state.get("mode", game_mode))
	var templates: Array[Dictionary] = DataManager.get_world_sectors_for_mode(mode_key)
	if templates.is_empty():
		return
	var sectors_dict: Dictionary = world_sector_state.get("sectors", {})
	var first_sid: String = str(templates[0].get("id", ""))
	for tpl in templates:
		if bool(tpl.get("is_starting_sector", false)):
			first_sid = str(tpl.get("id", ""))
			break
	if first_sid.is_empty() or not sectors_dict.has(first_sid):
		return

	if not field_dungeon_state.is_empty() and typeof(field_dungeon_state.get("tiles", null)) == TYPE_ARRAY and not (field_dungeon_state["tiles"] as Array).is_empty():
		var first_rt: Dictionary = sectors_dict[first_sid]
		if (first_rt.get("grid_state", {}) as Dictionary).is_empty():
			var tiles_arr: Array = field_dungeon_state["tiles"] as Array
			var rev_cnt: int = 0
			var non_wall_cnt: int = 0
			for td in tiles_arr:
				if typeof(td) != TYPE_DICTIONARY:
					continue
				var ttype: int = int((td as Dictionary).get("type", 2))
				if ttype != 2:
					non_wall_cnt += 1
					if bool((td as Dictionary).get("revealed", false)):
						rev_cnt += 1
			var exp_ratio: float = clampf(float(rev_cnt) / float(maxi(1, non_wall_cnt)), 0.0, 1.0)
			var migrated_gs: Dictionary = field_dungeon_state.duplicate(true)
			migrated_gs["migrated_from_legacy"] = true
			migrated_gs["sector_id"] = first_sid
			first_rt["grid_state"] = migrated_gs
			first_rt["explored_ratio"] = exp_ratio
			world_sector_state["active_sector_id"] = first_sid
			selected_sector_id = first_sid


func buy_item_from_shop(item_id: String, qty: int = 1) -> Dictionary:
	var it: Dictionary = DataManager.get_item(item_id)
	if it.is_empty() or qty <= 0:
		return {"bought": false, "reason": "INVALID_ITEM"}
	var raw_cost: Dictionary = it.get("buy_cost", {"gold": 15})
	var total_cost: Dictionary = {}
	for k in raw_cost:
		var v: int = int(raw_cost[k]) * qty
		if v > 0:
			total_cost[str(k)] = v
	if total_cost.is_empty():
		total_cost["gold"] = 15 * qty
	if not spend_resources(total_cost):
		return {"bought": false, "reason": "NO_RESOURCES", "cost": total_cost}
	add_item(item_id, qty)
	return {"bought": true, "item": it, "qty": qty, "cost": total_cost}


func has_played_story(story_id: String) -> bool:
	return played_story_ids.has(story_id)


func mark_story_played(story_id: String) -> void:
	if not story_id.is_empty() and not played_story_ids.has(story_id):
		played_story_ids.append(story_id)


func set_story_flag(flag_key: String, value: Variant = true) -> void:
	if not flag_key.is_empty():
		story_flags[flag_key] = value


func get_story_flag(flag_key: String, default_val: Variant = false) -> Variant:
	return story_flags.get(flag_key, default_val)


func request_story(story_id: String) -> void:
	if is_roguelike_mode():
		return
	if not story_id.is_empty():
		story_requested.emit(story_id)


func has_resolved_once_event(event_id: String) -> bool:
	return not event_id.is_empty() and resolved_once_event_ids.has(event_id)


func mark_once_event_resolved(event_id: String) -> void:
	if not event_id.is_empty() and not resolved_once_event_ids.has(event_id):
		resolved_once_event_ids.append(event_id)


func set_upcoming_defense_elements(elems: Array[String]) -> void:
	upcoming_defense_elements.clear()
	for e in elems:
		var eu: String = e.strip_edges().to_upper()
		if not eu.is_empty() and not upcoming_defense_elements.has(eu):
			upcoming_defense_elements.append(eu)
	dungeon_state_changed.emit()


func get_upcoming_defense_elements_text() -> String:
	if upcoming_defense_elements.is_empty():
		return "미확인 (평일 던전 탐사 시 동기화)"
	var names: PackedStringArray = []
	for e in upcoming_defense_elements:
		names.append(DataManager.get_element_name(e))
	return ", ".join(names)


# ==========================================
# 연구소 기술 해금 상태 관리
# ==========================================
func get_research_passive_bonuses() -> Dictionary:
	var out: Dictionary = {
		"farm_yield_bonus": 0.0,
		"mill_yield_bonus": 0.0,
		"tower_atk_bonus": 0.0,
		"tower_haste_bonus": 0.0,
		"wall_auto_repair": 0.0,
		"dungeon_vision_bonus": 0.0,
		"fatigue_reduce_bonus": 0.0,
		"max_mana_pct_bonus": 0.0,
		"mana_regen_bonus": 0.0,
		"deploy_cost_bonus": 0.0,
	}
	for r_tpl in DataManager.researches:
		var rid: String = str(r_tpl.get("id", ""))
		var lv: int = get_research_level(rid)
		if lv <= 0:
			continue
		var pb: Variant = r_tpl.get("passive_bonuses", {})
		if typeof(pb) != TYPE_DICTIONARY:
			continue
		for k in (pb as Dictionary):
			var ks: String = str(k)
			out[ks] = float(out.get(ks, 0.0)) + float((pb as Dictionary)[k]) * float(lv)
	return out


func is_research_repeatable(research_id: String) -> bool:
	var r_tpl: Dictionary = DataManager.get_research(research_id)
	return bool(r_tpl.get("repeatable", false))


func get_research_max_level(research_id: String) -> int:
	var r_tpl: Dictionary = DataManager.get_research(research_id)
	if bool(r_tpl.get("repeatable", false)):
		return maxi(1, int(r_tpl.get("max_level", 5)))
	return 1


func get_research_level(research_id: String) -> int:
	if research_id.is_empty():
		return 0
	if is_research_repeatable(research_id):
		var lv: int = int(repeatable_research_levels.get(research_id, 0))
		if lv <= 0 and completed_research_ids.has(research_id):
			lv = 1
		return clampi(lv, 0, get_research_max_level(research_id))
	return 1 if completed_research_ids.has(research_id) else 0


func get_effective_research_cost(research_id: String) -> Dictionary:
	var res: Dictionary = DataManager.get_research(research_id)
	var base_cost: Dictionary = res.get("cost", {"gold": 25, "materials": 15})
	if not is_research_repeatable(research_id):
		return base_cost.duplicate(true)
	var cur_lv: int = get_research_level(research_id)
	var mult: float = 1.0 + float(cur_lv) * 0.35
	var out: Dictionary = {}
	for k in base_cost:
		out[k] = roundi(float(base_cost[k]) * mult)
	return out


func is_research_completed(research_id: String) -> bool:
	if research_id.is_empty():
		return true
	if is_research_repeatable(research_id):
		return get_research_level(research_id) >= get_research_max_level(research_id)
	return completed_research_ids.has(research_id)


func is_research_in_progress() -> bool:
	return not active_research_id.is_empty() and active_research_days_left > 0


func can_start_research(research_id: String) -> bool:
	if is_research_completed(research_id) or is_research_in_progress():
		return false
	if not can_spend_town_ap(1):
		return false
	var res: Dictionary = DataManager.get_research(research_id)
	if res.is_empty():
		return false
	var prereq: String = str(res.get("prerequisite_id", ""))
	if not prereq.is_empty() and get_research_level(prereq) < 1:
		return false
	return can_afford(get_effective_research_cost(research_id))


func start_research(research_id: String) -> Dictionary:
	if is_research_completed(research_id):
		return {"ok": false, "reason": "이미 최대 레벨까지 완료된 연구입니다."}
	if is_research_in_progress():
		var cur_res: Dictionary = DataManager.get_research(active_research_id)
		return {"ok": false, "reason": "이미 [%s] 연구가 진행 중입니다. (남은 %d일)" % [str(cur_res.get("name", active_research_id)), active_research_days_left]}
	var res: Dictionary = DataManager.get_research(research_id)
	if res.is_empty():
		return {"ok": false, "reason": "유효하지 않은 연구입니다."}
	var prereq: String = str(res.get("prerequisite_id", ""))
	if not prereq.is_empty() and get_research_level(prereq) < 1:
		return {"ok": false, "reason": "선행 연구를 먼저 완료해야 합니다."}
	if not can_spend_town_ap(1):
		return {"ok": false, "reason": "오늘의 영지 행동력(AP)이 부족합니다."}
	var cost: Dictionary = get_effective_research_cost(research_id)
	if not spend_resources(cost):
		return {"ok": false, "reason": "자원이 부족해 연구에 착수할 수 없습니다."}
	spend_town_ap(1)
	active_research_id = research_id
	active_research_days_left = get_effective_research_duration_days(int(res.get("duration_days", 1)))
	complete_beginner_goal("goal_research")
	research_changed.emit()
	facilities_changed.emit()
	return {
		"ok": true,
		"id": research_id,
		"name": str(res.get("name", research_id)),
		"days": active_research_days_left,
		"next_level": get_research_level(research_id) + 1,
		"max_level": get_research_max_level(research_id),
	}


func advance_active_research_day() -> Dictionary:
	if active_research_id.is_empty():
		return {}
	var r_id: String = active_research_id
	var res: Dictionary = DataManager.get_research(r_id)
	var r_name: String = str(res.get("name", r_id))
	active_research_days_left = maxi(0, active_research_days_left - 1)
	if active_research_days_left <= 0:
		active_research_id = ""
		active_research_days_left = 0
		complete_research(r_id)
		return {
			"completed": true,
			"id": r_id,
			"name": r_name,
			"level": get_research_level(r_id),
			"max_level": get_research_max_level(r_id),
		}
	research_changed.emit()
	facilities_changed.emit()
	return {"completed": false, "id": r_id, "name": r_name, "days_left": active_research_days_left}


func complete_research(research_id: String) -> bool:
	if research_id.is_empty() or is_research_completed(research_id):
		return false
	if active_research_id == research_id:
		active_research_id = ""
		active_research_days_left = 0
	if is_research_repeatable(research_id):
		var max_lv: int = get_research_max_level(research_id)
		var next_lv: int = clampi(get_research_level(research_id) + 1, 1, max_lv)
		repeatable_research_levels[research_id] = next_lv
		if next_lv >= max_lv and not completed_research_ids.has(research_id):
			completed_research_ids.append(research_id)
	else:
		if not completed_research_ids.has(research_id):
			completed_research_ids.append(research_id)
	research_changed.emit()
	towers_changed.emit()
	facilities_changed.emit()
	return true


func is_tower_unlocked(tower_id: String) -> bool:
	var req_res: String = DataManager.get_required_research_for_tower(tower_id)
	if req_res.is_empty():
		return true
	return is_research_completed(req_res)


func is_equipment_blacksmith_craftable(equip_id: String) -> bool:
	var eq: Dictionary = DataManager.get_equipment(equip_id)
	if eq.is_empty():
		return false
	return bool(eq.get("craftable_in_blacksmith", not bool(eq.get("is_named", false))))


func is_equipment_research_unlocked(equip_id: String) -> bool:
	var req_res: String = DataManager.get_required_research_for_equip(equip_id)
	if req_res.is_empty():
		return true
	return is_research_completed(req_res)


# ==========================================
# 소비 아이템 / 포션 인벤토리 관리
# ==========================================
func init_starter_items() -> void:
	item_inventory.clear()
	var starter: Dictionary = {
		"item_hp_potion_small": 3,
		"item_stamina_tonic": 2,
		"item_fire_flask": 2,
		"item_war_elixir": 1,
		"item_revive_elixir": 1,
		"item_safe_beacon": 1,
	}
	for iid in starter:
		if not DataManager.get_item(iid).is_empty():
			item_inventory[iid] = int(starter[iid])
	inventory_changed.emit()


func get_item_count(item_id: String) -> int:
	return maxi(0, int(item_inventory.get(item_id, 0)))


func add_item(item_id: String, amount: int = 1) -> void:
	if item_id.is_empty() or amount <= 0:
		return
	item_inventory[item_id] = get_item_count(item_id) + amount
	inventory_changed.emit()


func consume_item(item_id: String, amount: int = 1) -> bool:
	if amount <= 0:
		return false
	var cur: int = get_item_count(item_id)
	if cur < amount:
		return false
	var next_cnt: int = cur - amount
	if next_cnt <= 0:
		item_inventory.erase(item_id)
	else:
		item_inventory[item_id] = next_cnt
	inventory_changed.emit()
	return true


func get_owned_items(combat_only: bool = false, dungeon_only: bool = false) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for it in DataManager.items:
		var iid: String = str(it.get("id", ""))
		var cnt: int = get_item_count(iid)
		if cnt <= 0:
			continue
		if combat_only and not bool(it.get("usable_in_combat", true)):
			continue
		if dungeon_only and not bool(it.get("usable_in_dungeon", false)):
			continue
		var entry: Dictionary = it.duplicate(true)
		entry["count"] = cnt
		out.append(entry)
	return out


# ==========================================
# 영지 단기 생산 디버프 & 반란 위험도 관리
# ==========================================
func _evaluate_morale_territory_debuff() -> void:
	if citizen_morale < 25:
		apply_territory_production_debuff("민심 붕괴 · 대거 태업", 0.45, 3)
	elif citizen_morale < 45:
		apply_territory_production_debuff("사기 저하 · 작업 태업", 0.25, 2)
	elif citizen_morale >= 65 and (territory_debuff_name.begins_with("사기") or territory_debuff_name.begins_with("민심")):
		territory_debuff_name = ""
		territory_debuff_rate = 0.0
		territory_debuff_days = 0
		facilities_changed.emit()


func apply_territory_production_debuff(debuff_name: String, penalty_rate: float, days: int) -> void:
	var clamped_rate: float = clampf(penalty_rate, 0.0, 0.80)
	if territory_debuff_days <= 0 or clamped_rate >= territory_debuff_rate:
		territory_debuff_name = debuff_name
		territory_debuff_rate = clamped_rate
		territory_debuff_days = maxi(territory_debuff_days, days)
	else:
		territory_debuff_days = maxi(territory_debuff_days, days)
	facilities_changed.emit()


func tick_territory_debuff_day() -> void:
	if uprising_cooldown_days > 0:
		uprising_cooldown_days -= 1
	if forced_directive_days > 0:
		forced_directive_days -= 1
		if forced_directive_days <= 0:
			forced_directive_key = ""
	if forced_tax_days > 0:
		forced_tax_days -= 1
		if forced_tax_days <= 0:
			forced_tax_key = ""
	if forced_ration_days > 0:
		forced_ration_days -= 1
		if forced_ration_days <= 0:
			forced_ration_key = ""
	forced_schedule_mode = ""
	if territory_debuff_days > 0:
		territory_debuff_days -= 1
		if territory_debuff_days <= 0:
			territory_debuff_name = ""
			territory_debuff_rate = 0.0
	if unity_buff_days > 0:
		unity_buff_days -= 1
		if unity_buff_days <= 0:
			unity_buff_reason = ""
			unity_banner_message = ""
	_evaluate_morale_territory_debuff()
	facilities_changed.emit()


func get_territory_production_multiplier() -> float:
	var base_mult: float = 1.0
	if territory_debuff_days > 0 and territory_debuff_rate > 0.0:
		base_mult = maxf(0.20, 1.0 - territory_debuff_rate)
	if unity_buff_days > 0:
		base_mult *= 1.10
	return base_mult


# ==========================================
# 초반 초임 지휘관 목표 · 영지 결속 버프 · 단기 위기 예보 · 디펜스 확정 장비 상자
# ==========================================
func is_beginner_goal_completed(goal_id: String) -> bool:
	return completed_beginner_goals.has(goal_id)


func get_next_beginner_goal() -> Dictionary:
	for g in BEGINNER_GOALS:
		if not is_beginner_goal_completed(str(g["id"])):
			return g
	return {}


func complete_beginner_goal(goal_id: String) -> bool:
	if goal_id.is_empty() or completed_beginner_goals.has(goal_id):
		return false
	for g in BEGINNER_GOALS:
		if str(g["id"]) == goal_id:
			completed_beginner_goals.append(goal_id)
			var rew: Dictionary = g.get("reward", {})
			if not rew.is_empty():
				apply_deltas(rew)
			var title: String = str(g.get("title", goal_id))
			var r_txt: String = str(g.get("reward_text", ""))
			beginner_goal_banner_text = "★ [초임 지휘관 목표 달성!] %s → %s 지급!" % [title, r_txt]
			beginner_goal_completed.emit(goal_id, title, r_txt)
			facilities_changed.emit()
			return true
	return false


func grant_territory_unity_buff(reason: String, days: int = 3) -> void:
	unity_buff_days = maxi(unity_buff_days, maxi(1, days))
	unity_buff_reason = reason
	unity_banner_message = "★ [영지 결속 발동!] %s → %d일간 영지 생산 +10%% · 영웅 피로도 누적 -15%%" % [reason, unity_buff_days]
	unity_buff_activated.emit(reason, unity_buff_days)
	facilities_changed.emit()


func is_unity_buff_active() -> bool:
	return unity_buff_days > 0


func get_unity_buff_summary() -> String:
	if unity_buff_days <= 0:
		return ""
	return "★ 영지 결속 [%s]: 생산 +10%% · 피로도 누적 -15%% (남은 %d일)" % [
		unity_buff_reason if not unity_buff_reason.is_empty() else "위기 극복",
		unity_buff_days,
	]


func get_active_forecast_banner_text() -> String:
	if active_forecast_crisis.is_empty():
		return ""
	var target_day: int = int(active_forecast_crisis.get("target_day", current_day))
	var d_left: int = maxi(0, target_day - current_day)
	var req_res: String = str(active_forecast_crisis.get("req_resource", "food"))
	var req_amt: int = int(active_forecast_crisis.get("req_amount", 40))
	var cur_amt: int = get_resource(req_res)
	var res_kr := {"food": "일반 식량", "materials": "자재", "gold": "골드"}
	var met_tag: String = "✔ 달성 준비 완료" if cur_amt >= req_amt else "⚠ 부족 (%d/%d)" % [cur_amt, req_amt]
	return "⏳ [D-%d %s] 목표 비축: %s %d (%s) — 달성 시 사기 +6 · 3일 영지 결속" % [
		d_left,
		str(active_forecast_crisis.get("title", "단기 위기 예보")),
		str(res_kr.get(req_res, req_res)),
		req_amt,
		met_tag,
	]


## 10~15일 간격(1년차 로그라이크는 5~8일 간격)으로 아침 내정에 '3일 뒤 단기 위기/비축 예보' 발생
func maybe_roll_short_term_forecast() -> Dictionary:
	if not active_forecast_crisis.is_empty():
		return {}
	var min_start_day: int = 4 if is_roguelike_mode() else 8
	if current_day < min_start_day:
		return {}
	var since_last: int = current_day - last_forecast_day
	var min_gap: int = 5 if is_roguelike_mode() else 10
	var max_gap: int = 8 if is_roguelike_mode() else 15
	var daily_chance: float = 0.60 if is_roguelike_mode() else 0.38
	if since_last < min_gap:
		return {}
	if since_last < max_gap and randf() > daily_chance:
		return {}
	var stage: int = TimeManager.get_event_stage() if TimeManager != null else 1
	var templates: Array[Dictionary] = [
		{
			"id": "forecast_cold_snap",
			"title": "갑작스러운 한파 내습 예보",
			"req_resource": "food",
			"req_amount": 38 + (stage - 1) * 14,
			"desc": "기상 정찰대가 3일 뒤 강풍과 한파가 영지를 덮칠 것이라 보고했습니다. 비상 연장 교대나 배급 조절로 식량을 충분히 비축해 두십시오.",
		},
		{
			"id": "forecast_siege_materials",
			"title": "대규모 외곽 습격 대비 자재 보강 예보",
			"req_resource": "materials",
			"req_amount": 36 + (stage - 1) * 14,
			"desc": "전초 감시병이 3일 뒤 성벽 보강이 시급할 만큼 대규모 적 움직임을 포착했습니다. 작업장 인력을 돌려 자재를 확보하십시오.",
		},
		{
			"id": "forecast_war_chest",
			"title": "왕국 변경 군자금 감사 예보",
			"req_resource": "gold",
			"req_amount": 110 + (stage - 1) * 45,
			"desc": "3일 뒤 왕국 변경 감찰관이 성채의 방위 군자금 비축량을 점검합니다. 세율 조정이나 던전 원정으로 국고를 채워두십시오.",
		},
	]
	var chosen: Dictionary = templates[randi() % templates.size()].duplicate(true)
	chosen["issued_day"] = current_day
	chosen["target_day"] = current_day + 3
	active_forecast_crisis = chosen
	last_forecast_day = current_day
	facilities_changed.emit()
	return active_forecast_crisis


## 단기 예보 마감일 도달 시 비축 목표 판정 및 보상/페널티 적용
func resolve_due_short_term_forecast() -> Dictionary:
	if active_forecast_crisis.is_empty():
		return {}
	var target_day: int = int(active_forecast_crisis.get("target_day", 999999))
	if current_day < target_day:
		return {}
	var fc: Dictionary = active_forecast_crisis.duplicate(true)
	active_forecast_crisis.clear()
	var req_res: String = str(fc.get("req_resource", "food"))
	var req_amt: int = int(fc.get("req_amount", 40))
	var cur_amt: int = get_resource(req_res)
	var title: String = str(fc.get("title", "단기 위기 예보"))
	var res_kr := {"food": "일반 식량", "materials": "자재", "gold": "골드"}
	if cur_amt >= req_amt:
		add_morale(6)
		grant_territory_unity_buff("%s 대비 완료" % title, 3)
		last_forecast_result_banner = "★ [위기 대비 성공!] %s (%s %d/%d 달성) → 사기 +6 · 3일간 영지 결속 발동!" % [
			title, str(res_kr.get(req_res, req_res)), cur_amt, req_amt
		]
		return {"resolved": true, "success": true, "message": last_forecast_result_banner}
	else:
		add_morale(-8)
		apply_territory_production_debuff("위기 대비 미흡 · 혼란", 0.15, 2)
		last_forecast_result_banner = "⚠ [위기 대비 미달] %s (%s %d/%d 부족) → 사기 -8 · 2일간 생산 -15%%" % [
			title, str(res_kr.get(req_res, req_res)), cur_amt, req_amt
		]
		return {"resolved": true, "success": false, "message": last_forecast_result_banner}


## 5일차/30일차 디펜스 승리 시 진행도 비례 확정 장비 상자 1종 즉시 획득
func roll_defense_victory_equipment(is_monthly_boss: bool = false) -> Dictionary:
	if DataManager == null or DataManager.equipments.is_empty():
		return {}
	var stage: int = TimeManager.get_event_stage() if TimeManager != null else 1
	var target_rarities: Array[String] = []
	if is_monthly_boss:
		target_rarities = ["SSR", "SR"] if stage >= 3 else ["SR", "R"]
	elif stage >= 4:
		target_rarities = ["SSR", "SR"]
	elif stage >= 2:
		target_rarities = ["SR", "R"]
	else:
		target_rarities = ["R", "SR", "N"]

	var primary_pool: Array[Dictionary] = []
	var fallback_pool: Array[Dictionary] = []
	for eq in DataManager.equipments:
		var eid: String = str(eq.get("id", ""))
		if not can_obtain_equipment(eid):
			continue
		var r: String = DataManager.normalize_rarity(eq.get("rarity", "N"))
		fallback_pool.append(eq)
		if r in target_rarities:
			primary_pool.append(eq)

	var pool: Array[Dictionary] = primary_pool if not primary_pool.is_empty() else fallback_pool
	if pool.is_empty():
		return {}
	var chosen: Dictionary = pool[randi() % pool.size()]
	var chosen_id: String = str(chosen.get("id", ""))
	var inst: Dictionary = add_equipment_to_inventory(chosen_id, true)
	if inst.is_empty():
		return {}
	return {
		"inst_id": int(inst.get("inst_id", -1)),
		"equip_id": chosen_id,
		"name": str(chosen.get("name", chosen_id)),
		"rarity": DataManager.normalize_rarity(chosen.get("rarity", "N")),
	}


func get_territory_debuff_summary() -> String:
	if territory_debuff_days <= 0 or territory_debuff_rate <= 0.0:
		return ""
	return "⚠ 영지 디버프 [%s]: 식량·자재 생산 -%d%% (남은 %d일)" % [
		territory_debuff_name,
		roundi(territory_debuff_rate * 100.0),
		territory_debuff_days,
	]


func add_rebellion_risk(delta: int) -> void:
	rebellion_risk = clampi(rebellion_risk + delta, 0, 10)
	if delta > 0:
		bad_choice_streak += 1
	elif delta < 0:
		bad_choice_streak = 0
	morale_changed.emit(citizen_morale)


func should_trigger_rebellion_event() -> bool:
	return rebellion_suppression_active or rebellion_risk >= 6 or (bad_choice_streak >= 2 and citizen_morale < 45) or citizen_morale <= 25


## 반란 이벤트 발생 확률:
## - 초반 6일, 진압 쿨타임, 또는 안정 상태(위험도 < 3 & 사기 >= 60)에서는 0% 고정
## - 위험도 7 이상 위기 상태에서는 25~50%로 가파르게 상승
func get_rebellion_event_probability() -> float:
	if current_day < 7 or uprising_cooldown_days > 0:
		return 0.0
	if rebellion_risk < 3 and citizen_morale >= 60:
		return 0.0
	var morale_pressure: float = 0.06 if citizen_morale < 30 else (0.03 if citizen_morale < 50 else 0.0)
	var streak_pressure: float = 0.03 if bad_choice_streak >= 2 else 0.0
	if rebellion_risk >= 7:
		var high_base: float = 0.25 + float(rebellion_risk - 7) * 0.075
		return clampf(high_base + morale_pressure + streak_pressure, 0.25, 0.50)
	var mid_base: float = 0.02 + float(rebellion_risk) * 0.025
	return clampf(mid_base + morale_pressure + streak_pressure, 0.02, 0.22)


func roll_rebellion_event_trigger() -> bool:
	var prob: float = get_rebellion_event_probability()
	if prob <= 0.0:
		return false
	return randf() < prob


## 내정 반란 여파 활성화 또는 누적 위기 시 인간형 반란군/교단 주력 스폰 판단
func is_rebellion_humanoid_preferred() -> bool:
	return rebellion_suppression_active or should_trigger_rebellion_event()


# ==========================================
# 유물 (Relic) 런 상태 · 효과 집계 · 공용 드래프트 · 컴팩트 HUD 바
# ==========================================
func has_relic(relic_id: String) -> bool:
	var rid: String = relic_id.strip_edges()
	for entry in owned_relics:
		if str(entry.get("id", "")) == rid and int(entry.get("stacks", 1)) > 0:
			return true
	return false


func get_relic_stacks(relic_id: String) -> int:
	var rid: String = relic_id.strip_edges()
	for entry in owned_relics:
		if str(entry.get("id", "")) == rid:
			return maxi(0, int(entry.get("stacks", 1)))
	return 0


func get_owned_relic_entries() -> Array[Dictionary]:
	return owned_relics


const DEFAULT_MAX_RELIC_STACKS: int = 3


func get_relic_max_stacks(relic_or_id: Variant) -> int:
	var tpl: Dictionary = {}
	if typeof(relic_or_id) == TYPE_DICTIONARY:
		tpl = relic_or_id as Dictionary
	else:
		tpl = DataManager.get_relic(str(relic_or_id))
	if tpl.is_empty():
		return 1
	if not bool(tpl.get("stackable", false)):
		return 1
	var raw_max: int = int(tpl.get("max_stacks", DEFAULT_MAX_RELIC_STACKS))
	return clampi(raw_max if raw_max > 0 else DEFAULT_MAX_RELIC_STACKS, 1, 5)


func add_relic(relic_id: String, source_tag: String = "") -> bool:
	var rid: String = relic_id.strip_edges()
	if rid.is_empty():
		return false
	var tpl: Dictionary = DataManager.get_relic(rid)
	if tpl.is_empty():
		return false
	var max_st: int = get_relic_max_stacks(tpl)
	var existing_idx: int = -1
	for i in range(owned_relics.size()):
		if str(owned_relics[i].get("id", "")) == rid:
			existing_idx = i
			break
	if existing_idx != -1:
		var cur_st: int = maxi(1, int(owned_relics[existing_idx].get("stacks", 1)))
		if cur_st >= max_st:
			return false
		owned_relics[existing_idx]["stacks"] = cur_st + 1
		if not source_tag.strip_edges().is_empty():
			owned_relics[existing_idx]["source"] = source_tag.strip_edges()
	else:
		owned_relics.append({
			"id": rid,
			"stacks": 1,
			"source": source_tag.strip_edges(),
			"acquired_day": current_day,
		})

	# 즉시 반영이 필요한 성벽 최대 HP 유물 효과 적용
	for eff in tpl.get("effects", []):
		if typeof(eff) == TYPE_DICTIONARY and str((eff as Dictionary).get("type", "")) == "wall_max_hp_flat":
			var hp_gain: int = maxi(0, roundi(float((eff as Dictionary).get("value", 0.0))))
			if hp_gain > 0:
				wall_max_hp += hp_gain
				wall_hp = mini(wall_max_hp, wall_hp + hp_gain)
				wall_hp_changed.emit(wall_hp, wall_max_hp)

	relics_changed.emit()
	facilities_changed.emit()
	towers_changed.emit()
	party_presets_changed.emit()
	return true


func get_relic_bonus(effect_type: String, target: String = "") -> float:
	var key: String = effect_type.strip_edges()
	if key.is_empty() or owned_relics.is_empty():
		return 0.0
	var tgt: String = target.strip_edges().to_lower()
	var total: float = 0.0
	for entry in owned_relics:
		var rid: String = str(entry.get("id", ""))
		var stacks: int = maxi(1, int(entry.get("stacks", 1)))
		var tpl: Dictionary = DataManager.get_relic(rid)
		if tpl.is_empty() or not bool(tpl.get("enabled", true)):
			continue
		for eff in tpl.get("effects", []):
			if typeof(eff) != TYPE_DICTIONARY:
				continue
			var ed: Dictionary = eff as Dictionary
			if str(ed.get("type", "")) != key:
				continue
			if not tgt.is_empty():
				var etgt: String = str(ed.get("target", "")).strip_edges().to_lower()
				if not etgt.is_empty() and etgt != "all" and etgt != tgt:
					continue
			total += float(ed.get("value", 0.0)) * float(stacks)
	return total


func show_relic_detail_popup(relic_or_id: Variant, owned_entry: Dictionary = {}) -> void:
	var tpl: Dictionary = {}
	if typeof(relic_or_id) == TYPE_DICTIONARY:
		tpl = relic_or_id as Dictionary
	else:
		tpl = DataManager.get_relic(str(relic_or_id))
	if tpl.is_empty():
		return
	var rid: String = str(tpl.get("id", ""))
	var rarity: String = str(tpl.get("rarity", "COMMON"))
	var r_col: Color = DataManager.get_relic_rarity_color(rarity)
	var cat_lbl: String = DataManager.get_relic_category_label(str(tpl.get("category", "DEFENSE")))
	var stacks: int = maxi(1, int(owned_entry.get("stacks", get_relic_stacks(rid) if has_relic(rid) else 1)))
	var title_str: String = "%s%s" % [str(tpl.get("name", rid)), (" ×%d" % stacks) if stacks > 1 else ""]
	var scopes: Array = tpl.get("mode_scope", ["ALL"])
	var scope_names: PackedStringArray = []
	for sc in scopes:
		scope_names.append(str(DataManager.RELIC_MODE_SCOPE_LABELS.get(str(sc), str(sc))))
	var subtitle: String = "%s  |  분류: %s  |  적용 모드: %s" % [
		DataManager.get_relic_rarity_label(rarity),
		cat_lbl,
		", ".join(scope_names),
	]
	var lines: PackedStringArray = []
	lines.append("[b][color=#f5d07a]■ 적용 효과[/color][/b]")
	for eff in tpl.get("effects", []):
		if typeof(eff) == TYPE_DICTIONARY:
			var eff_txt: String = DataManager.format_relic_effect_korean(eff as Dictionary, stacks)
			var tgt: String = str((eff as Dictionary).get("target", "")).strip_edges()
			var tgt_tag: String = (" [color=#9bb2cc](대상: %s)[/color]" % tgt) if not tgt.is_empty() else ""
			lines.append("• [color=#7cf5a4]%s[/color]%s" % [eff_txt, tgt_tag])
	var desc: String = str(tpl.get("description", "")).strip_edges()
	if not desc.is_empty():
		lines.append("")
		lines.append("[b][color=#f5d07a]■ 유물 설명[/color][/b]")
		lines.append(desc)
	lines.append("")
	lines.append("[b][color=#f5d07a]■ 획득 · 속성 정보[/color][/b]")
	var max_st_disp: int = get_relic_max_stacks(tpl)
	lines.append("• 중첩 가능 여부: %s" % (("중첩 가능 (최대 %d중첩 · 현재 %d/%d)" % [max_st_disp, stacks, max_st_disp]) if bool(tpl.get("stackable", false)) else "고유 유물 (중복 획득 불가)"))
	var src_str: String = str(owned_entry.get("source", "")).strip_edges()
	var acq_day: int = int(owned_entry.get("acquired_day", 0))
	if not src_str.is_empty() or acq_day > 0:
		var src_kr: String = src_str
		match src_str.to_lower():
			"defense_boss":
				src_kr = "방어전 월말/최종 보스 격파"
			"miniboss", "mini_dungeon_boss":
				src_kr = "중간보스 / 미니던전 정복"
			"large_camp", "camp":
				src_kr = "대형 야영지 발굴"
			"debug":
				src_kr = "디버그 테스트 지급"
		lines.append("• 획득 출처: %s%s" % [src_kr if not src_kr.is_empty() else "런 보상", (" (%d일차)" % acq_day) if acq_day > 0 else ""])
	show_detail_popup(title_str, subtitle, "\n".join(lines), r_col, rarity)


func _ensure_relic_draft_overlay() -> CanvasLayer:
	if _relic_draft_overlay != null and is_instance_valid(_relic_draft_overlay):
		return _relic_draft_overlay
	_relic_draft_overlay = RELIC_DRAFT_OVERLAY_SCRIPT.new()
	_relic_draft_overlay.name = "GlobalRelicDraftOverlay"
	_relic_draft_overlay.connect("draft_resolved", func(rid: String, skipped: bool, skip_gold: int) -> void:
		relic_draft_completed.emit(rid, skipped, skip_gold)
	)
	add_child(_relic_draft_overlay)
	return _relic_draft_overlay


## 보스·중간보스·대형야영지 공용 유물 3택 1 선택 모달을 띄웁니다.
## - 현재 game_mode(mode_scope), enabled, 미보유(stackable==false) 조건으로 필터링
## - rarity_weights 예: {"COMMON": 40, "RARE": 35, "EPIC": 20, "LEGENDARY": 5}
func offer_relic_draft(
	source_tag: String,
	count: int = 3,
	rarity_weights: Dictionary = {},
	on_finished: Callable = Callable()
) -> bool:
	var pool: Array[Dictionary] = []
	for r in DataManager.relics:
		if not bool(r.get("enabled", true)):
			continue
		if not DataManager.is_relic_allowed_in_mode(r, game_mode):
			continue
		var rid: String = str(r.get("id", ""))
		if get_relic_stacks(rid) >= get_relic_max_stacks(r):
			continue
		pool.append(r)

	if pool.is_empty():
		# 모든 유물이 최대 중첩에 도달한 경우 빈 드래프트 대신 보상 골드로 안전 정산
		apply_deltas({"gold": 120})
		relic_draft_completed.emit("", true, 120)
		if on_finished.is_valid():
			on_finished.call({"id": "", "skipped": true, "skip_gold": 120})
		return true

	var default_weights: Dictionary = {
		"COMMON": 42.0,
		"RARE": 33.0,
		"EPIC": 18.0,
		"LEGENDARY": 7.0,
	}
	var src_norm: String = source_tag.strip_edges().to_lower()
	if src_norm == "defense_boss" or src_norm == "sector_clear":
		default_weights = {"COMMON": 18.0, "RARE": 37.0, "EPIC": 30.0, "LEGENDARY": 15.0}
	elif src_norm == "large_camp":
		default_weights = {"COMMON": 24.0, "RARE": 40.0, "EPIC": 26.0, "LEGENDARY": 10.0}
	elif src_norm == "mini_dungeon":
		default_weights = {"COMMON": 30.0, "RARE": 38.0, "EPIC": 24.0, "LEGENDARY": 8.0}
	var weights: Dictionary = default_weights.duplicate()
	for rk in rarity_weights:
		weights[str(rk).strip_edges().to_upper()] = maxf(0.0, float(rarity_weights[rk]))

	var chosen: Array[Dictionary] = []
	var remaining: Array[Dictionary] = pool.duplicate()
	var target_count: int = clampi(count, 1, 4)
	while chosen.size() < target_count and not remaining.is_empty():
		var total_w: float = 0.0
		for cand in remaining:
			var rw: float = maxf(0.1, float(weights.get(str(cand.get("rarity", "COMMON")), 10.0)))
			total_w += rw
		var roll: float = randf() * total_w
		var acc: float = 0.0
		var pick_idx: int = remaining.size() - 1
		for i in range(remaining.size()):
			var rw2: float = maxf(0.1, float(weights.get(str(remaining[i].get("rarity", "COMMON")), 10.0)))
			acc += rw2
			if roll <= acc:
				pick_idx = i
				break
		chosen.append(remaining[pick_idx])
		remaining.remove_at(pick_idx)

	var skip_gold: int = 50 if src_norm in ["defense_boss", "sector_clear"] else (40 if src_norm in ["large_camp", "mini_dungeon"] else 35)
	var overlay: CanvasLayer = _ensure_relic_draft_overlay()
	overlay.call("open_draft", chosen, source_tag, skip_gold, on_finished)
	return true


## 마을·던전·방어전 HUD 공용 보유 유물 컴팩트 아이콘 바 채우기 (GEMINI.md 4대 철칙 준수)
func populate_relic_hud_bar(container: HBoxContainer, empty_hint: String = "유물 없음") -> void:
	if container == null or not is_instance_valid(container):
		return
	clear_children(container)

	var hdr := Label.new()
	hdr.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hdr.add_theme_font_size_override("font_size", 11)
	hdr.modulate = Color(0.95, 0.82, 0.42)
	hdr.text = "🏺유물(%d):" % owned_relics.size()
	container.add_child(hdr)

	if owned_relics.is_empty():
		var empty_lbl := Label.new()
		empty_lbl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		empty_lbl.add_theme_font_size_override("font_size", 11)
		empty_lbl.modulate = Color(0.58, 0.64, 0.74)
		empty_lbl.text = empty_hint
		container.add_child(empty_lbl)
		return

	for entry in owned_relics:
		var rid: String = str(entry.get("id", ""))
		var tpl: Dictionary = DataManager.get_relic(rid)
		if tpl.is_empty():
			continue
		var stacks: int = maxi(1, int(entry.get("stacks", 1)))
		var r_col: Color = DataManager.get_relic_rarity_color(str(tpl.get("rarity", "COMMON")))
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(30, 28)
		btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		btn.icon = AssetManager.get_relic_icon(tpl)
		btn.expand_icon = true
		btn.text = ("×%d" % stacks) if stacks > 1 else ""
		btn.add_theme_font_size_override("font_size", 10)
		btn.add_theme_stylebox_override("normal", AssetManager.make_button_style(Color(r_col.r * 0.22, r_col.g * 0.22, r_col.b * 0.22, 0.92), r_col, 5))
		btn.add_theme_stylebox_override("hover", AssetManager.make_button_style(Color(r_col.r * 0.36, r_col.g * 0.36, r_col.b * 0.36, 0.98), r_col.lightened(0.25), 5))
		btn.add_theme_stylebox_override("pressed", AssetManager.make_button_style(Color(r_col.r * 0.16, r_col.g * 0.16, r_col.b * 0.16, 0.98), r_col, 5))
		btn.tooltip_text = "[%s] %s%s\n%s\n(클릭·우클릭: 상세 보기)" % [
			str(tpl.get("rarity", "COMMON")),
			str(tpl.get("name", rid)),
			(" ×%d" % stacks) if stacks > 1 else "",
			DataManager.format_relic_effects_summary(tpl, stacks, "\n"),
		]
		var entry_copy: Dictionary = entry.duplicate(true)
		var inspect_cb := func() -> void:
			show_relic_detail_popup(tpl, entry_copy)
		bind_inspect_interaction(btn, inspect_cb, inspect_cb)
		container.add_child(btn)


# ==========================================
# 공용 전투 결과 리포트 오버레이 (DefenseScene / OffenseScene 공용)
# ==========================================
func _ensure_combat_report_overlay() -> CanvasLayer:
	if _combat_report_overlay != null and is_instance_valid(_combat_report_overlay):
		return _combat_report_overlay
	_combat_report_overlay = COMBAT_REPORT_OVERLAY_SCRIPT.new()
	_combat_report_overlay.name = "GlobalCombatReportOverlay"
	add_child(_combat_report_overlay)
	return _combat_report_overlay


## 영웅별 전투 통계 배열을 받아 가로 막대그래프 + MVP 배지 리포트 모달을 표시합니다.
## 각 항목 딕셔너리: { "uid", "name", "rarity", "role_label", "damage_dealt", "healing_done", "damage_taken", "kills", "is_mvp"(선택) }
func show_combat_report(stats_array: Array, title: String = "전투 결과 리포트", subtitle: String = "") -> void:
	var overlay: CanvasLayer = _ensure_combat_report_overlay()
	overlay.call("open_report", stats_array, title, subtitle)


func hide_combat_report() -> void:
	if _combat_report_overlay != null and is_instance_valid(_combat_report_overlay):
		_combat_report_overlay.call("close_report")


# ==========================================
# 다음 방어전 웨이브 브리핑 (마을 [성벽] 탭 & 방어전 배치 준비 화면 공용)
# ==========================================
func get_upcoming_defense_briefing() -> Dictionary:
	var days_left: int = TimeManager.get_days_until_defense()
	var next_def_total_day: int = current_day + days_left
	var next_def_dom: int = ((TimeManager.current_day_of_month - 1 + days_left) % TimeManager.DAYS_PER_MONTH) + 1
	var is_monthly_boss: bool = (next_def_dom == TimeManager.DAYS_PER_MONTH) or (next_def_total_day > 0 and (next_def_total_day % 30) == 0)
	var is_final_boss: bool = (not is_endless_mode and not victory_achieved and next_def_total_day >= get_target_final_day())
	var is_boss_wave: bool = is_monthly_boss or is_final_boss

	var season_key: String = TimeManager.get_season_key()
	var cal_mult: float = get_calendar_difficulty_mult(0.0)
	var pref_humanoid: bool = is_rebellion_humanoid_preferred()

	# 예상 주 속성
	var elem_names: PackedStringArray = []
	if not upcoming_defense_elements.is_empty():
		for e in upcoming_defense_elements:
			elem_names.append(DataManager.get_element_badge_text(e))
	else:
		var sample_pool: Array[Dictionary] = DataManager.get_enemies_for_context(season_key, "NORMAL", [], pref_humanoid, cal_mult)
		var elem_counts: Dictionary = {}
		for en in sample_pool:
			var eid: String = str(en.get("element", "FIRE"))
			elem_counts[eid] = int(elem_counts.get(eid, 0)) + 1
		var keys: Array = elem_counts.keys()
		keys.sort_custom(func(a, b) -> bool: return int(elem_counts[a]) > int(elem_counts[b]))
		for i in range(mini(2, keys.size())):
			elem_names.append(DataManager.get_element_badge_text(str(keys[i])))
	var elements_text: String = ", ".join(elem_names) if not elem_names.is_empty() else "혼합 속성"

	# 주요 적 유형(아키타입) 집계
	var arch_tag_map: Dictionary = {
		"SWARMER": "군집 돌격",
		"VOLATILE": "자폭병",
		"SPITTER": "원거리 산성",
		"THORNBACK": "가시 반사",
		"BROODMOTHER": "분열 소환",
		"FOOTMAN": "근접 보병",
		"PHALANX": "중갑 방패",
		"CUTTHROAT": "고속 암살",
		"ARCHER": "원거리 궁수",
		"PREACHER": "치유·버프 교단",
		"SIEGE_CREW": "공성 병기",
	}
	var arch_counts: Dictionary = {}
	for t_type in ["NORMAL", "ELITE", "SIEGE"]:
		var pool_t: Array[Dictionary] = DataManager.get_enemies_for_context(season_key, t_type, upcoming_defense_elements, pref_humanoid, cal_mult)
		for en in pool_t:
			var ak: String = str(en.get("archetype", ""))
			if arch_tag_map.has(ak):
				arch_counts[ak] = int(arch_counts.get(ak, 0)) + (2 if t_type == "SIEGE" else 1)
	var arch_keys: Array = arch_counts.keys()
	arch_keys.sort_custom(func(a, b) -> bool: return int(arch_counts[a]) > int(arch_counts[b]))
	var main_types: PackedStringArray = []
	for i in range(mini(4, arch_keys.size())):
		main_types.append(str(arch_tag_map[arch_keys[i]]))
	if not main_types.has("공성 병기"):
		main_types.append("공성 병기")
	var types_text: String = " · ".join(main_types)

	# 예상 보스 후보
	var boss_tpl: Dictionary = {}
	var boss_name: String = ""
	var boss_title: String = ""
	var boss_elem: String = ""
	if is_boss_wave:
		var boss_pool: Array[Dictionary] = DataManager.get_enemies_for_context(season_key, "BOSS", upcoming_defense_elements, pref_humanoid, cal_mult)
		if boss_pool.is_empty():
			for en in DataManager.enemies:
				if DataManager.is_true_boss(en):
					boss_pool.append(en)
		if not boss_pool.is_empty():
			# 결정적 프리뷰 선택 (일수·웨이브 기반)
			var pick_i: int = (defense_wave + next_def_total_day) % boss_pool.size()
			boss_tpl = boss_pool[pick_i]
			boss_name = str(boss_tpl.get("name", "공성 보스"))
			var bcfg: Dictionary = DataManager.normalize_boss_config(boss_tpl.get("boss_config", {}))
			boss_title = str(bcfg.get("title", ""))
			boss_elem = DataManager.get_element_badge_text(str(boss_tpl.get("element", "DARK")))

	var boss_summary: String = "없음 (일반 공성 병기 말미 출현)"
	if is_boss_wave:
		var b_full: String = ("«%s» %s" % [boss_title, boss_name]) if not boss_title.is_empty() else boss_name
		var kind_lbl: String = "최종 결전 보스" if is_final_boss else "월말 공성 보스"
		boss_summary = "🔥 %s: %s (%s)" % [kind_lbl, b_full if not b_full.is_empty() else "거대 공성 보스", boss_elem]

	return {
		"days_left": days_left,
		"wave_num": defense_wave,
		"elements_text": elements_text,
		"types_text": types_text,
		"is_boss_wave": is_boss_wave,
		"is_final_boss": is_final_boss,
		"boss_template": boss_tpl,
		"boss_name": boss_name,
		"boss_title": boss_title,
		"boss_summary": boss_summary,
		"faction_label": "반란군·교단 인간형 우세" if pref_humanoid else "야생 괴물·공성군 우세",
		"compact_badge": "제%d차(%s) | 속성:[%s] | 유형:%s | 보스:%s" % [
			defense_wave,
			"오늘 D-Day" if days_left == 0 else "D-%d" % days_left,
			elements_text,
			types_text,
			boss_summary,
		],
	}


## 회차 종료(승리·패배·조기 귀환) 시 AccountManager 회차 연대기 저장용 스냅샷을 생성합니다.
func build_run_chronicle_snapshot(outcome: String, rank_str: String = "", reason: String = "") -> Dictionary:
	var party_list: Array[String] = []
	var active_heroes: Array[Dictionary] = get_active_party_heroes()
	var source_heroes: Array[Dictionary] = active_heroes if not active_heroes.is_empty() else hero_roster
	for h in source_heroes:
		var r: String = DataManager.normalize_rarity(h.get("rarity", "N"))
		var nm: String = str(h.get("name", "영웅"))
		var lv: int = int(h.get("level", 1))
		party_list.append("[%s]%s Lv.%d" % [r, nm, lv])
		if party_list.size() >= 6:
			break

	var relic_names: Array[String] = []
	for entry in owned_relics:
		var rid: String = str(entry.get("id", ""))
		var tpl: Dictionary = DataManager.get_relic(rid)
		var rname: String = str(tpl.get("name", rid))
		var st_cnt: int = maxi(1, int(entry.get("stacks", 1)))
		relic_names.append("%s×%d" % [rname, st_cnt] if st_cnt > 1 else rname)

	var conquered_cnt: int = 0
	var total_sec_cnt: int = 0
	var secs: Variant = world_sector_state.get("sectors", {})
	if typeof(secs) == TYPE_DICTIONARY:
		total_sec_cnt = (secs as Dictionary).size()
		for sk in (secs as Dictionary):
			var s_rt: Variant = (secs as Dictionary)[sk]
			if typeof(s_rt) == TYPE_DICTIONARY and bool((s_rt as Dictionary).get("conquered", false)):
				conquered_cnt += 1

	var final_rank: String = rank_str.strip_edges()
	if final_rank.is_empty():
		if outcome.strip_edges().to_upper() == "VICTORY":
			final_rank = str(evaluate_victory_rank().get("rank", "C"))
		else:
			final_rank = "-"

	var date_lbl: String = "%d년차 %s %d일" % [
		TimeManager.current_year,
		TimeManager.get_season_name(),
		TimeManager.current_day_of_month,
	]
	return {
		"recorded_at": Time.get_datetime_string_from_system(false, true),
		"game_mode": game_mode,
		"outcome": outcome.strip_edges().to_upper(),
		"rank": final_rank,
		"days_reached": maxi(1, current_day),
		"date_label": date_lbl,
		"reason": reason,
		"party_summary": party_list,
		"roster_count": hero_roster.size(),
		"bosses_defeated": int(run_stats.get("bosses_defeated", 0)),
		"defenses_won": int(run_stats.get("defenses_won", 0)),
		"relic_names": relic_names,
		"relic_count": owned_relics.size(),
		"conquered_sectors": conquered_cnt,
		"total_sectors": total_sec_cnt,
	}


# ==========================================
# 던전 현장·웨이브 정비 공용 UI 헬퍼 (3×3 진형 배치 & 장비 교체)
# ==========================================
var _tactical_selected_slot: Vector2i = Vector2i(-1, -1) # x=rank(0..2), y=row(0..2)


func reset_tactical_formation_selection() -> void:
	_tactical_selected_slot = Vector2i(-1, -1)


func populate_tactical_formation_grid(container: VBoxContainer, on_changed: Callable, status_label: Label = null) -> void:
	if container == null or not is_instance_valid(container):
		return
	clear_children(container)

	var hint := Label.new()
	hint.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint.add_theme_font_size_override("font_size", 12)
	hint.modulate = Color(0.82, 0.90, 0.98)
	if _tactical_selected_slot.x >= 0:
		var sel_h: Dictionary = get_party_slot_hero(selected_party_index, _tactical_selected_slot.x, _tactical_selected_slot.y)
		hint.text = "▶ [%s] 선택됨 — 이동/교체할 목표 칸을 클릭하세요. (같은 칸 재클릭 시 취소)" % str(sel_h.get("name", "영웅"))
		hint.modulate = Color(1.0, 0.90, 0.45)
	else:
		hint.text = "영웅이 배치된 칸을 클릭한 뒤, 이동하거나 맞바꿀 칸을 클릭해 3×3 진형을 즉시 조정합니다."
	container.add_child(hint)

	var col_order: Array[int] = [2, 1, 0] # 후열(2) | 중열(1) | 전열(0) — 오펜스 아군 진형과 동일
	var col_titles: Dictionary = {2: "후열 (원거리·치유)", 1: "중열 (창·보조)", 0: "전열 (탱커·근접)"}
	var hdr_grid := GridContainer.new()
	hdr_grid.columns = 3
	hdr_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr_grid.add_theme_constant_override("h_separation", 8)
	for rk in col_order:
		var hl := Label.new()
		hl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		hl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		hl.add_theme_font_size_override("font_size", 12)
		hl.modulate = Color(0.95, 0.84, 0.48) if rk == 0 else (Color(0.76, 0.90, 1.0) if rk == 1 else Color(0.72, 0.96, 0.78))
		hl.text = str(col_titles[rk])
		hdr_grid.add_child(hl)
	container.add_child(hdr_grid)

	var grid := GridContainer.new()
	grid.columns = 3
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 8)
	container.add_child(grid)

	for row_i in range(3):
		for rk in col_order:
			var hero: Dictionary = get_party_slot_hero(selected_party_index, rk, row_i)
			var is_sel: bool = (_tactical_selected_slot == Vector2i(rk, row_i))
			var btn := Button.new()
			btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			btn.custom_minimum_size = Vector2(0, 62)
			btn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			btn.add_theme_font_size_override("font_size", 12)
			if hero.is_empty():
				btn.text = "(빈 칸)\n%d행" % (row_i + 1)
				AssetManager.style_cta_button(btn, "azure" if _tactical_selected_slot.x >= 0 else "slate", 6)
			else:
				var h_hp: int = int(hero.get("hp", 0))
				var h_max: int = maxi(1, roundi(get_effective_stat(hero, "max_hp")))
				var r_tag: String = DataManager.normalize_rarity(hero.get("rarity", "N"))
				var elem_ic: String = DataManager.get_element_icon(str(hero.get("element", "NONE")))
				btn.text = "%s[%s]%s %s\nHP %d/%d · %s" % [
					"★ " if is_sel else "",
					r_tag,
					elem_ic,
					str(hero.get("name", "영웅")),
					h_hp,
					h_max,
					str(hero.get("role_category", "")),
				]
				AssetManager.style_cta_button(btn, "gold" if is_sel else ("emerald" if h_hp > 0 else "crimson"), 6)

			var cap_rk: int = rk
			var cap_rw: int = row_i
			btn.pressed.connect(func() -> void:
				if _tactical_selected_slot.x < 0:
					if not get_party_slot_hero(selected_party_index, cap_rk, cap_rw).is_empty():
						_tactical_selected_slot = Vector2i(cap_rk, cap_rw)
						if SoundManager != null:
							SoundManager.play_sfx("ui_click")
						if on_changed.is_valid():
							on_changed.call()
				else:
					var src: Vector2i = _tactical_selected_slot
					_tactical_selected_slot = Vector2i(-1, -1)
					if src != Vector2i(cap_rk, cap_rw):
						var ok: bool = swap_party_slots(selected_party_index, src.x, src.y, cap_rk, cap_rw)
						if ok and status_label != null and is_instance_valid(status_label):
							status_label.text = "⚔ 3×3 진형 배치를 변경했습니다! (다음 전투·웨이브 즉시 반영)"
							status_label.modulate = Color(0.58, 0.96, 0.72)
						if SoundManager != null:
							SoundManager.play_sfx("ui_click")
					if on_changed.is_valid():
						on_changed.call()
			)
			grid.add_child(btn)


func populate_tactical_equipment_panel(container: VBoxContainer, hero_uid: int, on_changed: Callable, status_label: Label = null) -> void:
	if container == null or not is_instance_valid(container):
		return
	clear_children(container)

	var hero: Dictionary = get_hero_by_uid(hero_uid)
	if hero.is_empty():
		var empty_h := Label.new()
		empty_h.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		empty_h.text = "상단에서 장비를 교체할 영웅을 먼저 선택하세요."
		container.add_child(empty_h)
		return

	var title_lbl := Label.new()
	title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title_lbl.add_theme_font_size_override("font_size", 13)
	title_lbl.modulate = Color(1.0, 0.90, 0.52)
	title_lbl.text = "🛡 [%s] %s (%s) — 현재 장착 장비 (원정 현장 교체)" % [
		DataManager.normalize_rarity(hero.get("rarity", "N")),
		str(hero.get("name", "영웅")),
		str(hero.get("job_class", hero.get("class_group", ""))),
	]
	container.add_child(title_lbl)

	var equipped: Dictionary = hero.get("equipped_items", {})
	for slot_type in DataManager.SLOT_TYPES:
		var slot_kr: String = DataManager.get_slot_label(slot_type)
		var iv: Variant = equipped.get(slot_type, null)
		var card := PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.add_theme_stylebox_override(
			"panel",
			AssetManager.make_panel_style(Color(0.10, 0.13, 0.20, 0.96), AssetManager.COL_BORDER, 6, 1, 8)
		)
		var row := HBoxContainer.new()
		row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_theme_constant_override("separation", 8)
		card.add_child(row)

		var lbl := Label.new()
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lbl.add_theme_font_size_override("font_size", 12)
		if iv == null:
			lbl.text = "%s: (비어 있음)" % slot_kr
			lbl.modulate = Color(0.68, 0.74, 0.84)
			row.add_child(lbl)
		else:
			var iid: int = int(iv)
			var tpl: Dictionary = get_equipment_template_for_instance(iid)
			var up_lv: int = get_equipment_upgrade_level(iid)
			var up_s: String = " (+%d)" % up_lv if up_lv > 0 else ""
			var r_s: String = DataManager.normalize_rarity(tpl.get("rarity", "N"))
			var el_s: String = DataManager.normalize_element_id(tpl.get("element", "NONE"), true)
			var el_ic: String = DataManager.get_element_icon(el_s) if el_s != "NONE" else ""
			lbl.text = "%s: %s[%s] %s%s  |  %s" % [slot_kr, el_ic, r_s, str(tpl.get("name", "")), up_s, format_equipment_compact_stats(tpl, up_lv, 3)]
			lbl.modulate = DataManager.get_rarity_color(r_s).lerp(Color.WHITE, 0.28)
			row.add_child(lbl)

			var cap_tpl: Dictionary = tpl
			var cap_iid: int = iid
			var cap_up: int = up_lv
			var cap_hero: Dictionary = hero
			row.add_child(create_inspect_icon_button(func() -> void: show_equipment_detail_popup(cap_tpl, cap_iid, cap_up, {}, cap_hero)))

			var un_btn := Button.new()
			un_btn.custom_minimum_size = Vector2(68, 30)
			un_btn.add_theme_font_size_override("font_size", 11)
			un_btn.text = "해제"
			AssetManager.style_cta_button(un_btn, "slate", 5)
			var cap_st: String = slot_type
			un_btn.pressed.connect(func() -> void:
				if unequip_slot(hero_uid, cap_st):
					if status_label != null and is_instance_valid(status_label):
						status_label.text = "%s 슬롯 장비를 해제했습니다." % slot_kr
						status_label.modulate = Color(0.82, 0.90, 0.98)
					if SoundManager != null:
						SoundManager.play_sfx("ui_click")
					if on_changed.is_valid():
						on_changed.call()
			)
			row.add_child(un_btn)
		container.add_child(card)

	var bag_hdr := Label.new()
	bag_hdr.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bag_hdr.add_theme_font_size_override("font_size", 12)
	bag_hdr.modulate = Color(0.75, 0.88, 1.0)
	bag_hdr.text = "■ 장착 가능한 가방(미장착) 장비 목록"
	container.add_child(bag_hdr)

	var candidates: Array[Dictionary] = []
	for inst in equipment_inventory:
		var iid: int = int(inst.get("inst_id", -1))
		if get_equipment_owner_uid(iid) != -1:
			continue
		var tpl: Dictionary = DataManager.get_equipment(str(inst.get("equip_id", "")))
		if tpl.is_empty() or not can_equip(hero, tpl):
			continue
		candidates.append({"inst": inst, "tpl": tpl, "score": compute_equipment_power_score(tpl, int(inst.get("upgrade_level", 0)))})
	candidates.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["score"]) > int(b["score"]))

	if candidates.is_empty():
		var none_lbl := Label.new()
		none_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		none_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		none_lbl.add_theme_font_size_override("font_size", 12)
		none_lbl.modulate = Color(0.66, 0.72, 0.82)
		none_lbl.text = "현재 이 영웅이 추가로 장착할 수 있는 미장착 장비가 없습니다."
		container.add_child(none_lbl)
		return

	for cand in candidates:
		var inst: Dictionary = cand["inst"]
		var tpl: Dictionary = cand["tpl"]
		var iid: int = int(inst.get("inst_id", -1))
		var up_lv: int = clampi(int(inst.get("upgrade_level", 0)), 0, MAX_EQUIP_UPGRADE_LEVEL)
		var r_s: String = DataManager.normalize_rarity(tpl.get("rarity", "N"))
		var r_col: Color = DataManager.get_rarity_color(r_s)
		var sl_kr: String = DataManager.get_slot_label(str(tpl.get("slot_type", "WEAPON")))
		var el_s: String = DataManager.normalize_element_id(tpl.get("element", "NONE"), true)
		var el_ic: String = DataManager.get_element_icon(el_s) if el_s != "NONE" else ""

		var row_card := PanelContainer.new()
		row_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row_card.add_theme_stylebox_override(
			"panel",
			AssetManager.make_panel_style(Color(0.09, 0.11, 0.17, 0.94), Color(r_col.r, r_col.g, r_col.b, 0.55), 6, 1, 7)
		)
		var hb := HBoxContainer.new()
		hb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		hb.add_theme_constant_override("separation", 8)
		row_card.add_child(hb)

		var info_lbl := Label.new()
		info_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		info_lbl.add_theme_font_size_override("font_size", 12)
		info_lbl.modulate = r_col.lerp(Color.WHITE, 0.22)
		var up_s: String = " (+%d)" % up_lv if up_lv > 0 else ""
		info_lbl.text = "[%s/%s] %s%s%s  |  %s" % [r_s, sl_kr, el_ic, str(tpl.get("name", "")), up_s, format_equipment_compact_stats(tpl, up_lv, 3)]
		hb.add_child(info_lbl)

		var c_tpl: Dictionary = tpl
		var c_iid: int = iid
		var c_up: int = up_lv
		var c_hero: Dictionary = hero
		hb.add_child(create_inspect_icon_button(func() -> void: show_equipment_detail_popup(c_tpl, c_iid, c_up, {}, c_hero)))

		var eq_btn := Button.new()
		eq_btn.custom_minimum_size = Vector2(72, 30)
		eq_btn.add_theme_font_size_override("font_size", 11)
		eq_btn.text = "장착"
		AssetManager.style_cta_button(eq_btn, "emerald", 5)
		eq_btn.pressed.connect(func() -> void:
			if equip_item(hero_uid, c_iid):
				if status_label != null and is_instance_valid(status_label):
					status_label.text = "[%s] %s 장착 완료!" % [str(c_hero.get("name", "영웅")), str(c_tpl.get("name", "장비"))]
					status_label.modulate = Color(0.56, 0.96, 0.72)
				if SoundManager != null:
					SoundManager.play_sfx("ui_click")
				if on_changed.is_valid():
					on_changed.call()
		)
		hb.add_child(eq_btn)
		container.add_child(row_card)
