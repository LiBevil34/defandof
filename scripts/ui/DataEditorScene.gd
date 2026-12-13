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
var _selected_race_id: String = ""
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
var hero_race_option: OptionButton = null
var hero_race_preview_label: Label = null
var hero_passive_option: OptionButton = null
var hero_lock_temp_check: CheckBox = null
var _hero_fixed_temp_checks: Dictionary = {} # temp_id -> CheckBox
var _hero_obtain_type_checks: Dictionary = {} # obtain_type -> CheckBox
var hero_portrait_path_edit: LineEdit = null
var hero_portrait_preview: TextureRect = null
var hero_ap_spin: SpinBox = null
var hero_max_mana_spin: SpinBox = null
var hero_mana_regen_spin: SpinBox = null
var hero_deploy_cost_spin: SpinBox = null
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
var equip_element_option: OptionButton = null
var skill_element_option: OptionButton = null

var hero_id_edit: LineEdit = null
var hero_portrait_status_label: Label = null
var _hero_range_ctrl: Dictionary = {} # 9-cell editor state/UI dict
var class_id_edit: LineEdit = null
var class_portrait_status_label: Label = null
var _class_range_ctrl: Dictionary = {} # 9-cell editor state/UI dict
var _skill_range_ctrl: Dictionary = {} # 9-cell editor state/UI dict (AOE only)
var _tab_jump_option: OptionButton = null
var class_vision_spin: SpinBox = null
var class_danger_sense_check: CheckBox = null
var class_base_rarity_option: OptionButton = null
var class_fixed_element_option: OptionButton = null
var class_promote_to_edit: LineEdit = null
var class_atk_type_option: OptionButton = null
var class_base_hp_spin: SpinBox = null
var class_base_ad_spin: SpinBox = null
var class_base_ap_spin: SpinBox = null
var class_base_def_spin: SpinBox = null
var class_base_heal_spin: SpinBox = null
var class_base_spd_spin: SpinBox = null
var class_default_skill_option: OptionButton = null
var class_default_passive_option: OptionButton = null
var class_stat_guide_label: Label = null
var hero_stat_guide_label: Label = null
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
var _portrait_target_status: Label = null
var _portrait_target_id_edit: LineEdit = null
var _portrait_target_dir: String = "res://assets"

var dun_ev_min_stage_option: OptionButton = null
var dun_ev_max_stage_option: OptionButton = null
var dun_ev_story_option: OptionButton = null
var dun_ev_cost_wood_spin: SpinBox = null
var dun_ev_cost_stone_spin: SpinBox = null
var dun_ev_reward_wood_spin: SpinBox = null
var dun_ev_reward_stone_spin: SpinBox = null
var dun_ev_reward_fine_food_spin: SpinBox = null
var dun_ev_reward_pop_spin: SpinBox = null
var dun_ev_reward_unrest_spin: SpinBox = null
var dun_ev_reward_atk_bonus_spin: SpinBox = null
var dun_ev_reward_hp_bonus_spin: SpinBox = null
var dun_ev_reward_item_option: OptionButton = null
var dun_ev_choice_story_option: OptionButton = null

var dungeon_diff_bonus_spin: SpinBox = null
var dungeon_min_stage_spin: SpinBox = null
var dungeon_max_stage_spin: SpinBox = null
var dungeon_feature_tag_edit: LineEdit = null
var _dungeon_season_checks: Dictionary = {} # season_key -> CheckBox

var enemy_category_option: OptionButton = null
var enemy_archetype_option: OptionButton = null
var enemy_tier_option: OptionButton = null
var enemy_tier_filter_option: OptionButton = null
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
var _enemy_boss_config_panel: PanelContainer = null
var _enemy_boss_title_edit: LineEdit = null
var _enemy_boss_enrage_hp_spin: SpinBox = null
var _enemy_boss_enrage_atk_spin: SpinBox = null
var _enemy_boss_enrage_spd_spin: SpinBox = null
var _enemy_boss_cc_resist_spin: SpinBox = null
var _enemy_boss_pat_cd_spin: SpinBox = null
var _enemy_boss_pattern_checks: Dictionary = {} # pattern_key -> CheckBox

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
var _story_trigger_phase_option: OptionButton = null
var _story_trigger_season_option: OptionButton = null
var _story_trigger_year_spin: SpinBox = null
var _story_trigger_day_spin: SpinBox = null
var _story_trigger_wave_spin: SpinBox = null
var _story_trigger_dungeon_option: OptionButton = null
var _story_trigger_boss_count_spin: SpinBox = null
var _story_trigger_hero_option: OptionButton = null
var _story_require_flag_edit: LineEdit = null
var _story_priority_spin: SpinBox = null
var _story_play_once_check: CheckButton = null
var _story_step_hero_option: OptionButton = null
var _story_timeline_vbox: VBoxContainer = null
var _story_status_label: Label = null
var _story_delete_button: Button = null

# --- 13. 종족 편집기 UI (data/races.json) ---
var _race_list: ItemList = null
var _race_id_label: Label = null
var _race_id_edit: LineEdit = null
var _race_name_edit: LineEdit = null
var _race_color_picker: ColorPickerButton = null
var _race_desc_edit: TextEdit = null
var _race_pros_edit: LineEdit = null
var _race_cons_edit: LineEdit = null
var _race_stat_spins: Dictionary = {} # key -> SpinBox
var _race_cond_spins: Dictionary = {} # key -> SpinBox
var _race_resist_burn_spin: SpinBox = null
var _race_resist_poison_spin: SpinBox = null
var _race_weight_spins: Dictionary = {} # class_group -> SpinBox
var _race_status_label: Label = null
var _race_delete_button: Button = null

# --- 14. 기질 편집기 UI (data/temperaments.json) ---
var _selected_temperament_id: String = ""
var _temp_list: ItemList = null
var _temp_cat_filter_option: OptionButton = null
var _temp_id_label: Label = null
var _temp_id_edit: LineEdit = null
var _temp_name_edit: LineEdit = null
var _temp_category_option: OptionButton = null
var _temp_origin_option: OptionButton = null
var _temp_curable_check: CheckBox = null
var _temp_incompat_edit: LineEdit = null
var _temp_summary_edit: LineEdit = null
var _temp_hint_edit: LineEdit = null
var _temp_stat_spins: Dictionary = {} # stat_key -> SpinBox
var _temp_status_label: Label = null
var _temp_delete_button: Button = null

# --- 15. 유물(Relics) 편집기 UI (data/relics.json) ---
var _selected_relic_id: String = ""
var _relic_list: ItemList = null
var _relic_cat_filter_option: OptionButton = null
var _relic_rarity_filter_option: OptionButton = null
var _relic_id_label: Label = null
var _relic_id_edit: LineEdit = null
var _relic_name_edit: LineEdit = null
var _relic_rarity_option: OptionButton = null
var _relic_category_option: OptionButton = null
var _relic_mode_scope_checks: Dictionary = {} # scope_key -> CheckBox
var _relic_icon_edit: LineEdit = null
var _relic_icon_preview: TextureRect = null
var _relic_desc_edit: TextEdit = null
var _relic_stackable_check: CheckBox = null
var _relic_enabled_check: CheckBox = null
var _relic_effects_vbox: VBoxContainer = null
var _relic_effect_rows: Array[Dictionary] = [] # [{ "type_opt", "val_spin", "target_edit", "preview_lbl" }]
var _relic_summary_preview_label: Label = null
var _relic_status_label: Label = null
var _relic_delete_button: Button = null
var _relic_delete_confirm_dialog: ConfirmationDialog = null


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
	_clear_relic_form()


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
	var dun_right_vbox: Node = dungeon_id_label.get_parent()
	if dun_right_vbox is VBoxContainer and not dun_right_vbox.has_node("SectorOverrideNoticeLabel"):
		var notice_lbl := Label.new()
		notice_lbl.name = "SectorOverrideNoticeLabel"
		notice_lbl.text = "※ 필드 구획(FIELD_GRID)의 실제 크기·난이도·드랍 장비는 data/world_sectors.json 값이 우선 적용됩니다."
		notice_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		notice_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		notice_lbl.add_theme_font_size_override("font_size", 12)
		notice_lbl.modulate = Color(1.0, 0.86, 0.50)
		dun_right_vbox.add_child(notice_lbl)
		dun_right_vbox.move_child(notice_lbl, dungeon_id_label.get_index() + 1)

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
	hero_element_option.add_item("무속성 (NONE)")
	hero_element_option.set_item_metadata(0, "NONE")
	var selected_idx: int = 0
	for i in range(DataManager.elements.size()):
		var elem: Dictionary = DataManager.elements[i]
		var e_id: String = str(elem["id"])
		var e_name: String = str(elem["name"])
		hero_element_option.add_item("%s (%s)" % [e_name, e_id])
		hero_element_option.set_item_metadata(i + 1, e_id)
		if not target_id.is_empty() and e_id == target_id:
			selected_idx = i + 1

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
	if hero_deploy_cost_spin != null and _selected_hero_path.is_empty():
		hero_deploy_cost_spin.value = DataManager.get_default_deploy_cost(_get_selected_rarity())


func _get_selected_rarity() -> String:
	if hero_rarity_option.item_count == 0 or hero_rarity_option.selected < 0:
		return "N"
	return str(hero_rarity_option.get_item_text(hero_rarity_option.selected))


func _update_skill_slots_by_rarity() -> void:
	var rarity: String = _get_selected_rarity()
	var is_named_h: bool = hero_named_check.button_pressed if hero_named_check != null else false
	var rules: Dictionary = DataManager.get_skill_slot_rules(rarity, is_named_h)
	if hero_passive_option != null:
		hero_passive_option.disabled = not bool(rules["passive"])
	hero_skill_option.disabled = not bool(rules["active1"])
	hero_skill2_option.disabled = not bool(rules["active2"])
	hero_ultimate_option.disabled = not bool(rules["ultimate"])
	_refresh_hero_stat_guide()


func _refresh_hero_stat_guide() -> void:
	if hero_stat_guide_label == null:
		return
	var r: String = _get_selected_rarity()
	var hp_v: int = int(hero_hp_spin.value) if hero_hp_spin != null else -1
	var ad_v: int = int(hero_atk_spin.value) if hero_atk_spin != null else 0
	var ap_v: int = int(hero_ap_spin.value) if hero_ap_spin != null else 0
	var def_v: int = int(hero_def_spin.value) if hero_def_spin != null else -1
	var heal_v: int = int(hero_heal_spin.value) if hero_heal_spin != null else 0
	var spd_v: int = int(hero_speed_spin.value) if hero_speed_spin != null else -1
	hero_stat_guide_label.text = DataManager.format_rarity_stat_guide_text(r, hp_v, maxi(ad_v, ap_v), def_v, heal_v, spd_v)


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
	_update_skill_slots_by_rarity()


func _on_hero_named_source_changed(index: int) -> void:
	hero_named_check.button_pressed = (index > 0)
	_update_skill_slots_by_rarity()


func _on_equip_named_pressed() -> void:
	equip_craftable_check.button_pressed = not equip_named_check.button_pressed


func _get_selected_element_id() -> String:
	if hero_element_option.item_count == 0 or hero_element_option.selected < 0:
		return "NONE"
	return str(hero_element_option.get_item_metadata(hero_element_option.selected))


func _get_selected_dropdown_skill_id(option_btn: OptionButton) -> String:
	if option_btn.item_count == 0 or option_btn.selected < 0:
		return ""
	return str(option_btn.get_item_metadata(option_btn.selected))


func _populate_element_dropdown(opt: OptionButton, select_element_id: String = "", allow_none: bool = false) -> void:
	if opt == null:
		return
	var target_id: String = select_element_id.strip_edges().to_upper()
	if target_id.is_empty() and opt.item_count > 0 and opt.selected >= 0:
		target_id = str(opt.get_item_metadata(opt.selected)).strip_edges().to_upper()
	opt.clear()
	var sel: int = 0
	var offset: int = 0
	if allow_none:
		opt.add_item("무속성 (NONE)")
		opt.set_item_metadata(0, "NONE")
		offset = 1
	for i in range(DataManager.elements.size()):
		var elem: Dictionary = DataManager.elements[i]
		var eid: String = str(elem["id"])
		opt.add_item("%s (%s)" % [str(elem["name"]), eid])
		opt.set_item_metadata(i + offset, eid)
		if not target_id.is_empty() and eid == target_id:
			sel = i + offset
	if allow_none and (target_id.is_empty() or target_id == "NONE"):
		sel = 0
	if opt.item_count > 0:
		opt.select(sel)


func _on_data_reloaded() -> void:
	_populate_element_options(_get_selected_element_id())
	_populate_element_dropdown(enemy_element_option, _get_selected_dropdown_skill_id(enemy_element_option))
	_populate_element_dropdown(tower_element_option, _get_selected_dropdown_skill_id(tower_element_option))
	if skill_element_option != null:
		_populate_element_dropdown(skill_element_option, _get_selected_dropdown_skill_id(skill_element_option), true)
	if equip_element_option != null:
		_populate_element_dropdown(equip_element_option, _get_selected_dropdown_skill_id(equip_element_option), true)
	if class_fixed_element_option != null:
		_populate_element_dropdown(class_fixed_element_option, _get_selected_dropdown_skill_id(class_fixed_element_option), true)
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
	if hero_race_option != null:
		_populate_hero_race_options(_get_selected_hero_race_id())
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
		var tc: TabContainer = tab_ctrl as TabContainer
		_build_research_tab(tc)
		_build_story_tab(tc)
		_build_race_tab(tc)
		_build_temperament_tab(tc)
		_build_relic_tab(tc)
		_setup_quick_tab_jump(tc)

	_attach_all_search_bars()
	_story_preview_overlay = STORY_OVERLAY_SCRIPT.new()
	add_child(_story_preview_overlay)


func _setup_quick_tab_jump(tc: TabContainer) -> void:
	var top_bar: Node = reload_all_button.get_parent()
	if not (top_bar is BoxContainer) or _tab_jump_option != null:
		return
	var j_lbl := Label.new()
	j_lbl.text = "빠른 탭 이동:"
	j_lbl.modulate = AssetManager.COL_TEXT_GOLD
	_tab_jump_option = OptionButton.new()
	_tab_jump_option.custom_minimum_size = Vector2(210, 32)
	for i in range(tc.get_tab_count()):
		_tab_jump_option.add_item(tc.get_tab_title(i))
	_tab_jump_option.select(tc.current_tab)
	_tab_jump_option.item_selected.connect(func(idx: int) -> void:
		if idx >= 0 and idx < tc.get_tab_count() and tc.current_tab != idx:
			tc.current_tab = idx
	)
	tc.tab_changed.connect(func(tab_idx: int) -> void:
		if _tab_jump_option != null and tab_idx >= 0 and tab_idx < _tab_jump_option.item_count and _tab_jump_option.selected != tab_idx:
			_tab_jump_option.select(tab_idx)
	)
	top_bar.add_child(j_lbl)
	top_bar.add_child(_tab_jump_option)
	var reload_idx: int = reload_all_button.get_index()
	top_bar.move_child(j_lbl, reload_idx)
	top_bar.move_child(_tab_jump_option, reload_idx + 1)


func _polish_editor_layout() -> void:
	AssetManager.style_cta_button(reload_all_button, "azure", 6)
	var top_bar: Node = reload_all_button.get_parent()
	if top_bar is BoxContainer and top_bar.get_node_or_null("ReturnToTitleButton") == null:
		var title_btn := Button.new()
		title_btn.name = "ReturnToTitleButton"
		title_btn.text = "타이틀로 복귀"
		title_btn.custom_minimum_size = Vector2(132, 34)
		AssetManager.style_cta_button(title_btn, "gold", 6)
		title_btn.pressed.connect(func() -> void:
			GlobalData.hide_detail_popup()
			get_tree().change_scene_to_file("res://scenes/ui/TitleScene.tscn")
		)
		top_bar.add_child(title_btn)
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
	if _race_list != null:
		_attach_search_filter("race", _race_list)
	if _temp_list != null:
		_attach_search_filter("temperament", _temp_list)
	if _relic_list != null:
		_attach_search_filter("relic", _relic_list)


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
		# 종족(Race) 선택 행 + 종족 패시브 미리보기
		var race_row := HBoxContainer.new()
		race_row.add_theme_constant_override("separation", 10)
		var race_lbl := Label.new()
		race_lbl.custom_minimum_size = Vector2(130, 0)
		race_lbl.text = "종족 (Race)"
		race_row.add_child(race_lbl)
		hero_race_option = OptionButton.new()
		hero_race_option.custom_minimum_size = Vector2(160, 0)
		hero_race_option.item_selected.connect(func(_i: int) -> void: _update_hero_race_preview())
		race_row.add_child(hero_race_option)
		hero_race_preview_label = Label.new()
		hero_race_preview_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		hero_race_preview_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		hero_race_preview_label.add_theme_font_size_override("font_size", 12)
		hero_race_preview_label.modulate = Color(0.76, 0.90, 0.98)
		race_row.add_child(hero_race_preview_label)
		form_vbox.add_child(race_row)
		form_vbox.move_child(race_row, hero_skill_edit.get_index())
		_populate_hero_race_options("human")
		hero_speed_spin.tooltip_text = "ATB 행동 게이지 속도 (권장 7~14, 종족 보정 후 5~15 클램프)"

		# 출격 코스트 (deploy_cost) 편집 행
		var deploy_row := HBoxContainer.new()
		deploy_row.add_theme_constant_override("separation", 10)
		var deploy_lbl := Label.new()
		deploy_lbl.custom_minimum_size = Vector2(130, 0)
		deploy_lbl.text = "출격 코스트 (Cost)"
		deploy_row.add_child(deploy_lbl)
		hero_deploy_cost_spin = SpinBox.new()
		hero_deploy_cost_spin.min_value = 1
		hero_deploy_cost_spin.max_value = 9
		hero_deploy_cost_spin.step = 1
		hero_deploy_cost_spin.value = 1
		hero_deploy_cost_spin.custom_minimum_size = Vector2(110, 0)
		hero_deploy_cost_spin.tooltip_text = "공격 페이즈(던전) 출격 시 소모 코스트 (기본 폴백: N=1, R=2, SR=3, SSR=4)"
		deploy_row.add_child(hero_deploy_cost_spin)
		var deploy_hint := Label.new()
		deploy_hint.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		deploy_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		deploy_hint.add_theme_font_size_override("font_size", 12)
		deploy_hint.modulate = Color(0.76, 0.84, 0.94)
		deploy_hint.text = "기본 권장값: N=1 · R=2 · SR=3 · SSR=4 (1~9 자유 설정)"
		deploy_row.add_child(deploy_hint)
		form_vbox.add_child(deploy_row)
		form_vbox.move_child(deploy_row, hero_skill_edit.get_index())

		# 영웅 획득 경로 (obtain_type) 체크박스 그룹
		var obtain_panel := PanelContainer.new()
		obtain_panel.name = "HeroObtainTypePanel"
		var ov := VBoxContainer.new()
		ov.add_theme_constant_override("separation", 4)
		obtain_panel.add_child(ov)
		var o_lbl := Label.new()
		o_lbl.text = "영웅 획득 경로 (obtain_type · 복수 선택 가능, 미선택 시 자동 GACHA):"
		o_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		o_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		ov.add_child(o_lbl)
		var o_grid := GridContainer.new()
		o_grid.columns = 2
		o_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		ov.add_child(o_grid)
		_hero_obtain_type_checks.clear()
		for ot_key in DataManager.OBTAIN_TYPES:
			var cb := CheckBox.new()
			cb.text = str(DataManager.OBTAIN_TYPE_LABELS.get(ot_key, ot_key))
			cb.tooltip_text = str(DataManager.OBTAIN_TYPE_GUIDE_TEXTS.get(ot_key, ""))
			cb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			cb.button_pressed = (ot_key == "GACHA")
			o_grid.add_child(cb)
			_hero_obtain_type_checks[ot_key] = cb
		form_vbox.add_child(obtain_panel)
		form_vbox.move_child(obtain_panel, hero_skill_edit.get_index())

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
		t_scroll.follow_focus = false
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

		# 영웅 편집기 최상단: 커스텀 ID 입력 + 72x72 초상화 미리보기/자동경로 카드
		var hero_id_port: Dictionary = _create_id_and_portrait_card(
			"영웅 ID (파일/초상화명):",
			"예: hero_named_arthur (원하는 영문/한글 ID 자유 입력)",
			"res://assets/heroes/portraits"
		)
		hero_id_edit = hero_id_port["id_edit"] as LineEdit
		hero_portrait_path_edit = hero_id_port["path_edit"] as LineEdit
		hero_portrait_preview = hero_id_port["preview"] as TextureRect
		hero_portrait_status_label = hero_id_port["status_lbl"] as Label
		form_vbox.add_child(hero_id_port["card"] as Control)
		form_vbox.move_child(hero_id_port["card"] as Control, 0)

		# 1) 영웅 기초 전투 스탯 카드 (HP · AD · DEF · SPD · 치유력 — AP/마나 패널과 통일된 카드 스타일)
		var old_stats_row: Node = hero_atk_spin.get_parent()
		var base_stat_insert_idx: int = old_stats_row.get_index() if (old_stats_row != null and old_stats_row.get_parent() == form_vbox) else hero_skill_edit.get_index()

		var base_stat_panel := PanelContainer.new()
		base_stat_panel.name = "HeroBaseStatsCard"
		base_stat_panel.add_theme_stylebox_override("panel", AssetManager.make_panel_style(Color(0.08, 0.11, 0.17, 0.94), Color(0.36, 0.54, 0.78, 0.78), 6, 1, 8))
		var bs_vb := VBoxContainer.new()
		bs_vb.add_theme_constant_override("separation", 6)
		base_stat_panel.add_child(bs_vb)

		var bs_top := HBoxContainer.new()
		bs_top.add_theme_constant_override("separation", 8)
		var bs_hdr := Label.new()
		bs_hdr.text = "■ 기초 전투 스탯 (HP · AD · DEF · SPD · 치유)"
		bs_hdr.modulate = AssetManager.COL_TEXT_GOLD
		bs_hdr.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		bs_top.add_child(bs_hdr)
		var seed_btn := Button.new()
		seed_btn.text = "선택 직군 기본 스탯·사거리 불러오기"
		seed_btn.tooltip_text = "현재 선택한 세부 직군의 기본 스탯(등급 보정 포함)과 9칸 사거리 설정을 폼에 채웁니다."
		AssetManager.style_cta_button(seed_btn, "azure", 6)
		seed_btn.pressed.connect(_apply_selected_class_defaults_to_hero_form)
		bs_top.add_child(seed_btn)
		bs_vb.add_child(bs_top)

		var bs_grid := GridContainer.new()
		bs_grid.columns = 6
		bs_grid.add_theme_constant_override("h_separation", 8)
		bs_grid.add_theme_constant_override("v_separation", 6)
		for pair_sp in [
			["최대 HP:", hero_hp_spin],
			["AD(물리):", hero_atk_spin],
			["DEF(방어):", hero_def_spin],
			["SPD(속도):", hero_speed_spin],
			["치유력:", hero_heal_spin],
		]:
			var sp_n: Control = pair_sp[1] as Control
			if sp_n != null and sp_n.get_parent() != null:
				sp_n.get_parent().remove_child(sp_n)
			if sp_n != null:
				sp_n.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				_add_labeled_control(bs_grid, str(pair_sp[0]), sp_n)
		bs_vb.add_child(bs_grid)
		form_vbox.add_child(base_stat_panel)
		form_vbox.move_child(base_stat_panel, base_stat_insert_idx)
		if old_stats_row != null and old_stats_row != form_vbox:
			old_stats_row.visible = false
		var def_lbl_old: Node = form_vbox.get_node_or_null("ElemDefRow/DefLabel")
		if def_lbl_old is Control:
			(def_lbl_old as Control).visible = false

		# 2) AP(마법) · 마나 · 기본공격 · 5대 적성치 카드 (기초 전투 스탯 바로 아래 배치)
		var mana_panel := PanelContainer.new()
		mana_panel.name = "HeroApManaCard"
		mana_panel.add_theme_stylebox_override("panel", AssetManager.make_panel_style(Color(0.08, 0.10, 0.16, 0.94), Color(0.28, 0.44, 0.68, 0.78), 6, 1, 8))
		var mp_vb := VBoxContainer.new()
		mp_vb.add_theme_constant_override("separation", 6)
		mana_panel.add_child(mp_vb)

		var mp_hdr := Label.new()
		mp_hdr.text = "■ AP(마법) · 마나 · 기본공격유형"
		mp_hdr.modulate = AssetManager.COL_TEXT_GOLD
		mp_vb.add_child(mp_hdr)

		var mp_grid := GridContainer.new()
		mp_grid.columns = 4
		mp_grid.add_theme_constant_override("h_separation", 8)
		mp_grid.add_theme_constant_override("v_separation", 6)
		hero_ap_spin = _make_spin(1, 999, 1, 15)
		hero_ap_spin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		hero_max_mana_spin = _make_spin(0, 999, 5, 85)
		hero_mana_regen_spin = _make_spin(0, 200, 1, 14)
		hero_basic_type_option = OptionButton.new()
		hero_basic_type_option.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		for b_pair in [["AD", "물리 기본타 (AD)"], ["AP", "마법 기본타 (AP)"]]:
			hero_basic_type_option.add_item(b_pair[1])
			hero_basic_type_option.set_item_metadata(hero_basic_type_option.item_count - 1, b_pair[0])
		_add_labeled_control(mp_grid, "AP(마법):", hero_ap_spin)
		_add_labeled_control(mp_grid, "기본공격:", hero_basic_type_option)
		_add_labeled_control(mp_grid, "최대MP:", hero_max_mana_spin)
		_add_labeled_control(mp_grid, "MP재생:", hero_mana_regen_spin)
		mp_vb.add_child(mp_grid)
		form_vbox.add_child(mana_panel)
		form_vbox.move_child(mana_panel, base_stat_panel.get_index() + 1)

		# 2-B) 독립된 5대 적성치 카드 (훈련시설 스킬 전수 자격 조건 전용)
		var hero_apt_card: PanelContainer = _create_aptitudes_card(_hero_apt_spins, "■ 영웅 5대 적성치 (스킬 전수 자격 조건 · 전투 스탯 미반영)")
		form_vbox.add_child(hero_apt_card)
		form_vbox.move_child(hero_apt_card, mana_panel.get_index() + 1)

		# 3) 영웅 전투 보정 스탯 5종을 퍼센트(%) 단위 UI로 변환 (JSON 저장 시 소수로 자동 변환)
		_configure_hero_percent_spin(hero_dmg_bonus_spin, 0.0, 1000.0, 5.0, 0.0, "피해증가 (%)", "추가 피해 증가율 (예: 15% → JSON 0.15)")
		_configure_hero_percent_spin(hero_crit_rate_spin, 15.0, 100.0, 1.0, 15.0, "치명타율 (% · 최소15%)", "치명타 확률 (최소 15% 보장 · 치유에는 미적용)")
		_configure_hero_percent_spin(hero_crit_dmg_spin, 100.0, 1000.0, 5.0, 150.0, "치명피해 (%)", "치명타 피해 배율 (예: 150% → JSON 1.50)")
		_configure_hero_percent_spin(hero_armor_pen_spin, 0.0, 100.0, 1.0, 0.0, "방어관통 (%)", "적 방어력 관통 비율 (예: 15% → JSON 0.15)")
		_configure_hero_percent_spin(hero_final_mult_spin, -90.0, 900.0, 5.0, 0.0, "최종피해 보정 (%)", "0% = 기본 100% 피해(1.0배), +10% = 110% 피해(1.1배), -10% = 90% 피해(0.9배)")

		# 4) 영웅별 상대 9칸(3x3) 버튼 토글 사거리 편집기
		_hero_range_ctrl = _create_9cell_range_editor("■ 영웅 기본 공격 사거리 (상대 3×3 진영 9칸 클릭 토글)", true)
		form_vbox.add_child(_hero_range_ctrl["panel"] as Control)
		form_vbox.move_child(_hero_range_ctrl["panel"] as Control, hero_skill_edit.get_index())


