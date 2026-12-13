extends Control
## 메인 타이틀 씬 컨트롤러
## - 모드 선택 허브: [3년차 시나리오 모드 (360일)] vs [1년차 로그라이크 모드 (120일)]
## - 로비 정비소 메타 오버레이: ① 영웅 소환(가챠) · ② 영웅 잠재력 육성 · ③ 로그라이크 원정 덱 편성
## - GEMINI.md UI 4대 철칙 및 DetailInspectOverlay 통합 카드 상호작용 준수

const MAIN_GAME_SCENE_PATH: String = "res://scenes/MainGame.tscn"
const RARITY_SORT_ORDER: Dictionary = {
	"SSR": 4,
	"SR": 3,
	"R": 2,
	"N": 1,
}

# --- 타이틀 허브 ---
@onready var bg_rect: ColorRect = %BgRect
@onready var title_crest: TextureRect = %TitleCrest
@onready var main_menu_panel: Control = %MainMenuPanel
@onready var account_summary_label: Label = %AccountSummaryLabel
@onready var scenario_card_panel: PanelContainer = %ScenarioCardPanel
@onready var scenario_start_button: Button = %ScenarioStartButton
@onready var roguelike_card_panel: PanelContainer = %RoguelikeCardPanel
@onready var roguelike_loadout_summary_label: Label = %RoguelikeLoadoutSummaryLabel
@onready var roguelike_start_button: Button = %RoguelikeStartButton
@onready var lobby_meta_button: Button = %LobbyMetaButton
@onready var continue_slots_button: Button = %ContinueSlotsButton
@onready var settings_button: Button = %SettingsButton

# --- 저장 슬롯 패널 ---
@onready var save_slots_panel: Control = %SaveSlotsPanel
@onready var save_title_label: Label = %SaveTitle
@onready var save_mode_hint_label: Label = %SaveModeHintLabel
@onready var slots_vbox: VBoxContainer = %SlotsVBox
@onready var save_back_button: Button = %SaveBackButton

# --- 환경 설정 패널 ---
@onready var settings_panel: Control = %SettingsPanel
@onready var master_slider: HSlider = %MasterSlider
@onready var master_value_label: Label = %MasterValueLabel
@onready var bgm_slider: HSlider = %BgmSlider
@onready var bgm_value_label: Label = %BgmValueLabel
@onready var sfx_slider: HSlider = %SfxSlider
@onready var sfx_value_label: Label = %SfxValueLabel
@onready var fullscreen_check: CheckButton = %FullscreenCheck
@onready var settings_status_label: Label = %SettingsStatusLabel
@onready var settings_save_button: Button = %SettingsSaveButton
@onready var settings_back_button: Button = %SettingsBackButton

# --- 1년차 로그라이크 출정 전 확인 모달 ---
@onready var roguelike_prep_overlay: Control = %RoguelikePrepOverlay
@onready var roguelike_prep_panel: PanelContainer = %RoguelikePrepPanel
@onready var prep_validation_label: Label = %PrepValidationLabel
@onready var prep_active_run_panel: PanelContainer = %PrepActiveRunPanel
@onready var prep_active_run_label: Label = %PrepActiveRunLabel
@onready var prep_vanguard_hbox: HBoxContainer = %PrepVanguardHBox
@onready var prep_deck_grid: GridContainer = %PrepDeckGrid
@onready var prep_cancel_button: Button = %PrepCancelButton
@onready var prep_edit_deck_button: Button = %PrepEditDeckButton
@onready var prep_continue_button: Button = %PrepContinueButton
@onready var prep_proceed_button: Button = %PrepProceedButton

# --- 로비 정비소 메타 오버레이 (3탭) ---
@onready var lobby_overlay: Control = %LobbyOverlay
@onready var lobby_panel: PanelContainer = %LobbyPanel
@onready var lobby_currency_label: Label = %LobbyCurrencyLabel
@onready var lobby_shards_label: Label = %LobbyShardsLabel
@onready var lobby_collection_label: Label = %LobbyCollectionLabel
@onready var lobby_close_button: Button = %LobbyCloseButton
@onready var lobby_tab_container: TabContainer = %LobbyTabContainer

# 탭 ① 가챠
@onready var gacha_banner_panel: PanelContainer = %GachaBannerPanel
@onready var gacha_info_label: Label = %GachaInfoLabel
@onready var gacha_pity_label: Label = %GachaPityLabel
@onready var gacha_status_label: Label = %GachaStatusLabel
@onready var gacha_roll1_button: Button = %GachaRoll1Button
@onready var gacha_roll10_button: Button = %GachaRoll10Button
@onready var gacha_view_results_button: Button = %GachaViewResultsButton
@onready var gacha_view_codex_button: Button = %GachaViewCodexButton
@onready var gacha_codex_summary_label: Label = %GachaCodexSummaryLabel
@onready var gacha_results_grid: GridContainer = %GachaResultsGrid

# 탭 ② 영웅 잠재력 육성
@onready var potential_filter_hbox: HBoxContainer = %PotentialFilterHBox
@onready var potential_hero_list_vbox: VBoxContainer = %PotentialHeroListVBox
@onready var potential_detail_vbox: VBoxContainer = %PotentialDetailVBox

# 탭 ③ 로그라이크 원정 덱 편성
@onready var vanguard_section_panel: PanelContainer = %VanguardSectionPanel
@onready var vanguard_header_label: Label = %VanguardHeaderLabel
@onready var deck_validation_pill_label: Label = %DeckValidationPillLabel
@onready var deck_auto_fill_button: Button = %DeckAutoFillButton
@onready var deck_clear_button: Button = %DeckClearButton
@onready var deck_role_summary_label: Label = %DeckRoleSummaryLabel
@onready var vanguard_slots_hbox: HBoxContainer = %VanguardSlotsHBox
@onready var deck_pool_section_panel: PanelContainer = %DeckPoolSectionPanel
@onready var deck_pool_header_label: Label = %DeckPoolHeaderLabel
@onready var deck_pool_list_vbox: VBoxContainer = %DeckPoolListVBox
@onready var owned_pool_section_panel: PanelContainer = %OwnedPoolSectionPanel
@onready var owned_pool_header_label: Label = %OwnedPoolHeaderLabel
@onready var owned_deck_candidates_vbox: VBoxContainer = %OwnedDeckCandidatesVBox
@onready var deck_status_label: Label = %DeckStatusLabel

# --- 내부 상태 ---
var _pending_delete_slot: int = -1
var _delete_confirm_dialog: ConfirmationDialog = null
var _roguelike_overwrite_dialog: ConfirmationDialog = null
var _pending_new_game_mode: String = GlobalData.GAME_MODE_SCENARIO
var _slots_opened_for_continue: bool = false
var _return_to_roguelike_prep_after_lobby: bool = false

var _last_gacha_results: Array[Dictionary] = []
var _gacha_show_codex: bool = false
var _potential_rarity_filter: String = "ALL"
var _selected_potential_hero_id: String = ""
var _potential_feedback_text: String = ""
var _potential_feedback_color: Color = Color(0.64, 0.94, 0.76)
var _data_editor_button: Button = null
var _chronicle_button: Button = null
var _chronicle_overlay: ColorRect = null
var _chronicle_summary_label: Label = null
var _chronicle_list_vbox: VBoxContainer = null
var _chronicle_mode_filter: String = "ALL"
var _chronicle_filter_buttons: Dictionary = {}
var _procedural_sfx_check: CheckButton = null
var _camera_shake_check: CheckButton = null
var _sfx_test_button: Button = null
var _deck_clear_confirm_dialog: ConfirmationDialog = null
var _deck_role_filter: String = "ALL"
var _deck_rarity_filter: String = "ALL"
var _deck_search_query: String = ""
var _deck_filter_bar_built: bool = false
var _deck_role_filter_buttons: Dictionary = {}
const DATA_EDITOR_SCENE_PATH: String = "res://scenes/ui/DataEditorScene.tscn"


func _ready() -> void:
	_apply_theme_styles()
	_build_extra_title_nav_buttons()
	_build_extra_settings_controls()
	_connect_signals()
	AssetManager.play_bgm("title")
	_build_delete_confirm_dialog()
	_ensure_selected_potential_hero()
	_refresh_account_banners()
	_show_main_menu()


func _exit_tree() -> void:
	if SaveManager != null:
		if SaveManager.save_slots_updated.is_connected(_refresh_save_slots):
			SaveManager.save_slots_updated.disconnect(_refresh_save_slots)
		if SaveManager.roguelike_run_updated.is_connected(_on_roguelike_run_updated):
			SaveManager.roguelike_run_updated.disconnect(_on_roguelike_run_updated)
	if AccountManager != null:
		if AccountManager.account_data_changed.is_connected(_on_account_data_changed):
			AccountManager.account_data_changed.disconnect(_on_account_data_changed)
		if AccountManager.currency_changed.is_connected(_on_currency_changed):
			AccountManager.currency_changed.disconnect(_on_currency_changed)
		if AccountManager.expedition_deck_changed.is_connected(_on_expedition_deck_changed):
			AccountManager.expedition_deck_changed.disconnect(_on_expedition_deck_changed)


func _unhandled_input(event: InputEvent) -> void:
	if not (event is InputEventKey):
		return
	var ke: InputEventKey = event
	if not ke.pressed or ke.echo or ke.keycode != KEY_ESCAPE:
		return
	if GlobalData.is_detail_popup_visible():
		return
	if _chronicle_overlay != null and _chronicle_overlay.visible:
		_chronicle_overlay.visible = false
		get_viewport().set_input_as_handled()
		return
	if lobby_overlay.visible:
		_on_lobby_close_pressed()
		get_viewport().set_input_as_handled()
	elif roguelike_prep_overlay.visible:
		_show_main_menu()
		get_viewport().set_input_as_handled()
	elif save_slots_panel.visible or settings_panel.visible:
		_show_main_menu()
		get_viewport().set_input_as_handled()


func _apply_theme_styles() -> void:
	AssetManager.apply_backdrop(bg_rect, "title_bg", Color(0.08, 0.11, 0.19), Color(0.04, 0.05, 0.08), 0.03)
	title_crest.texture = AssetManager.get_tower_sprite("base_tower")
	title_crest.modulate = Color(0.98, 0.84, 0.45, 0.95)

	(main_menu_panel as PanelContainer).add_theme_stylebox_override(
		"panel",
		AssetManager.make_panel_style(Color(0.08, 0.10, 0.16, 0.95), AssetManager.COL_BORDER_GOLD, 12, 2, 0)
	)
	scenario_card_panel.add_theme_stylebox_override(
		"panel",
		AssetManager.make_panel_style(Color(0.12, 0.12, 0.18, 0.96), AssetManager.COL_BORDER_GOLD, 10, 1, 0)
	)
	roguelike_card_panel.add_theme_stylebox_override(
		"panel",
		AssetManager.make_panel_style(Color(0.09, 0.14, 0.15, 0.96), Color(0.32, 0.72, 0.50, 0.92), 10, 1, 0)
	)
	(save_slots_panel as PanelContainer).add_theme_stylebox_override(
		"panel",
		AssetManager.make_panel_style(Color(0.08, 0.10, 0.16, 0.96), AssetManager.COL_BORDER_GOLD, 12, 2, 0)
	)
	(settings_panel as PanelContainer).add_theme_stylebox_override(
		"panel",
		AssetManager.make_panel_style(Color(0.08, 0.10, 0.16, 0.96), AssetManager.COL_BORDER_GOLD, 12, 2, 0)
	)
	roguelike_prep_panel.add_theme_stylebox_override(
		"panel",
		AssetManager.make_panel_style(Color(0.08, 0.11, 0.16, 0.98), Color(0.38, 0.82, 0.58, 0.95), 12, 2, 0)
	)
	lobby_panel.add_theme_stylebox_override(
		"panel",
		AssetManager.make_panel_style(Color(0.07, 0.09, 0.14, 0.98), AssetManager.COL_BORDER_GOLD, 12, 2, 0)
	)
	gacha_banner_panel.add_theme_stylebox_override(
		"panel",
		AssetManager.make_panel_style(Color(0.11, 0.13, 0.21, 0.96), AssetManager.COL_BORDER_GOLD, 8, 1, 0)
	)
	prep_active_run_panel.add_theme_stylebox_override(
		"panel",
		AssetManager.make_panel_style(Color(0.08, 0.16, 0.22, 0.96), Color(0.42, 0.80, 0.98, 0.90), 8, 1, 0)
	)
	vanguard_section_panel.add_theme_stylebox_override(
		"panel",
		AssetManager.make_panel_style(Color(0.10, 0.12, 0.19, 0.96), AssetManager.COL_BORDER_GOLD, 8, 1, 0)
	)
	deck_pool_section_panel.add_theme_stylebox_override(
		"panel",
		AssetManager.make_panel_style(Color(0.09, 0.11, 0.17, 0.96), Color(0.35, 0.58, 0.85, 0.85), 8, 1, 0)
	)
	owned_pool_section_panel.add_theme_stylebox_override(
		"panel",
		AssetManager.make_panel_style(Color(0.09, 0.11, 0.16, 0.96), AssetManager.COL_BORDER, 8, 1, 0)
	)

	AssetManager.style_cta_button(scenario_start_button, "gold", 8)
	AssetManager.style_cta_button(roguelike_start_button, "emerald", 8)
	AssetManager.style_cta_button(lobby_meta_button, "azure", 8)
	AssetManager.style_cta_button(continue_slots_button, "slate", 8)
	AssetManager.style_cta_button(settings_button, "slate", 8)
	AssetManager.style_cta_button(save_back_button, "slate", 7)
	AssetManager.style_cta_button(settings_save_button, "emerald", 7)
	AssetManager.style_cta_button(settings_back_button, "slate", 7)
	AssetManager.style_cta_button(prep_cancel_button, "slate", 7)
	AssetManager.style_cta_button(prep_edit_deck_button, "azure", 7)
	AssetManager.style_cta_button(prep_continue_button, "emerald", 7)
	AssetManager.style_cta_button(prep_proceed_button, "gold", 7)
	AssetManager.style_cta_button(lobby_close_button, "slate", 7)
	AssetManager.style_cta_button(gacha_roll1_button, "azure", 8)
	AssetManager.style_cta_button(gacha_roll10_button, "gold", 8)
	AssetManager.style_cta_button(deck_auto_fill_button, "emerald", 6)
	AssetManager.style_cta_button(deck_clear_button, "crimson", 6)


func _connect_signals() -> void:
	scenario_start_button.pressed.connect(_on_scenario_start_pressed)
	roguelike_start_button.pressed.connect(_on_roguelike_start_pressed)
	lobby_meta_button.pressed.connect(_on_lobby_meta_pressed)
	continue_slots_button.pressed.connect(_on_continue_slots_pressed)
	settings_button.pressed.connect(_on_settings_pressed)

	save_back_button.pressed.connect(_show_main_menu)
	settings_back_button.pressed.connect(_show_main_menu)
	settings_save_button.pressed.connect(_on_settings_save_pressed)

	prep_cancel_button.pressed.connect(_show_main_menu)
	prep_edit_deck_button.pressed.connect(_on_prep_edit_deck_pressed)
	prep_continue_button.pressed.connect(_on_prep_continue_pressed)
	prep_proceed_button.pressed.connect(_on_prep_proceed_pressed)

	lobby_close_button.pressed.connect(_on_lobby_close_pressed)
	lobby_tab_container.tab_changed.connect(_on_lobby_tab_changed)
	gacha_roll1_button.pressed.connect(_on_gacha_roll_pressed.bind(1))
	gacha_roll10_button.pressed.connect(_on_gacha_roll_pressed.bind(10))
	gacha_view_results_button.pressed.connect(_on_gacha_view_mode_changed.bind(false))
	gacha_view_codex_button.pressed.connect(_on_gacha_view_mode_changed.bind(true))
	deck_auto_fill_button.pressed.connect(_on_deck_auto_fill_pressed)
	deck_clear_button.pressed.connect(_on_deck_clear_pressed)

	master_slider.value_changed.connect(func(v: float) -> void: master_value_label.text = "%d%%" % roundi(v * 100.0))
	bgm_slider.value_changed.connect(func(v: float) -> void: bgm_value_label.text = "%d%%" % roundi(v * 100.0))
	sfx_slider.value_changed.connect(func(v: float) -> void: sfx_value_label.text = "%d%%" % roundi(v * 100.0))

	SaveManager.save_slots_updated.connect(_refresh_save_slots)
	SaveManager.roguelike_run_updated.connect(_on_roguelike_run_updated)
	if AccountManager != null:
		AccountManager.account_data_changed.connect(_on_account_data_changed)
		AccountManager.currency_changed.connect(_on_currency_changed)
		AccountManager.expedition_deck_changed.connect(_on_expedition_deck_changed)


