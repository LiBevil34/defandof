extends Node
## 난수(RNG) 없는 확정형 데미지 계산기 (Autoload: CombatCalculator)
## 공식:
##   유효방어력 = max(0, 대상방어력 * (1.0 - 방어관통률))
##   최종데미지 = max(1, int(공격력 * 스킬계수 * (1.0 + 데미지증가합) * 치명타배율 * (100.0 / (100.0 + 유효방어력)) * 속성상성배율 * 최종데미지배율)) + 고정데미지

## 확정 데미지(정수)만 반환합니다.
func calculate_damage(
	atk: float,
	target_defense: float = 0.0,
	attacker_element: String = "",
	defender_element: String = "",
	skill_multiplier: float = 1.0,
	dmg_bonus_sum: float = 0.0,
	crit_multiplier: float = 1.0,
	armor_penetration: float = 0.0,
	final_dmg_multiplier: float = 1.0,
	flat_damage: int = 0
) -> int:
	var result: Dictionary = calculate_damage_detailed(
		atk,
		target_defense,
		attacker_element,
		defender_element,
		skill_multiplier,
		dmg_bonus_sum,
		crit_multiplier,
		armor_penetration,
		final_dmg_multiplier,
		flat_damage
	)
	return int(result["damage"])


## 확정 데미지와 세부 계산 항목(유효방어력, 속성 배율 등)을 함께 반환합니다.
func calculate_damage_detailed(
	atk: float,
	target_defense: float = 0.0,
	attacker_element: String = "",
	defender_element: String = "",
	skill_multiplier: float = 1.0,
	dmg_bonus_sum: float = 0.0,
	crit_multiplier: float = 1.0,
	armor_penetration: float = 0.0,
	final_dmg_multiplier: float = 1.0,
	flat_damage: int = 0
) -> Dictionary:
	var pen_clamped: float = clampf(armor_penetration, 0.0, 1.0)
	var effective_def: float = maxf(0.0, target_defense * (1.0 - pen_clamped))
	var defense_factor: float = 100.0 / (100.0 + effective_def)
	var element_mult: float = DataManager.get_element_multiplier(attacker_element, defender_element)

	var raw_damage: float = (
		atk
		* skill_multiplier
		* (1.0 + dmg_bonus_sum)
		* crit_multiplier
		* defense_factor
		* element_mult
		* final_dmg_multiplier
	)

	var base_int: int = maxi(1, int(raw_damage))
	var total_damage: int = base_int + flat_damage

	return {
		"damage": total_damage,
		"base_damage": base_int,
		"effective_defense": effective_def,
		"defense_factor": defense_factor,
		"element_multiplier": element_mult,
		"flat_damage": flat_damage,
	}


## 시전자·피격자의 현재 유효 스탯을 반영해 상태를 변경하지 않고 예상 확정 데미지를 산출합니다 (AI/타겟팅용).
func predict_damage_detailed(
	attacker: Dictionary,
	defender: Dictionary,
	skill_effect: Dictionary = {},
	flat_damage: int = 0
) -> Dictionary:
	return _compute_skill_damage_internal(attacker, defender, skill_effect, flat_damage, false)


## 시전자·피격자의 현재 유효 스탯(패시브 + 버프/디버프 합산)과 스킬 옵션을 모두 반영해 확정 데미지를 산출합니다.
func calculate_skill_damage(
	attacker: Dictionary,
	defender: Dictionary,
	skill_effect: Dictionary = {},
	flat_damage: int = 0
) -> Dictionary:
	return _compute_skill_damage_internal(attacker, defender, skill_effect, flat_damage, true)


## 스마트 타겟팅 점수 계산:
## - 예상 확정 데미지로 즉사(현재 HP + 보호막 이하) 가능 시 +100점
## - 속성 상성 1.5x 시 +50점 / 0.75x 시 -30점
func score_smart_target(
	attacker: Dictionary,
	defender: Dictionary,
	skill_effect: Dictionary = {}
) -> Dictionary:
	var pred: Dictionary = predict_damage_detailed(attacker, defender, skill_effect)
	var dmg: int = int(pred["damage"])
	var elem_mult: float = float(pred["element_multiplier"])
	var effective_hp: int = int(defender.get("hp", 0)) + StatusEffectManager.get_total_shield(defender)
	var score: float = 0.0
	if effective_hp > 0 and dmg >= effective_hp:
		score += 100.0
	if elem_mult >= 1.45:
		score += 50.0
	elif elem_mult <= 0.80:
		score -= 30.0
	# 동점 시 피해량 및 마무리 근접도 반영
	score += minf(20.0, float(dmg) * 0.05)
	return {
		"score": score,
		"damage": dmg,
		"element_multiplier": elem_mult,
		"is_lethal": effective_hp > 0 and dmg >= effective_hp,
	}


