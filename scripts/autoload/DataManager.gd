extends Node
## 외부 JSON 모딩 데이터 로더 및 저장 매니저 (Autoload: DataManager)
## - 에디터: res://data/ 를 직접 스캔·로드합니다.
## - 배포 빌드: 실행 파일(.exe) 옆 외부 data/ 폴더를 우선 로드하여 즉시 밸런스 패치·모딩을 반영하고,
##   외부 폴더나 개별 JSON 파일이 누락·손상된 경우 PCK 내장 res://data/에서 2중 안전 폴백 로드합니다.

signal data_reloaded()

const EMBEDDED_DATA_ROOT: String = "res://data"
const SUBDIR_HEROES: String = "heroes"
const SUBDIR_EVENTS: String = "events"
const SUBDIR_STORIES: String = "stories"
const ELEMENTS_FILE: String = "elements.json"
const SKILLS_FILE: String = "skills.json"
const EQUIPMENTS_FILE: String = "equipments.json"
const CLASSES_FILE: String = "classes.json"
const DUNGEONS_FILE: String = "dungeons.json"
const DUNGEON_EVENTS_FILE: String = "dungeon_events.json"
const ENEMIES_FILE: String = "enemies.json"
const TOWERS_FILE: String = "towers.json"
const RESEARCH_FILE: String = "research.json"
const ITEMS_FILE: String = "items.json"
const RACES_FILE: String = "races.json"
const TEMPERAMENTS_FILE: String = "temperaments.json"
const RELICS_FILE: String = "relics.json"
const WORLD_SECTORS_FILE: String = "world_sectors.json"

const RELIC_RARITIES: Array[String] = ["COMMON", "RARE", "EPIC", "LEGENDARY"]
const RELIC_RARITY_LABELS: Dictionary = {
	"COMMON": "일반 (COMMON)",
	"RARE": "희귀 (RARE)",
	"EPIC": "영웅 (EPIC)",
	"LEGENDARY": "전설 (LEGENDARY)",
}
const RELIC_RARITY_COLORS: Dictionary = {
	"COMMON": Color(0.76, 0.80, 0.86, 1.0),
	"RARE": Color(0.34, 0.72, 1.0, 1.0),
	"EPIC": Color(0.76, 0.44, 1.0, 1.0),
	"LEGENDARY": Color(1.0, 0.78, 0.24, 1.0),
}
const RELIC_CATEGORIES: Array[String] = ["DEFENSE", "ECONOMY", "EXPEDITION", "COMBAT"]
const RELIC_CATEGORY_LABELS: Dictionary = {
	"DEFENSE": "방어전 (DEFENSE)",
	"ECONOMY": "내정·경제 (ECONOMY)",
	"EXPEDITION": "원정·탐사 (EXPEDITION)",
	"COMBAT": "전투·편성 (COMBAT)",
}
const RELIC_MODE_SCOPES: Array[String] = ["ALL", "ROGUELIKE_1Y", "SCENARIO_3Y"]
const RELIC_MODE_SCOPE_LABELS: Dictionary = {
	"ALL": "전체 모드 (ALL)",
	"ROGUELIKE_1Y": "1년차 로그라이크 (ROGUELIKE_1Y)",
	"SCENARIO_3Y": "3년차 시나리오 (SCENARIO_3Y)",
}
const RELIC_EFFECT_TYPES: Dictionary = {
	"wall_max_hp_flat": {"label": "성벽 최대 HP 증가", "format": "flat", "unit": "HP", "category": "DEFENSE"},
	"wave_end_wall_repair_flat": {"label": "방어전 승리 시 성벽 자동 수리", "format": "flat", "unit": "HP", "category": "DEFENSE"},
	"defense_start_wall_shield": {"label": "방어전 시작 시 성벽 일회성 보호막", "format": "flat", "unit": "보호막", "category": "DEFENSE"},
	"defense_start_ally_shield": {"label": "방어전 시작 시 배치 아군 일회성 보호막", "format": "flat", "unit": "보호막", "category": "DEFENSE"},
	"base_tower_atk_pct": {"label": "기본 포탑 공격력 증가", "format": "pct", "unit": "%", "category": "DEFENSE"},
	"base_tower_spd_pct": {"label": "기본 포탑 공격속도 증가", "format": "pct", "unit": "%", "category": "DEFENSE"},
	"custom_tower_cd_reduce_pct": {"label": "커스텀 포탑 쿨다운 감소", "format": "pct", "unit": "%", "category": "DEFENSE"},
	"defense_enemy_slow_pct": {"label": "침공 몬스터 이동속도 둔화", "format": "pct", "unit": "%", "category": "DEFENSE"},
	"siege_volatile_dr_pct": {"label": "공성·자폭병 피해 경감", "format": "pct", "unit": "%", "category": "DEFENSE"},
	"defense_boss_dmg_pct": {"label": "방어전 BOSS 추가 피해", "format": "pct", "unit": "%", "category": "DEFENSE"},
	"defense_hero_cd_reduce_pct": {"label": "방어전 배치 영웅 스킬 쿨다운 감소", "format": "pct", "unit": "%", "category": "DEFENSE"},
	"defense_hero_mana_regen_pct": {"label": "방어전 배치 영웅 마나 회복 증가", "format": "pct", "unit": "%", "category": "DEFENSE"},
	"reserve_garrison_bonus_mult": {"label": "예비 파티(2·3군) 성벽 주둔 보너스 강화", "format": "pct", "unit": "%", "category": "DEFENSE"},
	"low_wall_dr_pct": {"label": "성벽 저체력(40%↓) 긴급 피해 감소", "format": "pct", "unit": "%", "category": "DEFENSE"},
	"low_wall_tower_haste_pct": {"label": "성벽 저체력(40%↓) 포탑 가속", "format": "pct", "unit": "%", "category": "DEFENSE"},
	"max_deploy_cost_flat": {"label": "출정 최대 지휘 코스트 증가", "format": "flat", "unit": "코스트", "category": "COMBAT"},
	"hero_upkeep_discount_pct": {"label": "영웅 일일 급여 할인", "format": "pct", "unit": "%", "category": "ECONOMY"},
	"dungeon_move_fatigue_reduce_pct": {"label": "던전 이동 피로도 감소", "format": "pct", "unit": "%", "category": "EXPEDITION"},
	"loot_gold_pct": {"label": "전리품·던전 골드 획득량 증가", "format": "pct", "unit": "%", "category": "ECONOMY"},
	"defense_gold_pct": {"label": "방어전 승리 골드 보상 증가", "format": "pct", "unit": "%", "category": "ECONOMY"},
	"camp_bonus_pct": {"label": "야영지 회복 효율 증가", "format": "pct", "unit": "%", "category": "EXPEDITION"},
	"mini_dungeon_bonus_gold": {"label": "미니던전 클리어 추가 골드", "format": "flat", "unit": "G", "category": "EXPEDITION"},
}
const BOSS_DEFENSE_PATTERNS: Array[String] = [
	"SUMMON_ESCORT",
	"WALL_SLAM_CHARGE",
	"LANE_ROAR_DEBUFF",
	"SELF_BARRIER",
]
const BOSS_DEFENSE_PATTERN_LABELS: Dictionary = {
	"SUMMON_ESCORT": "호위 몬스터 소환 (SUMMON_ESCORT)",
	"WALL_SLAM_CHARGE": "성벽 강타 차지 (WALL_SLAM_CHARGE)",
	"LANE_ROAR_DEBUFF": "레인 공속 저하 포효 (LANE_ROAR_DEBUFF)",
	"SELF_BARRIER": "보스 보호막 전개 (SELF_BARRIER)",
}

const EVENT_CATEGORIES: Array[String] = ["NORMAL", "REBELLION"]
const EVENT_CATEGORY_LABELS: Dictionary = {
	"NORMAL": "일반 정책 (NORMAL)",
	"REBELLION": "반란·위기 (REBELLION)",
}

const ITEM_TYPES: Array[String] = [
	"HEAL_HP",
	"HEAL_ALL_HP",
	"RESTORE_MANA",
	"RESTORE_ALL_MANA",
	"RESTORE_HP_MANA",
	"BUFF_MANA_REGEN",
	"REVIVE_ALLY",
	"RECOVER_FATIGUE",
	"BUFF_ATK",
	"BUFF_DEF",
	"DAMAGE_ENEMY",
	"SHIELD_ALL",
	"CLEANSE",
	"REPAIR_WALL",
	"STUN_ENEMIES",
	"OVERDRIVE_TOWERS",
	"PLACE_SAFE_ZONE",
]
const ITEM_TYPE_LABELS: Dictionary = {
	"HEAL_HP": "단일 체력 회복 (HEAL_HP)",
	"HEAL_ALL_HP": "전체 체력 회복 (HEAL_ALL_HP)",
	"RESTORE_MANA": "단일 마나 회복 (RESTORE_MANA)",
	"RESTORE_ALL_MANA": "전체 마나 회복 (RESTORE_ALL_MANA)",
	"RESTORE_HP_MANA": "단일 체력+마나 동시 회복 (RESTORE_HP_MANA)",
	"BUFF_MANA_REGEN": "전투 마나 재생·AP 각성 (BUFF_MANA_REGEN)",
	"REVIVE_ALLY": "전투불능 소생 & 중상 해제 (REVIVE_ALLY)",
	"RECOVER_FATIGUE": "파티 피로도 회복 (RECOVER_FATIGUE)",
	"BUFF_ATK": "공격력(AD/AP) 버프 (BUFF_ATK)",
	"BUFF_DEF": "방어력 버프 (BUFF_DEF)",
	"DAMAGE_ENEMY": "적 피해 투척 (DAMAGE_ENEMY)",
	"SHIELD_ALL": "전체 보호막+정화 (SHIELD_ALL)",
	"CLEANSE": "상태이상 정화 (CLEANSE)",
	"REPAIR_WALL": "성벽 긴급 수리 (REPAIR_WALL)",
	"STUN_ENEMIES": "적 기절·둔화 함정 (STUN_ENEMIES)",
	"OVERDRIVE_TOWERS": "포탑 과부하 (OVERDRIVE_TOWERS)",
	"PLACE_SAFE_ZONE": "영구 안전지대·결계 설치 (PLACE_SAFE_ZONE)",
}
const ITEM_SCOPES: Array[String] = ["SINGLE_ALLY", "ALL_ALLIES", "SINGLE_ENEMY", "ALL_ENEMIES", "SELF"]

const NAMED_SOURCES: Array[String] = ["NONE", "STORY", "NON_STORY"]
const NAMED_SOURCE_LABELS: Dictionary = {
	"NONE": "비네임드 (일반)",
	"STORY": "네임드 · 스토리 획득",
	"NON_STORY": "네임드 · 스토리 외(주점·탐험)",
}

const OBTAIN_TYPES: Array[String] = ["STARTER", "GACHA", "STORY", "TAVERN_COMMON"]
const OBTAIN_TYPE_LABELS: Dictionary = {
	"STARTER": "기본 지급 (STARTER)",
	"GACHA": "원정 소환·가챠 (GACHA)",
	"STORY": "시나리오 스토리 합류 (STORY)",
	"TAVERN_COMMON": "술집 상시 고용 (TAVERN_COMMON)",
}
const OBTAIN_TYPE_SHORT_LABELS: Dictionary = {
	"STARTER": "기본 지급",
	"GACHA": "가챠 소환",
	"STORY": "스토리 합류",
	"TAVERN_COMMON": "술집 상시",
}
const OBTAIN_TYPE_GUIDE_TEXTS: Dictionary = {
	"STARTER": "신규 계정 생성 시 기본 해금",
	"GACHA": "원정 소환(가챠)에서 획득",
	"STORY": "시나리오 스토리 합류",
	"TAVERN_COMMON": "인게임 마을 술집 상시 고용",
}

const STORY_TRIGGER_TYPES: Array[String] = [
	"MANUAL",
	"NEW_GAME_START",
	"DAY_PHASE",
	"HERO_RECRUITED",
	"DEFENSE_WON",
	"BOSS_DEFEATED",
]
const STORY_TRIGGER_TYPE_LABELS: Dictionary = {
	"MANUAL": "수동 호출 (MANUAL)",
	"NEW_GAME_START": "새 게임 시작 (NEW_GAME_START)",
	"DAY_PHASE": "특정 날짜·페이즈 (DAY_PHASE)",
	"HERO_RECRUITED": "특정 영웅 합류 시 (HERO_RECRUITED)",
	"DEFENSE_WON": "방어전 승리 직후 (DEFENSE_WON)",
	"BOSS_DEFEATED": "던전 보스 격파 직후 (BOSS_DEFEATED)",
}

const DUNGEON_TYPES: Array[String] = ["FIELD_GRID", "MINI_ROGUE"]
const ENEMY_TYPES: Array[String] = ["NORMAL", "ELITE", "MINIBOSS", "BOSS", "SIEGE"]
const ENEMY_TIERS: Array[String] = ["NORMAL", "ELITE", "MINIBOSS", "BOSS"]
const ENEMY_TIER_LABELS: Dictionary = {
	"NORMAL": "일반 (NORMAL)",
	"ELITE": "정예 (ELITE)",
	"MINIBOSS": "중간보스 (MINIBOSS)",
	"BOSS": "보스 (BOSS)",
}
const ENEMY_CATEGORIES: Array[String] = ["MONSTER", "HUMANOID"]
const ENEMY_CATEGORY_LABELS: Dictionary = {
	"MONSTER": "괴물형 (MONSTER)",
	"HUMANOID": "인간형 (HUMANOID)",
}
const ENEMY_ARCHETYPES_BY_CATEGORY: Dictionary = {
	"MONSTER": ["SWARMER", "BEHEMOTH", "SPITTER", "VOLATILE", "THORNBACK", "BROODMOTHER", "ABYSSAL_LORD"],
	"HUMANOID": ["FOOTMAN", "PHALANX", "CUTTHROAT", "ARBALEST", "PREACHER", "SIEGE_CREW", "COMMANDER"],
}
const ENEMY_ARCHETYPE_LABELS: Dictionary = {
	"SWARMER": "군집 돌격수 (SWARMER)",
	"BEHEMOTH": "외골격 거수 (BEHEMOTH)",
	"SPITTER": "산성/포자 분출체 (SPITTER)",
	"VOLATILE": "자폭 변이체 (VOLATILE)",
	"THORNBACK": "가시 갑각체 (THORNBACK)",
	"BROODMOTHER": "기생/분열체 (BROODMOTHER)",
	"ABYSSAL_LORD": "심연 재앙체 보스 (ABYSSAL_LORD)",
	"FOOTMAN": "약탈/반란 보병 (FOOTMAN)",
	"PHALANX": "중장갑 방패기사 (PHALANX)",
	"CUTTHROAT": "척후 암살자 (CUTTHROAT)",
	"ARBALEST": "석궁/마도포병 (ARBALEST)",
	"PREACHER": "교단 사제/군악대 (PREACHER)",
	"SIEGE_CREW": "공성 기술병/충차 (SIEGE_CREW)",
	"COMMANDER": "지휘관/배교자 보스 (COMMANDER)",
}
const PALETTE_ELEMENT_MODS: Dictionary = {
	"FIRE": {"prefix": "작열하는", "skill_id": "skill_palette_fire", "hp_mult": 1.0, "atk_mult": 1.12, "def_add": 0, "spd_mult": 1.0},
	"ICE": {"prefix": "서리맺힌", "skill_id": "skill_palette_ice", "hp_mult": 1.08, "atk_mult": 1.0, "def_add": 4, "spd_mult": 0.95},
	"WIND": {"prefix": "질풍의", "skill_id": "skill_palette_wind", "hp_mult": 0.95, "atk_mult": 1.05, "def_add": 0, "spd_mult": 1.20},
	"WATER": {"prefix": "심해의", "skill_id": "skill_palette_water", "hp_mult": 1.15, "atk_mult": 1.0, "def_add": 2, "spd_mult": 1.0},
	"EARTH": {"prefix": "암반의", "skill_id": "skill_palette_earth", "hp_mult": 1.12, "atk_mult": 0.98, "def_add": 6, "spd_mult": 0.92},
	"LIGHTNING": {"prefix": "뇌전의", "skill_id": "skill_palette_lightning", "hp_mult": 1.0, "atk_mult": 1.10, "def_add": 0, "spd_mult": 1.12},
	"LIGHT": {"prefix": "성광의", "skill_id": "skill_palette_light", "hp_mult": 1.10, "atk_mult": 1.06, "def_add": 3, "spd_mult": 1.0},
	"DARK": {"prefix": "공허의", "skill_id": "skill_palette_dark", "hp_mult": 1.02, "atk_mult": 1.14, "def_add": 1, "spd_mult": 1.06},
}
const SEASONS: Array[String] = ["ALL", "SPRING", "SUMMER", "AUTUMN", "WINTER"]
const TOWER_SCOPES: Array[String] = ["SINGLE_FRONT", "AOE_SMALL", "AOE_LARGE", "ALL_ENEMIES", "ALL_ALLIES"]
const TOWER_ROLES: Array[String] = ["ATTACK", "SUPPORT", "HYBRID"]
const SLOT_TYPES: Array[String] = ["WEAPON", "ARMOR", "ACCESSORY"]
const SLOT_LABELS: Dictionary = {
	"WEAPON": "무기",
	"ARMOR": "방어구",
	"ACCESSORY": "장신구",
}
const EQUIP_STAT_KEYS: Array[String] = [
	"max_hp",
	"max_mana",
	"mana_regen",
	"ad",
	"ap",
	"def",
	"heal_power",
	"speed",
	"dmg_bonus",
	"crit_rate",
	"crit_dmg",
	"armor_pen",
	"final_dmg_mult",
]

const SKILL_DAMAGE_TYPES: Array[String] = ["AD", "AP", "HYBRID"]
const SKILL_DAMAGE_TYPE_LABELS: Dictionary = {
	"AD": "물리 (AD)",
	"AP": "마법 (AP)",
	"HYBRID": "복합 (AD+AP)",
}

const APTITUDE_KEYS: Array[String] = ["martial", "arcane", "faith", "tactics", "guard"]
const APTITUDE_LABELS: Dictionary = {
	"martial": "무력",
	"arcane": "마도",
	"faith": "신성",
	"tactics": "전술",
	"guard": "수호",
}

const DEFAULT_APTITUDE_BY_GROUP: Dictionary = {
	"중장": {"martial": 50, "arcane": 18, "faith": 30, "tactics": 32, "guard": 76},
	"근위": {"martial": 76, "arcane": 26, "faith": 20, "tactics": 42, "guard": 48},
	"선봉": {"martial": 66, "arcane": 24, "faith": 22, "tactics": 64, "guard": 46},
	"특수": {"martial": 62, "arcane": 34, "faith": 20, "tactics": 74, "guard": 32},
	"보조": {"martial": 30, "arcane": 58, "faith": 54, "tactics": 76, "guard": 34},
	"저격": {"martial": 72, "arcane": 28, "faith": 18, "tactics": 58, "guard": 24},
	"술사": {"martial": 18, "arcane": 82, "faith": 32, "tactics": 52, "guard": 20},
	"의료": {"martial": 20, "arcane": 50, "faith": 82, "tactics": 46, "guard": 30},
}

const SUB_CLASS_APTITUDE_OVERRIDES: Dictionary = {
	"성기사": {"martial": 55, "arcane": 30, "faith": 64, "tactics": 36, "guard": 74},
	"마검사": {"martial": 68, "arcane": 64, "faith": 24, "tactics": 44, "guard": 42},
	"피의 기사": {"martial": 74, "arcane": 42, "faith": 30, "tactics": 40, "guard": 54},
	"용기사": {"martial": 70, "arcane": 38, "faith": 22, "tactics": 60, "guard": 50},
	"공병대장": {"martial": 58, "arcane": 34, "faith": 22, "tactics": 70, "guard": 52},
	"음유시인": {"martial": 24, "arcane": 52, "faith": 66, "tactics": 74, "guard": 32},
	"연금술사": {"martial": 28, "arcane": 68, "faith": 42, "tactics": 74, "guard": 28},
	"주술사": {"martial": 24, "arcane": 72, "faith": 46, "tactics": 70, "guard": 28},
	"풍수사": {"martial": 26, "arcane": 64, "faith": 56, "tactics": 72, "guard": 34},
	"포격수": {"martial": 66, "arcane": 48, "faith": 18, "tactics": 56, "guard": 28},
	"전투사제": {"martial": 52, "arcane": 50, "faith": 74, "tactics": 48, "guard": 44},
	"점성술사": {"martial": 20, "arcane": 64, "faith": 78, "tactics": 54, "guard": 30},
}

const HYBRID_SUB_CLASSES: Array[String] = ["성기사", "마검사", "전투사제", "용기사", "포격수", "풍수사", "음유시인"]

const ROLE_CATEGORIES: Array[String] = ["전위", "중위", "후위"]
const CLASS_GROUPS: Array[String] = ["중장", "근위", "선봉", "특수", "보조", "저격", "술사", "의료"]
const CLASS_GROUPS_BY_CATEGORY: Dictionary = {
	"전위": ["중장", "근위", "선봉"],
	"중위": ["특수", "보조"],
	"후위": ["저격", "술사", "의료"],
}
const CLASS_GROUP_TO_CATEGORY: Dictionary = {
	"중장": "전위",
	"근위": "전위",
	"선봉": "전위",
	"특수": "중위",
	"보조": "중위",
	"저격": "후위",
	"술사": "후위",
	"의료": "후위",
}
const SUB_CLASSES_BY_GROUP: Dictionary = {
	"중장": ["방패수호자", "성기사", "심연의 파수꾼", "중갑돌격병"],
	"근위": ["검투사", "광전사", "마검사", "피의 기사"],
	"선봉": ["용기사", "무투가", "공병대장", "야수조련사"],
	"특수": ["척후병", "그림자 암살자", "창술사", "의적", "쌍검무희"],
	"보조": ["음유시인", "연금술사", "사냥꾼", "주술사", "풍수사", "기계공학자"],
	"저격": ["장궁병", "석궁병", "포격수"],
	"술사": ["원소술사", "빙결술사", "시간술사", "소환사", "강령술사", "천문학자"],
	"의료": ["대사제", "전투사제", "약초학자", "점성술사"],
}
const LEGACY_JOB_TO_HIERARCHY: Dictionary = {
	"탱커": {"group": "중장", "sub": "방패수호자"},
	"근접딜러": {"group": "근위", "sub": "검투사"},
	"돌격검객": {"group": "근위", "sub": "검투사"},
	"원거리딜러": {"group": "저격", "sub": "장궁병"},
	"속사명사수": {"group": "저격", "sub": "석궁병"},
	"장거리저격수": {"group": "저격", "sub": "장궁병"},
	"마법사": {"group": "술사", "sub": "원소술사"},
	"힐러": {"group": "의료", "sub": "대사제"},
	"성역치유사": {"group": "의료", "sub": "대사제"},
	"특수": {"group": "특수", "sub": "척후병"},
	"연금교란가": {"group": "보조", "sub": "연금술사"},
	"음유전령": {"group": "보조", "sub": "음유시인"},
	"척후병": {"group": "특수", "sub": "척후병"},
	"요새수비대": {"group": "중장", "sub": "심연의 파수꾼"},
	"결투무사": {"group": "근위", "sub": "검투사"},
	"암살추적자": {"group": "특수", "sub": "그림자 암살자"},
}
const DEFAULT_CLASS_GROUP_TRAITS: Dictionary = {
	"중장": {"id": "중장", "role_category": "전위", "trait_id": "DEFENDER_BASTION", "trait_name": "철벽 방진", "trait_desc": "디펜스 성벽 밖 기본 저지 수 +1(총 4저지), 전열 배치 시 받는 피해 -10%"},
	"근위": {"id": "근위", "role_category": "전위", "trait_id": "GUARD_EXECUTION", "trait_name": "파쇄 돌격", "trait_desc": "근접 공격 시 방어력 10% 무시, 적 처치 시 다음 턴 속도 +2"},
	"선봉": {"id": "선봉", "role_category": "전위", "trait_id": "VANGUARD_PIONEER", "trait_name": "선봉 기동", "trait_desc": "던전 이동 피로도 -1 경감, 전투 첫 턴 속도(SPD) +3"},
	"특수": {"id": "특수", "role_category": "중위", "trait_id": "SPECIALIST_TRICK", "trait_name": "변칙 기동", "trait_desc": "진형 이동(밀치기/당기기/교환) 성공률 100%, 기습 공격 시 치명피해 +20%"},
	"보조": {"id": "보조", "role_category": "중위", "trait_id": "SUPPORTER_TACTIC", "trait_name": "전술 공명", "trait_desc": "부여하는 버프·디버프 지속시간 +1턴(디펜스 +2초) 연장"},
	"저격": {"id": "저격", "role_category": "후위", "trait_id": "SNIPER_EAGLE_WALL", "trait_name": "고지 사격", "trait_desc": "디펜스 성벽 위 배치 시 사거리 추가 +15%"},
	"술사": {"id": "술사", "role_category": "후위", "trait_id": "CASTER_OVERLOAD", "trait_name": "원소 증폭", "trait_desc": "속성 상성 우위(1.5x) 공격 시 최종 피해 +15%"},
	"의료": {"id": "의료", "role_category": "후위", "trait_id": "MEDIC_AEGIS_WARD", "trait_name": "구호 결계", "trait_desc": "치유 실행 시 대상에게 1턴(디펜스 2초)간 받는 피해 -10% 보호 가호 부여"},
}
const RARITIES: Array[String] = ["N", "R", "SR", "SSR"]
const RARITY_COLORS: Dictionary = {
	"N": Color(0.70, 0.72, 0.76, 1.0),
	"R": Color(0.35, 0.75, 1.00, 1.0),
	"SR": Color(0.76, 0.45, 1.00, 1.0),
	"SSR": Color(1.00, 0.78, 0.22, 1.0),
}
const DEFAULT_DEPLOY_COST_BY_RARITY: Dictionary = {
	"N": 1,
	"R": 2,
	"SR": 3,
	"SSR": 4,
}
const MAX_BORN_SR_IN_ROSTER: int = 3
const MAX_SSR_PER_CLASS_GROUP: int = 1
const CLASS_GROUP_ICONS: Dictionary = {
	"중장": "🛡",
	"근위": "⚔",
	"선봉": "⚡",
	"특수": "🗡",
	"보조": "🎵",
	"저격": "🏹",
	"술사": "✦",
	"의료": "✚",
}
const MERCENARY_N_PREFIXES: Array[String] = [
	"신참", "성벽의", "변경의", "견습", "순찰", "초짜", "성실한", "떠돌이", "의욕찬", "용감한",
]
const MERCENARY_R_PREFIXES_BY_GROUP: Dictionary = {
	"중장": ["강철방패", "철벽의", "요새지기", "수호의", "단단한"],
	"근위": ["돌격의", "열혈", "검풍의", "전선파쇄", "백전의"],
	"선봉": ["질풍의", "신속의", "번개주먹", "선봉대", "기습의"],
	"특수": ["매의눈", "그림자", "은밀한", "척후의", "길잡이"],
	"보조": ["전율의", "축복가", "군악대", "전술의", "조율사"],
	"저격": ["명중의", "독수리", "백보천양", "성벽사수", "예리한"],
	"술사": ["서리결", "비전의", "원소술", "마도탑", "성좌의"],
	"의료": ["성역의", "구호대", "자비의", "백의의", "치유수"],
}
const JOB_CLASSES_BY_CATEGORY: Dictionary = {
	"전위": ["방패수호자", "성기사", "심연의 파수꾼", "중갑돌격병", "검투사", "광전사", "마검사", "피의 기사", "용기사", "무투가", "공병대장", "야수조련사"],
	"중위": ["척후병", "그림자 암살자", "창술사", "의적", "쌍검무희", "음유시인", "연금술사", "사냥꾼", "주술사", "풍수사", "기계공학자"],
	"후위": ["장궁병", "석궁병", "포격수", "원소술사", "빙결술사", "시간술사", "소환사", "강령술사", "천문학자", "대사제", "전투사제", "약초학자", "점성술사"],
}

const EFFECT_TYPES: Array[String] = [
	"DAMAGE",
	"HEAL",
	"SHIELD",
	"BUFF_ATK",
	"BUFF_AD",
	"BUFF_AP",
	"BUFF_DEF",
	"BUFF_SPEED",
	"BUFF_SPEED_FLAT",
	"DMG_REDUCE",
	"BUFF_MANA_REGEN",
	"BUFF_DMG_BONUS",
	"BUFF_CRIT_RATE",
	"BUFF_CRIT_DMG",
	"BUFF_ARMOR_PEN",
	"BUFF_FINAL_DMG",
	"BURN",
	"POISON",
	"STUN",
	"SLOW",
	"DEF_DOWN",
	"REFLECT",
	"EXPLODE_ON_DEATH",
	"PUSH_BACK",
	"PULL_FRONT",
	"SWAP_POS",
	"SHUFFLE_POS",
	"TAUNT",
	"GUARD",
	"SILENCE",
	"ATK_DOWN",
	"AD_DOWN",
	"AP_DOWN",
	"ACTION_ADVANCE",
	"ACTION_DELAY",
	"VISION_UP",
	"DANGER_SENSE",
]

const TARGET_SCOPES: Array[String] = [
	"SINGLE_FRONT",
	"SINGLE_BACK",
	"CUSTOM_GRID",
	"ROW",
	"COLUMN",
	"CROSS",
	"SQUARE_2X2",
	"ALL_ENEMIES",
	"AOE_SMALL",
	"AOE_LARGE",
	"SELF",
	"SINGLE_ALLY",
	"ALL_ALLIES",
]

const AOE_TARGET_SCOPES: Array[String] = [
	"CUSTOM_GRID",
	"ROW",
	"COLUMN",
	"CROSS",
	"SQUARE_2X2",
	"ALL_ENEMIES",
	"AOE_SMALL",
	"AOE_LARGE",
]

const TARGET_SCOPE_KOREAN: Dictionary = {
	"SINGLE_FRONT": "단일 전열",
	"SINGLE_BACK": "단일 후열",
	"SINGLE_ENEMY": "적 단일",
	"SINGLE_ALLY": "아군 단일",
	"CUSTOM_GRID": "커스텀 9칸 범위",
	"ALL_ENEMIES": "적 전체",
	"ALL_ALLIES": "아군 전체",
	"ROW": "가로 1열",
	"COLUMN": "세로 1열",
	"CROSS": "십자 광역",
	"SQUARE_2X2": "2×2 광역",
	"AOE_SMALL": "소형 광역",
	"AOE_LARGE": "대형 광역",
	"SELF": "자신",
}

const TARGET_SCOPE_SHORT_KOREAN: Dictionary = {
	"SINGLE_FRONT": "단일",
	"SINGLE_BACK": "후열",
	"SINGLE_ENEMY": "단일",
	"SINGLE_ALLY": "아군1",
	"CUSTOM_GRID": "9칸범위",
	"ALL_ENEMIES": "전체",
	"ALL_ALLIES": "전원",
	"ROW": "가로열",
	"COLUMN": "세로열",
	"CROSS": "십자",
	"SQUARE_2X2": "2×2",
	"AOE_SMALL": "소광역",
	"AOE_LARGE": "대광역",
	"SELF": "자신",
}


func is_aoe_target_scope(scope: String) -> bool:
	return AOE_TARGET_SCOPES.has(scope.strip_edges().to_upper())


