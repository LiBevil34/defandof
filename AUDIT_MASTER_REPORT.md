# defandof 전수 감사 통합 리포트 (파트 1 · 2 · 3)

> 런타임·Export·핵심 시스템(파트 1), 데이터 무결성·에디터 직렬화·세이브 안전성(파트 2), UI/UX·`GEMINI.md`·데드 코드·리팩터링(파트 3)의 전수 감사 결과를 심각도 순으로 통합 정리한 마스터 보고서입니다.

| 심각도 | 총 건수 (파트 1 / 2 / 3) | 핵심 요약 |
| :---: | :---: | :--- |
| 🔴 치명 | **5건** (2 / 3 / 0) | `SoundManager` `CanvasItem.position` 타입 오류 · 유물 드래프트 콜백 불일치 · 던전 저장 필드 3종 유실 · 전투 중 저장 어뷰징 · 전멸 시 수동 슬롯 덮어쓰기 |
| 🟡 주의 | **16건** (6 / 5 / 5) | SFX 버스/경로/무음 · `FIELD_BOSS` 점령/유물 누락 · AI/툴팁 속성 누락 · 구획 파견 검증 · SSR 깨진 스킬 ID · 포탑 필드 유실 · JSON 5종 공백 비대화 · 모달 뒤 단축키 누수 · `HelpGuideOverlay` 오표기 6건 · 에디터 `follow_focus` 15곳 |
| 🟢 개선 | **10건** (3 / 2 / 5) | 방어전 소환수·중간보스 통계 구분 · 유물 콜백 규약 단일화 · `boss_config` 잔존 · 빈 필드/미사용 `MainTestUI`/구 던전 데드 코드 정리 · 초대형 스크립트 상위 5개 안전 분리 |

---

## 🔴 치명 (5건)

#### 1. [파트 1] `SoundManager.trigger_camera_shake()`의 `CanvasItem.position` 정적 타입 오류
- **위치:** `scripts/autoload/SoundManager.gd:301, 310, 313, 317, 334`
- **문제:** `trigger_camera_shake(target: CanvasItem, ...)`에서 `CanvasItem` 타입 매개변수에 `.position` 프로퍼티를 직접 읽기/쓰기합니다. Godot 4에서 `position`은 `Node2D`와 `Control`에만 정의되어 있고 상위 `CanvasItem`에는 없습니다.
- **영향:** GDScript 정적 타입 검사 실패로 오토로드 `SoundManager` 자체가 파싱·로드 실패할 수 있습니다.
- **수정 방향:** 매개변수를 `Control`로 제한하거나 `target is Control` / `target is Node2D` 분기(또는 `target.get("position")`·`target.set("position", ...)`)로 안전하게 접근하세요.

#### 2. [파트 1] 유물 드래프트 완료 콜백 인자 개수·타입 불일치
- **위치:** `scripts/dungeon/DungeonMapScene.gd:5975, 5992, 6044`, `scripts/ui/RelicDraftOverlay.gd:295, 305`, `scripts/autoload/GlobalData.gd:8012, 8054`
- **문제:** `DungeonMapScene.gd`의 대형야영지(`5975`)·미니던전(`5992`)·구획 점령(`6044`) 호출처는 1인자 람다 `func(_picked: Dictionary) -> void`를 전달하지만, `RelicDraftOverlay.gd:295, 305`는 정상 종료 시 `cb.call(relic_id, false, 0)` / `cb.call("", true, _skip_gold)`로 3인자 `(String, bool, int)`를 호출합니다.
- **영향:** 유물 선택·건너뛰기 시 런타임 인자 불일치 오류로 콜백이 실행되지 않아, 직후 구획 점령 축하 모달과 `sector_clear` 유물 드래프트(`5976-5977`, `5987-5988`), 가방 자동 오픈(`5989-5990`), HUD 갱신(`6045`)이 누락됩니다.
- **수정 방향:** `RelicDraftOverlay`와 `GlobalData.offer_relic_draft()` 폴백(`8012`) 모두 `{"id", "skipped", "skip_gold"}` 1인자 `Dictionary`로 콜백 규약을 통일하세요.

#### 3. [파트 2] 데이터 에디터 던전 저장 시 핵심 필드 3종 전면 유실
- **위치:** `scripts/autoload/DataManager.gd:3053-3067, 3099-3117` (`save_dungeon`, `_write_dungeons_file`)
- **문제:** `data/dungeons.json`에 정의된 `boss_tier`, `preferred_elements`, `relic_draft_on_clear` 필드가 `save_dungeon()`과 `_write_dungeons_file()` 직렬화 대상에서 완전히 빠져 있습니다.
- **영향:** `DataEditorScene`에서 던전 1개만 저장해도 `dungeons.json` 전체가 덮어써지며 5개 던전 모두의 보스 티어·추천 속성·미니던전 유물 드래프트 설정이 영구 삭제됩니다.
- **수정 방향:** `save_dungeon()`에서 기존 던전(`dungeon_map`) 폴백으로 3개 필드를 보존하고 `_write_dungeons_file()` 출력 딕셔너리에 포함하세요.