func _create_aptitudes_card(target_spins: Dictionary, title_txt: String) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", AssetManager.make_panel_style(Color(0.09, 0.10, 0.16, 0.94), Color(0.46, 0.42, 0.72, 0.78), 6, 1, 8))
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 5)
	panel.add_child(vb)

	var hdr := Label.new()
	hdr.text = title_txt
	hdr.modulate = Color(0.84, 0.78, 1.0)
	hdr.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hdr.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_child(hdr)

	var sub := Label.new()
	sub.text = "무술(근접/물리) · 비전(마법) · 신앙(치유/신성) · 전술(사격/기동/보조) · 수호(방어/도발)  |  권장: N 46~52 · R 62~68 · SR 72~78 · SSR 82~88"
	sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sub.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sub.add_theme_font_size_override("font_size", 11)
	sub.modulate = Color(0.74, 0.78, 0.90)
	vb.add_child(sub)

	var tips: Dictionary = {
		"martial": "근접·물리 계열 액티브 스킬 전수 자격치",
		"arcane": "마법·원소·어둠 계열 액티브 스킬 전수 자격치",
		"faith": "치유·신성·보호 계열 액티브 스킬 전수 자격치",
		"tactics": "사격·기동·기습·보조 계열 액티브 스킬 전수 자격치",
		"guard": "방어·도발·중갑 계열 액티브 스킬 전수 자격치",
	}
	var apt_g := GridContainer.new()
	apt_g.columns = 4
	apt_g.add_theme_constant_override("h_separation", 8)
	apt_g.add_theme_constant_override("v_separation", 4)
	target_spins.clear()
	for ak in DataManager.APTITUDE_KEYS:
		var sp := _make_spin(0, 100, 1, 30)
		sp.tooltip_text = str(tips.get(ak, ""))
		target_spins[ak] = sp
		_add_labeled_control(apt_g, DataManager.get_aptitude_label(ak) + " 적성:", sp)
	vb.add_child(apt_g)
	return panel


func _configure_hero_percent_spin(sp: SpinBox, min_v: float, max_v: float, step_v: float, def_v: float, label_txt: String, tip: String) -> void:
	if sp == null:
		return
	sp.min_value = min_v
	sp.max_value = max_v
	sp.step = step_v
	sp.value = def_v
	sp.suffix = "%"
	sp.tooltip_text = tip
	var p: Node = sp.get_parent()
	if p != null:
		var idx: int = sp.get_index()
		if idx > 0 and p.get_child(idx - 1) is Label:
			(p.get_child(idx - 1) as Label).text = label_txt


func _style_9cell_tile_button(btn: Button, active: bool) -> void:
	btn.text = "⚔ 공격가능" if active else "✕ 불가"
	var fill_c: Color = Color(0.68, 0.20, 0.20, 0.96) if active else Color(0.12, 0.15, 0.22, 0.92)
	var bord_c: Color = Color(1.0, 0.56, 0.42, 1.0) if active else Color(0.28, 0.34, 0.46, 0.72)
	btn.add_theme_stylebox_override("normal", AssetManager.make_panel_style(fill_c, bord_c, 6, 2 if active else 1, 4))
	btn.add_theme_stylebox_override("hover", AssetManager.make_panel_style(fill_c.lightened(0.12), bord_c, 6, 2, 4))
	btn.add_theme_stylebox_override("pressed", AssetManager.make_panel_style(fill_c, bord_c, 6, 2, 4))
	btn.add_theme_color_override("font_color", Color(1.0, 0.95, 0.90) if active else Color(0.62, 0.68, 0.78))


func _create_9cell_range_editor(title_txt: String, with_position_tabs: bool) -> Dictionary:
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", AssetManager.make_panel_style(Color(0.08, 0.11, 0.17, 0.95), Color(0.36, 0.58, 0.84, 0.80), 6, 1, 8))
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 6)
	panel.add_child(vb)

	var top_hb := HBoxContainer.new()
	top_hb.add_theme_constant_override("separation", 6)
	var hdr := Label.new()
	hdr.text = title_txt
	hdr.modulate = AssetManager.COL_TEXT_GOLD
	hdr.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	top_hb.add_child(hdr)
	vb.add_child(top_hb)

	var ctrl: Dictionary = {
		"panel": panel,
		"with_position_tabs": with_position_tabs,
		"active_key": "FRONT" if with_position_tabs else "SINGLE",
		"state": {"FRONT": [[0, 0], [0, 1], [0, 2]], "MID": [[0, 0], [0, 1], [0, 2]], "BACK": [[0, 0], [0, 1], [0, 2]]} if with_position_tabs else {"SINGLE": []},
		"pos_btns": {},
		"cell_btns": [], # 9 buttons indexed by row * 3 + rank
		"note_lbl": null,
		"grid": null,
		"preset_hb": null,
	}

	var pos_hb := HBoxContainer.new()
	pos_hb.add_theme_constant_override("separation", 6)
	if with_position_tabs:
		var pl := Label.new()
		pl.text = "내 배치 열 선택:"
		pl.modulate = Color(0.84, 0.90, 0.98)
		pos_hb.add_child(pl)
		for pdef in [["FRONT", "전열 배치 시"], ["MID", "중열 배치 시"], ["BACK", "후열 배치 시"]]:
			var pk: String = str(pdef[0])
			var pb := Button.new()
			pb.text = str(pdef[1])
			pb.toggle_mode = true
			pb.button_pressed = (pk == "FRONT")
			pb.pressed.connect(func() -> void:
				ctrl["active_key"] = pk
				_refresh_9cell_editor_ui(ctrl)
			)
			pos_hb.add_child(pb)
			(ctrl["pos_btns"] as Dictionary)[pk] = pb
	else:
		var note := Label.new()
		note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		note.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		note.add_theme_font_size_override("font_size", 11)
		note.modulate = Color(0.78, 0.88, 1.0)
		note.text = "상대 3×3 진영에서 타격할 절대 위치 9칸을 클릭해 지정하세요."
		pos_hb.add_child(note)
		ctrl["note_lbl"] = note

	var preset_hb := HBoxContainer.new()
	preset_hb.add_theme_constant_override("separation", 4)
	for pr in [
		["전열 3칸", [[0, 0], [0, 1], [0, 2]]],
		["전+중 6칸", [[0, 0], [0, 1], [0, 2], [1, 0], [1, 1], [1, 2]]],
		["전체 9칸", [[0, 0], [0, 1], [0, 2], [1, 0], [1, 1], [1, 2], [2, 0], [2, 1], [2, 2]]],
		["초기화", []],
	]:
		var pr_btn := Button.new()
		pr_btn.text = str(pr[0])
		AssetManager.style_cta_button(pr_btn, "slate", 4)
		var pr_cells: Array = pr[1] as Array
		pr_btn.pressed.connect(func() -> void:
			var ak: String = str(ctrl["active_key"])
			(ctrl["state"] as Dictionary)[ak] = pr_cells.duplicate(true)
			_refresh_9cell_editor_ui(ctrl)
		)
		preset_hb.add_child(pr_btn)
	pos_hb.add_child(preset_hb)
	ctrl["preset_hb"] = preset_hb
	vb.add_child(pos_hb)

	# 3x3 상대 진영 9칸 버튼 그리드 (열: 적 전열/중열/후열, 행: 상/중/하)
	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 8)
	grid.add_theme_constant_override("v_separation", 6)
	for col_hdr in ["상대 진영", "적 전열 (1열)", "적 중열 (2열)", "적 후열 (3열)"]:
		var cl := Label.new()
		cl.text = col_hdr
		cl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cl.add_theme_font_size_override("font_size", 12)
		cl.modulate = Color(0.84, 0.90, 0.98)
		cl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grid.add_child(cl)

	var cell_btns: Array[Button] = []
	var row_names: Array[String] = ["상단 행", "중단 행", "하단 행"]
	for row_i in range(3):
		var rl := Label.new()
		rl.text = row_names[row_i]
		rl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		rl.custom_minimum_size = Vector2(72, 0)
		grid.add_child(rl)
		for rank_i in range(3):
			var b := Button.new()
			b.custom_minimum_size = Vector2(94, 32)
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			b.toggle_mode = true
			var r_cap: int = rank_i
			var rw_cap: int = row_i
			b.pressed.connect(func() -> void:
				var ak: String = str(ctrl["active_key"])
				var cur_list: Array = ((ctrl["state"] as Dictionary).get(ak, []) as Array).duplicate(true)
				var found_idx: int = -1
				for ci in range(cur_list.size()):
					if int((cur_list[ci] as Array)[0]) == r_cap and int((cur_list[ci] as Array)[1]) == rw_cap:
						found_idx = ci
						break
				if found_idx >= 0:
					cur_list.remove_at(found_idx)
				else:
					cur_list.append([r_cap, rw_cap])
				(ctrl["state"] as Dictionary)[ak] = DataManager.normalize_custom_target_cells(cur_list)
				_refresh_9cell_editor_ui(ctrl)
			)
			grid.add_child(b)
			cell_btns.append(b)
	ctrl["cell_btns"] = cell_btns
	ctrl["grid"] = grid
	vb.add_child(grid)
	_refresh_9cell_editor_ui(ctrl)
	return ctrl


func _refresh_9cell_editor_ui(ctrl: Dictionary) -> void:
	if ctrl.is_empty():
		return
	var ak: String = str(ctrl.get("active_key", "FRONT"))
	var pos_btns: Dictionary = ctrl.get("pos_btns", {})
	for pk in pos_btns:
		var pb: Button = pos_btns[pk] as Button
		var is_sel: bool = (str(pk) == ak)
		pb.button_pressed = is_sel
		AssetManager.style_cta_button(pb, "gold" if is_sel else "slate", 4)
	var cur_cells: Array = (ctrl.get("state", {}) as Dictionary).get(ak, []) as Array
	var active_set: Dictionary = {}
	for c in cur_cells:
		if typeof(c) == TYPE_ARRAY and (c as Array).size() >= 2:
			active_set["%d,%d" % [int((c as Array)[0]), int((c as Array)[1])]] = true
	var btns: Array = ctrl.get("cell_btns", []) as Array
	for row_i in range(3):
		for rank_i in range(3):
			var idx: int = row_i * 3 + rank_i
			if idx >= btns.size():
				continue
			var b: Button = btns[idx] as Button
			var is_on: bool = active_set.has("%d,%d" % [rank_i, row_i])
			b.button_pressed = is_on
			_style_9cell_tile_button(b, is_on)


func _set_9cell_editor_enabled(ctrl: Dictionary, enabled: bool, disabled_msg: String = "") -> void:
	if ctrl.is_empty():
		return
	var btns: Array = ctrl.get("cell_btns", []) as Array
	for b in btns:
		(b as Button).disabled = not enabled
	var pr_hb: Node = ctrl.get("preset_hb")
	if pr_hb != null:
		for ch in pr_hb.get_children():
			if ch is Button:
				(ch as Button).disabled = not enabled
	var grid: Control = ctrl.get("grid") as Control
	if grid != null:
		grid.modulate = Color.WHITE if enabled else Color(0.55, 0.58, 0.65, 0.55)
	var note_lbl: Label = ctrl.get("note_lbl") as Label
	if note_lbl != null:
		if enabled:
			note_lbl.text = "상대 3×3 진영에서 타격할 절대 위치 9칸을 클릭해 지정하세요. (미지정 시 기본 범위 규칙 적용)"
			note_lbl.modulate = Color(0.72, 0.94, 0.80)
		else:
			note_lbl.text = disabled_msg if not disabled_msg.is_empty() else "※ 범위공격 스킬(커스텀 9칸 / 광역 계열) 선택 시에만 9칸 절대 사거리를 편집할 수 있습니다."
			note_lbl.modulate = Color(0.72, 0.76, 0.84)


func _set_9cell_ranges_state(ctrl: Dictionary, ranges_dict: Dictionary) -> void:
	if ctrl.is_empty():
		return
	var st: Dictionary = {}
	for rk in ["FRONT", "MID", "BACK"]:
		st[rk] = DataManager.normalize_custom_target_cells(ranges_dict.get(rk, []))
	ctrl["state"] = st
	_refresh_9cell_editor_ui(ctrl)


func _collect_9cell_ranges_state(ctrl: Dictionary) -> Dictionary:
	if ctrl.is_empty():
		return DataManager.get_default_attack_ranges("중장", "전위")
	var st: Dictionary = ctrl.get("state", {}) as Dictionary
	return {
		"FRONT": DataManager.normalize_custom_target_cells(st.get("FRONT", [])),
		"MID": DataManager.normalize_custom_target_cells(st.get("MID", [])),
		"BACK": DataManager.normalize_custom_target_cells(st.get("BACK", [])),
	}


func _set_9cell_single_cells(ctrl: Dictionary, cells: Array) -> void:
	if ctrl.is_empty():
		return
	(ctrl["state"] as Dictionary)["SINGLE"] = DataManager.normalize_custom_target_cells(cells)
	_refresh_9cell_editor_ui(ctrl)


func _collect_9cell_single_cells(ctrl: Dictionary) -> Array:
	if ctrl.is_empty():
		return []
	return DataManager.normalize_custom_target_cells((ctrl.get("state", {}) as Dictionary).get("SINGLE", []))


func _sync_skill_9cell_editor_availability() -> void:
	if _skill_range_ctrl.is_empty() or effect_scope_option == null or effect_scope_option.selected < 0:
		return
	var scope: String = str(effect_scope_option.get_item_metadata(effect_scope_option.selected))
	var is_aoe: bool = DataManager.is_aoe_target_scope(scope)
	_set_9cell_editor_enabled(_skill_range_ctrl, is_aoe)


func _apply_selected_class_defaults_to_hero_form() -> void:
	var job: String = str(hero_job_option.get_item_metadata(maxi(0, hero_job_option.selected))) if hero_job_option.item_count > 0 else ""
	var cls: Dictionary = DataManager.get_sub_class_info(job)
	if cls.is_empty():
		return
	var r: String = _get_selected_rarity()
	var mult: float = 1.45 if r == "SSR" else (1.25 if r == "SR" else 1.0)
	hero_hp_spin.value = roundi(float(cls.get("base_max_hp", 50)) * mult)
	hero_atk_spin.value = roundi(float(cls.get("base_ad", 15)) * mult)
	if hero_ap_spin != null:
		hero_ap_spin.value = roundi(float(cls.get("base_ap", 10)) * mult)
	hero_def_spin.value = roundi(float(cls.get("base_def", 9)) * mult)
	hero_heal_spin.value = roundi(float(cls.get("base_heal_power", 0)) * mult)
	hero_speed_spin.value = clampi(int(cls.get("base_speed", 10)) + (1 if r in ["SR", "SSR"] else 0), 4, 20)
	if hero_max_mana_spin != null:
		hero_max_mana_spin.value = int(cls.get("base_max_mana", 85))
	if hero_mana_regen_spin != null:
		hero_mana_regen_spin.value = int(cls.get("base_mana_regen", 14))
	if hero_basic_type_option != null:
		_select_option_by_meta(hero_basic_type_option, str(cls.get("basic_attack_type", "AD")))
	var cls_rng: Dictionary = DataManager.normalize_attack_ranges(cls.get("attack_ranges", null), str(cls.get("class_group", "")), str(cls.get("role_category", "")))
	_set_9cell_ranges_state(_hero_range_ctrl, cls_rng)
	_refresh_hero_stat_guide()
	_set_editor_status(hero_status_label, "[%s] 직군 기본 스탯(%s 보정) 및 9칸 사거리를 불러왔습니다." % [job, r])


func _create_id_and_portrait_card(id_label_txt: String, id_placeholder: String, asset_dir: String) -> Dictionary:
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", AssetManager.make_panel_style(Color(0.09, 0.12, 0.19, 0.96), AssetManager.COL_BORDER_GOLD, 8, 1, 10))
	var root_hb := HBoxContainer.new()
	root_hb.add_theme_constant_override("separation", 12)
	card.add_child(root_hb)

	# 좌측 72x72 큰 초상화 프리뷰 프레임
	var p_frame := PanelContainer.new()
	p_frame.custom_minimum_size = Vector2(76, 76)
	p_frame.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	p_frame.add_theme_stylebox_override("panel", AssetManager.make_panel_style(Color(0.06, 0.08, 0.13, 1.0), Color(0.45, 0.56, 0.74, 0.85), 6, 1, 4))
	var preview := TextureRect.new()
	preview.custom_minimum_size = Vector2(68, 68)
	preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	preview.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	p_frame.add_child(preview)
	root_hb.add_child(p_frame)

	# 우측 ID 입력 + 초상화 경로 선택 + 상태 뱃지
	var right_vb := VBoxContainer.new()
	right_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_vb.add_theme_constant_override("separation", 6)
	root_hb.add_child(right_vb)

	var id_hb := HBoxContainer.new()
	id_hb.add_theme_constant_override("separation", 8)
	var id_lbl := Label.new()
	id_lbl.custom_minimum_size = Vector2(145, 0)
	id_lbl.text = id_label_txt
	id_lbl.modulate = AssetManager.COL_TEXT_GOLD
	id_hb.add_child(id_lbl)

	var id_edit := LineEdit.new()
	id_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	id_edit.placeholder_text = id_placeholder
	id_hb.add_child(id_edit)

	var auto_btn := Button.new()
	auto_btn.text = "ID로 자동경로"
	auto_btn.tooltip_text = "현재 ID에 맞는 표준 초상화 경로(%s/<ID>.png)를 자동으로 채웁니다." % asset_dir
	AssetManager.style_cta_button(auto_btn, "gold", 6)
	id_hb.add_child(auto_btn)
	right_vb.add_child(id_hb)

	var path_hb := HBoxContainer.new()
	path_hb.add_theme_constant_override("separation", 8)
	var path_lbl := Label.new()
	path_lbl.custom_minimum_size = Vector2(145, 0)
	path_lbl.text = "초상화 이미지 경로:"
	path_hb.add_child(path_lbl)

	var path_edit := LineEdit.new()
	path_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	path_edit.placeholder_text = "비우면 %s/<ID>.png 자동 탐색" % asset_dir
	path_hb.add_child(path_edit)

	var browse_btn := Button.new()
	browse_btn.text = "이미지 찾기..."
	AssetManager.style_cta_button(browse_btn, "azure", 6)
	path_hb.add_child(browse_btn)

	var clr_btn := Button.new()
	clr_btn.text = "비우기"
	AssetManager.style_cta_button(clr_btn, "slate", 6)
	path_hb.add_child(clr_btn)
	right_vb.add_child(path_hb)

	var status_lbl := Label.new()
	status_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	status_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	status_lbl.add_theme_font_size_override("font_size", 11)
	right_vb.add_child(status_lbl)

	var refresh_cb := func() -> void:
		_update_portrait_preview_and_status(id_edit, path_edit, preview, status_lbl, asset_dir)

	id_edit.text_changed.connect(func(_t: String) -> void: refresh_cb.call())
	path_edit.text_changed.connect(func(_t: String) -> void: refresh_cb.call())
	auto_btn.pressed.connect(func() -> void:
		var cid: String = id_edit.text.strip_edges()
		if not cid.is_empty():
			path_edit.text = "%s/%s.png" % [asset_dir, cid]
			refresh_cb.call()
	)
	browse_btn.pressed.connect(func() -> void:
		_open_portrait_file_dialog(path_edit, preview, asset_dir, status_lbl, id_edit)
	)
	clr_btn.pressed.connect(func() -> void:
		path_edit.text = ""
		refresh_cb.call()
	)
	refresh_cb.call()
	return {
		"card": card,
		"id_edit": id_edit,
		"path_edit": path_edit,
		"preview": preview,
		"status_lbl": status_lbl,
	}


func _update_portrait_preview_and_status(id_edit: LineEdit, path_edit: LineEdit, preview: TextureRect, status_lbl: Label, asset_dir: String, fallback_tex: Texture2D = null) -> void:
	var explicit_p: String = path_edit.text.strip_edges() if path_edit != null else ""
	var cid: String = id_edit.text.strip_edges() if id_edit != null else ""
	var resolved_p: String = ""
	if not explicit_p.is_empty() and ResourceLoader.exists(explicit_p):
		resolved_p = explicit_p
	elif not cid.is_empty():
		for ext in AssetManager.SUPPORTED_EXTS:
			var cand: String = "%s/%s.%s" % [asset_dir, cid, ext]
			if ResourceLoader.exists(cand):
				resolved_p = cand
				break
	if preview != null:
		if not resolved_p.is_empty():
			var res: Resource = ResourceLoader.load(resolved_p)
			if res is Texture2D:
				preview.texture = res as Texture2D
				preview.modulate = Color.WHITE
		else:
			preview.texture = fallback_tex
			preview.modulate = Color(0.8, 0.85, 0.95) if fallback_tex != null else Color.WHITE
	if status_lbl != null:
		if not resolved_p.is_empty():
			status_lbl.text = "✅ 초상화 연결됨: %s" % resolved_p
			status_lbl.modulate = Color(0.56, 0.96, 0.72)
		elif not explicit_p.is_empty():
			status_lbl.text = "⚠ 지정 경로에 파일이 없습니다: %s (파일을 넣은 뒤 에디터 임포트 필요)" % explicit_p
			status_lbl.modulate = Color(1.0, 0.62, 0.45)
		elif not cid.is_empty():
			status_lbl.text = "ℹ 이미지 미등록 — %s/%s.png 에 파일을 넣거나 [이미지 찾기...]로 선택하세요." % [asset_dir, cid]
			status_lbl.modulate = Color(0.76, 0.84, 0.96)
		else:
			status_lbl.text = "ℹ 위 칸에 원하는 ID를 입력하면 초상화 파일명(%s/<ID>.png)이 자동 연결됩니다." % asset_dir
			status_lbl.modulate = Color(0.76, 0.84, 0.96)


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