func _build_delete_confirm_dialog() -> void:
	_delete_confirm_dialog = ConfirmationDialog.new()
	_delete_confirm_dialog.title = "시나리오 저장 슬롯 삭제 확인"
	_delete_confirm_dialog.ok_button_text = "삭제"
	_delete_confirm_dialog.cancel_button_text = "취소"
	_delete_confirm_dialog.confirmed.connect(_on_confirm_delete_slot)
	add_child(_delete_confirm_dialog)

	_roguelike_overwrite_dialog = ConfirmationDialog.new()
	_roguelike_overwrite_dialog.title = "진행 중인 로그라이크 원정 덮어쓰기"
	_roguelike_overwrite_dialog.ok_button_text = "덮어쓰고 새 원정 출정"
	_roguelike_overwrite_dialog.cancel_button_text = "취소"
	_roguelike_overwrite_dialog.confirmed.connect(_on_confirm_overwrite_roguelike)
	add_child(_roguelike_overwrite_dialog)

	_deck_clear_confirm_dialog = ConfirmationDialog.new()
	_deck_clear_confirm_dialog.title = "원정 덱 전체 해제 확인"
	_deck_clear_confirm_dialog.ok_button_text = "전체 해제"
	_deck_clear_confirm_dialog.cancel_button_text = "취소"
	_deck_clear_confirm_dialog.confirmed.connect(_on_confirm_deck_clear)
	add_child(_deck_clear_confirm_dialog)


func _build_extra_title_nav_buttons() -> void:
	if settings_button == null:
		return
	var btn_parent: Node = settings_button.get_parent()
	if not (btn_parent is BoxContainer):
		return
	if _chronicle_button == null:
		_chronicle_button = Button.new()
		_chronicle_button.name = "ChronicleButton"
		_chronicle_button.custom_minimum_size = Vector2(126, 50)
		_chronicle_button.add_theme_font_size_override("font_size", 15)
		_chronicle_button.text = "📜 연대기"
		_chronicle_button.tooltip_text = "지금까지 도전한 3년차 시나리오 및 1년차 로그라이크 회차 전적을 열람합니다."
		AssetManager.style_cta_button(_chronicle_button, "azure", 8)
		_chronicle_button.pressed.connect(_on_chronicle_pressed)
		btn_parent.add_child(_chronicle_button)
		btn_parent.move_child(_chronicle_button, continue_slots_button.get_index() + 1)

	if _data_editor_button == null:
		_data_editor_button = Button.new()
		_data_editor_button.name = "DataEditorButton"
		_data_editor_button.custom_minimum_size = Vector2(126, 50)
		_data_editor_button.add_theme_font_size_override("font_size", 15)
		_data_editor_button.text = "데이터 에디터"
		_data_editor_button.tooltip_text = "영웅·스킬·장비·던전·스토리 JSON 데이터 편집기를 엽니다."
		AssetManager.style_cta_button(_data_editor_button, "slate", 8)
		_data_editor_button.pressed.connect(_on_data_editor_pressed)
		btn_parent.add_child(_data_editor_button)


func _build_extra_settings_controls() -> void:
	if fullscreen_check == null or _procedural_sfx_check != null:
		return
	var vbox: Node = fullscreen_check.get_parent()
	if not (vbox is VBoxContainer):
		return
	var insert_idx: int = fullscreen_check.get_index() + 1

	_procedural_sfx_check = CheckButton.new()
	_procedural_sfx_check.name = "ProceduralSfxCheck"
	_procedural_sfx_check.text = "임시 신스 효과음 폴백 사용 (외부 오디오 파일 없을 때)"
	_procedural_sfx_check.tooltip_text = "data/audio/ 또는 user://mods/audio/에 OGG/WAV 파일이 없으면 외부 파일 우선 재생, 없을 때만 경량 신스음을 재생합니다."
	vbox.add_child(_procedural_sfx_check)
	vbox.move_child(_procedural_sfx_check, insert_idx)
	insert_idx += 1

	_camera_shake_check = CheckButton.new()
	_camera_shake_check.name = "CameraShakeCheck"
	_camera_shake_check.text = "전투 타격감 카메라 쉐이크 연출"
	_camera_shake_check.tooltip_text = "치명타·보스 성벽 강타·성벽 피격 시 화면 흔들림 연출을 켜거나 끕니다."
	vbox.add_child(_camera_shake_check)
	vbox.move_child(_camera_shake_check, insert_idx)
	insert_idx += 1

	var test_row := HBoxContainer.new()
	test_row.name = "SfxTestRow"
	test_row.add_theme_constant_override("separation", 8)
	var hint_lbl := Label.new()
	hint_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hint_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint_lbl.add_theme_font_size_override("font_size", 11)
	hint_lbl.modulate = Color(0.72, 0.78, 0.88)
	hint_lbl.text = "커스텀 효과음 경로: data/audio/<키>.ogg(wav) · user://mods/audio/"
	test_row.add_child(hint_lbl)

	_sfx_test_button = Button.new()
	_sfx_test_button.custom_minimum_size = Vector2(118, 32)
	_sfx_test_button.add_theme_font_size_override("font_size", 12)
	_sfx_test_button.text = "🔊 효과음 테스트"
	AssetManager.style_cta_button(_sfx_test_button, "azure", 6)
	_sfx_test_button.pressed.connect(_on_sfx_test_pressed)
	test_row.add_child(_sfx_test_button)

	vbox.add_child(test_row)
	vbox.move_child(test_row, insert_idx)


func _on_sfx_test_pressed() -> void:
	SaveManager.save_settings(
		master_slider.value,
		bgm_slider.value,
		sfx_slider.value,
		fullscreen_check.button_pressed,
		_procedural_sfx_check.button_pressed if _procedural_sfx_check != null else SaveManager.procedural_sfx_enabled,
		_camera_shake_check.button_pressed if _camera_shake_check != null else SaveManager.camera_shake_enabled
	)
	var sm: Node = get_node_or_null("/root/SoundManager")
	if sm != null and sm.has_method("play_sfx"):
		sm.call("play_sfx", "ui_click")
	settings_status_label.text = "현재 볼륨/신스 설정으로 효과음(ui_click)을 테스트 재생했습니다."


func _on_data_editor_pressed() -> void:
	GlobalData.hide_detail_popup()
	get_tree().change_scene_to_file(DATA_EDITOR_SCENE_PATH)


# ==========================================
# 화면 전환 & 계정 요약 배너
# ==========================================
func _show_main_menu() -> void:
	main_menu_panel.visible = true
	save_slots_panel.visible = false
	settings_panel.visible = false
	roguelike_prep_overlay.visible = false
	lobby_overlay.visible = false
	_return_to_roguelike_prep_after_lobby = false
	_refresh_account_banners()


func _refresh_account_banners() -> void:
	if AccountManager == null:
		return
	var summary: Dictionary = AccountManager.get_account_summary()
	var cur: int = int(summary.get("gacha_currency", 0))
	var shards: int = int(summary.get("upgrade_shards", 0))
	var unlocked: int = int(summary.get("unlocked_count", 0))
	var total_h: int = int(summary.get("total_hero_count", 0))
	var deck_cnt: int = int(summary.get("deck_pool_count", 0))
	var deck_max: int = int(summary.get("max_deck_pool", 12))
	var van_cnt: int = int(summary.get("vanguard_count", 0))
	var van_max: int = int(summary.get("max_vanguard", 3))

	var pity_cur: int = int(summary.get("gacha_pity_counter", 0))
	var pity_rem: int = int(summary.get("ssr_pity_remaining", AccountManager.GACHA_SSR_PITY_LIMIT))
	var pity_lim: int = int(summary.get("ssr_pity_limit", AccountManager.GACHA_SSR_PITY_LIMIT))

	account_summary_label.text = "💎 소환석 %d  |  🧩 영웅 조각 %d  |  ★ 보유 영웅 %d / %d  |  원정 덱 %d/%d (선발대 %d/%d)" % [
		cur, shards, unlocked, total_h, deck_cnt, deck_max, van_cnt, van_max
	]
	if SaveManager != null and SaveManager.has_roguelike_run():
		var r_sum: Dictionary = SaveManager.get_roguelike_run_summary()
		var r_season: String = TimeManager.get_season_name(int(r_sum.get("season", 0)) as TimeManager.Season)
		roguelike_loadout_summary_label.text = "▶ 진행 중 원정: %s %d일 (%d/120일)  |  편성: 선발대 %d/%d · 덱 풀 %d/%d" % [
			r_season, int(r_sum.get("day_of_month", 1)), int(r_sum.get("total_day", 1)),
			van_cnt, van_max, deck_cnt, deck_max
		]
	else:
		roguelike_loadout_summary_label.text = "현재 편성: 초기 선발대 %d/%d명  ·  원정 덱 풀 %d/%d명 (전용 단일 슬롯)" % [
			van_cnt, van_max, deck_cnt, deck_max
		]

	lobby_currency_label.text = "💎 소환석: %d" % cur
	lobby_shards_label.text = "🧩 영웅 조각: %d" % shards
	lobby_collection_label.text = "★ 영웅: %d / %d" % [unlocked, total_h]

	gacha_pity_label.text = "✦ SSR 확정 천장: %d회 남음 (누적 %d / %d)" % [pity_rem, pity_cur, pity_lim]
	gacha_pity_label.add_theme_color_override(
		"font_color",
		Color(1.0, 0.72, 0.25) if pity_rem <= 10 else Color(1.0, 0.88, 0.50)
	)
	_refresh_codex_summary_label()

	gacha_roll1_button.disabled = not AccountManager.can_afford_gacha(1)
	gacha_roll10_button.disabled = not AccountManager.can_afford_gacha(10)


func _on_roguelike_run_updated() -> void:
	_refresh_account_banners()
	if roguelike_prep_overlay.visible:
		_refresh_roguelike_prep_modal()


func _refresh_codex_summary_label() -> void:
	if AccountManager == null:
		return
	var summary: Dictionary = AccountManager.get_account_summary()
	var unlocked: int = int(summary.get("unlocked_count", 0))
	var total_h: int = maxi(1, int(summary.get("total_hero_count", 0)))
	var pct: int = roundi(float(unlocked) / float(total_h) * 100.0)
	var by_r: Dictionary = AccountManager.get_collection_stats_by_rarity()
	var ssr_d: Dictionary = by_r.get("SSR", {"owned": 0, "total": 0})
	var sr_d: Dictionary = by_r.get("SR", {"owned": 0, "total": 0})
	gacha_codex_summary_label.text = "네임드 도감 보유율: %d / %d명 (%d%%)  |  SSR %d/%d · 태생 SR %d/%d   (N·R 병종 원형은 원정 덱 상시 편성 가능)" % [
		unlocked, total_h, pct,
		int(ssr_d["owned"]), int(ssr_d["total"]),
		int(sr_d["owned"]), int(sr_d["total"]),
	]


func _on_account_data_changed() -> void:
	_refresh_account_banners()
	if roguelike_prep_overlay.visible:
		_refresh_roguelike_prep_modal()
	if lobby_overlay.visible:
		_refresh_active_lobby_tab()


func _on_currency_changed(_cur: int, _shards: int) -> void:
	_refresh_account_banners()


func _on_expedition_deck_changed(_deck: Array, _vanguard: Array) -> void:
	_refresh_account_banners()
	if roguelike_prep_overlay.visible:
		_refresh_roguelike_prep_modal()


# ==========================================
# 타이틀 모드 선택 (3년차 시나리오 vs 1년차 로그라이크)
# ==========================================
func _on_scenario_start_pressed() -> void:
	_pending_new_game_mode = GlobalData.GAME_MODE_SCENARIO
	_slots_opened_for_continue = false
	_open_save_slots_panel()


func _on_roguelike_start_pressed() -> void:
	_pending_new_game_mode = GlobalData.GAME_MODE_ROGUELIKE
	_slots_opened_for_continue = false
	main_menu_panel.visible = true
	save_slots_panel.visible = false
	settings_panel.visible = false
	lobby_overlay.visible = false
	roguelike_prep_overlay.visible = true
	_refresh_roguelike_prep_modal()


func _on_continue_slots_pressed() -> void:
	_pending_new_game_mode = GlobalData.GAME_MODE_SCENARIO
	_slots_opened_for_continue = true
	_open_save_slots_panel()


func _open_save_slots_panel() -> void:
	main_menu_panel.visible = false
	save_slots_panel.visible = true
	settings_panel.visible = false
	roguelike_prep_overlay.visible = false
	lobby_overlay.visible = false
	if _chronicle_overlay != null:
		_chronicle_overlay.visible = false
	_pending_new_game_mode = GlobalData.GAME_MODE_SCENARIO
	save_title_label.text = "3년차 시나리오 (360일) · 저장 슬롯 (수동 3개 + 자동저장 1개)"
	save_mode_hint_label.text = "자동저장 슬롯과 수동 슬롯 1~3이 분리 관리됩니다. (1년차 로그라이크는 전용 단일 런 파일로 별도 보존)"
	_refresh_save_slots()


func _on_settings_pressed() -> void:
	main_menu_panel.visible = false
	save_slots_panel.visible = false
	settings_panel.visible = true
	roguelike_prep_overlay.visible = false
	lobby_overlay.visible = false
	_load_settings_to_ui()


# ==========================================
# 1년차 로그라이크 출정 전 원정 덱 / 선발대 확인 모달
# ==========================================
func _refresh_roguelike_prep_modal() -> void:
	GlobalData.clear_children(prep_vanguard_hbox)
	GlobalData.clear_children(prep_deck_grid)
	if AccountManager == null:
		return

	var validation: Dictionary = AccountManager.validate_expedition_loadout()
	var is_valid: bool = bool(validation.get("valid", false))
	var deck_ids: Array[String] = AccountManager.get_expedition_deck_pool()
	var vanguard_ids: Array[String] = AccountManager.get_expedition_vanguard()

	if is_valid:
		prep_validation_label.text = "✓ 출정 가능: 초기 선발대 %d/%d명 · 원정 덱 풀 %d/%d명 (카드 우클릭/ⓘ로 상세 정보 확인)" % [
			vanguard_ids.size(), AccountManager.MAX_EXPEDITION_VANGUARD,
			deck_ids.size(), AccountManager.MAX_EXPEDITION_DECK_POOL,
		]
		prep_validation_label.modulate = Color(0.58, 0.96, 0.74)
	else:
		var errs: Array = validation.get("errors", [])
		var err_parts: PackedStringArray = []
		for e in errs:
			err_parts.append(str(e))
		prep_validation_label.text = "⚠ 편성 확인 필요: %s" % " / ".join(err_parts)
		prep_validation_label.modulate = Color(1.0, 0.56, 0.50)

	prep_proceed_button.disabled = not is_valid

	# 진행 중인 로그라이크 단일 런(user://roguelike_run.json) 상태 표시
	var has_active_run: bool = (SaveManager != null and SaveManager.has_roguelike_run())
	prep_active_run_panel.visible = has_active_run
	prep_continue_button.visible = has_active_run
	if has_active_run:
		var r_sum: Dictionary = SaveManager.get_roguelike_run_summary()
		var r_season_enum: TimeManager.Season = int(r_sum.get("season", 0)) as TimeManager.Season
		var r_phase_enum: GlobalData.GamePhase = int(r_sum.get("phase", 0)) as GlobalData.GamePhase
		prep_active_run_label.text = (
			"▶ 진행 중인 로그라이크 원정 발견: 1년차 %s %d일 (%d / 120일 · [%s])\n"
			+ "   골드 %d | 식량 %d | 자재 %d | 성벽 %d/%d | 영웅 %d명 | 디펜스 승리 %d회  (저장: %s)"
		) % [
			TimeManager.get_season_name(r_season_enum),
			int(r_sum.get("day_of_month", 1)),
			int(r_sum.get("total_day", 1)),
			TimeManager.get_phase_name(r_phase_enum),
			int(r_sum.get("gold", 0)),
			int(r_sum.get("food", 0)),
			int(r_sum.get("materials", 0)),
			int(r_sum.get("wall_hp", 100)),
			int(r_sum.get("wall_max_hp", 100)),
			int(r_sum.get("roster_count", 3)),
			int(r_sum.get("defenses_won", 0)),
			str(r_sum.get("saved_at", "")),
		]
		prep_proceed_button.text = "⚔ 새 원정 출정 (덮어쓰기)"
	else:
		prep_proceed_button.text = "⚔ 새 원정 출정"

	# 초기 선발대 3슬롯
	for i in range(AccountManager.MAX_EXPEDITION_VANGUARD):
		if i < vanguard_ids.size():
			var hid: String = vanguard_ids[i]
			var tpl: Dictionary = DataManager.get_hero_template(hid)
			prep_vanguard_hbox.add_child(_build_compact_hero_badge_card(tpl, hid, true))
		else:
			prep_vanguard_hbox.add_child(_build_empty_vanguard_preview_card(i + 1))

	# 원정 덱 풀 최대 12명
	for hid in deck_ids:
		var tpl: Dictionary = DataManager.get_hero_template(hid)
		var is_van: bool = vanguard_ids.has(hid)
		prep_deck_grid.add_child(_build_compact_hero_badge_card(tpl, hid, is_van))