#### 4. [파트 2] 전투 중 수동 저장 미차단으로 전투 초기화·회피 어뷰징 가능
- **위치:** `scripts/MainGame.gd:559-566`, `scripts/dungeon/OffenseScene.gd:856-895`
- **문제:** 상단 `[저장]` 버튼(`_on_save_pressed`)이 `_is_game_over`만 검사하고 오펜스 전투 중(`_in_offense_combat == true`)이나 디펜스 웨이브 진행 중 저장을 차단하지 않으며, 전투 중 아군 HP 손실과 전투 진행 플래그도 저장되지 않습니다.
- **영향:** 오펜스·연속전투 패배 직전이나 디펜스 위기 시 `[저장]` 후 로드하면 전투가 취소되고 직전 체력(오펜스) 또는 배치 준비 단계(디펜스)로 되돌아가 로그라이크 단일 런에서도 패널티 없이 재도전할 수 있습니다.
- **수정 방향:** `_in_offense_combat == true`이거나 방어전 웨이브 진행 중에는 `[저장]` 버튼을 비활성화(차단)하세요.

#### 5. [파트 2] 전멸 직후 시나리오 자동저장 미갱신 및 수동 슬롯 강제 덮어쓰기
- **위치:** `scripts/MainGame.gd:242-247`, `scripts/autoload/SaveManager.gd:277-290`
- **문제:** 오펜스 전멸 시 `_on_offense_battle_finished(false)`가 `SaveManager.save_current_run()`만 호출하는데, 시나리오 모드에서는 자동저장(`save_autosave.json`)이 아닌 수동 슬롯(`save_slot_N.json`)을 덮어씁니다.
- **영향:** 시나리오 모드에서 파티 전멸 시 플레이어가 보관한 수동 슬롯이 의도와 다르게 덮어써지고, `save_autosave.json`에는 전멸 전 상태가 그대로 남아 자동저장 로드로 전멸 패널티를 우회할 수 있습니다.
- **수정 방향:** 전멸 확정 시 `SaveManager.autosave_current_run()`을 호출해 로그라이크는 런 파일을, 시나리오는 자동저장 슬롯을 갱신하고 수동 슬롯은 보존하세요.

---

## 🟡 주의 (16건)

#### 1. [파트 1] `SoundManager` SFX 오디오 버스 초기화 순서 불일치로 볼륨 슬라이더 무력화
- **위치:** `scripts/autoload/SoundManager.gd:60-64, 76-81`, `scripts/autoload/AssetManager.gd:30-33, 806-812`, `scripts/MainGame.gd:1245`
- **문제:** `default_bus_layout.tres`가 없고 `AssetManager._ready()`가 `"SFX"` 버스를 미리 생성하지 않아, `SoundManager._ready()` 시점에 풀 플레이어 8개가 모두 `"Master"` 버스에 고정됩니다. 이후 `AssetManager.play_bgm()`이 `"SFX"` 버스를 지연 생성하면 `SoundManager._compute_player_volume_db()`가 `has_sfx_bus == true`로 판단해 `sfx_volume` 곱셈을 생략합니다.
- **영향:** 플레이어는 `"Master"` 버스에 남은 채 볼륨 곱셈만 빠져 SFX 볼륨 슬라이더 조절(0 음소거 제외)이 반영되지 않습니다.
- **수정 방향:** `SoundManager._ready()` 또는 `AssetManager._ready()` 시점에 `"BGM"`/`"SFX"` 버스를 선행 생성하거나, `SoundManager` 재생 직전에 플레이어 버스를 `"SFX"`로 동기화하세요.

#### 2. [파트 1] `FIELD_BOSS` 격파 후 구획 점령 보상·`sector_clear` 유물 드래프트 누락 경로
- **위치:** `scripts/dungeon/DungeonMapScene.gd:3305-3311, 3519-3538, 418-420, 4954-4956`
- **문제:** `FIELD_BOSS` 격파로 구획이 점령(`conquered_now == true`)되면 `_pending_post_relic_conquest`에 저장하고 모달에서 3개 버튼을 제시하지만, 첫 번째 버튼(`_on_field_boss_modal_continue`)만 이를 소비합니다.
- **영향:** `"전투 후 가방/포션 정비"`(`4954-4956`) 또는 `"바로 마을(정산)로 귀환"`(`418-420`)을 선택하면 구획 점령 축하 모달과 `sector_clear` 유물 드래프트가 영구 누락됩니다.
- **수정 방향:** 세 버튼 모두 `_pending_post_relic_conquest`가 존재하면 점령 축하 모달 및 유물 드래프트를 먼저 처리한 뒤 후속 행동(가방/귀환)을 이어가게 연결하세요.

#### 3. [파트 1] 공격전 AI 스마트 타겟팅·적 툴팁 예상 피해에서 스킬 속성/유형 누락
- **위치:** `scripts/dungeon/OffenseScene.gd:3082-3093, 3904-3910`
- **문제:** 실제 스킬 실행(`2312-2317`)과 달리 자동전투 스마트 타겟팅(`_pick_smart_target_for_skill`)과 적 호버 툴팁 예상 피해 계산이 `skill["effects"]` 원시 딕셔너리만 전달해 상위 스킬의 `element`·`damage_type`·`is_skill`을 주입하지 않습니다.
- **영향:** 자동전투 AI 타겟 우선순위와 적 툴팁 예상 피해 표시에서 속성 상성·속성 공명(+10%/+22%)·AD/AP 구분이 누락됩니다.
- **수정 방향:** 두 위치 모두 `eff.duplicate()`에 스킬의 `element`, `damage_type`, `"is_skill": true`를 주입해 `CombatCalculator`에 전달하세요.

