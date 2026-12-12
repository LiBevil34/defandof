class_name DefenseMonster
extends Area2D
## 오브젝트 풀링으로 재사용되는 디펜스 몬스터 (Area2D 기반)

signal died(monster: DefenseMonster)
signal boss_barrier_broken(monster: DefenseMonster)
signal boss_charge_interrupted(monster: DefenseMonster)

var monster_id: int = 0
var is_active: bool = false
var max_hp: int = 60
var hp: int = 60
var move_speed: float = 85.0
var atk: int = 8
var def: int = 5
var element: String = "FIRE"
var enemy_name: String = ""
var enemy_type: String = "NORMAL"
var enemy_tier: String = "NORMAL"
var category: String = "MONSTER"
var archetype: String = "SWARMER"
var is_summoned_spawn: bool = false
var is_boss_unit: bool = false
var boss_title: String = ""
var boss_config: Dictionary = {}
var is_enraged: bool = false
var pattern_cd: float = 0.0
var pattern_index: int = 0
var charging_pattern: String = ""
var charge_timer: float = 0.0
var charge_duration: float = 0.0
var charge_damage_taken: int = 0
var charge_break_threshold: int = 0
var barrier_active: bool = false
var barrier_max: int = 0
var attack_interval: float = 1.0
var attack_cooldown: float = 0.0
var support_aura_cd: float = 2.5

var lane_index: int = 0
var reached_wall: bool = false
var blocked_by_slot: Dictionary = {}
var combat_state: Dictionary = {}

var _enrage_border: ColorRect
var _body_rect: ColorRect
var _sprite: Sprite2D
var _hp_bg: ColorRect
var _hp_fill: ColorRect
var _shield_fill: ColorRect
var _collision_shape: CollisionShape2D


func _init() -> void:
	collision_layer = 2
	collision_mask = 1
	monitoring = false
	monitorable = false
	visible = false
	set_physics_process(false)

	_collision_shape = CollisionShape2D.new()
	var shape := RectangleShape2D.new()
	shape.size = Vector2(36, 36)
	_collision_shape.shape = shape
	add_child(_collision_shape)

	_enrage_border = ColorRect.new()
	_enrage_border.position = Vector2(-22, -22)
	_enrage_border.size = Vector2(44, 44)
	_enrage_border.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_enrage_border.color = Color(1.0, 0.22, 0.18, 0.85)
	_enrage_border.visible = false
	add_child(_enrage_border)

	_body_rect = ColorRect.new()
	_body_rect.position = Vector2(-18, -18)
	_body_rect.size = Vector2(36, 36)
	_body_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_body_rect.color = Color(0.85, 0.25, 0.28, 0.35)
	add_child(_body_rect)

	_sprite = Sprite2D.new()
	add_child(_sprite)

	_hp_bg = ColorRect.new()
	_hp_bg.position = Vector2(-19, -27)
	_hp_bg.size = Vector2(38, 6)
	_hp_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hp_bg.color = Color(0.1, 0.1, 0.12, 1.0)
	add_child(_hp_bg)

	_hp_fill = ColorRect.new()
	_hp_fill.position = Vector2.ZERO
	_hp_fill.size = Vector2(38, 6)
	_hp_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hp_fill.color = Color(0.95, 0.35, 0.3, 1.0)
	_hp_bg.add_child(_hp_fill)

	_shield_fill = ColorRect.new()
	_shield_fill.position = Vector2(0, -3)
	_shield_fill.size = Vector2(0, 3)
	_shield_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_shield_fill.color = Color(0.35, 0.86, 1.0, 0.95)
	_shield_fill.visible = false
	_hp_bg.add_child(_shield_fill)