func _open_portrait_file_dialog(target_edit: LineEdit, target_preview: TextureRect, initial_dir: String = "res://assets", target_status: Label = null, target_id_edit: LineEdit = null) -> void:
	_portrait_target_edit = target_edit
	_portrait_target_preview = target_preview
	_portrait_target_status = target_status
	_portrait_target_id_edit = target_id_edit
	_portrait_target_dir = initial_dir if not initial_dir.is_empty() else "res://assets"
	if _portrait_file_dialog == null:
		_portrait_file_dialog = FileDialog.new()
		_portrait_file_dialog.file_mode = FileDialog.FILE_MODE_OPEN_FILE
		_portrait_file_dialog.access = FileDialog.ACCESS_RESOURCES
		_portrait_file_dialog.title = "초상화 이미지 에셋 선택"
		_portrait_file_dialog.filters = PackedStringArray(["*.png,*.webp,*.jpg,*.jpeg,*.svg ; 이미지 에셋"])
		_portrait_file_dialog.file_selected.connect(func(path: String) -> void:
			if _portrait_target_edit != null:
				_portrait_target_edit.text = path
				if _portrait_target_status != null:
					_update_portrait_preview_and_status(_portrait_target_id_edit, _portrait_target_edit, _portrait_target_preview, _portrait_target_status, _portrait_target_dir)
				else:
					_update_portrait_preview_tex(_portrait_target_edit, _portrait_target_preview)
		)
		add_child(_portrait_file_dialog)
	if DirAccess.dir_exists_absolute(ProjectSettings.globalize_path(_portrait_target_dir)):
		_portrait_file_dialog.current_dir = _portrait_target_dir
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
		skill_element_option = OptionButton.new()
		_populate_element_dropdown(skill_element_option, "NONE", true)
		var l_dt := Label.new()
		l_dt.text = "피해/계수 타입:"
		cd_row.add_child(l_dt)
		cd_row.add_child(skill_damage_type_option)
		var l_el := Label.new()
		l_el.text = "속성:"
		cd_row.add_child(l_el)
		cd_row.add_child(skill_element_option)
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

		# 스킬 범위공격용 9칸 절대 사거리 편집기 (범위공격 스코프 선택 시에만 활성화)
		_skill_range_ctrl = _create_9cell_range_editor("■ 범위공격 스킬 9칸 절대 사거리 (범위공격 선택 시 활성)", false)
		s_form_vb.add_child(_skill_range_ctrl["panel"] as Control)
		var eff_row_parent: Node = effect_scope_option.get_parent()
		if eff_row_parent != null and eff_row_parent.get_parent() == s_form_vb:
			s_form_vb.move_child(_skill_range_ctrl["panel"] as Control, eff_row_parent.get_index() + 1)
		effect_scope_option.item_selected.connect(func(_idx: int) -> void: _sync_skill_9cell_editor_availability())
		_sync_skill_9cell_editor_availability()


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
			extra_eq.columns = 8
			extra_eq.add_theme_constant_override("h_separation", 8)
			equip_ap_spin = _make_spin(-500, 999, 1, 0)
			equip_max_mana_spin = _make_spin(-500, 999, 5, 0)
			equip_mana_regen_spin = _make_spin(-100, 200, 1, 0)
			equip_element_option = OptionButton.new()
			equip_element_option.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			_populate_element_dropdown(equip_element_option, "NONE", true)
			_add_labeled_control(extra_eq, "AP(마법)+:", equip_ap_spin)
			_add_labeled_control(extra_eq, "최대MP+:", equip_max_mana_spin)
			_add_labeled_control(extra_eq, "MP재생+:", equip_mana_regen_spin)
			_add_labeled_control(extra_eq, "장비 속성:", equip_element_option)
			eq_form_vb.add_child(extra_eq)
			eq_form_vb.move_child(extra_eq, sr2.get_index() + 1)


func _find_enclosing_vbox(node: Node) -> VBoxContainer:
	var cur: Node = node.get_parent() if node != null else null
	while cur != null:
		if cur is VBoxContainer:
			return cur as VBoxContainer
		cur = cur.get_parent()
	return null


func _enhance_class_tab() -> void:
	var outer_right_vb: VBoxContainer = _find_enclosing_vbox(class_battle_fatigue_spin)
	if outer_right_vb == null:
		return
	# 5. 직군 편집기 우측 폼을 ScrollContainer로 감싸 상단 탭 바 잘림을 원천 차단 (GEMINI.md 3원칙)
	var cls_scroll := ScrollContainer.new()
	cls_scroll.name = "ClassFormScroll"
	cls_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cls_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cls_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	cls_scroll.follow_focus = false

	var right_vb := VBoxContainer.new()
	right_vb.name = "ClassFormVBox"
	right_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_vb.add_theme_constant_override("separation", 10)
	cls_scroll.add_child(right_vb)

	var keep_footer: Array[Node] = [class_status_label, class_save_button]
	var move_children: Array[Node] = []
	for ch in outer_right_vb.get_children():
		if not keep_footer.has(ch):
			move_children.append(ch)
	for ch in move_children:
		outer_right_vb.remove_child(ch)
		right_vb.add_child(ch)

	outer_right_vb.add_child(cls_scroll)
	outer_right_vb.move_child(cls_scroll, 0)
	class_desc_edit.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	class_desc_edit.custom_minimum_size = Vector2(0, 84)

	# 하단 버튼 행 구성 ([+ 새 직군 작성] + [저장])
	var footer_hb := HBoxContainer.new()
	footer_hb.name = "ClassFooterButtonsHBox"
	footer_hb.add_theme_constant_override("separation", 10)
	outer_right_vb.remove_child(class_save_button)
	class_save_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	footer_hb.add_child(class_save_button)
	outer_right_vb.add_child(footer_hb)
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
	class_base_rarity_option = OptionButton.new()
	class_base_rarity_option.add_item("N (기초 직종)")
	class_base_rarity_option.set_item_metadata(0, "N")
	class_base_rarity_option.add_item("R (상위 전문 직종)")
	class_base_rarity_option.set_item_metadata(1, "R")
	class_promote_to_edit = LineEdit.new()
	class_promote_to_edit.placeholder_text = "N→R 전직 후보 (쉼표 구분, 비우면 같은 직군 R 전체)"
	class_promote_to_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_add_labeled_control(g, "기본 등급:", class_base_rarity_option)
	_add_labeled_control(g, "N→R 전직 대상:", class_promote_to_edit)
	class_base_mana_spin = _make_spin(0, 500, 5, 85)
	class_mana_regen_spin = _make_spin(0, 100, 1, 14)
	class_fixed_element_option = OptionButton.new()
	class_fixed_element_option.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_populate_element_dropdown(class_fixed_element_option, "NONE", true)
	class_atk_type_option = OptionButton.new()
	class_atk_type_option.add_item("물리 (AD)")
	class_atk_type_option.set_item_metadata(0, "AD")
	class_atk_type_option.add_item("마법 (AP)")
	class_atk_type_option.set_item_metadata(1, "AP")
	_add_labeled_control(g, "기본 최대MP:", class_base_mana_spin)
	_add_labeled_control(g, "기본 MP재생:", class_mana_regen_spin)
	_add_labeled_control(g, "고정 속성:", class_fixed_element_option)
	_add_labeled_control(g, "기본 공격유형:", class_atk_type_option)
	right_vb.add_child(g)
	right_vb.move_child(g, class_desc_edit.get_index())

	# 랜덤 생성 용병 1Lv 전투 기본 스탯 + 기본 스킬 편집 그리드
	var stat_hdr := Label.new()
	stat_hdr.text = "랜덤 생성 용병 1Lv 기본 스탯 (개체 난수: 주요 스탯 -8%~+12%, SPD ±1):"
	stat_hdr.modulate = AssetManager.COL_TEXT_GOLD
	stat_hdr.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	stat_hdr.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_vb.add_child(stat_hdr)
	right_vb.move_child(stat_hdr, class_desc_edit.get_index())

	var cls_stat_g := GridContainer.new()
	cls_stat_g.columns = 6
	cls_stat_g.add_theme_constant_override("h_separation", 8)
	cls_stat_g.add_theme_constant_override("v_separation", 6)
	class_base_hp_spin = _make_spin(10, 500, 1, 50)
	class_base_ad_spin = _make_spin(1, 200, 1, 15)
	class_base_ap_spin = _make_spin(1, 200, 1, 10)
	class_base_def_spin = _make_spin(1, 200, 1, 9)
	class_base_heal_spin = _make_spin(0, 200, 1, 0)
	class_base_spd_spin = _make_spin(4, 20, 1, 10)
	_add_labeled_control(cls_stat_g, "기본 HP:", class_base_hp_spin)
	_add_labeled_control(cls_stat_g, "기본 AD:", class_base_ad_spin)
	_add_labeled_control(cls_stat_g, "기본 AP:", class_base_ap_spin)
	_add_labeled_control(cls_stat_g, "기본 DEF:", class_base_def_spin)
	_add_labeled_control(cls_stat_g, "기본 치유:", class_base_heal_spin)
	_add_labeled_control(cls_stat_g, "기본 SPD:", class_base_spd_spin)
	right_vb.add_child(cls_stat_g)
	right_vb.move_child(cls_stat_g, class_desc_edit.get_index())

	var cls_sk_g := GridContainer.new()
	cls_sk_g.columns = 4
	cls_sk_g.add_theme_constant_override("h_separation", 8)
	class_default_skill_option = OptionButton.new()
	class_default_skill_option.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_populate_skill_dropdown(class_default_skill_option, "")
	class_default_passive_option = OptionButton.new()
	class_default_passive_option.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_populate_skill_dropdown(class_default_passive_option, "")
	_add_labeled_control(cls_sk_g, "기본 액티브1:", class_default_skill_option)
	_add_labeled_control(cls_sk_g, "기본 패시브(R):", class_default_passive_option)
	right_vb.add_child(cls_sk_g)
	right_vb.move_child(cls_sk_g, class_desc_edit.get_index())

	class_stat_guide_label = Label.new()
	class_stat_guide_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	class_stat_guide_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	class_stat_guide_label.add_theme_font_size_override("font_size", 11)
	class_stat_guide_label.modulate = Color(0.78, 0.90, 1.0)
	right_vb.add_child(class_stat_guide_label)
	right_vb.move_child(class_stat_guide_label, class_desc_edit.get_index())

	class_base_rarity_option.item_selected.connect(func(_i: int) -> void: _refresh_class_stat_guide())
	for sp_c in [class_base_hp_spin, class_base_ad_spin, class_base_ap_spin, class_base_def_spin, class_base_heal_spin, class_base_spd_spin]:
		(sp_c as SpinBox).value_changed.connect(func(_v: float) -> void: _refresh_class_stat_guide())
	_refresh_class_stat_guide()

	# 영웅 편집기 상단에 네임드 전용 안내 및 등급 스탯 범위 가이드 삽입
	var hero_right_vb: Node = hero_file_label.get_parent()
	if hero_right_vb is VBoxContainer and not hero_right_vb.has_node("NamedHeroOnlyNoticeLabel"):
		var hn_lbl := Label.new()
		hn_lbl.name = "NamedHeroOnlyNoticeLabel"
		hn_lbl.text = "※ 이 탭은 네임드 고유 영웅(SR/SSR) 전용입니다. 일반 랜덤 용병 36개 직군(N/R)의 스탯·스킬은 [5. 직군 편집기]에서 조정하세요."
		hn_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		hn_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		hn_lbl.add_theme_font_size_override("font_size", 11)
		hn_lbl.modulate = Color(1.0, 0.86, 0.50)
		hero_right_vb.add_child(hn_lbl)
		hero_right_vb.move_child(hn_lbl, hero_file_label.get_index() + 1)

		hero_stat_guide_label = Label.new()
		hero_stat_guide_label.name = "HeroStatGuideLabel"
		hero_stat_guide_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		hero_stat_guide_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		hero_stat_guide_label.add_theme_font_size_override("font_size", 11)
		hero_stat_guide_label.modulate = Color(0.78, 0.90, 1.0)
		hero_right_vb.add_child(hero_stat_guide_label)
		hero_right_vb.move_child(hero_stat_guide_label, hn_lbl.get_index() + 1)
		for sp_h in [hero_hp_spin, hero_atk_spin, hero_def_spin, hero_heal_spin, hero_speed_spin]:
			if sp_h != null:
				(sp_h as SpinBox).value_changed.connect(func(_v: float) -> void: _refresh_hero_stat_guide())
		if hero_ap_spin != null:
			hero_ap_spin.value_changed.connect(func(_v: float) -> void: _refresh_hero_stat_guide())
		_refresh_hero_stat_guide()

	_class_range_ctrl = _create_9cell_range_editor("■ 직군 기본 공격 사거리 (상대 3×3 진영 9칸 클릭 토글)", true)
	right_vb.add_child(_class_range_ctrl["panel"] as Control)
	right_vb.move_child(_class_range_ctrl["panel"] as Control, class_desc_edit.get_index())

	var cls_apt_card: PanelContainer = _create_aptitudes_card(_class_apt_spins, "■ 직군 기본 5대 적성치 (스킬 전수 자격 조건 · 전투 스탯 미반영)")
	right_vb.add_child(cls_apt_card)
	right_vb.move_child(cls_apt_card, class_desc_edit.get_index())

	# 직군 편집기 최상단: 커스텀 직군 ID 입력 + 72x72 초상화 카드 + [+ 새 직군] 버튼
	var cls_id_port: Dictionary = _create_id_and_portrait_card(
		"직군 ID (초상화 파일명):",
		"예: 방패수호자, 성기사 (원하는 ID 직접 입력/변경)",
		"res://assets/classes"
	)
	class_id_edit = cls_id_port["id_edit"] as LineEdit
	class_portrait_path_edit = cls_id_port["path_edit"] as LineEdit
	class_portrait_preview = cls_id_port["preview"] as TextureRect
	class_portrait_status_label = cls_id_port["status_lbl"] as Label
	right_vb.add_child(cls_id_port["card"] as Control)
	right_vb.move_child(cls_id_port["card"] as Control, 0)

	var cls_new_btn := Button.new()
	cls_new_btn.text = "+ 새 직군 작성"
	AssetManager.style_cta_button(cls_new_btn, "emerald", 6)
	cls_new_btn.pressed.connect(func() -> void:
		_clear_class_form()
		class_save_button.disabled = false
		if class_id_edit != null:
			class_id_edit.grab_focus()
		_set_editor_status(class_status_label, "새 직군 작성 모드입니다. ID·스탯 입력 후 [직군 저장]을 누르세요.")
	)
	var cls_save_parent: Node = class_save_button.get_parent()
	if cls_save_parent is BoxContainer:
		cls_save_parent.add_child(cls_new_btn)
		cls_save_parent.move_child(cls_new_btn, class_save_button.get_index())

	var prom_panel := PanelContainer.new()
	prom_panel.add_theme_stylebox_override("panel", AssetManager.make_panel_style(Color(0.09, 0.11, 0.17, 0.94), AssetManager.COL_BORDER_GOLD, 6, 1, 8))
	var prom_hb := HBoxContainer.new()
	prom_hb.add_theme_constant_override("separation", 10)
	prom_panel.add_child(prom_hb)
	var prom_lbl := Label.new()
	prom_lbl.text = "전 직군 승급 최소 레벨 (승급 상한: SR):"
	prom_lbl.modulate = AssetManager.COL_TEXT_GOLD
	prom_hb.add_child(prom_lbl)
	var prom_g := GridContainer.new()
	prom_g.columns = 4
	prom_g.add_theme_constant_override("h_separation", 8)
	_prom_n_spin = _make_spin(1, 50, 1, DataManager.get_promotion_min_level("N"))
	_prom_r_spin = _make_spin(1, 50, 1, DataManager.get_promotion_min_level("R"))
	_add_labeled_control(prom_g, "N→R Lv", _prom_n_spin)
	_add_labeled_control(prom_g, "R→SR Lv", _prom_r_spin)
	prom_hb.add_child(prom_g)
	var prom_save_btn := Button.new()
	prom_save_btn.text = "승급 최소 레벨 저장"
	AssetManager.style_cta_button(prom_save_btn, "gold", 6)
	prom_save_btn.pressed.connect(func() -> void:
		var ok: bool = DataManager.save_promotion_min_levels({
			"N": int(_prom_n_spin.value),
			"R": int(_prom_r_spin.value),
		})
		_set_editor_status(class_status_label, "승급 최소 레벨 저장 완료 (N→R:%d / R→SR:%d · 상한 SR)" % [int(_prom_n_spin.value), int(_prom_r_spin.value)] if ok else "승급 최소 레벨 저장 실패", ok)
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
		dun_ev_reward_fine_food_spin = _make_spin(0, 20, 1, 0)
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
		_add_labeled_control(extra_g, "고급식량+", dun_ev_reward_fine_food_spin)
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

		var d_form_vb := r2.get_parent()
		if d_form_vb != null:
			var meta_grid := GridContainer.new()
			meta_grid.columns = 6
			meta_grid.add_theme_constant_override("h_separation", 8)
			dungeon_min_stage_spin = _make_spin(1, 99, 1, 1)
			dungeon_max_stage_spin = _make_spin(1, 99, 1, 99)
			dungeon_feature_tag_edit = LineEdit.new()
			dungeon_feature_tag_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			dungeon_feature_tag_edit.placeholder_text = "예: 정예 전선 · 보상 +10% · 중급 장비"
			_add_labeled_control(meta_grid, "최소 해금 단계", dungeon_min_stage_spin)
			_add_labeled_control(meta_grid, "최대 단계", dungeon_max_stage_spin)
			_add_labeled_control(meta_grid, "특징 태그", dungeon_feature_tag_edit)
			d_form_vb.add_child(meta_grid)
			d_form_vb.move_child(meta_grid, r2.get_index() + 1)

			var sea_row := HBoxContainer.new()
			sea_row.add_theme_constant_override("separation", 10)
			var sea_lbl := Label.new()
			sea_lbl.text = "선호 계절:"
			sea_row.add_child(sea_lbl)
			_dungeon_season_checks.clear()
			for sp in [["SPRING", "봄"], ["SUMMER", "여름"], ["AUTUMN", "가을"], ["WINTER", "겨울"]]:
				var cb := CheckBox.new()
				cb.text = str(sp[1])
				cb.button_pressed = true
				sea_row.add_child(cb)
				_dungeon_season_checks[str(sp[0])] = cb
			d_form_vb.add_child(sea_row)
			d_form_vb.move_child(sea_row, meta_grid.get_index() + 1)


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

	var en_list_parent := enemy_list.get_parent()
	if en_list_parent != null and en_list_parent is VBoxContainer and enemy_tier_filter_option == null:
		var flt_row := HBoxContainer.new()
		flt_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		flt_row.add_theme_constant_override("separation", 6)
		var flt_lbl := Label.new()
		flt_lbl.text = "티어 필터:"
		flt_row.add_child(flt_lbl)
		enemy_tier_filter_option = OptionButton.new()
		enemy_tier_filter_option.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		enemy_tier_filter_option.add_item("전체 티어 (ALL)")
		enemy_tier_filter_option.set_item_metadata(0, "ALL")
		for t_key in DataManager.ENEMY_TIERS:
			enemy_tier_filter_option.add_item(DataManager.get_enemy_tier_label(t_key))
			enemy_tier_filter_option.set_item_metadata(enemy_tier_filter_option.item_count - 1, t_key)
		enemy_tier_filter_option.item_selected.connect(func(_idx: int) -> void:
			_refresh_lists()
		)
		flt_row.add_child(enemy_tier_filter_option)
		en_list_parent.add_child(flt_row)
		en_list_parent.move_child(flt_row, enemy_list.get_index())

	var stat_row := enemy_spd_spin.get_parent()
	var en_form_vb := stat_row.get_parent() if stat_row != null else null
	if en_form_vb != null:
		var prog_grid := GridContainer.new()
		prog_grid.columns = 6
		prog_grid.add_theme_constant_override("h_separation", 8)
		enemy_tier_option = OptionButton.new()
		enemy_tier_option.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		for t_key in DataManager.ENEMY_TIERS:
			enemy_tier_option.add_item(DataManager.get_enemy_tier_label(t_key))
			enemy_tier_option.set_item_metadata(enemy_tier_option.item_count - 1, t_key)
		enemy_tier_option.item_selected.connect(func(_idx: int) -> void:
			_refresh_enemy_boss_config_visibility()
		)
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
		_add_labeled_control(prog_grid, "적 티어(4등급)", enemy_tier_option)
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

		# BOSS 티어 전용 boss_config 편집 패널 (enemy_tier == "BOSS"일 때만 노출)
		_enemy_boss_config_panel = PanelContainer.new()
		_enemy_boss_config_panel.name = "EnemyBossConfigPanel"
		_enemy_boss_config_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_enemy_boss_config_panel.add_theme_stylebox_override(
			"panel",
			AssetManager.make_panel_style(Color(0.14, 0.08, 0.10, 0.94), Color(0.95, 0.36, 0.32, 0.9), 8, 2, 10)
		)
		var bc_vb := VBoxContainer.new()
		bc_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		bc_vb.add_theme_constant_override("separation", 8)
		_enemy_boss_config_panel.add_child(bc_vb)

		var bc_hdr := Label.new()
		bc_hdr.text = "🔥 BOSS 전용 설정 (boss_config — enemy_tier == BOSS)"
		bc_hdr.modulate = Color(1.0, 0.65, 0.50)
		bc_vb.add_child(bc_hdr)

		var bc_grid := GridContainer.new()
		bc_grid.columns = 6
		bc_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		bc_grid.add_theme_constant_override("h_separation", 8)
		bc_grid.add_theme_constant_override("v_separation", 6)
		_enemy_boss_title_edit = LineEdit.new()
		_enemy_boss_title_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_enemy_boss_title_edit.placeholder_text = "보스 이명 (예: 심연의 재앙)"
		_enemy_boss_enrage_hp_spin = _make_spin(0.10, 0.90, 0.05, 0.50)
		_enemy_boss_enrage_atk_spin = _make_spin(1.00, 3.00, 0.05, 1.35)
		_enemy_boss_enrage_spd_spin = _make_spin(1.00, 2.50, 0.05, 1.25)
		_enemy_boss_cc_resist_spin = _make_spin(0.00, 1.00, 0.05, 0.50)
		_enemy_boss_pat_cd_spin = _make_spin(3.0, 30.0, 0.5, 8.5)
		_add_labeled_control(bc_grid, "보스 이명(title)", _enemy_boss_title_edit)
		_add_labeled_control(bc_grid, "광폭 HP비율", _enemy_boss_enrage_hp_spin)
		_add_labeled_control(bc_grid, "광폭 공격배율", _enemy_boss_enrage_atk_spin)
		_add_labeled_control(bc_grid, "광폭 속도배율", _enemy_boss_enrage_spd_spin)
		_add_labeled_control(bc_grid, "하드CC저항", _enemy_boss_cc_resist_spin)
		_add_labeled_control(bc_grid, "패턴쿨(초)", _enemy_boss_pat_cd_spin)
		bc_vb.add_child(bc_grid)

		var pat_lbl := Label.new()
		pat_lbl.text = "방어전 보스 패턴 (defense_patterns):"
		pat_lbl.modulate = Color(0.95, 0.85, 0.65)
		bc_vb.add_child(pat_lbl)

		var pat_grid := GridContainer.new()
		pat_grid.columns = 2
		pat_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		pat_grid.add_theme_constant_override("h_separation", 12)
		pat_grid.add_theme_constant_override("v_separation", 4)
		_enemy_boss_pattern_checks.clear()
		for pkey in DataManager.BOSS_DEFENSE_PATTERNS:
			var cb := CheckBox.new()
			cb.text = str(DataManager.BOSS_DEFENSE_PATTERN_LABELS.get(pkey, pkey))
			cb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			pat_grid.add_child(cb)
			_enemy_boss_pattern_checks[pkey] = cb
		bc_vb.add_child(pat_grid)

		_enemy_boss_config_panel.visible = false
		en_form_vb.add_child(_enemy_boss_config_panel)
		en_form_vb.move_child(_enemy_boss_config_panel, enemy_scale_preview_label.get_index() + 1)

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
	for pair in [[0.65, "1일차×0.65"], [1.0, "×1.0"], [1.5, "×1.5"], [2.0, "×2.0"], [2.5, "×2.5"]]:
		var d: float = float(pair[0])
		parts.append("%s: HP %d / AD %d·AP %d / DEF %d" % [str(pair[1]), maxi(10, roundi(hp0 * d)), maxi(3, roundi(ad0 * d)), maxi(3, roundi(ap0 * d)), roundi(def0 * d)])
	enemy_scale_preview_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	enemy_scale_preview_label.text = "난이도 비례 미리보기 (초반 역상수 1~20일 적용, 적 SPD 5~13 ATB는 미적용) — " + "  |  ".join(parts)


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
	var is_safe_beacon: bool = (itype == "PLACE_SAFE_ZONE")
	var u_def: bool = (itype in ["REPAIR_WALL", "OVERDRIVE_TOWERS"]) or (u_c and not (itype in ["REVIVE_ALLY", "RECOVER_FATIGUE", "PLACE_SAFE_ZONE"]))
	var dun_note: String = "가능 (영구 안전지대 설치)" if (u_d and is_safe_beacon) else ("가능" if u_d else "불가")
	_item_defense_preview_label.text = "적용 범위 미리보기 — 오펜스 전투: %s  |  던전 가방: %s  |  성벽 디펜스: %s" % [
		"가능" if (u_c and not (itype in ["REPAIR_WALL", "OVERDRIVE_TOWERS", "PLACE_SAFE_ZONE"])) else "불가",
		dun_note,
		"가능" if u_def else "불가",
	]
	_item_defense_preview_label.modulate = Color(0.46, 0.88, 1.0) if is_safe_beacon else (Color(0.58, 0.94, 0.68) if u_def else Color(0.88, 0.82, 0.60))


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
	scroll.follow_focus = false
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
		sc.follow_focus = false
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
	story_tab.add_theme_constant_override("separation", 12)

	# --- 좌측: 스토리 목록 + 시나리오 타임라인 요약 패널 ---
	var left_vb := VBoxContainer.new()
	left_vb.custom_minimum_size = Vector2(330, 0)
	left_vb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left_vb.add_theme_constant_override("separation", 6)
	story_tab.add_child(left_vb)

	var l_title := Label.new()
	l_title.text = "스토리 스크립트 (data/stories/*.json)"
	left_vb.add_child(l_title)

	_story_list = ItemList.new()
	_story_list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_story_list.size_flags_stretch_ratio = 0.85
	_story_list.item_selected.connect(_on_story_preview_selected)
	left_vb.add_child(_story_list)

	# 시나리오 타임라인 요약 패널
	var tl_panel := PanelContainer.new()
	tl_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tl_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	tl_panel.size_flags_stretch_ratio = 1.15
	tl_panel.add_theme_stylebox_override(
		"panel",
		AssetManager.make_panel_style(Color(0.08, 0.10, 0.16, 0.94), Color(0.32, 0.44, 0.62, 0.85), 8, 1, 8)
	)
	var tl_root := VBoxContainer.new()
	tl_root.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tl_root.size_flags_vertical = Control.SIZE_EXPAND_FILL
	tl_root.add_theme_constant_override("separation", 6)
	tl_panel.add_child(tl_root)

	var tl_title := Label.new()
	tl_title.text = "📜 시나리오 타임라인 요약 (발동 시점순 · 합류 영웅 배지)"
	tl_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tl_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tl_title.add_theme_font_size_override("font_size", 12)
	tl_title.add_theme_color_override("font_color", Color(0.95, 0.86, 0.56))
	tl_root.add_child(tl_title)

	var tl_scroll := ScrollContainer.new()
	tl_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tl_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	tl_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	tl_scroll.follow_focus = false
	tl_root.add_child(tl_scroll)

	_story_timeline_vbox = VBoxContainer.new()
	_story_timeline_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_story_timeline_vbox.add_theme_constant_override("separation", 6)
	tl_scroll.add_child(_story_timeline_vbox)
	left_vb.add_child(tl_panel)

	# --- 우측: 트리거 조건 폼 + 스텝 원클릭 빌더 + JSON 편집기 ---
	var right_v := VBoxContainer.new()
	right_v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_v.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right_v.add_theme_constant_override("separation", 7)
	story_tab.add_child(right_v)

	# 트리거 조건 및 메타 정보 패널
	var meta_panel := PanelContainer.new()
	meta_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	meta_panel.add_theme_stylebox_override(
		"panel",
		AssetManager.make_panel_style(Color(0.09, 0.11, 0.17, 0.92), Color(0.28, 0.36, 0.50, 0.8), 8, 1, 8)
	)
	var meta_vb := VBoxContainer.new()
	meta_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	meta_vb.add_theme_constant_override("separation", 6)
	meta_panel.add_child(meta_vb)

	var meta_g1 := GridContainer.new()
	meta_g1.columns = 4
	meta_g1.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	meta_g1.add_theme_constant_override("h_separation", 8)
	meta_g1.add_theme_constant_override("v_separation", 4)
	_story_id_edit = LineEdit.new()
	_story_id_edit.placeholder_text = "예: story_custom_intro"
	_story_id_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_story_title_edit = LineEdit.new()
	_story_title_edit.placeholder_text = "스토리 제목"
	_story_title_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_story_trigger_type_option = OptionButton.new()
	_story_trigger_type_option.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for t_key in DataManager.STORY_TRIGGER_TYPES:
		var idx: int = _story_trigger_type_option.item_count
		_story_trigger_type_option.add_item(str(DataManager.STORY_TRIGGER_TYPE_LABELS.get(t_key, t_key)))
		_story_trigger_type_option.set_item_metadata(idx, t_key)
	_story_trigger_phase_option = OptionButton.new()
	_story_trigger_phase_option.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for ph in ["", "MANAGEMENT", "TOWN", "DUNGEON", "DEFENSE", "SETTLEMENT"]:
		var pidx: int = _story_trigger_phase_option.item_count
		_story_trigger_phase_option.add_item("(무관)" if ph.is_empty() else ph)
		_story_trigger_phase_option.set_item_metadata(pidx, ph)
	_add_labeled_control(meta_g1, "스토리 ID", _story_id_edit)
	_add_labeled_control(meta_g1, "제목", _story_title_edit)
	_add_labeled_control(meta_g1, "트리거", _story_trigger_type_option)
	_add_labeled_control(meta_g1, "페이즈", _story_trigger_phase_option)
	meta_vb.add_child(meta_g1)

	var meta_g2 := GridContainer.new()
	meta_g2.columns = 6
	meta_g2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	meta_g2.add_theme_constant_override("h_separation", 8)
	meta_g2.add_theme_constant_override("v_separation", 4)
	_story_trigger_season_option = OptionButton.new()
	_story_trigger_season_option.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for sn in ["", "SPRING", "SUMMER", "AUTUMN", "WINTER"]:
		_story_trigger_season_option.add_item("(무관)" if sn.is_empty() else sn)
		_story_trigger_season_option.set_item_metadata(_story_trigger_season_option.item_count - 1, sn)
	_story_trigger_year_spin = _make_spin(0, 10, 1, 0)
	_story_trigger_day_spin = _make_spin(0, 30, 1, 0)
	_add_labeled_control(meta_g2, "계절", _story_trigger_season_option)
	_add_labeled_control(meta_g2, "연차(0=무관)", _story_trigger_year_spin)
	_add_labeled_control(meta_g2, "일자(0=무관)", _story_trigger_day_spin)
	meta_vb.add_child(meta_g2)

	# 확장 트리거 조건 (DEFENSE_WON / BOSS_DEFEATED / HERO_RECRUITED)
	var meta_g3 := GridContainer.new()
	meta_g3.columns = 4
	meta_g3.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	meta_g3.add_theme_constant_override("h_separation", 8)
	meta_g3.add_theme_constant_override("v_separation", 4)
	_story_trigger_wave_spin = _make_spin(0, 100, 1, 0)
	_story_trigger_wave_spin.tooltip_text = "DEFENSE_WON 트리거: 지정 웨이브 승리 시 발동 (0이면 연/계절/일자 조건만 적용)"
	_story_trigger_boss_count_spin = _make_spin(0, 50, 1, 0)
	_story_trigger_boss_count_spin.tooltip_text = "BOSS_DEFEATED 트리거: 누적 N번째 보스 격파 직후 발동 (0=무관)"
	_story_trigger_dungeon_option = OptionButton.new()
	_story_trigger_dungeon_option.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_story_trigger_dungeon_option.tooltip_text = "BOSS_DEFEATED 트리거: 특정 던전 보스 격파 시 발동"
	_story_trigger_hero_option = OptionButton.new()
	_story_trigger_hero_option.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_story_trigger_hero_option.tooltip_text = "HERO_RECRUITED 트리거: 지정 영웅이 합류할 때 발동"
	_add_labeled_control(meta_g3, "방어 웨이브(0=무관)", _story_trigger_wave_spin)
	_add_labeled_control(meta_g3, "N번째 보스(0=무관)", _story_trigger_boss_count_spin)
	_add_labeled_control(meta_g3, "대상 던전(보스)", _story_trigger_dungeon_option)
	_add_labeled_control(meta_g3, "합류 트리거 영웅", _story_trigger_hero_option)
	meta_vb.add_child(meta_g3)

	# 선행 플래그 / 우선순위 / 1회 재생
	var flag_hb := HBoxContainer.new()
	flag_hb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	flag_hb.add_theme_constant_override("separation", 8)
	var flag_lbl := Label.new()
	flag_lbl.text = "선행 플래그 (require_flag):"
	flag_hb.add_child(flag_lbl)
	_story_require_flag_edit = LineEdit.new()
	_story_require_flag_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_story_require_flag_edit.placeholder_text = "예: prologue_focus_defense (비우면 조건 없음)"
	flag_hb.add_child(_story_require_flag_edit)
	var prio_lbl := Label.new()
	prio_lbl.text = "우선순위:"
	flag_hb.add_child(prio_lbl)
	_story_priority_spin = _make_spin(-100, 200, 1, 0)
	flag_hb.add_child(_story_priority_spin)
	_story_play_once_check = CheckButton.new()
	_story_play_once_check.text = "1회 재생"
	_story_play_once_check.button_pressed = true
	flag_hb.add_child(_story_play_once_check)
	meta_vb.add_child(flag_hb)

	right_v.add_child(meta_panel)

	# 원클릭 스텝 삽입 툴바
	var builder_panel := PanelContainer.new()
	builder_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	builder_panel.add_theme_stylebox_override(
		"panel",
		AssetManager.make_panel_style(Color(0.10, 0.12, 0.19, 0.94), Color(0.42, 0.56, 0.78, 0.8), 8, 1, 7)
	)
	var builder_vb := VBoxContainer.new()
	builder_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	builder_vb.add_theme_constant_override("separation", 5)
	builder_panel.add_child(builder_vb)

	var hero_pick_hb := HBoxContainer.new()
	hero_pick_hb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hero_pick_hb.add_theme_constant_override("separation", 8)
	var step_lbl := Label.new()
	step_lbl.text = "스텝 원클릭 삽입 · 대상 영웅:"
	step_lbl.add_theme_font_size_override("font_size", 12)
	hero_pick_hb.add_child(step_lbl)
	_story_step_hero_option = OptionButton.new()
	_story_step_hero_option.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hero_pick_hb.add_child(_story_step_hero_option)
	builder_vb.add_child(hero_pick_hb)

	var insert_flow := HFlowContainer.new()
	insert_flow.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	insert_flow.add_theme_constant_override("h_separation", 6)
	insert_flow.add_theme_constant_override("v_separation", 4)

	var b_dlg := Button.new()
	b_dlg.text = "[+ 대사]"
	AssetManager.style_cta_button(b_dlg, "azure", 5)
	b_dlg.pressed.connect(_on_story_insert_step.bind("DIALOGUE"))
	insert_flow.add_child(b_dlg)

	var b_nar := Button.new()
	b_nar.text = "[+ 나레이션]"
	AssetManager.style_cta_button(b_nar, "slate", 5)
	b_nar.pressed.connect(_on_story_insert_step.bind("NARRATION"))
	insert_flow.add_child(b_nar)

	var b_ch := Button.new()
	b_ch.text = "[+ 선택지 분기]"
	AssetManager.style_cta_button(b_ch, "slate", 5)
	b_ch.pressed.connect(_on_story_insert_step.bind("CHOICE"))
	insert_flow.add_child(b_ch)

	var b_rec := Button.new()
	b_rec.text = "[+ 영웅 합류 EFFECT]"
	AssetManager.style_cta_button(b_rec, "gold", 5)
	b_rec.pressed.connect(_on_story_insert_step.bind("RECRUIT_HERO"))
	insert_flow.add_child(b_rec)

	var b_rew := Button.new()
	b_rew.text = "[+ 플래그/자원 보상]"
	AssetManager.style_cta_button(b_rew, "emerald", 5)
	b_rew.pressed.connect(_on_story_insert_step.bind("REWARD_FLAG"))
	insert_flow.add_child(b_rew)

	builder_vb.add_child(insert_flow)
	right_v.add_child(builder_panel)

	var steps_lbl := Label.new()
	steps_lbl.text = "스토리 steps JSON 배열 편집 후 저장 또는 테스트 재생:"
	steps_lbl.add_theme_font_size_override("font_size", 12)
	right_v.add_child(steps_lbl)

	_story_detail_text = TextEdit.new()
	_story_detail_text.editable = true
	_story_detail_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_story_detail_text.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_story_detail_text.custom_minimum_size = Vector2(0, 150)
	right_v.add_child(_story_detail_text)

	_story_status_label = Label.new()
	_story_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_story_status_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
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
	_populate_story_editor_dropdowns()
	_refresh_story_timeline()


func _populate_story_editor_dropdowns(select_dungeon_id: String = "", select_trigger_hero_id: String = "", select_step_hero_id: String = "") -> void:
	if _story_trigger_dungeon_option != null:
		var prev_dun: String = select_dungeon_id
		if prev_dun.is_empty() and _story_trigger_dungeon_option.selected >= 0 and _story_trigger_dungeon_option.item_count > 0:
			prev_dun = str(_story_trigger_dungeon_option.get_item_metadata(_story_trigger_dungeon_option.selected))
		_story_trigger_dungeon_option.clear()
		_story_trigger_dungeon_option.add_item("(던전 무관)")
		_story_trigger_dungeon_option.set_item_metadata(0, "")
		var sel_d: int = 0
		for d in DataManager.dungeons:
			var did: String = str(d.get("id", ""))
			var dname: String = str(d.get("name", did))
			var dtype: String = str(d.get("dungeon_type", "FIELD_GRID"))
			var idx: int = _story_trigger_dungeon_option.item_count
			_story_trigger_dungeon_option.add_item("[%s] %s (%s)" % [dtype, dname, did])
			_story_trigger_dungeon_option.set_item_metadata(idx, did)
			if not prev_dun.is_empty() and did == prev_dun:
				sel_d = idx
		_story_trigger_dungeon_option.select(sel_d)

	if _story_trigger_hero_option != null:
		var prev_th: String = select_trigger_hero_id
		if prev_th.is_empty() and _story_trigger_hero_option.selected >= 0 and _story_trigger_hero_option.item_count > 0:
			prev_th = str(_story_trigger_hero_option.get_item_metadata(_story_trigger_hero_option.selected))
		_story_trigger_hero_option.clear()
		_story_trigger_hero_option.add_item("(영웅 무관)")
		_story_trigger_hero_option.set_item_metadata(0, "")
		var sel_h: int = 0
		for h in DataManager.heroes:
			var hid: String = str(h.get("id", ""))
			if hid.is_empty() or hid == "hero_test123":
				continue
			var r: String = DataManager.normalize_rarity(h.get("rarity", "N"))
			var st_mark: String = "★" if DataManager.hero_has_obtain_type(h, "STORY") else ""
			var idx: int = _story_trigger_hero_option.item_count
			_story_trigger_hero_option.add_item("%s[%s] %s (%s)" % [st_mark, r, str(h.get("name", hid)), hid])
			_story_trigger_hero_option.set_item_metadata(idx, hid)
			if not prev_th.is_empty() and hid == prev_th:
				sel_h = idx
		_story_trigger_hero_option.select(sel_h)

	if _story_step_hero_option != null:
		var prev_sh: String = select_step_hero_id
		if prev_sh.is_empty() and _story_step_hero_option.selected >= 0 and _story_step_hero_option.item_count > 0:
			prev_sh = str(_story_step_hero_option.get_item_metadata(_story_step_hero_option.selected))
		_story_step_hero_option.clear()
		# 스토리 획득 영웅을 상단에 우선 정렬해 원클릭 합류 삽입이 편리하도록 구성
		var sorted_heroes: Array[Dictionary] = []
		for h in DataManager.heroes:
			var hid: String = str(h.get("id", ""))
			if hid.is_empty() or hid == "hero_test123":
				continue
			sorted_heroes.append(h)
		sorted_heroes.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
			var sa: int = 1 if DataManager.hero_has_obtain_type(a, "STORY") else 0
			var sb: int = 1 if DataManager.hero_has_obtain_type(b, "STORY") else 0
			if sa != sb:
				return sa > sb
			var na: int = 1 if bool(a.get("is_named", false)) else 0
			var nb: int = 1 if bool(b.get("is_named", false)) else 0
			if na != nb:
				return na > nb
			return str(a.get("name", "")) < str(b.get("name", ""))
		)
		var sel_sh: int = 0
		for h in sorted_heroes:
			var hid: String = str(h.get("id", ""))
			var r: String = DataManager.normalize_rarity(h.get("rarity", "N"))
			var ot_short: String = DataManager.format_obtain_types_korean(h, false)
			var idx: int = _story_step_hero_option.item_count
			_story_step_hero_option.add_item("[%s] %s · %s (%s)" % [r, str(h.get("name", hid)), ot_short, hid])
			_story_step_hero_option.set_item_metadata(idx, hid)
			if not prev_sh.is_empty() and hid == prev_sh:
				sel_sh = idx
		if _story_step_hero_option.item_count > 0:
			_story_step_hero_option.select(sel_sh)