#### 4. [파트 1] 예비 파티 구획 파견 시 코스트·1군 중복 미검증 및 주둔/파견 이중 보상
- **위치:** `scripts/autoload/GlobalData.gd:5188-5218, 6962-7004`
- **문제:** 마을 주둔 계산(`calculate_reserve_party_benefits()`, `5204, 5210`)은 `deploy_cost` 초과 차단 및 1군 중복 제외를 수행하지만, 구획 파견(`_get_valid_dispatched_heroes_for_party()`, `assign_party_to_sector()`)은 둘 다 검증하지 않습니다. 또한 `calculate_reserve_party_benefits()`가 구획 파견 중인 파티를 제외하지 않습니다.
- **영향:** 1군 영웅을 2군에 중복 편성해 구획 파견(보급 ×1.5 + 일일 순찰 EXP)을 우회 수령할 수 있으며, 구획 파견 파티가 동시에 마을 성벽 주둔 보너스·근교 조달까지 이중 적용됩니다.
- **수정 방향:** `_get_valid_dispatched_heroes_for_party()`에 `is_party_within_deploy_cost()` 및 1군 중복 제외를 추가하고, 구획 파견 파티의 성벽 주둔 중복 여부를 정책에 맞게 분리하세요.

#### 5. [파트 1] Export 오디오 폴더 경로 이원화 (`data/audio/` vs `assets/audio/`)
- **위치:** `addons/export_data_copier/export_data_copier.gd:7-9`, `scripts/autoload/SoundManager.gd:97-125`, `scripts/autoload/AssetManager.gd:838-839`
- **문제:** `export_data_copier.gd`는 `res://data`만 재귀 복사해 `relics.json`·`temperaments.json`·`world_sectors.json`과 `res://data/audio/`는 복사되지만, 프로젝트에는 `res://data/audio/`가 미생성 상태이고 빈 `res://assets/audio/`만 존재하며 `AssetManager`와 `SoundManager`의 탐색 경로가 다릅니다.
- **영향:** 추후 루트 `audio/`나 `assets/audio/`에 외부 교체 오디오를 추가하면 빌드 출력 디렉터리에 복사되지 않고 `SoundManager`도 인식하지 못합니다.
- **수정 방향:** 오디오 외부 교체 표준 경로를 `res://data/audio/`로 일원화해 디렉터리 안내를 배치하거나 `export_data_copier.gd`에 오디오 동기화 규칙을 명시하세요.

#### 6. [파트 1] 유물 드래프트 출처 한글 라벨 누락 (`mini_dungeon`, `sector_clear`)
- **위치:** `scripts/ui/RelicDraftOverlay.gd:308-319`, `scripts/dungeon/DungeonMapScene.gd:5992, 6044`
- **문제:** `DungeonMapScene.gd`가 전달하는 `"mini_dungeon"`과 `"sector_clear"` 태그가 `RelicDraftOverlay._format_source_tag_korean()` 분기에 없습니다(`"miniboss"`, `"mini_dungeon_boss"`만 정의됨).
- **영향:** 미니던전·구획 점령 유물 드래프트 제목에 영문 원문(`★ 유물 선택 — mini_dungeon`, `★ 유물 선택 — sector_clear`)이 노출됩니다.
- **수정 방향:** `_format_source_tag_korean()`에 `"mini_dungeon"`과 `"sector_clear"` 한글 케이스를 추가하세요.

#### 7. [파트 2] SSR 장비 `eq_aegis_plate`의 깨진 패시브 스킬 ID 참조
- **위치:** `data/equipments.json:595` (`eq_aegis_plate.passive_skill_id`)
- **문제:** 연구소 명장 주조술로 해금되는 SSR 갑옷 `성채 수호자의 룬 판금갑`(`eq_aegis_plate`)이 `data/skills.json`에 존재하지 않는 `"skill_passive_iron_resolve"`를 참조하고 있습니다.
- **영향:** 해당 종결급 SSR 방어구를 제작·장착해도 오펜스·디펜스 전투에서 장비 패시브 효과가 전혀 발동하지 않습니다.
- **수정 방향:** `data/skills.json`에 `skill_passive_iron_resolve` 패시브 스킬을 추가하거나 기존 유효 패시브 스킬 ID로 교체하세요.

#### 8. [파트 2] 데이터 에디터 포탑 저장 시 `boss_siege_bonus` 필드 유실
- **위치:** `scripts/autoload/DataManager.gd:3915-3930, 3962-3987`, `data/towers.json:39-46` (`tower_ballista_pierce`)
- **문제:** `tower_ballista_pierce`(철갑 파쇄 발리스타)의 `"boss_siege_bonus": 0.3` 필드가 `save_tower()`와 `_write_towers_file()` 직렬화에서 누락되어 있습니다.
- **영향:** `DataEditorScene`에서 포탑을 하나라도 저장하면 `data/towers.json`에서 `boss_siege_bonus`가 삭제되어 보스·공성병기 +30% 추가 피해 특성이 사라집니다.
- **수정 방향:** `save_tower()`에서 기존 포탑의 `boss_siege_bonus`를 보존·편집하고 `_write_towers_file()`에서 0 초과 시 기록하세요.

