extends Control
## 캐릭터(영웅), 정책 이벤트, 조립식 스킬 외부 JSON 편집기 씬 컨트롤러
## - DataManager와 연동하여 data/heroes/, data/events/, data/skills.json을 편집·저장·삭제합니다.

const RANK_OPTIONS: Array[String] = ["전열", "중위", "후열"]
const ZONE_OPTIONS: Array[String] = ["성벽위", "성벽밖"]

const SCOPE_LABELS: Dictionary = {
	"SINGLE_FRONT": "단일 전열(SINGLE_FRONT)",
	"SINGLE_BACK": "단일 후열(SINGLE_BACK)",
	"ROW": "가로/전열 전체(ROW)",
	"COLUMN": "세로 1열 전체(COLUMN)",
	"CROSS": "십자 광역(CROSS)",
	"SQUARE_2X2": "2x2 사각 광역(SQUARE_2X2)",
	"ALL_ENEMIES": "적 전체(ALL_ENEMIES)",
	"AOE_SMALL": "소형 광역 폭발(AOE_SMALL)",
	"AOE_LARGE": "대형 광역 폭격(AOE_LARGE)",
	"SELF": "자신(SELF)",
	"SINGLE_ALLY": "아군 단일(SINGLE_ALLY)",
	"ALL_ALLIES": "아군 전체(ALL_ALLIES)",
}

@onready var data_root_label: Label = %DataRootLabel
@onready var reload_all_button: Button = %ReloadAllButton

# --- 1. 영웅 편집기 UI ---
@onready var hero_list: ItemList = %HeroList
@onready var hero_file_label: Label = %HeroFileLabel
@onready var hero_name_edit: LineEdit = %HeroNameEdit
@onready var hero_rarity_option: OptionButton = %HeroRarityOption
@onready var hero_named_check: CheckButton = %HeroNamedCheck
@onready var hero_named_source_option: OptionButton = %HeroNamedSourceOption
@onready var hero_named_title_edit: LineEdit = %HeroNamedTitleEdit
@onready var hero_sig_equip_option: OptionButton = %HeroSigEquipOption
@onready var hero_lore_edit: LineEdit = %HeroLoreEdit
@onready var hero_category_option: OptionButton = %HeroCategoryOption
@onready var hero_job_option: OptionButton = %HeroJobOption
@onready var hero_element_color_rect: ColorRect = %HeroElementColorRect
@onready var hero_element_option: OptionButton = %HeroElementOption
@onready var hero_def_spin: SpinBox = %HeroDefSpin
@onready var hero_hp_spin: SpinBox = %HeroHpSpin
@onready var hero_atk_spin: SpinBox = %HeroAtkSpin
@onready var hero_speed_spin: SpinBox = %HeroSpeedSpin
@onready var hero_heal_spin: SpinBox = %HeroHealSpin
@onready var hero_dmg_bonus_spin: SpinBox = %HeroDmgBonusSpin
@onready var hero_crit_rate_spin: SpinBox = %HeroCritRateSpin
@onready var hero_crit_dmg_spin: SpinBox = %HeroCritDmgSpin
@onready var hero_armor_pen_spin: SpinBox = %HeroArmorPenSpin
@onready var hero_final_mult_spin: SpinBox = %HeroFinalMultSpin
@onready var hero_skill_option: OptionButton = %HeroSkillOption
@onready var hero_skill2_option: OptionButton = %HeroSkill2Option
@onready var hero_ultimate_option: OptionButton = %HeroUltimateOption
@onready var hero_rank_option: OptionButton = %HeroRankOption
@onready var hero_zone_option: OptionButton = %HeroZoneOption
@onready var hero_skill_edit: TextEdit = %HeroSkillEdit
@onready var hero_status_label: Label = %HeroStatusLabel
@onready var hero_new_button: Button = %HeroNewButton
@onready var hero_save_button: Button = %HeroSaveButton
@onready var hero_delete_button: Button = %HeroDeleteButton

# --- 2. 정책 이벤트 편집기 UI ---
@onready var event_list: ItemList = %EventList
@onready var event_file_label: Label = %EventFileLabel
@onready var event_title_edit: LineEdit = %EventTitleEdit
@onready var event_category_option: OptionButton = %EventCategoryOption
@onready var event_min_stage_option: OptionButton = %EventMinStageOption
@onready var event_max_stage_option: OptionButton = %EventMaxStageOption
@onready var event_desc_edit: TextEdit = %EventDescEdit
@onready var opt_a_text_edit: LineEdit = %OptATextEdit
@onready var opt_a_food_spin: SpinBox = %OptAFoodSpin
@onready var opt_a_mat_spin: SpinBox = %OptAMatSpin
@onready var opt_a_morale_spin: SpinBox = %OptAMoraleSpin
@onready var opt_a_gold_spin: SpinBox = %OptAGoldSpin
@onready var opt_a_unrest_spin: SpinBox = %OptAUnrestSpin
@onready var opt_a_hero_option: OptionButton = %OptAHeroOption
@onready var opt_a_equip_option: OptionButton = %OptAEquipOption
@onready var opt_a_item_option: OptionButton = %OptAItemOption
@onready var opt_b_text_edit: LineEdit = %OptBTextEdit
@onready var opt_b_food_spin: SpinBox = %OptBFoodSpin
@onready var opt_b_mat_spin: SpinBox = %OptBMatSpin
@onready var opt_b_morale_spin: SpinBox = %OptBMoraleSpin
@onready var opt_b_gold_spin: SpinBox = %OptBGoldSpin
@onready var opt_b_unrest_spin: SpinBox = %OptBUnrestSpin
@onready var opt_b_hero_option: OptionButton = %OptBHeroOption
@onready var opt_b_equip_option: OptionButton = %OptBEquipOption
@onready var opt_b_item_option: OptionButton = %OptBItemOption
@onready var event_status_label: Label = %EventStatusLabel
@onready var event_new_button: Button = %EventNewButton
@onready var event_save_button: Button = %EventSaveButton
@onready var event_delete_button: Button = %EventDeleteButton

# --- 3. 스킬 편집기 UI ---
@onready var skill_list: ItemList = %SkillList
@onready var skill_id_label: Label = %SkillIdLabel
@onready var skill_name_edit: LineEdit = %SkillNameEdit
@onready var skill_cooldown_spin: SpinBox = %SkillCooldownSpin
@onready var skill_desc_edit: TextEdit = %SkillDescEdit
@onready var skill_effect_list: ItemList = %SkillEffectList
@onready var effect_type_option: OptionButton = %EffectTypeOption
@onready var effect_scope_option: OptionButton = %EffectScopeOption
@onready var effect_mult_spin: SpinBox = %EffectMultSpin
@onready var effect_duration_spin: SpinBox = %EffectDurationSpin
@onready var effect_bonus_crit_spin: SpinBox = %EffectBonusCritSpin
@onready var effect_bonus_pen_spin: SpinBox = %EffectBonusPenSpin
@onready var effect_add_button: Button = %EffectAddButton
@onready var effect_update_button: Button = %EffectUpdateButton
@onready var effect_remove_button: Button = %EffectRemoveButton
@onready var skill_status_label: Label = %SkillStatusLabel
@onready var skill_new_button: Button = %SkillNewButton
@onready var skill_save_button: Button = %SkillSaveButton
@onready var skill_delete_button: Button = %SkillDeleteButton

# --- 4. 장비 편집기 UI ---
@onready var equip_list: ItemList = %EquipList
@onready var equip_id_label: Label = %EquipIdLabel
@onready var equip_name_edit: LineEdit = %EquipNameEdit
@onready var equip_rarity_option: OptionButton = %EquipRarityOption
@onready var equip_slot_option: OptionButton = %EquipSlotOption
@onready var equip_classes_edit: LineEdit = %EquipClassesEdit
@onready var equip_exclusive_option: OptionButton = %EquipExclusiveOption
@onready var equip_passive_option: OptionButton = %EquipPassiveOption
@onready var equip_resonance_option: OptionButton = %EquipResonanceOption
@onready var equip_named_check: CheckButton = %EquipNamedCheck
@onready var equip_craftable_check: CheckButton = %EquipCraftableCheck
@onready var equip_named_title_edit: LineEdit = %EquipNamedTitleEdit
@onready var equip_hp_spin: SpinBox = %EquipHpSpin
@onready var equip_atk_spin: SpinBox = %EquipAtkSpin
@onready var equip_def_spin: SpinBox = %EquipDefSpin
@onready var equip_speed_spin: SpinBox = %EquipSpeedSpin
@onready var equip_dmg_bonus_spin: SpinBox = %EquipDmgBonusSpin
@onready var equip_crit_rate_spin: SpinBox = %EquipCritRateSpin
@onready var equip_crit_dmg_spin: SpinBox = %EquipCritDmgSpin
@onready var equip_armor_pen_spin: SpinBox = %EquipArmorPenSpin
@onready var equip_final_mult_spin: SpinBox = %EquipFinalMultSpin
@onready var equip_desc_edit: TextEdit = %EquipDescEdit
@onready var equip_status_label: Label = %EquipStatusLabel
@onready var equip_new_button: Button = %EquipNewButton
@onready var equip_save_button: Button = %EquipSaveButton
@onready var equip_delete_button: Button = %EquipDeleteButton

# --- 5. 직군·피로도 설정 UI ---
@onready var class_list: ItemList = %ClassList
@onready var class_id_label: Label = %ClassIdLabel
@onready var class_name_label: Label = %ClassNameLabel
@onready var class_move_fatigue_spin: SpinBox = %ClassMoveFatigueSpin
@onready var class_battle_fatigue_spin: SpinBox = %ClassBattleFatigueSpin
@onready var class_desc_edit: TextEdit = %ClassDescEdit
@onready var class_status_label: Label = %ClassStatusLabel
@onready var class_save_button: Button = %ClassSaveButton

# --- 6. 던전 이벤트(?) 편집기 UI ---
@onready var dungeon_event_list: ItemList = %DungeonEventList
@onready var dun_ev_id_label: Label = %DunEvIdLabel
@onready var dun_ev_title_edit: LineEdit = %DunEvTitleEdit
@onready var dun_ev_desc_edit: TextEdit = %DunEvDescEdit
@onready var dun_ev_choice_list: ItemList = %DunEvChoiceList
@onready var dun_ev_choice_label_edit: LineEdit = %DunEvChoiceLabelEdit
@onready var dun_ev_choice_result_edit: LineEdit = %DunEvChoiceResultEdit
@onready var dun_ev_cost_gold_spin: SpinBox = %DunEvCostGoldSpin
@onready var dun_ev_cost_food_spin: SpinBox = %DunEvCostFoodSpin
@onready var dun_ev_cost_mat_spin: SpinBox = %DunEvCostMatSpin
@onready var dun_ev_reward_gold_spin: SpinBox = %DunEvRewardGoldSpin
@onready var dun_ev_reward_food_spin: SpinBox = %DunEvRewardFoodSpin
@onready var dun_ev_reward_mat_spin: SpinBox = %DunEvRewardMatSpin
@onready var dun_ev_reward_morale_spin: SpinBox = %DunEvRewardMoraleSpin
@onready var dun_ev_reward_wall_hp_spin: SpinBox = %DunEvRewardWallHpSpin
@onready var dun_ev_reward_wall_atk_spin: SpinBox = %DunEvRewardWallAtkSpin
@onready var dun_ev_fatigue_delta_spin: SpinBox = %DunEvFatigueDeltaSpin
@onready var dun_ev_drop_equip_check: CheckButton = %DunEvDropEquipCheck
@onready var dun_ev_choice_add_button: Button = %DunEvChoiceAddButton
@onready var dun_ev_choice_update_button: Button = %DunEvChoiceUpdateButton
@onready var dun_ev_choice_remove_button: Button = %DunEvChoiceRemoveButton
@onready var dun_ev_status_label: Label = %DunEvStatusLabel
@onready var dun_ev_new_button: Button = %DunEvNewButton
@onready var dun_ev_save_button: Button = %DunEvSaveButton
@onready var dun_ev_delete_button: Button = %DunEvDeleteButton

# --- 7. 던전·드랍 테이블 편집기 UI ---
@onready var dungeon_list: ItemList = %DungeonList
@onready var dungeon_id_label: Label = %DungeonIdLabel
@onready var dungeon_name_edit: LineEdit = %DungeonNameEdit
@onready var dungeon_type_option: OptionButton = %DungeonTypeOption
@onready var dungeon_width_spin: SpinBox = %DungeonWidthSpin
@onready var dungeon_height_spin: SpinBox = %DungeonHeightSpin
@onready var dungeon_depth_spin: SpinBox = %DungeonDepthSpin
@onready var dungeon_desc_edit: TextEdit = %DungeonDescEdit
@onready var dungeon_drop_checks_vbox: VBoxContainer = %DungeonDropChecksVBox
@onready var dungeon_status_label: Label = %DungeonStatusLabel
@onready var dungeon_new_button: Button = %DungeonNewButton
@onready var dungeon_save_button: Button = %DungeonSaveButton
@onready var dungeon_delete_button: Button = %DungeonDeleteButton

# --- 8. 적 유닛 편집기 UI ---
@onready var enemy_list: ItemList = %EnemyList
@onready var enemy_id_label: Label = %EnemyIdLabel
@onready var enemy_name_edit: LineEdit = %EnemyNameEdit
@onready var enemy_element_option: OptionButton = %EnemyElementOption
@onready var enemy_type_option: OptionButton = %EnemyTypeOption
@onready var enemy_hp_spin: SpinBox = %EnemyHpSpin
@onready var enemy_atk_spin: SpinBox = %EnemyAtkSpin
@onready var enemy_def_spin: SpinBox = %EnemyDefSpin
@onready var enemy_spd_spin: SpinBox = %EnemySpdSpin
@onready var enemy_seasons_edit: LineEdit = %EnemySeasonsEdit
@onready var enemy_desc_edit: TextEdit = %EnemyDescEdit
@onready var enemy_passive_checks_vbox: VBoxContainer = %EnemyPassiveChecksVBox
@onready var enemy_active_checks_vbox: VBoxContainer = %EnemyActiveChecksVBox
@onready var enemy_status_label: Label = %EnemyStatusLabel
@onready var enemy_new_button: Button = %EnemyNewButton
@onready var enemy_save_button: Button = %EnemySaveButton
@onready var enemy_delete_button: Button = %EnemyDeleteButton

# --- 9. 커스텀 타워 편집기 UI ---
@onready var tower_list: ItemList = %TowerList
@onready var tower_id_label: Label = %TowerIdLabel
@onready var tower_name_edit: LineEdit = %TowerNameEdit
@onready var tower_element_option: OptionButton = %TowerElementOption
@onready var tower_scope_option: OptionButton = %TowerScopeOption
@onready var tower_atk_spin: SpinBox = %TowerAtkSpin
@onready var tower_interval_spin: SpinBox = %TowerIntervalSpin
@onready var tower_on_hit_option: OptionButton = %TowerOnHitOption
@onready var tower_cost_mat_spin: SpinBox = %TowerCostMatSpin
@onready var tower_cost_gold_spin: SpinBox = %TowerCostGoldSpin
@onready var tower_desc_edit: TextEdit = %TowerDescEdit
@onready var tower_status_label: Label = %TowerStatusLabel
@onready var tower_new_button: Button = %TowerNewButton
@onready var tower_save_button: Button = %TowerSaveButton
@onready var tower_delete_button: Button = %TowerDeleteButton

# --- 10. 소비 아이템 편집기 UI ---
@onready var item_list: ItemList = %ItemList
@onready var item_id_label: Label = %ItemIdLabel
@onready var item_name_edit: LineEdit = %ItemNameEdit
@onready var item_rarity_option: OptionButton = %ItemRarityOption
@onready var item_type_option: OptionButton = %ItemTypeOption
@onready var item_scope_option: OptionButton = %ItemScopeOption
@onready var item_power_spin: SpinBox = %ItemPowerSpin
@onready var item_duration_spin: SpinBox = %ItemDurationSpin
@onready var item_cost_gold_spin: SpinBox = %ItemCostGoldSpin
@onready var item_combat_check: CheckButton = %ItemCombatCheck
@onready var item_dungeon_check: CheckButton = %ItemDungeonCheck
@onready var item_desc_edit: TextEdit = %ItemDescEdit
@onready var item_status_label: Label = %ItemStatusLabel
@onready var item_new_button: Button = %ItemNewButton
@onready var item_save_button: Button = %ItemSaveButton
@onready var item_delete_button: Button = %ItemDeleteButton

var _selected_hero_path: String = ""
var _selected_event_path: String = ""
var _selected_skill_id: String = ""
var _selected_equip_id: String = ""
var _selected_class_id: String = ""
var _selected_dun_ev_id: String = ""
var _selected_dungeon_id: String = ""
var _selected_enemy_id: String = ""
var _selected_tower_id: String = ""
var _selected_item_id: String = ""
var _selected_research_id: String = ""
var _selected_story_path: String = ""
var _editing_effects: Array[Dictionary] = []
var _selected_effect_idx: int = -1
const STORY_OVERLAY_SCRIPT := preload("res://scripts/ui/StoryPlayerOverlay.gd")

var _editing_dun_choices: Array[Dictionary] = []
var _selected_dun_choice_idx: int = -1
var event_once_check: CheckButton = null
var event_story_option: OptionButton = null
var _story_list: ItemList = null
var _story_detail_text: TextEdit = null
var _story_preview_overlay: ColorRect = null
var _dungeon_drop_checkboxes: Dictionary = {} # eq_id -> CheckBox
var _enemy_passive_checkboxes: Dictionary = {} # skill_id -> CheckBox
var _enemy_active_checkboxes: Dictionary = {} # skill_id -> CheckBox

var _search_edits: Dictionary = {} # list_key -> LineEdit
var _list_title_labels: Dictionary = {} # list_key -> {label, base}

var hero_class_group_option: OptionButton = null
var hero_passive_option: OptionButton = null
var hero_lock_temp_check: CheckBox = null
var _hero_fixed_temp_checks: Dictionary = {} # temp_id -> CheckBox
var hero_portrait_path_edit: LineEdit = null
var hero_portrait_preview: TextureRect = null
var hero_ap_spin: SpinBox = null
var hero_max_mana_spin: SpinBox = null
var hero_mana_regen_spin: SpinBox = null
var hero_basic_type_option: OptionButton = null
var _hero_apt_spins: Dictionary = {} # apt_key -> SpinBox

var skill_damage_type_option: OptionButton = null
var skill_mana_cost_spin: SpinBox = null
var _skill_req_apt_spins: Dictionary = {} # apt_key -> SpinBox

var _ev_opt_extras: Dictionary = {} # "option_a"/"option_b"/"option_c" -> dict of extra controls
var _ev_opt_c_enable_check: CheckButton = null
var _ev_opt_c_panel: PanelContainer = null

var equip_heal_spin: SpinBox = null
var equip_ap_spin: SpinBox = null
var equip_max_mana_spin: SpinBox = null
var equip_mana_regen_spin: SpinBox = null

var class_vision_spin: SpinBox = null
var class_danger_sense_check: CheckBox = null
var class_sub_trait_edit: LineEdit = null
var class_sub_trait_label_edit: LineEdit = null
var class_portrait_path_edit: LineEdit = null
var class_portrait_preview: TextureRect = null
var class_base_mana_spin: SpinBox = null
var class_mana_regen_spin: SpinBox = null
var _class_apt_spins: Dictionary = {} # apt_key -> SpinBox
var _prom_n_spin: SpinBox = null
var _prom_r_spin: SpinBox = null
var _prom_sr_spin: SpinBox = null
var _portrait_file_dialog: FileDialog = null
var _portrait_target_edit: LineEdit = null
var _portrait_target_preview: TextureRect = null

var dun_ev_min_stage_option: OptionButton = null
var dun_ev_max_stage_option: OptionButton = null
var dun_ev_story_option: OptionButton = null
var dun_ev_cost_wood_spin: SpinBox = null
var dun_ev_cost_stone_spin: SpinBox = null
var dun_ev_reward_wood_spin: SpinBox = null
var dun_ev_reward_stone_spin: SpinBox = null
var dun_ev_reward_pop_spin: SpinBox = null
var dun_ev_reward_unrest_spin: SpinBox = null
var dun_ev_reward_atk_bonus_spin: SpinBox = null
var dun_ev_reward_hp_bonus_spin: SpinBox = null
var dun_ev_reward_item_option: OptionButton = null
var dun_ev_choice_story_option: OptionButton = null

var dungeon_diff_bonus_spin: SpinBox = null

var enemy_category_option: OptionButton = null
var enemy_archetype_option: OptionButton = null
var enemy_faction_option: OptionButton = null
var enemy_attack_interval_spin: SpinBox = null
var enemy_min_diff_spin: SpinBox = null
var enemy_max_diff_spin: SpinBox = null
var enemy_palette_check: CheckBox = null
var enemy_tint_edit: LineEdit = null
var enemy_ap_spin: SpinBox = null
var enemy_dmg_type_option: OptionButton = null
var enemy_scale_preview_label: Label = null
var enemy_palette_swap_button: Button = null

var tower_role_option: OptionButton = null
var tower_cost_wood_spin: SpinBox = null
var tower_cost_stone_spin: SpinBox = null
var tower_support_heal_spin: SpinBox = null
var tower_support_shield_spin: SpinBox = null
var tower_wall_repair_spin: SpinBox = null

var _item_defense_preview_label: Label = null

# --- 11. 연구 트리 편집기 UI ---
var _res_list: ItemList = null
var _res_id_label: Label = null
var _res_name_edit: LineEdit = null
var _res_days_spin: SpinBox = null
var _res_cost_gold_spin: SpinBox = null
var _res_cost_mat_spin: SpinBox = null
var _res_prereq_option: OptionButton = null
var _res_desc_edit: TextEdit = null
var _res_tower_checks: Dictionary = {}
var _res_equip_checks: Dictionary = {}
var _res_pb_spins: Dictionary = {}
var _res_status_label: Label = null
var _res_delete_button: Button = null

# --- 12. 스토리 스크립트 편집기 UI ---
var _story_id_edit: LineEdit = null
var _story_title_edit: LineEdit = null
var _story_trigger_type_option: OptionButton = null
var _story_trigger_season_option: OptionButton = null
var _story_trigger_year_spin: SpinBox = null
var _story_trigger_day_spin: SpinBox = null
var _story_play_once_check: CheckButton = null
var _story_status_label: Label = null
var _story_delete_button: Button = null


func _ready() -> void:
	_build_dynamic_hierarchy_and_enemy_controls()
	_setup_option_buttons()

	reload_all_button.pressed.connect(_on_reload_all_pressed)
	DataManager.data_reloaded.connect(_on_data_reloaded)

	hero_list.item_selected.connect(_on_hero_selected)
	hero_rarity_option.item_selected.connect(_on_hero_rarity_changed)
	hero_category_option.item_selected.connect(_on_hero_category_changed)
	hero_element_option.item_selected.connect(_on_hero_element_changed)
	hero_named_check.pressed.connect(_on_hero_named_pressed)
	hero_named_source_option.item_selected.connect(_on_hero_named_source_changed)
	hero_new_button.pressed.connect(_on_hero_new_pressed)
	hero_save_button.pressed.connect(_on_hero_save_pressed)
	hero_delete_button.pressed.connect(_on_hero_delete_pressed)

	event_list.item_selected.connect(_on_event_selected)
	event_new_button.pressed.connect(_on_event_new_pressed)
	event_save_button.pressed.connect(_on_event_save_pressed)
	event_delete_button.pressed.connect(_on_event_delete_pressed)

	skill_list.item_selected.connect(_on_skill_selected)
	skill_effect_list.item_selected.connect(_on_skill_effect_selected)
	effect_add_button.pressed.connect(_on_effect_add_pressed)
	effect_update_button.pressed.connect(_on_effect_update_pressed)
	effect_remove_button.pressed.connect(_on_effect_remove_pressed)
	skill_new_button.pressed.connect(_on_skill_new_pressed)
	skill_save_button.pressed.connect(_on_skill_save_pressed)
	skill_delete_button.pressed.connect(_on_skill_delete_pressed)

	equip_list.item_selected.connect(_on_equip_selected)
	equip_named_check.pressed.connect(_on_equip_named_pressed)
	equip_new_button.pressed.connect(_on_equip_new_pressed)
	equip_save_button.pressed.connect(_on_equip_save_pressed)
	equip_delete_button.pressed.connect(_on_equip_delete_pressed)

	class_list.item_selected.connect(_on_class_selected)
	class_save_button.pressed.connect(_on_class_save_pressed)

	dungeon_event_list.item_selected.connect(_on_dun_ev_selected)
	dun_ev_choice_list.item_selected.connect(_on_dun_choice_selected)
	dun_ev_choice_add_button.pressed.connect(_on_dun_choice_add_pressed)
	dun_ev_choice_update_button.pressed.connect(_on_dun_choice_update_pressed)
	dun_ev_choice_remove_button.pressed.connect(_on_dun_choice_remove_pressed)
	dun_ev_new_button.pressed.connect(_on_dun_ev_new_pressed)
	dun_ev_save_button.pressed.connect(_on_dun_ev_save_pressed)
	dun_ev_delete_button.pressed.connect(_on_dun_ev_delete_pressed)

	dungeon_list.item_selected.connect(_on_dungeon_selected)
	dungeon_new_button.pressed.connect(_on_dungeon_new_pressed)
	dungeon_save_button.pressed.connect(_on_dungeon_save_pressed)
	dungeon_delete_button.pressed.connect(_on_dungeon_delete_pressed)

	enemy_list.item_selected.connect(_on_enemy_selected)
	enemy_new_button.pressed.connect(_on_enemy_new_pressed)
	enemy_save_button.pressed.connect(_on_enemy_save_pressed)
	enemy_delete_button.pressed.connect(_on_enemy_delete_pressed)

	tower_list.item_selected.connect(_on_tower_selected)
	tower_new_button.pressed.connect(_on_tower_new_pressed)
	tower_save_button.pressed.connect(_on_tower_save_pressed)
	tower_delete_button.pressed.connect(_on_tower_delete_pressed)

	item_list.item_selected.connect(_on_item_selected)
	item_new_button.pressed.connect(_on_item_new_pressed)
	item_save_button.pressed.connect(_on_item_save_pressed)
	item_delete_button.pressed.connect(_on_item_delete_pressed)

	data_root_label.text = "모딩 데이터 경로: %s" % DataManager.get_data_root_path()
	_refresh_lists()
	_clear_hero_form()
	_clear_event_form()
	_clear_skill_form()
	_clear_equip_form()
	_clear_class_form()
	_clear_dun_ev_form()
	_clear_dungeon_form()
	_clear_enemy_form()
	_clear_tower_form()
	_clear_item_form()
	_clear_research_form()
	_clear_story_form()


func _set_editor_status(lbl: Label, msg: String, is_ok: bool = true) -> void:
	if lbl == null:
		return
	lbl.text = msg
	lbl.modulate = Color(0.55, 0.96, 0.65) if is_ok else Color(1.0, 0.48, 0.44)


func _make_spin(min_v: float, max_v: float, step_v: float, init_v: float = 0.0) -> SpinBox:
	var sp := SpinBox.new()
	sp.min_value = min_v
	sp.max_value = max_v
	sp.step = step_v
	sp.value = init_v
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return sp


func _add_labeled_control(parent: GridContainer, label_txt: String, ctrl: Control) -> void:
	var lbl := Label.new()
	lbl.text = label_txt
	parent.add_child(lbl)
	parent.add_child(ctrl)


