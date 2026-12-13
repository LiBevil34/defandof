# defandof 전수 감사 리포트 — [파트 2] 데이터 무결성 · 에디터 직렬화 · 세이브 안전성

| 심각도 | 건수 | 핵심 요약 |
| :---: | :---: | :--- |
| 🔴 치명 | 3건 | 던전 저장 시 필드 3종 유실 · 전투 중 저장 어뷰징 미차단 · 전멸 시 시나리오 자동저장 미갱신 및 수동 슬롯 덮어쓰기 |
| 🟡 주의 | 5건 | SSR 장비 깨진 스킬 ID · 포탑 저장 시 `boss_siege_bonus` 유실 · JSON 5종 공백 비대화(최대 77%) · 구획/던전 중복 키 충돌 · 연속전투 세이브 가드 미연동 |
| 🟢 개선 | 2건 | 적 티어 하향 시 구 `boss_config` 잔존 · `world_sectors.json` 빈 필드 정리 |

---

## 🔴 치명

#### 1. 데이터 에디터 던전 저장 시 핵심 필드 3종 전면 유실
- **위치:** `scripts/autoload/DataManager.gd:3053-3067, 3099-3117` (`save_dungeon`, `_write_dungeons_file`)
- **문제:** `data/dungeons.json`에 정의된 `boss_tier`, `preferred_elements`, `relic_draft_on_clear` 필드가 `save_dungeon()`과 `_write_dungeons_file()` 직렬화 대상에서 완전히 누락되어 있습니다.
- **영향:** `DataEditorScene`에서 던전 1개만 수정·저장해도 `dungeons.json` 전체가 덮어써지며 5개 던전 모두의 보스 티어·추천 속성·미니던전 유물 드래프트 설정이 영구 삭제됩니다.
- **수정 방향:** `save_dungeon()`에서 기존 던전(`dungeon_map`) 폴백으로 위 3개 필드를 보존하고 `_write_dungeons_file()` 출력 딕셔너리에 포함하세요.

#### 2. 전투 중 수동 저장 미차단으로 전투 초기화·회피 어뷰징 가능
- **위치:** `scripts/MainGame.gd:559-566`, `scripts/dungeon/OffenseScene.gd:856-895`
- **문제:** 상단 `[저장]` 버튼(`_on_save_pressed`)이 `_is_game_over`만 검사하고 오펜스 전투 중(`_in_offense_combat == true`)이나 디펜스 웨이브 진행 중 저장을 차단하지 않으며, 전투 중 아군 HP 손실과 전투 진행 플래그도 저장되지 않습니다.
- **영향:** 오펜스·연속전투 패배 직전이나 디펜스 위기 시 `[저장]` 후 로드하면 전투가 취소되고 직전 체력(오펜스) 또는 배치 준비 단계(디펜스)로 되돌아가 로그라이크 단일 런에서도 패널티 없이 재도전할 수 있습니다.
- **수정 방향:** `_in_offense_combat == true`이거나 방어전 웨이브가 진행 중일 때 `[저장]` 버튼을 비활성화(차단)하도록 가드를 추가하세요.

#### 3. 전멸 직후 시나리오 자동저장 미갱신 및 수동 슬롯 강제 덮어쓰기
- **위치:** `scripts/MainGame.gd:242-247`, `scripts/autoload/SaveManager.gd:277-290`
- **문제:** 오펜스 전멸 시 `_on_offense_battle_finished(false)`가 `SaveManager.save_current_run()`만 호출하는데, 시나리오 모드에서는 자동저장(`save_autosave.json`)이 아닌 수동 슬롯(`save_slot_N.json`)을 덮어씁니다.
- **영향:** 시나리오 모드에서 파티가 전멸하면 플레이어의 수동 세이브 슬롯이 의도와 다르게 덮어써지고, 반대로 `save_autosave.json`에는 전멸 전 상태가 그대로 남아 자동저장 로드로 전멸 패널티를 우회할 수 있습니다.
- **수정 방향:** 전멸 확정 저장 호출을 `SaveManager.autosave_current_run()`으로 변경해 로그라이크는 런 파일을, 시나리오는 자동저장 슬롯을 갱신하고 수동 슬롯을 보존하세요.