#### 9. [파트 2] `world_sectors.json` 포함 핵심 JSON 5종의 과도한 들여쓰기 공백 비대화
- **위치:** `data/world_sectors.json`(155.6KB), `data/skills.json`(134.9KB), `data/enemies.json`(73.3KB), `data/classes.json`(58.3KB), `data/equipments.json`(45.0KB)
- **문제:** `world_sectors.json`이 156KB인 원인은 고정 그리드 하드코딩이 아니라 PowerShell `ConvertTo-Json` 특유의 과다 들여쓰기(최대 105칸, 전체의 **77.0% / 122.8KB**가 선행 공백, 실데이터 30.3KB) 때문이며, 나머지 4개 파일도 51~63%가 동일한 공백입니다.
- **영향:** 5개 JSON 합계 478.3KB 중 약 307KB(64%)가 불필요한 공백이라 파싱·빌드 복사·diff 가독성이 저하됩니다.
- **수정 방향:** 5개 JSON 파일을 Godot 표준 탭(`\t`) 또는 2칸 들여쓰기로 재포맷해 데이터 손실 없이 `world_sectors.json`을 약 38KB 수준(약 75% 절감)으로 슬림화하세요.

#### 10. [파트 2] `dungeons.json`과 `world_sectors.json` 간 중복 키 및 에디터 수정 미반영
- **위치:** `data/dungeons.json` (`dun_outer_wasteland`, `dun_frost_frontier`, `dun_ashen_keep`), `data/world_sectors.json`, `scripts/dungeon/DungeonMapScene.gd:511-512, 5306-5312`
- **문제:** `FIELD_GRID` 던전 3종과 `world_sectors.json` 22개 구획 모두에 `grid_width`, `grid_height`, `difficulty_bonus`, `drop_equipment_ids`가 서로 다른 값으로 중복 정의되어 있으며 런타임에는 `world_sectors.json` 값이 우선 덮어씁니다.
- **영향:** `DataEditorScene`에는 `dungeons.json` 편집 탭만 있어 에디터에서 필드 던전의 크기·난이도·드랍 장비를 수정해도 실제 구획 탐험에 반영되지 않습니다.
- **수정 방향:** 필드 구획 메타의 단일 기준을 `world_sectors.json`으로 통일하거나, `DataEditorScene`에 구획 덮어쓰기 안내 및 구획 메타 편집 기능을 추가하세요.

#### 11. [파트 2] 연속전투 세이브 가드가 활성 구획 `grid_state`에 미동기화
- **위치:** `scripts/dungeon/OffenseScene.gd:856-895`, `scripts/dungeon/DungeonMapScene.gd:1241-1263, 5334-5335`
- **문제:** `_sync_multi_wave_save_guard()`가 `multi_wave_active`와 안전 좌표를 `GlobalData.field_dungeon_state`와 `active_mini_dungeon_state`에만 쓰고, 실제 구획 복원 원본인 `world_sector_state["sectors"][sid]["grid_state"]`에는 반영하지 않으며 복원 로직에서도 읽지 않습니다.
- **영향:** 구획 기반 연속전투에서 세이브 가드 메타데이터가 실제 복원 경로에 전달되지 않아 사문화된 방어 코드로 남습니다.
- **수정 방향:** `_sync_multi_wave_save_guard()`에서 활성 구획의 `grid_state`도 함께 갱신하고, `DungeonMapScene._restore_field_state_from_dict()`에서 해당 안전 좌표를 복원하도록 연결하세요.

#### 12. [파트 3] 전투 씬 단축키 입력이 최상위 모달 뒤로 누수 (`is_blocking_overlay_visible` 미검사)
- **위치:** `scripts/defense/DefenseScene.gd:184-191`, `scripts/dungeon/OffenseScene.gd:252-295`
- **문제:** `DefenseScene._unhandled_input()`(`R`/`3`)과 `OffenseScene._unhandled_input()`(`1`/`2`/`3`/`R`)이 `GlobalData.is_blocking_overlay_visible()`을 검사하지 않으며, 마을·전투 내부 모달 다수가 `register_blocking_overlay()`에 미등록 상태입니다.
- **영향:** 상세 팝업, 도움말, 전투 리포트, 달력, 설정창이 열린 상태에서 숫자·`R` 키를 누르면 모달 뒤의 스킬·궁극기가 의도치 않게 발동합니다.
- **수정 방향:** 두 전투 씬의 `_unhandled_input()` 최상단에 `if GlobalData.is_blocking_overlay_visible(): return` 가드를 추가하고 주요 내부 모달을 등록하세요.