func _build_compact_hero_badge_card(tpl: Dictionary, hero_id: String, is_vanguard: bool) -> PanelContainer:
	var rarity: String = DataManager.normalize_rarity(tpl.get("rarity", "N"))
	var r_col: Color = DataManager.get_rarity_color(rarity)
	var pot: int = AccountManager.get_hero_potential(hero_id) if AccountManager != null else 0

	var card := PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	card.custom_minimum_size = Vector2(0, 66)
	card.add_theme_stylebox_override(
		"panel",
		AssetManager.make_panel_style(
			Color(0.11, 0.15, 0.21, 0.96) if is_vanguard else Color(0.09, 0.11, 0.17, 0.95),
			AssetManager.COL_BORDER_GOLD if is_vanguard else r_col.darkened(0.25),
			8,
			2 if is_vanguard else 1,
			0
		)
	)

	var margin := MarginContainer.new()
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_theme_constant_override("margin_left", 8)
	margin.add_theme_constant_override("margin_top", 6)
	margin.add_theme_constant_override("margin_right", 8)
	margin.add_theme_constant_override("margin_bottom", 6)
	card.add_child(margin)

	var hbox := HBoxContainer.new()
	hbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hbox.add_theme_constant_override("separation", 8)
	margin.add_child(hbox)

	var portrait := AssetManager.create_hero_portrait(tpl, Vector2(44, 44))
	hbox.add_child(portrait)

	var info := VBoxContainer.new()
	info.mouse_filter = Control.MOUSE_FILTER_IGNORE
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.add_theme_constant_override("separation", 2)
	hbox.add_child(info)

	var title_lbl := Label.new()
	title_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title_lbl.add_theme_font_size_override("font_size", 13)
	title_lbl.add_theme_color_override("font_color", r_col.lerp(Color.WHITE, 0.35))
	var van_tag: String = "★선발 " if is_vanguard else ""
	title_lbl.text = "%s[%s] %s" % [van_tag, rarity, str(tpl.get("name", hero_id))]
	info.add_child(title_lbl)

	var meta_lbl := Label.new()
	meta_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	meta_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	meta_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	meta_lbl.add_theme_font_size_override("font_size", 11)
	meta_lbl.modulate = AssetManager.COL_TEXT_MUTED
	var race_name: String = GlobalData.get_hero_race_name(tpl)
	var elem_badge: String = DataManager.get_element_badge_text(str(tpl.get("element", "FIRE")))
	var pot_txt: String = " · 잠재Lv.%d" % pot if pot > 0 else ""
	meta_lbl.text = "%s · %s%s" % [race_name, elem_badge, pot_txt]
	info.add_child(meta_lbl)

	var inspect_cb := _inspect_hero_template.bind(hero_id)
	hbox.add_child(GlobalData.create_inspect_icon_button(inspect_cb))
	GlobalData.bind_inspect_interaction(card, inspect_cb)
	return card


func _build_empty_vanguard_preview_card(slot_num: int) -> PanelContainer:
	var card := PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.custom_minimum_size = Vector2(0, 66)
	card.add_theme_stylebox_override(
		"panel",
		AssetManager.make_panel_style(Color(0.07, 0.08, 0.12, 0.85), Color(0.28, 0.32, 0.42, 0.6), 8, 1, 8)
	)
	var lbl := Label.new()
	lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl.add_theme_font_size_override("font_size", 12)
	lbl.modulate = AssetManager.COL_TEXT_MUTED
	lbl.text = "선발대 슬롯 #%d (미지정)" % slot_num
	card.add_child(lbl)
	return card


func _on_prep_edit_deck_pressed() -> void:
	_return_to_roguelike_prep_after_lobby = true
	roguelike_prep_overlay.visible = false
	_open_lobby_overlay(2)


func _on_prep_continue_pressed() -> void:
	if SaveManager != null and SaveManager.load_roguelike_run():
		GlobalData.hide_detail_popup()
		get_tree().change_scene_to_file(MAIN_GAME_SCENE_PATH)


func _on_prep_proceed_pressed() -> void:
	if AccountManager != null:
		var v: Dictionary = AccountManager.validate_expedition_loadout()
		if not bool(v.get("valid", false)):
			_refresh_roguelike_prep_modal()
			return
	if SaveManager != null and SaveManager.has_roguelike_run():
		var r_sum: Dictionary = SaveManager.get_roguelike_run_summary()
		if _roguelike_overwrite_dialog != null:
			_roguelike_overwrite_dialog.dialog_text = (
				"진행 중인 1년차 로그라이크 원정(%d / 120일)이 존재합니다.\n"
				+ "기존 로그라이크 진행 데이터를 덮어쓰고 현재 편성으로 새 원정을 시작하시겠습니까?\n\n"
				+ "※ 3년차 시나리오 저장 슬롯(1~3번) 및 계정 영구 데이터는 영향을 받지 않습니다."
			) % int(r_sum.get("total_day", 1))
			_roguelike_overwrite_dialog.popup_centered()
			return
	_start_fresh_roguelike_run()


func _on_confirm_overwrite_roguelike() -> void:
	_start_fresh_roguelike_run()


func _start_fresh_roguelike_run() -> void:
	SaveManager.start_new_roguelike_run()
	GlobalData.hide_detail_popup()
	get_tree().change_scene_to_file(MAIN_GAME_SCENE_PATH)


# ==========================================
# 저장 슬롯 관리 (자동저장 1슬롯 + 수동 3슬롯)
# ==========================================
func _refresh_save_slots() -> void:
	GlobalData.clear_children(slots_vbox)

	var auto_summary: Dictionary = SaveManager.get_autosave_summary()
	slots_vbox.add_child(_build_slot_card(SaveManager.AUTOSAVE_SLOT_ID, auto_summary, true))

	for slot_idx in range(1, SaveManager.MAX_SLOTS + 1):
		var summary: Dictionary = SaveManager.get_slot_summary(slot_idx)
		var card := _build_slot_card(slot_idx, summary, false)
		slots_vbox.add_child(card)


func _build_slot_card(slot_idx: int, summary: Dictionary, is_autosave: bool = false) -> PanelContainer:
	var exists: bool = bool(summary.get("exists", false))
	var slot_mode: String = str(summary.get("game_mode", GlobalData.GAME_MODE_SCENARIO))
	var is_rogue_slot: bool = (slot_mode == GlobalData.GAME_MODE_ROGUELIKE)

	var panel := PanelContainer.new()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	var border_col: Color = AssetManager.COL_BORDER
	if exists:
		if is_autosave:
			border_col = Color(0.42, 0.80, 1.0, 0.95)
		else:
			border_col = Color(0.35, 0.78, 0.56, 0.95) if is_rogue_slot else AssetManager.COL_BORDER_GOLD
	panel.add_theme_stylebox_override(
		"panel",
		AssetManager.make_panel_style(
			Color(0.09, 0.14, 0.22, 0.96) if (exists and is_autosave) else (Color(0.11, 0.14, 0.22, 0.96) if exists else Color(0.08, 0.10, 0.15, 0.90)),
			border_col,
			8,
			2 if (exists and is_autosave) else 1,
			0
		)
	)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 16)
	margin.add_theme_constant_override("margin_top", 10)
	margin.add_theme_constant_override("margin_right", 16)
	margin.add_theme_constant_override("margin_bottom", 10)
	panel.add_child(margin)

	var hbox := HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 14)
	margin.add_child(hbox)

	var badge_lbl := Label.new()
	badge_lbl.custom_minimum_size = Vector2(74, 42)
	badge_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	badge_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	badge_lbl.add_theme_font_size_override("font_size", 13)
	badge_lbl.text = "AUTO" if is_autosave else ("SLOT %d" % slot_idx)
	if exists:
		badge_lbl.modulate = Color(0.56, 0.88, 1.0) if is_autosave else (Color(0.55, 0.96, 0.72) if is_rogue_slot else AssetManager.COL_TEXT_GOLD)
	else:
		badge_lbl.modulate = AssetManager.COL_TEXT_MUTED
	hbox.add_child(badge_lbl)

	var info_vbox := VBoxContainer.new()
	info_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info_vbox.add_theme_constant_override("separation", 4)
	hbox.add_child(info_vbox)

	var title_lbl := Label.new()
	title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title_lbl.add_theme_font_size_override("font_size", 15)

	var detail_lbl := Label.new()
	detail_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	detail_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	detail_lbl.add_theme_font_size_override("font_size", 12)
	detail_lbl.modulate = AssetManager.COL_TEXT_MUTED

	if exists:
		var season_enum: TimeManager.Season = int(summary["season"]) as TimeManager.Season
		var phase_enum: GlobalData.GamePhase = int(summary["phase"]) as GlobalData.GamePhase
		var mode_tag: String = "자동저장 · 3년차 시나리오" if is_autosave else ("1년차 로그라이크" if is_rogue_slot else "3년차 시나리오")
		title_lbl.text = "[%s]  %d년차 %s %d일 (총 %d일차) · [%s]" % [
			mode_tag,
			int(summary.get("year", 1)),
			TimeManager.get_season_name(season_enum),
			int(summary.get("day_of_month", 1)),
			int(summary.get("total_day", 1)),
			TimeManager.get_phase_name(phase_enum),
		]
		title_lbl.modulate = Color(0.84, 0.95, 1.0) if is_autosave else (Color(0.86, 1.0, 0.92) if is_rogue_slot else Color(0.98, 0.94, 0.82))
		var sec_tot: int = int(summary.get("total_sectors", 0))
		var sec_txt: String = "  |  구획 %d/%d" % [int(summary.get("conquered_sectors", 0)), sec_tot] if sec_tot > 0 else ""
		detail_lbl.text = "영웅 %d명  |  유물 %d종%s  |  골드 %d  |  성벽 %d/%d   (저장: %s)" % [
			int(summary.get("roster_count", 0)),
			int(summary.get("relic_count", 0)),
			sec_txt,
			int(summary.get("gold", 0)),
			int(summary.get("wall_hp", 100)),
			int(summary.get("wall_max_hp", 100)),
			str(summary.get("saved_at", "")),
		]
	else:
		if is_autosave:
			title_lbl.text = "자동저장 슬롯 (기록 없음)"
			title_lbl.modulate = AssetManager.COL_TEXT_MUTED
			detail_lbl.text = "3년차 시나리오 일차 정산·보스 방어전 완료 시 자동으로 기록됩니다."
		else:
			title_lbl.text = "비어 있는 시나리오 슬롯"
			title_lbl.modulate = AssetManager.COL_TEXT_MUTED
			detail_lbl.text = "새 회차 생성 가능 · [3년차 시나리오 (360일)] 전용 수동 슬롯"

	info_vbox.add_child(title_lbl)
	info_vbox.add_child(detail_lbl)

	if exists:
		var load_btn := Button.new()
		load_btn.custom_minimum_size = Vector2(108, 42)
		load_btn.text = "불러오기"
		AssetManager.style_cta_button(load_btn, "azure" if is_autosave else "emerald", 7)
		load_btn.pressed.connect(_on_load_slot_pressed.bind(slot_idx))
		hbox.add_child(load_btn)

		var delete_btn := Button.new()
		delete_btn.custom_minimum_size = Vector2(76, 42)
		delete_btn.text = "삭제"
		AssetManager.style_cta_button(delete_btn, "crimson", 7)
		delete_btn.pressed.connect(_on_delete_slot_pressed.bind(slot_idx))
		hbox.add_child(delete_btn)
	elif not is_autosave:
		var new_btn := Button.new()
		new_btn.custom_minimum_size = Vector2(168, 42)
		new_btn.text = "시나리오 시작"
		AssetManager.style_cta_button(new_btn, "gold", 7)
		new_btn.pressed.connect(_on_new_slot_pressed.bind(slot_idx))
		hbox.add_child(new_btn)

	return panel


func _on_load_slot_pressed(slot_idx: int) -> void:
	var loaded: bool = SaveManager.load_autosave() if slot_idx == SaveManager.AUTOSAVE_SLOT_ID else SaveManager.load_from_slot(slot_idx)
	if loaded:
		GlobalData.hide_detail_popup()
		get_tree().change_scene_to_file(MAIN_GAME_SCENE_PATH)


func _on_new_slot_pressed(slot_idx: int) -> void:
	SaveManager.start_new_game_in_slot(slot_idx, GlobalData.GAME_MODE_SCENARIO)
	GlobalData.hide_detail_popup()
	get_tree().change_scene_to_file(MAIN_GAME_SCENE_PATH)


func _on_delete_slot_pressed(slot_idx: int) -> void:
	if _delete_confirm_dialog == null:
		if slot_idx == SaveManager.AUTOSAVE_SLOT_ID:
			SaveManager.delete_autosave()
		else:
			SaveManager.delete_slot(slot_idx)
		return
	_pending_delete_slot = slot_idx
	var slot_name_txt: String = "자동저장 슬롯" if slot_idx == SaveManager.AUTOSAVE_SLOT_ID else ("슬롯 %d" % slot_idx)
	_delete_confirm_dialog.dialog_text = "%s의 저장 데이터를 정말 삭제하시겠습니까?\n(계정 영구 데이터·보유 영웅·잠재력·회차 연대기는 유지됩니다.)" % slot_name_txt
	_delete_confirm_dialog.popup_centered()


func _on_confirm_delete_slot() -> void:
	if _pending_delete_slot == SaveManager.AUTOSAVE_SLOT_ID:
		SaveManager.delete_autosave()
		_pending_delete_slot = -1
	elif _pending_delete_slot > 0:
		SaveManager.delete_slot(_pending_delete_slot)
		_pending_delete_slot = -1


# ==========================================
# 회차 연대기 (전적 기록) 모달
# ==========================================
func _on_chronicle_pressed() -> void:
	var sm: Node = get_node_or_null("/root/SoundManager")
	if sm != null and sm.has_method("play_sfx"):
		sm.call("play_sfx", "ui_click")
	_ensure_chronicle_overlay()
	_refresh_chronicle_overlay()
	_chronicle_overlay.visible = true


func _ensure_chronicle_overlay() -> void:
	if _chronicle_overlay != null:
		return
	_chronicle_overlay = ColorRect.new()
	_chronicle_overlay.name = "RunChronicleOverlay"
	_chronicle_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_chronicle_overlay.color = Color(0.02, 0.03, 0.06, 0.82)
	_chronicle_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	_chronicle_overlay.visible = false
	_chronicle_overlay.z_index = 40
	_chronicle_overlay.gui_input.connect(func(ev: InputEvent) -> void:
		if ev is InputEventMouseButton and (ev as InputEventMouseButton).pressed and (ev as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
			_chronicle_overlay.visible = false
	)
	add_child(_chronicle_overlay)

	var margin_outer := MarginContainer.new()
	margin_outer.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin_outer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin_outer.add_theme_constant_override("margin_left", 72)
	margin_outer.add_theme_constant_override("margin_top", 40)
	margin_outer.add_theme_constant_override("margin_right", 72)
	margin_outer.add_theme_constant_override("margin_bottom", 40)
	_chronicle_overlay.add_child(margin_outer)

	var panel := PanelContainer.new()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	panel.add_theme_stylebox_override(
		"panel",
		AssetManager.make_panel_style(Color(0.07, 0.09, 0.15, 0.98), AssetManager.COL_BORDER_GOLD, 12, 2, 0)
	)
	margin_outer.add_child(panel)

	var inner := MarginContainer.new()
	inner.add_theme_constant_override("margin_left", 22)
	inner.add_theme_constant_override("margin_top", 18)
	inner.add_theme_constant_override("margin_right", 22)
	inner.add_theme_constant_override("margin_bottom", 18)
	panel.add_child(inner)

	var vbox := VBoxContainer.new()
	vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vbox.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vbox.add_theme_constant_override("separation", 10)
	inner.add_child(vbox)

	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 10)
	vbox.add_child(head)

	var title := Label.new()
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.add_theme_font_size_override("font_size", 22)
	title.modulate = AssetManager.COL_TEXT_GOLD
	title.text = "📜 회차 연대기 (원정 · 캠페인 전적 기록)"
	head.add_child(title)

	var close_btn := Button.new()
	close_btn.custom_minimum_size = Vector2(88, 36)
	close_btn.text = "닫기 [ESC]"
	AssetManager.style_cta_button(close_btn, "slate", 6)
	close_btn.pressed.connect(func() -> void: _chronicle_overlay.visible = false)
	head.add_child(close_btn)

	_chronicle_summary_label = Label.new()
	_chronicle_summary_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_chronicle_summary_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_chronicle_summary_label.add_theme_font_size_override("font_size", 13)
	_chronicle_summary_label.modulate = Color(0.84, 0.90, 0.98)
	vbox.add_child(_chronicle_summary_label)

	var filter_row := HBoxContainer.new()
	filter_row.add_theme_constant_override("separation", 8)
	vbox.add_child(filter_row)
	_chronicle_filter_buttons.clear()
	for pair in [["ALL", "전체 기록"], ["SCENARIO", "3년차 시나리오"], ["ROGUELIKE", "1년차 로그라이크"]]:
		var fk: String = str(pair[0])
		var fb := Button.new()
		fb.custom_minimum_size = Vector2(126, 32)
		fb.add_theme_font_size_override("font_size", 12)
		fb.text = str(pair[1])
		fb.pressed.connect(_on_chronicle_filter_pressed.bind(fk))
		filter_row.add_child(fb)
		_chronicle_filter_buttons[fk] = fb

	vbox.add_child(HSeparator.new())

	var scroll := ScrollContainer.new()
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = false
	vbox.add_child(scroll)

	_chronicle_list_vbox = VBoxContainer.new()
	_chronicle_list_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_chronicle_list_vbox.add_theme_constant_override("separation", 8)
	scroll.add_child(_chronicle_list_vbox)


