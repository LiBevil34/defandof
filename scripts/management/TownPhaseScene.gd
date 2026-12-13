extends Control
## 내정(정책 이벤트) 직후 진입하는 마을 관리 페이즈 (TownPhaseScene)
## - 상단 공통 바: 날짜, 계절, 디펜스 데이 카운트다운, 핵심 자원 실시간 표시
## - 탭 1: 여관 (보유 영웅 관리, 1~5 파티 편성, 회복, 훈련, 장비 장착)
## - 탭 2: 술집 (신규 영웅 모집 — 스토리 전용 네임드 제외)
## - 탭 3: 마을 (농장/제재소 증설, 시민 사기 진작)
## - 탭 4: 성벽 (성벽 수리/증축, 기본 포탑 강화, 커스텀 타워 3슬롯 장착)
## - 탭 5: 대장간 (제작 가능 장비 및 연구 해금 커스텀 포탑 제작)
## - 탭 6: 연구소 (커스텀 포탑 및 고급 장비 제작 해금 연구)
## - 하단 [출정 준비 완료 (다음 페이즈로)] -> 평일: 던전(DungeonMapScene), 5일 주기 디펜스 데이: 방어전(DefenseScene)

signal ready_for_next_phase()

const HEAL_COST: Dictionary = {"food": 12, "gold": 18}
const HERO_REST_FATIGUE_RECOVERY: int = 50
const PARTY_REST_COST: Dictionary = {"food": 24, "gold": 28}
const PARTY_REST_FATIGUE_RECOVERY: int = 35
const REFRESH_RECRUIT_COST: Dictionary = {"gold": 8}
const CLASS_REQUEST_RECRUIT_COST: Dictionary = {"gold": 28}
const RECRUIT_COST_BY_RARITY: Dictionary = {
	"N": {"gold": 25, "food": 8},
	"R": {"gold": 45, "food": 12},
	"SR": {"gold": 72, "food": 18},
	"SSR": {"gold": 110, "food": 24},
}

const WALL_REPAIR_AMOUNT: int = 25
const WALL_REPAIR_COST: Dictionary = {"stone": 12, "materials": 12, "gold": 24}
const WALL_EXPAND_HP_GAIN: int = 30
const HOUSING_POP_CAP_GAIN: int = 6
const WORKFORCE_PANEL_SCRIPT = preload("res://scripts/ui/WorkforceManagementPanel.gd")
const MORALE_BOOST_AMOUNT: int = 12
const MORALE_BOOST_COST: Dictionary = {"food": 18, "gold": 32}
const SECURITY_PATROL_COST: Dictionary = {"gold": 32}
const SPECIAL_RELIEF_COST: Dictionary = {"food": 24, "gold": 25}

const BLACKSMITH_COST_BY_RARITY: Dictionary = {
	"N": {"gold": 32, "materials": 10, "wood": 6, "stone": 4},
	"R": {"gold": 55, "materials": 16, "wood": 10, "stone": 8},
	"SR": {"gold": 90, "materials": 26, "wood": 16, "stone": 12},
	"SSR": {"gold": 140, "materials": 40, "wood": 24, "stone": 20},
}

const BASE_FOOD_PROD: int = 10
const BASE_MAT_PROD: int = 8
const CALENDAR_SCENE: PackedScene = preload("res://scenes/ui/CalendarOverlay.tscn")

const RESEARCH_BRANCH_ORDER: PackedStringArray = [
	"WALL_DEFENSE",
	"MILITARY_ARMS",
	"TERRITORY_ECON",
	"EXPEDITION_ARCANE",
]

const RESEARCH_BRANCH_META: Dictionary = {
	"WALL_DEFENSE": {"label": "성벽·방어 계통", "icon": "🏰", "color": Color(0.36, 0.78, 0.98, 1.0)},
	"MILITARY_ARMS": {"label": "군사·병기 계통", "icon": "⚔", "color": Color(0.98, 0.62, 0.34, 1.0)},
	"TERRITORY_ECON": {"label": "영지·생산 계통", "icon": "🌾", "color": Color(0.48, 0.90, 0.56, 1.0)},
	"EXPEDITION_ARCANE": {"label": "탐사·마도 계통", "icon": "🧭", "color": Color(0.76, 0.64, 1.0, 1.0)},
}

@onready var bg_rect: ColorRect = %BgRect
@onready var top_date_label: Label = %TopDateLabel
@onready var top_season_label: Label = %TopSeasonLabel
@onready var top_defense_countdown_label: Label = %TopDefenseCountdownLabel
@onready var calendar_button: Button = %CalendarButton
@onready var top_resources_label: Label = %TopResourcesLabel

@onready var town_tab_container: TabContainer = %TownTabContainer

# --- 탭 1: 보유 영웅 관리 ---
@onready var hero_count_label: Label = %HeroCountLabel
@onready var hero_roster_list: ItemList = %HeroRosterList
@onready var hero_element_swatch: ColorRect = %HeroElementSwatch
@onready var hero_rarity_label: Label = %HeroRarityLabel
@onready var hero_title_label: Label = %HeroTitleLabel
@onready var hero_detail_popup_button: Button = %HeroDetailPopupButton
@onready var hero_detail_body_vbox: VBoxContainer = %HeroDetailBodyVBox
@onready var hero_deployment_label: Label = %HeroDeploymentLabel
@onready var hero_hp_bar: ProgressBar = %HeroHpBar
@onready var hero_hp_label: Label = %HeroHpLabel
@onready var hero_fatigue_label: Label = %HeroFatigueLabel
@onready var hero_fatigue_bar: ProgressBar = %HeroFatigueBar
@onready var hero_stats_label: Label = %HeroStatsLabel
@onready var equip_weapon_button: Button = %EquipWeaponButton
@onready var equip_armor_button: Button = %EquipArmorButton
@onready var equip_accessory_button: Button = %EquipAccessoryButton
@onready var skills_header_label: Label = %SkillsHeaderLabel
@onready var passive_skill_label: Label = %PassiveSkillLabel
@onready var active_skill_label: Label = %ActiveSkillLabel
@onready var active2_skill_label: Label = %Active2SkillLabel
@onready var ultimate_skill_label: Label = %UltimateSkillLabel
@onready var equip_passive_label: Label = %EquipPassiveLabel
@onready var hero_heal_button: Button = %HeroHealButton
@onready var hero_train_button: Button = %HeroTrainButton
@onready var party_rest_button: Button = %PartyRestButton
@onready var hero_dismiss_button: Button = %HeroDismissButton
@onready var hero_action_status_label: Label = %HeroActionStatusLabel

# --- 탭 2: 신규 영웅 모집 ---
@onready var tavern_info_label: Label = %TavernInfoLabel
@onready var refresh_recruit_button: Button = %RefreshRecruitButton
@onready var candidates_hbox: HBoxContainer = %CandidatesHBox
@onready var tavern_status_label: Label = %TavernStatusLabel

# --- 탭 3: 마을 ---
@onready var facility_summary_label: Label = %FacilitySummaryLabel
@onready var facility_detail_button: Button = %FacilityDetailButton
@onready var upgrade_farm_desc_label: Label = %UpgradeFarmDescLabel
@onready var upgrade_farm_button: Button = %UpgradeFarmButton
@onready var upgrade_mill_desc_label: Label = %UpgradeMillDescLabel
@onready var upgrade_mill_button: Button = %UpgradeMillButton
@onready var boost_morale_desc_label: Label = %BoostMoraleDescLabel
@onready var boost_morale_button: Button = %BoostMoraleButton
@onready var facility_status_label: Label = %FacilityStatusLabel

# --- 탭 4: 성벽 ---
@onready var wall_summary_label: Label = %WallSummaryLabel
@onready var wall_detail_button: Button = %WallDetailButton
@onready var repair_wall_desc_label: Label = %RepairWallDescLabel
@onready var repair_wall_button: Button = %RepairWallButton
@onready var expand_wall_desc_label: Label = %ExpandWallDescLabel
@onready var expand_wall_button: Button = %ExpandWallButton
@onready var base_tower_desc_label: Label = %BaseTowerDescLabel
@onready var base_tower_atk_button: Button = %BaseTowerAtkButton
@onready var base_tower_spd_button: Button = %BaseTowerSpdButton
@onready var tower_mounts_hbox: HBoxContainer = %TowerMountsHBox
@onready var tower_mount_list_vbox: VBoxContainer = %TowerMountListVBox
@onready var wall_status_label: Label = %WallStatusLabel

# --- 탭 5: 대장간 ---
@onready var blacksmith_summary_label: Label = %BlacksmithSummaryLabel
@onready var blacksmith_detail_button: Button = %BlacksmithDetailButton
@onready var blacksmith_list_vbox: VBoxContainer = %BlacksmithListVBox
@onready var tower_catalog_vbox: VBoxContainer = %TowerCatalogVBox
@onready var blacksmith_disassemble_vbox: VBoxContainer = %BlacksmithDisassembleVBox
@onready var blacksmith_status_label: Label = %BlacksmithStatusLabel

# --- 탭 6: 연구소 (가계도 노드 트리) ---
@onready var research_summary_label: Label = %ResearchSummaryLabel
@onready var research_tree_scroll: ScrollContainer = %ResearchTreeScroll
@onready var research_tree_canvas: Control = %ResearchTreeCanvas
@onready var research_branch_bg_layer: Control = %ResearchBranchBgLayer
@onready var research_edges_layer: Control = %ResearchEdgesLayer
@onready var research_nodes_layer: Control = %ResearchNodesLayer
@onready var research_detail_panel: PanelContainer = %ResearchDetailPanel
@onready var research_detail_vbox: VBoxContainer = %ResearchDetailVBox
@onready var research_execute_button: Button = %ResearchExecuteButton
@onready var research_status_label: Label = %ResearchStatusLabel

# --- 하단 푸터 ---
@onready var footer_status_label: Label = %FooterStatusLabel
@onready var skip_deploy_rest_button: Button = %SkipDeployRestButton
@onready var ready_deploy_button: Button = %ReadyDeployButton

# --- 장비 선택 팝업 ---
@onready var equip_picker_overlay: ColorRect = %EquipPickerOverlay
@onready var equip_picker_title_label: Label = %EquipPickerTitleLabel
@onready var equip_picker_sub_label: Label = %EquipPickerSubLabel
@onready var equip_picker_list_vbox: VBoxContainer = %EquipPickerListVBox
@onready var equip_picker_unequip_button: Button = %EquipPickerUnequipButton
@onready var equip_picker_close_button: Button = %EquipPickerCloseButton

# --- 파티 프리셋 3x3 편성 UI ---
@onready var preset_buttons_hbox: HBoxContainer = %PresetButtonsHBox
@onready var party_formation_grid: GridContainer = %PartyFormationGrid
@onready var quick_formation_button: Button = %QuickFormationButton
@onready var clear_preset_button: Button = %ClearPresetButton
@onready var preset_status_label: Label = %PresetStatusLabel

# --- 던전 출정 직전 파티 선택 팝업 ---
@onready var dungeon_deploy_overlay: ColorRect = %DungeonDeployOverlay
@onready var deploy_preset_buttons_hbox: HBoxContainer = %DeployPresetButtonsHBox
@onready var deploy_members_vbox: VBoxContainer = %DeployMembersVBox
@onready var deploy_summary_label: Label = %DeploySummaryLabel
@onready var deploy_cancel_button: Button = %DeployCancelButton
@onready var deploy_skip_rest_button: Button = %DeploySkipRestButton
@onready var deploy_confirm_button: Button = %DeployConfirmButton

# --- 영웅 전역(방출) 확인 팝업 ---
@onready var dismiss_confirm_overlay: ColorRect = %DismissConfirmOverlay
@onready var dismiss_confirm_title_label: Label = %DismissConfirmTitleLabel
@onready var dismiss_confirm_body_label: Label = %DismissConfirmBodyLabel
@onready var dismiss_confirm_cancel_button: Button = %DismissConfirmCancelButton
@onready var dismiss_confirm_ok_button: Button = %DismissConfirmOkButton

var _selected_hero_uid: int = -1
var _picking_slot_type: String = ""
var _recruit_candidates: Array[Dictionary] = []
var _last_tavern_day: int = -1
var _preset_tab_buttons: Array[Button] = []
var _formation_slot_buttons: Dictionary = {} # "rank,row" -> Button
var _deploy_preset_buttons: Array[Button] = []
var _selected_tower_mount_idx: int = 0
var _calendar_modal: Control = null
var _hero_portrait_frame: PanelContainer = null
var _temperament_panel: PanelContainer = null
var _temp_general_label: Label = null
var _temp_veteran_label: Label = null
var _temp_vet_progress_label: Label = null
var _temp_negative_label: Label = null
var _temp_summary_label: Label = null
var hero_cure_trauma_button: Button = null
var hero_promote_button: Button = null
var hero_auto_equip_button: Button = null
var hero_swap_equip_button: Button = null
var _equip_swap_overlay: ColorRect = null
var _equip_swap_title_label: Label = null
var _equip_swap_subtitle_label: Label = null
var _equip_swap_list_vbox: VBoxContainer = null
var _batch_disassemble_confirm_dialog: ConfirmationDialog = null
var _temp_cure_overlay: ColorRect = null
var _temp_cure_title_label: Label = null
var _temp_cure_subtitle_label: Label = null
var _temp_cure_list_vbox: VBoxContainer = null
var _temp_cure_target_uid: int = -1
var _shop_tab_root: Control = null
var _shop_items_vbox: VBoxContainer = null
var _shop_status_label: Label = null
var _refine_desc_label: Label = null
var _refine_wood_button: Button = null
var _refine_stone_button: Button = null
var _food_trade_desc_label: Label = null
var _food_trade_gold_button: Button = null
var _food_trade_fine_button: Button = null
var _expedition_feast_desc_label: Label = null
var _expedition_feast_button: Button = null
var _housing_desc_label: Label = null
var _housing_button: Button = null
var _patrol_desc_label: Label = null
var _patrol_button: Button = null
var _relief_desc_label: Label = null
var _relief_button: Button = null
var _blacksmith_upgrade_vbox: VBoxContainer = null
var _batch_disassemble_button: Button = null
var _class_request_option: OptionButton = null
var _class_request_button: Button = null
var _blacksmith_slot_filter: String = "ALL"
var _blacksmith_filter_buttons: Dictionary = {}
var _workforce_panel: PanelContainer = null
var _batch_heal_button: Button = null
var _defense_deploy_overlay: ColorRect = null
var _defense_deploy_summary_label: Label = null
var _defense_deploy_confirm_button: Button = null
var _preset_selected_hero_label: Label = null
var _preset_cost_and_reserve_label: Label = null
var _class_promo_overlay: ColorRect = null
var _class_promo_title_label: Label = null
var _class_promo_subtitle_label: Label = null
var _class_promo_list_vbox: VBoxContainer = null
var _class_promo_target_uid: int = -1
var _training_tab: Control = null
var _trainee_list: ItemList = null
var _trainee_header_label: Label = null
var _trainee_s1_label: Label = null
var _trainee_apt_label: Label = null
var _trainee_s2_label: Label = null
var _mentor_skills_vbox: VBoxContainer = null
var _training_status_label: Label = null
var _training_levelup_btn: Button = null
var _training_promote_btn: Button = null
var _selected_trainee_uid: int = -1
var _hero_extra_expanded: bool = false
var _hero_detail_toggle_btn: Button = null
var _hero_extra_detail_panel: PanelContainer = null
var _hero_extra_stats_label: Label = null
var _hero_extra_trait_label: Label = null
var _hero_extra_skills_label: Label = null
var _temp_compact_label: Label = null
var _selected_research_id: String = ""
var _research_node_buttons: Dictionary = {} # research_id -> Button
var _selected_tavern_idx: int = -1
var _selected_blacksmith_key: String = ""
var _hero_rarity_filter: String = "ALL"
var _hero_element_filter: String = "ALL"
var _hero_sort_mode: String = "DEFAULT"
var _hero_rarity_option: OptionButton = null
var _hero_element_option: OptionButton = null
var _hero_sort_option: OptionButton = null
var _blacksmith_rarity_filter: String = "ALL"
var _blacksmith_sort_mode: String = "DEFAULT"
var _blacksmith_rarity_option: OptionButton = null
var _blacksmith_sort_option: OptionButton = null
var _deploy_dungeon_hbox: HBoxContainer = null
var _deploy_dungeon_warn_label: Label = null
var _town_banner_panel: PanelContainer = null
var _beginner_goal_row: HBoxContainer = null
var _beginner_goal_label: Label = null
var _beginner_goal_toggle_btn: Button = null
var _beginner_goal_list_vbox: VBoxContainer = null
var _beginner_goals_expanded: bool = false
var _unity_forecast_banner_label: Label = null
var _town_relic_bar_hbox: HBoxContainer = null
var _wall_briefing_panel: PanelContainer = null
var _wall_briefing_label: Label = null


func _ready() -> void:
	AssetManager.apply_backdrop(bg_rect, "town_bg", Color(0.11, 0.13, 0.19), Color(0.06, 0.07, 0.11), 0.035)
	_hero_portrait_frame = AssetManager.create_hero_portrait({}, Vector2(76, 76))
	var hero_header_hbox: Control = hero_title_label.get_parent()
	if hero_header_hbox != null:
		hero_header_hbox.add_child(_hero_portrait_frame)
		hero_header_hbox.move_child(_hero_portrait_frame, 0)
	hero_roster_list.fixed_icon_size = Vector2i(28, 28)
	hero_hp_bar.add_theme_stylebox_override("fill", AssetManager.make_panel_style(Color(0.24, 0.78, 0.45, 1.0), Color(0.5, 0.95, 0.65, 0.7), 4, 1, 0))

	GlobalData.resources_changed.connect(_on_global_changed)
	GlobalData.morale_changed.connect(_on_global_changed)
	GlobalData.wall_hp_changed.connect(_on_global_changed)
	GlobalData.day_changed.connect(_on_global_changed)
	GlobalData.phase_changed.connect(_on_phase_changed)
	GlobalData.roster_changed.connect(_on_roster_changed)
	GlobalData.facilities_changed.connect(_on_facilities_changed)
	GlobalData.inventory_changed.connect(_on_inventory_changed)
	GlobalData.party_presets_changed.connect(_on_party_presets_changed)
	GlobalData.towers_changed.connect(_on_facilities_changed)
	GlobalData.research_changed.connect(_on_facilities_changed)
	GlobalData.relics_changed.connect(_on_relics_changed)
	GlobalData.dungeon_state_changed.connect(_on_global_changed)
	GlobalData.beginner_goal_completed.connect(_on_beginner_goal_completed)
	GlobalData.unity_buff_activated.connect(_on_unity_buff_activated)
	GlobalData.game_reset.connect(_on_game_reset)
	TimeManager.time_updated.connect(_on_global_changed)
	DataManager.data_reloaded.connect(_on_data_reloaded)

	hero_roster_list.item_selected.connect(_on_hero_selected)
	GlobalData.bind_inspect_interaction(equip_weapon_button, _inspect_selected_hero_slot.bind("WEAPON"), _open_equip_picker.bind("WEAPON"))
	GlobalData.bind_inspect_interaction(equip_armor_button, _inspect_selected_hero_slot.bind("ARMOR"), _open_equip_picker.bind("ARMOR"))
	GlobalData.bind_inspect_interaction(equip_accessory_button, _inspect_selected_hero_slot.bind("ACCESSORY"), _open_equip_picker.bind("ACCESSORY"))
	equip_picker_unequip_button.pressed.connect(_on_equip_picker_unequip_pressed)
	equip_picker_close_button.pressed.connect(_close_equip_picker)
	hero_heal_button.pressed.connect(_on_hero_heal_pressed)
	hero_train_button.pressed.connect(_on_hero_train_pressed)
	party_rest_button.pressed.connect(_on_party_rest_pressed)
	hero_dismiss_button.pressed.connect(_on_hero_dismiss_pressed)
	hero_detail_popup_button.pressed.connect(_on_hero_detail_popup_pressed)
	facility_detail_button.pressed.connect(_on_facility_detail_popup_pressed)
	wall_detail_button.pressed.connect(_on_wall_detail_popup_pressed)
	blacksmith_detail_button.pressed.connect(_on_blacksmith_detail_popup_pressed)
	research_execute_button.pressed.connect(_on_research_execute_button_pressed)
	_build_temperament_ui()
	dismiss_confirm_cancel_button.pressed.connect(_close_dismiss_confirm)
	dismiss_confirm_ok_button.pressed.connect(_on_dismiss_confirm_ok_pressed)

	refresh_recruit_button.pressed.connect(_on_refresh_recruit_pressed)

	repair_wall_button.pressed.connect(_on_repair_wall_pressed)
	expand_wall_button.pressed.connect(_on_expand_wall_pressed)
	upgrade_farm_button.pressed.connect(_on_upgrade_farm_pressed)
	upgrade_mill_button.pressed.connect(_on_upgrade_mill_pressed)
	boost_morale_button.pressed.connect(_on_boost_morale_pressed)
	base_tower_atk_button.pressed.connect(_on_upgrade_base_tower_atk_pressed)
	base_tower_spd_button.pressed.connect(_on_upgrade_base_tower_spd_pressed)

	ready_deploy_button.pressed.connect(_on_ready_deploy_pressed)
	skip_deploy_rest_button.pressed.connect(_on_skip_deploy_rest_pressed)
	quick_formation_button.pressed.connect(_on_quick_formation_pressed)
	clear_preset_button.pressed.connect(_on_clear_preset_pressed)
	deploy_cancel_button.pressed.connect(_close_dungeon_deploy_popup)
	deploy_skip_rest_button.pressed.connect(_on_skip_deploy_rest_pressed)
	deploy_confirm_button.pressed.connect(_on_deploy_confirm_pressed)

	_build_beginner_goals_and_status_banner()
	_build_hero_roster_filter_ui()
	_build_party_formation_ui()
	_build_deploy_dungeon_selector_ui()
	_build_training_facility_tab()
	_build_tavern_class_request_ui()
	_build_supply_shop_tab()
	_build_wood_stone_trade_row()
	_build_housing_and_governance_rows()
	_build_town_workforce_panel()
	_build_batch_heal_button()
	_build_defense_deploy_popup()
	_build_blacksmith_upgrade_and_batch_ui()
	_build_blacksmith_slot_filter_ui()
	_build_town_relic_and_wall_briefing_ui()
	_apply_town_ui_polish()
	if research_execute_button != null:
		research_execute_button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_calendar_modal = CALENDAR_SCENE.instantiate()
	add_child(_calendar_modal)
	calendar_button.pressed.connect(_on_calendar_button_pressed)

	if not GlobalData.starter_initialized:
		GlobalData.ensure_starter_initialized()
	equip_picker_overlay.visible = false
	dungeon_deploy_overlay.visible = false
	dismiss_confirm_overlay.visible = false
	_roll_recruit_candidates()
	_refresh_all()


func _on_phase_changed(new_phase: GlobalData.GamePhase) -> void:
	if new_phase == GlobalData.GamePhase.TOWN:
		GlobalData.maybe_update_traveling_merchant_for_day()
		if _last_tavern_day != GlobalData.current_day or _recruit_candidates.is_empty():
			_last_tavern_day = GlobalData.current_day
			_roll_recruit_candidates()
		hero_action_status_label.text = ""
		tavern_status_label.text = ""
		facility_status_label.text = ""
		wall_status_label.text = ""
		blacksmith_status_label.text = ""
		research_status_label.text = ""
		if _shop_status_label != null:
			_shop_status_label.text = ""
		_refresh_all()


func _on_game_reset() -> void:
	_selected_hero_uid = -1
	_selected_research_id = ""
	_selected_tavern_idx = -1
	_selected_blacksmith_key = ""
	_hero_extra_expanded = false
	_beginner_goals_expanded = false
	_last_tavern_day = -1
	_hero_rarity_filter = "ALL"
	_hero_element_filter = "ALL"
	_hero_sort_mode = "DEFAULT"
	_blacksmith_rarity_filter = "ALL"
	_blacksmith_sort_mode = "DEFAULT"
	if _hero_rarity_option != null:
		_hero_rarity_option.select(0)
	if _hero_element_option != null:
		_hero_element_option.select(0)
	if _hero_sort_option != null:
		_hero_sort_option.select(0)
	if _blacksmith_rarity_option != null:
		_blacksmith_rarity_option.select(0)
	if _blacksmith_sort_option != null:
		_blacksmith_sort_option.select(0)
	_roll_recruit_candidates()
	_refresh_all()


func _on_data_reloaded() -> void:
	if _recruit_candidates.is_empty():
		_roll_recruit_candidates()
	_refresh_all()


func _on_global_changed(_a = null, _b = null) -> void:
	if not is_node_ready():
		return
	_refresh_top_bar()
	_refresh_hero_action_buttons()
	_refresh_tavern_ui()
	_refresh_facilities_ui()
	_refresh_training_facility_ui()
	_refresh_beginner_goals_and_banners()
	_refresh_footer()


func _on_roster_changed() -> void:
	if not is_node_ready():
		return
	_refresh_hero_roster_tab()
	_refresh_party_formation_ui()
	_refresh_training_facility_ui()
	_refresh_footer()
	if dungeon_deploy_overlay.visible:
		_refresh_dungeon_deploy_popup()


func _on_party_presets_changed() -> void:
	if not is_node_ready():
		return
	_refresh_party_formation_ui()
	if dungeon_deploy_overlay.visible:
		_refresh_dungeon_deploy_popup()


func _on_facilities_changed() -> void:
	if not is_node_ready():
		return
	_refresh_top_bar()
	_refresh_facilities_ui()
	_refresh_beginner_goals_and_banners()


func _on_relics_changed() -> void:
	if not is_node_ready():
		return
	_refresh_town_relic_bar()
	_refresh_top_bar()
	_refresh_facilities_ui()
	_refresh_party_formation_ui()


func _on_inventory_changed() -> void:
	if not is_node_ready():
		return
	_refresh_hero_roster_tab()
	_refresh_facilities_ui()
	if equip_picker_overlay.visible and not _picking_slot_type.is_empty():
		_refresh_equip_picker_list()


func _refresh_all() -> void:
	_refresh_top_bar()
	_refresh_hero_roster_tab()
	_refresh_party_formation_ui()
	_refresh_training_facility_ui()
	_refresh_tavern_ui()
	_refresh_facilities_ui()
	_refresh_beginner_goals_and_banners()
	_refresh_footer()


# ==========================================
# 상단 공통 바 & 하단 푸터
# ==========================================
func _refresh_top_bar() -> void:
	top_date_label.text = "%d년차 %d월 %d일 (총 %d일차)" % [
		TimeManager.current_year,
		TimeManager.current_month,
		TimeManager.current_day_of_month,
		GlobalData.current_day,
	]
	top_season_label.text = "계절: %s" % TimeManager.get_season_name()

	var days_left: int = TimeManager.get_days_until_defense()
	if days_left == 0:
		top_defense_countdown_label.text = "⚠ 디펜스 데이 D-Day (오늘 밤 습격!)"
		top_defense_countdown_label.modulate = Color(1.0, 0.42, 0.35)
	elif days_left == 1:
		top_defense_countdown_label.text = "디펜스 데이: D-1 (내일 습격)"
		top_defense_countdown_label.modulate = Color(1.0, 0.78, 0.35)
	else:
		top_defense_countdown_label.text = "디펜스 데이: D-%d (%d일 후)" % [days_left, days_left]
		top_defense_countdown_label.modulate = Color(0.55, 0.90, 1.0)

	var over: int = GlobalData.get_overcrowding_count()
	var pop_txt: String = "%d/%d(⚠+%d)" % [GlobalData.population, GlobalData.max_population, over] if over > 0 else "%d/%d" % [GlobalData.population, GlobalData.max_population]
	var merch_tag: String = "  |  🐪행상인" if GlobalData.merchant_present else ""
	var debuff_tag: String = "  |  ⚠페널티" if not GlobalData.get_territory_debuff_summary().is_empty() else ""
	top_resources_label.text = "AP %d/%d  |  인구 %s  |  성벽 %d/%d (Lv.%d)  |  예상 적 [%s]%s%s" % [
		GlobalData.town_ap,
		GlobalData.get_daily_max_town_ap(),
		pop_txt,
		GlobalData.wall_hp,
		GlobalData.wall_max_hp,
		GlobalData.wall_level,
		GlobalData.get_upcoming_defense_elements_text(),
		merch_tag,
		debuff_tag,
	]
	top_resources_label.tooltip_text = GlobalData.build_territory_detail_text()
	_refresh_town_relic_bar()


func _build_town_relic_and_wall_briefing_ui() -> void:
	var top_vb: Node = top_resources_label.get_parent() if top_resources_label != null else null
	if top_vb is VBoxContainer and _town_relic_bar_hbox == null:
		var r_scroll := ScrollContainer.new()
		r_scroll.name = "TownRelicBarScroll"
		r_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		r_scroll.custom_minimum_size = Vector2(0, 32)
		r_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		r_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
		r_scroll.follow_focus = false
		_town_relic_bar_hbox = HBoxContainer.new()
		_town_relic_bar_hbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_town_relic_bar_hbox.add_theme_constant_override("separation", 6)
		r_scroll.add_child(_town_relic_bar_hbox)
		top_vb.add_child(r_scroll)
		_refresh_town_relic_bar()

	var wall_tab: Node = get_node_or_null("MarginContainer/MainVBox/TownTabContainer/성벽")
	if wall_tab is VBoxContainer and _wall_briefing_panel == null:
		_wall_briefing_panel = PanelContainer.new()
		_wall_briefing_panel.name = "WallDefenseBriefingPanel"
		_wall_briefing_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_wall_briefing_panel.add_theme_stylebox_override(
			"panel",
			AssetManager.make_panel_style(Color(0.11, 0.13, 0.20, 0.96), Color(0.92, 0.64, 0.30, 0.92), 8, 2, 8)
		)
		_wall_briefing_label = Label.new()
		_wall_briefing_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_wall_briefing_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_wall_briefing_label.add_theme_font_size_override("font_size", 13)
		_wall_briefing_label.modulate = Color(0.98, 0.90, 0.72)
		_wall_briefing_panel.add_child(_wall_briefing_label)
		wall_tab.add_child(_wall_briefing_panel)
		wall_tab.move_child(_wall_briefing_panel, mini(1, wall_tab.get_child_count() - 1))


func _refresh_town_relic_bar() -> void:
	if _town_relic_bar_hbox != null and is_instance_valid(_town_relic_bar_hbox):
		GlobalData.populate_relic_hud_bar(_town_relic_bar_hbox, "보유 유물 없음 (보스 격파 시 획득)")


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventKey and event.pressed and not event.echo and (event as InputEventKey).keycode == KEY_ESCAPE:
		if GlobalData.is_detail_popup_visible():
			GlobalData.hide_detail_popup()
			get_viewport().set_input_as_handled()
			return
		if dismiss_confirm_overlay != null and dismiss_confirm_overlay.visible:
			dismiss_confirm_overlay.visible = false
			get_viewport().set_input_as_handled()
			return
		if equip_picker_overlay != null and equip_picker_overlay.visible:
			_close_equip_picker()
			get_viewport().set_input_as_handled()
			return
		if _defense_deploy_overlay != null and _defense_deploy_overlay.visible:
			_defense_deploy_overlay.visible = false
			get_viewport().set_input_as_handled()
			return
		if _temp_cure_overlay != null and _temp_cure_overlay.visible:
			_temp_cure_overlay.visible = false
			get_viewport().set_input_as_handled()
			return
		if _class_promo_overlay != null and _class_promo_overlay.visible:
			_class_promo_overlay.visible = false
			get_viewport().set_input_as_handled()
			return
		if _equip_swap_overlay != null and _equip_swap_overlay.visible:
			_equip_swap_overlay.visible = false
			get_viewport().set_input_as_handled()
			return
		if dungeon_deploy_overlay != null and dungeon_deploy_overlay.visible:
			_close_dungeon_deploy_popup()
			get_viewport().set_input_as_handled()
			return
		if _calendar_modal != null and _calendar_modal.visible:
			_calendar_modal.visible = false
			get_viewport().set_input_as_handled()
			return


func _on_beginner_goal_completed(_goal_id: String, _title: String, _reward_text: String) -> void:
	if is_node_ready():
		_refresh_beginner_goals_and_banners()


func _on_unity_buff_activated(_reason: String, _days: int) -> void:
	if is_node_ready():
		_refresh_beginner_goals_and_banners()


func _build_beginner_goals_and_status_banner() -> void:
	if _town_banner_panel != null or town_tab_container == null:
		return
	var main_vb: Node = town_tab_container.get_parent()
	if main_vb == null or not (main_vb is VBoxContainer):
		return

	_town_banner_panel = PanelContainer.new()
	_town_banner_panel.name = "BeginnerGoalAndBannerPanel"
	_town_banner_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_town_banner_panel.add_theme_stylebox_override(
		"panel",
		AssetManager.make_panel_style(Color(0.10, 0.13, 0.20, 0.96), Color(0.86, 0.72, 0.34, 0.85), 8, 1, 0)
	)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 12)
	margin.add_theme_constant_override("margin_top", 6)
	margin.add_theme_constant_override("margin_right", 12)
	margin.add_theme_constant_override("margin_bottom", 6)
	_town_banner_panel.add_child(margin)

	var root_vb := VBoxContainer.new()
	root_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root_vb.add_theme_constant_override("separation", 5)
	margin.add_child(root_vb)

	_beginner_goal_row = HBoxContainer.new()
	_beginner_goal_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_beginner_goal_row.add_theme_constant_override("separation", 8)
	root_vb.add_child(_beginner_goal_row)

	_beginner_goal_label = Label.new()
	_beginner_goal_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_beginner_goal_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_beginner_goal_label.add_theme_font_size_override("font_size", 12)
	_beginner_goal_row.add_child(_beginner_goal_label)

	_beginner_goal_toggle_btn = Button.new()
	_beginner_goal_toggle_btn.custom_minimum_size = Vector2(82, 26)
	_beginner_goal_toggle_btn.add_theme_font_size_override("font_size", 11)
	_beginner_goal_toggle_btn.text = "목록 ▼"
	AssetManager.style_cta_button(_beginner_goal_toggle_btn, "slate", 5)
	_beginner_goal_toggle_btn.pressed.connect(func() -> void:
		_beginner_goals_expanded = not _beginner_goals_expanded
		_refresh_beginner_goals_and_banners()
	)
	_beginner_goal_row.add_child(_beginner_goal_toggle_btn)

	_beginner_goal_list_vbox = VBoxContainer.new()
	_beginner_goal_list_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_beginner_goal_list_vbox.add_theme_constant_override("separation", 3)
	_beginner_goal_list_vbox.visible = false
	root_vb.add_child(_beginner_goal_list_vbox)

	_unity_forecast_banner_label = Label.new()
	_unity_forecast_banner_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_unity_forecast_banner_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_unity_forecast_banner_label.add_theme_font_size_override("font_size", 12)
	_unity_forecast_banner_label.visible = false
	root_vb.add_child(_unity_forecast_banner_label)

	main_vb.add_child(_town_banner_panel)
	main_vb.move_child(_town_banner_panel, town_tab_container.get_index())


func _refresh_beginner_goals_and_banners() -> void:
	if _town_banner_panel == null:
		return
	var total_goals: int = GlobalData.BEGINNER_GOALS.size()
	var done_cnt: int = GlobalData.completed_beginner_goals.size()
	var show_goals: bool = (GlobalData.current_day <= 10 and done_cnt < total_goals) or not GlobalData.beginner_goal_banner_text.is_empty()
	_beginner_goal_row.visible = show_goals

	if show_goals:
		if not GlobalData.beginner_goal_banner_text.is_empty():
			_beginner_goal_label.text = "%s  (%d/%d 완료)" % [GlobalData.beginner_goal_banner_text, done_cnt, total_goals]
			_beginner_goal_label.modulate = Color(1.0, 0.92, 0.45)
		else:
			var next_g: Dictionary = GlobalData.get_next_beginner_goal()
			if not next_g.is_empty():
				_beginner_goal_label.text = "🎯 초임 지휘관 목표 (%d/%d) · 다음 목표: [%s] → 보상: %s" % [
					done_cnt,
					total_goals,
					str(next_g.get("title", "")),
					str(next_g.get("reward_text", "")),
				]
				_beginner_goal_label.modulate = Color(0.84, 0.94, 1.0)
			else:
				_beginner_goal_label.text = "★ 초임 지휘관 목표 5종을 모두 완수했습니다! (%d/%d)" % [done_cnt, total_goals]
				_beginner_goal_label.modulate = Color(0.58, 0.98, 0.74)

		_beginner_goal_toggle_btn.text = "접기 ▲" if _beginner_goals_expanded else "목록 ▼"
		_beginner_goal_list_vbox.visible = _beginner_goals_expanded
		if _beginner_goals_expanded:
			GlobalData.clear_children(_beginner_goal_list_vbox)
			for idx_g in range(GlobalData.BEGINNER_GOALS.size()):
				var g: Dictionary = GlobalData.BEGINNER_GOALS[idx_g]
				var gid: String = str(g["id"])
				var is_done: bool = GlobalData.is_beginner_goal_completed(gid)
				var glbl := Label.new()
				glbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				glbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
				glbl.add_theme_font_size_override("font_size", 11)
				glbl.text = "  %s %d) %s  (보상: %s)" % [
					"✔" if is_done else "☐",
					idx_g + 1,
					str(g.get("title", "")),
					str(g.get("reward_text", "")),
				]
				glbl.modulate = Color(0.58, 0.95, 0.72) if is_done else Color(0.86, 0.88, 0.94)
				_beginner_goal_list_vbox.add_child(glbl)
	else:
		_beginner_goal_list_vbox.visible = false

	var status_lines: PackedStringArray = []
	var unity_txt: String = GlobalData.get_unity_buff_summary()
	if not unity_txt.is_empty():
		status_lines.append(unity_txt)
	var fc_txt: String = GlobalData.get_active_forecast_banner_text()
	if not fc_txt.is_empty():
		status_lines.append(fc_txt)

	if not status_lines.is_empty():
		_unity_forecast_banner_label.visible = true
		_unity_forecast_banner_label.text = "\n".join(status_lines)
		_unity_forecast_banner_label.modulate = Color(0.60, 0.98, 0.78) if not unity_txt.is_empty() else Color(1.0, 0.84, 0.44)
	else:
		_unity_forecast_banner_label.visible = false

	_town_banner_panel.visible = show_goals or not status_lines.is_empty()


func _open_town_info_overlay(title_text: String, body_text: String) -> void:
	GlobalData.show_detail_popup(title_text, "영지 관리 상세 내역", body_text, AssetManager.COL_BORDER_GOLD, "안내")


func _on_facility_detail_popup_pressed() -> void:
	_open_town_info_overlay("영지 · 마을 생산 상세 내역", GlobalData.build_territory_detail_text())


func _build_wall_detail_text() -> String:
	var bs_wall: Dictionary = GlobalData.get_base_tower_stats()
	var guards: int = int(GlobalData.pop_jobs.get("guards", 0))
	var res_pb: Dictionary = GlobalData.get_research_passive_bonuses()
	var mounted_names: PackedStringArray = []
	for i in range(GlobalData.MAX_TOWER_SLOTS):
		var sid: String = GlobalData.equipped_tower_slots[i] if i < GlobalData.equipped_tower_slots.size() else ""
		if sid.is_empty():
			mounted_names.append("슬롯 %d: (비어 있음)" % (i + 1))
		else:
			var t_tpl: Dictionary = DataManager.get_tower(sid)
			mounted_names.append("슬롯 %d: %s (%s)" % [i + 1, str(t_tpl.get("name", sid)), _format_tower_stat_summary(t_tpl)])
	var lines: PackedStringArray = [
		"■ 성벽 및 기본 포탑 현황",
		"• 성벽 레벨: Lv.%d  |  내구도: %d / %d" % [GlobalData.wall_level, GlobalData.wall_hp, GlobalData.wall_max_hp],
		"• 기본 포탑: ATK %d  |  발사 간격 %.2f초" % [int(bs_wall["atk"]), float(bs_wall["attack_interval"])],
		"• 성벽 추가 화력(이벤트/보너스): +%d" % GlobalData.defense_wall_atk_bonus,
		"",
		"■ 방어 보정 · 위협도",
		"• 성벽 치안대: 전날 야간 확정 %d명 → 금일 포탑 피해 +%d%% (현재 배치 %d명은 내일 +%d%% 적용)" % [
			GlobalData.prev_night_guards, GlobalData.prev_night_guards * 4, guards, guards * 4
		],
		"• 위험 배율: %s%s  |  전초기지 약화: %d스택" % [
			GlobalData.format_effective_difficulty_text(0.0),
			" (달력 ×%.2f × 역상수 ×%.2f)" % [GlobalData.get_calendar_difficulty_mult(0.0), GlobalData.get_early_game_inverse_mult()] if GlobalData.is_early_game_protection_active() else "",
			GlobalData.outpost_weakened_stacks,
		],
		"• 다음 디펜스 예상 적 속성: [%s]" % GlobalData.get_upcoming_defense_elements_text(),
		"• 연구 패시브: 야간 성벽 자동수리 +%d  |  포탑 ATK +%d  |  전 포탑 공속 +%d%%" % [
			int(round(float(res_pb.get("wall_auto_repair", 0.0)))),
			int(round(float(res_pb.get("tower_atk_bonus", 0.0)))),
			roundi(float(res_pb.get("tower_haste_bonus", 0.0)) * 100.0),
		],
		"",
		"■ 커스텀 타워 장착 현황 (%d슬롯)" % GlobalData.MAX_TOWER_SLOTS,
	]
	for mn in mounted_names:
		lines.append("• " + mn)
	return "\n".join(lines)


func _on_wall_detail_popup_pressed() -> void:
	_open_town_info_overlay("성벽 방어선 · 화력 상세 내역", _build_wall_detail_text())


func _on_blacksmith_detail_popup_pressed() -> void:
	var craftable_cnt: int = 0
	var locked_cnt: int = 0
	var uncraftable_cnt: int = 0
	for eq in DataManager.equipments:
		var eq_id: String = str(eq.get("id", ""))
		if not GlobalData.is_equipment_blacksmith_craftable(eq_id):
			uncraftable_cnt += 1
		elif GlobalData.is_equipment_research_unlocked(eq_id):
			craftable_cnt += 1
		else:
			locked_cnt += 1
	var body: String = (
		"■ 대장간 제작 · 강화 · 분해 안내\n"
		+ "• 현재 제작 가능 장비: %d종  |  연구소 미해금 장비: %d종\n"
		+ "• 대장간 제작 불가(네임드 전용·전설 등): %d종 — 던전 보물/보스/이벤트에서 획득\n"
		+ "• 현재 보유 장비 총합: %d개\n\n"
		+ "■ 자원 보유 현황\n"
		+ "• 골드 %dG  |  자재 %d  |  목재 %d  |  석재 %d\n\n"
		+ "■ 제작 & 강화 팁\n"
		+ "• 연구소 [군사·병기 계통] 연구 완료 시 SR/고급 장비 설계도가 해금됩니다.\n"
		+ "• 연구소 [성벽·방어 계통] 연구 완료 시 커스텀 포탑 제작이 해금됩니다.\n"
		+ "• 미장착 저등급 장비는 분해하여 자재·골드를 환급받을 수 있습니다."
	) % [
		craftable_cnt, locked_cnt, uncraftable_cnt, GlobalData.equipment_inventory.size(),
		GlobalData.get_resource("gold"), GlobalData.get_resource("materials"),
		GlobalData.get_resource("wood"), GlobalData.get_resource("stone"),
	]
	_open_town_info_overlay("대장간 제작 · 강화 상세 안내", body)


func _on_calendar_button_pressed() -> void:
	if _calendar_modal != null:
		_calendar_modal.open_calendar()


func _refresh_footer() -> void:
	var elem_info: String = "  |  다음 디펜스 예상 적 속성: [%s]" % GlobalData.get_upcoming_defense_elements_text()
	if TimeManager.is_defense_day():
		footer_status_label.text = "다음 페이즈: ⚠ 5일 주기 디펜스 데이 — 성벽 방어전(DefenseScene)으로 출정합니다." + elem_info
		footer_status_label.modulate = Color(1.0, 0.72, 0.45)
		ready_deploy_button.text = "출격 / 성벽 방어전 준비"
		skip_deploy_rest_button.visible = false
	elif GlobalData.has_forced_town_lockdown():
		footer_status_label.text = "🔒 [강제 일정] 시민 건의·계엄 조례로 금일 던전 출정이 통제되어 마을 정비 후 야간 정산으로 직행합니다." + elem_info
		footer_status_label.modulate = Color(1.0, 0.62, 0.42)
		ready_deploy_button.text = "🔒 강제 일정: 야간 정산 직행"
		skip_deploy_rest_button.visible = false
	else:
		var any_deployable: bool = GlobalData.has_any_deployable_hero()
		skip_deploy_rest_button.visible = true
		if not any_deployable:
			footer_status_label.text = "⚠ 출정 가능한 영웅이 0명(전원 중상/탈진)입니다! [출정 생략 · 영지 휴식]으로 무료 응급 요양(중상 전원 완치 · HP +35% · 피로 -45) 후 다음 날로 넘어가세요."
			footer_status_label.modulate = Color(1.0, 0.56, 0.44)
			skip_deploy_rest_button.text = "★ 출정 생략 · 영지 휴식 (중상 완치)"
			skip_deploy_rest_button.tooltip_text = "던전 탐험을 하루 쉬고 야간 정산으로 이동합니다. 모든 영웅의 중상이 완치되고 HP +35%, 피로도 -45가 회복됩니다."
			AssetManager.style_cta_button(skip_deploy_rest_button, "emerald", 8)
		else:
			footer_status_label.text = "다음 페이즈: 평일 오펜스 — 던전 탐험(DungeonMapScene)으로 출정합니다." + elem_info
			footer_status_label.modulate = Color(0.75, 0.90, 1.0)
			skip_deploy_rest_button.text = "출정 생략 · 영지 휴식"
			skip_deploy_rest_button.tooltip_text = "오늘 던전 출정을 생략하고 야간 정산으로 이동합니다. (전원 중상 응급 완치 · HP +35% · 피로 -45)"
			AssetManager.style_cta_button(skip_deploy_rest_button, "slate", 7)
		ready_deploy_button.text = "출정 / 던전 탐색 준비"


func _on_skip_deploy_rest_pressed() -> void:
	if TimeManager.is_defense_day():
		return
	_close_dungeon_deploy_popup()
	GlobalData.skipped_expedition_today = true
	ready_for_next_phase.emit()
	if GlobalData.current_phase == GlobalData.GamePhase.TOWN:
		GlobalData.set_phase(GlobalData.GamePhase.SETTLEMENT)
		TimeManager.time_updated.emit()


func _on_ready_deploy_pressed() -> void:
	if TimeManager.is_defense_day():
		_open_defense_deploy_popup()
		return
	if GlobalData.has_forced_town_lockdown():
		if GlobalData.current_phase == GlobalData.GamePhase.TOWN:
			GlobalData.set_phase(GlobalData.GamePhase.SETTLEMENT)
			TimeManager.time_updated.emit()
		return
	_open_dungeon_deploy_popup()


func _build_defense_deploy_popup() -> void:
	if _defense_deploy_overlay != null:
		return
	_defense_deploy_overlay = ColorRect.new()
	_defense_deploy_overlay.name = "DefenseDeployOverlay"
	_defense_deploy_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_defense_deploy_overlay.color = Color(0.02, 0.03, 0.06, 0.82)
	_defense_deploy_overlay.z_index = 90
	_defense_deploy_overlay.visible = false
	_defense_deploy_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_defense_deploy_overlay)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_defense_deploy_overlay.add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(760, 0)
	panel.add_theme_stylebox_override(
		"panel",
		AssetManager.make_panel_style(Color(0.08, 0.10, 0.16, 0.98), AssetManager.COL_BORDER_GOLD, 12, 2, 22)
	)
	center.add_child(panel)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 14)
	panel.add_child(vb)

	var title := Label.new()
	title.text = "⚠ 5일 주기 디펜스 데이 — 성벽 방어전 최종 점검"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 21)
	title.modulate = AssetManager.COL_TEXT_GOLD
	vb.add_child(title)

	vb.add_child(HSeparator.new())

	_defense_deploy_summary_label = Label.new()
	_defense_deploy_summary_label.custom_minimum_size = Vector2(680, 0)
	_defense_deploy_summary_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_defense_deploy_summary_label.add_theme_font_size_override("font_size", 14)
	vb.add_child(_defense_deploy_summary_label)

	var btn_hb := HBoxContainer.new()
	btn_hb.add_theme_constant_override("separation", 14)
	vb.add_child(btn_hb)

	var cancel_btn := Button.new()
	cancel_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cancel_btn.custom_minimum_size = Vector2(0, 46)
	cancel_btn.text = "돌아가서 정비하기"
	AssetManager.style_cta_button(cancel_btn, "slate", 7)
	cancel_btn.pressed.connect(func() -> void: _defense_deploy_overlay.visible = false)
	btn_hb.add_child(cancel_btn)

	_defense_deploy_confirm_button = Button.new()
	_defense_deploy_confirm_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_defense_deploy_confirm_button.custom_minimum_size = Vector2(0, 46)
	_defense_deploy_confirm_button.text = "성벽 방어전 출격!"
	AssetManager.style_cta_button(_defense_deploy_confirm_button, "gold", 8)
	_defense_deploy_confirm_button.pressed.connect(_on_defense_deploy_confirm_pressed)
	btn_hb.add_child(_defense_deploy_confirm_button)


func _open_defense_deploy_popup() -> void:
	if _defense_deploy_overlay == null:
		_build_defense_deploy_popup()
	var deployable: int = 0
	var crit_cnt: int = 0
	var exh_cnt: int = 0
	var down_cnt: int = 0
	for h in GlobalData.hero_roster:
		if GlobalData.is_hero_critically_injured(h):
			crit_cnt += 1
		elif GlobalData.is_hero_exhausted(h):
			exh_cnt += 1
		elif int(h.get("hp", 0)) <= 0:
			down_cnt += 1
		elif GlobalData.can_hero_deploy(h):
			deployable += 1

	var mounted_cnt: int = 0
	for sid in GlobalData.equipped_tower_slots:
		if not str(sid).is_empty():
			mounted_cnt += 1
	var unequipped_towers: int = maxi(0, GlobalData.owned_towers.size() - mounted_cnt)
	var guards: int = int(GlobalData.pop_jobs.get("guards", 0))

	var lines: PackedStringArray = []
	lines.append("[전장 & 방어 전력 요약]")
	lines.append("• 출격 가능 영웅: %d명 (최대 10명 배치)  |  중상 %d명 / 탈진 %d명 / HP0 %d명" % [
		deployable, crit_cnt, exh_cnt, down_cnt
	])
	lines.append("• 성벽 내구도: %d / %d (Lv.%d)  |  성벽 추가 화력: +%d" % [
		GlobalData.wall_hp, GlobalData.wall_max_hp, GlobalData.wall_level, GlobalData.defense_wall_atk_bonus
	])
	lines.append("• 성벽 포탑: 커스텀 %d / %d 슬롯  |  전날 야간 치안대 %d명 확정 (포탑 피해 +%d%%)" % [
		mounted_cnt, GlobalData.MAX_TOWER_SLOTS, GlobalData.prev_night_guards, GlobalData.prev_night_guards * 4
	])
	lines.append("• 웨이브 예보: 예상 적 속성 [%s]  |  위험 배율 %s  |  전초기지 약화 %d스택" % [
		GlobalData.get_upcoming_defense_elements_text(),
		GlobalData.format_effective_difficulty_text(0.0),
		GlobalData.outpost_weakened_stacks,
	])

	var warns: PackedStringArray = []
	if deployable <= 0:
		warns.append("⚠ 출격 가능한 영웅이 0명입니다! 숙소 치료·휴식을 강력히 권장합니다.")
	if GlobalData.town_ap > 0:
		warns.append("⚠ 미사용 영지 AP가 %d 남아 있습니다 (훈련·성벽 증축·시설·순찰 가능)." % GlobalData.town_ap)
	if GlobalData.wall_hp < GlobalData.wall_max_hp:
		warns.append("⚠ 성벽 내구도가 손상되어 있습니다 (%d/%d). [성벽] 탭에서 수리할 수 있습니다." % [GlobalData.wall_hp, GlobalData.wall_max_hp])
	if unequipped_towers > 0 and mounted_cnt < GlobalData.MAX_TOWER_SLOTS:
		warns.append("⚠ 보유 중인 미장착 커스텀 포탑(%d개)과 빈 슬롯이 있습니다. [성벽] 탭에서 장착하세요." % unequipped_towers)
	if crit_cnt > 0 or exh_cnt > 0:
		warns.append("⚠ 중상(%d)·탈진(%d) 영웅은 디펜스 배치에서 제외됩니다. [여관] 일괄 치료/휴식을 권장합니다." % [crit_cnt, exh_cnt])

	if warns.is_empty():
		lines.append("\n✓ 모든 방어 전력이 정비되었습니다. 성벽 방어전으로 출격할 준비가 완료되었습니다!")
		_defense_deploy_summary_label.modulate = Color(0.84, 0.96, 0.88)
	else:
		lines.append("\n[출격 전 주의사항]\n" + "\n".join(warns))
		_defense_deploy_summary_label.modulate = Color(1.0, 0.86, 0.68)

	_defense_deploy_summary_label.text = "\n".join(lines)
	_defense_deploy_overlay.visible = true


func _on_defense_deploy_confirm_pressed() -> void:
	if _defense_deploy_overlay != null:
		_defense_deploy_overlay.visible = false
	ready_for_next_phase.emit()
	if GlobalData.current_phase == GlobalData.GamePhase.TOWN:
		TimeManager.advance_phase()


# ==========================================
# 탭 1: 보유 영웅 관리 (등급/속성 필터 · 정렬 지원)
# ==========================================
func _rarity_sort_rank(rarity: String) -> int:
	match DataManager.normalize_rarity(rarity):
		"SSR":
			return 4
		"SR":
			return 3
		"R":
			return 2
		_:
			return 1


func _build_hero_roster_filter_ui() -> void:
	if hero_roster_list == null:
		return
	var parent_vb: Node = hero_roster_list.get_parent()
	if parent_vb == null or not (parent_vb is VBoxContainer) or parent_vb.has_node("HeroRosterFilterVBox"):
		return

	var filter_vb := VBoxContainer.new()
	filter_vb.name = "HeroRosterFilterVBox"
	filter_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	filter_vb.add_theme_constant_override("separation", 4)

	var row1 := HBoxContainer.new()
	row1.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row1.add_theme_constant_override("separation", 4)
	filter_vb.add_child(row1)

	_hero_rarity_option = OptionButton.new()
	_hero_rarity_option.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_hero_rarity_option.custom_minimum_size = Vector2(0, 28)
	_hero_rarity_option.add_theme_font_size_override("font_size", 11)
	for r_opt in [["ALL", "등급: 전체"], ["SSR", "등급: SSR"], ["SR", "등급: SR"], ["R", "등급: R"], ["N", "등급: N"]]:
		_hero_rarity_option.add_item(str(r_opt[1]))
		_hero_rarity_option.set_item_metadata(_hero_rarity_option.item_count - 1, str(r_opt[0]))
	_hero_rarity_option.item_selected.connect(func(idx: int) -> void:
		_hero_rarity_filter = str(_hero_rarity_option.get_item_metadata(idx))
		_refresh_hero_roster_tab()
	)
	row1.add_child(_hero_rarity_option)

	_hero_element_option = OptionButton.new()
	_hero_element_option.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_hero_element_option.custom_minimum_size = Vector2(0, 28)
	_hero_element_option.add_theme_font_size_override("font_size", 11)
	_hero_element_option.add_item("속성: 전체")
	_hero_element_option.set_item_metadata(0, "ALL")
	for el in DataManager.elements:
		var eid: String = str(el.get("id", ""))
		var ename: String = str(el.get("name", eid))
		if not eid.is_empty():
			_hero_element_option.add_item("속성: " + ename)
			_hero_element_option.set_item_metadata(_hero_element_option.item_count - 1, eid)
	_hero_element_option.item_selected.connect(func(idx: int) -> void:
		_hero_element_filter = str(_hero_element_option.get_item_metadata(idx))
		_refresh_hero_roster_tab()
	)
	row1.add_child(_hero_element_option)

	_hero_sort_option = OptionButton.new()
	_hero_sort_option.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_hero_sort_option.custom_minimum_size = Vector2(0, 28)
	_hero_sort_option.add_theme_font_size_override("font_size", 11)
	for s_opt in [
		["DEFAULT", "정렬: 기본순"],
		["LEVEL_DESC", "정렬: 레벨 높은순"],
		["POWER_DESC", "정렬: 전투력 높은순"],
		["RARITY_DESC", "정렬: 등급 높은순"],
		["FATIGUE_ASC", "정렬: 피로도 낮은순"],
	]:
		_hero_sort_option.add_item(str(s_opt[1]))
		_hero_sort_option.set_item_metadata(_hero_sort_option.item_count - 1, str(s_opt[0]))
	_hero_sort_option.item_selected.connect(func(idx: int) -> void:
		_hero_sort_mode = str(_hero_sort_option.get_item_metadata(idx))
		_refresh_hero_roster_tab()
	)
	filter_vb.add_child(_hero_sort_option)

	parent_vb.add_child(filter_vb)
	parent_vb.move_child(filter_vb, hero_roster_list.get_index())


func _get_filtered_sorted_hero_roster() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for h in GlobalData.hero_roster:
		var r: String = DataManager.normalize_rarity(h.get("rarity", "N"))
		if _hero_rarity_filter != "ALL" and r != _hero_rarity_filter:
			continue
		var el: String = str(h.get("element", "")).strip_edges().to_upper()
		if _hero_element_filter != "ALL" and el != _hero_element_filter:
			continue
		out.append(h)

	match _hero_sort_mode:
		"LEVEL_DESC":
			out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
				var la: int = int(a.get("level", 1))
				var lb: int = int(b.get("level", 1))
				if la != lb:
					return la > lb
				return GlobalData.compute_hero_combat_power(a) > GlobalData.compute_hero_combat_power(b)
			)
		"POWER_DESC":
			out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
				return GlobalData.compute_hero_combat_power(a) > GlobalData.compute_hero_combat_power(b)
			)
		"RARITY_DESC":
			out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
				var ra: int = _rarity_sort_rank(str(a.get("rarity", "N")))
				var rb: int = _rarity_sort_rank(str(b.get("rarity", "N")))
				if ra != rb:
					return ra > rb
				return int(a.get("level", 1)) > int(b.get("level", 1))
			)
		"FATIGUE_ASC":
			out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
				var fa: int = int(a.get("fatigue", 0))
				var fb: int = int(b.get("fatigue", 0))
				if fa != fb:
					return fa < fb
				return GlobalData.compute_hero_combat_power(a) > GlobalData.compute_hero_combat_power(b)
			)
	return out


func _refresh_hero_roster_tab() -> void:
	var all_cnt: int = GlobalData.hero_roster.size()
	var roster: Array[Dictionary] = _get_filtered_sorted_hero_roster()
	if roster.size() == all_cnt:
		hero_count_label.text = "보유 영웅 (%d명)" % all_cnt
	else:
		hero_count_label.text = "보유 영웅 (%d/%d명)" % [roster.size(), all_cnt]

	hero_roster_list.clear()
	var selected_idx: int = -1
	for i in range(roster.size()):
		var hero: Dictionary = roster[i]
		var uid: int = int(hero.get("uid", -1))
		var hp: int = int(hero.get("hp", 0))
		var max_hp: int = roundi(GlobalData.get_effective_stat(hero, "max_hp"))
		var elem_name: String = DataManager.get_element_name(str(hero.get("element", "")))
		var state_str: String = ""
		if GlobalData.is_hero_critically_injured(hero):
			state_str = " [중상]"
		elif hp <= 0:
			state_str = " [전투불능]"
		elif hp < max_hp:
			state_str = " [부상]"
		var fatigue_val: int = int(hero.get("fatigue", 0))
		if GlobalData.is_hero_exhausted(hero):
			state_str += " [탈진]"
		elif GlobalData.is_hero_tired(hero):
			state_str += " [지침]"
		if GlobalData.is_hero_resting_today(hero):
			state_str += " [휴식중]"

		var rarity: String = DataManager.normalize_rarity(hero.get("rarity", "N"))
		var race_name: String = GlobalData.get_hero_race_name(hero)
		var is_named: bool = bool(hero.get("is_named", false))
		var named_prefix: String = "★" if is_named else ""
		var title_str: String = " «%s»" % str(hero.get("named_title", "")) if is_named and not str(hero.get("named_title", "")).is_empty() else ""
		var cp_tag: String = " | 전투력 %d" % GlobalData.compute_hero_combat_power(hero) if _hero_sort_mode == "POWER_DESC" else ""
		var row_text: String = "%s[%s][Lv.%d] %s%s [%s] (%s | %s) HP %d/%d | 피로 %d%%%s%s" % [
			named_prefix,
			rarity,
			int(hero.get("level", 1)),
			str(hero.get("name", "영웅")),
			title_str,
			race_name,
			str(hero.get("job_class", "근접딜러")),
			elem_name,
			hp,
			max_hp,
			fatigue_val,
			cp_tag,
			state_str,
		]
		hero_roster_list.add_item(row_text)
		hero_roster_list.set_item_icon(i, AssetManager.get_hero_portrait(hero))
		hero_roster_list.set_item_metadata(i, uid)
		if uid == _selected_hero_uid:
			selected_idx = i

	if selected_idx == -1 and not roster.is_empty():
		selected_idx = 0
		_selected_hero_uid = int(roster[0].get("uid", -1))

	if selected_idx >= 0:
		hero_roster_list.select(selected_idx)
		_display_hero_detail(roster[selected_idx])
	else:
		_display_empty_hero_detail()


func _on_hero_selected(index: int) -> void:
	if index < 0 or index >= hero_roster_list.item_count:
		return
	var uid: int = int(hero_roster_list.get_item_metadata(index))
	var hero: Dictionary = GlobalData.get_hero_by_uid(uid)
	if hero.is_empty():
		return
	_selected_hero_uid = uid
	hero_action_status_label.text = ""
	_display_hero_detail(hero)
	_refresh_party_formation_ui()


func _build_temperament_ui() -> void:
	var body_vb: VBoxContainer = hero_detail_body_vbox
	if body_vb != null:
		# 1) 상시 노출: 기질 1줄 요약 (이름/후유증 유무만 간결히)
		_temp_compact_label = Label.new()
		_temp_compact_label.name = "HeroTempCompactLabel"
		_temp_compact_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_temp_compact_label.mouse_filter = Control.MOUSE_FILTER_PASS
		_temp_compact_label.add_theme_font_size_override("font_size", 12)
		_temp_compact_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_temp_compact_label.modulate = Color(0.84, 0.90, 0.98)
		body_vb.add_child(_temp_compact_label)
		body_vb.move_child(_temp_compact_label, hero_stats_label.get_index() + 1)

		# 2) 접이식 토글 버튼 ([상세 스탯·기질 조건 펼치기 ▼])
		_hero_detail_toggle_btn = Button.new()
		_hero_detail_toggle_btn.name = "HeroExtraDetailToggleButton"
		_hero_detail_toggle_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_hero_detail_toggle_btn.custom_minimum_size = Vector2(0, 32)
		_hero_detail_toggle_btn.add_theme_font_size_override("font_size", 12)
		_hero_detail_toggle_btn.text = "상세 스탯·기질 조건 펼치기 ▼"
		AssetManager.style_cta_button(_hero_detail_toggle_btn, "slate", 6)
		_hero_detail_toggle_btn.pressed.connect(_on_hero_detail_toggle_pressed)
		body_vb.add_child(_hero_detail_toggle_btn)

		# 3) 접이식 상세 영역 (기본 접힘)
		_hero_extra_detail_panel = PanelContainer.new()
		_hero_extra_detail_panel.name = "HeroExtraDetailPanel"
		_hero_extra_detail_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_hero_extra_detail_panel.visible = _hero_extra_expanded
		_hero_extra_detail_panel.add_theme_stylebox_override(
			"panel",
			AssetManager.make_panel_style(Color(0.07, 0.09, 0.14, 0.94), Color(0.34, 0.44, 0.64, 0.72), 8, 1, 10)
		)
		var extra_vb := VBoxContainer.new()
		extra_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		extra_vb.add_theme_constant_override("separation", 6)
		_hero_extra_detail_panel.add_child(extra_vb)

		_hero_extra_stats_label = Label.new()
		_hero_extra_stats_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_hero_extra_stats_label.add_theme_font_size_override("font_size", 12)
		_hero_extra_stats_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_hero_extra_stats_label.modulate = Color(0.84, 0.92, 1.0)
		extra_vb.add_child(_hero_extra_stats_label)

		_hero_extra_trait_label = Label.new()
		_hero_extra_trait_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_hero_extra_trait_label.add_theme_font_size_override("font_size", 12)
		_hero_extra_trait_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_hero_extra_trait_label.modulate = Color(0.92, 0.88, 0.74)
		extra_vb.add_child(_hero_extra_trait_label)

		_temperament_panel = PanelContainer.new()
		_temperament_panel.name = "HeroTemperamentsPanel"
		_temperament_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_temperament_panel.add_theme_stylebox_override(
			"panel",
			AssetManager.make_panel_style(Color(0.08, 0.10, 0.16, 0.92), Color(0.32, 0.42, 0.62, 0.65), 6, 1, 8)
		)
		var tvbox := VBoxContainer.new()
		tvbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tvbox.add_theme_constant_override("separation", 3)
		_temperament_panel.add_child(tvbox)

		_temp_general_label = Label.new()
		_temp_general_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_temp_general_label.add_theme_font_size_override("font_size", 12)
		_temp_general_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_temp_general_label.modulate = Color(0.95, 0.86, 0.52)
		tvbox.add_child(_temp_general_label)

		_temp_veteran_label = Label.new()
		_temp_veteran_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_temp_veteran_label.add_theme_font_size_override("font_size", 12)
		_temp_veteran_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_temp_veteran_label.modulate = Color(0.58, 0.94, 0.68)
		tvbox.add_child(_temp_veteran_label)

		_temp_vet_progress_label = Label.new()
		_temp_vet_progress_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_temp_vet_progress_label.add_theme_font_size_override("font_size", 11)
		_temp_vet_progress_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_temp_vet_progress_label.modulate = Color(0.68, 0.78, 0.86)
		tvbox.add_child(_temp_vet_progress_label)

		_temp_negative_label = Label.new()
		_temp_negative_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_temp_negative_label.add_theme_font_size_override("font_size", 12)
		_temp_negative_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_temp_negative_label.modulate = Color(1.0, 0.50, 0.46)
		tvbox.add_child(_temp_negative_label)

		_temp_summary_label = Label.new()
		_temp_summary_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_temp_summary_label.add_theme_font_size_override("font_size", 11)
		_temp_summary_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_temp_summary_label.modulate = Color(0.75, 0.86, 1.0)
		tvbox.add_child(_temp_summary_label)

		extra_vb.add_child(_temperament_panel)

		_hero_extra_skills_label = Label.new()
		_hero_extra_skills_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_hero_extra_skills_label.add_theme_font_size_override("font_size", 11)
		_hero_extra_skills_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_hero_extra_skills_label.modulate = Color(0.82, 0.88, 0.96)
		extra_vb.add_child(_hero_extra_skills_label)

		body_vb.add_child(_hero_extra_detail_panel)

	var action_parent: Control = hero_heal_button.get_parent()
	if action_parent != null:
		hero_cure_trauma_button = Button.new()
		hero_cure_trauma_button.name = "HeroCureTraumaButton"
		hero_cure_trauma_button.custom_minimum_size = Vector2(0, 42)
		hero_cure_trauma_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		hero_cure_trauma_button.add_theme_font_size_override("font_size", 12)
		hero_cure_trauma_button.pressed.connect(_on_hero_cure_trauma_pressed)
		action_parent.add_child(hero_cure_trauma_button)
		action_parent.move_child(hero_cure_trauma_button, hero_heal_button.get_index() + 1)

		var detail_vbox: Control = action_parent.get_parent()
		if detail_vbox != null:
			var adv_row := HBoxContainer.new()
			adv_row.name = "HeroAdvActionRow"
			adv_row.add_theme_constant_override("separation", 8)

			hero_promote_button = Button.new()
			hero_promote_button.name = "HeroPromoteButton"
			hero_promote_button.custom_minimum_size = Vector2(0, 38)
			hero_promote_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			hero_promote_button.add_theme_font_size_override("font_size", 12)
			hero_promote_button.pressed.connect(_on_hero_promote_pressed)
			adv_row.add_child(hero_promote_button)

			hero_auto_equip_button = Button.new()
			hero_auto_equip_button.name = "HeroAutoEquipButton"
			hero_auto_equip_button.custom_minimum_size = Vector2(0, 38)
			hero_auto_equip_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			hero_auto_equip_button.add_theme_font_size_override("font_size", 12)
			hero_auto_equip_button.text = "추천 장비 장착"
			hero_auto_equip_button.pressed.connect(_on_hero_auto_equip_pressed)
			adv_row.add_child(hero_auto_equip_button)

			hero_swap_equip_button = Button.new()
			hero_swap_equip_button.name = "HeroSwapEquipButton"
			hero_swap_equip_button.custom_minimum_size = Vector2(0, 38)
			hero_swap_equip_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			hero_swap_equip_button.add_theme_font_size_override("font_size", 12)
			hero_swap_equip_button.text = "⇄ 장비 스왑"
			AssetManager.style_cta_button(hero_swap_equip_button, "azure", 6)
			hero_swap_equip_button.pressed.connect(_on_hero_swap_equip_pressed)
			adv_row.add_child(hero_swap_equip_button)

			detail_vbox.add_child(adv_row)
			detail_vbox.move_child(adv_row, action_parent.get_index() + 1)


func _on_hero_detail_toggle_pressed() -> void:
	_hero_extra_expanded = not _hero_extra_expanded
	if _hero_extra_detail_panel != null:
		_hero_extra_detail_panel.visible = _hero_extra_expanded
	if _hero_detail_toggle_btn != null:
		_hero_detail_toggle_btn.text = "상세 스탯·기질 조건 접기 ▲" if _hero_extra_expanded else "상세 스탯·기질 조건 펼치기 ▼"


func _on_hero_detail_popup_pressed() -> void:
	var hero: Dictionary = GlobalData.get_hero_by_uid(_selected_hero_uid)
	if hero.is_empty():
		return
	GlobalData.show_hero_detail_popup(hero, false)


func _format_temperament_names_only(temp_ids: Array[String]) -> String:
	if temp_ids.is_empty():
		return ""
	var parts: PackedStringArray = []
	for tid in temp_ids:
		var info: Dictionary = GlobalData.get_temperament_info(tid)
		if info.is_empty():
			continue
		var cat: String = str(info.get("category", ""))
		var star: String = "★" if cat == "POSITIVE" else ""
		parts.append("%s%s" % [star, str(info.get("name", tid))])
	return ", ".join(parts)


func _format_temperament_entries(temp_ids: Array[String], hero_ctx: Dictionary = {}) -> String:
	if temp_ids.is_empty():
		return ""
	var parts: PackedStringArray = []
	for tid in temp_ids:
		var info: Dictionary = GlobalData.get_temperament_info(tid)
		if info.is_empty():
			continue
		var cat: String = str(info.get("category", ""))
		var star: String = "★" if cat == "POSITIVE" else ""
		var origin_tag: String = ""
		if not hero_ctx.is_empty():
			origin_tag = "[후천]" if GlobalData.is_hero_temperament_curable(hero_ctx, tid) else "[선천]"
		parts.append("%s%s%s (%s)" % [origin_tag, star, str(info.get("name", tid)), str(info.get("summary", ""))])
	return "  /  ".join(parts)


func _format_skill_compact(slot_label: String, skill_id: String, fallback_name: String = "") -> String:
	var skill: Dictionary = DataManager.get_skill(skill_id) if not skill_id.is_empty() else {}
	if not skill.is_empty():
		var d_type: String = DataManager.get_skill_damage_type(skill)
		var sk_elem: String = DataManager.normalize_element_id(skill.get("element", "NONE"), true)
		var elem_tag: String = "%s · " % DataManager.get_element_badge_text(sk_elem) if sk_elem != "NONE" else ""
		var mp_cost: int = DataManager.get_skill_mana_cost(skill)
		var mp_str: String = "MP %d · " % mp_cost if mp_cost > 0 else ""
		return "[%s] %s (%s%s | %sCD %d턴)" % [
			slot_label,
			str(skill.get("name", skill_id)),
			elem_tag,
			d_type,
			mp_str,
			int(skill.get("cooldown", 1)),
		]
	if not fallback_name.is_empty():
		return "[%s] %s" % [slot_label, fallback_name]
	return "[%s] 미장착" % slot_label


func _build_hero_full_dossier_text(hero: Dictionary) -> String:
	var lines: PackedStringArray = []
	var rarity: String = DataManager.normalize_rarity(hero.get("rarity", "N"))
	var elem_name: String = DataManager.get_element_name(str(hero.get("element", "FIRE")))
	var t_info: Dictionary = GlobalData.get_hero_trait_summary(hero)
	var cur_exp: int = int(hero.get("exp", 0))
	var max_exp: int = int(hero.get("max_exp", GlobalData.get_required_exp_for_level(int(hero.get("level", 1)))))
	lines.append("■ 기본 정보")
	lines.append("• [%s] %s (Lv.%d · EXP %d/%d)  |  속성: %s" % [
		rarity, str(hero.get("name", "영웅")), int(hero.get("level", 1)), cur_exp, max_exp, elem_name
	])
	lines.append("• 병과: %s · %s - %s  |  배치: 오펜스 %s / 디펜스 %s" % [
		str(t_info["role_category"]), str(t_info["class_group"]), str(t_info["sub_class"]),
		str(hero.get("offense_rank", "전열")), str(hero.get("defense_zone", "성벽밖"))
	])
	if _hero_extra_stats_label != null and not _hero_extra_stats_label.text.is_empty():
		lines.append("\n■ 세부 전투 스탯 · 적성")
		lines.append(_hero_extra_stats_label.text)
	if _hero_extra_trait_label != null and not _hero_extra_trait_label.text.is_empty():
		lines.append("\n■ 병과 · 세부직군 특성")
		lines.append(_hero_extra_trait_label.text)
	if _temperament_panel != null:
		lines.append("\n■ 기질 및 습득 진행도")
		lines.append(_temp_general_label.text)
		lines.append(_temp_veteran_label.text)
		if _temp_vet_progress_label != null and not _temp_vet_progress_label.text.is_empty():
			lines.append(_temp_vet_progress_label.text)
		lines.append(_temp_negative_label.text)
		lines.append(_temp_summary_label.text)
	if _hero_extra_skills_label != null and not _hero_extra_skills_label.text.is_empty():
		lines.append("\n■ 보유 스킬 · 패시브 상세")
		lines.append(_hero_extra_skills_label.text)
	return "\n".join(lines)


func _display_empty_hero_detail() -> void:
	hero_element_swatch.color = Color.GRAY
	hero_rarity_label.text = "[-]"
	hero_rarity_label.modulate = Color.WHITE
	hero_title_label.text = "보유 중인 영웅이 없습니다."
	hero_detail_popup_button.disabled = true
	hero_deployment_label.text = "술집 탭에서 신규 영웅을 영입하세요."
	hero_deployment_label.tooltip_text = ""
	hero_hp_bar.max_value = 100
	hero_hp_bar.value = 0
	hero_hp_label.text = "HP 0/0 · MP 0/0"
	hero_hp_label.tooltip_text = ""
	hero_fatigue_bar.max_value = GlobalData.MAX_FATIGUE
	hero_fatigue_bar.value = 0
	hero_fatigue_label.text = "피로 0/100 [-]"
	hero_fatigue_label.tooltip_text = ""
	hero_fatigue_label.modulate = Color.WHITE
	hero_stats_label.text = "-"
	hero_stats_label.tooltip_text = ""
	if _temp_compact_label != null:
		_temp_compact_label.text = "기질: -"
		_temp_compact_label.tooltip_text = ""
	if _hero_extra_stats_label != null:
		_hero_extra_stats_label.text = ""
	if _hero_extra_trait_label != null:
		_hero_extra_trait_label.text = ""
	if _hero_extra_skills_label != null:
		_hero_extra_skills_label.text = ""
	if _temperament_panel != null:
		_temp_general_label.text = "[고유/일반 기질]: -"
		_temp_veteran_label.text = "[경험·습관 기질 (영구)]: -"
		if _temp_vet_progress_label != null:
			_temp_vet_progress_label.text = ""
		_temp_negative_label.text = "[후유증/부정 기질 (슬롯 외)]: -"
		_temp_summary_label.text = "기질 합산 보정: -"
	skills_header_label.text = "패시브 · 보유 스킬"
	passive_skill_label.visible = true
	passive_skill_label.text = "[패시브] -"
	passive_skill_label.tooltip_text = ""
	active_skill_label.visible = false
	active2_skill_label.visible = false
	ultimate_skill_label.visible = false
	equip_passive_label.visible = false
	equip_weapon_button.text = "무기: (없음)"
	equip_weapon_button.tooltip_text = ""
	equip_weapon_button.disabled = true
	equip_armor_button.text = "방어구: (없음)"
	equip_armor_button.tooltip_text = ""
	equip_armor_button.disabled = true
	equip_accessory_button.text = "장신구: (없음)"
	equip_accessory_button.tooltip_text = ""
	equip_accessory_button.disabled = true
	_refresh_hero_action_buttons()


func _format_skill_line(slot_label: String, skill_id: String, fallback_text: String = "") -> String:
	var skill: Dictionary = DataManager.get_skill(skill_id) if not skill_id.is_empty() else {}
	if not skill.is_empty():
		var eff_parts: PackedStringArray = []
		for eff in skill.get("effects", []):
			var e_label: String = StatusEffectManager.get_effect_label(str(eff.get("effect_type", "")))
			eff_parts.append("%s(×%.2f)" % [e_label, float(eff.get("multiplier", 1.0))])
		var d_type: String = DataManager.get_skill_damage_type(skill)
		var mp_cost: int = DataManager.get_skill_mana_cost(skill)
		var req_apts: Dictionary = DataManager.get_skill_required_aptitudes(skill)
		var req_str: String = ""
		if not req_apts.is_empty():
			var r_parts: PackedStringArray = []
			for ak in DataManager.APTITUDE_KEYS:
				if int(req_apts.get(ak, 0)) > 0:
					r_parts.append("%s%d" % [DataManager.get_aptitude_label(ak), int(req_apts[ak])])
			if not r_parts.is_empty():
				req_str = " | 요구:%s" % "/".join(r_parts)
		var mp_str: String = "MP %d | " % mp_cost if mp_cost > 0 else ""
		return "[%s] %s [%s | %sCD %d턴%s]: %s [%s]" % [
			slot_label,
			str(skill.get("name", skill_id)),
			d_type,
			mp_str,
			int(skill.get("cooldown", 1)),
			req_str,
			str(skill.get("description", "")),
			", ".join(eff_parts),
		]
	if not fallback_text.is_empty():
		return "[%s] %s" % [slot_label, fallback_text]
	return "[%s] 미장착" % slot_label


func _display_hero_detail(hero: Dictionary) -> void:
	AssetManager.update_hero_portrait(_hero_portrait_frame, hero)
	hero_detail_popup_button.disabled = false
	var elem_id: String = str(hero.get("element", "FIRE"))
	var elem_name: String = DataManager.get_element_name(elem_id)
	hero_element_swatch.color = DataManager.get_element_color(elem_id)

	var rarity: String = DataManager.normalize_rarity(hero.get("rarity", "N"))
	hero_rarity_label.text = "[★%s]" % rarity if bool(hero.get("is_named", false)) else "[%s]" % rarity
	hero_rarity_label.modulate = DataManager.get_rarity_color(rarity)

	var is_named: bool = bool(hero.get("is_named", false))
	var named_title: String = str(hero.get("named_title", ""))
	var t_info: Dictionary = GlobalData.get_hero_trait_summary(hero)
	var cur_exp: int = int(hero.get("exp", 0))
	var max_exp: int = int(hero.get("max_exp", GlobalData.get_required_exp_for_level(int(hero.get("level", 1)))))
	var race_name: String = GlobalData.get_hero_race_name(hero)
	var race_data: Dictionary = GlobalData.get_hero_race_data(hero)
	# 상시 노출 1: [등급/Lv] 이름 [종족] · 병과
	hero_title_label.text = "[Lv.%d] %s [%s] · %s (%s)" % [
		int(hero.get("level", 1)),
		str(hero.get("name", "영웅")),
		race_name,
		str(t_info["sub_class"]),
		str(t_info["role_category"]),
	]
	hero_title_label.tooltip_text = "종족: %s (▲ %s / ▼ %s)\n경험치: %d / %d%s\n병과 계통: %s · %s - %s" % [
		race_name,
		str(race_data.get("pros_text", "없음")),
		str(race_data.get("cons_text", "없음")),
		cur_exp,
		max_exp,
		"  |  이명: «%s»" % named_title if is_named and not named_title.is_empty() else "",
		str(t_info["role_category"]),
		str(t_info["class_group"]),
		str(t_info["sub_class"]),
	]

	var sig_id: String = str(hero.get("signature_equip_id", ""))
	var sig_note_short: String = ""
	var sig_note_full: String = ""
	if not sig_id.is_empty():
		var sig_tpl: Dictionary = DataManager.get_equipment(sig_id)
		var sig_name: String = str(sig_tpl.get("name", sig_id)) if not sig_tpl.is_empty() else sig_id
		var sig_active: bool = false
		for eq_tpl in GlobalData.get_hero_equipped_templates(hero):
			if GlobalData.is_signature_resonance_active(hero, eq_tpl):
				sig_active = true
				break
		sig_note_short = "  ·  ★공명 활성" if sig_active else "  ·  전용[%s]" % sig_name
		sig_note_full = "★전용장비 [%s]: %s" % [sig_name, "공명 활성!" if sig_active else "미장착"]

	var lore_str: String = str(hero.get("lore", ""))
	var lore_line: String = "\n• 서사: " + lore_str if is_named and not lore_str.is_empty() else ""
	var trait_lines: String = "• 병과 특성 [%s - %s]: %s\n• 세부직군 [%s - %s]: %s%s%s" % [
		str(t_info["class_group"]),
		str(t_info["class_trait_name"]),
		str(t_info["class_trait_desc"]),
		str(t_info["sub_class"]),
		str(t_info["sub_trait_label"]),
		str(t_info["sub_trait_desc"]),
		("\n• " + sig_note_full) if not sig_note_full.is_empty() else "",
		lore_line,
	]
	# 상시 노출 2: 속성 · 배치 1줄 요약 (병과 장문·로어는 접이식/툴팁으로 분리)
	hero_deployment_label.text = "속성: %s  ·  오펜스: %s  ·  디펜스: %s%s" % [
		elem_name,
		str(hero.get("offense_rank", "전열")),
		str(hero.get("defense_zone", "성벽밖")),
		sig_note_short,
	]
	hero_deployment_label.tooltip_text = trait_lines
	if _hero_extra_trait_label != null:
		_hero_extra_trait_label.text = trait_lines

	# 상시 노출 3: HP / MP / 피로도
	var hp: int = int(hero.get("hp", 0))
	var max_hp: int = maxi(1, roundi(GlobalData.get_effective_stat(hero, "max_hp")))
	var max_mp: int = maxi(0, roundi(GlobalData.get_effective_stat(hero, "max_mana")))
	var cur_mp: int = clampi(int(hero.get("mana", max_mp)), 0, maxi(1, max_mp))
	var mp_reg: int = roundi(GlobalData.get_effective_stat(hero, "mana_regen"))
	hero_hp_bar.max_value = max_hp
	hero_hp_bar.value = hp
	if GlobalData.is_hero_critically_injured(hero):
		hero_hp_label.text = "HP %d/%d · MP %d/%d [중상]" % [hp, max_hp, cur_mp, max_mp]
		hero_hp_label.modulate = Color(1.0, 0.42, 0.42)
		hero_hp_label.tooltip_text = "중상 상태: 출정·훈련 불가 및 치료비 2배 적용\n마나 재생: 매 턴 +%d" % mp_reg
	else:
		hero_hp_label.text = "HP %d/%d · MP %d/%d" % [hp, max_hp, cur_mp, max_mp]
		hero_hp_label.modulate = Color.WHITE
		hero_hp_label.tooltip_text = "체력 %d/%d  |  마나(MP) %d/%d (매 턴 재생 +%d)" % [hp, max_hp, cur_mp, max_mp, mp_reg]

	var fatigue_val: int = int(hero.get("fatigue", 0))
	var f_state: String = GlobalData.get_hero_fatigue_state_label(hero)
	var f_costs: Dictionary = DataManager.get_class_fatigue_costs(str(hero.get("job_class", "")))
	hero_fatigue_bar.max_value = GlobalData.MAX_FATIGUE
	hero_fatigue_bar.value = fatigue_val
	hero_fatigue_label.text = "피로 %d/%d [%s]" % [fatigue_val, GlobalData.MAX_FATIGUE, f_state]
	hero_fatigue_label.tooltip_text = "직군 피로 소모: 이동 +%d / 전투 +%d\n80 이상 [지침]: ATK·SPD -15%% | 100 [탈진]: 출정 불가" % [
		int(f_costs.get("move", 4)), int(f_costs.get("battle", 10))
	]
	if GlobalData.is_hero_exhausted(hero):
		hero_fatigue_label.modulate = Color(1.0, 0.35, 0.35)
		hero_fatigue_bar.modulate = Color(1.0, 0.35, 0.35)
	elif GlobalData.is_hero_tired(hero):
		hero_fatigue_label.modulate = Color(1.0, 0.72, 0.30)
		hero_fatigue_bar.modulate = Color(1.0, 0.72, 0.30)
	else:
		hero_fatigue_label.modulate = Color(0.68, 0.92, 1.0)
		hero_fatigue_bar.modulate = Color(0.45, 0.85, 1.0)

	# 상시 노출 4: 핵심 4대 스탯 (ATK / DEF / HEAL / SPD) 1줄 요약
	var eff_ad: int = roundi(GlobalData.get_effective_stat(hero, "ad"))
	var eff_ap: int = roundi(GlobalData.get_effective_stat(hero, "ap"))
	var eff_atk_main: int = maxi(eff_ad, eff_ap)
	var eff_def: int = roundi(GlobalData.get_effective_stat(hero, "def"))
	var eff_heal: int = roundi(GlobalData.get_effective_stat(hero, "heal_power"))
	var eff_spd: int = roundi(GlobalData.get_effective_stat(hero, "speed"))
	var eff_dmg_bonus: float = GlobalData.get_effective_stat(hero, "dmg_bonus") * 100.0
	var eff_crit_rate: float = GlobalData.get_effective_stat(hero, "crit_rate") * 100.0
	var eff_crit_dmg: float = GlobalData.get_effective_stat(hero, "crit_dmg") * 100.0
	var eff_armor_pen: float = GlobalData.get_effective_stat(hero, "armor_pen") * 100.0
	var eff_final_mult: float = GlobalData.get_effective_stat(hero, "final_dmg_mult")
	var apt_line: String = GlobalData.format_hero_aptitudes_summary(hero)

	var detailed_stats_text: String = (
		"물리(AD) %d  |  마법(AP) %d  |  방어(DEF) %d  |  치유(HEAL) %d  |  속도(SPD) %d\n"
		+ "피해증가 +%.0f%%  |  치명타 %.0f%% (×%.0f%%)  |  방관 %.0f%%  |  최종배율 ×%.2f\n"
		+ "EXP %d/%d  |  전투 적성: %s"
	) % [
		eff_ad, eff_ap, eff_def, eff_heal, eff_spd,
		eff_dmg_bonus, eff_crit_rate, eff_crit_dmg, eff_armor_pen, eff_final_mult,
		cur_exp, max_exp, apt_line,
	]
	hero_stats_label.text = "ATK %d (AD %d/AP %d)  ·  DEF %d  ·  HEAL %d  ·  SPD %d" % [
		eff_atk_main, eff_ad, eff_ap, eff_def, eff_heal, eff_spd
	]
	hero_stats_label.tooltip_text = detailed_stats_text
	if _hero_extra_stats_label != null:
		_hero_extra_stats_label.text = detailed_stats_text

	# 기질 정보: 상시 영역엔 이름만 1줄 요약, 세부 조건·진행도 카운트는 접이식 패널로 분리
	var grouped_t: Dictionary = GlobalData.get_hero_temperaments_by_category(hero)
	var gen_ids: Array[String] = grouped_t["general"]
	var vet_ids: Array[String] = grouped_t["veteran"]
	var neg_ids: Array[String] = grouped_t["negative"]
	if _temp_compact_label != null:
		var tag_parts: PackedStringArray = []
		var gen_names: String = _format_temperament_names_only(gen_ids)
		var vet_names: String = _format_temperament_names_only(vet_ids)
		var neg_names: String = _format_temperament_names_only(neg_ids)
		if not gen_names.is_empty():
			tag_parts.append(gen_names)
		if not vet_names.is_empty():
			tag_parts.append("경험:" + vet_names)
		if not neg_names.is_empty():
			tag_parts.append("⚠후유증:" + neg_names)
		_temp_compact_label.text = "기질: %s" % ("  |  ".join(tag_parts) if not tag_parts.is_empty() else "없음")
		_temp_compact_label.modulate = Color(1.0, 0.62, 0.56) if not neg_ids.is_empty() else Color(0.84, 0.90, 0.98)
		_temp_compact_label.tooltip_text = "기질 종합 보정: %s\n(세부 조건과 경험 기질 진행도는 아래 펼치기 또는 ⓘ 상세 정보 확인)" % GlobalData.format_temperament_summary_text(hero)

	if _temperament_panel != null:
		var is_locked_t: bool = bool(hero.get("lock_general_temperaments", false))
		var gen_header: String = "[고유/일반 기질 (고정)]" if is_locked_t else "[고유/일반 기질 (%d/%d)]" % [gen_ids.size(), GlobalData.MAX_GENERAL_TEMPERAMENTS]
		var gen_body: String = _format_temperament_entries(gen_ids, hero)
		_temp_general_label.text = "%s: %s" % [gen_header, gen_body if not gen_body.is_empty() else "없음"]
		_temp_general_label.modulate = Color(1.0, 0.88, 0.42) if is_locked_t else Color(0.70, 0.90, 1.0)

		var vet_body: String = _format_temperament_entries(vet_ids, hero)
		_temp_veteran_label.text = "[경험·습관 기질 (후천 %d/%d)]: %s" % [
			vet_ids.size(),
			GlobalData.MAX_VETERAN_TEMPERAMENTS,
			vet_body if not vet_body.is_empty() else "아직 없음 (전투·방어·탐사로 자연 습득)",
		]
		if _temp_vet_progress_label != null:
			var vet_prog: Array[Dictionary] = GlobalData.get_veteran_temperament_progress(hero)
			var pending_parts: PackedStringArray = []
			for vp in vet_prog:
				if not bool(vp.get("unlocked", false)):
					pending_parts.append("%s(%s)" % [str(vp.get("name", "")), str(vp.get("progress_text", ""))])
			if vet_ids.size() >= GlobalData.MAX_VETERAN_TEMPERAMENTS:
				_temp_vet_progress_label.text = "└ 경험 기질 상한(%d/%d)에 도달했습니다. (기질 치료로 교체 여지 확보 가능)" % [vet_ids.size(), GlobalData.MAX_VETERAN_TEMPERAMENTS]
			elif pending_parts.is_empty():
				_temp_vet_progress_label.text = "└ 습득 가능한 모든 경험·습관 기질을 해금했습니다!"
			else:
				_temp_vet_progress_label.text = "└ 미해금 습관 진행도: " + " | ".join(pending_parts)

		var neg_body: String = _format_temperament_entries(neg_ids, hero)
		_temp_negative_label.text = "[부정·후유증 기질 (%d개)]: %s" % [
			neg_ids.size(),
			neg_body if not neg_body.is_empty() else "없음 (건강함)",
		]
		_temp_negative_label.modulate = Color(1.0, 0.48, 0.44) if not neg_ids.is_empty() else Color(0.68, 0.74, 0.78)

		_temp_summary_label.text = "기질 종합 보정: %s" % GlobalData.format_temperament_summary_text(hero)

	_refresh_hero_equip_slot_buttons(hero)

	# 상시 노출 5: 보유 패시브 / 스킬명 간결 표시 (풀 설명과 배율 공식은 호버 툴팁 & 접이식 패널로 분리)
	var rules: Dictionary = DataManager.get_skill_slot_rules(rarity, bool(hero.get("is_named", false)))
	skills_header_label.text = "패시브 · 보유 스킬 [%s등급] (호버: 상세 효과)" % rarity

	var full_skill_lines: PackedStringArray = []
	passive_skill_label.visible = bool(rules["passive"])
	var p_name: String = str(hero.get("passive_name", "기본 소양"))
	var p_desc: String = str(hero.get("passive_desc", "-"))
	passive_skill_label.text = "[패시브] %s" % p_name
	passive_skill_label.tooltip_text = "[패시브] %s\n%s" % [p_name, p_desc]
	if passive_skill_label.visible:
		full_skill_lines.append("[패시브] %s: %s" % [p_name, p_desc])

	active_skill_label.visible = bool(rules["active1"])
	if active_skill_label.visible:
		var s1_id: String = str(hero.get("skill_id", ""))
		var s1_full: String = _format_skill_line("액티브 1", s1_id, str(hero.get("skill_description", "")))
		active_skill_label.text = _format_skill_compact("액티브 1", s1_id, str(hero.get("skill_description", "")))
		active_skill_label.tooltip_text = s1_full
		full_skill_lines.append(s1_full)

	active2_skill_label.visible = bool(rules["active2"])
	if active2_skill_label.visible:
		var mentor_by: String = str(hero.get("skill2_mentor", "")).strip_edges()
		var s2_tag: String = "액티브 2·%s" % mentor_by if not mentor_by.is_empty() else "액티브 2"
		var s2_id: String = str(hero.get("skill2_id", ""))
		var s2_full: String = _format_skill_line(s2_tag, s2_id)
		active2_skill_label.text = _format_skill_compact(s2_tag, s2_id)
		active2_skill_label.tooltip_text = s2_full
		full_skill_lines.append(s2_full)

	ultimate_skill_label.visible = bool(rules["ultimate"])
	if ultimate_skill_label.visible:
		var ult_id: String = str(hero.get("ultimate_id", ""))
		var ult_name: String = str(hero.get("ultimate_name", "궁극기"))
		var ult_fallback: String = "%s: %s" % [ult_name, str(hero.get("ultimate_desc", "-"))]
		var ult_full: String = _format_skill_line("궁극기", ult_id, ult_fallback)
		ultimate_skill_label.text = _format_skill_compact("궁극기", ult_id, ult_name)
		ultimate_skill_label.tooltip_text = ult_full
		full_skill_lines.append(ult_full)

	var eq_passives: Array[Dictionary] = GlobalData.get_hero_equipment_passives(hero)
	if eq_passives.is_empty():
		equip_passive_label.visible = false
		equip_passive_label.tooltip_text = ""
	else:
		var ep_short: PackedStringArray = []
		var ep_full: PackedStringArray = []
		for entry in eq_passives:
			var sk: Dictionary = entry["skill"]
			var tag: String = "★공명" if bool(entry.get("is_resonance", false)) else "장비"
			ep_short.append("[%s] %s" % [tag, str(sk.get("name", ""))])
			var ep_line: String = "[%s · %s] %s: %s" % [
				tag,
				str(entry["equipment_name"]),
				str(sk.get("name", "")),
				str(sk.get("description", "")),
			]
			ep_full.append(ep_line)
			full_skill_lines.append(ep_line)
		equip_passive_label.visible = true
		equip_passive_label.text = "장비 패시브: " + "  ·  ".join(ep_short)
		equip_passive_label.tooltip_text = "\n".join(ep_full)

	if _hero_extra_skills_label != null:
		_hero_extra_skills_label.text = "\n".join(full_skill_lines)

	_refresh_hero_action_buttons()


func _get_hero_heal_cost(hero: Dictionary) -> Dictionary:
	var mult: float = (2.0 if GlobalData.is_hero_critically_injured(hero) else 1.0) * GlobalData.get_hero_inn_heal_cost_mult(hero)
	return {
		"food": maxi(1, roundi(float(HEAL_COST["food"]) * mult)),
		"gold": maxi(1, roundi(float(HEAL_COST["gold"]) * mult)),
	}


func _get_train_cost(hero: Dictionary) -> Dictionary:
	var lv: int = maxi(1, int(hero.get("level", 1)))
	return {
		"food": 10 + 4 * lv,
		"gold": 35 + 12 * lv,
	}


func _refresh_hero_action_buttons() -> void:
	var hero: Dictionary = GlobalData.get_hero_by_uid(_selected_hero_uid)
	var any_fatigued: bool = false
	for h in GlobalData.hero_roster:
		if int(h.get("fatigue", 0)) > 0:
			any_fatigued = true
			break
	var can_party_rest: bool = any_fatigued and GlobalData.can_afford(PARTY_REST_COST)
	party_rest_button.text = "전체 숙소 휴식 (피로 -%d)\n[식량 %d, 골드 %d]" % [
		PARTY_REST_FATIGUE_RECOVERY, PARTY_REST_COST["food"], PARTY_REST_COST["gold"]
	]
	party_rest_button.disabled = not can_party_rest
	if not any_fatigued:
		party_rest_button.tooltip_text = "피로가 쌓인 영웅이 없습니다."
	elif not GlobalData.can_afford(PARTY_REST_COST):
		party_rest_button.tooltip_text = "전체 숙소 휴식에 필요한 자원이 부족합니다."
	else:
		party_rest_button.tooltip_text = "보유 영웅 전원의 피로도를 %d 낮춥니다." % PARTY_REST_FATIGUE_RECOVERY

	if _batch_heal_button != null:
		var bh: Dictionary = _get_batch_heal_summary()
		var bh_cnt: int = int(bh["count"])
		var bh_crit: int = int(bh["crit_count"])
		var bh_cost := {"food": int(bh["food"]), "gold": int(bh["gold"])}
		if bh_cnt <= 0:
			_batch_heal_button.text = "일괄 치료 (부상자 없음)"
			_batch_heal_button.disabled = true
			_batch_heal_button.tooltip_text = "부상 또는 중상 상태인 영웅이 없습니다."
		else:
			var crit_note: String = " · 중상%d" % bh_crit if bh_crit > 0 else ""
			_batch_heal_button.text = "부상 일괄 치료 (%d명%s)\n[식량 %d, 골드 %d]" % [
				bh_cnt, crit_note, int(bh_cost["food"]), int(bh_cost["gold"])
			]
			_batch_heal_button.disabled = not GlobalData.can_afford(bh_cost)
			_batch_heal_button.tooltip_text = "부상/중상 영웅 전원의 체력을 완치하고 중상을 해제합니다 (피로도 -%d, 중상 영웅 치료비 2배 포함)." % HERO_REST_FATIGUE_RECOVERY

	if hero.is_empty():
		hero_heal_button.disabled = true
		hero_heal_button.text = "숙소 휴식 / 치료"
		if hero_cure_trauma_button != null:
			hero_cure_trauma_button.disabled = true
			hero_cure_trauma_button.text = "기질 치료"
		if hero_promote_button != null:
			hero_promote_button.disabled = true
			hero_promote_button.text = "영웅 승급"
		if hero_auto_equip_button != null:
			hero_auto_equip_button.disabled = true
		if hero_swap_equip_button != null:
			hero_swap_equip_button.disabled = true
		hero_train_button.disabled = true
		hero_train_button.text = "훈련 / 레벨업"
		hero_dismiss_button.disabled = true
		hero_dismiss_button.text = "영웅 전역(방출)"
		return

	var hp: int = int(hero.get("hp", 0))
	var max_hp: int = roundi(GlobalData.get_effective_stat(hero, "max_hp"))
	var fatigue_val: int = int(hero.get("fatigue", 0))
	var is_crit_injured: bool = GlobalData.is_hero_critically_injured(hero)
	var needs_care: bool = (hp < max_hp) or (fatigue_val > 0) or is_crit_injured
	var heal_cost: Dictionary = _get_hero_heal_cost(hero)
	var can_heal_cost: bool = GlobalData.can_afford(heal_cost)

	if is_crit_injured:
		hero_heal_button.text = "숙소 휴식 / 중상 치료 (2배·피로-%d)\n[식량 %d, 골드 %d]" % [
			HERO_REST_FATIGUE_RECOVERY, heal_cost["food"], heal_cost["gold"]
		]
	else:
		hero_heal_button.text = "숙소 휴식 / 치료 (HP전액·피로-%d)\n[식량 %d, 골드 %d]" % [
			HERO_REST_FATIGUE_RECOVERY, heal_cost["food"], heal_cost["gold"]
		]
	hero_heal_button.disabled = (not needs_care) or (not can_heal_cost)
	var race_heal_mult: float = GlobalData.get_hero_inn_heal_cost_mult(hero)
	var race_heal_note: String = "\n• 종족 특성 [%s]: 여관 치료 비용 %+d%% 적용" % [
		GlobalData.get_hero_race_name(hero),
		roundi((race_heal_mult - 1.0) * 100.0),
	] if absf(race_heal_mult - 1.0) > 0.001 else ""
	if not needs_care:
		hero_heal_button.tooltip_text = "체력과 컨디션이 이미 최상입니다." + race_heal_note
	elif not can_heal_cost:
		hero_heal_button.tooltip_text = "치료 및 휴식에 필요한 자원이 부족합니다." + race_heal_note
	elif is_crit_injured:
		hero_heal_button.tooltip_text = "[중상] 상태이므로 치료 비용이 2배입니다. 완치 시 중상이 해제됩니다." + race_heal_note
	else:
		hero_heal_button.tooltip_text = race_heal_note.strip_edges()

	if hero_cure_trauma_button != null:
		var curables: Array[Dictionary] = GlobalData.get_hero_curable_temperaments(hero)
		var cure_cnt: int = curables.size()
		var cure_cost: Dictionary = GlobalData.TRAUMA_CURE_COST
		var can_cure_cost: bool = GlobalData.can_afford(cure_cost)
		hero_cure_trauma_button.text = "기질 치료 (후천 %d)\n[골드 %d, 식량 %d]" % [
			cure_cnt, int(cure_cost["gold"]), int(cure_cost["food"])
		]
		hero_cure_trauma_button.disabled = (cure_cnt <= 0) or (not can_cure_cost)
		if cure_cnt <= 0:
			hero_cure_trauma_button.tooltip_text = "치료할 후천 기질이 없습니다. (선천 기질·고유 기질은 치료할 수 없습니다)"
		elif not can_cure_cost:
			hero_cure_trauma_button.tooltip_text = "기질 치료에 필요한 자원(골드 %d, 식량 %d)이 부족합니다." % [int(cure_cost["gold"]), int(cure_cost["food"])]
		else:
			hero_cure_trauma_button.tooltip_text = "후천적으로 얻은 기질(트라우마·경험·후천 긍정 기질) 중 1개를 선택해 치료·제거합니다.\n(타고난 선천 기질은 치료할 수 없습니다)"

	var hero_lv: int = int(hero.get("level", 1))
	var train_cost: Dictionary = _get_train_cost(hero)
	var can_train_cost: bool = GlobalData.can_afford(train_cost)
	var can_train_day: bool = GlobalData.can_train_today()
	var can_train_ap: bool = GlobalData.can_spend_town_ap(1)
	var remain_train: int = GlobalData.get_remaining_train_count()
	hero_train_button.text = "훈련 / 레벨업 (Lv.%d → %d) [AP 1 · %d/%d회]\n[식량 %d, 골드 %d]" % [
		hero_lv,
		hero_lv + 1,
		remain_train,
		GlobalData.DAILY_TRAIN_LIMIT,
		train_cost["food"],
		train_cost["gold"],
	]
	hero_train_button.disabled = is_crit_injured or (not can_train_day) or (not can_train_ap) or (not can_train_cost)
	if is_crit_injured:
		hero_train_button.tooltip_text = "중상 상태인 영웅은 숙소 휴식/치료로 완치하기 전까지 훈련할 수 없습니다."
	elif not can_train_day:
		hero_train_button.tooltip_text = "오늘의 일일 훈련소 정원(%d회)을 모두 소진했습니다. (다음 날 초기화)" % GlobalData.DAILY_TRAIN_LIMIT
	elif not can_train_ap:
		hero_train_button.tooltip_text = "오늘의 영지 행동력(AP)이 부족합니다."
	elif not can_train_cost:
		hero_train_button.tooltip_text = "훈련에 필요한 자원이 부족합니다."
	else:
		hero_train_button.tooltip_text = "AP 1 소모 · 오늘 남은 훈련 %d/%d회 (병과별 특화 성장)" % [remain_train, GlobalData.DAILY_TRAIN_LIMIT]

	if hero_promote_button != null:
		var prom: Dictionary = GlobalData.can_promote_hero(hero)
		var next_r: String = str(prom.get("next_rarity", ""))
		var prev_r_p: String = str(prom.get("prev_rarity", DataManager.normalize_rarity(hero.get("rarity", "N"))))
		if next_r.is_empty():
			hero_promote_button.text = "최고 등급 (SSR)" if prev_r_p == "SSR" else "승급 상한 (SR)"
			hero_promote_button.disabled = true
			hero_promote_button.tooltip_text = str(prom.get("reason", ""))
		else:
			var p_cost: Dictionary = prom.get("cost", {})
			var req_lv: int = int(prom.get("req_level", DataManager.get_promotion_min_level(prev_r_p)))
			var act_lbl: String = "전직·승급" if prev_r_p == "N" else "기사 서임"
			hero_promote_button.text = "%s (%s→%s) [Lv.%d+·AP1]\n[골드 %d, 자재 %d, 특식 %d]" % [
				act_lbl,
				prev_r_p,
				next_r,
				req_lv,
				int(p_cost.get("gold", 0)),
				int(p_cost.get("materials", 0)),
				int(p_cost.get("fine_food", 0)),
			]
			hero_promote_button.disabled = not bool(prom.get("ok", false))
			var chk_tip: String = str(prom.get("checks_text", str(prom.get("reason", ""))))
			var bonus_tip: String = "N→R 전직: 상위 R 전문 직종 선택 · 기본 스탯 +12% · 적성 +6 · 코스트 1→2" if prev_r_p == "N" else "R→SR 기사 서임: 기본 스탯 +15% · 적성 +8 · 액티브2 개방 · 긍정 기질 각성 · 코스트 2→3"
			hero_promote_button.tooltip_text = "%s\n\n[승급 조건]\n%s" % [bonus_tip, chk_tip]

	if hero_auto_equip_button != null:
		hero_auto_equip_button.disabled = false
		hero_auto_equip_button.tooltip_text = "현재 미장착 장비 중 직군에 맞는 최고 점수 장비를 자동 장착합니다."
	if hero_swap_equip_button != null:
		var can_swap: bool = GlobalData.hero_roster.size() > 1
		hero_swap_equip_button.disabled = not can_swap
		hero_swap_equip_button.tooltip_text = "다른 영웅과 장착 중인 무기·방어구·장신구를 통째로 맞바꿉니다. (1~3군 교대 편의)" if can_swap else "스왑할 다른 영웅이 없습니다."

	var can_dismiss: bool = GlobalData.hero_roster.size() > 1
	var refund_gold: int = GlobalData.get_hero_dismiss_refund(hero)
	hero_dismiss_button.text = "영웅 전역(방출)\n[위로금 +%dG]" % refund_gold
	hero_dismiss_button.disabled = not can_dismiss
	hero_dismiss_button.tooltip_text = "최소 1명의 영웅은 남겨야 합니다." if not can_dismiss else "로스터·파티에서 영웅을 방출하고 퇴직 위로금을 받습니다. (장착 장비 자동 해제)"


func _on_hero_heal_pressed() -> void:
	var hero: Dictionary = GlobalData.get_hero_by_uid(_selected_hero_uid)
	if hero.is_empty():
		return
	var eff_max_hp: int = roundi(GlobalData.get_effective_stat(hero, "max_hp"))
	var fatigue_val: int = int(hero.get("fatigue", 0))
	var was_crit_injured: bool = GlobalData.is_hero_critically_injured(hero)
	if int(hero.get("hp", 0)) >= eff_max_hp and fatigue_val <= 0 and not was_crit_injured:
		hero_action_status_label.text = "%s은(는) 이미 체력과 컨디션이 최상입니다." % hero["name"]
		hero_action_status_label.modulate = Color(0.85, 0.85, 0.85)
		return
	var heal_cost: Dictionary = _get_hero_heal_cost(hero)
	if not GlobalData.spend_resources(heal_cost):
		hero_action_status_label.text = "자원 부족: 휴식/치료에는 식량 %d, 골드 %d이 필요합니다." % [heal_cost["food"], heal_cost["gold"]]
		hero_action_status_label.modulate = Color(1.0, 0.5, 0.45)
		return

	var gained: int = GlobalData.heal_hero(_selected_hero_uid)
	GlobalData.set_hero_critically_injured(_selected_hero_uid, false)
	var reduced: int = GlobalData.recover_hero_fatigue(_selected_hero_uid, HERO_REST_FATIGUE_RECOVERY)
	GlobalData.set_hero_resting_today(_selected_hero_uid, true)
	var injury_note: String = " [중상 완치!]" if was_crit_injured else ""
	hero_action_status_label.text = "%s 휴식/치료 완료!%s 체력 +%d, 피로도 -%d (오늘 숙소 휴식 · 내일 출정 가능)" % [
		hero["name"],
		injury_note,
		gained,
		reduced,
	]
	hero_action_status_label.modulate = Color(0.55, 0.95, 0.65)


func _on_hero_cure_trauma_pressed() -> void:
	var hero: Dictionary = GlobalData.get_hero_by_uid(_selected_hero_uid)
	if hero.is_empty():
		return
	var curables: Array[Dictionary] = GlobalData.get_hero_curable_temperaments(hero)
	if curables.is_empty():
		hero_action_status_label.text = "치료할 후천 기질이 없습니다. (타고난 선천 기질은 치료할 수 없습니다)"
		hero_action_status_label.modulate = Color(0.85, 0.85, 0.85)
		return
	if not GlobalData.can_afford(GlobalData.TRAUMA_CURE_COST):
		hero_action_status_label.text = "자원 부족: 기질 치료에는 골드 %d, 식량 %d이 필요합니다." % [
			int(GlobalData.TRAUMA_CURE_COST["gold"]),
			int(GlobalData.TRAUMA_CURE_COST["food"]),
		]
		hero_action_status_label.modulate = Color(1.0, 0.5, 0.45)
		return
	_open_temperament_cure_modal(hero, curables)


func _ensure_temperament_cure_modal() -> void:
	if _temp_cure_overlay != null:
		return
	_temp_cure_overlay = ColorRect.new()
	_temp_cure_overlay.name = "TemperamentCureOverlay"
	_temp_cure_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_temp_cure_overlay.color = Color(0.02, 0.03, 0.06, 0.82)
	_temp_cure_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	_temp_cure_overlay.visible = false
	_temp_cure_overlay.z_index = 66
	add_child(_temp_cure_overlay)
	GlobalData.register_blocking_overlay(_temp_cure_overlay)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_temp_cure_overlay.add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(640, 440)
	panel.add_theme_stylebox_override(
		"panel",
		AssetManager.make_panel_style(Color(0.09, 0.11, 0.17, 0.98), AssetManager.COL_BORDER_GOLD, 10, 2, 16)
	)
	center.add_child(panel)

	var root_vb := VBoxContainer.new()
	root_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root_vb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_vb.add_theme_constant_override("separation", 10)
	panel.add_child(root_vb)

	_temp_cure_title_label = Label.new()
	_temp_cure_title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_temp_cure_title_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_temp_cure_title_label.add_theme_font_size_override("font_size", 18)
	_temp_cure_title_label.add_theme_color_override("font_color", Color(1.0, 0.88, 0.44))
	root_vb.add_child(_temp_cure_title_label)

	_temp_cure_subtitle_label = Label.new()
	_temp_cure_subtitle_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_temp_cure_subtitle_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_temp_cure_subtitle_label.add_theme_font_size_override("font_size", 12)
	_temp_cure_subtitle_label.modulate = Color(0.80, 0.86, 0.95)
	root_vb.add_child(_temp_cure_subtitle_label)

	root_vb.add_child(HSeparator.new())

	var scroll := ScrollContainer.new()
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = false
	root_vb.add_child(scroll)

	_temp_cure_list_vbox = VBoxContainer.new()
	_temp_cure_list_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_temp_cure_list_vbox.add_theme_constant_override("separation", 8)
	scroll.add_child(_temp_cure_list_vbox)

	var close_btn := Button.new()
	close_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	close_btn.custom_minimum_size = Vector2(0, 38)
	close_btn.text = "닫기 (ESC)"
	AssetManager.style_cta_button(close_btn, "slate", 6)
	close_btn.pressed.connect(func() -> void:
		_temp_cure_overlay.visible = false
	)
	root_vb.add_child(close_btn)


func _open_temperament_cure_modal(hero: Dictionary, curables: Array[Dictionary]) -> void:
	_ensure_temperament_cure_modal()
	_temp_cure_target_uid = int(hero.get("uid", -1))
	var cure_cost: Dictionary = GlobalData.TRAUMA_CURE_COST
	_temp_cure_title_label.text = "✚ [%s] 후천 기질 치료" % str(hero.get("name", "영웅"))
	_temp_cure_subtitle_label.text = (
		"후천적으로 획득한 기질(트라우마·경험 습관·후천 긍정 기질)만 선택하여 제거할 수 있습니다.\n"
		+ "타고난 선천 기질은 치료 불가  |  치료 비용: 골드 %d · 식량 %d"
	) % [int(cure_cost["gold"]), int(cure_cost["food"])]

	GlobalData.clear_children(_temp_cure_list_vbox)
	for c_info in curables:
		var tid: String = str(c_info.get("id", ""))
		var cat: String = str(c_info.get("category", "MIXED"))
		var origin_lbl: String = str(c_info.get("origin_label", "후천 기질"))
		var accent: Color = Color(0.95, 0.42, 0.38) if cat == "NEGATIVE" else (Color(0.50, 0.85, 1.0) if cat == "VETERAN" else Color(0.55, 0.95, 0.65))

		var card := PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.add_theme_stylebox_override(
			"panel",
			AssetManager.make_panel_style(Color(0.11, 0.14, 0.21, 0.96), accent, 8, 1, 10)
		)
		var row_hb := HBoxContainer.new()
		row_hb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row_hb.add_theme_constant_override("separation", 10)
		card.add_child(row_hb)

		var info_vb := VBoxContainer.new()
		info_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info_vb.add_theme_constant_override("separation", 3)
		row_hb.add_child(info_vb)

		var name_lbl := Label.new()
		name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		name_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		name_lbl.add_theme_font_size_override("font_size", 15)
		name_lbl.add_theme_color_override("font_color", accent)
		name_lbl.text = "[%s] %s" % [origin_lbl, str(c_info.get("name", tid))]
		info_vb.add_child(name_lbl)

		var sum_lbl := Label.new()
		sum_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		sum_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		sum_lbl.add_theme_font_size_override("font_size", 12)
		sum_lbl.modulate = Color(0.84, 0.90, 0.98)
		sum_lbl.text = "효과: %s" % str(c_info.get("summary", "-"))
		info_vb.add_child(sum_lbl)

		var cure_btn := Button.new()
		cure_btn.custom_minimum_size = Vector2(126, 40)
		cure_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		cure_btn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		cure_btn.text = "치료 · 제거"
		AssetManager.style_cta_button(cure_btn, "crimson" if cat == "NEGATIVE" else "azure", 6)
		cure_btn.pressed.connect(func() -> void:
			var uid_c: int = _temp_cure_target_uid
			_temp_cure_overlay.visible = false
			var res: Dictionary = GlobalData.cure_hero_temperament_by_id(uid_c, tid)
			var h_now: Dictionary = GlobalData.get_hero_by_uid(uid_c)
			if bool(res.get("cured", false)):
				hero_action_status_label.text = "★ [%s] 기질 치료 완료! 후천 기질 [%s]이(가) 제거되었습니다." % [
					str(h_now.get("name", "영웅")),
					str(res.get("removed_name", tid)),
				]
				hero_action_status_label.modulate = Color(0.55, 0.95, 0.65)
			elif str(res.get("reason", "")) == "NO_RESOURCES":
				hero_action_status_label.text = "자원 부족: 기질 치료에는 골드 %d, 식량 %d이 필요합니다." % [
					int(GlobalData.TRAUMA_CURE_COST["gold"]),
					int(GlobalData.TRAUMA_CURE_COST["food"]),
				]
				hero_action_status_label.modulate = Color(1.0, 0.5, 0.45)
			else:
				hero_action_status_label.text = "기질 치료를 진행할 수 없습니다."
				hero_action_status_label.modulate = Color(1.0, 0.5, 0.45)
		)
		row_hb.add_child(cure_btn)
		_temp_cure_list_vbox.add_child(card)

	_temp_cure_overlay.visible = true


func _build_batch_heal_button() -> void:
	if party_rest_button == null or _batch_heal_button != null:
		return
	var action_grid: Node = party_rest_button.get_parent()
	if action_grid == null:
		return
	_batch_heal_button = Button.new()
	_batch_heal_button.name = "BatchHealButton"
	_batch_heal_button.custom_minimum_size = Vector2(0, 42)
	_batch_heal_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_batch_heal_button.add_theme_font_size_override("font_size", 12)
	_batch_heal_button.text = "부상 일괄 치료"
	AssetManager.style_cta_button(_batch_heal_button, "emerald", 7)
	_batch_heal_button.pressed.connect(_on_batch_heal_pressed)
	action_grid.add_child(_batch_heal_button)
	action_grid.move_child(_batch_heal_button, party_rest_button.get_index() + 1)


func _get_batch_heal_summary() -> Dictionary:
	var uids: Array[int] = []
	var crit_count: int = 0
	var total_food: int = 0
	var total_gold: int = 0
	for h in GlobalData.hero_roster:
		var eff_max: int = maxi(1, roundi(GlobalData.get_effective_stat(h, "max_hp")))
		var is_crit: bool = GlobalData.is_hero_critically_injured(h)
		if int(h.get("hp", eff_max)) < eff_max or is_crit:
			uids.append(int(h.get("uid", -1)))
			if is_crit:
				crit_count += 1
			var c: Dictionary = _get_hero_heal_cost(h)
			total_food += int(c["food"])
			total_gold += int(c["gold"])
	return {
		"uids": uids,
		"count": uids.size(),
		"crit_count": crit_count,
		"food": total_food,
		"gold": total_gold,
	}


func _on_batch_heal_pressed() -> void:
	var bh: Dictionary = _get_batch_heal_summary()
	var uids: Array = bh["uids"]
	if uids.is_empty():
		hero_action_status_label.text = "치료가 필요한 부상·중상 영웅이 없습니다."
		hero_action_status_label.modulate = Color(0.85, 0.85, 0.85)
		return
	var cost := {"food": int(bh["food"]), "gold": int(bh["gold"])}
	if not GlobalData.spend_resources(cost):
		hero_action_status_label.text = "자원 부족: 일괄 치료에는 식량 %d, 골드 %d이 필요합니다." % [int(cost["food"]), int(cost["gold"])]
		hero_action_status_label.modulate = Color(1.0, 0.5, 0.45)
		return
	for raw_uid in uids:
		var uid: int = int(raw_uid)
		GlobalData.heal_hero(uid)
		GlobalData.set_hero_critically_injured(uid, false)
		GlobalData.recover_hero_fatigue(uid, HERO_REST_FATIGUE_RECOVERY)
		GlobalData.set_hero_resting_today(uid, true)
	var crit_note: String = " (중상 %d명 완치 포함)" % int(bh["crit_count"]) if int(bh["crit_count"]) > 0 else ""
	hero_action_status_label.text = "★ 부상 영웅 %d명 일괄 치료 완료!%s 체력 100%% · 피로 -%d (대상 영웅 오늘 휴식 · 내일 출정 가능)" % [
		uids.size(), crit_note, HERO_REST_FATIGUE_RECOVERY
	]
	hero_action_status_label.modulate = Color(0.55, 0.95, 0.65)


func _on_party_rest_pressed() -> void:
	if not GlobalData.spend_resources(PARTY_REST_COST):
		hero_action_status_label.text = "자원 부족: 전체 휴식에는 식량 %d, 골드 %d이 필요합니다." % [PARTY_REST_COST["food"], PARTY_REST_COST["gold"]]
		hero_action_status_label.modulate = Color(1.0, 0.5, 0.45)
		return
	GlobalData.recover_all_roster_fatigue(PARTY_REST_FATIGUE_RECOVERY)
	GlobalData.set_all_roster_resting_today(true)
	hero_action_status_label.text = "숙소 전체 휴식 완료! 전원 피로 -%d (오늘 하루 휴식 · 내일 출정 가능, 당일 출정은 피로 회복 물약 이용)" % PARTY_REST_FATIGUE_RECOVERY
	hero_action_status_label.modulate = Color(0.55, 0.95, 0.65)


func _on_hero_train_pressed() -> void:
	var hero: Dictionary = GlobalData.get_hero_by_uid(_selected_hero_uid)
	if hero.is_empty():
		return
	if GlobalData.is_hero_critically_injured(hero):
		hero_action_status_label.text = "[중상] 상태인 %s은(는) 숙소에서 완치하기 전까지 훈련할 수 없습니다." % str(hero.get("name", "영웅"))
		hero_action_status_label.modulate = Color(1.0, 0.45, 0.45)
		return
	if not GlobalData.can_train_today():
		hero_action_status_label.text = "일일 훈련 한도(%d회)를 모두 사용했습니다. 다음 날에 다시 훈련할 수 있습니다." % GlobalData.DAILY_TRAIN_LIMIT
		hero_action_status_label.modulate = Color(1.0, 0.55, 0.40)
		return
	if not GlobalData.can_spend_town_ap(1):
		hero_action_status_label.text = "영지 행동력(AP)이 부족해 훈련을 진행할 수 없습니다."
		hero_action_status_label.modulate = Color(1.0, 0.55, 0.40)
		return
	var cost: Dictionary = _get_train_cost(hero)
	if not GlobalData.spend_resources(cost):
		hero_action_status_label.text = "자원 부족: 훈련에는 식량 %d, 골드 %d이 필요합니다." % [cost["food"], cost["gold"]]
		hero_action_status_label.modulate = Color(1.0, 0.5, 0.45)
		return

	GlobalData.spend_town_ap(1)
	GlobalData.record_daily_train()
	var res: Dictionary = GlobalData.level_up_hero(_selected_hero_uid)
	var extra_parts: PackedStringArray = []
	if int(res.get("heal_gain", 0)) > 0:
		extra_parts.append("HEAL +%d" % int(res["heal_gain"]))
	if int(res.get("spd_gain", 0)) > 0:
		extra_parts.append("SPD +%d" % int(res["spd_gain"]))
	if float(res.get("crit_rate_gain", 0.0)) > 0.0:
		extra_parts.append("치명 +%.0f%%" % (float(res["crit_rate_gain"]) * 100.0))
	if float(res.get("crit_dmg_gain", 0.0)) > 0.0:
		extra_parts.append("치피 +%.0f%%" % (float(res["crit_dmg_gain"]) * 100.0))
	if float(res.get("armor_pen_gain", 0.0)) > 0.0:
		extra_parts.append("방관 +%.0f%%" % (float(res["armor_pen_gain"]) * 100.0))
	var extra_txt: String = (", " + ", ".join(extra_parts)) if not extra_parts.is_empty() else ""
	hero_action_status_label.text = "%s 훈련 성공! Lv.%d 달성 (HP +%d, ATK +%d, DEF +%d%s) · 오늘 남은 훈련 %d/%d회" % [
		hero["name"],
		int(res["level"]),
		int(res["hp_gain"]),
		int(res["atk_gain"]),
		int(res["def_gain"]),
		extra_txt,
		GlobalData.get_remaining_train_count(),
		GlobalData.DAILY_TRAIN_LIMIT,
	]
	hero_action_status_label.modulate = Color(0.55, 0.95, 0.65)


func _on_hero_promote_pressed() -> void:
	var hero: Dictionary = GlobalData.get_hero_by_uid(_selected_hero_uid)
	var prom: Dictionary = GlobalData.can_promote_hero(hero)
	if not bool(prom.get("ok", false)):
		hero_action_status_label.text = str(prom.get("reason", "승급 조건을 충족하지 못했습니다."))
		hero_action_status_label.modulate = Color(1.0, 0.5, 0.45)
		return
	var targets: Array = prom.get("promotion_targets", [])
	if str(prom.get("prev_rarity", "")) == "N" and not targets.is_empty():
		_open_class_promotion_modal(hero, prom)
		return
	_execute_hero_promotion(_selected_hero_uid, "")


func _execute_hero_promotion(uid: int, target_sub_class: String = "") -> void:
	var res: Dictionary = GlobalData.promote_hero(uid, target_sub_class)
	if not bool(res.get("ok", false)):
		hero_action_status_label.text = str(res.get("reason", "승급에 실패했습니다."))
		hero_action_status_label.modulate = Color(1.0, 0.5, 0.45)
		return
	var adv_txt: String = ""
	if bool(res.get("did_class_advance", false)):
		adv_txt = " · 전직 [%s → %s]" % [str(res.get("prev_sub_class", "")), str(res.get("new_sub_class", ""))]
	var unlocked_skills: Array = res.get("unlocked_skills", [])
	var skill_txt: String = " | 신규 스킬: " + ", ".join(unlocked_skills) if not unlocked_skills.is_empty() else ""
	var temp_txt: String = ""
	var awk_t: String = str(res.get("awakened_temp_name", "")).strip_edges()
	if not awk_t.is_empty():
		temp_txt = " | ★기질 각성: [%s]" % awk_t
	var over_txt: String = ""
	var over_p: Array = res.get("over_cost_presets", [])
	if not over_p.is_empty():
		var p_strs: PackedStringArray = []
		for pn in over_p:
			p_strs.append("%d번" % int(pn))
		over_txt = "  ⚠코스트 상승으로 %s 파티 재편성 필요" % ", ".join(p_strs)
	hero_action_status_label.text = "★ [%s] 승급 완료! %s → %s%s (기본 스탯 +%d%%%s%s)%s" % [
		str(res.get("name", "영웅")),
		str(res.get("prev_rarity", "")),
		str(res.get("next_rarity", "")),
		adv_txt,
		int(res.get("stat_pct", 12)),
		skill_txt,
		temp_txt,
		over_txt,
	]
	hero_action_status_label.modulate = Color(1.0, 0.88, 0.38)
	if _training_status_label != null:
		_training_status_label.text = hero_action_status_label.text
		_training_status_label.modulate = hero_action_status_label.modulate
	_refresh_training_facility_ui()


func _ensure_class_promotion_modal() -> void:
	if _class_promo_overlay != null:
		return
	_class_promo_overlay = ColorRect.new()
	_class_promo_overlay.name = "ClassPromotionOverlay"
	_class_promo_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_class_promo_overlay.color = Color(0.02, 0.03, 0.06, 0.82)
	_class_promo_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	_class_promo_overlay.visible = false
	_class_promo_overlay.z_index = 65
	add_child(_class_promo_overlay)
	GlobalData.register_blocking_overlay(_class_promo_overlay)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_class_promo_overlay.add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(680, 500)
	panel.add_theme_stylebox_override(
		"panel",
		AssetManager.make_panel_style(Color(0.09, 0.11, 0.17, 0.98), AssetManager.COL_BORDER_GOLD, 10, 2, 16)
	)
	center.add_child(panel)

	var root_vb := VBoxContainer.new()
	root_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root_vb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_vb.add_theme_constant_override("separation", 10)
	panel.add_child(root_vb)

	_class_promo_title_label = Label.new()
	_class_promo_title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_class_promo_title_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_class_promo_title_label.add_theme_font_size_override("font_size", 18)
	_class_promo_title_label.add_theme_color_override("font_color", Color(1.0, 0.88, 0.44))
	root_vb.add_child(_class_promo_title_label)

	_class_promo_subtitle_label = Label.new()
	_class_promo_subtitle_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_class_promo_subtitle_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_class_promo_subtitle_label.add_theme_font_size_override("font_size", 12)
	_class_promo_subtitle_label.modulate = Color(0.80, 0.86, 0.95)
	root_vb.add_child(_class_promo_subtitle_label)

	root_vb.add_child(HSeparator.new())

	var scroll := ScrollContainer.new()
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = false
	root_vb.add_child(scroll)

	_class_promo_list_vbox = VBoxContainer.new()
	_class_promo_list_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_class_promo_list_vbox.add_theme_constant_override("separation", 8)
	scroll.add_child(_class_promo_list_vbox)

	var footer_hb := HBoxContainer.new()
	footer_hb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	footer_hb.add_theme_constant_override("separation", 10)
	root_vb.add_child(footer_hb)

	var keep_btn := Button.new()
	keep_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	keep_btn.custom_minimum_size = Vector2(0, 38)
	keep_btn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	keep_btn.text = "현재 직종 유지하고 R 승급"
	AssetManager.style_cta_button(keep_btn, "azure", 6)
	keep_btn.pressed.connect(func() -> void:
		var uid_c: int = _class_promo_target_uid
		_class_promo_overlay.visible = false
		_execute_hero_promotion(uid_c, "")
	)
	footer_hb.add_child(keep_btn)

	var cancel_btn := Button.new()
	cancel_btn.custom_minimum_size = Vector2(120, 38)
	cancel_btn.text = "취소"
	AssetManager.style_cta_button(cancel_btn, "slate", 6)
	cancel_btn.pressed.connect(func() -> void:
		_class_promo_overlay.visible = false
	)
	footer_hb.add_child(cancel_btn)


func _open_class_promotion_modal(hero: Dictionary, prom: Dictionary) -> void:
	_ensure_class_promotion_modal()
	_class_promo_target_uid = int(hero.get("uid", -1))
	var cur_sub: String = str(hero.get("sub_class", hero.get("job_class", "")))
	var cur_cg: String = str(hero.get("class_group", ""))
	var p_cost: Dictionary = prom.get("cost", {})
	_class_promo_title_label.text = "★ [%s] N → R 전문 직종 전직 선택" % str(hero.get("name", "영웅"))
	_class_promo_subtitle_label.text = (
		"현재 직종: %s (%s 계열)  |  승급 효과: 기본 스탯 +12%% · 전 적성 +6 · 출격 코스트 1→2\n"
		+ "소모 비용: 골드 %d · 자재 %d · 고급 식량 %d · 영지 AP %d"
	) % [
		cur_sub, cur_cg,
		int(p_cost.get("gold", 160)),
		int(p_cost.get("materials", 65)),
		int(p_cost.get("fine_food", 1)),
		int(prom.get("req_ap", 1)),
	]
	GlobalData.clear_children(_class_promo_list_vbox)
	for target_sub in prom.get("promotion_targets", []):
		var t_sub_s: String = str(target_sub)
		var c_info: Dictionary = DataManager.get_sub_class_info(t_sub_s)
		var card := PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.add_theme_stylebox_override(
			"panel",
			AssetManager.make_panel_style(Color(0.11, 0.14, 0.21, 0.96), Color(0.42, 0.72, 0.96, 0.75), 8, 1, 10)
		)
		var row_hb := HBoxContainer.new()
		row_hb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row_hb.add_theme_constant_override("separation", 10)
		card.add_child(row_hb)

		var info_vb := VBoxContainer.new()
		info_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info_vb.add_theme_constant_override("separation", 3)
		row_hb.add_child(info_vb)

		var t_lbl := Label.new()
		t_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		t_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		t_lbl.add_theme_font_size_override("font_size", 15)
		t_lbl.add_theme_color_override("font_color", Color(0.55, 0.88, 1.0))
		t_lbl.text = "[R] %s  (%s)" % [t_sub_s, str(c_info.get("sub_trait_label", "전문 직종"))]
		info_vb.add_child(t_lbl)

		var d_lbl := Label.new()
		d_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		d_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		d_lbl.add_theme_font_size_override("font_size", 12)
		d_lbl.modulate = Color(0.84, 0.90, 0.98)
		d_lbl.text = "%s\n• 고유 특성: %s" % [
			str(c_info.get("description", "")),
			str(c_info.get("sub_trait_desc", "-")),
		]
		info_vb.add_child(d_lbl)

		var pick_btn := Button.new()
		pick_btn.custom_minimum_size = Vector2(146, 44)
		pick_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		pick_btn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		pick_btn.text = "이 직종으로\n전직 · 승급"
		AssetManager.style_cta_button(pick_btn, "gold", 6)
		pick_btn.pressed.connect(func() -> void:
			var uid_c: int = _class_promo_target_uid
			_class_promo_overlay.visible = false
			_execute_hero_promotion(uid_c, t_sub_s)
		)
		row_hb.add_child(pick_btn)
		_class_promo_list_vbox.add_child(card)
	_class_promo_overlay.visible = true


func _on_hero_auto_equip_pressed() -> void:
	var res: Dictionary = GlobalData.auto_equip_best_for_hero(_selected_hero_uid)
	var hero: Dictionary = GlobalData.get_hero_by_uid(_selected_hero_uid)
	var cnt: int = int(res.get("equipped_count", 0))
	if cnt <= 0:
		hero_action_status_label.text = "[%s] 더 나은 미장착 추천 장비가 없습니다." % str(hero.get("name", "영웅"))
		hero_action_status_label.modulate = Color(0.85, 0.85, 0.85)
		return
	var names: Array = res.get("equipped_names", [])
	hero_action_status_label.text = "[%s] 추천 장비 %d종 자동 장착: %s" % [
		str(hero.get("name", "영웅")),
		cnt,
		", ".join(names),
	]
	hero_action_status_label.modulate = Color(0.55, 0.95, 0.65)


func _ensure_equip_swap_overlay() -> void:
	if _equip_swap_overlay != null:
		return
	_equip_swap_overlay = ColorRect.new()
	_equip_swap_overlay.name = "HeroEquipSwapOverlay"
	_equip_swap_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_equip_swap_overlay.color = Color(0.02, 0.03, 0.06, 0.82)
	_equip_swap_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	_equip_swap_overlay.visible = false
	_equip_swap_overlay.z_index = 66
	_equip_swap_overlay.gui_input.connect(func(ev: InputEvent) -> void:
		if ev is InputEventMouseButton and (ev as InputEventMouseButton).pressed and (ev as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
			_equip_swap_overlay.visible = false
	)
	add_child(_equip_swap_overlay)
	GlobalData.register_blocking_overlay(_equip_swap_overlay)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_equip_swap_overlay.add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(720, 500)
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	panel.add_theme_stylebox_override(
		"panel",
		AssetManager.make_panel_style(Color(0.08, 0.10, 0.16, 0.98), Color(0.45, 0.78, 1.0, 0.92), 12, 2, 0)
	)
	center.add_child(panel)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 20)
	margin.add_theme_constant_override("margin_top", 18)
	margin.add_theme_constant_override("margin_right", 20)
	margin.add_theme_constant_override("margin_bottom", 18)
	panel.add_child(margin)

	var vbox := VBoxContainer.new()
	vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vbox.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vbox.add_theme_constant_override("separation", 10)
	margin.add_child(vbox)

	var head_row := HBoxContainer.new()
	head_row.add_theme_constant_override("separation", 10)
	vbox.add_child(head_row)

	_equip_swap_title_label = Label.new()
	_equip_swap_title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_equip_swap_title_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_equip_swap_title_label.add_theme_font_size_override("font_size", 18)
	_equip_swap_title_label.modulate = Color(0.75, 0.92, 1.0)
	head_row.add_child(_equip_swap_title_label)

	var close_btn := Button.new()
	close_btn.custom_minimum_size = Vector2(76, 34)
	close_btn.text = "닫기"
	AssetManager.style_cta_button(close_btn, "slate", 6)
	close_btn.pressed.connect(func() -> void: _equip_swap_overlay.visible = false)
	head_row.add_child(close_btn)

	_equip_swap_subtitle_label = Label.new()
	_equip_swap_subtitle_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_equip_swap_subtitle_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_equip_swap_subtitle_label.add_theme_font_size_override("font_size", 12)
	_equip_swap_subtitle_label.modulate = Color(0.80, 0.86, 0.95)
	vbox.add_child(_equip_swap_subtitle_label)

	vbox.add_child(HSeparator.new())

	var scroll := ScrollContainer.new()
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = false
	vbox.add_child(scroll)

	_equip_swap_list_vbox = VBoxContainer.new()
	_equip_swap_list_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_equip_swap_list_vbox.add_theme_constant_override("separation", 8)
	scroll.add_child(_equip_swap_list_vbox)


func _format_hero_equipped_brief(hero: Dictionary) -> String:
	var eq: Dictionary = hero.get("equipped_items", {})
	var parts: PackedStringArray = []
	for slot in DataManager.SLOT_TYPES:
		var slot_kr: String = DataManager.get_slot_label(slot)
		var iv: Variant = eq.get(slot, null)
		if iv == null:
			parts.append("%s: 없음" % slot_kr)
		else:
			var iid: int = int(iv)
			var tpl: Dictionary = GlobalData.get_equipment_template_for_instance(iid)
			if tpl.is_empty():
				parts.append("%s: 없음" % slot_kr)
			else:
				var up_lv: int = GlobalData.get_equipment_upgrade_level(iid)
				var up_s: String = "+%d" % up_lv if up_lv > 0 else ""
				parts.append("%s: [%s]%s%s" % [slot_kr, DataManager.normalize_rarity(tpl.get("rarity", "N")), str(tpl.get("name", "")), up_s])
	return "  |  ".join(parts)


func _get_hero_party_tags(hero_uid: int) -> String:
	var tags: PackedStringArray = []
	for pi in range(GlobalData.party_presets.size()):
		var slots: Dictionary = GlobalData.party_presets[pi].get("slots", {})
		for k in slots:
			if int(slots[k]) == hero_uid:
				tags.append("%d군" % (pi + 1))
				break
	return (" [%s]" % "/".join(tags)) if not tags.is_empty() else " [대기]"


func _on_hero_swap_equip_pressed() -> void:
	var src_hero: Dictionary = GlobalData.get_hero_by_uid(_selected_hero_uid)
	if src_hero.is_empty() or GlobalData.hero_roster.size() <= 1:
		return
	_ensure_equip_swap_overlay()
	var src_name: String = str(src_hero.get("name", "영웅"))
	var src_r: String = DataManager.normalize_rarity(src_hero.get("rarity", "N"))
	var src_cls: String = str(src_hero.get("job_class", src_hero.get("class_group", "")))
	_equip_swap_title_label.text = "⇄ [%s] %s (%s) — 장비 통째 스왑" % [src_r, src_name, src_cls]
	_equip_swap_subtitle_label.text = (
		"현재 장착: %s\n"
		+ "※ 선택한 영웅과 무기·방어구·장신구를 한 번에 맞바꿉니다. (직업·전용 제한으로 착용 불가한 장비는 가방으로 안전 복귀)"
	) % _format_hero_equipped_brief(src_hero)

	GlobalData.clear_children(_equip_swap_list_vbox)
	for cand in GlobalData.hero_roster:
		var cand_uid: int = int(cand.get("uid", -1))
		if cand_uid == _selected_hero_uid:
			continue
		var c_r: String = DataManager.normalize_rarity(cand.get("rarity", "N"))
		var c_col: Color = DataManager.get_rarity_color(c_r)
		var c_name: String = str(cand.get("name", "영웅"))
		var c_cls: String = str(cand.get("job_class", cand.get("class_group", "")))
		var party_tag: String = _get_hero_party_tags(cand_uid)

		# 호환 불가 슬롯 사전 점검
		var incompat_cnt: int = 0
		var src_eq: Dictionary = src_hero.get("equipped_items", {})
		var dst_eq: Dictionary = cand.get("equipped_items", {})
		for slot in DataManager.SLOT_TYPES:
			if src_eq.get(slot, null) != null:
				var stpl: Dictionary = GlobalData.get_equipment_template_for_instance(int(src_eq[slot]))
				if not stpl.is_empty() and not GlobalData.can_equip(cand, stpl):
					incompat_cnt += 1
			if dst_eq.get(slot, null) != null:
				var dtpl: Dictionary = GlobalData.get_equipment_template_for_instance(int(dst_eq[slot]))
				if not dtpl.is_empty() and not GlobalData.can_equip(src_hero, dtpl):
					incompat_cnt += 1

		var card := PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		card.add_theme_stylebox_override(
			"panel",
			AssetManager.make_panel_style(Color(0.11, 0.14, 0.21, 0.96), c_col.darkened(0.25), 8, 1, 0)
		)
		var cm := MarginContainer.new()
		cm.add_theme_constant_override("margin_left", 12)
		cm.add_theme_constant_override("margin_top", 8)
		cm.add_theme_constant_override("margin_right", 12)
		cm.add_theme_constant_override("margin_bottom", 8)
		card.add_child(cm)

		var row := HBoxContainer.new()
		row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_theme_constant_override("separation", 10)
		cm.add_child(row)

		var info := VBoxContainer.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info.add_theme_constant_override("separation", 3)
		row.add_child(info)

		var name_lbl := Label.new()
		name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		name_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		name_lbl.add_theme_font_size_override("font_size", 14)
		name_lbl.modulate = c_col.lerp(Color.WHITE, 0.30)
		name_lbl.text = "[%s] %s (Lv.%d · %s)%s" % [c_r, c_name, int(cand.get("level", 1)), c_cls, party_tag]
		info.add_child(name_lbl)

		var eq_lbl := Label.new()
		eq_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		eq_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		eq_lbl.add_theme_font_size_override("font_size", 12)
		eq_lbl.modulate = Color(0.80, 0.86, 0.94)
		eq_lbl.text = _format_hero_equipped_brief(cand)
		info.add_child(eq_lbl)

		if incompat_cnt > 0:
			var warn_lbl := Label.new()
			warn_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			warn_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			warn_lbl.add_theme_font_size_override("font_size", 11)
			warn_lbl.modulate = Color(1.0, 0.80, 0.45)
			warn_lbl.text = "⚠ 직군·전용 제한 장비 %d개는 스왑 시 가방으로 안전 반환됩니다." % incompat_cnt
			info.add_child(warn_lbl)

		var swap_btn := Button.new()
		swap_btn.custom_minimum_size = Vector2(118, 38)
		swap_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		swap_btn.add_theme_font_size_override("font_size", 12)
		swap_btn.text = "⇄ 맞바꾸기"
		AssetManager.style_cta_button(swap_btn, "gold", 6)
		swap_btn.pressed.connect(_on_execute_hero_swap_equip.bind(cand_uid))
		row.add_child(swap_btn)

		_equip_swap_list_vbox.add_child(card)

	_equip_swap_overlay.visible = true


func _on_execute_hero_swap_equip(target_uid: int) -> void:
	var res: Dictionary = GlobalData.swap_heroes_equipment(_selected_hero_uid, target_uid)
	if _equip_swap_overlay != null:
		_equip_swap_overlay.visible = false
	if not bool(res.get("ok", false)):
		hero_action_status_label.text = str(res.get("reason", "장비 스왑 실패"))
		hero_action_status_label.modulate = Color(1.0, 0.48, 0.45)
		return
	var ret_bag: Array = res.get("returned_to_bag", [])
	var bag_note: String = " (직군 불일치 %d개 가방 반환)" % ret_bag.size() if not ret_bag.is_empty() else ""
	hero_action_status_label.text = "⇄ [%s] ↔ [%s] 장비 스왑 완료! (교체 %d건%s)" % [
		str(res.get("hero_a_name", "영웅 A")),
		str(res.get("hero_b_name", "영웅 B")),
		int(res.get("swapped_count", 0)),
		bag_note,
	]
	hero_action_status_label.modulate = Color(0.56, 0.96, 0.72)


func _on_hero_dismiss_pressed() -> void:
	var hero: Dictionary = GlobalData.get_hero_by_uid(_selected_hero_uid)
	if hero.is_empty():
		return
	if GlobalData.hero_roster.size() <= 1:
		hero_action_status_label.text = "방출 불가: 최소 1명의 영웅은 영지에 남아 있어야 합니다."
		hero_action_status_label.modulate = Color(1.0, 0.45, 0.45)
		return

	var rarity: String = DataManager.normalize_rarity(hero.get("rarity", "N"))
	var refund: int = GlobalData.get_hero_dismiss_refund(hero)
	var eq_count: int = GlobalData.get_hero_equipped_templates(hero).size()
	var eq_note: String = "\n• 장착 중인 장비 %d개는 자동으로 인벤토리로 복귀합니다." % eq_count if eq_count > 0 else ""
	dismiss_confirm_title_label.text = "[%s] %s — 영웅 전역(방출) 확인" % [rarity, str(hero.get("name", "영웅"))]
	dismiss_confirm_body_label.text = (
		"정말 [%s] %s (Lv.%d) 영웅을 전역시키겠습니까?\n\n"
		+ "• 퇴직 위로금: 골드 +%d 지급\n"
		+ "• 편성된 파티 프리셋 슬롯에서 자동 해제됩니다.%s\n"
		+ "• 전역된 영웅은 로스터에서 영구 제거됩니다."
	) % [rarity, str(hero.get("name", "영웅")), int(hero.get("level", 1)), refund, eq_note]
	dismiss_confirm_overlay.visible = true


func _close_dismiss_confirm() -> void:
	dismiss_confirm_overlay.visible = false


func _on_dismiss_confirm_ok_pressed() -> void:
	dismiss_confirm_overlay.visible = false
	var res: Dictionary = GlobalData.dismiss_hero(_selected_hero_uid)
	if not bool(res.get("ok", false)):
		hero_action_status_label.text = str(res.get("reason", "영웅 전역 실패"))
		hero_action_status_label.modulate = Color(1.0, 0.45, 0.45)
		return
	if not GlobalData.hero_roster.is_empty():
		_selected_hero_uid = int(GlobalData.hero_roster[0].get("uid", -1))
	else:
		_selected_hero_uid = -1
	_refresh_hero_roster_tab()
	_refresh_party_formation_ui()
	var eq_note: String = " (장비 %d개 인벤토리 복귀)" % int(res.get("unequipped_count", 0)) if int(res.get("unequipped_count", 0)) > 0 else ""
	hero_action_status_label.text = "[%s] %s 전역 완료! 위로금 골드 +%d 수령%s" % [
		str(res.get("rarity", "N")),
		str(res.get("name", "영웅")),
		int(res.get("gold", 0)),
		eq_note,
	]
	hero_action_status_label.modulate = Color(0.95, 0.84, 0.45)


# ==========================================
# 탭 2: 신규 영웅 모집 (주점/길드)
# ==========================================
func _get_recruit_cost_for_template(tpl: Dictionary) -> Dictionary:
	var rarity: String = DataManager.normalize_rarity(tpl.get("rarity", "N"))
	return (RECRUIT_COST_BY_RARITY.get(rarity, RECRUIT_COST_BY_RARITY["N"]) as Dictionary).duplicate()


func _build_tavern_class_request_ui() -> void:
	if candidates_hbox == null:
		return
	var anchor_node: Node = get_node_or_null("%TavernCandidatesScroll")
	if anchor_node == null:
		anchor_node = candidates_hbox
	var tavern_vbox: Node = anchor_node.get_parent()
	if not (tavern_vbox is VBoxContainer) or tavern_vbox.has_node("TavernClassRequestHBox"):
		return

	var req_hbox := HBoxContainer.new()
	req_hbox.name = "TavernClassRequestHBox"
	req_hbox.add_theme_constant_override("separation", 10)

	var lbl := Label.new()
	lbl.text = "병과 지정 의뢰:"
	lbl.add_theme_font_size_override("font_size", 14)
	lbl.modulate = Color(0.95, 0.88, 0.65)
	req_hbox.add_child(lbl)

	_class_request_option = OptionButton.new()
	_class_request_option.custom_minimum_size = Vector2(140, 34)
	for grp in DataManager.CLASS_GROUPS:
		_class_request_option.add_item(grp)
	_class_request_option.selected = 0
	req_hbox.add_child(_class_request_option)

	var hint_lbl := Label.new()
	hint_lbl.text = "선택 병과 영웅 최소 1명 확정 등장"
	hint_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hint_lbl.add_theme_font_size_override("font_size", 12)
	hint_lbl.modulate = Color(0.75, 0.82, 0.92)
	req_hbox.add_child(hint_lbl)

	_class_request_button = Button.new()
	_class_request_button.custom_minimum_size = Vector2(210, 34)
	_class_request_button.text = "병과 지정 의뢰 (골드 %d)" % CLASS_REQUEST_RECRUIT_COST["gold"]
	_class_request_button.pressed.connect(_on_class_request_recruit_pressed)
	req_hbox.add_child(_class_request_button)

	tavern_vbox.add_child(req_hbox)
	tavern_vbox.move_child(req_hbox, anchor_node.get_index())


func _get_template_class_group(tpl: Dictionary) -> String:
	var hier: Dictionary = DataManager.normalize_class_hierarchy(
		str(tpl.get("class_group", "")),
		str(tpl.get("sub_class", tpl.get("job_class", ""))),
		str(tpl.get("role_category", ""))
	)
	return str(hier.get("class_group", ""))


## 1년차 로그라이크 모드에서 아직 현재 런 로스터에 합류하지 않은 AccountManager 원정 덱 풀 영웅 목록 반환
func _get_unrecruited_expedition_deck_pool() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if not GlobalData.is_roguelike_mode() or AccountManager == null:
		return out
	for hid in AccountManager.get_expedition_deck_pool():
		if GlobalData.has_hero_id_in_roster(hid):
			continue
		var tpl: Dictionary = DataManager.get_hero_template(hid)
		if tpl.is_empty():
			continue
		# 원정 덱에 편성된 해금 영웅은 STORY 네임드 포함 술집 영입 허용 (단, 중복 네임드/SSR 제한은 준수)
		if not GlobalData.can_recruit_hero(tpl):
			continue
		var copy_tpl: Dictionary = tpl.duplicate(true)
		copy_tpl["_from_expedition_deck"] = true
		out.append(copy_tpl)
	return out


func _roll_recruit_candidates(guaranteed_class_group: String = "") -> void:
	_recruit_candidates.clear()
	var priority_deck_pool: Array[Dictionary] = _get_unrecruited_expedition_deck_pool()
	var priority_ids: Dictionary = {}
	for pt in priority_deck_pool:
		priority_ids[str(pt.get("id", ""))] = true

	var pool: Array[Dictionary] = []
	var generic_pool: Array[Dictionary] = []
	var is_roguelike: bool = GlobalData.is_roguelike_mode()
	for h in DataManager.heroes:
		var hid: String = str(h.get("id", ""))
		if priority_ids.has(hid):
			continue
		if not GlobalData.can_recruit_hero_in_tavern(h):
			continue
		# 1년차 로그라이크 일반 보충 풀: TAVERN_COMMON(상시 고용 용병)만 덱 풀 외부에서 등장 허용
		if is_roguelike and not DataManager.hero_has_obtain_type(h, "TAVERN_COMMON"):
			continue
		pool.append(h.duplicate(true))
		if not bool(h.get("is_named", false)):
			generic_pool.append(h.duplicate(true))
	# 모딩 등으로 TAVERN_COMMON 영웅이 하나도 없을 경우 안전 폴백
	if is_roguelike and pool.is_empty():
		for h in DataManager.heroes:
			var hid: String = str(h.get("id", ""))
			if priority_ids.has(hid):
				continue
			if not GlobalData.can_recruit_hero_in_tavern(h):
				continue
			if bool(h.get("is_named", false)):
				continue
			pool.append(h.duplicate(true))
			generic_pool.append(h.duplicate(true))

	if priority_deck_pool.is_empty() and pool.is_empty():
		return

	var picked_templates: Array[Dictionary] = []
	if not guaranteed_class_group.is_empty():
		var matched_priority: Array[int] = []
		for i in range(priority_deck_pool.size()):
			if _get_template_class_group(priority_deck_pool[i]) == guaranteed_class_group:
				matched_priority.append(i)
		if not matched_priority.is_empty():
			var chosen_p: int = matched_priority[randi() % matched_priority.size()]
			picked_templates.append(priority_deck_pool[chosen_p])
			priority_deck_pool.remove_at(chosen_p)
		else:
			var matching_indices: Array[int] = []
			for i in range(pool.size()):
				if _get_template_class_group(pool[i]) == guaranteed_class_group:
					matching_indices.append(i)
			if not matching_indices.is_empty():
				var chosen_idx: int = matching_indices[randi() % matching_indices.size()]
				picked_templates.append(pool[chosen_idx])
				pool.remove_at(chosen_idx)

	# 1년차 로그라이크: 미합류 원정 덱 풀 영웅을 최우선으로 3슬롯까지 배치
	if not priority_deck_pool.is_empty() and picked_templates.size() < 3:
		priority_deck_pool.shuffle()
		var deck_take: int = maxi(0, mini(3 - picked_templates.size(), priority_deck_pool.size()))
		for i in range(deck_take):
			picked_templates.append(priority_deck_pool[i])

	# 덱 풀 인원이 3명 미만이거나 모두 영입된 뒤에는 일반 공용 용병 풀에서 보충
	if picked_templates.size() < 3 and not pool.is_empty():
		pool.shuffle()
		var need_count: int = maxi(0, mini(3 - picked_templates.size(), pool.size()))
		for i in range(need_count):
			picked_templates.append(pool[i])

	var used_preview_names: Array[String] = []
	var picked_ssr_groups: Dictionary = {}
	for raw_tpl in picked_templates:
		var raw_r: String = DataManager.normalize_rarity(raw_tpl.get("rarity", "N"))
		var raw_cg: String = _get_template_class_group(raw_tpl)
		if raw_r == "SSR" and picked_ssr_groups.has(raw_cg):
			continue
		if raw_r == "SSR":
			picked_ssr_groups[raw_cg] = true
		var tpl: Dictionary = _attach_preview_temperaments(raw_tpl, used_preview_names)
		used_preview_names.append(str(tpl.get("name", "")))
		_recruit_candidates.append({
			"template": tpl,
			"cost": _get_recruit_cost_for_template(tpl),
			"recruited": false,
		})

	# 후보 풀이 3종 미만일 경우 일반 영웅(비SSR)에 한해 중복 허용해 3슬롯 채움 (동일 직업군 SSR은 1명만)
	var non_ssr_generic: Array[Dictionary] = []
	for gp in generic_pool:
		var gp_r: String = DataManager.normalize_rarity(gp.get("rarity", "N"))
		var gp_cg: String = _get_template_class_group(gp)
		if gp_r != "SSR" or not picked_ssr_groups.has(gp_cg):
			non_ssr_generic.append(gp)
	while _recruit_candidates.size() < 3 and not non_ssr_generic.is_empty():
		var extra_raw: Dictionary = non_ssr_generic[randi() % non_ssr_generic.size()].duplicate(true)
		var extra_tpl: Dictionary = _attach_preview_temperaments(extra_raw, used_preview_names)
		used_preview_names.append(str(extra_tpl.get("name", "")))
		if DataManager.normalize_rarity(extra_tpl.get("rarity", "N")) == "SSR":
			picked_ssr_groups[_get_template_class_group(extra_tpl)] = true
			non_ssr_generic = non_ssr_generic.filter(func(g: Dictionary) -> bool:
				return DataManager.normalize_rarity(g.get("rarity", "N")) != "SSR" or not picked_ssr_groups.has(_get_template_class_group(g))
			)
		_recruit_candidates.append({
			"template": extra_tpl,
			"cost": _get_recruit_cost_for_template(extra_tpl),
			"recruited": false,
		})


func _attach_preview_temperaments(tpl: Dictionary, exclude_names: Array[String] = []) -> Dictionary:
	var out: Dictionary = tpl.duplicate(true)
	var from_deck: bool = bool(out.get("_from_expedition_deck", false))
	if DataManager.is_general_archetype_hero(out):
		var rolled: Dictionary = DataManager.generate_random_mercenary(str(out.get("id", "")), exclude_names)
		if not rolled.is_empty():
			out = rolled
			if from_deck:
				out["_from_expedition_deck"] = true
	var prev_uid: int = GlobalData.next_hero_uid
	var preview: Dictionary = GlobalData.create_hero_instance(out)
	GlobalData.next_hero_uid = prev_uid
	out["name"] = str(preview.get("name", out.get("name", "영웅")))
	out["given_name"] = str(preview.get("given_name", ""))
	out["race"] = str(preview.get("race", "human"))
	var tpl_rarity: String = DataManager.normalize_rarity(out.get("rarity", "N"))
	out["deploy_cost"] = int(preview.get("deploy_cost", DataManager.get_default_deploy_cost(tpl_rarity)))
	out["origin_rarity"] = str(preview.get("origin_rarity", tpl_rarity))
	out["is_procedural_mercenary"] = bool(preview.get("is_procedural_mercenary", out.get("is_procedural_mercenary", false)))
	out["archetype_id"] = str(preview.get("archetype_id", out.get("id", "")))
	out["archetype_name"] = str(preview.get("archetype_name", out.get("archetype_name", "")))
	out["stat_variance_pct"] = int(preview.get("stat_variance_pct", out.get("stat_variance_pct", 0)))
	out["max_hp"] = int(preview.get("max_hp", out.get("max_hp", 50)))
	out["ad"] = int(preview.get("ad", out.get("ad", 15)))
	out["ap"] = int(preview.get("ap", out.get("ap", 15)))
	out["def"] = int(preview.get("def", out.get("def", 10)))
	out["heal_power"] = int(preview.get("heal_power", out.get("heal_power", 0)))
	out["speed"] = int(preview.get("speed", out.get("speed", 10)))
	out["max_mana"] = int(preview.get("max_mana", out.get("max_mana", 80)))
	out["mana_regen"] = int(preview.get("mana_regen", out.get("mana_regen", 12)))
	out["account_potential"] = int(preview.get("account_potential", 0))
	out["account_bonus_trait_id"] = str(preview.get("account_bonus_trait_id", ""))
	out["account_potential_applied"] = bool(preview.get("account_potential_applied", true))
	out["aptitudes"] = (preview.get("aptitudes", {}) as Dictionary).duplicate()
	out["skill_id"] = str(preview.get("skill_id", ""))
	out["skill1_locked"] = bool(preview.get("skill1_locked", true))
	out["temperaments"] = (preview.get("temperaments", []) as Array).duplicate()
	out["lock_general_temperaments"] = bool(preview.get("lock_general_temperaments", false))
	out["fixed_temperaments"] = (preview.get("fixed_temperaments", []) as Array).duplicate()
	return out


func _on_refresh_recruit_pressed() -> void:
	if not GlobalData.spend_resources(REFRESH_RECRUIT_COST):
		tavern_status_label.text = "자원 부족: 목록 새로고침에는 골드 %d이 필요합니다." % REFRESH_RECRUIT_COST["gold"]
		tavern_status_label.modulate = Color(1.0, 0.5, 0.45)
		return
	_roll_recruit_candidates()
	tavern_status_label.text = "모집 목록을 새로고침했습니다! (골드 -%d)" % REFRESH_RECRUIT_COST["gold"]
	tavern_status_label.modulate = Color(0.75, 0.90, 1.0)
	_refresh_tavern_ui()


func _on_class_request_recruit_pressed() -> void:
	var target_group: String = ""
	if _class_request_option != null and _class_request_option.selected >= 0:
		target_group = _class_request_option.get_item_text(_class_request_option.selected)
	if target_group.is_empty():
		return

	var has_match: bool = false
	for pd in _get_unrecruited_expedition_deck_pool():
		if _get_template_class_group(pd) == target_group:
			has_match = true
			break
	if not has_match:
		var is_rogue: bool = GlobalData.is_roguelike_mode()
		for h in DataManager.heroes:
			if not GlobalData.can_recruit_hero_in_tavern(h):
				continue
			if is_rogue and not DataManager.hero_has_obtain_type(h, "TAVERN_COMMON"):
				continue
			if _get_template_class_group(h) == target_group:
				has_match = true
				break
	if not has_match:
		tavern_status_label.text = "모집 가능한 [%s] 병과 영웅이 없습니다." % target_group
		tavern_status_label.modulate = Color(1.0, 0.55, 0.45)
		return

	if not GlobalData.spend_resources(CLASS_REQUEST_RECRUIT_COST):
		tavern_status_label.text = "자원 부족: 병과 지정 의뢰에는 골드 %d이 필요합니다." % CLASS_REQUEST_RECRUIT_COST["gold"]
		tavern_status_label.modulate = Color(1.0, 0.5, 0.45)
		return

	_roll_recruit_candidates(target_group)
	tavern_status_label.text = "[%s] 병과 지정 의뢰 완료! (골드 -%d)" % [target_group, CLASS_REQUEST_RECRUIT_COST["gold"]]
	tavern_status_label.modulate = Color(0.95, 0.88, 0.55)
	_refresh_tavern_ui()


func _refresh_tavern_ui() -> void:
	var can_refresh: bool = GlobalData.can_afford(REFRESH_RECRUIT_COST)
	refresh_recruit_button.text = "모집 목록 새로고침 (골드 %d)" % REFRESH_RECRUIT_COST["gold"]
	refresh_recruit_button.disabled = not can_refresh or DataManager.heroes.is_empty()
	if _class_request_button != null:
		var can_req: bool = GlobalData.can_afford(CLASS_REQUEST_RECRUIT_COST)
		_class_request_button.text = "병과 지정 의뢰 (골드 %d)" % CLASS_REQUEST_RECRUIT_COST["gold"]
		_class_request_button.disabled = not can_req or DataManager.heroes.is_empty()

	GlobalData.clear_children(candidates_hbox)

	if _recruit_candidates.is_empty():
		tavern_info_label.text = "모집 가능한 영웅 데이터(DataManager.heroes)가 없습니다."
		return

	if GlobalData.is_roguelike_mode():
		var rem_deck_cnt: int = _get_unrecruited_expedition_deck_pool().size()
		if rem_deck_cnt > 0:
			tavern_info_label.text = "술집 모집 후보 (3명) · ★ 원정 덱 미합류 %d명 최우선 등장 (로비 잠재력·기질 계승 · 우클릭/[ⓘ] 상세)" % rem_deck_cnt
		else:
			tavern_info_label.text = "술집 모집 후보 (3명) · 원정 덱 전원 합류 완료 → 일반 공용 용병 등장 (우클릭/[ⓘ] 상세)"
	else:
		tavern_info_label.text = "술집 모집 후보 (3명) — 카드 우클릭 · 더블클릭 · 길게 누르기 · [ⓘ 상세]로 상세 정보 확인"

	for i in range(_recruit_candidates.size()):
		var entry: Dictionary = _recruit_candidates[i]
		var card := _build_candidate_card(i, entry)
		candidates_hbox.add_child(card)


func _on_tavern_card_selected(idx: int) -> void:
	_selected_tavern_idx = idx
	_refresh_tavern_ui()


func _build_candidate_card(idx: int, entry: Dictionary) -> PanelContainer:
	var tpl: Dictionary = entry["template"]
	var cost: Dictionary = entry["cost"]
	var is_recruited: bool = bool(entry.get("recruited", false))
	var can_afford: bool = GlobalData.can_afford(cost)
	var is_named: bool = bool(tpl.get("is_named", false))
	var rarity: String = DataManager.normalize_rarity(tpl.get("rarity", "N"))
	var r_col: Color = DataManager.get_rarity_color(rarity)
	var is_selected: bool = (idx == _selected_tavern_idx)

	var panel := PanelContainer.new()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	panel.tooltip_text = "우클릭 · 더블클릭 · 길게 누르기(0.45초) 또는 [ⓘ 상세] 클릭으로 영웅 상세 정보 확인"
	var border_col: Color = Color(1.0, 0.90, 0.42, 1.0) if is_selected else r_col
	var border_w: int = 3 if is_selected else (2 if is_named else 1)
	panel.add_theme_stylebox_override(
		"panel",
		AssetManager.make_panel_style(Color(0.10, 0.12, 0.19, 0.96), border_col, 8, border_w, 0)
	)

	var inspect_cb: Callable = func() -> void:
		GlobalData.show_hero_detail_popup(tpl, true, cost)
	GlobalData.bind_inspect_interaction(panel, inspect_cb, _on_tavern_card_selected.bind(idx))

	var margin := MarginContainer.new()
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_theme_constant_override("margin_left", 14)
	margin.add_theme_constant_override("margin_top", 14)
	margin.add_theme_constant_override("margin_right", 14)
	margin.add_theme_constant_override("margin_bottom", 14)
	panel.add_child(margin)

	var vbox := VBoxContainer.new()
	vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_theme_constant_override("separation", 10)
	margin.add_child(vbox)

	# 1) 상단: 초상화 + [등급] 이름 + 병과/속성
	var head_hbox := HBoxContainer.new()
	head_hbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	head_hbox.add_theme_constant_override("separation", 10)
	vbox.add_child(head_hbox)

	var portrait := AssetManager.create_hero_portrait(tpl, Vector2(58, 58))
	portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	head_hbox.add_child(portrait)

	var head_info := VBoxContainer.new()
	head_info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head_info.mouse_filter = Control.MOUSE_FILTER_IGNORE
	head_info.add_theme_constant_override("separation", 4)
	head_hbox.add_child(head_info)

	var title_hb := HBoxContainer.new()
	title_hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title_hb.add_theme_constant_override("separation", 6)
	head_info.add_child(title_hb)

	var elem_id: String = str(tpl.get("element", "FIRE"))
	var swatch := ColorRect.new()
	swatch.custom_minimum_size = Vector2(14, 14)
	swatch.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	swatch.mouse_filter = Control.MOUSE_FILTER_IGNORE
	swatch.color = DataManager.get_element_color(elem_id)
	title_hb.add_child(swatch)

	var rarity_lbl := Label.new()
	rarity_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rarity_lbl.add_theme_font_size_override("font_size", 16)
	rarity_lbl.modulate = r_col
	rarity_lbl.text = "[★%s]" % rarity if is_named else "[%s]" % rarity
	title_hb.add_child(rarity_lbl)

	var name_lbl := Label.new()
	name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	name_lbl.add_theme_font_size_override("font_size", 17)
	name_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	name_lbl.text = str(tpl.get("name", "영웅"))
	title_hb.add_child(name_lbl)

	var c_trait: Dictionary = GlobalData.get_hero_trait_summary(tpl)
	var c_race_name: String = GlobalData.get_hero_race_name(tpl)
	var role_lbl := Label.new()
	role_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	role_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	role_lbl.add_theme_font_size_override("font_size", 13)
	role_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	role_lbl.modulate = Color(0.98, 0.86, 0.52) if is_named else Color(0.78, 0.88, 0.98)
	var is_from_deck: bool = bool(tpl.get("_from_expedition_deck", false))
	var acc_pot_lv: int = int(tpl.get("account_potential", 0))
	var deck_pot_tag: String = ""
	if is_from_deck:
		deck_pot_tag += " · ★원정덱"
	if acc_pot_lv > 0:
		deck_pot_tag += " · 잠재Lv.%d" % acc_pot_lv
	role_lbl.text = "[%s] %s · %s  |  %s%s" % [
		c_race_name,
		str(c_trait["role_category"]),
		str(c_trait["sub_class"]),
		DataManager.get_element_name(elem_id),
		deck_pot_tag,
	]
	head_info.add_child(role_lbl)

	var sep := HSeparator.new()
	sep.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_child(sep)

	# 2) 핵심 스탯 3~4개 요약 (장문 설명 제거 · 종족/기질 보정 반영)
	var hp_v: int = roundi(GlobalData.get_hero_base_with_temperament(tpl, "max_hp"))
	var ad_v: int = roundi(GlobalData.get_hero_base_with_temperament(tpl, "ad"))
	var ap_v: int = roundi(GlobalData.get_hero_base_with_temperament(tpl, "ap"))
	var atk_main: int = maxi(ad_v, ap_v)
	var def_v: int = roundi(GlobalData.get_hero_base_with_temperament(tpl, "def"))
	var heal_v: int = roundi(GlobalData.get_hero_base_with_temperament(tpl, "heal_power"))
	var spd_v: int = roundi(GlobalData.get_hero_base_with_temperament(tpl, "speed"))
	var is_healer: bool = (str(c_trait["class_group"]) == "의료" or heal_v >= atk_main)

	var stats_lbl := Label.new()
	stats_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stats_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stats_lbl.add_theme_font_size_override("font_size", 14)
	stats_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if is_healer:
		stats_lbl.text = "HP %d  ·  HEAL %d  ·  DEF %d  ·  SPD %d" % [hp_v, heal_v, def_v, spd_v]
	else:
		stats_lbl.text = "HP %d  ·  ATK %d  ·  DEF %d  ·  SPD %d" % [hp_v, atk_main, def_v, spd_v]
	vbox.add_child(stats_lbl)

	# 3) 보유 기질/스킬 개수 컴팩트 1줄 배지
	var grouped_c: Dictionary = GlobalData.get_hero_temperaments_by_category(tpl)
	var t_cnt: int = (grouped_c["general"] as Array).size() + (grouped_c["veteran"] as Array).size()
	var neg_cnt: int = (grouped_c["negative"] as Array).size()
	var s1: Dictionary = DataManager.get_skill(str(tpl.get("skill_id", "")))
	var s1_name: String = str(s1.get("name", "기본기")) if not s1.is_empty() else "기본기"
	var neg_tag: String = " · ⚠후유증 %d" % neg_cnt if neg_cnt > 0 else ""

	var meta_lbl := Label.new()
	meta_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	meta_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	meta_lbl.add_theme_font_size_override("font_size", 12)
	meta_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	meta_lbl.modulate = Color(0.74, 0.80, 0.90)
	var deploy_c: int = DataManager.normalize_deploy_cost(tpl.get("deploy_cost", null), rarity)
	var var_pct: int = int(tpl.get("stat_variance_pct", 0))
	var var_tag: String = ""
	if bool(tpl.get("is_procedural_mercenary", false)) and var_pct != 0:
		var_tag = " · 개체 %+d%%" % var_pct
	meta_lbl.text = "배치: %s · 코스트 %d  |  주력기: %s  |  기질 %d개%s%s" % [
		str(tpl.get("offense_rank", "전열")),
		deploy_c,
		s1_name,
		t_cnt,
		var_tag,
		neg_tag,
	]
	vbox.add_child(meta_lbl)

	# 4) 고용 비용 1줄 요약
	var cost_lbl := Label.new()
	cost_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cost_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cost_lbl.add_theme_font_size_override("font_size", 13)
	cost_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	cost_lbl.text = "고용 비용: 골드 %dG · 식량 %d" % [int(cost.get("gold", 0)), int(cost.get("food", 0))]
	cost_lbl.modulate = Color(0.62, 0.94, 0.72) if can_afford else Color(1.0, 0.56, 0.48)
	vbox.add_child(cost_lbl)

	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_child(spacer)

	# 5) 하단 버튼 행: [고용] + [ⓘ 상세]
	var btn_hbox := HBoxContainer.new()
	btn_hbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_hbox.add_theme_constant_override("separation", 8)
	vbox.add_child(btn_hbox)

	var recruit_btn := Button.new()
	recruit_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	recruit_btn.custom_minimum_size = Vector2(0, 42)
	recruit_btn.add_theme_font_size_override("font_size", 13)
	var block_reason: String = GlobalData.get_recruit_block_reason(tpl)
	var already_owned_named: bool = not block_reason.is_empty()
	if is_recruited:
		recruit_btn.text = "고용 완료"
		recruit_btn.disabled = true
		AssetManager.style_cta_button(recruit_btn, "slate", 7)
	elif already_owned_named:
		recruit_btn.text = "합류 제한"
		recruit_btn.tooltip_text = block_reason
		recruit_btn.disabled = true
		AssetManager.style_cta_button(recruit_btn, "slate", 7)
	elif not can_afford:
		recruit_btn.text = "자원 부족"
		recruit_btn.disabled = true
		AssetManager.style_cta_button(recruit_btn, "slate", 7)
	else:
		recruit_btn.text = "고용하기"
		recruit_btn.disabled = false
		AssetManager.style_cta_button(recruit_btn, "gold" if rarity in ["SR", "SSR"] else "emerald", 7)
	recruit_btn.pressed.connect(_on_recruit_candidate_pressed.bind(idx))
	btn_hbox.add_child(recruit_btn)

	var detail_btn := Button.new()
	detail_btn.custom_minimum_size = Vector2(78, 42)
	detail_btn.add_theme_font_size_override("font_size", 12)
	detail_btn.text = "ⓘ 상세"
	detail_btn.tooltip_text = "영웅 병과 특성·스킬 전체 효과·초기 기질·성장 잠재력 확인"
	AssetManager.style_cta_button(detail_btn, "azure", 7)
	detail_btn.pressed.connect(inspect_cb)
	btn_hbox.add_child(detail_btn)

	return panel


func _on_recruit_candidate_pressed(idx: int) -> void:
	if idx < 0 or idx >= _recruit_candidates.size():
		return
	var entry: Dictionary = _recruit_candidates[idx]
	if bool(entry.get("recruited", false)):
		return

	var tpl: Dictionary = entry["template"]
	var block_msg: String = GlobalData.get_recruit_block_reason(tpl)
	if not block_msg.is_empty():
		tavern_status_label.text = "합류 제한: %s" % block_msg
		tavern_status_label.modulate = Color(1.0, 0.65, 0.35)
		_refresh_tavern_ui()
		return

	var cost: Dictionary = entry["cost"]
	if not GlobalData.spend_resources(cost):
		tavern_status_label.text = "자원 부족: 영입에는 골드 %d, 식량 %d이 필요합니다." % [cost["gold"], cost["food"]]
		tavern_status_label.modulate = Color(1.0, 0.5, 0.45)
		return

	var new_hero: Dictionary = GlobalData.recruit_hero(tpl)
	if new_hero.is_empty():
		return
	entry["recruited"] = true
	_selected_hero_uid = int(new_hero["uid"])

	tavern_status_label.text = "★ [%s] 영웅을 로스터에 영입했습니다! (현재 총 %d명)" % [
		str(new_hero["name"]),
		GlobalData.hero_roster.size(),
	]
	tavern_status_label.modulate = Color(0.55, 0.95, 0.65)
	_refresh_tavern_ui()


# ==========================================
# 탭 3: 마을 및 성벽 시설 관리
# ==========================================
func _format_cost_inline(cost: Dictionary) -> String:
	var order: Array[String] = ["wood", "stone", "materials", "food", "fine_food", "gold"]
	var labels := {"wood": "목재", "stone": "석재", "materials": "자재", "food": "일반 식량", "fine_food": "고급 식량", "gold": "골드"}
	var parts: PackedStringArray = []
	for k in order:
		var v: int = int(cost.get(k, 0))
		if v > 0:
			parts.append("%s %d" % [labels[k], v])
	for k in cost:
		var ks: String = str(k)
		if not order.has(ks) and int(cost[k]) > 0:
			parts.append("%s %d" % [ks, int(cost[k])])
	return ", ".join(parts) if not parts.is_empty() else "무료"


func _get_wall_expand_cost() -> Dictionary:
	return {
		"stone": 22 + (GlobalData.wall_level - 1) * 12,
		"materials": 22 + (GlobalData.wall_level - 1) * 12,
		"gold": 45 + (GlobalData.wall_level - 1) * 25,
	}


func _get_farm_upgrade_cost() -> Dictionary:
	return {
		"wood": 22 * GlobalData.farm_level,
		"stone": 14 * GlobalData.farm_level,
		"materials": 15 * GlobalData.farm_level,
		"gold": 40 * GlobalData.farm_level,
	}


func _get_mill_upgrade_cost() -> Dictionary:
	return {
		"wood": 16 * GlobalData.lumber_mill_level,
		"stone": 20 * GlobalData.lumber_mill_level,
		"materials": 14 * GlobalData.lumber_mill_level,
		"gold": 40 * GlobalData.lumber_mill_level,
	}


func _get_housing_upgrade_cost() -> Dictionary:
	return GlobalData.get_housing_upgrade_cost()


func _refresh_facilities_ui() -> void:
	var farm_pct: int = maxi(0, GlobalData.farm_level - 1) * 12
	var mill_pct: int = maxi(0, GlobalData.lumber_mill_level - 1) * 12
	var s: Dictionary = GlobalData.calculate_daily_territory_summary()
	var over: int = GlobalData.get_overcrowding_count()
	var pop_txt: String = "%d/%d(⚠+%d)" % [GlobalData.population, GlobalData.max_population, over] if over > 0 else "%d/%d" % [GlobalData.population, GlobalData.max_population]
	var upkeep_g: int = int(s.get("hero_upkeep_gold", 0))
	var gold_net_txt: String = "+%dG(급여-%dG)" % [int(s["tax_gold"]), upkeep_g] if upkeep_g > 0 else "+%dG" % int(s["tax_gold"])
	facility_summary_label.text = "인구 %s  |  사기 %d  |  반란 %.1f  |  예상 정산 %s" % [
		pop_txt,
		GlobalData.citizen_morale,
		GlobalData.get_rebellion_risk_display(),
		gold_net_txt,
	]
	facility_summary_label.tooltip_text = GlobalData.build_territory_detail_text()

	var bs_wall: Dictionary = GlobalData.get_base_tower_stats()
	var mounted_cnt: int = 0
	for sid in GlobalData.equipped_tower_slots:
		if not sid.is_empty():
			mounted_cnt += 1
	wall_summary_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	wall_summary_label.text = "성벽 Lv.%d (%d/%d)  |  포탑 ATK %d  |  타워 %d/%d  |  위험 배율: %s" % [
		GlobalData.wall_level,
		GlobalData.wall_hp,
		GlobalData.wall_max_hp,
		int(bs_wall["atk"]),
		mounted_cnt,
		GlobalData.MAX_TOWER_SLOTS,
		GlobalData.format_effective_difficulty_text(0.0),
	]
	wall_summary_label.tooltip_text = _build_wall_detail_text()
	if _wall_briefing_label != null and is_instance_valid(_wall_briefing_label):
		var brief: Dictionary = GlobalData.get_upcoming_defense_briefing()
		var d_tag: String = "⚠ 오늘 밤 D-Day!" if int(brief["days_left"]) == 0 else "D-%d" % int(brief["days_left"])
		_wall_briefing_label.text = "📋 다음 방어전 브리핑 [제%d차 · %s · %s]  |  주 속성: [%s]  |  주요 적 유형: %s\n%s" % [
			int(brief["wave_num"]),
			d_tag,
			str(brief["faction_label"]),
			str(brief["elements_text"]),
			str(brief["types_text"]),
			"보스 예고: " + str(brief["boss_summary"]),
		]
		if _wall_briefing_panel != null:
			var b_col: Color = Color(0.98, 0.36, 0.28, 0.95) if bool(brief["is_boss_wave"]) else Color(0.92, 0.64, 0.30, 0.88)
			_wall_briefing_panel.add_theme_stylebox_override(
				"panel",
				AssetManager.make_panel_style(Color(0.14, 0.08, 0.11, 0.96) if bool(brief["is_boss_wave"]) else Color(0.11, 0.13, 0.20, 0.96), b_col, 8, 2, 8)
			)

	# 1. 성벽 수리 (석재 + 자재 + 골드, 0 AP)
	var wall_damaged: bool = GlobalData.wall_hp < GlobalData.wall_max_hp
	repair_wall_desc_label.text = "성벽 내구도 +%d 회복 (현재 %d/%d)" % [WALL_REPAIR_AMOUNT, GlobalData.wall_hp, GlobalData.wall_max_hp]
	if not wall_damaged:
		repair_wall_button.text = "수리 불필요 (최대 내구도)"
		repair_wall_button.disabled = true
	else:
		repair_wall_button.text = "성벽 수리\n(%s)" % _format_cost_inline(WALL_REPAIR_COST)
		repair_wall_button.disabled = not GlobalData.can_afford(WALL_REPAIR_COST)

	# 2. 성벽 최대 내구도 증축 (석재 + 자재 + 골드 + AP 1)
	var expand_cost: Dictionary = _get_wall_expand_cost()
	var has_ap: bool = GlobalData.can_spend_town_ap(1)
	expand_wall_desc_label.text = "성벽 Lv.%d → Lv.%d 증축 (최대/현재 내구도 +%d)" % [
		GlobalData.wall_level,
		GlobalData.wall_level + 1,
		WALL_EXPAND_HP_GAIN,
	]
	expand_wall_button.text = "성벽 증축 [AP 1]\n(%s)" % _format_cost_inline(expand_cost)
	expand_wall_button.disabled = (not has_ap) or (not GlobalData.can_afford(expand_cost))
	expand_wall_button.tooltip_text = "" if has_ap else "오늘의 영지 행동력(AP)이 부족합니다."

	# 3. 농장 업그레이드 (목재 + 석재 + 자재 + 골드 + AP 1, 최대 Lv.8)
	var farm_maxed: bool = GlobalData.farm_level >= GlobalData.MAX_FACILITY_LEVEL
	var farm_cost: Dictionary = _get_farm_upgrade_cost()
	if farm_maxed:
		upgrade_farm_desc_label.text = "농장 Lv.%d/%d 최대 확장 완료 (기초 식량 +%d · 효율 +%d%%)" % [
			GlobalData.farm_level,
			GlobalData.MAX_FACILITY_LEVEL,
			(GlobalData.farm_level - 1) * 2,
			farm_pct,
		]
		upgrade_farm_button.text = "최대 레벨 (Lv.%d)" % GlobalData.MAX_FACILITY_LEVEL
		upgrade_farm_button.disabled = true
		upgrade_farm_button.tooltip_text = "농장이 최대 레벨에 도달했습니다."
	else:
		upgrade_farm_desc_label.text = "농장 Lv.%d → Lv.%d 확장 (레벨당 기초 식량 +2 · 효율 +12%% · 현재 +%d%%)" % [
			GlobalData.farm_level,
			GlobalData.farm_level + 1,
			farm_pct,
		]
		upgrade_farm_button.text = "농장 업그레이드 [AP 1]\n(%s)" % _format_cost_inline(farm_cost)
		upgrade_farm_button.disabled = (not has_ap) or (not GlobalData.can_afford(farm_cost))
		upgrade_farm_button.tooltip_text = "" if has_ap else "오늘의 영지 행동력(AP)이 부족합니다."

	# 4. 제재소 업그레이드 (목재 + 석재 + 자재 + 골드 + AP 1, 최대 Lv.8)
	var mill_maxed: bool = GlobalData.lumber_mill_level >= GlobalData.MAX_FACILITY_LEVEL
	var mill_cost: Dictionary = _get_mill_upgrade_cost()
	if mill_maxed:
		upgrade_mill_desc_label.text = "제재소 Lv.%d/%d 최대 확장 완료 (기초 목재·석재 +%d · 채집 +%d%% · 공방 +%d%%)" % [
			GlobalData.lumber_mill_level,
			GlobalData.MAX_FACILITY_LEVEL,
			GlobalData.lumber_mill_level - 1,
			mill_pct,
			(GlobalData.lumber_mill_level - 1) * 6,
		]
		upgrade_mill_button.text = "최대 레벨 (Lv.%d)" % GlobalData.MAX_FACILITY_LEVEL
		upgrade_mill_button.disabled = true
		upgrade_mill_button.tooltip_text = "제재소가 최대 레벨에 도달했습니다."
	else:
		upgrade_mill_desc_label.text = "제재소 Lv.%d → Lv.%d 확장 (레벨당 기초 +1 · 채집 +12%% · 공방 +6%% · 현재 +%d%%)" % [
			GlobalData.lumber_mill_level,
			GlobalData.lumber_mill_level + 1,
			mill_pct,
		]
		upgrade_mill_button.text = "제재소 업그레이드 [AP 1]\n(%s)" % _format_cost_inline(mill_cost)
		upgrade_mill_button.disabled = (not has_ap) or (not GlobalData.can_afford(mill_cost))
		upgrade_mill_button.tooltip_text = "" if has_ap else "오늘의 영지 행동력(AP)이 부족합니다."

	# 5. 시민 사기 진작
	var morale_not_full: bool = GlobalData.citizen_morale < GlobalData.MAX_MORALE
	boost_morale_desc_label.text = "마을 광장 축제/배급 지원으로 시민 사기 +%d (현재 %d/%d)" % [
		MORALE_BOOST_AMOUNT,
		GlobalData.citizen_morale,
		GlobalData.MAX_MORALE,
	]
	if not morale_not_full:
		boost_morale_button.text = "사기 최대치 (100/100)"
		boost_morale_button.disabled = true
	else:
		boost_morale_button.text = "사기 진작 투자\n(%s)" % _format_cost_inline(MORALE_BOOST_COST)
		boost_morale_button.disabled = not GlobalData.can_afford(MORALE_BOOST_COST)

	_refresh_housing_and_governance_ui()
	_refresh_towers_ui()
	_refresh_blacksmith_ui()
	_refresh_research_ui()
	_refresh_supply_shop_ui()
	_refresh_wood_stone_trade_ui()


func _build_supply_shop_tab() -> void:
	if town_tab_container == null:
		return
	var shop_root := MarginContainer.new()
	shop_root.name = "보급 상점"
	_shop_tab_root = shop_root
	shop_root.add_theme_constant_override("margin_left", 16)
	shop_root.add_theme_constant_override("margin_top", 14)
	shop_root.add_theme_constant_override("margin_right", 16)
	shop_root.add_theme_constant_override("margin_bottom", 14)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 10)
	shop_root.add_child(vbox)

	var header := Label.new()
	header.text = "영지 보급 상점 & 방문 행상인 (소비 아이템 구매 및 고급 식량 물물교환)"
	header.add_theme_font_size_override("font_size", 16)
	header.modulate = AssetManager.COL_TEXT_GOLD
	vbox.add_child(header)

	var scroll := ScrollContainer.new()
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = false
	vbox.add_child(scroll)

	_shop_items_vbox = VBoxContainer.new()
	_shop_items_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_shop_items_vbox.add_theme_constant_override("separation", 8)
	scroll.add_child(_shop_items_vbox)

	_shop_status_label = Label.new()
	_shop_status_label.add_theme_font_size_override("font_size", 14)
	_shop_status_label.text = ""
	vbox.add_child(_shop_status_label)

	town_tab_container.add_child(shop_root)


func _refresh_supply_shop_ui() -> void:
	if _shop_items_vbox == null:
		return
	if town_tab_container != null and _shop_tab_root != null:
		var tab_idx: int = town_tab_container.get_tab_idx_from_control(_shop_tab_root)
		if tab_idx >= 0:
			town_tab_container.set_tab_title(tab_idx, "보급 상점 ★행상인" if GlobalData.merchant_present else "보급 상점")
	GlobalData.clear_children(_shop_items_vbox)

	# 1) 방문 행상인(방랑 상인) 구역
	var merch_panel := PanelContainer.new()
	merch_panel.add_theme_stylebox_override(
		"panel",
		AssetManager.make_panel_style(
			Color(0.12, 0.16, 0.12, 0.96) if GlobalData.merchant_present else Color(0.10, 0.11, 0.15, 0.90),
			Color(0.95, 0.78, 0.34, 0.92) if GlobalData.merchant_present else Color(0.42, 0.48, 0.60, 0.55),
			8,
			2 if GlobalData.merchant_present else 1,
			10
		)
	)
	var merch_vb := VBoxContainer.new()
	merch_vb.add_theme_constant_override("separation", 8)
	merch_panel.add_child(merch_vb)

	var merch_title := Label.new()
	merch_title.add_theme_font_size_override("font_size", 15)
	if GlobalData.merchant_present:
		merch_title.text = "🐪 방문 행상인 (방랑 상인) — 오늘 하루 체류 중! (보유 고급 식량: %d개)" % GlobalData.get_resource("fine_food")
		merch_title.modulate = Color(1.0, 0.90, 0.52)
		merch_vb.add_child(merch_title)

		var merch_sub := Label.new()
		merch_sub.add_theme_font_size_override("font_size", 12)
		merch_sub.modulate = Color(0.84, 0.92, 0.84)
		merch_sub.text = "골드 또는 여분 목재·석재·자재를 건네고 고급 식량 및 할인된 희귀 소모품을 거래·물물교환할 수 있습니다."
		merch_vb.add_child(merch_sub)

		for m_idx in range(GlobalData.merchant_offers.size()):
			var offer: Dictionary = GlobalData.merchant_offers[m_idx]
			var stock: int = int(offer.get("stock", 0))
			var o_cost: Dictionary = offer.get("cost", {})
			var offer_card := PanelContainer.new()
			offer_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			offer_card.mouse_filter = Control.MOUSE_FILTER_STOP
			offer_card.tooltip_text = "우클릭 · 더블클릭 · 길게 누르기 또는 [ⓘ] 클릭으로 거래 상세 확인"
			offer_card.add_theme_stylebox_override(
				"panel",
				AssetManager.make_panel_style(Color(0.09, 0.12, 0.10, 0.92), Color(0.75, 0.62, 0.28, 0.55), 6, 1, 0)
			)
			var om := MarginContainer.new()
			om.mouse_filter = Control.MOUSE_FILTER_IGNORE
			om.add_theme_constant_override("margin_left", 10)
			om.add_theme_constant_override("margin_top", 6)
			om.add_theme_constant_override("margin_right", 10)
			om.add_theme_constant_override("margin_bottom", 6)
			offer_card.add_child(om)

			var row_m := HBoxContainer.new()
			row_m.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			row_m.mouse_filter = Control.MOUSE_FILTER_IGNORE
			row_m.add_theme_constant_override("separation", 8)
			om.add_child(row_m)

			var info_m := Label.new()
			info_m.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			info_m.mouse_filter = Control.MOUSE_FILTER_IGNORE
			info_m.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			info_m.add_theme_font_size_override("font_size", 13)
			info_m.text = "%s  ·  재고 %d회" % [
				str(offer.get("title", "행상인 상품")),
				stock,
			]
			info_m.modulate = Color(0.60, 0.64, 0.70) if stock <= 0 else Color(0.96, 0.95, 0.88)
			row_m.add_child(info_m)

			var inspect_m_cb: Callable = func() -> void:
				GlobalData.show_merchant_offer_detail_popup(offer)
			GlobalData.bind_inspect_interaction(offer_card, inspect_m_cb)
			row_m.add_child(GlobalData.create_inspect_icon_button(inspect_m_cb))

			var trade_btn := Button.new()
			trade_btn.custom_minimum_size = Vector2(200, 38)
			trade_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			trade_btn.add_theme_font_size_override("font_size", 12)
			if stock <= 0:
				trade_btn.text = "품절"
				trade_btn.disabled = true
			else:
				trade_btn.text = "거래 (%s)" % _format_cost_inline(o_cost)
				trade_btn.disabled = not GlobalData.can_afford(o_cost)
				AssetManager.style_cta_button(trade_btn, "gold", 6)
				trade_btn.pressed.connect(_on_buy_merchant_offer_pressed.bind(m_idx))
			row_m.add_child(trade_btn)
			merch_vb.add_child(offer_card)
	else:
		var days_wait: int = maxi(1, GlobalData.next_merchant_day - GlobalData.current_day)
		merch_title.text = "🐪 방문 행상인 (부재 중) — 다음 방문 예정: %d일차 (D-%d, 3~4일 간격 방문)" % [GlobalData.next_merchant_day, days_wait]
		merch_title.modulate = Color(0.76, 0.82, 0.92)
		merch_vb.add_child(merch_title)

		var merch_hint := Label.new()
		merch_hint.add_theme_font_size_override("font_size", 12)
		merch_hint.modulate = Color(0.68, 0.74, 0.84)
		merch_hint.text = "행상인이 방문하면 골드나 여분 목재·석재·자재로 [고급 식량]과 할인된 희귀 소모품을 구매·물물교환할 수 있습니다."
		merch_vb.add_child(merch_hint)

	_shop_items_vbox.add_child(merch_panel)
	_shop_items_vbox.add_child(HSeparator.new())

	var regular_hdr := Label.new()
	regular_hdr.text = "영지 상설 보급 상점 (소비 아이템)"
	regular_hdr.add_theme_font_size_override("font_size", 14)
	regular_hdr.modulate = Color(0.78, 0.90, 1.0)
	_shop_items_vbox.add_child(regular_hdr)

	if DataManager.items.is_empty():
		var empty_lbl := Label.new()
		empty_lbl.text = "판매 중인 아이템이 없습니다."
		_shop_items_vbox.add_child(empty_lbl)
		return

	for it in DataManager.items:
		var iid: String = str(it.get("id", ""))
		var r: String = DataManager.normalize_rarity(it.get("rarity", "N"))
		var buy_cost: Dictionary = it.get("buy_cost", {"gold": 15})
		var cost_gold: int = int(buy_cost.get("gold", 15))
		var owned: int = GlobalData.get_item_count(iid)
		var itype: String = str(it.get("item_type", "HEAL_HP"))
		var is_def_only: bool = (itype in ["REPAIR_WALL", "OVERDRIVE_TOWERS"])
		var u_combat: bool = bool(it.get("usable_in_combat", true))
		var u_dungeon: bool = bool(it.get("usable_in_dungeon", false))
		var u_defense: bool = is_def_only or (u_combat and not (itype in ["REVIVE_ALLY", "RECOVER_FATIGUE"]))
		var scope_label: String = ""
		if is_def_only:
			scope_label = "디펜스 전용"
		elif u_defense and u_dungeon:
			scope_label = "오펜스·던전·디펜스 공용"
		elif u_defense:
			scope_label = "오펜스·디펜스 공용"
		elif u_combat and u_dungeon:
			scope_label = "오펜스·던전 전용 (디펜스 불가)"
		elif u_dungeon:
			scope_label = "던전 전용 (디펜스 불가)"
		else:
			scope_label = "오펜스 전용 (디펜스 불가)"

		var r_col: Color = DataManager.get_rarity_color(r)
		var panel := PanelContainer.new()
		panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		panel.mouse_filter = Control.MOUSE_FILTER_STOP
		panel.tooltip_text = "우클릭 · 더블클릭 · 길게 누르기 또는 [ⓘ] 클릭으로 상세 효과 확인"
		panel.add_theme_stylebox_override(
			"panel",
			AssetManager.make_panel_style(Color(0.09, 0.11, 0.17, 0.94), Color(r_col.r, r_col.g, r_col.b, 0.52), 6, 1, 0)
		)
		var margin := MarginContainer.new()
		margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
		margin.add_theme_constant_override("margin_left", 12)
		margin.add_theme_constant_override("margin_top", 7)
		margin.add_theme_constant_override("margin_right", 12)
		margin.add_theme_constant_override("margin_bottom", 7)
		panel.add_child(margin)

		var row := HBoxContainer.new()
		row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_theme_constant_override("separation", 8)
		margin.add_child(row)

		var info_lbl := Label.new()
		info_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		info_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		info_lbl.add_theme_font_size_override("font_size", 13)
		info_lbl.modulate = r_col.lightened(0.16)
		info_lbl.text = "[%s] %s  ·  [%s]  ·  보유 %d개" % [
			r,
			str(it.get("name", iid)),
			scope_label,
			owned,
		]
		row.add_child(info_lbl)

		var inspect_item_cb: Callable = func() -> void:
			GlobalData.show_item_detail_popup(it, owned, buy_cost, scope_label)
		GlobalData.bind_inspect_interaction(panel, inspect_item_cb)
		row.add_child(GlobalData.create_inspect_icon_button(inspect_item_cb))

		var buy_btn := Button.new()
		buy_btn.custom_minimum_size = Vector2(168, 38)
		buy_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		buy_btn.text = "구매 x1 (%dG)" % cost_gold
		buy_btn.disabled = not GlobalData.can_afford(buy_cost)
		AssetManager.style_cta_button(buy_btn, "gold" if not buy_btn.disabled else "slate", 6)
		buy_btn.pressed.connect(_on_buy_shop_item_pressed.bind(iid))
		row.add_child(buy_btn)

		_shop_items_vbox.add_child(panel)


func _on_buy_merchant_offer_pressed(offer_index: int) -> void:
	var res: Dictionary = GlobalData.buy_merchant_offer(offer_index)
	if bool(res.get("ok", false)):
		if SoundManager != null:
			SoundManager.play_sfx("ui_click")
		if _shop_status_label != null:
			_shop_status_label.text = "★ " + str(res.get("message", "행상인 거래 완료!"))
			_shop_status_label.modulate = Color(0.55, 0.95, 0.65)
	elif _shop_status_label != null:
		_shop_status_label.text = str(res.get("reason", "행상인 거래 실패"))
		_shop_status_label.modulate = Color(1.0, 0.5, 0.45)


func _on_buy_shop_item_pressed(item_id: String) -> void:
	var res: Dictionary = GlobalData.buy_item_from_shop(item_id, 1)
	if bool(res.get("bought", false)):
		var it: Dictionary = res["item"]
		if SoundManager != null:
			SoundManager.play_sfx("ui_click")
		if _shop_status_label != null:
			_shop_status_label.text = "구매 완료: [%s] x1 (현재 %d개 보유)" % [
				str(it.get("name", item_id)),
				GlobalData.get_item_count(item_id),
			]
			_shop_status_label.modulate = Color(0.55, 0.95, 0.65)
	elif _shop_status_label != null:
		_shop_status_label.text = "골드가 부족해 아이템을 구매할 수 없습니다."
		_shop_status_label.modulate = Color(1.0, 0.5, 0.45)


func _get_dynamic_facility_cards_vbox() -> VBoxContainer:
	var dyn: VBoxContainer = get_node_or_null("%DynamicFacilityCardsVBox") as VBoxContainer
	if dyn != null:
		return dyn
	var fac_list: VBoxContainer = get_node_or_null("MarginContainer/MainVBox/TownTabContainer/마을/FacilityScroll/FacilityListVBox") as VBoxContainer
	if fac_list == null:
		return null
	dyn = fac_list.get_node_or_null("DynamicFacilityCardsVBox") as VBoxContainer
	if dyn == null:
		dyn = VBoxContainer.new()
		dyn.name = "DynamicFacilityCardsVBox"
		dyn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		dyn.add_theme_constant_override("separation", 10)
		fac_list.add_child(dyn)
	return dyn


func _make_facility_card(parent_vbox: VBoxContainer, card_title: String, btn_name: String, btn_min_size: Vector2, cb: Callable) -> Dictionary:
	var card := PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var margin := MarginContainer.new()
	margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	margin.add_theme_constant_override("margin_left", 14)
	margin.add_theme_constant_override("margin_top", 10)
	margin.add_theme_constant_override("margin_right", 14)
	margin.add_theme_constant_override("margin_bottom", 10)
	card.add_child(margin)

	var hb := HBoxContainer.new()
	hb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hb.add_theme_constant_override("separation", 14)
	margin.add_child(hb)

	var info_vb := VBoxContainer.new()
	info_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info_vb.add_theme_constant_override("separation", 4)
	hb.add_child(info_vb)

	var title_lbl := Label.new()
	title_lbl.text = card_title
	title_lbl.add_theme_font_size_override("font_size", 16)
	title_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info_vb.add_child(title_lbl)

	var desc_lbl := Label.new()
	desc_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	desc_lbl.add_theme_font_size_override("font_size", 13)
	desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info_vb.add_child(desc_lbl)

	var btn := Button.new()
	btn.name = btn_name
	btn.custom_minimum_size = btn_min_size
	btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	btn.pressed.connect(cb)
	hb.add_child(btn)

	parent_vbox.add_child(card)
	return {"card": card, "label": desc_lbl, "button": btn}


func _build_wood_stone_trade_row() -> void:
	# [마을] 탭 동적 시설 카드는 _build_housing_and_governance_rows()에서 DynamicFacilityCardsVBox(VBoxContainer)로 통합 생성합니다.
	pass


func _build_housing_and_governance_rows() -> void:
	var dyn_vbox: VBoxContainer = _get_dynamic_facility_cards_vbox()
	if dyn_vbox == null:
		return
	GlobalData.clear_children(dyn_vbox)

	var relief_card: Dictionary = _make_facility_card(
		dyn_vbox,
		"특별 구휼 배급 (긴급 민심 안정)",
		"SpecialReliefButton",
		Vector2(220, 48),
		_on_special_relief_pressed
	)
	_relief_desc_label = relief_card["label"]
	_relief_button = relief_card["button"]

	var patrol_card: Dictionary = _make_facility_card(
		dyn_vbox,
		"치안대 경비 순찰 강화",
		"SecurityPatrolButton",
		Vector2(220, 48),
		_on_security_patrol_pressed
	)
	_patrol_desc_label = patrol_card["label"]
	_patrol_button = patrol_card["button"]

	# 목재·석재 분리 정제 카드 (AP 1 소모, VBox + HBox로 1280x720 대응)
	var refine_card_panel := PanelContainer.new()
	refine_card_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var refine_m := MarginContainer.new()
	refine_m.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	refine_m.add_theme_constant_override("margin_left", 14)
	refine_m.add_theme_constant_override("margin_top", 10)
	refine_m.add_theme_constant_override("margin_right", 14)
	refine_m.add_theme_constant_override("margin_bottom", 10)
	refine_card_panel.add_child(refine_m)
	var refine_vb := VBoxContainer.new()
	refine_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	refine_vb.add_theme_constant_override("separation", 6)
	refine_m.add_child(refine_vb)
	var refine_t := Label.new()
	refine_t.text = "원재료 분리 정제 · 가공 (0 AP)"
	refine_t.add_theme_font_size_override("font_size", 16)
	refine_t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	refine_vb.add_child(refine_t)
	_refine_desc_label = Label.new()
	_refine_desc_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_refine_desc_label.add_theme_font_size_override("font_size", 13)
	_refine_desc_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	refine_vb.add_child(_refine_desc_label)
	var refine_btn_hb := HBoxContainer.new()
	refine_btn_hb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	refine_btn_hb.add_theme_constant_override("separation", 10)
	refine_vb.add_child(refine_btn_hb)
	_refine_wood_button = Button.new()
	_refine_wood_button.name = "RefineWoodButton"
	_refine_wood_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_refine_wood_button.custom_minimum_size = Vector2(0, 44)
	_refine_wood_button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_refine_wood_button.pressed.connect(_on_convert_wood_pressed)
	refine_btn_hb.add_child(_refine_wood_button)
	_refine_stone_button = Button.new()
	_refine_stone_button.name = "RefineStoneButton"
	_refine_stone_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_refine_stone_button.custom_minimum_size = Vector2(0, 44)
	_refine_stone_button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_refine_stone_button.pressed.connect(_on_convert_stone_pressed)
	refine_btn_hb.add_child(_refine_stone_button)
	dyn_vbox.add_child(refine_card_panel)

	# 잉여 식량 시장 교역 카드 (AP 1 · 일 1회)
	var ftrade_card := PanelContainer.new()
	ftrade_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var ftrade_m := MarginContainer.new()
	ftrade_m.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ftrade_m.add_theme_constant_override("margin_left", 14)
	ftrade_m.add_theme_constant_override("margin_top", 10)
	ftrade_m.add_theme_constant_override("margin_right", 14)
	ftrade_m.add_theme_constant_override("margin_bottom", 10)
	ftrade_card.add_child(ftrade_m)
	var ftrade_vb := VBoxContainer.new()
	ftrade_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ftrade_vb.add_theme_constant_override("separation", 6)
	ftrade_m.add_child(ftrade_vb)
	var ftrade_t := Label.new()
	ftrade_t.text = "잉여 식량 시장 교역 (일 1회 · 0 AP)"
	ftrade_t.add_theme_font_size_override("font_size", 16)
	ftrade_t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ftrade_vb.add_child(ftrade_t)
	_food_trade_desc_label = Label.new()
	_food_trade_desc_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_food_trade_desc_label.add_theme_font_size_override("font_size", 13)
	_food_trade_desc_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	ftrade_vb.add_child(_food_trade_desc_label)
	var ftrade_hb := HBoxContainer.new()
	ftrade_hb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ftrade_hb.add_theme_constant_override("separation", 10)
	ftrade_vb.add_child(ftrade_hb)
	_food_trade_gold_button = Button.new()
	_food_trade_gold_button.name = "FoodTradeGoldButton"
	_food_trade_gold_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_food_trade_gold_button.custom_minimum_size = Vector2(0, 44)
	_food_trade_gold_button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_food_trade_gold_button.pressed.connect(_on_food_trade_gold_pressed)
	ftrade_hb.add_child(_food_trade_gold_button)
	_food_trade_fine_button = Button.new()
	_food_trade_fine_button.name = "FoodTradeFineButton"
	_food_trade_fine_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_food_trade_fine_button.custom_minimum_size = Vector2(0, 44)
	_food_trade_fine_button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_food_trade_fine_button.pressed.connect(_on_food_trade_fine_pressed)
	ftrade_hb.add_child(_food_trade_fine_button)
	dyn_vbox.add_child(ftrade_card)

	# 출정 전 고급 식량 특식 버프 카드 (0 AP · 일 1회)
	var exp_feast_card: Dictionary = _make_facility_card(
		dyn_vbox,
		"출정 전 특식 지급 (고급 식량 전투 버프)",
		"ExpeditionFineFoodButton",
		Vector2(220, 48),
		_on_expedition_fine_food_pressed
	)
	_expedition_feast_desc_label = exp_feast_card["label"]
	_expedition_feast_button = exp_feast_card["button"]

	AssetManager.style_cta_button(_relief_button, "emerald", 7)
	AssetManager.style_cta_button(_patrol_button, "azure", 7)
	AssetManager.style_cta_button(_refine_wood_button, "slate", 7)
	AssetManager.style_cta_button(_refine_stone_button, "slate", 7)
	AssetManager.style_cta_button(_food_trade_gold_button, "gold", 7)
	AssetManager.style_cta_button(_food_trade_fine_button, "emerald", 7)
	AssetManager.style_cta_button(_expedition_feast_button, "gold", 7)


func _build_town_workforce_panel() -> void:
	var fac_scroll: ScrollContainer = get_node_or_null("MarginContainer/MainVBox/TownTabContainer/마을/FacilityScroll") as ScrollContainer
	if fac_scroll != null:
		fac_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		fac_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
		fac_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		fac_scroll.follow_focus = false
	var fac_list: VBoxContainer = get_node_or_null("MarginContainer/MainVBox/TownTabContainer/마을/FacilityScroll/FacilityListVBox") as VBoxContainer
	if fac_list == null or _workforce_panel != null:
		return
	fac_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fac_list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_workforce_panel = WORKFORCE_PANEL_SCRIPT.new()
	_workforce_panel.name = "TownWorkforcePanel"
	_workforce_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_workforce_panel.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	fac_list.add_child(_workforce_panel)
	fac_list.move_child(_workforce_panel, 0)


func _apply_town_ui_polish() -> void:
	var header_panel: PanelContainer = get_node_or_null("MarginContainer/MainVBox/TopBarPanel") as PanelContainer
	if header_panel != null:
		header_panel.add_theme_stylebox_override(
			"panel",
			AssetManager.make_panel_style(Color(0.08, 0.10, 0.16, 0.96), AssetManager.COL_BORDER_GOLD, 10, 2, 0)
		)
	AssetManager.style_cta_button(skip_deploy_rest_button, "slate", 7)
	AssetManager.style_cta_button(ready_deploy_button, "gold", 8)
	AssetManager.style_cta_button(calendar_button, "azure", 7)
	AssetManager.style_cta_button(hero_detail_popup_button, "slate", 6)
	AssetManager.style_cta_button(facility_detail_button, "slate", 6)
	AssetManager.style_cta_button(wall_detail_button, "slate", 6)
	AssetManager.style_cta_button(blacksmith_detail_button, "slate", 6)
	AssetManager.style_cta_button(research_execute_button, "gold", 7)
	if research_detail_panel != null:
		research_detail_panel.add_theme_stylebox_override(
			"panel",
			AssetManager.make_panel_style(Color(0.08, 0.10, 0.16, 0.96), AssetManager.COL_BORDER_GOLD, 8, 2, 0)
		)
	AssetManager.style_cta_button(hero_heal_button, "emerald", 7)
	AssetManager.style_cta_button(hero_train_button, "azure", 7)
	AssetManager.style_cta_button(party_rest_button, "emerald", 7)
	AssetManager.style_cta_button(hero_dismiss_button, "crimson", 7)
	AssetManager.style_cta_button(refresh_recruit_button, "azure", 7)
	AssetManager.style_cta_button(_class_request_button, "gold", 7)
	AssetManager.style_cta_button(quick_formation_button, "emerald", 7)
	AssetManager.style_cta_button(clear_preset_button, "slate", 7)
	AssetManager.style_cta_button(deploy_confirm_button, "gold", 8)
	AssetManager.style_cta_button(deploy_skip_rest_button, "slate", 7)
	AssetManager.style_cta_button(deploy_cancel_button, "slate", 7)
	AssetManager.style_cta_button(dismiss_confirm_ok_button, "crimson", 7)
	AssetManager.style_cta_button(dismiss_confirm_cancel_button, "slate", 7)
	AssetManager.style_cta_button(repair_wall_button, "emerald", 7)
	AssetManager.style_cta_button(expand_wall_button, "gold", 7)
	AssetManager.style_cta_button(upgrade_farm_button, "emerald", 7)
	AssetManager.style_cta_button(upgrade_mill_button, "azure", 7)
	AssetManager.style_cta_button(boost_morale_button, "gold", 7)


func _refresh_housing_and_governance_ui() -> void:
	var has_ap: bool = GlobalData.can_spend_town_ap(1)
	if _housing_desc_label != null and _housing_button != null:
		var h_cost: Dictionary = _get_housing_upgrade_cost()
		_housing_desc_label.text = "주거 지구 Lv.%d → Lv.%d 확장 (최대 인구 %d → %d | 사기 70+ 정산 시 자연 유입)" % [
			GlobalData.housing_level,
			GlobalData.housing_level + 1,
			GlobalData.max_population,
			GlobalData.max_population + HOUSING_POP_CAP_GAIN,
		]
		_housing_button.text = "주거 지구 확장 [AP 1]\n(%s)" % _format_cost_inline(h_cost)
		_housing_button.disabled = (not has_ap) or (not GlobalData.can_afford(h_cost))
		_housing_button.tooltip_text = "최대 수용 인구를 늘려 일일 세수 및 성장을 뒷받침합니다." if has_ap else "오늘의 영지 행동력(AP)이 부족합니다."

	if _patrol_desc_label != null and _patrol_button != null:
		_patrol_desc_label.text = "치안대 경비 순찰 강화 — 야간 질서 유지 및 성내 불만 진정 (시민 사기 +3)"
		_patrol_button.text = "치안 순찰 강화 [AP 1]\n(%s)" % _format_cost_inline(SECURITY_PATROL_COST)
		var can_patrol: bool = has_ap and GlobalData.can_afford(SECURITY_PATROL_COST)
		_patrol_button.disabled = not can_patrol
		if not has_ap:
			_patrol_button.tooltip_text = "오늘의 영지 행동력(AP)이 부족합니다."
		else:
			_patrol_button.tooltip_text = "성내 질서를 순찰해 민심을 안정시키고 사기를 소폭 회복합니다."

	if _relief_desc_label != null and _relief_button != null:
		_relief_desc_label.text = "긴급 구휼 식량·자금 배급 — 시민 사기 +10 및 민심 안정 (현재 사기 %d/%d)" % [
			GlobalData.citizen_morale,
			GlobalData.MAX_MORALE,
		]
		_relief_button.text = "특별 구휼 배급\n(%s)" % _format_cost_inline(SPECIAL_RELIEF_COST)
		var needs_relief: bool = (GlobalData.citizen_morale < GlobalData.MAX_MORALE) or (GlobalData.rebellion_risk > 0)
		_relief_button.disabled = (not needs_relief) or (not GlobalData.can_afford(SPECIAL_RELIEF_COST))
		_relief_button.tooltip_text = "AP 소모 없이 시민 사기를 크게 회복시키고 민심을 안정시킵니다."


func _refresh_wood_stone_trade_ui() -> void:
	if _refine_desc_label != null and _refine_wood_button != null and _refine_stone_button != null:
		var w: int = GlobalData.get_resource("wood")
		var s: int = GlobalData.get_resource("stone")
		_refine_desc_label.text = "비축 원재료를 공방 자재로 정제합니다 — 보유 목재 %d · 석재 %d (각 16개 · 0 AP)" % [w, s]
		_refine_wood_button.text = "목재 정제\n(목재 16 → 자재 +5)"
		_refine_wood_button.disabled = (w < 16)
		_refine_wood_button.tooltip_text = "AP 소모 없이 목재 16을 건축 자재 5로 가공합니다."
		_refine_stone_button.text = "석재 가공\n(석재 16 → 자재 +5 · +6G)"
		_refine_stone_button.disabled = (s < 16)
		_refine_stone_button.tooltip_text = "AP 소모 없이 석재 16을 건축 자재 5와 골드 6으로 가공합니다."

	if _food_trade_desc_label != null and _food_trade_gold_button != null and _food_trade_fine_button != null:
		var cur_food: int = GlobalData.get_resource("food")
		var used_today: bool = GlobalData.daily_food_trade_used
		if used_today:
			_food_trade_desc_label.text = "✓ 금일 잉여 식량 시장 교역을 완료했습니다. (내일 초기화 · 보유 식량 %d)" % cur_food
		else:
			_food_trade_desc_label.text = "잉여 일반 식량(보유 %d)을 골드 또는 고급 식량으로 전환합니다. (일 1회 · 0 AP)" % cur_food
		_food_trade_gold_button.text = "시장 판매 완료" if used_today else "식량 시장 판매\n(식량 30 → 골드 +20G)"
		_food_trade_gold_button.disabled = used_today or (cur_food < 30)
		_food_trade_fine_button.text = "특식 가공 완료" if used_today else "고급 식량 가공\n(식량 25 → 고급 식량 +1)"
		_food_trade_fine_button.disabled = used_today or (cur_food < 25)

	if _expedition_feast_desc_label != null and _expedition_feast_button != null:
		var cur_fine: int = GlobalData.get_resource("fine_food")
		var buff_on: bool = GlobalData.daily_fine_food_expedition_buff
		if buff_on:
			_expedition_feast_desc_label.text = "★ 오늘 출정 특식 버프 활성화됨! 전 영웅 전투 스탯 +8% · 던전 피로 누적 -20% (보유 고급 식량 %d)" % cur_fine
			_expedition_feast_button.text = "✓ 특식 버프 활성 중"
			_expedition_feast_button.disabled = true
		else:
			_expedition_feast_desc_label.text = "고급 식량 1개(보유 %d)를 소비해 오늘 하루 전 영웅 전투 스탯 +8%% · 던전 피로 -20%% 버프를 부여합니다. (0 AP)" % cur_fine
			_expedition_feast_button.text = "출정 특식 지급\n(고급 식량 1개)"
			_expedition_feast_button.disabled = (cur_fine < 1)


func _on_convert_wood_pressed() -> void:
	if not GlobalData.spend_resources({"wood": 16}):
		_set_facility_status("정제할 목재(16개 이상)가 부족합니다.", false)
		return
	GlobalData.apply_deltas({"materials": 5})
	_set_facility_status("목재 16을 정제해 건축 자재 +5를 확보했습니다!", true)


func _on_convert_stone_pressed() -> void:
	if not GlobalData.spend_resources({"stone": 16}):
		_set_facility_status("가공할 석재(16개 이상)가 부족합니다.", false)
		return
	GlobalData.apply_deltas({"materials": 5, "gold": 6})
	_set_facility_status("석재 16을 가공해 건축 자재 +5, 골드 +6을 확보했습니다!", true)


func _on_food_trade_gold_pressed() -> void:
	if GlobalData.daily_food_trade_used:
		_set_facility_status("오늘 이미 잉여 식량 시장 교역을 사용했습니다.", false)
		return
	if not GlobalData.spend_resources({"food": 30}):
		_set_facility_status("교역할 일반 식량(30개 이상)이 부족합니다.", false)
		return
	GlobalData.daily_food_trade_used = true
	GlobalData.apply_deltas({"gold": 20})
	_set_facility_status("잉여 식량 30을 시장에 판매해 골드 +20G를 확보했습니다!", true)


func _on_food_trade_fine_pressed() -> void:
	if GlobalData.daily_food_trade_used:
		_set_facility_status("오늘 이미 잉여 식량 시장 교역을 사용했습니다.", false)
		return
	if not GlobalData.spend_resources({"food": 25}):
		_set_facility_status("가공할 일반 식량(25개 이상)이 부족합니다.", false)
		return
	GlobalData.daily_food_trade_used = true
	GlobalData.apply_deltas({"fine_food": 1})
	_set_facility_status("잉여 식량 25를 정제해 고급 식량 +1개를 확보했습니다!", true)


func _on_expedition_fine_food_pressed() -> void:
	var res: Dictionary = GlobalData.activate_fine_food_expedition_buff()
	if not bool(res.get("ok", false)):
		_set_facility_status(str(res.get("reason", "출정 특식 지급 실패")), false)
		return
	_set_facility_status(str(res.get("message", "출정 특식 버프 활성화 완료!")), true)


func _get_base_tower_atk_cost() -> Dictionary:
	return {"materials": 20 * GlobalData.base_tower_atk_level, "gold": 38 * GlobalData.base_tower_atk_level}


func _get_base_tower_spd_cost() -> Dictionary:
	return {"materials": 20 * GlobalData.base_tower_spd_level, "gold": 38 * GlobalData.base_tower_spd_level}


func _format_tower_stat_summary(t_tpl: Dictionary) -> String:
	var role: String = str(t_tpl.get("tower_role", "ATTACK"))
	var iv: float = float(t_tpl.get("attack_interval", 1.5))
	var eff_sk: Dictionary = DataManager.get_skill(str(t_tpl.get("on_hit_effect_id", "")))
	var eff_note: String = " | 효과:%s" % str(eff_sk.get("name", "")) if not eff_sk.is_empty() else ""
	if role == "SUPPORT" or str(t_tpl.get("target_scope", "")) == "ALL_ALLIES":
		var parts: PackedStringArray = ["지원형"]
		if int(t_tpl.get("support_heal", 0)) > 0:
			parts.append("치유 +%d" % int(t_tpl["support_heal"]))
		if int(t_tpl.get("support_shield", 0)) > 0:
			parts.append("보호막 +%d" % int(t_tpl["support_shield"]))
		if int(t_tpl.get("wall_repair", 0)) > 0:
			parts.append("성벽수리 +%d" % int(t_tpl["wall_repair"]))
		return "%s / %.2fs%s" % [" · ".join(parts), iv, eff_note]
	return "ATK %d / %.2fs%s" % [int(t_tpl.get("atk", 20)), iv, eff_note]


func _refresh_towers_ui() -> void:
	var bs: Dictionary = GlobalData.get_base_tower_stats()
	var max_bt_lv: int = GlobalData.MAX_BASE_TOWER_LEVEL
	var cur_atk_lv: int = int(bs["atk_level"])
	var cur_spd_lv: int = int(bs["spd_level"])
	base_tower_desc_label.text = "현재 공격력 %d (Lv.%d/%d) | 공격 주기 %.2f초 (Lv.%d/%d)" % [
		int(bs["atk"]), cur_atk_lv, max_bt_lv, float(bs["attack_interval"]), cur_spd_lv, max_bt_lv
	]
	var atk_cost: Dictionary = _get_base_tower_atk_cost()
	if cur_atk_lv >= max_bt_lv:
		base_tower_atk_button.text = "공격력 최대 강화 (Lv.%d)" % max_bt_lv
		base_tower_atk_button.disabled = true
	else:
		base_tower_atk_button.text = "공격력 강화 (+5)\n(자재 %d, 골드 %d)" % [atk_cost["materials"], atk_cost["gold"]]
		base_tower_atk_button.disabled = not GlobalData.can_afford(atk_cost)

	var spd_cost: Dictionary = _get_base_tower_spd_cost()
	if cur_spd_lv >= max_bt_lv:
		base_tower_spd_button.text = "공격속도 최대 강화 (Lv.%d)" % max_bt_lv
		base_tower_spd_button.disabled = true
	else:
		base_tower_spd_button.text = "공격속도 강화 (-0.11s)\n(자재 %d, 골드 %d)" % [spd_cost["materials"], spd_cost["gold"]]
		base_tower_spd_button.disabled = not GlobalData.can_afford(spd_cost)

	GlobalData.clear_children(tower_mounts_hbox)
	for i in range(GlobalData.MAX_TOWER_SLOTS):
		var tid: String = GlobalData.equipped_tower_slots[i] if i < GlobalData.equipped_tower_slots.size() else ""
		var t_tpl: Dictionary = DataManager.get_tower(tid) if not tid.is_empty() else {}
		var m_btn := Button.new()
		m_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		m_btn.custom_minimum_size = Vector2(0, 48)
		m_btn.add_theme_font_size_override("font_size", 12)
		var is_sel: bool = (i == _selected_tower_mount_idx)
		if t_tpl.is_empty():
			m_btn.text = "%s슬롯 %d: (비어 있음)" % ["▶ " if is_sel else "", i + 1]
		else:
			m_btn.text = "%s슬롯 %d: %s [%s]" % ["▶ " if is_sel else "", i + 1, str(t_tpl.get("name", tid)), DataManager.format_target_scope_korean(str(t_tpl.get("target_scope", "SINGLE_FRONT")), true)]
		m_btn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		m_btn.modulate = Color(0.55, 0.92, 1.0) if is_sel else Color.WHITE
		m_btn.pressed.connect(_on_tower_mount_selected.bind(i))
		tower_mounts_hbox.add_child(m_btn)

	# 1) 성벽 탭: 보유한 커스텀 타워 슬롯 배치 목록 (슬림 카드 + 상세 팝업 통일)
	GlobalData.clear_children(tower_mount_list_vbox)
	var any_owned_tower: bool = false
	for t_tpl in DataManager.towers:
		var tid: String = str(t_tpl.get("id", ""))
		if not GlobalData.has_owned_tower(tid):
			continue
		any_owned_tower = true
		var equipped_at: int = GlobalData.equipped_tower_slots.find(tid)
		var elem_col: Color = DataManager.get_element_color(str(t_tpl.get("element", "FIRE")))
		var row_panel: PanelContainer = _make_blacksmith_row_panel(elem_col, equipped_at == _selected_tower_mount_idx)

		var row := HBoxContainer.new()
		row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_theme_constant_override("separation", 8)
		(row_panel.get_child(0) as MarginContainer).add_child(row)

		var lbl := Label.new()
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		lbl.add_theme_font_size_override("font_size", 13)
		lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		var elem_name: String = DataManager.get_element_name(str(t_tpl.get("element", "FIRE")))
		var scope_kr: String = DataManager.format_target_scope_korean(str(t_tpl.get("target_scope", "SINGLE_FRONT")))
		var mount_note: String = " [슬롯%d 장착중]" % (equipped_at + 1) if equipped_at >= 0 else " [대기중]"
		lbl.text = "%s [%s · %s]%s\n%s" % [
			str(t_tpl.get("name", tid)),
			elem_name,
			scope_kr,
			mount_note,
			_format_tower_stat_summary(t_tpl),
		]
		row.add_child(lbl)

		var t_tpl_copy: Dictionary = t_tpl
		var inspect_t_cb := func() -> void: GlobalData.show_tower_detail_popup(t_tpl_copy)
		GlobalData.bind_inspect_interaction(row_panel, inspect_t_cb)
		row.add_child(GlobalData.create_inspect_icon_button(inspect_t_cb))

		var act_btn := Button.new()
		act_btn.custom_minimum_size = Vector2(148, 38)
		act_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		if equipped_at == _selected_tower_mount_idx:
			act_btn.text = "슬롯 %d 해제" % (_selected_tower_mount_idx + 1)
			AssetManager.style_cta_button(act_btn, "crimson", 6)
			act_btn.pressed.connect(_on_unequip_tower_pressed.bind(_selected_tower_mount_idx))
		else:
			act_btn.text = "슬롯 %d 배치" % (_selected_tower_mount_idx + 1)
			AssetManager.style_cta_button(act_btn, "emerald", 6)
			act_btn.pressed.connect(_on_equip_tower_pressed.bind(_selected_tower_mount_idx, tid))
		row.add_child(act_btn)
		tower_mount_list_vbox.add_child(row_panel)

	if not any_owned_tower:
		var empty_mount_lbl := Label.new()
		empty_mount_lbl.add_theme_font_size_override("font_size", 13)
		empty_mount_lbl.modulate = Color(0.8, 0.84, 0.9)
		empty_mount_lbl.text = "보유 중인 커스텀 타워가 없습니다. [연구소]에서 설계를 해금한 뒤 [대장간]에서 제작하세요."
		tower_mount_list_vbox.add_child(empty_mount_lbl)

	# 2) 대장간 탭: 커스텀 타워 제작 카탈로그 (연구 해금 여부 연동 · 슬림 행 + 상세 팝업)
	GlobalData.clear_children(tower_catalog_vbox)
	for t_tpl in DataManager.towers:
		var tid: String = str(t_tpl.get("id", ""))
		var cost: Dictionary = t_tpl.get("build_cost", {"materials": 20, "gold": 30})
		var owned: bool = GlobalData.has_owned_tower(tid)
		var unlocked: bool = GlobalData.is_tower_unlocked(tid)
		var req_res_id: String = DataManager.get_required_research_for_tower(tid)
		var req_res: Dictionary = DataManager.get_research(req_res_id) if not req_res_id.is_empty() else {}
		var req_name: String = str(req_res.get("name", req_res_id))
		var row_key: String = "tower:" + tid
		var elem_col: Color = DataManager.get_element_color(str(t_tpl.get("element", "FIRE")))
		var row_panel: PanelContainer = _make_blacksmith_row_panel(elem_col if unlocked else Color(0.32, 0.36, 0.44, 0.7), _selected_blacksmith_key == row_key)

		var row := HBoxContainer.new()
		row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_theme_constant_override("separation", 8)
		(row_panel.get_child(0) as MarginContainer).add_child(row)

		var info_vb := VBoxContainer.new()
		info_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info_vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		info_vb.add_theme_constant_override("separation", 2)
		row.add_child(info_vb)

		var elem_name: String = DataManager.get_element_name(str(t_tpl.get("element", "FIRE")))
		var state_note: String = " [보유중]" if owned else (" [🔒%s]" % req_name if not unlocked else "")
		var title_lbl := Label.new()
		title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		title_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		title_lbl.add_theme_font_size_override("font_size", 13)
		title_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		title_lbl.text = "[%s] %s%s" % [elem_name, str(t_tpl.get("name", tid)), state_note]
		if not unlocked:
			title_lbl.modulate = Color(0.68, 0.72, 0.78)
		elif owned:
			title_lbl.modulate = Color(0.68, 0.96, 0.78)
		else:
			title_lbl.modulate = Color(0.94, 0.96, 1.0)
		info_vb.add_child(title_lbl)

		var sub_lbl := Label.new()
		sub_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		sub_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		sub_lbl.add_theme_font_size_override("font_size", 12)
		sub_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		sub_lbl.modulate = Color(0.76, 0.82, 0.92)
		sub_lbl.text = "%s  |  재료: %s" % [_format_tower_stat_summary(t_tpl), _format_cost_inline(cost)]
		info_vb.add_child(sub_lbl)

		var inspect_t_cb: Callable = func() -> void:
			GlobalData.show_tower_detail_popup(t_tpl)
		GlobalData.bind_inspect_interaction(row_panel, inspect_t_cb, _on_blacksmith_row_selected.bind(row_key))

		row.add_child(GlobalData.create_inspect_icon_button(inspect_t_cb))

		var act_btn := Button.new()
		act_btn.custom_minimum_size = Vector2(132, 36)
		act_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		act_btn.add_theme_font_size_override("font_size", 12)
		if not unlocked:
			act_btn.text = "미해금"
			act_btn.tooltip_text = "연구소에서 [%s] 완료 필요" % req_name
			act_btn.disabled = true
			AssetManager.style_cta_button(act_btn, "slate", 6)
		elif owned:
			act_btn.text = "보유 중"
			act_btn.tooltip_text = "성벽 탭에서 슬롯에 장착할 수 있습니다."
			act_btn.disabled = true
			AssetManager.style_cta_button(act_btn, "slate", 6)
		else:
			var can_make_t: bool = GlobalData.can_afford(cost)
			act_btn.text = "포탑 제작"
			act_btn.tooltip_text = "필요 자원: %s (0 AP)" % _format_cost_inline(cost)
			act_btn.disabled = not can_make_t
			AssetManager.style_cta_button(act_btn, "azure" if can_make_t else "slate", 6)
			act_btn.pressed.connect(_on_craft_tower_pressed.bind(tid))
		row.add_child(act_btn)
		tower_catalog_vbox.add_child(row_panel)


func _on_tower_mount_selected(idx: int) -> void:
	_selected_tower_mount_idx = idx
	_refresh_towers_ui()


func _on_upgrade_base_tower_atk_pressed() -> void:
	if GlobalData.base_tower_atk_level >= GlobalData.MAX_BASE_TOWER_LEVEL:
		_set_wall_status("기본 포탑 공격력이 이미 최대 레벨(Lv.%d)입니다." % GlobalData.MAX_BASE_TOWER_LEVEL, false)
		return
	var cost: Dictionary = _get_base_tower_atk_cost()
	if not GlobalData.spend_resources(cost):
		_set_wall_status("자원이 부족해 기본 포탑 공격력을 강화할 수 없습니다.", false)
		return
	GlobalData.upgrade_base_tower_atk()
	_set_wall_status("성벽 기본 포탑 공격력 Lv.%d/%d 강화 완료!" % [GlobalData.base_tower_atk_level, GlobalData.MAX_BASE_TOWER_LEVEL], true)


func _on_upgrade_base_tower_spd_pressed() -> void:
	if GlobalData.base_tower_spd_level >= GlobalData.MAX_BASE_TOWER_LEVEL:
		_set_wall_status("기본 포탑 공격속도가 이미 최대 레벨(Lv.%d)입니다." % GlobalData.MAX_BASE_TOWER_LEVEL, false)
		return
	var cost: Dictionary = _get_base_tower_spd_cost()
	if not GlobalData.spend_resources(cost):
		_set_wall_status("자원이 부족해 기본 포탑 공속을 강화할 수 없습니다.", false)
		return
	GlobalData.upgrade_base_tower_spd()
	_set_wall_status("성벽 기본 포탑 공격속도 Lv.%d/%d 강화 완료!" % [GlobalData.base_tower_spd_level, GlobalData.MAX_BASE_TOWER_LEVEL], true)


func _on_craft_tower_pressed(tower_id: String) -> void:
	var t_tpl: Dictionary = DataManager.get_tower(tower_id)
	if t_tpl.is_empty():
		return
	if not GlobalData.is_tower_unlocked(tower_id):
		var req_res: Dictionary = DataManager.get_research(DataManager.get_required_research_for_tower(tower_id))
		_set_blacksmith_status("연구소에서 [%s] 연구를 먼저 완료해야 제작할 수 있습니다." % str(req_res.get("name", "")), false)
		return
	var cost: Dictionary = t_tpl.get("build_cost", {"materials": 20, "gold": 30})
	if not GlobalData.spend_resources(cost):
		_set_blacksmith_status("자원이 부족해 커스텀 타워를 제작할 수 없습니다.", false)
		return
	GlobalData.add_owned_tower(tower_id)
	_set_blacksmith_status("커스텀 타워 [%s] 제작 완료! (성벽 탭에서 장착 슬롯 변경 가능)" % str(t_tpl.get("name", tower_id)), true)


func _on_equip_tower_pressed(slot_idx: int, tower_id: String) -> void:
	GlobalData.equip_tower_to_slot(slot_idx, tower_id)
	var t_tpl: Dictionary = DataManager.get_tower(tower_id)
	_set_wall_status("타워 슬롯 %d에 [%s] 장착 완료!" % [slot_idx + 1, str(t_tpl.get("name", tower_id))], true)


func _on_unequip_tower_pressed(slot_idx: int) -> void:
	GlobalData.unequip_tower_slot(slot_idx)
	_set_wall_status("타워 슬롯 %d의 타워를 해제했습니다." % (slot_idx + 1), true)


func _on_repair_wall_pressed() -> void:
	if GlobalData.wall_hp >= GlobalData.wall_max_hp:
		return
	if not GlobalData.spend_resources(WALL_REPAIR_COST):
		_set_wall_status("자원이 부족해 성벽을 수리할 수 없습니다.", false)
		return
	var before: int = GlobalData.wall_hp
	GlobalData.repair_wall(WALL_REPAIR_AMOUNT)
	_set_wall_status("성벽 수리 완료! 내구도 +%d (%d/%d)" % [GlobalData.wall_hp - before, GlobalData.wall_hp, GlobalData.wall_max_hp], true)


func _on_expand_wall_pressed() -> void:
	if not GlobalData.can_spend_town_ap(1):
		_set_wall_status("오늘의 영지 행동력(AP)이 부족해 성벽을 증축할 수 없습니다.", false)
		return
	var cost: Dictionary = _get_wall_expand_cost()
	if not GlobalData.spend_resources(cost):
		_set_wall_status("자원이 부족해 성벽을 증축할 수 없습니다. (%s)" % _format_cost_inline(cost), false)
		return
	GlobalData.spend_town_ap(1)
	GlobalData.upgrade_wall_max_hp(WALL_EXPAND_HP_GAIN)
	_set_wall_status("성벽 증축 완료! Lv.%d 달성 (내구도 %d/%d) [남은 AP %d]" % [GlobalData.wall_level, GlobalData.wall_hp, GlobalData.wall_max_hp, GlobalData.town_ap], true)


func _on_upgrade_farm_pressed() -> void:
	if GlobalData.farm_level >= GlobalData.MAX_FACILITY_LEVEL:
		_set_facility_status("농장이 이미 최대 레벨(Lv.%d)입니다." % GlobalData.MAX_FACILITY_LEVEL, false)
		return
	if not GlobalData.can_spend_town_ap(1):
		_set_facility_status("오늘의 영지 행동력(AP)이 부족해 농장을 업그레이드할 수 없습니다.", false)
		return
	var cost: Dictionary = _get_farm_upgrade_cost()
	if not GlobalData.spend_resources(cost):
		_set_facility_status("자원이 부족해 농장을 업그레이드할 수 없습니다. (%s)" % _format_cost_inline(cost), false)
		return
	GlobalData.spend_town_ap(1)
	GlobalData.upgrade_farm()
	_set_facility_status("농장 Lv.%d/%d 업그레이드 완료! (농민 식량 생산 보너스 +%d%%) [남은 AP %d]" % [GlobalData.farm_level, GlobalData.MAX_FACILITY_LEVEL, (GlobalData.farm_level - 1) * 12, GlobalData.town_ap], true)


func _on_upgrade_mill_pressed() -> void:
	if GlobalData.lumber_mill_level >= GlobalData.MAX_FACILITY_LEVEL:
		_set_facility_status("제재소가 이미 최대 레벨(Lv.%d)입니다." % GlobalData.MAX_FACILITY_LEVEL, false)
		return
	if not GlobalData.can_spend_town_ap(1):
		_set_facility_status("오늘의 영지 행동력(AP)이 부족해 제재소를 업그레이드할 수 없습니다.", false)
		return
	var cost: Dictionary = _get_mill_upgrade_cost()
	if not GlobalData.spend_resources(cost):
		_set_facility_status("자원이 부족해 제재소를 업그레이드할 수 없습니다. (%s)" % _format_cost_inline(cost), false)
		return
	GlobalData.spend_town_ap(1)
	GlobalData.upgrade_lumber_mill()
	_set_facility_status("제재소 Lv.%d/%d 업그레이드 완료! (채집 +%d%% · 공방 +%d%%) [남은 AP %d]" % [GlobalData.lumber_mill_level, GlobalData.MAX_FACILITY_LEVEL, (GlobalData.lumber_mill_level - 1) * 12, (GlobalData.lumber_mill_level - 1) * 6, GlobalData.town_ap], true)


func _on_upgrade_housing_pressed() -> void:
	if not GlobalData.can_spend_town_ap(1):
		_set_facility_status("오늘의 영지 행동력(AP)이 부족해 주거 지구를 확장할 수 없습니다.", false)
		return
	var cost: Dictionary = _get_housing_upgrade_cost()
	if not GlobalData.spend_resources(cost):
		_set_facility_status("자원이 부족해 주거 지구를 확장할 수 없습니다. (%s)" % _format_cost_inline(cost), false)
		return
	GlobalData.spend_town_ap(1)
	GlobalData.upgrade_housing(HOUSING_POP_CAP_GAIN)
	_set_facility_status("주거 지구 Lv.%d 확장 완료! 최대 수용 인구 %d명 달성 [남은 AP %d]" % [GlobalData.housing_level, GlobalData.max_population, GlobalData.town_ap], true)


func _on_security_patrol_pressed() -> void:
	if not GlobalData.can_spend_town_ap(1):
		_set_facility_status("오늘의 영지 행동력(AP)이 부족해 치안 순찰을 강화할 수 없습니다.", false)
		return
	if not GlobalData.spend_resources(SECURITY_PATROL_COST):
		_set_facility_status("골드가 부족해 치안 순찰을 강화할 수 없습니다.", false)
		return
	GlobalData.spend_town_ap(1)
	GlobalData.add_rebellion_risk(-2)
	GlobalData.add_morale(3)
	_set_facility_status("치안 순찰 강화 완료! 성내 질서 안정화 및 시민 사기 +3 (%d/%d) [남은 AP %d]" % [GlobalData.citizen_morale, GlobalData.MAX_MORALE, GlobalData.town_ap], true)


func _on_special_relief_pressed() -> void:
	if GlobalData.rebellion_risk <= 0 and GlobalData.citizen_morale >= GlobalData.MAX_MORALE:
		_set_facility_status("현재 시민 민심과 사기가 이미 최상입니다.", false)
		return
	if not GlobalData.spend_resources(SPECIAL_RELIEF_COST):
		_set_facility_status("자원이 부족해 특별 구휼 배급을 실행할 수 없습니다.", false)
		return
	GlobalData.add_rebellion_risk(-1)
	GlobalData.add_morale(10)
	_set_facility_status("특별 구휼 배급 완료! 시민 사기 +10 (%d/%d)" % [GlobalData.citizen_morale, GlobalData.MAX_MORALE], true)


func _on_boost_morale_pressed() -> void:
	if GlobalData.citizen_morale >= GlobalData.MAX_MORALE:
		return
	if not GlobalData.spend_resources(MORALE_BOOST_COST):
		_set_facility_status("자원이 부족해 사기 진작 투자를 진행할 수 없습니다.", false)
		return
	var before: int = GlobalData.citizen_morale
	GlobalData.add_morale(MORALE_BOOST_AMOUNT)
	_set_facility_status("시민 사기 진작 완료! 사기 +%d (%d/%d)" % [GlobalData.citizen_morale - before, GlobalData.citizen_morale, GlobalData.MAX_MORALE], true)


func _set_facility_status(msg: String, success: bool) -> void:
	facility_status_label.text = msg
	facility_status_label.modulate = Color(0.55, 0.95, 0.65) if success else Color(1.0, 0.5, 0.45)


func _set_wall_status(msg: String, success: bool) -> void:
	wall_status_label.text = msg
	wall_status_label.modulate = Color(0.55, 0.95, 0.65) if success else Color(1.0, 0.5, 0.45)


func _set_blacksmith_status(msg: String, success: bool) -> void:
	blacksmith_status_label.text = msg
	blacksmith_status_label.modulate = Color(0.55, 0.95, 0.65) if success else Color(1.0, 0.5, 0.45)


func _set_research_status(msg: String, success: bool) -> void:
	research_status_label.text = msg
	research_status_label.modulate = Color(0.55, 0.95, 0.65) if success else Color(1.0, 0.5, 0.45)


# ==========================================
# 영웅 장비 슬롯 & 장착 선택 팝업
# ==========================================
func _inspect_selected_hero_slot(slot_type: String) -> void:
	var hero: Dictionary = GlobalData.get_hero_by_uid(_selected_hero_uid)
	if hero.is_empty():
		return
	var equipped: Dictionary = hero.get("equipped_items", {})
	var inst_val: Variant = equipped.get(slot_type, null)
	if inst_val == null:
		_open_equip_picker(slot_type)
		return
	var inst_id: int = int(inst_val)
	var tpl: Dictionary = GlobalData.get_equipment_template_for_instance(inst_id)
	if tpl.is_empty():
		_open_equip_picker(slot_type)
		return
	GlobalData.show_equipment_detail_popup(tpl, inst_id, GlobalData.get_equipment_upgrade_level(inst_id), {}, hero)


func _refresh_hero_equip_slot_buttons(hero: Dictionary) -> void:
	var equipped: Dictionary = hero.get("equipped_items", {})
	var btn_map: Dictionary = {
		"WEAPON": equip_weapon_button,
		"ARMOR": equip_armor_button,
		"ACCESSORY": equip_accessory_button,
	}
	for slot_type in DataManager.SLOT_TYPES:
		var btn: Button = btn_map[slot_type]
		var slot_label: String = DataManager.get_slot_label(slot_type)
		btn.disabled = false
		btn.expand_icon = true
		var inst_val: Variant = equipped.get(slot_type, null)
		if inst_val == null:
			btn.text = "%s: (비어 있음)" % slot_label
			btn.tooltip_text = "%s 슬롯 — 좌클릭: 장착 선택" % slot_label
			btn.icon = AssetManager.get_slot_emblem_texture(slot_type)
			btn.modulate = Color(0.85, 0.88, 0.94, 0.9)
		else:
			var tpl: Dictionary = GlobalData.get_equipment_template_for_instance(int(inst_val))
			if tpl.is_empty():
				btn.text = "%s: (비어 있음)" % slot_label
				btn.tooltip_text = "%s 슬롯 — 좌클릭: 장착 선택" % slot_label
				btn.icon = AssetManager.get_slot_emblem_texture(slot_type)
				btn.modulate = Color(0.85, 0.88, 0.94, 0.9)
			else:
				var inst_id: int = int(inst_val)
				var up_lv: int = GlobalData.get_equipment_upgrade_level(inst_id)
				var up_tag: String = " (+%d)" % up_lv if up_lv > 0 else ""
				var r: String = DataManager.normalize_rarity(tpl.get("rarity", "N"))
				var is_named_eq: bool = bool(tpl.get("is_named", false))
				var res_mark: String = " [공명]" if GlobalData.is_signature_resonance_active(hero, tpl) else ""
				var named_mark: String = "★" if is_named_eq else ""
				var eq_elem: String = DataManager.normalize_element_id(tpl.get("element", "NONE"), true)
				var eq_elem_icon: String = "%s" % DataManager.get_element_icon(eq_elem) if eq_elem != "NONE" else ""
				btn.text = "%s: %s%s[%s] %s%s%s" % [slot_label, eq_elem_icon, named_mark, r, str(tpl.get("name", "")), up_tag, res_mark]
				var eq_elem_line: String = "\n속성: %s (속성 공명 적용)" % DataManager.get_element_badge_text(eq_elem) if eq_elem != "NONE" else ""
				btn.tooltip_text = "%s[%s] %s%s%s\n%s\n(좌클릭: 교체/해제 · 우클릭/길게 누르기: 상세 팝업)" % [
					named_mark, r, str(tpl.get("name", "")), up_tag, eq_elem_line, GlobalData.format_equipment_compact_stats(tpl, up_lv, 4)
				]
				btn.icon = AssetManager.get_equipment_icon(tpl)
				btn.modulate = Color(1.0, 0.88, 0.40) if not res_mark.is_empty() else DataManager.get_rarity_color(r)


func _open_equip_picker(slot_type: String) -> void:
	var hero: Dictionary = GlobalData.get_hero_by_uid(_selected_hero_uid)
	if hero.is_empty():
		return
	_picking_slot_type = slot_type
	equip_picker_overlay.visible = true
	_refresh_equip_picker_list()


func _close_equip_picker() -> void:
	equip_picker_overlay.visible = false
	_picking_slot_type = ""


func _refresh_equip_picker_list() -> void:
	GlobalData.clear_children(equip_picker_list_vbox)

	var hero: Dictionary = GlobalData.get_hero_by_uid(_selected_hero_uid)
	if hero.is_empty() or _picking_slot_type.is_empty():
		_close_equip_picker()
		return

	var slot_label: String = DataManager.get_slot_label(_picking_slot_type)
	equip_picker_title_label.text = "%s — %s 장착 선택" % [str(hero.get("name", "영웅")), slot_label]
	equip_picker_sub_label.text = "전용 장비 및 직업군 제한(%s)을 통과한 보유 %s만 표시됩니다." % [
		str(hero.get("job_class", "")),
		slot_label,
	]

	var equipped: Dictionary = hero.get("equipped_items", {})
	var current_inst_val: Variant = equipped.get(_picking_slot_type, null)
	var current_inst_id: int = int(current_inst_val) if current_inst_val != null else -1
	equip_picker_unequip_button.disabled = (current_inst_id == -1)

	# 현재 장착 중인 장비 헤더 및 비교 기준 스탯 추출
	var cur_bonuses: Dictionary = {}
	var cur_tpl: Dictionary = {}
	var cur_up_lv: int = 0
	if current_inst_id != -1:
		cur_tpl = GlobalData.get_equipment_template_for_instance(current_inst_id)
		cur_up_lv = GlobalData.get_equipment_upgrade_level(current_inst_id)
		if not cur_tpl.is_empty():
			cur_bonuses = GlobalData.get_equipment_scaled_bonuses(cur_tpl, cur_up_lv) if cur_up_lv > 0 else cur_tpl.get("stat_bonuses", {})
			var cur_panel := PanelContainer.new()
			cur_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			cur_panel.add_theme_stylebox_override(
				"panel",
				AssetManager.make_panel_style(Color(0.11, 0.16, 0.22, 0.96), AssetManager.COL_BORDER_GOLD, 8, 2, 10)
			)
			var cur_lbl := Label.new()
			cur_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			cur_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			cur_lbl.add_theme_font_size_override("font_size", 13)
			cur_lbl.modulate = Color(1.0, 0.92, 0.62)
			var cur_up_tag: String = " +%d강" % cur_up_lv if cur_up_lv > 0 else ""
			cur_lbl.text = "▶ 현재 장착 중: [%s] %s%s\n   옵션: %s" % [
				DataManager.normalize_rarity(cur_tpl.get("rarity", "N")),
				str(cur_tpl.get("name", "")),
				cur_up_tag,
				GlobalData.format_equipment_compact_stats(cur_tpl, cur_up_lv, 6),
			]
			cur_panel.add_child(cur_lbl)
			equip_picker_list_vbox.add_child(cur_panel)

	# 장착 가능 장비 수집 및 등급·강화도·장착여부 기준 정렬
	var rarity_rank := {"SSR": 4, "SR": 3, "R": 2, "N": 1}
	var candidates: Array[Dictionary] = []
	for item in GlobalData.equipment_inventory:
		var inst_id: int = int(item.get("inst_id", -1))
		var tpl: Dictionary = DataManager.get_equipment(str(item.get("equip_id", "")))
		if tpl.is_empty() or str(tpl.get("slot_type", "")) != _picking_slot_type:
			continue
		if not GlobalData.can_equip(hero, tpl):
			continue
		candidates.append({
			"inst_id": inst_id,
			"tpl": tpl,
			"rarity_score": int(rarity_rank.get(DataManager.normalize_rarity(tpl.get("rarity", "N")), 1)),
			"up_lv": GlobalData.get_equipment_upgrade_level(inst_id),
			"is_current": (inst_id == current_inst_id),
		})
	candidates.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if bool(a["is_current"]) != bool(b["is_current"]):
			return bool(a["is_current"])
		if int(a["rarity_score"]) != int(b["rarity_score"]):
			return int(a["rarity_score"]) > int(b["rarity_score"])
		return int(a["up_lv"]) > int(b["up_lv"])
	)

	var matching_count: int = candidates.size()
	for entry in candidates:
		var inst_id: int = int(entry["inst_id"])
		var tpl: Dictionary = entry["tpl"]
		var r: String = DataManager.normalize_rarity(tpl.get("rarity", "N"))
		var is_named_eq: bool = bool(tpl.get("is_named", false))
		var res_tag: String = " ★공명" if GlobalData.is_signature_resonance_active(hero, tpl) else ""
		var owner_uid: int = GlobalData.get_equipment_owner_uid(inst_id)
		var owner_tag: String = ""
		if owner_uid == _selected_hero_uid:
			owner_tag = " [장착중]"
		elif owner_uid != -1:
			var other_hero: Dictionary = GlobalData.get_hero_by_uid(owner_uid)
			if not other_hero.is_empty():
				owner_tag = " [%s]" % str(other_hero.get("name", ""))
		var up_lv: int = int(entry["up_lv"])
		var up_tag: String = " +%d강" % up_lv if up_lv > 0 else ""

		var row_panel := _make_blacksmith_row_panel(DataManager.get_rarity_color(r), inst_id == current_inst_id)
		var hbox := HBoxContainer.new()
		hbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		hbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hbox.add_theme_constant_override("separation", 8)
		(row_panel.get_child(0) as MarginContainer).add_child(hbox)

		var info_vbox := VBoxContainer.new()
		info_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info_vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
		info_vbox.add_theme_constant_override("separation", 2)
		hbox.add_child(info_vbox)

		var title_lbl := Label.new()
		title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		title_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		title_lbl.add_theme_font_size_override("font_size", 14)
		title_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		title_lbl.modulate = DataManager.get_rarity_color(r)
		var eq_prefix: String = "★[%s]" % r if is_named_eq else "[%s]" % r
		title_lbl.text = "%s %s%s%s%s" % [eq_prefix, str(tpl.get("name", "")), up_tag, res_tag, owner_tag]
		info_vbox.add_child(title_lbl)

		var detail_lbl := Label.new()
		detail_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		detail_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		detail_lbl.add_theme_font_size_override("font_size", 12)
		detail_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		detail_lbl.modulate = Color(0.80, 0.86, 0.95)
		detail_lbl.text = GlobalData.format_equipment_compact_stats(tpl, up_lv, 5)
		info_vbox.add_child(detail_lbl)

		if inst_id != current_inst_id:
			var delta_str: String = _format_equip_stat_delta(tpl, up_lv, cur_bonuses)
			if not delta_str.is_empty():
				var delta_lbl := Label.new()
				delta_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				delta_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
				delta_lbl.add_theme_font_size_override("font_size", 12)
				delta_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
				delta_lbl.modulate = Color(0.65, 0.94, 0.78)
				delta_lbl.text = "비교 변화: " + delta_str
				info_vbox.add_child(delta_lbl)

		var inspect_ep_cb: Callable = func() -> void:
			GlobalData.show_equipment_detail_popup(tpl, inst_id, up_lv, {}, hero)
		GlobalData.bind_inspect_interaction(row_panel, inspect_ep_cb)

		hbox.add_child(GlobalData.create_inspect_icon_button(inspect_ep_cb))

		var eq_btn := Button.new()
		eq_btn.custom_minimum_size = Vector2(96, 36)
		eq_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		if inst_id == current_inst_id:
			eq_btn.text = "장착됨"
			eq_btn.disabled = true
			AssetManager.style_cta_button(eq_btn, "slate", 6)
		else:
			eq_btn.text = "교체" if current_inst_id != -1 else "장착"
			AssetManager.style_cta_button(eq_btn, "emerald", 6)
			eq_btn.pressed.connect(_on_equip_picker_item_pressed.bind(inst_id))
		hbox.add_child(eq_btn)

		equip_picker_list_vbox.add_child(row_panel)

	if matching_count == 0:
		var empty_lbl := Label.new()
		empty_lbl.text = "인벤토리에 장착 가능한 %s이(가) 없습니다. (마을 시설 관리 → 대장간에서 제작/구매 가능)" % slot_label
		empty_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		equip_picker_list_vbox.add_child(empty_lbl)


func _format_equip_stat_delta(cand_tpl: Dictionary, cand_up_lv: int, cur_bonuses: Dictionary) -> String:
	var cand_bonuses: Dictionary = GlobalData.get_equipment_scaled_bonuses(cand_tpl, cand_up_lv) if cand_up_lv > 0 else cand_tpl.get("stat_bonuses", {})
	var labels := {
		"ad": "AD", "ap": "AP", "def": "DEF", "max_hp": "HP", "heal_power": "HEAL",
		"speed": "SPD", "crit_rate": "치명", "crit_dmg": "치피", "dmg_bonus": "피해",
		"armor_pen": "방관", "final_dmg_mult": "최종", "max_mana": "MP", "mana_regen": "MP재생",
	}
	var order: PackedStringArray = ["ad", "ap", "def", "max_hp", "heal_power", "speed", "crit_rate", "dmg_bonus", "armor_pen", "crit_dmg", "final_dmg_mult", "max_mana", "mana_regen"]
	var parts: PackedStringArray = []
	for k in order:
		var diff: float = float(cand_bonuses.get(k, 0.0)) - float(cur_bonuses.get(k, 0.0))
		if absf(diff) < 0.0001:
			continue
		var arrow: String = "▲" if diff > 0.0 else "▼"
		if k in ["dmg_bonus", "crit_rate", "crit_dmg", "armor_pen", "final_dmg_mult"]:
			parts.append("%s%s %+.0f%%" % [arrow, str(labels.get(k, k)), diff * 100.0])
		else:
			parts.append("%s%s %+d" % [arrow, str(labels.get(k, k)), roundi(diff)])
		if parts.size() >= 6:
			break
	return " · ".join(parts)


func _on_equip_picker_item_pressed(inst_id: int) -> void:
	var hero: Dictionary = GlobalData.get_hero_by_uid(_selected_hero_uid)
	if hero.is_empty():
		return
	var tpl: Dictionary = GlobalData.get_equipment_template_for_instance(inst_id)
	if GlobalData.equip_item(_selected_hero_uid, inst_id):
		hero_action_status_label.text = "%s에게 [%s] 장착 완료!" % [str(hero.get("name", "")), str(tpl.get("name", ""))]
		hero_action_status_label.modulate = Color(0.55, 0.95, 0.65)
		_close_equip_picker()


func _on_equip_picker_unequip_pressed() -> void:
	if _picking_slot_type.is_empty():
		return
	if GlobalData.unequip_slot(_selected_hero_uid, _picking_slot_type):
		hero_action_status_label.text = "%s 슬롯 장비를 해제했습니다." % DataManager.get_slot_label(_picking_slot_type)
		hero_action_status_label.modulate = Color(0.75, 0.90, 1.0)
	_close_equip_picker()


func _format_equipment_bonuses(tpl: Dictionary, upgrade_level: int = 0) -> String:
	var bonuses: Dictionary = GlobalData.get_equipment_scaled_bonuses(tpl, upgrade_level) if upgrade_level > 0 else tpl.get("stat_bonuses", {})
	var parts: PackedStringArray = []
	var labels: Dictionary = {
		"max_hp": "HP",
		"max_mana": "최대MP",
		"mana_regen": "MP재생",
		"ad": "AD(물리)",
		"ap": "AP(마법)",
		"atk": "ATK",
		"def": "DEF",
		"heal_power": "HEAL",
		"speed": "SPD",
		"dmg_bonus": "피해+",
		"crit_rate": "치명%",
		"crit_dmg": "치피%",
		"armor_pen": "방관%",
		"final_dmg_mult": "최종%",
	}
	for k in DataManager.EQUIP_STAT_KEYS:
		var v: float = float(bonuses.get(k, 0.0))
		if absf(v) < 0.0001:
			continue
		if k in ["dmg_bonus", "crit_rate", "crit_dmg", "armor_pen", "final_dmg_mult"]:
			parts.append("%s %+.0f%%" % [labels.get(k, k), v * 100.0])
		else:
			parts.append("%s %+d" % [labels.get(k, k), roundi(v)])
	return ", ".join(parts) if not parts.is_empty() else "스탯 보정 없음"


func _build_blacksmith_upgrade_and_batch_ui() -> void:
	if blacksmith_disassemble_vbox == null or _blacksmith_upgrade_vbox != null:
		return
	var dis_card_vbox: Control = blacksmith_disassemble_vbox.get_parent()
	if dis_card_vbox != null:
		_batch_disassemble_button = Button.new()
		_batch_disassemble_button.name = "BatchDisassembleLowButton"
		_batch_disassemble_button.custom_minimum_size = Vector2(0, 36)
		_batch_disassemble_button.text = "미장착 N/R등급 일괄 분해"
		_batch_disassemble_button.modulate = Color(1.0, 0.80, 0.60)
		_batch_disassemble_button.pressed.connect(_on_batch_disassemble_low_pressed)
		dis_card_vbox.add_child(_batch_disassemble_button)
		dis_card_vbox.move_child(_batch_disassemble_button, blacksmith_disassemble_vbox.get_index())

		var dis_card: Node = get_node_or_null("%BlacksmithDisassembleCard")
		var root_vbox: Node = get_node_or_null("%BlacksmithRootVBox")
		if root_vbox is VBoxContainer and dis_card != null:
			var up_card := PanelContainer.new()
			up_card.name = "BlacksmithUpgradeCard"
			up_card.add_theme_stylebox_override("panel", AssetManager.make_panel_style(Color(0.11, 0.14, 0.19, 0.96), Color(0.55, 0.72, 0.95, 0.45), 6, 1, 12))
			var up_margin := MarginContainer.new()
			up_margin.add_theme_constant_override("margin_left", 12)
			up_margin.add_theme_constant_override("margin_top", 10)
			up_margin.add_theme_constant_override("margin_right", 12)
			up_margin.add_theme_constant_override("margin_bottom", 10)
			up_card.add_child(up_margin)

			var up_outer := VBoxContainer.new()
			up_outer.add_theme_constant_override("separation", 8)
			up_margin.add_child(up_outer)

			var up_title := Label.new()
			up_title.text = "보유 장비 제련 (+1 ~ +5 강화 · 단계당 스탯 +15%)"
			up_title.add_theme_font_size_override("font_size", 15)
			up_title.modulate = Color(0.75, 0.92, 1.0)
			up_outer.add_child(up_title)

			_blacksmith_upgrade_vbox = VBoxContainer.new()
			_blacksmith_upgrade_vbox.add_theme_constant_override("separation", 6)
			up_outer.add_child(_blacksmith_upgrade_vbox)

			root_vbox.add_child(up_card)
			root_vbox.move_child(up_card, dis_card.get_index())


func _build_blacksmith_slot_filter_ui() -> void:
	if blacksmith_list_vbox == null:
		return
	var scroll_node: Node = get_node_or_null("%BlacksmithScroll")
	var bs_tab: Node = scroll_node.get_parent() if scroll_node != null else null
	if not (bs_tab is VBoxContainer) or scroll_node == null or bs_tab.has_node("BlacksmithFilterVBox"):
		return

	var filter_vbox := VBoxContainer.new()
	filter_vbox.name = "BlacksmithFilterVBox"
	filter_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	filter_vbox.add_theme_constant_override("separation", 6)

	var filter_hbox := HBoxContainer.new()
	filter_hbox.name = "BlacksmithSlotFilterHBox"
	filter_hbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	filter_hbox.add_theme_constant_override("separation", 8)
	filter_vbox.add_child(filter_hbox)

	var lbl := Label.new()
	lbl.text = "슬롯:"
	lbl.add_theme_font_size_override("font_size", 13)
	lbl.modulate = Color(0.85, 0.90, 1.0)
	filter_hbox.add_child(lbl)

	var options: Array[Array] = [
		["ALL", "전체"],
		["WEAPON", "무기"],
		["ARMOR", "방어구"],
		["ACCESSORY", "장신구"],
	]
	_blacksmith_filter_buttons.clear()
	for opt in options:
		var slot_key: String = str(opt[0])
		var slot_label: String = str(opt[1])
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(78, 30)
		btn.toggle_mode = true
		btn.add_theme_font_size_override("font_size", 12)
		btn.text = slot_label
		btn.pressed.connect(_on_blacksmith_slot_filter_pressed.bind(slot_key))
		filter_hbox.add_child(btn)
		_blacksmith_filter_buttons[slot_key] = btn

	var row2 := HBoxContainer.new()
	row2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row2.add_theme_constant_override("separation", 8)
	filter_vbox.add_child(row2)

	var r_lbl := Label.new()
	r_lbl.text = "등급:"
	r_lbl.add_theme_font_size_override("font_size", 13)
	r_lbl.modulate = Color(0.85, 0.90, 1.0)
	row2.add_child(r_lbl)

	_blacksmith_rarity_option = OptionButton.new()
	_blacksmith_rarity_option.custom_minimum_size = Vector2(130, 30)
	_blacksmith_rarity_option.add_theme_font_size_override("font_size", 12)
	for ro in [["ALL", "전체 등급"], ["SSR", "SSR"], ["SR", "SR"], ["R", "R"], ["N", "N"]]:
		_blacksmith_rarity_option.add_item(str(ro[1]))
		_blacksmith_rarity_option.set_item_metadata(_blacksmith_rarity_option.item_count - 1, str(ro[0]))
	_blacksmith_rarity_option.item_selected.connect(func(idx: int) -> void:
		_blacksmith_rarity_filter = str(_blacksmith_rarity_option.get_item_metadata(idx))
		_refresh_blacksmith_ui()
	)
	row2.add_child(_blacksmith_rarity_option)

	var s_lbl := Label.new()
	s_lbl.text = "정렬:"
	s_lbl.add_theme_font_size_override("font_size", 13)
	s_lbl.modulate = Color(0.85, 0.90, 1.0)
	row2.add_child(s_lbl)

	_blacksmith_sort_option = OptionButton.new()
	_blacksmith_sort_option.custom_minimum_size = Vector2(170, 30)
	_blacksmith_sort_option.add_theme_font_size_override("font_size", 12)
	for so in [
		["DEFAULT", "기본순"],
		["RARITY_DESC", "등급 높은순"],
		["POWER_DESC", "전투력(스탯) 높은순"],
		["UPGRADE_DESC", "제련 단계 높은순"],
	]:
		_blacksmith_sort_option.add_item(str(so[1]))
		_blacksmith_sort_option.set_item_metadata(_blacksmith_sort_option.item_count - 1, str(so[0]))
	_blacksmith_sort_option.item_selected.connect(func(idx: int) -> void:
		_blacksmith_sort_mode = str(_blacksmith_sort_option.get_item_metadata(idx))
		_refresh_blacksmith_ui()
	)
	row2.add_child(_blacksmith_sort_option)

	bs_tab.add_child(filter_vbox)
	bs_tab.move_child(filter_vbox, scroll_node.get_index())
	_sync_blacksmith_slot_filter_buttons()


func _sync_blacksmith_slot_filter_buttons() -> void:
	for k in _blacksmith_filter_buttons:
		var btn: Button = _blacksmith_filter_buttons[k] as Button
		if btn == null:
			continue
		var active: bool = (str(k) == _blacksmith_slot_filter)
		btn.button_pressed = active
		AssetManager.style_cta_button(btn, "gold" if active else "slate", 6)


func _on_blacksmith_slot_filter_pressed(slot_key: String) -> void:
	_blacksmith_slot_filter = slot_key
	_sync_blacksmith_slot_filter_buttons()
	_refresh_blacksmith_ui()


func _matches_blacksmith_slot_filter(eq: Dictionary) -> bool:
	if _blacksmith_slot_filter != "ALL" and not _blacksmith_slot_filter.is_empty():
		var slot_str: String = str(eq.get("slot_type", "WEAPON")).strip_edges().to_upper()
		if slot_str != _blacksmith_slot_filter:
			return false
	if _blacksmith_rarity_filter != "ALL" and not _blacksmith_rarity_filter.is_empty():
		var r_str: String = DataManager.normalize_rarity(eq.get("rarity", "N"))
		if r_str != _blacksmith_rarity_filter:
			return false
	return true


func _sort_equipment_templates(list: Array[Dictionary]) -> void:
	match _blacksmith_sort_mode:
		"RARITY_DESC":
			list.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
				var ra: int = _rarity_sort_rank(str(a.get("rarity", "N")))
				var rb: int = _rarity_sort_rank(str(b.get("rarity", "N")))
				if ra != rb:
					return ra > rb
				return GlobalData.compute_equipment_power_score(a, 0) > GlobalData.compute_equipment_power_score(b, 0)
			)
		"POWER_DESC", "UPGRADE_DESC":
			list.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
				return GlobalData.compute_equipment_power_score(a, 0) > GlobalData.compute_equipment_power_score(b, 0)
			)


func _sort_equipment_instances(list: Array[Dictionary]) -> void:
	match _blacksmith_sort_mode:
		"RARITY_DESC":
			list.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
				var ea: Dictionary = DataManager.get_equipment(str(a.get("equip_id", "")))
				var eb: Dictionary = DataManager.get_equipment(str(b.get("equip_id", "")))
				var ra: int = _rarity_sort_rank(str(ea.get("rarity", "N")))
				var rb: int = _rarity_sort_rank(str(eb.get("rarity", "N")))
				if ra != rb:
					return ra > rb
				return int(a.get("upgrade_level", 0)) > int(b.get("upgrade_level", 0))
			)
		"POWER_DESC":
			list.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
				var ea: Dictionary = DataManager.get_equipment(str(a.get("equip_id", "")))
				var eb: Dictionary = DataManager.get_equipment(str(b.get("equip_id", "")))
				return GlobalData.compute_equipment_power_score(ea, int(a.get("upgrade_level", 0))) > GlobalData.compute_equipment_power_score(eb, int(b.get("upgrade_level", 0)))
			)
		"UPGRADE_DESC":
			list.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
				var ua: int = int(a.get("upgrade_level", 0))
				var ub: int = int(b.get("upgrade_level", 0))
				if ua != ub:
					return ua > ub
				var ea: Dictionary = DataManager.get_equipment(str(a.get("equip_id", "")))
				var eb: Dictionary = DataManager.get_equipment(str(b.get("equip_id", "")))
				return _rarity_sort_rank(str(ea.get("rarity", "N"))) > _rarity_sort_rank(str(eb.get("rarity", "N")))
			)


func _make_blacksmith_row_panel(accent_col: Color, is_selected: bool) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	panel.tooltip_text = "우클릭 · 더블클릭 · 길게 누르기(0.45초) 또는 [ⓘ] 클릭으로 상세 정보 확인"
	var border_col: Color = Color(1.0, 0.90, 0.42, 1.0) if is_selected else Color(accent_col.r, accent_col.g, accent_col.b, 0.58)
	var bg_col: Color = Color(0.14, 0.17, 0.25, 0.96) if is_selected else Color(0.09, 0.11, 0.17, 0.94)
	panel.add_theme_stylebox_override(
		"panel",
		AssetManager.make_panel_style(bg_col, border_col, 6, 2 if is_selected else 1, 0)
	)
	var margin := MarginContainer.new()
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_theme_constant_override("margin_left", 10)
	margin.add_theme_constant_override("margin_top", 7)
	margin.add_theme_constant_override("margin_right", 10)
	margin.add_theme_constant_override("margin_bottom", 7)
	panel.add_child(margin)
	return panel


func _on_blacksmith_row_selected(row_key: String) -> void:
	_selected_blacksmith_key = row_key
	_refresh_blacksmith_ui()
	_refresh_towers_ui()


# ==========================================
# 대장간 · 장비 제작 (탭 5 연동) & 연구소 (탭 6 연동)
# ==========================================
func _refresh_blacksmith_ui() -> void:
	GlobalData.clear_children(blacksmith_list_vbox)

	_sync_blacksmith_slot_filter_buttons()

	if blacksmith_summary_label != null:
		var bs_unlocked: int = 0
		var bs_locked: int = 0
		for eq_s in DataManager.equipments:
			var eid_s: String = str(eq_s.get("id", ""))
			if not GlobalData.is_equipment_blacksmith_craftable(eid_s):
				continue
			if GlobalData.is_equipment_research_unlocked(eid_s):
				bs_unlocked += 1
			else:
				bs_locked += 1
		blacksmith_summary_label.text = "제작 가능 %d종  |  미해금 %d종  |  보유 장비 %d개  |  자재 %d · 골드 %dG" % [
			bs_unlocked,
			bs_locked,
			GlobalData.equipment_inventory.size(),
			GlobalData.get_resource("materials"),
			GlobalData.get_resource("gold"),
		]
		blacksmith_summary_label.tooltip_text = "장비 행 우클릭 · 더블클릭 · 길게 누르기 또는 [ⓘ] 버튼으로 강화 비교 및 상세 옵션 확인"

	if DataManager.equipments.is_empty():
		var empty_lbl := Label.new()
		empty_lbl.text = "장비 데이터(data/equipments.json)가 없습니다."
		blacksmith_list_vbox.add_child(empty_lbl)
		_refresh_blacksmith_upgrade_ui()
		_refresh_blacksmith_disassemble_ui()
		return

	var hidden_uncraftable_count: int = 0
	var craft_candidates: Array[Dictionary] = []
	for eq_raw in DataManager.equipments:
		var eq_id_raw: String = str(eq_raw.get("id", ""))
		if not GlobalData.is_equipment_blacksmith_craftable(eq_id_raw):
			hidden_uncraftable_count += 1
			continue
		if not _matches_blacksmith_slot_filter(eq_raw):
			continue
		craft_candidates.append(eq_raw)
	_sort_equipment_templates(craft_candidates)

	var shown_craft_count: int = 0
	for eq in craft_candidates:
		var eq_id: String = str(eq.get("id", ""))
		shown_craft_count += 1

		var rarity: String = DataManager.normalize_rarity(eq.get("rarity", "N"))
		var r_col: Color = DataManager.get_rarity_color(rarity)
		var is_named_eq: bool = bool(eq.get("is_named", false))
		var research_unlocked: bool = GlobalData.is_equipment_research_unlocked(eq_id)
		var req_res_id: String = DataManager.get_required_research_for_equip(eq_id)
		var req_res: Dictionary = DataManager.get_research(req_res_id) if not req_res_id.is_empty() else {}
		var req_res_name: String = str(req_res.get("name", req_res_id))
		var cost: Dictionary = (BLACKSMITH_COST_BY_RARITY.get(rarity, BLACKSMITH_COST_BY_RARITY["N"]) as Dictionary)
		var can_obtain: bool = GlobalData.can_obtain_equipment(eq_id)
		var can_craft: bool = research_unlocked and can_obtain and GlobalData.can_afford(cost)
		var slot_lbl: String = DataManager.get_slot_label(str(eq.get("slot_type", "WEAPON")))
		var owned_cnt: int = 0
		for item in GlobalData.equipment_inventory:
			if str(item.get("equip_id", "")) == eq_id:
				owned_cnt += 1

		var row_key: String = "craft:" + eq_id
		var row_panel: PanelContainer = _make_blacksmith_row_panel(r_col if research_unlocked else Color(0.32, 0.36, 0.44, 0.7), _selected_blacksmith_key == row_key)
		var row := HBoxContainer.new()
		row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_theme_constant_override("separation", 8)
		(row_panel.get_child(0) as MarginContainer).add_child(row)

		var info_vb := VBoxContainer.new()
		info_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info_vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		info_vb.add_theme_constant_override("separation", 2)
		row.add_child(info_vb)

		var named_badge: String = "★" if is_named_eq else ""
		var lock_tag: String = " [🔒%s]" % req_res_name if not research_unlocked else ""
		var title_lbl := Label.new()
		title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		title_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		title_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		title_lbl.add_theme_font_size_override("font_size", 13)
		title_lbl.text = "%s[%s/%s] %s (보유 %d)%s" % [named_badge, rarity, slot_lbl, str(eq.get("name", "")), owned_cnt, lock_tag]
		title_lbl.modulate = Color(0.65, 0.70, 0.78) if not research_unlocked else (Color(1.0, 0.90, 0.55) if is_named_eq else r_col.lightened(0.22))
		info_vb.add_child(title_lbl)

		var stat_cost_lbl := Label.new()
		stat_cost_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		stat_cost_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		stat_cost_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		stat_cost_lbl.add_theme_font_size_override("font_size", 12)
		stat_cost_lbl.modulate = Color(0.78, 0.84, 0.94)
		stat_cost_lbl.text = "%s  |  재료: %s" % [
			GlobalData.format_equipment_compact_stats(eq, 0, 3),
			_format_cost_inline(cost),
		]
		info_vb.add_child(stat_cost_lbl)

		var inspect_cb: Callable = func() -> void:
			GlobalData.show_equipment_detail_popup(eq, -1, 0, cost)
		GlobalData.bind_inspect_interaction(row_panel, inspect_cb, _on_blacksmith_row_selected.bind(row_key))

		row.add_child(GlobalData.create_inspect_icon_button(inspect_cb))

		var craft_btn := Button.new()
		craft_btn.custom_minimum_size = Vector2(132, 36)
		craft_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		craft_btn.add_theme_font_size_override("font_size", 12)
		if not research_unlocked:
			craft_btn.text = "미해금"
			craft_btn.tooltip_text = "연구소 [%s] 완료 필요" % req_res_name
			craft_btn.disabled = true
			AssetManager.style_cta_button(craft_btn, "slate", 6)
		elif not can_obtain:
			craft_btn.text = "보유 중"
			craft_btn.tooltip_text = "유일 장비는 1개만 보유할 수 있습니다."
			craft_btn.disabled = true
			AssetManager.style_cta_button(craft_btn, "slate", 6)
		else:
			craft_btn.text = "제작"
			craft_btn.tooltip_text = "필요 재료: %s (0 AP)" % _format_cost_inline(cost)
			craft_btn.disabled = not can_craft
			AssetManager.style_cta_button(craft_btn, "emerald" if can_craft else "slate", 6)
		craft_btn.pressed.connect(_on_craft_equipment_pressed.bind(eq_id))
		row.add_child(craft_btn)

		blacksmith_list_vbox.add_child(row_panel)

	if shown_craft_count == 0:
		var no_match_lbl := Label.new()
		no_match_lbl.add_theme_font_size_override("font_size", 13)
		no_match_lbl.modulate = Color(0.75, 0.78, 0.85)
		no_match_lbl.text = "선택한 슬롯에 해당하는 제작 가능 장비가 없습니다."
		blacksmith_list_vbox.add_child(no_match_lbl)

	if hidden_uncraftable_count > 0:
		var note_lbl := Label.new()
		note_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		note_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		note_lbl.add_theme_font_size_override("font_size", 11)
		note_lbl.modulate = Color(0.68, 0.74, 0.84)
		note_lbl.text = "※ 네임드 전용 등 제작 불가 장비 %d종은 던전·이벤트 보상으로 획득" % hidden_uncraftable_count
		blacksmith_list_vbox.add_child(note_lbl)

	_refresh_blacksmith_upgrade_ui()
	_refresh_blacksmith_disassemble_ui()


func _refresh_blacksmith_upgrade_ui() -> void:
	if _blacksmith_upgrade_vbox == null:
		return
	GlobalData.clear_children(_blacksmith_upgrade_vbox)

	if GlobalData.equipment_inventory.is_empty():
		var empty_lbl := Label.new()
		empty_lbl.add_theme_font_size_override("font_size", 13)
		empty_lbl.modulate = Color(0.75, 0.78, 0.85)
		empty_lbl.text = "제련 가능한 보유 장비가 없습니다."
		_blacksmith_upgrade_vbox.add_child(empty_lbl)
		return

	var upgrade_candidates: Array[Dictionary] = []
	for inst_raw in GlobalData.equipment_inventory:
		var eq_raw: Dictionary = DataManager.get_equipment(str(inst_raw.get("equip_id", "")))
		if eq_raw.is_empty() or not _matches_blacksmith_slot_filter(eq_raw):
			continue
		upgrade_candidates.append(inst_raw)
	_sort_equipment_instances(upgrade_candidates)

	var shown_upgrade_count: int = 0
	for inst in upgrade_candidates:
		var inst_id: int = int(inst.get("inst_id", -1))
		var eq: Dictionary = DataManager.get_equipment(str(inst.get("equip_id", "")))
		shown_upgrade_count += 1

		var up_lv: int = GlobalData.get_equipment_upgrade_level(inst_id)
		var rarity: String = DataManager.normalize_rarity(eq.get("rarity", "N"))
		var r_col: Color = DataManager.get_rarity_color(rarity)
		var slot_lbl: String = DataManager.get_slot_label(str(eq.get("slot_type", "WEAPON")))
		var owner_uid: int = GlobalData.get_equipment_owner_uid(inst_id)
		var owner_tag: String = ""
		var owner_hero: Dictionary = {}
		if owner_uid != -1:
			owner_hero = GlobalData.get_hero_by_uid(owner_uid)
			if not owner_hero.is_empty():
				owner_tag = " [%s]" % str(owner_hero.get("name", ""))
		var up_badge: String = " (+%d)" % up_lv if up_lv > 0 else " (+0)"
		var check: Dictionary = GlobalData.can_upgrade_equipment(inst_id)
		var is_max: bool = up_lv >= GlobalData.MAX_EQUIP_UPGRADE_LEVEL
		var cost: Dictionary = check.get("cost", GlobalData.get_equipment_upgrade_cost(inst_id))

		var row_key: String = "up:%d" % inst_id
		var row_panel: PanelContainer = _make_blacksmith_row_panel(Color(1.0, 0.88, 0.40) if is_max else r_col, _selected_blacksmith_key == row_key)
		var row := HBoxContainer.new()
		row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_theme_constant_override("separation", 8)
		(row_panel.get_child(0) as MarginContainer).add_child(row)

		var info_vb := VBoxContainer.new()
		info_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info_vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		info_vb.add_theme_constant_override("separation", 2)
		row.add_child(info_vb)

		var title_lbl := Label.new()
		title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		title_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		title_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		title_lbl.add_theme_font_size_override("font_size", 13)
		title_lbl.text = "[%s/%s] %s%s%s" % [rarity, slot_lbl, str(eq.get("name", "장비")), up_badge, owner_tag]
		title_lbl.modulate = Color(1.0, 0.90, 0.45) if is_max else r_col.lightened(0.22)
		info_vb.add_child(title_lbl)

		var sub_lbl := Label.new()
		sub_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		sub_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		sub_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		sub_lbl.add_theme_font_size_override("font_size", 12)
		sub_lbl.modulate = Color(0.78, 0.84, 0.94)
		var cost_tail: String = "최대 제련 완료" if is_max else "재료: 골드 %d · 자재 %d" % [int(cost.get("gold", 0)), int(cost.get("materials", 0))]
		sub_lbl.text = "%s  |  %s" % [GlobalData.format_equipment_compact_stats(eq, up_lv, 3), cost_tail]
		info_vb.add_child(sub_lbl)

		var inspect_up_cb: Callable = func() -> void:
			GlobalData.show_equipment_detail_popup(eq, inst_id, up_lv, {}, owner_hero)
		GlobalData.bind_inspect_interaction(row_panel, inspect_up_cb, _on_blacksmith_row_selected.bind(row_key))

		row.add_child(GlobalData.create_inspect_icon_button(inspect_up_cb))

		var up_btn := Button.new()
		up_btn.custom_minimum_size = Vector2(132, 36)
		up_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		up_btn.add_theme_font_size_override("font_size", 12)
		if is_max:
			up_btn.text = "최대 (+%d)" % GlobalData.MAX_EQUIP_UPGRADE_LEVEL
			up_btn.disabled = true
			AssetManager.style_cta_button(up_btn, "slate", 6)
		else:
			var can_up: bool = bool(check.get("ok", false))
			up_btn.text = "제련 +%d→+%d" % [up_lv, up_lv + 1]
			up_btn.disabled = not can_up
			up_btn.tooltip_text = "단계당 스탯 +15%% (골드 %d · 자재 %d)" % [int(cost.get("gold", 0)), int(cost.get("materials", 0))] if can_up else str(check.get("reason", ""))
			AssetManager.style_cta_button(up_btn, "gold" if can_up else "slate", 6)
			up_btn.pressed.connect(_on_upgrade_equipment_pressed.bind(inst_id))
		row.add_child(up_btn)

		_blacksmith_upgrade_vbox.add_child(row_panel)

	if shown_upgrade_count == 0:
		var empty_filtered := Label.new()
		empty_filtered.add_theme_font_size_override("font_size", 13)
		empty_filtered.modulate = Color(0.75, 0.78, 0.85)
		empty_filtered.text = "선택한 슬롯에 해당하는 보유 장비가 없습니다."
		_blacksmith_upgrade_vbox.add_child(empty_filtered)


func _on_upgrade_equipment_pressed(inst_id: int) -> void:
	var res: Dictionary = GlobalData.upgrade_equipment(inst_id)
	if not bool(res.get("ok", false)):
		_set_blacksmith_status(str(res.get("reason", "장비 제련 실패")), false)
		return
	_set_blacksmith_status("[%s] 제련 성공! (+%d → +%d 강화, 장비 능력치 +%d%%)" % [
		str(res.get("name", "장비")),
		int(res.get("upgrade_level", 1)) - 1,
		int(res.get("upgrade_level", 1)),
		int(res.get("upgrade_level", 1)) * 15,
	], true)


func _on_batch_disassemble_low_pressed() -> void:
	var preview: Dictionary = GlobalData.get_bulk_dismantle_preview(["N", "R"])
	var cnt: int = int(preview.get("count", 0))
	if cnt <= 0:
		_set_blacksmith_status("분해 가능한 미장착 N/R 등급 일반 장비가 없습니다. (장착·잠금·SR/SSR 자동 제외)", false)
		return
	if _batch_disassemble_confirm_dialog == null:
		_batch_disassemble_confirm_dialog = ConfirmationDialog.new()
		_batch_disassemble_confirm_dialog.title = "미장착 N/R 장비 일괄 분해 확인"
		_batch_disassemble_confirm_dialog.ok_button_text = "일괄 분해 실행"
		_batch_disassemble_confirm_dialog.cancel_button_text = "취소"
		_batch_disassemble_confirm_dialog.confirmed.connect(_on_confirm_batch_disassemble_low)
		add_child(_batch_disassemble_confirm_dialog)
	_batch_disassemble_confirm_dialog.dialog_text = (
		"미장착 상태인 N/R 등급 일반 장비 총 %d개(N %d개 · R %d개)를 일괄 분해하시겠습니까?\n\n"
		+ "• 예상 환원량: 골드 +%dG  |  자재 +%d\n"
		+ "• 자동 보호 제외: 장착 중 %d개 · SR/SSR %d개 · 잠금 %d개 · 네임드/전용 %d개"
	) % [
		cnt,
		int(preview.get("n_count", 0)),
		int(preview.get("r_count", 0)),
		int(preview.get("gold", 0)),
		int(preview.get("materials", 0)),
		int(preview.get("excluded_equipped", 0)),
		int(preview.get("excluded_high", 0)),
		int(preview.get("excluded_locked", 0)),
		int(preview.get("excluded_special", 0)),
	]
	_batch_disassemble_confirm_dialog.popup_centered()


func _on_confirm_batch_disassemble_low() -> void:
	var res: Dictionary = GlobalData.disassemble_all_unequipped_low_rarity(["N", "R"])
	var cnt: int = int(res.get("count", 0))
	if cnt <= 0:
		_set_blacksmith_status("분해 가능한 미장착 N/R 등급 일반 장비가 없습니다.", false)
		return
	_set_blacksmith_status("미장착 N/R 장비 %d개 일괄 분해 완료! (골드 +%dG, 자재 +%d 환원)" % [
		cnt,
		int(res.get("gold", 0)),
		int(res.get("materials", 0)),
	], true)


func _on_toggle_equipment_lock_pressed(inst_id: int) -> void:
	var now_locked: bool = GlobalData.toggle_equipment_lock(inst_id)
	var tpl: Dictionary = GlobalData.get_equipment_template_for_instance(inst_id)
	_set_blacksmith_status("[%s] %s" % [
		str(tpl.get("name", "장비")),
		"잠금 보호 설정됨 (분해 제외)" if now_locked else "잠금 해제됨",
	], true)


func _refresh_blacksmith_disassemble_ui() -> void:
	GlobalData.clear_children(blacksmith_disassemble_vbox)

	var unequipped_items: Array[Dictionary] = []
	var equipped_count: int = 0
	for inst in GlobalData.equipment_inventory:
		var inst_id: int = int(inst.get("inst_id", -1))
		if GlobalData.get_equipment_owner_uid(inst_id) != -1:
			equipped_count += 1
		else:
			unequipped_items.append(inst)

	var preview: Dictionary = GlobalData.get_bulk_dismantle_preview(["N", "R"])
	var batch_low_count: int = int(preview.get("count", 0))
	if _batch_disassemble_button != null:
		_batch_disassemble_button.text = "미장착 N/R 일괄 분해 (%d개 · +%dG / 자재+%d)" % [
			batch_low_count,
			int(preview.get("gold", 0)),
			int(preview.get("materials", 0)),
		]
		_batch_disassemble_button.disabled = (batch_low_count <= 0)
		_batch_disassemble_button.tooltip_text = "미장착 상태인 일반 N/R 장비를 일괄 분해합니다. (장착 중·SR/SSR·잠금·네임드 장비 자동 제외)"

	if unequipped_items.is_empty():
		var empty_lbl := Label.new()
		empty_lbl.add_theme_font_size_override("font_size", 13)
		empty_lbl.modulate = Color(0.75, 0.78, 0.85)
		empty_lbl.text = "분해 가능한 미장착 장비가 없습니다. (장착 중인 장비 %d개 보호됨)" % equipped_count
		blacksmith_disassemble_vbox.add_child(empty_lbl)
		return

	_sort_equipment_instances(unequipped_items)
	var shown_disassemble_count: int = 0
	for inst in unequipped_items:
		var inst_id: int = int(inst.get("inst_id", -1))
		var eq: Dictionary = DataManager.get_equipment(str(inst.get("equip_id", "")))
		if eq.is_empty() or not _matches_blacksmith_slot_filter(eq):
			continue
		shown_disassemble_count += 1

		var up_lv: int = GlobalData.get_equipment_upgrade_level(inst_id)
		var up_tag: String = " (+%d)" % up_lv if up_lv > 0 else ""
		var rarity: String = DataManager.normalize_rarity(eq.get("rarity", "N"))
		var r_col: Color = DataManager.get_rarity_color(rarity)
		var slot_lbl: String = DataManager.get_slot_label(str(eq.get("slot_type", "WEAPON")))
		var check: Dictionary = GlobalData.can_disassemble_equipment(inst_id)
		var can_dis: bool = bool(check.get("ok", false))
		var reward: Dictionary = GlobalData.get_equipment_disassemble_reward(eq)
		var is_locked_special: bool = not can_dis

		var row_key: String = "dis:%d" % inst_id
		var row_panel: PanelContainer = _make_blacksmith_row_panel(Color(1.0, 0.88, 0.50) if is_locked_special else r_col, _selected_blacksmith_key == row_key)
		var row := HBoxContainer.new()
		row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_theme_constant_override("separation", 8)
		(row_panel.get_child(0) as MarginContainer).add_child(row)

		var info_vb := VBoxContainer.new()
		info_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info_vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		info_vb.add_theme_constant_override("separation", 2)
		row.add_child(info_vb)

		var lock_note: String = " [🔒보호]" if is_locked_special else ""
		var title_lbl := Label.new()
		title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		title_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		title_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		title_lbl.add_theme_font_size_override("font_size", 13)
		title_lbl.text = "[%s/%s] %s%s%s" % [rarity, slot_lbl, str(eq.get("name", "장비")), up_tag, lock_note]
		title_lbl.modulate = Color(1.0, 0.88, 0.55) if is_locked_special else r_col.lightened(0.22)
		info_vb.add_child(title_lbl)

		var sub_lbl := Label.new()
		sub_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		sub_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		sub_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		sub_lbl.add_theme_font_size_override("font_size", 12)
		sub_lbl.modulate = Color(0.78, 0.84, 0.94)
		sub_lbl.text = "%s  |  환급: 자재 +%d · 골드 +%dG" % [
			GlobalData.format_equipment_compact_stats(eq, up_lv, 3),
			int(reward["materials"]),
			int(reward["gold"]),
		]
		info_vb.add_child(sub_lbl)

		var inspect_dis_cb: Callable = func() -> void:
			GlobalData.show_equipment_detail_popup(eq, inst_id, up_lv)
		GlobalData.bind_inspect_interaction(row_panel, inspect_dis_cb, _on_blacksmith_row_selected.bind(row_key))

		row.add_child(GlobalData.create_inspect_icon_button(inspect_dis_cb))

		var is_special_item: bool = bool(eq.get("is_named", false)) or bool(eq.get("is_unique", false)) or not str(eq.get("exclusive_hero_id", "")).strip_edges().is_empty()
		var is_user_locked: bool = GlobalData.is_equipment_locked(inst_id)
		if not is_special_item:
			var lock_btn := Button.new()
			lock_btn.custom_minimum_size = Vector2(44, 36)
			lock_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			lock_btn.add_theme_font_size_override("font_size", 13)
			lock_btn.text = "🔒" if is_user_locked else "🔓"
			lock_btn.tooltip_text = "잠금 해제 (분해 허용)" if is_user_locked else "잠금 설정 (일괄 분해 제외)"
			AssetManager.style_cta_button(lock_btn, "gold" if is_user_locked else "slate", 6)
			lock_btn.pressed.connect(_on_toggle_equipment_lock_pressed.bind(inst_id))
			row.add_child(lock_btn)

		var dis_btn := Button.new()
		dis_btn.custom_minimum_size = Vector2(110, 36)
		dis_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		dis_btn.add_theme_font_size_override("font_size", 12)
		if is_locked_special:
			dis_btn.text = "잠금됨" if is_user_locked else "보호됨"
			dis_btn.disabled = true
			dis_btn.tooltip_text = str(check.get("reason", "분해 불가"))
			AssetManager.style_cta_button(dis_btn, "slate", 6)
		else:
			dis_btn.text = "장비 분해"
			dis_btn.tooltip_text = "환급: 자재 +%d, 골드 +%dG" % [int(reward["materials"]), int(reward["gold"])]
			AssetManager.style_cta_button(dis_btn, "crimson", 6)
			dis_btn.pressed.connect(_on_disassemble_equipment_pressed.bind(inst_id))
		row.add_child(dis_btn)

		blacksmith_disassemble_vbox.add_child(row_panel)

	if shown_disassemble_count == 0:
		var empty_filtered := Label.new()
		empty_filtered.add_theme_font_size_override("font_size", 13)
		empty_filtered.modulate = Color(0.75, 0.78, 0.85)
		empty_filtered.text = "선택한 슬롯에 해당하는 미장착 장비가 없습니다."
		blacksmith_disassemble_vbox.add_child(empty_filtered)

	if equipped_count > 0:
		var eq_note := Label.new()
		eq_note.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		eq_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		eq_note.add_theme_font_size_override("font_size", 11)
		eq_note.modulate = Color(0.68, 0.74, 0.84)
		eq_note.text = "※ 장착 중인 장비 %d개는 보호를 위해 제외됨" % equipped_count
		blacksmith_disassemble_vbox.add_child(eq_note)


func _on_disassemble_equipment_pressed(inst_id: int) -> void:
	var res: Dictionary = GlobalData.disassemble_equipment(inst_id)
	if not bool(res.get("ok", false)):
		_set_blacksmith_status(str(res.get("reason", "장비 분해 실패")), false)
		return
	_set_blacksmith_status("[%s] %s 분해 완료! (자재 +%d, 골드 +%d 획득)" % [
		str(res.get("rarity", "N")),
		str(res.get("name", "장비")),
		int(res.get("materials", 0)),
		int(res.get("gold", 0)),
	], true)


func _on_craft_equipment_pressed(equip_id: String) -> void:
	var eq: Dictionary = DataManager.get_equipment(equip_id)
	if eq.is_empty():
		return
	if not GlobalData.is_equipment_blacksmith_craftable(equip_id):
		_set_blacksmith_status("[%s]은(는) 대장간에서 제작할 수 없는 특수/전용 장비입니다." % str(eq.get("name", "")), false)
		return
	if not GlobalData.is_equipment_research_unlocked(equip_id):
		var req_res: Dictionary = DataManager.get_research(DataManager.get_required_research_for_equip(equip_id))
		_set_blacksmith_status("연구소에서 [%s] 연구를 먼저 완료해야 제작할 수 있습니다." % str(req_res.get("name", "")), false)
		return
	if not GlobalData.can_obtain_equipment(equip_id):
		_set_blacksmith_status("유일 장비 [%s]은(는) 1개만 보유할 수 있습니다." % str(eq.get("name", "")), false)
		return
	var rarity: String = DataManager.normalize_rarity(eq.get("rarity", "N"))
	var cost: Dictionary = (BLACKSMITH_COST_BY_RARITY.get(rarity, BLACKSMITH_COST_BY_RARITY["N"]) as Dictionary)
	if not GlobalData.spend_resources(cost):
		_set_blacksmith_status("자원이 부족해 장비를 제작할 수 없습니다.", false)
		return
	GlobalData.add_equipment_to_inventory(equip_id)
	_set_blacksmith_status("[%s] %s 제작 완료! (여관 탭에서 장착 가능)" % [rarity, str(eq.get("name", ""))], true)


func _classify_research_branch(res_id: String, by_id: Dictionary) -> String:
	# 루트 선행 연구 기준으로 계통을 일관되게 묶음 (순환 방지 포함)
	var cur_id: String = res_id
	var visited: Dictionary = {}
	while not cur_id.is_empty() and by_id.has(cur_id) and not visited.has(cur_id):
		visited[cur_id] = true
		var cur_res: Dictionary = by_id[cur_id]
		var explicit_branch: String = str(cur_res.get("branch", "")).strip_edges().to_upper()
		if RESEARCH_BRANCH_META.has(explicit_branch):
			return explicit_branch
		var pid: String = str(cur_res.get("prerequisite_id", "")).strip_edges()
		if pid.is_empty() or not by_id.has(pid):
			break
		cur_id = pid

	var root_res: Dictionary = by_id.get(cur_id, by_id.get(res_id, {}))
	if not (root_res.get("unlock_tower_ids", []) as Array).is_empty():
		return "WALL_DEFENSE"
	if not (root_res.get("unlock_equip_ids", []) as Array).is_empty():
		return "MILITARY_ARMS"
	var pb: Dictionary = root_res.get("passive_bonuses", {})
	if float(pb.get("deploy_cost_bonus", 0.0)) > 0.0:
		return "MILITARY_ARMS"
	if float(pb.get("tower_atk_bonus", 0.0)) > 0.0 or float(pb.get("tower_haste_bonus", 0.0)) > 0.0:
		return "WALL_DEFENSE"
	if float(pb.get("farm_yield_bonus", 0.0)) > 0.0 or float(pb.get("mill_yield_bonus", 0.0)) > 0.0 or float(pb.get("wall_auto_repair", 0.0)) > 0.0:
		return "TERRITORY_ECON"
	return "EXPEDITION_ARCANE"


func _compute_research_tier(res_id: String, by_id: Dictionary) -> int:
	var tier: int = 1
	var cur_id: String = res_id
	var visited: Dictionary = {}
	while not cur_id.is_empty() and by_id.has(cur_id) and not visited.has(cur_id):
		visited[cur_id] = true
		var pid: String = str((by_id[cur_id] as Dictionary).get("prerequisite_id", "")).strip_edges()
		if pid.is_empty() or not by_id.has(pid):
			break
		tier += 1
		cur_id = pid
	return tier


func _get_research_state(r_id: String, res: Dictionary) -> String:
	if GlobalData.is_research_completed(r_id):
		return "DONE"
	if GlobalData.is_research_in_progress() and GlobalData.active_research_id == r_id:
		return "ACTIVE"
	var prereq_id: String = str(res.get("prerequisite_id", "")).strip_edges()
	var prereq_done: bool = prereq_id.is_empty() or (GlobalData.get_research_level(prereq_id) >= 1)
	return "AVAILABLE" if prereq_done else "LOCKED"


func _layout_research_subtree(
	r_id: String,
	children_map: Dictionary,
	tier_map: Dictionary,
	row_y_out: Dictionary,
	cursor_ref: Array
) -> float:
	var kids: Array = children_map.get(r_id, [])
	if kids.is_empty():
		var my_row: float = float(cursor_ref[0])
		cursor_ref[0] = int(cursor_ref[0]) + 1
		row_y_out[r_id] = my_row
		return my_row
	var first_y: float = 0.0
	var last_y: float = 0.0
	for i in range(kids.size()):
		var cid: String = str(kids[i])
		var cy: float = _layout_research_subtree(cid, children_map, tier_map, row_y_out, cursor_ref)
		if i == 0:
			first_y = cy
		last_y = cy
	var center_y: float = (first_y + last_y) * 0.5
	row_y_out[r_id] = center_y
	return center_y


func _format_research_effects_lines(res: Dictionary) -> PackedStringArray:
	var lines: PackedStringArray = []
	for tid in res.get("unlock_tower_ids", []):
		var t_tpl: Dictionary = DataManager.get_tower(str(tid))
		if not t_tpl.is_empty():
			lines.append("• [커스텀 포탑 해금] %s (%s)" % [str(t_tpl.get("name", str(tid))), _format_tower_stat_summary(t_tpl)])
		else:
			lines.append("• [커스텀 포탑 해금] %s" % str(tid))
	for eid in res.get("unlock_equip_ids", []):
		var eq_tpl: Dictionary = DataManager.get_equipment(str(eid))
		if not eq_tpl.is_empty():
			var eq_r: String = DataManager.normalize_rarity(eq_tpl.get("rarity", "R"))
			lines.append("• [장비 설계 해금] [%s] %s (%s)" % [eq_r, str(eq_tpl.get("name", str(eid))), _format_equipment_bonuses(eq_tpl)])
		else:
			lines.append("• [장비 설계 해금] %s" % str(eid))
	var pb: Dictionary = res.get("passive_bonuses", {})
	if float(pb.get("farm_yield_bonus", 0.0)) > 0.0:
		lines.append("• [영구 패시브] 농장 식량 생산 효율 +%d%%" % roundi(float(pb["farm_yield_bonus"]) * 100.0))
	if float(pb.get("mill_yield_bonus", 0.0)) > 0.0:
		lines.append("• [영구 패시브] 채집공 벌목·채석 효율 +%d%%" % roundi(float(pb["mill_yield_bonus"]) * 100.0))
	if float(pb.get("tower_atk_bonus", 0.0)) > 0.0:
		lines.append("• [영구 패시브] 성벽 기본 포탑 공격력 +%d" % int(round(float(pb["tower_atk_bonus"]))))
	if float(pb.get("tower_haste_bonus", 0.0)) > 0.0:
		lines.append("• [영구 패시브] 디펜스 전 포탑 공격 속도 +%d%%" % roundi(float(pb["tower_haste_bonus"]) * 100.0))
	if float(pb.get("wall_auto_repair", 0.0)) > 0.0:
		lines.append("• [영구 패시브] 야간 정산 시 성벽 자동 수리 +%d" % int(round(float(pb["wall_auto_repair"]))))
	if float(pb.get("dungeon_vision_bonus", 0.0)) > 0.0:
		lines.append("• [영구 패시브] 던전 탐색 시야 반경 +%d칸" % int(round(float(pb["dungeon_vision_bonus"]))))
	if float(pb.get("fatigue_reduce_bonus", 0.0)) > 0.0:
		lines.append("• [영구 패시브] 원정 파티 피로도 누적 -%d%%" % roundi(float(pb["fatigue_reduce_bonus"]) * 100.0))
	if float(pb.get("max_mana_pct_bonus", 0.0)) > 0.0:
		lines.append("• [영구 패시브] 전 영웅 최대 마나(MP) +%d%%" % roundi(float(pb["max_mana_pct_bonus"]) * 100.0))
	if float(pb.get("mana_regen_bonus", 0.0)) > 0.0:
		lines.append("• [영구 패시브] 전 영웅 매 턴 마나 재생 +%d" % int(round(float(pb["mana_regen_bonus"]))))
	if float(pb.get("deploy_cost_bonus", 0.0)) > 0.0:
		lines.append("• [영구 패시브] 원정대 최대 지휘 코스트 +%d 확장" % int(round(float(pb["deploy_cost_bonus"]))))
	return lines


func _apply_research_node_style(btn: Button, state: String, is_selected: bool) -> void:
	var bg_col: Color
	var border_col: Color
	var font_col: Color
	match state:
		"DONE":
			bg_col = Color(0.08, 0.24, 0.23, 0.96)
			border_col = Color(0.32, 0.94, 0.80, 1.0)
			font_col = Color(0.76, 1.0, 0.92, 1.0)
		"ACTIVE":
			bg_col = Color(0.28, 0.20, 0.07, 0.97)
			border_col = Color(1.0, 0.86, 0.34, 1.0)
			font_col = Color(1.0, 0.94, 0.72, 1.0)
		"AVAILABLE":
			bg_col = Color(0.12, 0.24, 0.39, 0.96)
			border_col = Color(0.42, 0.86, 1.0, 0.98)
			font_col = Color(0.92, 0.96, 1.0, 1.0)
		_:
			bg_col = Color(0.08, 0.09, 0.13, 0.90)
			border_col = Color(0.26, 0.30, 0.38, 0.74)
			font_col = Color(0.58, 0.62, 0.70, 0.92)

	var bw: int = 3 if is_selected else 2
	var final_border: Color = Color(1.0, 0.92, 0.42, 1.0) if is_selected else border_col
	var norm_sb := AssetManager.make_panel_style(bg_col, final_border, 8, bw, 6)
	var hov_sb := AssetManager.make_panel_style(bg_col.lightened(0.09), Color(1.0, 0.92, 0.48, 1.0), 8, bw, 6)
	var prs_sb := AssetManager.make_panel_style(bg_col.darkened(0.08), Color(1.0, 0.92, 0.48, 1.0), 8, bw, 6)
	btn.add_theme_stylebox_override("normal", norm_sb)
	btn.add_theme_stylebox_override("hover", hov_sb)
	btn.add_theme_stylebox_override("pressed", prs_sb)
	btn.add_theme_stylebox_override("focus", hov_sb)
	btn.add_theme_color_override("font_color", font_col)
	btn.add_theme_color_override("font_hover_color", Color(1.0, 0.98, 0.88, 1.0))
	btn.add_theme_color_override("font_pressed_color", Color(1.0, 0.94, 0.62, 1.0))


func _refresh_research_ui() -> void:
	GlobalData.clear_children(research_branch_bg_layer)
	GlobalData.clear_children(research_edges_layer)
	GlobalData.clear_children(research_nodes_layer)
	_research_node_buttons.clear()

	var total_cnt: int = DataManager.researches.size()
	var done_cnt: int = 0
	var by_id: Dictionary = {}
	for res in DataManager.researches:
		var r_id: String = str(res.get("id", ""))
		if r_id.is_empty():
			continue
		by_id[r_id] = res
		if GlobalData.is_research_completed(r_id):
			done_cnt += 1

	var in_prog: bool = GlobalData.is_research_in_progress()
	var active_note: String = "없음"
	if in_prog:
		var a_tpl: Dictionary = DataManager.get_research(GlobalData.active_research_id)
		active_note = "[%s] (%d일 남음)" % [str(a_tpl.get("name", GlobalData.active_research_id)), GlobalData.active_research_days_left]
	research_summary_label.text = "완료 %d/%d  |  진행 중: %s  |  영지 AP %d/%d" % [
		done_cnt,
		total_cnt,
		active_note,
		GlobalData.town_ap,
		GlobalData.get_daily_max_town_ap(),
	]
	research_summary_label.tooltip_text = "좌측 가계도에서 연구 노드를 클릭하면 우측 패널에서 상세 효과와 선행 조건을 확인하고 연구를 실행할 수 있습니다."

	if DataManager.researches.is_empty():
		GlobalData.clear_children(research_detail_vbox)
		var empty_lbl := Label.new()
		empty_lbl.text = "등록된 연구 항목(data/research.json)이 없습니다."
		empty_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		research_detail_vbox.add_child(empty_lbl)
		research_execute_button.disabled = true
		research_execute_button.text = "연구 없음"
		return

	# 기본 선택 연구 자동 지정 (진행중 → 연구가능 첫 항목 → 첫 항목)
	if _selected_research_id.is_empty() or not by_id.has(_selected_research_id):
		if in_prog and by_id.has(GlobalData.active_research_id):
			_selected_research_id = GlobalData.active_research_id
		else:
			var picked_avail: String = ""
			for res in DataManager.researches:
				var rid_c: String = str(res.get("id", ""))
				if _get_research_state(rid_c, res) == "AVAILABLE":
					picked_avail = rid_c
					break
			_selected_research_id = picked_avail if not picked_avail.is_empty() else str(DataManager.researches[0].get("id", ""))

	# 1) 계통 분류, 티어 계산, 부모-자식 연결 맵 구성
	var branch_ids: Dictionary = {}
	for bkey in RESEARCH_BRANCH_ORDER:
		branch_ids[bkey] = []
	var tier_map: Dictionary = {}
	var children_map: Dictionary = {}
	var max_tier: int = 1

	for res in DataManager.researches:
		var r_id: String = str(res.get("id", ""))
		if r_id.is_empty():
			continue
		var bkey: String = _classify_research_branch(r_id, by_id)
		(branch_ids[bkey] as Array).append(r_id)
		var tier: int = _compute_research_tier(r_id, by_id)
		tier_map[r_id] = tier
		max_tier = maxi(max_tier, tier)
		var pid: String = str(res.get("prerequisite_id", "")).strip_edges()
		if not pid.is_empty() and by_id.has(pid):
			if not children_map.has(pid):
				children_map[pid] = []
			(children_map[pid] as Array).append(r_id)

	# 2) 가계도 좌표 계산 (좌→우 Tier 흐름, 상→하 계통별 밴드)
	const NODE_W: float = 204.0
	const NODE_H: float = 58.0
	const COL_GAP: float = 64.0
	const ROW_STEP: float = 72.0
	const LEFT_PAD: float = 20.0
	const TOP_HEADER_H: float = 34.0
	const BAND_HEADER_H: float = 28.0
	const BAND_PAD_Y: float = 12.0
	const BAND_GAP: float = 12.0

	var canvas_w: float = LEFT_PAD * 2.0 + float(max_tier) * NODE_W + float(maxi(0, max_tier - 1)) * COL_GAP + 16.0

	# 상단 Tier 컬럼 헤더 배치
	var tier_titles: PackedStringArray = ["Tier 1 · 기초", "Tier 2 · 심화", "Tier 3 · 궁극", "Tier 4 · 비전"]
	for t_idx in range(1, max_tier + 1):
		var tx: float = LEFT_PAD + float(t_idx - 1) * (NODE_W + COL_GAP)
		var th_lbl := Label.new()
		th_lbl.position = Vector2(tx, 6.0)
		th_lbl.size = Vector2(NODE_W, 24.0)
		th_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		th_lbl.add_theme_font_size_override("font_size", 12)
		th_lbl.modulate = Color(0.82, 0.88, 0.98, 0.92)
		th_lbl.text = tier_titles[t_idx - 1] if t_idx - 1 < tier_titles.size() else "Tier %d" % t_idx
		research_branch_bg_layer.add_child(th_lbl)

	var node_pos_map: Dictionary = {} # research_id -> Vector2
	var cur_y: float = TOP_HEADER_H

	for bkey in RESEARCH_BRANCH_ORDER:
		var ids_in_branch: Array = branch_ids.get(bkey, [])
		if ids_in_branch.is_empty():
			continue
		var bmeta: Dictionary = RESEARCH_BRANCH_META[bkey]
		var b_accent: Color = bmeta["color"]

		# 루트 노드 수집 (부모가 없거나 다른 계통인 노드)
		var roots: Array[String] = []
		var b_done: int = 0
		for rid_v in ids_in_branch:
			var rid_s: String = str(rid_v)
			if GlobalData.is_research_completed(rid_s):
				b_done += 1
			var pid: String = str((by_id[rid_s] as Dictionary).get("prerequisite_id", "")).strip_edges()
			if pid.is_empty() or not ids_in_branch.has(pid):
				roots.append(rid_s)

		var row_y_map: Dictionary = {}
		var row_cursor: Array = [0]
		for root_id in roots:
			_layout_research_subtree(root_id, children_map, tier_map, row_y_map, row_cursor)
		# 혹시 사이클 등으로 미배치된 노드가 있다면 안전 배치
		for rid_v in ids_in_branch:
			var rid_s: String = str(rid_v)
			if not row_y_map.has(rid_s):
				row_y_map[rid_s] = float(row_cursor[0])
				row_cursor[0] = int(row_cursor[0]) + 1

		var total_rows: int = maxi(1, int(row_cursor[0]))
		var band_h: float = BAND_HEADER_H + BAND_PAD_Y * 2.0 + float(total_rows - 1) * ROW_STEP + NODE_H

		# 계통 배경 밴드 & 타이틀
		var band_bg := Panel.new()
		band_bg.position = Vector2(8.0, cur_y)
		band_bg.size = Vector2(canvas_w - 16.0, band_h)
		band_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
		band_bg.add_theme_stylebox_override(
			"panel",
			AssetManager.make_panel_style(Color(0.08, 0.10, 0.15, 0.72), Color(b_accent.r, b_accent.g, b_accent.b, 0.36), 8, 1, 0)
		)
		research_branch_bg_layer.add_child(band_bg)

		var b_lbl := Label.new()
		b_lbl.position = Vector2(18.0, cur_y + 5.0)
		b_lbl.size = Vector2(canvas_w - 36.0, 22.0)
		b_lbl.add_theme_font_size_override("font_size", 13)
		b_lbl.modulate = b_accent.lightened(0.18)
		b_lbl.text = "%s [%s]  (%d/%d 완료)" % [str(bmeta["icon"]), str(bmeta["label"]), b_done, ids_in_branch.size()]
		research_branch_bg_layer.add_child(b_lbl)

		# 노드 좌표 확정
		var nodes_origin_y: float = cur_y + BAND_HEADER_H + BAND_PAD_Y
		for rid_v in ids_in_branch:
			var rid_s: String = str(rid_v)
			var t_col: int = maxi(1, int(tier_map.get(rid_s, 1)))
			var nx: float = LEFT_PAD + float(t_col - 1) * (NODE_W + COL_GAP)
			var ny: float = nodes_origin_y + float(row_y_map.get(rid_s, 0.0)) * ROW_STEP
			node_pos_map[rid_s] = Vector2(nx, ny)

		cur_y += band_h + BAND_GAP

	var canvas_h: float = maxf(440.0, cur_y + 12.0)
	research_tree_canvas.custom_minimum_size = Vector2(canvas_w, canvas_h)

	# 3) 선행-후속 연결선(Line2D) 그리기
	for res in DataManager.researches:
		var child_id: String = str(res.get("id", ""))
		var parent_id: String = str(res.get("prerequisite_id", "")).strip_edges()
		if parent_id.is_empty() or not node_pos_map.has(parent_id) or not node_pos_map.has(child_id):
			continue
		var p_pos: Vector2 = node_pos_map[parent_id]
		var c_pos: Vector2 = node_pos_map[child_id]
		var p_out := Vector2(p_pos.x + NODE_W, p_pos.y + NODE_H * 0.5)
		var c_in := Vector2(c_pos.x, c_pos.y + NODE_H * 0.5)
		var mid_x: float = (p_out.x + c_in.x) * 0.5

		var p_done: bool = GlobalData.is_research_completed(parent_id)
		var c_done: bool = GlobalData.is_research_completed(child_id)
		var edge_col: Color
		var edge_w: float
		if p_done and c_done:
			edge_col = Color(0.32, 0.94, 0.80, 0.95)
			edge_w = 3.0
		elif p_done:
			edge_col = Color(0.98, 0.84, 0.36, 0.92)
			edge_w = 2.6
		else:
			edge_col = Color(0.34, 0.39, 0.48, 0.62)
			edge_w = 2.0

		var line := Line2D.new()
		line.width = edge_w
		line.default_color = edge_col
		line.antialiased = true
		line.joint_mode = Line2D.LINE_JOINT_ROUND
		line.begin_cap_mode = Line2D.LINE_CAP_ROUND
		line.end_cap_mode = Line2D.LINE_CAP_ROUND
		line.points = PackedVector2Array([
			p_out,
			Vector2(mid_x, p_out.y),
			Vector2(mid_x, c_in.y),
			c_in,
		])
		research_edges_layer.add_child(line)

		# 방향 화살촉
		var arrow := Line2D.new()
		arrow.width = edge_w
		arrow.default_color = edge_col
		arrow.antialiased = true
		arrow.points = PackedVector2Array([
			c_in + Vector2(-7.0, -5.0),
			c_in,
			c_in + Vector2(-7.0, 5.0),
		])
		research_edges_layer.add_child(arrow)

	# 4) 컴팩트 노드 카드(Button) 생성
	for res in DataManager.researches:
		var r_id: String = str(res.get("id", ""))
		if not node_pos_map.has(r_id):
			continue
		var n_pos: Vector2 = node_pos_map[r_id]
		var state: String = _get_research_state(r_id, res)
		var bkey: String = _classify_research_branch(r_id, by_id)
		var b_icon: String = str((RESEARCH_BRANCH_META[bkey] as Dictionary)["icon"])
		var tier_n: int = int(tier_map.get(r_id, 1))
		var r_name: String = str(res.get("name", r_id))

		var cur_lv: int = GlobalData.get_research_level(r_id)
		var max_lv: int = GlobalData.get_research_max_level(r_id)
		var status_prefix: String
		var lv_tag: String
		match state:
			"DONE":
				status_prefix = "✔"
				lv_tag = "Lv.%d/%d · 완료" % [cur_lv, max_lv]
			"ACTIVE":
				status_prefix = "⏳"
				lv_tag = "Lv.%d→%d · %d일" % [cur_lv, cur_lv + 1, GlobalData.active_research_days_left] if max_lv > 1 else ("진행 중 · %d일" % GlobalData.active_research_days_left)
			"AVAILABLE":
				status_prefix = "↻" if max_lv > 1 else "◆"
				lv_tag = "Lv.%d/%d · 가능" % [cur_lv, max_lv]
			_:
				status_prefix = "🔒"
				lv_tag = "Lv.%d/%d · 잠금" % [cur_lv, max_lv]

		var btn := Button.new()
		btn.position = n_pos
		btn.size = Vector2(NODE_W, NODE_H)
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		btn.add_theme_font_size_override("font_size", 11)
		btn.text = "%s [%s T%d] %s\n(%s)" % [status_prefix, b_icon, tier_n, r_name, lv_tag]
		btn.tooltip_text = "%s\n클릭하여 우측 상세 패널에서 효과·조건 확인" % str(res.get("description", ""))
		_apply_research_node_style(btn, state, r_id == _selected_research_id)
		btn.pressed.connect(_on_research_node_selected.bind(r_id))
		research_nodes_layer.add_child(btn)
		_research_node_buttons[r_id] = btn

	_refresh_selected_research_detail()


func _on_research_node_selected(research_id: String, scroll_to_node: bool = false) -> void:
	_selected_research_id = research_id
	for r_id_key in _research_node_buttons:
		var btn: Button = _research_node_buttons[r_id_key] as Button
		if btn == null or not is_instance_valid(btn):
			continue
		var res_d: Dictionary = DataManager.get_research(str(r_id_key))
		var st: String = _get_research_state(str(r_id_key), res_d)
		_apply_research_node_style(btn, st, str(r_id_key) == _selected_research_id)
	if scroll_to_node and _research_node_buttons.has(research_id) and research_tree_scroll != null:
		var target_btn: Button = _research_node_buttons[research_id] as Button
		if target_btn != null and is_instance_valid(target_btn):
			var center_pos: Vector2 = target_btn.position + target_btn.size * 0.5
			var view_sz: Vector2 = research_tree_scroll.size
			research_tree_scroll.scroll_horizontal = maxi(0, roundi(center_pos.x - view_sz.x * 0.5))
			research_tree_scroll.scroll_vertical = maxi(0, roundi(center_pos.y - view_sz.y * 0.5))
	_refresh_selected_research_detail()


func _refresh_selected_research_detail() -> void:
	GlobalData.clear_children(research_detail_vbox)
	var res: Dictionary = DataManager.get_research(_selected_research_id)
	if res.is_empty():
		var hint := Label.new()
		hint.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		hint.text = "좌측 가계도에서 연구 노드를 선택하세요."
		research_detail_vbox.add_child(hint)
		research_execute_button.disabled = true
		research_execute_button.text = "연구를 선택하세요"
		return

	var by_id: Dictionary = {}
	var followups: Array[Dictionary] = []
	for r_item in DataManager.researches:
		var rid_i: String = str(r_item.get("id", ""))
		by_id[rid_i] = r_item
		if str(r_item.get("prerequisite_id", "")).strip_edges() == _selected_research_id:
			followups.append(r_item)

	var bkey: String = _classify_research_branch(_selected_research_id, by_id)
	var bmeta: Dictionary = RESEARCH_BRANCH_META[bkey]
	var tier_n: int = _compute_research_tier(_selected_research_id, by_id)
	var state: String = _get_research_state(_selected_research_id, res)
	var in_prog: bool = GlobalData.is_research_in_progress()
	var dur_days: int = GlobalData.get_effective_research_duration_days(int(res.get("duration_days", 1)))
	var cost: Dictionary = GlobalData.get_effective_research_cost(_selected_research_id)
	var cur_lv: int = GlobalData.get_research_level(_selected_research_id)
	var max_lv: int = GlobalData.get_research_max_level(_selected_research_id)
	var lv_str: String = "Lv.%d/%d · 반복 심화" % [cur_lv, max_lv] if max_lv > 1 else "Lv.%d/%d" % [cur_lv, max_lv]

	# 1) 계통 & 상태 배지
	var meta_lbl := Label.new()
	meta_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	meta_lbl.add_theme_font_size_override("font_size", 12)
	meta_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	meta_lbl.modulate = (bmeta["color"] as Color).lightened(0.18)
	var st_badge: String = "✔ 연구 완료" if state == "DONE" else ("⏳ 진행 중 (%d일 남음)" % GlobalData.active_research_days_left if state == "ACTIVE" else ("◆ 연구 가능" if state == "AVAILABLE" else "🔒 선행 연구 미완료"))
	meta_lbl.text = "%s %s · Tier %d  |  %s" % [str(bmeta["icon"]), str(bmeta["label"]), tier_n, st_badge]
	research_detail_vbox.add_child(meta_lbl)

	# 2) 연구 제목
	var title_lbl := Label.new()
	title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_lbl.add_theme_font_size_override("font_size", 18)
	title_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title_lbl.text = "%s (%s)" % [str(res.get("name", _selected_research_id)), lv_str]
	title_lbl.modulate = Color(0.62, 0.98, 0.84) if state == "DONE" else (Color(1.0, 0.88, 0.42) if state == "ACTIVE" else Color(0.95, 0.96, 1.0))
	research_detail_vbox.add_child(title_lbl)

	research_detail_vbox.add_child(HSeparator.new())

	# 3) 배경 설명
	var desc_hdr := Label.new()
	desc_hdr.text = "■ 연구 개요"
	desc_hdr.add_theme_font_size_override("font_size", 13)
	desc_hdr.modulate = Color(0.96, 0.86, 0.52)
	research_detail_vbox.add_child(desc_hdr)

	var desc_lbl := Label.new()
	desc_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	desc_lbl.add_theme_font_size_override("font_size", 13)
	desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc_lbl.text = str(res.get("description", ""))
	research_detail_vbox.add_child(desc_lbl)

	# 4) 단계별 상세 효과 & 해금 내역
	var eff_hdr := Label.new()
	eff_hdr.text = "■ 완료 시 상세 효과 · 해금"
	eff_hdr.add_theme_font_size_override("font_size", 13)
	eff_hdr.modulate = Color(0.64, 0.92, 1.0)
	research_detail_vbox.add_child(eff_hdr)

	var eff_lines: PackedStringArray = _format_research_effects_lines(res)
	var eff_lbl := Label.new()
	eff_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	eff_lbl.add_theme_font_size_override("font_size", 12)
	eff_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	eff_lbl.text = "\n".join(eff_lines) if not eff_lines.is_empty() else "• 영지 기술 발전"
	research_detail_vbox.add_child(eff_lbl)

	# 5) 선행 조건 & 후속 연구
	var req_hdr := Label.new()
	req_hdr.text = "■ 가계도 연결 (선행 · 후속)"
	req_hdr.add_theme_font_size_override("font_size", 13)
	req_hdr.modulate = Color(0.86, 0.88, 0.98)
	research_detail_vbox.add_child(req_hdr)

	var prereq_id: String = str(res.get("prerequisite_id", "")).strip_edges()
	if prereq_id.is_empty():
		var p_none := Label.new()
		p_none.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		p_none.add_theme_font_size_override("font_size", 12)
		p_none.modulate = Color(0.65, 0.92, 0.72)
		p_none.text = "• 선행 연구: 없음 (Tier 1 기초 연구)"
		research_detail_vbox.add_child(p_none)
	else:
		var p_tpl: Dictionary = DataManager.get_research(prereq_id)
		var p_done: bool = GlobalData.get_research_level(prereq_id) >= 1
		var p_row := HBoxContainer.new()
		p_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		p_row.add_theme_constant_override("separation", 6)
		research_detail_vbox.add_child(p_row)

		var p_lbl := Label.new()
		p_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		p_lbl.add_theme_font_size_override("font_size", 12)
		p_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		p_lbl.text = "• 선행: %s [%s]" % [str(p_tpl.get("name", prereq_id)), "✔ 완료" if p_done else "🔒 미완료"]
		p_lbl.modulate = Color(0.58, 0.96, 0.72) if p_done else Color(1.0, 0.62, 0.52)
		p_row.add_child(p_lbl)

		var p_jump := Button.new()
		p_jump.custom_minimum_size = Vector2(68, 26)
		p_jump.add_theme_font_size_override("font_size", 11)
		p_jump.text = "보기"
		p_jump.pressed.connect(_on_research_node_selected.bind(prereq_id, true))
		p_row.add_child(p_jump)

	if not followups.is_empty():
		var f_names: PackedStringArray = []
		for f_item in followups:
			f_names.append(str(f_item.get("name", f_item.get("id", ""))))
		var f_lbl := Label.new()
		f_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		f_lbl.add_theme_font_size_override("font_size", 12)
		f_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		f_lbl.modulate = Color(0.76, 0.84, 0.96)
		f_lbl.text = "• 후속 연구: " + ", ".join(f_names)
		research_detail_vbox.add_child(f_lbl)

	# 6) 소모 자원 & 소요 기간
	var cost_hdr := Label.new()
	cost_hdr.text = "■ 소모 자원 · 기간"
	cost_hdr.add_theme_font_size_override("font_size", 13)
	cost_hdr.modulate = Color(0.98, 0.84, 0.44)
	research_detail_vbox.add_child(cost_hdr)

	var cost_lines: PackedStringArray = [
		"• 소요 기간: %d일  |  행동력: 영지 AP 1 (보유 %d/%d)" % [dur_days, GlobalData.town_ap, GlobalData.get_daily_max_town_ap()],
	]
	for ck in cost:
		var req_val: int = int(cost[ck])
		if req_val <= 0:
			continue
		var own_val: int = GlobalData.get_resource(str(ck))
		var ck_lbl: String = {"gold": "골드", "materials": "자재", "wood": "목재", "stone": "석재", "food": "식량"}.get(str(ck), str(ck))
		var mark: String = "✔" if own_val >= req_val else "✖부족"
		cost_lines.append("• %s: %d 필요 (보유 %d · %s)" % [ck_lbl, req_val, own_val, mark])

	var cost_lbl := Label.new()
	cost_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cost_lbl.add_theme_font_size_override("font_size", 12)
	cost_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	cost_lbl.text = "\n".join(cost_lines)
	research_detail_vbox.add_child(cost_lbl)

	# 7) 하단 실행 버튼 갱신
	var can_start: bool = (state == "AVAILABLE") and (not in_prog) and GlobalData.can_spend_town_ap(1) and GlobalData.can_afford(cost)
	if state == "DONE":
		research_execute_button.text = "✔ 연구 완료 (Lv.%d/%d)" % [cur_lv, max_lv]
		research_execute_button.disabled = true
		research_execute_button.tooltip_text = "이미 최대 레벨까지 완료된 연구입니다."
		AssetManager.style_cta_button(research_execute_button, "emerald", 7)
	elif state == "ACTIVE":
		research_execute_button.text = "⏳ 연구 진행 중 (%d일 남음)" % GlobalData.active_research_days_left
		research_execute_button.disabled = true
		research_execute_button.tooltip_text = "매일 야간 정산 시 1일씩 진행됩니다."
		AssetManager.style_cta_button(research_execute_button, "gold", 7)
	elif state == "LOCKED":
		var p_tpl_b: Dictionary = DataManager.get_research(prereq_id)
		research_execute_button.text = "🔒 선행 연구 필요 (%s)" % str(p_tpl_b.get("name", prereq_id))
		research_execute_button.disabled = true
		research_execute_button.tooltip_text = "선행 연구를 먼저 완료해야 해금됩니다."
		AssetManager.style_cta_button(research_execute_button, "slate", 7)
	elif in_prog:
		research_execute_button.text = "다른 연구 진행 중"
		research_execute_button.disabled = true
		research_execute_button.tooltip_text = "현재 진행 중인 연구가 완료된 후 착수할 수 있습니다."
		AssetManager.style_cta_button(research_execute_button, "slate", 7)
	else:
		var next_lv_tag: String = " Lv.%d" % (cur_lv + 1) if max_lv > 1 else ""
		research_execute_button.text = "연구 실행%s [AP 1 · %d일] (%s)" % [next_lv_tag, dur_days, _format_cost_inline(cost)]
		research_execute_button.disabled = not can_start
		research_execute_button.tooltip_text = "매일 정산 시 1일씩 진행되어 %d일 후 완료됩니다." % dur_days if can_start else "AP 또는 자원이 부족합니다."
		AssetManager.style_cta_button(research_execute_button, "gold" if can_start else "slate", 7)


func _on_research_execute_button_pressed() -> void:
	if _selected_research_id.is_empty():
		return
	_on_start_research_pressed(_selected_research_id)


func _on_start_research_pressed(research_id: String) -> void:
	var result: Dictionary = GlobalData.start_research(research_id)
	if not bool(result.get("ok", false)):
		_set_research_status(str(result.get("reason", "연구를 시작할 수 없습니다.")), false)
		return
	_selected_research_id = research_id
	_set_research_status("[%s] 연구 착수! (완료까지 %d일 소요 · 남은 AP %d/%d)" % [
		str(result.get("name", research_id)),
		int(result.get("days", 1)),
		GlobalData.town_ap,
		GlobalData.get_daily_max_town_ap(),
	], true)


# ==========================================
# 파티 프리셋 (1~5번) 3x3 편성 & 출정 직전 파티 선택 팝업
# ==========================================
func _build_party_formation_ui() -> void:
	GlobalData.clear_children(preset_buttons_hbox)
	_preset_tab_buttons.clear()
	for i in range(GlobalData.MAX_PARTY_PRESETS):
		var btn := Button.new()
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.custom_minimum_size = Vector2(0, 34)
		btn.add_theme_font_size_override("font_size", 12)
		btn.text = "%d번" % (i + 1)
		btn.pressed.connect(func() -> void: GlobalData.select_party_preset(i))
		preset_buttons_hbox.add_child(btn)
		_preset_tab_buttons.append(btn)

	var preset_vbox: Node = party_formation_grid.get_parent()
	if preset_vbox != null:
		var old_col_lbl: Label = preset_vbox.get_node_or_null("GridColumnsLabel") as Label
		if old_col_lbl != null:
			old_col_lbl.visible = false
		if _preset_cost_and_reserve_label == null:
			_preset_cost_and_reserve_label = Label.new()
			_preset_cost_and_reserve_label.name = "PresetCostAndReserveLabel"
			_preset_cost_and_reserve_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			_preset_cost_and_reserve_label.add_theme_font_size_override("font_size", 11)
			_preset_cost_and_reserve_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			_preset_cost_and_reserve_label.mouse_filter = Control.MOUSE_FILTER_PASS
			_preset_cost_and_reserve_label.tooltip_text = (
				"■ 지휘 코스트 & 다중 파티 운용 안내\n"
				+ "• 정예 영웅은 전용 보급선과 지휘 부담이 커서 병참·지휘 체계가 갖춰지지 않으면 한 원정대에 다수를 동시에 통솔할 수 없습니다.\n"
				+ "• [연구소 → 전술 지휘 체계 확장 I~III] 연구로 최대 지휘 코스트를 10 → 12 → 14 → 16까지 늘릴 수 있습니다.\n"
				+ "• 1~3번 파티 중 출정하지 않는 예비 파티는 마을에 주둔해 성벽 포탑·방어 보너스와 야간 근교 자원 조달에 기여합니다."
			)
			preset_vbox.add_child(_preset_cost_and_reserve_label)
			preset_vbox.move_child(_preset_cost_and_reserve_label, party_formation_grid.get_index())

		if _preset_selected_hero_label == null:
			_preset_selected_hero_label = Label.new()
			_preset_selected_hero_label.name = "PresetSelectedHeroLabel"
			_preset_selected_hero_label.add_theme_font_size_override("font_size", 12)
			_preset_selected_hero_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			preset_vbox.add_child(_preset_selected_hero_label)
			preset_vbox.move_child(_preset_selected_hero_label, party_formation_grid.get_index())

			var col_hdr_row := HBoxContainer.new()
			col_hdr_row.name = "FormationColHeaders"
			col_hdr_row.alignment = BoxContainer.ALIGNMENT_CENTER
			col_hdr_row.add_theme_constant_override("separation", 6)
			for hdr_def in [
				["후열", "피해+18% / 치유+15%", Color(0.55, 0.80, 1.0)],
				["중열", "공격+12% / 속도+3", Color(0.95, 0.84, 0.45)],
				["전열", "HP+15% / 방어+25%", Color(0.98, 0.56, 0.48)],
			]:
				var hpanel := PanelContainer.new()
				hpanel.custom_minimum_size = Vector2(128, 36)
				hpanel.add_theme_stylebox_override("panel", AssetManager.make_panel_style(Color(0.10, 0.12, 0.19, 0.92), (hdr_def[2] as Color).darkened(0.2), 6, 1, 3))
				var hlbl := Label.new()
				hlbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
				hlbl.add_theme_font_size_override("font_size", 10)
				hlbl.modulate = hdr_def[2] as Color
				hlbl.text = "%s\n%s" % [str(hdr_def[0]), str(hdr_def[1])]
				hpanel.add_child(hlbl)
				col_hdr_row.add_child(hpanel)
			preset_vbox.add_child(col_hdr_row)
			preset_vbox.move_child(col_hdr_row, party_formation_grid.get_index())

	GlobalData.clear_children(party_formation_grid)
	_formation_slot_buttons.clear()
	# 좌→우: 후열(2) | 중열(1) | 전열(0) — OffenseScene 아군 그리드 방향과 일치
	for row in range(3):
		for rank in [2, 1, 0]:
			var slot_btn := Button.new()
			slot_btn.custom_minimum_size = Vector2(128, 126)
			slot_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
			slot_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			slot_btn.text = ""
			slot_btn.icon = null
			slot_btn.clip_text = true
			slot_btn.tooltip_text = GlobalData.get_rank_bonus_summary(rank)

			var inner_margin := MarginContainer.new()
			inner_margin.set_anchors_preset(Control.PRESET_FULL_RECT)
			inner_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
			inner_margin.add_theme_constant_override("margin_left", 4)
			inner_margin.add_theme_constant_override("margin_top", 5)
			inner_margin.add_theme_constant_override("margin_right", 4)
			inner_margin.add_theme_constant_override("margin_bottom", 4)
			slot_btn.add_child(inner_margin)

			var slot_vbox := VBoxContainer.new()
			slot_vbox.alignment = BoxContainer.ALIGNMENT_CENTER
			slot_vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
			slot_vbox.add_theme_constant_override("separation", 2)
			inner_margin.add_child(slot_vbox)

			var portrait_frame := AssetManager.create_hero_portrait({}, Vector2(54, 54))
			portrait_frame.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
			portrait_frame.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			portrait_frame.visible = false
			slot_vbox.add_child(portrait_frame)

			var name_lbl := Label.new()
			name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			name_lbl.clip_text = true
			name_lbl.add_theme_font_size_override("font_size", 12)
			name_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
			slot_vbox.add_child(name_lbl)

			var sub_lbl := Label.new()
			sub_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			sub_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			sub_lbl.clip_text = true
			sub_lbl.add_theme_font_size_override("font_size", 10)
			sub_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
			slot_vbox.add_child(sub_lbl)

			slot_btn.set_meta("portrait_frame", portrait_frame)
			slot_btn.set_meta("name_label", name_lbl)
			slot_btn.set_meta("text_label", sub_lbl)
			slot_btn.pressed.connect(_on_formation_slot_pressed.bind(rank, row))
			party_formation_grid.add_child(slot_btn)
			_formation_slot_buttons["%d,%d" % [rank, row]] = slot_btn

	GlobalData.clear_children(deploy_preset_buttons_hbox)
	_deploy_preset_buttons.clear()
	for i in range(GlobalData.MAX_PARTY_PRESETS):
		var dbtn := Button.new()
		dbtn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		dbtn.custom_minimum_size = Vector2(0, 38)
		dbtn.add_theme_font_size_override("font_size", 13)
		dbtn.text = "%d번 파티" % (i + 1)
		dbtn.pressed.connect(func() -> void:
			GlobalData.select_party_preset(i)
			_refresh_dungeon_deploy_popup()
		)
		deploy_preset_buttons_hbox.add_child(dbtn)
		_deploy_preset_buttons.append(dbtn)


func _refresh_party_formation_ui() -> void:
	if _preset_tab_buttons.is_empty():
		return
	var cur_idx: int = GlobalData.selected_party_index
	var max_cost: int = GlobalData.get_max_deploy_cost()
	for i in range(_preset_tab_buttons.size()):
		var btn: Button = _preset_tab_buttons[i]
		var entries: Array[Dictionary] = GlobalData.get_preset_slots_list(i)
		var p_cost: int = GlobalData.get_party_deploy_cost(i)
		var tag_p: String = "%d군" % (i + 1) if i < GlobalData.RESERVE_PARTY_SLOTS else "%d번" % (i + 1)
		btn.text = "%s(%d·C%d)" % [tag_p, entries.size(), p_cost]
		btn.modulate = Color(0.55, 0.92, 1.0) if i == cur_idx else Color(0.82, 0.84, 0.88)

	var cur_cost: int = GlobalData.get_party_deploy_cost(cur_idx)
	if _preset_cost_and_reserve_label != null:
		var res_b: Dictionary = GlobalData.calculate_reserve_party_benefits()
		var cost_warn: String = "  ⚠상한 초과!" if cur_cost > max_cost else "  (연구소 확장 가능)"
		_preset_cost_and_reserve_label.text = "지휘 코스트: %d / %d%s\n%s" % [
			cur_cost,
			max_cost,
			cost_warn,
			str(res_b.get("summary_text", "")),
		]
		_preset_cost_and_reserve_label.modulate = Color(1.0, 0.48, 0.42) if cur_cost > max_cost else Color(0.76, 0.92, 1.0)

	var sel_hero: Dictionary = GlobalData.get_hero_by_uid(_selected_hero_uid)
	if _preset_selected_hero_label != null:
		if sel_hero.is_empty():
			_preset_selected_hero_label.text = "좌측 목록에서 배치할 영웅을 선택하세요."
			_preset_selected_hero_label.modulate = Color(0.75, 0.82, 0.92)
		else:
			var s_sub: String = str(sel_hero.get("sub_class", sel_hero.get("job_class", "")))
			var s_race: String = GlobalData.get_hero_race_name(sel_hero)
			var s_dcost: int = GlobalData.get_hero_deploy_cost(sel_hero)
			var s_upkeep: int = GlobalData.get_hero_daily_upkeep_gold(sel_hero)
			if GlobalData.can_hero_deploy(sel_hero):
				_preset_selected_hero_label.text = "선택됨: [%s · [%s] %s · 코스트 %d · 급여 %dG/일] → 빈 칸=배치 / 본인 칸=해제 / 타인 칸=교체" % [str(sel_hero.get("name", "")), s_race, s_sub, s_dcost, s_upkeep]
				_preset_selected_hero_label.modulate = Color(0.68, 0.95, 0.78)
			else:
				_preset_selected_hero_label.text = "선택됨: [%s · [%s] %s · 코스트 %d] (치료·휴식 전까지 배치 불가)" % [str(sel_hero.get("name", "")), s_race, s_sub, s_dcost]
				_preset_selected_hero_label.modulate = Color(1.0, 0.56, 0.46)

	var rank_labels := {0: "전열", 1: "중열", 2: "후열"}
	var total_count: int = 0
	var deployable_count: int = 0
	for row in range(3):
		for rank in [2, 1, 0]:
			var key: String = "%d,%d" % [rank, row]
			var sbtn: Button = _formation_slot_buttons.get(key)
			if sbtn == null:
				continue
			var p_frame: PanelContainer = sbtn.get_meta("portrait_frame", null) as PanelContainer
			var name_lbl: Label = sbtn.get_meta("name_label", null) as Label
			var sub_lbl: Label = sbtn.get_meta("text_label", null) as Label
			sbtn.text = ""
			sbtn.icon = null
			sbtn.modulate = Color.WHITE
			var hero: Dictionary = GlobalData.get_party_slot_hero(cur_idx, rank, row)
			if hero.is_empty():
				if p_frame != null:
					p_frame.visible = false
				var can_place_here: bool = not sel_hero.is_empty() and GlobalData.can_hero_deploy(sel_hero)
				if name_lbl != null:
					name_lbl.text = "+ 배치" if can_place_here else "(빈 칸)"
					name_lbl.modulate = Color(0.62, 0.90, 1.0) if can_place_here else Color(0.55, 0.60, 0.68)
				if sub_lbl != null:
					sub_lbl.text = "%s %d행" % [rank_labels[rank], row + 1]
					sub_lbl.modulate = Color(0.58, 0.64, 0.72)
				var empty_bd := Color(0.32, 0.60, 0.86, 0.72) if can_place_here else Color(0.24, 0.28, 0.36, 0.75)
				var empty_bg := Color(0.11, 0.16, 0.24, 0.86) if can_place_here else Color(0.08, 0.10, 0.15, 0.82)
				sbtn.add_theme_stylebox_override("normal", AssetManager.make_panel_style(empty_bg, empty_bd, 8, 1, 0))
				sbtn.add_theme_stylebox_override("hover", AssetManager.make_panel_style(empty_bg.lightened(0.12), Color(0.55, 0.85, 1.0, 0.95), 8, 2, 0))
				sbtn.tooltip_text = "%s %d행 — %s" % [rank_labels[rank], row + 1, GlobalData.get_rank_bonus_summary(rank)]
			else:
				total_count += 1
				var can_go: bool = GlobalData.can_hero_deploy(hero)
				if can_go:
					deployable_count += 1
				var f_val: int = int(hero.get("fatigue", 0))
				var f_tag: String = "휴식중" if GlobalData.is_hero_resting_today(hero) else ("중상" if GlobalData.is_hero_critically_injured(hero) else ("탈진" if GlobalData.is_hero_exhausted(hero) else ("사망" if int(hero.get("hp", 0)) <= 0 else "피로%d%%" % f_val)))
				var is_sel_slot: bool = (int(hero.get("uid", -1)) == _selected_hero_uid)
				if p_frame != null:
					p_frame.visible = true
					AssetManager.update_hero_portrait(p_frame, hero)
				var h_race_n: String = GlobalData.get_hero_race_name(hero)
				if name_lbl != null:
					name_lbl.text = "%s [%s]" % [str(hero.get("name", "영웅")), h_race_n]
					name_lbl.modulate = AssetManager.COL_TEXT_GOLD if is_sel_slot else Color.WHITE
				if sub_lbl != null:
					var h_dc: int = GlobalData.get_hero_deploy_cost(hero)
					sub_lbl.text = "%s · C%d · %s" % [str(hero.get("sub_class", hero.get("job_class", ""))), h_dc, f_tag]
					sub_lbl.modulate = Color(1.0, 0.50, 0.45) if not can_go else (Color(1.0, 0.82, 0.45) if GlobalData.is_hero_tired(hero) else Color(0.75, 0.88, 0.96))
				var slot_bd := AssetManager.COL_BORDER_GOLD if is_sel_slot else (
					Color(0.95, 0.35, 0.35, 0.95) if not can_go else (Color(0.95, 0.72, 0.32, 0.92) if GlobalData.is_hero_tired(hero) else Color(0.36, 0.82, 0.56, 0.92))
				)
				var slot_bg := Color(0.14, 0.17, 0.24, 0.96) if not is_sel_slot else Color(0.18, 0.19, 0.28, 0.98)
				sbtn.add_theme_stylebox_override("normal", AssetManager.make_panel_style(slot_bg, slot_bd, 8, 2, 0))
				sbtn.add_theme_stylebox_override("hover", AssetManager.make_panel_style(slot_bg.lightened(0.1), slot_bd.lightened(0.15), 8, 2, 0))
				sbtn.tooltip_text = "%s [%s] (%s · 코스트 %d · 급여 %dG/일 · %s %d행)\n%s" % [str(hero.get("name", "")), h_race_n, str(hero.get("sub_class", "")), GlobalData.get_hero_deploy_cost(hero), GlobalData.get_hero_daily_upkeep_gold(hero), rank_labels[rank], row + 1, GlobalData.get_rank_bonus_summary(rank)]

	preset_status_label.text = "%d번 파티: %d/%d명 · 지휘 코스트 %d/%d (출정 가능 %d명)" % [cur_idx + 1, total_count, GlobalData.MAX_PARTY_SIZE, cur_cost, max_cost, deployable_count]
	preset_status_label.modulate = Color(1.0, 0.45, 0.42) if cur_cost > max_cost else (Color(1.0, 0.72, 0.35) if deployable_count < total_count else Color(0.80, 0.92, 1.0))


func _on_formation_slot_pressed(rank: int, row: int) -> void:
	var cur_idx: int = GlobalData.selected_party_index
	var existing: Dictionary = GlobalData.get_party_slot_hero(cur_idx, rank, row)
	if not existing.is_empty():
		var ex_uid: int = int(existing.get("uid", -1))
		if ex_uid != _selected_hero_uid:
			# 이미 편성된 영웅 초상화 클릭 시 자리 교체 대신 해당 영웅을 선택해 상세 상태 표시
			_selected_hero_uid = ex_uid
			for i in range(hero_roster_list.item_count):
				if int(hero_roster_list.get_item_metadata(i)) == ex_uid:
					hero_roster_list.select(i)
					break
			_display_hero_detail(existing)
			_refresh_party_formation_ui()
			preset_status_label.text = "[%s] 상태 확인 중 (같은 슬롯을 한 번 더 클릭하면 편성 해제)" % str(existing.get("name", "영웅"))
			preset_status_label.modulate = Color(0.76, 0.90, 1.0)
			return
		# 이미 선택된 같은 영웅 슬롯을 한 번 더 클릭하면 편성 해제
		GlobalData.clear_party_slot(cur_idx, rank, row)
		preset_status_label.text = "%s을(를) 파티 슬롯에서 해제했습니다." % str(existing.get("name", "영웅"))
		return

	var selected_hero: Dictionary = GlobalData.get_hero_by_uid(_selected_hero_uid)
	if selected_hero.is_empty():
		return

	if not GlobalData.can_hero_deploy(selected_hero):
		var reason: String = "[숙소 휴식 중 · 내일 출정 가능]" if GlobalData.is_hero_resting_today(selected_hero) else ("[중상]" if GlobalData.is_hero_critically_injured(selected_hero) else ("피로도 100 [탈진]" if GlobalData.is_hero_exhausted(selected_hero) else "HP 0 [전투불능]"))
		preset_status_label.text = "편성 불가: %s은(는) %s 상태입니다!" % [str(selected_hero.get("name", "")), reason]
		preset_status_label.modulate = Color(1.0, 0.42, 0.42)
		return

	var cost_chk: Dictionary = GlobalData.can_set_party_slot_with_cost(cur_idx, rank, row, _selected_hero_uid)
	if not bool(cost_chk.get("ok", false)):
		if str(cost_chk.get("reason", "")) == "OVER_COST":
			preset_status_label.text = "지휘 코스트 초과! (%d / %d) — 저코스트 용병을 조합하거나 [연구소 → 전술 지휘 체계 확장] 연구로 상한을 늘리세요." % [
				int(cost_chk.get("next_cost", 0)),
				int(cost_chk.get("max_cost", GlobalData.BASE_MAX_DEPLOY_COST)),
			]
		else:
			preset_status_label.text = "편성 제한: 한 파티는 최대 %d명까지만 편성할 수 있습니다!" % GlobalData.MAX_PARTY_SIZE
		preset_status_label.modulate = Color(1.0, 0.42, 0.42)
		return

	var placed_ok: bool = GlobalData.set_party_slot(cur_idx, rank, row, _selected_hero_uid)
	if not placed_ok:
		preset_status_label.text = "편성 제한: 파티 인원 또는 지휘 코스트 상한을 초과했습니다."
		preset_status_label.modulate = Color(1.0, 0.42, 0.42)
	else:
		preset_status_label.text = "%s 배치 완료! (지휘 코스트 %d/%d · %s)" % [
			str(selected_hero.get("name", "")),
			GlobalData.get_party_deploy_cost(cur_idx),
			GlobalData.get_max_deploy_cost(),
			GlobalData.get_rank_bonus_summary(rank),
		]
		preset_status_label.modulate = Color(0.65, 0.95, 0.78)


func _on_quick_formation_pressed() -> void:
	var cur_idx: int = GlobalData.selected_party_index
	var added: int = GlobalData.auto_fill_party_preset(cur_idx)
	if added > 0:
		preset_status_label.text = "%d번 파티 빠른 편성 완료! (%d명 자동 배치)" % [cur_idx + 1, added]
		preset_status_label.modulate = Color(0.55, 0.95, 0.65)
	else:
		preset_status_label.text = "추가로 편성할 출정 가능 영웅이 없거나 빈 칸이 없습니다."
		preset_status_label.modulate = Color(1.0, 0.78, 0.35)


func _on_clear_preset_pressed() -> void:
	var cur_idx: int = GlobalData.selected_party_index
	GlobalData.clear_party_preset(cur_idx)
	preset_status_label.text = "%d번 파티 편성을 비웠습니다." % (cur_idx + 1)


func _build_deploy_dungeon_selector_ui() -> void:
	if deploy_preset_buttons_hbox == null:
		return
	var deploy_vb: Node = deploy_preset_buttons_hbox.get_parent()
	if deploy_vb == null or not (deploy_vb is VBoxContainer) or deploy_vb.has_node("DeployDungeonSectionVBox"):
		return

	var sec_vb := VBoxContainer.new()
	sec_vb.name = "DeployDungeonSectionVBox"
	sec_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sec_vb.add_theme_constant_override("separation", 6)

	var hdr := Label.new()
	hdr.text = "전역 구획 출정 목적지 선택 (출정 후 전역 구획 지도에서도 자유 전환 · 시야/격파 영구 유지)"
	hdr.add_theme_font_size_override("font_size", 13)
	hdr.modulate = Color(0.96, 0.86, 0.52)
	hdr.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sec_vb.add_child(hdr)

	var sec_scroll := ScrollContainer.new()
	sec_scroll.name = "DeploySectorScroll"
	sec_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sec_scroll.custom_minimum_size = Vector2(0, 96)
	sec_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sec_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	sec_scroll.follow_focus = false
	sec_vb.add_child(sec_scroll)

	_deploy_dungeon_hbox = HBoxContainer.new()
	_deploy_dungeon_hbox.name = "DeployDungeonHBox"
	_deploy_dungeon_hbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_deploy_dungeon_hbox.add_theme_constant_override("separation", 8)
	sec_scroll.add_child(_deploy_dungeon_hbox)

	_deploy_dungeon_warn_label = Label.new()
	_deploy_dungeon_warn_label.name = "DeployDungeonWarnLabel"
	_deploy_dungeon_warn_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_deploy_dungeon_warn_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_deploy_dungeon_warn_label.add_theme_font_size_override("font_size", 11)
	_deploy_dungeon_warn_label.modulate = Color(1.0, 0.72, 0.36)
	_deploy_dungeon_warn_label.visible = false
	sec_vb.add_child(_deploy_dungeon_warn_label)

	deploy_vb.add_child(sec_vb)
	deploy_vb.move_child(sec_vb, deploy_preset_buttons_hbox.get_index())


func _on_deploy_dungeon_selected(sector_id: String) -> void:
	GlobalData.selected_sector_id = sector_id
	_refresh_deploy_dungeon_selector()


func _refresh_deploy_dungeon_selector() -> void:
	if _deploy_dungeon_hbox == null:
		return
	GlobalData.clear_children(_deploy_dungeon_hbox)
	GlobalData.ensure_world_sector_state(false)

	var unlocked_entries: Array[Dictionary] = GlobalData.get_unlocked_world_sectors()
	var unlocked_ids: Dictionary = {}
	for ue in unlocked_entries:
		var stpl_u: Dictionary = ue["template"]
		unlocked_ids[str(stpl_u.get("id", ""))] = true

	if GlobalData.selected_sector_id.is_empty() or not unlocked_ids.has(GlobalData.selected_sector_id):
		if not unlocked_entries.is_empty():
			GlobalData.selected_sector_id = str((unlocked_entries[0]["template"] as Dictionary).get("id", ""))

	for ue in unlocked_entries:
		var tpl: Dictionary = ue["template"]
		var rt: Dictionary = ue["runtime"]
		var sid: String = str(tpl.get("id", ""))
		var sname: String = str(tpl.get("name", sid))
		var d_bonus: float = float(tpl.get("difficulty_bonus", 0.0))
		var is_sel: bool = (sid == GlobalData.selected_sector_id)
		var is_conq: bool = bool(rt.get("conquered", false))
		var exp_pct: int = roundi(float(rt.get("explored_ratio", 0.0)) * 100.0)
		var eff_m: float = GlobalData.get_effective_difficulty_mult(d_bonus)
		var danger_t: int = int(tpl.get("danger_tier", 1))
		var elem_icons: PackedStringArray = []
		for de in tpl.get("dominant_elements", []):
			elem_icons.append(DataManager.get_element_icon(str(de)))
		var elem_str: String = "".join(elem_icons)

		var card := PanelContainer.new()
		card.custom_minimum_size = Vector2(216, 86)
		card.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		card.mouse_filter = Control.MOUSE_FILTER_STOP
		card.tooltip_text = "%s\n우클릭 · 길게 누르기 또는 [ⓘ] 클릭으로 구획 목표·점령 보상 확인" % str(tpl.get("description", ""))
		var bg_col: Color = Color(0.15, 0.20, 0.30, 0.98) if is_sel else (Color(0.10, 0.20, 0.16, 0.94) if is_conq else Color(0.09, 0.11, 0.17, 0.94))
		var bd_col: Color = Color(1.0, 0.86, 0.36, 1.0) if is_sel else (Color(0.38, 0.92, 0.62, 0.90) if is_conq else Color(0.45, 0.65, 0.88, 0.72))
		card.add_theme_stylebox_override("panel", AssetManager.make_panel_style(bg_col, bd_col, 7, 2 if is_sel else 1, 0))

		var margin := MarginContainer.new()
		margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
		margin.add_theme_constant_override("margin_left", 9)
		margin.add_theme_constant_override("margin_top", 6)
		margin.add_theme_constant_override("margin_right", 9)
		margin.add_theme_constant_override("margin_bottom", 6)
		card.add_child(margin)

		var vb := VBoxContainer.new()
		vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		vb.add_theme_constant_override("separation", 3)
		margin.add_child(vb)

		var top_hb := HBoxContainer.new()
		top_hb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		top_hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		top_hb.add_theme_constant_override("separation", 4)
		vb.add_child(top_hb)

		var title_lbl := Label.new()
		title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		title_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		title_lbl.clip_text = true
		title_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		title_lbl.add_theme_font_size_override("font_size", 12)
		var prefix: String = "✔ " if is_sel else ("★ " if is_conq else "")
		title_lbl.text = "%s%s" % [prefix, sname]
		title_lbl.modulate = Color(1.0, 0.92, 0.52) if is_sel else (Color(0.54, 0.98, 0.72) if is_conq else Color(0.92, 0.95, 1.0))
		top_hb.add_child(title_lbl)

		var tpl_cap: Dictionary = tpl
		var rt_cap: Dictionary = rt
		var inspect_s_cb: Callable = func() -> void:
			var body_lines: PackedStringArray = [
				str(tpl_cap.get("description", "")),
				"",
				"• 테마: %s  |  위험도: ★%d  |  배율 ×%.2f" % [str(tpl_cap.get("theme", "")), int(tpl_cap.get("danger_tier", 1)), GlobalData.get_effective_difficulty_mult(float(tpl_cap.get("difficulty_bonus", 0.0)))],
				"• 탐사율: %d%%  |  점령: %s" % [roundi(float(rt_cap.get("explored_ratio", 0.0)) * 100.0), "완료" if bool(rt_cap.get("conquered", false)) else "진행 중"],
				"• 대형 야영지: %d / %d  |  미니 던전: %d / %d" % [
					int(rt_cap.get("cleared_large_camps", 0)), int(rt_cap.get("total_large_camps", 0)),
					int(rt_cap.get("cleared_mini_dungeons", 0)), int(rt_cap.get("total_mini_dungeons", 0)),
				],
			]
			GlobalData.show_detail_popup(str(tpl_cap.get("name", "")), str(tpl_cap.get("theme", "")), "\n".join(body_lines), AssetManager.COL_BORDER_GOLD, "구획")
		var info_btn: Button = GlobalData.create_inspect_icon_button(inspect_s_cb, "구획 목표·보상 상세 보기")
		info_btn.custom_minimum_size = Vector2(24, 24)
		info_btn.add_theme_font_size_override("font_size", 11)
		top_hb.add_child(info_btn)

		var meta_lbl := Label.new()
		meta_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		meta_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		meta_lbl.clip_text = true
		meta_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		meta_lbl.add_theme_font_size_override("font_size", 11)
		meta_lbl.text = "%s 위험★%d · 적×%.2f · 탐사 %d%%" % [elem_str, danger_t, eff_m, exp_pct]
		meta_lbl.modulate = Color(0.68, 0.92, 0.80) if d_bonus <= 0.05 else Color(1.0, 0.80, 0.46)
		vb.add_child(meta_lbl)

		var rem_c: int = maxi(0, int(rt.get("total_large_camps", 0)) - int(rt.get("cleared_large_camps", 0)))
		var rem_m: int = maxi(0, int(rt.get("total_mini_dungeons", 0)) - int(rt.get("cleared_mini_dungeons", 0)))
		var rem_b: bool = bool(rt.get("has_sector_boss", false)) and not bool(rt.get("boss_defeated", false))
		var feat_lbl := Label.new()
		feat_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		feat_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		feat_lbl.clip_text = true
		feat_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		feat_lbl.add_theme_font_size_override("font_size", 10)
		feat_lbl.text = "★ 구획 점령 완료 (영구 보급 중)" if is_conq else ("잔여: 대형야영지 %d · 유적 %d%s" % [rem_c, rem_m, " · 🔥보스" if rem_b else ""])
		feat_lbl.modulate = Color(0.52, 0.95, 0.68) if is_conq else Color(0.76, 0.82, 0.92)
		vb.add_child(feat_lbl)

		GlobalData.bind_inspect_interaction(card, inspect_s_cb, _on_deploy_dungeon_selected.bind(sid))
		_deploy_dungeon_hbox.add_child(card)

	if _deploy_dungeon_warn_label != null:
		var sel_tpl: Dictionary = DataManager.get_world_sector(GlobalData.selected_sector_id, GlobalData.game_mode)
		var sel_name: String = str(sel_tpl.get("name", GlobalData.selected_sector_id))
		_deploy_dungeon_warn_label.text = "ℹ 출정 시 [전역 구획 지도]가 열리며 [%s]을(를) 포함한 모든 개방 구획의 시야·격파 기록이 영속 유지됩니다." % sel_name
		_deploy_dungeon_warn_label.modulate = Color(0.62, 0.88, 1.0)
		_deploy_dungeon_warn_label.visible = true


func _open_dungeon_deploy_popup() -> void:
	dungeon_deploy_overlay.visible = true
	_refresh_dungeon_deploy_popup()


func _close_dungeon_deploy_popup() -> void:
	dungeon_deploy_overlay.visible = false


func _refresh_dungeon_deploy_popup() -> void:
	_refresh_deploy_dungeon_selector()
	var cur_idx: int = GlobalData.selected_party_index
	var max_cost: int = GlobalData.get_max_deploy_cost()
	for i in range(_deploy_preset_buttons.size()):
		var b: Button = _deploy_preset_buttons[i]
		var dep_cnt: int = GlobalData.get_deployable_party_heroes(i).size()
		var tot_cnt: int = GlobalData.get_preset_slots_list(i).size()
		var p_cost: int = GlobalData.get_party_deploy_cost(i)
		var p_lbl: String = "%d군" % (i + 1) if i < GlobalData.RESERVE_PARTY_SLOTS else "%d번" % (i + 1)
		b.text = "%s (%d/%d명 · C%d)" % [p_lbl, dep_cnt, tot_cnt, p_cost]
		b.modulate = Color(0.55, 0.92, 1.0) if i == cur_idx else Color.WHITE

	GlobalData.clear_children(deploy_members_vbox)

	var entries: Array[Dictionary] = GlobalData.get_preset_slots_list(cur_idx)
	var rank_labels := {0: "전열", 1: "중위", 2: "후열"}
	var deployable_cnt: int = 0

	if entries.is_empty():
		var empty_lbl := Label.new()
		empty_lbl.text = "현재 선택된 %d번 파티에 편성된 영웅이 없습니다.\n파티 편성 패널에서 영웅을 배치하거나 [빠른 편성]을 사용하세요." % (cur_idx + 1)
		empty_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		empty_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		deploy_members_vbox.add_child(empty_lbl)
	else:
		for entry in entries:
			var hero: Dictionary = entry["hero"]
			var rank: int = int(entry["rank"])
			var row: int = int(entry["row"])
			var hp: int = int(hero.get("hp", 0))
			var max_hp: int = maxi(1, roundi(GlobalData.get_effective_stat(hero, "max_hp")))
			var fatigue: int = int(hero.get("fatigue", 0))
			var f_state: String = GlobalData.get_hero_fatigue_state_label(hero)
			var can_go: bool = GlobalData.can_hero_deploy(hero)
			if can_go:
				deployable_cnt += 1

			var card := PanelContainer.new()
			var margin := MarginContainer.new()
			margin.add_theme_constant_override("margin_left", 10)
			margin.add_theme_constant_override("margin_right", 10)
			margin.add_theme_constant_override("margin_top", 6)
			margin.add_theme_constant_override("margin_bottom", 6)
			card.add_child(margin)

			var hb := HBoxContainer.new()
			hb.add_theme_constant_override("separation", 10)
			margin.add_child(hb)

			var p_box := VBoxContainer.new()
			p_box.alignment = BoxContainer.ALIGNMENT_CENTER
			p_box.add_theme_constant_override("separation", 2)
			var p_frame := AssetManager.create_hero_portrait(hero, Vector2(44, 44))
			p_frame.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
			p_box.add_child(p_frame)
			var p_name := Label.new()
			p_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			p_name.add_theme_font_size_override("font_size", 11)
			p_name.text = str(hero.get("name", ""))
			p_box.add_child(p_name)
			hb.add_child(p_box)

			var info_lbl := Label.new()
			info_lbl.custom_minimum_size = Vector2(180, 0)
			info_lbl.add_theme_font_size_override("font_size", 13)
			info_lbl.text = "[%s %d행 · 코스트 %d]\n%s" % [rank_labels[rank], row + 1, GlobalData.get_hero_deploy_cost(hero), str(hero.get("sub_class", hero.get("job_class", "")))]
			hb.add_child(info_lbl)

			var hp_bar := ProgressBar.new()
			hp_bar.custom_minimum_size = Vector2(120, 18)
			hp_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			hp_bar.max_value = max_hp
			hp_bar.value = hp
			hp_bar.show_percentage = false
			hb.add_child(hp_bar)

			var hp_txt := Label.new()
			hp_txt.custom_minimum_size = Vector2(88, 0)
			hp_txt.add_theme_font_size_override("font_size", 12)
			hp_txt.text = "HP %d/%d" % [hp, max_hp]
			hb.add_child(hp_txt)

			var f_bar := ProgressBar.new()
			f_bar.custom_minimum_size = Vector2(110, 18)
			f_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			f_bar.max_value = GlobalData.MAX_FATIGUE
			f_bar.value = fatigue
			f_bar.show_percentage = false
			f_bar.modulate = Color(1.0, 0.35, 0.35) if GlobalData.is_hero_exhausted(hero) else (Color(1.0, 0.72, 0.30) if GlobalData.is_hero_tired(hero) else Color(0.45, 0.85, 1.0))
			hb.add_child(f_bar)

			var f_txt := Label.new()
			f_txt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			f_txt.add_theme_font_size_override("font_size", 12)
			if not can_go:
				var bad_state: String = "휴식중" if GlobalData.is_hero_resting_today(hero) else ("중상" if GlobalData.is_hero_critically_injured(hero) else ("사망" if hp <= 0 else f_state))
				f_txt.text = "피로 %d%% [%s·출정불가]" % [fatigue, bad_state]
				f_txt.modulate = Color(1.0, 0.42, 0.42)
			else:
				f_txt.text = "피로 %d%% [%s]" % [fatigue, f_state]
				if GlobalData.is_hero_tired(hero):
					f_txt.modulate = Color(1.0, 0.75, 0.35)
			hb.add_child(f_txt)

			deploy_members_vbox.add_child(card)

	var cur_cost: int = GlobalData.get_party_deploy_cost(cur_idx)
	var over_cost: bool = cur_cost > max_cost
	var res_b_dep: Dictionary = GlobalData.calculate_reserve_party_benefits()
	if deployable_cnt <= 0:
		if not GlobalData.has_any_deployable_hero():
			deploy_summary_label.text = "⚠ 출정 가능한 영웅이 전원 중상/탈진 상태입니다! 아래 [출정 생략 · 영지 휴식]으로 야간 정산 시 전원 중상 완치 및 HP +35% 회복을 진행할 수 있습니다."
		else:
			deploy_summary_label.text = "⚠ 이 파티에 출정 가능한 영웅이 없습니다! 다른 파티를 선택하거나 [출정 생략 · 영지 휴식]으로 하루 쉬어갈 수 있습니다."
		deploy_summary_label.modulate = Color(1.0, 0.50, 0.45)
		deploy_confirm_button.disabled = true
		AssetManager.style_cta_button(deploy_skip_rest_button, "emerald", 8)
	elif over_cost:
		deploy_summary_label.text = "⚠ 지휘 코스트 초과 (%d / %d)! 정예 영웅 보급·지휘 한도를 초과해 출정할 수 없습니다. 파티 편성을 조정하거나 [연구소 → 전술 지휘 체계 확장] 연구를 완료하세요." % [cur_cost, max_cost]
		deploy_summary_label.modulate = Color(1.0, 0.46, 0.42)
		deploy_confirm_button.disabled = true
		AssetManager.style_cta_button(deploy_skip_rest_button, "slate", 7)
	else:
		deploy_summary_label.text = "선택된 파티: %d번 파티 — 출정 가능 %d/%d명  |  지휘 코스트 %d/%d\n%s" % [
			cur_idx + 1,
			deployable_cnt,
			entries.size(),
			cur_cost,
			max_cost,
			str(res_b_dep.get("summary_text", "")),
		]
		deploy_summary_label.modulate = Color(0.65, 0.95, 0.75)
		deploy_confirm_button.disabled = false
		AssetManager.style_cta_button(deploy_skip_rest_button, "slate", 7)


func _on_deploy_confirm_pressed() -> void:
	if GlobalData.get_deployable_party_heroes(GlobalData.selected_party_index).is_empty():
		return
	if not GlobalData.is_party_within_deploy_cost(GlobalData.selected_party_index):
		_refresh_dungeon_deploy_popup()
		return
	GlobalData.ensure_world_sector_state(false)
	if not GlobalData.selected_sector_id.is_empty():
		GlobalData.world_sector_state["active_sector_id"] = GlobalData.selected_sector_id
	_execute_deploy_confirm()


func _execute_deploy_confirm() -> void:
	_close_dungeon_deploy_popup()
	ready_for_next_phase.emit()
	if GlobalData.current_phase == GlobalData.GamePhase.TOWN:
		TimeManager.advance_phase()


# ==========================================
# 신설 탭: 훈련시설 (기초 훈련 · 승급 · 2번 액티브 스킬 전수)
# ==========================================
func _build_training_facility_tab() -> void:
	if _training_tab != null:
		return
	var tab_ctrl: TabContainer = get_node_or_null("%TownTabContainer") as TabContainer
	if tab_ctrl == null:
		return

	_training_tab = HBoxContainer.new()
	_training_tab.name = "훈련시설"
	(_training_tab as HBoxContainer).add_theme_constant_override("separation", 14)

	var left_panel := PanelContainer.new()
	left_panel.custom_minimum_size = Vector2(360, 0)
	left_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_panel.size_flags_stretch_ratio = 0.9
	left_panel.add_theme_stylebox_override("panel", AssetManager.make_panel_style(Color(0.09, 0.11, 0.17, 0.95), AssetManager.COL_BORDER, 8, 1, 12))
	_training_tab.add_child(left_panel)

	var left_vb := VBoxContainer.new()
	left_vb.add_theme_constant_override("separation", 8)
	left_panel.add_child(left_vb)

	var l_hdr := Label.new()
	l_hdr.add_theme_font_size_override("font_size", 15)
	l_hdr.modulate = AssetManager.COL_TEXT_GOLD
	l_hdr.text = "수강 영웅 선택 (제자)"
	left_vb.add_child(l_hdr)

	_trainee_list = ItemList.new()
	_trainee_list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_trainee_list.fixed_icon_size = Vector2i(28, 28)
	_trainee_list.item_selected.connect(_on_trainee_selected)
	left_vb.add_child(_trainee_list)

	var train_btn_hb := HBoxContainer.new()
	train_btn_hb.add_theme_constant_override("separation", 8)
	_training_levelup_btn = Button.new()
	_training_levelup_btn.custom_minimum_size = Vector2(0, 44)
	_training_levelup_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_training_levelup_btn.add_theme_font_size_override("font_size", 12)
	AssetManager.style_cta_button(_training_levelup_btn, "emerald", 6)
	_training_levelup_btn.pressed.connect(_on_training_levelup_pressed)
	train_btn_hb.add_child(_training_levelup_btn)

	_training_promote_btn = Button.new()
	_training_promote_btn.custom_minimum_size = Vector2(0, 44)
	_training_promote_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_training_promote_btn.add_theme_font_size_override("font_size", 12)
	AssetManager.style_cta_button(_training_promote_btn, "gold", 6)
	_training_promote_btn.pressed.connect(_on_training_promote_pressed)
	train_btn_hb.add_child(_training_promote_btn)
	left_vb.add_child(train_btn_hb)

	var right_panel := PanelContainer.new()
	right_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_panel.size_flags_stretch_ratio = 2.0
	right_panel.add_theme_stylebox_override("panel", AssetManager.make_panel_style(Color(0.09, 0.11, 0.17, 0.95), AssetManager.COL_BORDER_GOLD, 8, 1, 14))
	_training_tab.add_child(right_panel)

	var right_vb := VBoxContainer.new()
	right_vb.add_theme_constant_override("separation", 10)
	right_panel.add_child(right_vb)

	_trainee_header_label = Label.new()
	_trainee_header_label.add_theme_font_size_override("font_size", 16)
	_trainee_header_label.modulate = Color(0.95, 0.90, 0.72)
	_trainee_header_label.text = "훈련 영웅을 선택하세요"
	right_vb.add_child(_trainee_header_label)

	_trainee_apt_label = Label.new()
	_trainee_apt_label.add_theme_font_size_override("font_size", 12)
	_trainee_apt_label.modulate = Color(0.76, 0.92, 1.0)
	_trainee_apt_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	right_vb.add_child(_trainee_apt_label)

	var slots_box := PanelContainer.new()
	slots_box.add_theme_stylebox_override("panel", AssetManager.make_panel_style(Color(0.07, 0.09, 0.14, 0.92), Color(0.32, 0.44, 0.65, 0.75), 6, 1, 10))
	var slots_vb := VBoxContainer.new()
	slots_vb.add_theme_constant_override("separation", 4)
	slots_box.add_child(slots_vb)

	_trainee_s1_label = Label.new()
	_trainee_s1_label.add_theme_font_size_override("font_size", 13)
	_trainee_s1_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_trainee_s1_label.modulate = Color(0.82, 0.88, 0.96)
	slots_vb.add_child(_trainee_s1_label)

	_trainee_s2_label = Label.new()
	_trainee_s2_label.add_theme_font_size_override("font_size", 13)
	_trainee_s2_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_trainee_s2_label.modulate = Color(0.68, 0.96, 0.78)
	slots_vb.add_child(_trainee_s2_label)
	right_vb.add_child(slots_box)

	var mentor_hdr := Label.new()
	mentor_hdr.add_theme_font_size_override("font_size", 14)
	mentor_hdr.modulate = Color(0.75, 0.90, 1.0)
	mentor_hdr.text = "✦ 2번 액티브 스킬 전수 (다른 영웅에게 사사받기 — 골드 %d, 식량 %d, AP 1)" % [int(GlobalData.SKILL_TEACH_COST["gold"]), int(GlobalData.SKILL_TEACH_COST["food"])]
	right_vb.add_child(mentor_hdr)

	var sc := ScrollContainer.new()
	sc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	sc.follow_focus = false
	right_vb.add_child(sc)
	_mentor_skills_vbox = VBoxContainer.new()
	_mentor_skills_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_mentor_skills_vbox.add_theme_constant_override("separation", 8)
	sc.add_child(_mentor_skills_vbox)

	_training_status_label = Label.new()
	_training_status_label.add_theme_font_size_override("font_size", 13)
	_training_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	right_vb.add_child(_training_status_label)

	tab_ctrl.add_child(_training_tab)
	tab_ctrl.move_child(_training_tab, 1)


func _on_trainee_selected(index: int) -> void:
	if _trainee_list == null or index < 0 or index >= _trainee_list.item_count:
		return
	_selected_trainee_uid = int(_trainee_list.get_item_metadata(index))
	_selected_hero_uid = _selected_trainee_uid
	_refresh_training_facility_ui()


func _refresh_training_facility_ui() -> void:
	if _trainee_list == null or _mentor_skills_vbox == null:
		return
	var roster: Array[Dictionary] = GlobalData.hero_roster
	_trainee_list.clear()
	var sel_idx: int = -1
	if _selected_trainee_uid < 0 and _selected_hero_uid >= 0:
		_selected_trainee_uid = _selected_hero_uid
	for i in range(roster.size()):
		var h: Dictionary = roster[i]
		var uid: int = int(h.get("uid", -1))
		var r: String = DataManager.normalize_rarity(h.get("rarity", "N"))
		var lv: int = int(h.get("level", 1))
		var sub_c: String = str(h.get("sub_class", h.get("job_class", "")))
		var rules: Dictionary = DataManager.get_skill_slot_rules(r, bool(h.get("is_named", false)))
		var s2_state: String = "S2가능" if bool(rules["active2"]) else "SR↑해금"
		_trainee_list.add_item("[%s Lv.%d] %s (%s | %s)" % [r, lv, str(h.get("name", "")), sub_c, s2_state])
		_trainee_list.set_item_icon(i, AssetManager.get_hero_portrait(h))
		_trainee_list.set_item_metadata(i, uid)
		if uid == _selected_trainee_uid:
			sel_idx = i
	if sel_idx == -1 and not roster.is_empty():
		sel_idx = 0
		_selected_trainee_uid = int(roster[0].get("uid", -1))
	if sel_idx >= 0:
		_trainee_list.select(sel_idx)

	GlobalData.clear_children(_mentor_skills_vbox)

	var trainee: Dictionary = GlobalData.get_hero_by_uid(_selected_trainee_uid)
	if trainee.is_empty():
		_trainee_header_label.text = "훈련 가능한 영웅이 없습니다."
		if _trainee_apt_label != null:
			_trainee_apt_label.text = ""
		_trainee_s1_label.text = ""
		_trainee_s2_label.text = ""
		_training_levelup_btn.disabled = true
		_training_promote_btn.disabled = true
		return

	var tr_rarity: String = DataManager.normalize_rarity(trainee.get("rarity", "N"))
	var tr_lv: int = int(trainee.get("level", 1))
	var tr_sub: String = str(trainee.get("sub_class", trainee.get("job_class", "")))
	_trainee_header_label.text = "[%s · Lv.%d] %s (%s) — 영지 AP %d/%d" % [tr_rarity, tr_lv, str(trainee.get("name", "")), tr_sub, GlobalData.town_ap, GlobalData.get_daily_max_town_ap()]
	if _trainee_apt_label != null:
		_trainee_apt_label.text = "현재 적성치: %s  (레벨업·승급으로 적성치 상승!)" % GlobalData.format_hero_aptitudes_summary(trainee)
	_trainee_s1_label.text = "🔒 " + _format_skill_line("액티브 1 (고정 · 변경불가)", str(trainee.get("skill_id", "")), str(trainee.get("skill_description", "")))

	var t_rules: Dictionary = DataManager.get_skill_slot_rules(tr_rarity, bool(trainee.get("is_named", false)))
	var active2_unlocked: bool = bool(t_rules.get("active2", false))
	if active2_unlocked:
		var m_note: String = str(trainee.get("skill2_mentor", "")).strip_edges()
		var s2_lbl: String = "액티브 2 (전수 슬롯 · 스승: %s)" % m_note if not m_note.is_empty() else "액티브 2 (스승 전수 가능)"
		_trainee_s2_label.text = "✦ " + _format_skill_line(s2_lbl, str(trainee.get("skill2_id", "")))
		_trainee_s2_label.modulate = Color(0.62, 0.96, 0.78)
	else:
		var need_r_lv: int = DataManager.get_promotion_min_level("R")
		_trainee_s2_label.text = "🔒 액티브 2: [SR] 등급 이상 승급 시 개방됩니다. (R→SR 최소 Lv.%d)" % need_r_lv
		_trainee_s2_label.modulate = Color(1.0, 0.72, 0.42)

	var train_cost: Dictionary = _get_train_cost(trainee)
	var can_tr: bool = (not GlobalData.is_hero_critically_injured(trainee)) and GlobalData.can_train_today() and GlobalData.can_spend_town_ap(1) and GlobalData.can_afford(train_cost)
	_training_levelup_btn.text = "기초 훈련 Lv.%d→%d [AP 1]\n(식량 %d, 골드 %d)" % [tr_lv, tr_lv + 1, int(train_cost["food"]), int(train_cost["gold"])]
	_training_levelup_btn.disabled = not can_tr

	var prom: Dictionary = GlobalData.can_promote_hero(trainee)
	var next_r: String = str(prom.get("next_rarity", ""))
	if next_r.is_empty():
		_training_promote_btn.text = "최고 등급 (SSR)" if tr_rarity == "SSR" else "승급 상한 도달 (SR)"
		_training_promote_btn.disabled = true
		_training_promote_btn.tooltip_text = str(prom.get("reason", ""))
	else:
		var p_cost: Dictionary = prom.get("cost", {})
		var req_lv: int = int(prom.get("req_level", DataManager.get_promotion_min_level(tr_rarity)))
		var tr_act_lbl: String = "전직·승급" if tr_rarity == "N" else "기사 서임"
		_training_promote_btn.text = "%s %s→%s [Lv.%d+·AP1]\n(골드 %d, 자재 %d, 특식 %d)" % [
			tr_act_lbl, tr_rarity, next_r, req_lv,
			int(p_cost.get("gold", 0)), int(p_cost.get("materials", 0)), int(p_cost.get("fine_food", 0))
		]
		_training_promote_btn.disabled = not bool(prom.get("ok", false))
		_training_promote_btn.tooltip_text = str(prom.get("checks_text", str(prom.get("reason", ""))))

	var entries: Array[Dictionary] = GlobalData.get_teachable_skill_entries_for_trainee(_selected_trainee_uid)
	if entries.is_empty():
		var empty_lbl := Label.new()
		empty_lbl.text = "현재 다른 영웅이 전수해 줄 수 있는 새로운 액티브 스킬이 없습니다."
		_mentor_skills_vbox.add_child(empty_lbl)
		return

	var can_pay_teach: bool = GlobalData.can_spend_town_ap(1) and GlobalData.can_afford(GlobalData.SKILL_TEACH_COST) and not GlobalData.is_hero_critically_injured(trainee)
	for ent in entries:
		var mentor: Dictionary = ent["mentor"]
		var sk: Dictionary = ent["skill"]
		var sid: String = str(ent["skill_id"])
		var m_uid: int = int(ent["mentor_uid"])

		var card := PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.mouse_filter = Control.MOUSE_FILTER_STOP
		card.tooltip_text = "우클릭 · 더블클릭 · 길게 누르기 또는 [ⓘ] 클릭으로 스킬 상세 효과 확인"
		card.add_theme_stylebox_override("panel", AssetManager.make_panel_style(Color(0.11, 0.14, 0.21, 0.94), Color(0.32, 0.45, 0.65, 0.72), 6, 1, 8))
		var hb := HBoxContainer.new()
		hb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hb.add_theme_constant_override("separation", 8)
		card.add_child(hb)

		var m_box := VBoxContainer.new()
		m_box.custom_minimum_size = Vector2(70, 0)
		m_box.alignment = BoxContainer.ALIGNMENT_CENTER
		m_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var m_port := AssetManager.create_hero_portrait(mentor, Vector2(44, 44))
		m_port.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		m_port.mouse_filter = Control.MOUSE_FILTER_IGNORE
		m_box.add_child(m_port)
		var m_name := Label.new()
		m_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		m_name.mouse_filter = Control.MOUSE_FILTER_IGNORE
		m_name.add_theme_font_size_override("font_size", 11)
		m_name.text = str(ent["mentor_name"])
		m_box.add_child(m_name)
		hb.add_child(m_box)

		var info_vb := VBoxContainer.new()
		info_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info_vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var sk_title := Label.new()
		sk_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		sk_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		sk_title.mouse_filter = Control.MOUSE_FILTER_IGNORE
		sk_title.add_theme_font_size_override("font_size", 13)
		sk_title.modulate = AssetManager.COL_TEXT_GOLD
		var d_type: String = DataManager.get_skill_damage_type(sk)
		var m_cost: int = DataManager.get_skill_mana_cost(sk)
		sk_title.text = "%s [%s · MP %d | CD %.0f턴]  (스승 %s의 %s)" % [str(sk.get("name", sid)), d_type, m_cost, float(sk.get("cooldown", 1.0)), str(ent["mentor_name"]), str(ent["mentor_slot_label"])]
		info_vb.add_child(sk_title)

		var apt_chk: Dictionary = ent.get("aptitude_check", {"ok": true, "checks": [], "reason": ""})
		var can_learn: bool = bool(ent.get("can_learn", true))
		var apt_lbl := Label.new()
		apt_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		apt_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		apt_lbl.add_theme_font_size_override("font_size", 11)
		apt_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		var chk_arr: Array = apt_chk.get("checks", [])
		var apt_popup_lines: PackedStringArray = [
			"• 전수 스승: %s (%s)" % [str(ent["mentor_name"]), str(ent["mentor_slot_label"])],
			"• 전수 비용: 영지 AP 1 · 골드 %dG · 식량 %d" % [int(GlobalData.SKILL_TEACH_COST["gold"]), int(GlobalData.SKILL_TEACH_COST["food"])],
		]
		if chk_arr.is_empty():
			apt_lbl.text = "✔ 최소 적성 요구: 제한 없음 (전수 가능)"
			apt_lbl.modulate = Color(0.58, 0.94, 0.68)
			apt_popup_lines.append("• 요구 적성: 제한 없음 (전수 가능)")
		else:
			var req_parts: PackedStringArray = []
			for c in chk_arr:
				var ok_mark: String = "✔" if bool((c as Dictionary).get("met", false)) else "✖"
				req_parts.append("%s%s %d/%d" % [ok_mark, str((c as Dictionary).get("label", "")), int((c as Dictionary).get("current", 0)), int((c as Dictionary).get("required", 0))])
			apt_lbl.text = ("✔ 전수 가능 — 요구 적성: " if can_learn else "✖ 전수 불가 — ") + " · ".join(req_parts)
			apt_lbl.modulate = Color(0.58, 0.94, 0.68) if can_learn else Color(1.0, 0.48, 0.44)
			apt_popup_lines.append("• 요구 적성: " + " · ".join(req_parts))
		info_vb.add_child(apt_lbl)
		hb.add_child(info_vb)

		var mentor_sub: String = "스승 %s의 %s" % [str(ent["mentor_name"]), str(ent["mentor_slot_label"])]
		var inspect_sk_cb: Callable = func() -> void:
			GlobalData.show_skill_detail_popup(sk, mentor_sub, apt_popup_lines)
		GlobalData.bind_inspect_interaction(card, inspect_sk_cb)
		hb.add_child(GlobalData.create_inspect_icon_button(inspect_sk_cb))

		var teach_btn := Button.new()
		teach_btn.custom_minimum_size = Vector2(152, 44)
		teach_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		teach_btn.add_theme_font_size_override("font_size", 12)
		if not active2_unlocked:
			teach_btn.text = "SR↑ 승급 필요"
		elif not can_learn:
			teach_btn.text = "적성 부족 (전수불가)"
		else:
			teach_btn.text = "2번 액티브 전수\n(AP 1 · %dG · 식량%d)" % [int(GlobalData.SKILL_TEACH_COST["gold"]), int(GlobalData.SKILL_TEACH_COST["food"])]
		teach_btn.disabled = (not active2_unlocked) or (not can_learn) or (not can_pay_teach)
		AssetManager.style_cta_button(teach_btn, "azure" if (active2_unlocked and can_learn) else "slate", 6)
		teach_btn.tooltip_text = str(apt_chk.get("reason", ""))
		teach_btn.pressed.connect(_on_teach_skill_pressed.bind(m_uid, sid))
		hb.add_child(teach_btn)

		_mentor_skills_vbox.add_child(card)


func _on_training_levelup_pressed() -> void:
	_selected_hero_uid = _selected_trainee_uid
	_on_hero_train_pressed()
	if _training_status_label != null:
		_training_status_label.text = hero_action_status_label.text
		_training_status_label.modulate = hero_action_status_label.modulate
	_refresh_training_facility_ui()


func _on_training_promote_pressed() -> void:
	_selected_hero_uid = _selected_trainee_uid
	_on_hero_promote_pressed()
	if _training_status_label != null:
		_training_status_label.text = hero_action_status_label.text
		_training_status_label.modulate = hero_action_status_label.modulate
	_refresh_training_facility_ui()


func _on_teach_skill_pressed(mentor_uid: int, skill_id: String) -> void:
	var res: Dictionary = GlobalData.teach_hero_active2_skill(_selected_trainee_uid, mentor_uid, skill_id)
	if _training_status_label != null:
		if bool(res.get("ok", false)):
			_training_status_label.text = "★ 스킬 전수 완료! [%s]이(가) 스승 [%s]에게 [%s]을(를) 전수받아 2번 액티브에 장착했습니다." % [
				str(res.get("trainee_name", "")),
				str(res.get("mentor_name", "")),
				str(res.get("skill_name", "")),
			]
			_training_status_label.modulate = Color(0.55, 0.95, 0.65)
		else:
			_training_status_label.text = str(res.get("reason", "스킬 전수 실패"))
			_training_status_label.modulate = Color(1.0, 0.50, 0.45)
	_refresh_training_facility_ui()