#### 13. [파트 3] 방어전 보스 HUD·배너의 `1280x720` 전장 상단 가림 및 라벨 잘림 위험
- **위치:** `scripts/defense/DefenseScene.gd:2996-3136`, `scenes/dungeon/OffenseScene.tscn:248` (`BossHpTextLabel`)
- **문제:** 방어전 `_boss_hud_panel`(`y: 8~96`, 폭 620px)과 `_boss_banner_panel`(`y: 104~176`, 폭 660px)이 `battlefield` 위에 절대 좌표로 겹쳐 배치되며, `_boss_name_label`·`_boss_charge_label`과 공격전 `BossHpTextLabel`에 `clip_text` 및 말줄임 설정이 없습니다.
- **영향:** `1280x720` 월말 보스 방어전 시 1~2레인 시인성이 저하되고, 긴 보스 칭호나 행동 예고 출력 시 패널이 팽창하거나 바 영역을 벗어납니다.
- **수정 방향:** 방어전 보스 HUD를 `hud_vbox` 슬롯으로 편입하거나 컴팩트화하고, 양쪽 보스 이름·HP·차지 라벨에 `clip_text = true`와 말줄임 처리를 적용하세요.

#### 14. [파트 3] `HelpGuideOverlay.gd`의 핵심 수치·규칙 설명과 실제 코드 불일치 (6건)
- **위치:** `scripts/ui/HelpGuideOverlay.gd:298, 303-305, 319, 324, 334-338, 353`
- **문제:** ① 8대 속성을 "6대 속성"(얼음·바람 누락)으로 오표기(`303-305`), ② 일일 급여에 미반영되는 "레벨 비례" 표기(`298`), ③ 방어전에는 없는 "지휘 코스트 한도" 표기(`319`), ④ 21종 중 20종이 비중첩인 유물을 일반 중첩처럼 안내(`338`), ⑤ 확률 드랍인 대형야영지(45%/60%)·미니던전(40%) 유물을 확정처럼 서술(`334-335, 353`), ⑥ 이미 구현된 구획 파견을 "기반 마련"으로 구버전 표기(`324`).
- **영향:** 플레이어가 실제 게임 규칙과 다른 정보를 보고 육성·편성·파밍을 잘못 판단합니다.
- **수정 방향:** `HelpGuideOverlay.gd`의 6개 문구를 실제 데이터·로직에 맞춰 일괄 현행화하세요.

#### 15. [파트 3] `DataEditorScene` `ScrollContainer` 15곳의 `follow_focus = false` 누락 (`GEMINI.md` 3원칙 위반)
- **위치:** `scenes/ui/DataEditorScene.tscn:99, 490, 837, 1059, 1451, 1744, 1832, 1906, 2028, 2041, 2114, 2299`, `scripts/ui/DataEditorScene.gd:1289, 2157, 2214`
- **문제:** `DataEditorScene`의 씬 정의 `ScrollContainer` 12곳과 동적 생성 `ScrollContainer` 3곳에 `follow_focus = false`가 누락되어 있습니다.
- **영향:** `1280x720` 해상도에서 입력칸 간 포커스 이동 시 상단 행이 의도치 않게 스크롤되어 잘립니다.
- **수정 방향:** 해당 15곳의 `ScrollContainer`에 `follow_focus = false`를 일괄 추가하세요.

#### 16. [파트 3] 구 오디오 호출(`AssetManager.play_sfx`) 잔존으로 일부 UI/스토리 효과음 무음 처리
- **위치:** `scripts/management/TownPhaseScene.gd:3924, 3937`, `scripts/ui/StoryPlayerOverlay.gd:391`, `scripts/autoload/AssetManager.gd:871-882`
- **문제:** 상점 구매 2곳과 스토리 효과음 1곳이 여전히 빈 `res://assets/audio/sfx/`를 탐색하는 구 `AssetManager.play_sfx()`를 호출합니다.
- **영향:** 해당 시점에 절차적 신스 폴백이나 `data/audio/` 커스텀 오디오가 재생되지 않고 무음으로 넘어갑니다.
- **수정 방향:** 3곳의 호출을 `SoundManager.play_sfx()`로 통합하고 `AssetManager.gd`의 중복 `_sfx_players` 풀을 제거하세요.

---

## 🟢 개선 (10건)

#### 1. [파트 1] 방어전 소환 몬스터 처치 시 `_killed_count` 합산으로 HUD 표기 초과
- **위치:** `scripts/defense/DefenseScene.gd:2406, 2418, 2496, 2665, 3314`
- **문제:** 승리 판정(`2508`)은 `_spawned_count >= wave_total and _active_monsters.is_empty()` 기준이라 정상이나, 보스 호위병(`3314`)·분열 유충(`2406`) 처치도 `_killed_count += 1` 됩니다.
- **영향:** HUD와 패배 리포트의 `처치: %d / %d` 분자가 `wave_total`을 초과해 표시될 수 있습니다.
- **수정 방향:** `not monster.is_summoned_spawn`일 때만 `_killed_count`를 증가시키거나 소환수 처치를 별도 표기하세요.