func format_target_scope_korean(scope: String, short_mode: bool = false) -> String:
	var key: String = scope.strip_edges().to_upper()
	if short_mode:
		return str(TARGET_SCOPE_SHORT_KOREAN.get(key, TARGET_SCOPE_KOREAN.get(key, key)))
	return str(TARGET_SCOPE_KOREAN.get(key, key))

var heroes: Array[Dictionary] = []
var events: Array[Dictionary] = []
var stories: Array[Dictionary] = []
var story_map: Dictionary = {}
var elements: Array[Dictionary] = []
var element_map: Dictionary = {}
var element_matrix: Dictionary = {}
var skills: Array[Dictionary] = []
var skill_map: Dictionary = {}
var equipments: Array[Dictionary] = []
var equipment_map: Dictionary = {}
var classes: Array[Dictionary] = []
var class_map: Dictionary = {}
var dungeons: Array[Dictionary] = []
var dungeon_map: Dictionary = {}
var dungeon_events: Array[Dictionary] = []
var enemies: Array[Dictionary] = []
var enemy_map: Dictionary = {}
var towers: Array[Dictionary] = []
var tower_map: Dictionary = {}
var researches: Array[Dictionary] = []
var research_map: Dictionary = {}
var items: Array[Dictionary] = []
var item_map: Dictionary = {}
var races: Array[Dictionary] = []
var race_map: Dictionary = {}
var temperaments: Array[Dictionary] = []
var temperament_map: Dictionary = {}
var relics: Array[Dictionary] = []
var relic_map: Dictionary = {}
var world_sector_tuning: Dictionary = {}
var world_sectors_by_mode: Dictionary = {}
var world_hubs_by_mode: Dictionary = {}
var world_sector_map: Dictionary = {}
var class_groups: Array[Dictionary] = []
var class_group_map: Dictionary = {}
const DEFAULT_PROMOTION_MIN_LEVELS: Dictionary = {"N": 6, "R": 11}
var promotion_min_levels: Dictionary = {"N": 6, "R": 11}
const DEFAULT_PROMOTION_REQUIREMENTS: Dictionary = {
	"N": {
		"min_level": 6,
		"min_battles": 4,
		"or_defenses": 1,
		"gold": 160,
		"materials": 65,
		"fine_food": 1,
		"ap": 1,
		"require_research": "",
	},
	"R": {
		"min_level": 11,
		"min_battles": 10,
		"min_defenses": 2,
		"or_boss_kills": 1,
		"gold": 360,
		"materials": 150,
		"fine_food": 2,
		"ap": 1,
		"require_research": "res_tactical_command_1",
	},
}
var promotion_requirements: Dictionary = {}
var last_load_summary: Dictionary = {}


func _ready() -> void:
	if OS.has_feature("editor"):
		ensure_data_directories()
	reload_all_data()


## 개발 환경(res://data) 또는 배포 환경(실행 파일 경로/data)의 외부 쓰기·모딩 기준 루트 경로를 반환합니다.
func get_data_root_path() -> String:
	if OS.has_feature("editor"):
		return ProjectSettings.globalize_path(EMBEDDED_DATA_ROOT)
	return OS.get_executable_path().get_base_dir().path_join("data")


## PCK 내부에 패키징된 기본 데이터 루트 경로(읽기 전용 폴백 소스)를 반환합니다.
func get_embedded_data_root_path() -> String:
	return EMBEDDED_DATA_ROOT


## 배포 빌드에서 외부 data/ 우선 + 내장 PCK 폴백 하이브리드 로더 활성화 여부
func is_hybrid_fallback_enabled() -> bool:
	return not OS.has_feature("editor")


func get_heroes_dir_path() -> String:
	return get_data_root_path().path_join(SUBDIR_HEROES)


func get_events_dir_path() -> String:
	return get_data_root_path().path_join(SUBDIR_EVENTS)


func get_stories_dir_path() -> String:
	return get_data_root_path().path_join(SUBDIR_STORIES)


func get_elements_file_path() -> String:
	return get_data_root_path().path_join(ELEMENTS_FILE)


func get_skills_file_path() -> String:
	return get_data_root_path().path_join(SKILLS_FILE)


func get_equipments_file_path() -> String:
	return get_data_root_path().path_join(EQUIPMENTS_FILE)


func get_classes_file_path() -> String:
	return get_data_root_path().path_join(CLASSES_FILE)


func get_dungeons_file_path() -> String:
	return get_data_root_path().path_join(DUNGEONS_FILE)


func get_dungeon_events_file_path() -> String:
	return get_data_root_path().path_join(DUNGEON_EVENTS_FILE)


func get_enemies_file_path() -> String:
	return get_data_root_path().path_join(ENEMIES_FILE)


func get_towers_file_path() -> String:
	return get_data_root_path().path_join(TOWERS_FILE)


func get_research_file_path() -> String:
	return get_data_root_path().path_join(RESEARCH_FILE)


func get_items_file_path() -> String:
	return get_data_root_path().path_join(ITEMS_FILE)


func get_races_file_path() -> String:
	return get_data_root_path().path_join(RACES_FILE)


func get_temperaments_file_path() -> String:
	return get_data_root_path().path_join(TEMPERAMENTS_FILE)


func get_relics_file_path() -> String:
	return get_data_root_path().path_join(RELICS_FILE)


func ensure_data_directories() -> void:
	DirAccess.make_dir_recursive_absolute(get_heroes_dir_path())
	DirAccess.make_dir_recursive_absolute(get_events_dir_path())
	DirAccess.make_dir_recursive_absolute(get_stories_dir_path())


## data/ 내 모든 JSON 데이터를 다시 읽어들입니다.
## 배포 빌드에서는 외부 data/ 우선 로드 후, 누락·손상된 파일만 PCK 내장 res://data/에서 자동 보충합니다.
func reload_all_data() -> void:
	last_load_summary.clear()
	if OS.has_feature("editor"):
		ensure_data_directories()
	load_elements()
	load_races()
	load_temperaments()
	load_relics()
	load_skills()
	load_equipments()
	load_classes()
	load_dungeons()
	load_world_sectors()
	load_dungeon_events()
	load_enemies()
	load_towers()
	load_researches()
	load_items()
	heroes = _load_json_folder_with_fallback(SUBDIR_HEROES, _normalize_hero)
	# 일반 36직군(N/R)은 classes.json에서 build_class_archetype_template()로 직접 생성하므로
	# DataManager.heroes에는 네임드 영웅만 유지 (중복 hero_arch_* 생성 제거)
	events = _load_json_folder_with_fallback(SUBDIR_EVENTS, _normalize_event)
	stories = _load_json_folder_with_fallback(SUBDIR_STORIES, _normalize_story)
	story_map.clear()
	for st in stories:
		story_map[str(st.get("id", ""))] = st
	data_reloaded.emit()


## 단일 JSON 파일을 외부 우선 → 내장 PCK 폴백 순서로 읽어 Dictionary로 반환합니다.
func _load_json_dict_with_fallback(file_name: String, required_key: String = "") -> Dictionary:
	var primary_path: String = get_data_root_path().path_join(file_name)
	var primary_data: Dictionary = _try_read_json_dict(primary_path, required_key)
	if not primary_data.is_empty():
		var src_tag: String = "editor" if OS.has_feature("editor") else "external"
		last_load_summary[file_name] = {"source": src_tag, "path": primary_path}
		return primary_data

	if not is_hybrid_fallback_enabled():
		push_warning("DataManager: %s 파일을 로드할 수 없습니다 -> %s" % [file_name, primary_path])
		last_load_summary[file_name] = {"source": "missing", "path": primary_path}
		return {}

	var fallback_path: String = get_embedded_data_root_path().path_join(file_name)
	var fallback_data: Dictionary = _try_read_json_dict(fallback_path, required_key)
	if not fallback_data.is_empty():
		print("DataManager: 외부 %s 누락/손상 → 내장 PCK 폴백 로드 (%s)" % [file_name, fallback_path])
		last_load_summary[file_name] = {"source": "embedded_fallback", "path": fallback_path}
		return fallback_data

	push_warning("DataManager: 외부(%s) 및 내장 PCK(%s) 모두에서 %s 로드 실패" % [primary_path, fallback_path, file_name])
	last_load_summary[file_name] = {"source": "missing", "path": fallback_path}
	return {}


func _try_read_json_dict(path: String, required_key: String = "") -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var file := FileAccess.open(path, FileAccess.READ)
	if file == null:
		push_warning("DataManager: JSON 파일 열기 실패 -> %s" % path)
		return {}
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	if typeof(parsed) != TYPE_DICTIONARY:
		push_warning("DataManager: JSON 파싱 실패 -> %s" % path)
		return {}
	var dict: Dictionary = parsed
	if not required_key.is_empty() and not dict.has(required_key):
		push_warning("DataManager: 필수 키('%s') 누락 -> %s" % [required_key, path])
		return {}
	return dict


## data/elements.json에서 동적 속성 목록과 상성 매트릭스를 로드합니다.
func load_elements() -> void:
	elements.clear()
	element_map.clear()
	element_matrix.clear()

	var data: Dictionary = _load_json_dict_with_fallback(ELEMENTS_FILE, "elements")
	if data.is_empty():
		return
	var raw_elements: Variant = data.get("elements", [])
	if typeof(raw_elements) == TYPE_ARRAY:
		for item in raw_elements:
			if typeof(item) != TYPE_DICTIONARY:
				continue
			var elem_id: String = str(item.get("id", "")).strip_edges().to_upper()
			if elem_id.is_empty():
				continue
			var entry: Dictionary = {
				"id": elem_id,
				"name": str(item.get("name", elem_id)),
				"color": str(item.get("color", "#FFFFFF")),
			}
			elements.append(entry)
			element_map[elem_id] = entry

	var raw_matrix: Variant = data.get("matrix", {})
	if typeof(raw_matrix) == TYPE_DICTIONARY:
		var mat_dict: Dictionary = raw_matrix
		for atk_key in mat_dict:
			var atk_id: String = str(atk_key).strip_edges().to_upper()
			var row_val: Variant = mat_dict[atk_key]
			if typeof(row_val) != TYPE_DICTIONARY:
				continue
			var clean_row: Dictionary = {}
			var row_dict: Dictionary = row_val
			for def_key in row_dict:
				var def_id: String = str(def_key).strip_edges().to_upper()
				clean_row[def_id] = float(row_dict[def_key])
			element_matrix[atk_id] = clean_row


func get_element_ids() -> PackedStringArray:
	var ids: PackedStringArray = []
	for e in elements:
		ids.append(str(e["id"]))
	return ids


func get_element_info(element_id: String) -> Dictionary:
	return element_map.get(element_id.strip_edges().to_upper(), {})


const ELEMENT_ICONS: Dictionary = {
	"NONE": "◇",
	"FIRE": "🔥",
	"ICE": "❄️",
	"WIND": "🌿",
	"WATER": "💧",
	"EARTH": "🪨",
	"LIGHTNING": "⚡",
	"LIGHT": "✨",
	"DARK": "🌑",
}


func normalize_element_id(raw_elem: Variant, allow_none: bool = true) -> String:
	var key: String = str(raw_elem).strip_edges().to_upper()
	if key.is_empty() or key == "NONE":
		if allow_none:
			return "NONE"
		return str(elements[0]["id"]) if not elements.is_empty() else "FIRE"
	if element_map.has(key) or ELEMENT_ICONS.has(key):
		return key
	return "NONE" if allow_none else (str(elements[0]["id"]) if not elements.is_empty() else "FIRE")


func get_element_icon(element_id: String) -> String:
	var key: String = element_id.strip_edges().to_upper()
	if key.is_empty():
		key = "NONE"
	return str(ELEMENT_ICONS.get(key, "◆"))


func get_element_badge_text(element_id: String) -> String:
	var key: String = element_id.strip_edges().to_upper()
	if key.is_empty():
		key = "NONE"
	return "%s %s" % [get_element_icon(key), get_element_name(key)]


func get_element_weaknesses_and_resistances(defender_element: String) -> Dictionary:
	var def_key: String = defender_element.strip_edges().to_upper()
	var weak_to: Array[String] = []
	var resists: Array[String] = []
	if def_key.is_empty() or def_key == "NONE":
		return {"weak_to": weak_to, "resists": resists}
	for atk_key in element_matrix:
		var mult: float = get_element_multiplier(str(atk_key), def_key)
		if mult >= 1.45:
			weak_to.append(str(atk_key))
		elif mult <= 0.80:
			resists.append(str(atk_key))
	return {"weak_to": weak_to, "resists": resists}


func get_element_name(element_id: String) -> String:
	var key: String = element_id.strip_edges().to_upper()
	if key.is_empty() or key == "NONE":
		return "무속성"
	if element_map.has(key):
		return str(element_map[key].get("name", key))
	return key


func get_element_color(element_id: String) -> Color:
	var key: String = element_id.strip_edges().to_upper()
	if key.is_empty() or key == "NONE":
		return Color("#A8B3C5")
	if element_map.has(key):
		return Color.from_string(str(element_map[key].get("color", "#FFFFFF")), Color.WHITE)
	return Color.WHITE


## 공격 속성 → 방어 속성 상성 배율을 반환합니다.
## 무속성("NONE")이거나 매트릭스에 누락된 조합이 있으면 안전하게 기본값 1.0을 반환합니다.
func get_element_multiplier(attacker_element: String, defender_element: String) -> float:
	var atk_key: String = attacker_element.strip_edges().to_upper()
	var def_key: String = defender_element.strip_edges().to_upper()
	if atk_key.is_empty() or atk_key == "NONE" or def_key.is_empty() or def_key == "NONE":
		return 1.0
	if not element_matrix.has(atk_key):
		return 1.0
	var row: Dictionary = element_matrix[atk_key]
	if not row.has(def_key):
		return 1.0
	return float(row[def_key])


## 하위 폴더(heroes/, events/, stories/)를 외부 우선 + 내장 PCK 폴백으로 병합 로드합니다.
## - 외부 폴더에 존재하는 정상 JSON은 우선 적용(수정·모딩 반영)
## - 외부 폴더 자체가 삭제되었거나 일부 파일이 누락·손상된 경우, PCK 내장 res://data/<subdir>/에서 미등록 항목만 자동 보충
func _load_json_folder_with_fallback(subdir_name: String, normalizer: Callable) -> Array[Dictionary]:
	var primary_dir: String = get_data_root_path().path_join(subdir_name)
	var results: Array[Dictionary] = []
	var seen_files: Dictionary = {} # lowercase filename -> true
	var seen_ids: Dictionary = {} # normalized id -> true

	var primary_added: int = _append_json_folder_items(
		primary_dir,
		normalizer,
		results,
		seen_files,
		seen_ids,
		false
	)
	var fallback_added: int = 0

	if is_hybrid_fallback_enabled():
		var fallback_dir: String = get_embedded_data_root_path().path_join(subdir_name)
		fallback_added = _append_json_folder_items(
			fallback_dir,
			normalizer,
			results,
			seen_files,
			seen_ids,
			true
		)
		if fallback_added > 0:
			print(
				"DataManager: 외부 %s/ 누락 항목 %d건을 내장 PCK(%s)에서 안전 폴백 로드했습니다."
				% [subdir_name, fallback_added, fallback_dir]
			)

	results.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var fa: String = str(a.get("_file_path", "")).get_file().to_lower()
		var fb: String = str(b.get("_file_path", "")).get_file().to_lower()
		if fa != fb:
			return fa < fb
		return str(a.get("id", "")) < str(b.get("id", ""))
	)

	var mode_tag: String = "editor"
	if is_hybrid_fallback_enabled():
		if primary_added > 0 and fallback_added > 0:
			mode_tag = "hybrid_external_and_fallback"
		elif primary_added > 0:
			mode_tag = "external"
		elif fallback_added > 0:
			mode_tag = "embedded_fallback"
		else:
			mode_tag = "empty"
	last_load_summary[subdir_name + "/"] = {
		"source": mode_tag,
		"primary_count": primary_added,
		"fallback_count": fallback_added,
		"total": results.size(),
	}
	return results


func _load_json_folder(folder_path: String, normalizer: Callable) -> Array[Dictionary]:
	var results: Array[Dictionary] = []
	var seen_files: Dictionary = {}
	var seen_ids: Dictionary = {}
	_append_json_folder_items(folder_path, normalizer, results, seen_files, seen_ids, false)
	return results


func _append_json_folder_items(
	folder_path: String,
	normalizer: Callable,
	results: Array[Dictionary],
	seen_files: Dictionary,
	seen_ids: Dictionary,
	is_fallback: bool
) -> int:
	var dir := DirAccess.open(folder_path)
	if dir == null:
		return 0

	var files: PackedStringArray = dir.get_files()
	files.sort()

	var added_count: int = 0
	for file_name in files:
		var lower_name: String = file_name.to_lower()
		if not lower_name.ends_with(".json"):
			continue
		if is_fallback and seen_files.has(lower_name):
			continue
		var full_path: String = folder_path.path_join(file_name)
		var file := FileAccess.open(full_path, FileAccess.READ)
		if file == null:
			push_warning("DataManager: JSON 파일 열기 실패 -> %s" % full_path)
			continue
		var parsed: Variant = JSON.parse_string(file.get_as_text())
		if typeof(parsed) != TYPE_DICTIONARY:
			push_warning("DataManager: JSON 객체 형식이 아닙니다 -> %s" % full_path)
			continue
		var item: Dictionary = normalizer.call(parsed, full_path)
		var item_id: String = str(item.get("id", "")).strip_edges()
		if is_fallback and not item_id.is_empty() and seen_ids.has(item_id):
			seen_files[lower_name] = true
			continue
		item["_source"] = "embedded" if is_fallback else ("editor" if OS.has_feature("editor") else "external")
		results.append(item)
		seen_files[lower_name] = true
		if not item_id.is_empty():
			seen_ids[item_id] = true
		added_count += 1

	return added_count


## PCK 폴백으로 로드된(res://) 항목을 배포 빌드에서 편집·저장할 때
## 읽기 전용 PCK 대신 외부 data/<subdir>/ 경로로 리다이렉트합니다.
func _resolve_writable_entry_path(existing_file_path: String, subdir_name: String) -> String:
	var cleaned: String = existing_file_path.strip_edges()
	if cleaned.is_empty():
		return ""
	if cleaned.begins_with("res://") and not OS.has_feature("editor"):
		return get_data_root_path().path_join(subdir_name).path_join(cleaned.get_file())
	return cleaned


func get_class_groups_for_category(category: String) -> Array:
	var norm_cat: String = normalize_role_category(category)
	return CLASS_GROUPS_BY_CATEGORY.get(norm_cat, ["중장"])


func get_sub_classes_for_group(class_group: String) -> Array:
	var cg: String = class_group.strip_edges()
	return SUB_CLASSES_BY_GROUP.get(cg, ["방패수호자"])


func get_class_group_for_sub_class(sub_or_job: String) -> String:
	var s: String = sub_or_job.strip_edges()
	if class_map.has(s):
		var cg: String = str(class_map[s].get("class_group", ""))
		if not cg.is_empty():
			return cg
	for cg in SUB_CLASSES_BY_GROUP:
		var arr: Array = SUB_CLASSES_BY_GROUP[cg]
		if arr.has(s):
			return cg
	if LEGACY_JOB_TO_HIERARCHY.has(s):
		return str(LEGACY_JOB_TO_HIERARCHY[s]["group"])
	return "근위"


func get_class_group_info(class_group: String) -> Dictionary:
	var cg: String = class_group.strip_edges()
	if class_group_map.has(cg):
		return class_group_map[cg]
	return DEFAULT_CLASS_GROUP_TRAITS.get(cg, DEFAULT_CLASS_GROUP_TRAITS["근위"])


func get_sub_class_info(sub_or_job: String) -> Dictionary:
	var s: String = sub_or_job.strip_edges()
	if class_map.has(s):
		return class_map[s]
	if LEGACY_JOB_TO_HIERARCHY.has(s):
		var mapped: String = str(LEGACY_JOB_TO_HIERARCHY[s]["sub"])
		if class_map.has(mapped):
			return class_map[mapped]
		return {"id": mapped, "name": mapped, "class_group": str(LEGACY_JOB_TO_HIERARCHY[s]["group"]), "sub_trait": "", "sub_trait_label": "", "sub_trait_desc": ""}
	return {}


## 8대 병과(class_group) × 36 세부직군(sub_class) 정규화 (레거시 job_class 자동 변환 포함)
func normalize_class_hierarchy(raw_group: String, raw_sub_or_job: String, raw_cat: String = "") -> Dictionary:
	var g: String = raw_group.strip_edges()
	var s: String = raw_sub_or_job.strip_edges()

	if LEGACY_JOB_TO_HIERARCHY.has(s):
		var leg: Dictionary = LEGACY_JOB_TO_HIERARCHY[s]
		if g.is_empty() or not CLASS_GROUPS.has(g):
			g = str(leg["group"])
		s = str(leg["sub"])

	var inferred_g: String = get_class_group_for_sub_class(s) if not s.is_empty() else ""
	if not g.is_empty() and CLASS_GROUPS.has(g):
		var allowed_subs: Array = get_sub_classes_for_group(g)
		if s.is_empty() or not allowed_subs.has(s):
			if not s.is_empty() and not inferred_g.is_empty() and g == inferred_g:
				pass
			elif not s.is_empty() and class_map.has(s):
				g = get_class_group_for_sub_class(s)
			else:
				s = str(allowed_subs[0])
	else:
		if not s.is_empty() and (class_map.has(s) or not inferred_g.is_empty()):
			g = get_class_group_for_sub_class(s)
		else:
			var norm_cat: String = normalize_role_category(raw_cat)
			var c_groups: Array = get_class_groups_for_category(norm_cat)
			g = str(c_groups[0])
			s = str(get_sub_classes_for_group(g)[0])

	var final_cat: String = str(CLASS_GROUP_TO_CATEGORY.get(g, "전위"))
	return {
		"role_category": final_cat,
		"class_group": g,
		"sub_class": s,
	}


func get_job_classes_for_category(category: String) -> Array:
	var norm_cat: String = normalize_role_category(category)
	return JOB_CLASSES_BY_CATEGORY.get(norm_cat, ["방패수호자"])


func normalize_role_category(raw_cat: String, job_class: String = "") -> String:
	match raw_cat.strip_edges():
		"전위", "근거리":
			return "전위"
		"중위", "특수":
			return "중위"
		"후위", "원거리":
			return "후위"
	if not job_class.is_empty():
		return infer_category_from_job(job_class)
	return "전위"


func infer_category_from_job(job_class: String) -> String:
	var s: String = job_class.strip_edges()
	if LEGACY_JOB_TO_HIERARCHY.has(s):
		var g: String = str(LEGACY_JOB_TO_HIERARCHY[s]["group"])
		return str(CLASS_GROUP_TO_CATEGORY.get(g, "전위"))
	for cat in ROLE_CATEGORIES:
		var jobs: Array = JOB_CLASSES_BY_CATEGORY[cat]
		if jobs.has(s):
			return cat
	if CLASS_GROUP_TO_CATEGORY.has(s):
		return str(CLASS_GROUP_TO_CATEGORY[s])
	return "전위"


func normalize_rarity(raw_rarity: Variant) -> String:
	var r: String = str(raw_rarity).strip_edges().to_upper()
	if RARITIES.has(r):
		return r
	return "N"


func get_rarity_color(rarity: String) -> Color:
	return RARITY_COLORS.get(normalize_rarity(rarity), Color(0.70, 0.72, 0.76, 1.0))


func get_default_deploy_cost(rarity: String) -> int:
	return int(DEFAULT_DEPLOY_COST_BY_RARITY.get(normalize_rarity(rarity), 1))


func normalize_deploy_cost(raw_val: Variant, rarity: String) -> int:
	if raw_val != null:
		var parsed: int = int(raw_val)
		if parsed > 0:
			return clampi(parsed, 1, 9)
	return get_default_deploy_cost(rarity)


func is_archetype_rarity(rarity: String) -> bool:
	return normalize_rarity(rarity) in ["N", "R"]


## 비네임드 일반 영웅(N/R 및 일반 SR/SSR 포함)은 모두 data/classes.json 일반 직군(세부 직종) 원형 규칙을 따릅니다.
func is_general_archetype_hero(tpl: Dictionary) -> bool:
	if tpl.is_empty():
		return false
	return not bool(tpl.get("is_named", false))


func is_named_collectible_hero(tpl: Dictionary) -> bool:
	if tpl.is_empty():
		return false
	return bool(tpl.get("is_named", false))


func is_born_sr_hero(hero_or_tpl: Dictionary) -> bool:
	if hero_or_tpl.is_empty():
		return false
	var origin_r: String = str(hero_or_tpl.get("origin_rarity", "")).strip_edges().to_upper()
	if not origin_r.is_empty():
		return origin_r == "SR"
	var hid: String = str(hero_or_tpl.get("id", "")).strip_edges()
	var tpl: Dictionary = get_hero_template(hid) if not hid.is_empty() else {}
	if not tpl.is_empty():
		return normalize_rarity(tpl.get("rarity", "N")) == "SR"
	return normalize_rarity(hero_or_tpl.get("rarity", "N")) == "SR"


func get_class_group_icon(class_group: String) -> String:
	return str(CLASS_GROUP_ICONS.get(class_group.strip_edges(), "◆"))


func get_gacha_voucher_info(rarity: String, class_group: String, role_category: String = "", sub_class: String = "") -> Dictionary:
	var norm_r: String = normalize_rarity(rarity)
	var sub_c: String = sub_class.strip_edges()
	var cg: String = class_group.strip_edges()
	if cg.is_empty() and not sub_c.is_empty():
		cg = get_class_group_for_sub_class(sub_c)
	if cg.is_empty():
		cg = "중장"
	var r_cat: String = role_category.strip_edges()
	if r_cat.is_empty():
		r_cat = str(CLASS_GROUP_TO_CATEGORY.get(cg, "전위"))
	var doc_noun: String = "징집서" if norm_r == "N" else ("추천서" if norm_r == "R" else ("정예 추천서" if norm_r == "SR" else "특급 임명서"))
	# N·R 및 일반 직군 영웅 모두 전위/후위가 아니라 세부 직종(sub_class) 기준으로 표시 (미지정 시 직군 폴백)
	var display_group: String = sub_c if not sub_c.is_empty() else cg
	var title: String = "[%s] %s %s" % [norm_r, display_group, doc_noun]
	return {
		"rarity": norm_r,
		"sub_class": sub_c,
		"class_group": cg,
		"role_category": r_cat,
		"display_group": display_group,
		"doc_noun": doc_noun,
		"badge_icon": get_class_group_icon(cg),
		"short_title": "%s %s" % [display_group, doc_noun],
		"title": title,
	}


const CLASS_HERO_ID_PREFIX: String = "class_"
const LEGACY_GENERIC_HERO_TO_CLASS: Dictionary = {
	"hero_apprentice": "장궁병",
	"hero_archer": "석궁병",
	"hero_bard": "음유시인",
	"hero_brawler": "무투가",
	"hero_frost_mage": "빙결술사",
	"hero_herbalist": "약초학자",
	"hero_knight": "검투사",
	"hero_militia": "방패수호자",
	"hero_priest": "대사제",
	"hero_scout": "척후병",
	"hero_shieldbearer": "중갑돌격병",
}

const RARITY_STAT_GUIDES: Dictionary = {
	"N": {"hp": [32, 65], "atk": [10, 19], "def": [4, 16], "heal": [14, 18], "spd": [7, 13], "cost": 1},
	"R": {"hp": [42, 85], "atk": [14, 24], "def": [6, 24], "heal": [18, 24], "spd": [8, 15], "cost": 2},
	"SR": {"hp": [52, 105], "atk": [16, 28], "def": [9, 32], "heal": [24, 30], "spd": [9, 16], "cost": 3},
	"SSR": {"hp": [60, 125], "atk": [24, 36], "def": [10, 36], "heal": [28, 36], "spd": [10, 18], "cost": 4},
}


func format_rarity_stat_guide_text(rarity: String, hp_v: int = -1, atk_v: int = -1, def_v: int = -1, heal_v: int = -1, spd_v: int = -1) -> String:
	var r: String = normalize_rarity(rarity)
	var g: Dictionary = RARITY_STAT_GUIDES.get(r, RARITY_STAT_GUIDES["N"])
	var hp_r: Array = g["hp"]
	var atk_r: Array = g["atk"]
	var def_r: Array = g["def"]
	var heal_r: Array = g["heal"]
	var spd_r: Array = g["spd"]
	var base_txt: String = "[%s 권장 1Lv 스탯 범위] HP %d~%d · 주공격 %d~%d · DEF %d~%d · 치유(의료) %d~%d · SPD %d~%d" % [
		r, hp_r[0], hp_r[1], atk_r[0], atk_r[1], def_r[0], def_r[1], heal_r[0], heal_r[1], spd_r[0], spd_r[1]
	]
	var warns: PackedStringArray = []
	if hp_v >= 0 and (hp_v < int(hp_r[0]) or hp_v > int(hp_r[1])):
		warns.append("HP(%d)" % hp_v)
	if atk_v >= 0 and (atk_v < int(atk_r[0]) or atk_v > int(atk_r[1])):
		warns.append("주공격(%d)" % atk_v)
	if def_v >= 0 and (def_v < int(def_r[0]) or def_v > int(def_r[1])):
		warns.append("DEF(%d)" % def_v)
	if heal_v > 0 and (heal_v < int(heal_r[0]) or heal_v > int(heal_r[1])):
		warns.append("치유(%d)" % heal_v)
	if spd_v >= 0 and (spd_v < int(spd_r[0]) or spd_v > int(spd_r[1])):
		warns.append("SPD(%d)" % spd_v)
	if not warns.is_empty():
		return "%s\n⚠ 권장 범위 이탈: %s (저장은 허용됩니다)" % [base_txt, ", ".join(warns)]
	return base_txt


func _ranks_to_cells(ranks: Array) -> Array:
	var cells: Array = []
	for r in ranks:
		var ri: int = clampi(int(r), 0, 2)
		for row_i in range(3):
			cells.append([ri, row_i])
	return cells


func normalize_custom_target_cells(raw_cells: Variant) -> Array:
	var out: Array = []
	if typeof(raw_cells) != TYPE_ARRAY:
		return out
	var seen: Dictionary = {}
	for entry in (raw_cells as Array):
		if typeof(entry) == TYPE_ARRAY and (entry as Array).size() >= 2:
			var ri: int = clampi(int((entry as Array)[0]), 0, 2)
			var rw: int = clampi(int((entry as Array)[1]), 0, 2)
			var key: String = "%d,%d" % [ri, rw]
			if not seen.has(key):
				seen[key] = true
				out.append([ri, rw])
		elif typeof(entry) == TYPE_INT or typeof(entry) == TYPE_FLOAT:
			# 구 열 단위 배열 [0, 1] 자동 9칸 확장 호환
			var ri2: int = clampi(int(entry), 0, 2)
			for rw2 in range(3):
				var key2: String = "%d,%d" % [ri2, rw2]
				if not seen.has(key2):
					seen[key2] = true
					out.append([ri2, rw2])
	out.sort_custom(func(a: Array, b: Array) -> bool:
		return int(a[0]) < int(b[0]) if int(a[0]) != int(b[0]) else int(a[1]) < int(b[1])
	)
	return out