func _setup_option_buttons() -> void:
	hero_rarity_option.clear()
	for r in DataManager.RARITIES:
		hero_rarity_option.add_item(r)

	hero_named_source_option.clear()
	for i in range(DataManager.NAMED_SOURCES.size()):
		var src_id: String = DataManager.NAMED_SOURCES[i]
		hero_named_source_option.add_item(DataManager.get_named_source_label(src_id))
		hero_named_source_option.set_item_metadata(i, src_id)

	hero_category_option.clear()
	for cat in DataManager.ROLE_CATEGORIES:
		hero_category_option.add_item(cat)
	_populate_job_options(DataManager.ROLE_CATEGORIES[0])

	_populate_element_options()
	_populate_hero_skill_options()

	hero_rank_option.clear()
	for r in RANK_OPTIONS:
		hero_rank_option.add_item(r)

	hero_zone_option.clear()
	for z in ZONE_OPTIONS:
		hero_zone_option.add_item(z)

	effect_type_option.clear()
	for i in range(DataManager.EFFECT_TYPES.size()):
		var eid: String = DataManager.EFFECT_TYPES[i]
		effect_type_option.add_item("%s (%s)" % [StatusEffectManager.get_effect_label(eid), eid])
		effect_type_option.set_item_metadata(i, eid)

	effect_scope_option.clear()
	for i in range(DataManager.TARGET_SCOPES.size()):
		var sid: String = DataManager.TARGET_SCOPES[i]
		effect_scope_option.add_item(SCOPE_LABELS.get(sid, sid))
		effect_scope_option.set_item_metadata(i, sid)

	equip_rarity_option.clear()
	for r in DataManager.RARITIES:
		equip_rarity_option.add_item(r)

	equip_slot_option.clear()
	for i in range(DataManager.SLOT_TYPES.size()):
		var st: String = DataManager.SLOT_TYPES[i]
		equip_slot_option.add_item("%s (%s)" % [DataManager.get_slot_label(st), st])
		equip_slot_option.set_item_metadata(i, st)

	dungeon_type_option.clear()
	var d_type_labels := {"FIELD_GRID": "대형 외곽 그리드 (FIELD_GRID)", "MINI_ROGUE": "분기형 미니 던전 (MINI_ROGUE)"}
	for i in range(DataManager.DUNGEON_TYPES.size()):
		var dt: String = DataManager.DUNGEON_TYPES[i]
		dungeon_type_option.add_item(str(d_type_labels.get(dt, dt)))
		dungeon_type_option.set_item_metadata(i, dt)

	enemy_type_option.clear()
	for et in DataManager.ENEMY_TYPES:
		enemy_type_option.add_item(et)

	if enemy_category_option != null:
		enemy_category_option.clear()
		for i in range(DataManager.ENEMY_CATEGORIES.size()):
			var cat_id: String = DataManager.ENEMY_CATEGORIES[i]
			enemy_category_option.add_item(str(DataManager.ENEMY_CATEGORY_LABELS.get(cat_id, cat_id)))
			enemy_category_option.set_item_metadata(i, cat_id)
		_populate_enemy_archetype_options(DataManager.ENEMY_CATEGORIES[0])

	tower_scope_option.clear()
	for i in range(DataManager.TOWER_SCOPES.size()):
		var ts: String = DataManager.TOWER_SCOPES[i]
		tower_scope_option.add_item(SCOPE_LABELS.get(ts, ts))
		tower_scope_option.set_item_metadata(i, ts)

	item_rarity_option.clear()
	for r in DataManager.RARITIES:
		item_rarity_option.add_item(r)

	item_type_option.clear()
	for i in range(DataManager.ITEM_TYPES.size()):
		var it: String = DataManager.ITEM_TYPES[i]
		item_type_option.add_item(DataManager.get_item_type_label(it))
		item_type_option.set_item_metadata(i, it)

	item_scope_option.clear()
	for i in range(DataManager.ITEM_SCOPES.size()):
		var sc: String = DataManager.ITEM_SCOPES[i]
		item_scope_option.add_item(SCOPE_LABELS.get(sc, sc))
		item_scope_option.set_item_metadata(i, sc)

	event_category_option.clear()
	for i in range(DataManager.EVENT_CATEGORIES.size()):
		var cid: String = DataManager.EVENT_CATEGORIES[i]
		event_category_option.add_item(DataManager.EVENT_CATEGORY_LABELS.get(cid, cid))
		event_category_option.set_item_metadata(i, cid)

	event_min_stage_option.clear()
	event_max_stage_option.clear()
	for s in range(1, 7):
		var lbl: String = TimeManager.get_event_stage_label(s)
		event_min_stage_option.add_item(lbl)
		event_min_stage_option.set_item_metadata(s - 1, s)
		event_max_stage_option.add_item(lbl)
		event_max_stage_option.set_item_metadata(s - 1, s)

	_populate_element_dropdown(enemy_element_option, "")
	_populate_element_dropdown(tower_element_option, "")
	_populate_skill_dropdown(tower_on_hit_option, "")
	if hero_passive_option != null:
		_populate_skill_dropdown(hero_passive_option, "")
	_populate_hero_sig_equip_options("")
	_populate_equip_reference_options()
	_populate_event_reward_options()
	for ok in _ev_opt_extras:
		var st_opt: OptionButton = _ev_opt_extras[ok].get("story")
		if st_opt != null:
			_populate_story_dropdown(st_opt, "")
	if dun_ev_story_option != null:
		_populate_story_dropdown(dun_ev_story_option, "")
	if dun_ev_choice_story_option != null:
		_populate_story_dropdown(dun_ev_choice_story_option, "")
	if dun_ev_reward_item_option != null:
		_populate_item_dropdown(dun_ev_reward_item_option, "")


func _populate_event_reward_options(
	sel_a_hero: String = "",
	sel_a_equip: String = "",
	sel_a_item: String = "",
	sel_b_hero: String = "",
	sel_b_equip: String = "",
	sel_b_item: String = "",
	sel_c_hero: String = "",
	sel_c_equip: String = "",
	sel_c_item: String = ""
) -> void:
	_populate_hero_dropdown(opt_a_hero_option, sel_a_hero)
	_populate_hero_dropdown(opt_b_hero_option, sel_b_hero)
	_populate_equip_dropdown(opt_a_equip_option, sel_a_equip)
	_populate_equip_dropdown(opt_b_equip_option, sel_b_equip)
	_populate_item_dropdown(opt_a_item_option, sel_a_item)
	_populate_item_dropdown(opt_b_item_option, sel_b_item)
	if _ev_opt_extras.has("option_c"):
		var ex_c: Dictionary = _ev_opt_extras["option_c"]
		if ex_c.get("hero") != null:
			_populate_hero_dropdown(ex_c["hero"], sel_c_hero)
		if ex_c.get("equip") != null:
			_populate_equip_dropdown(ex_c["equip"], sel_c_equip)
		if ex_c.get("item") != null:
			_populate_item_dropdown(ex_c["item"], sel_c_item)


func _populate_hero_dropdown(opt_btn: OptionButton, select_hero_id: String = "") -> void:
	opt_btn.clear()
	opt_btn.add_item("(없음)")
	opt_btn.set_item_metadata(0, "")
	var sel: int = 0
	for i in range(DataManager.heroes.size()):
		var h: Dictionary = DataManager.heroes[i]
		var hid: String = str(h.get("id", ""))
		var idx: int = i + 1
		var tag: String = "★" if bool(h.get("is_named", false)) else ""
		opt_btn.add_item("%s[%s] %s (%s)" % [tag, DataManager.normalize_rarity(h.get("rarity", "N")), str(h.get("name", hid)), hid])
		opt_btn.set_item_metadata(idx, hid)
		if not select_hero_id.is_empty() and hid == select_hero_id:
			sel = idx
	opt_btn.select(sel)


func _populate_equip_dropdown(opt_btn: OptionButton, select_equip_id: String = "") -> void:
	opt_btn.clear()
	opt_btn.add_item("(없음)")
	opt_btn.set_item_metadata(0, "")
	var sel: int = 0
	for i in range(DataManager.equipments.size()):
		var eq: Dictionary = DataManager.equipments[i]
		var eid: String = str(eq.get("id", ""))
		var idx: int = i + 1
		var tag: String = "★" if bool(eq.get("is_named", false)) else ""
		opt_btn.add_item("%s[%s] %s (%s)" % [tag, DataManager.normalize_rarity(eq.get("rarity", "N")), str(eq.get("name", eid)), eid])
		opt_btn.set_item_metadata(idx, eid)
		if not select_equip_id.is_empty() and eid == select_equip_id:
			sel = idx
	opt_btn.select(sel)


func _populate_item_dropdown(opt_btn: OptionButton, select_item_id: String = "") -> void:
	opt_btn.clear()
	opt_btn.add_item("(없음)")
	opt_btn.set_item_metadata(0, "")
	var sel: int = 0
	for i in range(DataManager.items.size()):
		var it: Dictionary = DataManager.items[i]
		var iid: String = str(it.get("id", ""))
		var idx: int = i + 1
		opt_btn.add_item("[%s] %s (%s)" % [DataManager.normalize_rarity(it.get("rarity", "N")), str(it.get("name", iid)), iid])
		opt_btn.set_item_metadata(idx, iid)
		if not select_item_id.is_empty() and iid == select_item_id:
			sel = idx
	opt_btn.select(sel)


func _populate_element_options(select_element_id: String = "") -> void:
	var target_id: String = select_element_id
	if target_id.is_empty() and hero_element_option.item_count > 0 and hero_element_option.selected >= 0:
		target_id = str(hero_element_option.get_item_metadata(hero_element_option.selected))

	hero_element_option.clear()
	var selected_idx: int = 0
	for i in range(DataManager.elements.size()):
		var elem: Dictionary = DataManager.elements[i]
		var e_id: String = str(elem["id"])
		var e_name: String = str(elem["name"])
		hero_element_option.add_item("%s (%s)" % [e_name, e_id])
		hero_element_option.set_item_metadata(i, e_id)
		if not target_id.is_empty() and e_id == target_id:
			selected_idx = i

	if hero_element_option.item_count > 0:
		hero_element_option.select(selected_idx)
		_update_element_color_preview()
	else:
		hero_element_color_rect.color = Color.WHITE


func _populate_skill_dropdown(option_btn: OptionButton, select_skill_id: String = "") -> void:
	var target_id: String = select_skill_id
	if target_id.is_empty() and option_btn.item_count > 0 and option_btn.selected >= 0:
		target_id = str(option_btn.get_item_metadata(option_btn.selected))

	option_btn.clear()
	option_btn.add_item("(없음)")
	option_btn.set_item_metadata(0, "")
	var selected_idx: int = 0
	for i in range(DataManager.skills.size()):
		var s: Dictionary = DataManager.skills[i]
		var s_id: String = str(s["id"])
		var idx: int = i + 1
		option_btn.add_item("%s (%s)" % [s["name"], s_id])
		option_btn.set_item_metadata(idx, s_id)
		if not target_id.is_empty() and s_id == target_id:
			selected_idx = idx
	option_btn.select(selected_idx)


func _populate_hero_skill_options(select_skill1: String = "", select_skill2: String = "", select_ult: String = "") -> void:
	_populate_skill_dropdown(hero_skill_option, select_skill1)
	_populate_skill_dropdown(hero_skill2_option, select_skill2)
	_populate_skill_dropdown(hero_ultimate_option, select_ult)
	_update_skill_slots_by_rarity()


func _populate_hero_sig_equip_options(select_eq_id: String = "") -> void:
	var target_id: String = select_eq_id
	if target_id.is_empty() and hero_sig_equip_option.item_count > 0 and hero_sig_equip_option.selected >= 0:
		target_id = str(hero_sig_equip_option.get_item_metadata(hero_sig_equip_option.selected))

	hero_sig_equip_option.clear()
	hero_sig_equip_option.add_item("(없음)")
	hero_sig_equip_option.set_item_metadata(0, "")
	var sel: int = 0
	for i in range(DataManager.equipments.size()):
		var eq: Dictionary = DataManager.equipments[i]
		var eid: String = str(eq.get("id", ""))
		var idx: int = i + 1
		hero_sig_equip_option.add_item("%s (%s)" % [str(eq.get("name", eid)), eid])
		hero_sig_equip_option.set_item_metadata(idx, eid)
		if not target_id.is_empty() and eid == target_id:
			sel = idx
	hero_sig_equip_option.select(sel)


func _populate_equip_reference_options(select_hero_id: String = "", select_passive_id: String = "", select_res_id: String = "") -> void:
	var target_hero: String = select_hero_id
	if target_hero.is_empty() and equip_exclusive_option.item_count > 0 and equip_exclusive_option.selected >= 0:
		target_hero = str(equip_exclusive_option.get_item_metadata(equip_exclusive_option.selected))

	equip_exclusive_option.clear()
	equip_exclusive_option.add_item("(없음 - 일반 공용/직업 장비)")
	equip_exclusive_option.set_item_metadata(0, "")
	var sel_h: int = 0
	for i in range(DataManager.heroes.size()):
		var h: Dictionary = DataManager.heroes[i]
		var hid: String = str(h.get("id", ""))
		var idx: int = i + 1
		equip_exclusive_option.add_item("%s (%s)" % [str(h.get("name", hid)), hid])
		equip_exclusive_option.set_item_metadata(idx, hid)
		if not target_hero.is_empty() and hid == target_hero:
			sel_h = idx
	equip_exclusive_option.select(sel_h)

	_populate_skill_dropdown(equip_passive_option, select_passive_id)
	_populate_skill_dropdown(equip_resonance_option, select_res_id)


func _on_hero_rarity_changed(_index: int) -> void:
	_update_skill_slots_by_rarity()


func _get_selected_rarity() -> String:
	if hero_rarity_option.item_count == 0 or hero_rarity_option.selected < 0:
		return "N"
	return str(hero_rarity_option.get_item_text(hero_rarity_option.selected))


func _update_skill_slots_by_rarity() -> void:
	var rules: Dictionary = DataManager.get_skill_slot_rules(_get_selected_rarity())
	hero_skill_option.disabled = not bool(rules["active1"])
	hero_skill2_option.disabled = not bool(rules["active2"])
	hero_ultimate_option.disabled = not bool(rules["ultimate"])


func _on_hero_element_changed(_index: int) -> void:
	_update_element_color_preview()


func _update_element_color_preview() -> void:
	hero_element_color_rect.color = DataManager.get_element_color(_get_selected_element_id())


func _on_hero_named_pressed() -> void:
	if hero_named_check.button_pressed:
		if hero_named_source_option.selected <= 0:
			hero_named_source_option.select(2)
		if hero_lock_temp_check != null:
			hero_lock_temp_check.button_pressed = true
	else:
		hero_named_source_option.select(0)


func _on_hero_named_source_changed(index: int) -> void:
	hero_named_check.button_pressed = (index > 0)


func _on_equip_named_pressed() -> void:
	equip_craftable_check.button_pressed = not equip_named_check.button_pressed


func _get_selected_element_id() -> String:
	if hero_element_option.item_count == 0 or hero_element_option.selected < 0:
		return "FIRE"
	return str(hero_element_option.get_item_metadata(hero_element_option.selected))


func _get_selected_dropdown_skill_id(option_btn: OptionButton) -> String:
	if option_btn.item_count == 0 or option_btn.selected < 0:
		return ""
	return str(option_btn.get_item_metadata(option_btn.selected))


func _populate_element_dropdown(opt: OptionButton, select_element_id: String = "") -> void:
	var target_id: String = select_element_id
	if target_id.is_empty() and opt.item_count > 0 and opt.selected >= 0:
		target_id = str(opt.get_item_metadata(opt.selected))
	opt.clear()
	var sel: int = 0
	for i in range(DataManager.elements.size()):
		var elem: Dictionary = DataManager.elements[i]
		var eid: String = str(elem["id"])
		opt.add_item("%s (%s)" % [str(elem["name"]), eid])
		opt.set_item_metadata(i, eid)
		if not target_id.is_empty() and eid == target_id:
			sel = i
	if opt.item_count > 0:
		opt.select(sel)


func _on_data_reloaded() -> void:
	_populate_element_options(_get_selected_element_id())
	_populate_element_dropdown(enemy_element_option, _get_selected_dropdown_skill_id(enemy_element_option))
	_populate_element_dropdown(tower_element_option, _get_selected_dropdown_skill_id(tower_element_option))
	_populate_skill_dropdown(tower_on_hit_option, _get_selected_dropdown_skill_id(tower_on_hit_option))
	_populate_hero_skill_options(
		_get_selected_dropdown_skill_id(hero_skill_option),
		_get_selected_dropdown_skill_id(hero_skill2_option),
		_get_selected_dropdown_skill_id(hero_ultimate_option)
	)
	if hero_passive_option != null:
		_populate_skill_dropdown(hero_passive_option, _get_selected_dropdown_skill_id(hero_passive_option))
	_populate_hero_sig_equip_options(_get_selected_dropdown_skill_id(hero_sig_equip_option))
	_populate_equip_reference_options(
		_get_selected_dropdown_skill_id(equip_exclusive_option),
		_get_selected_dropdown_skill_id(equip_passive_option),
		_get_selected_dropdown_skill_id(equip_resonance_option)
	)
	_populate_event_reward_options(
		_get_selected_dropdown_skill_id(opt_a_hero_option),
		_get_selected_dropdown_skill_id(opt_a_equip_option),
		_get_selected_dropdown_skill_id(opt_a_item_option),
		_get_selected_dropdown_skill_id(opt_b_hero_option),
		_get_selected_dropdown_skill_id(opt_b_equip_option),
		_get_selected_dropdown_skill_id(opt_b_item_option)
	)
	if _ev_opt_extras.has("option_c"):
		var ex_c: Dictionary = _ev_opt_extras["option_c"]
		_populate_hero_dropdown(ex_c["hero"], _get_selected_dropdown_skill_id(ex_c["hero"]))
		_populate_equip_dropdown(ex_c["equip"], _get_selected_dropdown_skill_id(ex_c["equip"]))
		_populate_item_dropdown(ex_c["item"], _get_selected_dropdown_skill_id(ex_c["item"]))
	for ok in _ev_opt_extras:
		var st_opt: OptionButton = _ev_opt_extras[ok].get("story")
		if st_opt != null:
			_populate_story_dropdown(st_opt, _get_selected_dropdown_skill_id(st_opt))
	_populate_event_story_options(_get_selected_dropdown_skill_id(event_story_option) if event_story_option != null else "")
	if dun_ev_story_option != null:
		_populate_story_dropdown(dun_ev_story_option, _get_selected_dropdown_skill_id(dun_ev_story_option))
	if dun_ev_choice_story_option != null:
		_populate_story_dropdown(dun_ev_choice_story_option, _get_selected_dropdown_skill_id(dun_ev_choice_story_option))
	if dun_ev_reward_item_option != null:
		_populate_item_dropdown(dun_ev_reward_item_option, _get_selected_dropdown_skill_id(dun_ev_reward_item_option))
	if _res_prereq_option != null:
		_populate_research_prereq_options(_get_selected_dropdown_skill_id(_res_prereq_option))
	_refresh_lists()


func _build_dynamic_hierarchy_and_enemy_controls() -> void:
	_polish_editor_layout()
	_enhance_hero_tab()
	_enhance_event_tab()
	_enhance_skill_tab()
	_enhance_equip_tab()
	_enhance_class_tab()
	_enhance_dungeon_event_tab()
	_enhance_dungeon_tab()
	_enhance_enemy_tab()
	_enhance_tower_tab()
	_enhance_item_tab()

	var tab_ctrl: Node = event_list.get_parent()
	while tab_ctrl != null and not (tab_ctrl is TabContainer):
		tab_ctrl = tab_ctrl.get_parent()
	if tab_ctrl is TabContainer:
		_build_research_tab(tab_ctrl as TabContainer)
		_build_story_tab(tab_ctrl as TabContainer)

	_attach_all_search_bars()
	_story_preview_overlay = STORY_OVERLAY_SCRIPT.new()
	add_child(_story_preview_overlay)


func _polish_editor_layout() -> void:
	AssetManager.style_cta_button(reload_all_button, "azure", 6)
	var btn_styles: Array[Array] = [
		[hero_new_button, "slate"], [hero_save_button, "emerald"], [hero_delete_button, "crimson"],
		[event_new_button, "slate"], [event_save_button, "emerald"], [event_delete_button, "crimson"],
		[skill_new_button, "slate"], [skill_save_button, "emerald"], [skill_delete_button, "crimson"],
		[equip_new_button, "slate"], [equip_save_button, "emerald"], [equip_delete_button, "crimson"],
		[class_save_button, "emerald"],
		[dun_ev_new_button, "slate"], [dun_ev_save_button, "emerald"], [dun_ev_delete_button, "crimson"],
		[dungeon_new_button, "slate"], [dungeon_save_button, "emerald"], [dungeon_delete_button, "crimson"],
		[enemy_new_button, "slate"], [enemy_save_button, "emerald"], [enemy_delete_button, "crimson"],
		[tower_new_button, "slate"], [tower_save_button, "emerald"], [tower_delete_button, "crimson"],
		[item_new_button, "slate"], [item_save_button, "emerald"], [item_delete_button, "crimson"],
	]
	for pair in btn_styles:
		var b: Button = pair[0] as Button
		if b != null:
			AssetManager.style_cta_button(b, str(pair[1]), 6)

	var dup_specs: Array[Array] = [
		[hero_new_button, _on_hero_duplicate_pressed],
		[event_new_button, _on_event_duplicate_pressed],
		[skill_new_button, _on_skill_duplicate_pressed],
		[equip_new_button, _on_equip_duplicate_pressed],
		[dun_ev_new_button, _on_dun_ev_duplicate_pressed],
		[dungeon_new_button, _on_dungeon_duplicate_pressed],
		[enemy_new_button, _on_enemy_duplicate_pressed],
		[tower_new_button, _on_tower_duplicate_pressed],
		[item_new_button, _on_item_duplicate_pressed],
	]
	for spec in dup_specs:
		var anchor_btn: Button = spec[0] as Button
		if anchor_btn != null and anchor_btn.get_parent() != null:
			var dup_btn := Button.new()
			dup_btn.text = "현재 항목 복제"
			AssetManager.style_cta_button(dup_btn, "gold", 6)
			dup_btn.pressed.connect(spec[1] as Callable)
			anchor_btn.get_parent().add_child(dup_btn)
			anchor_btn.get_parent().move_child(dup_btn, anchor_btn.get_index() + 1)

	for raw_list in [hero_list, event_list, skill_list, equip_list, class_list, dungeon_event_list, dungeon_list, enemy_list, tower_list, item_list]:
		var list_ctrl: ItemList = raw_list as ItemList
		if list_ctrl == null:
			continue
		var left_box: Node = list_ctrl.get_parent()
		if left_box is Control:
			(left_box as Control).custom_minimum_size.x = 320


func _attach_search_filter(key: String, list_ctrl: ItemList) -> void:
	if list_ctrl == null:
		return
	var left_vb := list_ctrl.get_parent()
	if left_vb == null:
		return
	for child in left_vb.get_children():
		if child is Label:
			_list_title_labels[key] = {"label": child, "base": (child as Label).text}
			break
	var search := LineEdit.new()
	search.name = "Search_" + key
	search.placeholder_text = "검색 필터 (이름/ID/태그)..."
	search.clear_button_enabled = true
	search.text_changed.connect(func(_t: String) -> void: _refresh_lists())
	left_vb.add_child(search)
	left_vb.move_child(search, list_ctrl.get_index())
	_search_edits[key] = search


func _attach_all_search_bars() -> void:
	_attach_search_filter("hero", hero_list)
	_attach_search_filter("event", event_list)
	_attach_search_filter("skill", skill_list)
	_attach_search_filter("equip", equip_list)
	_attach_search_filter("class", class_list)
	_attach_search_filter("dun_ev", dungeon_event_list)
	_attach_search_filter("dungeon", dungeon_list)
	_attach_search_filter("enemy", enemy_list)
	_attach_search_filter("tower", tower_list)
	_attach_search_filter("item", item_list)
	if _res_list != null:
		_attach_search_filter("research", _res_list)
	if _story_list != null:
		_attach_search_filter("story", _story_list)


func _get_search_query(key: String) -> String:
	var le: LineEdit = _search_edits.get(key) as LineEdit
	return le.text.strip_edges().to_lower() if le != null else ""


func _update_list_count_title(key: String, shown: int, total: int) -> void:
	if not _list_title_labels.has(key):
		return
	var entry: Dictionary = _list_title_labels[key]
	var lbl: Label = entry["label"] as Label
	if lbl != null:
		lbl.text = "%s (%d/%d)" % [str(entry["base"]), shown, total]


func _enhance_hero_tab() -> void:
	var job_parent := hero_job_option.get_parent()
	if job_parent != null:
		hero_class_group_option = OptionButton.new()
		hero_class_group_option.name = "HeroClassGroupOption"
		hero_class_group_option.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var job_idx: int = hero_job_option.get_index()
		if job_parent is GridContainer:
			var cg_lbl := Label.new()
			cg_lbl.text = "8대 병과:"
			var insert_at: int = maxi(0, job_idx - 1)
			job_parent.add_child(cg_lbl)
			job_parent.move_child(cg_lbl, insert_at)
			job_parent.add_child(hero_class_group_option)
			job_parent.move_child(hero_class_group_option, insert_at + 1)
		else:
			job_parent.add_child(hero_class_group_option)
			job_parent.move_child(hero_class_group_option, job_idx)
		hero_class_group_option.item_selected.connect(_on_hero_class_group_changed)

	var form_vbox := hero_skill_edit.get_parent()
	if form_vbox != null:
		var pas_row := HBoxContainer.new()
		pas_row.add_theme_constant_override("separation", 12)
		var pas_lbl := Label.new()
		pas_lbl.custom_minimum_size = Vector2(130, 0)
		pas_lbl.text = "고유 패시브 스킬"
		pas_row.add_child(pas_lbl)
		hero_passive_option = OptionButton.new()
		hero_passive_option.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		pas_row.add_child(hero_passive_option)
		form_vbox.add_child(pas_row)
		form_vbox.move_child(pas_row, hero_skill_edit.get_index())

		var temp_panel := PanelContainer.new()
		temp_panel.name = "HeroTemperamentConfigPanel"
		var tv := VBoxContainer.new()
		tv.add_theme_constant_override("separation", 4)
		temp_panel.add_child(tv)

		var t_head := HBoxContainer.new()
		var t_lbl := Label.new()
		t_lbl.text = "고정 기질 및 일반 기질 잠금 규칙:"
		t_head.add_child(t_lbl)
		hero_lock_temp_check = CheckBox.new()
		hero_lock_temp_check.name = "HeroLockTempCheck"
		hero_lock_temp_check.text = "일반 기질 추가 습득 잠금 (고정 기질 전용)"
		t_head.add_child(hero_lock_temp_check)
		tv.add_child(t_head)

		var t_scroll := ScrollContainer.new()
		t_scroll.custom_minimum_size = Vector2(0, 110)
		var t_grid := GridContainer.new()
		t_grid.columns = 3
		t_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		t_scroll.add_child(t_grid)
		tv.add_child(t_scroll)

		_hero_fixed_temp_checks.clear()
		for cat_name in ["POSITIVE", "MIXED"]:
			for t_info in GlobalData.get_temperaments_by_category(cat_name):
				var tid: String = str(t_info["id"])
				var cb := CheckBox.new()
				var star: String = "★" if cat_name == "POSITIVE" else ""
				cb.text = "%s%s (%s)" % [star, str(t_info["name"]), str(t_info["summary"])]
				cb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				t_grid.add_child(cb)
				_hero_fixed_temp_checks[tid] = cb

		form_vbox.add_child(temp_panel)
		form_vbox.move_child(temp_panel, hero_skill_edit.get_index())

		var port_res: Dictionary = _create_portrait_picker_row("고정 초상화 에셋 경로:", "예: res://assets/heroes/portraits/hero_named_elena.png (네임드/고유 영웅용)")
		hero_portrait_path_edit = port_res["edit"] as LineEdit
		hero_portrait_preview = port_res["preview"] as TextureRect
		form_vbox.add_child(port_res["row"] as Control)
		form_vbox.move_child(port_res["row"] as Control, hero_skill_edit.get_index())

		var stat_parent := hero_atk_spin.get_parent()
		if stat_parent != null:
			var atk_idx: int = hero_atk_spin.get_index()
			if atk_idx > 0 and stat_parent.get_child(atk_idx - 1) is Label:
				(stat_parent.get_child(atk_idx - 1) as Label).text = "AD(물리)"

		var mana_panel := PanelContainer.new()
		mana_panel.add_theme_stylebox_override("panel", AssetManager.make_panel_style(Color(0.08, 0.10, 0.16, 0.92), Color(0.28, 0.44, 0.68, 0.72), 6, 1, 8))
		var mp_vb := VBoxContainer.new()
		mp_vb.add_theme_constant_override("separation", 6)
		mana_panel.add_child(mp_vb)

		var mp_grid := GridContainer.new()
		mp_grid.columns = 8
		mp_grid.add_theme_constant_override("h_separation", 8)
		hero_ap_spin = _make_spin(1, 999, 1, 15)
		hero_max_mana_spin = _make_spin(0, 999, 5, 85)
		hero_mana_regen_spin = _make_spin(0, 200, 1, 14)
		hero_basic_type_option = OptionButton.new()
		for b_pair in [["AD", "물리 기본타 (AD)"], ["AP", "마법 기본타 (AP)"]]:
			hero_basic_type_option.add_item(b_pair[1])
			hero_basic_type_option.set_item_metadata(hero_basic_type_option.item_count - 1, b_pair[0])
		_add_labeled_control(mp_grid, "AP(마법):", hero_ap_spin)
		_add_labeled_control(mp_grid, "최대MP:", hero_max_mana_spin)
		_add_labeled_control(mp_grid, "MP재생:", hero_mana_regen_spin)
		_add_labeled_control(mp_grid, "기본공격:", hero_basic_type_option)
		mp_vb.add_child(mp_grid)

		var apt_g := GridContainer.new()
		apt_g.columns = 10
		apt_g.add_theme_constant_override("h_separation", 6)
		_hero_apt_spins.clear()
		for ak in DataManager.APTITUDE_KEYS:
			var asp := _make_spin(0, 100, 1, 30)
			_hero_apt_spins[ak] = asp
			_add_labeled_control(apt_g, DataManager.get_aptitude_label(ak) + "적성:", asp)
		mp_vb.add_child(apt_g)
		form_vbox.add_child(mana_panel)
		form_vbox.move_child(mana_panel, hero_skill_edit.get_index())