#### 2. [파트 1] 유물 드래프트 완료 콜백 규약 단일화 권장
- **위치:** `scripts/autoload/GlobalData.gd:8012, 8054`, `scripts/ui/RelicDraftOverlay.gd:295, 305`
- **문제:** 빈 풀 폴백(`Dictionary` 1인자)과 정상 드래프트(`String, bool, int` 3인자)의 콜백 시그니처가 이원화되어 있습니다.
- **영향:** 추후 신규 호출처 추가 시 동일한 인자 불일치 버그가 재발하기 쉽습니다.
- **수정 방향:** 치명 #2 수정 시 `on_finished` 콜백 계약을 1인자 `Dictionary`로 고정하고 주석에 명시하세요.

#### 3. [파트 1] 연속전투 웨이브 내 중간보스(`MINIBOSS`)의 `boss_kills` 통계 혼용
- **위치:** `scripts/dungeon/OffenseScene.gd:780-788, 806, 3347`
- **문제:** `_normalize_wave_spec()`에서 `MINIBOSS` 티어도 `w_is_boss = true`로 설정해 `_is_boss_battle`이 `true`가 됩니다.
- **영향:** `OffenseScene.gd:3347` 영웅 이력 `boss_kills`에 중간보스 격파가 진짜 보스 격파와 동일하게 집계됩니다.
- **수정 방향:** `boss_kills` 집계 시 `_is_boss_battle` 대신 `DataManager.is_true_boss()` 처치 여부로 구분하세요.

#### 4. [파트 2] 적 에디터에서 `BOSS` 티어 하향 저장 시 기존 `boss_config` 잔존
- **위치:** `scripts/ui/DataEditorScene.gd:5253-5254`, `scripts/autoload/DataManager.gd:3703, 3771-3773`
- **문제:** `BOSS` 티어 적을 `MINIBOSS`/`ELITE`로 하향 저장할 때 `payload`에서 `boss_config`를 생략해 `DataManager.save_enemy()`가 이전 `boss_config`를 그대로 복원합니다.
- **영향:** 비보스 적 JSON 항목에 미사용 `boss_config` 블록이 잔류합니다.
- **수정 방향:** `tier_val != "BOSS"`일 때 `DataEditorScene`이 `"boss_config": {}`를 명시 전달하세요.

#### 5. [파트 2] `world_sectors.json` 내 미사용 빈 필드(`large_camp_wave_templates`) 정리
- **위치:** `data/world_sectors.json` (22개 구획 전체)
- **문제:** 22개 구획 모두에 빈 `large_camp_wave_templates` 필드가 반복 존재하며 실제 웨이브 수는 `placement.large_camp_waves`를 사용합니다.
- **영향:** 스키마 파악 시 실제 사용 필드와 혼동될 수 있습니다.
- **수정 방향:** 커스텀 웨이브가 없는 구획에서는 해당 키를 생략하도록 스키마를 정리하세요.

#### 6. [파트 3] 미사용 프로토타입 씬·스크립트(`MainTestUI`) 제거
- **위치:** `scenes/ui/MainTestUI.tscn:1-149`, `scripts/ui/MainTestUI.gd`
- **문제:** 초기 페이즈 순환 테스트용 `MainTestUI.tscn`과 `MainTestUI.gd`가 프로젝트 내 어느 곳에서도 참조되지 않은 채 남아 있습니다.
- **영향:** 전역 검색 노이즈와 불필요한 export 리소스를 늘립니다.
- **수정 방향:** 별도 테스트 용도가 없다면 씬·스크립트·`.uid` 파일을 함께 삭제하세요.

#### 7. [파트 3] 구 단일 던전 전환용 데드 코드 제거 (`_deploy_dungeon_switch_dialog`, `selected_field_dungeon_id`)
- **위치:** `scripts/management/TownPhaseScene.gd:286, 6790-6795, 7089-7091`, `scripts/autoload/GlobalData.gd:455, 6371`, `scripts/autoload/SaveManager.gd:187, 440`
- **문제:** 구획 영속 탐사 전환 이후 `_deploy_dungeon_switch_dialog`와 `_on_deploy_dungeon_switch_confirmed()`는 영구 미호출 상태이고, `selected_field_dungeon_id`도 읽는 곳이 없습니다.
- **영향:** 마을 씬에 미사용 다이얼로그가 상시 생성되고 세이브 JSON에 죽은 키가 유지됩니다.
- **수정 방향:** 해당 다이얼로그·핸들러와 `selected_field_dungeon_id` 레거시 필드를 제거하세요.

#### 8. [파트 3] `GlobalData.gd` 내 중복 하드코딩 기질 테이블(`TEMPERAMENT_DATA`) 정리
- **위치:** `scripts/autoload/GlobalData.gd:96-330`
- **문제:** `data/temperaments.json` 로더 이관 이후에도 약 230줄 분량의 하드코딩 `TEMPERAMENT_DATA`가 남아 있습니다.
- **영향:** JSON 밸런스 수정 시 폴백과 수치 괴리가 생기기 쉽고 `GlobalData.gd` 비대화를 유발합니다.
- **수정 방향:** `DataManager.temperaments` 단일 소스로 일원화하고 하드코딩 테이블을 제거·최소화하세요.

