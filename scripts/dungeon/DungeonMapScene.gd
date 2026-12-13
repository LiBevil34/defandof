extends Control
## 이중 던전 탐험 씬 (DungeonMapScene)
## 1) FIELD_GRID (대형 외곽 그리드 맵): 안개(Fog of War)를 걷어내며 1칸씩 이동
##    - 이동 1칸당 맵 위협도 증가 및 파티 영웅 직군별 이동 피로도 누적
##    - 특수 타일: OUTPOST(전초기지 - 다음 디펜스 약화), SUPPLY(보급), EVENT(?), MINI_DUNGEON_PORTAL(미니 파밍 던전 입구), EXIT(귀환)
## 2) MINI_ROGUE (분기형 미니 파밍 던전): 포탈 진입 시 4~5단계 갈림길 트리 생성
##    - 노드 타입: BATTLE, ELITE, MYSTERY(?), CAMP(식량 소모 피로 회복), TREASURE(드랍 장비 파밍), BOSS(클리어 시 외곽 귀환)

signal combat_requested(is_boss: bool, atk_bonus: int, hp_bonus: int, is_elite: bool, encounter_type: String)
signal combat_threat_prepared(enemy_stat_mult: float, threat_level: int)
signal return_to_town_requested()

@export var managed_externally: bool = false

enum ExploreMode {
	SECTOR_OVERMAP,
	FIELD_GRID,
	MINI_ROGUE,
}

enum DungeonLayoutStyle {
	CONCENTRIC_CITADEL,
	RANDOM_CHAMBERS,
	CORRIDOR_MAZE,
}

const LAYOUT_STYLE_LABELS: Dictionary = {
	DungeonLayoutStyle.CONCENTRIC_CITADEL: "1형·동심원 성채",
	DungeonLayoutStyle.RANDOM_CHAMBERS: "2형·변칙 외곽",
	DungeonLayoutStyle.CORRIDOR_MAZE: "3형·3면봉쇄 미로",
}

enum FieldTileType {
	START,
	EMPTY,
	WALL,
	OUTPOST,
	SUPPLY,
	TREASURE,
	EVENT,
	MINI_DUNGEON_PORTAL,
	BOSS,
	EXIT,
	TRAP,
	GATHER,
	SHRINE,
	VAULT,
	SAFE_ZONE,
	LARGE_CAMP,
}

enum RogueRoomType {
	START,
	BATTLE,
	ELITE,
	MYSTERY,
	CAMP,
	TREASURE,
	BOSS,
}

const FIELD_TILE_LABELS: Dictionary = {
	FieldTileType.START: "출발 거점",
	FieldTileType.EMPTY: "황무지 통로",
	FieldTileType.WALL: "바위 장벽",
	FieldTileType.OUTPOST: "전초기지",
	FieldTileType.SUPPLY: "보급 지점",
	FieldTileType.TREASURE: "보물 상자",
	FieldTileType.EVENT: "? 조우",
	FieldTileType.MINI_DUNGEON_PORTAL: "미니 던전",
	FieldTileType.BOSS: "외곽 보스방",
	FieldTileType.EXIT: "귀환 포탈",
	FieldTileType.TRAP: "함정 구역",
	FieldTileType.GATHER: "자원 채집지",
	FieldTileType.SHRINE: "고대의 제단",
	FieldTileType.VAULT: "비밀 보관고",
	FieldTileType.SAFE_ZONE: "안전지대(결계)",
	FieldTileType.LARGE_CAMP: "대형 야영지",
}

const FIELD_TILE_COLORS: Dictionary = {
	FieldTileType.START: Color(0.20, 0.42, 0.48, 1.0),
	FieldTileType.EMPTY: Color(0.18, 0.21, 0.25, 1.0),
	FieldTileType.WALL: Color(0.09, 0.10, 0.12, 1.0),
	FieldTileType.OUTPOST: Color(0.65, 0.24, 0.24, 1.0),
	FieldTileType.SUPPLY: Color(0.24, 0.52, 0.34, 1.0),
	FieldTileType.TREASURE: Color(0.76, 0.56, 0.16, 1.0),
	FieldTileType.EVENT: Color(0.46, 0.34, 0.62, 1.0),
	FieldTileType.MINI_DUNGEON_PORTAL: Color(0.68, 0.44, 0.16, 1.0),
	FieldTileType.BOSS: Color(0.62, 0.18, 0.72, 1.0),
	FieldTileType.EXIT: Color(0.22, 0.54, 0.68, 1.0),
	FieldTileType.TRAP: Color(0.68, 0.28, 0.22, 1.0),
	FieldTileType.GATHER: Color(0.26, 0.56, 0.30, 1.0),
	FieldTileType.SHRINE: Color(0.30, 0.50, 0.74, 1.0),
	FieldTileType.VAULT: Color(0.72, 0.48, 0.22, 1.0),
	FieldTileType.SAFE_ZONE: Color(0.16, 0.56, 0.88, 1.0),
	FieldTileType.LARGE_CAMP: Color(0.86, 0.24, 0.14, 1.0),
}

const ENTRY_DIR_LABELS: Dictionary = {
	"NORTH": "북쪽 관문",
	"SOUTH": "남쪽 관문",
	"WEST": "서쪽 관문",
	"EAST": "동쪽 관문",
}
const FIELD_TILE_W: int = 114
const FIELD_TILE_H: int = 78
const FIELD_TILE_SEP: int = 6
const DRAG_THRESHOLD_PX: float = 10.0

const ROGUE_ROOM_NAMES: Dictionary = {
	RogueRoomType.START: "입구",
	RogueRoomType.BATTLE: "일반 전투",
	RogueRoomType.ELITE: "정예 전투",
	RogueRoomType.MYSTERY: "? 이벤트",
	RogueRoomType.CAMP: "야영지",
	RogueRoomType.TREASURE: "보물 상자",
	RogueRoomType.BOSS: "중간보스",
}

const ROGUE_ROOM_COLORS: Dictionary = {
	RogueRoomType.START: Color(0.18, 0.45, 0.52, 1.0),
	RogueRoomType.BATTLE: Color(0.65, 0.24, 0.24, 1.0),
	RogueRoomType.ELITE: Color(0.76, 0.32, 0.18, 1.0),
	RogueRoomType.MYSTERY: Color(0.46, 0.32, 0.62, 1.0),
	RogueRoomType.CAMP: Color(0.20, 0.54, 0.34, 1.0),
	RogueRoomType.TREASURE: Color(0.75, 0.58, 0.16, 1.0),
	RogueRoomType.BOSS: Color(0.54, 0.20, 0.68, 1.0),
}

const COLOR_FOG := Color(0.08, 0.09, 0.11, 0.95)
const COLOR_PLAYER_TILE := Color(0.24, 0.62, 0.80, 1.0)
const COLOR_CLEARED_TILE := Color(0.16, 0.22, 0.20, 0.92)
const COLOR_NODE_LOCKED := Color(0.20, 0.21, 0.25, 0.85)
const COLOR_NODE_CLEARED := Color(0.16, 0.24, 0.20, 0.85)
const COLOR_NODE_CURRENT := Color(0.24, 0.58, 0.72, 1.0)
const COLOR_LINE_DEFAULT := Color(0.35, 0.38, 0.45, 0.8)
const COLOR_LINE_AVAILABLE := Color(0.95, 0.80, 0.30, 1.0)
const COLOR_LINE_TRAVELED := Color(0.35, 0.85, 0.55, 0.95)
const NODE_SIZE := Vector2(198, 96)
const CALENDAR_SCENE: PackedScene = preload("res://scenes/ui/CalendarOverlay.tscn")

@onready var bg_rect: ColorRect = %BgRect
@onready var canvas_bg: ColorRect = %CanvasBg
@onready var map_root: Control = %MapRoot
@onready var title_label: Label = %TitleLabel
@onready var mode_badge_label: Label = %ModeBadgeLabel
@onready var threat_label: Label = %ThreatLabel
@onready var buff_label: Label = %BuffLabel
@onready var status_label: Label = %StatusLabel
@onready var overmap_button: Button = %OvermapButton
@onready var explore_detail_button: Button = %ExploreDetailButton
@onready var minimap_toggle_button: Button = %MinimapToggleButton
@onready var field_camp_button: Button = %FieldCampButton
@onready var dungeon_bag_button: Button = %DungeonBagButton
@onready var calendar_button: Button = %CalendarButton
@onready var center_camera_button: Button = %CenterCameraButton
@onready var return_button: Button = %ReturnButton

@onready var map_canvas: Control = %MapCanvas
@onready var field_pan_container: Control = %FieldPanContainer
@onready var field_grid: GridContainer = %FieldGrid
@onready var rogue_layer: Control = %RogueLayer
@onready var lines_layer: Control = %LinesLayer
@onready var nodes_layer: Control = %NodesLayer
@onready var sector_overmap_layer: Control = %SectorOvermapLayer
@onready var overmap_lines_layer: Control = %OvermapLinesLayer
@onready var overmap_nodes_layer: Control = %OvermapNodesLayer
@onready var party_status_hbox: HBoxContainer = %PartyStatusHBox

@onready var bag_overlay: ColorRect = %BagOverlay
@onready var bag_hero_hbox: HBoxContainer = %BagHeroHBox
@onready var bag_items_vbox: VBoxContainer = %BagItemsVBox
@onready var bag_status_label: Label = %BagStatusLabel
@onready var bag_close_button: Button = %BagCloseButton

@onready var event_overlay: ColorRect = %EventOverlay
@onready var event_title_label: Label = %EventTitleLabel
@onready var event_desc_label: Label = %EventDescLabel
@onready var event_choices_vbox: VBoxContainer = %EventChoicesVBox
@onready var event_confirm_button: Button = %EventConfirmButton

@onready var offense_scene: Control = %OffenseScene

var _mode: ExploreMode = ExploreMode.SECTOR_OVERMAP
var _active_sector_id: String = ""
var _active_sector_tpl: Dictionary = {}
var _overmap_node_views: Dictionary = {}
var _pending_battle_context: Dictionary = {}
var _pending_post_relic_conquest: Dictionary = {}
var _active_field_dungeon: Dictionary = {}
var _active_mini_dungeon: Dictionary = {}

# FIELD_GRID 상태
var _grid_width: int = 19
var _grid_height: int = 13
var _layout_style: DungeonLayoutStyle = DungeonLayoutStyle.CONCENTRIC_CITADEL
var _entry_direction: String = "WEST"
var _field_tiles: Dictionary = {} # Vector2i -> Dictionary
var _field_buttons: Dictionary = {} # Vector2i -> Button
var _player_pos: Vector2i = Vector2i(0, 6)
var _prev_field_pos: Vector2i = Vector2i(-1, -1)
var _active_portal_pos: Vector2i = Vector2i(-1, -1)
var _threat_level: int = 0
var _ambush_cooldown_steps: int = 0

# 터치·마우스 드래그 패닝 상태
var _is_dragging: bool = false
var _drag_moved: bool = false
var _drag_start_pos: Vector2 = Vector2.ZERO
var _drag_start_grid_pos: Vector2 = Vector2.ZERO
var _suppress_tile_click: bool = false
var _bag_target_hero_uid: int = -1
var _bag_mode: String = "ITEMS" # "ITEMS" | "FORMATION" | "EQUIP"
var _bag_tabs_hbox: HBoxContainer = null
var _bag_tab_buttons: Dictionary = {}
var _preview_fast_travel_path: Array[Vector2i] = []
var _calendar_modal: Control = null
var _explore_detail_overlay: ColorRect = null
var _explore_detail_body_label: Label = null

# MINI_ROGUE 상태
var _rogue_nodes: Array[Dictionary] = []
var _rogue_node_views: Dictionary = {}
var _rogue_edges: Array[Dictionary] = []
var _rogue_current_id: int = 0
var _prev_rogue_node_id: int = -1
var _rogue_cleared_ids: Array[int] = []
var _rogue_traveled_edges: Array[Vector2i] = []

# 공용 런 상태
var _awaiting_modal: bool = false
var _run_atk_bonus: int = 0
var _run_hp_bonus: int = 0
var _run_spd_bonus: int = 0
var _pending_combat_context: String = "" # "OUTPOST", "FIELD_BOSS", "AMBUSH", "ROGUE_BATTLE", "ROGUE_ELITE", "ROGUE_BOSS"
var _pending_combat_target_pos: Vector2i = Vector2i(-1, -1)
var _pending_rogue_target_id: int = -1
var _pending_boss_story_emit: Dictionary = {}
var _debug_reveal_all: bool = false
var _void_tile_style: StyleBoxEmpty = StyleBoxEmpty.new()
var _map_zoom: float = 1.0
var _minimap_panel: PanelContainer = null
var _minimap_canvas: Control = null
var _minimap_zoom_label: Label = null
var _minimap_visible: bool = true

const MIN_MAP_ZOOM: float = 0.6
const MAX_MAP_ZOOM: float = 1.2
const MAP_ZOOM_STEP: float = 0.1

const BLIND_SPECIAL_TYPES: Array[int] = [
	FieldTileType.OUTPOST,
	FieldTileType.SUPPLY,
	FieldTileType.TREASURE,
	FieldTileType.EVENT,
	FieldTileType.MINI_DUNGEON_PORTAL,
	FieldTileType.TRAP,
	FieldTileType.GATHER,
	FieldTileType.SHRINE,
	FieldTileType.VAULT,
]


func _ready() -> void:
	AssetManager.apply_backdrop(bg_rect, "dungeon_bg", Color(0.08, 0.10, 0.16), Color(0.04, 0.05, 0.08), 0.03)
	AssetManager.apply_backdrop(canvas_bg, "dungeon_canvas_bg", Color(0.09, 0.11, 0.16), Color(0.05, 0.06, 0.09), 0.05)
	GlobalData.phase_changed.connect(_on_phase_changed)
	GlobalData.roster_changed.connect(_on_state_updated)
	GlobalData.resources_changed.connect(_on_state_updated)
	GlobalData.party_presets_changed.connect(_on_state_updated)
	GlobalData.relics_changed.connect(_refresh_dungeon_relic_bar)
	DataManager.data_reloaded.connect(_on_data_reloaded)

	overmap_button.pressed.connect(_on_overmap_button_pressed)
	explore_detail_button.pressed.connect(_open_explore_detail_overlay)
	threat_label.gui_input.connect(_on_header_summary_gui_input)
	buff_label.gui_input.connect(_on_header_summary_gui_input)
	dungeon_bag_button.pressed.connect(_open_bag_overlay)
	calendar_button.pressed.connect(_on_calendar_button_pressed)
	center_camera_button.pressed.connect(_center_camera_on_player)
	_calendar_modal = CALENDAR_SCENE.instantiate()
	add_child(_calendar_modal)
	GlobalData.register_blocking_overlay(event_overlay)
	GlobalData.register_blocking_overlay(bag_overlay)
	_build_explore_detail_overlay()
	_build_minimap_overlay()
	bag_close_button.pressed.connect(_close_bag_overlay)
	minimap_toggle_button.pressed.connect(_toggle_minimap_visible)
	field_camp_button.pressed.connect(_open_field_camp_modal)
	return_button.pressed.connect(_on_return_button_pressed)
	event_confirm_button.pressed.connect(_close_modal)
	map_canvas.resized.connect(_on_map_canvas_resized)
	field_pan_container.resized.connect(_on_pan_container_resized)
	offense_scene.map_return_requested.connect(_on_offense_return_requested)
	if offense_scene.has_signal("retreat_requested"):
		offense_scene.retreat_requested.connect(_on_offense_retreat_requested)
	var header_panel: PanelContainer = get_node_or_null("MapRoot/HeaderPanel") as PanelContainer
	if header_panel != null:
		header_panel.add_theme_stylebox_override("panel", AssetManager.make_panel_style(Color(0.08, 0.10, 0.16, 0.96), AssetManager.COL_BORDER_GOLD, 8, 2, 0))
	_build_dungeon_relic_bar()
	AssetManager.style_cta_button(overmap_button, "gold", 6)
	AssetManager.style_cta_button(explore_detail_button, "slate", 6)
	AssetManager.style_cta_button(minimap_toggle_button, "slate", 6)
	AssetManager.style_cta_button(field_camp_button, "emerald", 6)
	AssetManager.style_cta_button(dungeon_bag_button, "emerald", 6)
	AssetManager.style_cta_button(calendar_button, "azure", 6)
	AssetManager.style_cta_button(center_camera_button, "azure", 6)
	AssetManager.style_cta_button(return_button, "gold", 6)

	bag_overlay.visible = false

	if GlobalData.current_phase == GlobalData.GamePhase.DUNGEON or get_tree().current_scene == self:
		generate_new_map(false)


func _on_phase_changed(new_phase: GlobalData.GamePhase) -> void:
	if new_phase == GlobalData.GamePhase.DUNGEON:
		generate_new_map(false)


func _on_data_reloaded() -> void:
	if GlobalData.current_phase == GlobalData.GamePhase.DUNGEON:
		_refresh_all_ui()


func _on_state_updated(_arg = null) -> void:
	if is_node_ready():
		_refresh_party_hud()
		_refresh_header_labels()
		_refresh_dungeon_relic_bar()


var _dungeon_relic_bar_hbox: HBoxContainer = null


func _build_dungeon_relic_bar() -> void:
	var hdr_vb: Node = get_node_or_null("MapRoot/HeaderPanel/HeaderMargin/HeaderVBox")
	if hdr_vb is VBoxContainer and _dungeon_relic_bar_hbox == null:
		var r_scroll := ScrollContainer.new()
		r_scroll.name = "DungeonRelicBarScroll"
		r_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		r_scroll.custom_minimum_size = Vector2(0, 32)
		r_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		r_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
		r_scroll.follow_focus = false
		_dungeon_relic_bar_hbox = HBoxContainer.new()
		_dungeon_relic_bar_hbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_dungeon_relic_bar_hbox.add_theme_constant_override("separation", 6)
		r_scroll.add_child(_dungeon_relic_bar_hbox)
		hdr_vb.add_child(r_scroll)
		_refresh_dungeon_relic_bar()


func _refresh_dungeon_relic_bar() -> void:
	if _dungeon_relic_bar_hbox != null and is_instance_valid(_dungeon_relic_bar_hbox):
		GlobalData.populate_relic_hud_bar(_dungeon_relic_bar_hbox, "없음")


func _on_return_button_pressed() -> void:
	if _awaiting_modal:
		return
	if _mode == ExploreMode.MINI_ROGUE:
		_show_choice_modal(
			"미니 던전 철수",
			"현재 미니 파밍 던전을 중단하고 어떻게 하시겠습니까?",
			[
				{"label": "구획 그리드 지도로 후퇴", "action": _on_retreat_to_field_grid},
				{"label": "마을(정산)로 완전히 귀환", "action": _on_confirm_return_to_town},
				{"label": "탐험 계속", "action": _close_modal},
			]
		)
		return
	if _mode == ExploreMode.FIELD_GRID:
		_save_field_state_to_global()
		_show_choice_modal(
			"구획 탐사 귀환 / 이동",
			"현재 구획의 시야·격파 기록은 영구 유지됩니다.\n전역 구획 지도로 돌아가 다른 구획을 살피거나, 오늘 탐험을 마치고 마을로 귀환할 수 있습니다.",
			[
				{"label": "🗺 전역 구획 지도로 돌아가기", "action": _on_confirm_go_to_overmap},
				{"label": "🏰 마을(정산)로 귀환", "action": _on_confirm_return_to_town},
				{"label": "현재 구획 계속 탐사", "action": _close_modal},
			]
		)
		return
	_finish_dungeon_expedition()


func _on_confirm_go_to_overmap() -> void:
	_close_modal()
	_open_sector_overmap()


func _on_overmap_button_pressed() -> void:
	if _awaiting_modal or bag_overlay.visible or offense_scene.visible:
		return
	if _mode == ExploreMode.MINI_ROGUE:
		_set_status("미니 던전 내부에서는 먼저 [귀환]으로 구획 그리드에 복귀한 뒤 전역 지도를 열 수 있습니다.")
		return
	if _mode == ExploreMode.FIELD_GRID:
		_save_field_state_to_global()
		_open_sector_overmap()
	elif _mode == ExploreMode.SECTOR_OVERMAP:
		var target_sid: String = _active_sector_id if not _active_sector_id.is_empty() else GlobalData.selected_sector_id
		if not target_sid.is_empty():
			_enter_world_sector(target_sid, false)


func _on_retreat_to_field_grid() -> void:
	_mode = ExploreMode.FIELD_GRID
	GlobalData.clear_active_mini_dungeon_state()
	_sync_active_dungeon_difficulty_bonus()
	_close_modal()
	_set_status("외곽 그리드로 철수했습니다.")
	_refresh_all_ui()


func _on_confirm_return_to_town() -> void:
	_close_modal()
	if _consume_pending_post_relic_conquest(_finish_dungeon_expedition):
		return
	_finish_dungeon_expedition()


func _finish_dungeon_expedition() -> void:
	if managed_externally:
		return_to_town_requested.emit()
	elif GlobalData.current_phase == GlobalData.GamePhase.DUNGEON:
		TimeManager.advance_phase()


## 전멸/귀환/리셋 시 던전 씬 내부 런타임 상태를 깔끔히 초기화합니다.
func reset_expedition_runtime_state() -> void:
	_mode = ExploreMode.SECTOR_OVERMAP
	_awaiting_modal = false
	_pending_combat_context = ""
	_pending_combat_target_pos = Vector2i(-1, -1)
	_pending_rogue_target_id = -1
	_pending_battle_context.clear()
	_pending_post_relic_conquest.clear()
	_pending_boss_story_emit.clear()
	_active_portal_pos = Vector2i(-1, -1)
	_is_dragging = false
	_drag_moved = false
	_suppress_tile_click = false
	_map_zoom = 1.0
	if is_node_ready():
		field_grid.scale = Vector2.ONE
		if _minimap_zoom_label != null:
			_minimap_zoom_label.text = "100%"
		event_overlay.visible = false
		bag_overlay.visible = false
		_clear_modal_choices()


func _flush_pending_boss_story_emit() -> void:
	if _pending_boss_story_emit.is_empty():
		return
	var payload: Dictionary = _pending_boss_story_emit.duplicate(true)
	_pending_boss_story_emit.clear()
	if not GlobalData.is_roguelike_mode():
		GlobalData.boss_defeated_for_story.emit(
			str(payload.get("dungeon_id", "")),
			int(payload.get("boss_count", 0))
		)


# ==========================================
# 맵 생성 / 복원 (FIELD_GRID 디펜스 주기 유지)
# ==========================================
func generate_new_map(force_regenerate: bool = false) -> void:
	if GlobalData.dungeon_expedition_failed_today and not force_regenerate:
		reset_expedition_runtime_state()
		_finish_dungeon_expedition()
		return

	reset_expedition_runtime_state()
	var header_panel: PanelContainer = get_node_or_null("MapRoot/HeaderPanel") as PanelContainer
	if header_panel != null:
		header_panel.add_theme_stylebox_override("panel", AssetManager.make_panel_style(Color(0.08, 0.10, 0.16, 0.96), AssetManager.COL_BORDER_GOLD, 8, 2, 0))
	_build_dungeon_relic_bar()
	AssetManager.style_cta_button(minimap_toggle_button, "slate", 6)
	AssetManager.style_cta_button(field_camp_button, "emerald", 6)
	AssetManager.style_cta_button(dungeon_bag_button, "emerald", 6)
	AssetManager.style_cta_button(calendar_button, "azure", 6)
	AssetManager.style_cta_button(center_camera_button, "azure", 6)
	AssetManager.style_cta_button(return_button, "gold", 6)

	bag_overlay.visible = false
	offense_scene.visible = false
	map_root.visible = true
	AssetManager.style_cta_button(overmap_button, "gold", 6)

	GlobalData.ensure_world_sector_state(force_regenerate)

	# 진행 중인 미니 던전이 있으면 해당 구획과 미니 던전으로 즉시 복원
	if not force_regenerate and not GlobalData.active_mini_dungeon_state.is_empty():
		var act_sid: String = str(GlobalData.world_sector_state.get("active_sector_id", GlobalData.selected_sector_id))
		if not act_sid.is_empty() and _enter_world_sector(act_sid, true):
			if _restore_mini_rogue_state_from_global():
				_sync_active_dungeon_difficulty_bonus()
				_set_status("이전 미니 던전(%s) 탐사 이어서 진행!" % str(_active_mini_dungeon.get("name", "지하 유적")))
				_refresh_all_ui()
				return

	# 기본 진입은 상위 2단 [전역 구획 지도 (Sector Overmap)] 표시
	_open_sector_overmap()


func _build_field_grid() -> void:
	var sec_plc: Dictionary = _active_sector_tpl.get("placement", {}) if not _active_sector_tpl.is_empty() else {}
	var has_sector_boss: bool = bool(sec_plc.get("has_sector_boss", true))
	_grid_width = clampi(int(_active_sector_tpl.get("grid_width", _active_field_dungeon.get("grid_width", 19))), 5, 29)
	_grid_height = clampi(int(_active_sector_tpl.get("grid_height", _active_field_dungeon.get("grid_height", 13))), 4, 21)
	_field_tiles.clear()
	_field_buttons.clear()

	# 구획별 지정 레이아웃 스타일 우선 반영, 미지정 시 3종 중 무작위 선택
	var req_style: String = str(_active_sector_tpl.get("layout_style", "")).strip_edges().to_upper()
	match req_style:
		"CONCENTRIC_CITADEL":
			_layout_style = DungeonLayoutStyle.CONCENTRIC_CITADEL
		"RANDOM_CHAMBERS":
			_layout_style = DungeonLayoutStyle.RANDOM_CHAMBERS
		"CORRIDOR_MAZE":
			_layout_style = DungeonLayoutStyle.CORRIDOR_MAZE
		_:
			var styles_all: Array[DungeonLayoutStyle] = [
				DungeonLayoutStyle.CONCENTRIC_CITADEL,
				DungeonLayoutStyle.RANDOM_CHAMBERS,
				DungeonLayoutStyle.CORRIDOR_MAZE,
			]
			_layout_style = styles_all[randi() % styles_all.size()]

	# 동·서·남·북 4방향 중 무작위 진입 루트 선택
	var dirs_all: Array[String] = ["NORTH", "SOUTH", "WEST", "EAST"]
	_entry_direction = dirs_all[randi() % dirs_all.size()]
	var start_pos: Vector2i = _pick_perimeter_start_pos(_entry_direction)
	_player_pos = start_pos

	# 구획 주 속성 우선 사용 -> 다음 디펜스 예상 속성에도 반영
	var dominant_elems: Array[String] = []
	var sec_elems: Variant = _active_sector_tpl.get("dominant_elements", [])
	if typeof(sec_elems) == TYPE_ARRAY and not (sec_elems as Array).is_empty():
		for se in (sec_elems as Array):
			var se_s: String = str(se).strip_edges().to_upper()
			if not se_s.is_empty() and not dominant_elems.has(se_s):
				dominant_elems.append(se_s)
	if dominant_elems.is_empty():
		var season_key: String = TimeManager.get_season_key()
		var season_enemies: Array[Dictionary] = DataManager.get_enemies_for_context(season_key, "", [], GlobalData.is_rebellion_humanoid_preferred())
		var elem_pool: Array[String] = []
		for e in season_enemies:
			var el: String = str(e.get("element", "")).strip_edges().to_upper()
			if not el.is_empty() and not elem_pool.has(el):
				elem_pool.append(el)
		if elem_pool.is_empty():
			elem_pool = ["FIRE", "EARTH"]
		elem_pool.shuffle()
		for i in range(mini(2, elem_pool.size())):
			dominant_elems.append(elem_pool[i])
	GlobalData.set_upcoming_defense_elements(dominant_elems)

	for y in range(_grid_height):
		for x in range(_grid_width):
			var pos := Vector2i(x, y)
			_field_tiles[pos] = {
				"pos": pos,
				"type": FieldTileType.WALL,
				"revealed": false,
				"cleared": false,
				"visited": false,
				"boss_defeated": false,
				"locked_wall": false,
				"identity_known": true,
				"scout_rolled": false,
				"ambush_armed": false,
				"safe_rest_used": false,
				"element": dominant_elems[randi() % dominant_elems.size()],
				"mini_dungeon_id": "",
				"camp_waves": 3,
			}

	var gen_info: Dictionary = {}
	match _layout_style:
		DungeonLayoutStyle.CONCENTRIC_CITADEL:
			gen_info = _generate_concentric_citadel_layout(start_pos)
		DungeonLayoutStyle.RANDOM_CHAMBERS:
			gen_info = _generate_random_chambers_layout(start_pos)
		DungeonLayoutStyle.CORRIDOR_MAZE:
			gen_info = _generate_corridor_maze_layout(start_pos)

	var exit_pos: Vector2i = gen_info.get("exit_pos", Vector2i(_grid_width - 1, int(_grid_height / 2)))
	var approach_pos: Vector2i = gen_info.get("approach_pos", exit_pos)

	# 시작점 및 귀환 포탈(보스 구획이면 진보스 수호, 일반/중간 구획이면 안전 귀환 포탈)
	_field_tiles[start_pos]["type"] = FieldTileType.START
	_field_tiles[start_pos]["cleared"] = true
	_field_tiles[start_pos]["visited"] = true
	_field_tiles[start_pos]["locked_wall"] = false
	_field_tiles[exit_pos]["type"] = FieldTileType.EXIT
	_field_tiles[exit_pos]["boss_defeated"] = not has_sector_boss
	_field_tiles[exit_pos]["cleared"] = not has_sector_boss
	_field_tiles[exit_pos]["locked_wall"] = false

	_ensure_path_bfs(start_pos, approach_pos)
	_ensure_path_bfs(start_pos, exit_pos)

	# BFS로 도달 가능한 EMPTY 타일만 수집해 구획 배치 규칙(LARGE_CAMP / MINI_DUNGEON / OUTPOST 등) 반영
	var visited_map: Dictionary = _run_bfs_from(start_pos)
	var candidates: Array[Vector2i] = []
	for k in visited_map:
		var p: Vector2i = k
		if p != start_pos and p != exit_pos and int(_field_tiles[p]["type"]) == FieldTileType.EMPTY:
			candidates.append(p)
	candidates.shuffle()

	var area_ratio: float = clampf(float(_grid_width * _grid_height) / 247.0, 0.85, 1.25)
	var target_special_budget: int = clampi(roundi(28.0 * area_ratio), 22, 34)
	var lc_count: int = int(sec_plc.get("large_camp_count", 1))
	var lc_waves: int = clampi(int(sec_plc.get("large_camp_waves", 3)), 2, 5)
	var md_count: int = int(sec_plc.get("mini_dungeon_count", 1))
	var op_count: int = int(sec_plc.get("outpost_count", clampi(roundi(3.0 * area_ratio), 2, 4)))
	var tr_count: int = int(sec_plc.get("treasure_count", clampi(roundi(4.0 * area_ratio), 3, 5)))
	var sp_count: int = int(sec_plc.get("supply_count", clampi(roundi(3.0 * area_ratio), 2, 4)))
	var ev_count: int = int(sec_plc.get("event_count", clampi(roundi(3.0 * area_ratio), 2, 4)))

	var assign_plan: Array[Dictionary] = [
		{"type": FieldTileType.LARGE_CAMP, "count": lc_count},
		{"type": FieldTileType.MINI_DUNGEON_PORTAL, "count": md_count},
		{"type": FieldTileType.OUTPOST, "count": op_count},
		{"type": FieldTileType.TREASURE, "count": tr_count},
		{"type": FieldTileType.SUPPLY, "count": sp_count},
		{"type": FieldTileType.EVENT, "count": ev_count},
		{"type": FieldTileType.TRAP, "count": clampi(roundi(2.0 * area_ratio), 2, 3)},
		{"type": FieldTileType.GATHER, "count": clampi(roundi(2.0 * area_ratio), 2, 3)},
		{"type": FieldTileType.SHRINE, "count": 1},
		{"type": FieldTileType.VAULT, "count": 1},
	]
	var mini_portal_pool: Array[Dictionary] = []
	var sec_mini_ids: Variant = _active_sector_tpl.get("mini_dungeon_ids", [])
	if typeof(sec_mini_ids) == TYPE_ARRAY:
		for mid in (sec_mini_ids as Array):
			var md_tpl: Dictionary = DataManager.get_dungeon(str(mid))
			if not md_tpl.is_empty():
				mini_portal_pool.append(md_tpl)
	if mini_portal_pool.is_empty():
		mini_portal_pool = _pick_matching_dungeons("MINI_ROGUE")

	var mini_portal_cursor: int = 0
	var blocked_vaults: Dictionary = {}
	var total_placed_specials: int = 0
	for entry in assign_plan:
		if total_placed_specials >= target_special_budget:
			break
		var t_type: FieldTileType = entry["type"]
		var cnt: int = mini(int(entry["count"]), target_special_budget - total_placed_specials)
		var placed: int = 0
		var idx: int = candidates.size() - 1
		while placed < cnt and idx >= 0:
			var p: Vector2i = candidates[idx]
			idx -= 1
			if t_type == FieldTileType.VAULT:
				if p == approach_pos or not _is_exit_reachable_blocking(start_pos, exit_pos, blocked_vaults, p):
					continue
				blocked_vaults[p] = true
			candidates.erase(p)
			_field_tiles[p]["type"] = t_type
			if t_type == FieldTileType.LARGE_CAMP:
				_field_tiles[p]["camp_waves"] = lc_waves
				_field_tiles[p]["identity_known"] = true
			elif t_type == FieldTileType.MINI_DUNGEON_PORTAL:
				var bound_mini_id: String = ""
				if not mini_portal_pool.is_empty():
					var picked_mini: Dictionary = mini_portal_pool[mini_portal_cursor % mini_portal_pool.size()]
					mini_portal_cursor += 1
					bound_mini_id = str(picked_mini.get("id", ""))
				elif not _active_mini_dungeon.is_empty():
					bound_mini_id = str(_active_mini_dungeon.get("id", ""))
				_field_tiles[p]["mini_dungeon_id"] = bound_mini_id
			# 척후병·시야 패시브가 없으면 미확인 특수 구역은 '? 미확인 구역'으로 은닉 (대형야영지는 핵심 목표로 즉시 식별)
			if BLIND_SPECIAL_TYPES.has(int(t_type)):
				_field_tiles[p]["identity_known"] = false
			placed += 1
			total_placed_specials += 1

	_reveal_around(_player_pos)
	_create_field_grid_buttons()


func _pick_perimeter_start_pos(dir_key: String) -> Vector2i:
	match dir_key:
		"NORTH":
			return Vector2i(randi_range(1, maxi(1, _grid_width - 2)), 0)
		"SOUTH":
			return Vector2i(randi_range(1, maxi(1, _grid_width - 2)), _grid_height - 1)
		"EAST":
			return Vector2i(_grid_width - 1, randi_range(1, maxi(1, _grid_height - 2)))
		_:
			return Vector2i(0, randi_range(1, maxi(1, _grid_height - 2)))


## 1형: 중앙에 출구(보스·귀환포탈)가 있고 성벽 고리가 층층이 중심을 감싸는 구조
func _generate_concentric_citadel_layout(start_pos: Vector2i) -> Dictionary:
	_carve_empty_rect(0, 0, _grid_width, _grid_height)
	var center := Vector2i(int(_grid_width / 2), int(_grid_height / 2))

	# 외곽에서 중심으로 들어가는 동심원 성벽 고리(margin = 2, 4, 6...) 생성
	var max_margin: int = int(mini(_grid_width, _grid_height) / 2) - 1
	var margin: int = 2
	var gate_side_idx: int = randi() % 4
	while margin <= max_margin:
		var left: int = margin
		var right: int = _grid_width - 1 - margin
		var top: int = margin
		var bottom: int = _grid_height - 1 - margin
		if right - left < 2 or bottom - top < 2:
			break

		for x in range(left, right + 1):
			_set_tile_type_if_valid(Vector2i(x, top), FieldTileType.WALL)
			_set_tile_type_if_valid(Vector2i(x, bottom), FieldTileType.WALL)
		for y in range(top, bottom + 1):
			_set_tile_type_if_valid(Vector2i(left, y), FieldTileType.WALL)
			_set_tile_type_if_valid(Vector2i(right, y), FieldTileType.WALL)

		# 층마다 다른 방향(어긋난 성문 2곳)에 2칸 폭 관문 개방
		for g in range(2):
			var side: int = (gate_side_idx + g * 2) % 4
			match side:
				0: # 북측 성문
					var gx: int = randi_range(left + 1, maxi(left + 1, right - 1))
					_set_tile_type_if_valid(Vector2i(gx, top), FieldTileType.EMPTY)
					if gx + 1 < right:
						_set_tile_type_if_valid(Vector2i(gx + 1, top), FieldTileType.EMPTY)
				1: # 동측 성문
					var gy: int = randi_range(top + 1, maxi(top + 1, bottom - 1))
					_set_tile_type_if_valid(Vector2i(right, gy), FieldTileType.EMPTY)
					if gy + 1 < bottom:
						_set_tile_type_if_valid(Vector2i(right, gy + 1), FieldTileType.EMPTY)
				2: # 남측 성문
					var gx: int = randi_range(left + 1, maxi(left + 1, right - 1))
					_set_tile_type_if_valid(Vector2i(gx, bottom), FieldTileType.EMPTY)
					if gx + 1 < right:
						_set_tile_type_if_valid(Vector2i(gx + 1, bottom), FieldTileType.EMPTY)
				3: # 서측 성문
					var gy: int = randi_range(top + 1, maxi(top + 1, bottom - 1))
					_set_tile_type_if_valid(Vector2i(left, gy), FieldTileType.EMPTY)
					if gy + 1 < bottom:
						_set_tile_type_if_valid(Vector2i(left, gy + 1), FieldTileType.EMPTY)
		gate_side_idx = (gate_side_idx + 1 + (randi() % 2)) % 4
		margin += 2

	# 중앙 성소(3x3) 확보 및 링 사이 무작위 돌출 암벽 추가
	_carve_empty_rect(maxi(0, center.x - 1), maxi(0, center.y - 1), 3, 3)
	for _s in range(10):
		var sp := Vector2i(randi_range(1, _grid_width - 2), randi_range(1, _grid_height - 2))
		if sp.distance_to(start_pos) > 2.2 and sp.distance_to(center) > 2.2 and int(_field_tiles[sp]["type"]) == FieldTileType.EMPTY:
			if randf() < 0.45:
				_field_tiles[sp]["type"] = FieldTileType.WALL

	_carve_empty_rect(maxi(0, start_pos.x - 1), maxi(0, start_pos.y - 1), 2, 2)
	return {"exit_pos": center, "approach_pos": center}


## 2형: 방/통로 기반이지만 출구가 고정 반대편이 아닌 다른 외곽 벽면 중 무작위 위치에 배치
func _generate_random_chambers_layout(start_pos: Vector2i) -> Dictionary:
	var perimeter_pool: Array[Vector2i] = []
	var min_dist: int = int(round(float(_grid_width + _grid_height) * 0.48))
	for x in range(_grid_width):
		for y in [0, _grid_height - 1]:
			var p := Vector2i(x, y)
			if not _is_same_entry_edge(p, _entry_direction) and (absi(p.x - start_pos.x) + absi(p.y - start_pos.y)) >= min_dist:
				perimeter_pool.append(p)
	for y in range(1, _grid_height - 1):
		for x in [0, _grid_width - 1]:
			var p := Vector2i(x, y)
			if not _is_same_entry_edge(p, _entry_direction) and (absi(p.x - start_pos.x) + absi(p.y - start_pos.y)) >= min_dist:
				perimeter_pool.append(p)
	var exit_pos: Vector2i = perimeter_pool[randi() % perimeter_pool.size()] if not perimeter_pool.is_empty() else Vector2i(_grid_width - 1 - start_pos.x, _grid_height - 1 - start_pos.y)

	var room_centers: Array[Vector2i] = []
	var room_count: int = clampi(int(round(float(_grid_width * _grid_height) / 22.0)), 6, 11)
	for _r in range(room_count):
		var rw: int = randi_range(2, mini(4, maxi(2, _grid_width - 2)))
		var rh: int = randi_range(2, mini(3, maxi(2, _grid_height - 2)))
		var rx: int = randi_range(1, maxi(1, _grid_width - rw - 1))
		var ry: int = randi_range(1, maxi(1, _grid_height - rh - 1))
		_carve_empty_rect(rx, ry, rw, rh)
		room_centers.append(Vector2i(rx + int(rw / 2), ry + int(rh / 2)))

	_carve_empty_rect(maxi(0, start_pos.x - 1), maxi(0, start_pos.y - 1), 2, 2)
	_carve_empty_rect(maxi(0, exit_pos.x - 1), maxi(0, exit_pos.y - 1), 2, 2)

	var prev_pt: Vector2i = start_pos
	for rc in room_centers:
		_carve_winding_corridor(prev_pt, rc)
		if randf() < 0.72:
			prev_pt = rc
	_carve_winding_corridor(prev_pt, exit_pos)

	if room_centers.size() >= 2:
		for _b in range(mini(4, room_centers.size())):
			var ra: Vector2i = room_centers[randi() % room_centers.size()]
			var rb: Vector2i = room_centers[randi() % room_centers.size()]
			if ra != rb:
				_carve_winding_corridor(ra, rb)

	for rc in room_centers:
		if rc != start_pos and rc != exit_pos and randf() < 0.35:
			_field_tiles[rc]["type"] = FieldTileType.WALL
	for rc in room_centers:
		if int(_field_tiles[rc]["type"]) != FieldTileType.WALL:
			_ensure_path_bfs(start_pos, rc)

	return {"exit_pos": exit_pos, "approach_pos": exit_pos}


func _is_same_entry_edge(p: Vector2i, dir_key: String) -> bool:
	match dir_key:
		"NORTH":
			return p.y == 0
		"SOUTH":
			return p.y == _grid_height - 1
		"WEST":
			return p.x == 0
		"EAST":
			return p.x == _grid_width - 1
	return false


## 3형: 랜덤 위치 출구 + 출구 주변 3면 무조건 WALL 봉쇄(1방향 진입 통로) + 빈공간이 많은 미로 구조
func _generate_corridor_maze_layout(start_pos: Vector2i) -> Dictionary:
	var min_dist: int = int(round(float(_grid_width + _grid_height) * 0.42))
	var exit_candidates: Array[Vector2i] = []
	for y in range(2, maxi(3, _grid_height - 2)):
		for x in range(2, maxi(3, _grid_width - 2)):
			var p := Vector2i(x, y)
			if absi(p.x - start_pos.x) + absi(p.y - start_pos.y) >= min_dist:
				exit_candidates.append(p)
	var exit_pos: Vector2i = exit_candidates[randi() % exit_candidates.size()] if not exit_candidates.is_empty() else Vector2i(int(_grid_width / 2), int(_grid_height / 2))

	# 출구 4방 중 1개만 통로 입구(approach_pos)로 열고 나머지 3면은 locked_wall = true 로 무조건 봉쇄!
	var cardinals: Array[Vector2i] = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]
	cardinals.shuffle()
	var approach_dir: Vector2i = cardinals[0]
	var approach_pos: Vector2i = exit_pos + approach_dir
	_field_tiles[exit_pos]["type"] = FieldTileType.EMPTY
	_field_tiles[approach_pos]["type"] = FieldTileType.EMPTY

	for i in range(1, cardinals.size()):
		var wall_p: Vector2i = exit_pos + cardinals[i]
		if _field_tiles.has(wall_p):
			_field_tiles[wall_p]["type"] = FieldTileType.WALL
			_field_tiles[wall_p]["locked_wall"] = true

	# DFS 재귀 백트래킹 미로 생성 (step 2 격자)
	var maze_visited: Dictionary = {}
	var stack: Array[Vector2i] = [approach_pos]
	maze_visited[approach_pos] = true
	var step_dirs: Array[Vector2i] = [Vector2i(2, 0), Vector2i(-2, 0), Vector2i(0, 2), Vector2i(0, -2)]
	while not stack.is_empty():
		var cur: Vector2i = stack[stack.size() - 1]
		var shuffled_dirs: Array[Vector2i] = step_dirs.duplicate()
		shuffled_dirs.shuffle()
		var carved: bool = false
		for sd in shuffled_dirs:
			var nxt: Vector2i = cur + sd
			if nxt.x < 0 or nxt.x >= _grid_width or nxt.y < 0 or nxt.y >= _grid_height:
				continue
			if maze_visited.has(nxt) or nxt == exit_pos:
				continue
			var mid := Vector2i(cur.x + int(sd.x / 2), cur.y + int(sd.y / 2))
			if bool(_field_tiles[nxt].get("locked_wall", false)) or bool(_field_tiles[mid].get("locked_wall", false)):
				continue
			_field_tiles[mid]["type"] = FieldTileType.EMPTY
			_field_tiles[nxt]["type"] = FieldTileType.EMPTY
			maze_visited[nxt] = true
			stack.append(nxt)
			carved = true
			break
		if not carved:
			stack.pop_back()

	# 미로 속에 빈공간(넓은 공터/방)을 여러 곳 열어 미로+오픈 공간 혼합 지형 형성 (locked_wall 제외)
	var clearing_cnt: int = clampi(int(round(float(_grid_width * _grid_height) / 28.0)), 4, 8)
	for _c in range(clearing_cnt):
		var cw: int = randi_range(2, 3)
		var ch: int = randi_range(2, 3)
		var cx: int = randi_range(1, maxi(1, _grid_width - cw - 1))
		var cy: int = randi_range(1, maxi(1, _grid_height - ch - 1))
		_carve_empty_rect(cx, cy, cw, ch)

	# 미로 내 남은 일반 WALL 중 일부 추가 개방해 빈공간 비중을 늘리고 루프 통로 생성
	for pos in _field_tiles:
		var t: Dictionary = _field_tiles[pos]
		if bool(t.get("locked_wall", false)) or pos == exit_pos:
			continue
		if int(t["type"]) == FieldTileType.WALL and randf() < 0.28:
			t["type"] = FieldTileType.EMPTY

	_carve_empty_rect(maxi(0, start_pos.x - 1), maxi(0, start_pos.y - 1), 2, 2)
	# 3형 미로 BFS 경로 보강: 시작점→진입구 연결 보장 + 고립된 공터 클러스터를 주 통로에 자동 연결
	_ensure_path_bfs(start_pos, approach_pos)
	var reachable: Dictionary = _run_bfs_from(start_pos)
	var bridge_guard: int = 0
	for pos in _field_tiles:
		if bridge_guard >= 12:
			break
		if pos == exit_pos or reachable.has(pos):
			continue
		if int(_field_tiles[pos]["type"]) == FieldTileType.EMPTY:
			_ensure_path_bfs(start_pos, pos)
			reachable = _run_bfs_from(start_pos)
			bridge_guard += 1
	return {"exit_pos": exit_pos, "approach_pos": approach_pos}


func _set_tile_type_if_valid(pos: Vector2i, t_type: FieldTileType) -> void:
	if _field_tiles.has(pos) and not bool(_field_tiles[pos].get("locked_wall", false)):
		_field_tiles[pos]["type"] = t_type


func _carve_empty_rect(rx: int, ry: int, rw: int, rh: int) -> void:
	for y in range(ry, ry + rh):
		for x in range(rx, rx + rw):
			var p := Vector2i(x, y)
			_set_tile_type_if_valid(p, FieldTileType.EMPTY)


func _carve_winding_corridor(from_pos: Vector2i, to_pos: Vector2i) -> void:
	var cur: Vector2i = from_pos
	var safety: int = _grid_width * _grid_height
	while cur != to_pos and safety > 0:
		safety -= 1
		_set_tile_type_if_valid(cur, FieldTileType.EMPTY)
		var move_x: bool = (cur.x != to_pos.x)
		var move_y: bool = (cur.y != to_pos.y)
		if move_x and move_y:
			if randf() < 0.5:
				cur.x += 1 if to_pos.x > cur.x else -1
			else:
				cur.y += 1 if to_pos.y > cur.y else -1
		elif move_x:
			cur.x += 1 if to_pos.x > cur.x else -1
		elif move_y:
			cur.y += 1 if to_pos.y > cur.y else -1
		_set_tile_type_if_valid(cur, FieldTileType.EMPTY)


## 0-1 BFS로 locked_wall을 우회하면서 최소 벽 개방 경로로 start_pos → target_pos 연결을 100% 보장합니다.
func _ensure_path_bfs(start_pos: Vector2i, target_pos: Vector2i) -> void:
	if _run_bfs_from(start_pos).has(target_pos):
		return
	var dist_map: Dictionary = {start_pos: 0}
	var parent_map: Dictionary = {start_pos: Vector2i(-1, -1)}
	var deque: Array[Vector2i] = [start_pos]
	var dirs: Array[Vector2i] = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]
	var found: bool = false

	while not deque.is_empty():
		var cur: Vector2i = deque.pop_front()
		if cur == target_pos:
			found = true
			break
		var cur_cost: int = int(dist_map.get(cur, 999999))
		for d in dirs:
			var nxt: Vector2i = cur + d
			if not _field_tiles.has(nxt):
				continue
			var nt: Dictionary = _field_tiles[nxt]
			if nxt != target_pos and bool(nt.get("locked_wall", false)):
				continue
			var step_cost: int = 1 if int(nt["type"]) == FieldTileType.WALL else 0
			var next_cost: int = cur_cost + step_cost
			if next_cost < int(dist_map.get(nxt, 999999)):
				dist_map[nxt] = next_cost
				parent_map[nxt] = cur
				if step_cost == 0:
					deque.push_front(nxt)
				else:
					deque.append(nxt)

	if not found:
		return
	var trace: Vector2i = target_pos
	while trace != Vector2i(-1, -1):
		if trace != start_pos and trace != target_pos and int(_field_tiles[trace]["type"]) == FieldTileType.WALL:
			_set_tile_type_if_valid(trace, FieldTileType.EMPTY)
		trace = parent_map.get(trace, Vector2i(-1, -1))


func _run_bfs_from(start_pos: Vector2i) -> Dictionary:
	var visited: Dictionary = {start_pos: true}
	var queue: Array[Vector2i] = [start_pos]
	var dirs: Array[Vector2i] = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]
	while not queue.is_empty():
		var cur: Vector2i = queue.pop_front()
		for d in dirs:
			var nxt: Vector2i = cur + d
			if visited.has(nxt) or not _field_tiles.has(nxt):
				continue
			if int(_field_tiles[nxt]["type"]) == FieldTileType.WALL:
				continue
			visited[nxt] = true
			queue.append(nxt)
	return visited


func _is_exit_reachable_blocking(start_pos: Vector2i, exit_pos: Vector2i, blocked_set: Dictionary, candidate_block: Vector2i) -> bool:
	var visited: Dictionary = {start_pos: true}
	var queue: Array[Vector2i] = [start_pos]
	var dirs: Array[Vector2i] = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]
	while not queue.is_empty():
		var cur: Vector2i = queue.pop_front()
		if cur == exit_pos:
			return true
		for d in dirs:
			var nxt: Vector2i = cur + d
			if visited.has(nxt) or not _field_tiles.has(nxt):
				continue
			if nxt == candidate_block or blocked_set.has(nxt):
				continue
			if int(_field_tiles[nxt]["type"]) == FieldTileType.WALL:
				continue
			visited[nxt] = true
			queue.append(nxt)
	return false


func _create_field_grid_buttons() -> void:
	GlobalData.clear_children(field_grid)
	_field_buttons.clear()
	field_grid.columns = _grid_width

	for y in range(_grid_height):
		for x in range(_grid_width):
			var pos := Vector2i(x, y)
			var btn := Button.new()
			btn.custom_minimum_size = Vector2(FIELD_TILE_W, FIELD_TILE_H)
			btn.add_theme_font_size_override("font_size", 11)
			btn.clip_text = true
			btn.expand_icon = true
			btn.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
			btn.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
			btn.mouse_filter = Control.MOUSE_FILTER_PASS
			btn.pressed.connect(_on_field_tile_pressed.bind(pos))
			btn.mouse_entered.connect(_on_field_tile_hovered.bind(pos))
			btn.mouse_exited.connect(_on_field_tile_unhovered.bind(pos))
			field_grid.add_child(btn)
			_field_buttons[pos] = btn

	var total_w: float = float(_grid_width * FIELD_TILE_W + maxi(0, _grid_width - 1) * FIELD_TILE_SEP)
	var total_h: float = float(_grid_height * FIELD_TILE_H + maxi(0, _grid_height - 1) * FIELD_TILE_SEP)
	field_grid.size = Vector2(total_w, total_h)


func _pick_matching_dungeons(d_type: String) -> Array[Dictionary]:
	var all_list: Array[Dictionary] = DataManager.get_dungeons_by_type(d_type)
	if all_list.is_empty():
		return []
	var cur_stage: int = TimeManager.get_event_stage() if TimeManager != null else 1
	var cur_season: String = TimeManager.get_season_key() if TimeManager != null else ""
	var exact_matches: Array[Dictionary] = []
	var stage_matches: Array[Dictionary] = []
	for d in all_list:
		var min_s: int = int(d.get("min_stage", 1))
		var max_s: int = int(d.get("max_stage", 99))
		if cur_stage < min_s or cur_stage > max_s:
			continue
		stage_matches.append(d)
		var seasons: Array = d.get("preferred_seasons", [])
		if seasons.is_empty() or seasons.has(cur_season):
			exact_matches.append(d)
	if not exact_matches.is_empty():
		return exact_matches
	if not stage_matches.is_empty():
		return stage_matches
	return all_list


func _compute_current_sector_progress() -> Dictionary:
	var non_wall: int = 0
	var revealed_non_wall: int = 0
	var total_camps: int = 0
	var cleared_camps: int = 0
	var total_minis: int = 0
	var cleared_minis: int = 0
	var sec_plc: Dictionary = _active_sector_tpl.get("placement", {}) if not _active_sector_tpl.is_empty() else {}
	var has_boss: bool = bool(sec_plc.get("has_sector_boss", false))
	var boss_done: bool = not has_boss
	for pos in _field_tiles:
		var t: Dictionary = _field_tiles[pos]
		var tt: int = int(t.get("type", FieldTileType.EMPTY))
		if tt != FieldTileType.WALL:
			non_wall += 1
			if bool(t.get("revealed", false)):
				revealed_non_wall += 1
		if tt == FieldTileType.LARGE_CAMP:
			total_camps += 1
			if bool(t.get("cleared", false)):
				cleared_camps += 1
		elif tt == FieldTileType.MINI_DUNGEON_PORTAL:
			total_minis += 1
			if bool(t.get("cleared", false)):
				cleared_minis += 1
		elif tt == FieldTileType.EXIT and has_boss:
			boss_done = bool(t.get("boss_defeated", false))
		elif tt == FieldTileType.BOSS:
			has_boss = true
			if bool(t.get("cleared", false)):
				boss_done = true
	return {
		"explored_ratio": clampf(float(revealed_non_wall) / float(maxi(1, non_wall)), 0.0, 1.0),
		"total_large_camps": total_camps,
		"cleared_large_camps": cleared_camps,
		"total_mini_dungeons": total_minis,
		"cleared_mini_dungeons": cleared_minis,
		"has_sector_boss": has_boss,
		"boss_defeated": boss_done,
	}


func _save_field_state_to_global() -> void:
	if _field_tiles.is_empty():
		return
	var tiles_arr: Array = []
	for pos in _field_tiles:
		var t: Dictionary = _field_tiles[pos]
		tiles_arr.append({
			"x": pos.x,
			"y": pos.y,
			"type": int(t["type"]),
			"revealed": bool(t["revealed"]),
			"cleared": bool(t["cleared"]),
			"visited": bool(t["visited"]),
			"boss_defeated": bool(t.get("boss_defeated", false)),
			"locked_wall": bool(t.get("locked_wall", false)),
			"identity_known": bool(t.get("identity_known", true)),
			"scout_rolled": bool(t.get("scout_rolled", false)),
			"ambush_armed": bool(t.get("ambush_armed", false)),
			"safe_rest_used": bool(t.get("safe_rest_used", false)),
			"element": str(t.get("element", "FIRE")),
			"mini_dungeon_id": str(t.get("mini_dungeon_id", "")),
			"camp_waves": int(t.get("camp_waves", 3)),
		})
	var payload: Dictionary = {
		"sector_id": _active_sector_id,
		"grid_width": _grid_width,
		"grid_height": _grid_height,
		"layout_style": int(_layout_style),
		"entry_direction": _entry_direction,
		"player_x": _player_pos.x,
		"player_y": _player_pos.y,
		"prev_field_x": _prev_field_pos.x,
		"prev_field_y": _prev_field_pos.y,
		"threat_level": _threat_level,
		"ambush_cooldown_steps": _ambush_cooldown_steps,
		"run_atk_bonus": _run_atk_bonus,
		"run_hp_bonus": _run_hp_bonus,
		"run_spd_bonus": _run_spd_bonus,
		"active_field_dungeon": _active_field_dungeon.duplicate(true),
		"active_mini_dungeon": _active_mini_dungeon.duplicate(true),
		"tiles": tiles_arr,
	}
	if not _active_sector_id.is_empty():
		GlobalData.save_sector_grid_state(_active_sector_id, payload, _compute_current_sector_progress())
	else:
		GlobalData.set_field_dungeon_state(payload)


func _save_mini_rogue_state_to_global() -> void:
	if _mode != ExploreMode.MINI_ROGUE or _rogue_nodes.is_empty():
		return
	var nodes_arr: Array = []
	for n in _rogue_nodes:
		var norm: Vector2 = n.get("norm_pos", Vector2.ZERO)
		nodes_arr.append({
			"id": int(n.get("id", 0)),
			"type": int(n.get("type", 0)),
			"layer": int(n.get("layer", 0)),
			"norm_x": norm.x,
			"norm_y": norm.y,
			"next_ids": (n.get("next_ids", []) as Array).duplicate(),
		})
	var edges_arr: Array = []
	for e in _rogue_edges:
		edges_arr.append({"from": int(e.get("from", 0)), "to": int(e.get("to", 0))})
	var traveled_arr: Array = []
	for tv in _rogue_traveled_edges:
		traveled_arr.append({"x": tv.x, "y": tv.y})
	GlobalData.set_active_mini_dungeon_state({
		"portal_x": _active_portal_pos.x,
		"portal_y": _active_portal_pos.y,
		"current_id": _rogue_current_id,
		"prev_node_id": _prev_rogue_node_id,
		"cleared_ids": _rogue_cleared_ids.duplicate(),
		"nodes": nodes_arr,
		"edges": edges_arr,
		"traveled_edges": traveled_arr,
		"dungeon_meta": _active_mini_dungeon.duplicate(true),
	})


func _restore_mini_rogue_state_from_global() -> bool:
	var st: Dictionary = GlobalData.active_mini_dungeon_state
	var raw_nodes: Variant = st.get("nodes", [])
	if typeof(raw_nodes) != TYPE_ARRAY or (raw_nodes as Array).is_empty():
		return false
	_rogue_nodes.clear()
	for rn in (raw_nodes as Array):
		if typeof(rn) != TYPE_DICTIONARY:
			continue
		var norm := Vector2(float(rn.get("norm_x", 0.5)), float(rn.get("norm_y", 0.5)))
		_rogue_nodes.append({
			"id": int(rn.get("id", 0)),
			"type": int(rn.get("type", 0)) as RogueRoomType,
			"layer": int(rn.get("layer", 0)),
			"norm_pos": norm,
			"next_ids": (rn.get("next_ids", []) as Array).duplicate(),
		})
	_rogue_edges.clear()
	for re in st.get("edges", []):
		if typeof(re) == TYPE_DICTIONARY:
			_rogue_edges.append({"from": int(re.get("from", 0)), "to": int(re.get("to", 0))})
	_rogue_cleared_ids.clear()
	for cid in st.get("cleared_ids", []):
		_rogue_cleared_ids.append(int(cid))
	_rogue_traveled_edges.clear()
	for tv in st.get("traveled_edges", []):
		if typeof(tv) == TYPE_DICTIONARY:
			_rogue_traveled_edges.append(Vector2i(int(tv.get("x", 0)), int(tv.get("y", 0))))
	_active_portal_pos = Vector2i(int(st.get("portal_x", -1)), int(st.get("portal_y", -1)))
	_rogue_current_id = int(st.get("current_id", 0))
	_prev_rogue_node_id = int(st.get("prev_node_id", -1))
	if typeof(st.get("dungeon_meta", null)) == TYPE_DICTIONARY and not (st["dungeon_meta"] as Dictionary).is_empty():
		_active_mini_dungeon = (st["dungeon_meta"] as Dictionary).duplicate(true)
	_mode = ExploreMode.MINI_ROGUE
	_build_rogue_views()
	return true


func _restore_field_state_from_dict(st: Dictionary) -> bool:
	var raw_tiles: Variant = st.get("tiles", [])
	if typeof(raw_tiles) != TYPE_ARRAY or (raw_tiles as Array).is_empty():
		return false

	_grid_width = clampi(int(st.get("grid_width", 19)), 5, 29)
	_grid_height = clampi(int(st.get("grid_height", 13)), 4, 21)
	_layout_style = clampi(int(st.get("layout_style", 0)), 0, 2) as DungeonLayoutStyle
	_entry_direction = str(st.get("entry_direction", "WEST"))
	_player_pos = Vector2i(int(st.get("player_x", 0)), int(st.get("player_y", 5)))
	_prev_field_pos = Vector2i(int(st.get("prev_field_x", -1)), int(st.get("prev_field_y", -1)))
	# 연속전투 세이브 가드가 활성 상태였다면 직전 안전 좌표로 복원해 전투 스킵을 차단
	if bool(st.get("multi_wave_active", false)) or st.has("multi_wave_safe_pos"):
		var raw_safe: Variant = st.get("multi_wave_safe_pos", null)
		var safe_pos := Vector2i(-1, -1)
		if raw_safe is Vector2i:
			safe_pos = raw_safe as Vector2i
		elif typeof(raw_safe) == TYPE_ARRAY and (raw_safe as Array).size() >= 2:
			safe_pos = Vector2i(int((raw_safe as Array)[0]), int((raw_safe as Array)[1]))
		elif typeof(raw_safe) == TYPE_DICTIONARY and (raw_safe as Dictionary).has("x") and (raw_safe as Dictionary).has("y"):
			safe_pos = Vector2i(int((raw_safe as Dictionary)["x"]), int((raw_safe as Dictionary)["y"]))
		if safe_pos.x >= 0 and safe_pos.y >= 0:
			_player_pos = Vector2i(clampi(safe_pos.x, 0, _grid_width - 1), clampi(safe_pos.y, 0, _grid_height - 1))
		st.erase("multi_wave_active")
		st.erase("multi_wave_wave_index")
		st.erase("multi_wave_total_waves")
		st.erase("multi_wave_safe_pos")
		st.erase("multi_wave_cleared")
	_threat_level = int(st.get("threat_level", 0))
	_ambush_cooldown_steps = maxi(0, int(st.get("ambush_cooldown_steps", 0)))
	_run_atk_bonus = int(st.get("run_atk_bonus", 0))
	_run_hp_bonus = int(st.get("run_hp_bonus", 0))
	_run_spd_bonus = int(st.get("run_spd_bonus", 0))
	GlobalData.dungeon_run_spd_bonus = _run_spd_bonus
	_sync_threat_globals()
	if typeof(st.get("active_field_dungeon", null)) == TYPE_DICTIONARY and not (st["active_field_dungeon"] as Dictionary).is_empty():
		_active_field_dungeon = (st["active_field_dungeon"] as Dictionary).duplicate(true)
	if typeof(st.get("active_mini_dungeon", null)) == TYPE_DICTIONARY and not (st["active_mini_dungeon"] as Dictionary).is_empty():
		_active_mini_dungeon = (st["active_mini_dungeon"] as Dictionary).duplicate(true)

	_field_tiles.clear()
	for raw_t in (raw_tiles as Array):
		if typeof(raw_t) != TYPE_DICTIONARY:
			continue
		var pos := Vector2i(int(raw_t.get("x", 0)), int(raw_t.get("y", 0)))
		_field_tiles[pos] = {
			"pos": pos,
			"type": int(raw_t.get("type", FieldTileType.EMPTY)) as FieldTileType,
			"revealed": bool(raw_t.get("revealed", false)),
			"cleared": bool(raw_t.get("cleared", false)),
			"visited": bool(raw_t.get("visited", false)),
			"boss_defeated": bool(raw_t.get("boss_defeated", false)),
			"locked_wall": bool(raw_t.get("locked_wall", false)),
			"identity_known": bool(raw_t.get("identity_known", true)),
			"scout_rolled": bool(raw_t.get("scout_rolled", false)),
			"ambush_armed": bool(raw_t.get("ambush_armed", false)),
			"safe_rest_used": bool(raw_t.get("safe_rest_used", false)),
			"element": str(raw_t.get("element", "FIRE")),
			"mini_dungeon_id": str(raw_t.get("mini_dungeon_id", "")),
			"camp_waves": int(raw_t.get("camp_waves", 3)),
		}

	if _field_tiles.is_empty():
		return false
	_create_field_grid_buttons()
	return true


func _restore_field_state_from_global() -> bool:
	return _restore_field_state_from_dict(GlobalData.field_dungeon_state)


func _reveal_around(center: Vector2i, min_radius: int = -1) -> void:
	var exp_bonus: Dictionary = GlobalData.get_party_exploration_bonuses()
	var party_radius: int = maxi(1, int(exp_bonus.get("vision_radius", 1)))
	var radius: int = party_radius if min_radius < 0 else maxi(min_radius, party_radius)
	var vision_bonus: int = int(exp_bonus.get("vision_bonus", 0))
	for dy in range(-radius, radius + 1):
		for dx in range(-radius, radius + 1):
			var m_dist: int = absi(dx) + absi(dy)
			if radius <= 1:
				if m_dist > 1:
					continue
			else:
				var c_dist: int = maxi(absi(dx), absi(dy))
				if m_dist > radius and c_dist > radius - 1:
					continue
			var p := Vector2i(center.x + dx, center.y + dy)
			if _field_tiles.has(p):
				var t: Dictionary = _field_tiles[p]
				t["revealed"] = true
				if BLIND_SPECIAL_TYPES.has(int(t.get("type", 0))) and not bool(t.get("scout_rolled", false)):
					t["scout_rolled"] = true
					if not bool(t.get("identity_known", false)) and vision_bonus > 0 and randf() < minf(0.85, 0.45 * float(vision_bonus)):
						t["identity_known"] = true
	# 인접 대각선 암벽(WALL) 윤곽도 함께 밝혀 방·통로의 경계가 자연스럽게 드러나도록 처리 (비벽 타일은 시야 규칙 유지)
	for diag in [Vector2i(-1, -1), Vector2i(1, -1), Vector2i(-1, 1), Vector2i(1, 1)]:
		var wp: Vector2i = center + diag
		if _field_tiles.has(wp) and int(_field_tiles[wp].get("type", -1)) == FieldTileType.WALL:
			_field_tiles[wp]["revealed"] = true


## 현재 위협도(0~100)에 따른 기탐사 타일 매복 확률 (기본 8% ~ 12%, 척후 감지 -50%, 종족 매복 경감 추가 반영)
func get_ambush_chance() -> float:
	var base: float = clampf(0.08 + float(_threat_level) * 0.0004, 0.08, 0.12)
	var exp_bonus: Dictionary = GlobalData.get_party_exploration_bonuses()
	if bool(exp_bonus.get("danger_sense", false)):
		base *= 0.50
	var race_red: float = clampf(float(exp_bonus.get("race_ambush_reduce_pct", 0.0)), 0.0, 0.50)
	if race_red > 0.001:
		base *= (1.0 - race_red)
	return base


## 위협도 구간(25/50/75/100)에 따른 경고 단계·적 스탯 배율·고위협 전리품/장비 드랍 보너스
func get_threat_tier_info() -> Dictionary:
	if _threat_level >= 100:
		return {"tier": 4, "tag": "[극한: 적+25% · 전리품+30%]", "enemy_mult": 1.25, "loot_mult": 1.30, "equip_drop_bonus": 0.30, "color": Color(1.0, 0.30, 0.28)}
	if _threat_level >= 75:
		return {"tier": 3, "tag": "[위험: 적+18% · 전리품+30%]", "enemy_mult": 1.18, "loot_mult": 1.30, "equip_drop_bonus": 0.30, "color": Color(1.0, 0.52, 0.30)}
	if _threat_level >= 50:
		return {"tier": 2, "tag": "[위험: 적+15% · 전리품+15%]", "enemy_mult": 1.15, "loot_mult": 1.15, "equip_drop_bonus": 0.15, "color": Color(1.0, 0.70, 0.32)}
	if _threat_level >= 25:
		return {"tier": 1, "tag": "[경계: 매복↑ · 적+5%]", "enemy_mult": 1.05, "loot_mult": 1.00, "equip_drop_bonus": 0.00, "color": Color(0.95, 0.86, 0.45)}
	return {"tier": 0, "tag": "[평온]", "enemy_mult": 1.00, "loot_mult": 1.00, "equip_drop_bonus": 0.00, "color": Color(0.65, 0.90, 0.72)}


func _sync_threat_globals() -> void:
	var tier_info: Dictionary = get_threat_tier_info()
	GlobalData.dungeon_threat_enemy_mult = float(tier_info.get("enemy_mult", 1.0))
	GlobalData.dungeon_threat_loot_mult = float(tier_info.get("loot_mult", 1.0))
	GlobalData.dungeon_threat_equip_bonus = float(tier_info.get("equip_drop_bonus", 0.0))


func _has_deployable_hero() -> bool:
	if GlobalData.hero_roster.is_empty():
		return true
	for h in GlobalData.get_active_party_heroes():
		if GlobalData.can_hero_deploy(h):
			return true
	return false


func _sync_active_dungeon_difficulty_bonus() -> void:
	var active_dun: Dictionary = _active_mini_dungeon if _mode == ExploreMode.MINI_ROGUE else _active_field_dungeon
	GlobalData.active_dungeon_difficulty_bonus = maxf(0.0, float(active_dun.get("difficulty_bonus", 0.0)))


func _input(event: InputEvent) -> void:
	if not is_visible_in_tree() or not map_root.visible or offense_scene.visible:
		_is_dragging = false
		return
	if GlobalData.is_detail_popup_visible():
		_is_dragging = false
		return
	if _calendar_modal != null and _calendar_modal.visible:
		_is_dragging = false
		return

	if event is InputEventKey and event.pressed and not event.echo:
		var kev: InputEventKey = event
		if event_overlay.visible:
			if event_confirm_button.visible and (kev.keycode == KEY_ESCAPE or kev.keycode == KEY_ENTER or kev.keycode == KEY_KP_ENTER):
				_close_modal()
				get_viewport().set_input_as_handled()
			return
		if bag_overlay.visible:
			if kev.keycode == KEY_B or kev.keycode == KEY_ESCAPE:
				_close_bag_overlay()
				get_viewport().set_input_as_handled()
			return
		if GlobalData.is_blocking_overlay_visible():
			_is_dragging = false
			return
		if _awaiting_modal:
			return
		if kev.keycode == KEY_B:
			_open_bag_overlay()
			get_viewport().set_input_as_handled()
			return
		if _mode == ExploreMode.FIELD_GRID:
			if kev.keycode == KEY_TAB:
				_toggle_minimap_visible()
				get_viewport().set_input_as_handled()
				return
			if kev.keycode == KEY_M:
				_center_camera_on_player()
				get_viewport().set_input_as_handled()
				return
			var step_dir := Vector2i.ZERO
			match kev.keycode:
				KEY_W, KEY_UP:
					step_dir = Vector2i(0, -1)
				KEY_S, KEY_DOWN:
					step_dir = Vector2i(0, 1)
				KEY_A, KEY_LEFT:
					step_dir = Vector2i(-1, 0)
				KEY_D, KEY_RIGHT:
					step_dir = Vector2i(1, 0)
			if step_dir != Vector2i.ZERO:
				var dest_pos: Vector2i = _player_pos + step_dir
				if _field_tiles.has(dest_pos):
					_on_field_tile_pressed(dest_pos)
				else:
					_set_status("지도 경계를 벗어날 수 없습니다.")
				get_viewport().set_input_as_handled()
				return

	if GlobalData.is_blocking_overlay_visible():
		_is_dragging = false
		return
	if _mode != ExploreMode.FIELD_GRID or _awaiting_modal or bag_overlay.visible:
		_is_dragging = false
		return

	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event
		var over_minimap: bool = (_minimap_panel != null and _minimap_panel.visible and _minimap_panel.get_global_rect().has_point(mb.global_position))
		if mb.pressed and (mb.button_index == MOUSE_BUTTON_WHEEL_UP or mb.button_index == MOUSE_BUTTON_WHEEL_DOWN):
			if not over_minimap and field_pan_container.get_global_rect().has_point(mb.global_position):
				var delta_zoom: float = MAP_ZOOM_STEP if mb.button_index == MOUSE_BUTTON_WHEEL_UP else -MAP_ZOOM_STEP
				_set_map_zoom(_map_zoom + delta_zoom, mb.global_position)
				get_viewport().set_input_as_handled()
			return
		if mb.button_index == MOUSE_BUTTON_LEFT or mb.button_index == MOUSE_BUTTON_MIDDLE or mb.button_index == MOUSE_BUTTON_RIGHT:
			if mb.pressed:
				if not over_minimap and field_pan_container.get_global_rect().has_point(mb.global_position):
					_is_dragging = true
					_drag_moved = false
					_drag_start_pos = mb.global_position
					_drag_start_grid_pos = field_grid.position
			else:
				if _is_dragging and _drag_moved:
					_suppress_tile_click = true
					call_deferred("_clear_drag_suppress")
				_is_dragging = false
	elif event is InputEventMouseMotion and _is_dragging:
		var mm: InputEventMouseMotion = event
		var delta: Vector2 = mm.global_position - _drag_start_pos
		if delta.length() > DRAG_THRESHOLD_PX:
			_drag_moved = true
		if _drag_moved:
			field_grid.position = _clamp_grid_position(_drag_start_grid_pos + delta)
			_queue_minimap_redraw()
	elif event is InputEventScreenTouch:
		var st_ev: InputEventScreenTouch = event
		var over_minimap_t: bool = (_minimap_panel != null and _minimap_panel.visible and _minimap_panel.get_global_rect().has_point(st_ev.position))
		if st_ev.pressed:
			if not over_minimap_t and field_pan_container.get_global_rect().has_point(st_ev.position):
				_is_dragging = true
				_drag_moved = false
				_drag_start_pos = st_ev.position
				_drag_start_grid_pos = field_grid.position
		else:
			if _is_dragging and _drag_moved:
				_suppress_tile_click = true
				call_deferred("_clear_drag_suppress")
			_is_dragging = false
	elif event is InputEventScreenDrag and _is_dragging:
		var sd: InputEventScreenDrag = event
		var delta_t: Vector2 = sd.position - _drag_start_pos
		if delta_t.length() > DRAG_THRESHOLD_PX:
			_drag_moved = true
		if _drag_moved:
			field_grid.position = _clamp_grid_position(_drag_start_grid_pos + delta_t)
			_queue_minimap_redraw()


func _clear_drag_suppress() -> void:
	_suppress_tile_click = false


func _on_pan_container_resized() -> void:
	if _mode == ExploreMode.FIELD_GRID:
		field_grid.position = _clamp_grid_position(field_grid.position)
		_queue_minimap_redraw()


func _set_map_zoom(new_zoom: float, focus_global_pos: Vector2 = Vector2(-1.0, -1.0)) -> void:
	var target_zoom: float = clampf(snappedf(new_zoom, 0.05), MIN_MAP_ZOOM, MAX_MAP_ZOOM)
	if absf(target_zoom - _map_zoom) < 0.001:
		return
	var local_focus: Vector2 = field_pan_container.size * 0.5
	if focus_global_pos.x >= 0.0 and focus_global_pos.y >= 0.0:
		local_focus = field_pan_container.get_local_mouse_position()
	var world_before: Vector2 = (local_focus - field_grid.position) / maxf(0.1, _map_zoom)
	_map_zoom = target_zoom
	field_grid.scale = Vector2(_map_zoom, _map_zoom)
	field_grid.position = _clamp_grid_position(local_focus - world_before * _map_zoom)
	if _minimap_zoom_label != null:
		_minimap_zoom_label.text = "%d%%" % roundi(_map_zoom * 100.0)
	_queue_minimap_redraw()


func _clamp_grid_position(raw_pos: Vector2) -> Vector2:
	var view_size: Vector2 = field_pan_container.size
	var grid_size: Vector2 = field_grid.size * _map_zoom
	var pad: float = 48.0
	var out_x: float = raw_pos.x
	var out_y: float = raw_pos.y

	if grid_size.x <= view_size.x:
		out_x = (view_size.x - grid_size.x) * 0.5
	else:
		out_x = clampf(out_x, view_size.x - grid_size.x - pad, pad)

	if grid_size.y <= view_size.y:
		out_y = (view_size.y - grid_size.y) * 0.5
	else:
		out_y = clampf(out_y, view_size.y - grid_size.y - pad, pad)

	return Vector2(out_x, out_y)


func _center_camera_on_player() -> void:
	var view_size: Vector2 = field_pan_container.size
	if view_size.x <= 10.0 or view_size.y <= 10.0:
		return
	var step_x: float = float(FIELD_TILE_W + FIELD_TILE_SEP)
	var step_y: float = float(FIELD_TILE_H + FIELD_TILE_SEP)
	var player_center := Vector2((_player_pos.x + 0.5) * step_x, (_player_pos.y + 0.5) * step_y) * _map_zoom
	field_grid.position = _clamp_grid_position(view_size * 0.5 - player_center)
	_queue_minimap_redraw()


func _pan_camera_to_grid_coord(gx: float, gy: float) -> void:
	var view_size: Vector2 = field_pan_container.size
	if view_size.x <= 10.0 or view_size.y <= 10.0:
		return
	var step_x: float = float(FIELD_TILE_W + FIELD_TILE_SEP)
	var step_y: float = float(FIELD_TILE_H + FIELD_TILE_SEP)
	var target_px := Vector2(gx * step_x, gy * step_y) * _map_zoom
	field_grid.position = _clamp_grid_position(view_size * 0.5 - target_px)
	_queue_minimap_redraw()


func _on_field_tile_pressed(pos: Vector2i) -> void:
	if _suppress_tile_click:
		_suppress_tile_click = false
		return
	if _mode != ExploreMode.FIELD_GRID or _awaiting_modal or bag_overlay.visible:
		return

	var dist: int = absi(pos.x - _player_pos.x) + absi(pos.y - _player_pos.y)
	var tile: Dictionary = _field_tiles.get(pos, {})
	if tile.is_empty():
		return

	# 현재 서 있는 안전지대/포탈/출구/제단/보관고 재클릭 허용
	if dist == 0:
		if _is_safe_zone_tile(tile):
			_open_safe_zone_modal(pos, tile)
		elif tile["type"] == FieldTileType.MINI_DUNGEON_PORTAL and not bool(tile["cleared"]):
			_open_portal_modal(pos)
		elif tile["type"] == FieldTileType.SHRINE and not bool(tile["cleared"]):
			_trigger_shrine_modal(pos, tile)
		elif tile["type"] == FieldTileType.VAULT and not bool(tile["cleared"]):
			_open_vault_modal(pos, tile)
		elif tile["type"] == FieldTileType.EXIT:
			if bool(tile.get("boss_defeated", false)):
				_open_exit_modal()
			else:
				_pending_combat_context = "FIELD_BOSS"
				_launch_offense_combat(true, false, "NORMAL")
		return

	if dist != 1:
		var cur_tile: Dictionary = _field_tiles.get(_player_pos, {})
		if _is_safe_zone_tile(cur_tile) and _is_safe_zone_tile(tile) and bool(tile.get("revealed", false)):
			_open_safe_zone_teleport_modal(pos)
			return
		var target_safe: bool = (
			bool(tile.get("revealed", false))
			and int(tile["type"]) != FieldTileType.WALL
			and (
				int(tile["type"]) == FieldTileType.EMPTY
				or int(tile["type"]) == FieldTileType.START
				or int(tile["type"]) == FieldTileType.SAFE_ZONE
				or bool(tile.get("cleared", false))
			)
		)
		if target_safe:
			var safe_path: Array[Vector2i] = _find_safe_revealed_path(_player_pos, pos)
			if safe_path.size() >= 2:
				_execute_fast_travel_along_path(safe_path)
				return
		_set_status("인접 1칸 이동, 안전지대 간 텔레포트, 또는 밝혀진 안전 통로 클릭으로 빠른 이동이 가능합니다.")
		return

	if int(tile["type"]) == FieldTileType.WALL:
		_set_status("빈 공간이 아닌 장벽으로 막혀 있습니다. 통로를 따라 우회하세요.")
		return

	if not _has_deployable_hero():
		_show_choice_modal(
			"파티 전원 탈진/전투불능!",
			"출정 가능한 영웅이 없습니다 (피로도 100 [탈진] 또는 전투불능).\n가방의 회복 포션을 사용하거나 마을로 복귀해 휴식하세요.",
			[
				{"label": "마을(정산)로 즉시 귀환", "action": _on_confirm_return_to_town},
				{"label": "포션/정비 확인", "action": _close_modal},
			]
		)
		return

	var was_cleared: bool = bool(tile.get("cleared", false))
	var t_type_int: int = int(tile["type"])
	var exp_bonus: Dictionary = GlobalData.get_party_exploration_bonuses()
	var has_danger_sense: bool = bool(exp_bonus.get("danger_sense", false))

	# 기탐사(지나온) 타일 매복 인카운터 판정 (안전지대/출발지/출구 제외 + 매복 5보 쿨다운 적용)
	# 전투 승리 시점에만 목적지 타일로 이동 확정(중도 저장·로드 시 매복 증발 및 위치 꼬임 방지)
	if was_cleared and not _is_safe_zone_tile(tile) and t_type_int != FieldTileType.EXIT and bool(tile.get("ambush_armed", false)):
		if _ambush_cooldown_steps <= 0:
			_save_field_state_to_global()
			_pending_combat_target_pos = pos
			_pending_combat_context = "AMBUSH"
			if has_danger_sense:
				_set_status("⚠ 적의 매복 기습! [위험 감지] 발동 — 진형 혼란 면제 & 적 선제 피해 -30%!")
			else:
				_set_status("⚠ 지나온 길에서 적의 매복 기습을 받았습니다!")
			_launch_offense_combat(false, false, "AMBUSH_ENEMY")
			return
		else:
			tile["ambush_armed"] = false

	# 잠긴 비밀 보관고(VAULT)는 미해제 상태에서 일반 이동 불가 -> 해정/강제 개방 모달 우선
	if t_type_int == FieldTileType.VAULT and not was_cleared:
		tile["revealed"] = true
		tile["identity_known"] = true
		_open_vault_modal(pos, tile)
		return

	var was_known_before: bool = bool(tile.get("identity_known", false))

	# 전투 타일(미정리 대형야영지·전초기지·보스·보스 미격파 출구)은 정찰 미리보기 모달을 거쳐 승리 시점에만 이동 확정
	if t_type_int == FieldTileType.LARGE_CAMP and not was_cleared:
		tile["revealed"] = true
		tile["identity_known"] = true
		_save_field_state_to_global()
		_refresh_field_grid_ui()
		_open_large_camp_scout_modal(pos, tile)
		return

	var is_combat_tile: bool = (
		(t_type_int == FieldTileType.OUTPOST and not was_cleared)
		or (t_type_int == FieldTileType.BOSS and not was_cleared)
		or (t_type_int == FieldTileType.EXIT and not bool(tile.get("boss_defeated", false)))
	)
	if is_combat_tile:
		tile["revealed"] = true
		tile["identity_known"] = true
		_save_field_state_to_global()
		_refresh_field_grid_ui()
		if t_type_int == FieldTileType.OUTPOST:
			var enc_type: String = "AMBUSH_ALLY" if was_known_before else "NORMAL"
			_open_combat_scout_modal("OUTPOST", false, false, enc_type, pos, -1)
		else:
			_open_combat_scout_modal("FIELD_BOSS", true, false, "NORMAL", pos, -1)
		return

	var sample_note: String = _execute_field_step_to(pos)

	if _is_safe_zone_tile(tile):
		tile["cleared"] = true
		_save_field_state_to_global()
		_refresh_field_grid_ui()
		var sz_hint: String = "현재 타일을 다시 클릭하면 소규모 정비(1회) 및 안전지대 텔레포트를 이용할 수 있습니다."
		_set_status("✦ [%s] 도착! %s%s" % [FIELD_TILE_LABELS.get(tile["type"], "안전지대"), sz_hint, sample_note])
		return

	if was_cleared and tile["type"] != FieldTileType.EXIT:
		_set_status("이미 정리된 [%s] 지점입니다.%s" % [FIELD_TILE_LABELS[tile["type"]], sample_note])
		return

	match int(tile["type"]):
		FieldTileType.EMPTY, FieldTileType.START, FieldTileType.SAFE_ZONE:
			tile["cleared"] = true
			_save_field_state_to_global()
			_set_status("황무지 정찰 완료. 주변 시야를 확보했습니다.%s" % sample_note)
			_refresh_field_grid_ui()
		FieldTileType.SUPPLY:
			_trigger_supply_tile(tile)
		FieldTileType.TREASURE:
			_trigger_treasure_tile(tile)
		FieldTileType.EVENT:
			_trigger_mystery_event(tile)
		FieldTileType.MINI_DUNGEON_PORTAL:
			_open_portal_modal(pos)
		FieldTileType.TRAP:
			_trigger_trap_tile(tile)
		FieldTileType.GATHER:
			_trigger_gather_tile(tile)
		FieldTileType.SHRINE:
			_trigger_shrine_modal(pos, tile)
		FieldTileType.VAULT:
			_open_vault_modal(pos, tile)
		FieldTileType.EXIT:
			_open_exit_modal()


func _is_safe_zone_tile(t: Dictionary) -> bool:
	if t.is_empty():
		return false
	var tt: int = int(t.get("type", -1))
	return tt == FieldTileType.SAFE_ZONE or tt == FieldTileType.START


func _get_all_safe_zone_positions() -> Array[Vector2i]:
	var start_list: Array[Vector2i] = []
	var placed_list: Array[Vector2i] = []
	for p in _field_tiles:
		var t: Dictionary = _field_tiles[p]
		if not bool(t.get("revealed", false)):
			continue
		var tt: int = int(t.get("type", -1))
		if tt == FieldTileType.START:
			start_list.append(p)
		elif tt == FieldTileType.SAFE_ZONE:
			placed_list.append(p)
	placed_list.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
		return a.y < b.y if a.y != b.y else a.x < b.x
	)
	var out: Array[Vector2i] = []
	for p in start_list:
		out.append(p)
	for p in placed_list:
		out.append(p)
	return out


func _open_safe_zone_modal(pos: Vector2i, tile: Dictionary) -> void:
	var is_start: bool = int(tile.get("type", -1)) == FieldTileType.START
	var title_txt: String = "✦ 출발 거점 (안전지대)" if is_start else "✦ 안전지대 (결계)"
	var rest_used: bool = bool(tile.get("safe_rest_used", false))
	var safe_zones: Array[Vector2i] = _get_all_safe_zone_positions()
	var desc_lines: PackedStringArray = [
		"결계로 보호받는 영구 안전지대입니다. (매복 발생 불가)",
		"• 소규모 정비 (파티 전원 HP +15% · 피로도 -10): %s" % ("이미 사용 완료" if rest_used else "1회 이용 가능"),
		"• 연결된 안전지대 네트워크: 총 %d곳" % safe_zones.size(),
	]
	if safe_zones.size() >= 2:
		desc_lines.append("• 다른 안전지대로 [피로도 +2]를 소모해 즉시 텔레포트할 수 있습니다.")
	else:
		desc_lines.append("• [휴대용 결계석]으로 다른 구역에 안전지대를 추가 설치하면 안전지대 간 텔레포트가 개방됩니다.")

	var choices: Array[Dictionary] = []
	if not rest_used:
		choices.append({
			"label": "✦ 소규모 정비 (파티 HP +15% · 피로도 -10 / 1회 한정)",
			"action": _on_safe_zone_rest_pressed.bind(pos),
		})
	for sz_pos in safe_zones:
		if sz_pos == pos:
			continue
		var sz_tile: Dictionary = _field_tiles.get(sz_pos, {})
		var sz_name: String = "출발 거점" if int(sz_tile.get("type", -1)) == FieldTileType.START else "안전지대(결계)"
		choices.append({
			"label": "⚡ 안전지대 텔레포트 → %s (%d, %d) [피로도 +2]" % [sz_name, sz_pos.x, sz_pos.y],
			"action": _on_safe_zone_teleport_pressed.bind(sz_pos),
		})
	choices.append({"label": "닫기", "action": _close_modal})
	_show_choice_modal(title_txt, "\n".join(desc_lines), choices)


func _open_safe_zone_teleport_modal(dest_pos: Vector2i) -> void:
	var dest_tile: Dictionary = _field_tiles.get(dest_pos, {})
	if dest_tile.is_empty():
		return
	var dest_name: String = "출발 거점" if int(dest_tile.get("type", -1)) == FieldTileType.START else "안전지대(결계)"
	_show_choice_modal(
		"⚡ 안전지대 텔레포트",
		"현재 안전지대의 결계 공명을 통해 [%s (%d, %d)] 지점으로 즉시 이동합니다.\n\n• 소모 비용: 출정 파티 전원 피로도 +2\n• 매복 및 위협도 증가 없이 안전하게 이동합니다." % [dest_name, dest_pos.x, dest_pos.y],
		[
			{"label": "⚡ 안전지대 텔레포트 (피로도 2 소모)", "action": _on_safe_zone_teleport_pressed.bind(dest_pos)},
			{"label": "취소", "action": _close_modal},
		]
	)


func _on_safe_zone_rest_pressed(pos: Vector2i) -> void:
	if not _field_tiles.has(pos):
		_close_modal()
		return
	var tile: Dictionary = _field_tiles[pos]
	if bool(tile.get("safe_rest_used", false)):
		_close_modal()
		return
	tile["safe_rest_used"] = true
	var healed_cnt: int = 0
	for h in GlobalData.get_active_party_heroes():
		var uid: int = int(h.get("uid", -1))
		if uid <= 0:
			continue
		if int(h.get("hp", 0)) > 0:
			var max_hp: int = maxi(1, roundi(GlobalData.get_effective_stat(h, "max_hp")))
			var heal_amt: int = maxi(1, roundi(float(max_hp) * 0.15))
			GlobalData.heal_hero(uid, heal_amt)
			healed_cnt += 1
		GlobalData.recover_hero_fatigue(uid, 10)
	_save_field_state_to_global()
	_close_modal()
	_set_status("✦ 안전지대 소규모 정비 완료! 파티 %d명 HP +15%% 회복 · 전원 피로도 -10!" % healed_cnt)


func _on_safe_zone_teleport_pressed(dest_pos: Vector2i) -> void:
	_close_modal()
	if not _field_tiles.has(dest_pos):
		return
	if not _has_deployable_hero():
		_set_status("출정 가능한 영웅이 없어 텔레포트할 수 없습니다.")
		return
	for h in GlobalData.get_active_party_heroes():
		var uid: int = int(h.get("uid", -1))
		if uid > 0 and int(h.get("hp", 0)) > 0:
			GlobalData.add_hero_fatigue(uid, 2)
	_prev_field_pos = _player_pos
	_player_pos = dest_pos
	var dest_tile: Dictionary = _field_tiles[dest_pos]
	dest_tile["visited"] = true
	dest_tile["identity_known"] = true
	_reveal_around(dest_pos)
	_save_field_state_to_global()
	_refresh_all_ui()
	call_deferred("_center_camera_on_player")
	var dest_name: String = "출발 거점" if int(dest_tile.get("type", -1)) == FieldTileType.START else "안전지대(결계)"
	_set_status("⚡ 안전지대 텔레포트 완료! [%s (%d, %d)] 도착 (파티 피로도 +2)" % [dest_name, dest_pos.x, dest_pos.y])


func _is_tile_safe_for_fast_travel(t: Dictionary) -> bool:
	if t.is_empty():
		return false
	if not bool(t.get("revealed", false)):
		return false
	var tt: int = int(t.get("type", FieldTileType.WALL))
	if tt == FieldTileType.WALL:
		return false
	return tt == FieldTileType.EMPTY or tt == FieldTileType.START or tt == FieldTileType.SAFE_ZONE or bool(t.get("cleared", false))


func _find_safe_revealed_path(start_pos: Vector2i, goal_pos: Vector2i) -> Array[Vector2i]:
	var queue: Array[Vector2i] = [start_pos]
	var came_from: Dictionary = {start_pos: Vector2i(-1, -1)}
	var dirs: Array[Vector2i] = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]
	var found: bool = false

	while not queue.is_empty():
		var cur: Vector2i = queue.pop_front()
		if cur == goal_pos:
			found = true
			break
		for d in dirs:
			var nxt: Vector2i = cur + d
			if came_from.has(nxt):
				continue
			var nt: Dictionary = _field_tiles.get(nxt, {})
			if not _is_tile_safe_for_fast_travel(nt):
				continue
			came_from[nxt] = cur
			queue.append(nxt)

	var path: Array[Vector2i] = []
	if not found:
		return path
	var step: Vector2i = goal_pos
	while step != Vector2i(-1, -1):
		path.append(step)
		step = came_from.get(step, Vector2i(-1, -1))
	path.reverse()
	return path


func _execute_fast_travel_along_path(path: Array[Vector2i]) -> void:
	var steps_taken: int = 0
	var dirs: Array[Vector2i] = [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]
	var stop_reason: String = ""

	for i in range(1, path.size()):
		if not _has_deployable_hero():
			stop_reason = "파티 전원 탈진/전투불능으로 이동을 중단했습니다."
			break
		var step_pos: Vector2i = path[i]
		var step_tile: Dictionary = _field_tiles.get(step_pos, {})
		if step_tile.is_empty():
			break

		# 이동 예정 칸에 매복이 장전되어 있으면 즉시 일반 1칸 이동 로직으로 넘겨 매복 처리 (안전지대 및 5보 쿨다운 중에는 면제)
		var was_cleared: bool = bool(step_tile.get("cleared", false))
		var st_type: int = int(step_tile.get("type", FieldTileType.EMPTY))
		if was_cleared and not _is_safe_zone_tile(step_tile) and st_type != FieldTileType.EXIT and bool(step_tile.get("ambush_armed", false)):
			if _ambush_cooldown_steps > 0:
				step_tile["ambush_armed"] = false
			else:
				_save_field_state_to_global()
				_refresh_field_grid_ui()
				_on_field_tile_pressed(step_pos)
				return

		# 이동 직전 인접 미탐색 상태 기록 (새로 밝혀진 위협/이벤트 포착 시 안전 정지)
		var unrevealed_before: Dictionary = {}
		for d in dirs:
			var np: Vector2i = step_pos + d
			var nt: Dictionary = _field_tiles.get(np, {})
			if not nt.is_empty() and not bool(nt.get("revealed", false)):
				unrevealed_before[np] = true

		_execute_field_step_to(step_pos)
		steps_taken += 1
		if st_type == FieldTileType.EMPTY or st_type == FieldTileType.START or st_type == FieldTileType.SAFE_ZONE:
			step_tile["cleared"] = true

		# 이동 도중 미탐색 구역에서 위협/특수 지점이 인접 포착되면 즉시 정지
		if i < path.size() - 1:
			var detected_lbl: String = ""
			for np in unrevealed_before:
				var nt: Dictionary = _field_tiles.get(np, {})
				if nt.is_empty() or not bool(nt.get("revealed", false)):
					continue
				var ntype: int = int(nt.get("type", FieldTileType.EMPTY))
				if ntype in [FieldTileType.OUTPOST, FieldTileType.BOSS, FieldTileType.TRAP, FieldTileType.EVENT, FieldTileType.MINI_DUNGEON_PORTAL, FieldTileType.VAULT]:
					if not _debug_reveal_all and BLIND_SPECIAL_TYPES.has(ntype) and not bool(nt.get("identity_known", true)):
						detected_lbl = "? 미확인 구역"
					else:
						detected_lbl = str(FIELD_TILE_LABELS.get(ntype, "특수 지점"))
					break
			if not detected_lbl.is_empty():
				stop_reason = "⚠ 빠른 이동 중 인접 구역에서 [%s] 포착! 안전 정지 (%d칸 이동)" % [detected_lbl, steps_taken]
				break

	_save_field_state_to_global()
	_refresh_field_grid_ui()
	_center_camera_on_player()
	if not stop_reason.is_empty():
		_set_status(stop_reason)
	elif steps_taken > 0:
		_set_status("★ 안전 통로 빠른 이동 완료 (%d칸 이동 · 피로도 정상 합산)" % steps_taken)


func _get_compass_direction_kr(from_pos: Vector2i, to_pos: Vector2i) -> String:
	var dx: int = to_pos.x - from_pos.x
	var dy: int = to_pos.y - from_pos.y
	if dx == 0 and dy == 0:
		return "현재 위치"
	var ns: String = "북" if dy < 0 else ("남" if dy > 0 else "")
	var ew: String = "동" if dx > 0 else ("서" if dx < 0 else "")
	if not ns.is_empty() and not ew.is_empty():
		if absi(dx) >= absi(dy) * 2:
			return ew
		if absi(dy) >= absi(dx) * 2:
			return ns
		return ns + ew
	return ns + ew


func _build_compass_hint_text() -> String:
	if _mode != ExploreMode.FIELD_GRID or _field_tiles.is_empty():
		return ""
	var nearest_camp := Vector2i(-1, -1)
	var nearest_camp_dist: int = 9999
	var remaining_camps: int = 0

	var nearest_mini := Vector2i(-1, -1)
	var nearest_mini_dist: int = 9999
	var remaining_minis: int = 0

	var nearest_boss := Vector2i(-1, -1)
	var nearest_boss_dist: int = 9999
	var has_uncleared_boss: bool = false

	var nearest_outpost := Vector2i(-1, -1)
	var nearest_outpost_dist: int = 9999
	var remaining_outposts: int = 0

	var exit_pos := Vector2i(-1, -1)
	var exit_dist: int = 9999

	for pos in _field_tiles:
		var t: Dictionary = _field_tiles[pos]
		var tt: int = int(t.get("type", FieldTileType.EMPTY))
		var cleared: bool = bool(t.get("cleared", false))
		var dist: int = absi(pos.x - _player_pos.x) + absi(pos.y - _player_pos.y)
		if tt == FieldTileType.LARGE_CAMP and not cleared:
			remaining_camps += 1
			if dist < nearest_camp_dist:
				nearest_camp_dist = dist
				nearest_camp = pos
		elif tt == FieldTileType.MINI_DUNGEON_PORTAL and not cleared:
			remaining_minis += 1
			if dist < nearest_mini_dist:
				nearest_mini_dist = dist
				nearest_mini = pos
		elif (tt == FieldTileType.BOSS and not cleared) or (tt == FieldTileType.EXIT and not bool(t.get("boss_defeated", false))):
			has_uncleared_boss = true
			if dist < nearest_boss_dist:
				nearest_boss_dist = dist
				nearest_boss = pos
		elif tt == FieldTileType.OUTPOST and not cleared:
			remaining_outposts += 1
			if dist < nearest_outpost_dist:
				nearest_outpost_dist = dist
				nearest_outpost = pos
		elif tt == FieldTileType.EXIT:
			if dist < exit_dist:
				exit_dist = dist
				exit_pos = pos

	var parts: PackedStringArray = []
	if remaining_camps > 0 and nearest_camp.x >= 0:
		parts.append("⚔대형야영지(%d): %s %d칸" % [remaining_camps, _get_compass_direction_kr(_player_pos, nearest_camp), nearest_camp_dist])
	if remaining_minis > 0 and nearest_mini.x >= 0:
		parts.append("🌀미니던전(%d): %s %d칸" % [remaining_minis, _get_compass_direction_kr(_player_pos, nearest_mini), nearest_mini_dist])
	if has_uncleared_boss and nearest_boss.x >= 0:
		parts.append("🔥보스: %s %d칸" % [_get_compass_direction_kr(_player_pos, nearest_boss), nearest_boss_dist])
	if parts.is_empty():
		if remaining_outposts > 0 and nearest_outpost.x >= 0:
			parts.append("전초기지(%d): %s %d칸" % [remaining_outposts, _get_compass_direction_kr(_player_pos, nearest_outpost), nearest_outpost_dist])
		elif exit_pos.x >= 0:
			parts.append("귀환포탈: %s %d칸" % [_get_compass_direction_kr(_player_pos, exit_pos), exit_dist])
	return ("🧭 " + " · ".join(parts)) if not parts.is_empty() else "🧭 모든 핵심 목표 완료"


func _clear_fast_travel_preview() -> void:
	for p in _preview_fast_travel_path:
		var btn: Button = _field_buttons.get(p, null)
		if btn != null and is_instance_valid(btn):
			var tile: Dictionary = _field_tiles.get(p, {})
			if _debug_reveal_all and not bool(tile.get("revealed", false)):
				btn.modulate = Color(0.68, 0.78, 0.95, 0.72)
			else:
				btn.modulate = Color.WHITE
	_preview_fast_travel_path.clear()


func _on_field_tile_hovered(pos: Vector2i) -> void:
	if _mode != ExploreMode.FIELD_GRID or _awaiting_modal or bag_overlay.visible:
		return
	_clear_fast_travel_preview()
	var dist: int = absi(pos.x - _player_pos.x) + absi(pos.y - _player_pos.y)
	if dist <= 1:
		return
	var tile: Dictionary = _field_tiles.get(pos, {})
	if not _is_tile_safe_for_fast_travel(tile):
		return
	var path: Array[Vector2i] = _find_safe_revealed_path(_player_pos, pos)
	if path.size() <= 2:
		return
	_preview_fast_travel_path = path
	for i in range(1, path.size()):
		var p: Vector2i = path[i]
		var btn: Button = _field_buttons.get(p, null)
		if btn != null and is_instance_valid(btn):
			btn.modulate = Color(0.62, 1.0, 1.0, 1.0) if i == path.size() - 1 else Color(0.74, 0.94, 1.0, 1.0)


func _on_field_tile_unhovered(_pos: Vector2i) -> void:
	if not _preview_fast_travel_path.is_empty():
		_clear_fast_travel_preview()


## 1칸 이동 실행: 매복 쿨다운 감소, 이전 타일 기탐사 매복 롤링, 시야 개방, 위협도 및 직군별 이동 피로도 반영
func _execute_field_step_to(pos: Vector2i) -> String:
	_ambush_cooldown_steps = maxi(0, _ambush_cooldown_steps - 1)
	var prev_pos: Vector2i = _player_pos
	_prev_field_pos = prev_pos
	if _field_tiles.has(prev_pos):
		var prev_tile: Dictionary = _field_tiles[prev_pos]
		var prev_type: int = int(prev_tile.get("type", FieldTileType.EMPTY))
		if _ambush_cooldown_steps <= 0 and bool(prev_tile.get("cleared", false)) and not _is_safe_zone_tile(prev_tile) and prev_type != FieldTileType.EXIT:
			prev_tile["ambush_armed"] = (randf() < get_ambush_chance())
		elif _is_safe_zone_tile(prev_tile):
			prev_tile["ambush_armed"] = false

	var tile: Dictionary = _field_tiles[pos]
	_player_pos = pos
	tile["visited"] = true
	tile["identity_known"] = true
	_reveal_around(pos)
	var step_threat: int = 3 if GlobalData.get_calendar_difficulty_mult() <= 1.15 else 4
	var env_g: Dictionary = _get_active_sector_env_gimmick()
	step_threat = maxi(1, step_threat + int(env_g.get("threat_step_delta", 0)))
	_threat_level = mini(100, _threat_level + step_threat)
	_sync_threat_globals()
	var f_changes: Array[Dictionary] = GlobalData.apply_party_move_fatigue()
	var sample_note: String = ""
	if not f_changes.is_empty():
		var parts: PackedStringArray = []
		for ch in f_changes.slice(0, mini(3, f_changes.size())):
			var t_id: String = str(ch.get("trauma_id", ""))
			if t_id.is_empty():
				parts.append("%s+%d" % [ch["name"], int(ch["cost"])])
			else:
				var t_name: String = str(GlobalData.get_temperament_info(t_id).get("name", t_id))
				parts.append("%s+%d[탈진:%s]" % [ch["name"], int(ch["cost"]), t_name])
		sample_note = " (이동 피로: %s)" % ", ".join(parts)

	var vet_unlocks: Array[Dictionary] = GlobalData.record_party_service({"dungeon_steps": 1})
	if not vet_unlocks.is_empty():
		var v_notes: PackedStringArray = []
		for vu in vet_unlocks:
			v_notes.append("%s→[%s]" % [str(vu["hero_name"]), str(vu["temp_name"])])
		sample_note += " ★습관 해금: " + ", ".join(v_notes)

	_save_field_state_to_global()
	_refresh_all_ui()
	call_deferred("_center_camera_on_player")
	return sample_note


func _trigger_supply_tile(tile: Dictionary) -> void:
	tile["cleared"] = true
	var exp_b: Dictionary = GlobalData.get_party_exploration_bonuses()
	var loot_mult: float = GlobalData.get_mode_dungeon_loot_mult()
	var threat_loot_mult: float = float(get_threat_tier_info().get("loot_mult", 1.0))
	var env_sup_mult: float = float(_get_active_sector_env_gimmick().get("supply_bonus_mult", 1.0))
	var sup_mult: float = float(exp_b.get("supply_bonus_mult", 1.0)) * loot_mult * env_sup_mult
	var gold_mult: float = float(exp_b.get("gold_bonus_mult", 1.0)) * threat_loot_mult
	var food_gain: int = roundi(float(randi_range(12, 20)) * sup_mult)
	var mat_gain: int = roundi(float(randi_range(10, 18)) * sup_mult)
	var gold_gain: int = roundi(float(randi_range(15, 28)) * sup_mult * gold_mult)
	GlobalData.apply_deltas({
		"food": food_gain,
		"materials": mat_gain,
		"gold": gold_gain,
	})
	_save_field_state_to_global()
	_refresh_field_grid_ui()
	var bonus_tags: PackedStringArray = []
	if sup_mult > 1.01 or float(exp_b.get("gold_bonus_mult", 1.0)) > 1.01:
		bonus_tags.append("직군/모드 보너스")
	if threat_loot_mult > 1.01:
		bonus_tags.append("고위협 골드+%d%%" % roundi((threat_loot_mult - 1.0) * 100.0))
	var bonus_note: String = (" [%s 적용]" % " · ".join(bonus_tags)) if not bonus_tags.is_empty() else ""
	_show_info_modal(
		"보급 지점 확보!",
		"방치된 군수 물자를 회수했습니다.%s\n식량 +%d, 자재 +%d, 골드 +%d 획득!" % [bonus_note, food_gain, mat_gain, gold_gain]
	)


func _trigger_treasure_tile(tile: Dictionary) -> void:
	tile["cleared"] = true
	var exp_b: Dictionary = GlobalData.get_party_exploration_bonuses()
	var tier_info: Dictionary = get_threat_tier_info()
	var threat_loot_mult: float = float(tier_info.get("loot_mult", 1.0))
	var threat_eq_bonus: float = float(tier_info.get("equip_drop_bonus", 0.0))
	var loot_mult: float = GlobalData.get_mode_dungeon_loot_mult()
	var env_sup_mult: float = float(_get_active_sector_env_gimmick().get("supply_bonus_mult", 1.0))
	var sup_mult: float = float(exp_b.get("supply_bonus_mult", 1.0)) * loot_mult * env_sup_mult
	var gold_mult: float = float(exp_b.get("gold_bonus_mult", 1.0)) * threat_loot_mult
	var gold_gain: int = roundi(float(randi_range(22, 48)) * sup_mult * gold_mult)
	var fine_gain: int = 1 if randf() < minf(0.95, 0.45 * loot_mult) else 0
	var treas_deltas: Dictionary = {"gold": gold_gain}
	if fine_gain > 0:
		treas_deltas["fine_food"] = fine_gain
	GlobalData.apply_deltas(treas_deltas)

	var threat_tag: String = (" [고위협 +%d%%]" % roundi((threat_loot_mult - 1.0) * 100.0)) if threat_loot_mult > 1.01 else ""
	var reward_lines: PackedStringArray = ["골드 +%d%s" % [gold_gain, threat_tag]]
	if fine_gain > 0:
		reward_lines.append("★ 고급 식량 +%d (진귀한 보존 식자재)" % fine_gain)
	# 소비 아이템 / 포션 1~2개 획득
	if not DataManager.items.is_empty():
		var item_rolls: int = 2 if randf() < 0.45 else 1
		for _i in range(item_rolls):
			var picked_item: Dictionary = DataManager.items[randi() % DataManager.items.size()]
			var iid: String = str(picked_item.get("id", ""))
			if not iid.is_empty():
				GlobalData.add_item(iid, 1)
				reward_lines.append("[%s] %s x1" % [str(picked_item.get("rarity", "N")), str(picked_item.get("name", ""))])

	# 기본 65% × 모드 배율 + 고위협 드랍 보너스(+15%/+30%)로 던전 드랍 장비 획득
	var equip_drop_chance: float = minf(0.99, 0.65 * loot_mult + threat_eq_bonus)
	if randf() < equip_drop_chance:
		var drop_tpl: Dictionary = _roll_equipment_drop(_active_field_dungeon.get("drop_equipment_ids", []))
		if not drop_tpl.is_empty():
			reward_lines.append("★ 장비 [%s] %s" % [str(drop_tpl.get("rarity", "N")), str(drop_tpl.get("name", ""))])
	if threat_eq_bonus >= 0.25 and randf() < threat_eq_bonus:
		var bonus_eq: Dictionary = _roll_equipment_drop(_active_field_dungeon.get("drop_equipment_ids", []))
		if not bonus_eq.is_empty():
			reward_lines.append("★ [고위협 추가 드랍] [%s] %s" % [str(bonus_eq.get("rarity", "N")), str(bonus_eq.get("name", ""))])

	_save_field_state_to_global()
	_refresh_field_grid_ui()
	_show_info_modal(
		"★ 보물 상자 발견!",
		"외곽 미궁에 숨겨진 보물 상자를 열었습니다!\n\n[획득 보상]\n• " + "\n• ".join(reward_lines)
	)


func _trigger_trap_tile(tile: Dictionary) -> void:
	tile["cleared"] = true
	var exp_b: Dictionary = GlobalData.get_party_exploration_bonuses()
	var can_disarm: bool = bool(exp_b.get("trap_disarm", false)) or bool(exp_b.get("has_scout", false))
	if can_disarm:
		var loot_mult: float = GlobalData.get_mode_dungeon_loot_mult()
		var mat_gain: int = roundi(float(randi_range(12, 22)) * loot_mult)
		var gold_gain: int = roundi(float(randi_range(16, 30)) * loot_mult)
		GlobalData.apply_deltas({"materials": mat_gain, "gold": gold_gain})
		_save_field_state_to_global()
		_refresh_field_grid_ui()
		var who: String = str(exp_b.get("disarm_hero_name", ""))
		var who_tag: String = who if not who.is_empty() else "척후/해체 전문가"
		_set_status("⚙ [%s]의 사전 대응으로 함정 자동 해체! (자재 +%d, 골드 +%d)" % [who_tag, mat_gain, gold_gain])
		_show_info_modal(
			"⚙ 함정 자동 해체 성공!",
			"[%s]의 함정 해체·정찰 능력으로 매설된 칼날 덫을 무사히 해체했습니다!\n\n• 부품 회수: 자재 +%d\n• 숨겨진 전리품: 골드 +%d" % [who_tag, mat_gain, gold_gain]
		)
		return

	var is_early_year1: bool = GlobalData.get_calendar_difficulty_mult() <= 1.15
	var trap_hp_ratio: float = 0.07 if is_early_year1 else 0.10
	var trap_min_dmg: int = 3 if is_early_year1 else 4
	var trap_fatigue: int = 4 if is_early_year1 else 6
	var dmg_logs: PackedStringArray = []
	for h in GlobalData.get_active_party_heroes():
		var uid: int = int(h.get("uid", -1))
		var cur_hp: int = int(h.get("hp", 0))
		if uid <= 0 or cur_hp <= 0:
			continue
		var max_hp: int = maxi(1, roundi(GlobalData.get_effective_stat(h, "max_hp")))
		var dmg: int = maxi(trap_min_dmg, roundi(float(max_hp) * trap_hp_ratio))
		var new_hp: int = maxi(1, cur_hp - dmg)
		GlobalData.set_hero_hp(uid, new_hp)
		GlobalData.add_hero_fatigue(uid, trap_fatigue)
		dmg_logs.append("%s: HP -%d (%d/%d), 피로 +%d" % [str(h.get("name", "영웅")), cur_hp - new_hp, new_hp, max_hp, trap_fatigue])

	_save_field_state_to_global()
	_refresh_all_ui()
	_set_status("⚠ 함정 발동! 파티 전원 피해 및 피로도 +%d!" % trap_fatigue)
	_show_info_modal(
		"⚠ 함정 발동!",
		"바닥의 숨겨진 가시 덫이 작동해 파티가 피해를 입었습니다!\n(TIP: 척후병·공병대장·연금술사·의적 동행 시 자동 해체)\n\n" + "\n".join(dmg_logs)
	)


func _trigger_gather_tile(tile: Dictionary) -> void:
	tile["cleared"] = true
	var exp_b: Dictionary = GlobalData.get_party_exploration_bonuses()
	var loot_mult: float = GlobalData.get_mode_dungeon_loot_mult()
	var env_sup_mult: float = float(_get_active_sector_env_gimmick().get("supply_bonus_mult", 1.0))
	var sup_mult: float = float(exp_b.get("supply_bonus_mult", 1.0)) * loot_mult * env_sup_mult
	var race_gath: float = float(exp_b.get("race_gather_hunt_bonus_pct", 0.0))
	var total_gath_mult: float = sup_mult * (1.0 + race_gath)
	var wood_gain: int = roundi(float(randi_range(16, 28)) * total_gath_mult)
	var stone_gain: int = roundi(float(randi_range(12, 22)) * total_gath_mult)
	var gather_fine: int = 1 if randf() < minf(0.95, (0.35 + race_gath) * loot_mult) else 0
	var g_deltas: Dictionary = {"wood": wood_gain, "stone": stone_gain}
	if gather_fine > 0:
		g_deltas["fine_food"] = gather_fine
	GlobalData.apply_deltas(g_deltas)

	for h in GlobalData.get_active_party_heroes():
		var uid: int = int(h.get("uid", -1))
		if uid > 0 and int(h.get("hp", 0)) > 0:
			GlobalData.add_hero_fatigue(uid, 2)

	var potion_note: String = ""
	if race_gath > 0.001:
		potion_note += "\n• 종족 채집·사냥 보너스 적용 (+%d%%)" % roundi(race_gath * 100.0)
	if gather_fine > 0:
		potion_note += "\n• 야생 사냥감·특산 식자재 확보: 고급 식량 +%d" % gather_fine
	var gather_item_pool: Array[String] = ["item_hp_potion_small", "item_hp_potion_large", "item_stamina_tonic", "item_party_elixir"]
	var valid_items: Array[Dictionary] = []
	for pid in gather_item_pool:
		var tpl: Dictionary = DataManager.get_item(pid)
		if not tpl.is_empty():
			valid_items.append(tpl)
	if valid_items.is_empty():
		valid_items = DataManager.items
	if not valid_items.is_empty():
		var picked: Dictionary = valid_items[randi() % valid_items.size()]
		GlobalData.add_item(str(picked.get("id", "")), 1)
		potion_note += "\n• 약초·물자 회수: [%s] %s x1" % [str(picked.get("rarity", "N")), str(picked.get("name", "포션"))]

	_save_field_state_to_global()
	_refresh_all_ui()
	_set_status("⛏ 자원 채집 완료! 목재 +%d, 석재 +%d%s" % [wood_gain, stone_gain, (", 고급 식량 +%d" % gather_fine) if gather_fine > 0 else ""])
	_show_info_modal(
		"⛏ 자원 채집지 수확!",
		"폐허의 목재·광맥·약초 군락에서 건설 및 회복 물자를 채집했습니다. (파티 피로 +2)\n\n• 목재 +%d\n• 석재 +%d%s" % [wood_gain, stone_gain, potion_note]
	)


func _trigger_shrine_modal(pos: Vector2i, _tile: Dictionary) -> void:
	var cur_gold: int = GlobalData.get_resource("gold")
	var afflicted_uid: int = -1
	var afflicted_name: String = ""
	var afflicted_temp_name: String = ""
	for h in GlobalData.get_active_party_heroes():
		var negs: Array = GlobalData.get_hero_temperaments_by_category(h)["negative"]
		if not negs.is_empty():
			afflicted_uid = int(h.get("uid", -1))
			afflicted_name = str(h.get("name", "영웅"))
			afflicted_temp_name = str(GlobalData.get_temperament_info(str(negs[0])).get("name", str(negs[0])))
			break
	if afflicted_uid < 0:
		for h in GlobalData.hero_roster:
			var negs: Array = GlobalData.get_hero_temperaments_by_category(h)["negative"]
			if not negs.is_empty():
				afflicted_uid = int(h.get("uid", -1))
				afflicted_name = str(h.get("name", "영웅"))
				afflicted_temp_name = str(GlobalData.get_temperament_info(str(negs[0])).get("name", str(negs[0])))
				break

	var rare_items: Array[Dictionary] = []
	for it in DataManager.items:
		if str(it.get("rarity", "N")) in ["R", "SR", "SSR"]:
			rare_items.append(it)
	var shop_item: Dictionary = rare_items[randi() % rare_items.size()] if not rare_items.is_empty() else (DataManager.items[0] if not DataManager.items.is_empty() else {})
	var shop_item_id: String = str(shop_item.get("id", ""))
	var shop_item_label: String = "[%s] %s" % [str(shop_item.get("rarity", "R")), str(shop_item.get("name", "희귀 영약"))] if not shop_item.is_empty() else "희귀 소비 아이템"

	var cure_label: String = "② 성수 정화 [골드 35]: %s의 [%s] 즉시 제거" % [afflicted_name, afflicted_temp_name] if afflicted_uid > 0 else "② 성수 정화 [골드 35]: (치료할 후유증 없음)"
	var choices: Array[Dictionary] = [
		{
			"label": "①-A 피의 서약: 파티 전원 HP -10%% → 당일 던전 버프 (ATK +6, SPD +3)",
			"disabled": false,
			"action": _on_shrine_buff_hp.bind(pos),
		},
		{
			"label": "①-B 황금 봉헌 [골드 30] → 당일 던전 버프 (ATK +6, SPD +3)",
			"disabled": cur_gold < 30,
			"action": _on_shrine_buff_gold.bind(pos),
		},
		{
			"label": cure_label,
			"disabled": (afflicted_uid <= 0) or (cur_gold < 35),
			"action": _on_shrine_cure_trauma.bind(pos, afflicted_uid),
		},
		{
			"label": "③ 방랑 상인 거래 [골드 30]: %s x1 구매" % shop_item_label,
			"disabled": shop_item_id.is_empty() or (cur_gold < 30),
			"action": _on_shrine_buy_item.bind(pos, shop_item_id),
		},
		{
			"label": "떠나기 (나중에 다시 이용)",
			"disabled": false,
			"action": _close_modal,
		},
	]
	_show_choice_modal(
		"⛩ 고대의 제단 & 방랑 상인",
		"고대의 신성 제단 곁에 떠돌이 상인이 진을 치고 있습니다.\n원하는 축복이나 거래를 선택하세요. (현재 보유 골드: %d)" % cur_gold,
		choices
	)


func _on_shrine_buff_hp(pos: Vector2i) -> void:
	if _field_tiles.has(pos):
		_field_tiles[pos]["cleared"] = true
	for h in GlobalData.get_active_party_heroes():
		var uid: int = int(h.get("uid", -1))
		var cur_hp: int = int(h.get("hp", 0))
		if uid <= 0 or cur_hp <= 0:
			continue
		var max_hp: int = maxi(1, roundi(GlobalData.get_effective_stat(h, "max_hp")))
		var cost_hp: int = maxi(2, roundi(float(max_hp) * 0.10))
		GlobalData.set_hero_hp(uid, maxi(1, cur_hp - cost_hp))
	_run_atk_bonus += 6
	_run_spd_bonus += 3
	GlobalData.dungeon_run_spd_bonus = _run_spd_bonus
	_save_field_state_to_global()
	_close_modal()
	_show_info_modal("⛩ 피의 서약 완료!", "생명력을 바쳐 제단의 전투 축복을 받았습니다!\n당일 던전 내 아군 전원 ATK +6, SPD +3 (누적 ATK +%d, SPD +%d)" % [_run_atk_bonus, _run_spd_bonus])


func _on_shrine_buff_gold(pos: Vector2i) -> void:
	if not GlobalData.spend_resources({"gold": 30}):
		return
	if _field_tiles.has(pos):
		_field_tiles[pos]["cleared"] = true
	_run_atk_bonus += 6
	_run_spd_bonus += 3
	GlobalData.dungeon_run_spd_bonus = _run_spd_bonus
	_save_field_state_to_global()
	_close_modal()
	_show_info_modal("⛩ 황금 봉헌 완료!", "제단에 공물을 바쳐 전투 축복을 얻었습니다!\n당일 던전 내 아군 전원 ATK +6, SPD +3 (누적 ATK +%d, SPD +%d)" % [_run_atk_bonus, _run_spd_bonus])


func _on_shrine_cure_trauma(pos: Vector2i, hero_uid: int) -> void:
	var res: Dictionary = GlobalData.cure_hero_negative_temperament(hero_uid, {"gold": 35})
	if not bool(res.get("cured", false)):
		return
	if _field_tiles.has(pos):
		_field_tiles[pos]["cleared"] = true
	_save_field_state_to_global()
	_close_modal()
	_show_info_modal("⛩ 제단 성수 정화 완료!", "영웅의 [%s] 후유증(부정 기질)이 깨끗이 정화되었습니다!" % str(res.get("removed_name", "부정 기질")))


func _on_shrine_buy_item(pos: Vector2i, item_id: String) -> void:
	if item_id.is_empty() or not GlobalData.spend_resources({"gold": 30}):
		return
	GlobalData.add_item(item_id, 1)
	if _field_tiles.has(pos):
		_field_tiles[pos]["cleared"] = true
	_save_field_state_to_global()
	_close_modal()
	var it: Dictionary = DataManager.get_item(item_id)
	_show_info_modal("🎒 희귀 아이템 구매 완료!", "[%s] %s x1을 획득해 탐험 가방에 보관했습니다!" % [str(it.get("rarity", "R")), str(it.get("name", item_id))])


func _open_vault_modal(pos: Vector2i, _tile: Dictionary) -> void:
	var exp_b: Dictionary = GlobalData.get_party_exploration_bonuses()
	var has_disarm: bool = bool(exp_b.get("trap_disarm", false))
	var disarm_hero: String = str(exp_b.get("disarm_hero_name", "해체 전문가"))
	var vault_cost := {"gold": 40, "materials": 20}
	var can_pay: bool = GlobalData.can_afford(vault_cost)
	var choices: Array[Dictionary] = []
	if has_disarm:
		choices.append({
			"label": "★ [%s] 정밀 해정으로 무료 개방 (TRAP_DISARM 특성)" % disarm_hero,
			"disabled": false,
			"action": _on_vault_unlock_confirmed.bind(pos, true),
		})
	choices.append({
		"label": "자물쇠 강제 개방 (골드 40, 자재 20 투입)",
		"disabled": not can_pay,
		"action": _on_vault_unlock_confirmed.bind(pos, false),
	})
	choices.append({
		"label": "잠금 유지 · 돌아서기",
		"disabled": false,
		"action": _close_modal,
	})
	_show_choice_modal(
		"🔒 잠긴 비밀 보관고",
		"두꺼운 룬 자물쇠로 봉인된 고대 비밀 보관고입니다.\n일반 이동으로는 들어갈 수 없으며, 자원을 투입해 강제 개방하거나 TRAP_DISARM 특성 영웅(공병대장/연금술사/의적)이 무료로 해정해야 합니다.\n\n[예상 보상] SR/SSR 고등급 장비 확정 + 대량 골드·자재",
		choices
	)


func _on_vault_unlock_confirmed(pos: Vector2i, is_free: bool) -> void:
	var vault_cost := {"gold": 40, "materials": 20}
	if not is_free:
		if not GlobalData.spend_resources(vault_cost):
			return
	_close_modal()
	if pos != _player_pos:
		_execute_field_step_to(pos)
	if _field_tiles.has(pos):
		_field_tiles[pos]["cleared"] = true
	var gold_gain: int = roundi(float(randi_range(60, 100)) * float(get_threat_tier_info().get("loot_mult", 1.0)))
	var mat_gain: int = randi_range(25, 40)
	GlobalData.apply_deltas({"gold": gold_gain, "materials": mat_gain})
	var drop_tpl: Dictionary = _roll_high_tier_equipment_drop()
	var eq_line: String = "\n• ★ 고등급 장비: [%s] %s" % [str(drop_tpl.get("rarity", "SR")), str(drop_tpl.get("name", "고등급 장비"))] if not drop_tpl.is_empty() else ""
	_save_field_state_to_global()
	_refresh_all_ui()
	_set_status("🔓 비밀 보관고 개방 성공! 골드 +%d, 자재 +%d 획득" % [gold_gain, mat_gain])
	_show_info_modal(
		"🔓 비밀 보관고 전리품 획득!",
		"%s으로 비밀 보관고를 열었습니다!\n\n[획득 전리품]\n• 골드 +%d\n• 자재 +%d%s" % ["해정 전문가의 손길" if is_free else "강제 돌파", gold_gain, mat_gain, eq_line]
	)


func _get_portal_mini_dungeon(portal_pos: Vector2i) -> Dictionary:
	var bound_id: String = ""
	if _field_tiles.has(portal_pos):
		bound_id = str(_field_tiles[portal_pos].get("mini_dungeon_id", "")).strip_edges()
	if not bound_id.is_empty():
		var found: Dictionary = DataManager.get_dungeon(bound_id)
		if not found.is_empty():
			return found
	var mini_pool: Array[Dictionary] = _pick_matching_dungeons("MINI_ROGUE")
	var chosen: Dictionary = {}
	if not mini_pool.is_empty():
		chosen = mini_pool[randi() % mini_pool.size()]
	elif not _active_mini_dungeon.is_empty():
		chosen = _active_mini_dungeon
	else:
		chosen = {"id": "dun_crimson_crypt", "name": "붉은 지하묘지", "depth": 5, "drop_equipment_ids": []}
	if _field_tiles.has(portal_pos) and not str(chosen.get("id", "")).is_empty():
		_field_tiles[portal_pos]["mini_dungeon_id"] = str(chosen.get("id", ""))
		_save_field_state_to_global()
	return chosen


func _open_portal_modal(portal_pos: Vector2i) -> void:
	var portal_mini: Dictionary = _get_portal_mini_dungeon(portal_pos)
	var mini_name: String = str(portal_mini.get("name", "미니 파밍 던전"))
	var drop_names: PackedStringArray = []
	for eq_id in portal_mini.get("drop_equipment_ids", []):
		var tpl: Dictionary = DataManager.get_equipment(str(eq_id))
		if not tpl.is_empty():
			drop_names.append("[%s] %s" % [str(tpl.get("rarity", "N")), str(tpl.get("name", eq_id))])
	var drop_text: String = ", ".join(drop_names) if not drop_names.is_empty() else "무작위 장비"

	_show_choice_modal(
		"미니 파밍 던전 입구: %s" % mini_name,
		"깊이 %d단계의 분기형 파밍 던전으로 진입하시겠습니까?\n클리어 시 외곽 그리드로 복귀하며 파밍 장비를 획득합니다.\n\n[예상 드랍 장비]\n%s" % [
			int(portal_mini.get("depth", 5)),
			drop_text,
		],
		[
			{"label": "▶ [%s] 진입 (미니 던전 시작)" % mini_name, "action": _on_confirm_enter_mini_rogue.bind(portal_pos)},
			{"label": "나중에 진입하기", "action": _close_modal},
		]
	)


func _on_confirm_enter_mini_rogue(portal_pos: Vector2i) -> void:
	_close_modal()
	_enter_mini_rogue(portal_pos)


func _open_exit_modal() -> void:
	_show_choice_modal(
		"외곽 귀환 포탈",
		"탐험 성과를 챙겨 안전하게 마을(정산)로 귀환하시겠습니까?",
		[
			{"label": "마을로 귀환 (하루 정산으로 이동)", "action": _on_confirm_return_to_town},
			{"label": "외곽 탐험 계속하기", "action": _close_modal},
		]
	)


# ==========================================
# MINI_ROGUE (분기형 미니 파밍 던전)
# ==========================================
func _enter_mini_rogue(portal_pos: Vector2i) -> void:
	_mode = ExploreMode.MINI_ROGUE
	_active_portal_pos = portal_pos
	_pending_rogue_target_id = -1
	_active_mini_dungeon = _get_portal_mini_dungeon(portal_pos).duplicate(true)
	_sync_active_dungeon_difficulty_bonus()
	_rogue_nodes.clear()
	_rogue_edges.clear()
	_rogue_cleared_ids.clear()
	_rogue_traveled_edges.clear()
	_rogue_current_id = 0
	_prev_rogue_node_id = -1

	var depth: int = clampi(int(_active_mini_dungeon.get("depth", 5)), 4, 6)
	var mid_layers: int = depth - 2
	var layers: Array = []

	var start_node := _make_rogue_node(0, RogueRoomType.START, 0, Vector2(0.08, 0.50))
	_rogue_nodes.append(start_node)
	layers.append([start_node])

	var next_id: int = 1
	var mid_pool: Array[RogueRoomType] = [
		RogueRoomType.BATTLE,
		RogueRoomType.ELITE,
		RogueRoomType.MYSTERY,
		RogueRoomType.CAMP,
		RogueRoomType.TREASURE,
	]
	var has_any_camp: bool = false
	var has_any_reward_room: bool = false
	for layer_idx in range(1, mid_layers + 1):
		var count: int = 2 if (layer_idx == 1 or layer_idx == mid_layers) else randi_range(2, 3)
		var layer_nodes: Array = []
		var x_ratio: float = lerp(0.24, 0.74, float(layer_idx - 1) / maxf(1.0, float(mid_layers - 1)))

		# 레이어 내 중복 방 타입 제거(분기 선택 다양성 보장)
		var layer_types: Array[RogueRoomType] = []
		var avail_pool: Array[RogueRoomType] = mid_pool.duplicate()
		avail_pool.shuffle()
		if layer_idx == 1:
			layer_types.append(RogueRoomType.BATTLE)
			avail_pool.erase(RogueRoomType.BATTLE)
		elif layer_idx == mid_layers:
			var guaranteed_tail: RogueRoomType = RogueRoomType.CAMP if not has_any_camp else (RogueRoomType.TREASURE if not has_any_reward_room else (RogueRoomType.CAMP if randf() < 0.5 else RogueRoomType.TREASURE))
			layer_types.append(guaranteed_tail)
			avail_pool.erase(guaranteed_tail)
			if not has_any_reward_room and guaranteed_tail == RogueRoomType.CAMP and count >= 2:
				var rew_pick: RogueRoomType = RogueRoomType.TREASURE if randf() < 0.6 else RogueRoomType.ELITE
				layer_types.append(rew_pick)
				avail_pool.erase(rew_pick)
		while layer_types.size() < count and not avail_pool.is_empty():
			layer_types.append(avail_pool.pop_front())
		layer_types.shuffle()

		for i in range(count):
			var y_ratio: float = 0.50 if count == 1 else lerp(0.20, 0.80, float(i) / float(count - 1))
			var r_type: RogueRoomType = layer_types[i]
			if r_type == RogueRoomType.CAMP:
				has_any_camp = true
			if r_type == RogueRoomType.TREASURE or r_type == RogueRoomType.ELITE:
				has_any_reward_room = true
			var node := _make_rogue_node(next_id, r_type, layer_idx, Vector2(x_ratio, y_ratio))
			next_id += 1
			_rogue_nodes.append(node)
			layer_nodes.append(node)
		layers.append(layer_nodes)

	var boss_node := _make_rogue_node(next_id, RogueRoomType.BOSS, depth - 1, Vector2(0.91, 0.50))
	_rogue_nodes.append(boss_node)
	layers.append([boss_node])

	for layer_i in range(layers.size() - 1):
		var cur_layer: Array = layers[layer_i]
		var nxt_layer: Array = layers[layer_i + 1]
		for u_idx in range(cur_layer.size()):
			var u_node: Dictionary = cur_layer[u_idx]
			var target_idx: int = mini(u_idx, nxt_layer.size() - 1)
			_connect_rogue_nodes(u_node, nxt_layer[target_idx])
			if nxt_layer.size() > 1 and (cur_layer.size() == 1 or randf() < 0.5):
				var alt_idx: int = (target_idx + 1) % nxt_layer.size()
				_connect_rogue_nodes(u_node, nxt_layer[alt_idx])
		for v_node in nxt_layer:
			if not _has_incoming_rogue_edge(int(v_node["id"])):
				var prev_node: Dictionary = cur_layer[randi() % cur_layer.size()]
				_connect_rogue_nodes(prev_node, v_node)

	_rogue_cleared_ids.append(0)
	_build_rogue_views()
	_save_mini_rogue_state_to_global()
	_set_status("[%s] 진입 완료! 연결된 다음 분기 노드를 선택해 파밍하세요." % str(_active_mini_dungeon.get("name", "미니 던전")))
	_refresh_all_ui()


func _make_rogue_node(node_id: int, r_type: RogueRoomType, layer: int, norm_pos: Vector2) -> Dictionary:
	return {
		"id": node_id,
		"type": r_type,
		"layer": layer,
		"norm_pos": norm_pos,
		"next_ids": [],
	}


func _connect_rogue_nodes(from_node: Dictionary, to_node: Dictionary) -> void:
	var to_id: int = int(to_node["id"])
	var next_ids: Array = from_node["next_ids"]
	if next_ids.has(to_id):
		return
	next_ids.append(to_id)
	_rogue_edges.append({"from": int(from_node["id"]), "to": to_id})


func _has_incoming_rogue_edge(target_id: int) -> bool:
	for edge in _rogue_edges:
		if int(edge["to"]) == target_id:
			return true
	return false


func _get_rogue_node(node_id: int) -> Dictionary:
	for n in _rogue_nodes:
		if int(n["id"]) == node_id:
			return n
	return {}


func _build_rogue_views() -> void:
	GlobalData.clear_children(lines_layer)
	GlobalData.clear_children(nodes_layer)
	_rogue_node_views.clear()

	for edge in _rogue_edges:
		var line := Line2D.new()
		line.width = 4.0
		line.default_color = COLOR_LINE_DEFAULT
		line.antialiased = true
		lines_layer.add_child(line)
		edge["line"] = line

	for node in _rogue_nodes:
		var n_id: int = int(node["id"])
		var root := Control.new()
		root.size = NODE_SIZE

		var bg := Panel.new()
		bg.set_anchors_preset(Control.PRESET_FULL_RECT)
		bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
		root.add_child(bg)

		var btn := Button.new()
		btn.set_anchors_preset(Control.PRESET_FULL_RECT)
		btn.flat = true
		btn.expand_icon = true
		btn.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		btn.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
		btn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		btn.add_theme_font_size_override("font_size", 13)
		btn.pressed.connect(_on_rogue_node_pressed.bind(n_id))
		root.add_child(btn)

		nodes_layer.add_child(root)
		_rogue_node_views[n_id] = {"root": root, "bg": bg, "button": btn}

	call_deferred("_layout_rogue_elements")


func _layout_rogue_elements() -> void:
	if _mode != ExploreMode.MINI_ROGUE or _rogue_nodes.is_empty():
		return
	var canvas_size: Vector2 = rogue_layer.size
	if canvas_size.x <= 10.0 or canvas_size.y <= 10.0:
		return

	var max_layer: int = 0
	var layer_counts: Dictionary = {}
	for node in _rogue_nodes:
		var ly: int = int(node.get("layer", 0))
		max_layer = maxi(max_layer, ly)
		layer_counts[ly] = int(layer_counts.get(ly, 0)) + 1
	var max_per_layer: int = 2
	for ly in layer_counts:
		max_per_layer = maxi(max_per_layer, int(layer_counts[ly]))

	var col_count: int = maxi(4, max_layer + 1)
	var usable_w: float = maxf(320.0, canvas_size.x * 0.90)
	var usable_h: float = maxf(200.0, canvas_size.y * 0.84)
	var dyn_w: float = clampf((usable_w / float(col_count)) - 18.0, 126.0, NODE_SIZE.x)
	var dyn_h: float = clampf((usable_h / float(max_per_layer)) - 18.0, 68.0, NODE_SIZE.y)
	var node_sz := Vector2(dyn_w, dyn_h)
	var dyn_font: int = 12 if dyn_w < 158.0 else 13

	var centers: Dictionary = {}
	for node in _rogue_nodes:
		var n_id: int = int(node["id"])
		if not _rogue_node_views.has(n_id):
			continue
		var norm: Vector2 = node["norm_pos"]
		var raw_center := Vector2(norm.x * canvas_size.x, norm.y * canvas_size.y)
		var clamped_pos := Vector2(
			clampf(raw_center.x - node_sz.x * 0.5, 8.0, maxf(8.0, canvas_size.x - node_sz.x - 8.0)),
			clampf(raw_center.y - node_sz.y * 0.5, 8.0, maxf(8.0, canvas_size.y - node_sz.y - 8.0))
		)
		centers[n_id] = clamped_pos + node_sz * 0.5
		var root: Control = _rogue_node_views[n_id]["root"]
		root.position = clamped_pos
		root.size = node_sz
		var btn: Button = _rogue_node_views[n_id]["button"]
		btn.add_theme_font_size_override("font_size", dyn_font)

	for edge in _rogue_edges:
		var line: Line2D = edge.get("line")
		if line == null:
			continue
		var from_id: int = int(edge["from"])
		var to_id: int = int(edge["to"])
		if centers.has(from_id) and centers.has(to_id):
			line.points = PackedVector2Array([centers[from_id], centers[to_id]])


func _on_rogue_node_pressed(node_id: int) -> void:
	if _mode != ExploreMode.MINI_ROGUE or _awaiting_modal or bag_overlay.visible:
		return
	var current_node: Dictionary = _get_rogue_node(_rogue_current_id)
	var reachable: Array = current_node.get("next_ids", [])
	if not reachable.has(node_id):
		return

	var target: Dictionary = _get_rogue_node(node_id)
	if target.is_empty():
		return

	var r_type_int: int = int(target["type"])
	# 전투 노드는 승리 시점에만 현재 노드·간선을 확정(중도 저장/로드 및 후퇴 시 무결성 보장)
	# 정예·보스 노드는 전투 전 정찰 미리보기 모달을 거쳐 [전투 돌입 / 가방 정비 / 우회] 선택 제공
	if r_type_int == RogueRoomType.ELITE:
		_save_mini_rogue_state_to_global()
		_open_combat_scout_modal("ROGUE_ELITE", false, true, "NORMAL", Vector2i(-1, -1), node_id)
		return
	if r_type_int == RogueRoomType.BOSS:
		_save_mini_rogue_state_to_global()
		_open_combat_scout_modal("ROGUE_BOSS", true, false, "MINIBOSS", Vector2i(-1, -1), node_id)
		return
	if r_type_int == RogueRoomType.BATTLE:
		_pending_rogue_target_id = node_id
		_save_mini_rogue_state_to_global()
		_pending_combat_context = "ROGUE_BATTLE"
		_launch_offense_combat(false, false)
		return

	_prev_rogue_node_id = _rogue_current_id
	var edge_vec := Vector2i(_rogue_current_id, node_id)
	if not _rogue_traveled_edges.has(edge_vec):
		_rogue_traveled_edges.append(edge_vec)
	_rogue_current_id = node_id
	_threat_level = mini(100, _threat_level + 4)
	_save_mini_rogue_state_to_global()
	_refresh_all_ui()

	match r_type_int:
		RogueRoomType.MYSTERY:
			_trigger_mystery_event({})
		RogueRoomType.CAMP:
			_trigger_camp_modal()
		RogueRoomType.TREASURE:
			_trigger_treasure_modal()


# ==========================================
# 전투 전 적 정찰 미리보기 모달 & 외곽 현장 야영
# ==========================================
func _build_combat_scout_preview_text(
	context_tag: String,
	is_boss: bool,
	is_elite: bool,
	encounter_type: String,
	field_pos: Vector2i
) -> String:
	var season_key: String = TimeManager.get_season_key()
	var cal_mult: float = GlobalData.get_calendar_difficulty_mult()
	var eff_text: String = GlobalData.format_effective_difficulty_text()
	var tier_info: Dictionary = get_threat_tier_info()
	var threat_enemy_m: float = float(tier_info.get("enemy_mult", 1.0))
	var threat_loot_m: float = float(tier_info.get("loot_mult", 1.0))
	var threat_eq_b: float = float(tier_info.get("equip_drop_bonus", 0.0))
	var prefer_rebel: bool = GlobalData.is_rebellion_humanoid_preferred()
	var is_early_year1: bool = (cal_mult <= 1.15)
	var total_days: int = TimeManager.get_total_days()

	# 예상 적 속성
	var elem_names: PackedStringArray = []
	for e in GlobalData.upcoming_defense_elements:
		var en: String = DataManager.get_element_name(e)
		if not elem_names.has(en):
			elem_names.append(en)
	if field_pos != Vector2i(-1, -1) and _field_tiles.has(field_pos):
		var tile_elem: String = DataManager.get_element_name(str(_field_tiles[field_pos].get("element", "")))
		if not tile_elem.is_empty() and not elem_names.has(tile_elem):
			elem_names.append(tile_elem)
	var elem_str: String = ", ".join(elem_names) if not elem_names.is_empty() else "미확인"

	# 예상 적 규모 & 대표 개체 샘플 (OffenseScene._spawn_enemies_from_data와 동일 기준)
	var scale_str: String = ""
	var sample_names: PackedStringArray = []
	if is_boss:
		var is_miniboss_req: bool = (encounter_type.strip_edges().to_upper() == "MINIBOSS" or context_tag == "ROGUE_BOSS")
		var b_tier_key: String = "MINIBOSS" if is_miniboss_req else "BOSS"
		var b_elems: Array[String] = _get_active_theme_elements(context_tag == "ROGUE_BOSS")
		var boss_pool: Array[Dictionary] = DataManager.get_enemies_for_context(season_key, b_tier_key, b_elems, prefer_rebel, cal_mult)
		if boss_pool.is_empty():
			boss_pool = DataManager.get_enemies_for_context(season_key, b_tier_key, [], prefer_rebel, cal_mult)
		var total_cnt: int = 3 if (is_early_year1 or is_miniboss_req) else 4
		var b_role_lbl: String = "중간보스 1" if is_miniboss_req else "진보스(BOSS) 1"
		scale_str = "총 %d기 (%s)" % [total_cnt, ("일반 2 + " + b_role_lbl) if (is_early_year1 or is_miniboss_req) else ("일반 2 + 정예 1 + " + b_role_lbl)]
		for bp in boss_pool.slice(0, mini(2, boss_pool.size())):
			sample_names.append(str(bp.get("name", "중간보스" if is_miniboss_req else "보스")))
	elif is_elite:
		var elite_pool: Array[Dictionary] = DataManager.get_enemies_for_context(season_key, "ELITE", [], prefer_rebel, cal_mult)
		var total_cnt: int = 2 if is_early_year1 else 3
		scale_str = "총 %d기 (%s)" % [total_cnt, "일반 1 + 정예 1" if is_early_year1 else "일반 2 + 정예 1"]
		for ep in elite_pool.slice(0, mini(2, elite_pool.size())):
			sample_names.append(str(ep.get("name", "정예")))
	else:
		var normal_pool: Array[Dictionary] = DataManager.get_enemies_for_context(season_key, "NORMAL", GlobalData.upcoming_defense_elements, prefer_rebel, cal_mult)
		var base_cnt: int = 2 if cal_mult <= 1.07 else (3 if is_early_year1 else 4)
		if total_days <= 10 and base_cnt > 1:
			base_cnt = maxi(1, base_cnt - 1)
		scale_str = "총 %d기 (전초 주둔군)" % base_cnt
		for np in normal_pool.slice(0, mini(3, normal_pool.size())):
			sample_names.append(str(np.get("name", "몬스터")))
	var sample_str: String = (" — 예상 개체: " + ", ".join(sample_names)) if not sample_names.is_empty() else ""

	# 매복 / 선제 기습 판정
	var ambush_str: String = "★ 아군 선제 기습 우위! (사전 식별 완료 — 아군 선공 버프 적용)" if encounter_type == "AMBUSH_ALLY" else "정면 교전 (일반 개시)"

	var lines: PackedStringArray = [
		"■ 정찰 보고서",
		"• 예상 적 속성: [%s]" % elem_str,
		"• 예상 적 규모: %s%s" % [scale_str, sample_str],
		"• 위험 배율: %s  ×  위협도 보정 ×%.2f %s" % [eff_text, threat_enemy_m, str(tier_info.get("tag", ""))],
		"• 교전 형태: %s" % ambush_str,
	]

	if threat_loot_m > 1.01 or threat_eq_b > 0.01:
		lines.append("• ★ 고위협 리스크 보너스: 전리품 골드 +%d%% · 장비 드랍률 +%d%%" % [
			roundi((threat_loot_m - 1.0) * 100.0),
			roundi(threat_eq_b * 100.0),
		])

	if context_tag == "OUTPOST":
		var cur_stacks: int = GlobalData.outpost_weakened_stacks
		var next_stacks: int = mini(4, cur_stacks + 1)
		var next_cnt_red: int = mini(28, next_stacks * 8)
		var next_stat_red: int = mini(25, next_stacks * 7)
		lines.append("")
		lines.append("■ 전초기지 격파 전략 효과")
		lines.append("• 다음 디펜스 약화: 스택 %d → %d/4 (적 물량 -%d%% · 적 스탯 -%d%% 누적)" % [cur_stacks, next_stacks, next_cnt_red, next_stat_red])
		lines.append("• 추가 전술 성과: 반경 2칸 정찰 시야 개방 + 인접 바위 장벽 1곳 붕괴")
	elif context_tag == "FIELD_BOSS":
		lines.append("")
		lines.append("■ 보스 격파 보상")
		lines.append("• 귀환 포탈 해방 + 대량 자원/고급 식량 + 확정 SR/SSR 고등급 장비")
	elif context_tag == "ROGUE_ELITE":
		lines.append("")
		lines.append("■ 정예 수호대 보상")
		lines.append("• 미니 던전 전용 파밍 장비 드랍 + 다량 골드/경험치")
	elif context_tag == "ROGUE_BOSS":
		lines.append("")
		lines.append("■ 미니 던전 중간보스 보상")
		lines.append("• 고급 식량 + 확정 파밍 장비 + 🏺 유물 드래프트 획득 후 구획 그리드 복귀")

	# 파티 상태 간이 점검 경고
	var warn_parts: PackedStringArray = []
	for h in GlobalData.get_active_party_heroes():
		var hp: int = int(h.get("hp", 0))
		var max_hp: int = maxi(1, roundi(GlobalData.get_effective_stat(h, "max_hp")))
		if not GlobalData.can_hero_deploy(h):
			warn_parts.append("%s(출전불가)" % str(h.get("name", "영웅")))
		elif float(hp) / float(max_hp) <= 0.40 or GlobalData.is_hero_tired(h):
			warn_parts.append("%s(HP %d%%·피로 %d%%)" % [str(h.get("name", "영웅")), roundi(float(hp) * 100.0 / float(max_hp)), int(h.get("fatigue", 0))])
	if not warn_parts.is_empty():
		lines.append("")
		lines.append("⚠ 출정 파티 주의: " + ", ".join(warn_parts))

	return "\n".join(lines)


func _open_combat_scout_modal(
	context_tag: String,
	is_boss: bool,
	is_elite: bool,
	encounter_type: String,
	field_pos: Vector2i,
	rogue_node_id: int
) -> void:
	var title_map := {
		"OUTPOST": "⚔ 전초기지 정찰 보고",
		"FIELD_BOSS": "☠ 구획 진보스(BOSS) 정찰 보고",
		"ROGUE_ELITE": "⚔ 정예 수호대 정찰 보고",
		"ROGUE_BOSS": "☠ 미니 던전 중간보스 정찰 보고",
	}
	var modal_title: String = str(title_map.get(context_tag, "⚔ 전투 전 정찰 보고"))
	var preview_txt: String = _build_combat_scout_preview_text(context_tag, is_boss, is_elite, encounter_type, field_pos)
	_show_choice_modal(
		modal_title,
		preview_txt,
		[
			{
				"label": "⚔ 전투 돌입",
				"action": _on_scout_confirm_combat.bind(context_tag, is_boss, is_elite, encounter_type, field_pos, rogue_node_id),
			},
			{
				"label": "🎒 가방 정비 (포션/회복 후 재진입)",
				"action": _on_scout_open_bag,
			},
			{
				"label": "↩ 우회 / 물러서기",
				"action": _close_modal,
			},
		]
	)


func _on_scout_confirm_combat(
	context_tag: String,
	is_boss: bool,
	is_elite: bool,
	encounter_type: String,
	field_pos: Vector2i,
	rogue_node_id: int
) -> void:
	_close_modal()
	_pending_combat_context = context_tag
	if field_pos != Vector2i(-1, -1):
		_pending_combat_target_pos = field_pos
	if rogue_node_id >= 0:
		_pending_rogue_target_id = rogue_node_id
	var extra_ctx: Dictionary = {}
	if context_tag == "ROGUE_BOSS":
		extra_ctx = _build_theme_boss_context(true)
	elif context_tag == "FIELD_BOSS":
		extra_ctx = _build_theme_boss_context(false)
	_launch_offense_combat(is_boss, is_elite, encounter_type, extra_ctx)


func _on_scout_open_bag() -> void:
	_close_modal()
	_open_bag_overlay()


func _open_field_camp_modal() -> void:
	if _mode != ExploreMode.FIELD_GRID or _awaiting_modal or bag_overlay.visible:
		return
	var cur_tile: Dictionary = _field_tiles.get(_player_pos, {})
	var in_safe: bool = _is_safe_zone_tile(cur_tile)
	var exp_b: Dictionary = GlobalData.get_party_exploration_bonuses()
	var camp_mult: float = float(exp_b.get("camp_bonus_mult", 1.0))
	var has_sense: bool = bool(exp_b.get("danger_sense", false))
	var cur_food: int = GlobalData.get_resource("food")

	var big_hp_pct: int = roundi(25.0 * camp_mult)
	var big_mp_pct: int = roundi(30.0 * camp_mult)
	var big_fat: int = roundi(30.0 * camp_mult)
	var big_ambush: int = 0 if in_safe else (12 if has_sense else 25)
	var big_threat: int = 4 if in_safe else 12

	var small_hp_pct: int = roundi(12.0 * camp_mult)
	var small_mp_pct: int = roundi(15.0 * camp_mult)
	var small_fat: int = roundi(15.0 * camp_mult)
	var small_ambush: int = 0 if in_safe else (5 if has_sense else 10)
	var small_threat: int = 2 if in_safe else 6

	var safe_note: String = (
		"✦ 현재 [안전지대] 내부입니다! 야간 기습 위험이 0%이며 위협도 상승도 크게 줄어듭니다."
		if in_safe
		else "⚠ 개방된 황무지에서 불을 피우면 위협도가 상승하고 야간 기습을 받을 위험이 있습니다.%s" % (" ([위험 감지]로 기습 확률 반감!)" if has_sense else "")
	)
	var bonus_tag: String = " [야영특성+50%!]" if camp_mult > 1.01 else ""

	_show_choice_modal(
		"🏕 외곽 현장 야영 (현재 식량: %d)%s" % [cur_food, bonus_tag],
		"식량을 소비해 현재 위치에서 출정 파티의 체력·마나·피로도를 회복합니다.\n\n%s" % safe_note,
		[
			{
				"label": "식량 15 · 본격 야영 → HP +%d%% · MP +%d%% · 피로 -%d (위협 +%d · 기습 %d%%)" % [big_hp_pct, big_mp_pct, big_fat, big_threat, big_ambush],
				"disabled": cur_food < 15,
				"action": _on_field_camp_execute.bind(15, float(big_hp_pct) / 100.0, float(big_mp_pct) / 100.0, big_fat, big_threat, float(big_ambush) / 100.0),
			},
			{
				"label": "식량 8 · 간이 숙영 → HP +%d%% · MP +%d%% · 피로 -%d (위협 +%d · 기습 %d%%)" % [small_hp_pct, small_mp_pct, small_fat, small_threat, small_ambush],
				"disabled": cur_food < 8,
				"action": _on_field_camp_execute.bind(8, float(small_hp_pct) / 100.0, float(small_mp_pct) / 100.0, small_fat, small_threat, float(small_ambush) / 100.0),
			},
			{
				"label": "취소 (탐험 계속)",
				"action": _close_modal,
			},
		]
	)


func _on_field_camp_execute(food_cost: int, hp_ratio: float, mp_ratio: float, fat_rec: int, threat_gain: int, ambush_prob: float) -> void:
	if not GlobalData.spend_resources({"food": food_cost}):
		return
	GlobalData.recover_party_fatigue(fat_rec)
	var party_targets: Array[Dictionary] = GlobalData.get_active_party_heroes()
	if party_targets.is_empty():
		party_targets = GlobalData.hero_roster
	var healed_cnt: int = 0
	for h in party_targets:
		var uid: int = int(h.get("uid", -1))
		if uid > 0 and int(h.get("hp", 0)) > 0:
			var max_hp: int = maxi(1, roundi(GlobalData.get_effective_stat(h, "max_hp")))
			var max_mp: int = maxi(0, roundi(GlobalData.get_effective_stat(h, "max_mana")))
			GlobalData.heal_hero(uid, maxi(1, roundi(float(max_hp) * hp_ratio)))
			if max_mp > 0:
				GlobalData.restore_hero_mana(uid, maxi(1, roundi(float(max_mp) * mp_ratio)))
			healed_cnt += 1

	_threat_level = mini(100, _threat_level + threat_gain)
	_sync_threat_globals()
	_save_field_state_to_global()
	_close_modal()

	if ambush_prob > 0.001 and randf() < ambush_prob:
		_set_status("⚠ 야영지 모닥불 연기에 이끌린 적의 야간 기습 발생!")
		_show_choice_modal(
			"⚠ 야영지 야간 기습!",
			"야영으로 체력·피로는 회복했지만 (파티 %d명 회복, 위협도 +%d),\n모닥불 연기를 포착한 적 척후대가 기습해 왔습니다!" % [healed_cnt, threat_gain],
			[
				{"label": "⚔ 긴급 요격 (전투 돌입)", "action": _on_field_camp_ambush_start},
			]
		)
		return

	_set_status("🏕 현장 야영 완료! 파티 %d명 HP·MP·피로 회복 (식량 -%d · 위협도 +%d)" % [healed_cnt, food_cost, threat_gain])
	_show_info_modal(
		"🏕 현장 야영 완료",
		"식량 %d을 소비해 파티 %d명의 HP +%d%% · MP +%d%% · 피로도 -%d을 회복했습니다!\n(위협도 +%d → 현재 %d/100)" % [
			food_cost, healed_cnt, roundi(hp_ratio * 100.0), roundi(mp_ratio * 100.0), fat_rec, threat_gain, _threat_level
		]
	)


func _on_field_camp_ambush_start() -> void:
	_close_modal()
	_pending_combat_target_pos = Vector2i(-1, -1)
	_pending_combat_context = "AMBUSH"
	_launch_offense_combat(false, false, "AMBUSH_ENEMY")


# ==========================================
# 전투 연결 & 이벤트/캠프/장비 드랍 처리
# ==========================================
func _launch_offense_combat(is_boss: bool, is_elite: bool, encounter_type: String = "NORMAL", battle_context: Dictionary = {}) -> void:
	if not _has_deployable_hero():
		_show_choice_modal(
			"출정 불가!",
			"전투에 나설 수 있는 영웅이 없습니다 (전원 탈진 또는 전투불능).\n마을로 귀환해 휴식하세요.",
			[
				{"label": "마을(정산)로 즉시 귀환", "action": _on_confirm_return_to_town},
				{"label": "닫기", "action": _close_modal},
			]
		)
		return

	_sync_threat_globals()
	var threat_mult: float = GlobalData.dungeon_threat_enemy_mult
	GlobalData.dungeon_run_spd_bonus = _run_spd_bonus
	var enriched_ctx: Dictionary = battle_context.duplicate(true)
	var env_g: Dictionary = _get_active_sector_env_gimmick()
	if not env_g.is_empty() and not enriched_ctx.has("environment_gimmick"):
		enriched_ctx["environment_gimmick"] = env_g.duplicate(true)
	if not _active_sector_tpl.is_empty() and not enriched_ctx.has("sector_name"):
		enriched_ctx["sector_name"] = str(_active_sector_tpl.get("name", ""))
	_pending_battle_context = enriched_ctx
	combat_threat_prepared.emit(threat_mult, _threat_level)

	if managed_externally:
		combat_requested.emit(is_boss, _run_atk_bonus, _run_hp_bonus, is_elite, encounter_type)
	else:
		map_root.visible = false
		offense_scene.visible = true
		offense_scene.start_battle(is_boss, _run_atk_bonus, _run_hp_bonus, is_elite, encounter_type, threat_mult, enriched_ctx)


func consume_pending_battle_context() -> Dictionary:
	var out: Dictionary = _pending_battle_context.duplicate(true)
	_pending_battle_context.clear()
	return out


func _get_active_sector_env_gimmick() -> Dictionary:
	if _active_sector_tpl.is_empty():
		return {}
	var eg: Variant = _active_sector_tpl.get("environment_gimmick", {})
	return (eg as Dictionary) if typeof(eg) == TYPE_DICTIONARY else {}


func _on_offense_return_requested(victory: bool, is_boss: bool) -> void:
	if not victory:
		offense_scene.visible = false
		map_root.visible = true
		reset_expedition_runtime_state()
		_set_status("전투 패배 · 긴급 퇴각 완료! 파티가 부상 상태로 마을로 송환됩니다.")
		_finish_dungeon_expedition()
		return
	on_external_combat_victory(is_boss)
	offense_scene.visible = false
	map_root.visible = true


func _on_offense_retreat_requested() -> void:
	on_external_combat_retreated()
	offense_scene.visible = false
	map_root.visible = true


func on_external_combat_retreated() -> void:
	_pending_combat_context = ""
	var had_pending_field: bool = (_pending_combat_target_pos != Vector2i(-1, -1))
	var had_pending_rogue: bool = (_pending_rogue_target_id >= 0)
	_pending_combat_target_pos = Vector2i(-1, -1)
	_pending_rogue_target_id = -1
	if _mode == ExploreMode.FIELD_GRID:
		if not had_pending_field and _prev_field_pos != Vector2i(-1, -1) and _field_tiles.has(_prev_field_pos):
			_player_pos = _prev_field_pos
		_save_field_state_to_global()
		_set_status("전술 후퇴 완료! 직전 안전 타일로 물러났습니다. (파티 피로도 증가)")
	else:
		if not had_pending_rogue and _prev_rogue_node_id >= 0 and not _get_rogue_node(_prev_rogue_node_id).is_empty():
			if not _rogue_traveled_edges.is_empty():
				var last_edge: Vector2i = _rogue_traveled_edges[_rogue_traveled_edges.size() - 1]
				if last_edge == Vector2i(_prev_rogue_node_id, _rogue_current_id):
					_rogue_traveled_edges.pop_back()
			_rogue_current_id = _prev_rogue_node_id
		_save_mini_rogue_state_to_global()
		_set_status("미니 던전 전술 후퇴! 직전 분기 노드로 물러났습니다.")
	_refresh_all_ui()


func on_external_combat_victory(is_boss: bool) -> void:
	if _mode == ExploreMode.FIELD_GRID:
		if _pending_combat_target_pos != Vector2i(-1, -1) and _field_tiles.has(_pending_combat_target_pos):
			if _pending_combat_context == "AMBUSH":
				_field_tiles[_pending_combat_target_pos]["ambush_armed"] = false
				_ambush_cooldown_steps = 5
			_execute_field_step_to(_pending_combat_target_pos)
			_pending_combat_target_pos = Vector2i(-1, -1)
		if _field_tiles.has(_player_pos):
			_field_tiles[_player_pos]["cleared"] = true
		if _pending_combat_context == "LARGE_CAMP":
			var loot_m_lc: float = GlobalData.get_mode_dungeon_loot_mult()
			var lc_tier: Dictionary = get_threat_tier_info()
			var lc_threat_loot: float = float(lc_tier.get("loot_mult", 1.0))
			var lc_gold: int = roundi(145.0 * loot_m_lc * lc_threat_loot)
			var lc_mat: int = roundi(55.0 * loot_m_lc)
			var lc_fine: int = maxi(1, roundi(1.5 * loot_m_lc))
			GlobalData.apply_deltas({"gold": lc_gold, "materials": lc_mat, "fine_food": lc_fine})
			GlobalData.outpost_weakened_stacks += 2
			GlobalData.complete_beginner_goal("goal_outpost")
			_reveal_around(_player_pos, 2)
			var drop_pool_lc: Array = _get_active_sector_drop_pool()
			var lc_drop: Dictionary = _roll_high_tier_equipment_drop()
			if lc_drop.is_empty() and not drop_pool_lc.is_empty():
				lc_drop = _roll_equipment_drop(drop_pool_lc)
			_pending_combat_context = ""
			_save_field_state_to_global()
			var conquest_lc: Dictionary = _try_conquer_active_sector()
			_refresh_all_ui()
			var lc_msg: String = (
				"대형 야영지의 모든 웨이브를 돌파하고 지휘관(중간보스)을 격파했습니다!\n\n"
				+ "■ 전리품 & 전략 성과\n"
				+ "• 골드 +%dG · 자재 +%d · 고급 식량 +%d\n"
				+ "• 방어전 적 약화 스택 +2 (현재 누적: %d)\n"
				+ "• 주변 반경 2칸 정찰 시야 개방"
			) % [lc_gold, lc_mat, lc_fine, GlobalData.outpost_weakened_stacks]
			if not lc_drop.is_empty():
				lc_msg += "\n• ★ 대형야영지 확정 장비: [%s] %s" % [str(lc_drop.get("rarity", "SR")), str(lc_drop.get("name", ""))]
			var tuning_lc: Dictionary = DataManager.get_world_sector_tuning()
			var lc_chance: float = clampf(float(tuning_lc.get("large_camp_relic_chance", 0.45)) + (0.15 if GlobalData.is_roguelike_mode() else 0.0), 0.0, 1.0)
			var roll_lc_relic: bool = bool(tuning_lc.get("large_camp_relic_guaranteed", false)) or randf() < lc_chance
			if roll_lc_relic:
				lc_msg += "\n• 🏺 [유물 드래프트 당첨!] 모달 확인 후 유물 3택1 보상이 이어집니다!"
			else:
				var comp_g: int = roundi(45.0 * loot_m_lc)
				var comp_m: int = roundi(20.0 * loot_m_lc)
				GlobalData.apply_deltas({"gold": comp_g, "materials": comp_m})
				lc_msg += "\n• 💰 [군수 보전 보상] 유물 대신 추가 군자금 획득: 골드 +%dG · 자재 +%d" % [comp_g, comp_m]
			_set_status("⚔ 대형 야영지 완전 제압! 골드 +%d · 방어 약화 +2" % lc_gold)
			_show_choice_modal(
				"★ 대형 야영지 제압 완료!",
				lc_msg,
				[
					{
						"label": "보상 수령" + (" · 유물 선택" if roll_lc_relic else ""),
						"action": _on_large_camp_reward_confirmed.bind(roll_lc_relic, conquest_lc),
					},
				]
			)
			return
		elif _pending_combat_context == "OUTPOST":
			GlobalData.outpost_weakened_stacks += 1
			GlobalData.complete_beginner_goal("goal_outpost")
			# 전초기지 점령 시 정찰 조명탄(반경 2 시야 개방) + 인접 바위 장벽 1곳 붕괴로 비밀 우회로 개통
			_reveal_around(_player_pos, 2)
			var broken_note: String = ""
			for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var adj: Vector2i = _player_pos + d
				if _field_tiles.has(adj) and int(_field_tiles[adj]["type"]) == FieldTileType.WALL and not bool(_field_tiles[adj].get("locked_wall", false)):
					_field_tiles[adj]["type"] = FieldTileType.EMPTY
					_field_tiles[adj]["revealed"] = true
					broken_note = " / 인접 바위 장벽이 무너져 비밀 통로가 열렸습니다!"
					break
			_set_status("적 전초기지 격파! 다음 디펜스 웨이브 약화 (스택: %d) + 반경 2칸 시야 확보%s" % [GlobalData.outpost_weakened_stacks, broken_note])
		elif _pending_combat_context == "AMBUSH":
			var gold_gain: int = roundi(float(randi_range(8, 16)) * GlobalData.get_mode_dungeon_loot_mult() * float(get_threat_tier_info().get("loot_mult", 1.0)))
			GlobalData.apply_deltas({"gold": gold_gain})
			_set_status("매복 적 격파 완료! 전리품 골드 +%d을 획득했습니다." % gold_gain)
		elif _pending_combat_context == "FIELD_BOSS":
			if _field_tiles.has(_player_pos):
				_field_tiles[_player_pos]["boss_defeated"] = true
				_field_tiles[_player_pos]["cleared"] = true
			GlobalData.record_boss_defeated()
			GlobalData.record_dungeon_cleared()
			var loot_m: float = GlobalData.get_mode_dungeon_loot_mult()
			var b_tier: Dictionary = get_threat_tier_info()
			var b_threat_loot: float = float(b_tier.get("loot_mult", 1.0))
			var b_threat_eq: float = float(b_tier.get("equip_drop_bonus", 0.0))
			var boss_gold: int = roundi(120.0 * loot_m * b_threat_loot)
			var boss_mat: int = roundi(45.0 * loot_m)
			var boss_food: int = roundi(25.0 * loot_m)
			var boss_fine: int = roundi(2.0 * loot_m)
			GlobalData.apply_deltas({"gold": boss_gold, "materials": boss_mat, "food": boss_food, "fine_food": boss_fine})
			var boss_drop: Dictionary = _roll_high_tier_equipment_drop()
			var b_msg: String = "귀환 포탈을 수호하던 던전 보스를 격파했습니다!\n대량 보상: 골드 +%d, 자재 +%d, 일반 식량 +%d, ★ 고급 식량 +%d" % [boss_gold, boss_mat, boss_food, boss_fine]
			if not DataManager.items.is_empty():
				var sr_items: Array[Dictionary] = []
				for it in DataManager.items:
					if str(it.get("rarity", "N")) in ["R", "SR", "SSR"]:
						sr_items.append(it)
				var bonus_it: Dictionary = sr_items[randi() % sr_items.size()] if not sr_items.is_empty() else DataManager.items[0]
				GlobalData.add_item(str(bonus_it["id"]), 1)
				b_msg += "\n포션 획득: [%s] %s x1" % [str(bonus_it.get("rarity", "R")), str(bonus_it.get("name", ""))]
			if not boss_drop.is_empty():
				b_msg += "\n\n★ 보스 확정 고등급 장비 획득:\n[%s] %s" % [str(boss_drop.get("rarity", "SR")), str(boss_drop.get("name", ""))]
			if GlobalData.is_roguelike_mode() and randf() < 0.50:
				var extra_drop: Dictionary = _roll_high_tier_equipment_drop()
				if not extra_drop.is_empty():
					b_msg += "\n★ [로그라이크 1.5x 추가 드랍] [%s] %s" % [str(extra_drop.get("rarity", "SR")), str(extra_drop.get("name", ""))]
			if b_threat_eq > 0.01 and randf() < b_threat_eq:
				var threat_boss_drop: Dictionary = _roll_equipment_drop(_active_field_dungeon.get("drop_equipment_ids", []))
				if not threat_boss_drop.is_empty():
					b_msg += "\n★ [고위협 보상 추가 드랍] [%s] %s" % [str(threat_boss_drop.get("rarity", "R")), str(threat_boss_drop.get("name", ""))]

			var rescue_hero: Dictionary = _roll_field_boss_story_hero()
			if not GlobalData.is_roguelike_mode():
				_pending_boss_story_emit = {
					"dungeon_id": str(_active_field_dungeon.get("id", "")),
					"boss_count": int(GlobalData.run_stats.get("bosses_defeated", 0)),
				}
			_pending_combat_context = ""
			_save_field_state_to_global()
			var conquest_fb: Dictionary = _try_conquer_active_sector()
			_pending_post_relic_conquest = conquest_fb
			_refresh_all_ui()
			if not rescue_hero.is_empty():
				_show_story_hero_rescue_modal(rescue_hero, b_msg)
			else:
				_show_field_boss_clear_modal(b_msg)
			_set_status("보스 격파! 귀환 포탈이 해방되었습니다.")
			return
		else:
			_set_status("전투 승리! 다음 타일로 이동하세요.")
		_pending_combat_context = ""
		_save_field_state_to_global()
		_refresh_all_ui()
		return

	# MINI_ROGUE 승리 처리 (승리 시점에만 이동·간선·위협도 확정)
	if _pending_rogue_target_id >= 0 and not _get_rogue_node(_pending_rogue_target_id).is_empty():
		_prev_rogue_node_id = _rogue_current_id
		var traveled_edge := Vector2i(_rogue_current_id, _pending_rogue_target_id)
		if not _rogue_traveled_edges.has(traveled_edge):
			_rogue_traveled_edges.append(traveled_edge)
		_rogue_current_id = _pending_rogue_target_id
		_threat_level = mini(100, _threat_level + 4)
		_pending_rogue_target_id = -1

	if not _rogue_cleared_ids.has(_rogue_current_id):
		_rogue_cleared_ids.append(_rogue_current_id)

	if is_boss or _pending_combat_context == "ROGUE_BOSS":
		_pending_combat_context = ""
		GlobalData.clear_active_mini_dungeon_state()
		GlobalData.record_boss_defeated()
		GlobalData.record_dungeon_cleared()
		var mini_fine: int = roundi(1.0 * GlobalData.get_mode_dungeon_loot_mult())
		var relic_mini_gold: int = maxi(0, roundi(GlobalData.get_relic_bonus("mini_dungeon_bonus_gold")))
		var mini_deltas: Dictionary = {"fine_food": mini_fine}
		if relic_mini_gold > 0:
			mini_deltas["gold"] = relic_mini_gold
		GlobalData.apply_deltas(mini_deltas)
		var drop_tpl: Dictionary = _roll_equipment_drop(_active_mini_dungeon.get("drop_equipment_ids", []))
		var extra_mini_drop: Dictionary = {}
		if GlobalData.is_roguelike_mode() and randf() < 0.50:
			extra_mini_drop = _roll_equipment_drop(_active_mini_dungeon.get("drop_equipment_ids", []))
		var threat_mini_eq_b: float = float(get_threat_tier_info().get("equip_drop_bonus", 0.0))
		var threat_mini_drop: Dictionary = {}
		if threat_mini_eq_b > 0.01 and randf() < threat_mini_eq_b:
			threat_mini_drop = _roll_equipment_drop(_active_mini_dungeon.get("drop_equipment_ids", []))
		if _field_tiles.has(_active_portal_pos):
			_field_tiles[_active_portal_pos]["cleared"] = true
		_mode = ExploreMode.FIELD_GRID
		_sync_active_dungeon_difficulty_bonus()
		_save_field_state_to_global()
		var conquest_mini: Dictionary = _try_conquer_active_sector()
		_refresh_all_ui()
		var relic_gold_tag: String = (" · 🏺유물 추가 골드 +%dG" % relic_mini_gold) if relic_mini_gold > 0 else ""
		var drop_msg: String = "미니 던전 [%s]의 중간보스를 격파하고 클리어했습니다!\n★ 클리어 특전: 고급 식량 +%d%s" % [str(_active_mini_dungeon.get("name", "지하 유적")), mini_fine, relic_gold_tag]
		if not drop_tpl.is_empty():
			drop_msg += "\n\n★ 클리어 보상 장비 획득:\n[%s] %s" % [str(drop_tpl.get("rarity", "N")), str(drop_tpl.get("name", ""))]
		if not extra_mini_drop.is_empty():
			drop_msg += "\n★ [로그라이크 1.5x 추가 드랍] [%s] %s" % [str(extra_mini_drop.get("rarity", "N")), str(extra_mini_drop.get("name", ""))]
		if not threat_mini_drop.is_empty():
			drop_msg += "\n★ [고위협 보상 추가 드랍] [%s] %s" % [str(threat_mini_drop.get("rarity", "N")), str(threat_mini_drop.get("name", ""))]
		var tuning_m: Dictionary = DataManager.get_world_sector_tuning()
		var mini_chance: float = clampf(float(tuning_m.get("mini_dungeon_relic_chance", 0.40)) + (0.15 if GlobalData.is_roguelike_mode() else 0.0), 0.0, 1.0)
		var should_mini_relic: bool = bool(_active_mini_dungeon.get("relic_draft_on_clear", true)) and (bool(tuning_m.get("mini_dungeon_relic_guaranteed", false)) or randf() < mini_chance)
		if should_mini_relic:
			drop_msg += "\n\n🏺 [유물 드래프트 당첨!] 확인 후 미니 던전 클리어 유물 3택1 보상이 이어집니다!"
		else:
			var m_comp_g: int = roundi(40.0 * GlobalData.get_mode_dungeon_loot_mult())
			var m_comp_m: int = roundi(18.0 * GlobalData.get_mode_dungeon_loot_mult())
			GlobalData.apply_deltas({"gold": m_comp_g, "materials": m_comp_m})
			drop_msg += "\n\n💰 [유적 전리품 보전] 추가 골드 +%dG · 자재 +%d 획득!\n바로 구획 그리드로 복귀하거나 가방/포션으로 정비할 수 있습니다." % [m_comp_g, m_comp_m]
		if not GlobalData.is_roguelike_mode():
			_pending_boss_story_emit = {
				"dungeon_id": str(_active_mini_dungeon.get("id", "")),
				"boss_count": int(GlobalData.run_stats.get("bosses_defeated", 0)),
			}
		_show_choice_modal(
			"★ 미니 던전 중간보스 격파!",
			drop_msg,
			[
				{"label": "유물 선택 후 복귀" if should_mini_relic else "바로 구획 그리드로 복귀", "action": _on_mini_dungeon_clear_confirmed.bind(should_mini_relic, conquest_mini, false)},
				{"label": "정비하기 (가방/포션 사용)", "action": _on_mini_dungeon_clear_confirmed.bind(should_mini_relic, conquest_mini, true)},
			]
		)
		_set_status("미니 던전 중간보스 격파! 구획 그리드로 복귀했습니다.")
		return

	if _pending_combat_context == "ROGUE_ELITE":
		_pending_combat_context = ""
		var elite_drop: Dictionary = _roll_equipment_drop(_active_mini_dungeon.get("drop_equipment_ids", []))
		_save_mini_rogue_state_to_global()
		_refresh_all_ui()
		if not elite_drop.is_empty():
			_show_info_modal(
				"정예 적 격파!",
				"강력한 정예 수호대를 쓰러뜨렸습니다!\n\n전리품 장비 획득:\n[%s] %s" % [str(elite_drop.get("rarity", "N")), str(elite_drop.get("name", ""))]
			)
		else:
			_set_status("정예 전투 승리! 다음 분기 노드로 이동하세요.")
		return

	_pending_combat_context = ""
	_save_mini_rogue_state_to_global()
	_set_status("전투 승리! 다음 분기 노드를 선택하세요.")
	_refresh_all_ui()


func _roll_field_boss_story_hero() -> Dictionary:
	# 3년차 시나리오 모드: 보스 처치 시 자동 랜덤 구출 완전 제거 (스토리 스크립트 BOSS_DEFEATED / DAY_PHASE / DEFENSE_WON 주도로만 합류)
	if not GlobalData.is_roguelike_mode():
		return {}

	# 1년차 로그라이크 모드: 런당 최초 외곽 던전 보스 격파 시 1회만 미합류 원정 덱 풀 영웅 구출 합류
	if GlobalData.roguelike_boss_rescue_used or AccountManager == null:
		return {}

	var deck_candidates: Array[Dictionary] = []
	for hid in AccountManager.get_expedition_deck_pool():
		if GlobalData.has_hero_id_in_roster(hid):
			continue
		var tpl: Dictionary = DataManager.get_hero_template(hid)
		if tpl.is_empty() or not GlobalData.can_recruit_hero(tpl):
			continue
		var copy_tpl: Dictionary = tpl.duplicate(true)
		copy_tpl["_from_expedition_deck"] = true
		deck_candidates.append(copy_tpl)
	if deck_candidates.is_empty():
		return {}
	var chosen: Dictionary = deck_candidates[randi() % deck_candidates.size()]
	var chosen_rarity: String = DataManager.normalize_rarity(chosen.get("rarity", "N"))
	if not bool(chosen.get("is_named", false)) and DataManager.is_archetype_rarity(chosen_rarity):
		var rolled_merc: Dictionary = DataManager.generate_random_mercenary(str(chosen.get("id", "")))
		if not rolled_merc.is_empty():
			rolled_merc["_from_expedition_deck"] = true
			return rolled_merc
	return chosen


func _show_story_hero_rescue_modal(hero_tpl: Dictionary, boss_msg: String) -> void:
	var h_name: String = str(hero_tpl.get("name", "네임드 영웅"))
	var h_rarity: String = DataManager.normalize_rarity(hero_tpl.get("rarity", "SR"))
	var h_title: String = str(hero_tpl.get("named_title", ""))
	var h_job: String = str(hero_tpl.get("job_class", ""))
	var h_elem: String = DataManager.get_element_name(str(hero_tpl.get("element", "")))
	var h_lore: String = str(hero_tpl.get("lore", ""))
	var title_part: String = " «%s»" % h_title if not h_title.is_empty() else ""

	var is_deck_rescue: bool = GlobalData.is_roguelike_mode() or bool(hero_tpl.get("_from_expedition_deck", false))
	var rescue_header: String = (
		"★ [원정 덱 구출 합류] 던전 보스에게 포위되어 있던 아군 원정 덱 영웅을 발견했습니다!"
		if is_deck_rescue
		else "★ [구출 이벤트] 던전 보스에게 붙잡혀 있던 스토리 네임드 영웅을 발견했습니다!"
	)
	var modal_title: String = (
		"★ 원정 덱 영웅 구출 · %s 합류!" % h_name
		if is_deck_rescue
		else "★ 스토리 영웅 구출 · %s 합류!" % h_name
	)
	var rescue_desc: String = (
		"%s\n\n"
		+ "━━━━━━━━━━━━━━━━━━━━━━\n"
		+ "%s\n\n"
		+ "[%s] %s%s (%s · %s)\n%s"
	) % [boss_msg, rescue_header, h_rarity, h_name, title_part, h_job, h_elem, h_lore]

	_show_choice_modal(
		modal_title,
		rescue_desc,
		[
			{
				"label": "★ [%s] %s을(를) 동료로 영입한다" % [h_rarity, h_name],
				"action": _on_story_hero_rescue_accepted.bind(hero_tpl, boss_msg),
			},
			{
				"label": "안전하게 호송만 돕고 지원 물자를 받는다 (골드 +60, 사기 +6)",
				"action": _on_story_hero_rescue_declined.bind(h_name, boss_msg),
			},
		]
	)


func _on_story_hero_rescue_accepted(hero_tpl: Dictionary, boss_msg: String) -> void:
	if GlobalData.is_roguelike_mode():
		GlobalData.roguelike_boss_rescue_used = true
	var recruited: Dictionary = GlobalData.recruit_hero(hero_tpl)
	GlobalData.record_event_resolved()
	var h_name: String = str(hero_tpl.get("name", "영웅"))
	var join_note: String = ""
	if not recruited.is_empty():
		join_note = "\n\n★ [%s] %s이(가) 아군 로스터에 정식으로 합류했습니다!" % [
			DataManager.normalize_rarity(hero_tpl.get("rarity", "SR")),
			h_name,
		]
		var status_prefix: String = "원정 덱 영웅" if (GlobalData.is_roguelike_mode() or bool(hero_tpl.get("_from_expedition_deck", false))) else "스토리 네임드 영웅"
		_set_status("%s [%s] 구출 및 합류 완료!" % [status_prefix, h_name])
	else:
		GlobalData.apply_deltas({"gold": 60, "materials": 25})
		join_note = "\n\n★ [%s] 이미 보유 중 → 대체 보상: 골드 +60, 자재 +25" % h_name
	_save_field_state_to_global()
	_show_field_boss_clear_modal(boss_msg + join_note)


func _on_story_hero_rescue_declined(h_name: String, boss_msg: String) -> void:
	if GlobalData.is_roguelike_mode():
		GlobalData.roguelike_boss_rescue_used = true
	GlobalData.apply_deltas({"gold": 60, "morale": 6})
	GlobalData.record_event_resolved()
	_save_field_state_to_global()
	var note: String = "\n\n%s의 무사 귀환을 호송하고 감사의 보답을 받았습니다. (골드 +60, 시민 사기 +6)" % h_name
	_show_field_boss_clear_modal(boss_msg + note)


func _show_field_boss_clear_modal(b_msg: String) -> void:
	var full_msg: String = b_msg + "\n\n귀환 포탈이 해방되었습니다! 다음 행동을 선택하세요."
	_show_choice_modal(
		"★ 구획 보스 격파 & 포탈 해방!",
		full_msg,
		[
			{"label": "구획 점령/계속 탐색 확인", "action": _on_field_boss_modal_continue},
			{"label": "전투 후 가방/포션 정비", "action": _on_open_bag_after_clear},
			{"label": "바로 마을(정산)로 귀환", "action": _on_confirm_return_to_town},
		]
	)


func _consume_pending_post_relic_conquest(after_cb: Callable = Callable()) -> bool:
	if _pending_post_relic_conquest.is_empty():
		return false
	var c_info: Dictionary = _pending_post_relic_conquest.duplicate(true)
	_pending_post_relic_conquest.clear()
	if bool(c_info.get("conquered_now", false)):
		_show_sector_conquest_celebration(c_info, after_cb)
		return true
	return false


func _on_field_boss_modal_continue() -> void:
	_close_modal()
	_consume_pending_post_relic_conquest()


func _roll_equipment_drop(drop_ids: Array) -> Dictionary:
	var valid_tpls: Array[Dictionary] = []
	var unowned_named: Array[Dictionary] = []
	for raw_id in drop_ids:
		var eid: String = str(raw_id)
		var tpl: Dictionary = DataManager.get_equipment(eid)
		if tpl.is_empty() or not GlobalData.can_obtain_equipment(eid):
			continue
		valid_tpls.append(tpl)
		var is_named_eq: bool = not str(tpl.get("exclusive_hero_id", "")).is_empty()
		if is_named_eq and not GlobalData.has_equipment_id_in_inventory(eid):
			unowned_named.append(tpl)

	if valid_tpls.is_empty():
		var unlocked_all: Array[Dictionary] = []
		for eq in DataManager.equipments:
			var eid2: String = str(eq.get("id", ""))
			if GlobalData.can_obtain_equipment(eid2):
				unlocked_all.append(eq)
		if unlocked_all.is_empty():
			return {}
		var fallback: Dictionary = unlocked_all[randi() % unlocked_all.size()]
		GlobalData.add_equipment_to_inventory(str(fallback["id"]))
		return fallback

	var chosen: Dictionary = unowned_named[randi() % unowned_named.size()] if not unowned_named.is_empty() else valid_tpls[randi() % valid_tpls.size()]
	GlobalData.add_equipment_to_inventory(str(chosen["id"]))
	return chosen


func _roll_high_tier_equipment_drop() -> Dictionary:
	var high_tier: Array[Dictionary] = []
	for eq in DataManager.equipments:
		var r: String = DataManager.normalize_rarity(eq.get("rarity", "N"))
		if r == "SR" or r == "SSR":
			if GlobalData.can_obtain_equipment(str(eq["id"])):
				high_tier.append(eq)
	if high_tier.is_empty():
		return _roll_equipment_drop([])
	var chosen: Dictionary = high_tier[randi() % high_tier.size()]
	GlobalData.add_equipment_to_inventory(str(chosen["id"]))
	return chosen


func _trigger_mystery_event(field_tile: Dictionary) -> void:
	if not field_tile.is_empty():
		field_tile["cleared"] = true
		_save_field_state_to_global()
	var all_events: Array[Dictionary] = DataManager.dungeon_events
	var cur_stage: int = TimeManager.get_event_stage() if TimeManager != null else 1
	var events: Array[Dictionary] = []
	for d_ev in all_events:
		var min_s: int = int(d_ev.get("min_stage", 1))
		var max_s: int = int(d_ev.get("max_stage", 99))
		if cur_stage >= min_s and cur_stage <= max_s:
			events.append(d_ev)
	if events.is_empty():
		events = all_events
	if events.is_empty():
		GlobalData.apply_deltas({"gold": 25})
		_show_info_modal("? 미지 조우", "낡은 상자에서 골드 25를 발견했습니다.")
		return

	var ev: Dictionary = events[randi() % events.size()]
	var ev_story_id: String = str(ev.get("story_id", "")).strip_edges()
	var choices_data: Array = ev.get("choices", [])
	if choices_data.is_empty():
		_show_info_modal(str(ev.get("title", "? 이벤트")), str(ev.get("description", "")))
		if not ev_story_id.is_empty():
			GlobalData.request_story(ev_story_id)
		return

	var modal_choices: Array[Dictionary] = []
	var active_party: Array[Dictionary] = GlobalData.get_active_party_heroes()
	for raw_ch in choices_data:
		var ch: Dictionary = raw_ch
		var cost: Dictionary = ch.get("cost", {})
		var rewards: Dictionary = ch.get("rewards", {})
		var f_delta: int = int(ch.get("fatigue_delta", 0))
		var can_pay: bool = cost.is_empty() or GlobalData.can_afford(cost)

		# 병과군 / 종족 전용 돌파 조건 판정
		var req_cg: String = str(ch.get("require_class_group", "")).strip_edges()
		var req_race: String = str(ch.get("require_race", "")).strip_edges()
		var req_met: bool = true
		var req_prefix: String = ""
		if not req_cg.is_empty():
			var matched_name: String = ""
			for h in active_party:
				if int(h.get("hp", 0)) > 0 and str(h.get("class_group", "")) == req_cg:
					matched_name = str(h.get("name", ""))
					break
			if not matched_name.is_empty():
				req_prefix = "★ [%s 전용 · %s] " % [req_cg, matched_name]
			else:
				req_met = false
				req_prefix = "🔒 [%s 병과 필요] " % req_cg
		elif not req_race.is_empty():
			var race_kr: String = DataManager.get_race_name(req_race)
			var matched_r_name: String = ""
			for h in active_party:
				if int(h.get("hp", 0)) > 0 and str(h.get("race", "human")) == req_race:
					matched_r_name = str(h.get("name", ""))
					break
			if not matched_r_name.is_empty():
				req_prefix = "★ [%s 전용 · %s] " % [race_kr, matched_r_name]
			else:
				req_met = false
				req_prefix = "🔒 [%s 종족 필요] " % race_kr

		var summary_parts: PackedStringArray = []
		var cost_txt: String = _format_delta_dict(cost)
		var rew_txt: String = _format_delta_dict(rewards)
		if not cost_txt.is_empty():
			summary_parts.append("비용:" + cost_txt)
		if not rew_txt.is_empty():
			summary_parts.append("보상:" + rew_txt)
		if f_delta != 0:
			summary_parts.append("피로 %+d" % f_delta)
		var base_txt: String = str(ch.get("text", ch.get("label", "선택지")))
		var suffix: String = " (%s)" % " / ".join(summary_parts) if (not summary_parts.is_empty() and not base_txt.contains("(")) else ""
		var btn_label: String = "%s%s%s" % [req_prefix, base_txt, suffix]
		modal_choices.append({
			"label": btn_label,
			"disabled": (not can_pay) or (not req_met),
			"action": _on_mystery_choice_picked.bind(ch, cost),
		})

	var has_fine_food_choice: bool = false
	for raw_ch in choices_data:
		var ch_rew: Dictionary = (raw_ch as Dictionary).get("rewards", {})
		if int(ch_rew.get("fine_food", 0)) > 0:
			has_fine_food_choice = true
			break
	if not has_fine_food_choice:
		var exp_b_ev: Dictionary = GlobalData.get_party_exploration_bonuses()
		var has_hunter_bonus: bool = bool(exp_b_ev.get("has_scout", false))
		var race_hunt_bonus: float = float(exp_b_ev.get("race_gather_hunt_bonus_pct", 0.0))
		var has_race_hunt: bool = race_hunt_bonus > 0.001
		var hunt_fine: int = 2 if (has_hunter_bonus or has_race_hunt) else 1
		var hunt_food: int = 8 if has_race_hunt else 5
		var hunt_fat: int = 4 if has_hunter_bonus else (5 if has_race_hunt else 6)
		var race_tag: String = " [종족 사냥 보너스]" if has_race_hunt else ""
		var hunt_ch: Dictionary = {
			"text": "주변 야생 사냥 및 특산 채집 시도%s (고급 식량 +%d, 일반 식량 +%d, 피로도 +%d)" % [race_tag, hunt_fine, hunt_food, hunt_fat],
			"rewards": {"fine_food": hunt_fine, "food": hunt_food},
			"fatigue_delta": hunt_fat,
			"result_text": "야생 사냥과 희귀 식자재 채집에 성공했습니다!%s (고급 식량 +%d, 일반 식량 +%d, 파티 피로도 +%d)" % [race_tag, hunt_fine, hunt_food, hunt_fat],
		}
		modal_choices.append({
			"label": str(hunt_ch["text"]),
			"disabled": false,
			"action": _on_mystery_choice_picked.bind(hunt_ch, {}),
		})

	var has_refugee_choice: bool = false
	for raw_ch in choices_data:
		var ch_rew: Dictionary = (raw_ch as Dictionary).get("rewards", {})
		if int(ch_rew.get("population", 0)) > 0:
			has_refugee_choice = true
			break
	if not has_refugee_choice:
		var escort_ch: Dictionary = {
			"text": "고립된 유랑민 호송 (+인구 2명 성으로 편입, 파티 피로도 +5)",
			"rewards": {"population": 2},
			"fatigue_delta": 5,
			"result_text": "고립된 유랑민 2명을 성으로 안전히 호송했습니다! (성내 인구 +2, 파티 피로도 +5)",
		}
		modal_choices.append({
			"label": str(escort_ch["text"]),
			"disabled": false,
			"action": _on_mystery_choice_picked.bind(escort_ch, {}),
		})

	_show_choice_modal(str(ev.get("title", "? 이벤트")), str(ev.get("description", "")), modal_choices)


func _on_mystery_choice_picked(ch: Dictionary, cost: Dictionary) -> void:
	if not cost.is_empty() and not GlobalData.spend_resources(cost):
		return
	var gamble_raw: Variant = ch.get("gamble", null)
	if typeof(gamble_raw) == TYPE_DICTIONARY and not (gamble_raw as Dictionary).is_empty():
		var g: Dictionary = gamble_raw
		var chance: float = clampf(float(g.get("success_chance", 0.5)), 0.05, 0.95)
		var succeeded: bool = (randf() < chance)
		var resolved: Dictionary = {}
		if succeeded:
			resolved["rewards"] = (g.get("success_rewards", {}) as Dictionary).duplicate(true)
			resolved["fatigue_delta"] = int(g.get("success_fatigue_delta", 0))
			resolved["result_text"] = "🎲 [도박 성공!] " + str(g.get("success_text", "과감한 시도가 대성공했습니다!"))
		else:
			resolved["rewards"] = (g.get("fail_rewards", {}) as Dictionary).duplicate(true)
			resolved["fatigue_delta"] = int(g.get("fail_fatigue_delta", 6))
			resolved["threat_delta"] = int(g.get("fail_threat_delta", 0))
			resolved["hp_loss_pct"] = float(g.get("fail_hp_loss_pct", 0.0))
			resolved["trigger_ambush"] = bool(g.get("fail_trigger_ambush", false))
			resolved["result_text"] = "💥 [도박 실패!] " + str(g.get("fail_text", "시도에 실패해 위기에 처했습니다!"))
		_apply_event_choice_effects(resolved)
		return
	_apply_event_choice_effects(ch)


func _apply_event_choice_effects(ch: Dictionary) -> void:
	var rewards: Dictionary = ch.get("rewards", {})
	var f_delta: int = int(ch.get("fatigue_delta", 0))
	var threat_delta: int = int(ch.get("threat_delta", 0))
	var hp_loss_pct: float = float(ch.get("hp_loss_pct", 0.0))
	var trigger_ambush: bool = bool(ch.get("trigger_ambush", false))
	var res_deltas: Dictionary = {}
	var drop_log: String = ""

	for key in rewards:
		var val: Variant = rewards[key]
		if key == "wall_hp":
			GlobalData.repair_wall(int(val))
		elif key == "wall_atk_bonus":
			GlobalData.defense_wall_atk_bonus += int(val)
		elif key == "drop_random_equip":
			if bool(val):
				var pool_ids: Array = _active_mini_dungeon.get("drop_equipment_ids", []) if _mode == ExploreMode.MINI_ROGUE else _active_field_dungeon.get("drop_equipment_ids", [])
				var drop_tpl: Dictionary = _roll_equipment_drop(pool_ids)
				if not drop_tpl.is_empty():
					drop_log = "\n장비 획득: [%s] %s" % [str(drop_tpl.get("rarity", "N")), str(drop_tpl.get("name", ""))]
		elif key == "atk_bonus":
			_run_atk_bonus += int(val)
		elif key == "hp_bonus":
			_run_hp_bonus += int(val)
		elif key == "population":
			GlobalData.add_population(int(val), true)
		elif key == "grant_item_id":
			var it_id: String = str(val).strip_edges()
			if not it_id.is_empty():
				GlobalData.add_item(it_id, 1)
				var it_tpl: Dictionary = DataManager.get_item(it_id)
				drop_log += "\n아이템 획득: [%s] %s x1" % [str(it_tpl.get("rarity", "N")), str(it_tpl.get("name", it_id))]
		elif key == "unrest":
			if int(val) != 0:
				GlobalData.add_rebellion_risk(int(val))
		else:
			res_deltas[key] = int(val)

	if not res_deltas.is_empty():
		GlobalData.apply_deltas(res_deltas)

	if f_delta < 0:
		GlobalData.recover_party_fatigue(absi(f_delta))
	elif f_delta > 0:
		var party_targets: Array[Dictionary] = GlobalData.get_active_party_heroes()
		if party_targets.is_empty():
			party_targets = GlobalData.hero_roster
		for h in party_targets:
			if int(h.get("hp", 0)) > 0:
				GlobalData.add_hero_fatigue(int(h.get("uid", -1)), f_delta)

	if hp_loss_pct > 0.001:
		for h in GlobalData.get_active_party_heroes():
			var uid: int = int(h.get("uid", -1))
			var cur_hp: int = int(h.get("hp", 0))
			if uid > 0 and cur_hp > 0:
				var max_hp: int = maxi(1, roundi(GlobalData.get_effective_stat(h, "max_hp")))
				var dmg: int = maxi(2, roundi(float(max_hp) * hp_loss_pct))
				GlobalData.set_hero_hp(uid, maxi(1, cur_hp - dmg))

	if threat_delta != 0:
		_threat_level = clampi(_threat_level + threat_delta, 0, 100)
		_sync_threat_globals()

	if _mode == ExploreMode.MINI_ROGUE and not _rogue_cleared_ids.has(_rogue_current_id):
		_rogue_cleared_ids.append(_rogue_current_id)
	if _mode == ExploreMode.MINI_ROGUE:
		_save_mini_rogue_state_to_global()
	else:
		_save_field_state_to_global()

	GlobalData.record_event_resolved()
	_close_modal()
	var raw_res: String = str(ch.get("result_text", "")).strip_edges()
	var auto_summary: String = _format_delta_dict(rewards)
	if f_delta != 0:
		auto_summary = (auto_summary + ", " if not auto_summary.is_empty() else "") + "피로도 %+d" % f_delta
	var result_text: String = raw_res if not raw_res.is_empty() else ("선택 완료! (%s)" % auto_summary if not auto_summary.is_empty() else "선택 결과를 적용했습니다.")
	result_text += drop_log
	if trigger_ambush and _has_deployable_hero():
		_show_choice_modal(
			"⚠ 이벤트 매복 발동!",
			result_text,
			[
				{"label": "⚔ 매복 교전 돌입", "action": _on_field_camp_ambush_start},
			]
		)
	else:
		_show_info_modal("이벤트 결과", result_text)
	var ch_story_id: String = str(ch.get("story_id", "")).strip_edges()
	if not ch_story_id.is_empty():
		GlobalData.request_story(ch_story_id)


func _trigger_camp_modal() -> void:
	var camp_cost := {"food": 12}
	var can_cook: bool = GlobalData.can_afford(camp_cost)
	var exp_b: Dictionary = GlobalData.get_party_exploration_bonuses()
	var camp_mult: float = float(exp_b.get("camp_bonus_mult", 1.0))
	var fat_food: int = roundi(35.0 * camp_mult)
	var hp_food: int = roundi(20.0 * camp_mult)
	var fat_free: int = roundi(15.0 * camp_mult)
	var bonus_tag: String = " [야영특성+50%!]" if camp_mult > 1.01 else ""
	_show_choice_modal(
		"던전 야영지 (CAMP)",
		"잠시 안전을 확보하고 파티의 피로와 체력을 회복할 수 있습니다." + bonus_tag,
		[
			{
				"label": "식량 12 소비 → 파티 전원 피로도 -%d & HP +%d 회복" % [fat_food, hp_food],
				"disabled": not can_cook,
				"action": _on_camp_rest_food.bind(camp_cost),
			},
			{
				"label": "간단한 휴식 (식량 미소비) → 파티 피로도 -%d" % fat_free,
				"disabled": false,
				"action": _on_camp_rest_free,
			},
		]
	)


func _on_camp_rest_food(camp_cost: Dictionary) -> void:
	if not GlobalData.spend_resources(camp_cost):
		return
	var camp_mult: float = float(GlobalData.get_party_exploration_bonuses().get("camp_bonus_mult", 1.0))
	var fat_rec: int = roundi(35.0 * camp_mult)
	var hp_rec: int = roundi(20.0 * camp_mult)
	var mp_rec: int = roundi(35.0 * camp_mult)
	GlobalData.recover_party_fatigue(fat_rec)
	var party_targets: Array[Dictionary] = GlobalData.get_active_party_heroes()
	if party_targets.is_empty():
		party_targets = GlobalData.hero_roster
	for h in party_targets:
		var uid: int = int(h.get("uid", -1))
		if uid > 0 and int(h.get("hp", 0)) > 0:
			var max_hp: int = roundi(GlobalData.get_effective_stat(h, "max_hp"))
			GlobalData.set_hero_hp(uid, mini(max_hp, int(h.get("hp", 0)) + hp_rec))
			GlobalData.restore_hero_mana(uid, mp_rec)
	if not _rogue_cleared_ids.has(_rogue_current_id):
		_rogue_cleared_ids.append(_rogue_current_id)
	_save_mini_rogue_state_to_global()
	_close_modal()
	_show_info_modal("야영 휴식 완료", "따뜻한 식사와 휴식으로 파티 피로도가 %d 감소하고 체력 +%d · 마나 +%d 회복되었습니다!" % [fat_rec, hp_rec, mp_rec])


func _on_camp_rest_free() -> void:
	var camp_mult: float = float(GlobalData.get_party_exploration_bonuses().get("camp_bonus_mult", 1.0))
	var fat_rec: int = roundi(15.0 * camp_mult)
	var mp_free: int = roundi(18.0 * camp_mult)
	GlobalData.recover_party_fatigue(fat_rec)
	var party_targets: Array[Dictionary] = GlobalData.get_active_party_heroes()
	if party_targets.is_empty():
		party_targets = GlobalData.hero_roster
	for h in party_targets:
		var uid: int = int(h.get("uid", -1))
		if uid > 0 and int(h.get("hp", 0)) > 0:
			GlobalData.restore_hero_mana(uid, mp_free)
	if not _rogue_cleared_ids.has(_rogue_current_id):
		_rogue_cleared_ids.append(_rogue_current_id)
	_save_mini_rogue_state_to_global()
	_close_modal()
	_show_info_modal("간단한 휴식 완료", "잠시 숨을 고르며 파티 피로도가 %d 감소하고 마나가 +%d 회복되었습니다." % [fat_rec, mp_free])


func _trigger_treasure_modal() -> void:
	if not _rogue_cleared_ids.has(_rogue_current_id):
		_rogue_cleared_ids.append(_rogue_current_id)
	var exp_b: Dictionary = GlobalData.get_party_exploration_bonuses()
	var tier_info: Dictionary = get_threat_tier_info()
	var threat_loot_mult: float = float(tier_info.get("loot_mult", 1.0))
	var threat_eq_bonus: float = float(tier_info.get("equip_drop_bonus", 0.0))
	var loot_mult: float = GlobalData.get_mode_dungeon_loot_mult()
	var env_sup_mult: float = float(_get_active_sector_env_gimmick().get("supply_bonus_mult", 1.0))
	var sup_mult: float = float(exp_b.get("supply_bonus_mult", 1.0)) * loot_mult * env_sup_mult
	var gold_mult: float = float(exp_b.get("gold_bonus_mult", 1.0)) * threat_loot_mult
	var gold_gain: int = roundi(float(randi_range(30, 55)) * sup_mult * gold_mult)
	var mat_gain: int = roundi(float(randi_range(12, 22)) * sup_mult)
	var mini_t_fine: int = roundi(1.0 * loot_mult) if randf() < 0.55 else 0
	var mt_deltas: Dictionary = {"gold": gold_gain, "materials": mat_gain}
	if mini_t_fine > 0:
		mt_deltas["fine_food"] = mini_t_fine
	GlobalData.apply_deltas(mt_deltas)
	var drop_tpl: Dictionary = _roll_equipment_drop(_active_mini_dungeon.get("drop_equipment_ids", []))
	var bonus_drop_tpl: Dictionary = {}
	if threat_eq_bonus > 0.01 and randf() < threat_eq_bonus:
		bonus_drop_tpl = _roll_equipment_drop(_active_mini_dungeon.get("drop_equipment_ids", []))
	_save_mini_rogue_state_to_global()
	var fine_txt: String = (", ★ 고급 식량 +%d" % mini_t_fine) if mini_t_fine > 0 else ""
	var threat_txt: String = (" [고위협 +%d%%]" % roundi((threat_loot_mult - 1.0) * 100.0)) if threat_loot_mult > 1.01 else ""
	var msg: String = "미니 던전의 보물 상자를 열었습니다!\n골드 +%d%s, 자재 +%d%s 획득!" % [gold_gain, threat_txt, mat_gain, fine_txt]
	if not drop_tpl.is_empty():
		msg += "\n\n★ 파밍 장비 획득:\n[%s] %s" % [str(drop_tpl.get("rarity", "N")), str(drop_tpl.get("name", ""))]
	if not bonus_drop_tpl.is_empty():
		msg += "\n★ [고위협 추가 드랍] [%s] %s" % [str(bonus_drop_tpl.get("rarity", "N")), str(bonus_drop_tpl.get("name", ""))]
	_show_info_modal("보물 상자 발견!", msg)


func _format_delta_dict(d: Dictionary) -> String:
	var key_names := {"gold": "골드", "food": "일반 식량", "fine_food": "고급 식량", "materials": "자재", "wood": "목재", "stone": "석재", "population": "인구", "morale": "사기", "wall_hp": "성벽HP", "wall_atk_bonus": "성벽화력", "drop_random_equip": "랜덤장비"}
	var parts: PackedStringArray = []
	for k in d:
		var ks: String = str(k)
		if ks == "unrest":
			continue
		var lbl: String = str(key_names.get(ks, ks))
		if ks == "drop_random_equip":
			if bool(d[k]):
				parts.append(lbl)
		elif ks == "grant_item_id":
			var it_id: String = str(d[k]).strip_edges()
			if not it_id.is_empty():
				var it_tpl: Dictionary = DataManager.get_item(it_id)
				parts.append("아이템:%s" % str(it_tpl.get("name", it_id)))
		elif int(d[k]) != 0:
			parts.append("%s %+d" % [lbl, int(d[k])])
	return ", ".join(parts)


# ==========================================
# 모달 제어
# ==========================================
func _clear_modal_choices() -> void:
	GlobalData.clear_children(event_choices_vbox)


func _show_info_modal(title_text: String, desc_text: String) -> void:
	_awaiting_modal = true
	_clear_modal_choices()
	event_title_label.text = title_text
	event_desc_label.text = desc_text
	event_choices_vbox.visible = false
	event_confirm_button.visible = true
	event_overlay.visible = true
	_refresh_all_ui()


func _show_choice_modal(title_text: String, desc_text: String, choices: Array) -> void:
	_awaiting_modal = true
	_clear_modal_choices()
	event_title_label.text = title_text
	event_desc_label.text = desc_text
	event_choices_vbox.visible = true
	event_confirm_button.visible = false
	for ch in choices:
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(0, 40)
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		btn.add_theme_font_size_override("font_size", 13)
		btn.text = str(ch.get("label", "선택"))
		btn.disabled = bool(ch.get("disabled", false))
		var cb: Callable = ch.get("action", _close_modal)
		btn.pressed.connect(cb)
		event_choices_vbox.add_child(btn)
	event_overlay.visible = true
	_refresh_all_ui()


func _close_modal() -> void:
	_awaiting_modal = false
	event_overlay.visible = false
	_clear_modal_choices()
	_refresh_all_ui()
	_flush_pending_boss_story_emit()


# ==========================================
# UI 전체 갱신
# ==========================================
func _refresh_all_ui() -> void:
	_refresh_header_labels()
	_refresh_party_hud()

	sector_overmap_layer.visible = (_mode == ExploreMode.SECTOR_OVERMAP)
	field_pan_container.visible = (_mode == ExploreMode.FIELD_GRID)
	rogue_layer.visible = (_mode == ExploreMode.MINI_ROGUE)
	overmap_button.visible = (_mode != ExploreMode.MINI_ROGUE)
	overmap_button.text = "선택 구획 진입" if _mode == ExploreMode.SECTOR_OVERMAP else "전역 지도"
	center_camera_button.visible = (_mode == ExploreMode.FIELD_GRID)
	minimap_toggle_button.visible = (_mode == ExploreMode.FIELD_GRID)
	field_camp_button.visible = (_mode == ExploreMode.FIELD_GRID)
	if _minimap_panel != null:
		_minimap_panel.visible = (_mode == ExploreMode.FIELD_GRID and _minimap_visible)

	if _mode == ExploreMode.SECTOR_OVERMAP:
		_build_overmap_views()
	elif _mode == ExploreMode.FIELD_GRID:
		_refresh_field_grid_ui()
		_queue_minimap_redraw()
	else:
		_refresh_rogue_ui()


func _on_header_summary_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		_open_explore_detail_overlay()


func _build_explore_detail_overlay() -> void:
	# 공용 GlobalData.show_detail_popup()으로 통합됨
	pass


func _build_explore_detail_text() -> String:
	var exp_bonus: Dictionary = GlobalData.get_party_exploration_bonuses()
	var tier_info: Dictionary = get_threat_tier_info()
	var cal_mult: float = GlobalData.get_calendar_difficulty_mult()
	var early_inv: float = GlobalData.get_early_game_inverse_mult()
	var eff_text: String = GlobalData.format_effective_difficulty_text()
	var eff_breakdown: String = " (달력 ×%.2f × 초반 역상수 ×%.2f)" % [cal_mult, early_inv] if GlobalData.is_early_game_protection_active() else ""
	var res_pb: Dictionary = GlobalData.get_research_passive_bonuses()
	var lines: PackedStringArray = [
		"■ 탐험 지역 · 위협도",
		"• 구역: %s (%s · 진입 %s)" % [
			str(_active_field_dungeon.get("name", "외곽 미궁")),
			"외곽 미궁" if _mode == ExploreMode.FIELD_GRID else "미니 파밍 던전",
			str(ENTRY_DIR_LABELS.get(_entry_direction, _entry_direction)),
		],
		"• 위협도: %d / 100 %s  |  매복 확률: %.1f%%%s" % [
			_threat_level,
			str(tier_info["tag"]),
			get_ambush_chance() * 100.0,
			(" (매복 면역 %d보 남음)" % _ambush_cooldown_steps) if _ambush_cooldown_steps > 0 else "",
		],
		"• 고위협 리스크 보너스: 전리품 골드 +%d%%  |  장비 드랍률 +%d%% (위협 50+: +15%% / 75+: +30%%)" % [
			roundi((float(tier_info.get("loot_mult", 1.0)) - 1.0) * 100.0),
			roundi(float(tier_info.get("equip_drop_bonus", 0.0)) * 100.0),
		],
		"• 위험 배율: %s%s  |  전초기지 약화: %d스택  |  활성 안전지대: %d곳" % [
			eff_text,
			eff_breakdown,
			GlobalData.outpost_weakened_stacks,
			_get_all_safe_zone_positions().size(),
		],
		"• 정찰 방위 나침반: %s" % (_build_compass_hint_text() if _mode == ExploreMode.FIELD_GRID else "미니 던전 내부 탐사 중"),
		"• 다음 디펜스 예상 적 속성: [%s]" % GlobalData.get_upcoming_defense_elements_text(),
		"",
		"■ 원정대 버프 · 탐사 패시브",
		"• 이번 탐험 누적 버프: ATK +%d  |  SPD +%d  |  HP +%d" % [_run_atk_bonus, _run_spd_bonus, _run_hp_bonus],
		"• 탐색 시야 반경: %d칸 (연구소 +%d)  |  위험 감지: %s" % [
			int(exp_bonus.get("vision_radius", 1)),
			int(round(float(res_pb.get("dungeon_vision_bonus", 0.0)))),
			"활성 (매복확률 -50%% · 진형혼란 면제 · 적 선제피해 -30%%)" if bool(exp_bonus.get("danger_sense", false)) else "비활성",
		],
		"• 파티 종족 탐험 특성: %s" % (
			", ".join(exp_bonus.get("race_bonus_sources", PackedStringArray()))
			if not (exp_bonus.get("race_bonus_sources", PackedStringArray()) as PackedStringArray).is_empty()
			else "없음"
		),
		"• 연구소 피로도 경감: -%d%%  |  피로 규칙: 80+ [지침](ATK·SPD -15%%) / 100 [탈진](출전 불가)" % [
			roundi(float(res_pb.get("fatigue_reduce_bonus", 0.0)) * 100.0),
		],
		"• 휴대 자원: 일반 식량 %d  |  고급 식량 %d개  |  골드 %dG" % [
			GlobalData.get_resource("food"), GlobalData.get_resource("fine_food"), GlobalData.get_resource("gold")
		],
		"",
		"■ 출정 파티 패시브 요약 (%d번 파티)" % (GlobalData.selected_party_index + 1),
	]
	for hero in GlobalData.get_active_party_heroes():
		var eq_p: Array[Dictionary] = GlobalData.get_hero_equipment_passives(hero)
		var eq_names: PackedStringArray = []
		for ep in eq_p:
			eq_names.append(str((ep["skill"] as Dictionary).get("name", "")))
		var eq_str: String = "  |  장비패시브: " + ", ".join(eq_names) if not eq_names.is_empty() else ""
		lines.append("• %s: [%s] %s%s" % [
			str(hero.get("name", "영웅")),
			str(hero.get("passive_name", "기본 소양")),
			str(hero.get("passive_desc", "-")),
			eq_str,
		])
	return "\n".join(lines)


func _open_explore_detail_overlay() -> void:
	var sub: String = "%s  |  %d번 파티" % [
		str(_active_field_dungeon.get("name", "외곽 던전")),
		GlobalData.selected_party_index + 1,
	]
	GlobalData.show_detail_popup(
		"던전 탐험 · 버프 및 패시브 상세",
		sub,
		_build_explore_detail_text(),
		AssetManager.COL_BORDER_GOLD,
		"탐험"
	)


func _refresh_header_labels() -> void:
	var exp_bonus: Dictionary = GlobalData.get_party_exploration_bonuses()
	if _mode == ExploreMode.SECTOR_OVERMAP:
		var mode_lbl: String = "1년차 로그라이크" if GlobalData.is_roguelike_mode() else "3년차 시나리오"
		var all_secs: Array[Dictionary] = DataManager.get_world_sectors_for_mode(GlobalData.game_mode)
		var conq_cnt: int = 0
		var unl_cnt: int = 0
		for stpl in all_secs:
			var srt: Dictionary = GlobalData.get_world_sector_runtime(str(stpl.get("id", "")))
			if bool(srt.get("conquered", false)):
				conq_cnt += 1
			if str(srt.get("status", "HIDDEN")) == "UNLOCKED":
				unl_cnt += 1
		title_label.text = "전역 구획 지도 (%s · 점령 %d/%d)" % [mode_lbl, conq_cnt, all_secs.size()]
		mode_badge_label.text = "[%d번 파티 · 개방 %d/%d 구획 · 지휘 코스트 상한 %d(+%d)]" % [
			GlobalData.selected_party_index + 1,
			unl_cnt,
			all_secs.size(),
			GlobalData.get_max_deploy_cost(),
			GlobalData.sector_command_cost_bonus,
		]
		mode_badge_label.tooltip_text = "개방된 구획을 클릭하면 영속 저장된 세부 그리드로 진입합니다. 우클릭: 구획 상세/보상 확인"
		mode_badge_label.modulate = Color(1.0, 0.88, 0.45)
	elif _mode == ExploreMode.FIELD_GRID:
		var sec_name: String = str(_active_sector_tpl.get("name", _active_field_dungeon.get("name", "외곽 황무지 경계선")))
		var sec_rt: Dictionary = GlobalData.get_world_sector_runtime(_active_sector_id) if not _active_sector_id.is_empty() else {}
		var conq_tag: String = " [★점령완료]" if bool(sec_rt.get("conquered", false)) else ""
		title_label.text = "%s%s" % [sec_name, conq_tag]
		var sense_str: String = " · 감지" if bool(exp_bonus.get("danger_sense", false)) else ""
		var dbg_str: String = " · [전체시야]" if _debug_reveal_all else ""
		var compass_str: String = _build_compass_hint_text()
		var env_g: Dictionary = _get_active_sector_env_gimmick()
		var env_tag: String = (" · ✦%s" % str(env_g.get("name", ""))) if (not env_g.is_empty() and str(env_g.get("id", "NONE")) != "NONE") else ""
		var prog_str: String = ""
		if not sec_rt.is_empty():
			prog_str = " · 탐사 %d%%" % roundi(float(sec_rt.get("explored_ratio", 0.0)) * 100.0)
		mode_badge_label.text = "[%d번 파티 · 시야 %d칸%s%s%s%s]%s" % [
			GlobalData.selected_party_index + 1,
			int(exp_bonus.get("vision_radius", 1)),
			prog_str,
			env_tag,
			sense_str,
			dbg_str,
			("  " + compass_str) if not compass_str.is_empty() else "",
		]
		var env_tip_line: String = ("\n환경 기믹 [%s]: %s" % [str(env_g.get("name", "")), str(env_g.get("summary", ""))]) if not env_tag.is_empty() else ""
		mode_badge_label.tooltip_text = "세부 구획 탐사 · %s 진입 | 시야·클리어 상태 영속 유지%s\n클릭·[ⓘ 상세]로 구획 상세 정보 확인" % [str(ENTRY_DIR_LABELS.get(_entry_direction, _entry_direction)), env_tip_line]
		mode_badge_label.modulate = Color(0.55, 0.90, 1.0)
	else:
		title_label.text = str(_active_mini_dungeon.get("name", "붉은 지하묘지"))
		mode_badge_label.text = "[미니 던전 · %d번 파티 · 최종: 중간보스]" % (GlobalData.selected_party_index + 1)
		mode_badge_label.tooltip_text = "미니 파밍 던전 탐험 중 (최종방: 중간보스 + 유물 드래프트)"
		mode_badge_label.modulate = Color(1.0, 0.72, 0.35)

	var tier_info: Dictionary = get_threat_tier_info()
	var cal_mult: float = GlobalData.get_calendar_difficulty_mult()
	var early_inv: float = GlobalData.get_early_game_inverse_mult()
	var eff_text: String = GlobalData.format_effective_difficulty_text()
	threat_label.text = "위험 배율: %s  |  위협 %d/100 %s  |  전초기지 -%d" % [
		eff_text,
		_threat_level,
		str(tier_info["tag"]),
		GlobalData.outpost_weakened_stacks,
	]
	var inv_tip: String = "초반 보호 보정: 달력 ×%.2f × 초반 역상수 ×%.2f (21일차부터 1.00)\n" % [cal_mult, early_inv] if GlobalData.is_early_game_protection_active() else ""
	var cd_tip: String = " (쿨다운 %d보)" % _ambush_cooldown_steps if _ambush_cooldown_steps > 0 else ""
	var loot_b_pct: int = roundi((float(tier_info.get("loot_mult", 1.0)) - 1.0) * 100.0)
	var eq_b_pct: int = roundi(float(tier_info.get("equip_drop_bonus", 0.0)) * 100.0)
	threat_label.tooltip_text = "%s매복 확률: %.1f%%%s  |  고위협 보너스: 골드 +%d%% · 장비 드랍 +%d%%\n활성 안전지대: %d곳  |  다음 디펜스 속성: [%s] (클릭: 탐험 상세)" % [
		inv_tip,
		get_ambush_chance() * 100.0,
		cd_tip,
		loot_b_pct,
		eq_b_pct,
		_get_all_safe_zone_positions().size(),
		GlobalData.get_upcoming_defense_elements_text(),
	]
	threat_label.modulate = tier_info["color"]

	buff_label.text = "버프 ATK+%d · SPD+%d · HP+%d  |  식량 %d · 골드 %dG" % [
		_run_atk_bonus,
		_run_spd_bonus,
		_run_hp_bonus,
		GlobalData.get_resource("food"),
		GlobalData.get_resource("gold"),
	]
	buff_label.tooltip_text = "일반 식량 %d · 고급 식량 %d개 · 골드 %dG\n시야 %d칸 · 매복감지 %s (클릭: 탐험 상세)" % [
		GlobalData.get_resource("food"),
		GlobalData.get_resource("fine_food"),
		GlobalData.get_resource("gold"),
		int(exp_bonus.get("vision_radius", 1)),
		"ON" if bool(exp_bonus.get("danger_sense", false)) else "OFF",
	]


func _get_field_tile_icon_key(t_type: FieldTileType, boss_done: bool, is_player: bool) -> String:
	if is_player:
		return "tile_player"
	match t_type:
		FieldTileType.WALL:
			return "tile_wall"
		FieldTileType.OUTPOST:
			return "tile_outpost"
		FieldTileType.LARGE_CAMP:
			return "tile_boss"
		FieldTileType.SUPPLY:
			return "tile_supply"
		FieldTileType.TREASURE:
			return "tile_treasure"
		FieldTileType.EVENT:
			return "tile_event"
		FieldTileType.MINI_DUNGEON_PORTAL:
			return "tile_portal"
		FieldTileType.TRAP:
			return "tile_trap"
		FieldTileType.GATHER:
			return "tile_gather"
		FieldTileType.SHRINE:
			return "tile_shrine"
		FieldTileType.SAFE_ZONE:
			return "tile_shrine"
		FieldTileType.VAULT:
			return "tile_vault"
		FieldTileType.BOSS:
			return "tile_boss"
		FieldTileType.EXIT:
			return "tile_exit" if boss_done else "tile_boss"
		_:
			return ""


func _apply_field_tile_style(btn: Button, fill_col: Color, border_col: Color, border_w: int = 1) -> void:
	var sb := AssetManager.make_panel_style(fill_col, border_col, 6, border_w, 3)
	btn.add_theme_stylebox_override("normal", sb)
	btn.add_theme_stylebox_override("disabled", sb)
	var hov := AssetManager.make_panel_style(fill_col.lightened(0.10), AssetManager.COL_BORDER_GOLD, 6, maxi(2, border_w), 3)
	btn.add_theme_stylebox_override("hover", hov)
	btn.add_theme_stylebox_override("pressed", sb)
	btn.modulate = Color.WHITE


func _apply_void_tile_style(btn: Button) -> void:
	btn.text = ""
	btn.icon = null
	btn.tooltip_text = ""
	btn.add_theme_stylebox_override("normal", _void_tile_style)
	btn.add_theme_stylebox_override("disabled", _void_tile_style)
	btn.add_theme_stylebox_override("hover", _void_tile_style)
	btn.add_theme_stylebox_override("pressed", _void_tile_style)
	btn.add_theme_stylebox_override("focus", _void_tile_style)
	btn.modulate = Color(1.0, 1.0, 1.0, 0.0)
	btn.disabled = true
	btn.mouse_filter = Control.MOUSE_FILTER_IGNORE


func _apply_fog_tile_style(btn: Button) -> void:
	btn.text = ""
	btn.icon = null
	var sb := AssetManager.make_panel_style(Color(0.05, 0.06, 0.09, 0.86), Color(0.11, 0.13, 0.18, 0.42), 5, 1, 2)
	btn.add_theme_stylebox_override("normal", sb)
	btn.add_theme_stylebox_override("disabled", sb)
	btn.add_theme_stylebox_override("hover", sb)
	btn.add_theme_stylebox_override("pressed", sb)
	btn.add_theme_stylebox_override("focus", _void_tile_style)
	btn.modulate = Color.WHITE
	btn.disabled = true
	btn.mouse_filter = Control.MOUSE_FILTER_PASS
	btn.tooltip_text = "미탐사 구역 (안개)\n인접 칸으로 이동해 시야를 밝히세요."


func _apply_wall_tile_style(btn: Button, is_locked: bool) -> void:
	btn.text = "암벽" if is_locked else "장벽"
	btn.icon = AssetManager.get_tile_icon("tile_wall")
	var fill_c := Color(0.11, 0.12, 0.16, 0.96) if is_locked else Color(0.15, 0.17, 0.22, 0.96)
	var bord_c := Color(0.24, 0.27, 0.34, 0.92) if is_locked else Color(0.35, 0.39, 0.48, 0.92)
	var sb := AssetManager.make_panel_style(fill_c, bord_c, 5, 2, 2)
	btn.add_theme_stylebox_override("normal", sb)
	btn.add_theme_stylebox_override("disabled", sb)
	btn.add_theme_stylebox_override("hover", sb)
	btn.add_theme_stylebox_override("pressed", sb)
	btn.add_theme_stylebox_override("focus", _void_tile_style)
	btn.modulate = Color(0.76, 0.80, 0.88, 0.92)
	btn.disabled = true
	btn.mouse_filter = Control.MOUSE_FILTER_PASS
	btn.tooltip_text = (
		"외곽 경계 암벽 (이동·파괴 불가)"
		if is_locked
		else "암석 장벽 (이동 불가 · 인접 적 전초기지 격파 시 붕괴 가능)"
	)


func _build_field_tile_tooltip(
	pos: Vector2i,
	tile: Dictionary,
	dist: int,
	is_player: bool,
	is_blind_unknown: bool,
	on_safe_zone: bool,
	safe_zone_count: int
) -> String:
	if is_blind_unknown:
		return (
			"[? 미확인 구역] (%d, %d)\n"
			+ "정체가 밝혀지지 않은 특수 지점입니다.\n"
			+ "%s"
		) % [pos.x, pos.y, "클릭하여 인접 탐색 (이동)" if dist == 1 else "인접 칸으로 이동하거나 척후/시야 보너스로 식별하세요."]

	var t_type: FieldTileType = tile["type"]
	var is_cleared: bool = bool(tile.get("cleared", false))
	var boss_done: bool = bool(tile.get("boss_defeated", false))
	var label: String = FIELD_TILE_LABELS.get(t_type, "타일")
	if t_type == FieldTileType.EXIT:
		label = "귀환 포탈 (해방됨)" if boss_done else "★ 던전 보스 · 귀환 포탈"

	var desc: String = ""
	match t_type:
		FieldTileType.START:
			desc = "원정 출발 거점입니다. 안전지대로 기능하며 1회 소규모 정비 및 안전지대 텔레포트가 가능합니다."
		FieldTileType.SAFE_ZONE:
			var rest_txt: String = "소규모 정비 가능 (HP +15%% · 피로 -10)" if not bool(tile.get("safe_rest_used", false)) else "소규모 정비 완료됨"
			desc = "영구 결계 안전지대입니다. (%s / 매복 면제)" % rest_txt
		FieldTileType.EMPTY:
			desc = "탐사 가능한 황무지 통로입니다."
		FieldTileType.OUTPOST:
			desc = "정리된 전초기지입니다." if is_cleared else "적 전초기지: 격파 시 다음 디펜스 웨이브 약화 + 반경 2칸 시야 개방 + 인접 장벽 1곳 붕괴!"
		FieldTileType.LARGE_CAMP:
			var w_cnt: int = int(tile.get("camp_waves", 3))
			desc = "완전 제압된 대형 야영지입니다." if is_cleared else "⚔ 대형 야영지 (%d웨이브 연속전투 · 최종 중간보스): 완주 시 고액 골드·자재·장비 + 방어 약화 +2 + 유물 드래프트! (전술 철수 시 누적 전리품 60%% 확보)" % w_cnt
		FieldTileType.SUPPLY:
			desc = "회수 완료된 보급 지점입니다." if is_cleared else "식량·자재·골드 보급품을 획득합니다."
		FieldTileType.TREASURE:
			desc = "회수 완료된 보물 상자입니다." if is_cleared else "골드·자재 및 확률적으로 고급 식량·포션·장비를 획득합니다."
		FieldTileType.EVENT:
			desc = "해결된 미스터리 지점입니다." if is_cleared else "선택지에 따라 자원·버프·스토리·장비 등을 얻는 탐험 이벤트가 발생합니다."
		FieldTileType.MINI_DUNGEON_PORTAL:
			var p_mini: Dictionary = _get_portal_mini_dungeon(pos)
			var m_name: String = str(p_mini.get("name", "미니 파밍 던전"))
			var m_depth: int = int(p_mini.get("depth", 5))
			desc = (
				"클리어 완료된 미니 던전 입구입니다. (%s)" % m_name
				if is_cleared
				else "연결 던전: [%s] (깊이 %d단계 · 분기형 파밍 던전 · 장비 드랍)" % [m_name, m_depth]
			)
		FieldTileType.TRAP:
			desc = "해제된 함정 지대입니다." if is_cleared else "위험 함정 구역: 척후/선봉 특성이 있으면 회피·해제 확률이 올라갑니다."
		FieldTileType.GATHER:
			desc = "채집 완료된 지점입니다." if is_cleared else "식량·자재 및 약초 자원을 채집합니다."
		FieldTileType.SHRINE:
			desc = "축복을 받은 제단입니다." if is_cleared else "고대 제단: 이번 원정 동안 적용되는 전투 버프 또는 회복을 선택합니다."
		FieldTileType.VAULT:
			desc = "개방 완료된 비밀 보관고입니다." if is_cleared else "잠긴 비밀 보관고: 해정 또는 강제 개방으로 고가치 전리품과 장비를 얻습니다."
		FieldTileType.BOSS:
			desc = "격파 완료된 보스 구역입니다." if is_cleared else "강력한 보스 개체가 지키는 구역입니다."
		FieldTileType.EXIT:
			desc = "클릭하여 마을(정산)로 안전하게 귀환할 수 있습니다." if boss_done else "귀환 포탈을 수호하는 던전 보스! 격파 시 대량 보상 + 확정 고등급 장비 + 포탈 해방."

	var action_hint: String = ""
	if is_player:
		action_hint = "현재 파티 위치"
	elif dist == 1:
		action_hint = "클릭 또는 WASD/방향키로 이동"
	elif on_safe_zone and _is_safe_zone_tile(tile) and safe_zone_count >= 2:
		action_hint = "클릭: 안전지대 간 즉시 텔레포트 (피로 +2)"
	elif _is_tile_safe_for_fast_travel(tile):
		action_hint = "클릭: 밝혀진 안전 통로로 빠른 이동"
	else:
		action_hint = "거리 %d칸" % dist

	return "[%s] (%d, %d)\n%s\n▶ %s" % [label, pos.x, pos.y, desc, action_hint]


func _refresh_field_grid_ui() -> void:
	_clear_fast_travel_preview()
	var cur_tile: Dictionary = _field_tiles.get(_player_pos, {})
	var on_safe_zone: bool = _is_safe_zone_tile(cur_tile)
	var safe_zone_count: int = _get_all_safe_zone_positions().size()
	for pos in _field_tiles:
		var tile: Dictionary = _field_tiles[pos]
		var btn: Button = _field_buttons.get(pos)
		if btn == null:
			continue
		var dist: int = absi(pos.x - _player_pos.x) + absi(pos.y - _player_pos.y)
		var is_player: bool = (pos == _player_pos)
		var is_revealed: bool = bool(tile["revealed"])
		var is_cleared: bool = bool(tile["cleared"])
		var t_type: FieldTileType = tile["type"]
		var is_sz: bool = _is_safe_zone_tile(tile)

		# 1) 미탐사(안개) 타일: 시야 반경 밖 영역은 어두운 안개 스타일로 표시 (벽 배치 스포일러 차단)
		if not is_revealed and not _debug_reveal_all:
			_apply_fog_tile_style(btn)
			continue

		# 2) 밝혀진 WALL 타일: 미탐사 안개와 명확히 구분되는 어두운 암석/장벽 윤곽 스타일로 표시
		if t_type == FieldTileType.WALL:
			_apply_wall_tile_style(btn, bool(tile.get("locked_wall", false)))
			if _debug_reveal_all and not is_revealed:
				btn.modulate = Color(0.55, 0.62, 0.74, 0.72)
			continue

		btn.mouse_filter = Control.MOUSE_FILTER_PASS
		var boss_done: bool = bool(tile.get("boss_defeated", false))
		var type_label: String = FIELD_TILE_LABELS.get(t_type, "타일")
		var tile_color: Color = FIELD_TILE_COLORS.get(t_type, Color.GRAY)
		if t_type == FieldTileType.EXIT:
			type_label = "귀환 포탈" if boss_done else "🔥보스·포탈"
			tile_color = FIELD_TILE_COLORS[FieldTileType.EXIT] if boss_done else FIELD_TILE_COLORS[FieldTileType.BOSS]
		elif t_type == FieldTileType.LARGE_CAMP:
			var cw_n: int = int(tile.get("camp_waves", 3))
			type_label = "대형야영지(완료)" if is_cleared else ("⚔대형야영지(%dW)" % cw_n)

		var is_blind_unknown: bool = (
			not _debug_reveal_all
			and not is_player
			and not is_cleared
			and BLIND_SPECIAL_TYPES.has(int(t_type))
			and not bool(tile.get("identity_known", true))
		)
		btn.tooltip_text = _build_field_tile_tooltip(pos, tile, dist, is_player, is_blind_unknown, on_safe_zone, safe_zone_count)
		if is_blind_unknown:
			btn.icon = AssetManager.get_tile_icon("tile_event")
			btn.text = "? 미확인 구역\n▶ 탐색" if dist == 1 else "? 미확인 구역\n(미식별)"
			var blind_fill := Color(0.28, 0.25, 0.42, 0.96) if dist == 1 else Color(0.20, 0.19, 0.30, 0.90)
			var blind_bord := AssetManager.COL_BORDER_GOLD if dist == 1 else Color(0.38, 0.36, 0.54, 0.85)
			_apply_field_tile_style(btn, blind_fill, blind_bord, 2 if dist == 1 else 1)
			btn.disabled = (dist != 1) or _awaiting_modal
			continue

		var icon_key: String = _get_field_tile_icon_key(t_type, boss_done, is_player)
		btn.icon = AssetManager.get_tile_icon(icon_key) if not icon_key.is_empty() else null

		if is_player:
			if is_sz:
				var rest_avail: bool = not bool(tile.get("safe_rest_used", false))
				var sz_sub: String = "정비·텔레포트" if (rest_avail and safe_zone_count >= 2) else ("소규모 정비" if rest_avail else ("텔레포트" if safe_zone_count >= 2 else type_label))
				btn.text = "✦ 현재 위치\n[%s]" % sz_sub
				_apply_field_tile_style(btn, Color(0.14, 0.44, 0.72, 1.0), Color(0.45, 0.96, 1.0, 1.0), 3)
				btn.disabled = _awaiting_modal
			else:
				btn.text = "★ 현재 위치\n[%s]" % type_label
				_apply_field_tile_style(btn, COLOR_PLAYER_TILE.darkened(0.18), Color(0.45, 0.92, 1.0, 1.0), 2)
				var can_reclick: bool = (t_type == FieldTileType.MINI_DUNGEON_PORTAL or t_type == FieldTileType.EXIT or ((t_type == FieldTileType.SHRINE or t_type == FieldTileType.VAULT) and not is_cleared))
				btn.disabled = _awaiting_modal or (not can_reclick)
		elif dist == 1:
			if t_type == FieldTileType.SAFE_ZONE:
				btn.text = "✦ 안전지대(결계)\n▶ 이동"
				_apply_field_tile_style(btn, Color(0.14, 0.46, 0.76, 0.96), Color(0.46, 0.92, 1.0, 1.0), 2)
				btn.disabled = _awaiting_modal
			else:
				var status_tag: String = "(정리됨)" if is_cleared else ("🔒 해정/개방" if t_type == FieldTileType.VAULT else ("⚔ 연속전투" if t_type == FieldTileType.LARGE_CAMP else ("▶ 보스전" if (t_type == FieldTileType.EXIT and not boss_done) else "▶ 이동")))
				btn.text = "%s\n%s" % [type_label, status_tag]
				var fill_adj: Color = COLOR_CLEARED_TILE if is_cleared else tile_color.darkened(0.22)
				var bord_adj: Color = Color(0.32, 0.42, 0.36) if is_cleared else (Color(1.0, 0.46, 0.24, 1.0) if t_type == FieldTileType.LARGE_CAMP else AssetManager.COL_BORDER_GOLD)
				_apply_field_tile_style(btn, fill_adj, bord_adj, 3 if (t_type == FieldTileType.LARGE_CAMP and not is_cleared) else (2 if not is_cleared else 1))
				btn.disabled = _awaiting_modal
		else:
			var can_teleport_here: bool = on_safe_zone and is_sz and safe_zone_count >= 2
			var can_fast_travel: bool = _is_tile_safe_for_fast_travel(tile)
			if can_teleport_here:
				btn.text = "✦ %s\n⚡ 텔레포트" % type_label
				_apply_field_tile_style(btn, Color(0.14, 0.48, 0.80, 0.96), Color(0.50, 0.96, 1.0, 1.0), 2)
				btn.disabled = _awaiting_modal
			elif t_type == FieldTileType.SAFE_ZONE:
				btn.text = "✦ 안전지대(결계)\n(안전 구역)"
				_apply_field_tile_style(btn, Color(0.12, 0.36, 0.62, 0.92), Color(0.42, 0.82, 1.0, 0.90), 2)
				btn.disabled = _awaiting_modal
			else:
				var far_tag: String = "(완료)" if is_cleared else "(식별됨)"
				btn.text = "%s\n%s" % [type_label, far_tag]
				var fill_far: Color = COLOR_CLEARED_TILE if is_cleared else tile_color.darkened(0.38)
				var bord_far: Color = Color(0.24, 0.28, 0.36, 0.8)
				_apply_field_tile_style(btn, fill_far, bord_far, 1)
				btn.disabled = _awaiting_modal or (not can_fast_travel)

		if _debug_reveal_all and not is_revealed:
			btn.modulate = Color(0.68, 0.78, 0.95, 0.72)

	_queue_minimap_redraw()


## 디버그 치트용: 현재 던전 형태/시야/매복 상태 반환
func get_debug_map_info() -> Dictionary:
	var exp_bonus: Dictionary = GlobalData.get_party_exploration_bonuses()
	var armed_count: int = 0
	var blind_count: int = 0
	var revealed_count: int = 0
	for pos in _field_tiles:
		var t: Dictionary = _field_tiles[pos]
		if int(t.get("type", 0)) == FieldTileType.WALL:
			continue
		if bool(t.get("revealed", false)):
			revealed_count += 1
		if bool(t.get("ambush_armed", false)):
			armed_count += 1
		if BLIND_SPECIAL_TYPES.has(int(t.get("type", 0))) and not bool(t.get("identity_known", true)):
			blind_count += 1
	return {
		"layout_style": int(_layout_style),
		"layout_label": str(LAYOUT_STYLE_LABELS.get(_layout_style, "알 수 없음")),
		"entry_direction": _entry_direction,
		"entry_label": str(ENTRY_DIR_LABELS.get(_entry_direction, _entry_direction)),
		"grid_size": "%dx%d" % [_grid_width, _grid_height],
		"vision_radius": int(exp_bonus.get("vision_radius", 1)),
		"vision_bonus": int(exp_bonus.get("vision_bonus", 0)),
		"danger_sense": bool(exp_bonus.get("danger_sense", false)),
		"sources": exp_bonus.get("sources", PackedStringArray()),
		"debug_reveal_all": _debug_reveal_all,
		"revealed_count": revealed_count,
		"armed_ambush_count": armed_count,
		"blind_unknown_count": blind_count,
	}


## 디버그 치트용: 전체 안개(미탐사) 일시 해제 토글
func toggle_debug_reveal_all() -> bool:
	_debug_reveal_all = not _debug_reveal_all
	_refresh_all_ui()
	return _debug_reveal_all


func _build_rogue_node_tooltip(node: Dictionary, is_current: bool, is_reachable: bool, is_cleared: bool) -> String:
	var r_type: RogueRoomType = node["type"]
	var room_name: String = ROGUE_ROOM_NAMES.get(r_type, "노드")
	var layer_idx: int = int(node.get("layer", 0)) + 1
	var state_str: String = "현재 위치" if is_current else ("진입 가능 (클릭)" if is_reachable else ("완료됨" if is_cleared else "미개방"))
	var desc: String = ""
	match r_type:
		RogueRoomType.START:
			desc = "미니 던전 입구입니다. 연결된 다음 분기 노드로 전진하세요."
		RogueRoomType.BATTLE:
			desc = "일반 전투 구역입니다. 승리 시 다음 분기로 전진합니다."
		RogueRoomType.ELITE:
			desc = "정예 수호대 전투 구역! 승리 시 미니 던전 전용 파밍 장비를 추가 드랍합니다."
		RogueRoomType.MYSTERY:
			desc = "선택형 랜덤 이벤트가 발생합니다."
		RogueRoomType.CAMP:
			desc = "야영 휴식처: 식량 12로 파티 HP·MP·피로도를 크게 회복하거나 무료 간단 휴식을 취할 수 있습니다."
		RogueRoomType.TREASURE:
			desc = "보물 상자: 골드·자재·고급 식량(확률) 및 파밍 장비를 획득합니다."
		RogueRoomType.BOSS:
			desc = "미니 던전 중간보스(MINIBOSS)! 격파 시 고급 식량·확정 파밍 장비·유물 드래프트를 획득하고 구획 그리드로 복귀합니다."
	return "[%d단계 · %s] (%s)\n%s" % [layer_idx, room_name, state_str, desc]


func _refresh_rogue_ui() -> void:
	var current_node: Dictionary = _get_rogue_node(_rogue_current_id)
	var reachable_ids: Array = current_node.get("next_ids", [])

	for edge in _rogue_edges:
		var line: Line2D = edge.get("line")
		if line == null:
			continue
		var from_id: int = int(edge["from"])
		var to_id: int = int(edge["to"])
		if _rogue_traveled_edges.has(Vector2i(from_id, to_id)):
			line.default_color = COLOR_LINE_TRAVELED
			line.width = 5.0
		elif from_id == _rogue_current_id and not _awaiting_modal:
			line.default_color = COLOR_LINE_AVAILABLE
			line.width = 5.0
		else:
			line.default_color = COLOR_LINE_DEFAULT
			line.width = 3.0

	for node in _rogue_nodes:
		var n_id: int = int(node["id"])
		if not _rogue_node_views.has(n_id):
			continue
		var view: Dictionary = _rogue_node_views[n_id]
		var bg: Panel = view["bg"]
		var btn: Button = view["button"]
		var r_type: RogueRoomType = node["type"]
		var room_name: String = ROGUE_ROOM_NAMES.get(r_type, "노드")

		var room_icon_key := ""
		match r_type:
			RogueRoomType.BATTLE, RogueRoomType.ELITE:
				room_icon_key = "tile_outpost"
			RogueRoomType.MYSTERY:
				room_icon_key = "tile_event"
			RogueRoomType.CAMP:
				room_icon_key = "tile_supply"
			RogueRoomType.TREASURE:
				room_icon_key = "tile_treasure"
			RogueRoomType.BOSS:
				room_icon_key = "tile_boss"
			_:
				room_icon_key = "tile_portal"
		btn.icon = AssetManager.get_tile_icon(room_icon_key)

		var is_current: bool = (n_id == _rogue_current_id)
		var is_cleared: bool = _rogue_cleared_ids.has(n_id)
		var is_reachable: bool = reachable_ids.has(n_id) and not _awaiting_modal
		btn.tooltip_text = _build_rogue_node_tooltip(node, is_current, is_reachable, is_cleared)

		if is_current:
			bg.add_theme_stylebox_override("panel", AssetManager.make_panel_style(COLOR_NODE_CURRENT.darkened(0.2), Color(0.45, 0.92, 1.0, 1.0), 10, 2, 0))
			btn.text = "%s\n[현재 위치]" % room_name
			btn.disabled = true
		elif is_reachable:
			var rc: Color = ROGUE_ROOM_COLORS.get(r_type, Color.GRAY)
			bg.add_theme_stylebox_override("panel", AssetManager.make_panel_style(rc.darkened(0.2), AssetManager.COL_BORDER_GOLD, 10, 2, 0))
			btn.text = "%s\n▶ [진입 가능]" % room_name
			btn.disabled = false
		elif is_cleared:
			bg.add_theme_stylebox_override("panel", AssetManager.make_panel_style(COLOR_NODE_CLEARED, Color(0.32, 0.45, 0.36), 10, 1, 0))
			btn.text = "%s\n[완료]" % room_name
			btn.disabled = true
		else:
			bg.add_theme_stylebox_override("panel", AssetManager.make_panel_style(COLOR_NODE_LOCKED, AssetManager.COL_BORDER, 10, 1, 0))
			btn.text = "%s\n[미개방]" % room_name
			btn.disabled = true

	call_deferred("_layout_rogue_elements")


func _refresh_party_hud() -> void:
	GlobalData.clear_children(party_status_hbox)

	for hero in GlobalData.get_active_party_heroes():
		var card := PanelContainer.new()
		card.custom_minimum_size = Vector2(232, 88)
		card.mouse_filter = Control.MOUSE_FILTER_STOP
		var h_ad: int = roundi(GlobalData.get_effective_stat(hero, "ad"))
		var h_ap: int = roundi(GlobalData.get_effective_stat(hero, "ap"))
		var h_def: int = roundi(GlobalData.get_effective_stat(hero, "def"))
		var h_spd: int = roundi(GlobalData.get_effective_stat(hero, "speed"))
		var eq_p_list: Array[Dictionary] = GlobalData.get_hero_equipment_passives(hero)
		var eq_tip_lines: PackedStringArray = []
		for ep in eq_p_list:
			var sk: Dictionary = ep["skill"]
			eq_tip_lines.append("• [장비] %s: %s" % [str(sk.get("name", "")), str(sk.get("description", ""))])
		card.tooltip_text = (
			"[%s][Lv.%d] %s (%s)\n"
			+ "스탯: AD %d · AP %d · DEF %d · SPD %d\n"
			+ "패시브 [%s]: %s%s\n"
			+ "클릭/우클릭으로 영웅 상세 팝업 열기 | 피로 80+ [지침] / 100 [탈진]"
		) % [
			DataManager.normalize_rarity(hero.get("rarity", "N")),
			int(hero.get("level", 1)),
			str(hero.get("name", "영웅")),
			str(hero.get("job_class", "")),
			h_ad, h_ap, h_def, h_spd,
			str(hero.get("passive_name", "기본 소양")),
			str(hero.get("passive_desc", "-")),
			("\n" + "\n".join(eq_tip_lines)) if not eq_tip_lines.is_empty() else "",
		]

		var hp: int = int(hero.get("hp", 0))
		var max_hp: int = maxi(1, roundi(GlobalData.get_effective_stat(hero, "max_hp")))
		var mp: int = int(hero.get("mana", 0))
		var max_mp: int = maxi(0, roundi(GlobalData.get_effective_stat(hero, "max_mana")))
		var fatigue: int = int(hero.get("fatigue", 0))
		var f_state: String = GlobalData.get_hero_fatigue_state_label(hero)
		var is_danger: bool = (hp <= 0 or GlobalData.is_hero_critically_injured(hero) or GlobalData.is_hero_exhausted(hero))
		var is_warn: bool = (not is_danger) and (GlobalData.is_hero_tired(hero) or float(hp) / float(max_hp) <= 0.35)
		var card_bd: Color = Color(0.95, 0.34, 0.34, 0.92) if is_danger else (Color(0.96, 0.72, 0.28, 0.88) if is_warn else Color(0.32, 0.42, 0.56, 0.82))
		card.add_theme_stylebox_override("panel", AssetManager.make_panel_style(Color(0.09, 0.11, 0.17, 0.95), card_bd, 6, 1, 0))

		var margin := MarginContainer.new()
		margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
		margin.add_theme_constant_override("margin_left", 7)
		margin.add_theme_constant_override("margin_right", 7)
		margin.add_theme_constant_override("margin_top", 5)
		margin.add_theme_constant_override("margin_bottom", 5)
		card.add_child(margin)

		var hb := HBoxContainer.new()
		hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hb.add_theme_constant_override("separation", 7)
		margin.add_child(hb)

		var portrait := AssetManager.create_hero_portrait(hero, Vector2(44, 44))
		portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
		portrait.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		hb.add_child(portrait)

		var vb := VBoxContainer.new()
		vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		vb.add_theme_constant_override("separation", 2)
		hb.add_child(vb)

		var crit_inj_tag: String = " [중상]" if GlobalData.is_hero_critically_injured(hero) else (" [불능]" if hp <= 0 else "")
		var name_lbl := Label.new()
		name_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		name_lbl.clip_text = true
		name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		name_lbl.add_theme_font_size_override("font_size", 11)
		name_lbl.text = "%s%s" % [str(hero.get("name", "영웅")), crit_inj_tag]
		if is_danger:
			name_lbl.modulate = Color(1.0, 0.46, 0.44)
		vb.add_child(name_lbl)

		var hp_lbl := Label.new()
		hp_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hp_lbl.clip_text = true
		hp_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		hp_lbl.add_theme_font_size_override("font_size", 10)
		hp_lbl.text = "HP %d/%d · MP %d/%d" % [hp, max_hp, mp, max_mp]
		hp_lbl.modulate = Color(1.0, 0.42, 0.40) if hp <= 0 or float(hp) / float(max_hp) <= 0.30 else Color(0.76, 0.96, 0.80)
		vb.add_child(hp_lbl)

		var hp_bar := ProgressBar.new()
		hp_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hp_bar.custom_minimum_size = Vector2(0, 8)
		hp_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		hp_bar.max_value = max_hp
		hp_bar.value = clampi(hp, 0, max_hp)
		hp_bar.show_percentage = false
		var hp_ratio: float = float(hp) / float(max_hp)
		hp_bar.modulate = Color(0.96, 0.32, 0.32) if hp_ratio <= 0.30 else (Color(0.98, 0.78, 0.30) if hp_ratio <= 0.60 else Color(0.34, 0.88, 0.50))
		vb.add_child(hp_bar)

		var fat_lbl := Label.new()
		fat_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		fat_lbl.clip_text = true
		fat_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		fat_lbl.add_theme_font_size_override("font_size", 10)
		fat_lbl.text = "피로 %d%% [%s]" % [fatigue, f_state]
		if GlobalData.is_hero_exhausted(hero):
			fat_lbl.modulate = Color(1.0, 0.38, 0.38)
		elif GlobalData.is_hero_tired(hero):
			fat_lbl.modulate = Color(1.0, 0.74, 0.32)
		else:
			fat_lbl.modulate = Color(0.68, 0.88, 1.0)
		vb.add_child(fat_lbl)

		var fat_bar := ProgressBar.new()
		fat_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		fat_bar.custom_minimum_size = Vector2(0, 8)
		fat_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		fat_bar.max_value = GlobalData.MAX_FATIGUE
		fat_bar.value = fatigue
		fat_bar.show_percentage = false
		if GlobalData.is_hero_exhausted(hero):
			fat_bar.modulate = Color(1.0, 0.35, 0.35)
		elif GlobalData.is_hero_tired(hero):
			fat_bar.modulate = Color(1.0, 0.72, 0.30)
		else:
			fat_bar.modulate = Color(0.42, 0.86, 1.0)
		vb.add_child(fat_bar)

		var hero_ref: Dictionary = hero
		var inspect_cb: Callable = func() -> void:
			GlobalData.show_hero_detail_popup(hero_ref, false)
		GlobalData.bind_inspect_interaction(card, inspect_cb, inspect_cb)
		party_status_hbox.add_child(card)


func _set_status(msg: String) -> void:
	status_label.text = msg


# ==========================================
# 탐험 가방 / 던전 포션 사용 오버레이
# ==========================================
func _open_bag_overlay() -> void:
	if _awaiting_modal:
		return
	GlobalData.reset_tactical_formation_selection()
	_ensure_bag_mode_tabs()
	bag_status_label.text = ""
	bag_overlay.visible = true
	_refresh_bag_overlay()


func _ensure_bag_mode_tabs() -> void:
	if _bag_tabs_hbox != null or bag_hero_hbox == null:
		return
	var parent_vbox: Node = bag_hero_hbox.get_parent()
	if not (parent_vbox is VBoxContainer):
		return
	_bag_tabs_hbox = HBoxContainer.new()
	_bag_tabs_hbox.name = "BagTacticalTabsHBox"
	_bag_tabs_hbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_bag_tabs_hbox.add_theme_constant_override("separation", 8)
	_bag_tab_buttons.clear()
	for pair in [["ITEMS", "🧪 포션 · 소모품"], ["FORMATION", "⚔ 3×3 진형 배치"], ["EQUIP", "🛡 장비 교체"]]:
		var mk: String = str(pair[0])
		var b := Button.new()
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size = Vector2(0, 34)
		b.add_theme_font_size_override("font_size", 12)
		b.text = str(pair[1])
		b.pressed.connect(func() -> void:
			_bag_mode = mk
			GlobalData.reset_tactical_formation_selection()
			if SoundManager != null:
				SoundManager.play_sfx("ui_click")
			_refresh_bag_overlay()
		)
		_bag_tabs_hbox.add_child(b)
		_bag_tab_buttons[mk] = b
	parent_vbox.add_child(_bag_tabs_hbox)
	parent_vbox.move_child(_bag_tabs_hbox, bag_hero_hbox.get_index())


func _close_bag_overlay() -> void:
	var header_panel: PanelContainer = get_node_or_null("MapRoot/HeaderPanel") as PanelContainer
	if header_panel != null:
		header_panel.add_theme_stylebox_override("panel", AssetManager.make_panel_style(Color(0.08, 0.10, 0.16, 0.96), AssetManager.COL_BORDER_GOLD, 8, 2, 0))
	_build_dungeon_relic_bar()
	AssetManager.style_cta_button(minimap_toggle_button, "slate", 6)
	AssetManager.style_cta_button(field_camp_button, "emerald", 6)
	AssetManager.style_cta_button(dungeon_bag_button, "emerald", 6)
	AssetManager.style_cta_button(calendar_button, "azure", 6)
	AssetManager.style_cta_button(center_camera_button, "azure", 6)
	AssetManager.style_cta_button(return_button, "gold", 6)

	bag_overlay.visible = false
	_refresh_all_ui()


func _refresh_bag_overlay() -> void:
	_ensure_bag_mode_tabs()
	for mk in _bag_tab_buttons:
		AssetManager.style_cta_button(_bag_tab_buttons[mk], "gold" if mk == _bag_mode else "slate", 6)

	GlobalData.clear_children(bag_hero_hbox)
	GlobalData.clear_children(bag_items_vbox)

	var party: Array[Dictionary] = GlobalData.get_active_party_heroes()
	if _bag_target_hero_uid < 0 or GlobalData.get_hero_by_uid(_bag_target_hero_uid).is_empty():
		if not party.is_empty():
			_bag_target_hero_uid = int(party[0].get("uid", -1))

	bag_hero_hbox.visible = (_bag_mode != "FORMATION")
	for h in party:
		var uid: int = int(h.get("uid", -1))
		var max_hp: int = maxi(1, roundi(GlobalData.get_effective_stat(h, "max_hp")))
		var max_mp: int = maxi(0, roundi(GlobalData.get_effective_stat(h, "max_mana")))
		var h_mp: int = int(h.get("mana", max_mp))
		var b := Button.new()
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size = Vector2(0, 44)
		b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		b.add_theme_font_size_override("font_size", 12)
		var sel: bool = (uid == _bag_target_hero_uid)
		var h_hp: int = int(h.get("hp", 0))
		var status_tag: String = " [중상]" if GlobalData.is_hero_critically_injured(h) else (" [전투불능]" if h_hp <= 0 else "")
		b.text = "%s%s%s\nHP %d/%d | MP %d/%d | 피로 %d%%" % ["▶ " if sel else "", str(h.get("name", "영웅")), status_tag, h_hp, max_hp, h_mp, max_mp, int(h.get("fatigue", 0))]
		b.modulate = Color(0.55, 0.92, 1.0) if sel else (Color(1.0, 0.45, 0.45) if h_hp <= 0 else Color.WHITE)
		b.pressed.connect(_on_bag_hero_selected.bind(uid))
		bag_hero_hbox.add_child(b)

	if _bag_mode == "FORMATION":
		GlobalData.populate_tactical_formation_grid(bag_items_vbox, _refresh_bag_overlay, bag_status_label)
		return
	if _bag_mode == "EQUIP":
		GlobalData.populate_tactical_equipment_panel(bag_items_vbox, _bag_target_hero_uid, _refresh_bag_overlay, bag_status_label)
		return

	var owned_items: Array[Dictionary] = GlobalData.get_owned_items(false, true)
	if owned_items.is_empty():
		var empty_lbl := Label.new()
		empty_lbl.add_theme_font_size_override("font_size", 14)
		empty_lbl.text = "탐험 중 사용 가능한 포션·아이템이 없습니다. (보물 상자 또는 던전 보상으로 획득)"
		bag_items_vbox.add_child(empty_lbl)
		return

	for it in owned_items:
		var iid: String = str(it.get("id", ""))
		var r: String = DataManager.normalize_rarity(it.get("rarity", "N"))
		var r_col: Color = DataManager.get_rarity_color(r)
		var cnt: int = int(it.get("count", 0))

		var card := PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.mouse_filter = Control.MOUSE_FILTER_STOP
		card.tooltip_text = "우클릭 · 더블클릭 · 길게 누르기 또는 [ⓘ] 클릭으로 상세 효과 확인"
		card.add_theme_stylebox_override(
			"panel",
			AssetManager.make_panel_style(Color(0.09, 0.11, 0.17, 0.94), Color(r_col.r, r_col.g, r_col.b, 0.55), 6, 1, 0)
		)
		var margin := MarginContainer.new()
		margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
		margin.add_theme_constant_override("margin_left", 10)
		margin.add_theme_constant_override("margin_top", 7)
		margin.add_theme_constant_override("margin_right", 10)
		margin.add_theme_constant_override("margin_bottom", 7)
		card.add_child(margin)

		var row := HBoxContainer.new()
		row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_theme_constant_override("separation", 8)
		margin.add_child(row)

		var lbl := Label.new()
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lbl.add_theme_font_size_override("font_size", 13)
		lbl.modulate = r_col.lightened(0.18)
		lbl.text = "[%s] %s  (보유 %d개)" % [r, str(it.get("name", iid)), cnt]
		row.add_child(lbl)

		var inspect_cb: Callable = func() -> void:
			GlobalData.show_item_detail_popup(it, cnt)
		GlobalData.bind_inspect_interaction(card, inspect_cb)
		row.add_child(GlobalData.create_inspect_icon_button(inspect_cb))

		var use_btn := Button.new()
		use_btn.custom_minimum_size = Vector2(118, 38)
		use_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		use_btn.text = "사용"
		AssetManager.style_cta_button(use_btn, "emerald", 6)
		use_btn.pressed.connect(_on_dungeon_use_item_pressed.bind(iid))
		row.add_child(use_btn)
		bag_items_vbox.add_child(card)


func _on_bag_hero_selected(uid: int) -> void:
	_bag_target_hero_uid = uid
	_refresh_bag_overlay()


func _on_calendar_button_pressed() -> void:
	if _calendar_modal != null and not _awaiting_modal:
		_calendar_modal.open_calendar()


func _on_open_bag_after_clear() -> void:
	_close_modal()
	if _consume_pending_post_relic_conquest(_open_bag_overlay):
		return
	_open_bag_overlay()


func _on_dungeon_use_item_pressed(item_id: String) -> void:
	var it: Dictionary = DataManager.get_item(item_id)
	if it.is_empty():
		return
	var itype: String = str(it.get("item_type", "HEAL_HP"))
	var pwr: float = float(it.get("power", 30.0))

	if itype == "REVIVE_ALLY":
		var hero: Dictionary = GlobalData.get_hero_by_uid(_bag_target_hero_uid)
		if hero.is_empty():
			return
		if int(hero.get("hp", 0)) > 0:
			bag_status_label.text = "%s은(는) 전투 불능(HP 0) 상태가 아닙니다." % str(hero.get("name", ""))
			bag_status_label.modulate = Color(1.0, 0.78, 0.35)
			return
		if not GlobalData.consume_item(item_id, 1):
			return
		var rev_hp: int = GlobalData.revive_hero(_bag_target_hero_uid, pwr, true)
		bag_status_label.text = "[%s] 사용! %s이(가) HP %d로 소생하며 중상이 해제되었습니다!" % [str(it.get("name", "")), str(hero.get("name", "")), rev_hp]
	elif itype == "HEAL_HP":
		var hero: Dictionary = GlobalData.get_hero_by_uid(_bag_target_hero_uid)
		if hero.is_empty():
			return
		if int(hero.get("hp", 0)) <= 0:
			bag_status_label.text = "%s은(는) 전투 불능(HP 0) 상태입니다. [구호의 성수]로 먼저 소생시키세요." % str(hero.get("name", ""))
			bag_status_label.modulate = Color(1.0, 0.55, 0.40)
			return
		var max_hp: int = roundi(GlobalData.get_effective_stat(hero, "max_hp"))
		if int(hero.get("hp", 0)) >= max_hp:
			bag_status_label.text = "%s은(는) 이미 최대 체력입니다." % str(hero.get("name", ""))
			bag_status_label.modulate = Color(1.0, 0.78, 0.35)
			return
		if not GlobalData.consume_item(item_id, 1):
			return
		var gained: int = GlobalData.heal_hero(_bag_target_hero_uid, int(round(pwr)))
		bag_status_label.text = "[%s] 사용! %s 체력 +%d 회복." % [str(it.get("name", "")), str(hero.get("name", "")), gained]
	elif itype == "HEAL_ALL_HP":
		if not GlobalData.consume_item(item_id, 1):
			return
		for h in GlobalData.get_active_party_heroes():
			var uid: int = int(h.get("uid", -1))
			if int(h.get("hp", 0)) > 0:
				GlobalData.heal_hero(uid, int(round(pwr)))
		bag_status_label.text = "[%s] 사용! 파티 전원 체력 +%d 회복." % [str(it.get("name", "")), int(round(pwr))]
	elif itype == "RESTORE_MANA":
		var hero: Dictionary = GlobalData.get_hero_by_uid(_bag_target_hero_uid)
		if hero.is_empty():
			return
		var max_mp: int = maxi(0, roundi(GlobalData.get_effective_stat(hero, "max_mana")))
		if int(hero.get("mana", 0)) >= max_mp:
			bag_status_label.text = "%s은(는) 이미 최대 마나입니다." % str(hero.get("name", ""))
			bag_status_label.modulate = Color(1.0, 0.78, 0.35)
			return
		if not GlobalData.consume_item(item_id, 1):
			return
		var mp_gained: int = GlobalData.restore_hero_mana(_bag_target_hero_uid, int(round(pwr)))
		bag_status_label.text = "[%s] 사용! %s 마나 +%d 회복." % [str(it.get("name", "")), str(hero.get("name", "")), mp_gained]
	elif itype == "RESTORE_ALL_MANA":
		if not GlobalData.consume_item(item_id, 1):
			return
		for h in GlobalData.get_active_party_heroes():
			var uid: int = int(h.get("uid", -1))
			if int(h.get("hp", 0)) > 0:
				GlobalData.restore_hero_mana(uid, int(round(pwr)))
		bag_status_label.text = "[%s] 사용! 파티 전원 마나 +%d 회복." % [str(it.get("name", "")), int(round(pwr))]
	elif itype == "RESTORE_HP_MANA":
		var hero: Dictionary = GlobalData.get_hero_by_uid(_bag_target_hero_uid)
		if hero.is_empty():
			return
		if int(hero.get("hp", 0)) <= 0:
			bag_status_label.text = "%s은(는) 전투 불능(HP 0) 상태입니다." % str(hero.get("name", ""))
			bag_status_label.modulate = Color(1.0, 0.55, 0.40)
			return
		if not GlobalData.consume_item(item_id, 1):
			return
		var h_g: int = GlobalData.heal_hero(_bag_target_hero_uid, int(round(pwr)))
		var m_g: int = GlobalData.restore_hero_mana(_bag_target_hero_uid, int(round(pwr * 0.7)))
		bag_status_label.text = "[%s] 사용! %s 체력 +%d · 마나 +%d 회복." % [str(it.get("name", "")), str(hero.get("name", "")), h_g, m_g]
	elif itype == "RECOVER_FATIGUE":
		if not GlobalData.consume_item(item_id, 1):
			return
		var fres: Dictionary = GlobalData.apply_fatigue_potion_to_party(int(round(pwr)))
		var max_st: int = int(fres.get("max_streak", 1))
		var warn_s: String = ""
		if max_st == 2:
			warn_s = " ⚠ 연속 사용(2회): 회복 효율 75%로 감소!"
		elif max_st >= 3:
			var t_arr: PackedStringArray = fres.get("trauma_names", PackedStringArray())
			var t_s: String = (" · 후유증 발생: " + ", ".join(t_arr)) if not t_arr.is_empty() else ""
			warn_s = " ⚠ 과용 반동(%d회 연속): 효율 50%% · HP -10%% 반동%s!" % [max_st, t_s]
		bag_status_label.text = "[%s] 사용! 파티 피로도 평균 -%d 감소.%s" % [str(it.get("name", "")), int(fres.get("avg_reduced", 0)), warn_s]
	elif itype == "PLACE_SAFE_ZONE":
		if _mode != ExploreMode.FIELD_GRID:
			bag_status_label.text = "외곽 미궁 필드에서만 휴대용 결계석을 설치할 수 있습니다."
			bag_status_label.modulate = Color(1.0, 0.72, 0.35)
			return
		var cur_tile: Dictionary = _field_tiles.get(_player_pos, {})
		var cur_type: int = int(cur_tile.get("type", FieldTileType.WALL))
		var can_place: bool = (
			not cur_tile.is_empty()
			and cur_type != FieldTileType.START
			and cur_type != FieldTileType.SAFE_ZONE
			and cur_type != FieldTileType.EXIT
			and cur_type != FieldTileType.MINI_DUNGEON_PORTAL
			and cur_type != FieldTileType.WALL
			and (cur_type == FieldTileType.EMPTY or bool(cur_tile.get("cleared", false)))
		)
		if not can_place:
			bag_status_label.text = "현재 위치에는 결계석을 설치할 수 없습니다. (빈 통로 또는 정리 완료 구역에서만 설치 가능)"
			bag_status_label.modulate = Color(1.0, 0.72, 0.35)
			return
		if not GlobalData.consume_item(item_id, 1):
			return
		cur_tile["type"] = FieldTileType.SAFE_ZONE
		cur_tile["cleared"] = true
		cur_tile["identity_known"] = true
		cur_tile["ambush_armed"] = false
		cur_tile["safe_rest_used"] = false
		_save_field_state_to_global()
		_refresh_field_grid_ui()
		_refresh_header_labels()
		var sz_cnt: int = _get_all_safe_zone_positions().size()
		bag_status_label.text = "✦ [%s] 설치 완료! 영구 안전지대(결계)가 생성되었습니다. (연결 안전지대 %d곳)" % [str(it.get("name", "휴대용 결계석")), sz_cnt]
		_set_status("✦ 현재 위치에 영구 안전지대(결계)를 설치했습니다! 타일 클릭으로 소규모 정비·텔레포트를 이용하세요.")
	bag_status_label.modulate = Color(0.55, 0.95, 0.65)
	_refresh_party_hud()
	_refresh_bag_overlay()


# ==========================================
# 소형 미니맵 오버레이 (우측 하단 토글 · 클릭 패닝 · 줌 배율 표시)
# ==========================================
func _build_minimap_overlay() -> void:
	if _minimap_panel != null or map_canvas == null:
		return
	_minimap_panel = PanelContainer.new()
	_minimap_panel.name = "MinimapPanel"
	_minimap_panel.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_minimap_panel.anchor_left = 1.0
	_minimap_panel.anchor_top = 1.0
	_minimap_panel.anchor_right = 1.0
	_minimap_panel.anchor_bottom = 1.0
	_minimap_panel.offset_left = -242.0
	_minimap_panel.offset_top = -188.0
	_minimap_panel.offset_right = -12.0
	_minimap_panel.offset_bottom = -12.0
	_minimap_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	_minimap_panel.add_theme_stylebox_override(
		"panel",
		AssetManager.make_panel_style(Color(0.06, 0.08, 0.13, 0.92), AssetManager.COL_BORDER_GOLD, 8, 1, 0)
	)

	var mm_margin := MarginContainer.new()
	mm_margin.add_theme_constant_override("margin_left", 7)
	mm_margin.add_theme_constant_override("margin_top", 6)
	mm_margin.add_theme_constant_override("margin_right", 7)
	mm_margin.add_theme_constant_override("margin_bottom", 6)
	_minimap_panel.add_child(mm_margin)

	var mm_vbox := VBoxContainer.new()
	mm_vbox.add_theme_constant_override("separation", 4)
	mm_margin.add_child(mm_vbox)

	var mm_top := HBoxContainer.new()
	mm_top.add_theme_constant_override("separation", 4)
	mm_vbox.add_child(mm_top)

	var mm_title := Label.new()
	mm_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mm_title.add_theme_font_size_override("font_size", 11)
	mm_title.text = "미니맵 (클릭 이동)"
	mm_title.modulate = Color(0.95, 0.88, 0.55)
	mm_top.add_child(mm_title)

	var zoom_out_btn := Button.new()
	zoom_out_btn.custom_minimum_size = Vector2(22, 20)
	zoom_out_btn.add_theme_font_size_override("font_size", 11)
	zoom_out_btn.text = "-"
	zoom_out_btn.tooltip_text = "지도 축소 (마우스 휠 아래)"
	zoom_out_btn.pressed.connect(func() -> void: _set_map_zoom(_map_zoom - MAP_ZOOM_STEP))
	mm_top.add_child(zoom_out_btn)

	_minimap_zoom_label = Label.new()
	_minimap_zoom_label.custom_minimum_size = Vector2(36, 0)
	_minimap_zoom_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_minimap_zoom_label.add_theme_font_size_override("font_size", 10)
	_minimap_zoom_label.text = "100%"
	mm_top.add_child(_minimap_zoom_label)

	var zoom_in_btn := Button.new()
	zoom_in_btn.custom_minimum_size = Vector2(22, 20)
	zoom_in_btn.add_theme_font_size_override("font_size", 11)
	zoom_in_btn.text = "+"
	zoom_in_btn.tooltip_text = "지도 확대 (마우스 휠 위)"
	zoom_in_btn.pressed.connect(func() -> void: _set_map_zoom(_map_zoom + MAP_ZOOM_STEP))
	mm_top.add_child(zoom_in_btn)

	_minimap_canvas = FieldMinimapCanvas.new(self)
	_minimap_canvas.custom_minimum_size = Vector2(214, 122)
	_minimap_canvas.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_minimap_canvas.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_minimap_canvas.tooltip_text = "클릭/드래그하여 카메라 이동 · 마우스 휠로 확대/축소"
	mm_vbox.add_child(_minimap_canvas)

	var legend := Label.new()
	legend.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	legend.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	legend.add_theme_font_size_override("font_size", 9)
	legend.modulate = Color(0.78, 0.84, 0.94)
	legend.text = "●나  ■안전지대  ■전초기지  ■보스/출구"
	mm_vbox.add_child(legend)

	map_canvas.add_child(_minimap_panel)
	_minimap_panel.visible = (_mode == ExploreMode.FIELD_GRID and _minimap_visible)


func _toggle_minimap_visible() -> void:
	_minimap_visible = not _minimap_visible
	if _minimap_panel != null:
		_minimap_panel.visible = (_mode == ExploreMode.FIELD_GRID and _minimap_visible)
	if minimap_toggle_button != null:
		minimap_toggle_button.text = "미니맵(Tab)" if _minimap_visible else "미니맵 닫힘"
	_queue_minimap_redraw()


func _queue_minimap_redraw() -> void:
	if _minimap_canvas != null and _minimap_panel != null and _minimap_panel.visible:
		_minimap_canvas.queue_redraw()


func _on_minimap_pan_from_local(canvas: Control, local_pos: Vector2) -> void:
	var gw: int = maxi(1, _grid_width)
	var gh: int = maxi(1, _grid_height)
	var cell: float = minf(canvas.size.x / float(gw), canvas.size.y / float(gh))
	var ox: float = (canvas.size.x - cell * float(gw)) * 0.5
	var oy: float = (canvas.size.y - cell * float(gh)) * 0.5
	var gx: float = clampf((local_pos.x - ox) / maxf(1.0, cell), 0.0, float(gw))
	var gy: float = clampf((local_pos.y - oy) / maxf(1.0, cell), 0.0, float(gh))
	_pan_camera_to_grid_coord(gx, gy)


func _draw_minimap_on(canvas: Control) -> void:
	canvas.draw_rect(Rect2(Vector2.ZERO, canvas.size), Color(0.04, 0.05, 0.08, 0.96), true)
	if _field_tiles.is_empty():
		return
	var gw: int = maxi(1, _grid_width)
	var gh: int = maxi(1, _grid_height)
	var cell: float = minf(canvas.size.x / float(gw), canvas.size.y / float(gh))
	var ox: float = (canvas.size.x - cell * float(gw)) * 0.5
	var oy: float = (canvas.size.y - cell * float(gh)) * 0.5

	for pos in _field_tiles:
		var t: Dictionary = _field_tiles[pos]
		var rect := Rect2(ox + float(pos.x) * cell, oy + float(pos.y) * cell, maxf(1.0, cell - 1.0), maxf(1.0, cell - 1.0))
		var is_rev: bool = bool(t.get("revealed", false))
		if not is_rev and not _debug_reveal_all:
			canvas.draw_rect(rect, Color(0.08, 0.09, 0.13, 0.72), true)
			continue

		var tt: int = int(t.get("type", FieldTileType.EMPTY))
		var cleared: bool = bool(t.get("cleared", false))
		var known: bool = bool(t.get("identity_known", true)) or _debug_reveal_all or cleared
		var col: Color = Color(0.28, 0.35, 0.36, 0.90)
		if tt == FieldTileType.WALL:
			col = Color(0.18, 0.21, 0.27, 0.92)
		elif tt == FieldTileType.START or tt == FieldTileType.SAFE_ZONE:
			col = Color(0.24, 0.82, 1.0, 1.0)
		elif tt == FieldTileType.EXIT:
			col = Color(0.26, 0.92, 0.58, 1.0) if bool(t.get("boss_defeated", false)) else Color(0.96, 0.24, 0.30, 1.0)
		elif tt == FieldTileType.BOSS:
			col = Color(0.32, 0.44, 0.38, 0.90) if cleared else Color(0.96, 0.24, 0.30, 1.0)
		elif not known:
			col = Color(0.62, 0.50, 0.88, 0.94)
		elif tt == FieldTileType.LARGE_CAMP and not cleared:
			col = Color(1.0, 0.24, 0.14, 1.0)
		elif tt == FieldTileType.OUTPOST and not cleared:
			col = Color(0.96, 0.48, 0.22, 1.0)
		elif tt == FieldTileType.MINI_DUNGEON_PORTAL and not cleared:
			col = Color(0.76, 0.42, 1.0, 1.0)
		elif tt != FieldTileType.EMPTY and not cleared:
			col = Color(0.96, 0.84, 0.34, 0.96)
		canvas.draw_rect(rect, col, true)

	# 현재 카메라 뷰포트 영역 사각형 표시
	var zoom_v: float = maxf(0.1, _map_zoom)
	if field_pan_container != null and field_grid != null and field_grid.size.x > 10.0 and field_grid.size.y > 10.0:
		var g_w_px: float = field_grid.size.x * zoom_v
		var g_h_px: float = field_grid.size.y * zoom_v
		var vx0: float = clampf(-field_grid.position.x / g_w_px, 0.0, 1.0)
		var vy0: float = clampf(-field_grid.position.y / g_h_px, 0.0, 1.0)
		var vx1: float = clampf((field_pan_container.size.x - field_grid.position.x) / g_w_px, 0.0, 1.0)
		var vy1: float = clampf((field_pan_container.size.y - field_grid.position.y) / g_h_px, 0.0, 1.0)
		var map_w_px: float = cell * float(gw)
		var map_h_px: float = cell * float(gh)
		var cam_rect := Rect2(
			ox + vx0 * map_w_px,
			oy + vy0 * map_h_px,
			maxf(4.0, (vx1 - vx0) * map_w_px),
			maxf(4.0, (vy1 - vy0) * map_h_px)
		)
		canvas.draw_rect(cam_rect, Color(1.0, 1.0, 1.0, 0.42), false, 1.0)

	# 현재 파티 위치 강조 마커
	var p_center := Vector2(ox + (float(_player_pos.x) + 0.5) * cell, oy + (float(_player_pos.y) + 0.5) * cell)
	canvas.draw_circle(p_center, maxf(3.0, cell * 0.42), Color(1.0, 0.96, 0.42, 1.0))
	canvas.draw_circle(p_center, maxf(2.0, cell * 0.26), Color(1.0, 1.0, 1.0, 1.0))


# ==========================================
# 전역 구획 지도 (Sector Overmap) · 구획 진입/점령 · 대형야영지 연속전투 빌더
# ==========================================
func _on_map_canvas_resized() -> void:
	_layout_rogue_elements()
	_layout_overmap_elements()


func _open_sector_overmap() -> void:
	GlobalData.ensure_world_sector_state(false)
	_mode = ExploreMode.SECTOR_OVERMAP
	_set_status("전역 구획 지도: 개방된 구획을 클릭해 탐사하세요. (우클릭: 구획 목표·영구 점령 보상·드랍 상세)")
	_refresh_all_ui()
	call_deferred("_layout_overmap_elements")


func _enter_world_sector(sector_id: String, silent: bool = false) -> bool:
	GlobalData.ensure_world_sector_state(false)
	var sid: String = sector_id.strip_edges()
	var tpl: Dictionary = DataManager.get_world_sector(sid, GlobalData.game_mode)
	var rt: Dictionary = GlobalData.get_world_sector_runtime(sid)
	if tpl.is_empty() or rt.is_empty():
		return false
	if str(rt.get("status", "HIDDEN")) != "UNLOCKED":
		if not silent:
			_set_status("잠긴 구획입니다! 인접한 선행 구획의 핵심 목표를 돌파해 점령하면 개방됩니다.")
		return false

	_active_sector_id = sid
	_active_sector_tpl = tpl.duplicate(true)
	GlobalData.selected_sector_id = sid
	GlobalData.world_sector_state["active_sector_id"] = sid

	# 구획에 대응하는 기본 던전 메타 및 미니던전 풀 구성
	var base_dun_id: String = str(tpl.get("base_dungeon_id", "dun_outer_wasteland"))
	var base_dun: Dictionary = DataManager.get_dungeon(base_dun_id)
	if base_dun.is_empty():
		base_dun = {
			"id": base_dun_id,
			"name": str(tpl.get("name", "외곽 구획")),
			"grid_width": int(tpl.get("grid_width", 17)),
			"grid_height": int(tpl.get("grid_height", 11)),
			"difficulty_bonus": float(tpl.get("difficulty_bonus", 0.0)),
			"drop_equipment_ids": ["eq_iron_sword", "eq_leather_armor", "eq_swift_charm", "eq_hunter_bow"],
		}
	else:
		base_dun = base_dun.duplicate(true)
	base_dun["name"] = str(tpl.get("name", base_dun.get("name", "외곽 구획")))
	base_dun["difficulty_bonus"] = float(tpl.get("difficulty_bonus", base_dun.get("difficulty_bonus", 0.0)))
	var sec_drops: Array = tpl.get("drop_equipment_ids", [])
	if not sec_drops.is_empty():
		base_dun["drop_equipment_ids"] = sec_drops.duplicate()
	_active_field_dungeon = base_dun

	var sec_minis: Array = tpl.get("mini_dungeon_ids", [])
	var chosen_mini: Dictionary = {}
	if not sec_minis.is_empty():
		chosen_mini = DataManager.get_dungeon(str(sec_minis[0]))
	if chosen_mini.is_empty():
		var m_pool: Array[Dictionary] = _pick_matching_dungeons("MINI_ROGUE")
		if not m_pool.is_empty():
			chosen_mini = m_pool[0]
	_active_mini_dungeon = chosen_mini.duplicate(true) if not chosen_mini.is_empty() else {"id": "dun_crimson_crypt", "name": "심연의 비보 유적", "depth": 5, "drop_equipment_ids": ["eq_hunter_bow", "eq_steel_bulwark"]}

	# 구획 주 속성을 디펜스 예상 속성으로 동기화
	var dom_el: Array[String] = []
	for de in tpl.get("dominant_elements", []):
		dom_el.append(str(de))
	if not dom_el.is_empty():
		GlobalData.set_upcoming_defense_elements(dom_el)

	_mode = ExploreMode.FIELD_GRID
	_sync_active_dungeon_difficulty_bonus()

	var saved_gs: Dictionary = rt.get("grid_state", {}) if typeof(rt.get("grid_state", {})) == TYPE_DICTIONARY else {}
	var restored: bool = (not saved_gs.is_empty()) and _restore_field_state_from_dict(saved_gs)
	if not restored:
		_run_atk_bonus = 0
		_run_hp_bonus = 0
		_run_spd_bonus = 0
		GlobalData.dungeon_run_spd_bonus = 0
		GlobalData.dungeon_threat_enemy_mult = 1.0
		_threat_level = 0
		_ambush_cooldown_steps = 0
		_prev_field_pos = Vector2i(-1, -1)
		_prev_rogue_node_id = -1
		_build_field_grid()
		_save_field_state_to_global()
		if not silent:
			_set_status("[%s] 첫 진입 완료! 시야와 격파 기록은 귀환 후에도 영구 보존됩니다." % str(tpl.get("name", sid)))
	else:
		_save_field_state_to_global()
		if not silent:
			_set_status("[%s] 기존 탐사 상태 복원 완료! (탐사율 %d%% · 드래그/WASD로 이동)" % [
				str(tpl.get("name", sid)),
				roundi(float(rt.get("explored_ratio", 0.0)) * 100.0),
			])

	if not silent:
		_refresh_all_ui()
		call_deferred("_center_camera_on_player")
	return true


func _build_overmap_views() -> void:
	if overmap_lines_layer == null or overmap_nodes_layer == null:
		return
	GlobalData.clear_children(overmap_lines_layer)
	GlobalData.clear_children(overmap_nodes_layer)
	_overmap_node_views.clear()

	GlobalData.ensure_world_sector_state(false)
	var mode_key: String = GlobalData.game_mode
	var hub: Dictionary = DataManager.get_world_hub_for_mode(mode_key)
	var sectors: Array[Dictionary] = DataManager.get_world_sectors_for_mode(mode_key)
	var sectors_rt: Dictionary = GlobalData.world_sector_state.get("sectors", {})

	# 1) 연결선 (Hub -> 시작 구획, 구획 -> 연결 구획)
	var drawn_edges: Dictionary = {}
	var hub_id: String = str(hub.get("id", "citadel_hub"))
	for cid in hub.get("connected_sector_ids", []):
		var cid_s: String = str(cid)
		var crt: Dictionary = sectors_rt.get(cid_s, {})
		if str(crt.get("status", "HIDDEN")) == "HIDDEN":
			continue
		var line := Line2D.new()
		line.width = 4.0
		line.default_color = Color(0.45, 0.88, 0.62, 0.90) if bool(crt.get("conquered", false)) else Color(0.95, 0.80, 0.34, 0.85)
		overmap_lines_layer.add_child(line)
		drawn_edges[hub_id + "->" + cid_s] = {"line": line, "from": hub_id, "to": cid_s}

	for stpl in sectors:
		var sid: String = str(stpl.get("id", ""))
		var srt: Dictionary = sectors_rt.get(sid, {})
		var s_status: String = str(srt.get("status", "HIDDEN"))
		if s_status == "HIDDEN":
			continue
		for cid in stpl.get("connected_sector_ids", []):
			var cid_s: String = str(cid)
			var crt: Dictionary = sectors_rt.get(cid_s, {})
			var c_status: String = str(crt.get("status", "HIDDEN"))
			if c_status == "HIDDEN":
				continue
			var ek: String = sid + "->" + cid_s
			if drawn_edges.has(ek):
				continue
			var line := Line2D.new()
			if bool(srt.get("conquered", false)) and c_status == "UNLOCKED":
				line.width = 4.0
				line.default_color = Color(0.36, 0.88, 0.56, 0.92) if bool(crt.get("conquered", false)) else Color(0.96, 0.82, 0.34, 0.92)
			else:
				line.width = 2.5
				line.default_color = Color(0.42, 0.48, 0.60, 0.58)
			overmap_lines_layer.add_child(line)
			drawn_edges[ek] = {"line": line, "from": sid, "to": cid_s}

	# 2) 본진(성벽) 허브 노드
	var hub_card := PanelContainer.new()
	hub_card.name = "HubNode"
	hub_card.add_theme_stylebox_override("panel", AssetManager.make_panel_style(Color(0.12, 0.24, 0.38, 0.96), Color(0.46, 0.86, 1.0, 1.0), 10, 2, 6))
	var hub_vb := VBoxContainer.new()
	hub_vb.alignment = BoxContainer.ALIGNMENT_CENTER
	hub_vb.add_theme_constant_override("separation", 2)
	hub_card.add_child(hub_vb)
	var hub_lbl := Label.new()
	hub_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hub_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hub_lbl.add_theme_font_size_override("font_size", 11)
	hub_lbl.modulate = Color(0.84, 0.96, 1.0)
	var daily_inc: Dictionary = GlobalData.get_conquered_sectors_daily_income()
	var inc_txt: String = _format_compact_income(daily_inc)
	hub_lbl.text = "🏰 본진 성벽\n" + ("보급: " + inc_txt if not inc_txt.is_empty() else "원정 기점")
	hub_vb.add_child(hub_lbl)
	hub_card.tooltip_text = "아군 성벽 (본진)\n점령한 구획 일일 보급 합계: %s\n점령 지휘 코스트 보너스: +%d" % [
		inc_txt if not inc_txt.is_empty() else "없음",
		GlobalData.sector_command_cost_bonus,
	]
	overmap_nodes_layer.add_child(hub_card)
	_overmap_node_views[hub_id] = {"node": hub_card, "norm_pos": hub.get("map_pos", Vector2(0.07, 0.50)), "is_hub": true}

	# 3) 구획 노드 카드 생성 (UNLOCKED: 전체 정보 + 진입 / FOG_VISIBLE: 안개 윤곽·테마·위험도만)
	for stpl in sectors:
		var sid: String = str(stpl.get("id", ""))
		var srt: Dictionary = sectors_rt.get(sid, {})
		var status_s: String = str(srt.get("status", "HIDDEN"))
		if status_s == "HIDDEN":
			continue

		var is_unlocked: bool = (status_s == "UNLOCKED")
		var is_conquered: bool = bool(srt.get("conquered", false))
		var is_selected: bool = (sid == GlobalData.selected_sector_id) or (sid == _active_sector_id)
		var danger_t: int = int(stpl.get("danger_tier", 1))
		var dom_elems: Array = stpl.get("dominant_elements", [])
		var elem_icons: PackedStringArray = []
		for de in dom_elems:
			elem_icons.append(DataManager.get_element_icon(str(de)))
		var elem_s: String = "".join(elem_icons)

		var card := PanelContainer.new()
		card.name = "SectorNode_" + sid
		card.mouse_filter = Control.MOUSE_FILTER_STOP
		var bg_c: Color
		var bd_c: Color
		var bd_w: int = 2
		if not is_unlocked:
			bg_c = Color(0.08, 0.09, 0.13, 0.90)
			bd_c = Color(0.36, 0.40, 0.52, 0.72)
			bd_w = 1
		elif is_conquered:
			bg_c = Color(0.10, 0.24, 0.18, 0.96)
			bd_c = Color(0.38, 0.94, 0.62, 1.0)
			bd_w = 2
		elif is_selected:
			bg_c = Color(0.18, 0.22, 0.34, 0.98)
			bd_c = Color(1.0, 0.86, 0.34, 1.0)
			bd_w = 3
		else:
			bg_c = Color(0.12, 0.15, 0.24, 0.96)
			bd_c = Color(0.56, 0.74, 0.96, 0.92)
			bd_w = 2
		card.add_theme_stylebox_override("panel", AssetManager.make_panel_style(bg_c, bd_c, 8, bd_w, 5))

		var vb := VBoxContainer.new()
		vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		vb.size_flags_vertical = Control.SIZE_EXPAND_FILL
		vb.alignment = BoxContainer.ALIGNMENT_CENTER
		vb.add_theme_constant_override("separation", 2)
		card.add_child(vb)

		var l1 := Label.new()
		l1.mouse_filter = Control.MOUSE_FILTER_IGNORE
		l1.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		l1.clip_text = true
		l1.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		l1.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l1.add_theme_font_size_override("font_size", 11)

		var l2 := Label.new()
		l2.mouse_filter = Control.MOUSE_FILTER_IGNORE
		l2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		l2.clip_text = true
		l2.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		l2.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l2.add_theme_font_size_override("font_size", 10)

		var l3 := Label.new()
		l3.mouse_filter = Control.MOUSE_FILTER_IGNORE
		l3.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		l3.clip_text = true
		l3.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		l3.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l3.add_theme_font_size_override("font_size", 10)

		if not is_unlocked:
			l1.text = "🌫 ??? (안개 구획)"
			l1.modulate = Color(0.68, 0.72, 0.80)
			l2.text = "%s · 위험 ★%d" % [str(stpl.get("theme", "미개방")), danger_t]
			l2.modulate = Color(0.56, 0.62, 0.74)
			l3.text = "선행 구획 점령 시 개방"
			l3.modulate = Color(0.84, 0.62, 0.44)
			card.tooltip_text = "🌫 미개방 안개 구획\n• 테마: %s  |  위험도: ★%d\n• 개방 조건: 인접 선행 구획 점령 완료" % [str(stpl.get("theme", "")), danger_t]
		else:
			var prefix_i: String = "★ " if is_conquered else ("▶ " if is_selected else "⚔ ")
			l1.text = "%s%s" % [prefix_i, str(stpl.get("name", sid))]
			l1.modulate = Color(0.52, 0.98, 0.70) if is_conquered else (Color(1.0, 0.92, 0.50) if is_selected else Color(0.94, 0.96, 1.0))

			l2.text = "%s %s · ★%d" % [elem_s, str(stpl.get("theme", "")), danger_t]
			l2.modulate = Color(0.76, 0.86, 0.98)

			var exp_pct: int = roundi(float(srt.get("explored_ratio", 0.0)) * 100.0)
			var rem_camps: int = maxi(0, int(srt.get("total_large_camps", 0)) - int(srt.get("cleared_large_camps", 0)))
			var rem_minis: int = maxi(0, int(srt.get("total_mini_dungeons", 0)) - int(srt.get("cleared_mini_dungeons", 0)))
			var rem_boss: int = 1 if (bool(srt.get("has_sector_boss", false)) and not bool(srt.get("boss_defeated", false))) else 0
			var icons_parts: PackedStringArray = []
			if rem_camps > 0:
				icons_parts.append("⚔%d" % rem_camps)
			if rem_minis > 0:
				icons_parts.append("🌀%d" % rem_minis)
			if rem_boss > 0:
				icons_parts.append("🔥보스")
			if is_conquered:
				var assigned_pi: int = int(srt.get("assigned_party_index", -1))
				if assigned_pi >= 0:
					l3.text = "★점령 · 🛡%d군 파견(×1.5)" % (assigned_pi + 1)
					l3.modulate = Color(0.55, 0.96, 1.0)
				else:
					l3.text = "탐사 %d%% · ★점령완료" % exp_pct
					l3.modulate = Color(0.46, 0.95, 0.65)
			else:
				var obj_s: String = " ".join(icons_parts) if not icons_parts.is_empty() else "목표 정리중"
				l3.text = "탐사 %d%% | %s" % [exp_pct, obj_s]
				l3.modulate = Color(1.0, 0.80, 0.44)
			card.tooltip_text = "%s [%s · 위험 ★%d]\n• 탐사율: %d%% | 잔여 대형야영지 %d · 미니던전 %d · 보스 %d\n• 좌클릭: 구획 진입 / 우클릭: 구획 상세·보상 보기" % [
				str(stpl.get("name", sid)), str(stpl.get("theme", "")), danger_t,
				exp_pct, rem_camps, rem_minis, rem_boss,
			]

		vb.add_child(l1)
		vb.add_child(l2)
		vb.add_child(l3)
		overmap_nodes_layer.add_child(card)

		var sid_cap: String = sid
		var inspect_cb: Callable = func() -> void: _show_sector_detail_popup(sid_cap)
		var click_cb: Callable = func() -> void: _on_overmap_sector_pressed(sid_cap)
		GlobalData.bind_inspect_interaction(card, inspect_cb, click_cb)
		_overmap_node_views[sid] = {"node": card, "norm_pos": stpl.get("map_pos", Vector2(0.5, 0.5)), "is_hub": false}

	_overmap_node_views["_edges"] = drawn_edges
	_layout_overmap_elements()


func _layout_overmap_elements() -> void:
	if _mode != ExploreMode.SECTOR_OVERMAP or sector_overmap_layer == null or not sector_overmap_layer.visible:
		return
	var area: Vector2 = sector_overmap_layer.size
	if area.x < 100.0 or area.y < 100.0:
		return

	var card_w: float = clampf(area.x * 0.132, 134.0, 176.0)
	var card_h: float = clampf(area.y * 0.18, 66.0, 92.0)
	var hub_w: float = clampf(area.x * 0.095, 96.0, 126.0)
	var hub_h: float = clampf(area.y * 0.22, 74.0, 102.0)
	var pad_x: float = card_w * 0.5 + 12.0
	var pad_y: float = card_h * 0.5 + 10.0

	var centers: Dictionary = {}
	for k in _overmap_node_views:
		if str(k) == "_edges":
			continue
		var v: Dictionary = _overmap_node_views[k]
		var ctrl: Control = v.get("node", null)
		if ctrl == null or not is_instance_valid(ctrl):
			continue
		var is_hub: bool = bool(v.get("is_hub", false))
		var np: Vector2 = v.get("norm_pos", Vector2(0.5, 0.5))
		var sz: Vector2 = Vector2(hub_w, hub_h) if is_hub else Vector2(card_w, card_h)
		ctrl.size = sz
		var cx: float = clampf(area.x * np.x, (hub_w * 0.5 + 8.0) if is_hub else pad_x, area.x - ((hub_w * 0.5 + 8.0) if is_hub else pad_x))
		var cy: float = clampf(area.y * np.y, pad_y, area.y - pad_y)
		ctrl.position = Vector2(cx, cy) - sz * 0.5
		centers[str(k)] = Vector2(cx, cy)

	var edges_dict: Dictionary = _overmap_node_views.get("_edges", {})
	for ek in edges_dict:
		var ed: Dictionary = edges_dict[ek]
		var ln: Line2D = ed.get("line", null)
		if ln == null or not is_instance_valid(ln):
			continue
		var from_k: String = str(ed.get("from", ""))
		var to_k: String = str(ed.get("to", ""))
		if centers.has(from_k) and centers.has(to_k):
			ln.points = PackedVector2Array([centers[from_k], centers[to_k]])


func _on_overmap_sector_pressed(sector_id: String) -> void:
	if _awaiting_modal or bag_overlay.visible:
		return
	var rt: Dictionary = GlobalData.get_world_sector_runtime(sector_id)
	if str(rt.get("status", "HIDDEN")) != "UNLOCKED":
		var tpl: Dictionary = DataManager.get_world_sector(sector_id, GlobalData.game_mode)
		var req_names: PackedStringArray = []
		for rid in tpl.get("unlock_requires_any", []):
			var rtpl: Dictionary = DataManager.get_world_sector(str(rid), GlobalData.game_mode)
			req_names.append(str(rtpl.get("name", rid)))
		_set_status("🌫 안개에 가려진 구획입니다. [%s] 중 1곳 이상을 점령하면 개방됩니다." % ", ".join(req_names))
		return
	if bool(rt.get("conquered", false)):
		_open_conquered_sector_action_modal(sector_id)
		return
	_enter_world_sector(sector_id, false)


func _open_conquered_sector_action_modal(sector_id: String) -> void:
	var tpl: Dictionary = DataManager.get_world_sector(sector_id, GlobalData.game_mode)
	var rt: Dictionary = GlobalData.get_world_sector_runtime(sector_id)
	var sec_name: String = str(tpl.get("name", sector_id))
	var assigned_p: int = int(rt.get("assigned_party_index", -1))
	var inc_s: String = _format_compact_income((tpl.get("conquest_rewards", {}) as Dictionary).get("daily_income", {}))
	var status_line: String = (
		"현재 주둔 부대: 🛡 %d군 (일일 보급 ×1.5 · 순찰 EXP 획득 중)" % (assigned_p + 1)
		if assigned_p >= 0
		else "현재 주둔 부대: 없음 (예비 파티 파견 시 일일 보급 ×1.5 + 일일 순찰 EXP + 방어전 정찰 약화)"
	)
	var body: String = (
		"★ 이미 점령을 완료한 구획 [%s]입니다.\n\n"
		+ "• 기본 일일 보급: %s\n"
		+ "• %s\n\n"
		+ "잔당 파밍을 위해 세부 구획에 재진입하거나, 예비 파티(2·3군)를 주둔 파견할 수 있습니다."
	) % [sec_name, inc_s if not inc_s.is_empty() else "없음", status_line]

	var choices: Array[Dictionary] = [
		{"label": "⚔ 세부 구획 재진입 (잔당 소탕 · 파밍)", "action": func() -> void: _close_modal(); _enter_world_sector(sector_id, false)},
	]
	if assigned_p >= 0:
		choices.append({
			"label": "↩ %d군 파견 해제" % (assigned_p + 1),
			"action": func() -> void:
				_close_modal()
				if GlobalData.unassign_party_from_sector(sector_id):
					_set_status("↩ [%s]의 %d군 파견을 해제했습니다." % [sec_name, assigned_p + 1])
					_refresh_all_ui()
		})
	for pidx in range(GlobalData.MAX_PARTY_PRESETS):
		if pidx == GlobalData.selected_party_index or pidx == assigned_p:
			continue
		var p_slots: Array[Dictionary] = GlobalData.get_preset_slots_list(pidx)
		var prev_sid: String = GlobalData.get_party_assigned_sector_id(pidx)
		var move_tag: String = " [이동]" if not prev_sid.is_empty() else ""
		var cap_p: int = pidx
		choices.append({
			"label": "🛡 %d군 파견 배정 (%d명%s)" % [pidx + 1, p_slots.size(), move_tag],
			"action": func() -> void:
				_close_modal()
				var res: Dictionary = GlobalData.assign_party_to_sector(sector_id, cap_p)
				if bool(res.get("ok", false)):
					if SoundManager != null:
						SoundManager.play_sfx("buff")
					_set_status("🛡 [%s]에 %d군(%d명) 파견 완료! 내일부터 점령 보급 ×1.5 & 일일 순찰 EXP 적용" % [sec_name, cap_p + 1, int(res.get("hero_count", 0))])
					_refresh_all_ui()
				else:
					_set_status("⚠ 파견 불가: %s" % str(res.get("reason", "")))
		})
	choices.append({"label": "구획 상세 정보 보기", "action": func() -> void: _close_modal(); _show_sector_detail_popup(sector_id)})
	choices.append({"label": "닫기", "action": _close_modal})
	_show_choice_modal("★ 점령 구획 관리 — %s" % sec_name, body, choices)


func _show_sector_detail_popup(sector_id: String) -> void:
	var tpl: Dictionary = DataManager.get_world_sector(sector_id, GlobalData.game_mode)
	var rt: Dictionary = GlobalData.get_world_sector_runtime(sector_id)
	if tpl.is_empty():
		return
	var status_s: String = str(rt.get("status", "HIDDEN"))
	var is_unlocked: bool = (status_s == "UNLOCKED")
	var elem_names: PackedStringArray = []
	for de in tpl.get("dominant_elements", []):
		elem_names.append(DataManager.get_element_badge_text(str(de)))
	var plc: Dictionary = tpl.get("placement", {})
	var obj: Dictionary = tpl.get("objectives", {})
	var rew: Dictionary = tpl.get("conquest_rewards", {})
	var lines: PackedStringArray = []
	if not is_unlocked:
		lines.append("[b][color=#9db2ce]🌫 안개에 가려진 미개방 구획[/color][/b]")
		lines.append("• 테마: %s  |  위험도: ★%d" % [str(tpl.get("theme", "")), int(tpl.get("danger_tier", 1))])
		var req_names: PackedStringArray = []
		for rid in tpl.get("unlock_requires_any", []):
			var rtpl: Dictionary = DataManager.get_world_sector(str(rid), GlobalData.game_mode)
			req_names.append(str(rtpl.get("name", rid)))
		lines.append("• 개방 조건: [%s] 중 1곳 이상 점령 완료" % ", ".join(req_names))
		GlobalData.show_detail_popup("??? (미개방 구획)", str(tpl.get("theme", "")), "\n".join(lines), Color(0.45, 0.50, 0.62), "안개")
		return

	lines.append(str(tpl.get("description", "")))
	lines.append("")
	lines.append("[b][color=#f6d87a]■ 구획 개요 · 진행 현황[/color][/b]")
	lines.append("• 주 속성: %s  |  위험도: ★%d (난이도 보정 +%d%%)" % [", ".join(elem_names), int(tpl.get("danger_tier", 1)), roundi(float(tpl.get("difficulty_bonus", 0.0)) * 100.0)])
	var env_d: Dictionary = tpl.get("environment_gimmick", {}) if typeof(tpl.get("environment_gimmick", {})) == TYPE_DICTIONARY else {}
	if not env_d.is_empty() and str(env_d.get("id", "NONE")) != "NONE":
		lines.append("• [color=#7cd4ff]환경 기믹 [%s][/color]: %s" % [str(env_d.get("name", "")), str(env_d.get("summary", ""))])
	var drop_eq_ids: Array = tpl.get("drop_equipment_ids", [])
	if not drop_eq_ids.is_empty():
		var eq_names: PackedStringArray = []
		for eq_id in drop_eq_ids:
			var etpl: Dictionary = DataManager.get_equipment(str(eq_id))
			if not etpl.is_empty():
				eq_names.append("[%s]%s" % [DataManager.normalize_rarity(etpl.get("rarity", "N")), str(etpl.get("name", eq_id))])
		if not eq_names.is_empty():
			lines.append("• [color=#ffd870]구획 고유 드랍 풀[/color]: %s" % ", ".join(eq_names))
	lines.append("• 탐사율: %d%%  |  점령 상태: %s" % [roundi(float(rt.get("explored_ratio", 0.0)) * 100.0), "★ 점령 완료" if bool(rt.get("conquered", false)) else "탐사 중"])
	lines.append("• 대형 야영지(%d웨이브): %d / %d 격파%s" % [int(plc.get("large_camp_waves", 3)), int(rt.get("cleared_large_camps", 0)), int(rt.get("total_large_camps", 0)), " [점령 필수]" if bool(obj.get("require_large_camps", false)) else ""])
	lines.append("• 미니 던전(중간보스): %d / %d 클리어%s" % [int(rt.get("cleared_mini_dungeons", 0)), int(rt.get("total_mini_dungeons", 0)), " [점령 필수]" if bool(obj.get("require_mini_dungeons", false)) else ""])
	if bool(rt.get("has_sector_boss", false)):
		lines.append("• 구획 진보스(BOSS): %s%s" % ["격파 완료" if bool(rt.get("boss_defeated", false)) else "미격파", " [점령 필수]" if bool(obj.get("require_sector_boss", false)) else ""])
	var assigned_p: int = int(rt.get("assigned_party_index", -1))
	lines.append("• 주둔/파견 부대: %s" % ("🛡 %d군 주둔 중 (일일 보급 ×1.5 · 순찰 EXP)" % (assigned_p + 1) if assigned_p >= 0 else ("미배정 (좌클릭으로 예비 파티 파견 가능)" if bool(rt.get("conquered", false)) else "점령 완료 후 예비 파티 파견 개방")))

	lines.append("")
	lines.append("[b][color=#7ee0a8]■ 구획 점령 영구 보상[/color][/b]")
	var inc_s: String = _format_compact_income(rew.get("daily_income", {}))
	if not inc_s.is_empty():
		lines.append("• 매일 아침 영구 자원 보급: %s" % inc_s)
	if int(rew.get("max_deploy_cost_bonus", 0)) > 0:
		lines.append("• 최대 지휘 코스트 영구 +%d" % int(rew.get("max_deploy_cost_bonus", 0)))
	if int(rew.get("defense_weaken_stacks", 0)) > 0:
		lines.append("• 다음 방어전 적 약화 스택 +%d" % int(rew.get("defense_weaken_stacks", 0)))
	if bool(rew.get("offer_relic", true)):
		lines.append("• 🏺 구획 점령 유물 드래프트 (3택1)")

	GlobalData.show_detail_popup(
		str(tpl.get("name", sector_id)),
		"%s  |  위험 ★%d" % [str(tpl.get("theme", "")), int(tpl.get("danger_tier", 1))],
		"\n".join(lines),
		Color(0.38, 0.94, 0.62) if bool(rt.get("conquered", false)) else AssetManager.COL_BORDER_GOLD,
		"구획"
	)


func _format_compact_income(inc: Dictionary) -> String:
	var labels := {"gold": "골드", "materials": "자재", "wood": "목재", "stone": "석재", "food": "식량", "fine_food": "고급식량"}
	var parts: PackedStringArray = []
	for k in inc:
		var v: int = int(inc[k])
		if v > 0:
			parts.append("%s+%d" % [str(labels.get(str(k), str(k))), v])
	return " · ".join(parts)


func _get_active_theme_elements(prefer_mini: bool = false) -> Array[String]:
	var elems: Array[String] = []
	if prefer_mini and not _active_mini_dungeon.is_empty():
		for pe in _active_mini_dungeon.get("preferred_elements", []):
			var s: String = str(pe).strip_edges().to_upper()
			if not s.is_empty() and not elems.has(s):
				elems.append(s)
	if not _active_sector_tpl.is_empty():
		for de in _active_sector_tpl.get("dominant_elements", []):
			var s2: String = str(de).strip_edges().to_upper()
			if not s2.is_empty() and not elems.has(s2):
				elems.append(s2)
	if elems.is_empty():
		for ue in GlobalData.upcoming_defense_elements:
			elems.append(str(ue))
	return elems


func _get_active_sector_drop_pool() -> Array:
	if not _active_sector_tpl.is_empty():
		var sec_d: Array = _active_sector_tpl.get("drop_equipment_ids", [])
		if not sec_d.is_empty():
			return sec_d
	return _active_field_dungeon.get("drop_equipment_ids", [])


func _pick_enemy_for_tier(tier_req: String, preferred_elems: Array[String]) -> Dictionary:
	var season_key: String = TimeManager.get_season_key()
	var cal_mult: float = GlobalData.get_calendar_difficulty_mult()
	var prefer_rebel: bool = GlobalData.is_rebellion_humanoid_preferred()
	var pool: Array[Dictionary] = DataManager.get_enemies_for_context(season_key, tier_req, preferred_elems, prefer_rebel, cal_mult)
	if pool.is_empty():
		pool = DataManager.get_enemies_for_context(season_key, tier_req, [], prefer_rebel, cal_mult)
	if pool.is_empty() and tier_req == "MINIBOSS":
		pool = DataManager.get_enemies_for_context(season_key, "ELITE", preferred_elems, prefer_rebel, cal_mult)
	if pool.is_empty():
		pool = DataManager.get_enemies_for_context(season_key, "", [], prefer_rebel, cal_mult)
	if pool.is_empty():
		return {}
	return DataManager.pick_weighted_enemy(pool, cal_mult)


func _build_theme_boss_context(is_mini_dungeon: bool) -> Dictionary:
	var elems: Array[String] = _get_active_theme_elements(is_mini_dungeon)
	var tier_req: String = "MINIBOSS" if is_mini_dungeon else "BOSS"
	var boss_tpl: Dictionary = _pick_enemy_for_tier(tier_req, elems)
	var n1: Dictionary = _pick_enemy_for_tier("NORMAL", elems)
	var n2: Dictionary = _pick_enemy_for_tier("NORMAL", elems)
	var e1: Dictionary = _pick_enemy_for_tier("ELITE", elems)
	var enemies_arr: Array = []
	if not n1.is_empty():
		enemies_arr.append({"enemy_id": str(n1.get("id", "")), "rank": 0, "row": 0})
	if not n2.is_empty():
		enemies_arr.append({"enemy_id": str(n2.get("id", "")), "rank": 0, "row": 2})
	if not is_mini_dungeon and not e1.is_empty() and GlobalData.get_calendar_difficulty_mult() > 1.15:
		enemies_arr.append({"enemy_id": str(e1.get("id", "")), "rank": 1, "row": 1})
	if not boss_tpl.is_empty():
		enemies_arr.append({"enemy_id": str(boss_tpl.get("id", "")), "rank": 2, "row": 1})
	var enc_title: String = ("%s · 중간보스전" % str(_active_mini_dungeon.get("name", "미니 던전"))) if is_mini_dungeon else ("%s · 구획 보스전" % str(_active_sector_tpl.get("name", "핵심 구획")))
	return {
		"encounter_name": enc_title,
		"safe_pos": _player_pos,
		"waves": [
			{
				"label": "중간보스 방" if is_mini_dungeon else "구획 핵심 보스전",
				"enemies": enemies_arr,
				"is_boss": true,
				"encounter_type": "MINIBOSS" if is_mini_dungeon else "NORMAL",
			}
		],
	}


func _build_large_camp_waves_context(pos: Vector2i, tile: Dictionary) -> Dictionary:
	var sec_plc: Dictionary = _active_sector_tpl.get("placement", {}) if not _active_sector_tpl.is_empty() else {}
	var wave_count: int = clampi(int(tile.get("camp_waves", sec_plc.get("large_camp_waves", 3))), 2, 5)
	var elems: Array[String] = _get_active_theme_elements(false)
	var custom_tpls: Array = _active_sector_tpl.get("large_camp_wave_templates", []) if not _active_sector_tpl.is_empty() else []
	var waves: Array = []
	var final_miniboss_name: String = "야영지 지휘관(중간보스)"
	var final_miniboss_elem: String = elems[0] if not elems.is_empty() else "FIRE"

	if not custom_tpls.is_empty():
		waves = custom_tpls.duplicate(true)
	else:
		# 1웨이브: 외곽 보초대 (일반 다수 3~4기)
		var w1_enemies: Array = []
		var w1_slots: Array = [[0, 0], [0, 2], [1, 1], [2, 1]]
		var w1_cnt: int = 3 if GlobalData.get_calendar_difficulty_mult() <= 1.15 else 4
		for i in range(w1_cnt):
			var nt: Dictionary = _pick_enemy_for_tier("NORMAL", elems)
			if not nt.is_empty():
				w1_enemies.append({"enemy_id": str(nt.get("id", "")), "rank": w1_slots[i][0], "row": w1_slots[i][1]})
		waves.append({
			"label": "1웨이브: 외곽 보초대",
			"enemies": w1_enemies,
			"is_elite": false,
			"is_boss": false,
			"stat_mult": 0.95,
			"reward_mult": 0.9,
		})

		# 중간 웨이브(2웨이브 ~ wave_count-1): 정예 혼성 증원군
		for mid_idx in range(1, wave_count - 1):
			var wm_enemies: Array = []
			var m_n1: Dictionary = _pick_enemy_for_tier("NORMAL", elems)
			var m_n2: Dictionary = _pick_enemy_for_tier("NORMAL", elems)
			var m_e1: Dictionary = _pick_enemy_for_tier("ELITE", elems)
			if not m_n1.is_empty():
				wm_enemies.append({"enemy_id": str(m_n1.get("id", "")), "rank": 0, "row": 0})
			if not m_n2.is_empty():
				wm_enemies.append({"enemy_id": str(m_n2.get("id", "")), "rank": 0, "row": 2})
			if not m_e1.is_empty():
				wm_enemies.append({"enemy_id": str(m_e1.get("id", "")), "rank": 2, "row": 1})
			if mid_idx >= 2:
				var m_e2: Dictionary = _pick_enemy_for_tier("ELITE", elems)
				if not m_e2.is_empty():
					wm_enemies.append({"enemy_id": str(m_e2.get("id", "")), "rank": 1, "row": 1})
			waves.append({
				"label": "%d웨이브: %s" % [mid_idx + 1, "정예 혼성 증원군" if mid_idx == 1 else "내곽 돌격 정예대"],
				"enemies": wm_enemies,
				"is_elite": true,
				"is_boss": false,
				"stat_mult": 1.0 + 0.05 * float(mid_idx - 1),
				"reward_mult": 1.1,
			})

		# 최종 웨이브: 호위 + MINIBOSS
		var wf_enemies: Array = []
		var f_n1: Dictionary = _pick_enemy_for_tier("NORMAL", elems)
		var f_e1: Dictionary = _pick_enemy_for_tier("ELITE", elems)
		var f_mb: Dictionary = _pick_enemy_for_tier("MINIBOSS", elems)
		if not f_n1.is_empty():
			wf_enemies.append({"enemy_id": str(f_n1.get("id", "")), "rank": 0, "row": 0})
		if not f_e1.is_empty():
			wf_enemies.append({"enemy_id": str(f_e1.get("id", "")), "rank": 0, "row": 2})
		if not f_mb.is_empty():
			wf_enemies.append({"enemy_id": str(f_mb.get("id", "")), "rank": 2, "row": 1})
			final_miniboss_name = str(f_mb.get("name", final_miniboss_name))
			final_miniboss_elem = str(f_mb.get("element", final_miniboss_elem))
		waves.append({
			"label": "%d웨이브: 지휘관 본진 (중간보스)" % wave_count,
			"enemies": wf_enemies,
			"is_boss": true,
			"encounter_type": "MINIBOSS",
			"stat_mult": 1.05,
			"reward_mult": 1.35,
		})

	return {
		"encounter_name": "%s · 대형 야영지" % str(_active_sector_tpl.get("name", "외곽 구획")),
		"safe_pos": _player_pos,
		"camp_pos": pos,
		"waves": waves,
		"preview_miniboss_name": final_miniboss_name,
		"preview_miniboss_elem": final_miniboss_elem,
		"preview_wave_count": waves.size(),
	}


func _open_large_camp_scout_modal(pos: Vector2i, tile: Dictionary) -> void:
	var camp_ctx: Dictionary = _build_large_camp_waves_context(pos, tile)
	var w_cnt: int = int(camp_ctx.get("preview_wave_count", 3))
	var mb_name: String = str(camp_ctx.get("preview_miniboss_name", "야영지 중간보스"))
	var mb_elem: String = DataManager.get_element_badge_text(str(camp_ctx.get("preview_miniboss_elem", "FIRE")))
	var elems: Array[String] = _get_active_theme_elements(false)
	var elem_txts: PackedStringArray = []
	for e in elems:
		elem_txts.append(DataManager.get_element_badge_text(e))
	var eff_text: String = GlobalData.format_effective_difficulty_text()
	var tier_info: Dictionary = get_threat_tier_info()
	var cur_stacks: int = GlobalData.outpost_weakened_stacks
	var next_stacks: int = mini(6, cur_stacks + 2)
	var lines: PackedStringArray = [
		"■ 대형 야영지 정찰 보고 (%d웨이브 연속전투)" % w_cnt,
		"• 총 웨이브 구성: %d웨이브 (외곽 보초대 → 정예 혼성 → 호위 + 중간보스)" % w_cnt,
		"• 주 속성: [%s]" % (", ".join(elem_txts) if not elem_txts.is_empty() else "혼합"),
		"• 최종 웨이브 중간보스: ◆ %s (%s)" % [mb_name, mb_elem],
		"• 위험 배율: %s  ×  위협도 ×%.2f %s" % [eff_text, float(tier_info.get("enemy_mult", 1.0)), str(tier_info.get("tag", ""))],
		"",
		"■ 완주 보상 & 전략 효과",
		"• 고액 골드·자재·고급 식량 + 확정 고등급 장비 + 🏺 유물 드래프트 (3택1)",
		"• 방어전 약화 보너스: 스택 %d → %d (+2 누적)" % [cur_stacks, next_stacks],
		"• 웨이브 중간에 [현장 정비] 또는 [전술 철수(누적 전리품 60% 확보 · 야영지 미클리어)] 가능",
	]
	_show_choice_modal(
		"⚔ 대형 야영지 공략 정찰 (%d웨이브)" % w_cnt,
		"\n".join(lines),
		[
			{"label": "⚔ 공략 시작 (%d웨이브 연속전투)" % w_cnt, "action": _on_large_camp_confirm_attack.bind(pos, camp_ctx)},
			{"label": "🎒 가방 정비 (포션/회복 후 재진입)", "action": _on_scout_open_bag},
			{"label": "↩ 우회 / 물러서기", "action": _close_modal},
		]
	)


func _on_large_camp_confirm_attack(pos: Vector2i, camp_ctx: Dictionary) -> void:
	_close_modal()
	_pending_combat_context = "LARGE_CAMP"
	_pending_combat_target_pos = pos
	_launch_offense_combat(false, true, "NORMAL", camp_ctx)


func _on_large_camp_reward_confirmed(should_relic: bool, conquest_info: Dictionary) -> void:
	_close_modal()
	if should_relic:
		GlobalData.offer_relic_draft("large_camp", 3, {}, func(_picked: Dictionary) -> void:
			if bool(conquest_info.get("conquered_now", false)):
				_show_sector_conquest_celebration(conquest_info)
		)
		return
	if bool(conquest_info.get("conquered_now", false)):
		_show_sector_conquest_celebration(conquest_info)


func _on_mini_dungeon_clear_confirmed(should_relic: bool, conquest_info: Dictionary, open_bag_after: bool) -> void:
	_close_modal()
	var after_cb: Callable = func() -> void:
		if bool(conquest_info.get("conquered_now", false)):
			_show_sector_conquest_celebration(conquest_info)
		elif open_bag_after:
			_open_bag_overlay()
	if should_relic:
		GlobalData.offer_relic_draft("mini_dungeon", 3, {}, func(_picked: Dictionary) -> void:
			after_cb.call()
		)
	else:
		after_cb.call()


func _try_conquer_active_sector() -> Dictionary:
	if _active_sector_id.is_empty():
		return {"conquered_now": false}
	return GlobalData.try_conquer_world_sector(_active_sector_id)


func _show_sector_conquest_celebration(conquest_info: Dictionary, after_conquest_cb: Callable = Callable()) -> void:
	if not bool(conquest_info.get("conquered_now", false)):
		if after_conquest_cb.is_valid():
			after_conquest_cb.call()
		return
	var sec_name: String = str(conquest_info.get("sector_name", _active_sector_id))
	var inc_txt: String = _format_compact_income(conquest_info.get("daily_income", {}))
	var cost_b: int = int(conquest_info.get("max_deploy_cost_bonus", 0))
	var weak_b: int = int(conquest_info.get("defense_weaken_stacks", 0))
	var unl_names: Array = conquest_info.get("newly_unlocked_names", [])
	var lines: PackedStringArray = [
		"★ [%s] 구획의 핵심 목표를 모두 완수해 완전히 점령했습니다!" % sec_name,
		"",
		"■ 영구 점령 보상",
	]
	if not inc_txt.is_empty():
		lines.append("• 매일 아침 영구 보급 + 즉시 1회 지급: %s" % inc_txt)
	if cost_b > 0:
		lines.append("• 원정대 최대 지휘 코스트 영구 +%d (현재 상한: %d)" % [cost_b, GlobalData.get_max_deploy_cost()])
	if weak_b > 0:
		lines.append("• 다음 방어전 적 약화 스택 +%d (현재 누적: %d)" % [weak_b, GlobalData.outpost_weakened_stacks])
	if not unl_names.is_empty():
		lines.append("")
		lines.append("🔓 인접 신규 구획 개방: %s" % ", ".join(unl_names))
	var offer_rel: bool = bool(conquest_info.get("offer_relic", false))
	if offer_rel:
		lines.append("")
		lines.append("🏺 확인 시 구획 점령 특전 [유물 드래프트 (3택1)]가 열립니다!")
	_refresh_all_ui()
	_show_choice_modal(
		"★ 구획 점령 완료! [%s]" % sec_name,
		"\n".join(lines),
		[
			{"label": "점령 보상 수령" + (" · 유물 선택" if offer_rel else ""), "action": _on_sector_conquest_modal_confirmed.bind(offer_rel, after_conquest_cb)},
		]
	)


func _on_sector_conquest_modal_confirmed(offer_relic: bool, after_conquest_cb: Callable = Callable()) -> void:
	_close_modal()
	if offer_relic:
		GlobalData.offer_relic_draft("sector_clear", 3, {}, func(_picked: Dictionary) -> void:
			_refresh_all_ui()
			if after_conquest_cb.is_valid():
				after_conquest_cb.call()
		)
	else:
		_refresh_all_ui()
		if after_conquest_cb.is_valid():
			after_conquest_cb.call()


class FieldMinimapCanvas extends Control:
	var owner_map: Control = null
	var _panning: bool = false

	func _init(p_owner: Control = null) -> void:
		owner_map = p_owner
		mouse_filter = Control.MOUSE_FILTER_STOP

	func _gui_input(event: InputEvent) -> void:
		if owner_map == null:
			return
		if event is InputEventMouseButton:
			var mb: InputEventMouseButton = event
			if mb.button_index == MOUSE_BUTTON_LEFT:
				_panning = mb.pressed
				if mb.pressed:
					owner_map.call("_on_minimap_pan_from_local", self, mb.position)
				accept_event()
		elif event is InputEventMouseMotion and _panning:
			owner_map.call("_on_minimap_pan_from_local", self, (event as InputEventMouseMotion).position)
			accept_event()

	func _draw() -> void:
		if owner_map != null:
			owner_map.call("_draw_minimap_on", self)