func _on_chronicle_filter_pressed(mode_key: String) -> void:
	_chronicle_mode_filter = mode_key
	_refresh_chronicle_overlay()


func _refresh_chronicle_overlay() -> void:
	if _chronicle_list_vbox == null or AccountManager == null:
		return
	for fk in _chronicle_filter_buttons:
		AssetManager.style_cta_button(_chronicle_filter_buttons[fk], "gold" if fk == _chronicle_mode_filter else "slate", 6)

	var all_entries: Array[Dictionary] = AccountManager.get_run_chronicle("ALL")
	var wins: int = 0
	var max_day: int = 0
	var total_bosses: int = 0
	for e in all_entries:
		if str(e.get("outcome", "")) == "VICTORY":
			wins += 1
		max_day = maxi(max_day, int(e.get("days_reached", 0)))
		total_bosses += int(e.get("bosses_defeated", 0))
	_chronicle_summary_label.text = "총 기록 %d회  |  승리 %d회  |  최장 도달 %d일차  |  누적 보스 격파 %d회" % [
		all_entries.size(), wins, max_day, total_bosses
	]

	GlobalData.clear_children(_chronicle_list_vbox)
	var list: Array[Dictionary] = AccountManager.get_run_chronicle(_chronicle_mode_filter)
	if list.is_empty():
		var empty_lbl := Label.new()
		empty_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		empty_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		empty_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		empty_lbl.add_theme_font_size_override("font_size", 14)
		empty_lbl.modulate = AssetManager.COL_TEXT_MUTED
		empty_lbl.text = "아직 기록된 회차 전적이 없습니다.\n3년차 시나리오 또는 1년차 로그라이크 원정을 마치면 이곳에 연대기가 영구 보존됩니다."
		_chronicle_list_vbox.add_child(empty_lbl)
		return

	for rec in list:
		var is_win: bool = (str(rec.get("outcome", "")) == "VICTORY")
		var is_abandon: bool = (str(rec.get("outcome", "")) == "ABANDON")
		var is_rogue: bool = (str(rec.get("game_mode", "")) == "ROGUELIKE")
		var outcome_kr: String = "★ 승리" if is_win else ("🏳 귀환" if is_abandon else "✕ 패배")
		var rank_s: String = str(rec.get("rank", "-"))
		var rank_tag: String = " · %s랭크" % rank_s if (rank_s != "-" and not rank_s.is_empty()) else ""
		var border_col: Color = AssetManager.COL_BORDER_GOLD if is_win else (Color(0.45, 0.72, 0.96, 0.90) if is_abandon else Color(0.86, 0.36, 0.36, 0.90))

		var card := PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		card.add_theme_stylebox_override(
			"panel",
			AssetManager.make_panel_style(Color(0.10, 0.13, 0.20, 0.96), border_col, 8, 1, 0)
		)
		var cm := MarginContainer.new()
		cm.add_theme_constant_override("margin_left", 14)
		cm.add_theme_constant_override("margin_top", 10)
		cm.add_theme_constant_override("margin_right", 14)
		cm.add_theme_constant_override("margin_bottom", 10)
		card.add_child(cm)

		var cv := VBoxContainer.new()
		cv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cv.add_theme_constant_override("separation", 4)
		cm.add_child(cv)

		var top_lbl := Label.new()
		top_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		top_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		top_lbl.add_theme_font_size_override("font_size", 14)
		top_lbl.modulate = Color(1.0, 0.90, 0.50) if is_win else (Color(0.75, 0.90, 1.0) if is_abandon else Color(1.0, 0.62, 0.56))
		var mode_kr: String = "1년차 로그라이크" if is_rogue else "3년차 시나리오"
		var date_s: String = str(rec.get("date_label", ""))
		var date_part: String = " (%s)" % date_s if not date_s.is_empty() else ""
		top_lbl.text = "[%s]  %s%s  —  도달 %d일차%s   (%s)" % [
			mode_kr, outcome_kr, rank_tag, int(rec.get("days_reached", 1)), date_part, str(rec.get("recorded_at", ""))
		]
		cv.add_child(top_lbl)

		var stats_lbl := Label.new()
		stats_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		stats_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		stats_lbl.add_theme_font_size_override("font_size", 12)
		stats_lbl.modulate = Color(0.86, 0.92, 0.98)
		var sec_tot: int = int(rec.get("total_sectors", 0))
		var sec_str: String = "%d/%d" % [int(rec.get("conquered_sectors", 0)), sec_tot] if sec_tot > 0 else ("%d" % int(rec.get("conquered_sectors", 0)))
		stats_lbl.text = "🔥 보스 격파 %d회  |  🛡 디펜스 승리 %d회  |  🗺 점령 구획 %s  |  🏺 유물 %d종  |  영웅 %d명" % [
			int(rec.get("bosses_defeated", 0)),
			int(rec.get("defenses_won", 0)),
			sec_str,
			int(rec.get("relic_count", 0)),
			int(rec.get("roster_count", 0)),
		]
		cv.add_child(stats_lbl)

		var party_arr: Array = rec.get("party_summary", [])
		var party_str: String = ", ".join(PackedStringArray(party_arr)) if not party_arr.is_empty() else "기록 없음"
		var relic_arr: Array = rec.get("relic_names", [])
		var relic_str: String = ", ".join(PackedStringArray(relic_arr)) if not relic_arr.is_empty() else "없음"
		var detail_lbl := Label.new()
		detail_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		detail_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		detail_lbl.add_theme_font_size_override("font_size", 11)
		detail_lbl.modulate = Color(0.74, 0.80, 0.90)
		detail_lbl.text = "최종 파티: %s\n보유 유물: %s" % [party_str, relic_str]
		cv.add_child(detail_lbl)

		_chronicle_list_vbox.add_child(card)


# ==========================================
# 환경 설정
# ==========================================
func _load_settings_to_ui() -> void:
	master_slider.value = SaveManager.master_volume
	master_value_label.text = "%d%%" % roundi(SaveManager.master_volume * 100.0)
	bgm_slider.value = SaveManager.bgm_volume
	bgm_value_label.text = "%d%%" % roundi(SaveManager.bgm_volume * 100.0)
	sfx_slider.value = SaveManager.sfx_volume
	sfx_value_label.text = "%d%%" % roundi(SaveManager.sfx_volume * 100.0)
	fullscreen_check.button_pressed = SaveManager.fullscreen
	if _procedural_sfx_check != null:
		_procedural_sfx_check.button_pressed = SaveManager.procedural_sfx_enabled
	if _camera_shake_check != null:
		_camera_shake_check.button_pressed = SaveManager.camera_shake_enabled
	settings_status_label.text = ""


func _on_settings_save_pressed() -> void:
	SaveManager.save_settings(
		master_slider.value,
		bgm_slider.value,
		sfx_slider.value,
		fullscreen_check.button_pressed,
		_procedural_sfx_check.button_pressed if _procedural_sfx_check != null else SaveManager.procedural_sfx_enabled,
		_camera_shake_check.button_pressed if _camera_shake_check != null else SaveManager.camera_shake_enabled
	)
	var sm: Node = get_node_or_null("/root/SoundManager")
	if sm != null and sm.has_method("play_sfx"):
		sm.call("play_sfx", "ui_click")
	settings_status_label.text = "설정이 저장 및 적용되었습니다."


# ==========================================
# 로비 정비소 메타 오버레이 (3개 탭)
# ==========================================
func _on_lobby_meta_pressed() -> void:
	_return_to_roguelike_prep_after_lobby = false
	_open_lobby_overlay(0)


func _open_lobby_overlay(tab_index: int = 0) -> void:
	lobby_overlay.visible = true
	lobby_tab_container.current_tab = clampi(tab_index, 0, 2)
	_ensure_selected_potential_hero()
	_refresh_account_banners()
	_refresh_active_lobby_tab()


func _on_lobby_close_pressed() -> void:
	lobby_overlay.visible = false
	_refresh_account_banners()
	if _return_to_roguelike_prep_after_lobby:
		_return_to_roguelike_prep_after_lobby = false
		roguelike_prep_overlay.visible = true
		_refresh_roguelike_prep_modal()


func _on_lobby_tab_changed(_tab_idx: int) -> void:
	_refresh_active_lobby_tab()


func _refresh_active_lobby_tab() -> void:
	match lobby_tab_container.current_tab:
		0:
			_refresh_gacha_tab()
		1:
			_refresh_potential_tab()
		2:
			_refresh_deck_tab()


func _inspect_hero_template(hero_id: String) -> void:
	var tpl: Dictionary = DataManager.get_hero_template(hero_id)
	if tpl.is_empty():
		return
	var preview: Dictionary = tpl.duplicate(true)
	if AccountManager != null:
		var meta_b: Dictionary = AccountManager.get_hero_meta_bonuses(hero_id)
		var pot: int = int(meta_b.get("potential", 0))
		preview["account_potential"] = pot
		preview["account_bonus_trait_id"] = str(meta_b.get("bonus_trait_id", ""))
		if pot > 0:
			var mult: float = float(meta_b.get("stat_multiplier", 1.0))
			preview["max_hp"] = maxi(1, roundi(float(preview.get("max_hp", 50)) * mult))
			preview["ad"] = maxi(1, roundi(float(preview.get("ad", 15)) * mult))
			preview["ap"] = maxi(1, roundi(float(preview.get("ap", 15)) * mult))
			preview["def"] = roundi(float(preview.get("def", 10)) * mult)
			preview["heal_power"] = roundi(float(preview.get("heal_power", 0)) * mult)
		var b_trait: String = str(meta_b.get("bonus_trait_id", ""))
		if not b_trait.is_empty():
			var temps: Array = (preview.get("temperaments", []) as Array).duplicate()
			if not temps.has(b_trait):
				temps.append(b_trait)
			preview["temperaments"] = temps
	GlobalData.show_hero_detail_popup(preview, true)


func _get_sorted_unlocked_hero_templates(rarity_filter: String = "ALL", named_only: bool = false) -> Array[Dictionary]:
	var list: Array[Dictionary] = []
	if AccountManager == null or DataManager == null:
		return list
	var seen_tpl_ids: Dictionary = {}
	for hid in AccountManager.get_unlocked_hero_ids():
		var tpl: Dictionary = DataManager.get_hero_template(hid)
		if tpl.is_empty():
			continue
		var tid: String = str(tpl.get("id", hid))
		if seen_tpl_ids.has(tid):
			continue
		seen_tpl_ids[tid] = true
		if named_only and not DataManager.is_named_collectible_hero(tpl):
			continue
		var r: String = DataManager.normalize_rarity(tpl.get("rarity", "N"))
		if rarity_filter != "ALL" and r != rarity_filter:
			continue
		list.append(tpl)
	list.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var ra: int = int(RARITY_SORT_ORDER.get(DataManager.normalize_rarity(a.get("rarity", "N")), 0))
		var rb: int = int(RARITY_SORT_ORDER.get(DataManager.normalize_rarity(b.get("rarity", "N")), 0))
		if ra != rb:
			return ra > rb
		var na: String = str(a.get("name", ""))
		var nb: String = str(b.get("name", ""))
		if na != nb:
			return na < nb
		return str(a.get("id", "")) < str(b.get("id", ""))
	)
	return list


# ------------------------------------------
# 탭 ① 영웅 소환 (가챠) & 영웅 도감
# ------------------------------------------
func _refresh_gacha_tab() -> void:
	_refresh_account_banners()
	AssetManager.style_cta_button(gacha_view_results_button, "gold" if not _gacha_show_codex else "slate", 6)
	AssetManager.style_cta_button(gacha_view_codex_button, "gold" if _gacha_show_codex else "slate", 6)
	if _gacha_show_codex:
		_refresh_gacha_codex()
	else:
		_refresh_gacha_results()


func _on_gacha_view_mode_changed(show_codex: bool) -> void:
	_gacha_show_codex = show_codex
	_refresh_gacha_tab()


func _on_gacha_roll_pressed(count: int) -> void:
	if AccountManager == null:
		return
	var cost: int = AccountManager.get_gacha_cost(count)
	if not AccountManager.can_afford_gacha(count):
		gacha_status_label.text = "소환석이 부족합니다. (필요: 💎 %d / 보유: 💎 %d)" % [cost, AccountManager.gacha_currency]
		gacha_status_label.modulate = Color(1.0, 0.55, 0.48)
		return

	var rolled: Array[Dictionary] = AccountManager.roll_gacha(count)
	if rolled.is_empty():
		gacha_status_label.text = "소환을 진행할 수 없습니다. 영웅 데이터를 확인해 주세요."
		gacha_status_label.modulate = Color(1.0, 0.55, 0.48)
		return

	_gacha_show_codex = false
	_last_gacha_results = rolled
	var sm_g: Node = get_node_or_null("/root/SoundManager")
	if sm_g != null and sm_g.has_method("play_sfx"):
		sm_g.call("play_sfx", "gacha_open")
	var new_count: int = 0
	var new_arch_count: int = 0
	var dup_count: int = 0
	var voucher_count: int = 0
	var total_shards: int = 0
	var ssr_count: int = 0
	var sr_count: int = 0
	var pity_hit: bool = false
	for res in rolled:
		if bool(res.get("is_voucher", false)):
			voucher_count += 1
			if bool(res.get("is_new", false)):
				new_arch_count += 1
			total_shards += int(res.get("shards_gained", 0))
		elif bool(res.get("is_new", false)):
			new_count += 1
		else:
			dup_count += 1
			total_shards += int(res.get("shards_gained", 0))
		if bool(res.get("pity_ssr", false)):
			pity_hit = true
		var r: String = str(res.get("rarity", "N"))
		if r == "SSR":
			ssr_count += 1
		elif r == "SR":
			sr_count += 1

	var highlight: String = ""
	if pity_hit:
		highlight = "  ✦ 50회 천장 SSR 확정 획득!"
	elif ssr_count > 0:
		highlight = "  ✦ SSR %d명 획득!" % ssr_count
	elif sr_count > 0:
		highlight = "  ★ 태생 SR %d명 획득!" % sr_count

	var arch_new_str: String = " (신규 직종 해금 %d종!)" % new_arch_count if new_arch_count > 0 else ""
	gacha_status_label.text = "%d회 소환 완료! 네임드 신규 %d명 · 직종 징집/추천서 %d장%s · 중복 %d명 (🧩 +%d 조각)%s" % [
		rolled.size(), new_count, voucher_count, arch_new_str, dup_count, total_shards, highlight
	]
	gacha_status_label.modulate = Color(1.0, 0.88, 0.44) if ssr_count > 0 else Color(0.64, 0.94, 0.76)
	_refresh_gacha_tab()


func _refresh_gacha_codex() -> void:
	GlobalData.clear_children(gacha_results_grid)
	if AccountManager == null or DataManager == null:
		return

	var all_tpls: Array[Dictionary] = []
	for tpl in DataManager.heroes:
		var hid: String = str(tpl.get("id", "")).strip_edges()
		if hid.is_empty() or hid == "hero_test123":
			continue
		if not DataManager.is_named_collectible_hero(tpl):
			continue
		all_tpls.append(tpl)

	all_tpls.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var oa: int = 1 if AccountManager.is_hero_unlocked(str(a.get("id", ""))) else 0
		var ob: int = 1 if AccountManager.is_hero_unlocked(str(b.get("id", ""))) else 0
		var ra: int = int(RARITY_SORT_ORDER.get(DataManager.normalize_rarity(a.get("rarity", "N")), 0))
		var rb: int = int(RARITY_SORT_ORDER.get(DataManager.normalize_rarity(b.get("rarity", "N")), 0))
		if ra != rb:
			return ra > rb
		if oa != ob:
			return oa > ob
		return str(a.get("name", "")) < str(b.get("name", ""))
	)

	gacha_results_grid.columns = 4
	for tpl in all_tpls:
		gacha_results_grid.add_child(_build_codex_hero_card(tpl))