#### 9. [파트 3] `DataEditorScene.gd` 유물 효과 행 삭제 시 `remove_child` 선행 보강
- **위치:** `scripts/ui/DataEditorScene.gd:6721`
- **문제:** 유물 효과 행 삭제 버튼 콜백에서 `row_panel.queue_free()`만 단독 호출해 `GEMINI.md` 1원칙을 누락했습니다.
- **영향:** 삭제 직후 동일 프레임 내 폼 수집이나 높이 재계산 시 삭제 예정 노드가 순간 잔존할 수 있습니다.
- **수정 방향:** `row_panel.get_parent().remove_child(row_panel)` 후 `row_panel.queue_free()`를 호출하세요.

#### 10. [파트 3] 초대형 스크립트 5종 안전 리팩터링 후보 상위 5개 (기능 변경 없는 모듈 분리)
- **위치:** `GlobalData.gd`(8,577줄), `TownPhaseScene.gd`(7,452줄), `DataEditorScene.gd`(6,903줄), `DungeonMapScene.gd`(6,073줄), `OffenseScene.gd`(5,801줄)
- **문제:** 5개 핵심 스크립트가 합계 34,806줄로 비대화되어 독립 도메인·UI 헬퍼·AI가 한 파일에 혼재합니다.
- **영향:** 수정 시 회귀 영향 파악이 느리고 유지보수 비용이 급증합니다.
- **수정 방향:** 아래 상위 5개 블록을 우선 분리하면 기능 변경 없이 총 약 **5,600~6,200줄**을 안전하게 축소할 수 있습니다:
  1. **`GlobalData.gd` 공용 상세 팝업·유물 HUD 바·방어전 브리핑 포맷터 분리** (`L7808-8577`, **예상 감소 ~1,100줄 / 리스크: 낮음**)
  2. **`DataEditorScene.gd` 신규 동적 탭 3종(종족·기질·유물 편집기) 독립 스크립트 분리** (`L5697-6903`, **예상 감소 ~1,200줄 / 리스크: 낮음**)
  3. **`DungeonMapScene.gd` 전역 구획 오버맵 및 소형 미니맵 뷰 분리** (`L5081-6048`, **예상 감소 ~970줄 / 리스크: 낮음~중간**)
  4. **`TownPhaseScene.gd` 대장간·연구소 탭 및 훈련시설(전직·승급·스킬전수) 탭 분리** (`L5277-6437`, `L7101-7452`, **예상 감소 ~1,500줄 / 리스크: 중간**)
  5. **`OffenseScene.gd` 자동전투 AI·스마트 타겟팅 및 연속전투 모달/보스 HUD 분리** (`L2969-3195`, `L5230-5740`, **예상 감소 ~850줄 / 리스크: 낮음~중간**)

---

## ✅ 영역별 정상 확인 요약
- **오토로드 · 비동기 안전성:** `project.godot:29` `SoundManager` 등록 정상, `OffenseScene.gd`의 `await` 4곳 및 트윈 콜백 전원 `is_instance_valid`·`is_inside_tree`·시퀀스 가드 정상(`DefenseScene.gd`, `DungeonMapScene.gd`는 `await` 미사용).
- **핵심 전투 · 유물 · 연속전투 · 구획:** `equipments`/`skills`의 `element`·직군 `fixed_element` 양쪽 전투 씬 연동 정상, `enemy_tier` 4등급·`boss_config`(2페이즈 광폭화, `cc_resist`, 방어전 패턴 4종) 정상 발동, `data/relics.json` 21종 및 `RELIC_EFFECT_TYPES` 22종 전원 실제 수식 연결(**Dead Effect 0건**), 연속전투 승계·중간정비·전술철수(60%, 미클리어) 및 `world_sectors.json` 1년차(8구획)/3년차(14구획) 모드 분리·영속성 정상.
- **이전 규칙 회귀 점검:** 영웅 레벨 캡 미강제, `MAX_TOWN_AP = 4`, 일일 급여 및 금전 기질, `deploy_cost` 제한, 예비 파티 2·3군 주둔·파견 기본 구조 유지 확인.
- **데이터 · 세이브 · `1280x720` 레이아웃:** `data/` 하위 103개 JSON 파싱 오류 0건(깨진 ID는 `eq_aegis_plate` 1건뿐), 에디터 `element`/`fixed_element`/`deploy_cost`/`relics`/`temperaments`/에셋 경로 보존 정상, 멀티 세이브(시나리오 3슬롯+자동저장 / 로그라이크 런 분리)·구 세이브 마이그레이션 정상, 유물 아이콘 바 3곳·`CombatReportOverlay`·`RelicDraftOverlay`·구획 오버맵(겹침 0쌍)·연대기/세이브 화면 `1280x720` 수용 정상.

---

## 📌 종합 수정 우선순위 로드맵

### 1단계 — 치명 버그 즉시 수정 (5건)
- [ ] `[파트 1]` `SoundManager.gd` `trigger_camera_shake(target: CanvasItem)`의 `.position` 정적 타입 오류 수정
- [ ] `[파트 1]` `DungeonMapScene.gd` ↔ `RelicDraftOverlay.gd` ↔ `GlobalData.gd` 유물 드래프트 완료 콜백 1인자 `Dictionary` 규약 통일
- [ ] `[파트 2]` `DataManager.gd` `save_dungeon()` / `_write_dungeons_file()`에 `boss_tier`·`preferred_elements`·`relic_draft_on_clear` 보존 추가
- [ ] `[파트 2]` `MainGame.gd` 오펜스 전투 중(`_in_offense_combat`) 및 방어전 웨이브 진행 중 `[저장]` 버튼 차단
- [ ] `[파트 2]` `MainGame.gd` 오펜스 전멸 시 `save_current_run()` 대신 `autosave_current_run()` 호출로 수동 슬롯 보호 및 자동저장 갱신

