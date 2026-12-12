extends Node
## 시간, 계절, 날짜(5일 주기 디펜스 데이), 3년차 6단계 시기 및 일일 페이즈 순환 관리 (Autoload: TimeManager)
## GlobalData와 연동하여 평일(내정->마을->오펜스->정산)과 디펜스 데이(내정->마을->디펜스->정산)를 순환시킵니다.

const DAYS_PER_MONTH: int = 30
const DEFENSE_INTERVAL_DAYS: int = 5
const FINAL_YEAR: int = 3
const FINAL_MONTH: int = 12
const FINAL_TOTAL_DAY: int = 360

const EVENT_STAGE_NAMES: Dictionary = {
	1: "1단계 · 개척기 (1년차 봄·여름)",
	2: "2단계 · 정착기 (1년차 가을·겨울)",
	3: "3단계 · 갈등기 (2년차 봄·여름)",
	4: "4단계 · 격변기 (2년차 가을·겨울)",
	5: "5단계 · 위기기 (3년차 봄·여름)",
	6: "6단계 · 결전기 (3년차 가을·겨울~)",
}

const ROGUELIKE_EVENT_STAGE_NAMES: Dictionary = {
	1: "1단계 · 초반 개척 (1~20일 · 봄)",
	2: "2단계 · 전선 확장 (21~40일 · 봄~여름)",
	3: "3단계 · 중반 격전 (41~60일 · 여름)",
	4: "4단계 · 가을 공세 (61~80일 · 가을)",
	5: "5단계 · 겨울 위기 (81~100일 · 가을~겨울)",
	6: "6단계 · 최후 결전 (101~120일 · 겨울)",
}

enum Season {
	SPRING,
	SUMMER,
	AUTUMN,
	WINTER,
}

const SEASON_NAMES: Dictionary = {
	Season.SPRING: "봄",
	Season.SUMMER: "여름",
	Season.AUTUMN: "가을",
	Season.WINTER: "겨울",
}

const PHASE_NAMES: Dictionary = {
	GlobalData.GamePhase.MANAGEMENT: "내정",
	GlobalData.GamePhase.TOWN: "마을 관리",
	GlobalData.GamePhase.DUNGEON: "오펜스",
	GlobalData.GamePhase.DEFENSE: "디펜스",
	GlobalData.GamePhase.SETTLEMENT: "정산",
}

# --- 시그널 ---
signal date_changed(year: int, season: Season, day_of_month: int)
signal season_changed(new_season: Season)
signal time_updated()

# --- 시간 상태 ---
var current_year: int = 1
var current_month: int = 1
var current_season: Season = Season.SPRING
var current_day_of_month: int = 1


func _ready() -> void:
	_apply_starting_phase_for_today()


## 5일 주기(5, 10, 15, 20, 25, 30일)이면 디펜스 데이로 판별합니다.
func is_defense_day(day: int = current_day_of_month) -> bool:
	return day > 0 and (day % DEFENSE_INTERVAL_DAYS) == 0


## 현재 게임 모드(3년차 시나리오 360일 / 1년차 로그라이크 120일)의 최종 결전 디펜스 데이 여부를 반환합니다.
func is_final_battle_day() -> bool:
	if GlobalData.is_endless_mode or GlobalData.victory_achieved:
		return false
	var target_year: int = GlobalData.get_target_final_year()
	var target_total_day: int = GlobalData.get_target_final_day()
	var is_target_last_day: bool = (
		current_year == target_year
		and current_season == Season.WINTER
		and current_day_of_month == DAYS_PER_MONTH
	)
	var is_past_final_def: bool = (GlobalData.current_day >= target_total_day and is_defense_day())
	return is_target_last_day or is_past_final_def


## 현재 진행 시기를 총 6단계(1~6)로 반환합니다.
## - 3년차 시나리오: 2개월 단위 (1~12월 → 1~6단계)
## - 1년차 로그라이크: 20일 단위 압축 (1~120일 → 1~6단계, 후반 던전·고등급 장비·이벤트 정상 해금)
func get_event_stage(month: int = -1) -> int:
	if month < 0 and GlobalData != null and GlobalData.is_roguelike_mode():
		return clampi(floori(float(maxi(1, GlobalData.current_day) - 1) / 20.0) + 1, 1, 6)
	var eff_month: int = current_month if month < 0 else month
	return clampi(floori(float(maxi(1, eff_month) - 1) / 2.0) + 1, 1, 6)


func get_event_stage_label(stage: int = -1) -> String:
	var s: int = get_event_stage() if stage < 1 else clampi(stage, 1, 6)
	if GlobalData != null and GlobalData.is_roguelike_mode():
		return str(ROGUELIKE_EVENT_STAGE_NAMES.get(s, "%d단계 · 원정" % s))
	return str(EVENT_STAGE_NAMES.get(s, "%d단계" % s))


func get_event_scale_multiplier(stage: int = -1) -> float:
	var s: int = get_event_stage() if stage < 1 else clampi(stage, 1, 6)
	return 1.0 + float(s - 1) * 0.25