func _build_codex_hero_card(tpl: Dictionary) -> PanelContainer:
	var hero_id: String = str(tpl.get("id", ""))
	var rarity: String = DataManager.normalize_rarity(tpl.get("rarity", "N"))
	var r_col: Color = DataManager.get_rarity_color(rarity)
	var unlocked: bool = AccountManager.is_hero_unlocked(hero_id)
	var pot: int = AccountManager.get_hero_potential(hero_id) if unlocked else 0

	var card := PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	card.custom_minimum_size = Vector2(0, 184)
	var bg_col: Color = Color(0.10, 0.12, 0.18, 0.96) if unlocked else Color(0.06, 0.07, 0.10, 0.92)
	var bd_col: Color = r_col if unlocked else Color(0.24, 0.27, 0.34, 0.65)
	card.add_theme_stylebox_override("panel", AssetManager.make_panel_style(bg_col, bd_col, 9, 2 if (unlocked and rarity == "SSR") else 1, 0))

	var margin := MarginContainer.new()
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_theme_constant_override("margin_left", 10)
	margin.add_theme_constant_override("margin_top", 8)
	margin.add_theme_constant_override("margin_right", 10)
	margin.add_theme_constant_override("margin_bottom", 8)
	card.add_child(margin)

	var vbox := VBoxContainer.new()
	vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_theme_constant_override("separation", 5)
	margin.add_child(vbox)

	var top_hbox := HBoxContainer.new()
	top_hbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_hbox.add_theme_constant_override("separation", 6)
	vbox.add_child(top_hbox)

	var r_lbl := Label.new()
	r_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r_lbl.add_theme_font_size_override("font_size", 12)
	r_lbl.add_theme_color_override("font_color", r_col if unlocked else r_col.darkened(0.45))
	r_lbl.text = "[%s]" % rarity
	top_hbox.add_child(r_lbl)

	var st_lbl := Label.new()
	st_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	st_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	st_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	st_lbl.add_theme_font_size_override("font_size", 11)
	if unlocked:
		st_lbl.text = "✓ 잠재Lv.%d" % pot if pot > 0 else "✓ 보유 중"
		st_lbl.add_theme_color_override("font_color", Color(0.58, 0.96, 0.72))
	else:
		st_lbl.text = "🔒 미보유"
		st_lbl.add_theme_color_override("font_color", Color(0.56, 0.60, 0.70))
	top_hbox.add_child(st_lbl)

	var inspect_cb := _inspect_hero_template.bind(hero_id)
	var info_btn := GlobalData.create_inspect_icon_button(inspect_cb)
	info_btn.custom_minimum_size = Vector2(26, 26)
	top_hbox.add_child(info_btn)

	# 초상화 (미보유 시 잠금 실루엣 음영 처리)
	var center_hbox := HBoxContainer.new()
	center_hbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center_hbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_child(center_hbox)

	var portrait := AssetManager.create_hero_portrait(tpl, Vector2(54, 54))
	if not unlocked:
		portrait.modulate = Color(0.14, 0.16, 0.22, 0.92)
	center_hbox.add_child(portrait)

	var name_lbl := Label.new()
	name_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	name_lbl.add_theme_font_size_override("font_size", 13)
	name_lbl.add_theme_color_override("font_color", Color.WHITE if unlocked else Color(0.52, 0.56, 0.64))
	name_lbl.text = str(tpl.get("name", hero_id)) if unlocked else "??? (%s)" % str(tpl.get("name", hero_id))
	vbox.add_child(name_lbl)

	var meta_lbl := Label.new()
	meta_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	meta_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	meta_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	meta_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	meta_lbl.add_theme_font_size_override("font_size", 11)
	meta_lbl.modulate = AssetManager.COL_TEXT_MUTED if unlocked else Color(0.42, 0.46, 0.54)
	meta_lbl.text = "%s · %s · %s" % [
		GlobalData.get_hero_race_name(tpl),
		DataManager.get_element_badge_text(str(tpl.get("element", "FIRE"))),
		str(tpl.get("sub_class", tpl.get("job_class", ""))),
	]
	vbox.add_child(meta_lbl)

	var obtain_lbl := Label.new()
	obtain_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	obtain_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	obtain_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	obtain_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	obtain_lbl.add_theme_font_size_override("font_size", 10)
	var obtain_short: String = DataManager.format_obtain_types_korean(tpl, false)
	if unlocked:
		obtain_lbl.text = "획득: %s" % obtain_short
		obtain_lbl.add_theme_color_override("font_color", Color(0.62, 0.78, 0.94))
	else:
		obtain_lbl.text = "🔒 %s" % obtain_short
		obtain_lbl.add_theme_color_override("font_color", Color(0.95, 0.78, 0.44))
	vbox.add_child(obtain_lbl)

	GlobalData.bind_inspect_interaction(card, inspect_cb, inspect_cb)
	return card


func _refresh_gacha_results() -> void:
	GlobalData.clear_children(gacha_results_grid)

	if _last_gacha_results.is_empty():
		gacha_results_grid.columns = 1
		var empty_panel := PanelContainer.new()
		empty_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		empty_panel.custom_minimum_size = Vector2(0, 180)
		empty_panel.add_theme_stylebox_override(
			"panel",
			AssetManager.make_panel_style(Color(0.08, 0.10, 0.16, 0.85), AssetManager.COL_BORDER, 10, 1, 20)
		)
		var lbl := Label.new()
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lbl.size_flags_vertical = Control.SIZE_EXPAND_FILL
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lbl.add_theme_font_size_override("font_size", 15)
		lbl.modulate = AssetManager.COL_TEXT_MUTED
		lbl.text = "상단의 [1회 소환] 또는 [10회 소환] 버튼을 눌러 영웅을 소환해 보세요.\n신규 영웅은 계정에 영구 해금되며, 중복 영웅은 잠재력 육성 조각으로 자동 변환됩니다."
		empty_panel.add_child(lbl)
		gacha_results_grid.add_child(empty_panel)
		return

	gacha_results_grid.columns = 5
	for entry in _last_gacha_results:
		gacha_results_grid.add_child(_build_gacha_result_card(entry))


func _build_gacha_result_card(entry: Dictionary) -> PanelContainer:
	var hero_id: String = str(entry.get("hero_id", ""))
	var rarity: String = DataManager.normalize_rarity(entry.get("rarity", "N"))
	var r_col: Color = DataManager.get_rarity_color(rarity)
	var is_voucher: bool = bool(entry.get("is_voucher", false))
	var is_new: bool = bool(entry.get("is_new", false))
	var shards: int = int(entry.get("shards_gained", 0))
	var is_guaranteed: bool = bool(entry.get("guaranteed_sr_plus", false))
	var tpl: Dictionary = entry.get("template", DataManager.get_hero_template(hero_id))

	var bg_col: Color = Color(0.10, 0.12, 0.18, 0.96)
	var border_w: int = 1
	match rarity:
		"SSR":
			bg_col = Color(0.20, 0.16, 0.08, 0.98)
			border_w = 2
		"SR":
			bg_col = Color(0.16, 0.11, 0.23, 0.97)
			border_w = 2
		"R":
			bg_col = Color(0.09, 0.14, 0.22, 0.96)
		_:
			bg_col = Color(0.10, 0.11, 0.15, 0.95)

	var card := PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	card.custom_minimum_size = Vector2(0, 178)
	var sb := AssetManager.make_panel_style(bg_col, r_col, 10, border_w, 0)
	if rarity == "SSR":
		sb.shadow_color = Color(1.0, 0.78, 0.22, 0.32)
		sb.shadow_size = 8
	elif rarity == "SR":
		sb.shadow_color = Color(0.76, 0.45, 1.0, 0.24)
		sb.shadow_size = 6
	card.add_theme_stylebox_override("panel", sb)

	var margin := MarginContainer.new()
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_theme_constant_override("margin_left", 10)
	margin.add_theme_constant_override("margin_top", 8)
	margin.add_theme_constant_override("margin_right", 10)
	margin.add_theme_constant_override("margin_bottom", 8)
	card.add_child(margin)

	var vbox := VBoxContainer.new()
	vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vbox.add_theme_constant_override("separation", 6)
	margin.add_child(vbox)

	# 상단 등급 + NEW/조각 배지 + [ⓘ]
	var top_hbox := HBoxContainer.new()
	top_hbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_hbox.add_theme_constant_override("separation", 6)
	vbox.add_child(top_hbox)

	var rarity_lbl := Label.new()
	rarity_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rarity_lbl.add_theme_font_size_override("font_size", 13)
	rarity_lbl.add_theme_color_override("font_color", r_col)
	rarity_lbl.text = "✦ %s" % rarity if rarity == "SSR" else "[%s]" % rarity
	top_hbox.add_child(rarity_lbl)

	var tag_lbl := Label.new()
	tag_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tag_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tag_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	tag_lbl.add_theme_font_size_override("font_size", 12)
	if is_voucher:
		if is_new:
			tag_lbl.text = "★ NEW · 🧩+%d" % shards
			tag_lbl.add_theme_color_override("font_color", Color(0.55, 1.0, 0.68))
		else:
			tag_lbl.text = "🧩 +%d" % shards
			tag_lbl.add_theme_color_override("font_color", Color(0.62, 0.88, 1.0))
	elif is_new:
		tag_lbl.text = "★ NEW!"
		tag_lbl.add_theme_color_override("font_color", Color(0.55, 1.0, 0.68))
	else:
		tag_lbl.text = "🧩 +%d" % shards
		tag_lbl.add_theme_color_override("font_color", Color(0.62, 0.88, 1.0))
	top_hbox.add_child(tag_lbl)

	if is_voucher:
		# N·R 등급: 개별 이름/초상화 대신 세부 직종 배지 + 징집서/추천서 명칭 표시 및 즉시 조각 변환
		var cg_v: String = str(entry.get("class_group", "중장"))
		var role_v: String = str(entry.get("role_category", "전위"))
		var sub_v: String = str(entry.get("sub_class", cg_v)).strip_edges()
		if sub_v.is_empty():
			sub_v = cg_v
		var v_icon: String = str(entry.get("voucher_icon", DataManager.get_class_group_icon(cg_v)))
		var v_title: String = str(entry.get("voucher_title", "[%s] %s 징집서" % [rarity, sub_v]))
		var v_short: String = str(entry.get("voucher_short_title", "%s 추천서" % sub_v))

		var voucher_inspect_cb := func() -> void:
			var cg_info: Dictionary = DataManager.get_class_group_info(cg_v)
			var sub_info: Dictionary = DataManager.get_sub_class_info(sub_v)
			var sub_trait_line: String = ""
			var st_lbl: String = str(sub_info.get("sub_trait_label", "")).strip_edges()
			var st_desc: String = str(sub_info.get("sub_trait_desc", "")).strip_edges()
			if not st_lbl.is_empty():
				sub_trait_line = "• 세부 직종 특성: %s — %s\n" % [st_lbl, st_desc]
			var body: String = (
				"[b][color=#9dd6ff]■ %s 세부 직종 소환 결과[/color][/b]\n"
				+ "• 획득 품목: [b]%s[/b]\n"
				+ "• 세부 직종: [b]%s[/b] (%s · %s)\n"
				+ "%s"
				+ "• 직군 고유 특성: %s — %s\n\n"
				+ "[b][color=#f6d87a]■ 해금 및 조각 변환 안내[/color][/b]\n"
				+ "• 획득한 [%s] %s 세부 직종은 [로그라이크 원정 덱 편성] 보관함에 해금되어 덱 풀·선발대로 직접 편성할 수 있습니다.\n"
				+ "• 인게임 영입/출격 시 해당 세부 직종의 무작위 용병 개체로 생성되며, 소환 보너스로 [color=#7ee0ff][b]영웅 육성 조각 +%d[/b][/color]이 함께 지급됩니다."
			) % [
				rarity,
				v_title,
				sub_v,
				cg_v,
				role_v,
				sub_trait_line,
				str(cg_info.get("trait_name", "")),
				str(cg_info.get("trait_desc", "")),
				rarity,
				sub_v,
				shards,
			]
			GlobalData.show_detail_popup(v_title, "%s (%s) · 육성 조각 자동 변환" % [sub_v, cg_v], body, r_col, rarity)

		var v_info_btn := GlobalData.create_inspect_icon_button(voucher_inspect_cb)
		v_info_btn.custom_minimum_size = Vector2(28, 28)
		top_hbox.add_child(v_info_btn)

		var badge_center := HBoxContainer.new()
		badge_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
		badge_center.alignment = BoxContainer.ALIGNMENT_CENTER
		vbox.add_child(badge_center)

		var badge_box := PanelContainer.new()
		badge_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
		badge_box.custom_minimum_size = Vector2(56, 56)
		badge_box.add_theme_stylebox_override(
			"panel",
			AssetManager.make_panel_style(r_col.darkened(0.76), r_col.darkened(0.15), 12, 2, 0)
		)
		var badge_lbl := Label.new()
		badge_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		badge_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		badge_lbl.size_flags_vertical = Control.SIZE_EXPAND_FILL
		badge_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		badge_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		badge_lbl.add_theme_font_size_override("font_size", 24)
		badge_lbl.add_theme_color_override("font_color", r_col.lerp(Color.WHITE, 0.35))
		badge_lbl.text = v_icon
		badge_box.add_child(badge_lbl)
		badge_center.add_child(badge_box)

		var v_name_lbl := Label.new()
		v_name_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		v_name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		v_name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v_name_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		v_name_lbl.add_theme_font_size_override("font_size", 14)
		v_name_lbl.add_theme_color_override("font_color", r_col.lerp(Color.WHITE, 0.45))
		v_name_lbl.text = v_short
		vbox.add_child(v_name_lbl)

		var v_sub_lbl := Label.new()
		v_sub_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		v_sub_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		v_sub_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v_sub_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		v_sub_lbl.add_theme_font_size_override("font_size", 11)
		v_sub_lbl.modulate = AssetManager.COL_TEXT_MUTED
		v_sub_lbl.text = "%s 계열 · %s" % [cg_v, role_v]
		vbox.add_child(v_sub_lbl)

		var v_foot_lbl := Label.new()
		v_foot_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		v_foot_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		v_foot_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v_foot_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		v_foot_lbl.add_theme_font_size_override("font_size", 11)
		if is_new:
			v_foot_lbl.text = "★ 신규 직종 해금 (덱 편성 가능)"
			v_foot_lbl.add_theme_color_override("font_color", Color(0.55, 1.0, 0.72))
		else:
			v_foot_lbl.text = "육성 조각 +%d 자동 변환" % shards
			v_foot_lbl.add_theme_color_override("font_color", Color(0.68, 0.86, 1.0))
		vbox.add_child(v_foot_lbl)

		GlobalData.bind_inspect_interaction(card, voucher_inspect_cb)
		return card

	var inspect_cb := _inspect_hero_template.bind(hero_id)
	var info_btn := GlobalData.create_inspect_icon_button(inspect_cb)
	info_btn.custom_minimum_size = Vector2(28, 28)
	top_hbox.add_child(info_btn)

	# 중앙 초상화 + 이름
	var center_hbox := HBoxContainer.new()
	center_hbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center_hbox.alignment = BoxContainer.ALIGNMENT_CENTER
	vbox.add_child(center_hbox)
	center_hbox.add_child(AssetManager.create_hero_portrait(tpl, Vector2(56, 56)))

	var name_lbl := Label.new()
	name_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	name_lbl.add_theme_font_size_override("font_size", 14)
	name_lbl.add_theme_color_override("font_color", Color(1.0, 0.96, 0.84) if rarity == "SSR" else Color.WHITE)
	name_lbl.text = str(entry.get("name", hero_id))
	vbox.add_child(name_lbl)

	var sub_lbl := Label.new()
	sub_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sub_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sub_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sub_lbl.add_theme_font_size_override("font_size", 11)
	sub_lbl.modulate = AssetManager.COL_TEXT_MUTED
	var race_name: String = GlobalData.get_hero_race_name(tpl)
	var elem_badge: String = DataManager.get_element_badge_text(str(entry.get("element", "FIRE")))
	var sub_cls: String = str(entry.get("sub_class", ""))
	sub_lbl.text = "%s · %s · %s" % [race_name, elem_badge, sub_cls]
	vbox.add_child(sub_lbl)

	var is_pity_ssr: bool = bool(entry.get("pity_ssr", false))
	var foot_lbl := Label.new()
	foot_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	foot_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	foot_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	foot_lbl.add_theme_font_size_override("font_size", 11)
	if is_pity_ssr:
		foot_lbl.text = "✦ 50회 천장 SSR 확정!"
		foot_lbl.add_theme_color_override("font_color", Color(1.0, 0.84, 0.24))
	elif is_guaranteed:
		foot_lbl.text = "✦ 10연차 SR+ 확정"
		foot_lbl.add_theme_color_override("font_color", Color(1.0, 0.85, 0.45))
	elif is_new:
		foot_lbl.text = "계정 영구 해금"
		foot_lbl.add_theme_color_override("font_color", Color(0.58, 0.94, 0.74))
	else:
		foot_lbl.text = "중복 변환 (누적 %d회)" % int(entry.get("total_copies", 2))
		foot_lbl.add_theme_color_override("font_color", Color(0.68, 0.82, 0.96))
	vbox.add_child(foot_lbl)

	GlobalData.bind_inspect_interaction(card, inspect_cb)
	return card


# ------------------------------------------
# 탭 ② 영웅 잠재력 육성
# ------------------------------------------
func _ensure_selected_potential_hero() -> void:
	if AccountManager == null:
		_selected_potential_hero_id = ""
		return
	if not _selected_potential_hero_id.is_empty() and AccountManager.is_hero_unlocked(_selected_potential_hero_id):
		var cur_tpl: Dictionary = DataManager.get_hero_template(_selected_potential_hero_id)
		if DataManager.is_named_collectible_hero(cur_tpl):
			return
	var sorted_tpls: Array[Dictionary] = _get_sorted_unlocked_hero_templates("ALL", true)
	if not sorted_tpls.is_empty():
		_selected_potential_hero_id = str(sorted_tpls[0].get("id", ""))
	else:
		_selected_potential_hero_id = ""


func _refresh_potential_tab() -> void:
	if _potential_rarity_filter in ["R", "N"]:
		_potential_rarity_filter = "ALL"
	_ensure_selected_potential_hero()
	_refresh_potential_filter_buttons()
	_refresh_potential_hero_list()
	_refresh_potential_detail()