func _create_portrait_picker_row(label_text: String, placeholder: String) -> Dictionary:
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 8)
	var lbl := Label.new()
	lbl.custom_minimum_size = Vector2(140, 0)
	lbl.text = label_text
	hb.add_child(lbl)

	var preview := TextureRect.new()
	preview.custom_minimum_size = Vector2(40, 40)
	preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	preview.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	hb.add_child(preview)

	var le := LineEdit.new()
	le.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	le.placeholder_text = placeholder
	le.text_changed.connect(func(_t: String) -> void: _update_portrait_preview_tex(le, preview))
	hb.add_child(le)

	var browse_btn := Button.new()
	browse_btn.text = "파일 찾기..."
	AssetManager.style_cta_button(browse_btn, "azure", 6)
	browse_btn.pressed.connect(func() -> void: _open_portrait_file_dialog(le, preview))
	hb.add_child(browse_btn)

	var clr_btn := Button.new()
	clr_btn.text = "비우기"
	AssetManager.style_cta_button(clr_btn, "slate", 6)
	clr_btn.pressed.connect(func() -> void:
		le.text = ""
		_update_portrait_preview_tex(le, preview)
	)
	hb.add_child(clr_btn)
	return {"row": hb, "edit": le, "preview": preview}


func _update_portrait_preview_tex(le: LineEdit, preview: TextureRect, fallback_tex: Texture2D = null) -> void:
	if preview == null:
		return
	var p: String = le.text.strip_edges() if le != null else ""
	if not p.is_empty() and ResourceLoader.exists(p):
		var res: Resource = ResourceLoader.load(p)
		if res is Texture2D:
			preview.texture = res as Texture2D
			preview.modulate = Color.WHITE
			return
	preview.texture = fallback_tex
	preview.modulate = Color(0.8, 0.85, 0.95) if fallback_tex != null else Color.WHITE


func _open_portrait_file_dialog(target_edit: LineEdit, target_preview: TextureRect) -> void:
	_portrait_target_edit = target_edit
	_portrait_target_preview = target_preview
	if _portrait_file_dialog == null:
		_portrait_file_dialog = FileDialog.new()
		_portrait_file_dialog.file_mode = FileDialog.FILE_MODE_OPEN_FILE
		_portrait_file_dialog.access = FileDialog.ACCESS_RESOURCES
		_portrait_file_dialog.title = "초상화 이미지 에셋 선택"
		_portrait_file_dialog.filters = PackedStringArray(["*.png,*.webp,*.jpg,*.jpeg,*.svg ; 이미지 에셋"])
		_portrait_file_dialog.file_selected.connect(func(path: String) -> void:
			if _portrait_target_edit != null:
				_portrait_target_edit.text = path
				_update_portrait_preview_tex(_portrait_target_edit, _portrait_target_preview)
		)
		add_child(_portrait_file_dialog)
	_portrait_file_dialog.popup_centered_ratio(0.6)


func _build_event_option_extras_panel(opt_key: String, title_txt: String) -> Dictionary:
	var panel := PanelContainer.new()
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 6)
	panel.add_child(vb)

	var hdr := Label.new()
	hdr.text = title_txt
	hdr.modulate = Color(0.84, 0.92, 1.0)
	vb.add_child(hdr)

	var text_edit: LineEdit = null
	var food_sp: SpinBox = null
	var mat_sp: SpinBox = null
	var morale_sp: SpinBox = null
	var gold_sp: SpinBox = null
	var unrest_sp: SpinBox = null
	var hero_opt: OptionButton = null
	var equip_opt: OptionButton = null
	var item_opt: OptionButton = null

	if opt_key == "option_c":
		text_edit = LineEdit.new()
		text_edit.placeholder_text = "선택지 C 문구 (활성 시 표시됨)"
		vb.add_child(text_edit)
		var c_deltas := GridContainer.new()
		c_deltas.columns = 6
		c_deltas.add_theme_constant_override("h_separation", 8)
		food_sp = _make_spin(-500, 500, 1, 0)
		mat_sp = _make_spin(-500, 500, 1, 0)
		morale_sp = _make_spin(-100, 100, 1, 0)
		gold_sp = _make_spin(-1000, 1000, 1, 0)
		unrest_sp = _make_spin(-10, 10, 1, 0)
		_add_labeled_control(c_deltas, "식량", food_sp)
		_add_labeled_control(c_deltas, "자재", mat_sp)
		_add_labeled_control(c_deltas, "사기", morale_sp)
		_add_labeled_control(c_deltas, "골드", gold_sp)
		_add_labeled_control(c_deltas, "반란", unrest_sp)
		vb.add_child(c_deltas)
		var c_rw := GridContainer.new()
		c_rw.columns = 6
		hero_opt = OptionButton.new()
		hero_opt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		equip_opt = OptionButton.new()
		equip_opt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		item_opt = OptionButton.new()
		item_opt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_add_labeled_control(c_rw, "영웅", hero_opt)
		_add_labeled_control(c_rw, "장비", equip_opt)
		_add_labeled_control(c_rw, "아이템", item_opt)
		vb.add_child(c_rw)

	var grid := GridContainer.new()
	grid.columns = 6
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 4)
	var wood_sp := _make_spin(-500, 500, 1, 0)
	var stone_sp := _make_spin(-500, 500, 1, 0)
	var wall_hp_sp := _make_spin(-200, 200, 1, 0)
	var wall_atk_sp := _make_spin(0, 50, 1, 0)
	var pop_sp := _make_spin(-20, 20, 1, 0)
	var ap_sp := _make_spin(-4, 4, 1, 0)
	_add_labeled_control(grid, "목재", wood_sp)
	_add_labeled_control(grid, "석재", stone_sp)
	_add_labeled_control(grid, "성벽HP", wall_hp_sp)
	_add_labeled_control(grid, "성벽화력", wall_atk_sp)
	_add_labeled_control(grid, "인구", pop_sp)
	_add_labeled_control(grid, "행동AP", ap_sp)
	vb.add_child(grid)

	var force_grid := GridContainer.new()
	force_grid.columns = 6
	force_grid.add_theme_constant_override("h_separation", 8)
	force_grid.add_theme_constant_override("v_separation", 4)
	var f_dir := OptionButton.new()
	f_dir.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for pair in [["", "(없음)"], ["NORMAL", "표준 작업"], ["OVERTIME", "비상 연장"], ["REST", "구호 휴식"]]:
		f_dir.add_item(pair[1])
		f_dir.set_item_metadata(f_dir.item_count - 1, pair[0])
	var f_tax := OptionButton.new()
	f_tax.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for pair in [["", "(없음)"], ["LOW", "저세율"], ["NORMAL", "표준세율"], ["HIGH", "중과세"]]:
		f_tax.add_item(pair[1])
		f_tax.set_item_metadata(f_tax.item_count - 1, pair[0])
	var f_rat := OptionButton.new()
	f_rat.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for pair in [["", "(없음)"], ["SPARSE", "절식"], ["NORMAL", "표준배급"], ["GENEROUS", "특식"]]:
		f_rat.add_item(pair[1])
		f_rat.set_item_metadata(f_rat.item_count - 1, pair[0])
	var f_days := _make_spin(0, 7, 1, 1)
	var f_sched := CheckBox.new()
	f_sched.text = "금일 출정 통제(TOWN_LOCKDOWN)"
	var opt_story := OptionButton.new()
	opt_story.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_add_labeled_control(force_grid, "강제작업", f_dir)
	_add_labeled_control(force_grid, "강제세율", f_tax)
	_add_labeled_control(force_grid, "강제배급", f_rat)
	_add_labeled_control(force_grid, "고정일수", f_days)
	_add_labeled_control(force_grid, "옵션스토리", opt_story)
	force_grid.add_child(Label.new())
	force_grid.add_child(f_sched)
	vb.add_child(force_grid)

	return {
		"panel": panel,
		"text": text_edit, "food": food_sp, "materials": mat_sp, "morale": morale_sp, "gold": gold_sp, "unrest": unrest_sp,
		"hero": hero_opt, "equip": equip_opt, "item": item_opt,
		"wood": wood_sp, "stone": stone_sp, "wall_hp": wall_hp_sp, "wall_atk": wall_atk_sp, "population": pop_sp, "ap_delta": ap_sp,
		"force_dir": f_dir, "force_tax": f_tax, "force_rat": f_rat, "force_days": f_days, "forced_sched": f_sched, "story": opt_story,
	}


func _enhance_event_tab() -> void:
	var ev_form_vbox := event_desc_edit.get_parent()
	if ev_form_vbox == null:
		return
	var ev_extra_row := HBoxContainer.new()
	ev_extra_row.name = "EventStoryExtraRow"
	ev_extra_row.add_theme_constant_override("separation", 10)
	event_once_check = CheckButton.new()
	event_once_check.name = "EventOnceCheck"
	event_once_check.text = "1회성 이벤트 (once)"
	ev_extra_row.add_child(event_once_check)
	var st_lbl := Label.new()
	st_lbl.text = "연동 스토리:"
	ev_extra_row.add_child(st_lbl)
	event_story_option = OptionButton.new()
	event_story_option.name = "EventStoryOption"
	event_story_option.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ev_extra_row.add_child(event_story_option)
	ev_form_vbox.add_child(ev_extra_row)
	ev_form_vbox.move_child(ev_extra_row, event_desc_edit.get_index())
	_populate_event_story_options("")

	var ex_a := _build_event_option_extras_panel("option_a", "선택지 A 확장 (목재/석재/성벽/인구/AP · 강제 조례 · 옵션 스토리)")
	_ev_opt_extras["option_a"] = ex_a
	var rw_a := opt_a_item_option.get_parent()
	ev_form_vbox.add_child(ex_a["panel"])
	if rw_a != null:
		ev_form_vbox.move_child(ex_a["panel"], rw_a.get_index() + 1)

	var ex_b := _build_event_option_extras_panel("option_b", "선택지 B 확장 (목재/석재/성벽/인구/AP · 강제 조례 · 옵션 스토리)")
	_ev_opt_extras["option_b"] = ex_b
	var rw_b := opt_b_item_option.get_parent()
	ev_form_vbox.add_child(ex_b["panel"])
	if rw_b != null:
		ev_form_vbox.move_child(ex_b["panel"], rw_b.get_index() + 1)

	_ev_opt_c_enable_check = CheckButton.new()
	_ev_opt_c_enable_check.text = "제3 선택지 (option_c) 활성화"
	_ev_opt_c_enable_check.toggled.connect(func(on: bool) -> void:
		if _ev_opt_c_panel != null:
			_ev_opt_c_panel.visible = on
	)
	ev_form_vbox.add_child(_ev_opt_c_enable_check)
	var ex_c := _build_event_option_extras_panel("option_c", "선택지 C 설정 (3선택지 이벤트)")
	_ev_opt_extras["option_c"] = ex_c
	_ev_opt_c_panel = ex_c["panel"]
	_ev_opt_c_panel.visible = false
	ev_form_vbox.add_child(_ev_opt_c_panel)


func _enhance_skill_tab() -> void:
	var cd_row := skill_cooldown_spin.get_parent()
	var s_form_vb := skill_desc_edit.get_parent()
	if cd_row != null:
		skill_damage_type_option = OptionButton.new()
		for dt in DataManager.SKILL_DAMAGE_TYPES:
			skill_damage_type_option.add_item(DataManager.SKILL_DAMAGE_TYPE_LABELS.get(dt, dt))
			skill_damage_type_option.set_item_metadata(skill_damage_type_option.item_count - 1, dt)
		skill_mana_cost_spin = _make_spin(0, 300, 1, 20)
		var l_dt := Label.new()
		l_dt.text = "피해/계수 타입:"
		cd_row.add_child(l_dt)
		cd_row.add_child(skill_damage_type_option)
		var l_mp := Label.new()
		l_mp.text = "소모 MP:"
		cd_row.add_child(l_mp)
		cd_row.add_child(skill_mana_cost_spin)
	if s_form_vb != null:
		var req_panel := PanelContainer.new()
		req_panel.add_theme_stylebox_override("panel", AssetManager.make_panel_style(Color(0.08, 0.10, 0.16, 0.92), Color(0.32, 0.48, 0.72, 0.72), 6, 1, 8))
		var req_vb := VBoxContainer.new()
		req_vb.add_theme_constant_override("separation", 4)
		req_panel.add_child(req_vb)
		var req_hdr := Label.new()
		req_hdr.text = "훈련시설 전수 시 최소 요구 적성치 (0 = 제한 없음):"
		req_hdr.modulate = AssetManager.COL_TEXT_GOLD
		req_vb.add_child(req_hdr)
		var req_g := GridContainer.new()
		req_g.columns = 10
		req_g.add_theme_constant_override("h_separation", 6)
		_skill_req_apt_spins.clear()
		for ak in DataManager.APTITUDE_KEYS:
			var rsp := _make_spin(0, 100, 5, 0)
			_skill_req_apt_spins[ak] = rsp
			_add_labeled_control(req_g, DataManager.get_aptitude_label(ak) + "≥", rsp)
		req_vb.add_child(req_g)
		s_form_vb.add_child(req_panel)
		s_form_vb.move_child(req_panel, skill_desc_edit.get_index())


func _enhance_equip_tab() -> void:
	var eq_atk_p := equip_atk_spin.get_parent()
	if eq_atk_p != null:
		var e_idx: int = equip_atk_spin.get_index()
		if e_idx > 0 and eq_atk_p.get_child(e_idx - 1) is Label:
			(eq_atk_p.get_child(e_idx - 1) as Label).text = "AD(물리)+"
	var sr2 := equip_final_mult_spin.get_parent()
	if sr2 != null:
		var hl := Label.new()
		hl.text = "치유력+"
		sr2.add_child(hl)
		equip_heal_spin = _make_spin(-500, 999, 1, 0)
		sr2.add_child(equip_heal_spin)

		var eq_form_vb := sr2.get_parent()
		if eq_form_vb != null:
			var extra_eq := GridContainer.new()
			extra_eq.columns = 6
			extra_eq.add_theme_constant_override("h_separation", 8)
			equip_ap_spin = _make_spin(-500, 999, 1, 0)
			equip_max_mana_spin = _make_spin(-500, 999, 5, 0)
			equip_mana_regen_spin = _make_spin(-100, 200, 1, 0)
			_add_labeled_control(extra_eq, "AP(마법)+:", equip_ap_spin)
			_add_labeled_control(extra_eq, "최대MP+:", equip_max_mana_spin)
			_add_labeled_control(extra_eq, "MP재생+:", equip_mana_regen_spin)
			eq_form_vb.add_child(extra_eq)
			eq_form_vb.move_child(extra_eq, sr2.get_index() + 1)


func _enhance_class_tab() -> void:
	var right_vb := class_battle_fatigue_spin.get_parent().get_parent()
	if right_vb == null:
		return
	var g := GridContainer.new()
	g.columns = 4
	g.add_theme_constant_override("h_separation", 10)
	class_vision_spin = _make_spin(0, 4, 1, 0)
	class_danger_sense_check = CheckBox.new()
	class_danger_sense_check.text = "매복/함정 사전 감지 (danger_sense)"
	class_sub_trait_edit = LineEdit.new()
	class_sub_trait_edit.placeholder_text = "예: CAMP_BONUS, TOWER_HASTE"
	class_sub_trait_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	class_sub_trait_label_edit = LineEdit.new()
	class_sub_trait_label_edit.placeholder_text = "예: 야영 회복 +50%"
	class_sub_trait_label_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_add_labeled_control(g, "탐험 시야+:", class_vision_spin)
	g.add_child(Label.new())
	g.add_child(class_danger_sense_check)
	_add_labeled_control(g, "직군 특성 ID:", class_sub_trait_edit)
	_add_labeled_control(g, "특성 요약명:", class_sub_trait_label_edit)
	class_base_mana_spin = _make_spin(0, 500, 5, 85)
	class_mana_regen_spin = _make_spin(0, 100, 1, 14)
	_add_labeled_control(g, "기본 최대MP:", class_base_mana_spin)
	_add_labeled_control(g, "기본 MP재생:", class_mana_regen_spin)
	right_vb.add_child(g)
	right_vb.move_child(g, class_desc_edit.get_index())

	var cls_apt_g := GridContainer.new()
	cls_apt_g.columns = 10
	cls_apt_g.add_theme_constant_override("h_separation", 6)
	_class_apt_spins.clear()
	for ak in DataManager.APTITUDE_KEYS:
		var csp := _make_spin(0, 100, 1, 30)
		_class_apt_spins[ak] = csp
		_add_labeled_control(cls_apt_g, DataManager.get_aptitude_label(ak) + "기본:", csp)
	right_vb.add_child(cls_apt_g)
	right_vb.move_child(cls_apt_g, class_desc_edit.get_index())

	var cls_port := _create_portrait_picker_row("직군 기본 초상화:", "예: res://assets/classes/방패수호자.png (비네임드 영웅 공통 적용)")
	class_portrait_path_edit = cls_port["edit"] as LineEdit
	class_portrait_preview = cls_port["preview"] as TextureRect
	right_vb.add_child(cls_port["row"] as Control)
	right_vb.move_child(cls_port["row"] as Control, class_desc_edit.get_index())

	var prom_panel := PanelContainer.new()
	prom_panel.add_theme_stylebox_override("panel", AssetManager.make_panel_style(Color(0.09, 0.11, 0.17, 0.94), AssetManager.COL_BORDER_GOLD, 6, 1, 8))
	var prom_hb := HBoxContainer.new()
	prom_hb.add_theme_constant_override("separation", 10)
	prom_panel.add_child(prom_hb)
	var prom_lbl := Label.new()
	prom_lbl.text = "전 직군 승급 최소 레벨:"
	prom_lbl.modulate = AssetManager.COL_TEXT_GOLD
	prom_hb.add_child(prom_lbl)
	var prom_g := GridContainer.new()
	prom_g.columns = 6
	prom_g.add_theme_constant_override("h_separation", 8)
	_prom_n_spin = _make_spin(1, 50, 1, DataManager.get_promotion_min_level("N"))
	_prom_r_spin = _make_spin(1, 50, 1, DataManager.get_promotion_min_level("R"))
	_prom_sr_spin = _make_spin(1, 50, 1, DataManager.get_promotion_min_level("SR"))
	_add_labeled_control(prom_g, "N→R Lv", _prom_n_spin)
	_add_labeled_control(prom_g, "R→SR Lv", _prom_r_spin)
	_add_labeled_control(prom_g, "SR→SSR Lv", _prom_sr_spin)
	prom_hb.add_child(prom_g)
	var prom_save_btn := Button.new()
	prom_save_btn.text = "승급 최소 레벨 저장"
	AssetManager.style_cta_button(prom_save_btn, "gold", 6)
	prom_save_btn.pressed.connect(func() -> void:
		var ok: bool = DataManager.save_promotion_min_levels({
			"N": int(_prom_n_spin.value),
			"R": int(_prom_r_spin.value),
			"SR": int(_prom_sr_spin.value),
		})
		_set_editor_status(class_status_label, "승급 최소 레벨 저장 완료 (N→R:%d / R→SR:%d / SR→SSR:%d)" % [int(_prom_n_spin.value), int(_prom_r_spin.value), int(_prom_sr_spin.value)] if ok else "승급 최소 레벨 저장 실패", ok)
	)
	prom_hb.add_child(prom_save_btn)
	right_vb.add_child(prom_panel)
	right_vb.move_child(prom_panel, class_desc_edit.get_index())


func _enhance_dungeon_event_tab() -> void:
	var form_vb := dun_ev_desc_edit.get_parent()
	if form_vb != null:
		var stage_row := HBoxContainer.new()
		stage_row.add_theme_constant_override("separation", 8)
		var l1 := Label.new()
		l1.text = "등장 시기:"
		stage_row.add_child(l1)
		dun_ev_min_stage_option = OptionButton.new()
		dun_ev_max_stage_option = OptionButton.new()
		for s in range(1, 7):
			var sl: String = TimeManager.get_event_stage_label(s)
			dun_ev_min_stage_option.add_item(sl)
			dun_ev_max_stage_option.add_item(sl)
		dun_ev_max_stage_option.select(5)
		stage_row.add_child(dun_ev_min_stage_option)
		var tilde := Label.new()
		tilde.text = "~"
		stage_row.add_child(tilde)
		stage_row.add_child(dun_ev_max_stage_option)
		var sl2 := Label.new()
		sl2.text = "연동 스토리:"
		stage_row.add_child(sl2)
		dun_ev_story_option = OptionButton.new()
		dun_ev_story_option.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		stage_row.add_child(dun_ev_story_option)
		form_vb.add_child(stage_row)
		form_vb.move_child(stage_row, dun_ev_desc_edit.get_index())

	var rw2 := dun_ev_drop_equip_check.get_parent()
	if rw2 != null and rw2.get_parent() != null:
		var ch_form_vb := rw2.get_parent()
		var extra_g := GridContainer.new()
		extra_g.columns = 6
		extra_g.add_theme_constant_override("h_separation", 8)
		dun_ev_cost_wood_spin = _make_spin(0, 500, 1, 0)
		dun_ev_cost_stone_spin = _make_spin(0, 500, 1, 0)
		dun_ev_reward_wood_spin = _make_spin(-200, 500, 1, 0)
		dun_ev_reward_stone_spin = _make_spin(-200, 500, 1, 0)
		dun_ev_reward_pop_spin = _make_spin(-10, 20, 1, 0)
		dun_ev_reward_unrest_spin = _make_spin(-10, 10, 1, 0)
		dun_ev_reward_atk_bonus_spin = _make_spin(0, 50, 1, 0)
		dun_ev_reward_hp_bonus_spin = _make_spin(0, 200, 1, 0)
		dun_ev_reward_item_option = OptionButton.new()
		dun_ev_reward_item_option.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		dun_ev_choice_story_option = OptionButton.new()
		dun_ev_choice_story_option.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_add_labeled_control(extra_g, "비용목재", dun_ev_cost_wood_spin)
		_add_labeled_control(extra_g, "비용석재", dun_ev_cost_stone_spin)
		_add_labeled_control(extra_g, "보상목재", dun_ev_reward_wood_spin)
		_add_labeled_control(extra_g, "보상석재", dun_ev_reward_stone_spin)
		_add_labeled_control(extra_g, "인구+", dun_ev_reward_pop_spin)
		_add_labeled_control(extra_g, "반란±", dun_ev_reward_unrest_spin)
		_add_labeled_control(extra_g, "출정ATK+", dun_ev_reward_atk_bonus_spin)
		_add_labeled_control(extra_g, "출정HP+", dun_ev_reward_hp_bonus_spin)
		_add_labeled_control(extra_g, "지급아이템", dun_ev_reward_item_option)
		_add_labeled_control(extra_g, "선택스토리", dun_ev_choice_story_option)
		ch_form_vb.add_child(extra_g)
		ch_form_vb.move_child(extra_g, rw2.get_index() + 1)


func _enhance_dungeon_tab() -> void:
	var r2 := dungeon_depth_spin.get_parent()
	if r2 != null:
		var lbl := Label.new()
		lbl.text = "난이도 가산(+)"
		r2.add_child(lbl)
		dungeon_diff_bonus_spin = _make_spin(0.0, 2.0, 0.05, 0.0)
		r2.add_child(dungeon_diff_bonus_spin)


func _enhance_enemy_tab() -> void:
	var en_parent := enemy_type_option.get_parent()
	if en_parent != null:
		enemy_category_option = OptionButton.new()
		enemy_category_option.name = "EnemyCategoryOption"
		enemy_category_option.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		enemy_archetype_option = OptionButton.new()
		enemy_archetype_option.name = "EnemyArchetypeOption"
		enemy_archetype_option.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var en_idx: int = enemy_type_option.get_index()
		if en_parent is GridContainer:
			var cat_lbl := Label.new()
			cat_lbl.text = "적 진영:"
			var arch_lbl := Label.new()
			arch_lbl.text = "적 아키타입:"
			var ins: int = maxi(0, en_idx - 1)
			en_parent.add_child(cat_lbl)
			en_parent.move_child(cat_lbl, ins)
			en_parent.add_child(enemy_category_option)
			en_parent.move_child(enemy_category_option, ins + 1)
			en_parent.add_child(arch_lbl)
			en_parent.move_child(arch_lbl, ins + 2)
			en_parent.add_child(enemy_archetype_option)
			en_parent.move_child(enemy_archetype_option, ins + 3)
		else:
			en_parent.add_child(enemy_category_option)
			en_parent.add_child(enemy_archetype_option)
		enemy_category_option.item_selected.connect(_on_enemy_category_changed)

	var stat_row := enemy_spd_spin.get_parent()
	var en_form_vb := stat_row.get_parent() if stat_row != null else null
	if en_form_vb != null:
		var prog_grid := GridContainer.new()
		prog_grid.columns = 6
		prog_grid.add_theme_constant_override("h_separation", 8)
		enemy_faction_option = OptionButton.new()
		enemy_faction_option.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		for pair in [["MONSTER", "괴물 (MONSTER)"], ["BANDIT", "산적단 (BANDIT)"], ["REBEL", "반란군 (REBEL)"], ["CULT", "교단 (CULT)"]]:
			enemy_faction_option.add_item(pair[1])
			enemy_faction_option.set_item_metadata(enemy_faction_option.item_count - 1, pair[0])
		enemy_attack_interval_spin = _make_spin(0.3, 5.0, 0.05, 1.0)
		enemy_min_diff_spin = _make_spin(1.0, 10.0, 0.05, 1.0)
		enemy_max_diff_spin = _make_spin(1.0, 99.0, 0.05, 99.0)
		enemy_tint_edit = LineEdit.new()
		enemy_tint_edit.placeholder_text = "HEX 예: FF5533"
		enemy_ap_spin = _make_spin(1, 999, 1, 12)
		enemy_dmg_type_option = OptionButton.new()
		for dt_e in DataManager.SKILL_DAMAGE_TYPES:
			enemy_dmg_type_option.add_item(DataManager.SKILL_DAMAGE_TYPE_LABELS.get(dt_e, dt_e))
			enemy_dmg_type_option.set_item_metadata(enemy_dmg_type_option.item_count - 1, dt_e)
		enemy_palette_check = CheckBox.new()
		enemy_palette_check.text = "팔레트 스왑 변종"
		_add_labeled_control(prog_grid, "소속 세력", enemy_faction_option)
		_add_labeled_control(prog_grid, "공격주기(s)", enemy_attack_interval_spin)
		_add_labeled_control(prog_grid, "최소 난이도", enemy_min_diff_spin)
		_add_labeled_control(prog_grid, "최대 난이도(은퇴)", enemy_max_diff_spin)
		_add_labeled_control(prog_grid, "AP(마법)", enemy_ap_spin)
		_add_labeled_control(prog_grid, "기본피해타입", enemy_dmg_type_option)
		_add_labeled_control(prog_grid, "틴트 색상", enemy_tint_edit)
		prog_grid.add_child(Label.new())
		prog_grid.add_child(enemy_palette_check)
		en_form_vb.add_child(prog_grid)
		en_form_vb.move_child(prog_grid, stat_row.get_index() + 1)

		enemy_scale_preview_label = Label.new()
		enemy_scale_preview_label.add_theme_font_size_override("font_size", 12)
		enemy_scale_preview_label.modulate = Color(0.74, 0.90, 1.0)
		en_form_vb.add_child(enemy_scale_preview_label)
		en_form_vb.move_child(enemy_scale_preview_label, prog_grid.get_index() + 1)
		enemy_hp_spin.value_changed.connect(func(_v: float) -> void: _update_enemy_scale_preview())
		enemy_atk_spin.value_changed.connect(func(_v: float) -> void: _update_enemy_scale_preview())
		enemy_def_spin.value_changed.connect(func(_v: float) -> void: _update_enemy_scale_preview())

	var save_parent := enemy_save_button.get_parent()
	if save_parent != null:
		enemy_palette_swap_button = Button.new()
		enemy_palette_swap_button.name = "EnemyPaletteSwapButton"
		enemy_palette_swap_button.text = "선택 속성 팔레트 스왑 변종 생성"
		AssetManager.style_cta_button(enemy_palette_swap_button, "azure", 6)
		save_parent.add_child(enemy_palette_swap_button)
		enemy_palette_swap_button.pressed.connect(_on_enemy_palette_swap_pressed)