func get_default_attack_ranges(class_group: String, role_category: String = "") -> Dictionary:
	var cg: String = class_group.strip_edges()
	match cg:
		"저격":
			return {"FRONT": _ranks_to_cells([0, 1]), "MID": _ranks_to_cells([0, 1, 2]), "BACK": _ranks_to_cells([0, 1, 2])}
		"술사", "보조", "의료":
			return {"FRONT": _ranks_to_cells([0, 1]), "MID": _ranks_to_cells([0, 1]), "BACK": _ranks_to_cells([0, 1, 2])}
		"특수":
			return {"FRONT": _ranks_to_cells([0, 1]), "MID": _ranks_to_cells([0, 1]), "BACK": _ranks_to_cells([0])}
		"중장", "근위", "선봉":
			return {"FRONT": _ranks_to_cells([0]), "MID": _ranks_to_cells([0]), "BACK": _ranks_to_cells([0])}
		_:
			if role_category == "후위":
				return {"FRONT": _ranks_to_cells([0, 1]), "MID": _ranks_to_cells([0, 1, 2]), "BACK": _ranks_to_cells([0, 1, 2])}
			elif role_category == "중위":
				return {"FRONT": _ranks_to_cells([0, 1]), "MID": _ranks_to_cells([0, 1]), "BACK": _ranks_to_cells([0])}
			return {"FRONT": _ranks_to_cells([0]), "MID": _ranks_to_cells([0]), "BACK": _ranks_to_cells([0])}


func normalize_attack_ranges(raw_ranges: Variant, class_group: String = "", role_category: String = "") -> Dictionary:
	var defs: Dictionary = get_default_attack_ranges(class_group, role_category)
	if typeof(raw_ranges) != TYPE_DICTIONARY or (raw_ranges as Dictionary).is_empty():
		return defs.duplicate(true)
	var src: Dictionary = raw_ranges as Dictionary
	var out: Dictionary = {}
	for rk in ["FRONT", "MID", "BACK"]:
		if not src.has(rk):
			out[rk] = (defs[rk] as Array).duplicate(true)
			continue
		out[rk] = normalize_custom_target_cells(src[rk])
	return out


func get_skill_slot_rules(rarity: String, is_named: bool = false) -> Dictionary:
	var r: String = normalize_rarity(rarity)
	if is_named and (r == "SR" or r == "SSR"):
		return {"passive": true, "active1": true, "active2": true, "ultimate": true}
	match r:
		"R":
			return {"passive": true, "active1": true, "active2": false, "ultimate": false}
		"SR":
			return {"passive": true, "active1": true, "active2": true, "ultimate": false}
		"SSR":
			return {"passive": true, "active1": true, "active2": true, "ultimate": true}
		_:
			return {"passive": false, "active1": true, "active2": false, "ultimate": false}


func get_hero_active_skill_pool() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for s in skills:
		var sid: String = str(s.get("id", "")).strip_edges()
		if sid.is_empty():
			continue
		if bool(s.get("is_passive", false)):
			continue
		if (
			sid.begins_with("skill_enemy_")
			or sid.begins_with("skill_ult_")
			or sid.begins_with("skill_passive_")
			or sid.begins_with("skill_res_")
			or sid.begins_with("skill_palette_")
			or sid.begins_with("skill_tower_")
		):
			continue
		out.append(s)
	return out


func get_aptitude_label(apt_key: String) -> String:
	return APTITUDE_LABELS.get(apt_key.strip_edges().to_lower(), apt_key)


func get_aptitude_grade(score: int) -> String:
	if score >= 85:
		return "S"
	if score >= 65:
		return "A"
	if score >= 45:
		return "B"
	if score >= 25:
		return "C"
	return "D"


func get_default_aptitudes_for_class(class_group: String, sub_class: String = "", rarity: String = "N") -> Dictionary:
	var sub_clean: String = sub_class.strip_edges()
	var cg: String = class_group.strip_edges()
	if cg.is_empty():
		cg = get_class_group_for_sub_class(sub_clean)
	var base: Dictionary = {}
	if class_map.has(sub_clean) and typeof((class_map[sub_clean] as Dictionary).get("aptitudes", null)) == TYPE_DICTIONARY and not ((class_map[sub_clean] as Dictionary)["aptitudes"] as Dictionary).is_empty():
		base = ((class_map[sub_clean] as Dictionary)["aptitudes"] as Dictionary).duplicate()
	elif SUB_CLASS_APTITUDE_OVERRIDES.has(sub_clean):
		base = (SUB_CLASS_APTITUDE_OVERRIDES[sub_clean] as Dictionary).duplicate()
	else:
		base = (DEFAULT_APTITUDE_BY_GROUP.get(cg, DEFAULT_APTITUDE_BY_GROUP["근위"]) as Dictionary).duplicate()
	var r_bonus: int = 0
	match normalize_rarity(rarity):
		"R":
			r_bonus = 4
		"SR":
			r_bonus = 8
		"SSR":
			r_bonus = 14
	var out: Dictionary = {}
	for k in APTITUDE_KEYS:
		out[k] = clampi(int(base.get(k, 25)) + r_bonus, 0, 100)
	return out


func normalize_aptitudes_dict(raw_apt: Variant, class_group: String, sub_class: String = "", rarity: String = "N") -> Dictionary:
	var defaults: Dictionary = get_default_aptitudes_for_class(class_group, sub_class, rarity)
	var out: Dictionary = {}
	var raw_d: Dictionary = raw_apt if typeof(raw_apt) == TYPE_DICTIONARY else {}
	for k in APTITUDE_KEYS:
		if raw_d.has(k):
			out[k] = clampi(int(raw_d[k]), 0, 100)
		else:
			out[k] = int(defaults.get(k, 25))
	return out


func get_default_mana_profile(class_group: String, sub_class: String = "", rarity: String = "N") -> Dictionary:
	var sub_clean: String = sub_class.strip_edges()
	var cg: String = class_group.strip_edges()
	if cg.is_empty():
		cg = get_class_group_for_sub_class(sub_clean)
	var base_mp: int = 75
	var base_reg: int = 12
	match cg:
		"술사":
			base_mp = 120
			base_reg = 22
		"의료":
			base_mp = 115
			base_reg = 20
		"보조":
			base_mp = 100
			base_reg = 18
		"중장":
			base_mp = 80 if sub_clean != "성기사" else 95
			base_reg = 11 if sub_clean != "성기사" else 14
		"근위":
			base_mp = 75 if sub_clean != "마검사" else 95
			base_reg = 12 if sub_clean != "마검사" else 15
		"특수":
			base_mp = 85
			base_reg = 14
		"선봉":
			base_mp = 80
			base_reg = 13
		"저격":
			base_mp = 80
			base_reg = 13
	var r_mp_bonus: int = 0
	var r_reg_bonus: int = 0
	match normalize_rarity(rarity):
		"R":
			r_mp_bonus = 10
			r_reg_bonus = 1
		"SR":
			r_mp_bonus = 20
			r_reg_bonus = 3
		"SSR":
			r_mp_bonus = 35
			r_reg_bonus = 5
	return {"max_mana": base_mp + r_mp_bonus, "mana_regen": base_reg + r_reg_bonus}


func get_default_basic_attack_type(class_group: String, sub_class: String = "") -> String:
	var cg: String = class_group.strip_edges()
	var sub_c: String = sub_class.strip_edges()
	if cg in ["술사", "의료"] or sub_c in ["주술사", "점성술사", "연금술사", "음유시인", "풍수사"]:
		return "AP"
	return "AD"


func split_legacy_atk(atk_val: int, class_group: String, sub_class: String = "") -> Dictionary:
	var base_a: int = maxi(1, atk_val)
	var cg: String = class_group.strip_edges()
	var sub_c: String = sub_class.strip_edges()
	if HYBRID_SUB_CLASSES.has(sub_c):
		var main_v: int = maxi(4, roundi(float(base_a) * 0.90))
		var off_v: int = maxi(4, roundi(float(base_a) * 0.75))
		if cg in ["술사", "의료", "보조"]:
			return {"ad": off_v, "ap": main_v}
		return {"ad": main_v, "ap": off_v}
	if cg in ["술사", "의료"] or sub_c in ["주술사", "연금술사"]:
		return {"ad": maxi(2, roundi(float(base_a) * 0.35)), "ap": base_a}
	if cg == "보조":
		return {"ad": maxi(3, roundi(float(base_a) * 0.55)), "ap": maxi(5, roundi(float(base_a) * 0.90))}
	return {"ad": base_a, "ap": maxi(2, roundi(float(base_a) * 0.35))}


func infer_skill_damage_type(raw_skill: Dictionary) -> String:
	var explicit: String = str(raw_skill.get("damage_type", "")).strip_edges().to_upper()
	if SKILL_DAMAGE_TYPES.has(explicit):
		return explicit
	var sid: String = str(raw_skill.get("id", "")).to_lower()
	if sid.find("fire_slash") != -1 or sid.find("rune") != -1 or sid.find("leon") != -1 or sid.find("flame_aura") != -1:
		return "HYBRID"
	if sid.find("frost") != -1 or sid.find("arcane") != -1 or sid.find("holy") != -1 or sid.find("sanctuary") != -1 or sid.find("eclipse") != -1 or sid.find("elena") != -1 or sid.find("moros") != -1 or sid.find("seraphina") != -1 or sid.find("absolute_zero") != -1 or sid.find("philosopher") != -1 or sid.find("poison") != -1 or sid.find("acid") != -1:
		return "AP"
	var effs: Variant = raw_skill.get("effects", [])
	if typeof(effs) == TYPE_ARRAY:
		var has_heal_or_burn: bool = false
		for ef in (effs as Array):
			if typeof(ef) != TYPE_DICTIONARY:
				continue
			var et: String = str((ef as Dictionary).get("effect_type", ""))
			if et in ["HEAL", "BURN", "POISON"]:
				has_heal_or_burn = true
		if has_heal_or_burn:
			return "AP"
	return "AD"


func infer_skill_mana_cost(raw_skill: Dictionary) -> int:
	if raw_skill.has("mana_cost"):
		return maxi(0, int(raw_skill.get("mana_cost", 0)))
	var sid: String = str(raw_skill.get("id", "")).to_lower()
	if bool(raw_skill.get("is_passive", false)) or sid.begins_with("skill_passive_") or sid.begins_with("skill_enemy_") or sid.begins_with("skill_tower_") or sid.begins_with("skill_palette_") or sid.begins_with("skill_res_"):
		return 0
	if sid.begins_with("skill_ult_"):
		return 50
	var cd: int = maxi(1, int(raw_skill.get("cooldown", 2)))
	return clampi(14 + cd * 4, 15, 40)


func normalize_required_aptitudes(raw_req: Variant) -> Dictionary:
	var out: Dictionary = {}
	if typeof(raw_req) == TYPE_DICTIONARY:
		for k in APTITUDE_KEYS:
			var val: int = clampi(int((raw_req as Dictionary).get(k, 0)), 0, 100)
			if val > 0:
				out[k] = val
	return out


func get_skill_required_aptitudes(skill: Dictionary) -> Dictionary:
	if skill.is_empty():
		return {}
	return normalize_required_aptitudes(skill.get("required_aptitudes", {}))


func get_skill_damage_type(skill: Dictionary) -> String:
	if skill.is_empty():
		return "AD"
	return infer_skill_damage_type(skill)


func get_skill_mana_cost(skill: Dictionary) -> int:
	if skill.is_empty():
		return 0
	return infer_skill_mana_cost(skill)


func normalize_obtain_types(raw_val: Variant) -> Array[String]:
	var out: Array[String] = []
	if typeof(raw_val) == TYPE_STRING:
		var s: String = str(raw_val).strip_edges().to_upper()
		if OBTAIN_TYPES.has(s):
			out.append(s)
	elif typeof(raw_val) == TYPE_ARRAY:
		for item in (raw_val as Array):
			var s: String = str(item).strip_edges().to_upper()
			if OBTAIN_TYPES.has(s) and not out.has(s):
				out.append(s)
	# 모딩 친화 기본값: 필드가 누락되었거나 비어 있으면 자동으로 ["GACHA"] 적용
	if out.is_empty():
		out.append("GACHA")
	return out


func get_hero_obtain_types(hero_or_tpl: Dictionary) -> Array[String]:
	if hero_or_tpl.is_empty():
		return ["GACHA"]
	return normalize_obtain_types(hero_or_tpl.get("obtain_type", null))


func hero_has_obtain_type(hero_or_tpl: Dictionary, obtain_type: String) -> bool:
	var target: String = obtain_type.strip_edges().to_upper()
	if target.is_empty():
		return false
	return get_hero_obtain_types(hero_or_tpl).has(target)


func format_obtain_types_korean(hero_or_tpl: Dictionary, detailed: bool = true) -> String:
	var types: Array[String] = get_hero_obtain_types(hero_or_tpl)
	var parts: PackedStringArray = []
	var table: Dictionary = OBTAIN_TYPE_GUIDE_TEXTS if detailed else OBTAIN_TYPE_SHORT_LABELS
	for ot in types:
		parts.append(str(table.get(ot, ot)))
	return " · ".join(parts)


func _normalize_hero(raw: Dictionary, file_path: String) -> Dictionary:
	var fallback_id: String = file_path.get_file().get_basename()
	var raw_sub: String = str(raw.get("sub_class", raw.get("job_class", ""))).strip_edges()
	var raw_group: String = str(raw.get("class_group", "")).strip_edges()
	var hier: Dictionary = normalize_class_hierarchy(raw_group, raw_sub, str(raw.get("role_category", "")))
	var role_category: String = str(hier["role_category"])
	var class_group: String = str(hier["class_group"])
	var sub_class: String = str(hier["sub_class"])
	var job_class: String = sub_class

	var class_fixed_elem: String = get_sub_class_fixed_element(sub_class)
	var elem_id: String = "NONE"
	if raw.has("element"):
		elem_id = normalize_element_id(raw.get("element", "NONE"), true)
	elif not class_fixed_elem.is_empty() and class_fixed_elem != "NONE":
		elem_id = class_fixed_elem

	var rarity: String = normalize_rarity(raw.get("rarity", "R" if not str(raw.get("skill_id", "")).is_empty() else "N"))
	var is_named_hero: bool = bool(raw.get("is_named", false))
	var slots: Dictionary = get_skill_slot_rules(rarity, is_named_hero)
	var raw_src: String = str(raw.get("named_source", "")).strip_edges().to_upper()
	var named_source: String = "NONE"
	if is_named_hero:
		if raw_src == "STORY" or raw_src == "NON_STORY":
			named_source = raw_src
		else:
			named_source = "NON_STORY"

	var raw_fixed_t: Array[String] = []
	for ft in raw.get("fixed_temperaments", []):
		var fts: String = str(ft).strip_edges()
		if not fts.is_empty() and not raw_fixed_t.has(fts):
			raw_fixed_t.append(fts)
	var lock_gen_t: bool = bool(raw.get("lock_general_temperaments", is_named_hero or not raw_fixed_t.is_empty()))

	var legacy_atk: int = int(raw.get("atk", 15))
	var split_atk: Dictionary = split_legacy_atk(legacy_atk, class_group, sub_class)
	var ad_val: int = maxi(1, int(raw.get("ad", split_atk["ad"])))
	var ap_val: int = maxi(1, int(raw.get("ap", split_atk["ap"])))
	var mp_def: Dictionary = get_default_mana_profile(class_group, sub_class, rarity)
	var max_mana_val: int = maxi(0, int(raw.get("max_mana", mp_def["max_mana"])))
	var mana_regen_val: int = maxi(0, int(raw.get("mana_regen", mp_def["mana_regen"])))
	var apt_dict: Dictionary = normalize_aptitudes_dict(raw.get("aptitudes", {}), class_group, sub_class, rarity)
	var atk_type_str: String = str(raw.get("basic_attack_type", get_default_basic_attack_type(class_group, sub_class))).strip_edges().to_upper()
	if not (atk_type_str in ["AD", "AP"]):
		atk_type_str = get_default_basic_attack_type(class_group, sub_class)

	var race_id: String = normalize_race_id(raw.get("race", "human"))
	var obtain_types: Array[String] = normalize_obtain_types(raw.get("obtain_type", null))
	var deploy_cost_val: int = normalize_deploy_cost(raw.get("deploy_cost", null), rarity)

	return {
		"id": str(raw.get("id", fallback_id)),
		"name": str(raw.get("name", "이름 없는 영웅")),
		"race": race_id,
		"obtain_type": obtain_types,
		"deploy_cost": deploy_cost_val,
		"origin_rarity": rarity,
		"is_named": is_named_hero,
		"named_source": named_source,
		"named_title": str(raw.get("named_title", "")).strip_edges(),
		"lore": str(raw.get("lore", "")).strip_edges(),
		"signature_equip_id": str(raw.get("signature_equip_id", "")).strip_edges(),
		"fixed_temperaments": raw_fixed_t,
		"lock_general_temperaments": lock_gen_t,
		"rarity": rarity,
		"role_category": role_category,
		"class_group": class_group,
		"sub_class": sub_class,
		"job_class": job_class,
		"element": elem_id,
		"max_hp": int(raw.get("max_hp", 50)),
		"max_mana": max_mana_val,
		"mana_regen": mana_regen_val,
		"ad": ad_val,
		"ap": ap_val,
		"atk": maxi(ad_val, ap_val),
		"basic_attack_type": atk_type_str,
		"aptitudes": apt_dict,
		"def": int(raw.get("def", 10)),
		"heal_power": int(raw.get("heal_power", 0)),
		"speed": int(raw.get("speed", 10)),
		"dmg_bonus": float(raw.get("dmg_bonus", 0.0)),
		"crit_rate": clampf(float(raw.get("crit_rate", 0.15)), 0.15, 1.0),
		"crit_dmg": maxf(1.0, float(raw.get("crit_dmg", 1.5))),
		"armor_pen": clampf(float(raw.get("armor_pen", 0.0)), 0.0, 1.0),
		"final_dmg_mult": maxf(0.1, float(raw.get("final_dmg_mult", 1.0))),
		"offense_rank": str(raw.get("offense_rank", "전열")),
		"defense_zone": str(raw.get("defense_zone", "성벽밖")),
		"attack_ranges": normalize_attack_ranges(raw.get("attack_ranges", null), class_group, role_category),
		"skill_id": str(raw.get("skill_id", "")) if slots["active1"] else "",
		"skill2_id": str(raw.get("skill2_id", "")) if slots["active2"] else "",
		"ultimate_id": str(raw.get("ultimate_id", "")) if slots["ultimate"] else "",
		"passive_skill_id": str(raw.get("passive_skill_id", "")).strip_edges(),
		"skill_description": str(raw.get("skill_description", "")),
		"portrait_path": str(raw.get("portrait_path", "")).strip_edges(),
		"sprite_path": str(raw.get("sprite_path", "")).strip_edges(),
		"_file_path": file_path,
	}


func _normalize_event(raw: Dictionary, file_path: String) -> Dictionary:
	var fallback_id: String = file_path.get_file().get_basename()
	var cat: String = str(raw.get("event_category", "NORMAL")).strip_edges().to_upper()
	if not EVENT_CATEGORIES.has(cat):
		cat = "NORMAL"
	var min_s: int = clampi(int(raw.get("min_stage", 1)), 1, 6)
	var max_s: int = clampi(int(raw.get("max_stage", 6)), min_s, 6)
	var opt_a: Dictionary = _normalize_event_option(raw.get("option_a", {}), "선택지 A")
	var opt_b: Dictionary = _normalize_event_option(raw.get("option_b", {}), "선택지 B")
	var raw_c: Variant = raw.get("option_c", {})
	var opt_c: Dictionary = _normalize_event_option(raw_c, "") if (typeof(raw_c) == TYPE_DICTIONARY and not str((raw_c as Dictionary).get("text", "")).strip_edges().is_empty()) else {}
	var has_recruit: bool = (
		(not str(opt_a.get("recruit_hero_id", "")).is_empty())
		or (not str(opt_b.get("recruit_hero_id", "")).is_empty())
		or (not str(opt_c.get("recruit_hero_id", "")).is_empty())
	)
	var default_once: bool = fallback_id.begins_with("event_story_") or has_recruit
	return {
		"id": str(raw.get("id", fallback_id)),
		"title": str(raw.get("title", "이름 없는 이벤트")),
		"description": str(raw.get("description", "")),
		"event_category": cat,
		"min_stage": min_s,
		"max_stage": max_s,
		"once": bool(raw.get("once", default_once)),
		"story_id": str(raw.get("story_id", "")).strip_edges(),
		"illustration_path": str(raw.get("illustration_path", "")).strip_edges(),
		"option_a": opt_a,
		"option_b": opt_b,
		"option_c": opt_c,
		"_file_path": file_path,
	}


func _normalize_event_option(raw_opt: Variant, default_text: String) -> Dictionary:
	var opt: Dictionary = raw_opt if typeof(raw_opt) == TYPE_DICTIONARY else {}
	var raw_deltas: Variant = opt.get("deltas", {})
	var deltas_dict: Dictionary = raw_deltas if typeof(raw_deltas) == TYPE_DICTIONARY else {}
	var f_dir: String = str(opt.get("force_work_directive", "")).strip_edges().to_upper()
	if not (f_dir in ["NORMAL", "OVERTIME", "REST"]):
		f_dir = ""
	var f_tax: String = str(opt.get("force_tax_policy", "")).strip_edges().to_upper()
	if not (f_tax in ["LOW", "NORMAL", "HIGH"]):
		f_tax = ""
	var f_rat: String = str(opt.get("force_ration_policy", "")).strip_edges().to_upper()
	if not (f_rat in ["SPARSE", "NORMAL", "GENEROUS"]):
		f_rat = ""
	var f_sched: String = str(opt.get("forced_schedule", "")).strip_edges().to_upper()
	return {
		"text": str(opt.get("text", default_text)),
		"deltas": _normalize_deltas(deltas_dict),
		"recruit_hero_id": str(opt.get("recruit_hero_id", deltas_dict.get("recruit_hero_id", ""))).strip_edges(),
		"grant_equip_id": str(opt.get("grant_equip_id", deltas_dict.get("grant_equip_id", ""))).strip_edges(),
		"grant_item_id": str(opt.get("grant_item_id", deltas_dict.get("grant_item_id", ""))).strip_edges(),
		"story_id": str(opt.get("story_id", "")).strip_edges(),
		"wall_atk_bonus": int(opt.get("wall_atk_bonus", 0)),
		"population": int(opt.get("population", 0)),
		"ap_delta": int(opt.get("ap_delta", 0)),
		"force_work_directive": f_dir,
		"force_tax_policy": f_tax,
		"force_ration_policy": f_rat,
		"force_policy_days": maxi(0, int(opt.get("force_policy_days", 1 if (not f_dir.is_empty() or not f_tax.is_empty() or not f_rat.is_empty()) else 0))),
		"forced_schedule": f_sched,
	}


func _normalize_story_trigger_type(raw_trigger: Variant) -> String:
	var t_up: String = str(raw_trigger).strip_edges().to_upper()
	match t_up:
		"AUTO_DATE":
			return "DAY_PHASE"
		"HERO_JOIN":
			return "HERO_RECRUITED"
	if STORY_TRIGGER_TYPES.has(t_up):
		return t_up
	return "MANUAL"


func _normalize_story(raw: Dictionary, file_path: String) -> Dictionary:
	var fallback_id: String = file_path.get_file().get_basename()
	var steps_out: Array[Dictionary] = []
	var raw_steps: Variant = raw.get("steps", [])
	if typeof(raw_steps) == TYPE_ARRAY:
		for st in (raw_steps as Array):
			if typeof(st) == TYPE_DICTIONARY:
				steps_out.append((st as Dictionary).duplicate(true))
	return {
		"id": str(raw.get("id", fallback_id)).strip_edges(),
		"title": str(raw.get("title", "스토리 컷신")),
		"description": str(raw.get("description", "")),
		"trigger_type": _normalize_story_trigger_type(raw.get("trigger_type", "MANUAL")),
		"trigger_year": int(raw.get("trigger_year", 0)),
		"trigger_season": str(raw.get("trigger_season", "")).strip_edges().to_upper(),
		"trigger_day": int(raw.get("trigger_day", 0)),
		"trigger_phase": str(raw.get("trigger_phase", "")).strip_edges().to_upper(),
		"trigger_hero_id": str(raw.get("trigger_hero_id", "")).strip_edges(),
		"trigger_wave": maxi(0, int(raw.get("trigger_wave", 0))),
		"trigger_dungeon_id": str(raw.get("trigger_dungeon_id", "")).strip_edges(),
		"trigger_boss_count": maxi(0, int(raw.get("trigger_boss_count", 0))),
		"require_flag": str(raw.get("require_flag", "")).strip_edges(),
		"play_once": bool(raw.get("play_once", true)),
		"priority": int(raw.get("priority", 0)),
		"steps": steps_out,
		"_file_path": file_path,
	}


func get_story(story_id: String) -> Dictionary:
	return story_map.get(story_id, {})


func extract_story_recruit_hero_ids(story: Dictionary) -> Array[String]:
	var out: Array[String] = []
	var raw_steps: Variant = story.get("steps", [])
	if typeof(raw_steps) != TYPE_ARRAY:
		return out
	for st in (raw_steps as Array):
		if typeof(st) != TYPE_DICTIONARY:
			continue
		var st_d: Dictionary = st
		var hid: String = str(st_d.get("recruit_hero_id", "")).strip_edges()
		if not hid.is_empty() and not out.has(hid):
			out.append(hid)
		var raw_opts: Variant = st_d.get("options", [])
		if typeof(raw_opts) == TYPE_ARRAY:
			for opt in (raw_opts as Array):
				if typeof(opt) != TYPE_DICTIONARY:
					continue
				var ohid: String = str((opt as Dictionary).get("recruit_hero_id", "")).strip_edges()
				if not ohid.is_empty() and not out.has(ohid):
					out.append(ohid)
	return out


func get_matching_stories(
	trigger_type: String,
	year: int = 0,
	season_key: String = "",
	day_of_month: int = 0,
	phase_name: String = "",
	hero_id: String = "",
	wave_num: int = 0,
	dungeon_id: String = "",
	boss_count: int = 0
) -> Array[Dictionary]:
	var t_up: String = _normalize_story_trigger_type(trigger_type)
	var s_up: String = season_key.strip_edges().to_upper()
	var p_up: String = phase_name.strip_edges().to_upper()
	var d_clean: String = dungeon_id.strip_edges()
	var out: Array[Dictionary] = []
	for st in stories:
		if str(st.get("trigger_type", "")) != t_up:
			continue
		var req_flag: String = str(st.get("require_flag", "")).strip_edges()
		if not req_flag.is_empty():
			if GlobalData == null or not bool(GlobalData.get_story_flag(req_flag, false)):
				continue
		var ty: int = int(st.get("trigger_year", 0))
		if ty > 0 and year > 0 and ty != year:
			continue
		var ts: String = str(st.get("trigger_season", ""))
		if not ts.is_empty() and not s_up.is_empty() and ts != s_up:
			continue
		var td: int = int(st.get("trigger_day", 0))
		if td > 0 and day_of_month > 0 and td != day_of_month:
			continue
		var tp: String = str(st.get("trigger_phase", ""))
		if not tp.is_empty() and not p_up.is_empty() and tp != p_up:
			continue
		var th: String = str(st.get("trigger_hero_id", ""))
		if not th.is_empty() and th != hero_id:
			continue
		var tw: int = int(st.get("trigger_wave", 0))
		if tw > 0 and wave_num != tw:
			continue
		var tdun: String = str(st.get("trigger_dungeon_id", "")).strip_edges()
		if not tdun.is_empty() and tdun != d_clean:
			continue
		var tbc: int = int(st.get("trigger_boss_count", 0))
		if tbc > 0 and boss_count < tbc:
			continue
		out.append(st)
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return int(a.get("priority", 0)) > int(b.get("priority", 0))
	)
	return out


func save_story(story_data: Dictionary, existing_file_path: String = "") -> String:
	ensure_data_directories()
	var target_path: String = _resolve_writable_entry_path(existing_file_path, SUBDIR_STORIES)
	if target_path.is_empty():
		target_path = _generate_unique_json_path(get_stories_dir_path(), "story", str(story_data.get("title", "")))
	var sid: String = str(story_data.get("id", "")).strip_edges()
	if sid.is_empty():
		sid = target_path.get_file().get_basename()
	var payload: Dictionary = {
		"id": sid,
		"title": str(story_data.get("title", "스토리")),
		"description": str(story_data.get("description", "")),
		"trigger_type": _normalize_story_trigger_type(story_data.get("trigger_type", "MANUAL")),
		"trigger_year": int(story_data.get("trigger_year", 0)),
		"trigger_season": str(story_data.get("trigger_season", "")).strip_edges().to_upper(),
		"trigger_day": int(story_data.get("trigger_day", 0)),
		"trigger_phase": str(story_data.get("trigger_phase", "")).strip_edges().to_upper(),
		"trigger_hero_id": str(story_data.get("trigger_hero_id", "")).strip_edges(),
		"trigger_wave": maxi(0, int(story_data.get("trigger_wave", 0))),
		"trigger_dungeon_id": str(story_data.get("trigger_dungeon_id", "")).strip_edges(),
		"trigger_boss_count": maxi(0, int(story_data.get("trigger_boss_count", 0))),
		"require_flag": str(story_data.get("require_flag", "")).strip_edges(),
		"play_once": bool(story_data.get("play_once", true)),
		"priority": int(story_data.get("priority", 0)),
		"steps": story_data.get("steps", []),
	}
	if _write_json_file(target_path, payload):
		reload_all_data()
		return target_path
	return ""


func _normalize_deltas(raw_deltas: Variant) -> Dictionary:
	var out: Dictionary = {"food": 0, "materials": 0, "morale": 0}
	if typeof(raw_deltas) != TYPE_DICTIONARY:
		return out
	var d: Dictionary = raw_deltas
	for key in d:
		var k_str: String = str(key)
		if k_str in ["recruit_hero_id", "grant_equip_id", "grant_item_id"]:
			continue
		out[k_str] = int(d[key])
	return out


## 영웅 데이터를 지정된 JSON 파일(없으면 새 파일 생성)로 저장합니다.
func _sanitize_custom_id(raw_id: String) -> String:
	var s: String = raw_id.strip_edges().replace(" ", "_")
	for bad in ["/", "\\", ":", "*", "?", "\"", "<", ">", "|", ".."]:
		s = s.replace(bad, "")
	return s.strip_edges()