## 공격자의 영웅 속성 · 장착 장비 속성 · 스킬 속성을 종합해 유효 공격 속성과 속성 공명 피해 보너스를 계산합니다.
## - 유효 속성 우선순위: 스킬 속성(≠NONE) → 장착 장비 속성(무기→장신구→방어구) → 영웅 속성(NONE 폴백)
## - 속성 공명 보너스:
##   · 영웅 속성 == 장착 장비 속성 == 유효 속성(≠NONE): 스킬 사용 시 +22%, 기본 공격 시 +8%
##   · 스킬 고유 속성(≠NONE)이 영웅 또는 장착 장비 속성 중 하나와 일치: 스킬 사용 시 +10%
func resolve_attack_element_and_resonance(attacker: Dictionary, skill_effect: Dictionary = {}) -> Dictionary:
	var hero_elem: String = DataManager.normalize_element_id(attacker.get("element", "NONE"), true)
	var eq_elems: Array[String] = []
	var raw_eq: Variant = attacker.get("equip_elements", [])
	if typeof(raw_eq) == TYPE_ARRAY:
		for raw_e in (raw_eq as Array):
			var ne: String = DataManager.normalize_element_id(raw_e, true)
			if ne != "NONE" and not eq_elems.has(ne):
				eq_elems.append(ne)
	var skill_elem: String = DataManager.normalize_element_id(skill_effect.get("element", "NONE"), true)
	var is_skill: bool = bool(skill_effect.get("is_skill", false)) or (skill_elem != "NONE")

	var eff_elem: String = "NONE"
	if skill_elem != "NONE":
		eff_elem = skill_elem
	elif not eq_elems.is_empty():
		eff_elem = eq_elems[0]
	else:
		eff_elem = hero_elem

	var resonance_bonus: float = 0.0
	if eff_elem != "NONE":
		var hero_match: bool = (hero_elem == eff_elem)
		var equip_match: bool = eq_elems.has(eff_elem)
		if hero_match and equip_match:
			resonance_bonus = 0.22 if is_skill else 0.08
		elif is_skill and skill_elem != "NONE" and (hero_match or equip_match):
			resonance_bonus = 0.10

	return {
		"effective_element": eff_elem,
		"resonance_bonus": resonance_bonus,
		"hero_element": hero_elem,
		"skill_element": skill_elem,
	}


func _compute_skill_damage_internal(
	attacker: Dictionary,
	defender: Dictionary,
	skill_effect: Dictionary,
	flat_damage: int,
	mutate_crit_gauge: bool
) -> Dictionary:
	var dmg_type: String = str(skill_effect.get("damage_type", attacker.get("basic_attack_type", "AD"))).strip_edges().to_upper()
	var eff_atk: float = StatusEffectManager.get_offensive_power_for_damage_type(attacker, dmg_type)
	var eff_dmg_bonus: float = StatusEffectManager.get_effective_stat(attacker, "dmg_bonus")
	var eff_crit_rate: float = StatusEffectManager.get_effective_stat(attacker, "crit_rate")
	var eff_crit_dmg: float = StatusEffectManager.get_effective_stat(attacker, "crit_dmg")
	if str(attacker.get("class_group", "")) == "특수" and bool(attacker.get("ambush_active", false)):
		eff_crit_dmg += 0.20
	var eff_armor_pen: float = StatusEffectManager.get_effective_stat(attacker, "armor_pen")
	var eff_final_mult: float = StatusEffectManager.get_effective_stat(attacker, "final_dmg_mult")
	var race_low_hp_mult: float = GlobalData.get_unit_low_hp_damage_mult(attacker)
	if race_low_hp_mult > 1.0001:
		eff_final_mult *= race_low_hp_mult
	var elem_ctx: Dictionary = resolve_attack_element_and_resonance(attacker, skill_effect)
	var eff_atk_elem: String = str(elem_ctx["effective_element"])
	var res_bonus: float = float(elem_ctx["resonance_bonus"])
	if res_bonus > 0.0001:
		eff_final_mult *= (1.0 + res_bonus)
	var elem_adv: float = DataManager.get_element_multiplier(eff_atk_elem, str(defender.get("element", "NONE")))
	if elem_adv >= 1.45 and str(attacker.get("class_group", "")) == "술사":
		eff_final_mult *= 1.15
	if elem_adv >= 1.45 and str(attacker.get("sub_trait", "")) == "ELEMENT_MASTERY":
		eff_final_mult *= 1.15
	if str(attacker.get("sub_trait", "")) == "BOSS_HUNTER" and (DataManager.is_boss_or_miniboss(defender) or DataManager.get_enemy_tier(defender) == "ELITE" or bool(defender.get("is_elite", false))):
		eff_final_mult *= 1.18
	var target_def: float = StatusEffectManager.get_effective_stat(defender, "def")

	var skill_mult: float = float(skill_effect.get("multiplier", 1.0))
	var bonus_crit_rate: float = float(skill_effect.get("skill_bonus_crit_rate", 0.0))
	var bonus_armor_pen: float = float(skill_effect.get("skill_bonus_armor_pen", 0.0))

	var total_crit_rate: float = clampf(eff_crit_rate + bonus_crit_rate, 0.0, 1.0)
	var total_armor_pen: float = clampf(eff_armor_pen + bonus_armor_pen, 0.0, 1.0)

	# 난수 없는 확정 치명타 판정 (100% 이상 즉시 치명타, 미만 시 누적 치명타 게이지로 결정론적 발동)
	var is_crit: bool = false
	if total_crit_rate >= 1.0:
		is_crit = true
	elif total_crit_rate > 0.0 and attacker.has("crit_gauge"):
		var gauge: float = float(attacker["crit_gauge"]) + total_crit_rate
		if gauge >= 1.0:
			is_crit = true
			gauge -= 1.0
		if mutate_crit_gauge:
			attacker["crit_gauge"] = gauge

	var applied_crit_mult: float = eff_crit_dmg if is_crit else 1.0

	var res: Dictionary = calculate_damage_detailed(
		eff_atk,
		target_def,
		eff_atk_elem,
		str(defender.get("element", "NONE")),
		skill_mult,
		eff_dmg_bonus,
		applied_crit_mult,
		total_armor_pen,
		eff_final_mult,
		flat_damage
	)
	var def_taken_mult: float = StatusEffectManager.get_damage_taken_multiplier(defender)
	if def_taken_mult < 0.999:
		res["damage"] = maxi(1, roundi(float(res["damage"]) * def_taken_mult))
	res["is_crit"] = is_crit
	res["damage_type"] = dmg_type
	res["crit_multiplier"] = applied_crit_mult
	res["total_crit_rate"] = total_crit_rate
	res["total_armor_pen"] = total_armor_pen
	res["effective_element"] = eff_atk_elem
	res["element_resonance_bonus"] = res_bonus
	return res