func _update_enemy_scale_preview() -> void:
	if enemy_scale_preview_label == null:
		return
	var hp0: float = enemy_hp_spin.value
	var ad0: float = enemy_atk_spin.value
	var ap0: float = enemy_ap_spin.value if enemy_ap_spin != null else ad0
	var def0: float = enemy_def_spin.value
	var parts: PackedStringArray = []
	for d in [1.0, 1.5, 2.0, 2.5]:
		parts.append("×%.1f: HP %d / AD %d · AP %d / DEF %d" % [d, maxi(10, roundi(hp0 * d)), maxi(3, roundi(ad0 * d)), maxi(3, roundi(ap0 * d)), roundi(def0 * d)])
	enemy_scale_preview_label.text = "난이도 상수 비례 스탯 미리보기 (적 레벨 없음) — " + "  |  ".join(parts)


func _enhance_tower_tab() -> void:
	var cost_row := tower_cost_gold_spin.get_parent()
	var t_form_vb := cost_row.get_parent() if cost_row != null else null
	if cost_row != null:
		var wl := Label.new()
		wl.text = "목재"
		tower_cost_wood_spin = _make_spin(0, 500, 1, 10)
		var sl := Label.new()
		sl.text = "석재"
		tower_cost_stone_spin = _make_spin(0, 500, 1, 10)
		cost_row.add_child(wl)
		cost_row.add_child(tower_cost_wood_spin)
		cost_row.add_child(sl)
		cost_row.add_child(tower_cost_stone_spin)

	if t_form_vb != null and cost_row != null:
		var sup_g := GridContainer.new()
		sup_g.columns = 8
		sup_g.add_theme_constant_override("h_separation", 8)
		tower_role_option = OptionButton.new()
		tower_role_option.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		for pair in [["ATTACK", "공격형 (ATTACK)"], ["SUPPORT", "지원형 (SUPPORT)"], ["HYBRID", "복합형 (HYBRID)"]]:
			tower_role_option.add_item(pair[1])
			tower_role_option.set_item_metadata(tower_role_option.item_count - 1, pair[0])
		tower_support_heal_spin = _make_spin(0, 500, 1, 0)
		tower_support_shield_spin = _make_spin(0, 500, 1, 0)
		tower_wall_repair_spin = _make_spin(0, 200, 1, 0)
		_add_labeled_control(sup_g, "타워 역할", tower_role_option)
		_add_labeled_control(sup_g, "아군 치유+", tower_support_heal_spin)
		_add_labeled_control(sup_g, "아군 보호막+", tower_support_shield_spin)
		_add_labeled_control(sup_g, "성벽 수리+", tower_wall_repair_spin)
		t_form_vb.add_child(sup_g)
		t_form_vb.move_child(sup_g, cost_row.get_index() + 1)


func _enhance_item_tab() -> void:
	var row4 := item_dungeon_check.get_parent()
	if row4 != null and row4.get_parent() != null:
		_item_defense_preview_label = Label.new()
		_item_defense_preview_label.add_theme_font_size_override("font_size", 12)
		row4.get_parent().add_child(_item_defense_preview_label)
		row4.get_parent().move_child(_item_defense_preview_label, row4.get_index() + 1)
		item_type_option.item_selected.connect(func(_i: int) -> void: _update_item_defense_preview())
		item_combat_check.toggled.connect(func(_b: bool) -> void: _update_item_defense_preview())
		item_dungeon_check.toggled.connect(func(_b: bool) -> void: _update_item_defense_preview())
		_update_item_defense_preview()


func _update_item_defense_preview() -> void:
	if _item_defense_preview_label == null:
		return
	var itype: String = _get_selected_dropdown_skill_id(item_type_option)
	var u_c: bool = item_combat_check.button_pressed
	var u_d: bool = item_dungeon_check.button_pressed
	var u_def: bool = (itype in ["REPAIR_WALL", "OVERDRIVE_TOWERS"]) or (u_c and not (itype in ["REVIVE_ALLY", "RECOVER_FATIGUE"]))
	_item_defense_preview_label.text = "적용 범위 미리보기 — 오펜스 전투: %s  |  던전 가방: %s  |  성벽 디펜스: %s" % [
		"가능" if (u_c and not (itype in ["REPAIR_WALL", "OVERDRIVE_TOWERS"])) else "불가",
		"가능" if u_d else "불가",
		"가능" if u_def else "불가",
	]
	_item_defense_preview_label.modulate = Color(0.58, 0.94, 0.68) if u_def else Color(0.88, 0.82, 0.60)


func _build_research_tab(tab_ctrl: TabContainer) -> void:
	var tab := HBoxContainer.new()
	tab.name = "11. 연구 트리 편집기"
	tab.add_theme_constant_override("separation", 14)

	var left_vb := VBoxContainer.new()
	left_vb.custom_minimum_size = Vector2(320, 0)
	left_vb.add_theme_constant_override("separation", 8)
	tab.add_child(left_vb)
	var l_title := Label.new()
	l_title.text = "연구 항목 목록 (data/research.json)"
	left_vb.add_child(l_title)
	_res_list = ItemList.new()
	_res_list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_res_list.item_selected.connect(_on_research_selected)
	left_vb.add_child(_res_list)

	var right_vb := VBoxContainer.new()
	right_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_vb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right_vb.add_theme_constant_override("separation", 8)
	tab.add_child(right_vb)

	_res_id_label = Label.new()
	_res_id_label.text = "연구 ID: (새 연구로 저장됨)"
	right_vb.add_child(_res_id_label)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right_vb.add_child(scroll)
	var form_vb := VBoxContainer.new()
	form_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	form_vb.add_theme_constant_override("separation", 10)
	scroll.add_child(form_vb)

	var r1 := GridContainer.new()
	r1.columns = 6
	r1.add_theme_constant_override("h_separation", 8)
	_res_name_edit = LineEdit.new()
	_res_name_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_res_days_spin = _make_spin(1, 7, 1, 1)
	_res_cost_gold_spin = _make_spin(0, 999, 5, 30)
	_res_cost_mat_spin = _make_spin(0, 999, 5, 20)
	_res_prereq_option = OptionButton.new()
	_res_prereq_option.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_add_labeled_control(r1, "연구명", _res_name_edit)
	_add_labeled_control(r1, "소요일수", _res_days_spin)
	_add_labeled_control(r1, "선행연구", _res_prereq_option)
	_add_labeled_control(r1, "골드비용", _res_cost_gold_spin)
	_add_labeled_control(r1, "자재비용", _res_cost_mat_spin)
	form_vb.add_child(r1)

	var pb_lbl := Label.new()
	pb_lbl.text = "패시브 보너스 (예: 0.15 = +15%):"
	form_vb.add_child(pb_lbl)
	var pb_g := GridContainer.new()
	pb_g.columns = 6
	pb_g.add_theme_constant_override("h_separation", 8)
	_res_pb_spins.clear()
	for pb_def in [
		["farm_yield_bonus", "농장효율+", 0.05],
		["mill_yield_bonus", "제재·채석+", 0.05],
		["tower_atk_bonus", "기본포탑ATK+", 1.0],
		["tower_haste_bonus", "포탑공속+", 0.05],
		["wall_auto_repair", "야간성벽수리+", 1.0],
		["dungeon_vision_bonus", "던전시야+", 1.0],
		["fatigue_reduce_bonus", "피로감소+", 0.05],
		["max_mana_pct_bonus", "영웅MP%+", 0.05],
		["mana_regen_bonus", "MP재생+", 1.0],
	]:
		var sp := _make_spin(0.0, 100.0, float(pb_def[2]), 0.0)
		_res_pb_spins[str(pb_def[0])] = sp
		_add_labeled_control(pb_g, str(pb_def[1]), sp)
	form_vb.add_child(pb_g)

	var unl_hb := HBoxContainer.new()
	unl_hb.add_theme_constant_override("separation", 12)
	form_vb.add_child(unl_hb)
	for pair in [["해금 포탑:", "tower"], ["해금 대장간 장비:", "equip"]]:
		var box := VBoxContainer.new()
		box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var lbl := Label.new()
		lbl.text = str(pair[0])
		box.add_child(lbl)
		var sc := ScrollContainer.new()
		sc.custom_minimum_size = Vector2(0, 130)
		var cb_vb := VBoxContainer.new()
		sc.add_child(cb_vb)
		box.add_child(sc)
		unl_hb.add_child(box)
		if pair[1] == "tower":
			_res_tower_checks["_container"] = cb_vb
		else:
			_res_equip_checks["_container"] = cb_vb

	var desc_lbl := Label.new()
	desc_lbl.text = "연구 설명:"
	form_vb.add_child(desc_lbl)
	_res_desc_edit = TextEdit.new()
	_res_desc_edit.custom_minimum_size = Vector2(0, 80)
	form_vb.add_child(_res_desc_edit)

	_res_status_label = Label.new()
	right_vb.add_child(_res_status_label)

	var btn_row := HBoxContainer.new()
	btn_row.add_theme_constant_override("separation", 10)
	var b_new := Button.new()
	b_new.text = "새 연구"
	AssetManager.style_cta_button(b_new, "slate", 6)
	b_new.pressed.connect(_clear_research_form)
	var b_dup := Button.new()
	b_dup.text = "현재 항목 복제"
	AssetManager.style_cta_button(b_dup, "gold", 6)
	b_dup.pressed.connect(_on_research_duplicate_pressed)
	var b_save := Button.new()
	b_save.text = "research.json 저장"
	AssetManager.style_cta_button(b_save, "emerald", 6)
	b_save.pressed.connect(_on_research_save_pressed)
	_res_delete_button = Button.new()
	_res_delete_button.text = "삭제"
	AssetManager.style_cta_button(_res_delete_button, "crimson", 6)
	_res_delete_button.pressed.connect(_on_research_delete_pressed)
	btn_row.add_child(b_new)
	btn_row.add_child(b_dup)
	btn_row.add_child(b_save)
	btn_row.add_child(_res_delete_button)
	right_vb.add_child(btn_row)

	tab_ctrl.add_child(tab)
	_rebuild_research_unlock_checkboxes()
	_populate_research_prereq_options("")


func _build_story_tab(tab_ctrl: TabContainer) -> void:
	var story_tab := HBoxContainer.new()
	story_tab.name = "12. 스토리 스크립트"
	story_tab.add_theme_constant_override("separation", 14)

	var left_vb := VBoxContainer.new()
	left_vb.custom_minimum_size = Vector2(320, 0)
	left_vb.add_theme_constant_override("separation", 8)
	story_tab.add_child(left_vb)
	var l_title := Label.new()
	l_title.text = "스토리 스크립트 (data/stories/*.json)"
	left_vb.add_child(l_title)
	_story_list = ItemList.new()
	_story_list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_story_list.item_selected.connect(_on_story_preview_selected)
	left_vb.add_child(_story_list)

	var right_v := VBoxContainer.new()
	right_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_v.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right_v.add_theme_constant_override("separation", 8)
	story_tab.add_child(right_v)

	var meta_g := GridContainer.new()
	meta_g.columns = 6
	meta_g.add_theme_constant_override("h_separation", 8)
	_story_id_edit = LineEdit.new()
	_story_id_edit.placeholder_text = "예: story_custom_intro"
	_story_id_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_story_title_edit = LineEdit.new()
	_story_title_edit.placeholder_text = "스토리 제목"
	_story_title_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_story_trigger_type_option = OptionButton.new()
	for t in ["MANUAL", "AUTO_DATE", "HERO_JOIN"]:
		_story_trigger_type_option.add_item(t)
	_story_trigger_season_option = OptionButton.new()
	for sn in ["", "SPRING", "SUMMER", "AUTUMN", "WINTER"]:
		_story_trigger_season_option.add_item("(무관)" if sn.is_empty() else sn)
		_story_trigger_season_option.set_item_metadata(_story_trigger_season_option.item_count - 1, sn)
	_story_trigger_year_spin = _make_spin(0, 10, 1, 0)
	_story_trigger_day_spin = _make_spin(0, 30, 1, 0)
	_story_play_once_check = CheckButton.new()
	_story_play_once_check.text = "1회 재생 (play_once)"
	_story_play_once_check.button_pressed = true
	_add_labeled_control(meta_g, "스토리 ID", _story_id_edit)
	_add_labeled_control(meta_g, "제목", _story_title_edit)
	_add_labeled_control(meta_g, "트리거", _story_trigger_type_option)
	_add_labeled_control(meta_g, "계절", _story_trigger_season_option)
	_add_labeled_control(meta_g, "연차(0=무관)", _story_trigger_year_spin)
	_add_labeled_control(meta_g, "일자(0=무관)", _story_trigger_day_spin)
	right_v.add_child(meta_g)
	right_v.add_child(_story_play_once_check)

	var steps_lbl := Label.new()
	steps_lbl.text = "스토리 steps JSON 배열 편집 후 저장 또는 테스트 재생:"
	right_v.add_child(steps_lbl)
	_story_detail_text = TextEdit.new()
	_story_detail_text.editable = true
	_story_detail_text.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right_v.add_child(_story_detail_text)

	_story_status_label = Label.new()
	right_v.add_child(_story_status_label)

	var btn_hb := HBoxContainer.new()
	btn_hb.add_theme_constant_override("separation", 10)
	var b_new := Button.new()
	b_new.text = "새 스토리"
	AssetManager.style_cta_button(b_new, "slate", 6)
	b_new.pressed.connect(_clear_story_form)
	var b_save := Button.new()
	b_save.text = "스토리 JSON 저장"
	AssetManager.style_cta_button(b_save, "emerald", 6)
	b_save.pressed.connect(_on_story_save_pressed)
	_story_delete_button = Button.new()
	_story_delete_button.text = "삭제"
	AssetManager.style_cta_button(_story_delete_button, "crimson", 6)
	_story_delete_button.pressed.connect(_on_story_delete_pressed)
	var play_btn := Button.new()
	play_btn.text = "테스트 재생 (StoryPlayerOverlay)"
	AssetManager.style_cta_button(play_btn, "azure", 6)
	play_btn.pressed.connect(_on_play_selected_story_pressed)
	btn_hb.add_child(b_new)
	btn_hb.add_child(b_save)
	btn_hb.add_child(_story_delete_button)
	btn_hb.add_child(play_btn)
	right_v.add_child(btn_hb)

	tab_ctrl.add_child(story_tab)


func _populate_story_dropdown(opt: OptionButton, select_story_id: String = "") -> void:
	if opt == null:
		return
	opt.clear()
	opt.add_item("(없음)")
	opt.set_item_metadata(0, "")
	var sel_idx: int = 0
	for st in DataManager.stories:
		var sid: String = str(st.get("id", ""))
		var title: String = str(st.get("title", sid))
		var idx: int = opt.item_count
		opt.add_item("%s (%s)" % [title, sid])
		opt.set_item_metadata(idx, sid)
		if not select_story_id.is_empty() and sid == select_story_id:
			sel_idx = idx
	opt.select(sel_idx)


func _populate_event_story_options(select_story_id: String = "") -> void:
	_populate_story_dropdown(event_story_option, select_story_id)


func _populate_research_prereq_options(select_res_id: String = "") -> void:
	if _res_prereq_option == null:
		return
	_res_prereq_option.clear()
	_res_prereq_option.add_item("(없음)")
	_res_prereq_option.set_item_metadata(0, "")
	var sel: int = 0
	for r in DataManager.researches:
		var rid: String = str(r.get("id", ""))
		if rid == _selected_research_id and not rid.is_empty():
			continue
		var idx: int = _res_prereq_option.item_count
		_res_prereq_option.add_item("%s (%s)" % [str(r.get("name", rid)), rid])
		_res_prereq_option.set_item_metadata(idx, rid)
		if not select_res_id.is_empty() and rid == select_res_id:
			sel = idx
	_res_prereq_option.select(sel)


func _rebuild_research_unlock_checkboxes() -> void:
	var t_cont: VBoxContainer = _res_tower_checks.get("_container") as VBoxContainer
	var e_cont: VBoxContainer = _res_equip_checks.get("_container") as VBoxContainer
	if t_cont != null:
		GlobalData.clear_children(t_cont)
		_res_tower_checks.clear()
		_res_tower_checks["_container"] = t_cont
		for tw in DataManager.towers:
			var tid: String = str(tw.get("id", ""))
			var cb := CheckBox.new()
			cb.text = "%s (%s)" % [str(tw.get("name", tid)), tid]
			t_cont.add_child(cb)
			_res_tower_checks[tid] = cb
	if e_cont != null:
		GlobalData.clear_children(e_cont)
		_res_equip_checks.clear()
		_res_equip_checks["_container"] = e_cont
		for eq in DataManager.equipments:
			var eid: String = str(eq.get("id", ""))
			var cb := CheckBox.new()
			cb.text = "[%s] %s (%s)" % [DataManager.normalize_rarity(eq.get("rarity", "N")), str(eq.get("name", eid)), eid]
			e_cont.add_child(cb)
			_res_equip_checks[eid] = cb


func _on_story_preview_selected(index: int) -> void:
	if _story_list == null or index < 0 or index >= _story_list.item_count:
		return
	var target_path: String = str(_story_list.get_item_metadata(index))
	var st: Dictionary = _find_entry_by_key(DataManager.stories, "_file_path", target_path)
	if st.is_empty():
		return
	_selected_story_path = str(st.get("_file_path", target_path))
	if _story_id_edit != null:
		_story_id_edit.text = str(st.get("id", ""))
	if _story_title_edit != null:
		_story_title_edit.text = str(st.get("title", ""))
	if _story_trigger_type_option != null:
		var tt: String = str(st.get("trigger_type", "MANUAL"))
		for i in range(_story_trigger_type_option.item_count):
			if _story_trigger_type_option.get_item_text(i) == tt:
				_story_trigger_type_option.select(i)
				break
	if _story_trigger_season_option != null:
		_select_option_by_meta(_story_trigger_season_option, str(st.get("trigger_season", "")))
	if _story_trigger_year_spin != null:
		_story_trigger_year_spin.value = int(st.get("trigger_year", 0))
	if _story_trigger_day_spin != null:
		_story_trigger_day_spin.value = int(st.get("trigger_day", 0))
	if _story_play_once_check != null:
		_story_play_once_check.button_pressed = bool(st.get("play_once", true))
	if _story_detail_text != null:
		_story_detail_text.text = JSON.stringify(st.get("steps", []), "\t")
	if _story_delete_button != null:
		_story_delete_button.disabled = false
	_set_editor_status(_story_status_label, "불러옴: %s" % _selected_story_path.get_file())


func _clear_story_form() -> void:
	_selected_story_path = ""
	if _story_list != null:
		_story_list.deselect_all()
	if _story_id_edit != null:
		_story_id_edit.text = ""
	if _story_title_edit != null:
		_story_title_edit.text = ""
	if _story_trigger_type_option != null:
		_story_trigger_type_option.select(0)
	if _story_trigger_season_option != null:
		_story_trigger_season_option.select(0)
	if _story_trigger_year_spin != null:
		_story_trigger_year_spin.value = 0
	if _story_trigger_day_spin != null:
		_story_trigger_day_spin.value = 0
	if _story_play_once_check != null:
		_story_play_once_check.button_pressed = true
	if _story_detail_text != null:
		_story_detail_text.text = JSON.stringify([{"speaker": "내레이션", "text": "새 스토리 대사를 입력하세요."}], "\t")
	if _story_delete_button != null:
		_story_delete_button.disabled = true
	_set_editor_status(_story_status_label, "새 스토리 작성 모드입니다.")


func _on_story_save_pressed() -> void:
	var sid: String = _story_id_edit.text.strip_edges() if _story_id_edit != null else ""
	var title_str: String = _story_title_edit.text.strip_edges() if _story_title_edit != null else ""
	if title_str.is_empty():
		_set_editor_status(_story_status_label, "오류: 스토리 제목을 입력해 주세요.", false)
		return
	var steps_arr: Array = []
	var raw_txt: String = _story_detail_text.text.strip_edges() if _story_detail_text != null else "[]"
	if not raw_txt.is_empty():
		var parsed: Variant = JSON.parse_string(raw_txt)
		if parsed is Array:
			steps_arr = parsed
		elif parsed is Dictionary and parsed.has("steps") and parsed["steps"] is Array:
			steps_arr = parsed["steps"]
		else:
			_set_editor_status(_story_status_label, "오류: steps JSON 배열 형식이 올바르지 않습니다.", false)
			return
	var ttype: String = _story_trigger_type_option.get_item_text(_story_trigger_type_option.selected) if _story_trigger_type_option != null else "MANUAL"
	var tseason: String = str(_story_trigger_season_option.get_item_metadata(_story_trigger_season_option.selected)) if _story_trigger_season_option != null and _story_trigger_season_option.selected >= 0 else ""
	var payload: Dictionary = {
		"id": sid,
		"title": title_str,
		"trigger_type": ttype,
		"trigger_season": tseason,
		"trigger_year": int(_story_trigger_year_spin.value) if _story_trigger_year_spin != null else 0,
		"trigger_day": int(_story_trigger_day_spin.value) if _story_trigger_day_spin != null else 0,
		"play_once": _story_play_once_check.button_pressed if _story_play_once_check != null else true,
		"steps": steps_arr,
	}
	var saved_path: String = DataManager.save_story(payload, _selected_story_path)
	if saved_path.is_empty():
		_set_editor_status(_story_status_label, "저장 실패: stories 디렉토리 쓰기 권한을 확인하세요.", false)
		return
	_selected_story_path = saved_path
	_refresh_lists()
	var saved_st: Dictionary = _find_entry_by_key(DataManager.stories, "_file_path", saved_path)
	if not saved_st.is_empty() and _story_id_edit != null:
		_story_id_edit.text = str(saved_st.get("id", sid))
	if _story_delete_button != null:
		_story_delete_button.disabled = false
	_set_editor_status(_story_status_label, "저장 완료: %s" % saved_path.get_file())


func _on_story_delete_pressed() -> void:
	if _selected_story_path.is_empty():
		return
	var fname: String = _selected_story_path.get_file()
	if DataManager.delete_data_file(_selected_story_path):
		_clear_story_form()
		_set_editor_status(_story_status_label, "삭제 완료: %s" % fname)
	else:
		_set_editor_status(_story_status_label, "삭제 실패: 파일을 찾을 수 없습니다.", false)


func _on_play_selected_story_pressed() -> void:
	if _story_list == null or _story_preview_overlay == null:
		return
	var sel := _story_list.get_selected_items()
	if sel.is_empty():
		return
	var target_path: String = str(_story_list.get_item_metadata(sel[0]))
	var st: Dictionary = _find_entry_by_key(DataManager.stories, "_file_path", target_path)
	if not st.is_empty():
		_story_preview_overlay.play_story(st)


func _populate_job_options(category: String, select_job: String = "", select_group: String = "") -> void:
	var hier := DataManager.normalize_class_hierarchy(select_group, select_job, category)
	var target_group: String = select_group if DataManager.CLASS_GROUPS.has(select_group) else str(hier["class_group"])
	var target_sub: String = select_job if not select_job.is_empty() else str(hier["sub_class"])

	if hero_class_group_option != null:
		hero_class_group_option.clear()
		var groups: Array = DataManager.get_class_groups_for_category(category)
		if not groups.has(target_group):
			target_group = str(groups[0])
		var g_sel: int = 0
		for i in range(groups.size()):
			var g_name: String = str(groups[i])
			var g_info: Dictionary = DataManager.get_class_group_info(g_name)
			hero_class_group_option.add_item("%s (%s)" % [g_name, str(g_info.get("trait_name", ""))])
			hero_class_group_option.set_item_metadata(i, g_name)
			if g_name == target_group:
				g_sel = i
		hero_class_group_option.select(g_sel)

	hero_job_option.clear()
	var subs: Array = DataManager.get_sub_classes_for_group(target_group)
	var target_idx: int = 0
	for i in range(subs.size()):
		var sub_name: String = str(subs[i])
		var sub_info: Dictionary = DataManager.get_sub_class_info(sub_name)
		var trait_lbl: String = str(sub_info.get("sub_trait_label", ""))
		hero_job_option.add_item("%s (%s)" % [sub_name, trait_lbl] if not trait_lbl.is_empty() else sub_name)
		hero_job_option.set_item_metadata(i, sub_name)
		if not target_sub.is_empty() and sub_name == target_sub:
			target_idx = i
	hero_job_option.select(target_idx)


func _on_hero_class_group_changed(index: int) -> void:
	if hero_class_group_option == null or index < 0 or index >= hero_class_group_option.item_count:
		return
	var cg: String = str(hero_class_group_option.get_item_metadata(index))
	var cat: String = DataManager.ROLE_CATEGORIES[maxi(0, hero_category_option.selected)]
	_populate_job_options(cat, "", cg)


func _on_hero_category_changed(index: int) -> void:
	if index < 0 or index >= DataManager.ROLE_CATEGORIES.size():
		return
	_populate_job_options(DataManager.ROLE_CATEGORIES[index])


func _find_entry_by_key(arr: Array[Dictionary], key: String, val: String) -> Dictionary:
	for d in arr:
		if str(d.get(key, "")) == val:
			return d
	return {}


func _select_option_by_meta(opt: OptionButton, target_meta: String) -> void:
	if opt == null:
		return
	for i in range(opt.item_count):
		if str(opt.get_item_metadata(i)) == target_meta:
			opt.select(i)
			return
	if opt.item_count > 0:
		opt.select(0)


func _on_reload_all_pressed() -> void:
	DataManager.reload_all_data()
	_set_editor_status(hero_status_label, "영웅 %d개 / 속성 %d개를 다시 불러왔습니다." % [DataManager.heroes.size(), DataManager.elements.size()])
	_set_editor_status(event_status_label, "이벤트 %d개를 다시 불러왔습니다." % DataManager.events.size())
	_set_editor_status(skill_status_label, "스킬 %d개를 다시 불러왔습니다." % DataManager.skills.size())
	_set_editor_status(equip_status_label, "장비 %d개를 다시 불러왔습니다." % DataManager.equipments.size())
	_set_editor_status(class_status_label, "직군 %d개를 다시 불러왔습니다." % DataManager.classes.size())
	_set_editor_status(dun_ev_status_label, "던전 이벤트 %d개를 다시 불러왔습니다." % DataManager.dungeon_events.size())
	_set_editor_status(dungeon_status_label, "던전 %d개를 다시 불러왔습니다." % DataManager.dungeons.size())
	_set_editor_status(enemy_status_label, "적 유닛 %d개를 다시 불러왔습니다." % DataManager.enemies.size())
	_set_editor_status(tower_status_label, "커스텀 타워 %d개를 다시 불러왔습니다." % DataManager.towers.size())
	_set_editor_status(item_status_label, "아이템 %d개를 다시 불러왔습니다." % DataManager.items.size())
	_set_editor_status(_res_status_label, "연구 %d개를 다시 불러왔습니다." % DataManager.researches.size())
	_set_editor_status(_story_status_label, "스토리 %d개를 다시 불러왔습니다." % DataManager.stories.size())