## 다음 디펜스 데이까지 남은 일수를 반환합니다. (오늘이 디펜스 데이면 0)
func get_days_until_defense(from_day: int = current_day_of_month) -> int:
	for offset in range(DAYS_PER_MONTH + 1):
		var d: int = ((from_day - 1 + offset) % DAYS_PER_MONTH) + 1
		if is_defense_day(d):
			return offset
	return 0


func get_season_name(season: Season = current_season) -> String:
	return SEASON_NAMES.get(season, "봄")


func get_season_key(season: Season = current_season) -> String:
	match season:
		Season.SUMMER:
			return "SUMMER"
		Season.AUTUMN:
			return "AUTUMN"
		Season.WINTER:
			return "WINTER"
		_:
			return "SPRING"


## 총 경과 일수(1일차 시작)를 반환합니다.
func get_total_days() -> int:
	return maxi(1, GlobalData.current_day)


## 연차·계절별 적 스탯 스케일링 배율 및 환경 특성을 반환합니다.
## (달력 경과에 따른 기본 성장 배율과 초반 역상수 보정은 GlobalData.get_effective_difficulty_mult()가 담당합니다.)
func get_season_enemy_multipliers() -> Dictionary:
	var eff_text: String = GlobalData.format_effective_difficulty_text()
	match current_season:
		Season.SUMMER:
			return {
				"hp": 1.08,
				"atk": 1.10,
				"def": 1.00,
				"speed": 1.10,
				"bonus_effect": "BURN",
				"trait_label": "여름 열파 (계절 HP×1.08, ATK×1.10, 속도+10% / 실효 %s / 화상 특성)" % eff_text,
			}
		Season.AUTUMN:
			return {
				"hp": 1.14,
				"atk": 1.14,
				"def": 1.10,
				"speed": 1.06,
				"bonus_effect": "DEF_DOWN",
				"trait_label": "가을 침공 (계절 HP×1.14, ATK×1.14, DEF×1.10 / 실효 %s / 파쇄 특성)" % eff_text,
			}
		Season.WINTER:
			return {
				"hp": 1.22,
				"atk": 1.18,
				"def": 1.18,
				"speed": 1.00,
				"bonus_effect": "SLOW",
				"trait_label": "겨울 혹한 (계절 HP×1.22, ATK×1.18, DEF×1.18 / 실효 %s / 빙결 감속)" % eff_text,
			}
		_:
			return {
				"hp": 1.00,
				"atk": 1.00,
				"def": 1.00,
				"speed": 1.00,
				"bonus_effect": "",
				"trait_label": "봄 평온 (실효 난이도 %s)" % eff_text,
			}


func get_phase_name(phase: GlobalData.GamePhase = GlobalData.current_phase) -> String:
	return PHASE_NAMES.get(phase, "알 수 없음")


## 현재 날짜의 페이즈 흐름을 반환합니다. (UI 표시용)
func get_today_flow_text() -> String:
	if is_defense_day():
		return "내정 → 마을 관리 → 디펜스 → 정산"
	return "내정 → 마을 관리 → 오펜스 → 정산"


## 다음 페이즈로 순환합니다. 정산 이후에는 다음 날로 넘어갑니다.
func advance_phase() -> void:
	var phase: GlobalData.GamePhase = GlobalData.current_phase

	match phase:
		GlobalData.GamePhase.MANAGEMENT:
			GlobalData.set_phase(GlobalData.GamePhase.TOWN)
		GlobalData.GamePhase.TOWN:
			if is_defense_day():
				GlobalData.set_phase(GlobalData.GamePhase.DEFENSE)
			else:
				GlobalData.set_phase(GlobalData.GamePhase.DUNGEON)
		GlobalData.GamePhase.DUNGEON:
			GlobalData.set_phase(GlobalData.GamePhase.SETTLEMENT)
		GlobalData.GamePhase.DEFENSE:
			# 5일 주기 디펜스 종료 시 구획 시야·구조물·점령 상태는 영속 유지하고 빈 경로에만 잔당 순찰대를 소수 리스폰
			GlobalData.refresh_world_sectors_after_defense()
			GlobalData.set_phase(GlobalData.GamePhase.SETTLEMENT)
		GlobalData.GamePhase.SETTLEMENT:
			_start_next_day()
		_:
			GlobalData.set_phase(GlobalData.GamePhase.MANAGEMENT)

	time_updated.emit()


func _start_next_day() -> void:
	current_day_of_month += 1
	if current_day_of_month > DAYS_PER_MONTH:
		current_day_of_month = 1
		current_month += 1
		var next_season_idx: int = (int(current_season) + 1) % Season.size()
		if next_season_idx == 0:
			current_year += 1
		current_season = next_season_idx as Season
		season_changed.emit(current_season)

	GlobalData.advance_day()
	_apply_starting_phase_for_today()
	date_changed.emit(current_year, current_season, current_day_of_month)


func _apply_starting_phase_for_today() -> void:
	GlobalData.set_phase(GlobalData.GamePhase.MANAGEMENT)


func reset_time() -> void:
	current_year = 1
	current_month = 1
	current_season = Season.SPRING
	current_day_of_month = 1
	GlobalData.reset_game()
	_apply_starting_phase_for_today()
	date_changed.emit(current_year, current_season, current_day_of_month)
	season_changed.emit(current_season)
	time_updated.emit()