## 힐 스킬 및 기본 치유 계산: heal_power + AP(마법) 보정 + rank_bonuses["heal_pct"] + 결정론적 치명 치유(1.5배)
func calculate_heal_detailed(
	healer: Dictionary,
	target: Dictionary,
	skill_mult: float = 1.0,
	mutate_crit_gauge: bool = true
) -> Dictionary:
	if healer.is_empty():
		return {"heal": 1, "is_crit": false, "crit_multiplier": 1.0, "emergency_bonus": false}

	var eff_heal_power: float = maxf(
		0.0,
		float(healer.get("heal_power", 0))
		+ float((healer.get("passive_bonuses", {}) as Dictionary).get("heal_power", 0.0))
	)
	var eff_ap: float = StatusEffectManager.get_effective_stat(healer, "ap")
	var base_power: float = (eff_heal_power + eff_ap * 0.45) if eff_heal_power > 0.0 else maxf(10.0, eff_ap * 0.90)
	var rank_heal_pct: float = float((healer.get("rank_bonuses", {}) as Dictionary).get("heal_pct", 0.0))
	var emergency_bonus: bool = false
	if not target.is_empty() and str(healer.get("sub_trait", "")) == "EMERGENCY_HEAL":
		var t_max: float = maxf(1.0, StatusEffectManager.get_effective_stat(target, "max_hp"))
		if float(target.get("hp", 0)) / t_max <= 0.40:
			emergency_bonus = true

	var raw_heal: float = base_power * maxf(0.1, skill_mult) * (1.0 + rank_heal_pct)
	if emergency_bonus:
		raw_heal *= 1.40

	var crit_rate: float = clampf(StatusEffectManager.get_effective_stat(healer, "crit_rate"), 0.0, 1.0)
	var is_crit: bool = false
	if crit_rate >= 1.0:
		is_crit = true
	elif crit_rate > 0.0 and healer.has("crit_gauge"):
		var gauge: float = float(healer["crit_gauge"]) + crit_rate
		if gauge >= 1.0:
			is_crit = true
			gauge -= 1.0
		if mutate_crit_gauge:
			healer["crit_gauge"] = gauge

	var crit_mult: float = 1.5 if is_crit else 1.0
	var final_heal: int = maxi(1, roundi(raw_heal * crit_mult))
	return {
		"heal": final_heal,
		"is_crit": is_crit,
		"crit_multiplier": crit_mult,
		"emergency_bonus": emergency_bonus,
	}