func _refresh_lists() -> void:
	var q_hero: String = _get_search_query("hero")
	hero_list.clear()
	for hero in DataManager.heroes:
		var elem_name: String = DataManager.get_element_name(str(hero.get("element", "FIRE")))
		var rarity: String = DataManager.normalize_rarity(hero.get("rarity", "N"))
		var is_named_h: bool = bool(hero.get("is_named", false))
		var src_tag: String = "[스토리]" if (is_named_h and str(hero.get("named_source", "NON_STORY")) == "STORY") else ("[스토리외]" if is_named_h else "")
		var named_mark: String = ("★" + src_tag) if is_named_h else ""
		var display_text: String = "%s[%s] %s [%s·%s / %s / %s]" % [
			named_mark, rarity, hero.get("name", "영웅"),
			DataManager.normalize_role_category(str(hero.get("role_category", "전위")), str(hero.get("job_class", ""))),
			hero.get("job_class", "탱커"), elem_name, hero.get("offense_rank", "전열"),
		]
		var hay: String = (display_text + " " + str(hero.get("id", ""))).to_lower()
		if not q_hero.is_empty() and hay.find(q_hero) == -1:
			continue
		var idx: int = hero_list.add_item(display_text)
		var path: String = str(hero.get("_file_path", ""))
		hero_list.set_item_metadata(idx, path)
		if not _selected_hero_path.is_empty() and path == _selected_hero_path:
			hero_list.select(idx)
	_update_list_count_title("hero", hero_list.item_count, DataManager.heroes.size())

	var q_ev: String = _get_search_query("event")
	event_list.clear()
	for ev in DataManager.events:
		var cat: String = str(ev.get("event_category", "NORMAL"))
		var cat_tag: String = "[반란]" if cat == "REBELLION" else ""
		var stage_tag: String = "[%d~%d단계]" % [int(ev.get("min_stage", 1)), int(ev.get("max_stage", 6))]
		var oa: Dictionary = ev.get("option_a", {})
		var ob: Dictionary = ev.get("option_b", {})
		var has_c_tag: String = "[3지]" if not str((ev.get("option_c", {}) as Dictionary).get("text", "")).is_empty() else ""
		var has_hero_rw: bool = not str(oa.get("recruit_hero_id", "")).is_empty() or not str(ob.get("recruit_hero_id", "")).is_empty()
		var has_eq_rw: bool = not str(oa.get("grant_equip_id", "")).is_empty() or not str(ob.get("grant_equip_id", "")).is_empty()
		var rw_tag: String = "★[영웅]" if has_hero_rw else ("★[장비]" if has_eq_rw else "")
		var txt: String = "%s%s%s%s %s" % [rw_tag, cat_tag, stage_tag, has_c_tag, str(ev.get("title", "이벤트"))]
		if not q_ev.is_empty() and (txt + " " + str(ev.get("id", ""))).to_lower().find(q_ev) == -1:
			continue
		var idx: int = event_list.add_item(txt)
		var path: String = str(ev.get("_file_path", ""))
		event_list.set_item_metadata(idx, path)
		if not _selected_event_path.is_empty() and path == _selected_event_path:
			event_list.select(idx)
	_update_list_count_title("event", event_list.item_count, DataManager.events.size())

	if _story_list != null:
		var q_st: String = _get_search_query("story")
		_story_list.clear()
		for st in DataManager.stories:
			var sid: String = str(st.get("id", ""))
			var ttype: String = str(st.get("trigger_type", "MANUAL"))
			var txt: String = "[%s] %s (%s)" % [ttype, str(st.get("title", sid)), sid]
			if not q_st.is_empty() and txt.to_lower().find(q_st) == -1:
				continue
			var s_idx: int = _story_list.add_item(txt)
			var spath: String = str(st.get("_file_path", ""))
			_story_list.set_item_metadata(s_idx, spath)
			if not _selected_story_path.is_empty() and spath == _selected_story_path:
				_story_list.select(s_idx)
		_update_list_count_title("story", _story_list.item_count, DataManager.stories.size())

	var q_sk: String = _get_search_query("skill")
	skill_list.clear()
	for s in DataManager.skills:
		var eff_cnt: int = (s.get("effects", []) as Array).size()
		var s_id: String = str(s["id"])
		var d_type: String = DataManager.get_skill_damage_type(s)
		var m_cost: int = DataManager.get_skill_mana_cost(s)
		var txt: String = "[%s|MP%d] %s (효과 %d개, CD %d)" % [d_type, m_cost, s["name"], eff_cnt, int(s["cooldown"])]
		if not q_sk.is_empty() and (txt + " " + s_id).to_lower().find(q_sk) == -1:
			continue
		var idx: int = skill_list.add_item(txt)
		skill_list.set_item_metadata(idx, s_id)
		if not _selected_skill_id.is_empty() and s_id == _selected_skill_id:
			skill_list.select(idx)
	_update_list_count_title("skill", skill_list.item_count, DataManager.skills.size())

	var q_eq: String = _get_search_query("equip")
	equip_list.clear()
	for eq in DataManager.equipments:
		var r: String = DataManager.normalize_rarity(eq.get("rarity", "N"))
		var slot_lbl: String = DataManager.get_slot_label(str(eq.get("slot_type", "WEAPON")))
		var named_mark: String = "★" if bool(eq.get("is_named", false)) else ""
		var craft_tag: String = "" if bool(eq.get("craftable_in_blacksmith", not bool(eq.get("is_named", false)))) else "[제작불가]"
		var e_id: String = str(eq.get("id", ""))
		var txt: String = "%s%s[%s][%s] %s" % [named_mark, craft_tag, r, slot_lbl, str(eq.get("name", "장비"))]
		if not q_eq.is_empty() and (txt + " " + e_id).to_lower().find(q_eq) == -1:
			continue
		var idx: int = equip_list.add_item(txt)
		equip_list.set_item_metadata(idx, e_id)
		if not _selected_equip_id.is_empty() and e_id == _selected_equip_id:
			equip_list.select(idx)
	_update_list_count_title("equip", equip_list.item_count, DataManager.equipments.size())

	var q_cl: String = _get_search_query("class")
	class_list.clear()
	for c in DataManager.classes:
		var cid: String = str(c.get("id", ""))
		var cg: String = str(c.get("class_group", DataManager.get_class_group_for_sub_class(cid)))
		var txt: String = "[%s] %s (이동+%d / 전투+%d)" % [cg, str(c.get("name", cid)), int(c.get("move_fatigue_cost", 4)), int(c.get("battle_fatigue_cost", 10))]
		if not q_cl.is_empty() and (txt + " " + cid).to_lower().find(q_cl) == -1:
			continue
		var idx: int = class_list.add_item(txt)
		class_list.set_item_metadata(idx, cid)
		if not _selected_class_id.is_empty() and cid == _selected_class_id:
			class_list.select(idx)
	_update_list_count_title("class", class_list.item_count, DataManager.classes.size())

	var q_de: String = _get_search_query("dun_ev")
	dungeon_event_list.clear()
	for dev in DataManager.dungeon_events:
		var dev_id: String = str(dev.get("id", ""))
		var ch_cnt: int = (dev.get("choices", []) as Array).size()
		var txt: String = "[%d~%d단계] %s (선택지 %d개)" % [int(dev.get("min_stage", 1)), int(dev.get("max_stage", 6)), str(dev.get("title", dev_id)), ch_cnt]
		if not q_de.is_empty() and (txt + " " + dev_id).to_lower().find(q_de) == -1:
			continue
		var idx: int = dungeon_event_list.add_item(txt)
		dungeon_event_list.set_item_metadata(idx, dev_id)
		if not _selected_dun_ev_id.is_empty() and dev_id == _selected_dun_ev_id:
			dungeon_event_list.select(idx)
	_update_list_count_title("dun_ev", dungeon_event_list.item_count, DataManager.dungeon_events.size())

	var q_dun: String = _get_search_query("dungeon")
	dungeon_list.clear()
	for d in DataManager.dungeons:
		var did: String = str(d.get("id", ""))
		var dtype: String = str(d.get("dungeon_type", "FIELD_GRID"))
		var drop_cnt: int = (d.get("drop_equipment_ids", []) as Array).size()
		var txt: String = "[%s +%.2f] %s (드랍 %d종)" % [dtype, float(d.get("difficulty_bonus", 0.0)), str(d.get("name", did)), drop_cnt]
		if not q_dun.is_empty() and (txt + " " + did).to_lower().find(q_dun) == -1:
			continue
		var idx: int = dungeon_list.add_item(txt)
		dungeon_list.set_item_metadata(idx, did)
		if not _selected_dungeon_id.is_empty() and did == _selected_dungeon_id:
			dungeon_list.select(idx)
	_update_list_count_title("dungeon", dungeon_list.item_count, DataManager.dungeons.size())

	_rebuild_dungeon_drop_checkboxes()

	var q_en: String = _get_search_query("enemy")
	enemy_list.clear()
	for en in DataManager.enemies:
		var eid: String = str(en.get("id", ""))
		var etype: String = str(en.get("enemy_type", "NORMAL"))
		var ecat: String = str(en.get("category", "MONSTER"))
		var earch: String = str(en.get("archetype", "SWARMER"))
		var el_name: String = DataManager.get_element_name(str(en.get("element", "FIRE")))
		var txt: String = "[%.2f~%.2f][%s·%s][%s][%s] %s (HP %d)" % [
			float(en.get("min_difficulty", 1.0)), float(en.get("max_difficulty", 99.0)),
			ecat, earch, etype, el_name, str(en.get("name", eid)), int(en.get("max_hp", 50)),
		]
		if not q_en.is_empty() and (txt + " " + eid).to_lower().find(q_en) == -1:
			continue
		var idx: int = enemy_list.add_item(txt)
		enemy_list.set_item_metadata(idx, eid)
		if not _selected_enemy_id.is_empty() and eid == _selected_enemy_id:
			enemy_list.select(idx)
	_update_list_count_title("enemy", enemy_list.item_count, DataManager.enemies.size())

	_rebuild_enemy_skill_checkboxes()

	var q_tw: String = _get_search_query("tower")
	tower_list.clear()
	for tw in DataManager.towers:
		var tid: String = str(tw.get("id", ""))
		var el_name: String = DataManager.get_element_name(str(tw.get("element", "FIRE")))
		var role_str: String = str(tw.get("tower_role", "ATTACK"))
		var txt: String = "[%s][%s][%s] %s" % [role_str, el_name, str(tw.get("target_scope", "SINGLE_FRONT")), str(tw.get("name", tid))]
		if not q_tw.is_empty() and (txt + " " + tid).to_lower().find(q_tw) == -1:
			continue
		var idx: int = tower_list.add_item(txt)
		tower_list.set_item_metadata(idx, tid)
		if not _selected_tower_id.is_empty() and tid == _selected_tower_id:
			tower_list.select(idx)
	_update_list_count_title("tower", tower_list.item_count, DataManager.towers.size())

	var q_it: String = _get_search_query("item")
	item_list.clear()
	for it in DataManager.items:
		var iid: String = str(it.get("id", ""))
		var r: String = DataManager.normalize_rarity(it.get("rarity", "N"))
		var itype: String = str(it.get("item_type", "HEAL_HP"))
		var p_val: float = snappedf(float(it.get("power", 0.0)), 0.01)
		var txt: String = "[%s][%s] %s (수치 %s)" % [r, itype, str(it.get("name", iid)), str(p_val)]
		if not q_it.is_empty() and (txt + " " + iid).to_lower().find(q_it) == -1:
			continue
		var idx: int = item_list.add_item(txt)
		item_list.set_item_metadata(idx, iid)
		if not _selected_item_id.is_empty() and iid == _selected_item_id:
			item_list.select(idx)
	_update_list_count_title("item", item_list.item_count, DataManager.items.size())

	if _res_list != null:
		var q_res: String = _get_search_query("research")
		_res_list.clear()
		for r in DataManager.researches:
			var rid: String = str(r.get("id", ""))
			var txt: String = "[%d일] %s (%s)" % [int(r.get("duration_days", 1)), str(r.get("name", rid)), rid]
			if not q_res.is_empty() and txt.to_lower().find(q_res) == -1:
				continue
			var idx: int = _res_list.add_item(txt)
			_res_list.set_item_metadata(idx, rid)
			if not _selected_research_id.is_empty() and rid == _selected_research_id:
				_res_list.select(idx)
		_update_list_count_title("research", _res_list.item_count, DataManager.researches.size())
		_rebuild_research_unlock_checkboxes()
		_populate_research_prereq_options("")


# ==========================================
# 1. 영웅 편집기 로직
# ==========================================
func _on_hero_selected(index: int) -> void:
	if index < 0 or index >= hero_list.item_count:
		return
	var target_path: String = str(hero_list.get_item_metadata(index))
	var hero: Dictionary = _find_entry_by_key(DataManager.heroes, "_file_path", target_path)
	if hero.is_empty():
		return
	_selected_hero_path = str(hero.get("_file_path", ""))
	hero_file_label.text = "파일: %s" % _selected_hero_path.get_file()

	hero_name_edit.text = str(hero.get("name", ""))
	hero_named_check.button_pressed = bool(hero.get("is_named", false))
	var src_idx: int = DataManager.NAMED_SOURCES.find(str(hero.get("named_source", "NONE")))
	hero_named_source_option.select(maxi(0, src_idx))
	hero_named_title_edit.text = str(hero.get("named_title", ""))
	hero_lore_edit.text = str(hero.get("lore", ""))
	_populate_hero_sig_equip_options(str(hero.get("signature_equip_id", "")))
	var r_idx: int = DataManager.RARITIES.find(DataManager.normalize_rarity(hero.get("rarity", "N")))
	hero_rarity_option.select(maxi(0, r_idx))

	var hier: Dictionary = DataManager.normalize_class_hierarchy(
		str(hero.get("class_group", "")),
		str(hero.get("sub_class", hero.get("job_class", ""))),
		str(hero.get("role_category", "전위"))
	)
	var cat: String = str(hier["role_category"])
	var cat_idx: int = DataManager.ROLE_CATEGORIES.find(cat)
	hero_category_option.select(maxi(0, cat_idx))
	_populate_job_options(cat, str(hier["sub_class"]), str(hier["class_group"]))

	_populate_element_options(str(hero.get("element", "")))
	_populate_hero_skill_options(
		str(hero.get("skill_id", "")),
		str(hero.get("skill2_id", "")),
		str(hero.get("ultimate_id", ""))
	)
	if hero_passive_option != null:
		_populate_skill_dropdown(hero_passive_option, str(hero.get("passive_skill_id", "")))
	hero_def_spin.value = int(hero.get("def", 10))
	hero_hp_spin.value = int(hero.get("max_hp", 50))
	hero_atk_spin.value = int(hero.get("ad", hero.get("atk", 15)))
	if hero_ap_spin != null:
		hero_ap_spin.value = int(hero.get("ap", hero.get("atk", 15)))
	if hero_max_mana_spin != null:
		hero_max_mana_spin.value = int(hero.get("max_mana", 85))
	if hero_mana_regen_spin != null:
		hero_mana_regen_spin.value = int(hero.get("mana_regen", 14))
	if hero_basic_type_option != null:
		_select_option_by_meta(hero_basic_type_option, str(hero.get("basic_attack_type", "AD")))
	var h_apts: Dictionary = hero.get("aptitudes", {})
	for ak in _hero_apt_spins:
		(_hero_apt_spins[ak] as SpinBox).value = int(h_apts.get(ak, 30))
	hero_speed_spin.value = int(hero.get("speed", 10))
	hero_heal_spin.value = int(hero.get("heal_power", 0))
	hero_dmg_bonus_spin.value = float(hero.get("dmg_bonus", 0.0))
	hero_crit_rate_spin.value = float(hero.get("crit_rate", 0.05))
	hero_crit_dmg_spin.value = float(hero.get("crit_dmg", 1.5))
	hero_armor_pen_spin.value = float(hero.get("armor_pen", 0.0))
	hero_final_mult_spin.value = float(hero.get("final_dmg_mult", 1.0))

	var rank_idx: int = RANK_OPTIONS.find(str(hero.get("offense_rank", "전열")))
	hero_rank_option.select(maxi(0, rank_idx))

	var zone_idx: int = ZONE_OPTIONS.find(str(hero.get("defense_zone", "성벽밖")))
	hero_zone_option.select(maxi(0, zone_idx))

	hero_skill_edit.text = str(hero.get("skill_description", ""))
	if hero_portrait_path_edit != null:
		hero_portrait_path_edit.text = str(hero.get("portrait_path", ""))
		_update_portrait_preview_tex(hero_portrait_path_edit, hero_portrait_preview, AssetManager.get_hero_portrait(hero))
	if hero_lock_temp_check != null:
		hero_lock_temp_check.button_pressed = bool(hero.get("lock_general_temperaments", false))
	var fixed_arr: Array = hero.get("fixed_temperaments", [])
	for tid in _hero_fixed_temp_checks:
		var cb: CheckBox = _hero_fixed_temp_checks[tid]
		cb.button_pressed = fixed_arr.has(tid)
	hero_delete_button.disabled = false
	hero_status_label.text = ""


func _on_hero_new_pressed() -> void:
	_clear_hero_form()
	_set_editor_status(hero_status_label, "새 영웅 작성 모드입니다. 입력 후 [JSON 파일로 저장]을 누르세요.")


func _on_hero_duplicate_pressed() -> void:
	_selected_hero_path = ""
	hero_list.deselect_all()
	hero_file_label.text = "파일: (복제본 — 새 파일로 저장됨)"
	if not hero_name_edit.text.strip_edges().is_empty():
		hero_name_edit.text += " 변종"
	hero_delete_button.disabled = true
	_set_editor_status(hero_status_label, "현재 영웅을 복제했습니다. 수정 후 저장하면 새 파일로 생성됩니다.")


func _clear_hero_form() -> void:
	_selected_hero_path = ""
	hero_list.deselect_all()
	hero_file_label.text = "파일: (새 파일로 저장됨)"
	hero_name_edit.text = ""
	hero_named_check.button_pressed = false
	hero_named_source_option.select(0)
	hero_named_title_edit.text = ""
	hero_lore_edit.text = ""
	_populate_hero_sig_equip_options("")
	hero_rarity_option.select(0)
	hero_category_option.select(0)
	_populate_job_options(DataManager.ROLE_CATEGORIES[0])
	_populate_element_options()
	_populate_hero_skill_options("", "", "")
	if hero_passive_option != null:
		_populate_skill_dropdown(hero_passive_option, "")
	hero_def_spin.value = 10
	hero_hp_spin.value = 60
	hero_atk_spin.value = 18
	if hero_ap_spin != null:
		hero_ap_spin.value = 10
	if hero_max_mana_spin != null:
		hero_max_mana_spin.value = 85
	if hero_mana_regen_spin != null:
		hero_mana_regen_spin.value = 14
	if hero_basic_type_option != null:
		hero_basic_type_option.select(0)
	for ak in _hero_apt_spins:
		(_hero_apt_spins[ak] as SpinBox).value = 30
	hero_speed_spin.value = 12
	hero_heal_spin.value = 0
	hero_dmg_bonus_spin.value = 0.0
	hero_crit_rate_spin.value = 0.05
	hero_crit_dmg_spin.value = 1.5
	hero_armor_pen_spin.value = 0.0
	hero_final_mult_spin.value = 1.0
	hero_rank_option.select(0)
	hero_zone_option.select(1)
	hero_skill_edit.text = ""
	if hero_portrait_path_edit != null:
		hero_portrait_path_edit.text = ""
		_update_portrait_preview_tex(hero_portrait_path_edit, hero_portrait_preview)
	if hero_lock_temp_check != null:
		hero_lock_temp_check.button_pressed = false
	for tid in _hero_fixed_temp_checks:
		(_hero_fixed_temp_checks[tid] as CheckBox).button_pressed = false
	hero_delete_button.disabled = true


func _on_hero_save_pressed() -> void:
	var h_name: String = hero_name_edit.text.strip_edges()
	if h_name.is_empty():
		_set_editor_status(hero_status_label, "오류: 영웅 이름을 입력해 주세요.", false)
		return

	var cat: String = DataManager.ROLE_CATEGORIES[hero_category_option.selected]
	var cg: String = str(hero_class_group_option.get_item_metadata(maxi(0, hero_class_group_option.selected))) if hero_class_group_option != null and hero_class_group_option.item_count > 0 else ""
	var job: String = str(hero_job_option.get_item_metadata(maxi(0, hero_job_option.selected))) if hero_job_option.item_count > 0 else "방패수호자"
	if job.is_empty():
		var jobs: Array = DataManager.get_job_classes_for_category(cat)
		job = str(jobs[clampi(hero_job_option.selected, 0, jobs.size() - 1)])

	var rarity: String = _get_selected_rarity()
	var rules: Dictionary = DataManager.get_skill_slot_rules(rarity)
	var is_named_hero: bool = hero_named_check.button_pressed
	var named_source_val: String = str(hero_named_source_option.get_item_metadata(maxi(0, hero_named_source_option.selected)))
	if not is_named_hero:
		named_source_val = "NONE"
	elif named_source_val == "NONE":
		named_source_val = "NON_STORY"

	var fixed_temps_save: Array[String] = []
	for tid in _hero_fixed_temp_checks:
		var cb: CheckBox = _hero_fixed_temp_checks[tid]
		if cb.button_pressed:
			fixed_temps_save.append(str(tid))
	var lock_temp_save: bool = (hero_lock_temp_check.button_pressed if hero_lock_temp_check != null else false) or is_named_hero or not fixed_temps_save.is_empty()
	var pas_id: String = _get_selected_dropdown_skill_id(hero_passive_option) if hero_passive_option != null else _get_existing_hero_passive_skill_id(_selected_hero_path)

	var h_ad_s: int = int(hero_atk_spin.value)
	var h_ap_s: int = int(hero_ap_spin.value) if hero_ap_spin != null else h_ad_s
	var h_apts_save: Dictionary = {}
	for ak in _hero_apt_spins:
		h_apts_save[ak] = int((_hero_apt_spins[ak] as SpinBox).value)
	var payload: Dictionary = {
		"name": h_name,
		"is_named": is_named_hero,
		"named_source": named_source_val,
		"named_title": hero_named_title_edit.text.strip_edges(),
		"lore": hero_lore_edit.text.strip_edges(),
		"signature_equip_id": _get_selected_dropdown_skill_id(hero_sig_equip_option),
		"fixed_temperaments": fixed_temps_save,
		"lock_general_temperaments": lock_temp_save,
		"rarity": rarity,
		"role_category": cat,
		"class_group": cg if not cg.is_empty() else DataManager.get_class_group_for_sub_class(job),
		"sub_class": job,
		"job_class": job,
		"element": _get_selected_element_id(),
		"max_hp": int(hero_hp_spin.value),
		"max_mana": int(hero_max_mana_spin.value) if hero_max_mana_spin != null else 85,
		"mana_regen": int(hero_mana_regen_spin.value) if hero_mana_regen_spin != null else 14,
		"ad": h_ad_s,
		"ap": h_ap_s,
		"atk": maxi(h_ad_s, h_ap_s),
		"basic_attack_type": _get_selected_dropdown_skill_id(hero_basic_type_option) if hero_basic_type_option != null else "AD",
		"aptitudes": h_apts_save,
		"def": int(hero_def_spin.value),
		"heal_power": int(hero_heal_spin.value),
		"speed": int(hero_speed_spin.value),
		"dmg_bonus": hero_dmg_bonus_spin.value,
		"crit_rate": hero_crit_rate_spin.value,
		"crit_dmg": hero_crit_dmg_spin.value,
		"armor_pen": hero_armor_pen_spin.value,
		"final_dmg_mult": hero_final_mult_spin.value,
		"offense_rank": RANK_OPTIONS[hero_rank_option.selected],
		"defense_zone": ZONE_OPTIONS[hero_zone_option.selected],
		"skill_id": _get_selected_dropdown_skill_id(hero_skill_option) if bool(rules["active1"]) else "",
		"skill2_id": _get_selected_dropdown_skill_id(hero_skill2_option) if bool(rules["active2"]) else "",
		"ultimate_id": _get_selected_dropdown_skill_id(hero_ultimate_option) if bool(rules["ultimate"]) else "",
		"passive_skill_id": pas_id,
		"skill_description": hero_skill_edit.text.strip_edges(),
		"portrait_path": hero_portrait_path_edit.text.strip_edges() if hero_portrait_path_edit != null else "",
	}

	var saved_path: String = DataManager.save_hero(payload, _selected_hero_path)
	if saved_path.is_empty():
		_set_editor_status(hero_status_label, "저장 실패: 파일 쓰기 권한을 확인해 주세요.", false)
		return

	_selected_hero_path = saved_path
	_refresh_lists()
	hero_file_label.text = "파일: %s" % saved_path.get_file()
	hero_delete_button.disabled = false
	_set_editor_status(hero_status_label, "저장 완료: %s" % saved_path)


func _get_existing_hero_passive_skill_id(file_path: String) -> String:
	if file_path.is_empty():
		return ""
	for h in DataManager.heroes:
		if str(h.get("_file_path", "")) == file_path:
			return str(h.get("passive_skill_id", "")).strip_edges()
	return ""


func _on_hero_delete_pressed() -> void:
	if _selected_hero_path.is_empty():
		return
	var deleted_name: String = _selected_hero_path.get_file()
	if DataManager.delete_data_file(_selected_hero_path):
		_clear_hero_form()
		_set_editor_status(hero_status_label, "삭제 완료: %s" % deleted_name)
	else:
		_set_editor_status(hero_status_label, "삭제 실패: 파일을 찾을 수 없습니다.", false)


# ==========================================
# 2. 정책 이벤트 편집기 로직
# ==========================================
func _apply_event_opt_extras(opt_key: String, opt: Dictionary) -> void:
	var ex: Dictionary = _ev_opt_extras.get(opt_key, {})
	if ex.is_empty():
		return
	var deltas: Dictionary = opt.get("deltas", {})
	if opt_key == "option_c":
		(ex["text"] as LineEdit).text = str(opt.get("text", ""))
		(ex["food"] as SpinBox).value = int(deltas.get("food", 0))
		(ex["materials"] as SpinBox).value = int(deltas.get("materials", 0))
		(ex["morale"] as SpinBox).value = int(deltas.get("morale", 0))
		(ex["gold"] as SpinBox).value = int(deltas.get("gold", 0))
		(ex["unrest"] as SpinBox).value = int(deltas.get("unrest", 0))
	(ex["wood"] as SpinBox).value = int(deltas.get("wood", 0))
	(ex["stone"] as SpinBox).value = int(deltas.get("stone", 0))
	(ex["wall_hp"] as SpinBox).value = int(deltas.get("wall_hp", 0))
	(ex["wall_atk"] as SpinBox).value = int(opt.get("wall_atk_bonus", 0))
	(ex["population"] as SpinBox).value = int(opt.get("population", 0))
	(ex["ap_delta"] as SpinBox).value = int(opt.get("ap_delta", 0))
	_select_option_by_meta(ex["force_dir"] as OptionButton, str(opt.get("force_work_directive", "")))
	_select_option_by_meta(ex["force_tax"] as OptionButton, str(opt.get("force_tax_policy", "")))
	_select_option_by_meta(ex["force_rat"] as OptionButton, str(opt.get("force_ration_policy", "")))
	(ex["force_days"] as SpinBox).value = int(opt.get("force_policy_days", 1))
	(ex["forced_sched"] as CheckBox).button_pressed = (str(opt.get("forced_schedule", "")) == "TOWN_LOCKDOWN")
	_populate_story_dropdown(ex["story"] as OptionButton, str(opt.get("story_id", "")))


func _build_event_opt_payload(opt_key: String, base_text: String, base_deltas: Dictionary, rec_hero: String, grant_eq: String, grant_it: String) -> Dictionary:
	var ex: Dictionary = _ev_opt_extras.get(opt_key, {})
	var deltas: Dictionary = base_deltas.duplicate()
	var out_text: String = base_text
	var out_hero: String = rec_hero
	var out_eq: String = grant_eq
	var out_it: String = grant_it
	var out: Dictionary = {}
	if not ex.is_empty():
		if opt_key == "option_c":
			out_text = (ex["text"] as LineEdit).text.strip_edges()
			deltas["food"] = int((ex["food"] as SpinBox).value)
			deltas["materials"] = int((ex["materials"] as SpinBox).value)
			deltas["morale"] = int((ex["morale"] as SpinBox).value)
			if int((ex["gold"] as SpinBox).value) != 0:
				deltas["gold"] = int((ex["gold"] as SpinBox).value)
			if int((ex["unrest"] as SpinBox).value) != 0:
				deltas["unrest"] = int((ex["unrest"] as SpinBox).value)
			out_hero = _get_selected_dropdown_skill_id(ex["hero"] as OptionButton)
			out_eq = _get_selected_dropdown_skill_id(ex["equip"] as OptionButton)
			out_it = _get_selected_dropdown_skill_id(ex["item"] as OptionButton)
		for dk in ["wood", "stone", "wall_hp"]:
			var dv: int = int((ex[dk] as SpinBox).value)
			if dv != 0:
				deltas[dk] = dv
		out["wall_atk_bonus"] = int((ex["wall_atk"] as SpinBox).value)
		out["population"] = int((ex["population"] as SpinBox).value)
		out["ap_delta"] = int((ex["ap_delta"] as SpinBox).value)
		out["force_work_directive"] = _get_selected_dropdown_skill_id(ex["force_dir"] as OptionButton)
		out["force_tax_policy"] = _get_selected_dropdown_skill_id(ex["force_tax"] as OptionButton)
		out["force_ration_policy"] = _get_selected_dropdown_skill_id(ex["force_rat"] as OptionButton)
		out["force_policy_days"] = int((ex["force_days"] as SpinBox).value)
		out["forced_schedule"] = "TOWN_LOCKDOWN" if (ex["forced_sched"] as CheckBox).button_pressed else ""
		out["story_id"] = _get_selected_dropdown_skill_id(ex["story"] as OptionButton)
	out["text"] = out_text
	out["deltas"] = deltas
	out["recruit_hero_id"] = out_hero
	out["grant_equip_id"] = out_eq
	out["grant_item_id"] = out_it
	return out