func _refresh_potential_filter_buttons() -> void:
	GlobalData.clear_children(potential_filter_hbox)
	var filters: Array[Array] = [
		["ALL", "전체"],
		["SSR", "SSR"],
		["SR", "태생 SR"],
	]
	for pair in filters:
		var f_key: String = str(pair[0])
		var f_lbl: String = str(pair[1])
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(58, 30)
		btn.add_theme_font_size_override("font_size", 12)
		btn.text = f_lbl
		AssetManager.style_cta_button(btn, "gold" if _potential_rarity_filter == f_key else "slate", 6)
		btn.pressed.connect(func() -> void:
			_potential_rarity_filter = f_key
			_refresh_potential_filter_buttons()
			_refresh_potential_hero_list()
		)
		potential_filter_hbox.add_child(btn)


func _refresh_potential_hero_list() -> void:
	GlobalData.clear_children(potential_hero_list_vbox)
	var tpls: Array[Dictionary] = _get_sorted_unlocked_hero_templates(_potential_rarity_filter, true)
	if tpls.is_empty():
		var empty_lbl := Label.new()
		empty_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		empty_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		empty_lbl.modulate = AssetManager.COL_TEXT_MUTED
		empty_lbl.text = "보유 중인 네임드(태생 SR·SSR) 영웅이 없습니다. 영웅 소환 탭에서 네임드 영웅을 획득해 보세요."
		potential_hero_list_vbox.add_child(empty_lbl)
		return

	for tpl in tpls:
		potential_hero_list_vbox.add_child(_build_potential_hero_row(tpl))


func _build_potential_hero_row(tpl: Dictionary) -> PanelContainer:
	var hid: String = str(tpl.get("id", ""))
	var rarity: String = DataManager.normalize_rarity(tpl.get("rarity", "N"))
	var r_col: Color = DataManager.get_rarity_color(rarity)
	var pot: int = AccountManager.get_hero_potential(hid) if AccountManager != null else 0
	var is_sel: bool = (hid == _selected_potential_hero_id)

	var card := PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	card.custom_minimum_size = Vector2(0, 68)
	card.add_theme_stylebox_override(
		"panel",
		AssetManager.make_panel_style(
			Color(0.16, 0.21, 0.31, 0.98) if is_sel else Color(0.09, 0.11, 0.17, 0.95),
			AssetManager.COL_BORDER_GOLD if is_sel else r_col.darkened(0.30),
			8,
			2 if is_sel else 1,
			0
		)
	)

	var margin := MarginContainer.new()
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_theme_constant_override("margin_left", 10)
	margin.add_theme_constant_override("margin_top", 8)
	margin.add_theme_constant_override("margin_right", 10)
	margin.add_theme_constant_override("margin_bottom", 8)
	card.add_child(margin)

	var hbox := HBoxContainer.new()
	hbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hbox.add_theme_constant_override("separation", 10)
	margin.add_child(hbox)

	hbox.add_child(AssetManager.create_hero_portrait(tpl, Vector2(48, 48)))

	var info := VBoxContainer.new()
	info.mouse_filter = Control.MOUSE_FILTER_IGNORE
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.add_theme_constant_override("separation", 4)
	hbox.add_child(info)

	# 1행: 등급 + 이름 + 잠재력 별
	var top_row := HBoxContainer.new()
	top_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_row.add_theme_constant_override("separation", 8)
	info.add_child(top_row)

	var name_lbl := Label.new()
	name_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	name_lbl.add_theme_font_size_override("font_size", 14)
	name_lbl.add_theme_color_override("font_color", r_col.lerp(Color.WHITE, 0.35))
	name_lbl.text = "[%s] %s" % [rarity, str(tpl.get("name", hid))]
	top_row.add_child(name_lbl)

	var pot_lbl := Label.new()
	pot_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pot_lbl.add_theme_font_size_override("font_size", 13)
	pot_lbl.add_theme_color_override("font_color", Color(1.0, 0.86, 0.42) if pot > 0 else AssetManager.COL_TEXT_MUTED)
	pot_lbl.text = "잠재 Lv.%d/5" % pot
	top_row.add_child(pot_lbl)

	# 2행: 종족 배지 · 속성 배지 · 직군
	var badge_row := HBoxContainer.new()
	badge_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	badge_row.add_theme_constant_override("separation", 6)
	info.add_child(badge_row)

	var race_name: String = GlobalData.get_hero_race_name(tpl)
	var race_col: Color = GlobalData.get_hero_race_badge_color(tpl)
	badge_row.add_child(_make_mini_badge_label(race_name, race_col))

	var elem_id: String = str(tpl.get("element", "FIRE"))
	var elem_col: Color = DataManager.get_element_color(elem_id)
	badge_row.add_child(_make_mini_badge_label(DataManager.get_element_badge_text(elem_id), elem_col))

	var cls_lbl := Label.new()
	cls_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cls_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cls_lbl.add_theme_font_size_override("font_size", 11)
	cls_lbl.modulate = AssetManager.COL_TEXT_MUTED
	cls_lbl.text = "%s · %s" % [str(tpl.get("class_group", "")), str(tpl.get("sub_class", tpl.get("job_class", "")))]
	badge_row.add_child(cls_lbl)

	var inspect_cb := _inspect_hero_template.bind(hid)
	var select_cb := func() -> void:
		_selected_potential_hero_id = hid
		_potential_feedback_text = ""
		_refresh_potential_hero_list()
		_refresh_potential_detail()

	hbox.add_child(GlobalData.create_inspect_icon_button(inspect_cb))
	GlobalData.bind_inspect_interaction(card, inspect_cb, select_cb)
	return card


func _make_mini_badge_label(txt: String, col: Color) -> PanelContainer:
	var pill := PanelContainer.new()
	pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pill.add_theme_stylebox_override(
		"panel",
		AssetManager.make_pill_style(col.darkened(0.72), col.darkened(0.20))
	)
	var lbl := Label.new()
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl.add_theme_font_size_override("font_size", 11)
	lbl.add_theme_color_override("font_color", col.lerp(Color.WHITE, 0.35))
	lbl.text = txt
	pill.add_child(lbl)
	return pill


func _refresh_potential_detail() -> void:
	GlobalData.clear_children(potential_detail_vbox)
	if AccountManager == null or _selected_potential_hero_id.is_empty():
		var empty_lbl := Label.new()
		empty_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		empty_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		empty_lbl.modulate = AssetManager.COL_TEXT_MUTED
		empty_lbl.text = "좌측 목록에서 강화할 영웅을 선택하세요."
		potential_detail_vbox.add_child(empty_lbl)
		return

	var hid: String = _selected_potential_hero_id
	var tpl: Dictionary = DataManager.get_hero_template(hid)
	if tpl.is_empty():
		return

	var rarity: String = DataManager.normalize_rarity(tpl.get("rarity", "N"))
	var r_col: Color = DataManager.get_rarity_color(rarity)
	var meta_b: Dictionary = AccountManager.get_hero_meta_bonuses(hid)
	var cur_pot: int = int(meta_b.get("potential", 0))
	var max_pot: int = int(meta_b.get("max_potential", AccountManager.MAX_POTENTIAL_LEVEL))
	var cur_pct: int = roundi(float(meta_b.get("stat_bonus_pct", 0.0)) * 100.0)
	var cur_mult: float = float(meta_b.get("stat_multiplier", 1.0))
	var next_pot: int = mini(max_pot, cur_pot + 1)
	var next_pct: int = roundi(float(next_pot) * AccountManager.POTENTIAL_STAT_BONUS_PER_LEVEL * 100.0)
	var next_mult: float = 1.0 + float(next_pot) * AccountManager.POTENTIAL_STAT_BONUS_PER_LEVEL
	var can_info: Dictionary = AccountManager.can_upgrade_hero_potential(hid)

	# 1) 상단 헤더
	var hdr_hbox := HBoxContainer.new()
	hdr_hbox.add_theme_constant_override("separation", 12)
	potential_detail_vbox.add_child(hdr_hbox)
	hdr_hbox.add_child(AssetManager.create_hero_portrait(tpl, Vector2(68, 68)))

	var hdr_info := VBoxContainer.new()
	hdr_info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr_info.add_theme_constant_override("separation", 4)
	hdr_hbox.add_child(hdr_info)

	var name_lbl := Label.new()
	name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	name_lbl.add_theme_font_size_override("font_size", 20)
	name_lbl.add_theme_color_override("font_color", r_col.lerp(Color.WHITE, 0.3))
	name_lbl.text = "[%s] %s" % [rarity, str(tpl.get("name", hid))]
	hdr_info.add_child(name_lbl)

	var sub_lbl := Label.new()
	sub_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sub_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	sub_lbl.add_theme_font_size_override("font_size", 12)
	sub_lbl.modulate = AssetManager.COL_TEXT_MUTED
	sub_lbl.text = "%s  ·  %s  ·  %s - %s  (누적 소환 %d회)" % [
		GlobalData.get_hero_race_name(tpl),
		DataManager.get_element_badge_text(str(tpl.get("element", "FIRE"))),
		str(tpl.get("class_group", "")),
		str(tpl.get("sub_class", tpl.get("job_class", ""))),
		int(meta_b.get("total_copies", 1)),
	]
	hdr_info.add_child(sub_lbl)

	hdr_hbox.add_child(GlobalData.create_inspect_icon_button(_inspect_hero_template.bind(hid)))

	# 2) 잠재력 단계 카드
	var pot_panel := PanelContainer.new()
	pot_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pot_panel.add_theme_stylebox_override(
		"panel",
		AssetManager.make_panel_style(Color(0.11, 0.13, 0.21, 0.96), AssetManager.COL_BORDER_GOLD, 8, 1, 12)
	)
	var pot_vbox := VBoxContainer.new()
	pot_vbox.add_theme_constant_override("separation", 6)
	pot_panel.add_child(pot_vbox)
	potential_detail_vbox.add_child(pot_panel)

	var stars: String = ""
	for s_idx in range(max_pot):
		stars += "★ " if s_idx < cur_pot else "☆ "
	var pot_title := Label.new()
	pot_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pot_title.add_theme_font_size_override("font_size", 16)
	pot_title.add_theme_color_override("font_color", Color(1.0, 0.88, 0.44))
	pot_title.text = "잠재력 단계: Lv.%d / %d    %s" % [cur_pot, max_pot, stars.strip_edges()]
	pot_vbox.add_child(pot_title)

	var bonus_lbl := Label.new()
	bonus_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bonus_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	bonus_lbl.add_theme_font_size_override("font_size", 13)
	if cur_pot < max_pot:
		bonus_lbl.text = "인게임 초기 스탯 보너스: 현재 +%d%%  →  다음 단계 +%d%% (단계당 +3%%, 최대 +15%%)" % [cur_pct, next_pct]
	else:
		bonus_lbl.text = "인게임 초기 스탯 보너스: +%d%% (최대 단계 달성!)" % cur_pct
		bonus_lbl.add_theme_color_override("font_color", Color(0.58, 0.96, 0.72))
	pot_vbox.add_child(bonus_lbl)

	# 3) 핵심 초기 스탯 변화 비교
	var stats_panel := PanelContainer.new()
	stats_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stats_panel.add_theme_stylebox_override(
		"panel",
		AssetManager.make_panel_style(Color(0.08, 0.10, 0.16, 0.95), AssetManager.COL_BORDER, 8, 1, 12)
	)
	var stats_vbox := VBoxContainer.new()
	stats_vbox.add_theme_constant_override("separation", 4)
	stats_panel.add_child(stats_vbox)
	potential_detail_vbox.add_child(stats_panel)

	var st_hdr := Label.new()
	st_hdr.add_theme_font_size_override("font_size", 13)
	st_hdr.add_theme_color_override("font_color", Color(0.70, 0.86, 1.0))
	st_hdr.text = "■ 초기 전투 스탯 보정 미리보기"
	stats_vbox.add_child(st_hdr)

	var stat_defs: Array[Array] = [
		["HP", int(tpl.get("max_hp", 50)), 1],
		["AD", int(tpl.get("ad", 15)), 1],
		["AP", int(tpl.get("ap", 15)), 1],
		["DEF", int(tpl.get("def", 10)), 0],
		["HEAL", int(tpl.get("heal_power", 0)), 0],
	]
	for sd in stat_defs:
		var s_name: String = str(sd[0])
		var base_v: int = int(sd[1])
		var min_v: int = int(sd[2])
		if s_name == "HEAL" and base_v <= 0:
			continue
		var cur_v: int = maxi(min_v, roundi(float(base_v) * cur_mult))
		var nxt_v: int = maxi(min_v, roundi(float(base_v) * next_mult))
		var row_lbl := Label.new()
		row_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row_lbl.add_theme_font_size_override("font_size", 13)
		if cur_pot < max_pot:
			row_lbl.text = "• %s:  %d (기본 %d)  →  %d" % [s_name, cur_v, base_v, nxt_v]
		else:
			row_lbl.text = "• %s:  %d (기본 %d, +%d%% 적용)" % [s_name, cur_v, base_v, cur_pct]
		stats_vbox.add_child(row_lbl)

	# 4) 3단계 개방 기질 카드
	var trait_panel := PanelContainer.new()
	trait_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var trait_unlocked: bool = (cur_pot >= AccountManager.POTENTIAL_BONUS_TRAIT_UNLOCK_LEVEL)
	var trait_id: String = str(meta_b.get("bonus_trait_id", ""))
	if trait_id.is_empty():
		trait_id = AccountManager.resolve_potential_bonus_trait_id(hid)
	var t_info: Dictionary = GlobalData.get_temperament_info(trait_id)
	var t_name: String = str(t_info.get("name", trait_id))
	var t_summary: String = str(t_info.get("summary", ""))

	trait_panel.add_theme_stylebox_override(
		"panel",
		AssetManager.make_panel_style(
			Color(0.09, 0.16, 0.14, 0.96) if trait_unlocked else Color(0.09, 0.10, 0.15, 0.92),
			Color(0.38, 0.86, 0.62, 0.95) if trait_unlocked else AssetManager.COL_BORDER,
			8,
			1,
			12
		)
	)
	var trait_vbox := VBoxContainer.new()
	trait_vbox.add_theme_constant_override("separation", 4)
	trait_panel.add_child(trait_vbox)
	potential_detail_vbox.add_child(trait_panel)

	var t_hdr := Label.new()
	t_hdr.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	t_hdr.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	t_hdr.add_theme_font_size_override("font_size", 13)
	if trait_unlocked:
		t_hdr.text = "★ 잠재력 Lv.3 초기 개방 기질 [해금 완료]"
		t_hdr.add_theme_color_override("font_color", Color(0.58, 0.98, 0.72))
	else:
		t_hdr.text = "🔒 잠재력 Lv.3 달성 시 초기 개방 기질"
		t_hdr.add_theme_color_override("font_color", AssetManager.COL_TEXT_MUTED)
	trait_vbox.add_child(t_hdr)

	var t_body := Label.new()
	t_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	t_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	t_body.add_theme_font_size_override("font_size", 13)
	t_body.text = "[%s]  —  %s" % [t_name, t_summary]
	trait_vbox.add_child(t_body)

	# 5) 강화 버튼 및 조각 비용
	var cost: int = int(can_info.get("cost", -1))
	var can_up: bool = bool(can_info.get("can_upgrade", false))
	var reason: String = str(can_info.get("reason", ""))

	var cost_lbl := Label.new()
	cost_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cost_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	cost_lbl.add_theme_font_size_override("font_size", 13)
	if reason == "MAX_LEVEL":
		cost_lbl.text = "최고 잠재력(5단계)에 도달했습니다."
		cost_lbl.add_theme_color_override("font_color", Color(0.58, 0.96, 0.72))
	else:
		cost_lbl.text = "강화 비용: 🧩 영웅 조각 %d개  (현재 보유: %d개)" % [cost, AccountManager.upgrade_shards]
		cost_lbl.add_theme_color_override(
			"font_color",
			Color(0.68, 0.92, 1.0) if can_up else Color(1.0, 0.60, 0.52)
		)
	potential_detail_vbox.add_child(cost_lbl)

	var upgrade_btn := Button.new()
	upgrade_btn.custom_minimum_size = Vector2(0, 48)
	upgrade_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	upgrade_btn.add_theme_font_size_override("font_size", 16)
	if reason == "MAX_LEVEL":
		upgrade_btn.text = "★ 잠재력 최대 단계 (MAX)"
		upgrade_btn.disabled = true
	else:
		var unlock_hint: String = " [기질 개방!]" if bool(can_info.get("will_unlock_bonus_trait", false)) else ""
		upgrade_btn.text = "★ 잠재력 강화 (Lv.%d → Lv.%d · 🧩 -%d)%s" % [cur_pot, next_pot, cost, unlock_hint]
		upgrade_btn.disabled = not can_up
	AssetManager.style_cta_button(upgrade_btn, "gold" if can_up else "slate", 8)
	upgrade_btn.pressed.connect(_on_upgrade_potential_pressed.bind(hid))
	potential_detail_vbox.add_child(upgrade_btn)

	if not _potential_feedback_text.is_empty():
		var fb_lbl := Label.new()
		fb_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		fb_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		fb_lbl.add_theme_font_size_override("font_size", 13)
		fb_lbl.modulate = _potential_feedback_color
		fb_lbl.text = _potential_feedback_text
		potential_detail_vbox.add_child(fb_lbl)