func save_hero(hero_data: Dictionary, existing_file_path: String = "") -> String:
	ensure_data_directories()
	var old_path: String = _resolve_writable_entry_path(existing_file_path, SUBDIR_HEROES)
	var custom_id: String = _sanitize_custom_id(str(hero_data.get("id", "")))
	var target_path: String = ""
	if not custom_id.is_empty():
		target_path = get_heroes_dir_path().path_join("%s.json" % custom_id)
	elif not old_path.is_empty():
		target_path = old_path
	else:
		target_path = _generate_unique_json_path(get_heroes_dir_path(), "hero", str(hero_data.get("name", "")))

	var elem_id: String = normalize_element_id(hero_data.get("element", "NONE"), true)

	var rarity: String = normalize_rarity(hero_data.get("rarity", "N"))
	var is_named_hero: bool = bool(hero_data.get("is_named", false))
	var slots: Dictionary = get_skill_slot_rules(rarity, is_named_hero)
	var raw_src: String = str(hero_data.get("named_source", "")).strip_edges().to_upper()
	var named_source: String = "NONE"
	if is_named_hero:
		named_source = raw_src if (raw_src == "STORY" or raw_src == "NON_STORY") else "NON_STORY"

	var raw_sub_save: String = str(hero_data.get("sub_class", hero_data.get("job_class", ""))).strip_edges()
	var raw_group_save: String = str(hero_data.get("class_group", "")).strip_edges()
	var hier_save: Dictionary = normalize_class_hierarchy(raw_group_save, raw_sub_save, str(hero_data.get("role_category", "전위")))

	var raw_fixed_save: Array[String] = []
	for ft in hero_data.get("fixed_temperaments", []):
		var fts: String = str(ft).strip_edges()
		if not fts.is_empty() and not raw_fixed_save.has(fts):
			raw_fixed_save.append(fts)
	var lock_gen_save: bool = bool(hero_data.get("lock_general_temperaments", is_named_hero or not raw_fixed_save.is_empty()))

	var cg_save: String = str(hier_save["class_group"])
	var sub_save: String = str(hier_save["sub_class"])
	var leg_atk_s: int = int(hero_data.get("atk", 15))
	var split_s: Dictionary = split_legacy_atk(leg_atk_s, cg_save, sub_save)
	var ad_save: int = maxi(1, int(hero_data.get("ad", split_s["ad"])))
	var ap_save: int = maxi(1, int(hero_data.get("ap", split_s["ap"])))
	var mp_sdef: Dictionary = get_default_mana_profile(cg_save, sub_save, rarity)
	var max_mana_save: int = maxi(0, int(hero_data.get("max_mana", mp_sdef["max_mana"])))
	var mana_regen_save: int = maxi(0, int(hero_data.get("mana_regen", mp_sdef["mana_regen"])))
	var apt_save: Dictionary = normalize_aptitudes_dict(hero_data.get("aptitudes", {}), cg_save, sub_save, rarity)
	var atk_type_save: String = str(hero_data.get("basic_attack_type", get_default_basic_attack_type(cg_save, sub_save))).strip_edges().to_upper()
	if not (atk_type_save in ["AD", "AP"]):
		atk_type_save = get_default_basic_attack_type(cg_save, sub_save)

	var deploy_cost_save: int = normalize_deploy_cost(hero_data.get("deploy_cost", null), rarity)

	var payload: Dictionary = {
		"id": target_path.get_file().get_basename(),
		"name": str(hero_data.get("name", "")),
		"race": normalize_race_id(hero_data.get("race", "human")),
		"obtain_type": normalize_obtain_types(hero_data.get("obtain_type", null)),
		"deploy_cost": deploy_cost_save,
		"is_named": is_named_hero,
		"named_source": named_source,
		"named_title": str(hero_data.get("named_title", "")).strip_edges(),
		"lore": str(hero_data.get("lore", "")).strip_edges(),
		"signature_equip_id": str(hero_data.get("signature_equip_id", "")).strip_edges(),
		"fixed_temperaments": raw_fixed_save,
		"lock_general_temperaments": lock_gen_save,
		"rarity": rarity,
		"role_category": str(hier_save["role_category"]),
		"class_group": cg_save,
		"sub_class": sub_save,
		"job_class": sub_save,
		"element": elem_id,
		"max_hp": int(hero_data.get("max_hp", 50)),
		"max_mana": max_mana_save,
		"mana_regen": mana_regen_save,
		"ad": ad_save,
		"ap": ap_save,
		"atk": maxi(ad_save, ap_save),
		"basic_attack_type": atk_type_save,
		"aptitudes": apt_save,
		"def": int(hero_data.get("def", 10)),
		"heal_power": int(hero_data.get("heal_power", 0)),
		"speed": int(hero_data.get("speed", 10)),
		"dmg_bonus": float(hero_data.get("dmg_bonus", 0.0)),
		"crit_rate": clampf(float(hero_data.get("crit_rate", 0.15)), 0.15, 1.0),
		"crit_dmg": maxf(1.0, float(hero_data.get("crit_dmg", 1.5))),
		"armor_pen": clampf(float(hero_data.get("armor_pen", 0.0)), 0.0, 1.0),
		"final_dmg_mult": maxf(0.1, float(hero_data.get("final_dmg_mult", 1.0))),
		"offense_rank": str(hero_data.get("offense_rank", "전열")),
		"defense_zone": str(hero_data.get("defense_zone", "성벽밖")),
		"attack_ranges": normalize_attack_ranges(hero_data.get("attack_ranges", null), cg_save, str(hier_save["role_category"])),
		"skill_id": str(hero_data.get("skill_id", "")) if slots["active1"] else "",
		"skill2_id": str(hero_data.get("skill2_id", "")) if slots["active2"] else "",
		"ultimate_id": str(hero_data.get("ultimate_id", "")) if slots["ultimate"] else "",
		"passive_skill_id": str(hero_data.get("passive_skill_id", "")).strip_edges(),
		"skill_description": str(hero_data.get("skill_description", "")),
		"portrait_path": str(hero_data.get("portrait_path", "")).strip_edges(),
		"sprite_path": str(hero_data.get("sprite_path", "")).strip_edges(),
	}

	if _write_json_file(target_path, payload):
		if not old_path.is_empty() and old_path != target_path and FileAccess.file_exists(old_path):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(old_path))
		reload_all_data()
		return target_path
	return ""


func _serialize_event_option(raw_opt: Dictionary) -> Dictionary:
	var out: Dictionary = {
		"text": str(raw_opt.get("text", "")),
		"deltas": _normalize_deltas(raw_opt.get("deltas", {})),
	}
	for str_key in ["recruit_hero_id", "grant_equip_id", "grant_item_id", "story_id", "force_work_directive", "force_tax_policy", "force_ration_policy", "forced_schedule"]:
		var val_s: String = str(raw_opt.get(str_key, "")).strip_edges()
		if not val_s.is_empty():
			out[str_key] = val_s
	for int_key in ["wall_atk_bonus", "population", "ap_delta", "force_policy_days"]:
		var val_i: int = int(raw_opt.get(int_key, 0))
		if val_i != 0:
			out[int_key] = val_i
	return out


## 정책 이벤트 데이터를 지정된 JSON 파일(없으면 새 파일 생성)로 저장합니다.
func save_event(event_data: Dictionary, existing_file_path: String = "") -> String:
	ensure_data_directories()
	var target_path: String = _resolve_writable_entry_path(existing_file_path, SUBDIR_EVENTS)
	if target_path.is_empty():
		target_path = _generate_unique_json_path(get_events_dir_path(), "event", str(event_data.get("title", "")))

	var opt_a: Dictionary = event_data.get("option_a", {})
	var opt_b: Dictionary = event_data.get("option_b", {})
	var opt_c: Dictionary = event_data.get("option_c", {}) if typeof(event_data.get("option_c", {})) == TYPE_DICTIONARY else {}
	var cat: String = str(event_data.get("event_category", "NORMAL")).strip_edges().to_upper()
	if not EVENT_CATEGORIES.has(cat):
		cat = "NORMAL"
	var min_s: int = clampi(int(event_data.get("min_stage", 1)), 1, 6)
	var max_s: int = clampi(int(event_data.get("max_stage", 6)), min_s, 6)

	var ev_id: String = target_path.get_file().get_basename()
	var illus_path: String = str(event_data.get("illustration_path", "")).strip_edges()
	if not event_data.has("illustration_path") and not existing_file_path.is_empty():
		for ex_ev in events:
			if str(ex_ev.get("_file_path", "")) == existing_file_path or str(ex_ev.get("id", "")) == ev_id:
				illus_path = str(ex_ev.get("illustration_path", "")).strip_edges()
				break

	var payload: Dictionary = {
		"id": ev_id,
		"title": str(event_data.get("title", "")),
		"description": str(event_data.get("description", "")),
		"event_category": cat,
		"min_stage": min_s,
		"max_stage": max_s,
		"once": bool(event_data.get("once", false)),
		"story_id": str(event_data.get("story_id", "")).strip_edges(),
		"illustration_path": illus_path,
		"option_a": _serialize_event_option(opt_a),
		"option_b": _serialize_event_option(opt_b),
	}
	if not str(opt_c.get("text", "")).strip_edges().is_empty():
		payload["option_c"] = _serialize_event_option(opt_c)

	if _write_json_file(target_path, payload):
		reload_all_data()
		return target_path
	return ""


func delete_data_file(file_path: String) -> bool:
	if file_path.is_empty():
		return false
	if file_path.begins_with("res://") and not OS.has_feature("editor"):
		push_warning("DataManager: 내장 PCK 폴백 파일은 삭제할 수 없습니다 -> %s" % file_path)
		return false
	if not FileAccess.file_exists(file_path):
		return false
	var err: Error = DirAccess.remove_absolute(file_path)
	if err == OK:
		reload_all_data()
		return true
	return false