func _on_event_selected(index: int) -> void:
	if index < 0 or index >= event_list.item_count:
		return
	var target_path: String = str(event_list.get_item_metadata(index))
	var ev: Dictionary = _find_entry_by_key(DataManager.events, "_file_path", target_path)
	if ev.is_empty():
		return
	_selected_event_path = str(ev.get("_file_path", ""))
	event_file_label.text = "파일: %s" % _selected_event_path.get_file()

	event_title_edit.text = str(ev.get("title", ""))
	var cat_idx: int = DataManager.EVENT_CATEGORIES.find(str(ev.get("event_category", "NORMAL")))
	event_category_option.select(maxi(0, cat_idx))
	event_min_stage_option.select(clampi(int(ev.get("min_stage", 1)) - 1, 0, 5))
	event_max_stage_option.select(clampi(int(ev.get("max_stage", 6)) - 1, 0, 5))
	if event_once_check != null:
		event_once_check.button_pressed = bool(ev.get("once", false))
	_populate_event_story_options(str(ev.get("story_id", "")))
	event_desc_edit.text = str(ev.get("description", ""))

	var opt_a: Dictionary = ev.get("option_a", {})
	var deltas_a: Dictionary = opt_a.get("deltas", {})
	opt_a_text_edit.text = str(opt_a.get("text", ""))
	opt_a_food_spin.value = int(deltas_a.get("food", 0))
	opt_a_mat_spin.value = int(deltas_a.get("materials", 0))
	opt_a_morale_spin.value = int(deltas_a.get("morale", 0))
	opt_a_gold_spin.value = int(deltas_a.get("gold", 0))
	opt_a_unrest_spin.value = int(deltas_a.get("unrest", 0))

	var opt_b: Dictionary = ev.get("option_b", {})
	var deltas_b: Dictionary = opt_b.get("deltas", {})
	opt_b_text_edit.text = str(opt_b.get("text", ""))
	opt_b_food_spin.value = int(deltas_b.get("food", 0))
	opt_b_mat_spin.value = int(deltas_b.get("materials", 0))
	opt_b_morale_spin.value = int(deltas_b.get("morale", 0))
	opt_b_gold_spin.value = int(deltas_b.get("gold", 0))
	opt_b_unrest_spin.value = int(deltas_b.get("unrest", 0))

	var raw_c: Variant = ev.get("option_c", {})
	var opt_c: Dictionary = raw_c if typeof(raw_c) == TYPE_DICTIONARY else {}
	var has_c: bool = not str(opt_c.get("text", "")).strip_edges().is_empty()
	if _ev_opt_c_enable_check != null:
		_ev_opt_c_enable_check.button_pressed = has_c
	if _ev_opt_c_panel != null:
		_ev_opt_c_panel.visible = has_c

	_populate_event_reward_options(
		str(opt_a.get("recruit_hero_id", "")),
		str(opt_a.get("grant_equip_id", "")),
		str(opt_a.get("grant_item_id", "")),
		str(opt_b.get("recruit_hero_id", "")),
		str(opt_b.get("grant_equip_id", "")),
		str(opt_b.get("grant_item_id", "")),
		str(opt_c.get("recruit_hero_id", "")),
		str(opt_c.get("grant_equip_id", "")),
		str(opt_c.get("grant_item_id", ""))
	)
	_apply_event_opt_extras("option_a", opt_a)
	_apply_event_opt_extras("option_b", opt_b)
	_apply_event_opt_extras("option_c", opt_c)

	event_delete_button.disabled = false
	event_status_label.text = ""


func _on_event_new_pressed() -> void:
	_clear_event_form()
	_set_editor_status(event_status_label, "새 정책 이벤트 작성 모드입니다. 입력 후 [JSON 파일로 저장]을 누르세요.")


func _on_event_duplicate_pressed() -> void:
	_selected_event_path = ""
	event_list.deselect_all()
	event_file_label.text = "파일: (복제본 — 새 파일로 저장됨)"
	if not event_title_edit.text.strip_edges().is_empty():
		event_title_edit.text += " (복제)"
	event_delete_button.disabled = true
	_set_editor_status(event_status_label, "현재 정책 이벤트를 복제했습니다. 수정 후 저장하면 새 파일로 생성됩니다.")


func _clear_event_form() -> void:
	_selected_event_path = ""
	event_list.deselect_all()
	event_file_label.text = "파일: (새 파일로 저장됨)"
	event_title_edit.text = ""
	event_category_option.select(0)
	event_min_stage_option.select(0)
	event_max_stage_option.select(5)
	if event_once_check != null:
		event_once_check.button_pressed = false
	_populate_event_story_options("")
	event_desc_edit.text = ""
	opt_a_text_edit.text = ""
	opt_a_food_spin.value = 0
	opt_a_mat_spin.value = 0
	opt_a_morale_spin.value = 0
	opt_a_gold_spin.value = 0
	opt_a_unrest_spin.value = 0
	opt_b_text_edit.text = ""
	opt_b_food_spin.value = 0
	opt_b_mat_spin.value = 0
	opt_b_morale_spin.value = 0
	opt_b_gold_spin.value = 0
	opt_b_unrest_spin.value = 0
	if _ev_opt_c_enable_check != null:
		_ev_opt_c_enable_check.button_pressed = false
	if _ev_opt_c_panel != null:
		_ev_opt_c_panel.visible = false
	_populate_event_reward_options("", "", "", "", "", "", "", "", "")
	_apply_event_opt_extras("option_a", {})
	_apply_event_opt_extras("option_b", {})
	_apply_event_opt_extras("option_c", {})
	event_delete_button.disabled = true


func _on_event_save_pressed() -> void:
	var title: String = event_title_edit.text.strip_edges()
	if title.is_empty():
		_set_editor_status(event_status_label, "오류: 이벤트 제목을 입력해 주세요.", false)
		return

	var min_s: int = clampi(event_min_stage_option.selected + 1, 1, 6)
	var max_s: int = clampi(event_max_stage_option.selected + 1, min_s, 6)
	var cat_str: String = str(event_category_option.get_item_metadata(maxi(0, event_category_option.selected)))

	var deltas_a: Dictionary = {
		"food": int(opt_a_food_spin.value),
		"materials": int(opt_a_mat_spin.value),
		"morale": int(opt_a_morale_spin.value),
	}
	if int(opt_a_gold_spin.value) != 0:
		deltas_a["gold"] = int(opt_a_gold_spin.value)
	if int(opt_a_unrest_spin.value) != 0:
		deltas_a["unrest"] = int(opt_a_unrest_spin.value)

	var deltas_b: Dictionary = {
		"food": int(opt_b_food_spin.value),
		"materials": int(opt_b_mat_spin.value),
		"morale": int(opt_b_morale_spin.value),
	}
	if int(opt_b_gold_spin.value) != 0:
		deltas_b["gold"] = int(opt_b_gold_spin.value)
	if int(opt_b_unrest_spin.value) != 0:
		deltas_b["unrest"] = int(opt_b_unrest_spin.value)

	var payload: Dictionary = {
		"title": title,
		"description": event_desc_edit.text.strip_edges(),
		"event_category": cat_str,
		"min_stage": min_s,
		"max_stage": max_s,
		"once": (event_once_check.button_pressed if event_once_check != null else false),
		"story_id": (_get_selected_dropdown_skill_id(event_story_option) if event_story_option != null else ""),
		"option_a": _build_event_opt_payload("option_a", opt_a_text_edit.text.strip_edges(), deltas_a, _get_selected_dropdown_skill_id(opt_a_hero_option), _get_selected_dropdown_skill_id(opt_a_equip_option), _get_selected_dropdown_skill_id(opt_a_item_option)),
		"option_b": _build_event_opt_payload("option_b", opt_b_text_edit.text.strip_edges(), deltas_b, _get_selected_dropdown_skill_id(opt_b_hero_option), _get_selected_dropdown_skill_id(opt_b_equip_option), _get_selected_dropdown_skill_id(opt_b_item_option)),
	}
	if _ev_opt_c_enable_check != null and _ev_opt_c_enable_check.button_pressed:
		payload["option_c"] = _build_event_opt_payload("option_c", "", {}, "", "", "")

	var saved_path: String = DataManager.save_event(payload, _selected_event_path)
	if saved_path.is_empty():
		_set_editor_status(event_status_label, "저장 실패: 파일 쓰기 권한을 확인해 주세요.", false)
		return

	_selected_event_path = saved_path
	_refresh_lists()
	event_file_label.text = "파일: %s" % saved_path.get_file()
	event_delete_button.disabled = false
	_set_editor_status(event_status_label, "저장 완료: %s" % saved_path)


func _on_event_delete_pressed() -> void:
	if _selected_event_path.is_empty():
		return
	var deleted_name: String = _selected_event_path.get_file()
	if DataManager.delete_data_file(_selected_event_path):
		_clear_event_form()
		_set_editor_status(event_status_label, "삭제 완료: %s" % deleted_name)
	else:
		_set_editor_status(event_status_label, "삭제 실패: 파일을 찾을 수 없습니다.", false)


# ==========================================
# 3. 조립식 스킬 편집기 로직
# ==========================================
func _on_skill_selected(index: int) -> void:
	if index < 0 or index >= skill_list.item_count:
		return
	var sid: String = str(skill_list.get_item_metadata(index))
	var skill: Dictionary = DataManager.get_skill(sid)
	if skill.is_empty():
		return
	_selected_skill_id = sid
	skill_id_label.text = "스킬 ID: %s (skills.json)" % _selected_skill_id

	skill_name_edit.text = str(skill.get("name", ""))
	skill_cooldown_spin.value = int(skill.get("cooldown", 1))
	if skill_damage_type_option != null:
		_select_option_by_meta(skill_damage_type_option, DataManager.get_skill_damage_type(skill))
	if skill_mana_cost_spin != null:
		skill_mana_cost_spin.value = DataManager.get_skill_mana_cost(skill)
	var req_apts: Dictionary = DataManager.get_skill_required_aptitudes(skill)
	for ak in _skill_req_apt_spins:
		(_skill_req_apt_spins[ak] as SpinBox).value = int(req_apts.get(ak, 0))
	skill_desc_edit.text = str(skill.get("description", ""))

	_editing_effects.clear()
	for eff in skill.get("effects", []):
		_editing_effects.append(eff.duplicate(true))

	_selected_effect_idx = -1
	_refresh_skill_effect_list()
	skill_delete_button.disabled = false
	skill_status_label.text = ""


func _on_skill_new_pressed() -> void:
	_clear_skill_form()
	_set_editor_status(skill_status_label, "새 스킬 작성 모드입니다. 효과를 조립한 뒤 [JSON 파일로 저장]을 누르세요.")


func _on_skill_duplicate_pressed() -> void:
	_selected_skill_id = ""
	skill_list.deselect_all()
	skill_id_label.text = "스킬 ID: (복제본 — 새 스킬로 저장됨)"
	if not skill_name_edit.text.strip_edges().is_empty():
		skill_name_edit.text += " (복제)"
	skill_delete_button.disabled = true
	_set_editor_status(skill_status_label, "현재 스킬을 복제했습니다. 수정 후 저장하면 새 ID로 생성됩니다.")


func _clear_skill_form() -> void:
	_selected_skill_id = ""
	_editing_effects.clear()
	_selected_effect_idx = -1
	skill_list.deselect_all()
	skill_id_label.text = "스킬 ID: (새 스킬로 저장됨)"
	skill_name_edit.text = ""
	skill_cooldown_spin.value = 2
	if skill_damage_type_option != null:
		skill_damage_type_option.select(0)
	if skill_mana_cost_spin != null:
		skill_mana_cost_spin.value = 20
	for ak in _skill_req_apt_spins:
		(_skill_req_apt_spins[ak] as SpinBox).value = 0
	skill_desc_edit.text = ""
	effect_type_option.select(0)
	effect_scope_option.select(0)
	effect_mult_spin.value = 1.5
	effect_duration_spin.value = 2
	effect_bonus_crit_spin.value = 0.0
	effect_bonus_pen_spin.value = 0.0
	_refresh_skill_effect_list()
	skill_delete_button.disabled = true


func _refresh_skill_effect_list() -> void:
	skill_effect_list.clear()
	for i in range(_editing_effects.size()):
		var eff: Dictionary = _editing_effects[i]
		var e_type: String = str(eff.get("effect_type", "DAMAGE"))
		var scope: String = str(eff.get("target_scope", "SINGLE_FRONT"))
		var mult: float = float(eff.get("multiplier", 1.0))
		var dur: int = int(eff.get("duration", 0))
		var b_crit: float = float(eff.get("skill_bonus_crit_rate", 0.0))
		var b_pen: float = float(eff.get("skill_bonus_armor_pen", 0.0))

		var summary: String = "#%d [%s / %s] 계수:%.2f | 지속:%d" % [
			i + 1,
			StatusEffectManager.get_effect_label(e_type),
			scope,
			mult,
			dur,
		]
		if b_crit > 0.0 or b_pen > 0.0:
			summary += " (치명+%.0f%%, 방관+%.0f%%)" % [b_crit * 100.0, b_pen * 100.0]

		skill_effect_list.add_item(summary)

	if _selected_effect_idx >= 0 and _selected_effect_idx < _editing_effects.size():
		skill_effect_list.select(_selected_effect_idx)
		effect_update_button.disabled = false
		effect_remove_button.disabled = false
	else:
		_selected_effect_idx = -1
		effect_update_button.disabled = true
		effect_remove_button.disabled = true


func _on_skill_effect_selected(index: int) -> void:
	if index < 0 or index >= _editing_effects.size():
		return
	_selected_effect_idx = index
	var eff: Dictionary = _editing_effects[index]

	var t_idx: int = DataManager.EFFECT_TYPES.find(str(eff.get("effect_type", "DAMAGE")))
	effect_type_option.select(maxi(0, t_idx))

	var s_idx: int = DataManager.TARGET_SCOPES.find(str(eff.get("target_scope", "SINGLE_FRONT")))
	effect_scope_option.select(maxi(0, s_idx))

	effect_mult_spin.value = float(eff.get("multiplier", 1.0))
	effect_duration_spin.value = float(eff.get("duration", 0))
	effect_bonus_crit_spin.value = float(eff.get("skill_bonus_crit_rate", 0.0))
	effect_bonus_pen_spin.value = float(eff.get("skill_bonus_armor_pen", 0.0))

	effect_update_button.disabled = false
	effect_remove_button.disabled = false


func _read_effect_builder_dict() -> Dictionary:
	var e_type: String = str(effect_type_option.get_item_metadata(effect_type_option.selected))
	var scope: String = str(effect_scope_option.get_item_metadata(effect_scope_option.selected))
	return {
		"effect_type": e_type,
		"target_scope": scope,
		"multiplier": effect_mult_spin.value,
		"duration": int(effect_duration_spin.value),
		"skill_bonus_crit_rate": effect_bonus_crit_spin.value,
		"skill_bonus_armor_pen": effect_bonus_pen_spin.value,
	}


func _on_effect_add_pressed() -> void:
	_editing_effects.append(_read_effect_builder_dict())
	_selected_effect_idx = _editing_effects.size() - 1
	_refresh_skill_effect_list()


func _on_effect_update_pressed() -> void:
	if _selected_effect_idx < 0 or _selected_effect_idx >= _editing_effects.size():
		return
	_editing_effects[_selected_effect_idx] = _read_effect_builder_dict()
	_refresh_skill_effect_list()


func _on_effect_remove_pressed() -> void:
	if _selected_effect_idx < 0 or _selected_effect_idx >= _editing_effects.size():
		return
	_editing_effects.remove_at(_selected_effect_idx)
	_selected_effect_idx = -1
	_refresh_skill_effect_list()


func _on_skill_save_pressed() -> void:
	var s_name: String = skill_name_edit.text.strip_edges()
	if s_name.is_empty():
		skill_status_label.text = "오류: 스킬 이름을 입력해 주세요."
		return
	if _editing_effects.is_empty():
		skill_status_label.text = "오류: 최소 1개 이상의 효과 블록을 추가해 주세요."
		return

	var req_apts_save: Dictionary = {}
	for ak in _skill_req_apt_spins:
		var rv: int = int((_skill_req_apt_spins[ak] as SpinBox).value)
		if rv > 0:
			req_apts_save[ak] = rv
	var payload: Dictionary = {
		"name": s_name,
		"description": skill_desc_edit.text.strip_edges(),
		"cooldown": int(skill_cooldown_spin.value),
		"damage_type": _get_selected_dropdown_skill_id(skill_damage_type_option) if skill_damage_type_option != null else "AD",
		"mana_cost": int(skill_mana_cost_spin.value) if skill_mana_cost_spin != null else 20,
		"required_aptitudes": req_apts_save,
		"effects": _editing_effects.duplicate(true),
	}

	var saved_id: String = DataManager.save_skill(payload, _selected_skill_id)
	if saved_id.is_empty():
		skill_status_label.text = "저장 실패: skills.json 파일 쓰기 권한을 확인해 주세요."
		return

	_selected_skill_id = saved_id
	_refresh_lists()
	skill_id_label.text = "스킬 ID: %s (skills.json)" % saved_id
	skill_delete_button.disabled = false
	skill_status_label.text = "저장 완료: %s (%s)" % [DataManager.get_skills_file_path(), saved_id]


func _on_skill_delete_pressed() -> void:
	if _selected_skill_id.is_empty():
		return
	var target_id: String = _selected_skill_id
	if DataManager.delete_skill(target_id):
		_clear_skill_form()
		skill_status_label.text = "삭제 완료: %s" % target_id
	else:
		skill_status_label.text = "삭제 실패: 스킬을 찾을 수 없습니다."


# ==========================================
# 4. 모듈형 장비 편집기 로직 (data/equipments.json)
# ==========================================
func _on_equip_selected(index: int) -> void:
	if index < 0 or index >= equip_list.item_count:
		return
	var eid: String = str(equip_list.get_item_metadata(index))
	var eq: Dictionary = DataManager.get_equipment(eid)
	if eq.is_empty():
		return
	_selected_equip_id = eid
	equip_id_label.text = "장비 ID: %s (equipments.json)" % _selected_equip_id

	equip_name_edit.text = str(eq.get("name", ""))
	var r_idx: int = DataManager.RARITIES.find(DataManager.normalize_rarity(eq.get("rarity", "N")))
	equip_rarity_option.select(maxi(0, r_idx))

	var s_idx: int = DataManager.SLOT_TYPES.find(str(eq.get("slot_type", "WEAPON")))
	equip_slot_option.select(maxi(0, s_idx))

	var classes: Array = eq.get("allowed_classes", ["ALL"])
	equip_classes_edit.text = ", ".join(PackedStringArray(classes))

	equip_named_check.button_pressed = bool(eq.get("is_named", false))
	equip_craftable_check.button_pressed = bool(eq.get("craftable_in_blacksmith", not bool(eq.get("is_named", false))))
	equip_named_title_edit.text = str(eq.get("named_title", ""))
	_populate_equip_reference_options(
		str(eq.get("exclusive_hero_id", "")),
		str(eq.get("passive_skill_id", "")),
		str(eq.get("resonance_skill_id", ""))
	)

	var bonuses: Dictionary = eq.get("stat_bonuses", {})
	equip_hp_spin.value = float(bonuses.get("max_hp", 0.0))
	equip_atk_spin.value = float(bonuses.get("ad", bonuses.get("atk", 0.0)))
	if equip_ap_spin != null:
		equip_ap_spin.value = float(bonuses.get("ap", 0.0))
	if equip_max_mana_spin != null:
		equip_max_mana_spin.value = float(bonuses.get("max_mana", 0.0))
	if equip_mana_regen_spin != null:
		equip_mana_regen_spin.value = float(bonuses.get("mana_regen", 0.0))
	equip_def_spin.value = float(bonuses.get("def", 0.0))
	if equip_heal_spin != null:
		equip_heal_spin.value = float(bonuses.get("heal_power", 0.0))
	equip_speed_spin.value = float(bonuses.get("speed", 0.0))
	equip_dmg_bonus_spin.value = float(bonuses.get("dmg_bonus", 0.0))
	equip_crit_rate_spin.value = float(bonuses.get("crit_rate", 0.0))
	equip_crit_dmg_spin.value = float(bonuses.get("crit_dmg", 0.0))
	equip_armor_pen_spin.value = float(bonuses.get("armor_pen", 0.0))
	equip_final_mult_spin.value = float(bonuses.get("final_dmg_mult", 0.0))

	equip_desc_edit.text = str(eq.get("description", ""))
	equip_delete_button.disabled = false
	equip_status_label.text = ""


func _on_equip_new_pressed() -> void:
	_clear_equip_form()
	_set_editor_status(equip_status_label, "새 장비 작성 모드입니다. 입력 후 [JSON 파일로 저장]을 누르세요.")


func _on_equip_duplicate_pressed() -> void:
	_selected_equip_id = ""
	equip_list.deselect_all()
	equip_id_label.text = "장비 ID: (복제본 — 새 장비로 저장됨)"
	if not equip_name_edit.text.strip_edges().is_empty():
		equip_name_edit.text += " (복제)"
	equip_delete_button.disabled = true
	_set_editor_status(equip_status_label, "현재 장비를 복제했습니다. 수정 후 저장하세요.")


func _clear_equip_form() -> void:
	_selected_equip_id = ""
	equip_list.deselect_all()
	equip_id_label.text = "장비 ID: (새 장비로 저장됨)"
	equip_name_edit.text = ""
	equip_rarity_option.select(0)
	equip_slot_option.select(0)
	equip_classes_edit.text = "ALL"
	equip_named_check.button_pressed = false
	equip_craftable_check.button_pressed = true
	equip_named_title_edit.text = ""
	_populate_equip_reference_options("", "", "")
	equip_hp_spin.value = 0.0
	equip_atk_spin.value = 0.0
	if equip_ap_spin != null:
		equip_ap_spin.value = 0.0
	if equip_max_mana_spin != null:
		equip_max_mana_spin.value = 0.0
	if equip_mana_regen_spin != null:
		equip_mana_regen_spin.value = 0.0
	equip_def_spin.value = 0.0
	if equip_heal_spin != null:
		equip_heal_spin.value = 0.0
	equip_speed_spin.value = 0.0
	equip_dmg_bonus_spin.value = 0.0
	equip_crit_rate_spin.value = 0.0
	equip_crit_dmg_spin.value = 0.0
	equip_armor_pen_spin.value = 0.0
	equip_final_mult_spin.value = 0.0
	equip_desc_edit.text = ""
	equip_delete_button.disabled = true


func _on_equip_save_pressed() -> void:
	var e_name: String = equip_name_edit.text.strip_edges()
	if e_name.is_empty():
		_set_editor_status(equip_status_label, "오류: 장비 이름을 입력해 주세요.", false)
		return

	var allowed_classes: Array[String] = []
	for token in equip_classes_edit.text.split(",", false):
		var clean_tok: String = token.strip_edges()
		if not clean_tok.is_empty():
			allowed_classes.append(clean_tok)
	if allowed_classes.is_empty():
		allowed_classes.append("ALL")

	var rarity_str: String = equip_rarity_option.get_item_text(equip_rarity_option.selected)
	var slot_str: String = str(equip_slot_option.get_item_metadata(equip_slot_option.selected))

	var payload: Dictionary = {
		"name": e_name,
		"description": equip_desc_edit.text.strip_edges(),
		"rarity": rarity_str,
		"slot_type": slot_str,
		"is_named": equip_named_check.button_pressed,
		"craftable_in_blacksmith": equip_craftable_check.button_pressed,
		"named_title": equip_named_title_edit.text.strip_edges(),
		"allowed_classes": allowed_classes,
		"exclusive_hero_id": _get_selected_dropdown_skill_id(equip_exclusive_option),
		"passive_skill_id": _get_selected_dropdown_skill_id(equip_passive_option),
		"resonance_skill_id": _get_selected_dropdown_skill_id(equip_resonance_option),
		"stat_bonuses": {
			"max_hp": int(equip_hp_spin.value),
			"max_mana": int(equip_max_mana_spin.value) if equip_max_mana_spin != null else 0,
			"mana_regen": int(equip_mana_regen_spin.value) if equip_mana_regen_spin != null else 0,
			"ad": int(equip_atk_spin.value),
			"ap": int(equip_ap_spin.value) if equip_ap_spin != null else 0,
			"def": int(equip_def_spin.value),
			"heal_power": int(equip_heal_spin.value) if equip_heal_spin != null else 0,
			"speed": int(equip_speed_spin.value),
			"dmg_bonus": equip_dmg_bonus_spin.value,
			"crit_rate": equip_crit_rate_spin.value,
			"crit_dmg": equip_crit_dmg_spin.value,
			"armor_pen": equip_armor_pen_spin.value,
			"final_dmg_mult": equip_final_mult_spin.value,
		},
	}

	var saved_id: String = DataManager.save_equipment(payload, _selected_equip_id)
	if saved_id.is_empty():
		_set_editor_status(equip_status_label, "저장 실패: equipments.json 파일 쓰기 권한을 확인해 주세요.", false)
		return

	_selected_equip_id = saved_id
	_refresh_lists()
	equip_id_label.text = "장비 ID: %s (equipments.json)" % saved_id
	equip_delete_button.disabled = false
	_set_editor_status(equip_status_label, "저장 완료: %s (%s)" % [DataManager.get_equipments_file_path(), saved_id])


func _on_equip_delete_pressed() -> void:
	if _selected_equip_id.is_empty():
		return
	var target_id: String = _selected_equip_id
	if DataManager.delete_equipment(target_id):
		_clear_equip_form()
		_set_editor_status(equip_status_label, "삭제 완료: %s" % target_id)
	else:
		_set_editor_status(equip_status_label, "삭제 실패: 장비를 찾을 수 없습니다.", false)


# ==========================================
# 5. 직군·피로도 설정 로직
# ==========================================
func _on_class_selected(index: int) -> void:
	if index < 0 or index >= class_list.item_count:
		return
	var cid: String = str(class_list.get_item_metadata(index))
	var cls: Dictionary = DataManager.class_map.get(cid, {})
	if cls.is_empty():
		return
	_selected_class_id = cid
	var cg: String = str(cls.get("class_group", DataManager.get_class_group_for_sub_class(_selected_class_id)))
	var cg_info: Dictionary = DataManager.get_class_group_info(cg)
	class_id_label.text = "세부직군 ID: %s (병과: %s · %s)" % [_selected_class_id, cg, str(cg_info.get("trait_name", ""))]
	class_name_label.text = "직군명: %s  |  고유 특성: %s" % [str(cls.get("name", _selected_class_id)), str(cls.get("sub_trait_label", "-"))]
	class_move_fatigue_spin.value = int(cls.get("move_fatigue_cost", 4))
	class_battle_fatigue_spin.value = int(cls.get("battle_fatigue_cost", 10))
	if class_base_mana_spin != null:
		class_base_mana_spin.value = int(cls.get("base_max_mana", 85))
	if class_mana_regen_spin != null:
		class_mana_regen_spin.value = int(cls.get("base_mana_regen", 14))
	var cls_apts: Dictionary = cls.get("aptitudes", {})
	for ak in _class_apt_spins:
		(_class_apt_spins[ak] as SpinBox).value = int(cls_apts.get(ak, 30))
	if class_vision_spin != null:
		class_vision_spin.value = int(cls.get("vision_bonus", 0))
	if class_danger_sense_check != null:
		class_danger_sense_check.button_pressed = bool(cls.get("danger_sense", false))
	if class_sub_trait_edit != null:
		class_sub_trait_edit.text = str(cls.get("sub_trait", ""))
	if class_sub_trait_label_edit != null:
		class_sub_trait_label_edit.text = str(cls.get("sub_trait_label", ""))
	if class_portrait_path_edit != null:
		class_portrait_path_edit.text = str(cls.get("portrait_path", ""))
		_update_portrait_preview_tex(class_portrait_path_edit, class_portrait_preview, AssetManager.get_job_emblem_texture(_selected_class_id))
	if _prom_n_spin != null:
		_prom_n_spin.value = DataManager.get_promotion_min_level("N")
	if _prom_r_spin != null:
		_prom_r_spin.value = DataManager.get_promotion_min_level("R")
	if _prom_sr_spin != null:
		_prom_sr_spin.value = DataManager.get_promotion_min_level("SR")
	class_desc_edit.text = str(cls.get("description", ""))
	class_save_button.disabled = false
	class_status_label.text = ""