func _on_upgrade_potential_pressed(hero_id: String) -> void:
	if AccountManager == null:
		return
	var res: Dictionary = AccountManager.upgrade_hero_potential(hero_id)
	if not bool(res.get("ok", false)):
		_potential_feedback_text = "잠재력 강화 실패: %s" % str(res.get("reason", ""))
		_potential_feedback_color = Color(1.0, 0.55, 0.48)
		_refresh_potential_detail()
		return

	var tpl: Dictionary = DataManager.get_hero_template(hero_id)
	var h_name: String = str(tpl.get("name", hero_id))
	var new_pot: int = int(res.get("new_potential", 0))
	var pct: int = roundi(float(res.get("stat_bonus_pct", 0.0)) * 100.0)
	if bool(res.get("bonus_trait_unlocked", false)):
		var b_tid: String = str(res.get("bonus_trait_id", ""))
		var b_name: String = str(GlobalData.get_temperament_info(b_tid).get("name", b_tid))
		_potential_feedback_text = "✦ %s 잠재력 Lv.%d 달성! (초기 스탯 +%d%% · 개방 기질 [%s] 획득!)" % [h_name, new_pot, pct, b_name]
		_potential_feedback_color = Color(1.0, 0.88, 0.44)
	else:
		_potential_feedback_text = "✓ %s 잠재력 Lv.%d 강화 완료! (초기 스탯 +%d%%)" % [h_name, new_pot, pct]
		_potential_feedback_color = Color(0.58, 0.96, 0.72)

	_refresh_potential_hero_list()
	_refresh_potential_detail()


# ------------------------------------------
# 탭 ③ 로그라이크 원정 덱 편성
# ------------------------------------------
func _refresh_deck_tab() -> void:
	GlobalData.clear_children(vanguard_slots_hbox)
	GlobalData.clear_children(deck_pool_list_vbox)
	GlobalData.clear_children(owned_deck_candidates_vbox)
	if AccountManager == null:
		return

	var deck_ids: Array[String] = AccountManager.get_expedition_deck_pool()
	var vanguard_ids: Array[String] = AccountManager.get_expedition_vanguard()
	var validation: Dictionary = AccountManager.validate_expedition_loadout()
	var is_valid: bool = bool(validation.get("valid", false))

	vanguard_header_label.text = "⚔ 초기 선발대 (1일차 시작 파티 · %d / %d)" % [
		vanguard_ids.size(), AccountManager.MAX_EXPEDITION_VANGUARD
	]
	deck_pool_header_label.text = "📜 원정 덱 풀 (인게임 술집 모집 후보 · %d / %d)" % [
		deck_ids.size(), AccountManager.MAX_EXPEDITION_DECK_POOL
	]
	var unlocked_tpls: Array[Dictionary] = _get_sorted_unlocked_hero_templates("ALL")
	var total_pool_cnt: int = DataManager.get_all_hero_and_class_templates().size() if DataManager != null else unlocked_tpls.size()
	_ensure_deck_filter_bar()
	owned_pool_header_label.text = "📦 보유 영웅·직종 보관함 (해금 %d / %d종 · 카드 클릭: 덱 추가 | [★선발]: 원클릭 선발)" % [unlocked_tpls.size(), total_pool_cnt]

	if is_valid:
		deck_validation_pill_label.text = "✓ 출정 준비 완료 (자동 저장)"
		deck_validation_pill_label.add_theme_color_override("font_color", Color(0.55, 0.96, 0.72))
	else:
		deck_validation_pill_label.text = "⚠ 선발대/덱 풀 편성 필요"
		deck_validation_pill_label.add_theme_color_override("font_color", Color(1.0, 0.56, 0.50))

	var deck_roles: Dictionary = AccountManager.get_deck_role_counts(deck_ids, false)
	var van_roles: Dictionary = AccountManager.get_deck_role_counts(vanguard_ids, false)
	var born_sr_cnt: int = AccountManager.count_born_sr_in_deck(deck_ids, false)
	deck_role_summary_label.text = (
		"역할 비율: 🛡 전위 %d · ⚔ 중위 %d · 🏹 후위 %d  |  선발대: 전위 %d · 중위 %d · 후위 %d  |  규칙: 동일 직업군 SSR 최대 1명 · 태생 SR %d/%d"
	) % [
		int(deck_roles.get("전위", 0)),
		int(deck_roles.get("중위", 0)),
		int(deck_roles.get("후위", 0)),
		int(van_roles.get("전위", 0)),
		int(van_roles.get("중위", 0)),
		int(van_roles.get("후위", 0)),
		born_sr_cnt,
		DataManager.MAX_BORN_SR_IN_ROSTER,
	]
	if not is_valid:
		var val_errs: Array = validation.get("errors", [])
		if not val_errs.is_empty():
			deck_status_label.text = "⚠ 편성 경고: %s" % str(val_errs[0])
			deck_status_label.modulate = Color(1.0, 0.56, 0.50)
	deck_clear_button.disabled = deck_ids.is_empty() and vanguard_ids.is_empty()

	# 1) 상단 초기 선발대 3슬롯
	for i in range(AccountManager.MAX_EXPEDITION_VANGUARD):
		if i < vanguard_ids.size():
			var v_hid: String = vanguard_ids[i]
			vanguard_slots_hbox.add_child(_build_vanguard_slot_card(v_hid, i + 1))
		else:
			vanguard_slots_hbox.add_child(_build_empty_vanguard_slot_card(i + 1))

	# 2) 좌하단 원정 덱 풀 목록 (최대 12명)
	if deck_ids.is_empty():
		var empty_deck_lbl := Label.new()
		empty_deck_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		empty_deck_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		empty_deck_lbl.modulate = AssetManager.COL_TEXT_MUTED
		empty_deck_lbl.text = "원정 덱 풀이 비어 있습니다. 우측 보유 영웅 보관함에서 [+ 덱 추가]를 눌러 편성하세요."
		deck_pool_list_vbox.add_child(empty_deck_lbl)
	else:
		for hid in deck_ids:
			deck_pool_list_vbox.add_child(_build_deck_pool_row(hid, vanguard_ids.has(hid), vanguard_ids.size()))

	# 3) 우하단 보유 영웅 보관함 (역할·등급·검색 필터 적용)
	var shown_owned: int = 0
	for tpl in unlocked_tpls:
		var hid: String = str(tpl.get("id", ""))
		var h_role: String = _get_template_role_category(tpl)
		var h_rar: String = DataManager.normalize_rarity(tpl.get("rarity", "N"))
		if _deck_role_filter != "ALL" and h_role != _deck_role_filter:
			continue
		if _deck_rarity_filter != "ALL" and h_rar != _deck_rarity_filter:
			continue
		if not _deck_search_query.is_empty():
			var hay: String = ("%s %s %s %s" % [
				str(tpl.get("name", "")),
				str(tpl.get("sub_class", tpl.get("job_class", ""))),
				str(tpl.get("class_group", "")),
				GlobalData.get_hero_race_name(tpl),
			]).to_lower()
			if hay.find(_deck_search_query) == -1:
				continue
		var in_deck: bool = deck_ids.has(hid)
		var in_van: bool = vanguard_ids.has(hid)
		owned_deck_candidates_vbox.add_child(_build_owned_candidate_row(tpl, hid, in_deck, in_van, deck_ids.size(), vanguard_ids.size()))
		shown_owned += 1
	if shown_owned == 0:
		var no_res := Label.new()
		no_res.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		no_res.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		no_res.modulate = AssetManager.COL_TEXT_MUTED
		no_res.text = "조건에 일치하는 보유 영웅이 없습니다. 필터나 검색어를 초기화해 주세요."
		owned_deck_candidates_vbox.add_child(no_res)


func _get_template_role_category(tpl: Dictionary) -> String:
	var hier: Dictionary = DataManager.normalize_class_hierarchy(
		str(tpl.get("class_group", "")),
		str(tpl.get("sub_class", tpl.get("job_class", ""))),
		str(tpl.get("role_category", "전위"))
	)
	return str(hier.get("role_category", "전위"))


func _get_template_role_badge(tpl: Dictionary) -> String:
	match _get_template_role_category(tpl):
		"전위":
			return "🛡전위"
		"중위":
			return "⚔중위"
		"후위":
			return "🏹후위"
		_:
			return "전위"


func _ensure_deck_filter_bar() -> void:
	if _deck_filter_bar_built or owned_pool_header_label == null:
		return
	var parent_vb: Node = owned_pool_header_label.get_parent()
	if not (parent_vb is VBoxContainer):
		return
	_deck_filter_bar_built = true

	var filter_vb := VBoxContainer.new()
	filter_vb.name = "DeckOwnedFilterVBox"
	filter_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	filter_vb.add_theme_constant_override("separation", 4)

	var role_hb := HBoxContainer.new()
	role_hb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	role_hb.add_theme_constant_override("separation", 4)
	_deck_role_filter_buttons.clear()
	for pair in [["ALL", "전체"], ["전위", "🛡전위"], ["중위", "⚔중위"], ["후위", "🏹후위"]]:
		var key: String = str(pair[0])
		var b := Button.new()
		b.custom_minimum_size = Vector2(62, 28)
		b.add_theme_font_size_override("font_size", 11)
		b.text = str(pair[1])
		b.pressed.connect(func() -> void:
			_deck_role_filter = key
			_sync_deck_filter_button_styles()
			_refresh_deck_tab()
		)
		role_hb.add_child(b)
		_deck_role_filter_buttons[key] = b

	var rar_opt := OptionButton.new()
	rar_opt.custom_minimum_size = Vector2(88, 28)
	rar_opt.add_theme_font_size_override("font_size", 11)
	for r_item in [["ALL", "등급: 전체"], ["SSR", "SSR"], ["SR", "SR"], ["R", "R"], ["N", "N"]]:
		rar_opt.add_item(str(r_item[1]))
		rar_opt.set_item_metadata(rar_opt.item_count - 1, str(r_item[0]))
	rar_opt.item_selected.connect(func(idx: int) -> void:
		_deck_rarity_filter = str(rar_opt.get_item_metadata(idx))
		_refresh_deck_tab()
	)
	role_hb.add_child(rar_opt)

	var search_edit := LineEdit.new()
	search_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	search_edit.custom_minimum_size = Vector2(110, 28)
	search_edit.add_theme_font_size_override("font_size", 12)
	search_edit.placeholder_text = "이름·직군 검색..."
	search_edit.clear_button_enabled = true
	search_edit.text_changed.connect(func(txt: String) -> void:
		_deck_search_query = txt.strip_edges().to_lower()
		_refresh_deck_tab()
	)
	role_hb.add_child(search_edit)

	filter_vb.add_child(role_hb)
	parent_vb.add_child(filter_vb)
	parent_vb.move_child(filter_vb, owned_pool_header_label.get_index() + 1)
	_sync_deck_filter_button_styles()


func _sync_deck_filter_button_styles() -> void:
	for k in _deck_role_filter_buttons:
		var b: Button = _deck_role_filter_buttons[k] as Button
		if b != null:
			AssetManager.style_cta_button(b, "gold" if str(k) == _deck_role_filter else "slate", 5)


func _build_vanguard_slot_card(hero_id: String, slot_num: int) -> PanelContainer:
	var tpl: Dictionary = DataManager.get_hero_template(hero_id)
	var rarity: String = DataManager.normalize_rarity(tpl.get("rarity", "N"))
	var r_col: Color = DataManager.get_rarity_color(rarity)
	var pot: int = AccountManager.get_hero_potential(hero_id)

	var card := PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	card.custom_minimum_size = Vector2(0, 74)
	card.add_theme_stylebox_override(
		"panel",
		AssetManager.make_panel_style(Color(0.12, 0.16, 0.23, 0.98), AssetManager.COL_BORDER_GOLD, 8, 2, 0)
	)

	var margin := MarginContainer.new()
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_theme_constant_override("margin_left", 10)
	margin.add_theme_constant_override("margin_top", 8)
	margin.add_theme_constant_override("margin_right", 10)
	margin.add_theme_constant_override("margin_bottom", 8)
	card.add_child(margin)

	var hbox := HBoxContainer.new()
	hbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hbox.add_theme_constant_override("separation", 8)
	margin.add_child(hbox)

	hbox.add_child(AssetManager.create_hero_portrait(tpl, Vector2(48, 48)))

	var info := VBoxContainer.new()
	info.mouse_filter = Control.MOUSE_FILTER_IGNORE
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.add_theme_constant_override("separation", 2)
	hbox.add_child(info)

	var title_lbl := Label.new()
	title_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title_lbl.add_theme_font_size_override("font_size", 13)
	title_lbl.add_theme_color_override("font_color", r_col.lerp(Color.WHITE, 0.35))
	var is_arch_v: bool = DataManager.is_general_archetype_hero(tpl)
	var sub_v_name: String = str(tpl.get("sub_class", tpl.get("job_class", ""))).strip_edges()
	var base_v_name: String = str(tpl.get("name", hero_id)).strip_edges()
	var disp_v_name: String = ("%s (%s)" % [sub_v_name, base_v_name]) if (is_arch_v and not sub_v_name.is_empty() and base_v_name != sub_v_name) else (sub_v_name if (is_arch_v and not sub_v_name.is_empty()) else base_v_name)
	title_lbl.text = "#%d [%s][%s] %s" % [slot_num, rarity, _get_template_role_badge(tpl), disp_v_name]
	info.add_child(title_lbl)

	var deploy_c_v: int = DataManager.normalize_deploy_cost(tpl.get("deploy_cost", null), rarity)
	var meta_lbl := Label.new()
	meta_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	meta_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	meta_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	meta_lbl.add_theme_font_size_override("font_size", 11)
	meta_lbl.modulate = AssetManager.COL_TEXT_MUTED
	if is_arch_v:
		meta_lbl.text = "세부 직종 · %s 계열 · 코스트 %d" % [str(tpl.get("class_group", "")), deploy_c_v]
	else:
		meta_lbl.text = "★고유 · %s (%s) · %s · 코스트 %d · 잠재Lv.%d" % [
			sub_v_name,
			str(tpl.get("class_group", "")),
			GlobalData.get_hero_race_name(tpl),
			deploy_c_v,
			pot,
		]
	info.add_child(meta_lbl)

	var inspect_cb := _inspect_hero_template.bind(hero_id)
	hbox.add_child(GlobalData.create_inspect_icon_button(inspect_cb))

	var rm_btn := Button.new()
	rm_btn.custom_minimum_size = Vector2(54, 34)
	rm_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	rm_btn.add_theme_font_size_override("font_size", 12)
	rm_btn.text = "해제"
	AssetManager.style_cta_button(rm_btn, "crimson", 6)
	rm_btn.pressed.connect(_on_deck_remove_vanguard.bind(hero_id))
	hbox.add_child(rm_btn)

	GlobalData.bind_inspect_interaction(card, inspect_cb)
	return card


func _build_empty_vanguard_slot_card(slot_num: int) -> PanelContainer:
	var card := PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.custom_minimum_size = Vector2(0, 74)
	card.add_theme_stylebox_override(
		"panel",
		AssetManager.make_panel_style(Color(0.07, 0.08, 0.12, 0.85), Color(0.28, 0.33, 0.45, 0.65), 8, 1, 8)
	)
	var lbl := Label.new()
	lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl.add_theme_font_size_override("font_size", 12)
	lbl.modulate = AssetManager.COL_TEXT_MUTED
	lbl.text = "선발대 슬롯 #%d (비어 있음)\n좌하단 덱 풀에서 [★ 선발] 지정" % slot_num
	card.add_child(lbl)
	return card