## 풀에서 꺼낼 때 상태와 좌표를 초기화합니다.
func activate(
	id: int,
	spawn_pos: Vector2,
	lane: int,
	p_max_hp: int,
	p_speed: float,
	p_atk: int,
	body_color: Color,
	p_def: int = 5,
	p_element: String = "FIRE",
	p_enemy_id: String = "",
	p_enemy_type: String = "NORMAL",
	p_sprite_path: String = "",
	p_category: String = "MONSTER",
	p_archetype: String = "SWARMER",
	p_tint_color: String = "",
	p_palette_swapped: bool = false,
	p_is_summoned: bool = false,
	p_enemy_tier: String = "",
	p_enemy_name: String = "",
	p_boss_config: Dictionary = {}
) -> void:
	monster_id = id
	lane_index = lane
	max_hp = p_max_hp
	hp = p_max_hp
	move_speed = p_speed
	atk = p_atk
	def = p_def
	element = p_element
	enemy_name = p_enemy_name.strip_edges() if not p_enemy_name.strip_edges().is_empty() else ("분열 유충#%d" % id if p_is_summoned else "몬스터#%d" % id)
	enemy_type = p_enemy_type.strip_edges().to_upper()
	enemy_tier = DataManager.normalize_enemy_tier(p_enemy_tier, enemy_type)
	category = p_category
	archetype = p_archetype
	is_summoned_spawn = p_is_summoned
	is_boss_unit = (enemy_tier == "BOSS")
	is_enraged = false
	charging_pattern = ""
	charge_timer = 0.0
	charge_duration = 0.0
	charge_damage_taken = 0
	charge_break_threshold = 0
	barrier_active = false
	barrier_max = 0
	pattern_index = 0
	if is_boss_unit:
		boss_config = DataManager.normalize_boss_config(p_boss_config)
		boss_title = str(boss_config.get("title", ""))
		pattern_cd = maxf(3.0, float(boss_config.get("defense_pattern_cooldown", 8.5)) * 0.60)
	else:
		boss_config = {}
		boss_title = ""
		pattern_cd = 0.0
	attack_cooldown = 0.0
	support_aura_cd = 2.0
	reached_wall = false
	blocked_by_slot = {}
	combat_state = {
		"name": enemy_name,
		"max_hp": p_max_hp,
		"hp": p_max_hp,
		"atk": p_atk,
		"def": p_def,
		"speed": p_speed,
		"element": p_element,
		"enemy_type": enemy_type,
		"enemy_tier": enemy_tier,
		"is_boss": enemy_tier == "BOSS",
		"is_miniboss": enemy_tier == "MINIBOSS",
		"is_elite": enemy_tier == "ELITE",
		"cc_resist": float(boss_config.get("cc_resist", 0.0)) if is_boss_unit else 0.0,
		"category": p_category,
		"archetype": p_archetype,
		"status_effects": [],
		"shield": 0,
		"passive_bonuses": {},
	}
	var is_boss_or_elite: bool = (enemy_tier in ["BOSS", "MINIBOSS", "ELITE"]) or (enemy_type == "SIEGE")
	var target_px: float = 28.0 if p_is_summoned else (58.0 if enemy_tier == "BOSS" else (48.0 if enemy_tier == "MINIBOSS" else (44.0 if is_boss_or_elite else 38.0)))
	var half_px: float = target_px * 0.5
	_enrage_border.position = Vector2(-half_px - 5.0, -half_px - 5.0)
	_enrage_border.size = Vector2(target_px + 10.0, target_px + 10.0)
	_enrage_border.color = Color(1.0, 0.78, 0.25, 0.55) if is_boss_unit else Color(1.0, 0.22, 0.18, 0.85)
	_enrage_border.visible = is_boss_unit
	_body_rect.position = Vector2(-half_px, -half_px)
	_body_rect.size = Vector2(target_px, target_px)
	_body_rect.color = Color(body_color.r, body_color.g, body_color.b, 0.28)
	_hp_bg.position = Vector2(-half_px, -half_px - 9.0)
	_hp_bg.size = Vector2(target_px, 6.0)

	var sprite_tex: Texture2D = AssetManager.get_enemy_sprite(p_enemy_id, p_enemy_type, p_sprite_path)
	if sprite_tex != null:
		_sprite.texture = sprite_tex
		var tex_sz: Vector2 = sprite_tex.get_size()
		var max_dim: float = maxf(1.0, maxf(tex_sz.x, tex_sz.y))
		var sc: float = (target_px + 4.0) / max_dim
		_sprite.scale = Vector2(sc, sc)
		var has_custom: bool = (
			AssetManager.get_texture("enemies", p_enemy_id, p_sprite_path) != null
			or AssetManager.get_texture("enemies", p_enemy_type.to_lower()) != null
		)
		if p_palette_swapped and not p_tint_color.is_empty():
			_sprite.modulate = Color.from_string(p_tint_color, body_color).lightened(0.32)
		else:
			_sprite.modulate = Color.WHITE if has_custom else body_color.lightened(0.35)
		_sprite.visible = true
	else:
		_sprite.visible = false
		_body_rect.color = body_color
	_update_hp_bar()

	position = spawn_pos
	is_active = true
	visible = true
	monitoring = true
	monitorable = true
	set_physics_process(true)