func _on_story_insert_step(step_kind: String) -> void:
	if _story_detail_text == null:
		return
	var steps_arr: Array = []
	var raw_txt: String = _story_detail_text.text.strip_edges()
	if not raw_txt.is_empty():
		var parsed: Variant = JSON.parse_string(raw_txt)
		if parsed is Array:
			steps_arr = parsed
		elif parsed is Dictionary and parsed.has("steps") and parsed["steps"] is Array:
			steps_arr = parsed["steps"]
		else:
			_set_editor_status(_story_status_label, "오류: 현재 steps JSON 구문이 손상되어 스텝을 삽입할 수 없습니다.", false)
			return

	var sel_hero_id: String = ""
	var sel_hero_name: String = "지휘관"
	if _story_step_hero_option != null and _story_step_hero_option.selected >= 0 and _story_step_hero_option.item_count > 0:
		sel_hero_id = str(_story_step_hero_option.get_item_metadata(_story_step_hero_option.selected))
		var htpl: Dictionary = DataManager.get_hero_template(sel_hero_id)
		if not htpl.is_empty():
			var h_title: String = str(htpl.get("named_title", "")).strip_edges()
			sel_hero_name = "%s «%s»" % [str(htpl.get("name", sel_hero_id)), h_title] if not h_title.is_empty() else str(htpl.get("name", sel_hero_id))

	var new_step: Dictionary = {}
	var status_msg: String = ""
	match step_kind:
		"DIALOGUE":
			new_step = {
				"type": "DIALOGUE",
				"speaker": sel_hero_name,
				"portrait_id": sel_hero_id,
				"side": "LEFT",
				"text": "대사를 입력하세요.",
			}
			status_msg = "대사(DIALOGUE) 스텝을 추가했습니다."
		"NARRATION":
			new_step = {
				"type": "NARRATION",
				"bg_key": "town_bg",
				"text": "상황 나레이션을 입력하세요.",
			}
			status_msg = "나레이션(NARRATION) 스텝을 추가했습니다."
		"CHOICE":
			new_step = {
				"type": "CHOICE",
				"speaker": "지휘관",
				"portrait_id": sel_hero_id,
				"side": "LEFT",
				"text": "선택을 내리십시오.",
				"options": [
					{
						"label": "선택지 A (골드 +30, 플래그 기록)",
						"deltas": {"gold": 30},
						"set_flag": "story_choice_a",
					},
					{
						"label": "선택지 B (사기 +5, 플래그 기록)",
						"deltas": {"morale": 5},
						"set_flag": "story_choice_b",
					},
				],
			}
			status_msg = "선택지 분기(CHOICE) 스텝을 추가했습니다."
		"RECRUIT_HERO":
			if sel_hero_id.is_empty():
				_set_editor_status(_story_status_label, "오류: 상단 드롭다운에서 합류시킬 영웅을 먼저 선택하세요.", false)
				return
			new_step = {
				"type": "EFFECT",
				"recruit_hero_id": sel_hero_id,
				"deltas": {"morale": 3},
				"set_flag": "story_recruited_" + sel_hero_id,
			}
			status_msg = "★ 영웅 합류 EFFECT 스텝을 추가했습니다 (%s)." % sel_hero_name
		"REWARD_FLAG":
			new_step = {
				"type": "EFFECT",
				"deltas": {"gold": 40, "materials": 15, "morale": 3},
				"set_flag": "story_flag_completed",
			}
			status_msg = "플래그/자원 보상 EFFECT 스텝을 추가했습니다."
		_:
			return

	steps_arr.append(new_step)
	_story_detail_text.text = JSON.stringify(steps_arr, "\t")
	_story_detail_text.set_caret_line(maxi(0, _story_detail_text.get_line_count() - 1))
	_set_editor_status(_story_status_label, status_msg)


func _get_story_timeline_sort_key(st: Dictionary) -> Array:
	var tt: String = str(st.get("trigger_type", "MANUAL"))
	var type_order: int = 5
	match tt:
		"NEW_GAME_START":
			type_order = 0
		"DAY_PHASE":
			type_order = 1
		"DEFENSE_WON":
			type_order = 2
		"BOSS_DEFEATED":
			type_order = 3
		"HERO_RECRUITED":
			type_order = 4
		_:
			type_order = 5
	var season_map: Dictionary = {"": 0, "SPRING": 1, "SUMMER": 2, "AUTUMN": 3, "WINTER": 4}
	var phase_map: Dictionary = {"": 0, "MANAGEMENT": 1, "TOWN": 2, "DUNGEON": 3, "DEFENSE": 4, "SETTLEMENT": 5}
	var y: int = int(st.get("trigger_year", 0))
	var s: int = int(season_map.get(str(st.get("trigger_season", "")), 0))
	var d: int = int(st.get("trigger_day", 0))
	var p: int = int(phase_map.get(str(st.get("trigger_phase", "")), 0))
	var w: int = int(st.get("trigger_wave", 0))
	var bc: int = int(st.get("trigger_boss_count", 0))
	var prio: int = -int(st.get("priority", 0))
	return [type_order, y, s, d, w, bc, p, prio, str(st.get("id", ""))]


func _format_story_trigger_summary(st: Dictionary) -> String:
	var tt: String = str(st.get("trigger_type", "MANUAL"))
	var season_kr: Dictionary = {"SPRING": "봄", "SUMMER": "여름", "AUTUMN": "가을", "WINTER": "겨울"}
	var date_parts: PackedStringArray = []
	var y: int = int(st.get("trigger_year", 0))
	var s: String = str(st.get("trigger_season", ""))
	var d: int = int(st.get("trigger_day", 0))
	var ph: String = str(st.get("trigger_phase", ""))
	if y > 0:
		date_parts.append("%d년차" % y)
	if not s.is_empty():
		date_parts.append(str(season_kr.get(s, s)))
	if d > 0:
		date_parts.append("%d일" % d)
	if not ph.is_empty():
		date_parts.append(ph)
	var date_str: String = " ".join(date_parts)

	match tt:
		"NEW_GAME_START":
			return "▶ 새 게임 시작" + (" (%s)" % date_str if not date_str.is_empty() else "")
		"DAY_PHASE":
			return "📅 %s" % (date_str if not date_str.is_empty() else "날짜·페이즈 조건")
		"DEFENSE_WON":
			var w: int = int(st.get("trigger_wave", 0))
			var w_txt: String = "Wave %d 승리" % w if w > 0 else "방어전 승리"
			return "🛡 %s%s" % [w_txt, (" · " + date_str) if not date_str.is_empty() else ""]
		"BOSS_DEFEATED":
			var parts: PackedStringArray = []
			var bc: int = int(st.get("trigger_boss_count", 0))
			var did: String = str(st.get("trigger_dungeon_id", ""))
			if bc > 0:
				parts.append("%d번째 보스" % bc)
			if not did.is_empty():
				var d_tpl: Dictionary = DataManager.get_dungeon(did)
				parts.append(str(d_tpl.get("name", did)) if not d_tpl.is_empty() else did)
			if parts.is_empty():
				parts.append("던전 보스 격파")
			return "⚔ 보스 격파 (%s)" % " · ".join(parts)
		"HERO_RECRUITED":
			var hid: String = str(st.get("trigger_hero_id", ""))
			var htpl: Dictionary = DataManager.get_hero_template(hid)
			var hname: String = str(htpl.get("name", hid)) if not htpl.is_empty() else (hid if not hid.is_empty() else "영웅")
			return "🤝 영웅 합류 시 (%s)" % hname
		_:
			return "📌 수동 호출 (MANUAL)"