func _clear_class_form() -> void:
	_selected_class_id = ""
	class_list.deselect_all()
	class_id_label.text = "직군 ID: -"
	class_name_label.text = "직군을 왼쪽 목록에서 선택하세요"
	class_move_fatigue_spin.value = 4
	class_battle_fatigue_spin.value = 10
	if class_base_mana_spin != null:
		class_base_mana_spin.value = 85
	if class_mana_regen_spin != null:
		class_mana_regen_spin.value = 14
	for ak in _class_apt_spins:
		(_class_apt_spins[ak] as SpinBox).value = 30
	if class_vision_spin != null:
		class_vision_spin.value = 0
	if class_danger_sense_check != null:
		class_danger_sense_check.button_pressed = false
	if class_sub_trait_edit != null:
		class_sub_trait_edit.text = ""
	if class_sub_trait_label_edit != null:
		class_sub_trait_label_edit.text = ""
	if class_portrait_path_edit != null:
		class_portrait_path_edit.text = ""
		_update_portrait_preview_tex(class_portrait_path_edit, class_portrait_preview)
	class_desc_edit.text = ""
	class_save_button.disabled = true


func _on_class_save_pressed() -> void:
	if _selected_class_id.is_empty():
		_set_editor_status(class_status_label, "오류: 먼저 왼쪽 목록에서 직군을 선택하세요.", false)
		return
	var existing_cls: Dictionary = DataManager.class_map.get(_selected_class_id, {})
	var cls_apts_save: Dictionary = {}
	for ak in _class_apt_spins:
		cls_apts_save[ak] = int((_class_apt_spins[ak] as SpinBox).value)
	var payload: Dictionary = {
		"id": _selected_class_id,
		"name": str(existing_cls.get("name", _selected_class_id)),
		"move_fatigue_cost": int(class_move_fatigue_spin.value),
		"battle_fatigue_cost": int(class_battle_fatigue_spin.value),
		"base_max_mana": int(class_base_mana_spin.value) if class_base_mana_spin != null else int(existing_cls.get("base_max_mana", 85)),
		"base_mana_regen": int(class_mana_regen_spin.value) if class_mana_regen_spin != null else int(existing_cls.get("base_mana_regen", 14)),
		"aptitudes": cls_apts_save if not cls_apts_save.is_empty() else existing_cls.get("aptitudes", {}),
		"vision_bonus": int(class_vision_spin.value) if class_vision_spin != null else int(existing_cls.get("vision_bonus", 0)),
		"danger_sense": class_danger_sense_check.button_pressed if class_danger_sense_check != null else bool(existing_cls.get("danger_sense", false)),
		"sub_trait": class_sub_trait_edit.text.strip_edges() if class_sub_trait_edit != null else str(existing_cls.get("sub_trait", "")),
		"sub_trait_label": class_sub_trait_label_edit.text.strip_edges() if class_sub_trait_label_edit != null else str(existing_cls.get("sub_trait_label", "")),
		"portrait_path": class_portrait_path_edit.text.strip_edges() if class_portrait_path_edit != null else str(existing_cls.get("portrait_path", "")),
		"description": class_desc_edit.text.strip_edges(),
	}
	var saved_id: String = DataManager.save_class_data(payload, _selected_class_id)
	if saved_id.is_empty():
		_set_editor_status(class_status_label, "저장 실패: classes.json 쓰기 권한을 확인하세요.", false)
		return
	_refresh_lists()
	_set_editor_status(class_status_label, "저장 완료: %s (%s: 이동+%d / 전투+%d)" % [
		DataManager.CLASSES_FILE, saved_id, int(payload["move_fatigue_cost"]), int(payload["battle_fatigue_cost"]),
	])


# ==========================================
# 6. 던전 이벤트(?) 편집기 로직
# ==========================================
func _on_dun_ev_selected(index: int) -> void:
	if index < 0 or index >= dungeon_event_list.item_count:
		return
	var dev_id: String = str(dungeon_event_list.get_item_metadata(index))
	var ev: Dictionary = _find_entry_by_key(DataManager.dungeon_events, "id", dev_id)
	if ev.is_empty():
		return
	_selected_dun_ev_id = dev_id
	dun_ev_id_label.text = "던전 이벤트 ID: %s (dungeon_events.json)" % _selected_dun_ev_id
	dun_ev_title_edit.text = str(ev.get("title", ""))
	if dun_ev_min_stage_option != null:
		dun_ev_min_stage_option.select(clampi(int(ev.get("min_stage", 1)) - 1, 0, 5))
	if dun_ev_max_stage_option != null:
		dun_ev_max_stage_option.select(clampi(int(ev.get("max_stage", 6)) - 1, 0, 5))
	if dun_ev_story_option != null:
		_populate_story_dropdown(dun_ev_story_option, str(ev.get("story_id", "")))
	dun_ev_desc_edit.text = str(ev.get("description", ""))
	_editing_dun_choices.clear()
	for ch in ev.get("choices", []):
		if typeof(ch) == TYPE_DICTIONARY:
			_editing_dun_choices.append((ch as Dictionary).duplicate(true))
	_selected_dun_choice_idx = -1
	_refresh_dun_choice_list()
	_clear_dun_choice_inputs()
	dun_ev_delete_button.disabled = false
	dun_ev_status_label.text = ""


func _on_dun_ev_new_pressed() -> void:
	_clear_dun_ev_form()
	_set_editor_status(dun_ev_status_label, "새 던전(?) 이벤트 작성 모드입니다.")


func _on_dun_ev_duplicate_pressed() -> void:
	_selected_dun_ev_id = ""
	dungeon_event_list.deselect_all()
	dun_ev_id_label.text = "던전 이벤트 ID: (복제본 — 새 이벤트로 저장됨)"
	if not dun_ev_title_edit.text.strip_edges().is_empty():
		dun_ev_title_edit.text += " (복제)"
	dun_ev_delete_button.disabled = true
	_set_editor_status(dun_ev_status_label, "현재 던전 이벤트를 복제했습니다. 수정 후 저장하세요.")


func _clear_dun_ev_form() -> void:
	_selected_dun_ev_id = ""
	dungeon_event_list.deselect_all()
	dun_ev_id_label.text = "던전 이벤트 ID: (새 이벤트로 저장됨)"
	dun_ev_title_edit.text = ""
	if dun_ev_min_stage_option != null:
		dun_ev_min_stage_option.select(0)
	if dun_ev_max_stage_option != null:
		dun_ev_max_stage_option.select(5)
	if dun_ev_story_option != null:
		_populate_story_dropdown(dun_ev_story_option, "")
	dun_ev_desc_edit.text = ""
	_editing_dun_choices.clear()
	_selected_dun_choice_idx = -1
	_refresh_dun_choice_list()
	_clear_dun_choice_inputs()
	dun_ev_delete_button.disabled = true


func _clear_dun_choice_inputs() -> void:
	dun_ev_choice_label_edit.text = ""
	dun_ev_choice_result_edit.text = ""
	dun_ev_cost_gold_spin.value = 0
	dun_ev_cost_food_spin.value = 0
	dun_ev_cost_mat_spin.value = 0
	if dun_ev_cost_wood_spin != null:
		dun_ev_cost_wood_spin.value = 0
	if dun_ev_cost_stone_spin != null:
		dun_ev_cost_stone_spin.value = 0
	dun_ev_reward_gold_spin.value = 0
	dun_ev_reward_food_spin.value = 0
	dun_ev_reward_mat_spin.value = 0
	dun_ev_reward_morale_spin.value = 0
	dun_ev_reward_wall_hp_spin.value = 0
	dun_ev_reward_wall_atk_spin.value = 0
	if dun_ev_reward_wood_spin != null:
		dun_ev_reward_wood_spin.value = 0
	if dun_ev_reward_stone_spin != null:
		dun_ev_reward_stone_spin.value = 0
	if dun_ev_reward_pop_spin != null:
		dun_ev_reward_pop_spin.value = 0
	if dun_ev_reward_unrest_spin != null:
		dun_ev_reward_unrest_spin.value = 0
	if dun_ev_reward_atk_bonus_spin != null:
		dun_ev_reward_atk_bonus_spin.value = 0
	if dun_ev_reward_hp_bonus_spin != null:
		dun_ev_reward_hp_bonus_spin.value = 0
	if dun_ev_reward_item_option != null:
		_populate_item_dropdown(dun_ev_reward_item_option, "")
	if dun_ev_choice_story_option != null:
		_populate_story_dropdown(dun_ev_choice_story_option, "")
	dun_ev_fatigue_delta_spin.value = 0
	dun_ev_drop_equip_check.button_pressed = false
	dun_ev_choice_update_button.disabled = true
	dun_ev_choice_remove_button.disabled = true


func _refresh_dun_choice_list() -> void:
	dun_ev_choice_list.clear()
	for i in range(_editing_dun_choices.size()):
		var ch: Dictionary = _editing_dun_choices[i]
		var line: String = "%d. %s (피로 %+d%s)" % [
			i + 1,
			str(ch.get("text", ch.get("label", "선택지"))),
			int(ch.get("fatigue_delta", 0)),
			", 장비드랍" if bool((ch.get("rewards", {}) as Dictionary).get("drop_random_equip", false)) else "",
		]
		dun_ev_choice_list.add_item(line)
	if _selected_dun_choice_idx >= 0 and _selected_dun_choice_idx < _editing_dun_choices.size():
		dun_ev_choice_list.select(_selected_dun_choice_idx)


func _on_dun_choice_selected(index: int) -> void:
	if index < 0 or index >= _editing_dun_choices.size():
		return
	_selected_dun_choice_idx = index
	var ch: Dictionary = _editing_dun_choices[index]
	var cost: Dictionary = ch.get("cost", {})
	var rewards: Dictionary = ch.get("rewards", {})
	dun_ev_choice_label_edit.text = str(ch.get("text", ch.get("label", "")))
	dun_ev_choice_result_edit.text = str(ch.get("result_text", ""))
	dun_ev_cost_gold_spin.value = int(cost.get("gold", 0))
	dun_ev_cost_food_spin.value = int(cost.get("food", 0))
	dun_ev_cost_mat_spin.value = int(cost.get("materials", 0))
	if dun_ev_cost_wood_spin != null:
		dun_ev_cost_wood_spin.value = int(cost.get("wood", 0))
	if dun_ev_cost_stone_spin != null:
		dun_ev_cost_stone_spin.value = int(cost.get("stone", 0))
	dun_ev_reward_gold_spin.value = int(rewards.get("gold", 0))
	dun_ev_reward_food_spin.value = int(rewards.get("food", 0))
	dun_ev_reward_mat_spin.value = int(rewards.get("materials", 0))
	dun_ev_reward_morale_spin.value = int(rewards.get("morale", 0))
	dun_ev_reward_wall_hp_spin.value = int(rewards.get("wall_hp", 0))
	dun_ev_reward_wall_atk_spin.value = int(rewards.get("wall_atk_bonus", 0))
	if dun_ev_reward_wood_spin != null:
		dun_ev_reward_wood_spin.value = int(rewards.get("wood", 0))
	if dun_ev_reward_stone_spin != null:
		dun_ev_reward_stone_spin.value = int(rewards.get("stone", 0))
	if dun_ev_reward_pop_spin != null:
		dun_ev_reward_pop_spin.value = int(rewards.get("population", 0))
	if dun_ev_reward_unrest_spin != null:
		dun_ev_reward_unrest_spin.value = int(rewards.get("unrest", 0))
	if dun_ev_reward_atk_bonus_spin != null:
		dun_ev_reward_atk_bonus_spin.value = int(rewards.get("atk_bonus", 0))
	if dun_ev_reward_hp_bonus_spin != null:
		dun_ev_reward_hp_bonus_spin.value = int(rewards.get("hp_bonus", 0))
	if dun_ev_reward_item_option != null:
		_populate_item_dropdown(dun_ev_reward_item_option, str(rewards.get("grant_item_id", "")))
	if dun_ev_choice_story_option != null:
		_populate_story_dropdown(dun_ev_choice_story_option, str(ch.get("story_id", "")))
	dun_ev_fatigue_delta_spin.value = int(ch.get("fatigue_delta", 0))
	dun_ev_drop_equip_check.button_pressed = bool(rewards.get("drop_random_equip", false))
	dun_ev_choice_update_button.disabled = false
	dun_ev_choice_remove_button.disabled = false


func _read_dun_choice_from_form() -> Dictionary:
	var cost: Dictionary = {}
	if int(dun_ev_cost_gold_spin.value) > 0:
		cost["gold"] = int(dun_ev_cost_gold_spin.value)
	if int(dun_ev_cost_food_spin.value) > 0:
		cost["food"] = int(dun_ev_cost_food_spin.value)
	if int(dun_ev_cost_mat_spin.value) > 0:
		cost["materials"] = int(dun_ev_cost_mat_spin.value)
	if dun_ev_cost_wood_spin != null and int(dun_ev_cost_wood_spin.value) > 0:
		cost["wood"] = int(dun_ev_cost_wood_spin.value)
	if dun_ev_cost_stone_spin != null and int(dun_ev_cost_stone_spin.value) > 0:
		cost["stone"] = int(dun_ev_cost_stone_spin.value)

	var rewards: Dictionary = {}
	if int(dun_ev_reward_gold_spin.value) != 0:
		rewards["gold"] = int(dun_ev_reward_gold_spin.value)
	if int(dun_ev_reward_food_spin.value) != 0:
		rewards["food"] = int(dun_ev_reward_food_spin.value)
	if int(dun_ev_reward_mat_spin.value) != 0:
		rewards["materials"] = int(dun_ev_reward_mat_spin.value)
	if int(dun_ev_reward_morale_spin.value) != 0:
		rewards["morale"] = int(dun_ev_reward_morale_spin.value)
	if int(dun_ev_reward_wall_hp_spin.value) > 0:
		rewards["wall_hp"] = int(dun_ev_reward_wall_hp_spin.value)
	if int(dun_ev_reward_wall_atk_spin.value) > 0:
		rewards["wall_atk_bonus"] = int(dun_ev_reward_wall_atk_spin.value)
	if dun_ev_reward_wood_spin != null and int(dun_ev_reward_wood_spin.value) != 0:
		rewards["wood"] = int(dun_ev_reward_wood_spin.value)
	if dun_ev_reward_stone_spin != null and int(dun_ev_reward_stone_spin.value) != 0:
		rewards["stone"] = int(dun_ev_reward_stone_spin.value)
	if dun_ev_reward_pop_spin != null and int(dun_ev_reward_pop_spin.value) != 0:
		rewards["population"] = int(dun_ev_reward_pop_spin.value)
	if dun_ev_reward_unrest_spin != null and int(dun_ev_reward_unrest_spin.value) != 0:
		rewards["unrest"] = int(dun_ev_reward_unrest_spin.value)
	if dun_ev_reward_atk_bonus_spin != null and int(dun_ev_reward_atk_bonus_spin.value) > 0:
		rewards["atk_bonus"] = int(dun_ev_reward_atk_bonus_spin.value)
	if dun_ev_reward_hp_bonus_spin != null and int(dun_ev_reward_hp_bonus_spin.value) > 0:
		rewards["hp_bonus"] = int(dun_ev_reward_hp_bonus_spin.value)
	if dun_ev_reward_item_option != null:
		var it_id: String = _get_selected_dropdown_skill_id(dun_ev_reward_item_option)
		if not it_id.is_empty():
			rewards["grant_item_id"] = it_id
	if dun_ev_drop_equip_check.button_pressed:
		rewards["drop_random_equip"] = true

	var lbl: String = dun_ev_choice_label_edit.text.strip_edges()
	if lbl.is_empty():
		lbl = "선택지"
	var out := {
		"text": lbl,
		"cost": cost,
		"rewards": rewards,
		"fatigue_delta": int(dun_ev_fatigue_delta_spin.value),
		"result_text": dun_ev_choice_result_edit.text.strip_edges(),
	}
	if dun_ev_choice_story_option != null:
		var ch_sid: String = _get_selected_dropdown_skill_id(dun_ev_choice_story_option)
		if not ch_sid.is_empty():
			out["story_id"] = ch_sid
	return out


func _on_dun_choice_add_pressed() -> void:
	_editing_dun_choices.append(_read_dun_choice_from_form())
	_selected_dun_choice_idx = _editing_dun_choices.size() - 1
	_refresh_dun_choice_list()
	dun_ev_choice_update_button.disabled = false
	dun_ev_choice_remove_button.disabled = false


func _on_dun_choice_update_pressed() -> void:
	if _selected_dun_choice_idx < 0 or _selected_dun_choice_idx >= _editing_dun_choices.size():
		return
	_editing_dun_choices[_selected_dun_choice_idx] = _read_dun_choice_from_form()
	_refresh_dun_choice_list()


func _on_dun_choice_remove_pressed() -> void:
	if _selected_dun_choice_idx < 0 or _selected_dun_choice_idx >= _editing_dun_choices.size():
		return
	_editing_dun_choices.remove_at(_selected_dun_choice_idx)
	_selected_dun_choice_idx = -1
	_refresh_dun_choice_list()
	_clear_dun_choice_inputs()


func _on_dun_ev_save_pressed() -> void:
	var title_str: String = dun_ev_title_edit.text.strip_edges()
	if title_str.is_empty():
		_set_editor_status(dun_ev_status_label, "오류: 던전 이벤트 제목을 입력해 주세요.", false)
		return
	if _editing_dun_choices.is_empty():
		_set_editor_status(dun_ev_status_label, "오류: 최소 1개의 선택지를 [+ 선택지 추가]로 등록해 주세요.", false)
		return

	var min_s: int = (dun_ev_min_stage_option.selected + 1) if dun_ev_min_stage_option != null else 1
	var max_s: int = maxi(min_s, (dun_ev_max_stage_option.selected + 1) if dun_ev_max_stage_option != null else 6)
	var payload: Dictionary = {
		"title": title_str,
		"description": dun_ev_desc_edit.text.strip_edges(),
		"min_stage": min_s,
		"max_stage": max_s,
		"story_id": _get_selected_dropdown_skill_id(dun_ev_story_option) if dun_ev_story_option != null else "",
		"choices": _editing_dun_choices.duplicate(true),
	}
	var saved_id: String = DataManager.save_dungeon_event(payload, _selected_dun_ev_id)
	if saved_id.is_empty():
		_set_editor_status(dun_ev_status_label, "저장 실패: dungeon_events.json 쓰기 권한을 확인하세요.", false)
		return
	_selected_dun_ev_id = saved_id
	_refresh_lists()
	dun_ev_id_label.text = "던전 이벤트 ID: %s (dungeon_events.json)" % saved_id
	dun_ev_delete_button.disabled = false
	_set_editor_status(dun_ev_status_label, "저장 완료: %s (%s)" % [DataManager.DUNGEON_EVENTS_FILE, saved_id])


func _on_dun_ev_delete_pressed() -> void:
	if _selected_dun_ev_id.is_empty():
		return
	var target_id: String = _selected_dun_ev_id
	if DataManager.delete_dungeon_event(target_id):
		_clear_dun_ev_form()
		_set_editor_status(dun_ev_status_label, "삭제 완료: %s" % target_id)
	else:
		_set_editor_status(dun_ev_status_label, "삭제 실패: 이벤트를 찾을 수 없습니다.", false)


# ==========================================
# 7. 던전·드랍 테이블 편집기 로직
# ==========================================
func _rebuild_dungeon_drop_checkboxes() -> void:
	var checked_ids: Array[String] = []
	for eq_id in _dungeon_drop_checkboxes:
		var cb: CheckBox = _dungeon_drop_checkboxes[eq_id]
		if is_instance_valid(cb) and cb.button_pressed:
			checked_ids.append(str(eq_id))

	GlobalData.clear_children(dungeon_drop_checks_vbox)
	_dungeon_drop_checkboxes.clear()

	for eq in DataManager.equipments:
		var eq_id: String = str(eq.get("id", ""))
		var rarity: String = DataManager.normalize_rarity(eq.get("rarity", "N"))
		var named_tag: String = "★전용·" if not str(eq.get("exclusive_hero_id", "")).is_empty() else ""
		var cb := CheckBox.new()
		cb.text = "[%s%s] %s (%s)" % [named_tag, rarity, str(eq.get("name", eq_id)), eq_id]
		cb.button_pressed = checked_ids.has(eq_id)
		dungeon_drop_checks_vbox.add_child(cb)
		_dungeon_drop_checkboxes[eq_id] = cb


func _apply_dungeon_drop_checks(drop_ids: Array) -> void:
	for eq_id in _dungeon_drop_checkboxes:
		var cb: CheckBox = _dungeon_drop_checkboxes[eq_id]
		if is_instance_valid(cb):
			cb.button_pressed = drop_ids.has(eq_id)


func _on_dungeon_selected(index: int) -> void:
	if index < 0 or index >= dungeon_list.item_count:
		return
	var did: String = str(dungeon_list.get_item_metadata(index))
	var d: Dictionary = DataManager.get_dungeon(did)
	if d.is_empty():
		return
	_selected_dungeon_id = did
	dungeon_id_label.text = "던전 ID: %s (dungeons.json)" % _selected_dungeon_id
	dungeon_name_edit.text = str(d.get("name", ""))
	var dtype: String = str(d.get("dungeon_type", "FIELD_GRID"))
	var t_idx: int = DataManager.DUNGEON_TYPES.find(dtype)
	dungeon_type_option.select(maxi(0, t_idx))
	dungeon_width_spin.value = int(d.get("grid_width", 7))
	dungeon_height_spin.value = int(d.get("grid_height", 5))
	dungeon_depth_spin.value = int(d.get("depth", 5))
	if dungeon_diff_bonus_spin != null:
		dungeon_diff_bonus_spin.value = float(d.get("difficulty_bonus", 0.0))
	dungeon_desc_edit.text = str(d.get("description", ""))
	_apply_dungeon_drop_checks(d.get("drop_equipment_ids", []))
	dungeon_delete_button.disabled = false
	dungeon_status_label.text = ""


func _on_dungeon_new_pressed() -> void:
	_clear_dungeon_form()
	_set_editor_status(dungeon_status_label, "새 던전 작성 모드입니다.")


func _on_dungeon_duplicate_pressed() -> void:
	_selected_dungeon_id = ""
	dungeon_list.deselect_all()
	dungeon_id_label.text = "던전 ID: (복제본 — 새 던전으로 저장됨)"
	if not dungeon_name_edit.text.strip_edges().is_empty():
		dungeon_name_edit.text += " (복제)"
	dungeon_delete_button.disabled = true
	_set_editor_status(dungeon_status_label, "현재 던전을 복제했습니다. 수정 후 저장하세요.")


func _clear_dungeon_form() -> void:
	_selected_dungeon_id = ""
	dungeon_list.deselect_all()
	dungeon_id_label.text = "던전 ID: (새 던전으로 저장됨)"
	dungeon_name_edit.text = ""
	dungeon_type_option.select(0)
	dungeon_width_spin.value = 7
	dungeon_height_spin.value = 5
	dungeon_depth_spin.value = 5
	if dungeon_diff_bonus_spin != null:
		dungeon_diff_bonus_spin.value = 0.0
	dungeon_desc_edit.text = ""
	_apply_dungeon_drop_checks([])
	dungeon_delete_button.disabled = true


func _on_dungeon_save_pressed() -> void:
	var d_name: String = dungeon_name_edit.text.strip_edges()
	if d_name.is_empty():
		_set_editor_status(dungeon_status_label, "오류: 던전 이름을 입력해 주세요.", false)
		return
	var drop_ids: Array[String] = []
	for eq_id in _dungeon_drop_checkboxes:
		var cb: CheckBox = _dungeon_drop_checkboxes[eq_id]
		if is_instance_valid(cb) and cb.button_pressed:
			drop_ids.append(str(eq_id))

	var dtype: String = str(dungeon_type_option.get_item_metadata(dungeon_type_option.selected))
	var payload: Dictionary = {
		"name": d_name,
		"dungeon_type": dtype,
		"description": dungeon_desc_edit.text.strip_edges(),
		"grid_width": int(dungeon_width_spin.value),
		"grid_height": int(dungeon_height_spin.value),
		"depth": int(dungeon_depth_spin.value),
		"difficulty_bonus": dungeon_diff_bonus_spin.value if dungeon_diff_bonus_spin != null else 0.0,
		"drop_equipment_ids": drop_ids,
	}
	var saved_id: String = DataManager.save_dungeon(payload, _selected_dungeon_id)
	if saved_id.is_empty():
		_set_editor_status(dungeon_status_label, "저장 실패: dungeons.json 쓰기 권한을 확인하세요.", false)
		return
	_selected_dungeon_id = saved_id
	_refresh_lists()
	_apply_dungeon_drop_checks(drop_ids)
	dungeon_id_label.text = "던전 ID: %s (dungeons.json)" % saved_id
	dungeon_delete_button.disabled = false
	_set_editor_status(dungeon_status_label, "저장 완료: %s (%s, 드랍 장비 %d종)" % [DataManager.DUNGEONS_FILE, saved_id, drop_ids.size()])


func _on_dungeon_delete_pressed() -> void:
	if _selected_dungeon_id.is_empty():
		return
	var target_id: String = _selected_dungeon_id
	if DataManager.delete_dungeon(target_id):
		_clear_dungeon_form()
		dungeon_status_label.text = "삭제 완료: %s" % target_id
	else:
		dungeon_status_label.text = "삭제 실패: 던전을 찾을 수 없습니다."


# ==========================================
# 8. 적 유닛 편집기 로직 (data/enemies.json)
# ==========================================
func _rebuild_enemy_skill_checkboxes() -> void:
	var p_checked: Array[String] = []
	for sid in _enemy_passive_checkboxes:
		var cb: CheckBox = _enemy_passive_checkboxes[sid]
		if is_instance_valid(cb) and cb.button_pressed:
			p_checked.append(str(sid))
	var a_checked: Array[String] = []
	for sid in _enemy_active_checkboxes:
		var cb: CheckBox = _enemy_active_checkboxes[sid]
		if is_instance_valid(cb) and cb.button_pressed:
			a_checked.append(str(sid))

	GlobalData.clear_children(enemy_passive_checks_vbox)
	GlobalData.clear_children(enemy_active_checks_vbox)
	_enemy_passive_checkboxes.clear()
	_enemy_active_checkboxes.clear()

	for s in DataManager.skills:
		var sid: String = str(s.get("id", ""))
		var label_txt: String = "%s (%s)" % [str(s.get("name", sid)), sid]

		var cb_p := CheckBox.new()
		cb_p.text = label_txt
		cb_p.button_pressed = p_checked.has(sid)
		enemy_passive_checks_vbox.add_child(cb_p)
		_enemy_passive_checkboxes[sid] = cb_p

		var cb_a := CheckBox.new()
		cb_a.text = label_txt
		cb_a.button_pressed = a_checked.has(sid)
		enemy_active_checks_vbox.add_child(cb_a)
		_enemy_active_checkboxes[sid] = cb_a


func _apply_enemy_skill_checks(passive_ids: Array, active_ids: Array) -> void:
	for sid in _enemy_passive_checkboxes:
		var cb: CheckBox = _enemy_passive_checkboxes[sid]
		if is_instance_valid(cb):
			cb.button_pressed = passive_ids.has(sid)
	for sid in _enemy_active_checkboxes:
		var cb: CheckBox = _enemy_active_checkboxes[sid]
		if is_instance_valid(cb):
			cb.button_pressed = active_ids.has(sid)