## 풀로 반환하며 물리/충돌/상태를 비활성화합니다.
func deactivate() -> void:
	is_active = false
	reached_wall = false
	is_boss_unit = false
	is_enraged = false
	boss_title = ""
	boss_config = {}
	charging_pattern = ""
	charge_timer = 0.0
	charge_duration = 0.0
	charge_damage_taken = 0
	charge_break_threshold = 0
	barrier_active = false
	barrier_max = 0
	_enrage_border.visible = false
	_shield_fill.visible = false
	blocked_by_slot = {}
	combat_state = {}
	visible = false
	monitoring = false
	monitorable = false
	set_physics_process(false)
	position = Vector2(-9999.0, -9999.0)


func trigger_enrage() -> void:
	if is_enraged or not is_boss_unit:
		return
	is_enraged = true
	var atk_m: float = maxf(1.0, float(boss_config.get("enrage_atk_mult", 1.35)))
	var spd_m: float = maxf(1.0, float(boss_config.get("enrage_spd_mult", 1.25)))
	atk = maxi(atk + 1, roundi(float(atk) * atk_m))
	move_speed = minf(165.0, move_speed * spd_m)
	combat_state["atk"] = atk
	combat_state["speed"] = move_speed
	_enrage_border.visible = true
	_enrage_border.color = Color(1.0, 0.16, 0.14, 0.92)
	_body_rect.color = Color(0.95, 0.18, 0.18, 0.50)
	if _sprite != null and _sprite.visible:
		_sprite.modulate = Color(1.0, 0.62, 0.56, 1.0)


func set_visual_charge_highlight(active: bool) -> void:
	if not is_boss_unit:
		return
	_enrage_border.visible = true
	if active:
		_enrage_border.color = Color(1.0, 0.58, 0.12, 0.96)
	elif is_enraged:
		_enrage_border.color = Color(1.0, 0.16, 0.14, 0.92)
	else:
		_enrage_border.color = Color(1.0, 0.78, 0.25, 0.55)


func take_damage(amount: int) -> void:
	if not is_active or hp <= 0:
		return
	var prev_shield: int = StatusEffectManager.get_total_shield(combat_state)
	StatusEffectManager.apply_damage_with_shield(combat_state, amount)
	if is_boss_unit and charging_pattern == "WALL_SLAM_CHARGE" and amount > 0:
		charge_damage_taken += amount
		if charge_break_threshold > 0 and charge_damage_taken >= charge_break_threshold:
			charging_pattern = ""
			charge_timer = 0.0
			charge_duration = 0.0
			set_visual_charge_highlight(false)
			boss_charge_interrupted.emit(self)
	if is_boss_unit and barrier_active and prev_shield > 0 and StatusEffectManager.get_total_shield(combat_state) <= 0:
		barrier_active = false
		boss_barrier_broken.emit(self)
	sync_hp_from_combat_state()


func sync_hp_from_combat_state() -> void:
	hp = int(combat_state.get("hp", 0))
	_update_hp_bar()
	if hp <= 0 and is_active:
		died.emit(self)


func _update_hp_bar() -> void:
	var ratio: float = clampf(float(hp) / float(maxi(1, max_hp)), 0.0, 1.0)
	_hp_fill.size.x = _hp_bg.size.x * ratio
	var sh: int = StatusEffectManager.get_total_shield(combat_state) if not combat_state.is_empty() else 0
	if sh > 0:
		var sh_denom: float = float(maxi(1, barrier_max if barrier_max > 0 else max_hp))
		_shield_fill.visible = true
		_shield_fill.size.x = _hp_bg.size.x * clampf(float(sh) / sh_denom, 0.0, 1.0)
	else:
		_shield_fill.visible = false