func _refresh_story_timeline() -> void:
	if _story_timeline_vbox == null:
		return
	GlobalData.clear_children(_story_timeline_vbox)
	if DataManager.stories.is_empty():
		var empty_lbl := Label.new()
		empty_lbl.text = "등록된 스토리 스크립트가 없습니다."
		empty_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		empty_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		empty_lbl.modulate = Color(0.65, 0.70, 0.78)
		_story_timeline_vbox.add_child(empty_lbl)
		return

	var sorted_stories: Array[Dictionary] = DataManager.stories.duplicate()
	sorted_stories.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var ka: Array = _get_story_timeline_sort_key(a)
		var kb: Array = _get_story_timeline_sort_key(b)
		for i in range(mini(ka.size(), kb.size())):
			if ka[i] != kb[i]:
				return ka[i] < kb[i]
		return false
	)

	for st in sorted_stories:
		var spath: String = str(st.get("_file_path", ""))
		var is_sel: bool = (not _selected_story_path.is_empty() and spath == _selected_story_path)
		var card := PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		card.add_theme_stylebox_override(
			"panel",
			AssetManager.make_panel_style(
				Color(0.15, 0.21, 0.33, 0.96) if is_sel else Color(0.10, 0.12, 0.19, 0.92),
				Color(0.95, 0.80, 0.38, 0.95) if is_sel else Color(0.28, 0.35, 0.48, 0.75),
				6,
				2 if is_sel else 1,
				7
			)
		)

		var cv := VBoxContainer.new()
		cv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cv.add_theme_constant_override("separation", 3)
		card.add_child(cv)

		var trig_lbl := Label.new()
		trig_lbl.text = _format_story_trigger_summary(st)
		trig_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		trig_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		trig_lbl.add_theme_font_size_override("font_size", 11)
		trig_lbl.add_theme_color_override("font_color", Color(0.62, 0.86, 1.0))
		cv.add_child(trig_lbl)

		var title_btn := Button.new()
		title_btn.flat = true
		title_btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		title_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		title_btn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		title_btn.add_theme_font_size_override("font_size", 12)
		title_btn.text = "%s (%d스텝)" % [str(st.get("title", st.get("id", ""))), (st.get("steps", []) as Array).size()]
		title_btn.pressed.connect(_select_story_by_path.bind(spath))
		cv.add_child(title_btn)

		var req_flag: String = str(st.get("require_flag", "")).strip_edges()
		if not req_flag.is_empty():
			var fl_lbl := Label.new()
			fl_lbl.text = "🔑 선행 플래그: %s" % req_flag
			fl_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			fl_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			fl_lbl.add_theme_font_size_override("font_size", 10)
			fl_lbl.add_theme_color_override("font_color", Color(0.82, 0.72, 0.98))
			cv.add_child(fl_lbl)

		var recruit_ids: Array[String] = DataManager.extract_story_recruit_hero_ids(st)
		if not recruit_ids.is_empty():
			var badge_parts: PackedStringArray = []
			for rid in recruit_ids:
				var htpl: Dictionary = DataManager.get_hero_template(rid)
				if not htpl.is_empty():
					badge_parts.append("★합류:[%s] %s" % [DataManager.normalize_rarity(htpl.get("rarity", "R")), str(htpl.get("name", rid))])
				else:
					badge_parts.append("★합류:%s" % rid)
			var rec_lbl := Label.new()
			rec_lbl.text = "  ".join(badge_parts)
			rec_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			rec_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			rec_lbl.add_theme_font_size_override("font_size", 11)
			rec_lbl.add_theme_color_override("font_color", Color(1.0, 0.86, 0.42))
			cv.add_child(rec_lbl)

		_story_timeline_vbox.add_child(card)


func _select_story_by_path(target_path: String) -> void:
	var st: Dictionary = _find_entry_by_key(DataManager.stories, "_file_path", target_path)
	if st.is_empty():
		return
	if _story_list != null:
		for i in range(_story_list.item_count):
			if str(_story_list.get_item_metadata(i)) == target_path:
				_story_list.select(i)
				break
	_load_story_into_form(st)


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
	_load_story_into_form(st)