### 2단계 — 연동 · UI · 데이터 정비 (16건)
- [ ] `[파트 1]` `SoundManager.gd` ↔ `AssetManager.gd` SFX 버스 초기화 순서 일치화
- [ ] `[파트 1]` `DungeonMapScene.gd` `FIELD_BOSS` 격파 모달의 가방·귀환 버튼 클릭 시 구획 점령·`sector_clear` 유물 드래프트 누락 방지
- [ ] `[파트 1]` `OffenseScene.gd` AI 스마트 타겟팅·적 툴팁 예상 피해에 스킬 `element`·`damage_type`·`is_skill` 주입
- [ ] `[파트 1]` `GlobalData.gd` 구획 파견 시 `deploy_cost` 상한·1군 중복 검증 추가 및 주둔/파견 이중 보상 정책 정리
- [ ] `[파트 1]` `RelicDraftOverlay.gd` `_format_source_tag_korean()`에 `"mini_dungeon"`·`"sector_clear"` 한글 매핑 추가
- [ ] `[파트 1]` `export_data_copier.gd`·`SoundManager.gd`·`AssetManager.gd` 오디오 폴더 기준(`data/audio/` vs `assets/audio/`) 단일화
- [ ] `[파트 2]` `data/equipments.json` SSR 갑옷 `eq_aegis_plate`의 깨진 패시브 스킬 ID(`skill_passive_iron_resolve`) 복구
- [ ] `[파트 2]` `DataManager.gd` `save_tower()` / `_write_towers_file()`에 `boss_siege_bonus` 보존 추가
- [ ] `[파트 2]` `world_sectors.json` 포함 핵심 JSON 5종(478KB → ~170KB) 탭/2칸 들여쓰기 재포맷
- [ ] `[파트 2]` `dungeons.json`과 `world_sectors.json` 간 중복 키(`grid_width`/`height`, `difficulty_bonus`, `drop_equipment_ids`) 단일 기준(SSOT) 정리
- [ ] `[파트 2]` `OffenseScene.gd` `_sync_multi_wave_save_guard()`를 활성 구획 `world_sector_state.grid_state` 및 복원 로직에 연동
- [ ] `[파트 3]` `DefenseScene.gd`·`OffenseScene.gd` `_unhandled_input()`에 `GlobalData.is_blocking_overlay_visible()` 가드 추가 및 내부 모달 등록
- [ ] `[파트 3]` `DefenseScene.gd` 방어전 보스 HUD·배너 `1280x720` 레이아웃 개선 및 보스 라벨 `clip_text` 적용
- [ ] `[파트 3]` `HelpGuideOverlay.gd` 오표기 6건 일괄 현행화
- [ ] `[파트 3]` `DataEditorScene.tscn`(12곳) 및 `DataEditorScene.gd`(3곳) `ScrollContainer`에 `follow_focus = false` 적용
- [ ] `[파트 3]` `TownPhaseScene.gd`·`StoryPlayerOverlay.gd`의 잔여 `AssetManager.play_sfx()`를 `SoundManager.play_sfx()`로 통합

### 3단계 — 데드 코드 정리 · 리팩터링 (10건)
- [ ] `[파트 1]` 방어전 소환 몬스터 `_killed_count` 표기 분리 및 연속전투 `MINIBOSS`의 `boss_kills` 통계 구분
- [ ] `[파트 2]` `DataEditorScene.gd` 적 `BOSS` 티어 하향 저장 시 `boss_config: {}` 명시 전달 및 `world_sectors.json` 빈 `large_camp_wave_templates` 정리
- [ ] `[파트 3]` 미사용 프로토타입 `scenes/ui/MainTestUI.tscn` 및 `scripts/ui/MainTestUI.gd` 삭제
- [ ] `[파트 3]` 구 단일 던전 전환 데드 코드(`_deploy_dungeon_switch_dialog`, `_on_deploy_dungeon_switch_confirmed`, `selected_field_dungeon_id`) 제거
- [ ] `[파트 3]` `GlobalData.gd` 중복 하드코딩 `TEMPERAMENT_DATA`(~230줄) 정리 및 `DataEditorScene.gd:6721` `remove_child` 선행 보강
- [ ] `[파트 3]` 저리스크 리팩터링 1차: `GlobalData` 공용 UI/브리핑 + `DataEditorScene` 신규 탭 3종 + `DungeonMapScene` 오버맵/미니맵 분리 (~3,270줄 축소)
- [ ] `[파트 3]` 중리스크 리팩터링 2차: `TownPhaseScene` 훈련/대장간·연구소 탭 + `OffenseScene` AI·연속전투 HUD 분리 (~2,350줄 축소)