---

## 🟡 주의

#### 1. SSR 장비 `eq_aegis_plate`의 깨진 패시브 스킬 ID 참조
- **위치:** `data/equipments.json:595` (`eq_aegis_plate.passive_skill_id`)
- **문제:** 연구소 명장 주조술로 해금되는 SSR 갑옷 `성채 수호자의 룬 판금갑`(`eq_aegis_plate`)이 `data/skills.json`에 존재하지 않는 `"skill_passive_iron_resolve"`를 참조하고 있습니다.
- **영향:** 해당 종결급 SSR 방어구를 제작·장착해도 오펜스·디펜스 전투에서 장비 패시브 효과가 전혀 발동하지 않습니다.
- **수정 방향:** `data/skills.json`에 `skill_passive_iron_resolve` 패시브 스킬을 추가하거나 기존 유효 패시브 스킬 ID로 교체하세요.

#### 2. 데이터 에디터 포탑 저장 시 `boss_siege_bonus` 필드 유실
- **위치:** `scripts/autoload/DataManager.gd:3915-3930, 3962-3987`, `data/towers.json:39-46` (`tower_ballista_pierce`)
- **문제:** `tower_ballista_pierce`(철갑 파쇄 발리스타)가 보유한 `"boss_siege_bonus": 0.3` 필드가 `save_tower()`와 `_write_towers_file()` 직렬화에서 누락되어 있습니다.
- **영향:** `DataEditorScene`에서 포탑을 하나라도 저장하면 `data/towers.json`에서 `boss_siege_bonus`가 삭제되어 보스·공성병기 +30% 추가 피해 특성이 사라집니다.
- **수정 방향:** `save_tower()`에서 기존 포탑의 `boss_siege_bonus`를 보존·편집하고 `_write_towers_file()`에서 0 초과 시 기록하세요.

#### 3. `world_sectors.json` 포함 핵심 JSON 5종의 과도한 들여쓰기 공백 비대화
- **위치:** `data/world_sectors.json`(155.6KB), `data/skills.json`(134.9KB), `data/enemies.json`(73.3KB), `data/classes.json`(58.3KB), `data/equipments.json`(45.0KB)
- **문제:** `world_sectors.json`이 약 156KB인 원인은 고정 그리드 하드코딩이 아니라 PowerShell `ConvertTo-Json` 특유의 과다 들여쓰기(최대 105칸, 전체의 **77.0% / 122.8KB**가 선행 공백, 실데이터 30.3KB) 때문이며, 나머지 4개 파일도 51~63%가 동일한 선행 공백입니다.
- **영향:** 핵심 JSON 5종 합계 478.3KB 중 약 307KB(64%)가 불필요한 공백이라 초기 로딩 파싱·빌드 복사·Git diff 가독성이 저하됩니다.
- **수정 방향:** 5개 JSON 파일을 Godot 표준 탭(`\t`) 또는 2칸 들여쓰기로 재포맷해 데이터 손실 없이 `world_sectors.json`을 약 38KB 수준(약 75% 절감)으로 슬림화하세요.

#### 4. `dungeons.json`과 `world_sectors.json` 간 중복 키 및 에디터 수정 미반영
- **위치:** `data/dungeons.json` (`dun_outer_wasteland`, `dun_frost_frontier`, `dun_ashen_keep`), `data/world_sectors.json`, `scripts/dungeon/DungeonMapScene.gd:511-512, 5306-5312`
- **문제:** `FIELD_GRID` 던전 3종과 `world_sectors.json`의 22개 구획 모두에 `grid_width`, `grid_height`, `difficulty_bonus`, `drop_equipment_ids`가 서로 다른 값으로 중복 정의되어 있으며 런타임에는 `world_sectors.json` 값이 우선 덮어씁니다.
- **영향:** `DataEditorScene`에는 `dungeons.json` 편집 탭만 있고 구획 편집 탭이 없어, 에디터에서 필드 던전의 크기·난이도·드랍 장비를 수정해도 실제 구획 탐험에 반영되지 않습니다.
- **수정 방향:** 필드 구획 메타의 단일 기준을 `world_sectors.json`으로 통일하거나, `DataEditorScene`에서 구획 우선 덮어쓰기 안내 및 구획 메타 편집 기능을 제공하세요.