func _load_story_into_form(st: Dictionary) -> void:
	_selected_story_path = str(st.get("_file_path", ""))
	if _story_id_edit != null:
		_story_id_edit.text = str(st.get("id", ""))
	if _story_title_edit != null:
		_story_title_edit.text = str(st.get("title", ""))
	if _story_trigger_type_option != null:
		_select_option_by_meta(_story_trigger_type_option, str(st.get("trigger_type", "MANUAL")))
	if _story_trigger_phase_option != null:
		_select_option_by_meta(_story_trigger_phase_option, str(st.get("trigger_phase", "")))
	if _story_trigger_season_option != null:
		_select_option_by_meta(_story_trigger_season_option, str(st.get("trigger_season", "")))
	if _story_trigger_year_spin != null:
		_story_trigger_year_spin.value = int(st.get("trigger_year", 0))
	if _story_trigger_day_spin != null:
		_story_trigger_day_spin.value = int(st.get("trigger_day", 0))
	if _story_trigger_wave_spin != null:
		_story_trigger_wave_spin.value = int(st.get("trigger_wave", 0))
	if _story_trigger_boss_count_spin != null:
		_story_trigger_boss_count_spin.value = int(st.get("trigger_boss_count", 0))
	_populate_story_editor_dropdowns(
		str(st.get("trigger_dungeon_id", "")),
		str(st.get("trigger_hero_id", ""))
	)
	if _story_require_flag_edit != null:
		_story_require_flag_edit.text = str(st.get("require_flag", ""))
	if _story_priority_spin != null:
		_story_priority_spin.value = int(st.get("priority", 0))
	if _story_play_once_check != null:
		_story_play_once_check.button_pressed = bool(st.get("play_once", true))
	if _story_detail_text != null:
		_story_detail_text.text = JSON.stringify(st.get("steps", []), "\t")
	if _story_delete_button != null:
		_story_delete_button.disabled = false
	_refresh_story_timeline()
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
	if _story_trigger_phase_option != null:
		_story_trigger_phase_option.select(0)
	if _story_trigger_season_option != null:
		_story_trigger_season_option.select(0)
	if _story_trigger_year_spin != null:
		_story_trigger_year_spin.value = 0
	if _story_trigger_day_spin != null:
		_story_trigger_day_spin.value = 0
	if _story_trigger_wave_spin != null:
		_story_trigger_wave_spin.value = 0
	if _story_trigger_boss_count_spin != null:
		_story_trigger_boss_count_spin.value = 0
	if _story_trigger_dungeon_option != null and _story_trigger_dungeon_option.item_count > 0:
		_story_trigger_dungeon_option.select(0)
	if _story_trigger_hero_option != null and _story_trigger_hero_option.item_count > 0:
		_story_trigger_hero_option.select(0)
	if _story_require_flag_edit != null:
		_story_require_flag_edit.text = ""
	if _story_priority_spin != null:
		_story_priority_spin.value = 0
	if _story_play_once_check != null:
		_story_play_once_check.button_pressed = true
	if _story_detail_text != null:
		_story_detail_text.text = JSON.stringify([{"type": "NARRATION", "bg_key": "town_bg", "text": "새 스토리 나레이션을 입력하세요."}], "\t")
	if _story_delete_button != null:
		_story_delete_button.disabled = true
	_refresh_story_timeline()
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
	var ttype: String = str(_story_trigger_type_option.get_item_metadata(_story_trigger_type_option.selected)) if _story_trigger_type_option != null and _story_trigger_type_option.selected >= 0 else "MANUAL"
	var tphase: String = str(_story_trigger_phase_option.get_item_metadata(_story_trigger_phase_option.selected)) if _story_trigger_phase_option != null and _story_trigger_phase_option.selected >= 0 else ""
	var tseason: String = str(_story_trigger_season_option.get_item_metadata(_story_trigger_season_option.selected)) if _story_trigger_season_option != null and _story_trigger_season_option.selected >= 0 else ""
	var tdungeon: String = str(_story_trigger_dungeon_option.get_item_metadata(_story_trigger_dungeon_option.selected)) if _story_trigger_dungeon_option != null and _story_trigger_dungeon_option.selected >= 0 else ""
	var thero: String = str(_story_trigger_hero_option.get_item_metadata(_story_trigger_hero_option.selected)) if _story_trigger_hero_option != null and _story_trigger_hero_option.selected >= 0 else ""
	var prev_st: Dictionary = _find_entry_by_key(DataManager.stories, "_file_path", _selected_story_path) if not _selected_story_path.is_empty() else {}
	var payload: Dictionary = {
		"id": sid,
		"title": title_str,
		"description": str(prev_st.get("description", "")),
		"trigger_type": ttype,
		"trigger_phase": tphase,
		"trigger_season": tseason,
		"trigger_year": int(_story_trigger_year_spin.value) if _story_trigger_year_spin != null else 0,
		"trigger_day": int(_story_trigger_day_spin.value) if _story_trigger_day_spin != null else 0,
		"trigger_wave": int(_story_trigger_wave_spin.value) if _story_trigger_wave_spin != null else 0,
		"trigger_dungeon_id": tdungeon,
		"trigger_boss_count": int(_story_trigger_boss_count_spin.value) if _story_trigger_boss_count_spin != null else 0,
		"trigger_hero_id": thero,
		"require_flag": _story_require_flag_edit.text.strip_edges() if _story_require_flag_edit != null else "",
		"priority": int(_story_priority_spin.value) if _story_priority_spin != null else 0,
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
		_refresh_lists()
		_set_editor_status(_story_status_label, "삭제 완료: %s" % fname)
	else:
		_set_editor_status(_story_status_label, "삭제 실패: 파일을 찾을 수 없습니다.", false)


func _on_play_selected_story_pressed() -> void:
	if _story_preview_overlay == null:
		return
	# 현재 편집 중인 steps JSON이 유효하면 즉시 미리보기, 아니면 선택된 저장 스토리 재생
	if _story_detail_text != null and not _story_detail_text.text.strip_edges().is_empty():
		var parsed: Variant = JSON.parse_string(_story_detail_text.text.strip_edges())
		if parsed is Array and not (parsed as Array).is_empty():
			var preview_story: Dictionary = {
				"id": _story_id_edit.text.strip_edges() if _story_id_edit != null else "preview",
				"title": _story_title_edit.text.strip_edges() if _story_title_edit != null and not _story_title_edit.text.strip_edges().is_empty() else "스토리 미리보기",
				"steps": parsed,
			}
			_story_preview_overlay.play_story(preview_story)
			return
	if _story_list == null:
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
	_set_editor_status(_race_status_label, "종족 %d개를 다시 불러왔습니다." % DataManager.races.size())
	_set_editor_status(_relic_status_label, "유물 %d개를 다시 불러왔습니다." % DataManager.relics.size())


func _refresh_lists() -> void:
	var q_hero: String = _get_search_query("hero")
	hero_list.clear()
	var editable_hero_total: int = 0
	for hero in DataManager.heroes:
		if bool(hero.get("is_generated_archetype", false)):
			continue
		editable_hero_total += 1
		var elem_name: String = DataManager.get_element_name(str(hero.get("element", "FIRE")))
		var race_name: String = DataManager.get_race_name(str(hero.get("race", "human")))
		var rarity: String = DataManager.normalize_rarity(hero.get("rarity", "N"))
		var is_named_h: bool = bool(hero.get("is_named", false))
		var src_tag: String = "[스토리]" if (is_named_h and str(hero.get("named_source", "NON_STORY")) == "STORY") else ("[스토리외]" if is_named_h else "")
		var named_mark: String = ("★" + src_tag) if is_named_h else ""
		var display_text: String = "%s[%s] %s [%s] [%s·%s / %s / %s]" % [
			named_mark, rarity, hero.get("name", "영웅"), race_name,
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
	_update_list_count_title("hero", hero_list.item_count, editable_hero_total)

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
			var rec_ids: Array[String] = DataManager.extract_story_recruit_hero_ids(st)
			var rec_tag: String = " ★합류" if not rec_ids.is_empty() else ""
			var txt: String = "[%s]%s %s (%s)" % [ttype, rec_tag, str(st.get("title", sid)), sid]
			if not q_st.is_empty() and txt.to_lower().find(q_st) == -1:
				continue
			var s_idx: int = _story_list.add_item(txt)
			var spath: String = str(st.get("_file_path", ""))
			_story_list.set_item_metadata(s_idx, spath)
			if not _selected_story_path.is_empty() and spath == _selected_story_path:
				_story_list.select(s_idx)
		_update_list_count_title("story", _story_list.item_count, DataManager.stories.size())
		_populate_story_editor_dropdowns()
		_refresh_story_timeline()

	var q_sk: String = _get_search_query("skill")
	skill_list.clear()
	for s in DataManager.skills:
		var eff_cnt: int = (s.get("effects", []) as Array).size()
		var s_id: String = str(s["id"])
		var d_type: String = DataManager.get_skill_damage_type(s)
		var m_cost: int = DataManager.get_skill_mana_cost(s)
		var sk_el: String = DataManager.normalize_element_id(s.get("element", "NONE"), true)
		var el_tag: String = "%s|" % DataManager.get_element_icon(sk_el) if sk_el != "NONE" else ""
		var txt: String = "[%s%s|MP%d] %s (효과 %d개, CD %d)" % [el_tag, d_type, m_cost, s["name"], eff_cnt, int(s["cooldown"])]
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
		var eq_el: String = DataManager.normalize_element_id(eq.get("element", "NONE"), true)
		var eq_el_tag: String = "%s" % DataManager.get_element_icon(eq_el) if eq_el != "NONE" else ""
		var txt: String = "%s%s%s[%s][%s] %s" % [eq_el_tag, named_mark, craft_tag, r, slot_lbl, str(eq.get("name", "장비"))]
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
		var br: String = str(c.get("base_rarity", "R"))
		var c_el: String = DataManager.normalize_element_id(c.get("fixed_element", "NONE"), true)
		var c_el_tag: String = "%s" % DataManager.get_element_icon(c_el) if c_el != "NONE" else ""
		var txt: String = "%s[%s][%s] %s (이동+%d / 전투+%d)" % [c_el_tag, br, cg, str(c.get("name", cid)), int(c.get("move_fatigue_cost", 4)), int(c.get("battle_fatigue_cost", 10))]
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
		var txt: String = "[%s %d~%d단계 +%.2f] %s (드랍 %d종)" % [
			dtype, int(d.get("min_stage", 1)), int(d.get("max_stage", 99)),
			float(d.get("difficulty_bonus", 0.0)), str(d.get("name", did)), drop_cnt,
		]
		if not q_dun.is_empty() and (txt + " " + did).to_lower().find(q_dun) == -1:
			continue
		var idx: int = dungeon_list.add_item(txt)
		dungeon_list.set_item_metadata(idx, did)
		if not _selected_dungeon_id.is_empty() and did == _selected_dungeon_id:
			dungeon_list.select(idx)
	_update_list_count_title("dungeon", dungeon_list.item_count, DataManager.dungeons.size())

	_rebuild_dungeon_drop_checkboxes()

	var q_en: String = _get_search_query("enemy")
	var en_tier_flt: String = "ALL"
	if enemy_tier_filter_option != null and enemy_tier_filter_option.selected >= 0:
		en_tier_flt = str(enemy_tier_filter_option.get_item_metadata(enemy_tier_filter_option.selected))
	enemy_list.clear()
	for en in DataManager.enemies:
		var eid: String = str(en.get("id", ""))
		var etype: String = str(en.get("enemy_type", "NORMAL"))
		var etier: String = DataManager.get_enemy_tier(en)
		if en_tier_flt != "ALL" and etier != en_tier_flt:
			continue
		var ecat: String = str(en.get("category", "MONSTER"))
		var earch: String = str(en.get("archetype", "SWARMER"))
		var el_name: String = DataManager.get_element_name(str(en.get("element", "FIRE")))
		var role_sfx: String = "·SIEGE" if etype == "SIEGE" else ""
		var txt: String = "[%.2f~%.2f][%s%s][%s·%s][%s] %s (HP %d)" % [
			float(en.get("min_difficulty", 1.0)), float(en.get("max_difficulty", 99.0)),
			etier, role_sfx, ecat, earch, el_name, str(en.get("name", eid)), int(en.get("max_hp", 50)),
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
		var keep_prereq: String = _get_selected_dropdown_skill_id(_res_prereq_option) if _res_prereq_option != null else ""
		_rebuild_research_unlock_checkboxes()
		_populate_research_prereq_options(keep_prereq)

	if _race_list != null:
		var q_rc: String = _get_search_query("race")
		_race_list.clear()
		for r in DataManager.races:
			var rid: String = str(r.get("id", "human"))
			var rname: String = str(r.get("name", rid))
			var txt: String = "[%s] %s — %s" % [rid, rname, str(r.get("pros_text", ""))]
			if not q_rc.is_empty() and txt.to_lower().find(q_rc) == -1:
				continue
			var idx: int = _race_list.add_item(txt)
			_race_list.set_item_metadata(idx, rid)
			if not _selected_race_id.is_empty() and rid == _selected_race_id:
				_race_list.select(idx)
		_update_list_count_title("race", _race_list.item_count, DataManager.races.size())

	if _temp_list != null:
		var q_tp: String = _get_search_query("temperament")
		var cat_flt: String = "ALL"
		if _temp_cat_filter_option != null and _temp_cat_filter_option.selected >= 0:
			cat_flt = str(_temp_cat_filter_option.get_item_metadata(_temp_cat_filter_option.selected))
		_temp_list.clear()
		for t in DataManager.temperaments:
			var tid: String = str(t.get("id", ""))
			var tcat: String = str(t.get("category", "MIXED"))
			if cat_flt != "ALL" and tcat != cat_flt:
				continue
			var orig_tag: String = "후천" if str(t.get("origin_type", "INNATE")) == "ACQUIRED" else "선천"
			var cure_tag: String = "·치료" if bool(t.get("curable", false)) else ""
			var txt: String = "[%s][%s%s] %s — %s" % [tcat, orig_tag, cure_tag, str(t.get("name", tid)), str(t.get("summary", ""))]
			if not q_tp.is_empty() and (txt + " " + tid).to_lower().find(q_tp) == -1:
				continue
			var idx: int = _temp_list.add_item(txt)
			_temp_list.set_item_metadata(idx, tid)
			if not _selected_temperament_id.is_empty() and tid == _selected_temperament_id:
				_temp_list.select(idx)
		_update_list_count_title("temperament", _temp_list.item_count, DataManager.temperaments.size())

	if _relic_list != null:
		var q_rel: String = _get_search_query("relic")
		var r_cat_flt: String = "ALL"
		if _relic_cat_filter_option != null and _relic_cat_filter_option.selected >= 0:
			r_cat_flt = str(_relic_cat_filter_option.get_item_metadata(_relic_cat_filter_option.selected))
		var r_rar_flt: String = "ALL"
		if _relic_rarity_filter_option != null and _relic_rarity_filter_option.selected >= 0:
			r_rar_flt = str(_relic_rarity_filter_option.get_item_metadata(_relic_rarity_filter_option.selected))
		_relic_list.clear()
		for rel in DataManager.relics:
			var rid: String = str(rel.get("id", ""))
			var rcat: String = str(rel.get("category", "DEFENSE"))
			var rrar: String = str(rel.get("rarity", "COMMON"))
			if r_cat_flt != "ALL" and rcat != r_cat_flt:
				continue
			if r_rar_flt != "ALL" and rrar != r_rar_flt:
				continue
			var dis_tag: String = "[비활성]" if not bool(rel.get("enabled", true)) else ""
			var txt: String = "%s[%s][%s] %s — %s" % [
				dis_tag, rrar, rcat, str(rel.get("name", rid)), DataManager.format_relic_effects_summary(rel, 1)
			]
			if not q_rel.is_empty() and (txt + " " + rid + " " + str(rel.get("description", ""))).to_lower().find(q_rel) == -1:
				continue
			var idx: int = _relic_list.add_item(txt)
			_relic_list.set_item_metadata(idx, rid)
			_relic_list.set_item_custom_fg_color(idx, DataManager.get_relic_rarity_color(rrar).lightened(0.15))
			if not _selected_relic_id.is_empty() and rid == _selected_relic_id:
				_relic_list.select(idx)
		_update_list_count_title("relic", _relic_list.item_count, DataManager.relics.size())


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
	if hero_id_edit != null:
		hero_id_edit.text = str(hero.get("id", _selected_hero_path.get_file().get_basename()))

	hero_name_edit.text = str(hero.get("name", ""))
	if hero_race_option != null:
		_populate_hero_race_options(str(hero.get("race", "human")))
	var h_obtain_types: Array[String] = DataManager.get_hero_obtain_types(hero)
	for ot_key in _hero_obtain_type_checks:
		(_hero_obtain_type_checks[ot_key] as CheckBox).button_pressed = h_obtain_types.has(str(ot_key))
	hero_named_check.button_pressed = bool(hero.get("is_named", false))
	var src_idx: int = DataManager.NAMED_SOURCES.find(str(hero.get("named_source", "NONE")))
	hero_named_source_option.select(maxi(0, src_idx))
	hero_named_title_edit.text = str(hero.get("named_title", ""))
	hero_lore_edit.text = str(hero.get("lore", ""))
	_populate_hero_sig_equip_options(str(hero.get("signature_equip_id", "")))
	var r_idx: int = DataManager.RARITIES.find(DataManager.normalize_rarity(hero.get("rarity", "N")))
	hero_rarity_option.select(maxi(0, r_idx))
	if hero_deploy_cost_spin != null:
		hero_deploy_cost_spin.value = DataManager.normalize_deploy_cost(hero.get("deploy_cost", null), DataManager.normalize_rarity(hero.get("rarity", "N")))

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
	hero_dmg_bonus_spin.value = roundf(float(hero.get("dmg_bonus", 0.0)) * 100.0)
	hero_crit_rate_spin.value = maxf(15.0, roundf(float(hero.get("crit_rate", 0.15)) * 100.0))
	hero_crit_dmg_spin.value = roundf(float(hero.get("crit_dmg", 1.5)) * 100.0)
	hero_armor_pen_spin.value = roundf(float(hero.get("armor_pen", 0.0)) * 100.0)
	hero_final_mult_spin.value = roundf((float(hero.get("final_dmg_mult", 1.0)) - 1.0) * 100.0)

	var rank_idx: int = RANK_OPTIONS.find(str(hero.get("offense_rank", "전열")))
	hero_rank_option.select(maxi(0, rank_idx))

	var zone_idx: int = ZONE_OPTIONS.find(str(hero.get("defense_zone", "성벽밖")))
	hero_zone_option.select(maxi(0, zone_idx))

	hero_skill_edit.text = str(hero.get("skill_description", ""))
	if hero_portrait_path_edit != null:
		hero_portrait_path_edit.text = str(hero.get("portrait_path", ""))
		_update_portrait_preview_and_status(hero_id_edit, hero_portrait_path_edit, hero_portrait_preview, hero_portrait_status_label, "res://assets/heroes/portraits", AssetManager.get_hero_portrait(hero))
	var h_rng: Dictionary = DataManager.normalize_attack_ranges(hero.get("attack_ranges", null), str(hier["class_group"]), cat)
	_set_9cell_ranges_state(_hero_range_ctrl, h_rng)
	_update_skill_slots_by_rarity()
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
	if hero_id_edit != null and not hero_id_edit.text.strip_edges().is_empty():
		hero_id_edit.text = hero_id_edit.text.strip_edges() + "_copy"
	if not hero_name_edit.text.strip_edges().is_empty():
		hero_name_edit.text += " 변종"
	hero_delete_button.disabled = true
	_set_editor_status(hero_status_label, "현재 영웅을 복제했습니다. 수정 후 저장하면 새 파일로 생성됩니다.")


func _clear_hero_form() -> void:
	_selected_hero_path = ""
	hero_list.deselect_all()
	hero_file_label.text = "파일: (새 네임드 파일로 저장됨)"
	if hero_id_edit != null:
		hero_id_edit.text = "hero_named_"
	hero_name_edit.text = ""
	if hero_race_option != null:
		_populate_hero_race_options("human")
	for ot_key in _hero_obtain_type_checks:
		(_hero_obtain_type_checks[ot_key] as CheckBox).button_pressed = (str(ot_key) == "GACHA")
	hero_named_check.button_pressed = true
	hero_named_source_option.select(2)
	hero_named_title_edit.text = ""
	hero_lore_edit.text = ""
	_populate_hero_sig_equip_options("")
	var sr_idx: int = DataManager.RARITIES.find("SR")
	hero_rarity_option.select(maxi(0, sr_idx))
	if hero_deploy_cost_spin != null:
		hero_deploy_cost_spin.value = DataManager.get_default_deploy_cost("SR")
	hero_category_option.select(0)
	_populate_job_options(DataManager.ROLE_CATEGORIES[0])
	if hero_portrait_path_edit != null:
		hero_portrait_path_edit.text = ""
		_update_portrait_preview_and_status(hero_id_edit, hero_portrait_path_edit, hero_portrait_preview, hero_portrait_status_label, "res://assets/heroes/portraits")
	_set_9cell_ranges_state(_hero_range_ctrl, DataManager.get_default_attack_ranges("중장", "전위"))
	_update_skill_slots_by_rarity()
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
	hero_crit_rate_spin.value = 15.0
	hero_crit_dmg_spin.value = 150.0
	hero_armor_pen_spin.value = 0.0
	hero_final_mult_spin.value = 0.0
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
	var is_named_hero: bool = hero_named_check.button_pressed
	var rules: Dictionary = DataManager.get_skill_slot_rules(rarity, is_named_hero)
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
	var lock_temp_save: bool = hero_lock_temp_check.button_pressed if hero_lock_temp_check != null else (is_named_hero or not fixed_temps_save.is_empty())
	var prev_hero_entry: Dictionary = _find_entry_by_key(DataManager.heroes, "_file_path", _selected_hero_path) if not _selected_hero_path.is_empty() else {}
	var existing_sprite_path: String = str(prev_hero_entry.get("sprite_path", "")).strip_edges()
	var pas_id: String = _get_selected_dropdown_skill_id(hero_passive_option) if hero_passive_option != null else _get_existing_hero_passive_skill_id(_selected_hero_path)

	var h_ad_s: int = int(hero_atk_spin.value)
	var h_ap_s: int = int(hero_ap_spin.value) if hero_ap_spin != null else h_ad_s
	var h_apts_save: Dictionary = {}
	for ak in _hero_apt_spins:
		h_apts_save[ak] = int((_hero_apt_spins[ak] as SpinBox).value)
	var obtain_types_save: Array[String] = []
	for ot_key in DataManager.OBTAIN_TYPES:
		if _hero_obtain_type_checks.has(ot_key) and (_hero_obtain_type_checks[ot_key] as CheckBox).button_pressed:
			obtain_types_save.append(ot_key)
	if obtain_types_save.is_empty():
		obtain_types_save.append("GACHA")
	var custom_hero_id: String = hero_id_edit.text.strip_edges() if hero_id_edit != null else ""
	var payload: Dictionary = {
		"id": custom_hero_id,
		"name": h_name,
		"race": _get_selected_hero_race_id(),
		"obtain_type": obtain_types_save,
		"is_named": is_named_hero,
		"named_source": named_source_val,
		"named_title": hero_named_title_edit.text.strip_edges(),
		"lore": hero_lore_edit.text.strip_edges(),
		"signature_equip_id": _get_selected_dropdown_skill_id(hero_sig_equip_option),
		"fixed_temperaments": fixed_temps_save,
		"lock_general_temperaments": lock_temp_save,
		"rarity": rarity,
		"deploy_cost": int(hero_deploy_cost_spin.value) if hero_deploy_cost_spin != null else DataManager.get_default_deploy_cost(rarity),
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
		"dmg_bonus": hero_dmg_bonus_spin.value / 100.0,
		"crit_rate": clampf(hero_crit_rate_spin.value / 100.0, 0.15, 1.0),
		"crit_dmg": maxf(1.0, hero_crit_dmg_spin.value / 100.0),
		"armor_pen": clampf(hero_armor_pen_spin.value / 100.0, 0.0, 1.0),
		"final_dmg_mult": maxf(0.1, 1.0 + hero_final_mult_spin.value / 100.0),
		"offense_rank": RANK_OPTIONS[hero_rank_option.selected],
		"defense_zone": ZONE_OPTIONS[hero_zone_option.selected],
		"attack_ranges": _collect_9cell_ranges_state(_hero_range_ctrl),
		"skill_id": _get_selected_dropdown_skill_id(hero_skill_option) if bool(rules["active1"]) else "",
		"skill2_id": _get_selected_dropdown_skill_id(hero_skill2_option) if bool(rules["active2"]) else "",
		"ultimate_id": _get_selected_dropdown_skill_id(hero_ultimate_option) if bool(rules["ultimate"]) else "",
		"passive_skill_id": pas_id,
		"skill_description": hero_skill_edit.text.strip_edges(),
		"portrait_path": hero_portrait_path_edit.text.strip_edges() if hero_portrait_path_edit != null else "",
		"sprite_path": existing_sprite_path,
	}

	var saved_path: String = DataManager.save_hero(payload, _selected_hero_path)
	if saved_path.is_empty():
		_set_editor_status(hero_status_label, "저장 실패: 파일 쓰기 권한을 확인해 주세요.", false)
		return

	_selected_hero_path = saved_path
	_refresh_lists()
	hero_file_label.text = "파일: %s" % saved_path.get_file()
	if hero_id_edit != null:
		hero_id_edit.text = saved_path.get_file().get_basename()
		_update_portrait_preview_and_status(hero_id_edit, hero_portrait_path_edit, hero_portrait_preview, hero_portrait_status_label, "res://assets/heroes/portraits")
	hero_delete_button.disabled = false
	_set_editor_status(hero_status_label, "저장 완료: %s (ID: %s)" % [saved_path, saved_path.get_file().get_basename()])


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
	if skill_element_option != null:
		_populate_element_dropdown(skill_element_option, DataManager.normalize_element_id(skill.get("element", "NONE"), true), true)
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
	if skill_element_option != null:
		_populate_element_dropdown(skill_element_option, "NONE", true)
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
	_set_9cell_single_cells(_skill_range_ctrl, eff.get("custom_target_cells", []))
	_sync_skill_9cell_editor_availability()

	effect_mult_spin.value = float(eff.get("multiplier", 1.0))
	effect_duration_spin.value = float(eff.get("duration", 0))
	effect_bonus_crit_spin.value = float(eff.get("skill_bonus_crit_rate", 0.0))
	effect_bonus_pen_spin.value = float(eff.get("skill_bonus_armor_pen", 0.0))

	effect_update_button.disabled = false
	effect_remove_button.disabled = false


func _read_effect_builder_dict() -> Dictionary:
	var e_type: String = str(effect_type_option.get_item_metadata(effect_type_option.selected))
	var scope: String = str(effect_scope_option.get_item_metadata(effect_scope_option.selected))
	var out: Dictionary = {
		"effect_type": e_type,
		"target_scope": scope,
		"multiplier": effect_mult_spin.value,
		"duration": int(effect_duration_spin.value),
		"skill_bonus_crit_rate": effect_bonus_crit_spin.value,
		"skill_bonus_armor_pen": effect_bonus_pen_spin.value,
	}
	if DataManager.is_aoe_target_scope(scope):
		var cells: Array = _collect_9cell_single_cells(_skill_range_ctrl)
		if not cells.is_empty():
			out["custom_target_cells"] = cells
	return out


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
		"element": _get_selected_dropdown_skill_id(skill_element_option) if skill_element_option != null else "NONE",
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
	if equip_element_option != null:
		_populate_element_dropdown(equip_element_option, DataManager.normalize_element_id(eq.get("element", "NONE"), true), true)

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
	if equip_element_option != null:
		_populate_element_dropdown(equip_element_option, "NONE", true)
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
		"element": _get_selected_dropdown_skill_id(equip_element_option) if equip_element_option != null else "NONE",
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
	if class_id_edit != null:
		class_id_edit.text = cid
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
	if class_base_rarity_option != null:
		var br_v: String = str(cls.get("base_rarity", "R")).strip_edges().to_upper()
		class_base_rarity_option.select(0 if br_v == "N" else 1)
	if class_fixed_element_option != null:
		_populate_element_dropdown(class_fixed_element_option, DataManager.normalize_element_id(cls.get("fixed_element", "NONE"), true), true)
	if class_atk_type_option != null:
		var at_v: String = str(cls.get("basic_attack_type", "AD")).strip_edges().to_upper()
		class_atk_type_option.select(1 if at_v == "AP" else 0)
	if class_base_hp_spin != null:
		class_base_hp_spin.value = int(cls.get("base_max_hp", 50))
	if class_base_ad_spin != null:
		class_base_ad_spin.value = int(cls.get("base_ad", 15))
	if class_base_ap_spin != null:
		class_base_ap_spin.value = int(cls.get("base_ap", 10))
	if class_base_def_spin != null:
		class_base_def_spin.value = int(cls.get("base_def", 9))
	if class_base_heal_spin != null:
		class_base_heal_spin.value = int(cls.get("base_heal_power", 0))
	if class_base_spd_spin != null:
		class_base_spd_spin.value = int(cls.get("base_speed", 10))
	if class_default_skill_option != null:
		_populate_skill_dropdown(class_default_skill_option, str(cls.get("default_skill_id", "")))
	if class_default_passive_option != null:
		_populate_skill_dropdown(class_default_passive_option, str(cls.get("default_passive_id", "")))
	var c_rng: Dictionary = DataManager.normalize_attack_ranges(cls.get("attack_ranges", null), cg, str(cls.get("role_category", "전위")))
	_set_9cell_ranges_state(_class_range_ctrl, c_rng)
	_refresh_class_stat_guide()
	if class_promote_to_edit != null:
		var pt_arr: PackedStringArray = []
		for pt in cls.get("promote_to", []):
			pt_arr.append(str(pt))
		class_promote_to_edit.text = ", ".join(pt_arr)
	if class_portrait_path_edit != null:
		class_portrait_path_edit.text = str(cls.get("portrait_path", ""))
		_update_portrait_preview_and_status(class_id_edit, class_portrait_path_edit, class_portrait_preview, class_portrait_status_label, "res://assets/classes", AssetManager.get_job_emblem_texture(_selected_class_id))
	if _prom_n_spin != null:
		_prom_n_spin.value = DataManager.get_promotion_min_level("N")
	if _prom_r_spin != null:
		_prom_r_spin.value = DataManager.get_promotion_min_level("R")
	class_desc_edit.text = str(cls.get("description", ""))
	class_save_button.disabled = false
	class_status_label.text = ""


func _clear_class_form() -> void:
	_selected_class_id = ""
	if class_id_edit != null:
		class_id_edit.text = ""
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
	if class_base_rarity_option != null:
		class_base_rarity_option.select(1)
	if class_fixed_element_option != null:
		_populate_element_dropdown(class_fixed_element_option, "NONE", true)
	if class_atk_type_option != null:
		class_atk_type_option.select(0)
	if class_base_hp_spin != null:
		class_base_hp_spin.value = 50
	if class_base_ad_spin != null:
		class_base_ad_spin.value = 15
	if class_base_ap_spin != null:
		class_base_ap_spin.value = 10
	if class_base_def_spin != null:
		class_base_def_spin.value = 9
	if class_base_heal_spin != null:
		class_base_heal_spin.value = 0
	if class_base_spd_spin != null:
		class_base_spd_spin.value = 10
	if class_default_skill_option != null:
		_populate_skill_dropdown(class_default_skill_option, "")
	if class_default_passive_option != null:
		_populate_skill_dropdown(class_default_passive_option, "")
	_set_9cell_ranges_state(_class_range_ctrl, DataManager.get_default_attack_ranges("중장", "전위"))
	_refresh_class_stat_guide()
	if class_promote_to_edit != null:
		class_promote_to_edit.text = ""
	if class_portrait_path_edit != null:
		class_portrait_path_edit.text = ""
		_update_portrait_preview_and_status(class_id_edit, class_portrait_path_edit, class_portrait_preview, class_portrait_status_label, "res://assets/classes")
	class_desc_edit.text = ""
	class_save_button.disabled = true


func _refresh_class_stat_guide() -> void:
	var br: String = "R"
	if class_base_rarity_option != null and class_base_rarity_option.selected >= 0:
		br = str(class_base_rarity_option.get_item_metadata(class_base_rarity_option.selected))
	if class_default_passive_option != null:
		class_default_passive_option.disabled = (br == "N")
	if class_stat_guide_label == null:
		return
	var hp_v: int = int(class_base_hp_spin.value) if class_base_hp_spin != null else -1
	var ad_v: int = int(class_base_ad_spin.value) if class_base_ad_spin != null else 0
	var ap_v: int = int(class_base_ap_spin.value) if class_base_ap_spin != null else 0
	var def_v: int = int(class_base_def_spin.value) if class_base_def_spin != null else -1
	var heal_v: int = int(class_base_heal_spin.value) if class_base_heal_spin != null else 0
	var spd_v: int = int(class_base_spd_spin.value) if class_base_spd_spin != null else -1
	class_stat_guide_label.text = DataManager.format_rarity_stat_guide_text(br, hp_v, maxi(ad_v, ap_v), def_v, heal_v, spd_v)


func _on_class_save_pressed() -> void:
	var requested_cid: String = class_id_edit.text.strip_edges() if class_id_edit != null else _selected_class_id
	if requested_cid.is_empty():
		_set_editor_status(class_status_label, "오류: 상단 [직군 ID] 칸에 직군 ID를 입력하세요.", false)
		return
	var existing_cls: Dictionary = DataManager.class_map.get(_selected_class_id, DataManager.class_map.get(requested_cid, {}))
	var cls_apts_save: Dictionary = {}
	for ak in _class_apt_spins:
		cls_apts_save[ak] = int((_class_apt_spins[ak] as SpinBox).value)
	var br_save: String = str(existing_cls.get("base_rarity", "R"))
	if class_base_rarity_option != null and class_base_rarity_option.selected >= 0:
		br_save = str(class_base_rarity_option.get_item_metadata(class_base_rarity_option.selected))
	var pt_save: Array[String] = []
	if class_promote_to_edit != null:
		for raw_p in class_promote_to_edit.text.split(",", false):
			var clean_p: String = raw_p.strip_edges()
			if not clean_p.is_empty() and not pt_save.has(clean_p):
				pt_save.append(clean_p)
	var atk_type_save: String = "AD"
	if class_atk_type_option != null and class_atk_type_option.selected >= 0:
		atk_type_save = str(class_atk_type_option.get_item_metadata(class_atk_type_option.selected))
	var payload: Dictionary = {
		"id": requested_cid,
		"name": requested_cid if (_selected_class_id.is_empty() or _selected_class_id != requested_cid) else str(existing_cls.get("name", requested_cid)),
		"base_rarity": br_save,
		"fixed_element": _get_selected_dropdown_skill_id(class_fixed_element_option) if class_fixed_element_option != null else str(existing_cls.get("fixed_element", "NONE")),
		"promote_to": pt_save,
		"basic_attack_type": atk_type_save,
		"base_max_hp": int(class_base_hp_spin.value) if class_base_hp_spin != null else int(existing_cls.get("base_max_hp", 50)),
		"base_ad": int(class_base_ad_spin.value) if class_base_ad_spin != null else int(existing_cls.get("base_ad", 15)),
		"base_ap": int(class_base_ap_spin.value) if class_base_ap_spin != null else int(existing_cls.get("base_ap", 10)),
		"base_def": int(class_base_def_spin.value) if class_base_def_spin != null else int(existing_cls.get("base_def", 9)),
		"base_heal_power": int(class_base_heal_spin.value) if class_base_heal_spin != null else int(existing_cls.get("base_heal_power", 0)),
		"base_speed": int(class_base_spd_spin.value) if class_base_spd_spin != null else int(existing_cls.get("base_speed", 10)),
		"default_skill_id": _get_selected_dropdown_skill_id(class_default_skill_option) if class_default_skill_option != null else str(existing_cls.get("default_skill_id", "")),
		"default_passive_id": (_get_selected_dropdown_skill_id(class_default_passive_option) if br_save == "R" else "") if class_default_passive_option != null else str(existing_cls.get("default_passive_id", "")),
		"attack_ranges": _collect_9cell_ranges_state(_class_range_ctrl),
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
	_selected_class_id = saved_id
	if class_id_edit != null:
		class_id_edit.text = saved_id
		_update_portrait_preview_and_status(class_id_edit, class_portrait_path_edit, class_portrait_preview, class_portrait_status_label, "res://assets/classes", AssetManager.get_job_emblem_texture(saved_id))
	_refresh_lists()
	_set_editor_status(class_status_label, "저장 완료: %s (ID: %s · 이동+%d / 전투+%d)" % [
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
	if dun_ev_reward_fine_food_spin != null:
		dun_ev_reward_fine_food_spin.value = 0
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
	if dun_ev_reward_fine_food_spin != null:
		dun_ev_reward_fine_food_spin.value = int(rewards.get("fine_food", 0))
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
	if dun_ev_reward_fine_food_spin != null and int(dun_ev_reward_fine_food_spin.value) > 0:
		rewards["fine_food"] = int(dun_ev_reward_fine_food_spin.value)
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
	if dungeon_min_stage_spin != null:
		dungeon_min_stage_spin.value = int(d.get("min_stage", 1))
	if dungeon_max_stage_spin != null:
		dungeon_max_stage_spin.value = int(d.get("max_stage", 99))
	if dungeon_feature_tag_edit != null:
		dungeon_feature_tag_edit.text = str(d.get("feature_tag", ""))
	var pref_s: Array = d.get("preferred_seasons", ["SPRING", "SUMMER", "AUTUMN", "WINTER"])
	for sk in _dungeon_season_checks:
		(_dungeon_season_checks[sk] as CheckBox).button_pressed = pref_s.has(sk)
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
	if dungeon_min_stage_spin != null:
		dungeon_min_stage_spin.value = 1
	if dungeon_max_stage_spin != null:
		dungeon_max_stage_spin.value = 99
	if dungeon_feature_tag_edit != null:
		dungeon_feature_tag_edit.text = ""
	for sk in _dungeon_season_checks:
		(_dungeon_season_checks[sk] as CheckBox).button_pressed = true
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
	var sel_seasons: Array[String] = []
	for sk in ["SPRING", "SUMMER", "AUTUMN", "WINTER"]:
		if _dungeon_season_checks.has(sk) and (_dungeon_season_checks[sk] as CheckBox).button_pressed:
			sel_seasons.append(sk)
	if sel_seasons.is_empty():
		sel_seasons = ["SPRING", "SUMMER", "AUTUMN", "WINTER"]
	var min_st_val: int = int(dungeon_min_stage_spin.value) if dungeon_min_stage_spin != null else 1
	var max_st_val: int = maxi(min_st_val, int(dungeon_max_stage_spin.value) if dungeon_max_stage_spin != null else 99)
	var payload: Dictionary = {
		"name": d_name,
		"dungeon_type": dtype,
		"description": dungeon_desc_edit.text.strip_edges(),
		"min_stage": min_st_val,
		"max_stage": max_st_val,
		"preferred_seasons": sel_seasons,
		"feature_tag": dungeon_feature_tag_edit.text.strip_edges() if dungeon_feature_tag_edit != null else "",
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
	if enemy_tier_option != null:
		_select_option_by_meta(enemy_tier_option, DataManager.get_enemy_tier(en))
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
	_apply_enemy_boss_config_form(en.get("boss_config", {}))
	_refresh_enemy_boss_config_visibility()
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
	if enemy_tier_option != null:
		enemy_tier_option.select(0)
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
	_apply_enemy_boss_config_form({})
	_refresh_enemy_boss_config_visibility()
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

	var tier_val: String = _get_selected_dropdown_skill_id(enemy_tier_option) if enemy_tier_option != null else DataManager.normalize_enemy_tier("", enemy_type_option.get_item_text(enemy_type_option.selected))
	var payload: Dictionary = {
		"name": e_name,
		"description": enemy_desc_edit.text.strip_edges(),
		"category": cat_id,
		"faction_group": fac_id,
		"archetype": arch_id,
		"element": _get_selected_dropdown_skill_id(enemy_element_option),
		"enemy_type": enemy_type_option.get_item_text(enemy_type_option.selected),
		"enemy_tier": tier_val,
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
	if tier_val == "BOSS":
		payload["boss_config"] = _collect_enemy_boss_config_form()
	else:
		payload["boss_config"] = {}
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
	var ut: Array = res.get("unlock_tower_ids", res.get("unlock_towers", []))
	for tid in _res_tower_checks:
		if tid == "_container":
			continue
		var cb: CheckBox = _res_tower_checks[tid] as CheckBox
		if cb != null:
			cb.button_pressed = ut.has(tid)
	var ue: Array = res.get("unlock_equip_ids", res.get("unlock_equips", []))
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
		"unlock_tower_ids": ut,
		"unlock_equip_ids": ue,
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


# ==========================================
# 영웅 종족 드롭다운 헬퍼 & 13. 종족 편집기 (data/races.json)
# ==========================================
func _populate_hero_race_options(select_race_id: String = "human") -> void:
	if hero_race_option == null:
		return
	hero_race_option.clear()
	var target_id: String = DataManager.normalize_race_id(select_race_id)
	var sel_idx: int = 0
	for i in range(DataManager.races.size()):
		var r: Dictionary = DataManager.races[i]
		var rid: String = str(r.get("id", "human"))
		hero_race_option.add_item("%s (%s)" % [str(r.get("name", rid)), rid])
		hero_race_option.set_item_metadata(i, rid)
		if rid == target_id:
			sel_idx = i
	if hero_race_option.item_count > 0:
		hero_race_option.select(sel_idx)
	_update_hero_race_preview()


func _get_selected_hero_race_id() -> String:
	if hero_race_option == null or hero_race_option.item_count == 0:
		return "human"
	return DataManager.normalize_race_id(hero_race_option.get_item_metadata(maxi(0, hero_race_option.selected)))


func _update_hero_race_preview() -> void:
	if hero_race_preview_label == null:
		return
	var r: Dictionary = DataManager.get_race(_get_selected_hero_race_id())
	hero_race_preview_label.text = "▲ %s  |  ▼ %s" % [str(r.get("pros_text", "없음")), str(r.get("cons_text", "없음"))]


func _build_race_tab(tab_ctrl: TabContainer) -> void:
	var tab := HBoxContainer.new()
	tab.name = "13. 종족 편집기"
	tab.add_theme_constant_override("separation", 14)

	var left_vb := VBoxContainer.new()
	left_vb.custom_minimum_size = Vector2(320, 0)
	left_vb.add_theme_constant_override("separation", 8)
	tab.add_child(left_vb)
	var l_title := Label.new()
	l_title.text = "종족 목록 (data/races.json)"
	left_vb.add_child(l_title)
	_race_list = ItemList.new()
	_race_list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_race_list.item_selected.connect(_on_race_selected)
	left_vb.add_child(_race_list)

	var right_vb := VBoxContainer.new()
	right_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_vb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right_vb.add_theme_constant_override("separation", 8)
	tab.add_child(right_vb)

	_race_id_label = Label.new()
	_race_id_label.text = "종족 ID: (새 종족으로 저장됨)"
	right_vb.add_child(_race_id_label)

	var scroll := ScrollContainer.new()
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = false
	right_vb.add_child(scroll)

	var form_vb := VBoxContainer.new()
	form_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	form_vb.add_theme_constant_override("separation", 10)
	scroll.add_child(form_vb)

	var g_basic := GridContainer.new()
	g_basic.columns = 6
	g_basic.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	g_basic.add_theme_constant_override("h_separation", 8)
	_race_id_edit = LineEdit.new()
	_race_id_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_race_id_edit.placeholder_text = "영문 소문자 ID (예: halfling)"
	_race_name_edit = LineEdit.new()
	_race_name_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_race_name_edit.placeholder_text = "표시명 (예: 하플링)"
	_race_color_picker = ColorPickerButton.new()
	_race_color_picker.custom_minimum_size = Vector2(72, 30)
	_race_color_picker.color = Color.from_string("#9cc4e4", Color(0.61, 0.77, 0.89))
	_add_labeled_control(g_basic, "종족 ID", _race_id_edit)
	_add_labeled_control(g_basic, "종족명", _race_name_edit)
	_add_labeled_control(g_basic, "배지색", _race_color_picker)
	form_vb.add_child(g_basic)

	var g_txt := GridContainer.new()
	g_txt.columns = 2
	g_txt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	g_txt.add_theme_constant_override("h_separation", 8)
	g_txt.add_theme_constant_override("v_separation", 6)
	_race_pros_edit = LineEdit.new()
	_race_pros_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_race_pros_edit.placeholder_text = "예: AP +5% · 던전 매복 확률 추가 -10% 경감"
	_race_cons_edit = LineEdit.new()
	_race_cons_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_race_cons_edit.placeholder_text = "예: 최대 HP -5%"
	_add_labeled_control(g_txt, "장점 요약(UI):", _race_pros_edit)
	_add_labeled_control(g_txt, "단점 요약(UI):", _race_cons_edit)
	form_vb.add_child(g_txt)

	var desc_lbl := Label.new()
	desc_lbl.text = "종족 세계관 설명:"
	form_vb.add_child(desc_lbl)
	_race_desc_edit = TextEdit.new()
	_race_desc_edit.custom_minimum_size = Vector2(0, 64)
	_race_desc_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	form_vb.add_child(_race_desc_edit)

	var sm_hdr := Label.new()
	sm_hdr.text = "■ 기본 스탯 보정 (비율은 0.05 = +5% / -0.05 = -5%, 기본 SPD는 -1~+1 및 [5~15] 클램프)"
	sm_hdr.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sm_hdr.modulate = Color(0.96, 0.85, 0.48)
	form_vb.add_child(sm_hdr)

	var g_sm := GridContainer.new()
	g_sm.columns = 6
	g_sm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	g_sm.add_theme_constant_override("h_separation", 8)
	_race_stat_spins.clear()
	for sm_def in [
		["max_hp_pct", "최대HP%", -0.50, 0.50, 0.01],
		["max_mana_pct", "최대MP%", -0.50, 0.50, 0.01],
		["ad_pct", "AD%", -0.50, 0.50, 0.01],
		["ap_pct", "AP%", -0.50, 0.50, 0.01],
		["def_pct", "DEF%", -0.50, 0.50, 0.01],
		["speed_flat", "기본SPD(±1)", -1.0, 1.0, 1.0],
	]:
		var sp := _make_spin(float(sm_def[2]), float(sm_def[3]), float(sm_def[4]), 0.0)
		_race_stat_spins[str(sm_def[0])] = sp
		_add_labeled_control(g_sm, str(sm_def[1]), sp)
	form_vb.add_child(g_sm)

	var cm_hdr := Label.new()
	cm_hdr.text = "■ 조건부 · 탐험 · 육성 보정 (0.10 = 10%, 기준 0이면 미적용)"
	cm_hdr.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	cm_hdr.modulate = Color(0.56, 0.88, 1.0)
	form_vb.add_child(cm_hdr)

	var g_cm := GridContainer.new()
	g_cm.columns = 6
	g_cm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	g_cm.add_theme_constant_override("h_separation", 8)
	_race_cond_spins.clear()
	for cm_def in [
		["exp_gain_pct", "획득EXP%", -0.50, 0.50, 0.01],
		["high_morale_threshold", "고사기 기준", 0.0, 100.0, 5.0],
		["high_morale_all_stats_pct", "고사기 스탯%", 0.0, 0.30, 0.01],
		["ambush_chance_reduce_pct", "매복경감%", 0.0, 0.50, 0.01],
		["gather_hunt_bonus_pct", "채집·사냥%", 0.0, 0.50, 0.01],
		["low_hp_threshold", "저체력 기준", 0.0, 1.0, 0.05],
		["low_hp_dmg_bonus_pct", "저체력피해%", 0.0, 0.50, 0.01],
		["inn_heal_cost_pct", "여관치료비%", -0.50, 0.50, 0.01],
	]:
		var sp := _make_spin(float(cm_def[2]), float(cm_def[3]), float(cm_def[4]), 0.0)
		_race_cond_spins[str(cm_def[0])] = sp
		_add_labeled_control(g_cm, str(cm_def[1]), sp)
	_race_resist_burn_spin = _make_spin(0.0, 0.80, 0.05, 0.0)
	_race_resist_poison_spin = _make_spin(0.0, 0.80, 0.05, 0.0)
	_add_labeled_control(g_cm, "화상저항%", _race_resist_burn_spin)
	_add_labeled_control(g_cm, "독저항%", _race_resist_poison_spin)
	form_vb.add_child(g_cm)

	var w_hdr := Label.new()
	w_hdr.text = "■ 술집 모집 8대 병과별 종족 출현 가중치"
	w_hdr.modulate = Color(0.62, 0.94, 0.72)
	form_vb.add_child(w_hdr)

	var g_w := GridContainer.new()
	g_w.columns = 8
	g_w.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	g_w.add_theme_constant_override("h_separation", 8)
	_race_weight_spins.clear()
	for cg in DataManager.CLASS_GROUPS:
		var wsp := _make_spin(0.0, 200.0, 1.0, 15.0)
		_race_weight_spins[cg] = wsp
		_add_labeled_control(g_w, cg, wsp)
	form_vb.add_child(g_w)

	_race_status_label = Label.new()
	_race_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	right_vb.add_child(_race_status_label)

	var btn_row := HBoxContainer.new()
	btn_row.add_theme_constant_override("separation", 10)
	var b_new := Button.new()
	b_new.text = "새 종족"
	AssetManager.style_cta_button(b_new, "slate", 6)
	b_new.pressed.connect(_clear_race_form)
	var b_dup := Button.new()
	b_dup.text = "현재 항목 복제"
	AssetManager.style_cta_button(b_dup, "gold", 6)
	b_dup.pressed.connect(_on_race_duplicate_pressed)
	var b_save := Button.new()
	b_save.text = "races.json 저장"
	AssetManager.style_cta_button(b_save, "emerald", 6)
	b_save.pressed.connect(_on_race_save_pressed)
	_race_delete_button = Button.new()
	_race_delete_button.text = "삭제"
	AssetManager.style_cta_button(_race_delete_button, "crimson", 6)
	_race_delete_button.pressed.connect(_on_race_delete_pressed)
	btn_row.add_child(b_new)
	btn_row.add_child(b_dup)
	btn_row.add_child(b_save)
	btn_row.add_child(_race_delete_button)
	right_vb.add_child(btn_row)

	tab_ctrl.add_child(tab)
	_clear_race_form()


func _on_race_selected(index: int) -> void:
	if _race_list == null or index < 0 or index >= _race_list.item_count:
		return
	var rid: String = str(_race_list.get_item_metadata(index))
	var r: Dictionary = DataManager.get_race(rid)
	if r.is_empty():
		return
	_selected_race_id = rid
	_race_id_label.text = "종족 ID: %s (data/races.json)" % rid
	_race_id_edit.text = rid
	_race_id_edit.editable = false
	_race_name_edit.text = str(r.get("name", rid))
	_race_color_picker.color = DataManager.get_race_badge_color(rid)
	_race_pros_edit.text = str(r.get("pros_text", ""))
	_race_cons_edit.text = str(r.get("cons_text", ""))
	_race_desc_edit.text = str(r.get("description", ""))
	var sm: Dictionary = r.get("stat_modifiers", {})
	for k in _race_stat_spins:
		(_race_stat_spins[k] as SpinBox).value = float(sm.get(k, 0.0))
	var cm: Dictionary = r.get("conditional_modifiers", {})
	for k in _race_cond_spins:
		(_race_cond_spins[k] as SpinBox).value = float(cm.get(k, 0.0))
	var sr: Dictionary = cm.get("status_resist", {})
	_race_resist_burn_spin.value = float(sr.get("BURN", 0.0))
	_race_resist_poison_spin.value = float(sr.get("POISON", 0.0))
	var wm: Dictionary = r.get("class_group_weights", {})
	for cg in _race_weight_spins:
		(_race_weight_spins[cg] as SpinBox).value = float(wm.get(cg, 10.0))
	_race_delete_button.disabled = (rid == "human")
	_set_editor_status(_race_status_label, "기본 종족(human)은 폴백 보장을 위해 삭제할 수 없습니다." if rid == "human" else "")


func _clear_race_form() -> void:
	_selected_race_id = ""
	if _race_list != null:
		_race_list.deselect_all()
	if _race_id_label != null:
		_race_id_label.text = "종족 ID: (새 종족으로 저장됨)"
	if _race_id_edit != null:
		_race_id_edit.text = ""
		_race_id_edit.editable = true
	if _race_name_edit != null:
		_race_name_edit.text = ""
	if _race_color_picker != null:
		_race_color_picker.color = Color.from_string("#9cc4e4", Color(0.61, 0.77, 0.89))
	if _race_pros_edit != null:
		_race_pros_edit.text = ""
	if _race_cons_edit != null:
		_race_cons_edit.text = "없음"
	if _race_desc_edit != null:
		_race_desc_edit.text = ""
	for k in _race_stat_spins:
		(_race_stat_spins[k] as SpinBox).value = 0.0
	for k in _race_cond_spins:
		(_race_cond_spins[k] as SpinBox).value = 0.0
	if _race_resist_burn_spin != null:
		_race_resist_burn_spin.value = 0.0
	if _race_resist_poison_spin != null:
		_race_resist_poison_spin.value = 0.0
	for cg in _race_weight_spins:
		(_race_weight_spins[cg] as SpinBox).value = 15.0
	if _race_delete_button != null:
		_race_delete_button.disabled = true


func _on_race_duplicate_pressed() -> void:
	if _selected_race_id.is_empty():
		_set_editor_status(_race_status_label, "복제할 종족을 먼저 선택하세요.", false)
		return
	_selected_race_id = ""
	_race_list.deselect_all()
	_race_id_edit.editable = true
	_race_id_edit.text = _race_id_edit.text.strip_edges() + "_sub"
	_race_name_edit.text = _race_name_edit.text.strip_edges() + " 아종"
	_race_id_label.text = "종족 ID: (복제본 — 새 종족으로 저장됨)"
	_race_delete_button.disabled = true
	_set_editor_status(_race_status_label, "현재 종족 설정을 복제했습니다. ID/이름 수정 후 저장하세요.")


func _on_race_save_pressed() -> void:
	var r_name: String = _race_name_edit.text.strip_edges()
	if r_name.is_empty():
		_set_editor_status(_race_status_label, "오류: 종족명을 입력하세요.", false)
		return
	var sm: Dictionary = {}
	for k in _race_stat_spins:
		if k == "speed_flat":
			sm[k] = clampi(roundi((_race_stat_spins[k] as SpinBox).value), -1, 1)
		else:
			sm[k] = snappedf((_race_stat_spins[k] as SpinBox).value, 0.001)
	var sr: Dictionary = {}
	var prev_race: Dictionary = DataManager.get_race(_selected_race_id) if not _selected_race_id.is_empty() else {}
	var prev_cm: Variant = prev_race.get("conditional_modifiers", {})
	if typeof(prev_cm) == TYPE_DICTIONARY:
		var prev_sr: Variant = (prev_cm as Dictionary).get("status_resist", {})
		if typeof(prev_sr) == TYPE_DICTIONARY:
			for rk in (prev_sr as Dictionary):
				var rk_up: String = str(rk).strip_edges().to_upper()
				if rk_up != "BURN" and rk_up != "POISON":
					sr[rk_up] = float((prev_sr as Dictionary)[rk])
	if _race_resist_burn_spin.value > 0.001:
		sr["BURN"] = snappedf(_race_resist_burn_spin.value, 0.001)
	if _race_resist_poison_spin.value > 0.001:
		sr["POISON"] = snappedf(_race_resist_poison_spin.value, 0.001)
	var cm: Dictionary = {"status_resist": sr}
	for k in _race_cond_spins:
		if k == "high_morale_threshold":
			cm[k] = int((_race_cond_spins[k] as SpinBox).value)
		else:
			cm[k] = snappedf((_race_cond_spins[k] as SpinBox).value, 0.001)
	var wm: Dictionary = {}
	for cg in _race_weight_spins:
		wm[cg] = int((_race_weight_spins[cg] as SpinBox).value)
	var payload: Dictionary = {
		"id": _race_id_edit.text.strip_edges().to_lower(),
		"name": r_name,
		"badge_color": "#" + _race_color_picker.color.to_html(false),
		"description": _race_desc_edit.text.strip_edges(),
		"pros_text": _race_pros_edit.text.strip_edges(),
		"cons_text": _race_cons_edit.text.strip_edges(),
		"stat_modifiers": sm,
		"conditional_modifiers": cm,
		"class_group_weights": wm,
	}
	var saved_id: String = DataManager.save_race(payload, _selected_race_id)
	if saved_id.is_empty():
		_set_editor_status(_race_status_label, "저장 실패: data/races.json 쓰기 권한을 확인하세요.", false)
		return
	_selected_race_id = saved_id
	_race_id_edit.text = saved_id
	_race_id_edit.editable = false
	_race_id_label.text = "종족 ID: %s (data/races.json)" % saved_id
	_race_delete_button.disabled = (saved_id == "human")
	_refresh_lists()
	_populate_hero_race_options(_get_selected_hero_race_id())
	_set_editor_status(_race_status_label, "저장 완료: %s (%s)" % [DataManager.RACES_FILE, saved_id])


func _on_race_delete_pressed() -> void:
	if _selected_race_id.is_empty() or _selected_race_id == "human":
		_set_editor_status(_race_status_label, "기본 종족(human)은 삭제할 수 없습니다.", false)
		return
	var target_id: String = _selected_race_id
	if DataManager.delete_race(target_id):
		_clear_race_form()
		_set_editor_status(_race_status_label, "삭제 완료: %s" % target_id)
	else:
		_set_editor_status(_race_status_label, "삭제 실패: 종족을 찾을 수 없습니다.", false)


# ==========================================
# 14. 기질 DB 편집기 (data/temperaments.json)
# ==========================================
const TEMPERAMENT_STAT_DEFS: Array[Array] = [
	["max_hp_pct", "최대HP%", -0.80, 0.80, 0.01],
	["max_mana_pct", "최대MP%", -0.80, 0.80, 0.01],
	["mana_regen_flat", "MP재생+", -20.0, 30.0, 1.0],
	["atk_pct", "AD/AP%", -0.80, 0.80, 0.01],
	["ad_pct", "AD%", -0.80, 0.80, 0.01],
	["ap_pct", "AP%", -0.80, 0.80, 0.01],
	["def_pct", "DEF%", -0.80, 0.80, 0.01],
	["heal_pct", "HEAL%", -0.80, 0.80, 0.01],
	["speed_pct", "SPD%", -0.50, 0.50, 0.01],
	["speed_flat", "SPD+", -10.0, 10.0, 1.0],
	["dmg_bonus", "피해증가%", -0.50, 0.80, 0.01],
	["crit_rate", "치명타율%", -0.50, 0.80, 0.01],
	["crit_dmg", "치명피해%", -0.50, 1.00, 0.01],
	["armor_pen", "방어관통%", -0.50, 0.80, 0.01],
	["fatigue_mult", "피로누적%", -0.50, 0.80, 0.01],
	["upkeep_mult", "급여증감%", -0.50, 1.50, 0.05],
	["loot_gold_mult", "전리품골드%", -0.50, 0.80, 0.01],
	["gold_scale_atk", "골드비례공격(0/1)", 0.0, 1.0, 1.0],
]


func _build_temperament_tab(tab_ctrl: TabContainer) -> void:
	var tab := HBoxContainer.new()
	tab.name = "14. 기질 편집기"
	tab.add_theme_constant_override("separation", 14)

	var left_vb := VBoxContainer.new()
	left_vb.custom_minimum_size = Vector2(360, 0)
	left_vb.add_theme_constant_override("separation", 8)
	tab.add_child(left_vb)

	var l_title := Label.new()
	l_title.text = "기질 목록 (data/temperaments.json)"
	left_vb.add_child(l_title)

	var flt_hb := HBoxContainer.new()
	flt_hb.add_theme_constant_override("separation", 6)
	var flt_lbl := Label.new()
	flt_lbl.text = "분류 필터:"
	flt_hb.add_child(flt_lbl)
	_temp_cat_filter_option = OptionButton.new()
	_temp_cat_filter_option.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for pair in [["ALL", "전체 (ALL)"], ["MIXED", "양면 (MIXED)"], ["POSITIVE", "순수 긍정 (POSITIVE)"], ["NEGATIVE", "순수 부정 (NEGATIVE)"], ["VETERAN", "경험·습관 (VETERAN)"]]:
		_temp_cat_filter_option.add_item(pair[1])
		_temp_cat_filter_option.set_item_metadata(_temp_cat_filter_option.item_count - 1, pair[0])
	_temp_cat_filter_option.item_selected.connect(func(_idx: int) -> void:
		_refresh_lists()
	)
	flt_hb.add_child(_temp_cat_filter_option)
	left_vb.add_child(flt_hb)

	_temp_list = ItemList.new()
	_temp_list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_temp_list.item_selected.connect(_on_temperament_selected)
	left_vb.add_child(_temp_list)

	var right_vb := VBoxContainer.new()
	right_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_vb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right_vb.add_theme_constant_override("separation", 8)
	tab.add_child(right_vb)

	_temp_id_label = Label.new()
	_temp_id_label.text = "기질 ID: (새 기질로 저장됨)"
	right_vb.add_child(_temp_id_label)

	var scroll := ScrollContainer.new()
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = false
	right_vb.add_child(scroll)

	var form_vb := VBoxContainer.new()
	form_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	form_vb.add_theme_constant_override("separation", 10)
	scroll.add_child(form_vb)

	var g_basic := GridContainer.new()
	g_basic.columns = 6
	g_basic.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	g_basic.add_theme_constant_override("h_separation", 8)
	g_basic.add_theme_constant_override("v_separation", 6)
	_temp_id_edit = LineEdit.new()
	_temp_id_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_temp_id_edit.placeholder_text = "예: temp_mixed_calm"
	_temp_name_edit = LineEdit.new()
	_temp_name_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_temp_name_edit.placeholder_text = "표시명 (예: 침착한)"
	_temp_category_option = OptionButton.new()
	_temp_category_option.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for pair in [["MIXED", "양면 (MIXED)"], ["POSITIVE", "긍정 (POSITIVE)"], ["NEGATIVE", "부정 (NEGATIVE)"], ["VETERAN", "경험 (VETERAN)"]]:
		_temp_category_option.add_item(pair[1])
		_temp_category_option.set_item_metadata(_temp_category_option.item_count - 1, pair[0])
	_temp_origin_option = OptionButton.new()
	_temp_origin_option.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_temp_origin_option.add_item("선천 (INNATE)")
	_temp_origin_option.set_item_metadata(0, "INNATE")
	_temp_origin_option.add_item("후천 (ACQUIRED)")
	_temp_origin_option.set_item_metadata(1, "ACQUIRED")
	_temp_curable_check = CheckBox.new()
	_temp_curable_check.text = "여관 기질 치료 가능 (curable)"
	_temp_incompat_edit = LineEdit.new()
	_temp_incompat_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_temp_incompat_edit.placeholder_text = "예: aggression / tempo / mana_focus / money_attitude"
	_add_labeled_control(g_basic, "기질 ID", _temp_id_edit)
	_add_labeled_control(g_basic, "기질명", _temp_name_edit)
	_add_labeled_control(g_basic, "카테고리", _temp_category_option)
	_add_labeled_control(g_basic, "획득 구분", _temp_origin_option)
	_add_labeled_control(g_basic, "상호배타 그룹", _temp_incompat_edit)
	g_basic.add_child(Label.new())
	g_basic.add_child(_temp_curable_check)
	form_vb.add_child(g_basic)

	var g_txt := GridContainer.new()
	g_txt.columns = 2
	g_txt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	g_txt.add_theme_constant_override("h_separation", 8)
	g_txt.add_theme_constant_override("v_separation", 6)
	_temp_summary_edit = LineEdit.new()
	_temp_summary_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_temp_summary_edit.placeholder_text = "예: AD/AP +14%, DEF -10%"
	_temp_hint_edit = LineEdit.new()
	_temp_hint_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_temp_hint_edit.placeholder_text = "(선택) 경험 기질 해금 조건 설명"
	_add_labeled_control(g_txt, "효과 요약(UI):", _temp_summary_edit)
	_add_labeled_control(g_txt, "해금 조건 안내:", _temp_hint_edit)
	form_vb.add_child(g_txt)

	var st_hdr := Label.new()
	st_hdr.text = "스탯 보정치 (0은 저장 시 제외 · 비율 필드는 0.10 = +10%):"
	st_hdr.modulate = AssetManager.COL_TEXT_GOLD
	form_vb.add_child(st_hdr)

	var g_stats := GridContainer.new()
	g_stats.columns = 6
	g_stats.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	g_stats.add_theme_constant_override("h_separation", 8)
	g_stats.add_theme_constant_override("v_separation", 6)
	_temp_stat_spins.clear()
	for sdef in TEMPERAMENT_STAT_DEFS:
		var skey: String = str(sdef[0])
		var slbl: String = str(sdef[1])
		var sp := _make_spin(float(sdef[2]), float(sdef[3]), float(sdef[4]), 0.0)
		_temp_stat_spins[skey] = sp
		_add_labeled_control(g_stats, slbl, sp)
	form_vb.add_child(g_stats)

	var btn_hb := HBoxContainer.new()
	btn_hb.add_theme_constant_override("separation", 8)
	var new_btn := Button.new()
	new_btn.text = "새 기질"
	AssetManager.style_cta_button(new_btn, "slate", 6)
	new_btn.pressed.connect(_clear_temperament_form)
	var save_btn := Button.new()
	save_btn.text = "JSON 파일로 저장 (temperaments.json)"
	save_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	AssetManager.style_cta_button(save_btn, "gold", 6)
	save_btn.pressed.connect(_on_temperament_save_pressed)
	_temp_delete_button = Button.new()
	_temp_delete_button.text = "삭제"
	_temp_delete_button.disabled = true
	AssetManager.style_cta_button(_temp_delete_button, "crimson", 6)
	_temp_delete_button.pressed.connect(_on_temperament_delete_pressed)
	btn_hb.add_child(new_btn)
	btn_hb.add_child(save_btn)
	btn_hb.add_child(_temp_delete_button)
	right_vb.add_child(btn_hb)

	_temp_status_label = Label.new()
	_temp_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_temp_status_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_vb.add_child(_temp_status_label)

	tab_ctrl.add_child(tab)


func _on_temperament_selected(index: int) -> void:
	if _temp_list == null or index < 0 or index >= _temp_list.item_count:
		return
	var tid: String = str(_temp_list.get_item_metadata(index))
	var t: Dictionary = DataManager.get_temperament(tid)
	if t.is_empty():
		return
	_selected_temperament_id = tid
	_temp_id_label.text = "기질 ID: %s (data/temperaments.json)" % tid
	_temp_id_edit.text = tid
	_temp_id_edit.editable = false
	_temp_name_edit.text = str(t.get("name", ""))
	_select_option_by_meta(_temp_category_option, str(t.get("category", "MIXED")))
	_select_option_by_meta(_temp_origin_option, str(t.get("origin_type", "INNATE")))
	_temp_curable_check.button_pressed = bool(t.get("curable", false))
	_temp_incompat_edit.text = str(t.get("incompatible_group", ""))
	_temp_summary_edit.text = str(t.get("summary", ""))
	_temp_hint_edit.text = str(t.get("unlock_hint", ""))
	var st: Dictionary = t.get("stats", {})
	for skey in _temp_stat_spins:
		(_temp_stat_spins[skey] as SpinBox).value = float(st.get(skey, 0.0))
	_temp_delete_button.disabled = false
	_set_editor_status(_temp_status_label, "")


func _clear_temperament_form() -> void:
	_selected_temperament_id = ""
	if _temp_list != null:
		_temp_list.deselect_all()
	_temp_id_label.text = "기질 ID: (새 기질로 저장됨)"
	_temp_id_edit.text = ""
	_temp_id_edit.editable = true
	_temp_name_edit.text = ""
	_temp_category_option.select(0)
	_temp_origin_option.select(0)
	_temp_curable_check.button_pressed = false
	_temp_incompat_edit.text = ""
	_temp_summary_edit.text = ""
	_temp_hint_edit.text = ""
	for skey in _temp_stat_spins:
		(_temp_stat_spins[skey] as SpinBox).value = 0.0
	_temp_delete_button.disabled = true
	_set_editor_status(_temp_status_label, "새 기질 작성 모드입니다.")


func _on_temperament_save_pressed() -> void:
	var t_name: String = _temp_name_edit.text.strip_edges()
	if t_name.is_empty():
		_set_editor_status(_temp_status_label, "오류: 기질명을 입력해 주세요.", false)
		return
	var stats_out: Dictionary = {}
	for skey in _temp_stat_spins:
		var v: float = snappedf((_temp_stat_spins[skey] as SpinBox).value, 0.001)
		if absf(v) > 0.0001:
			stats_out[skey] = v
	var payload: Dictionary = {
		"id": _temp_id_edit.text.strip_edges(),
		"name": t_name,
		"category": _get_selected_dropdown_skill_id(_temp_category_option),
		"origin_type": _get_selected_dropdown_skill_id(_temp_origin_option),
		"curable": _temp_curable_check.button_pressed,
		"incompatible_group": _temp_incompat_edit.text.strip_edges(),
		"summary": _temp_summary_edit.text.strip_edges(),
		"unlock_hint": _temp_hint_edit.text.strip_edges(),
		"stats": stats_out,
	}
	var saved_id: String = DataManager.save_temperament(payload, _selected_temperament_id)
	if saved_id.is_empty():
		_set_editor_status(_temp_status_label, "저장 실패: data/temperaments.json 쓰기 권한을 확인하세요.", false)
		return
	_selected_temperament_id = saved_id
	_temp_id_edit.text = saved_id
	_temp_id_edit.editable = false
	_temp_id_label.text = "기질 ID: %s (data/temperaments.json)" % saved_id
	_temp_delete_button.disabled = false
	_refresh_lists()
	_set_editor_status(_temp_status_label, "저장 완료: %s (%s)" % [DataManager.TEMPERAMENTS_FILE, saved_id])


func _on_temperament_delete_pressed() -> void:
	if _selected_temperament_id.is_empty():
		return
	var target_id: String = _selected_temperament_id
	if DataManager.delete_temperament(target_id):
		_clear_temperament_form()
		_set_editor_status(_temp_status_label, "삭제 완료: %s" % target_id)
	else:
		_set_editor_status(_temp_status_label, "삭제 실패: 기질을 찾을 수 없습니다.", false)


# ==========================================
# 적 편집기 BOSS 전용 boss_config 헬퍼
# ==========================================
func _refresh_enemy_boss_config_visibility() -> void:
	if _enemy_boss_config_panel == null or enemy_tier_option == null:
		return
	var tier_val: String = _get_selected_dropdown_skill_id(enemy_tier_option)
	_enemy_boss_config_panel.visible = (tier_val == "BOSS")


func _apply_enemy_boss_config_form(raw_cfg: Variant) -> void:
	if _enemy_boss_config_panel == null:
		return
	var cfg: Dictionary = DataManager.normalize_boss_config(raw_cfg)
	_enemy_boss_title_edit.text = str(cfg.get("title", ""))
	_enemy_boss_enrage_hp_spin.value = float(cfg.get("enrage_hp_ratio", 0.5))
	_enemy_boss_enrage_atk_spin.value = float(cfg.get("enrage_atk_mult", 1.35))
	_enemy_boss_enrage_spd_spin.value = float(cfg.get("enrage_spd_mult", 1.25))
	_enemy_boss_cc_resist_spin.value = float(cfg.get("cc_resist", 0.50))
	_enemy_boss_pat_cd_spin.value = float(cfg.get("defense_pattern_cooldown", 8.5))
	var pats: Array = cfg.get("defense_patterns", [])
	for pkey in _enemy_boss_pattern_checks:
		var cb: CheckBox = _enemy_boss_pattern_checks[pkey] as CheckBox
		if cb != null:
			cb.button_pressed = pats.has(pkey)


func _collect_enemy_boss_config_form() -> Dictionary:
	var pats: Array[String] = []
	for pkey in DataManager.BOSS_DEFENSE_PATTERNS:
		var cb: CheckBox = _enemy_boss_pattern_checks.get(pkey) as CheckBox
		if cb != null and cb.button_pressed:
			pats.append(pkey)
	return DataManager.normalize_boss_config({
		"title": _enemy_boss_title_edit.text.strip_edges(),
		"enrage_hp_ratio": snappedf(_enemy_boss_enrage_hp_spin.value, 0.01),
		"enrage_atk_mult": snappedf(_enemy_boss_enrage_atk_spin.value, 0.01),
		"enrage_spd_mult": snappedf(_enemy_boss_enrage_spd_spin.value, 0.01),
		"cc_resist": snappedf(_enemy_boss_cc_resist_spin.value, 0.01),
		"defense_pattern_cooldown": snappedf(_enemy_boss_pat_cd_spin.value, 0.1),
		"defense_patterns": pats,
	})


# ==========================================
# 15. 유물(Relics) DB 편집기 (data/relics.json)
# ==========================================
func _build_relic_tab(tab_ctrl: TabContainer) -> void:
	var tab := HBoxContainer.new()
	tab.name = "15. 유물(Relics)"
	tab.add_theme_constant_override("separation", 14)

	# 좌측: 목록 + 검색 + 카테고리·등급 필터 + 생성/복제/삭제 버튼
	var left_vb := VBoxContainer.new()
	left_vb.custom_minimum_size = Vector2(360, 0)
	left_vb.add_theme_constant_override("separation", 8)
	tab.add_child(left_vb)

	var l_title := Label.new()
	l_title.text = "유물 목록 (data/relics.json)"
	left_vb.add_child(l_title)

	var flt_hb := HBoxContainer.new()
	flt_hb.add_theme_constant_override("separation", 6)
	_relic_cat_filter_option = OptionButton.new()
	_relic_cat_filter_option.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_relic_cat_filter_option.add_item("전체 분류")
	_relic_cat_filter_option.set_item_metadata(0, "ALL")
	for c_key in DataManager.RELIC_CATEGORIES:
		_relic_cat_filter_option.add_item(DataManager.get_relic_category_label(c_key))
		_relic_cat_filter_option.set_item_metadata(_relic_cat_filter_option.item_count - 1, c_key)
	_relic_cat_filter_option.item_selected.connect(func(_idx: int) -> void: _refresh_lists())
	flt_hb.add_child(_relic_cat_filter_option)

	_relic_rarity_filter_option = OptionButton.new()
	_relic_rarity_filter_option.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_relic_rarity_filter_option.add_item("전체 등급")
	_relic_rarity_filter_option.set_item_metadata(0, "ALL")
	for r_key in DataManager.RELIC_RARITIES:
		_relic_rarity_filter_option.add_item(DataManager.get_relic_rarity_label(r_key))
		_relic_rarity_filter_option.set_item_metadata(_relic_rarity_filter_option.item_count - 1, r_key)
	_relic_rarity_filter_option.item_selected.connect(func(_idx: int) -> void: _refresh_lists())
	flt_hb.add_child(_relic_rarity_filter_option)
	left_vb.add_child(flt_hb)

	_relic_list = ItemList.new()
	_relic_list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_relic_list.item_selected.connect(_on_relic_selected)
	left_vb.add_child(_relic_list)

	var left_btn_hb := HBoxContainer.new()
	left_btn_hb.add_theme_constant_override("separation", 6)
	var new_btn := Button.new()
	new_btn.text = "+ 새 유물"
	new_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	AssetManager.style_cta_button(new_btn, "slate", 6)
	new_btn.pressed.connect(_clear_relic_form)
	var dup_btn := Button.new()
	dup_btn.text = "복제"
	dup_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	AssetManager.style_cta_button(dup_btn, "gold", 6)
	dup_btn.pressed.connect(_on_relic_duplicate_pressed)
	_relic_delete_button = Button.new()
	_relic_delete_button.text = "삭제"
	_relic_delete_button.disabled = true
	_relic_delete_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	AssetManager.style_cta_button(_relic_delete_button, "crimson", 6)
	_relic_delete_button.pressed.connect(_on_relic_delete_requested)
	left_btn_hb.add_child(new_btn)
	left_btn_hb.add_child(dup_btn)
	left_btn_hb.add_child(_relic_delete_button)
	left_vb.add_child(left_btn_hb)

	# 우측: 스크롤 폼 + 저장 버튼
	var right_vb := VBoxContainer.new()
	right_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_vb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right_vb.add_theme_constant_override("separation", 8)
	tab.add_child(right_vb)

	_relic_id_label = Label.new()
	_relic_id_label.text = "유물 ID: (새 유물로 저장됨)"
	right_vb.add_child(_relic_id_label)

	var scroll := ScrollContainer.new()
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = false
	right_vb.add_child(scroll)

	var form_vb := VBoxContainer.new()
	form_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	form_vb.add_theme_constant_override("separation", 10)
	scroll.add_child(form_vb)

	# 1) 기본 필드 그리드
	var g_basic := GridContainer.new()
	g_basic.columns = 4
	g_basic.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	g_basic.add_theme_constant_override("h_separation", 8)
	g_basic.add_theme_constant_override("v_separation", 6)
	_relic_id_edit = LineEdit.new()
	_relic_id_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_relic_id_edit.placeholder_text = "예: relic_stone_keystone (비우면 자동 생성)"
	_relic_name_edit = LineEdit.new()
	_relic_name_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_relic_name_edit.placeholder_text = "유물 표시 이름"
	_relic_rarity_option = OptionButton.new()
	_relic_rarity_option.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for rk in DataManager.RELIC_RARITIES:
		_relic_rarity_option.add_item(DataManager.get_relic_rarity_label(rk))
		_relic_rarity_option.set_item_metadata(_relic_rarity_option.item_count - 1, rk)
	_relic_category_option = OptionButton.new()
	_relic_category_option.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for ck in DataManager.RELIC_CATEGORIES:
		_relic_category_option.add_item(DataManager.get_relic_category_label(ck))
		_relic_category_option.set_item_metadata(_relic_category_option.item_count - 1, ck)
	_relic_category_option.item_selected.connect(func(_idx: int) -> void: _update_relic_icon_preview())
	_add_labeled_control(g_basic, "유물 ID", _relic_id_edit)
	_add_labeled_control(g_basic, "유물 이름", _relic_name_edit)
	_add_labeled_control(g_basic, "등급(rarity)", _relic_rarity_option)
	_add_labeled_control(g_basic, "카테고리", _relic_category_option)
	form_vb.add_child(g_basic)

	# 2) 플래그 + mode_scope 체크박스
	var flag_hb := HBoxContainer.new()
	flag_hb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	flag_hb.add_theme_constant_override("separation", 16)
	_relic_stackable_check = CheckBox.new()
	_relic_stackable_check.text = "중복 획득·중첩 가능 (stackable)"
	_relic_enabled_check = CheckBox.new()
	_relic_enabled_check.text = "드래프트 풀 활성화 (enabled)"
	_relic_enabled_check.button_pressed = true
	flag_hb.add_child(_relic_stackable_check)
	flag_hb.add_child(_relic_enabled_check)
	form_vb.add_child(flag_hb)

	var scope_hb := HBoxContainer.new()
	scope_hb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scope_hb.add_theme_constant_override("separation", 12)
	var scope_lbl := Label.new()
	scope_lbl.text = "적용 모드 (mode_scope):"
	scope_hb.add_child(scope_lbl)
	_relic_mode_scope_checks.clear()
	for sc_key in DataManager.RELIC_MODE_SCOPES:
		var cb := CheckBox.new()
		cb.text = str(DataManager.RELIC_MODE_SCOPE_LABELS.get(sc_key, sc_key))
		cb.button_pressed = (sc_key == "ALL")
		scope_hb.add_child(cb)
		_relic_mode_scope_checks[sc_key] = cb
	form_vb.add_child(scope_hb)

	# 3) 아이콘 경로 + 미리보기
	var icon_hb := HBoxContainer.new()
	icon_hb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	icon_hb.add_theme_constant_override("separation", 8)
	var icon_lbl := Label.new()
	icon_lbl.text = "아이콘(icon_path):"
	icon_hb.add_child(icon_lbl)
	_relic_icon_edit = LineEdit.new()
	_relic_icon_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_relic_icon_edit.placeholder_text = "res://assets/relics/... (비우면 카테고리 기본 엠블럼)"
	_relic_icon_edit.text_changed.connect(func(_t: String) -> void: _update_relic_icon_preview())
	icon_hb.add_child(_relic_icon_edit)
	var pick_icon_btn := Button.new()
	pick_icon_btn.text = "파일 선택"
	AssetManager.style_cta_button(pick_icon_btn, "azure", 5)
	pick_icon_btn.pressed.connect(func() -> void: _open_portrait_file_dialog(_relic_icon_edit, _relic_icon_preview))
	icon_hb.add_child(pick_icon_btn)
	_relic_icon_preview = TextureRect.new()
	_relic_icon_preview.custom_minimum_size = Vector2(36, 36)
	_relic_icon_preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_relic_icon_preview.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon_hb.add_child(_relic_icon_preview)
	form_vb.add_child(icon_hb)

	# 4) 설명
	var desc_lbl := Label.new()
	desc_lbl.text = "유물 설명 (description):"
	form_vb.add_child(desc_lbl)
	_relic_desc_edit = TextEdit.new()
	_relic_desc_edit.custom_minimum_size = Vector2(0, 68)
	_relic_desc_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_relic_desc_edit.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	form_vb.add_child(_relic_desc_edit)

	# 5) effects[] 동적 행 영역
	var eff_hdr_hb := HBoxContainer.new()
	eff_hdr_hb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	eff_hdr_hb.add_theme_constant_override("separation", 8)
	var eff_hdr := Label.new()
	eff_hdr.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	eff_hdr.text = "효과 목록 (effects[] — 비율은 소수 예: 0.20 = +20%, 고정치는 정수 예: 40):"
	eff_hdr.modulate = AssetManager.COL_TEXT_GOLD
	eff_hdr.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	eff_hdr_hb.add_child(eff_hdr)
	var add_eff_btn := Button.new()
	add_eff_btn.text = "+ 효과 행 추가"
	AssetManager.style_cta_button(add_eff_btn, "emerald", 6)
	add_eff_btn.pressed.connect(func() -> void: _add_relic_effect_row({}))
	eff_hdr_hb.add_child(add_eff_btn)
	form_vb.add_child(eff_hdr_hb)

	_relic_effects_vbox = VBoxContainer.new()
	_relic_effects_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_relic_effects_vbox.add_theme_constant_override("separation", 6)
	form_vb.add_child(_relic_effects_vbox)

	var prev_panel := PanelContainer.new()
	prev_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	prev_panel.add_theme_stylebox_override("panel", AssetManager.make_panel_style(Color(0.08, 0.11, 0.17, 0.94), Color(0.40, 0.72, 0.56, 0.8), 6, 1, 8))
	_relic_summary_preview_label = Label.new()
	_relic_summary_preview_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_relic_summary_preview_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_relic_summary_preview_label.modulate = Color(0.68, 0.96, 0.78)
	_relic_summary_preview_label.text = "효과 프리뷰: (효과 행을 추가하세요)"
	prev_panel.add_child(_relic_summary_preview_label)
	form_vb.add_child(prev_panel)

	# 하단 저장 바
	var save_hb := HBoxContainer.new()
	save_hb.add_theme_constant_override("separation", 8)
	var save_btn := Button.new()
	save_btn.text = "JSON 파일로 저장 (data/relics.json) 및 즉시 리로드"
	save_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	save_btn.custom_minimum_size = Vector2(0, 38)
	AssetManager.style_cta_button(save_btn, "gold", 6)
	save_btn.pressed.connect(_on_relic_save_pressed)
	save_hb.add_child(save_btn)
	right_vb.add_child(save_hb)

	_relic_status_label = Label.new()
	_relic_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_relic_status_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_vb.add_child(_relic_status_label)

	_relic_delete_confirm_dialog = ConfirmationDialog.new()
	_relic_delete_confirm_dialog.title = "유물 삭제 확인"
	_relic_delete_confirm_dialog.ok_button_text = "삭제"
	_relic_delete_confirm_dialog.cancel_button_text = "취소"
	_relic_delete_confirm_dialog.confirmed.connect(_on_relic_delete_confirmed)
	add_child(_relic_delete_confirm_dialog)

	tab_ctrl.add_child(tab)


func _update_relic_icon_preview() -> void:
	if _relic_icon_preview == null:
		return
	var cat_id: String = _get_selected_dropdown_skill_id(_relic_category_option) if _relic_category_option != null else "DEFENSE"
	var fallback: Texture2D = AssetManager.get_relic_emblem_texture(cat_id)
	_update_portrait_preview_tex(_relic_icon_edit, _relic_icon_preview, fallback)


func _rebuild_relic_effect_rows(effects: Array) -> void:
	if _relic_effects_vbox == null:
		return
	GlobalData.clear_children(_relic_effects_vbox)
	_relic_effect_rows.clear()
	for raw_e in effects:
		if typeof(raw_e) == TYPE_DICTIONARY:
			_add_relic_effect_row(raw_e as Dictionary)
	_refresh_relic_effects_preview()


func _add_relic_effect_row(eff_data: Dictionary = {}) -> void:
	if _relic_effects_vbox == null:
		return
	var row_panel := PanelContainer.new()
	row_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row_panel.add_theme_stylebox_override("panel", AssetManager.make_panel_style(Color(0.11, 0.13, 0.20, 0.94), Color(0.28, 0.36, 0.50, 0.85), 6, 1, 6))

	var row_vb := VBoxContainer.new()
	row_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row_vb.add_theme_constant_override("separation", 4)
	row_panel.add_child(row_vb)

	var top_hb := HBoxContainer.new()
	top_hb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_hb.add_theme_constant_override("separation", 6)
	row_vb.add_child(top_hb)

	var type_opt := OptionButton.new()
	type_opt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	type_opt.size_flags_stretch_ratio = 2.0
	var effect_keys: Array = DataManager.RELIC_EFFECT_TYPES.keys()
	for ek in effect_keys:
		var info: Dictionary = DataManager.RELIC_EFFECT_TYPES[ek]
		type_opt.add_item("%s (%s)" % [str(info.get("label", ek)), str(ek)])
		type_opt.set_item_metadata(type_opt.item_count - 1, str(ek))
	var init_type: String = str(eff_data.get("type", str(effect_keys[0]) if not effect_keys.is_empty() else ""))
	if not init_type.is_empty():
		var found: bool = false
		for i in range(type_opt.item_count):
			if str(type_opt.get_item_metadata(i)) == init_type:
				type_opt.select(i)
				found = true
				break
		if not found:
			type_opt.add_item("커스텀 (%s)" % init_type)
			type_opt.set_item_metadata(type_opt.item_count - 1, init_type)
			type_opt.select(type_opt.item_count - 1)
	top_hb.add_child(type_opt)

	var val_spin := _make_spin(-999.0, 9999.0, 0.01, float(eff_data.get("value", 0.20)))
	val_spin.size_flags_stretch_ratio = 0.9
	top_hb.add_child(val_spin)

	var target_edit := LineEdit.new()
	target_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	target_edit.size_flags_stretch_ratio = 0.9
	target_edit.placeholder_text = "target (선택)"
	target_edit.text = str(eff_data.get("target", ""))
	top_hb.add_child(target_edit)

	var del_btn := Button.new()
	del_btn.custom_minimum_size = Vector2(32, 30)
	del_btn.text = "✕"
	del_btn.tooltip_text = "이 효과 행 삭제"
	AssetManager.style_cta_button(del_btn, "crimson", 5)
	top_hb.add_child(del_btn)

	var prev_lbl := Label.new()
	prev_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	prev_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	prev_lbl.add_theme_font_size_override("font_size", 12)
	prev_lbl.modulate = Color(0.74, 0.92, 0.82)
	row_vb.add_child(prev_lbl)

	var row_rec: Dictionary = {
		"panel": row_panel,
		"type_opt": type_opt,
		"val_spin": val_spin,
		"target_edit": target_edit,
		"preview_lbl": prev_lbl,
	}
	_relic_effect_rows.append(row_rec)
	_relic_effects_vbox.add_child(row_panel)

	type_opt.item_selected.connect(func(_idx: int) -> void: _refresh_relic_effects_preview())
	val_spin.value_changed.connect(func(_v: float) -> void: _refresh_relic_effects_preview())
	target_edit.text_changed.connect(func(_t: String) -> void: _refresh_relic_effects_preview())
	del_btn.pressed.connect(func() -> void:
		_relic_effect_rows.erase(row_rec)
		if is_instance_valid(row_panel):
			var parent_node: Node = row_panel.get_parent()
			if parent_node != null:
				parent_node.remove_child(row_panel)
			row_panel.queue_free()
		_refresh_relic_effects_preview()
	)
	_refresh_relic_effects_preview()


func _collect_relic_effects_from_form() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for row in _relic_effect_rows:
		var opt: OptionButton = row.get("type_opt") as OptionButton
		var sp: SpinBox = row.get("val_spin") as SpinBox
		var te: LineEdit = row.get("target_edit") as LineEdit
		if opt == null or sp == null:
			continue
		var etype: String = _get_selected_dropdown_skill_id(opt)
		if etype.is_empty():
			continue
		out.append({
			"type": etype,
			"value": snappedf(sp.value, 0.001),
			"target": te.text.strip_edges() if te != null else "",
		})
	return out


func _refresh_relic_effects_preview() -> void:
	var summary_parts: PackedStringArray = []
	for row in _relic_effect_rows:
		var opt: OptionButton = row.get("type_opt") as OptionButton
		var sp: SpinBox = row.get("val_spin") as SpinBox
		var te: LineEdit = row.get("target_edit") as LineEdit
		var pl: Label = row.get("preview_lbl") as Label
		if opt == null or sp == null:
			continue
		var eff_d: Dictionary = {
			"type": _get_selected_dropdown_skill_id(opt),
			"value": snappedf(sp.value, 0.001),
			"target": te.text.strip_edges() if te != null else "",
		}
		var kr: String = DataManager.format_relic_effect_korean(eff_d, 1)
		var tgt_s: String = (" [대상: %s]" % str(eff_d["target"])) if not str(eff_d["target"]).is_empty() else ""
		if pl != null:
			pl.text = "↳ 프리뷰: %s%s" % [kr, tgt_s]
		summary_parts.append(kr)
	if _relic_summary_preview_label != null:
		_relic_summary_preview_label.text = (
			"효과 프리뷰: " + " · ".join(summary_parts)
			if not summary_parts.is_empty()
			else "효과 프리뷰: (효과 행을 추가하세요)"
		)


func _on_relic_selected(index: int) -> void:
	if _relic_list == null or index < 0 or index >= _relic_list.item_count:
		return
	var rid: String = str(_relic_list.get_item_metadata(index))
	var r: Dictionary = DataManager.get_relic(rid)
	if r.is_empty():
		return
	_selected_relic_id = rid
	_relic_id_label.text = "유물 ID: %s (data/relics.json)" % rid
	_relic_id_edit.text = rid
	_relic_id_edit.editable = false
	_relic_name_edit.text = str(r.get("name", ""))
	_select_option_by_meta(_relic_rarity_option, str(r.get("rarity", "COMMON")))
	_select_option_by_meta(_relic_category_option, str(r.get("category", "DEFENSE")))
	var scopes: Array = r.get("mode_scope", ["ALL"])
	for sc_key in _relic_mode_scope_checks:
		var cb: CheckBox = _relic_mode_scope_checks[sc_key] as CheckBox
		if cb != null:
			cb.button_pressed = scopes.has(sc_key)
	_relic_icon_edit.text = str(r.get("icon_path", ""))
	_update_relic_icon_preview()
	_relic_desc_edit.text = str(r.get("description", ""))
	_relic_stackable_check.button_pressed = bool(r.get("stackable", false))
	_relic_enabled_check.button_pressed = bool(r.get("enabled", true))
	_rebuild_relic_effect_rows(r.get("effects", []))
	_relic_delete_button.disabled = false
	_set_editor_status(_relic_status_label, "")


func _clear_relic_form() -> void:
	if _relic_id_label == null:
		return
	_selected_relic_id = ""
	if _relic_list != null:
		_relic_list.deselect_all()
	_relic_id_label.text = "유물 ID: (새 유물로 저장됨)"
	_relic_id_edit.text = ""
	_relic_id_edit.editable = true
	_relic_name_edit.text = ""
	_relic_rarity_option.select(0)
	_relic_category_option.select(0)
	for sc_key in _relic_mode_scope_checks:
		var cb: CheckBox = _relic_mode_scope_checks[sc_key] as CheckBox
		if cb != null:
			cb.button_pressed = (sc_key == "ALL")
	_relic_icon_edit.text = ""
	_update_relic_icon_preview()
	_relic_desc_edit.text = ""
	_relic_stackable_check.button_pressed = false
	_relic_enabled_check.button_pressed = true
	_rebuild_relic_effect_rows([{"type": "wall_max_hp_flat", "value": 30.0, "target": "wall"}])
	_relic_delete_button.disabled = true
	_set_editor_status(_relic_status_label, "새 유물 작성 모드입니다.")


func _on_relic_duplicate_pressed() -> void:
	if _selected_relic_id.is_empty():
		_set_editor_status(_relic_status_label, "복제할 유물을 먼저 선택하세요.", false)
		return
	var orig_id: String = _selected_relic_id
	_selected_relic_id = ""
	if _relic_list != null:
		_relic_list.deselect_all()
	_relic_id_edit.editable = true
	_relic_id_edit.text = orig_id + "_copy"
	_relic_name_edit.text = _relic_name_edit.text.strip_edges() + " (복사본)"
	_relic_id_label.text = "유물 ID: (복제본 - 새 ID로 저장됨)"
	_relic_delete_button.disabled = true
	_set_editor_status(_relic_status_label, "현재 유물을 복제했습니다. 저장하면 새 유물로 등록됩니다.")


func _on_relic_save_pressed() -> void:
	var r_name: String = _relic_name_edit.text.strip_edges()
	if r_name.is_empty():
		_set_editor_status(_relic_status_label, "오류: 유물 이름을 입력해 주세요.", false)
		return
	var scopes: Array[String] = []
	for sc_key in DataManager.RELIC_MODE_SCOPES:
		var cb: CheckBox = _relic_mode_scope_checks.get(sc_key) as CheckBox
		if cb != null and cb.button_pressed:
			scopes.append(sc_key)
	if scopes.is_empty():
		scopes.append("ALL")
	var effs: Array[Dictionary] = _collect_relic_effects_from_form()
	if effs.is_empty():
		_set_editor_status(_relic_status_label, "오류: 최소 1개 이상의 효과 행이 필요합니다.", false)
		return
	var payload: Dictionary = {
		"id": _relic_id_edit.text.strip_edges(),
		"name": r_name,
		"rarity": _get_selected_dropdown_skill_id(_relic_rarity_option),
		"category": _get_selected_dropdown_skill_id(_relic_category_option),
		"mode_scope": scopes,
		"icon_path": _relic_icon_edit.text.strip_edges(),
		"description": _relic_desc_edit.text.strip_edges(),
		"effects": effs,
		"stackable": _relic_stackable_check.button_pressed,
		"enabled": _relic_enabled_check.button_pressed,
	}
	var saved_id: String = DataManager.save_relic(payload, _selected_relic_id)
	if saved_id.is_empty():
		_set_editor_status(_relic_status_label, "저장 실패: data/relics.json 쓰기 권한을 확인하세요.", false)
		return
	_selected_relic_id = saved_id
	_relic_id_edit.text = saved_id
	_relic_id_edit.editable = false
	_relic_id_label.text = "유물 ID: %s (data/relics.json)" % saved_id
	_relic_delete_button.disabled = false
	_refresh_lists()
	_set_editor_status(_relic_status_label, "저장 및 리로드 완료: %s (%s)" % [DataManager.RELICS_FILE, saved_id])


func _on_relic_delete_requested() -> void:
	if _selected_relic_id.is_empty():
		return
	var r: Dictionary = DataManager.get_relic(_selected_relic_id)
	var r_name: String = str(r.get("name", _selected_relic_id))
	_relic_delete_confirm_dialog.dialog_text = "유물 [%s] (%s)을(를) data/relics.json에서 영구 삭제하시겠습니까?" % [r_name, _selected_relic_id]
	_relic_delete_confirm_dialog.popup_centered()


func _on_relic_delete_confirmed() -> void:
	if _selected_relic_id.is_empty():
		return
	var target_id: String = _selected_relic_id
	if DataManager.delete_relic(target_id):
		_clear_relic_form()
		_refresh_lists()
		_set_editor_status(_relic_status_label, "삭제 완료: %s" % target_id)
	else:
		_set_editor_status(_relic_status_label, "삭제 실패: 유물을 찾을 수 없습니다.", false)