func _on_enemy_selected(index: int) -> void:
	if index < 0 or index >= enemy_list.item_count:
		return
	var eid: String = str(enemy_list.get_item_metadata(index))
	var en: Dictionary = _find_entry_by_key(DataManager.enemies, "id", eid)
	if en.is_empty():
		return
	_selected_enemy_id = eid
	enemy_id_label.text = "적 ID: %s (enemies.json)" % _selected_enemy_id
	enemy_name_edit.text = str(en.get("name", ""))
	_populate_element_dropdown(enemy_element_option, str(en.get("element", "FIRE")))
	var cat_val: String = str(en.get("category", "MONSTER"))
	if enemy_category_option != null:
		var c_idx: int = DataManager.ENEMY_CATEGORIES.find(cat_val)
		enemy_category_option.select(maxi(0, c_idx))
	_populate_enemy_archetype_options(cat_val, str(en.get("archetype", "SWARMER")))
	var t_idx: int = DataManager.ENEMY_TYPES.find(str(en.get("enemy_type", "NORMAL")))
	enemy_type_option.select(maxi(0, t_idx))
	enemy_hp_spin.value = int(en.get("max_hp", 50))
	enemy_atk_spin.value = int(en.get("ad", en.get("atk", 12)))
	if enemy_ap_spin != null:
		enemy_ap_spin.value = int(en.get("ap", en.get("atk", 12)))
	if enemy_dmg_type_option != null:
		_select_option_by_meta(enemy_dmg_type_option, str(en.get("damage_type", "AD")))
	enemy_def_spin.value = int(en.get("def", 6))
	enemy_spd_spin.value = int(en.get("speed", 12))
	if enemy_faction_option != null:
		_select_option_by_meta(enemy_faction_option, str(en.get("faction_group", cat_val)))
	if enemy_attack_interval_spin != null:
		enemy_attack_interval_spin.value = float(en.get("attack_interval", 1.0))
	if enemy_min_diff_spin != null:
		enemy_min_diff_spin.value = float(en.get("min_difficulty", 1.0))
	if enemy_max_diff_spin != null:
		enemy_max_diff_spin.value = float(en.get("max_difficulty", 99.0))
	if enemy_tint_edit != null:
		enemy_tint_edit.text = str(en.get("tint_color", ""))
	if enemy_palette_check != null:
		enemy_palette_check.button_pressed = bool(en.get("palette_swapped", false))
	var s_arr: PackedStringArray = []
	for sn in en.get("allowed_seasons", ["ALL"]):
		s_arr.append(str(sn))
	enemy_seasons_edit.text = ", ".join(s_arr)
	enemy_desc_edit.text = str(en.get("description", ""))
	_apply_enemy_skill_checks(en.get("passive_skill_ids", []), en.get("active_skill_ids", []))
	enemy_delete_button.disabled = false
	_set_editor_status(enemy_status_label, "")
	_update_enemy_scale_preview()


func _on_enemy_new_pressed() -> void:
	_clear_enemy_form()
	_set_editor_status(enemy_status_label, "새 적 유닛 작성 모드입니다.")


func _on_enemy_duplicate_pressed() -> void:
	if _selected_enemy_id.is_empty():
		_set_editor_status(enemy_status_label, "복제할 적 유닛을 먼저 선택하세요.", false)
		return
	_selected_enemy_id = ""
	enemy_list.deselect_all()
	enemy_name_edit.text = enemy_name_edit.text.strip_edges() + " (복사본)"
	enemy_id_label.text = "적 ID: (복제본 - 새 ID로 저장됨)"
	enemy_delete_button.disabled = true
	_set_editor_status(enemy_status_label, "현재 적 설정을 복제했습니다. 저장하면 새 적 ID가 생성됩니다.")


func _clear_enemy_form() -> void:
	_selected_enemy_id = ""
	enemy_list.deselect_all()
	enemy_id_label.text = "적 ID: (새 적 유닛으로 저장됨)"
	enemy_name_edit.text = ""
	_populate_element_dropdown(enemy_element_option, "FIRE")
	if enemy_category_option != null:
		enemy_category_option.select(0)
	_populate_enemy_archetype_options(DataManager.ENEMY_CATEGORIES[0])
	enemy_type_option.select(0)
	enemy_hp_spin.value = 60
	enemy_atk_spin.value = 14
	if enemy_ap_spin != null:
		enemy_ap_spin.value = 10
	if enemy_dmg_type_option != null:
		enemy_dmg_type_option.select(0)
	enemy_def_spin.value = 8
	enemy_spd_spin.value = 12
	if enemy_faction_option != null:
		enemy_faction_option.select(0)
	if enemy_attack_interval_spin != null:
		enemy_attack_interval_spin.value = 1.0
	if enemy_min_diff_spin != null:
		enemy_min_diff_spin.value = 1.0
	if enemy_max_diff_spin != null:
		enemy_max_diff_spin.value = 99.0
	if enemy_tint_edit != null:
		enemy_tint_edit.text = ""
	if enemy_palette_check != null:
		enemy_palette_check.button_pressed = false
	enemy_seasons_edit.text = "ALL"
	enemy_desc_edit.text = ""
	_apply_enemy_skill_checks([], [])
	enemy_delete_button.disabled = true
	_update_enemy_scale_preview()


func _on_enemy_save_pressed() -> void:
	var e_name: String = enemy_name_edit.text.strip_edges()
	if e_name.is_empty():
		_set_editor_status(enemy_status_label, "오류: 적 이름을 입력해 주세요.", false)
		return
	var p_ids: Array[String] = []
	for sid in _enemy_passive_checkboxes:
		var cb: CheckBox = _enemy_passive_checkboxes[sid]
		if is_instance_valid(cb) and cb.button_pressed:
			p_ids.append(str(sid))
	var a_ids: Array[String] = []
	for sid in _enemy_active_checkboxes:
		var cb: CheckBox = _enemy_active_checkboxes[sid]
		if is_instance_valid(cb) and cb.button_pressed:
			a_ids.append(str(sid))
	var seasons: Array[String] = []
	for tok in enemy_seasons_edit.text.split(",", false):
		var clean_s: String = tok.strip_edges().to_upper()
		if not clean_s.is_empty():
			seasons.append(clean_s)
	if seasons.is_empty():
		seasons.append("ALL")

	var cat_id: String = str(enemy_category_option.get_item_metadata(maxi(0, enemy_category_option.selected))) if enemy_category_option != null and enemy_category_option.item_count > 0 else "MONSTER"
	var arch_id: String = str(enemy_archetype_option.get_item_metadata(maxi(0, enemy_archetype_option.selected))) if enemy_archetype_option != null and enemy_archetype_option.item_count > 0 else "SWARMER"
	var fac_id: String = str(enemy_faction_option.get_item_metadata(maxi(0, enemy_faction_option.selected))) if enemy_faction_option != null and enemy_faction_option.item_count > 0 else cat_id
	var min_d: float = enemy_min_diff_spin.value if enemy_min_diff_spin != null else 1.0
	var max_d: float = maxf(min_d, enemy_max_diff_spin.value) if enemy_max_diff_spin != null else 99.0

	var payload: Dictionary = {
		"name": e_name,
		"description": enemy_desc_edit.text.strip_edges(),
		"category": cat_id,
		"faction_group": fac_id,
		"archetype": arch_id,
		"element": _get_selected_dropdown_skill_id(enemy_element_option),
		"enemy_type": enemy_type_option.get_item_text(enemy_type_option.selected),
		"max_hp": int(enemy_hp_spin.value),
		"ad": int(enemy_atk_spin.value),
		"ap": int(enemy_ap_spin.value) if enemy_ap_spin != null else int(enemy_atk_spin.value),
		"atk": maxi(int(enemy_atk_spin.value), int(enemy_ap_spin.value) if enemy_ap_spin != null else int(enemy_atk_spin.value)),
		"damage_type": _get_selected_dropdown_skill_id(enemy_dmg_type_option) if enemy_dmg_type_option != null else "AD",
		"def": int(enemy_def_spin.value),
		"speed": int(enemy_spd_spin.value),
		"attack_interval": enemy_attack_interval_spin.value if enemy_attack_interval_spin != null else 1.0,
		"min_difficulty": min_d,
		"max_difficulty": max_d,
		"palette_swapped": enemy_palette_check.button_pressed if enemy_palette_check != null else false,
		"tint_color": enemy_tint_edit.text.strip_edges() if enemy_tint_edit != null else "",
		"passive_skill_ids": p_ids,
		"active_skill_ids": a_ids,
		"allowed_seasons": seasons,
	}
	var saved_id: String = DataManager.save_enemy(payload, _selected_enemy_id)
	if saved_id.is_empty():
		_set_editor_status(enemy_status_label, "저장 실패: enemies.json 쓰기 권한을 확인하세요.", false)
		return
	_selected_enemy_id = saved_id
	_refresh_lists()
	_apply_enemy_skill_checks(p_ids, a_ids)
	enemy_id_label.text = "적 ID: %s (enemies.json)" % saved_id
	enemy_delete_button.disabled = false
	_set_editor_status(enemy_status_label, "저장 완료: %s (%s, 난이도 %.2f~%.2f)" % [DataManager.ENEMIES_FILE, saved_id, min_d, max_d])


func _populate_enemy_archetype_options(category: String, select_arch: String = "") -> void:
	if enemy_archetype_option == null:
		return
	enemy_archetype_option.clear()
	var archs: Array = DataManager.get_archetypes_for_enemy_category(category)
	var sel: int = 0
	for i in range(archs.size()):
		var aid: String = str(archs[i])
		enemy_archetype_option.add_item(str(DataManager.ENEMY_ARCHETYPE_LABELS.get(aid, aid)))
		enemy_archetype_option.set_item_metadata(i, aid)
		if not select_arch.is_empty() and aid == select_arch:
			sel = i
	enemy_archetype_option.select(sel)


func _on_enemy_category_changed(index: int) -> void:
	if enemy_category_option == null or index < 0 or index >= enemy_category_option.item_count:
		return
	var cat_id: String = str(enemy_category_option.get_item_metadata(index))
	_populate_enemy_archetype_options(cat_id)


func _on_enemy_palette_swap_pressed() -> void:
	if _selected_enemy_id.is_empty():
		_set_editor_status(enemy_status_label, "먼저 왼쪽 목록에서 복제할 원본 적을 선택하세요.", false)
		return
	var target_elem: String = _get_selected_dropdown_skill_id(enemy_element_option)
	var variant: Dictionary = DataManager.create_palette_swapped_enemy(_selected_enemy_id, target_elem, true)
	if variant.is_empty():
		_set_editor_status(enemy_status_label, "팔레트 스왑 변종 생성 실패.", false)
		return
	_selected_enemy_id = str(variant["id"])
	_refresh_lists()
	enemy_id_label.text = "적 ID: %s (enemies.json)" % _selected_enemy_id
	enemy_name_edit.text = str(variant.get("name", ""))
	if enemy_min_diff_spin != null:
		enemy_min_diff_spin.value = float(variant.get("min_difficulty", 1.75))
	if enemy_max_diff_spin != null:
		enemy_max_diff_spin.value = float(variant.get("max_difficulty", 99.0))
	if enemy_palette_check != null:
		enemy_palette_check.button_pressed = bool(variant.get("palette_swapped", true))
	if enemy_tint_edit != null:
		enemy_tint_edit.text = str(variant.get("tint_color", ""))
	_apply_enemy_skill_checks(variant.get("passive_skill_ids", []), variant.get("active_skill_ids", []))
	_update_enemy_scale_preview()
	_set_editor_status(enemy_status_label, "★ 팔레트 스왑 변종 생성·저장 완료: %s (%s)" % [variant["name"], _selected_enemy_id])


func _on_enemy_delete_pressed() -> void:
	if _selected_enemy_id.is_empty():
		return
	var target_id: String = _selected_enemy_id
	if DataManager.delete_enemy(target_id):
		_clear_enemy_form()
		_set_editor_status(enemy_status_label, "삭제 완료: %s" % target_id)
	else:
		_set_editor_status(enemy_status_label, "삭제 실패: 적 유닛을 찾을 수 없습니다.", false)


# ==========================================
# 9. 커스텀 타워 편집기 로직 (data/towers.json)
# ==========================================
func _on_tower_selected(index: int) -> void:
	if index < 0 or index >= tower_list.item_count:
		return
	var tid: String = str(tower_list.get_item_metadata(index))
	var tw: Dictionary = _find_entry_by_key(DataManager.towers, "id", tid)
	if tw.is_empty():
		return
	_selected_tower_id = tid
	tower_id_label.text = "타워 ID: %s (towers.json)" % _selected_tower_id
	tower_name_edit.text = str(tw.get("name", ""))
	_populate_element_dropdown(tower_element_option, str(tw.get("element", "FIRE")))
	var sc_idx: int = DataManager.TOWER_SCOPES.find(str(tw.get("target_scope", "SINGLE_FRONT")))
	tower_scope_option.select(maxi(0, sc_idx))
	tower_atk_spin.value = int(tw.get("atk", 20))
	tower_interval_spin.value = float(tw.get("attack_interval", 1.5))
	_populate_skill_dropdown(tower_on_hit_option, str(tw.get("on_hit_effect_id", "")))
	var cost: Dictionary = tw.get("build_cost", {})
	tower_cost_mat_spin.value = int(cost.get("materials", 20))
	tower_cost_gold_spin.value = int(cost.get("gold", 35))
	if tower_cost_wood_spin != null:
		tower_cost_wood_spin.value = int(cost.get("wood", 10))
	if tower_cost_stone_spin != null:
		tower_cost_stone_spin.value = int(cost.get("stone", 10))
	if tower_role_option != null:
		_select_option_by_meta(tower_role_option, str(tw.get("tower_role", "ATTACK")))
	if tower_support_heal_spin != null:
		tower_support_heal_spin.value = int(tw.get("support_heal", 0))
	if tower_support_shield_spin != null:
		tower_support_shield_spin.value = int(tw.get("support_shield", 0))
	if tower_wall_repair_spin != null:
		tower_wall_repair_spin.value = int(tw.get("wall_repair", 0))
	tower_desc_edit.text = str(tw.get("description", ""))
	tower_delete_button.disabled = false
	_set_editor_status(tower_status_label, "")


func _on_tower_new_pressed() -> void:
	_clear_tower_form()
	_set_editor_status(tower_status_label, "새 커스텀 타워 작성 모드입니다.")


func _on_tower_duplicate_pressed() -> void:
	if _selected_tower_id.is_empty():
		_set_editor_status(tower_status_label, "복제할 타워를 먼저 선택하세요.", false)
		return
	_selected_tower_id = ""
	tower_list.deselect_all()
	tower_name_edit.text = tower_name_edit.text.strip_edges() + " (복사본)"
	tower_id_label.text = "타워 ID: (복제본 - 새 ID로 저장됨)"
	tower_delete_button.disabled = true
	_set_editor_status(tower_status_label, "현재 타워 설정을 복제했습니다. 저장하면 새 ID로 생성됩니다.")


func _clear_tower_form() -> void:
	_selected_tower_id = ""
	tower_list.deselect_all()
	tower_id_label.text = "타워 ID: (새 타워로 저장됨)"
	tower_name_edit.text = ""
	_populate_element_dropdown(tower_element_option, "FIRE")
	tower_scope_option.select(0)
	tower_atk_spin.value = 25
	tower_interval_spin.value = 1.5
	_populate_skill_dropdown(tower_on_hit_option, "")
	tower_cost_mat_spin.value = 20
	tower_cost_gold_spin.value = 35
	if tower_cost_wood_spin != null:
		tower_cost_wood_spin.value = 10
	if tower_cost_stone_spin != null:
		tower_cost_stone_spin.value = 10
	if tower_role_option != null:
		tower_role_option.select(0)
	if tower_support_heal_spin != null:
		tower_support_heal_spin.value = 0
	if tower_support_shield_spin != null:
		tower_support_shield_spin.value = 0
	if tower_wall_repair_spin != null:
		tower_wall_repair_spin.value = 0
	tower_desc_edit.text = ""
	tower_delete_button.disabled = true


func _on_tower_save_pressed() -> void:
	var t_name: String = tower_name_edit.text.strip_edges()
	if t_name.is_empty():
		_set_editor_status(tower_status_label, "오류: 타워 이름을 입력해 주세요.", false)
		return
	var role_id: String = str(tower_role_option.get_item_metadata(maxi(0, tower_role_option.selected))) if tower_role_option != null and tower_role_option.item_count > 0 else "ATTACK"
	var payload: Dictionary = {
		"name": t_name,
		"description": tower_desc_edit.text.strip_edges(),
		"element": _get_selected_dropdown_skill_id(tower_element_option),
		"target_scope": str(tower_scope_option.get_item_metadata(tower_scope_option.selected)),
		"tower_role": role_id,
		"atk": int(tower_atk_spin.value),
		"attack_interval": tower_interval_spin.value,
		"support_heal": int(tower_support_heal_spin.value) if tower_support_heal_spin != null else 0,
		"support_shield": int(tower_support_shield_spin.value) if tower_support_shield_spin != null else 0,
		"wall_repair": int(tower_wall_repair_spin.value) if tower_wall_repair_spin != null else 0,
		"on_hit_effect_id": _get_selected_dropdown_skill_id(tower_on_hit_option),
		"build_cost": {
			"materials": int(tower_cost_mat_spin.value),
			"gold": int(tower_cost_gold_spin.value),
			"wood": int(tower_cost_wood_spin.value) if tower_cost_wood_spin != null else 10,
			"stone": int(tower_cost_stone_spin.value) if tower_cost_stone_spin != null else 10,
		},
	}
	var saved_id: String = DataManager.save_tower(payload, _selected_tower_id)
	if saved_id.is_empty():
		_set_editor_status(tower_status_label, "저장 실패: towers.json 쓰기 권한을 확인하세요.", false)
		return
	_selected_tower_id = saved_id
	_refresh_lists()
	tower_id_label.text = "타워 ID: %s (towers.json)" % saved_id
	tower_delete_button.disabled = false
	_set_editor_status(tower_status_label, "저장 완료: %s (%s)" % [DataManager.TOWERS_FILE, saved_id])


func _on_tower_delete_pressed() -> void:
	if _selected_tower_id.is_empty():
		return
	var target_id: String = _selected_tower_id
	if DataManager.delete_tower(target_id):
		_clear_tower_form()
		_set_editor_status(tower_status_label, "삭제 완료: %s" % target_id)
	else:
		_set_editor_status(tower_status_label, "삭제 실패: 타워를 찾을 수 없습니다.", false)


# ==========================================
# 10. 소비 아이템 편집기 로직 (data/items.json)
# ==========================================
func _on_item_selected(index: int) -> void:
	if index < 0 or index >= item_list.item_count:
		return
	var iid: String = str(item_list.get_item_metadata(index))
	var it: Dictionary = _find_entry_by_key(DataManager.items, "id", iid)
	if it.is_empty():
		return
	_selected_item_id = iid
	item_id_label.text = "아이템 ID: %s (items.json)" % _selected_item_id
	item_name_edit.text = str(it.get("name", ""))
	var r_idx: int = DataManager.RARITIES.find(DataManager.normalize_rarity(it.get("rarity", "N")))
	item_rarity_option.select(maxi(0, r_idx))
	var t_idx: int = DataManager.ITEM_TYPES.find(str(it.get("item_type", "HEAL_HP")))
	item_type_option.select(maxi(0, t_idx))
	var s_idx: int = DataManager.ITEM_SCOPES.find(str(it.get("target_scope", "SINGLE_ALLY")))
	item_scope_option.select(maxi(0, s_idx))
	item_power_spin.value = float(it.get("power", 45.0))
	item_duration_spin.value = float(it.get("duration", 1))
	var cost: Dictionary = it.get("buy_cost", {"gold": 15})
	item_cost_gold_spin.value = float(cost.get("gold", 15))
	item_combat_check.button_pressed = bool(it.get("usable_in_combat", true))
	item_dungeon_check.button_pressed = bool(it.get("usable_in_dungeon", false))
	item_desc_edit.text = str(it.get("description", ""))
	item_delete_button.disabled = false
	_set_editor_status(item_status_label, "")
	_update_item_defense_preview()


func _on_item_new_pressed() -> void:
	_clear_item_form()
	_set_editor_status(item_status_label, "새 아이템 작성 모드입니다.")


func _on_item_duplicate_pressed() -> void:
	if _selected_item_id.is_empty():
		_set_editor_status(item_status_label, "복제할 아이템을 먼저 선택하세요.", false)
		return
	_selected_item_id = ""
	item_list.deselect_all()
	item_name_edit.text = item_name_edit.text.strip_edges() + " (복사본)"
	item_id_label.text = "아이템 ID: (복제본 - 새 ID로 저장됨)"
	item_delete_button.disabled = true
	_set_editor_status(item_status_label, "현재 아이템 설정을 복제했습니다. 저장하면 새 ID로 생성됩니다.")


func _clear_item_form() -> void:
	_selected_item_id = ""
	item_list.deselect_all()
	item_id_label.text = "아이템 ID: (새 아이템으로 저장됨)"
	item_name_edit.text = ""
	item_rarity_option.select(0)
	item_type_option.select(0)
	item_scope_option.select(0)
	item_power_spin.value = 45.0
	item_duration_spin.value = 1.0
	item_cost_gold_spin.value = 15.0
	item_combat_check.button_pressed = true
	item_dungeon_check.button_pressed = true
	item_desc_edit.text = ""
	item_delete_button.disabled = true
	_update_item_defense_preview()


func _on_item_save_pressed() -> void:
	var i_name: String = item_name_edit.text.strip_edges()
	if i_name.is_empty():
		_set_editor_status(item_status_label, "오류: 아이템 이름을 입력하세요.", false)
		return
	var payload: Dictionary = {
		"name": i_name,
		"description": item_desc_edit.text.strip_edges(),
		"rarity": item_rarity_option.get_item_text(item_rarity_option.selected),
		"item_type": str(item_type_option.get_item_metadata(item_type_option.selected)),
		"target_scope": str(item_scope_option.get_item_metadata(item_scope_option.selected)),
		"power": item_power_spin.value,
		"duration": int(item_duration_spin.value),
		"usable_in_combat": item_combat_check.button_pressed,
		"usable_in_dungeon": item_dungeon_check.button_pressed,
		"buy_cost": {"gold": int(item_cost_gold_spin.value)},
	}
	var saved_id: String = DataManager.save_item(payload, _selected_item_id)
	if saved_id.is_empty():
		_set_editor_status(item_status_label, "저장 실패: items.json 쓰기 권한을 확인하세요.", false)
		return
	_selected_item_id = saved_id
	_refresh_lists()
	item_id_label.text = "아이템 ID: %s (items.json)" % saved_id
	item_delete_button.disabled = false
	_set_editor_status(item_status_label, "저장 완료: %s (%s)" % [DataManager.ITEMS_FILE, saved_id])


func _on_item_delete_pressed() -> void:
	if _selected_item_id.is_empty():
		return
	var target_id: String = _selected_item_id
	if DataManager.delete_item(target_id):
		_clear_item_form()
		_set_editor_status(item_status_label, "삭제 완료: %s" % target_id)
	else:
		_set_editor_status(item_status_label, "삭제 실패: 아이템을 찾을 수 없습니다.", false)


# ==========================================
# 11. 연구 트리 편집기 로직 (data/research.json)
# ==========================================
func _on_research_selected(index: int) -> void:
	if _res_list == null or index < 0 or index >= _res_list.item_count:
		return
	var rid: String = str(_res_list.get_item_metadata(index))
	var res: Dictionary = _find_entry_by_key(DataManager.researches, "id", rid)
	if res.is_empty():
		return
	_selected_research_id = rid
	_res_id_label.text = "연구 ID: %s (research.json)" % rid
	_res_name_edit.text = str(res.get("name", ""))
	_res_days_spin.value = int(res.get("duration_days", 1))
	var cost: Dictionary = res.get("cost", {})
	_res_cost_gold_spin.value = int(cost.get("gold", 30))
	_res_cost_mat_spin.value = int(cost.get("materials", 20))
	_populate_research_prereq_options(str(res.get("prerequisite_id", "")))
	var pbs: Dictionary = res.get("passive_bonuses", {})
	for pb_key in _res_pb_spins:
		var sp: SpinBox = _res_pb_spins[pb_key] as SpinBox
		if sp != null:
			sp.value = float(pbs.get(pb_key, 0.0))
	var ut: Array = res.get("unlock_towers", [])
	for tid in _res_tower_checks:
		if tid == "_container":
			continue
		var cb: CheckBox = _res_tower_checks[tid] as CheckBox
		if cb != null:
			cb.button_pressed = ut.has(tid)
	var ue: Array = res.get("unlock_equips", [])
	for eid in _res_equip_checks:
		if eid == "_container":
			continue
		var cb: CheckBox = _res_equip_checks[eid] as CheckBox
		if cb != null:
			cb.button_pressed = ue.has(eid)
	_res_desc_edit.text = str(res.get("description", ""))
	_res_delete_button.disabled = false
	_set_editor_status(_res_status_label, "")


func _clear_research_form() -> void:
	_selected_research_id = ""
	if _res_list != null:
		_res_list.deselect_all()
	_res_id_label.text = "연구 ID: (새 연구로 저장됨)"
	_res_name_edit.text = ""
	_res_days_spin.value = 1
	_res_cost_gold_spin.value = 30
	_res_cost_mat_spin.value = 20
	_populate_research_prereq_options("")
	for pb_key in _res_pb_spins:
		var sp: SpinBox = _res_pb_spins[pb_key] as SpinBox
		if sp != null:
			sp.value = 0.0
	for tid in _res_tower_checks:
		if tid != "_container" and _res_tower_checks[tid] is CheckBox:
			(_res_tower_checks[tid] as CheckBox).button_pressed = false
	for eid in _res_equip_checks:
		if eid != "_container" and _res_equip_checks[eid] is CheckBox:
			(_res_equip_checks[eid] as CheckBox).button_pressed = false
	_res_desc_edit.text = ""
	_res_delete_button.disabled = true
	_set_editor_status(_res_status_label, "새 연구 작성 모드입니다.")


func _on_research_duplicate_pressed() -> void:
	if _selected_research_id.is_empty():
		_set_editor_status(_res_status_label, "복제할 연구를 먼저 선택하세요.", false)
		return
	_selected_research_id = ""
	if _res_list != null:
		_res_list.deselect_all()
	_res_name_edit.text = _res_name_edit.text.strip_edges() + " (복사본)"
	_res_id_label.text = "연구 ID: (복제본 - 새 ID로 저장됨)"
	_res_delete_button.disabled = true
	_set_editor_status(_res_status_label, "현재 연구 설정을 복제했습니다. 저장하면 새 ID로 생성됩니다.")


func _on_research_save_pressed() -> void:
	var r_name: String = _res_name_edit.text.strip_edges()
	if r_name.is_empty():
		_set_editor_status(_res_status_label, "오류: 연구명을 입력해 주세요.", false)
		return
	var pbs: Dictionary = {}
	for pb_key in _res_pb_spins:
		var sp: SpinBox = _res_pb_spins[pb_key] as SpinBox
		if sp != null and absf(sp.value) > 0.0001:
			pbs[pb_key] = snappedf(sp.value, 0.01)
	var ut: Array[String] = []
	for tid in _res_tower_checks:
		if tid != "_container" and _res_tower_checks[tid] is CheckBox and (_res_tower_checks[tid] as CheckBox).button_pressed:
			ut.append(str(tid))
	var ue: Array[String] = []
	for eid in _res_equip_checks:
		if eid != "_container" and _res_equip_checks[eid] is CheckBox and (_res_equip_checks[eid] as CheckBox).button_pressed:
			ue.append(str(eid))
	var prereq: String = _get_selected_dropdown_skill_id(_res_prereq_option)
	var payload: Dictionary = {
		"name": r_name,
		"description": _res_desc_edit.text.strip_edges(),
		"duration_days": int(_res_days_spin.value),
		"cost": {
			"gold": int(_res_cost_gold_spin.value),
			"materials": int(_res_cost_mat_spin.value),
		},
		"prerequisite_id": prereq,
		"unlock_towers": ut,
		"unlock_equips": ue,
		"passive_bonuses": pbs,
	}
	var saved_id: String = DataManager.save_research(payload, _selected_research_id)
	if saved_id.is_empty():
		_set_editor_status(_res_status_label, "저장 실패: research.json 쓰기 권한을 확인하세요.", false)
		return
	_selected_research_id = saved_id
	_refresh_lists()
	_populate_research_prereq_options(prereq)
	_res_id_label.text = "연구 ID: %s (research.json)" % saved_id
	_res_delete_button.disabled = false
	_set_editor_status(_res_status_label, "저장 완료: %s (%s)" % [DataManager.RESEARCH_FILE, saved_id])


func _on_research_delete_pressed() -> void:
	if _selected_research_id.is_empty():
		return
	var target_id: String = _selected_research_id
	if DataManager.delete_research(target_id):
		_clear_research_form()
		_set_editor_status(_res_status_label, "삭제 완료: %s" % target_id)
	else:
		_set_editor_status(_res_status_label, "삭제 실패: 연구 항목을 찾을 수 없습니다.", false)