func _write_json_file(file_path: String, payload: Dictionary) -> bool:
	var file := FileAccess.open(file_path, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string(JSON.stringify(payload, "\t"))
	return true


func _generate_unique_json_path(folder_path: String, prefix: String, raw_label: String) -> String:
	var slug: String = _sanitize_filename(raw_label)
	if slug.is_empty():
		slug = "%s_%d" % [prefix, Time.get_unix_time_from_system()]
	else:
		slug = "%s_%s" % [prefix, slug]

	var candidate: String = folder_path.path_join(slug + ".json")
	var suffix: int = 2
	while FileAccess.file_exists(candidate):
		candidate = folder_path.path_join("%s_%d.json" % [slug, suffix])
		suffix += 1
	return candidate


func _sanitize_filename(text: String) -> String:
	var out: String = ""
	var cleaned: String = text.strip_edges().to_lower()
	for i in range(cleaned.length()):
		var ch: String = cleaned[i]
		var code: int = ch.unicode_at(0)
		var is_ascii_alnum: bool = (code >= 48 and code <= 57) or (code >= 97 and code <= 122)
		if is_ascii_alnum:
			out += ch
		elif ch == " " or ch == "-" or ch == "_":
			if not out.ends_with("_"):
				out += "_"
	return out.strip_edges().trim_prefix("_").trim_suffix("_")


# ==========================================
# 스킬 데이터 (data/skills.json) 관리
# ==========================================
func load_skills() -> void:
	skills.clear()
	skill_map.clear()

	var data: Dictionary = _load_json_dict_with_fallback(SKILLS_FILE, "skills")
	if data.is_empty():
		return

	var raw_skills: Variant = data.get("skills", [])
	if typeof(raw_skills) != TYPE_ARRAY:
		return

	for raw_item in raw_skills:
		if typeof(raw_item) != TYPE_DICTIONARY:
			continue
		var normalized := _normalize_skill(raw_item)
		skills.append(normalized)
		skill_map[normalized["id"]] = normalized


func _normalize_skill(raw: Dictionary) -> Dictionary:
	var s_id: String = str(raw.get("id", "")).strip_edges()
	if s_id.is_empty():
		s_id = "skill_%d" % Time.get_unix_time_from_system()

	var clean_effects: Array[Dictionary] = []
	var raw_effects: Variant = raw.get("effects", [])
	if typeof(raw_effects) == TYPE_ARRAY:
		for raw_eff in raw_effects:
			if typeof(raw_eff) != TYPE_DICTIONARY:
				continue
			var eff_row: Dictionary = {
				"effect_type": str(raw_eff.get("effect_type", "DAMAGE")),
				"target_scope": str(raw_eff.get("target_scope", "SINGLE_FRONT")),
				"multiplier": float(raw_eff.get("multiplier", 1.0)),
				"duration": int(raw_eff.get("duration", 0)),
				"skill_bonus_crit_rate": clampf(float(raw_eff.get("skill_bonus_crit_rate", 0.0)), 0.0, 1.0),
				"skill_bonus_armor_pen": clampf(float(raw_eff.get("skill_bonus_armor_pen", 0.0)), 0.0, 1.0),
			}
			var raw_cells: Variant = raw_eff.get("custom_target_cells", [])
			var norm_cells: Array = normalize_custom_target_cells(raw_cells)
			if not norm_cells.is_empty():
				eff_row["custom_target_cells"] = norm_cells
			clean_effects.append(eff_row)

	var dmg_type: String = infer_skill_damage_type(raw)
	var m_cost: int = infer_skill_mana_cost(raw)
	var req_apt: Dictionary = normalize_required_aptitudes(raw.get("required_aptitudes", {}))
	var is_pas: bool = bool(raw.get("is_passive", false))
	var sk_elem: String = normalize_element_id(raw.get("element", "NONE"), true)
	return {
		"id": s_id,
		"name": str(raw.get("name", "이름 없는 스킬")),
		"description": str(raw.get("description", "")),
		"cooldown": maxi(0, int(raw.get("cooldown", 1))),
		"damage_type": dmg_type,
		"element": sk_elem,
		"mana_cost": m_cost,
		"is_passive": is_pas,
		"required_aptitudes": req_apt,
		"effects": clean_effects,
	}


func get_skill(skill_id: String) -> Dictionary:
	return skill_map.get(skill_id, {})


func save_skill(skill_data: Dictionary, existing_skill_id: String = "") -> String:
	ensure_data_directories()
	var target_id: String = existing_skill_id.strip_edges()
	if target_id.is_empty():
		var slug: String = _sanitize_filename(str(skill_data.get("name", "")))
		target_id = "skill_" + slug if not slug.is_empty() else "skill_%d" % Time.get_unix_time_from_system()
		var suffix: int = 2
		var base_id: String = target_id
		while skill_map.has(target_id):
			target_id = "%s_%d" % [base_id, suffix]
			suffix += 1

	var prev_sk: Dictionary = skill_map.get(target_id, {})
	var is_pas_save: bool = bool(skill_data.get("is_passive", prev_sk.get("is_passive", false)))
	var clean_skill: Dictionary = _normalize_skill({
		"id": target_id,
		"name": skill_data.get("name", ""),
		"description": skill_data.get("description", ""),
		"cooldown": skill_data.get("cooldown", 1),
		"damage_type": skill_data.get("damage_type", "AD"),
		"element": skill_data.get("element", prev_sk.get("element", "NONE")),
		"mana_cost": skill_data.get("mana_cost", 20),
		"is_passive": is_pas_save,
		"required_aptitudes": skill_data.get("required_aptitudes", {}),
		"effects": skill_data.get("effects", []),
	})

	var replaced: bool = false
	for i in range(skills.size()):
		if str(skills[i].get("id", "")) == target_id:
			skills[i] = clean_skill
			replaced = true
			break
	if not replaced:
		skills.append(clean_skill)

	if _write_skills_file():
		reload_all_data()
		return target_id
	return ""


func delete_skill(skill_id: String) -> bool:
	var idx_to_remove: int = -1
	for i in range(skills.size()):
		if str(skills[i].get("id", "")) == skill_id:
			idx_to_remove = i
			break
	if idx_to_remove == -1:
		return false
	skills.remove_at(idx_to_remove)
	if _write_skills_file():
		reload_all_data()
		return true
	return false


func _write_skills_file() -> bool:
	var serialized_skills: Array = []
	for s in skills:
		var row: Dictionary = {
			"id": str(s.get("id", "")),
			"name": str(s.get("name", "")),
			"description": str(s.get("description", "")),
			"cooldown": int(s.get("cooldown", 0)),
			"damage_type": str(s.get("damage_type", "AD")),
			"element": normalize_element_id(s.get("element", "NONE"), true),
			"mana_cost": int(s.get("mana_cost", 0)),
			"is_passive": bool(s.get("is_passive", false)),
			"required_aptitudes": s.get("required_aptitudes", {}),
			"effects": s.get("effects", []),
		}
		serialized_skills.append(row)
	var payload: Dictionary = {
		"version": 1,
		"skills": serialized_skills,
	}
	return _write_json_file(get_skills_file_path(), payload)


# ==========================================
# 모듈형 장비 데이터 (data/equipments.json) 관리
# ==========================================
func get_slot_label(slot_type: String) -> String:
	return SLOT_LABELS.get(slot_type.strip_edges().to_upper(), slot_type)


func load_equipments() -> void:
	equipments.clear()
	equipment_map.clear()

	var data: Dictionary = _load_json_dict_with_fallback(EQUIPMENTS_FILE, "equipments")
	if data.is_empty():
		return

	var raw_list: Variant = data.get("equipments", [])
	if typeof(raw_list) != TYPE_ARRAY:
		return

	for raw_item in raw_list:
		if typeof(raw_item) != TYPE_DICTIONARY:
			continue
		var normalized := _normalize_equipment(raw_item)
		equipments.append(normalized)
		equipment_map[normalized["id"]] = normalized


func _normalize_equipment(raw: Dictionary) -> Dictionary:
	var e_id: String = str(raw.get("id", "")).strip_edges()
	if e_id.is_empty():
		e_id = "eq_%d" % Time.get_unix_time_from_system()

	var slot_type: String = str(raw.get("slot_type", "WEAPON")).strip_edges().to_upper()
	if not SLOT_TYPES.has(slot_type):
		slot_type = "WEAPON"

	var clean_classes: Array[String] = []
	var raw_classes: Variant = raw.get("allowed_classes", ["ALL"])
	if typeof(raw_classes) == TYPE_ARRAY:
		for c in raw_classes:
			var cls_str: String = str(c).strip_edges()
			if not cls_str.is_empty():
				clean_classes.append(cls_str)
	if clean_classes.is_empty():
		clean_classes.append("ALL")

	var raw_stats: Variant = raw.get("stat_bonuses", {})
	var clean_stats: Dictionary = {}
	for key in EQUIP_STAT_KEYS:
		clean_stats[key] = 0.0
	if typeof(raw_stats) == TYPE_DICTIONARY:
		var s_dict: Dictionary = raw_stats
		for key in EQUIP_STAT_KEYS:
			if s_dict.has(key):
				clean_stats[key] = float(s_dict[key])
		# 레거시 단일 "atk" 필드 마이그레이션
		if s_dict.has("atk") and absf(float(clean_stats["ad"])) < 0.01 and absf(float(clean_stats["ap"])) < 0.01:
			var leg_eq_atk: float = float(s_dict["atk"])
			var is_mag_gear: bool = false
			for ac in clean_classes:
				var acu: String = ac.to_upper()
				if acu in ["MAGE", "HEALER", "PRIEST", "마법사", "힐러", "술사", "의료"]:
					is_mag_gear = true
					break
			var is_phys_gear: bool = false
			for ac in clean_classes:
				var acu: String = ac.to_upper()
				if acu in ["WARRIOR", "KNIGHT", "TANK", "ARCHER", "근접딜러", "원거리딜러", "탱커", "특수", "근위", "중장", "저격"]:
					is_phys_gear = true
					break
			if is_mag_gear and not is_phys_gear:
				clean_stats["ap"] = leg_eq_atk
			elif is_mag_gear and is_phys_gear:
				clean_stats["ad"] = leg_eq_atk
				clean_stats["ap"] = float(roundi(leg_eq_atk * 0.7))
			else:
				clean_stats["ad"] = leg_eq_atk

	var exclusive_id: String = str(raw.get("exclusive_hero_id", "")).strip_edges()
	var is_named_eq: bool = bool(raw.get("is_named", not exclusive_id.is_empty()))
	var default_craftable: bool = not is_named_eq
	var craftable_flag: bool = bool(raw.get("craftable_in_blacksmith", default_craftable))
	var eq_elem: String = normalize_element_id(raw.get("element", "NONE"), true)

	return {
		"id": e_id,
		"name": str(raw.get("name", "이름 없는 장비")),
		"description": str(raw.get("description", "")),
		"rarity": normalize_rarity(raw.get("rarity", "N")),
		"slot_type": slot_type,
		"element": eq_elem,
		"is_named": is_named_eq,
		"craftable_in_blacksmith": craftable_flag,
		"named_title": str(raw.get("named_title", "")).strip_edges(),
		"allowed_classes": clean_classes,
		"exclusive_hero_id": exclusive_id,
		"stat_bonuses": clean_stats,
		"passive_skill_id": str(raw.get("passive_skill_id", "")).strip_edges(),
		"resonance_skill_id": str(raw.get("resonance_skill_id", "")).strip_edges(),
		"icon_path": str(raw.get("icon_path", "")).strip_edges(),
	}


const SUB_CLASS_ARCHETYPE_SLUGS: Dictionary = {
	"방패수호자": "shield_guardian",
	"성기사": "paladin",
	"심연의 파수꾼": "abyss_warden",
	"중갑돌격병": "heavy_charger",
	"검투사": "gladiator",
	"광전사": "berserker",
	"마검사": "spellblade",
	"피의 기사": "blood_knight",
	"용기사": "dragon_knight",
	"무투가": "brawler",
	"공병대장": "sapper_captain",
	"야수조련사": "beastmaster",
	"척후병": "scout",
	"그림자 암살자": "shadow_assassin",
	"창술사": "lancer",
	"의적": "phantom_rogue",
	"쌍검무희": "twin_dancer",
	"음유시인": "bard",
	"연금술사": "alchemist",
	"사냥꾼": "hunter",
	"주술사": "hexer",
	"풍수사": "geomancer",
	"기계공학자": "machinist",
	"장궁병": "longbowman",
	"석궁병": "crossbowman",
	"포격수": "artillerist",
	"원소술사": "elementalist",
	"빙결술사": "frost_mage",
	"시간술사": "chronomancer",
	"소환사": "summoner",
	"강령술사": "necromancer",
	"천문학자": "astronomer",
	"대사제": "high_priest",
	"전투사제": "battle_priest",
	"약초학자": "herbalist",
	"점성술사": "astrologer",
}

const ARCHETYPE_GROUP_BASE_STATS: Dictionary = {
	"중장": {"hp": 78, "ad": 12, "ap": 5, "def": 23, "heal": 0, "spd": 8, "cr": 0.05, "cd": 1.5, "apen": 0.0, "elem": "EARTH", "rank": "전열", "zone": "성벽밖"},
	"근위": {"hp": 62, "ad": 20, "ap": 7, "def": 12, "heal": 0, "spd": 10, "cr": 0.12, "cd": 1.6, "apen": 0.08, "elem": "FIRE", "rank": "전열", "zone": "성벽밖"},
	"선봉": {"hp": 58, "ad": 18, "ap": 6, "def": 11, "heal": 0, "spd": 13, "cr": 0.14, "cd": 1.55, "apen": 0.05, "elem": "FIRE", "rank": "전열", "zone": "성벽밖"},
	"특수": {"hp": 48, "ad": 19, "ap": 8, "def": 8, "heal": 0, "spd": 13, "cr": 0.18, "cd": 1.6, "apen": 0.10, "elem": "DARK", "rank": "중열", "zone": "성벽위"},
	"보조": {"hp": 48, "ad": 9, "ap": 17, "def": 9, "heal": 8, "spd": 11, "cr": 0.08, "cd": 1.5, "apen": 0.0, "elem": "LIGHT", "rank": "중열", "zone": "성벽위"},
	"저격": {"hp": 38, "ad": 23, "ap": 6, "def": 6, "heal": 0, "spd": 12, "cr": 0.18, "cd": 1.75, "apen": 0.08, "elem": "LIGHTNING", "rank": "후열", "zone": "성벽위"},
	"술사": {"hp": 40, "ad": 6, "ap": 24, "def": 6, "heal": 0, "spd": 10, "cr": 0.12, "cd": 1.6, "apen": 0.10, "elem": "ICE", "rank": "후열", "zone": "성벽위"},
	"의료": {"hp": 44, "ad": 8, "ap": 16, "def": 8, "heal": 22, "spd": 9, "cr": 0.05, "cd": 1.5, "apen": 0.0, "elem": "LIGHT", "rank": "후열", "zone": "성벽위"},
}


func _get_sub_class_archetype_slug(sub_name: String) -> String:
	var clean: String = sub_name.strip_edges()
	if SUB_CLASS_ARCHETYPE_SLUGS.has(clean):
		return str(SUB_CLASS_ARCHETYPE_SLUGS[clean])
	var ascii_slug: String = _sanitize_filename(clean)
	if not ascii_slug.is_empty():
		return ascii_slug
	return "cls_%d" % absi(clean.hash())


func _pick_default_archetype_skill_id(class_group: String, role_category: String) -> String:
	var fallback_id: String = ""
	for sk in skills:
		var sid: String = str(sk.get("id", "")).strip_edges()
		if sid.is_empty() or bool(sk.get("is_passive", false)) or bool(sk.get("is_ultimate", false)):
			continue
		if sid.begins_with("skill_enemy_") or sid.begins_with("skill_boss_") or sid.begins_with("skill_tower_") or sid.begins_with("skill_eq_"):
			continue
		var allowed_g: Array = sk.get("allowed_class_groups", [])
		if not allowed_g.is_empty() and allowed_g.has(class_group):
			return sid
		var allowed_c: Array = sk.get("allowed_categories", [])
		if fallback_id.is_empty() and not allowed_c.is_empty() and allowed_c.has(role_category):
			fallback_id = sid
	return fallback_id


## data/classes.json의 모든 일반 세부 직종(36종)이 N·R 가챠 및 로그라이크 원정 덱 편성에 누락 없이 등장하도록
## 기존 JSON에 없는 (등급, 세부 직종) 원형 템플릿을 자동 보완 등록합니다.
func _ensure_class_archetype_heroes() -> void:
	if classes.is_empty():
		return
	var existing_pairs: Dictionary = {}
	var existing_ids: Dictionary = {}
	for h in heroes:
		var hid: String = str(h.get("id", "")).strip_edges()
		if not hid.is_empty():
			existing_ids[hid] = true
		if not is_general_archetype_hero(h):
			continue
		var hr: String = normalize_rarity(h.get("rarity", "N"))
		var hsub: String = str(h.get("sub_class", h.get("job_class", ""))).strip_edges()
		if not hsub.is_empty():
			existing_pairs["%s:%s" % [hr, hsub]] = hid

	for cls_idx in range(classes.size()):
		var cls_info: Dictionary = classes[cls_idx]
		var sub_name: String = str(cls_info.get("name", cls_info.get("id", ""))).strip_edges()
		if sub_name.is_empty():
			continue
		var cg: String = str(cls_info.get("class_group", "중장")).strip_edges()
		var r_cat: String = str(cls_info.get("role_category", CLASS_GROUP_TO_CATEGORY.get(cg, "전위"))).strip_edges()
		var base_prof: Dictionary = ARCHETYPE_GROUP_BASE_STATS.get(cg, ARCHETYPE_GROUP_BASE_STATS["근위"])
		var slug: String = _get_sub_class_archetype_slug(sub_name)
		var def_skill_id: String = _pick_default_archetype_skill_id(cg, r_cat)
		var target_rarity: String = str(cls_info.get("base_rarity", "R")).strip_edges().to_upper()
		if not (target_rarity in ["N", "R"]):
			target_rarity = "R"

		for rarity in [target_rarity]:
			var pair_key: String = "%s:%s" % [rarity, sub_name]
			if existing_pairs.has(pair_key):
				continue
			var arch_id: String = "arch_%s_%s" % [rarity.to_lower(), slug]
			if existing_ids.has(arch_id):
				continue

			var r_scale: float = 0.78 if rarity == "N" else 1.00
			var hp_v: int = maxi(28, roundi(float(base_prof["hp"]) * r_scale))
			var ad_v: int = maxi(5, roundi(float(base_prof["ad"]) * r_scale))
			var ap_v: int = maxi(5, roundi(float(base_prof["ap"]) * r_scale))
			var def_v: int = maxi(4, roundi(float(base_prof["def"]) * r_scale))
			var heal_v: int = roundi(float(base_prof["heal"]) * r_scale)
			var spd_v: int = maxi(6, int(base_prof["spd"]) - (1 if rarity == "N" else 0))

			# 세부 직종 개성에 따른 미세 보정
			if sub_name in ["성기사", "전투사제"]:
				heal_v = maxi(heal_v, roundi(14.0 * r_scale))
				ap_v = maxi(ap_v, roundi(12.0 * r_scale))
			elif sub_name in ["마검사"]:
				ap_v = maxi(ap_v, roundi(16.0 * r_scale))
			elif sub_name in ["광전사", "피의 기사", "용기사"]:
				ad_v = roundi(float(ad_v) * 1.08)
			elif sub_name in ["그림자 암살자", "쌍검무희"]:
				spd_v += 1
			elif sub_name in ["포격수"]:
				ap_v = maxi(ap_v, roundi(12.0 * r_scale))

			var elem_v: String = normalize_element_id(cls_info.get("fixed_element", "NONE"), true)

			var raw_arch: Dictionary = {
				"id": arch_id,
				"name": sub_name,
				"race": "human",
				"obtain_type": ["GACHA", "TAVERN_COMMON"],
				"deploy_cost": get_default_deploy_cost(rarity),
				"is_named": false,
				"named_source": "NONE",
				"rarity": rarity,
				"role_category": r_cat,
				"class_group": cg,
				"sub_class": sub_name,
				"job_class": sub_name,
				"element": elem_v,
				"max_hp": hp_v,
				"max_mana": roundi(float(cls_info.get("base_max_mana", 80)) * (0.90 if rarity == "N" else 1.0)),
				"mana_regen": maxi(6, roundi(float(cls_info.get("base_mana_regen", 11)) * (0.90 if rarity == "N" else 1.0))),
				"ad": ad_v,
				"ap": ap_v,
				"atk": maxi(ad_v, ap_v),
				"basic_attack_type": get_default_basic_attack_type(cg, sub_name),
				"aptitudes": cls_info.get("aptitudes", {}),
				"def": def_v,
				"heal_power": heal_v,
				"speed": spd_v,
				"dmg_bonus": 0.0,
				"crit_rate": maxf(0.15, float(base_prof["cr"]) * (0.80 if rarity == "N" else 1.0)),
				"crit_dmg": float(base_prof["cd"]),
				"armor_pen": float(base_prof["apen"]) * (0.60 if rarity == "N" else 1.0),
				"final_dmg_mult": 1.0,
				"offense_rank": str(base_prof["rank"]),
				"defense_zone": str(base_prof["zone"]),
				"skill_id": def_skill_id,
				"skill_description": str(cls_info.get("description", "%s 세부 직종 일반 병종 원형입니다." % sub_name)),
			}
			var norm_arch: Dictionary = _normalize_hero(raw_arch, "")
			norm_arch["id"] = arch_id
			norm_arch["is_generated_archetype"] = true
			heroes.append(norm_arch)
			existing_pairs[pair_key] = arch_id
			existing_ids[arch_id] = true


func get_class_hero_id(sub_class_id: String) -> String:
	var clean: String = sub_class_id.strip_edges()
	if clean.begins_with(CLASS_HERO_ID_PREFIX):
		return clean
	return CLASS_HERO_ID_PREFIX + clean


func build_class_archetype_template(sub_class_or_id: String) -> Dictionary:
	var key: String = sub_class_or_id.strip_edges()
	if key.begins_with(CLASS_HERO_ID_PREFIX):
		key = key.trim_prefix(CLASS_HERO_ID_PREFIX)
	if LEGACY_GENERIC_HERO_TO_CLASS.has(key):
		key = str(LEGACY_GENERIC_HERO_TO_CLASS[key])
	var cls_info: Dictionary = get_sub_class_info(key)
	if cls_info.is_empty():
		return {}
	var cid: String = str(cls_info.get("id", key)).strip_edges()
	var cg: String = str(cls_info.get("class_group", "근위")).strip_edges()
	var rcat: String = str(cls_info.get("role_category", CLASS_GROUP_TO_CATEGORY.get(cg, "전위"))).strip_edges()
	var br: String = str(cls_info.get("base_rarity", "N")).strip_edges().to_upper()
	if not (br in ["N", "R"]):
		br = "N"
	var atk_type: String = str(cls_info.get("basic_attack_type", get_default_basic_attack_type(cg, cid))).strip_edges().to_upper()
	if not (atk_type in ["AD", "AP"]):
		atk_type = get_default_basic_attack_type(cg, cid)
	var b_hp: int = maxi(10, int(cls_info.get("base_max_hp", 48 if br == "N" else 62)))
	var b_ad: int = maxi(1, int(cls_info.get("base_ad", 14 if br == "N" else 19)))
	var b_ap: int = maxi(1, int(cls_info.get("base_ap", 10 if br == "N" else 14)))
	var b_def: int = maxi(1, int(cls_info.get("base_def", 8 if br == "N" else 12)))
	var b_heal: int = maxi(0, int(cls_info.get("base_heal_power", 0)))
	var b_spd: int = clampi(int(cls_info.get("base_speed", 10)), 4, 20)
	var off_rank: String = "전열" if rcat == "전위" else ("중열" if rcat == "중위" else "후열")
	var def_zone: String = "성벽밖" if rcat == "전위" else "성벽위"
	var def_s1: String = str(cls_info.get("default_skill_id", "")).strip_edges()
	var def_pas: String = str(cls_info.get("default_passive_id", "")).strip_edges() if br == "R" else ""
	var fixed_elem: String = normalize_element_id(cls_info.get("fixed_element", "NONE"), true)
	return {
		"id": get_class_hero_id(cid),
		"name": str(cls_info.get("name", cid)),
		"rarity": br,
		"origin_rarity": br,
		"is_named": false,
		"named_title": "",
		"named_source": "NON_STORY",
		"obtain_type": ["TAVERN_COMMON", "GACHA"],
		"deploy_cost": get_default_deploy_cost(br),
		"role_category": rcat,
		"class_group": cg,
		"sub_class": cid,
		"job_class": cid,
		"element": fixed_elem,
		"race": "human",
		"basic_attack_type": atk_type,
		"max_hp": b_hp,
		"ad": b_ad,
		"ap": b_ap,
		"atk": maxi(b_ad, b_ap),
		"def": b_def,
		"heal_power": b_heal,
		"speed": b_spd,
		"crit_rate": 0.15,
		"max_mana": int(cls_info.get("base_max_mana", 80)),
		"mana_regen": int(cls_info.get("base_mana_regen", 12)),
		"offense_rank": off_rank,
		"defense_zone": def_zone,
		"attack_ranges": normalize_attack_ranges(cls_info.get("attack_ranges", null), cg, rcat),
		"skill_id": def_s1,
		"skill2_id": "",
		"passive_skill_id": def_pas,
		"ultimate_id": "",
		"aptitudes": (cls_info.get("aptitudes", {}) as Dictionary).duplicate(true),
		"fixed_temperaments": (cls_info.get("fixed_temperaments", []) as Array).duplicate(),
		"lock_general_temperaments": bool(cls_info.get("lock_general_temperaments", false)),
		"portrait_path": str(cls_info.get("portrait_path", "")),
		"lore": str(cls_info.get("description", "")),
	}


func get_all_class_hero_templates(rarity_filter: String = "") -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var rf: String = rarity_filter.strip_edges().to_upper()
	for c in classes:
		var br: String = str(c.get("base_rarity", "N")).strip_edges().to_upper()
		if not rf.is_empty() and br != rf:
			continue
		var tpl: Dictionary = build_class_archetype_template(str(c.get("id", "")))
		if not tpl.is_empty():
			out.append(tpl)
	return out


func get_all_hero_and_class_templates() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var seen: Dictionary = {}
	for c_tpl in get_all_class_hero_templates():
		var cid: String = str(c_tpl.get("id", ""))
		if not cid.is_empty() and not seen.has(cid):
			seen[cid] = true
			out.append(c_tpl)
	for h in heroes:
		var hid: String = str(h.get("id", ""))
		if not hid.is_empty() and hid != "hero_test123" and not seen.has(hid):
			seen[hid] = true
			out.append(h)
	return out


func resolve_legacy_archetype_to_class(hero_id: String) -> String:
	var key: String = hero_id.strip_edges()
	if key.is_empty():
		return ""
	if key.begins_with(CLASS_HERO_ID_PREFIX):
		return key.trim_prefix(CLASS_HERO_ID_PREFIX)
	if LEGACY_GENERIC_HERO_TO_CLASS.has(key):
		return str(LEGACY_GENERIC_HERO_TO_CLASS[key])
	if key.begins_with("hero_arch_"):
		var slug: String = key.trim_prefix("hero_arch_n_").trim_prefix("hero_arch_r_")
		for sub_name in SUB_CLASS_ARCHETYPE_SLUGS:
			if str(SUB_CLASS_ARCHETYPE_SLUGS[sub_name]) == slug:
				return str(sub_name)
	return ""


func get_hero_template(hero_id: String) -> Dictionary:
	var clean_id: String = hero_id.strip_edges()
	if clean_id.is_empty():
		return {}
	for h in heroes:
		if str(h.get("id", "")) == clean_id:
			return h
	var mapped_cls: String = resolve_legacy_archetype_to_class(clean_id)
	if not mapped_cls.is_empty():
		return build_class_archetype_template(mapped_cls)
	if class_map.has(clean_id):
		return build_class_archetype_template(clean_id)
	return {}


## N/R 병종 원형(archetype_id)으로부터 절차적 랜덤 용병 개체 템플릿을 생성합니다.
## - 무작위 이름/수식어 + 종족(races.json 가중치) + 기질(N: 0~1, R: 1~2) + 초기 스킬 + 스탯 편차(-8% ~ +12%)
func generate_random_mercenary(archetype_id: String, exclude_names: Array[String] = []) -> Dictionary:
	var base_tpl: Dictionary = get_hero_template(archetype_id.strip_edges())
	if base_tpl.is_empty():
		return {}

	var rarity: String = normalize_rarity(base_tpl.get("rarity", "N"))
	if not is_general_archetype_hero(base_tpl):
		return base_tpl.duplicate(true)

	var out: Dictionary = base_tpl.duplicate(true)
	var hier: Dictionary = normalize_class_hierarchy(
		str(out.get("class_group", "")),
		str(out.get("sub_class", out.get("job_class", ""))),
		str(out.get("role_category", ""))
	)
	var role_category: String = str(hier["role_category"])
	var class_group: String = str(hier["class_group"])
	var sub_class: String = str(hier["sub_class"])
	out["role_category"] = role_category
	out["class_group"] = class_group
	out["sub_class"] = sub_class
	out["job_class"] = sub_class
	out["origin_rarity"] = rarity
	out["deploy_cost"] = normalize_deploy_cost(out.get("deploy_cost", null), rarity)
	out["is_procedural_mercenary"] = true
	out["archetype_id"] = str(base_tpl.get("id", archetype_id))
	out["archetype_name"] = str(base_tpl.get("name", sub_class))

	# 1) 무작위 이름 + 수식어 생성
	var given: String = GlobalData.roll_non_named_hero_name(exclude_names) if GlobalData != null else "용병"
	var full_name: String = given
	if rarity == "N":
		if randf() < 0.60 and not MERCENARY_N_PREFIXES.is_empty():
			var pfx_n: String = MERCENARY_N_PREFIXES[randi() % MERCENARY_N_PREFIXES.size()]
			full_name = "%s %s" % [pfx_n, given]
	else:
		var r_pfxs: Array = MERCENARY_R_PREFIXES_BY_GROUP.get(class_group, MERCENARY_N_PREFIXES)
		if not r_pfxs.is_empty():
			var pfx_r: String = str(r_pfxs[randi() % r_pfxs.size()])
			full_name = "%s %s" % [pfx_r, given]
	out["given_name"] = full_name
	out["name"] = full_name

	# 2) 종족 (races.json class_group_weights 기반 가중치 추첨) & 속성 확정
	out["race"] = roll_random_race_for_class_group(class_group, str(base_tpl.get("race", "human")))
	var cls_fixed_elem: String = get_sub_class_fixed_element(sub_class)
	if not cls_fixed_elem.is_empty() and cls_fixed_elem != "NONE":
		out["element"] = cls_fixed_elem
	else:
		out["element"] = normalize_element_id(base_tpl.get("element", "NONE"), true)

	# 3) 선천(INNATE) 기질 추첨 (N: 0~1개 / R: 1~2개, 병과 필터 미적용·상호배타 적용·선천 결함 포함)
	var rolled_temps: Array[String] = []
	var temp_count: int = (1 if randf() < 0.60 else 0) if rarity == "N" else (2 if randf() < 0.45 else 1)
	var pos_chance: float = 0.06 if rarity == "N" else 0.12
	var neg_innate_chance: float = 0.09 if rarity == "N" else 0.11
	if GlobalData != null:
		for _i in range(temp_count):
			var roll_c: float = randf()
			var cat_pick: String = "MIXED"
			if roll_c < pos_chance:
				cat_pick = "POSITIVE"
			elif roll_c < pos_chance + neg_innate_chance:
				cat_pick = "NEGATIVE"
			var tid: String = GlobalData.roll_random_temperament_id(cat_pick, rolled_temps, "INNATE")
			if tid.is_empty() and cat_pick != "MIXED":
				tid = GlobalData.roll_random_temperament_id("MIXED", rolled_temps, "INNATE")
			if not tid.is_empty() and not rolled_temps.has(tid):
				rolled_temps.append(tid)
	out["temperaments"] = rolled_temps
	out["acquired_temperaments"] = []
	out["lock_general_temperaments"] = false
	out["fixed_temperaments"] = []

	# 4) 초기 스킬 (N: 액티브1만 / R: 액티브1 + 패시브)
	var slots: Dictionary = get_skill_slot_rules(rarity, false)
	if bool(slots.get("active1", true)):
		var base_s1: String = str(base_tpl.get("skill_id", "")).strip_edges()
		var keep_base: bool = (not base_s1.is_empty() and randf() < (0.65 if rarity == "R" else 0.50))
		if keep_base:
			out["skill_id"] = base_s1
		elif GlobalData != null:
			var rolled_s1: String = GlobalData.roll_random_active1_skill(class_group, role_category)
			out["skill_id"] = rolled_s1 if not rolled_s1.is_empty() else base_s1
		out["skill1_locked"] = true
	else:
		out["skill_id"] = ""
	if bool(slots.get("passive", false)):
		var base_pas: String = str(base_tpl.get("passive_skill_id", "")).strip_edges()
		out["passive_skill_id"] = base_pas if not base_pas.is_empty() else _get_default_passive_for_class_group(class_group)
	else:
		out["passive_skill_id"] = ""
	out["skill2_id"] = ""
	out["ultimate_id"] = ""

	# 5) 개체 스탯 편차 (-8% ~ +12%, 병과에 무의미한 비주력 공격/치유 스탯 제외)
	var stat_mults: Array[float] = []
	var roll_stat := func(base_v: int, min_v: int) -> int:
		var m: float = randf_range(0.92, 1.12)
		stat_mults.append(m)
		return maxi(min_v, roundi(float(base_v) * m))

	var atk_type_u: String = str(out.get("basic_attack_type", get_default_basic_attack_type(class_group, sub_class))).strip_edges().to_upper()
	var is_hybrid_cls: bool = HYBRID_SUB_CLASSES.has(sub_class)
	var base_ad: int = int(base_tpl.get("ad", 12))
	var base_ap: int = int(base_tpl.get("ap", 8))

	out["max_hp"] = roll_stat.call(int(base_tpl.get("max_hp", 50)), 10)
	if is_hybrid_cls:
		out["ad"] = roll_stat.call(base_ad, 1)
		out["ap"] = roll_stat.call(base_ap, 1)
	elif atk_type_u == "AP":
		out["ad"] = maxi(1, base_ad)
		out["ap"] = roll_stat.call(base_ap, 1)
	else:
		out["ad"] = roll_stat.call(base_ad, 1)
		out["ap"] = maxi(1, base_ap)
	out["atk"] = maxi(int(out["ad"]), int(out["ap"]))
	out["def"] = roll_stat.call(int(base_tpl.get("def", 8)), 1)
	out["max_mana"] = roll_stat.call(int(base_tpl.get("max_mana", 80)), 20)
	var base_heal: int = int(base_tpl.get("heal_power", 0))
	if base_heal > 0:
		out["heal_power"] = roll_stat.call(base_heal, 1)
	var base_spd: int = int(base_tpl.get("speed", 10))
	out["speed"] = clampi(base_spd + randi_range(-1, 1), 4, 20)

	# 적성치 소폭 개체 편차 (-4 ~ +7)
	var apt_map: Dictionary = normalize_aptitudes_dict(base_tpl.get("aptitudes", {}), class_group, sub_class, rarity)
	for ak in APTITUDE_KEYS:
		apt_map[ak] = clampi(int(apt_map.get(ak, 25)) + randi_range(-4, 7), 0, 100)
	out["aptitudes"] = apt_map

	var mult_sum: float = 0.0
	for m in stat_mults:
		mult_sum += m
	var avg_mult: float = mult_sum / float(maxi(1, stat_mults.size()))
	out["stat_variance_pct"] = roundi((avg_mult - 1.0) * 100.0)
	return out


func get_equipment(equip_id: String) -> Dictionary:
	return equipment_map.get(equip_id, {})


func save_equipment(equip_data: Dictionary, existing_equip_id: String = "") -> String:
	ensure_data_directories()
	var target_id: String = existing_equip_id.strip_edges()
	if target_id.is_empty():
		var slug: String = _sanitize_filename(str(equip_data.get("name", "")))
		target_id = "eq_" + slug if not slug.is_empty() else "eq_%d" % Time.get_unix_time_from_system()
		var suffix: int = 2
		var base_id: String = target_id
		while equipment_map.has(target_id):
			target_id = "%s_%d" % [base_id, suffix]
			suffix += 1

	var prev_eq: Dictionary = equipment_map.get(target_id, {})
	var eq_icon_path: String = str(equip_data.get("icon_path", prev_eq.get("icon_path", ""))).strip_edges()
	var clean_eq: Dictionary = _normalize_equipment({
		"id": target_id,
		"name": equip_data.get("name", ""),
		"description": equip_data.get("description", ""),
		"rarity": equip_data.get("rarity", "N"),
		"slot_type": equip_data.get("slot_type", "WEAPON"),
		"element": equip_data.get("element", prev_eq.get("element", "NONE")),
		"is_named": bool(equip_data.get("is_named", false)),
		"craftable_in_blacksmith": bool(equip_data.get("craftable_in_blacksmith", not bool(equip_data.get("is_named", false)))),
		"named_title": equip_data.get("named_title", ""),
		"allowed_classes": equip_data.get("allowed_classes", ["ALL"]),
		"exclusive_hero_id": equip_data.get("exclusive_hero_id", ""),
		"stat_bonuses": equip_data.get("stat_bonuses", {}),
		"passive_skill_id": equip_data.get("passive_skill_id", ""),
		"resonance_skill_id": equip_data.get("resonance_skill_id", ""),
		"icon_path": eq_icon_path,
	})

	var replaced: bool = false
	for i in range(equipments.size()):
		if str(equipments[i].get("id", "")) == target_id:
			equipments[i] = clean_eq
			replaced = true
			break
	if not replaced:
		equipments.append(clean_eq)

	if _write_equipments_file():
		reload_all_data()
		return target_id
	return ""


func delete_equipment(equip_id: String) -> bool:
	var idx_to_remove: int = -1
	for i in range(equipments.size()):
		if str(equipments[i].get("id", "")) == equip_id:
			idx_to_remove = i
			break
	if idx_to_remove == -1:
		return false
	equipments.remove_at(idx_to_remove)
	if _write_equipments_file():
		reload_all_data()
		return true
	return false


func _write_equipments_file() -> bool:
	var serialized: Array = []
	for eq in equipments:
		var row: Dictionary = {
			"id": str(eq.get("id", "")),
			"name": str(eq.get("name", "")),
			"description": str(eq.get("description", "")),
			"rarity": str(eq.get("rarity", "N")),
			"slot_type": str(eq.get("slot_type", "WEAPON")),
			"element": normalize_element_id(eq.get("element", "NONE"), true),
			"is_named": bool(eq.get("is_named", false)),
			"craftable_in_blacksmith": bool(eq.get("craftable_in_blacksmith", not bool(eq.get("is_named", false)))),
			"named_title": str(eq.get("named_title", "")),
			"allowed_classes": eq.get("allowed_classes", ["ALL"]),
			"exclusive_hero_id": str(eq.get("exclusive_hero_id", "")),
			"stat_bonuses": eq.get("stat_bonuses", {}),
			"passive_skill_id": str(eq.get("passive_skill_id", "")),
			"resonance_skill_id": str(eq.get("resonance_skill_id", "")),
		}
		var icp: String = str(eq.get("icon_path", "")).strip_edges()
		if not icp.is_empty():
			row["icon_path"] = icp
		serialized.append(row)
	var payload: Dictionary = {
		"version": 1,
		"equipments": serialized,
	}
	return _write_json_file(get_equipments_file_path(), payload)


# ==========================================
# 직군별 피로도 규칙 (data/classes.json)
# ==========================================
func load_classes() -> void:
	classes.clear()
	class_map.clear()
	class_groups.clear()
	class_group_map.clear()
	promotion_min_levels = DEFAULT_PROMOTION_MIN_LEVELS.duplicate()
	promotion_requirements = DEFAULT_PROMOTION_REQUIREMENTS.duplicate(true)

	# 기본 8대 병과 로드
	for cg_id in CLASS_GROUPS:
		var def_g: Dictionary = (DEFAULT_CLASS_GROUP_TRAITS[cg_id] as Dictionary).duplicate(true)
		class_groups.append(def_g)
		class_group_map[cg_id] = def_g

	var data: Dictionary = _load_json_dict_with_fallback(CLASSES_FILE, "classes")
	if data.is_empty():
		return

	var raw_prom: Variant = data.get("promotion_min_levels", {})
	if typeof(raw_prom) == TYPE_DICTIONARY:
		for rk in ["N", "R"]:
			if (raw_prom as Dictionary).has(rk):
				promotion_min_levels[rk] = clampi(int((raw_prom as Dictionary)[rk]), 1, 99)

	var raw_preq: Variant = data.get("promotion_requirements", {})
	if typeof(raw_preq) == TYPE_DICTIONARY:
		for rk in ["N", "R"]:
			if (raw_preq as Dictionary).has(rk) and typeof((raw_preq as Dictionary)[rk]) == TYPE_DICTIONARY:
				var merged: Dictionary = (DEFAULT_PROMOTION_REQUIREMENTS[rk] as Dictionary).duplicate(true)
				var src_d: Dictionary = (raw_preq as Dictionary)[rk]
				for fk in src_d:
					merged[fk] = src_d[fk]
				merged["min_level"] = clampi(int(promotion_min_levels.get(rk, merged.get("min_level", 6))), 1, 99)
				promotion_requirements[rk] = merged

	var raw_groups: Variant = data.get("class_groups", [])
	if typeof(raw_groups) == TYPE_ARRAY and not (raw_groups as Array).is_empty():
		class_groups.clear()
		class_group_map.clear()
		for g_item in (raw_groups as Array):
			if typeof(g_item) != TYPE_DICTIONARY:
				continue
			var gid: String = str((g_item as Dictionary).get("id", "")).strip_edges()
			if gid.is_empty():
				continue
			var norm_g: Dictionary = {
				"id": gid,
				"role_category": str((g_item as Dictionary).get("role_category", CLASS_GROUP_TO_CATEGORY.get(gid, "전위"))),
				"trait_id": str((g_item as Dictionary).get("trait_id", "")),
				"trait_name": str((g_item as Dictionary).get("trait_name", gid)),
				"trait_desc": str((g_item as Dictionary).get("trait_desc", "")),
			}
			class_groups.append(norm_g)
			class_group_map[gid] = norm_g

	var raw_list: Variant = data.get("classes", [])
	if typeof(raw_list) != TYPE_ARRAY:
		return

	for item in raw_list:
		if typeof(item) != TYPE_DICTIONARY:
			continue
		var norm := _normalize_class_data(item)
		classes.append(norm)
		class_map[norm["id"]] = norm


func _normalize_class_data(raw: Dictionary) -> Dictionary:
	var cid: String = str(raw.get("id", "방패수호자")).strip_edges()
	var cg: String = str(raw.get("class_group", "")).strip_edges()
	if cg.is_empty():
		cg = get_class_group_for_sub_class(cid)
	var rcat: String = str(raw.get("role_category", CLASS_GROUP_TO_CATEGORY.get(cg, "전위"))).strip_edges()
	var fixed_t: Array[String] = []
	var raw_ft: Variant = raw.get("fixed_temperaments", [])
	if typeof(raw_ft) == TYPE_ARRAY:
		for ft in (raw_ft as Array):
			var fts: String = str(ft).strip_edges()
			if not fts.is_empty() and not fixed_t.has(fts):
				fixed_t.append(fts)
	var lock_gen: bool = bool(raw.get("lock_general_temperaments", not fixed_t.is_empty()))
	var mp_def_cls: Dictionary = get_default_mana_profile(cg, cid, "N")
	var cls_apts: Dictionary = normalize_aptitudes_dict(raw.get("aptitudes", {}), cg, cid, "N")
	var base_rar: String = str(raw.get("base_rarity", "R")).strip_edges().to_upper()
	if not (base_rar in ["N", "R"]):
		base_rar = "R"
	var prom_to: Array[String] = []
	var raw_prom: Variant = raw.get("promote_to", [])
	if typeof(raw_prom) == TYPE_ARRAY:
		for pt in (raw_prom as Array):
			var pts: String = str(pt).strip_edges()
			if not pts.is_empty() and not prom_to.has(pts):
				prom_to.append(pts)
	var fixed_elem: String = normalize_element_id(raw.get("fixed_element", "NONE"), true)
	var atk_type_cls: String = str(raw.get("basic_attack_type", get_default_basic_attack_type(cg, cid))).strip_edges().to_upper()
	if not (atk_type_cls in ["AD", "AP"]):
		atk_type_cls = get_default_basic_attack_type(cg, cid)
	var def_hp: int = 50 if base_rar == "N" else 64
	var def_ad: int = 15 if base_rar == "N" else 20
	var def_ap: int = 12 if base_rar == "N" else 16
	var def_def: int = 9 if base_rar == "N" else 13
	var def_heal: int = (16 if base_rar == "N" else 22) if cg == "의료" else 0
	return {
		"id": cid,
		"name": str(raw.get("name", cid)),
		"class_group": cg,
		"role_category": rcat,
		"base_rarity": base_rar,
		"fixed_element": fixed_elem,
		"promote_to": prom_to,
		"basic_attack_type": atk_type_cls,
		"base_max_hp": maxi(10, int(raw.get("base_max_hp", def_hp))),
		"base_ad": maxi(1, int(raw.get("base_ad", def_ad))),
		"base_ap": maxi(1, int(raw.get("base_ap", def_ap))),
		"base_def": maxi(1, int(raw.get("base_def", def_def))),
		"base_heal_power": maxi(0, int(raw.get("base_heal_power", def_heal))),
		"base_speed": clampi(int(raw.get("base_speed", 10)), 4, 20),
		"default_skill_id": str(raw.get("default_skill_id", "")).strip_edges(),
		"default_passive_id": str(raw.get("default_passive_id", "")).strip_edges(),
		"attack_ranges": normalize_attack_ranges(raw.get("attack_ranges", null), cg, rcat),
		"sub_trait": str(raw.get("sub_trait", "")).strip_edges(),
		"sub_trait_label": str(raw.get("sub_trait_label", "")).strip_edges(),
		"sub_trait_desc": str(raw.get("sub_trait_desc", "")).strip_edges(),
		"move_fatigue_cost": maxi(0, int(raw.get("move_fatigue_cost", 4))),
		"battle_fatigue_cost": maxi(0, int(raw.get("battle_fatigue_cost", 10))),
		"base_max_mana": maxi(0, int(raw.get("base_max_mana", mp_def_cls["max_mana"]))),
		"base_mana_regen": maxi(0, int(raw.get("base_mana_regen", mp_def_cls["mana_regen"]))),
		"aptitudes": cls_apts,
		"vision_bonus": maxi(0, int(raw.get("vision_bonus", 1 if cid == "척후병" else 0))),
		"danger_sense": bool(raw.get("danger_sense", cid == "척후병")),
		"fixed_temperaments": fixed_t,
		"lock_general_temperaments": lock_gen,
		"portrait_path": str(raw.get("portrait_path", "")).strip_edges(),
		"description": str(raw.get("description", "")),
	}


func _get_default_passive_for_class_group(class_group: String) -> String:
	match class_group.strip_edges():
		"중장": return "skill_passive_guardian_shield"
		"근위": return "skill_passive_knight_oath"
		"선봉": return "skill_passive_tactical_banner"
		"특수": return "skill_passive_shadow_cloak"
		"보조": return "skill_passive_tactical_banner"
		"저격": return "skill_passive_sniper_focus"
		"술사": return "skill_passive_arcane_resonance"
		"의료": return "skill_passive_aegis_prayer"
		_: return "skill_passive_tactical_banner"


func get_class_base_rarity(sub_or_job: String) -> String:
	var info: Dictionary = get_sub_class_info(sub_or_job)
	var br: String = str(info.get("base_rarity", "R")).strip_edges().to_upper()
	return br if (br in ["N", "R"]) else "R"


func get_sub_class_fixed_element(sub_or_job: String) -> String:
	var info: Dictionary = get_sub_class_info(sub_or_job)
	if info.is_empty():
		return "NONE"
	return normalize_element_id(info.get("fixed_element", "NONE"), true)


## N 기초 직종이 R로 전직 승급할 때 선택 가능한 상위 R 전문 직종 목록을 반환합니다.
func get_class_promotion_targets(sub_or_job: String) -> Array[String]:
	var out: Array[String] = []
	var info: Dictionary = get_sub_class_info(sub_or_job)
	if info.is_empty():
		return out
	var explicit: Array = info.get("promote_to", [])
	for pt in explicit:
		var pts: String = str(pt).strip_edges()
		if not pts.is_empty() and class_map.has(pts) and not out.has(pts):
			out.append(pts)
	if not out.is_empty():
		return out
	var cg: String = str(info.get("class_group", "")).strip_edges()
	for c in classes:
		var cname: String = str(c.get("name", c.get("id", ""))).strip_edges()
		if str(c.get("class_group", "")) == cg and str(c.get("base_rarity", "R")) == "R" and cname != str(info.get("name", "")):
			if not out.has(cname):
				out.append(cname)
	return out


func get_promotion_min_level(cur_rarity: String) -> int:
	var r: String = normalize_rarity(cur_rarity)
	return clampi(int(promotion_min_levels.get(r, DEFAULT_PROMOTION_MIN_LEVELS.get(r, 6))), 1, 99)


func get_promotion_requirements(cur_rarity: String) -> Dictionary:
	var r: String = normalize_rarity(cur_rarity)
	if not (r in ["N", "R"]):
		return {}
	var req: Dictionary = (promotion_requirements.get(r, DEFAULT_PROMOTION_REQUIREMENTS.get(r, {})) as Dictionary).duplicate(true)
	req["min_level"] = get_promotion_min_level(r)
	return req


func save_promotion_min_levels(levels: Dictionary) -> bool:
	ensure_data_directories()
	for rk in ["N", "R"]:
		if levels.has(rk):
			var lv_val: int = clampi(int(levels[rk]), 1, 99)
			promotion_min_levels[rk] = lv_val
			if promotion_requirements.has(rk) and typeof(promotion_requirements[rk]) == TYPE_DICTIONARY:
				(promotion_requirements[rk] as Dictionary)["min_level"] = lv_val
	if _write_classes_file():
		reload_all_data()
		return true
	return false


func get_class_fatigue_costs(job_class: String) -> Dictionary:
	var info: Dictionary = get_sub_class_info(job_class)
	if not info.is_empty() and info.has("move_fatigue_cost"):
		return {
			"move": int(info.get("move_fatigue_cost", 4)),
			"battle": int(info.get("battle_fatigue_cost", 10)),
		}
	match job_class:
		"척후병", "전술척후수":
			return {"move": 1, "battle": 5}
		"원거리딜러":
			return {"move": 2, "battle": 6}
		"탱커", "근접딜러":
			return {"move": 3, "battle": 8}
		"마법사", "힐러":
			return {"move": 3, "battle": 9}
		_:
			return {"move": 3, "battle": 8}


func save_class_data(class_data: Dictionary, existing_id: String = "") -> String:
	ensure_data_directories()
	var prev_id: String = existing_id.strip_edges()
	var requested_id: String = _sanitize_custom_id(str(class_data.get("id", "")))
	var target_id: String = requested_id if not requested_id.is_empty() else prev_id
	if target_id.is_empty():
		target_id = "class_%d" % Time.get_unix_time_from_system()

	var existing: Dictionary = class_map.get(prev_id, class_map.get(target_id, {}))
	var clean := _normalize_class_data({
		"id": target_id,
		"name": class_data.get("name", existing.get("name", target_id)),
		"class_group": class_data.get("class_group", existing.get("class_group", get_class_group_for_sub_class(target_id))),
		"role_category": class_data.get("role_category", existing.get("role_category", "전위")),
		"base_rarity": class_data.get("base_rarity", existing.get("base_rarity", "R")),
		"fixed_element": class_data.get("fixed_element", existing.get("fixed_element", "NONE")),
		"promote_to": class_data.get("promote_to", existing.get("promote_to", [])),
		"basic_attack_type": class_data.get("basic_attack_type", existing.get("basic_attack_type", "AD")),
		"base_max_hp": class_data.get("base_max_hp", existing.get("base_max_hp", 50)),
		"base_ad": class_data.get("base_ad", existing.get("base_ad", 15)),
		"base_ap": class_data.get("base_ap", existing.get("base_ap", 12)),
		"base_def": class_data.get("base_def", existing.get("base_def", 9)),
		"base_heal_power": class_data.get("base_heal_power", existing.get("base_heal_power", 0)),
		"base_speed": class_data.get("base_speed", existing.get("base_speed", 10)),
		"default_skill_id": class_data.get("default_skill_id", existing.get("default_skill_id", "")),
		"default_passive_id": class_data.get("default_passive_id", existing.get("default_passive_id", "")),
		"attack_ranges": class_data.get("attack_ranges", existing.get("attack_ranges", null)),
		"sub_trait": class_data.get("sub_trait", existing.get("sub_trait", "")),
		"sub_trait_label": class_data.get("sub_trait_label", existing.get("sub_trait_label", "")),
		"sub_trait_desc": class_data.get("sub_trait_desc", existing.get("sub_trait_desc", "")),
		"move_fatigue_cost": class_data.get("move_fatigue_cost", existing.get("move_fatigue_cost", 4)),
		"battle_fatigue_cost": class_data.get("battle_fatigue_cost", existing.get("battle_fatigue_cost", 10)),
		"base_max_mana": class_data.get("base_max_mana", existing.get("base_max_mana", 85)),
		"base_mana_regen": class_data.get("base_mana_regen", existing.get("base_mana_regen", 14)),
		"aptitudes": class_data.get("aptitudes", existing.get("aptitudes", {})),
		"vision_bonus": class_data.get("vision_bonus", existing.get("vision_bonus", 1 if target_id == "척후병" else 0)),
		"danger_sense": class_data.get("danger_sense", existing.get("danger_sense", target_id == "척후병")),
		"fixed_temperaments": class_data.get("fixed_temperaments", existing.get("fixed_temperaments", [])),
		"lock_general_temperaments": class_data.get("lock_general_temperaments", existing.get("lock_general_temperaments", false)),
		"portrait_path": class_data.get("portrait_path", existing.get("portrait_path", "")),
		"description": class_data.get("description", existing.get("description", "")),
	})

	var replaced: bool = false
	var match_id: String = prev_id if not prev_id.is_empty() else target_id
	for i in range(classes.size()):
		if str(classes[i].get("id", "")) == match_id:
			classes[i] = clean
			replaced = true
			break
	if not replaced:
		classes.append(clean)
	# ID 변경 시 다른 직군의 promote_to 참조도 함께 갱신
	if not prev_id.is_empty() and prev_id != target_id:
		for c in classes:
			var pts: Variant = c.get("promote_to", [])
			if typeof(pts) == TYPE_ARRAY:
				var arr: Array = pts as Array
				for j in range(arr.size()):
					if str(arr[j]) == prev_id:
						arr[j] = target_id

	if _write_classes_file():
		reload_all_data()
		return target_id
	return ""


func _write_classes_file() -> bool:
	var serialized: Array = []
	for c in classes:
		serialized.append({
			"id": c["id"],
			"name": c["name"],
			"class_group": c.get("class_group", "근위"),
			"role_category": c.get("role_category", "전위"),
			"base_rarity": str(c.get("base_rarity", "R")),
			"fixed_element": normalize_element_id(c.get("fixed_element", "NONE"), true),
			"promote_to": c.get("promote_to", []),
			"basic_attack_type": str(c.get("basic_attack_type", "AD")),
			"base_max_hp": int(c.get("base_max_hp", 50)),
			"base_ad": int(c.get("base_ad", 15)),
			"base_ap": int(c.get("base_ap", 12)),
			"base_def": int(c.get("base_def", 9)),
			"base_heal_power": int(c.get("base_heal_power", 0)),
			"base_speed": int(c.get("base_speed", 10)),
			"default_skill_id": str(c.get("default_skill_id", "")),
			"default_passive_id": str(c.get("default_passive_id", "")),
			"attack_ranges": normalize_attack_ranges(c.get("attack_ranges", null), str(c.get("class_group", "근위")), str(c.get("role_category", "전위"))),
			"sub_trait": c.get("sub_trait", ""),
			"sub_trait_label": c.get("sub_trait_label", ""),
			"sub_trait_desc": c.get("sub_trait_desc", ""),
			"move_fatigue_cost": c["move_fatigue_cost"],
			"battle_fatigue_cost": c["battle_fatigue_cost"],
			"base_max_mana": int(c.get("base_max_mana", 85)),
			"base_mana_regen": int(c.get("base_mana_regen", 14)),
			"aptitudes": c.get("aptitudes", {}),
			"vision_bonus": int(c.get("vision_bonus", 0)),
			"danger_sense": bool(c.get("danger_sense", false)),
			"fixed_temperaments": c.get("fixed_temperaments", []),
			"lock_general_temperaments": bool(c.get("lock_general_temperaments", false)),
			"portrait_path": str(c.get("portrait_path", "")),
			"description": c["description"],
		})
	return _write_json_file(
		get_classes_file_path(),
		{
			"version": 2,
			"promotion_min_levels": promotion_min_levels,
			"promotion_requirements": promotion_requirements,
			"class_groups": class_groups,
			"classes": serialized,
		}
	)


# ==========================================
# 던전 및 드랍 테이블 (data/dungeons.json)
# ==========================================
func load_dungeons() -> void:
	dungeons.clear()
	dungeon_map.clear()

	var data: Dictionary = _load_json_dict_with_fallback(DUNGEONS_FILE, "dungeons")
	if data.is_empty():
		return

	var raw_list: Variant = data.get("dungeons", [])
	if typeof(raw_list) != TYPE_ARRAY:
		return

	for item in raw_list:
		if typeof(item) != TYPE_DICTIONARY:
			continue
		var norm := _normalize_dungeon(item)
		dungeons.append(norm)
		dungeon_map[norm["id"]] = norm


func _normalize_dungeon(raw: Dictionary) -> Dictionary:
	var d_id: String = str(raw.get("id", "")).strip_edges()
	if d_id.is_empty():
		d_id = "dun_%d" % Time.get_unix_time_from_system()
	var d_type: String = str(raw.get("dungeon_type", "FIELD_GRID")).strip_edges().to_upper()
	if not DUNGEON_TYPES.has(d_type):
		d_type = "FIELD_GRID"

	var drops: Array[String] = []
	var raw_drops: Variant = raw.get("drop_equipment_ids", [])
	if typeof(raw_drops) == TYPE_ARRAY:
		for eq_id in raw_drops:
			var s_id: String = str(eq_id).strip_edges()
			if not s_id.is_empty() and not drops.has(s_id):
				drops.append(s_id)

	var seasons: Array[String] = []
	var raw_seasons: Variant = raw.get("preferred_seasons", [])
	if typeof(raw_seasons) == TYPE_ARRAY:
		for sk in raw_seasons:
			var s_up: String = str(sk).strip_edges().to_upper()
			if s_up in ["SPRING", "SUMMER", "AUTUMN", "WINTER"] and not seasons.has(s_up):
				seasons.append(s_up)
	if seasons.is_empty():
		seasons = ["SPRING", "SUMMER", "AUTUMN", "WINTER"]

	var min_s: int = clampi(int(raw.get("min_stage", 1)), 1, 99)
	var max_s: int = clampi(int(raw.get("max_stage", 99)), min_s, 99)

	var pref_elems: Array[String] = []
	var raw_pe: Variant = raw.get("preferred_elements", [])
	if typeof(raw_pe) == TYPE_ARRAY:
		for pe in (raw_pe as Array):
			var pe_norm: String = normalize_element_id(pe, false)
			if not pe_norm.is_empty() and pe_norm != "NONE" and not pref_elems.has(pe_norm):
				pref_elems.append(pe_norm)
	var b_tier: String = str(raw.get("boss_tier", "MINIBOSS" if d_type == "MINI_ROGUE" else "BOSS")).strip_edges().to_upper()
	if not (b_tier in ["MINIBOSS", "BOSS", "ELITE"]):
		b_tier = "MINIBOSS" if d_type == "MINI_ROGUE" else "BOSS"

	return {
		"id": d_id,
		"name": str(raw.get("name", "이름 없는 던전")),
		"description": str(raw.get("description", "")),
		"dungeon_type": d_type,
		"boss_tier": b_tier,
		"preferred_elements": pref_elems,
		"relic_draft_on_clear": bool(raw.get("relic_draft_on_clear", d_type == "MINI_ROGUE")),
		"min_stage": min_s,
		"max_stage": max_s,
		"preferred_seasons": seasons,
		"feature_tag": str(raw.get("feature_tag", "")).strip_edges(),
		"grid_width": clampi(int(raw.get("grid_width", 19)), 5, 29),
		"grid_height": clampi(int(raw.get("grid_height", 13)), 4, 21),
		"depth": clampi(int(raw.get("depth", 5)), 1, 8),
		"difficulty_bonus": maxf(0.0, float(raw.get("difficulty_bonus", 0.0))),
		"drop_equipment_ids": drops,
	}


func get_dungeon(dungeon_id: String) -> Dictionary:
	return dungeon_map.get(dungeon_id, {})


func get_dungeons_by_type(dungeon_type: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for d in dungeons:
		if str(d.get("dungeon_type", "")) == dungeon_type:
			out.append(d)
	return out


func save_dungeon(dungeon_data: Dictionary, existing_id: String = "") -> String:
	ensure_data_directories()
	var target_id: String = existing_id.strip_edges()
	if target_id.is_empty():
		var slug: String = _sanitize_filename(str(dungeon_data.get("name", "")))
		target_id = "dun_" + slug if not slug.is_empty() else "dun_%d" % Time.get_unix_time_from_system()
		var suffix: int = 2
		var base_id: String = target_id
		while dungeon_map.has(target_id):
			target_id = "%s_%d" % [base_id, suffix]
			suffix += 1

	var prev_dun: Dictionary = dungeon_map.get(target_id, {})
	var d_type_save: String = str(dungeon_data.get("dungeon_type", prev_dun.get("dungeon_type", "FIELD_GRID")))
	var clean := _normalize_dungeon({
		"id": target_id,
		"name": dungeon_data.get("name", ""),
		"description": dungeon_data.get("description", ""),
		"dungeon_type": d_type_save,
		"boss_tier": dungeon_data.get("boss_tier", prev_dun.get("boss_tier", "MINIBOSS" if d_type_save == "MINI_ROGUE" else "BOSS")),
		"preferred_elements": dungeon_data.get("preferred_elements", prev_dun.get("preferred_elements", [])),
		"relic_draft_on_clear": dungeon_data.get("relic_draft_on_clear", prev_dun.get("relic_draft_on_clear", d_type_save == "MINI_ROGUE")),
		"min_stage": dungeon_data.get("min_stage", 1),
		"max_stage": dungeon_data.get("max_stage", 99),
		"preferred_seasons": dungeon_data.get("preferred_seasons", ["SPRING", "SUMMER", "AUTUMN", "WINTER"]),
		"feature_tag": dungeon_data.get("feature_tag", ""),
		"grid_width": dungeon_data.get("grid_width", 19),
		"grid_height": dungeon_data.get("grid_height", 13),
		"depth": dungeon_data.get("depth", 5),
		"difficulty_bonus": dungeon_data.get("difficulty_bonus", 0.0),
		"drop_equipment_ids": dungeon_data.get("drop_equipment_ids", []),
	})

	var replaced: bool = false
	for i in range(dungeons.size()):
		if str(dungeons[i].get("id", "")) == target_id:
			dungeons[i] = clean
			replaced = true
			break
	if not replaced:
		dungeons.append(clean)

	if _write_dungeons_file():
		reload_all_data()
		return target_id
	return ""


func delete_dungeon(dungeon_id: String) -> bool:
	var idx: int = -1
	for i in range(dungeons.size()):
		if str(dungeons[i].get("id", "")) == dungeon_id:
			idx = i
			break
	if idx == -1:
		return false
	dungeons.remove_at(idx)
	if _write_dungeons_file():
		reload_all_data()
		return true
	return false


func _write_dungeons_file() -> bool:
	var serialized: Array = []
	for d in dungeons:
		serialized.append({
			"id": d["id"],
			"name": d["name"],
			"description": d["description"],
			"dungeon_type": d["dungeon_type"],
			"boss_tier": str(d.get("boss_tier", "MINIBOSS" if str(d.get("dungeon_type", "")) == "MINI_ROGUE" else "BOSS")),
			"preferred_elements": d.get("preferred_elements", []),
			"relic_draft_on_clear": bool(d.get("relic_draft_on_clear", str(d.get("dungeon_type", "")) == "MINI_ROGUE")),
			"min_stage": int(d.get("min_stage", 1)),
			"max_stage": int(d.get("max_stage", 99)),
			"preferred_seasons": d.get("preferred_seasons", ["SPRING", "SUMMER", "AUTUMN", "WINTER"]),
			"feature_tag": str(d.get("feature_tag", "")),
			"grid_width": d["grid_width"],
			"grid_height": d["grid_height"],
			"depth": d["depth"],
			"difficulty_bonus": d.get("difficulty_bonus", 0.0),
			"drop_equipment_ids": d["drop_equipment_ids"],
		})
	return _write_json_file(get_dungeons_file_path(), {"version": 1, "dungeons": serialized})


# ==========================================
# 던전 ? 돌발 이벤트 (data/dungeon_events.json)
# ==========================================
func load_dungeon_events() -> void:
	dungeon_events.clear()

	var data: Dictionary = _load_json_dict_with_fallback(DUNGEON_EVENTS_FILE, "events")
	if data.is_empty():
		return

	var raw_list: Variant = data.get("events", [])
	if typeof(raw_list) != TYPE_ARRAY:
		return

	for item in raw_list:
		if typeof(item) != TYPE_DICTIONARY:
			continue
		dungeon_events.append(_normalize_dungeon_event(item))


func _normalize_dungeon_event(raw: Dictionary) -> Dictionary:
	var e_id: String = str(raw.get("id", "")).strip_edges()
	if e_id.is_empty():
		e_id = "dev_%d" % Time.get_unix_time_from_system()

	var clean_choices: Array[Dictionary] = []
	var raw_choices: Variant = raw.get("choices", [])
	if typeof(raw_choices) == TYPE_ARRAY:
		for ch in raw_choices:
			if typeof(ch) != TYPE_DICTIONARY:
				continue
			var c_dict: Dictionary = ch
			var cost_in: Variant = c_dict.get("cost", {})
			var clean_cost: Dictionary = {}
			if typeof(cost_in) == TYPE_DICTIONARY:
				for k in (cost_in as Dictionary):
					var v: int = int(cost_in[k])
					if v > 0:
						clean_cost[str(k)] = v

			var rew_in: Variant = c_dict.get("rewards", {})
			var rew_dict: Dictionary = rew_in if typeof(rew_in) == TYPE_DICTIONARY else {}
			var clean_rewards: Dictionary = {
				"food": int(rew_dict.get("food", 0)),
				"fine_food": int(rew_dict.get("fine_food", 0)),
				"wood": int(rew_dict.get("wood", 0)),
				"stone": int(rew_dict.get("stone", 0)),
				"materials": int(rew_dict.get("materials", 0)),
				"gold": int(rew_dict.get("gold", 0)),
				"morale": int(rew_dict.get("morale", 0)),
				"unrest": int(rew_dict.get("unrest", 0)),
				"population": int(rew_dict.get("population", 0)),
				"wall_hp": int(rew_dict.get("wall_hp", 0)),
				"wall_atk_bonus": int(rew_dict.get("wall_atk_bonus", 0)),
				"atk_bonus": int(rew_dict.get("atk_bonus", 0)),
				"hp_bonus": int(rew_dict.get("hp_bonus", 0)),
				"grant_item_id": str(rew_dict.get("grant_item_id", "")).strip_edges(),
				"drop_random_equip": bool(rew_dict.get("drop_random_equip", false)),
			}

			clean_choices.append({
				"text": str(c_dict.get("text", c_dict.get("label", "선택지"))),
				"cost": clean_cost,
				"rewards": clean_rewards,
				"fatigue_delta": int(c_dict.get("fatigue_delta", 0)),
				"result_text": str(c_dict.get("result_text", "")),
				"story_id": str(c_dict.get("story_id", "")).strip_edges(),
			})

	var min_s: int = clampi(int(raw.get("min_stage", 1)), 1, 6)
	var max_s: int = clampi(int(raw.get("max_stage", 6)), min_s, 6)
	return {
		"id": e_id,
		"title": str(raw.get("title", "이름 없는 조우")),
		"description": str(raw.get("description", "")),
		"min_stage": min_s,
		"max_stage": max_s,
		"story_id": str(raw.get("story_id", "")).strip_edges(),
		"choices": clean_choices,
	}


func save_dungeon_event(ev_data: Dictionary, existing_id: String = "") -> String:
	ensure_data_directories()
	var target_id: String = existing_id.strip_edges()
	if target_id.is_empty():
		var slug: String = _sanitize_filename(str(ev_data.get("title", "")))
		target_id = "dev_" + slug if not slug.is_empty() else "dev_%d" % Time.get_unix_time_from_system()
		var suffix: int = 2
		var base_id: String = target_id
		var existing_ids: PackedStringArray = []
		for e in dungeon_events:
			existing_ids.append(str(e.get("id", "")))
		while existing_ids.has(target_id):
			target_id = "%s_%d" % [base_id, suffix]
			suffix += 1

	var clean := _normalize_dungeon_event({
		"id": target_id,
		"title": ev_data.get("title", ""),
		"description": ev_data.get("description", ""),
		"min_stage": int(ev_data.get("min_stage", 1)),
		"max_stage": int(ev_data.get("max_stage", 6)),
		"story_id": str(ev_data.get("story_id", "")).strip_edges(),
		"choices": ev_data.get("choices", []),
	})

	var replaced: bool = false
	for i in range(dungeon_events.size()):
		if str(dungeon_events[i].get("id", "")) == target_id:
			dungeon_events[i] = clean
			replaced = true
			break
	if not replaced:
		dungeon_events.append(clean)

	if _write_dungeon_events_file():
		reload_all_data()
		return target_id
	return ""


func delete_dungeon_event(event_id: String) -> bool:
	var idx: int = -1
	for i in range(dungeon_events.size()):
		if str(dungeon_events[i].get("id", "")) == event_id:
			idx = i
			break
	if idx == -1:
		return false
	dungeon_events.remove_at(idx)
	if _write_dungeon_events_file():
		reload_all_data()
		return true
	return false


func _write_dungeon_events_file() -> bool:
	var serialized: Array = []
	for e in dungeon_events:
		serialized.append({
			"id": e["id"],
			"title": e["title"],
			"description": e["description"],
			"min_stage": int(e.get("min_stage", 1)),
			"max_stage": int(e.get("max_stage", 6)),
			"story_id": str(e.get("story_id", "")),
			"choices": e["choices"],
		})
	return _write_json_file(get_dungeon_events_file_path(), {"version": 1, "events": serialized})


# ==========================================
# 적 유닛 데이터 (data/enemies.json)
# ==========================================
func load_enemies() -> void:
	enemies.clear()
	enemy_map.clear()

	var data: Dictionary = _load_json_dict_with_fallback(ENEMIES_FILE, "enemies")
	if data.is_empty():
		return

	var raw_list: Variant = data.get("enemies", [])
	if typeof(raw_list) != TYPE_ARRAY:
		return

	for item in raw_list:
		if typeof(item) != TYPE_DICTIONARY:
			continue
		var norm: Dictionary = _normalize_enemy(item)
		enemies.append(norm)
		enemy_map[norm["id"]] = norm


func infer_enemy_category_from_archetype(arch: String) -> String:
	var a: String = arch.strip_edges().to_upper()
	for cat in ENEMY_CATEGORIES:
		if (ENEMY_ARCHETYPES_BY_CATEGORY[cat] as Array).has(a):
			return cat
	return "MONSTER"


func get_archetypes_for_enemy_category(cat: String) -> Array:
	var c: String = cat.strip_edges().to_upper()
	if not ENEMY_ARCHETYPES_BY_CATEGORY.has(c):
		c = "MONSTER"
	return ENEMY_ARCHETYPES_BY_CATEGORY[c]


func normalize_enemy_tier(raw_tier: Variant, fallback_type: String = "NORMAL") -> String:
	var t_up: String = str(raw_tier).strip_edges().to_upper()
	if ENEMY_TIERS.has(t_up):
		return t_up
	var ft: String = fallback_type.strip_edges().to_upper()
	match ft:
		"BOSS":
			return "BOSS"
		"MINIBOSS":
			return "MINIBOSS"
		"ELITE", "SIEGE":
			return "ELITE"
		_:
			return "NORMAL"


func get_enemy_tier(enemy_or_unit: Dictionary) -> String:
	if enemy_or_unit.is_empty():
		return "NORMAL"
	if enemy_or_unit.has("enemy_tier") and not str(enemy_or_unit.get("enemy_tier", "")).strip_edges().is_empty():
		return normalize_enemy_tier(enemy_or_unit.get("enemy_tier", ""), str(enemy_or_unit.get("enemy_type", "NORMAL")))
	if bool(enemy_or_unit.get("is_miniboss", false)):
		return "MINIBOSS"
	if bool(enemy_or_unit.get("is_boss", false)):
		return "BOSS"
	return normalize_enemy_tier("", str(enemy_or_unit.get("enemy_type", "NORMAL")))


func is_miniboss(enemy_or_unit: Dictionary) -> bool:
	return get_enemy_tier(enemy_or_unit) == "MINIBOSS"


func is_true_boss(enemy_or_unit: Dictionary) -> bool:
	return get_enemy_tier(enemy_or_unit) == "BOSS"


func is_boss_or_miniboss(enemy_or_unit: Dictionary) -> bool:
	var tier: String = get_enemy_tier(enemy_or_unit)
	return tier == "BOSS" or tier == "MINIBOSS"


func get_enemy_tier_label(tier: String) -> String:
	var t: String = normalize_enemy_tier(tier)
	return str(ENEMY_TIER_LABELS.get(t, t))


func normalize_boss_config(raw_cfg: Variant, fallback_title: String = "") -> Dictionary:
	var src: Dictionary = raw_cfg as Dictionary if typeof(raw_cfg) == TYPE_DICTIONARY else {}
	var title_s: String = str(src.get("title", fallback_title)).strip_edges()
	var enrage_ratio: float = clampf(float(src.get("enrage_hp_ratio", 0.5)), 0.1, 0.9)
	var enrage_atk: float = clampf(float(src.get("enrage_atk_mult", 1.35)), 1.0, 3.0)
	var enrage_spd: float = clampf(float(src.get("enrage_spd_mult", 1.25)), 1.0, 2.5)
	var cc_res: float = clampf(float(src.get("cc_resist", 0.50)), 0.0, 1.0)
	var pat_cd: float = clampf(float(src.get("defense_pattern_cooldown", 8.5)), 3.0, 30.0)
	var pats: Array[String] = []
	var raw_pats: Variant = src.get("defense_patterns", [])
	if typeof(raw_pats) == TYPE_ARRAY:
		for p in (raw_pats as Array):
			var pk: String = str(p).strip_edges().to_upper()
			if BOSS_DEFENSE_PATTERNS.has(pk) and not pats.has(pk):
				pats.append(pk)
	if pats.is_empty():
		pats = ["SUMMON_ESCORT", "WALL_SLAM_CHARGE", "SELF_BARRIER"]
	return {
		"title": title_s,
		"enrage_hp_ratio": enrage_ratio,
		"enrage_atk_mult": enrage_atk,
		"enrage_spd_mult": enrage_spd,
		"cc_resist": cc_res,
		"defense_patterns": pats,
		"defense_pattern_cooldown": pat_cd,
	}


func _normalize_enemy(raw: Dictionary) -> Dictionary:
	var e_id: String = str(raw.get("id", "")).strip_edges()
	if e_id.is_empty():
		e_id = "enemy_%d" % Time.get_unix_time_from_system()
	var e_type: String = str(raw.get("enemy_type", "NORMAL")).strip_edges().to_upper()
	if not ENEMY_TYPES.has(e_type):
		e_type = "NORMAL"
	var e_tier: String = normalize_enemy_tier(raw.get("enemy_tier", ""), e_type)

	var arch: String = str(raw.get("archetype", "")).strip_edges().to_upper()
	var cat: String = str(raw.get("category", "")).strip_edges().to_upper()
	if arch.is_empty():
		if e_type == "BOSS":
			arch = "ABYSSAL_LORD"
		elif e_type == "SIEGE":
			arch = "SIEGE_CREW"
		else:
			arch = "FOOTMAN" if cat == "HUMANOID" else "SWARMER"
	if not ENEMY_CATEGORIES.has(cat):
		cat = infer_enemy_category_from_archetype(arch)
	elif not (ENEMY_ARCHETYPES_BY_CATEGORY[cat] as Array).has(arch):
		arch = str((ENEMY_ARCHETYPES_BY_CATEGORY[cat] as Array)[0])

	var p_skills: Array[String] = []
	for s in raw.get("passive_skill_ids", []):
		var sid: String = str(s).strip_edges()
		if not sid.is_empty():
			p_skills.append(sid)

	var a_skills: Array[String] = []
	for s in raw.get("active_skill_ids", []):
		var sid: String = str(s).strip_edges()
		if not sid.is_empty():
			a_skills.append(sid)

	var seasons_out: Array[String] = []
	for sn in raw.get("allowed_seasons", ["ALL"]):
		var sn_u: String = str(sn).strip_edges().to_upper()
		if SEASONS.has(sn_u) and not seasons_out.has(sn_u):
			seasons_out.append(sn_u)
	if seasons_out.is_empty():
		seasons_out.append("ALL")

	var min_d: float = maxf(1.0, float(raw.get("min_difficulty", 1.0)))
	var max_d: float = maxf(min_d, float(raw.get("max_difficulty", 99.0)))
	var raw_en_atk: int = maxi(1, int(raw.get("atk", 12)))
	var is_mag_arch: bool = (arch in ["SPITTER", "PREACHER", "ABYSSAL_LORD", "COMMANDER"])
	var en_dmg_type: String = str(raw.get("damage_type", "AP" if is_mag_arch else "AD")).strip_edges().to_upper()
	if not (en_dmg_type in ["AD", "AP", "HYBRID"]):
		en_dmg_type = "AD"
	var def_en_ad: int = raw_en_atk if en_dmg_type != "AP" else maxi(2, roundi(float(raw_en_atk) * 0.55))
	var def_en_ap: int = raw_en_atk if en_dmg_type != "AD" else maxi(2, roundi(float(raw_en_atk) * 0.45))
	var en_ad: int = maxi(1, int(raw.get("ad", def_en_ad)))
	var en_ap: int = maxi(1, int(raw.get("ap", def_en_ap)))
	return {
		"id": e_id,
		"name": str(raw.get("name", "적 유닛")),
		"description": str(raw.get("description", "")),
		"category": cat,
		"archetype": arch,
		"faction_group": str(raw.get("faction_group", "BANDIT" if cat == "HUMANOID" else "MONSTER")).strip_edges().to_upper(),
		"element": str(raw.get("element", "FIRE")).strip_edges().to_upper(),
		"enemy_type": e_type,
		"enemy_tier": e_tier,
		"max_hp": maxi(1, int(raw.get("max_hp", 50))),
		"ad": en_ad,
		"ap": en_ap,
		"atk": maxi(en_ad, en_ap),
		"damage_type": en_dmg_type,
		"def": maxi(0, int(raw.get("def", 6))),
		"speed": maxi(1, int(raw.get("speed", 12))),
		"attack_interval": maxf(0.3, float(raw.get("attack_interval", 1.0))),
		"passive_skill_ids": p_skills,
		"active_skill_ids": a_skills,
		"allowed_seasons": seasons_out,
		"sprite_path": str(raw.get("sprite_path", "")).strip_edges(),
		"base_enemy_id": str(raw.get("base_enemy_id", "")).strip_edges(),
		"tint_color": str(raw.get("tint_color", "")).strip_edges(),
		"palette_swapped": bool(raw.get("palette_swapped", false)),
		"min_difficulty": min_d,
		"max_difficulty": max_d,
		"boss_config": normalize_boss_config(raw.get("boss_config", {}), "") if (e_tier == "BOSS" or (typeof(raw.get("boss_config", null)) == TYPE_DICTIONARY and not (raw.get("boss_config") as Dictionary).is_empty())) else {},
	}


func get_enemy(enemy_id: String) -> Dictionary:
	return enemy_map.get(enemy_id, {})


func is_enemy_allowed_in_season(enemy: Dictionary, season_key: String) -> bool:
	var allowed: Array = enemy.get("allowed_seasons", ["ALL"])
	return allowed.has("ALL") or allowed.has(season_key.to_upper())


func _get_effective_difficulty_mult(difficulty_mult: float) -> float:
	if difficulty_mult >= 0.0:
		return maxf(1.0, difficulty_mult)
	if GlobalData != null:
		return GlobalData.get_calendar_difficulty_mult()
	return 1.0


func get_enemies_for_season(
	season_key: String,
	enemy_type: String = "",
	elements_filter: Array = [],
	difficulty_mult: float = -1.0
) -> Array[Dictionary]:
	var diff_val: float = _get_effective_difficulty_mult(difficulty_mult)
	var all_matching: Array[Dictionary] = []
	var diff_matching: Array[Dictionary] = []
	for e in enemies:
		if not is_enemy_allowed_in_season(e, season_key):
			continue
		if not enemy_type.is_empty():
			var req_u: String = enemy_type.strip_edges().to_upper()
			if req_u == "SIEGE":
				if str(e.get("enemy_type", "")) != "SIEGE":
					continue
			elif ENEMY_TIERS.has(req_u):
				if str(e.get("enemy_type", "")) == "SIEGE" or get_enemy_tier(e) != req_u:
					continue
			elif str(e.get("enemy_type", "")) != req_u:
				continue
		if not elements_filter.is_empty() and not elements_filter.has(str(e.get("element", ""))):
			continue
		all_matching.append(e)
		var min_d: float = float(e.get("min_difficulty", 1.0))
		var max_d: float = float(e.get("max_difficulty", 99.0))
		if diff_val + 0.0001 >= min_d and diff_val <= max_d + 0.0001:
			diff_matching.append(e)

	if not diff_matching.is_empty():
		return diff_matching
	if not all_matching.is_empty():
		# 범위 이탈 시 현재 난이도 상수에 가장 가까운 티어의 적들로 안전 폴백
		var best_dist: float = INF
		var closest_tier: Array[Dictionary] = []
		for e in all_matching:
			var min_d: float = float(e.get("min_difficulty", 1.0))
			var max_d: float = float(e.get("max_difficulty", 99.0))
			var dist: float = 0.0
			if diff_val < min_d:
				dist = min_d - diff_val
			elif diff_val > max_d:
				dist = diff_val - max_d
			if dist < best_dist - 0.0001:
				best_dist = dist
				closest_tier = [e]
			elif absf(dist - best_dist) <= 0.0001:
				closest_tier.append(e)
		return closest_tier
	if not elements_filter.is_empty():
		return get_enemies_for_season(season_key, enemy_type, [], diff_val)
	if not enemy_type.is_empty():
		return get_enemies_for_season(season_key, "", elements_filter, diff_val)
	return all_matching


## 상황별 세력 스폰 필터:
## - 일반 던전/위기 이전: 괴물형(MONSTER) 및 산적단(BANDIT) 주력
## - 반란 위험도 높음 또는 내정 토벌 이벤트 시: 인간형 반란군(REBEL)/교단(CULT) 세력 주력
func get_enemies_for_context(
	season_key: String,
	enemy_type: String = "",
	elements_filter: Array = [],
	prefer_rebellion_humanoid: bool = false,
	difficulty_mult: float = -1.0
) -> Array[Dictionary]:
	var diff_val: float = _get_effective_difficulty_mult(difficulty_mult)
	var base_pool: Array[Dictionary] = get_enemies_for_season(season_key, enemy_type, elements_filter, diff_val)
	if base_pool.is_empty():
		return base_pool

	var primary: Array[Dictionary] = []
	var secondary_bandits: Array[Dictionary] = []
	for e in base_pool:
		var cat: String = str(e.get("category", "MONSTER"))
		var fac: String = str(e.get("faction_group", "MONSTER" if cat == "MONSTER" else "BANDIT")).to_upper()
		if prefer_rebellion_humanoid:
			if cat == "HUMANOID":
				if fac == "REBEL" or fac == "CULT":
					primary.append(e)
				elif fac == "BANDIT":
					secondary_bandits.append(e)
		else:
			if cat == "MONSTER" or fac == "BANDIT":
				primary.append(e)

	if not primary.is_empty():
		return primary
	if prefer_rebellion_humanoid and not secondary_bandits.is_empty():
		return secondary_bandits
	# 속성 필터 때문에 주력 진영이 비었을 경우 속성 제한 완화 후 재시도
	if not elements_filter.is_empty():
		var relaxed: Array[Dictionary] = get_enemies_for_context(season_key, enemy_type, [], prefer_rebellion_humanoid, diff_val)
		if not relaxed.is_empty():
			return relaxed
	return base_pool


## 적 레벨 없이 달력/던전 난이도 상수(difficulty_mult)만으로 체력·공격·방어를 비율 스케일링합니다.
func compute_enemy_combat_stats(
	tpl: Dictionary,
	difficulty_mult: float = -1.0,
	extra_hp_mult: float = 1.0,
	extra_atk_mult: float = 1.0,
	extra_def_mult: float = 1.0,
	spd_mult: float = 1.0
) -> Dictionary:
	var diff_val: float = _get_effective_difficulty_mult(difficulty_mult)
	var base_hp: float = float(tpl.get("max_hp", 50))
	var base_atk: float = float(tpl.get("atk", 12))
	var base_ad: float = float(tpl.get("ad", base_atk))
	var base_ap: float = float(tpl.get("ap", base_atk))
	var base_def: float = float(tpl.get("def", 6))
	var base_spd: float = float(tpl.get("speed", 12))
	var sc_ad: int = maxi(3, roundi(base_ad * diff_val * extra_atk_mult))
	var sc_ap: int = maxi(3, roundi(base_ap * diff_val * extra_atk_mult))
	return {
		"max_hp": maxi(10, roundi(base_hp * diff_val * extra_hp_mult)),
		"ad": sc_ad,
		"ap": sc_ap,
		"atk": maxi(sc_ad, sc_ap),
		"damage_type": str(tpl.get("damage_type", "AD")),
		"def": maxi(0, roundi(base_def * diff_val * extra_def_mult)),
		"speed": maxi(3, roundi(base_spd * spd_mult)),
	}


## 난이도 상수가 높아질수록 하급 적 비중은 줄고 [min_difficulty, max_difficulty] 구간에 맞는 상위 적 및 변종 비중을 높여 추첨합니다.
func get_enemy_spawn_weight(enemy: Dictionary, difficulty_mult: float = -1.0) -> float:
	var diff_val: float = _get_effective_difficulty_mult(difficulty_mult)
	var min_d: float = maxf(1.0, float(enemy.get("min_difficulty", 1.0)))
	var max_d: float = maxf(min_d, float(enemy.get("max_difficulty", 99.0)))
	if min_d > diff_val + 0.0001 or diff_val > max_d + 0.0001:
		return 0.01

	var weight: float = 1.0
	if min_d <= 1.05:
		if diff_val > 1.20:
			weight = maxf(0.18, 1.0 - (diff_val - 1.20) * 0.65)
	else:
		weight = 1.0 + (min_d - 1.0) * 2.4 + clampf(diff_val - min_d, 0.0, 0.6) * 0.5

	if max_d < 50.0 and max_d > min_d:
		var progress: float = clampf((diff_val - min_d) / (max_d - min_d), 0.0, 1.0)
		weight *= lerpf(1.0, 0.35, progress)

	if bool(enemy.get("palette_swapped", false)):
		weight *= (1.0 + clampf(diff_val - 1.35, 0.0, 1.0) * 0.55)
	return maxf(0.05, weight)


func pick_weighted_enemy(pool: Array[Dictionary], difficulty_mult: float = -1.0) -> Dictionary:
	if pool.is_empty():
		return {}
	if pool.size() == 1:
		return pool[0]
	var diff_val: float = _get_effective_difficulty_mult(difficulty_mult)
	var weights: Array[float] = []
	var total_w: float = 0.0
	for e in pool:
		var w: float = get_enemy_spawn_weight(e, diff_val)
		weights.append(w)
		total_w += w
	if total_w <= 0.0:
		return pool[randi() % pool.size()]
	var roll: float = randf() * total_w
	var accum: float = 0.0
	for i in range(pool.size()):
		accum += weights[i]
		if roll <= accum:
			return pool[i]
	return pool[pool.size() - 1]


func save_enemy(enemy_data: Dictionary, existing_id: String = "") -> String:
	ensure_data_directories()
	var target_id: String = existing_id.strip_edges()
	if target_id.is_empty():
		var slug: String = _sanitize_filename(str(enemy_data.get("name", "")))
		target_id = "enemy_" + slug if not slug.is_empty() else "enemy_%d" % Time.get_unix_time_from_system()
		var suffix: int = 2
		var base_id: String = target_id
		while enemy_map.has(target_id):
			target_id = "%s_%d" % [base_id, suffix]
			suffix += 1

	var prev_en: Dictionary = enemy_map.get(target_id, {})
	var en_sprite_path: String = str(enemy_data.get("sprite_path", prev_en.get("sprite_path", ""))).strip_edges()
	var en_base_id: String = str(enemy_data.get("base_enemy_id", prev_en.get("base_enemy_id", ""))).strip_edges()
	var clean := _normalize_enemy({
		"id": target_id,
		"name": enemy_data.get("name", ""),
		"description": enemy_data.get("description", ""),
		"category": enemy_data.get("category", ""),
		"archetype": enemy_data.get("archetype", ""),
		"faction_group": enemy_data.get("faction_group", ""),
		"element": enemy_data.get("element", "FIRE"),
		"enemy_type": enemy_data.get("enemy_type", prev_en.get("enemy_type", "NORMAL")),
		"enemy_tier": enemy_data.get("enemy_tier", prev_en.get("enemy_tier", "")),
		"max_hp": enemy_data.get("max_hp", 50),
		"ad": enemy_data.get("ad", enemy_data.get("atk", 12)),
		"ap": enemy_data.get("ap", enemy_data.get("atk", 12)),
		"atk": enemy_data.get("atk", maxi(int(enemy_data.get("ad", 12)), int(enemy_data.get("ap", 12)))),
		"damage_type": enemy_data.get("damage_type", "AD"),
		"def": enemy_data.get("def", 6),
		"speed": enemy_data.get("speed", 12),
		"attack_interval": enemy_data.get("attack_interval", 1.0),
		"passive_skill_ids": enemy_data.get("passive_skill_ids", []),
		"active_skill_ids": enemy_data.get("active_skill_ids", []),
		"allowed_seasons": enemy_data.get("allowed_seasons", ["ALL"]),
		"sprite_path": en_sprite_path,
		"base_enemy_id": en_base_id,
		"tint_color": enemy_data.get("tint_color", ""),
		"palette_swapped": bool(enemy_data.get("palette_swapped", false)),
		"min_difficulty": float(enemy_data.get("min_difficulty", 1.0)),
		"max_difficulty": float(enemy_data.get("max_difficulty", 99.0)),
		"boss_config": enemy_data.get("boss_config", prev_en.get("boss_config", {}) if get_enemy_tier(enemy_data) == "BOSS" else {}),
	})

	var replaced: bool = false
	for i in range(enemies.size()):
		if str(enemies[i].get("id", "")) == target_id:
			enemies[i] = clean
			replaced = true
			break
	if not replaced:
		enemies.append(clean)

	if _write_enemies_file():
		reload_all_data()
		return target_id
	return ""


func delete_enemy(enemy_id: String) -> bool:
	var idx: int = -1
	for i in range(enemies.size()):
		if str(enemies[i].get("id", "")) == enemy_id:
			idx = i
			break
	if idx == -1:
		return false
	enemies.remove_at(idx)
	if _write_enemies_file():
		reload_all_data()
		return true
	return false


func _write_enemies_file() -> bool:
	var serialized: Array = []
	for e in enemies:
		var row: Dictionary = {
			"id": str(e.get("id", "")),
			"name": str(e.get("name", "")),
			"description": str(e.get("description", "")),
			"category": str(e.get("category", "MONSTER")),
			"archetype": str(e.get("archetype", "SWARMER")),
			"faction_group": str(e.get("faction_group", "MONSTER")),
			"element": str(e.get("element", "FIRE")),
			"enemy_type": str(e.get("enemy_type", "NORMAL")),
			"enemy_tier": get_enemy_tier(e),
			"max_hp": int(e.get("max_hp", 50)),
			"ad": int(e.get("ad", e.get("atk", 12))),
			"ap": int(e.get("ap", e.get("atk", 12))),
			"atk": int(e.get("atk", 12)),
			"damage_type": str(e.get("damage_type", "AD")),
			"def": int(e.get("def", 6)),
			"speed": int(e.get("speed", 12)),
			"attack_interval": float(e.get("attack_interval", 1.0)),
			"passive_skill_ids": e.get("passive_skill_ids", []),
			"active_skill_ids": e.get("active_skill_ids", []),
			"allowed_seasons": e.get("allowed_seasons", ["ALL"]),
			"tint_color": str(e.get("tint_color", "")),
			"palette_swapped": bool(e.get("palette_swapped", false)),
			"min_difficulty": float(e.get("min_difficulty", 1.0)),
			"max_difficulty": float(e.get("max_difficulty", 99.0)),
		}
		var sp: String = str(e.get("sprite_path", "")).strip_edges()
		if not sp.is_empty():
			row["sprite_path"] = sp
		var bid: String = str(e.get("base_enemy_id", "")).strip_edges()
		if not bid.is_empty():
			row["base_enemy_id"] = bid
		var raw_bcfg: Variant = e.get("boss_config", {})
		if get_enemy_tier(e) == "BOSS" or (typeof(raw_bcfg) == TYPE_DICTIONARY and not (raw_bcfg as Dictionary).is_empty()):
			row["boss_config"] = normalize_boss_config(raw_bcfg)
		serialized.append(row)
	return _write_json_file(get_enemies_file_path(), {"version": 2, "enemies": serialized})


## 기본 적 아키타입을 복제해 8속성 색상 틴트와 속성별 접두사/패시브를 자동 부여한 팔레트 스왑 변종 생성
func create_palette_swapped_enemy(base_enemy_or_id: Variant, target_element: String, save_to_pool: bool = false) -> Dictionary:
	var base_tpl: Dictionary = {}
	if typeof(base_enemy_or_id) == TYPE_STRING:
		base_tpl = get_enemy(str(base_enemy_or_id))
	elif typeof(base_enemy_or_id) == TYPE_DICTIONARY:
		base_tpl = base_enemy_or_id as Dictionary
	if base_tpl.is_empty():
		return {}

	var elem_id: String = target_element.strip_edges().to_upper()
	if not PALETTE_ELEMENT_MODS.has(elem_id):
		elem_id = "FIRE"
	var mod: Dictionary = PALETTE_ELEMENT_MODS[elem_id]
	var elem_col: Color = get_element_color(elem_id)

	var clone: Dictionary = base_tpl.duplicate(true)
	var base_id: String = str(base_tpl.get("base_enemy_id", base_tpl.get("id", "enemy")))
	var base_name: String = str(base_tpl.get("name", "적 유닛"))
	# 기존 접두사가 붙어 있으면 제거 후 새 속성 접두사 적용
	for el_k in PALETTE_ELEMENT_MODS:
		var pfx: String = str(PALETTE_ELEMENT_MODS[el_k]["prefix"]) + " "
		if base_name.begins_with(pfx):
			base_name = base_name.substr(pfx.length())
			break

	var new_id: String = "%s_%s" % [base_id, elem_id.to_lower()]
	var p_skills: Array[String] = []
	for sid in clone.get("passive_skill_ids", []):
		var s_str: String = str(sid).strip_edges()
		if not s_str.is_empty() and not s_str.begins_with("skill_palette_"):
			p_skills.append(s_str)
	var mod_skill: String = str(mod.get("skill_id", ""))
	if not mod_skill.is_empty() and not p_skills.has(mod_skill):
		p_skills.append(mod_skill)

	clone["id"] = new_id
	clone["base_enemy_id"] = base_id
	clone["name"] = "%s %s" % [str(mod["prefix"]), base_name]
	clone["element"] = elem_id
	clone["tint_color"] = elem_col.to_html(false)
	clone["palette_swapped"] = true
	clone["max_hp"] = maxi(10, roundi(float(base_tpl.get("max_hp", 50)) * float(mod["hp_mult"])))
	clone["ad"] = maxi(3, roundi(float(base_tpl.get("ad", base_tpl.get("atk", 12))) * float(mod["atk_mult"])))
	clone["ap"] = maxi(3, roundi(float(base_tpl.get("ap", base_tpl.get("atk", 12))) * float(mod["atk_mult"])))
	clone["atk"] = maxi(int(clone["ad"]), int(clone["ap"]))
	clone["def"] = maxi(0, int(base_tpl.get("def", 6)) + int(mod["def_add"]))
	clone["speed"] = maxi(2, roundi(float(base_tpl.get("speed", 12)) * float(mod["spd_mult"])))
	clone["passive_skill_ids"] = p_skills
	var orig_desc: String = str(base_tpl.get("description", ""))
	clone["description"] = "[%s 속성 변종] %s" % [get_element_name(elem_id), orig_desc]

	var normalized: Dictionary = _normalize_enemy(clone)
	normalized["base_enemy_id"] = base_id
	if save_to_pool:
		var saved_id: String = save_enemy(normalized, new_id if enemy_map.has(new_id) else "")
		if not saved_id.is_empty():
			return get_enemy(saved_id)
	return normalized


# ==========================================
# 커스텀 타워 데이터 (data/towers.json)
# ==========================================
func load_towers() -> void:
	towers.clear()
	tower_map.clear()

	var data: Dictionary = _load_json_dict_with_fallback(TOWERS_FILE, "towers")
	if data.is_empty():
		return

	var raw_list: Variant = data.get("towers", [])
	if typeof(raw_list) != TYPE_ARRAY:
		return

	for item in raw_list:
		if typeof(item) != TYPE_DICTIONARY:
			continue
		var norm: Dictionary = _normalize_tower(item)
		towers.append(norm)
		tower_map[norm["id"]] = norm


func _normalize_tower(raw: Dictionary) -> Dictionary:
	var t_id: String = str(raw.get("id", "")).strip_edges()
	if t_id.is_empty():
		t_id = "tower_%d" % Time.get_unix_time_from_system()
	var scope: String = str(raw.get("target_scope", "SINGLE_FRONT")).strip_edges().to_upper()
	if not TOWER_SCOPES.has(scope):
		scope = "SINGLE_FRONT"
	var role: String = str(raw.get("tower_role", "ALL_ALLIES" if scope == "ALL_ALLIES" else "ATTACK")).strip_edges().to_upper()
	if not TOWER_ROLES.has(role):
		role = "ATTACK"
	var cost_in: Variant = raw.get("build_cost", {})
	var cost_dict: Dictionary = cost_in if typeof(cost_in) == TYPE_DICTIONARY else {}
	return {
		"id": t_id,
		"name": str(raw.get("name", "커스텀 타워")),
		"description": str(raw.get("description", "")),
		"element": str(raw.get("element", "FIRE")).strip_edges().to_upper(),
		"tower_role": role,
		"atk": maxi(0, int(raw.get("atk", 20))),
		"attack_interval": maxf(0.3, float(raw.get("attack_interval", 1.5))),
		"boss_siege_bonus": clampf(float(raw.get("boss_siege_bonus", 0.0)), 0.0, 2.0),
		"target_scope": scope,
		"on_hit_effect_id": str(raw.get("on_hit_effect_id", "")).strip_edges(),
		"support_heal": maxi(0, int(raw.get("support_heal", 0))),
		"support_shield": maxi(0, int(raw.get("support_shield", 0))),
		"wall_repair": maxi(0, int(raw.get("wall_repair", 0))),
		"build_cost": {
			"wood": maxi(0, int(cost_dict.get("wood", 0))),
			"stone": maxi(0, int(cost_dict.get("stone", 0))),
			"materials": maxi(0, int(cost_dict.get("materials", 20))),
			"gold": maxi(0, int(cost_dict.get("gold", 30))),
		},
		"sprite_path": str(raw.get("sprite_path", "")).strip_edges(),
	}


func get_tower(tower_id: String) -> Dictionary:
	return tower_map.get(tower_id, {})


func save_tower(tower_data: Dictionary, existing_id: String = "") -> String:
	ensure_data_directories()
	var target_id: String = existing_id.strip_edges()
	if target_id.is_empty():
		var slug: String = _sanitize_filename(str(tower_data.get("name", "")))
		target_id = "tower_" + slug if not slug.is_empty() else "tower_%d" % Time.get_unix_time_from_system()
		var suffix: int = 2
		var base_id: String = target_id
		while tower_map.has(target_id):
			target_id = "%s_%d" % [base_id, suffix]
			suffix += 1

	var prev_tw: Dictionary = tower_map.get(target_id, {})
	var tw_sprite_path: String = str(tower_data.get("sprite_path", prev_tw.get("sprite_path", ""))).strip_edges()
	var clean := _normalize_tower({
		"id": target_id,
		"name": tower_data.get("name", ""),
		"description": tower_data.get("description", ""),
		"element": tower_data.get("element", "FIRE"),
		"tower_role": tower_data.get("tower_role", "ATTACK"),
		"atk": tower_data.get("atk", 20),
		"attack_interval": tower_data.get("attack_interval", 1.5),
		"boss_siege_bonus": float(tower_data.get("boss_siege_bonus", prev_tw.get("boss_siege_bonus", 0.0))),
		"target_scope": tower_data.get("target_scope", "SINGLE_FRONT"),
		"on_hit_effect_id": tower_data.get("on_hit_effect_id", ""),
		"support_heal": tower_data.get("support_heal", 0),
		"support_shield": tower_data.get("support_shield", 0),
		"wall_repair": tower_data.get("wall_repair", 0),
		"build_cost": tower_data.get("build_cost", {"wood": 0, "stone": 0, "materials": 20, "gold": 30}),
		"sprite_path": tw_sprite_path,
	})

	var replaced: bool = false
	for i in range(towers.size()):
		if str(towers[i].get("id", "")) == target_id:
			towers[i] = clean
			replaced = true
			break
	if not replaced:
		towers.append(clean)

	if _write_towers_file():
		reload_all_data()
		return target_id
	return ""


func delete_tower(tower_id: String) -> bool:
	var idx: int = -1
	for i in range(towers.size()):
		if str(towers[i].get("id", "")) == tower_id:
			idx = i
			break
	if idx == -1:
		return false
	towers.remove_at(idx)
	if _write_towers_file():
		reload_all_data()
		return true
	return false


func _write_towers_file() -> bool:
	var serialized: Array = []
	for t in towers:
		var row: Dictionary = {
			"id": str(t.get("id", "")),
			"name": str(t.get("name", "")),
			"description": str(t.get("description", "")),
			"element": str(t.get("element", "FIRE")),
			"tower_role": str(t.get("tower_role", "ATTACK")),
			"atk": int(t.get("atk", 20)),
			"attack_interval": float(t.get("attack_interval", 1.5)),
			"target_scope": str(t.get("target_scope", "SINGLE_FRONT")),
			"on_hit_effect_id": str(t.get("on_hit_effect_id", "")),
			"build_cost": t.get("build_cost", {}),
		}
		var tsp: String = str(t.get("sprite_path", "")).strip_edges()
		if not tsp.is_empty():
			row["sprite_path"] = tsp
		if int(t.get("support_heal", 0)) > 0:
			row["support_heal"] = int(t["support_heal"])
		if int(t.get("support_shield", 0)) > 0:
			row["support_shield"] = int(t["support_shield"])
		if int(t.get("wall_repair", 0)) > 0:
			row["wall_repair"] = int(t["wall_repair"])
		var bsb: float = float(t.get("boss_siege_bonus", 0.0))
		if bsb > 0.001:
			row["boss_siege_bonus"] = snappedf(bsb, 0.01)
		serialized.append(row)
	return _write_json_file(get_towers_file_path(), {"version": 1, "towers": serialized})


# ==========================================
# 연구소 기술 트리 (data/research.json)
# ==========================================
func get_named_source_label(source_id: String) -> String:
	return NAMED_SOURCE_LABELS.get(source_id.strip_edges().to_upper(), "비네임드 (일반)")


func load_researches() -> void:
	researches.clear()
	research_map.clear()

	var data: Dictionary = _load_json_dict_with_fallback(RESEARCH_FILE, "researches")
	if data.is_empty():
		return
	var raw_list: Variant = data.get("researches", [])
	if typeof(raw_list) != TYPE_ARRAY:
		return
	for item in raw_list:
		if typeof(item) != TYPE_DICTIONARY:
			continue
		var normalized := _normalize_research(item)
		researches.append(normalized)
		research_map[normalized["id"]] = normalized


func _normalize_research(raw: Dictionary) -> Dictionary:
	var r_id: String = str(raw.get("id", "")).strip_edges()
	if r_id.is_empty():
		r_id = "res_%d" % Time.get_unix_time_from_system()
	var cost_in: Variant = raw.get("cost", {})
	var cost_dict: Dictionary = cost_in if typeof(cost_in) == TYPE_DICTIONARY else {}
	var tower_ids: Array[String] = []
	for tid in raw.get("unlock_tower_ids", []):
		var ts: String = str(tid).strip_edges()
		if not ts.is_empty():
			tower_ids.append(ts)
	var equip_ids: Array[String] = []
	for eid in raw.get("unlock_equip_ids", []):
		var es: String = str(eid).strip_edges()
		if not es.is_empty():
			equip_ids.append(es)
	var raw_pb: Variant = raw.get("passive_bonuses", {})
	var pb_in: Dictionary = raw_pb if typeof(raw_pb) == TYPE_DICTIONARY else {}
	var clean_pb: Dictionary = {}
	for k in ["farm_yield_bonus", "mill_yield_bonus", "tower_atk_bonus", "tower_haste_bonus", "wall_auto_repair", "dungeon_vision_bonus", "fatigue_reduce_bonus", "max_mana_pct_bonus", "mana_regen_bonus", "deploy_cost_bonus"]:
		if pb_in.has(k):
			var v: float = float(pb_in[k])
			if not is_zero_approx(v):
				clean_pb[k] = v
	return {
		"id": r_id,
		"name": str(raw.get("name", "이름 없는 연구")),
		"description": str(raw.get("description", "")),
		"duration_days": clampi(int(raw.get("duration_days", 1)), 1, 14),
		"cost": {
			"gold": maxi(0, int(cost_dict.get("gold", 25))),
			"materials": maxi(0, int(cost_dict.get("materials", 15))),
		},
		"prerequisite_id": str(raw.get("prerequisite_id", "")).strip_edges(),
		"unlock_tower_ids": tower_ids,
		"unlock_equip_ids": equip_ids,
		"passive_bonuses": clean_pb,
		"repeatable": bool(raw.get("repeatable", false)),
		"max_level": clampi(int(raw.get("max_level", 1)), 1, 20),
	}


func get_research(research_id: String) -> Dictionary:
	return research_map.get(research_id, {})


func save_research(res_data: Dictionary, existing_id: String = "") -> String:
	ensure_data_directories()
	var target_id: String = existing_id.strip_edges()
	if target_id.is_empty():
		var slug: String = _sanitize_filename(str(res_data.get("name", "")))
		target_id = "res_" + slug if not slug.is_empty() else "res_%d" % Time.get_unix_time_from_system()
		var suffix: int = 2
		var base_id: String = target_id
		while research_map.has(target_id):
			target_id = "%s_%d" % [base_id, suffix]
			suffix += 1

	var clean := _normalize_research({
		"id": target_id,
		"name": res_data.get("name", ""),
		"description": res_data.get("description", ""),
		"duration_days": int(res_data.get("duration_days", 1)),
		"cost": res_data.get("cost", {"gold": 25, "materials": 15}),
		"prerequisite_id": str(res_data.get("prerequisite_id", "")),
		"unlock_tower_ids": res_data.get("unlock_tower_ids", []),
		"unlock_equip_ids": res_data.get("unlock_equip_ids", []),
		"passive_bonuses": res_data.get("passive_bonuses", {}),
		"repeatable": bool(res_data.get("repeatable", false)),
		"max_level": int(res_data.get("max_level", 1)),
	})
	var replaced: bool = false
	for i in range(researches.size()):
		if str(researches[i].get("id", "")) == target_id:
			researches[i] = clean
			replaced = true
			break
	if not replaced:
		researches.append(clean)
	if _write_researches_file():
		reload_all_data()
		return target_id
	return ""


func delete_research(research_id: String) -> bool:
	var idx: int = -1
	for i in range(researches.size()):
		if str(researches[i].get("id", "")) == research_id:
			idx = i
			break
	if idx == -1:
		return false
	researches.remove_at(idx)
	if _write_researches_file():
		reload_all_data()
		return true
	return false


func _write_researches_file() -> bool:
	var serialized: Array = []
	for r in researches:
		var item: Dictionary = {
			"id": r["id"],
			"name": r["name"],
			"description": r["description"],
			"duration_days": r["duration_days"],
			"cost": r["cost"],
			"prerequisite_id": r["prerequisite_id"],
			"unlock_tower_ids": r["unlock_tower_ids"],
			"unlock_equip_ids": r["unlock_equip_ids"],
		}
		var pb: Dictionary = r.get("passive_bonuses", {})
		if not pb.is_empty():
			item["passive_bonuses"] = pb
		if bool(r.get("repeatable", false)):
			item["repeatable"] = true
			item["max_level"] = int(r.get("max_level", 5))
		serialized.append(item)
	return _write_json_file(get_research_file_path(), {"version": 1, "researches": serialized})


func get_required_research_for_tower(tower_id: String) -> String:
	for res in researches:
		if (res.get("unlock_tower_ids", []) as Array).has(tower_id):
			return str(res.get("id", ""))
	return ""


func get_required_research_for_equip(equip_id: String) -> String:
	for res in researches:
		if (res.get("unlock_equip_ids", []) as Array).has(equip_id):
			return str(res.get("id", ""))
	return ""


# ==========================================
# 소비 아이템/포션 데이터 (data/items.json)
# ==========================================
func get_item_type_label(item_type: String) -> String:
	return ITEM_TYPE_LABELS.get(item_type.strip_edges().to_upper(), item_type)


func load_items() -> void:
	items.clear()
	item_map.clear()

	var data: Dictionary = _load_json_dict_with_fallback(ITEMS_FILE, "items")
	if data.is_empty():
		return
	var raw_list: Variant = data.get("items", [])
	if typeof(raw_list) != TYPE_ARRAY:
		return
	for raw_item in raw_list:
		if typeof(raw_item) != TYPE_DICTIONARY:
			continue
		var norm := _normalize_item(raw_item)
		items.append(norm)
		item_map[norm["id"]] = norm


func _normalize_item(raw: Dictionary) -> Dictionary:
	var i_id: String = str(raw.get("id", "")).strip_edges()
	if i_id.is_empty():
		i_id = "item_%d" % Time.get_unix_time_from_system()
	var itype: String = str(raw.get("item_type", "HEAL_HP")).strip_edges().to_upper()
	if not ITEM_TYPES.has(itype):
		itype = "HEAL_HP"
	var scope: String = str(raw.get("target_scope", "SINGLE_ALLY")).strip_edges().to_upper()
	if not ITEM_SCOPES.has(scope):
		scope = "SINGLE_ALLY"
	var cost_in: Variant = raw.get("buy_cost", {})
	var cost_dict: Dictionary = cost_in if typeof(cost_in) == TYPE_DICTIONARY else {}
	return {
		"id": i_id,
		"name": str(raw.get("name", "이름 없는 아이템")),
		"description": str(raw.get("description", "")),
		"rarity": normalize_rarity(raw.get("rarity", "N")),
		"item_type": itype,
		"target_scope": scope,
		"power": float(raw.get("power", 30.0)),
		"duration": maxi(1, int(raw.get("duration", 1))),
		"usable_in_combat": bool(raw.get("usable_in_combat", true)),
		"usable_in_dungeon": bool(raw.get("usable_in_dungeon", false)),
		"buy_cost": {
			"gold": maxi(0, int(cost_dict.get("gold", 15))),
		},
		"icon_path": str(raw.get("icon_path", "")).strip_edges(),
	}


func get_item(item_id: String) -> Dictionary:
	return item_map.get(item_id, {})


func save_item(item_data: Dictionary, existing_id: String = "") -> String:
	ensure_data_directories()
	var target_id: String = existing_id.strip_edges()
	if target_id.is_empty():
		var slug: String = _sanitize_filename(str(item_data.get("name", "")))
		target_id = "item_" + slug if not slug.is_empty() else "item_%d" % Time.get_unix_time_from_system()
		var suffix: int = 2
		var base_id: String = target_id
		while item_map.has(target_id):
			target_id = "%s_%d" % [base_id, suffix]
			suffix += 1

	var prev_it: Dictionary = item_map.get(target_id, {})
	var it_icon_path: String = str(item_data.get("icon_path", prev_it.get("icon_path", ""))).strip_edges()
	var clean := _normalize_item({
		"id": target_id,
		"name": item_data.get("name", ""),
		"description": item_data.get("description", ""),
		"rarity": item_data.get("rarity", "N"),
		"item_type": item_data.get("item_type", "HEAL_HP"),
		"target_scope": item_data.get("target_scope", "SINGLE_ALLY"),
		"power": item_data.get("power", 30.0),
		"duration": item_data.get("duration", 1),
		"usable_in_combat": bool(item_data.get("usable_in_combat", true)),
		"usable_in_dungeon": bool(item_data.get("usable_in_dungeon", false)),
		"buy_cost": item_data.get("buy_cost", {"gold": 15}),
		"icon_path": it_icon_path,
	})

	var replaced: bool = false
	for i in range(items.size()):
		if str(items[i].get("id", "")) == target_id:
			items[i] = clean
			replaced = true
			break
	if not replaced:
		items.append(clean)

	if _write_items_file():
		reload_all_data()
		return target_id
	return ""


func delete_item(item_id: String) -> bool:
	var idx: int = -1
	for i in range(items.size()):
		if str(items[i].get("id", "")) == item_id:
			idx = i
			break
	if idx == -1:
		return false
	items.remove_at(idx)
	if _write_items_file():
		reload_all_data()
		return true
	return false


func _write_items_file() -> bool:
	var serialized: Array = []
	for it in items:
		var row: Dictionary = {
			"id": str(it.get("id", "")),
			"name": str(it.get("name", "")),
			"description": str(it.get("description", "")),
			"rarity": str(it.get("rarity", "N")),
			"item_type": str(it.get("item_type", "HEAL_HP")),
			"target_scope": str(it.get("target_scope", "SINGLE_ALLY")),
			"power": float(it.get("power", 30.0)),
			"duration": int(it.get("duration", 1)),
			"usable_in_combat": bool(it.get("usable_in_combat", true)),
			"usable_in_dungeon": bool(it.get("usable_in_dungeon", false)),
			"buy_cost": it.get("buy_cost", {}),
		}
		var iic: String = str(it.get("icon_path", "")).strip_edges()
		if not iic.is_empty():
			row["icon_path"] = iic
		serialized.append(row)
	return _write_json_file(get_items_file_path(), {"version": 1, "items": serialized})


# ==========================================
# 종족 (Races) 데이터 드리븐 로더 (data/races.json)
# ==========================================
func _make_default_human_race() -> Dictionary:
	return {
		"id": "human",
		"name": "인간",
		"badge_color": "#9cc4e4",
		"description": "적응력과 결속력이 뛰어난 표준 종족입니다.",
		"pros_text": "획득 EXP +8% · 영지 사기 70 이상 시 전 스탯 +3%",
		"cons_text": "없음 (표준)",
		"stat_modifiers": {
			"max_hp_pct": 0.0,
			"max_mana_pct": 0.0,
			"ad_pct": 0.0,
			"ap_pct": 0.0,
			"def_pct": 0.0,
			"speed_flat": 0,
		},
		"conditional_modifiers": {
			"exp_gain_pct": 0.08,
			"high_morale_threshold": 70,
			"high_morale_all_stats_pct": 0.03,
			"ambush_chance_reduce_pct": 0.0,
			"status_resist": {},
			"gather_hunt_bonus_pct": 0.0,
			"low_hp_threshold": 0.0,
			"low_hp_dmg_bonus_pct": 0.0,
			"inn_heal_cost_pct": 0.0,
		},
		"class_group_weights": {},
	}


func _normalize_race(raw: Dictionary) -> Dictionary:
	var rid: String = str(raw.get("id", "human")).strip_edges().to_lower()
	if rid.is_empty():
		rid = "human"
	var raw_sm: Dictionary = raw.get("stat_modifiers", {}) if typeof(raw.get("stat_modifiers", {})) == TYPE_DICTIONARY else {}
	var raw_cm: Dictionary = raw.get("conditional_modifiers", {}) if typeof(raw.get("conditional_modifiers", {})) == TYPE_DICTIONARY else {}
	var raw_sr: Dictionary = raw_cm.get("status_resist", {}) if typeof(raw_cm.get("status_resist", {})) == TYPE_DICTIONARY else {}
	var clean_sr: Dictionary = {}
	for k in raw_sr:
		clean_sr[str(k).strip_edges().to_upper()] = clampf(float(raw_sr[k]), 0.0, 0.80)
	var raw_w: Dictionary = raw.get("class_group_weights", {}) if typeof(raw.get("class_group_weights", {})) == TYPE_DICTIONARY else {}
	var clean_w: Dictionary = {}
	for wk in raw_w:
		clean_w[str(wk).strip_edges()] = maxf(0.0, float(raw_w[wk]))
	return {
		"id": rid,
		"name": str(raw.get("name", rid)).strip_edges(),
		"badge_color": str(raw.get("badge_color", "#9cc4e4")).strip_edges(),
		"description": str(raw.get("description", "")).strip_edges(),
		"pros_text": str(raw.get("pros_text", "없음")).strip_edges(),
		"cons_text": str(raw.get("cons_text", "없음")).strip_edges(),
		"stat_modifiers": {
			"max_hp_pct": float(raw_sm.get("max_hp_pct", 0.0)),
			"max_mana_pct": float(raw_sm.get("max_mana_pct", 0.0)),
			"ad_pct": float(raw_sm.get("ad_pct", 0.0)),
			"ap_pct": float(raw_sm.get("ap_pct", 0.0)),
			"def_pct": float(raw_sm.get("def_pct", 0.0)),
			"speed_flat": clampi(roundi(float(raw_sm.get("speed_flat", 0))), -1, 1),
		},
		"conditional_modifiers": {
			"exp_gain_pct": float(raw_cm.get("exp_gain_pct", 0.0)),
			"high_morale_threshold": int(raw_cm.get("high_morale_threshold", 0)),
			"high_morale_all_stats_pct": float(raw_cm.get("high_morale_all_stats_pct", 0.0)),
			"ambush_chance_reduce_pct": clampf(float(raw_cm.get("ambush_chance_reduce_pct", 0.0)), 0.0, 0.50),
			"status_resist": clean_sr,
			"gather_hunt_bonus_pct": maxf(0.0, float(raw_cm.get("gather_hunt_bonus_pct", 0.0))),
			"low_hp_threshold": clampf(float(raw_cm.get("low_hp_threshold", 0.0)), 0.0, 1.0),
			"low_hp_dmg_bonus_pct": maxf(0.0, float(raw_cm.get("low_hp_dmg_bonus_pct", 0.0))),
			"inn_heal_cost_pct": float(raw_cm.get("inn_heal_cost_pct", 0.0)),
		},
		"class_group_weights": clean_w,
	}


func load_races() -> void:
	races.clear()
	race_map.clear()
	var data: Dictionary = _load_json_dict_with_fallback(RACES_FILE, "races")
	if not data.is_empty():
		for raw_r in data.get("races", []):
			if typeof(raw_r) == TYPE_DICTIONARY:
				var norm: Dictionary = _normalize_race(raw_r as Dictionary)
				races.append(norm)
				race_map[str(norm["id"])] = norm
	if not race_map.has("human"):
		var def_h: Dictionary = _make_default_human_race()
		races.insert(0, def_h)
		race_map["human"] = def_h


func normalize_race_id(raw_race: Variant) -> String:
	var rid: String = str(raw_race).strip_edges().to_lower()
	if not rid.is_empty() and race_map.has(rid):
		return rid
	return "human"


func get_race(race_id: String) -> Dictionary:
	var rid: String = normalize_race_id(race_id)
	return race_map.get(rid, _make_default_human_race())


func get_race_name(race_id: String) -> String:
	return str(get_race(race_id).get("name", "인간"))


func get_race_badge_color(race_id: String) -> Color:
	var hex_str: String = str(get_race(race_id).get("badge_color", "#9cc4e4"))
	return Color.from_string(hex_str, Color(0.61, 0.77, 0.89))


## 병과(class_group)에 어울리는 확률 분포(data/races.json의 class_group_weights)로 종족 무작위 추첨
func roll_random_race_for_class_group(class_group: String, fallback_race: String = "human") -> String:
	if races.is_empty():
		return normalize_race_id(fallback_race)
	var total_w: float = 0.0
	var weights: Array[float] = []
	for r in races:
		var w_map: Dictionary = r.get("class_group_weights", {})
		var w: float = maxf(0.0, float(w_map.get(class_group, 10.0)))
		weights.append(w)
		total_w += w
	if total_w <= 0.001:
		return normalize_race_id(fallback_race)
	var roll: float = randf() * total_w
	var acc: float = 0.0
	for i in range(races.size()):
		acc += weights[i]
		if roll <= acc:
			return str(races[i]["id"])
	return str(races[races.size() - 1]["id"])


func save_race(race_data: Dictionary, existing_id: String = "") -> String:
	ensure_data_directories()
	var target_id: String = existing_id.strip_edges().to_lower()
	if target_id.is_empty():
		var raw_id: String = str(race_data.get("id", "")).strip_edges().to_lower()
		target_id = _sanitize_filename(raw_id) if not raw_id.is_empty() else _sanitize_filename(str(race_data.get("name", "")))
		if target_id.is_empty():
			target_id = "race_%d" % Time.get_unix_time_from_system()
		var base_id: String = target_id
		var suffix: int = 2
		while race_map.has(target_id):
			target_id = "%s_%d" % [base_id, suffix]
			suffix += 1

	var merged: Dictionary = race_data.duplicate(true)
	merged["id"] = target_id
	var clean: Dictionary = _normalize_race(merged)

	var replaced: bool = false
	for i in range(races.size()):
		if str(races[i].get("id", "")) == target_id:
			races[i] = clean
			replaced = true
			break
	if not replaced:
		races.append(clean)

	if _write_races_file():
		reload_all_data()
		return target_id
	return ""


func delete_race(race_id: String) -> bool:
	var rid: String = race_id.strip_edges().to_lower()
	if rid.is_empty() or rid == "human":
		return false
	var idx: int = -1
	for i in range(races.size()):
		if str(races[i].get("id", "")) == rid:
			idx = i
			break
	if idx == -1:
		return false
	races.remove_at(idx)
	if _write_races_file():
		reload_all_data()
		return true
	return false


func _write_races_file() -> bool:
	var serialized: Array = []
	for r in races:
		serialized.append({
			"id": r["id"],
			"name": r["name"],
			"badge_color": r["badge_color"],
			"description": r["description"],
			"pros_text": r["pros_text"],
			"cons_text": r["cons_text"],
			"stat_modifiers": r["stat_modifiers"],
			"conditional_modifiers": r["conditional_modifiers"],
			"class_group_weights": r["class_group_weights"],
		})
	return _write_json_file(get_races_file_path(), {"races": serialized})


# ==========================================
# 기질 (Temperaments) 데이터 드리븐 로더 (data/temperaments.json)
# ==========================================
func _normalize_temperament(raw: Dictionary) -> Dictionary:
	var tid: String = str(raw.get("id", "")).strip_edges()
	var cat: String = str(raw.get("category", "MIXED")).strip_edges().to_upper()
	if not (cat in ["MIXED", "POSITIVE", "NEGATIVE", "VETERAN"]):
		cat = "MIXED"
	var default_origin: String = "ACQUIRED" if (cat == "VETERAN" or cat == "NEGATIVE") else "INNATE"
	var origin_type: String = str(raw.get("origin_type", default_origin)).strip_edges().to_upper()
	if not (origin_type in ["INNATE", "ACQUIRED"]):
		origin_type = default_origin
	var curable: bool = bool(raw.get("curable", origin_type == "ACQUIRED"))
	var raw_stats: Variant = raw.get("stats", {})
	var clean_stats: Dictionary = {}
	if typeof(raw_stats) == TYPE_DICTIONARY:
		for sk in (raw_stats as Dictionary):
			clean_stats[str(sk)] = float((raw_stats as Dictionary)[sk])
	var out: Dictionary = {
		"id": tid,
		"name": str(raw.get("name", tid)).strip_edges(),
		"category": cat,
		"origin_type": origin_type,
		"curable": curable,
		"incompatible_group": str(raw.get("incompatible_group", "")).strip_edges(),
		"summary": str(raw.get("summary", "")).strip_edges(),
		"stats": clean_stats,
	}
	var hint: String = str(raw.get("unlock_hint", "")).strip_edges()
	if not hint.is_empty():
		out["unlock_hint"] = hint
	return out


func load_temperaments() -> void:
	temperaments.clear()
	temperament_map.clear()
	var data: Dictionary = _load_json_dict_with_fallback(TEMPERAMENTS_FILE, "temperaments")
	if data.is_empty():
		return
	var raw_list: Variant = data.get("temperaments", [])
	if typeof(raw_list) != TYPE_ARRAY:
		return
	for raw_t in (raw_list as Array):
		if typeof(raw_t) != TYPE_DICTIONARY:
			continue
		var norm: Dictionary = _normalize_temperament(raw_t as Dictionary)
		var tid: String = str(norm.get("id", ""))
		if tid.is_empty():
			continue
		temperaments.append(norm)
		temperament_map[tid] = norm


func get_temperament(temp_id: String) -> Dictionary:
	return temperament_map.get(temp_id.strip_edges(), {})


func get_all_temperament_map() -> Dictionary:
	return temperament_map


func save_temperament(temp_data: Dictionary, existing_id: String = "") -> String:
	ensure_data_directories()
	var target_id: String = existing_id.strip_edges()
	if target_id.is_empty():
		var raw_id: String = str(temp_data.get("id", "")).strip_edges()
		target_id = _sanitize_filename(raw_id) if not raw_id.is_empty() else ("temp_" + _sanitize_filename(str(temp_data.get("name", ""))))
		if target_id.is_empty() or target_id == "temp_":
			target_id = "temp_%d" % Time.get_unix_time_from_system()
		var base_id: String = target_id
		var suffix: int = 2
		while temperament_map.has(target_id):
			target_id = "%s_%d" % [base_id, suffix]
			suffix += 1

	var merged: Dictionary = temp_data.duplicate(true)
	merged["id"] = target_id
	var clean: Dictionary = _normalize_temperament(merged)

	var replaced: bool = false
	for i in range(temperaments.size()):
		if str(temperaments[i].get("id", "")) == target_id:
			temperaments[i] = clean
			replaced = true
			break
	if not replaced:
		temperaments.append(clean)

	if _write_temperaments_file():
		reload_all_data()
		return target_id
	return ""


func delete_temperament(temp_id: String) -> bool:
	var tid: String = temp_id.strip_edges()
	if tid.is_empty():
		return false
	var idx: int = -1
	for i in range(temperaments.size()):
		if str(temperaments[i].get("id", "")) == tid:
			idx = i
			break
	if idx == -1:
		return false
	temperaments.remove_at(idx)
	if _write_temperaments_file():
		reload_all_data()
		return true
	return false


func _write_temperaments_file() -> bool:
	var serialized: Array = []
	for t in temperaments:
		var row: Dictionary = {
			"id": str(t.get("id", "")),
			"name": str(t.get("name", "")),
			"category": str(t.get("category", "MIXED")),
			"origin_type": str(t.get("origin_type", "INNATE")),
			"curable": bool(t.get("curable", false)),
			"incompatible_group": str(t.get("incompatible_group", "")),
			"summary": str(t.get("summary", "")),
			"stats": t.get("stats", {}),
		}
		var hint: String = str(t.get("unlock_hint", "")).strip_edges()
		if not hint.is_empty():
			row["unlock_hint"] = hint
		serialized.append(row)
	return _write_json_file(get_temperaments_file_path(), {"version": 1, "temperaments": serialized})


# ==========================================
# 유물 (Relics) 데이터 드리븐 로더 (data/relics.json)
# ==========================================
func get_relic_rarity_color(rarity: String) -> Color:
	var r: String = rarity.strip_edges().to_upper()
	return RELIC_RARITY_COLORS.get(r, RELIC_RARITY_COLORS["COMMON"])


func get_relic_rarity_label(rarity: String) -> String:
	var r: String = rarity.strip_edges().to_upper()
	return str(RELIC_RARITY_LABELS.get(r, r))


func get_relic_category_label(category: String) -> String:
	var c: String = category.strip_edges().to_upper()
	return str(RELIC_CATEGORY_LABELS.get(c, c))


func format_relic_effect_korean(eff: Dictionary, stacks: int = 1) -> String:
	var etype: String = str(eff.get("type", "")).strip_edges()
	var val: float = float(eff.get("value", 0.0)) * float(maxi(1, stacks))
	var info: Dictionary = RELIC_EFFECT_TYPES.get(etype, {})
	var lbl: String = str(info.get("label", etype))
	var fmt: String = str(info.get("format", "flat"))
	var unit: String = str(info.get("unit", ""))
	if fmt == "pct":
		return "%s %+.0f%%" % [lbl, val * 100.0]
	if absf(val - roundf(val)) < 0.001:
		return "%s %+d%s" % [lbl, roundi(val), (" " + unit) if not unit.is_empty() else ""]
	return "%s %+.2f%s" % [lbl, val, (" " + unit) if not unit.is_empty() else ""]


func format_relic_effects_summary(relic: Dictionary, stacks: int = 1, separator: String = " · ") -> String:
	var parts: PackedStringArray = []
	for raw_e in relic.get("effects", []):
		if typeof(raw_e) == TYPE_DICTIONARY:
			parts.append(format_relic_effect_korean(raw_e as Dictionary, stacks))
	return separator.join(parts) if not parts.is_empty() else "특수 효과 없음"


func is_relic_allowed_in_mode(relic: Dictionary, game_mode: String) -> bool:
	var scopes: Array = relic.get("mode_scope", ["ALL"])
	if scopes.is_empty() or scopes.has("ALL"):
		return true
	var mode_u: String = game_mode.strip_edges().to_upper()
	return scopes.has(mode_u)


func _normalize_relic(raw: Dictionary) -> Dictionary:
	var rid: String = str(raw.get("id", "")).strip_edges()
	var r_name: String = str(raw.get("name", rid)).strip_edges()
	if r_name.is_empty():
		r_name = rid if not rid.is_empty() else "새 유물"
	var rarity: String = str(raw.get("rarity", "COMMON")).strip_edges().to_upper()
	if not RELIC_RARITIES.has(rarity):
		rarity = "COMMON"
	var cat: String = str(raw.get("category", "DEFENSE")).strip_edges().to_upper()
	if not RELIC_CATEGORIES.has(cat):
		cat = "DEFENSE"
	var scopes_out: Array[String] = []
	var raw_scopes: Variant = raw.get("mode_scope", ["ALL"])
	if typeof(raw_scopes) == TYPE_ARRAY:
		for s in (raw_scopes as Array):
			var su: String = str(s).strip_edges().to_upper()
			if RELIC_MODE_SCOPES.has(su) and not scopes_out.has(su):
				scopes_out.append(su)
	if scopes_out.is_empty():
		scopes_out.append("ALL")
	var effs_out: Array[Dictionary] = []
	var raw_effs: Variant = raw.get("effects", [])
	if typeof(raw_effs) == TYPE_ARRAY:
		for re in (raw_effs as Array):
			if typeof(re) != TYPE_DICTIONARY:
				continue
			var ed: Dictionary = re as Dictionary
			var etype: String = str(ed.get("type", "")).strip_edges()
			if etype.is_empty():
				continue
			effs_out.append({
				"type": etype,
				"value": float(ed.get("value", 0.0)),
				"target": str(ed.get("target", "")).strip_edges(),
			})
	return {
		"id": rid,
		"name": r_name,
		"rarity": rarity,
		"category": cat,
		"mode_scope": scopes_out,
		"icon_path": str(raw.get("icon_path", "")).strip_edges(),
		"description": str(raw.get("description", "")).strip_edges(),
		"effects": effs_out,
		"stackable": bool(raw.get("stackable", false)),
		"enabled": bool(raw.get("enabled", true)),
	}


func load_relics() -> void:
	relics.clear()
	relic_map.clear()
	var data: Dictionary = _load_json_dict_with_fallback(RELICS_FILE, "relics")
	if data.is_empty():
		return
	var raw_list: Variant = data.get("relics", [])
	if typeof(raw_list) != TYPE_ARRAY:
		return
	for raw_r in (raw_list as Array):
		if typeof(raw_r) != TYPE_DICTIONARY:
			continue
		var norm: Dictionary = _normalize_relic(raw_r as Dictionary)
		var rid: String = str(norm.get("id", ""))
		if rid.is_empty():
			continue
		relics.append(norm)
		relic_map[rid] = norm


func get_relic(relic_id: String) -> Dictionary:
	return relic_map.get(relic_id.strip_edges(), {})


func save_relic(relic_data: Dictionary, existing_id: String = "") -> String:
	ensure_data_directories()
	var target_id: String = existing_id.strip_edges()
	if target_id.is_empty():
		var raw_id: String = str(relic_data.get("id", "")).strip_edges()
		target_id = _sanitize_filename(raw_id) if not raw_id.is_empty() else ("relic_" + _sanitize_filename(str(relic_data.get("name", ""))))
		if target_id.is_empty() or target_id == "relic_":
			target_id = "relic_%d" % Time.get_unix_time_from_system()
		var base_id: String = target_id
		var suffix: int = 2
		while relic_map.has(target_id):
			target_id = "%s_%d" % [base_id, suffix]
			suffix += 1

	var prev_r: Dictionary = relic_map.get(target_id, {})
	var merged: Dictionary = relic_data.duplicate(true)
	merged["id"] = target_id
	if not merged.has("icon_path") and prev_r.has("icon_path"):
		merged["icon_path"] = prev_r.get("icon_path", "")
	var clean: Dictionary = _normalize_relic(merged)

	var replaced: bool = false
	for i in range(relics.size()):
		if str(relics[i].get("id", "")) == target_id:
			relics[i] = clean
			replaced = true
			break
	if not replaced:
		relics.append(clean)

	if _write_relics_file():
		reload_all_data()
		return target_id
	return ""


func delete_relic(relic_id: String) -> bool:
	var rid: String = relic_id.strip_edges()
	if rid.is_empty():
		return false
	var idx: int = -1
	for i in range(relics.size()):
		if str(relics[i].get("id", "")) == rid:
			idx = i
			break
	if idx == -1:
		return false
	relics.remove_at(idx)
	if _write_relics_file():
		reload_all_data()
		return true
	return false


func _write_relics_file() -> bool:
	var serialized: Array = []
	for r in relics:
		serialized.append({
			"id": str(r.get("id", "")),
			"name": str(r.get("name", "")),
			"rarity": str(r.get("rarity", "COMMON")),
			"category": str(r.get("category", "DEFENSE")),
			"mode_scope": r.get("mode_scope", ["ALL"]),
			"icon_path": str(r.get("icon_path", "")),
			"description": str(r.get("description", "")),
			"effects": r.get("effects", []),
			"stackable": bool(r.get("stackable", false)),
			"enabled": bool(r.get("enabled", true)),
		})
	return _write_json_file(get_relics_file_path(), {"version": 1, "relics": serialized})


# ==========================================
# 전역 구획 지도(World Sectors) 데이터 로더 (data/world_sectors.json)
# ==========================================
func load_world_sectors() -> void:
	world_sector_tuning = {
		"large_camp_relic_guaranteed": false,
		"large_camp_relic_chance": 0.45,
		"mini_dungeon_relic_guaranteed": false,
		"mini_dungeon_relic_chance": 0.40,
		"sector_clear_relic_guaranteed": true,
		"defense_cycle_patrol_respawn_min": 1,
		"defense_cycle_patrol_respawn_max": 2,
	}
	world_sectors_by_mode.clear()
	world_hubs_by_mode.clear()
	world_sector_map.clear()

	var data: Dictionary = _load_json_dict_with_fallback(WORLD_SECTORS_FILE, "modes")
	if data.is_empty():
		return

	var raw_tuning: Variant = data.get("tuning", {})
	if typeof(raw_tuning) == TYPE_DICTIONARY:
		var td: Dictionary = raw_tuning as Dictionary
		for tk in td:
			world_sector_tuning[str(tk)] = td[tk]

	var raw_modes: Variant = data.get("modes", {})
	if typeof(raw_modes) != TYPE_DICTIONARY:
		return

	for mode_k in (raw_modes as Dictionary):
		var mk: String = str(mode_k).strip_edges().to_upper()
		var m_body: Variant = (raw_modes as Dictionary)[mode_k]
		if typeof(m_body) != TYPE_DICTIONARY:
			continue
		var m_dict: Dictionary = m_body as Dictionary

		var raw_hub: Dictionary = m_dict.get("hub", {}) if typeof(m_dict.get("hub", {})) == TYPE_DICTIONARY else {}
		var hub_pos_arr: Array = raw_hub.get("map_pos", [0.07, 0.50]) if typeof(raw_hub.get("map_pos", [])) == TYPE_ARRAY else [0.07, 0.50]
		var hub_conn: Array[String] = []
		if typeof(raw_hub.get("connected_sector_ids", [])) == TYPE_ARRAY:
			for cid in (raw_hub["connected_sector_ids"] as Array):
				var cs: String = str(cid).strip_edges()
				if not cs.is_empty() and not hub_conn.has(cs):
					hub_conn.append(cs)
		world_hubs_by_mode[mk] = {
			"id": str(raw_hub.get("id", "citadel_hub")),
			"name": str(raw_hub.get("name", "아군 성벽 (본진)")),
			"map_pos": Vector2(
				clampf(float(hub_pos_arr[0]) if hub_pos_arr.size() >= 1 else 0.07, 0.03, 0.97),
				clampf(float(hub_pos_arr[1]) if hub_pos_arr.size() >= 2 else 0.50, 0.06, 0.94)
			),
			"connected_sector_ids": hub_conn,
		}

		var norm_list: Array[Dictionary] = []
		var raw_sectors: Variant = m_dict.get("sectors", [])
		if typeof(raw_sectors) == TYPE_ARRAY:
			for raw_s in (raw_sectors as Array):
				if typeof(raw_s) != TYPE_DICTIONARY:
					continue
				var ns: Dictionary = _normalize_world_sector(raw_s as Dictionary, mk)
				if str(ns.get("id", "")).is_empty():
					continue
				norm_list.append(ns)
				world_sector_map[str(ns["id"])] = ns
		world_sectors_by_mode[mk] = norm_list


func _normalize_world_sector(raw: Dictionary, mode_key: String) -> Dictionary:
	var sid: String = str(raw.get("id", "")).strip_edges()
	var pos_arr: Array = raw.get("map_pos", [0.5, 0.5]) if typeof(raw.get("map_pos", [])) == TYPE_ARRAY else [0.5, 0.5]
	var conn_ids: Array[String] = []
	if typeof(raw.get("connected_sector_ids", [])) == TYPE_ARRAY:
		for c in (raw["connected_sector_ids"] as Array):
			var cs: String = str(c).strip_edges()
			if not cs.is_empty() and not conn_ids.has(cs):
				conn_ids.append(cs)
	var req_any: Array[String] = []
	if typeof(raw.get("unlock_requires_any", [])) == TYPE_ARRAY:
		for r in (raw["unlock_requires_any"] as Array):
			var rs: String = str(r).strip_edges()
			if not rs.is_empty() and not req_any.has(rs):
				req_any.append(rs)
	var dom_elems: Array[String] = []
	if typeof(raw.get("dominant_elements", [])) == TYPE_ARRAY:
		for el in (raw["dominant_elements"] as Array):
			var en: String = normalize_element_id(el, false)
			if not en.is_empty() and en != "NONE" and not dom_elems.has(en):
				dom_elems.append(en)
	if dom_elems.is_empty():
		dom_elems = ["EARTH", "FIRE"]
	var mini_ids: Array[String] = []
	if typeof(raw.get("mini_dungeon_ids", [])) == TYPE_ARRAY:
		for mid in (raw["mini_dungeon_ids"] as Array):
			var ms: String = str(mid).strip_edges()
			if not ms.is_empty() and not mini_ids.has(ms):
				mini_ids.append(ms)
	var drop_ids: Array[String] = []
	if typeof(raw.get("drop_equipment_ids", [])) == TYPE_ARRAY:
		for did in (raw["drop_equipment_ids"] as Array):
			var ds: String = str(did).strip_edges()
			if not ds.is_empty() and not drop_ids.has(ds):
				drop_ids.append(ds)
	var tags: Array[String] = []
	if typeof(raw.get("tags", [])) == TYPE_ARRAY:
		for tg in (raw["tags"] as Array):
			var ts: String = str(tg).strip_edges().to_upper()
			if not ts.is_empty() and not tags.has(ts):
				tags.append(ts)
	var raw_plc: Dictionary = raw.get("placement", {}) if typeof(raw.get("placement", {})) == TYPE_DICTIONARY else {}
	var raw_obj: Dictionary = raw.get("objectives", {}) if typeof(raw.get("objectives", {})) == TYPE_DICTIONARY else {}
	var raw_rew: Dictionary = raw.get("conquest_rewards", {}) if typeof(raw.get("conquest_rewards", {})) == TYPE_DICTIONARY else {}
	var raw_inc: Dictionary = raw_rew.get("daily_income", {}) if typeof(raw_rew.get("daily_income", {})) == TYPE_DICTIONARY else {}
	var clean_inc: Dictionary = {}
	for rk in raw_inc:
		var iv: int = maxi(0, int(raw_inc[rk]))
		if iv > 0:
			clean_inc[str(rk)] = iv
	var wave_tpls: Array = (raw.get("large_camp_wave_templates", []) as Array).duplicate(true) if typeof(raw.get("large_camp_wave_templates", [])) == TYPE_ARRAY else []
	var raw_env: Variant = raw.get("environment_gimmick", {})
	var env_gimmick: Dictionary = {}
	if typeof(raw_env) == TYPE_DICTIONARY and not (raw_env as Dictionary).is_empty():
		var ed: Dictionary = raw_env as Dictionary
		env_gimmick = {
			"id": str(ed.get("id", "NONE")).strip_edges().to_upper(),
			"name": str(ed.get("name", "")).strip_edges(),
			"summary": str(ed.get("summary", "")).strip_edges(),
			"threat_step_delta": clampi(int(ed.get("threat_step_delta", 0)), -2, 3),
			"supply_bonus_mult": clampf(float(ed.get("supply_bonus_mult", 1.0)), 0.5, 2.0),
		}

	var large_camp_cnt: int = clampi(int(raw_plc.get("large_camp_count", 1)), 0, 4)
	var mini_cnt: int = clampi(int(raw_plc.get("mini_dungeon_count", 1)), 0, 3)
	var has_boss: bool = bool(raw_plc.get("has_sector_boss", false))

	return {
		"id": sid,
		"mode": mode_key,
		"name": str(raw.get("name", sid)),
		"description": str(raw.get("description", "")),
		"ring": clampi(int(raw.get("ring", 1)), 1, 5),
		"is_starting_sector": bool(raw.get("is_starting_sector", false)),
		"map_pos": Vector2(
			clampf(float(pos_arr[0]) if pos_arr.size() >= 1 else 0.5, 0.05, 0.96),
			clampf(float(pos_arr[1]) if pos_arr.size() >= 2 else 0.5, 0.08, 0.92)
		),
		"connected_sector_ids": conn_ids,
		"unlock_requires_any": req_any,
		"theme": str(raw.get("theme", "외곽 전선")),
		"dominant_elements": dom_elems,
		"danger_tier": clampi(int(raw.get("danger_tier", 1)), 1, 5),
		"difficulty_bonus": maxf(0.0, float(raw.get("difficulty_bonus", 0.0))),
		"grid_width": clampi(int(raw.get("grid_width", 17)), 9, 25),
		"grid_height": clampi(int(raw.get("grid_height", 11)), 7, 19),
		"layout_style": str(raw.get("layout_style", "CONCENTRIC_CITADEL")).strip_edges().to_upper(),
		"base_dungeon_id": str(raw.get("base_dungeon_id", "dun_outer_wasteland")).strip_edges(),
		"mini_dungeon_ids": mini_ids,
		"drop_equipment_ids": drop_ids,
		"tags": tags,
		"environment_gimmick": env_gimmick,
		"large_camp_wave_templates": wave_tpls,
		"placement": {
			"large_camp_count": large_camp_cnt,
			"large_camp_waves": clampi(int(raw_plc.get("large_camp_waves", 3)), 2, 5),
			"mini_dungeon_count": mini_cnt,
			"has_sector_boss": has_boss,
			"outpost_count": clampi(int(raw_plc.get("outpost_count", 2)), 0, 6),
			"treasure_count": clampi(int(raw_plc.get("treasure_count", 3)), 1, 6),
			"supply_count": clampi(int(raw_plc.get("supply_count", 2)), 1, 5),
			"event_count": clampi(int(raw_plc.get("event_count", 3)), 1, 6),
		},
		"objectives": {
			"require_large_camps": bool(raw_obj.get("require_large_camps", large_camp_cnt > 0)),
			"require_mini_dungeons": bool(raw_obj.get("require_mini_dungeons", false)),
			"require_sector_boss": bool(raw_obj.get("require_sector_boss", has_boss)),
		},
		"conquest_rewards": {
			"daily_income": clean_inc,
			"max_deploy_cost_bonus": maxi(0, int(raw_rew.get("max_deploy_cost_bonus", 0))),
			"defense_weaken_stacks": maxi(0, int(raw_rew.get("defense_weaken_stacks", 1))),
			"offer_relic": bool(raw_rew.get("offer_relic", true)),
		},
	}


func get_world_sectors_for_mode(mode_key: String) -> Array[Dictionary]:
	var mk: String = mode_key.strip_edges().to_upper()
	if world_sectors_by_mode.has(mk):
		return world_sectors_by_mode[mk]
	if world_sectors_by_mode.has("SCENARIO_3Y"):
		return world_sectors_by_mode["SCENARIO_3Y"]
	return []


func get_world_hub_for_mode(mode_key: String) -> Dictionary:
	var mk: String = mode_key.strip_edges().to_upper()
	if world_hubs_by_mode.has(mk):
		return world_hubs_by_mode[mk]
	if world_hubs_by_mode.has("SCENARIO_3Y"):
		return world_hubs_by_mode["SCENARIO_3Y"]
	return {"id": "citadel_hub", "name": "아군 성벽 (본진)", "map_pos": Vector2(0.07, 0.50), "connected_sector_ids": []}


func get_world_sector(sector_id: String, mode_key: String = "") -> Dictionary:
	var sid: String = sector_id.strip_edges()
	if world_sector_map.has(sid):
		return world_sector_map[sid]
	if not mode_key.is_empty():
		for s in get_world_sectors_for_mode(mode_key):
			if str(s.get("id", "")) == sid:
				return s
	return {}


func get_world_sector_tuning() -> Dictionary:
	return world_sector_tuning.duplicate(true)