func _build_deck_pool_row(hero_id: String, is_vanguard: bool, vanguard_count: int) -> PanelContainer:
	var tpl: Dictionary = DataManager.get_hero_template(hero_id)
	var rarity: String = DataManager.normalize_rarity(tpl.get("rarity", "N"))
	var r_col: Color = DataManager.get_rarity_color(rarity)
	var pot: int = AccountManager.get_hero_potential(hero_id)

	var card := PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	card.custom_minimum_size = Vector2(0, 56)
	card.add_theme_stylebox_override(
		"panel",
		AssetManager.make_panel_style(
			Color(0.13, 0.16, 0.24, 0.96) if is_vanguard else Color(0.09, 0.11, 0.17, 0.95),
			AssetManager.COL_BORDER_GOLD if is_vanguard else r_col.darkened(0.32),
			7,
			1,
			0
		)
	)

	var margin := MarginContainer.new()
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_theme_constant_override("margin_left", 8)
	margin.add_theme_constant_override("margin_top", 6)
	margin.add_theme_constant_override("margin_right", 8)
	margin.add_theme_constant_override("margin_bottom", 6)
	card.add_child(margin)

	var hbox := HBoxContainer.new()
	hbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hbox.add_theme_constant_override("separation", 8)
	margin.add_child(hbox)

	hbox.add_child(AssetManager.create_hero_portrait(tpl, Vector2(40, 40)))

	var info := VBoxContainer.new()
	info.mouse_filter = Control.MOUSE_FILTER_IGNORE
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.add_theme_constant_override("separation", 2)
	hbox.add_child(info)

	var name_lbl := Label.new()
	name_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	name_lbl.add_theme_font_size_override("font_size", 13)
	name_lbl.add_theme_color_override("font_color", r_col.lerp(Color.WHITE, 0.35))
	var is_arch_p: bool = DataManager.is_general_archetype_hero(tpl)
	var sub_p_name: String = str(tpl.get("sub_class", tpl.get("job_class", ""))).strip_edges()
	var base_p_name: String = str(tpl.get("name", hero_id)).strip_edges()
	var disp_p_name: String = ("%s (%s)" % [sub_p_name, base_p_name]) if (is_arch_p and not sub_p_name.is_empty() and base_p_name != sub_p_name) else (sub_p_name if (is_arch_p and not sub_p_name.is_empty()) else base_p_name)
	name_lbl.text = "%s[%s][%s] %s" % ["★ " if is_vanguard else "", rarity, _get_template_role_badge(tpl), disp_p_name]
	info.add_child(name_lbl)

	var deploy_c_p: int = DataManager.normalize_deploy_cost(tpl.get("deploy_cost", null), rarity)
	var meta_lbl := Label.new()
	meta_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	meta_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	meta_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	meta_lbl.add_theme_font_size_override("font_size", 11)
	meta_lbl.modulate = AssetManager.COL_TEXT_MUTED
	if is_arch_p:
		meta_lbl.text = "세부 직종 · %s 계열 · 코스트 %d · 랜덤 용병 생성" % [
			str(tpl.get("class_group", "")),
			deploy_c_p,
		]
	else:
		meta_lbl.text = "★고유 · %s (%s) · %s · 코스트 %d · 잠재Lv.%d" % [
			sub_p_name,
			str(tpl.get("class_group", "")),
			GlobalData.get_hero_race_name(tpl),
			deploy_c_p,
			pot,
		]
	info.add_child(meta_lbl)

	var inspect_cb := _inspect_hero_template.bind(hero_id)
	var info_btn := GlobalData.create_inspect_icon_button(inspect_cb)
	info_btn.custom_minimum_size = Vector2(32, 32)
	hbox.add_child(info_btn)

	var van_btn := Button.new()
	van_btn.custom_minimum_size = Vector2(78, 32)
	van_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	van_btn.add_theme_font_size_override("font_size", 12)
	if is_vanguard:
		van_btn.text = "선발 해제"
		AssetManager.style_cta_button(van_btn, "gold", 6)
	else:
		van_btn.text = "★ 선발"
		van_btn.disabled = (vanguard_count >= AccountManager.MAX_EXPEDITION_VANGUARD)
		AssetManager.style_cta_button(van_btn, "emerald" if not van_btn.disabled else "slate", 6)
	van_btn.pressed.connect(_on_deck_toggle_vanguard.bind(hero_id))
	hbox.add_child(van_btn)

	var remove_btn := Button.new()
	remove_btn.custom_minimum_size = Vector2(52, 32)
	remove_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	remove_btn.add_theme_font_size_override("font_size", 12)
	remove_btn.text = "제외"
	AssetManager.style_cta_button(remove_btn, "crimson", 6)
	remove_btn.pressed.connect(_on_deck_remove_hero.bind(hero_id))
	hbox.add_child(remove_btn)

	GlobalData.bind_inspect_interaction(card, inspect_cb)
	return card


func _build_owned_candidate_row(
	tpl: Dictionary,
	hero_id: String,
	in_deck: bool,
	in_vanguard: bool,
	deck_count: int,
	vanguard_count: int = 0
) -> PanelContainer:
	var rarity: String = DataManager.normalize_rarity(tpl.get("rarity", "N"))
	var r_col: Color = DataManager.get_rarity_color(rarity)
	var pot: int = AccountManager.get_hero_potential(hero_id)

	var card := PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	card.custom_minimum_size = Vector2(0, 56)
	card.add_theme_stylebox_override(
		"panel",
		AssetManager.make_panel_style(
			Color(0.08, 0.10, 0.14, 0.78) if in_deck else Color(0.10, 0.12, 0.18, 0.96),
			Color(0.28, 0.34, 0.44, 0.65) if in_deck else r_col.darkened(0.28),
			7,
			1,
			0
		)
	)

	var margin := MarginContainer.new()
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_theme_constant_override("margin_left", 8)
	margin.add_theme_constant_override("margin_top", 6)
	margin.add_theme_constant_override("margin_right", 8)
	margin.add_theme_constant_override("margin_bottom", 6)
	card.add_child(margin)

	var hbox := HBoxContainer.new()
	hbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hbox.add_theme_constant_override("separation", 8)
	margin.add_child(hbox)

	hbox.add_child(AssetManager.create_hero_portrait(tpl, Vector2(40, 40)))

	var info := VBoxContainer.new()
	info.mouse_filter = Control.MOUSE_FILTER_IGNORE
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.add_theme_constant_override("separation", 2)
	hbox.add_child(info)

	var name_lbl := Label.new()
	name_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	name_lbl.add_theme_font_size_override("font_size", 13)
	name_lbl.add_theme_color_override("font_color", r_col.lerp(Color.WHITE, 0.35))
	var is_archetype_row: bool = DataManager.is_general_archetype_hero(tpl)
	var sub_r_name: String = str(tpl.get("sub_class", tpl.get("job_class", ""))).strip_edges()
	var base_r_name: String = str(tpl.get("name", hero_id)).strip_edges()
	var disp_r_name: String = ("%s (%s)" % [sub_r_name, base_r_name]) if (is_archetype_row and not sub_r_name.is_empty() and base_r_name != sub_r_name) else (sub_r_name if (is_archetype_row and not sub_r_name.is_empty()) else base_r_name)
	name_lbl.text = "[%s][%s] %s" % [rarity, _get_template_role_badge(tpl), disp_r_name]
	info.add_child(name_lbl)

	var deploy_c_row: int = DataManager.normalize_deploy_cost(tpl.get("deploy_cost", null), rarity)
	var meta_lbl := Label.new()
	meta_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	meta_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	meta_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	meta_lbl.add_theme_font_size_override("font_size", 11)
	meta_lbl.modulate = AssetManager.COL_TEXT_MUTED
	if is_archetype_row:
		meta_lbl.text = "세부 직종 · %s 계열 · 코스트 %d · 랜덤 용병 생성" % [
			str(tpl.get("class_group", "")),
			deploy_c_row,
		]
	else:
		meta_lbl.text = "★고유 · %s (%s) · %s · 코스트 %d · 잠재Lv.%d" % [
			sub_r_name,
			str(tpl.get("class_group", "")),
			GlobalData.get_hero_race_name(tpl),
			deploy_c_row,
			pot,
		]
	info.add_child(meta_lbl)

	var inspect_cb := _inspect_hero_template.bind(hero_id)
	var info_btn := GlobalData.create_inspect_icon_button(inspect_cb)
	info_btn.custom_minimum_size = Vector2(32, 32)
	hbox.add_child(info_btn)

	var add_check: Dictionary = AccountManager.can_add_to_deck_pool(hero_id) if not in_deck else {"ok": true, "reason": "OK"}
	var block_reason_code: String = str(add_check.get("reason", "OK"))
	var has_rule_conflict: bool = not in_deck and (block_reason_code == "DUPLICATE_SSR_CLASS_GROUP" or block_reason_code == "BORN_SR_LIMIT_EXCEEDED")

	var quick_van_btn := Button.new()
	quick_van_btn.custom_minimum_size = Vector2(68, 32)
	quick_van_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	quick_van_btn.add_theme_font_size_override("font_size", 11)
	if in_vanguard:
		quick_van_btn.text = "★선발"
		quick_van_btn.disabled = true
		AssetManager.style_cta_button(quick_van_btn, "gold", 6)
	else:
		quick_van_btn.text = "★선발"
		var can_quick_van: bool = (vanguard_count < AccountManager.MAX_EXPEDITION_VANGUARD) and (in_deck or deck_count < AccountManager.MAX_EXPEDITION_DECK_POOL)
		quick_van_btn.disabled = not can_quick_van
		quick_van_btn.tooltip_text = _format_deck_error_message(add_check) if has_rule_conflict else "원클릭 선발대 지정 (덱 풀 미등록 시 자동 추가)"
		AssetManager.style_cta_button(quick_van_btn, "crimson" if has_rule_conflict else ("emerald" if can_quick_van else "slate"), 6)
		quick_van_btn.pressed.connect(_on_deck_quick_vanguard.bind(hero_id))
	hbox.add_child(quick_van_btn)

	var add_btn := Button.new()
	add_btn.custom_minimum_size = Vector2(82, 32)
	add_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	add_btn.add_theme_font_size_override("font_size", 12)
	if in_vanguard:
		add_btn.text = "선발대"
		add_btn.disabled = true
		AssetManager.style_cta_button(add_btn, "slate", 6)
	elif in_deck:
		add_btn.text = "✓ 등록됨"
		add_btn.disabled = true
		AssetManager.style_cta_button(add_btn, "slate", 6)
	elif block_reason_code == "DUPLICATE_SSR_CLASS_GROUP":
		add_btn.text = "⚠ SSR중복"
		add_btn.tooltip_text = _format_deck_error_message(add_check)
		AssetManager.style_cta_button(add_btn, "crimson", 6)
		add_btn.pressed.connect(_on_deck_add_hero.bind(hero_id))
	elif block_reason_code == "BORN_SR_LIMIT_EXCEEDED":
		add_btn.text = "⚠ SR상한"
		add_btn.tooltip_text = _format_deck_error_message(add_check)
		AssetManager.style_cta_button(add_btn, "crimson", 6)
		add_btn.pressed.connect(_on_deck_add_hero.bind(hero_id))
	else:
		add_btn.text = "+ 덱 추가"
		add_btn.disabled = (deck_count >= AccountManager.MAX_EXPEDITION_DECK_POOL)
		AssetManager.style_cta_button(add_btn, "azure" if not add_btn.disabled else "slate", 6)
		add_btn.pressed.connect(_on_deck_add_hero.bind(hero_id))
	hbox.add_child(add_btn)

	var primary_cb: Callable = Callable() if in_deck else _on_deck_add_hero.bind(hero_id)
	GlobalData.bind_inspect_interaction(card, inspect_cb, primary_cb)
	return card


func _format_deck_error_message(res: Dictionary) -> String:
	var reason: String = str(res.get("reason", ""))
	match reason:
		"DUPLICATE_SSR_CLASS_GROUP":
			var cg: String = str(res.get("class_group", ""))
			var cname: String = str(res.get("conflict_hero_name", ""))
			return "동일 직업군([%s]) SSR 영웅은 최대 1명까지만 편성 가능합니다. (이미 편성됨: %s)" % [cg, cname]
		"BORN_SR_LIMIT_EXCEEDED":
			return "태생 SR 영웅은 원정 덱에 최대 %d명까지만 편성할 수 있습니다." % int(res.get("max_born_sr", DataManager.MAX_BORN_SR_IN_ROSTER))
		"DECK_FULL":
			return "원정 덱 풀이 가득 찼습니다. (최대 %d명)" % AccountManager.MAX_EXPEDITION_DECK_POOL
		"VANGUARD_FULL":
			return "초기 선발대 슬롯이 가득 찼습니다. (최대 %d명)" % AccountManager.MAX_EXPEDITION_VANGUARD
		"NOT_OWNED":
			return "보유하지 않은 영웅입니다."
		_:
			return reason


func _on_deck_quick_vanguard(hero_id: String) -> void:
	if AccountManager == null:
		return
	var deck_ids: Array[String] = AccountManager.get_expedition_deck_pool()
	if not deck_ids.has(hero_id):
		var add_res: Dictionary = AccountManager.add_to_deck_pool(hero_id, false)
		if not bool(add_res.get("ok", false)):
			deck_status_label.text = "⚠ 선발 지정 불가: %s" % _format_deck_error_message(add_res)
			deck_status_label.modulate = Color(1.0, 0.56, 0.50)
			_refresh_deck_tab()
			return
	_on_deck_toggle_vanguard(hero_id)


func _on_deck_add_hero(hero_id: String) -> void:
	if AccountManager == null:
		return
	var res: Dictionary = AccountManager.add_to_deck_pool(hero_id, true)
	var h_name: String = str(DataManager.get_hero_template(hero_id).get("name", hero_id))
	if bool(res.get("ok", false)):
		deck_status_label.text = "✓ [%s]을(를) 원정 덱 풀에 추가하고 저장했습니다. (%d/%d)" % [
			h_name, int(res.get("deck_count", 0)), AccountManager.MAX_EXPEDITION_DECK_POOL
		]
		deck_status_label.modulate = Color(0.62, 0.94, 0.76)
	else:
		deck_status_label.text = "⚠ 편성 경고: %s" % _format_deck_error_message(res)
		deck_status_label.modulate = Color(1.0, 0.56, 0.50)
	_refresh_deck_tab()


func _on_deck_remove_hero(hero_id: String) -> void:
	if AccountManager == null:
		return
	var res: Dictionary = AccountManager.remove_from_deck_pool(hero_id, true)
	var h_name: String = str(DataManager.get_hero_template(hero_id).get("name", hero_id))
	if bool(res.get("ok", false)):
		var extra: String = " (선발대에서도 함께 해제)" if bool(res.get("removed_from_vanguard", false)) else ""
		deck_status_label.text = "✓ [%s]을(를) 원정 덱 풀에서 제외하고 저장했습니다.%s" % [h_name, extra]
		deck_status_label.modulate = Color(0.86, 0.88, 0.95)
	_refresh_deck_tab()


func _on_deck_toggle_vanguard(hero_id: String) -> void:
	if AccountManager == null:
		return
	var was_van: bool = AccountManager.is_in_vanguard(hero_id)
	var res: Dictionary = AccountManager.toggle_vanguard_hero(hero_id, true)
	var h_name: String = str(DataManager.get_hero_template(hero_id).get("name", hero_id))
	if bool(res.get("ok", false)):
		if was_van:
			deck_status_label.text = "✓ [%s]을(를) 초기 선발대에서 해제하고 저장했습니다. (%d/%d)" % [
				h_name, int(res.get("vanguard_count", 0)), AccountManager.MAX_EXPEDITION_VANGUARD
			]
		else:
			deck_status_label.text = "★ [%s]을(를) 초기 선발대에 지정하고 저장했습니다. (%d/%d)" % [
				h_name, int(res.get("vanguard_count", 0)), AccountManager.MAX_EXPEDITION_VANGUARD
			]
		deck_status_label.modulate = Color(1.0, 0.88, 0.48) if not was_van else Color(0.86, 0.88, 0.95)
	else:
		deck_status_label.text = "⚠ 선발대 지정 불가: %s" % str(res.get("reason", ""))
		deck_status_label.modulate = Color(1.0, 0.56, 0.50)
	_refresh_deck_tab()


func _on_deck_remove_vanguard(hero_id: String) -> void:
	if AccountManager == null:
		return
	var res: Dictionary = AccountManager.remove_from_vanguard(hero_id, true)
	var h_name: String = str(DataManager.get_hero_template(hero_id).get("name", hero_id))
	if bool(res.get("ok", false)):
		deck_status_label.text = "✓ [%s]을(를) 초기 선발대에서 해제하고 저장했습니다. (%d/%d)" % [
			h_name, int(res.get("vanguard_count", 0)), AccountManager.MAX_EXPEDITION_VANGUARD
		]
		deck_status_label.modulate = Color(0.86, 0.88, 0.95)
	_refresh_deck_tab()


func _on_deck_auto_fill_pressed() -> void:
	if AccountManager == null:
		return
	var res: Dictionary = AccountManager.auto_fill_expedition_loadout(true)
	if bool(res.get("ok", false)):
		var rc: Dictionary = res.get("role_counts", {})
		deck_status_label.text = "✦ 추천 자동 편성 완료 및 저장! (덱 풀 %d/%d · 선발대 %d/%d · 전위 %d / 중위 %d / 후위 %d)" % [
			int(res.get("deck_count", 0)),
			AccountManager.MAX_EXPEDITION_DECK_POOL,
			int(res.get("vanguard_count", 0)),
			AccountManager.MAX_EXPEDITION_VANGUARD,
			int(rc.get("전위", 0)),
			int(rc.get("중위", 0)),
			int(rc.get("후위", 0)),
		]
		deck_status_label.modulate = Color(0.58, 0.96, 0.74)
	else:
		deck_status_label.text = "⚠ 자동 편성 불가: %s" % str(res.get("reason", ""))
		deck_status_label.modulate = Color(1.0, 0.56, 0.50)
	_refresh_deck_tab()


func _on_deck_clear_pressed() -> void:
	if AccountManager == null:
		return
	if AccountManager.get_expedition_deck_pool().is_empty() and AccountManager.get_expedition_vanguard().is_empty():
		return
	if _deck_clear_confirm_dialog != null:
		_deck_clear_confirm_dialog.dialog_text = "편성된 원정 덱 풀과 초기 선발대 영웅을 모두 해제하시겠습니까?"
		_deck_clear_confirm_dialog.popup_centered()
		return
	_on_confirm_deck_clear()


func _on_confirm_deck_clear() -> void:
	if AccountManager == null:
		return
	AccountManager.clear_expedition_loadout(true)
	deck_status_label.text = "원정 덱 풀과 초기 선발대를 모두 해제했습니다. 우측 보관함에서 영웅을 추가하거나 [✦ 추천 자동 편성]을 누르세요."
	deck_status_label.modulate = Color(0.95, 0.78, 0.52)
	_refresh_deck_tab()