#### 5. 연속전투 세이브 가드가 활성 구획 `grid_state`에 미동기화
- **위치:** `scripts/dungeon/OffenseScene.gd:856-895`, `scripts/dungeon/DungeonMapScene.gd:1241-1263, 5334-5335`
- **문제:** `_sync_multi_wave_save_guard()`가 `multi_wave_active`와 안전 좌표를 `GlobalData.field_dungeon_state`와 `active_mini_dungeon_state`에만 쓰고, 실제 구획 복원 원본인 `world_sector_state["sectors"][sid]["grid_state"]`에는 반영하지 않으며 복원 로직에서도 읽지 않습니다.
- **영향:** 구획 기반 연속전투에서 세이브 가드 메타데이터가 실제 복원 경로에 전달되지 않아 방어 로직이 제 기능을 하지 못합니다.
- **수정 방향:** `_sync_multi_wave_save_guard()`에서 활성 구획의 `grid_state`도 함께 갱신하고, `DungeonMapScene._restore_field_state_from_dict()`에서 해당 안전 좌표를 복원하도록 연결하세요.

---

## 🟢 개선

#### 1. 적 에디터에서 `BOSS` 티어 하향 저장 시 기존 `boss_config` 잔존
- **위치:** `scripts/ui/DataEditorScene.gd:5253-5254`, `scripts/autoload/DataManager.gd:3703, 3771-3773`
- **문제:** `BOSS` 티어 적을 `MINIBOSS`/`ELITE`로 하향 저장할 때 `DataEditorScene`이 `boss_config` 키를 생략해 `DataManager.save_enemy()`가 이전 `boss_config`를 그대로 복원해 저장합니다.
- **영향:** 비보스 적 JSON 항목에 사용되지 않는 `boss_config` 블록이 남아 데이터 일관성이 흐려집니다.
- **수정 방향:** `tier_val != "BOSS"`일 때 `DataEditorScene`이 `"boss_config": {}`를 명시 전달해 기존 보스 설정을 정리하세요.

#### 2. `world_sectors.json` 내 미사용 빈 필드(`large_camp_wave_templates`) 정리
- **위치:** `data/world_sectors.json` (22개 구획 전체)
- **문제:** 22개 구획 모두에 비어 있는 `large_camp_wave_templates` 필드가 반복 존재하며 실제 대형 야영지 웨이브 수는 `placement.large_camp_waves`를 사용합니다.
- **영향:** 구획 스키마 파악 시 실제 사용 필드와 혼동될 수 있습니다.
- **수정 방향:** 커스텀 웨이브가 없는 구획에서는 `large_camp_wave_templates` 키를 생략하도록 스키마를 정리하세요.

---

## ✅ 정상 확인 요약
- **JSON 전체 파싱:** `data/` 하위 총 103개 JSON(`heroes/`, `events/`, `stories/` 포함) 파싱 오류 0건. 깨진 ID 참조는 `eq_aegis_plate` 1건 외 전원 정상.
- **에디터 핵심 필드 보존:** `element`, `fixed_element`, `enemy_tier`, `boss_config`(BOSS 편집 시), `deploy_cost`, `relics.json`(10개 필드), `temperaments.json`(18개 스탯 키 전원 일치), 에셋 경로(`portrait_path`, `sprite_path`, `icon_path`, `illustration_path`, `base_enemy_id`) 정상 보존 확인.
- **멀티 세이브 및 마이그레이션:** 시나리오 3슬롯+자동저장 / 로그라이크 단일 런 파일 분리, 보유 유물(`owned_relics`)·구획 영속 상태(`world_sector_state`)·파티 프리셋·연구·코스트(`deploy_cost`, `sector_command_cost_bonus`) 저장·복원 및 구 단일 세이브 자동 마이그레이션(`SaveManager.gd:38-66`, `GlobalData.gd:7138-7175`) 정상 확인.
