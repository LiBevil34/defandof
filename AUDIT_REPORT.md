# defandof 전수 감사 리포트

## [파트 1] 런타임 · Export · 핵심 시스템

### 요약
- **치명 (🔴)**: 2건
- **주의 (🟡)**: 6건
- **개선 (🟢)**: 3건

---

### 심각도별 지적 사항

| 심각도 | 영역 | 위치 (`파일명:라인번호`) | 내용 및 근거 |
| :---: | :--- | :--- | :--- |
| 🔴 치명 | 오토로드 · 타입 오류 | `scripts/autoload/SoundManager.gd:301, 310, 313, 317, 334` | `trigger_camera_shake(target: CanvasItem, ...)`에서 `CanvasItem` 타입 매개변수에 `.position` 프로퍼티를 직접 읽기/쓰기함(`var origin: Vector2 = target.position`, `target.position = origin`). Godot 4에서 `position`은 `Node2D`와 `Control`에만 존재하고 `CanvasItem`에는 정의되지 않아 GDScript 정적 타입 검사 실패로 오토로드 `SoundManager` 로드 자체가 깨질 수 있음. |
| 🔴 치명 | 유물 드래프트 콜백 불일치 | `scripts/dungeon/DungeonMapScene.gd:5975, 5992, 6044`<br>`scripts/ui/RelicDraftOverlay.gd:295, 305`<br>`scripts/autoload/GlobalData.gd:8012, 8054` | `DungeonMapScene.gd`의 대형야영지(`5975`), 미니던전(`5992`), 구획 점령(`6044`) 호출처가 모두 1인자 람다 `func(_picked: Dictionary) -> void`를 `on_finished`로 전달함. `GlobalData.gd:8012`(유물 풀 소진 폴백)는 `Dictionary` 1인자로 호출하지만, 정상 드래프트 경로(`GlobalData.gd:8054` → `RelicDraftOverlay.gd:295, 305`)는 `cb.call(relic_id, false, 0)` / `cb.call("", true, _skip_gold)`로 **3인자 `(String, bool, int)`**를 호출함. 결과적으로 정상 유물 선택/건너뛰기 시 인자 개수 불일치 런타임 오류로 콜백이 실행되지 않아, 직후 이어지는 구획 점령 축하 모달 및 `sector_clear` 유물 드래프트(`5976-5977`, `5987-5988`), 가방 자동 오픈(`5989-5990`), HUD 갱신(`6045`)이 누락됨. |
| 🟡 주의 | 오디오 버스 초기화 순서 | `scripts/autoload/SoundManager.gd:60-64, 76-81`<br>`scripts/autoload/AssetManager.gd:30-33, 806-812`<br>`scripts/MainGame.gd:1245` | 프로젝트에 `default_bus_layout.tres`가 없고 `AssetManager._ready()`(`30-33`)는 `"SFX"` 버스를 미리 만들지 않음. 따라서 `SoundManager._ready()`(`47, 60-64`) 시점에 `"SFX"` 버스가 없어 풀 플레이어 8개가 모두 `"Master"` 버스에 고정됨. 이후 `MainGame.gd:1245`에서 `AssetManager.play_bgm()`이 `"SFX"` 버스를 지연 생성(`AssetManager.gd:807-812`)하면, `SoundManager._compute_player_volume_db()`(`77-78`)가 `has_sfx_bus == true`로 분기해 `sfx_volume` 곱셈을 생략함. 실제 플레이어는 `"Master"` 버스에 남아 있어 SFX 볼륨 슬라이더 조절(0 음소거 제외)이 반영되지 않음. |
| 🟡 주의 | 유물 드래프트 누락 경로 | `scripts/dungeon/DungeonMapScene.gd:3305-3311, 3519-3538, 418-420, 4954-4956` | `FIELD_BOSS` 격파로 구획 점령이 달성(`conquered_now == true`)되면 `_pending_post_relic_conquest = conquest_fb`(`3306`)를 저장하고 `_show_field_boss_clear_modal()`(`3519-3529`)에서 3개 선택지를 표시함. 첫 번째 버튼(`_on_field_boss_modal_continue`, `3532-3538`)만 `_pending_post_relic_conquest`를 소비해 `_show_sector_conquest_celebration()` 및 `offer_relic_draft("sector_clear")`를 띄우며, `"전투 후 가방/포션 정비"`(`_on_open_bag_after_clear`, `4954-4956`) 또는 `"바로 마을(정산)로 귀환"`(`_on_confirm_return_to_town`, `418-420`)을 누르면 점령 축하 모달과 `sector_clear` 유물 드래프트가 영구 누락됨. |
| 🟡 주의 | 속성 통일 누락 (AI · 툴팁) | `scripts/dungeon/OffenseScene.gd:3082-3093, 3904-3910` | 실제 스킬 피해 계산(`OffenseScene.gd:2312-2317`, `DefenseScene.gd:2210-2215`)은 상위 스킬의 `element`·`damage_type`·`is_skill: true`를 `eff_calc`에 주입함. 그러나 자동전투 스마트 타겟팅(`OffenseScene.gd:3082-3093`, `_pick_smart_target_for_skill`)과 적 호버 툴팁 예상 피해(`OffenseScene.gd:3904-3910`)는 `skill["effects"]`의 원시 딕셔너리만 전달해 스킬 속성 상성·속성 공명 보너스·AD/AP 구분이 계산에서 누락됨. |
| 🟡 주의 | 예비 파티 파견 검증 누락 및 이중 보상 | `scripts/autoload/GlobalData.gd:5188-5218, 6962-7004` | 마을 주둔 계산(`calculate_reserve_party_benefits()`, `5204, 5210`)은 `deploy_cost` 상한 초과 파티 차단 및 1군(`active_uids`) 중복 영웅 제외를 적용함. 반면 점령 구획 파견(`_get_valid_dispatched_heroes_for_party()`, `6962-6970` 및 `assign_party_to_sector()`, `6973-7004`)은 **파티 `deploy_cost` 상한 검사**와 **1군 중복 영웅 제외**가 없어 1군 영웅을 2군에 중복 편성해 구획 파견 보상(보급 ×1.5 + 일일 순찰 EXP)을 함께 얻을 수 있음. 또한 `calculate_reserve_party_benefits()`(`5198-5218`)가 구획 파견 중인 파티(`assigned_party_index`)를 제외하지 않아, 파견 파티가 성벽 주둔 보너스 및 근교 자동 조달까지 이중 적용됨. |
| 🟡 주의 | Export 오디오 폴더 경로 이원화 | `addons/export_data_copier/export_data_copier.gd:7-9`<br>`scripts/autoload/SoundManager.gd:97-125`<br>`scripts/autoload/AssetManager.gd:838-839` | `export_data_copier.gd`는 `res://data` 전체를 재귀 복사(`7-8, 159-200`)하므로 `data/relics.json`, `data/temperaments.json`, `data/world_sectors.json`은 정상 포함되며, 추후 `res://data/audio/`에 오디오를 두면 자동 복사됨. 다만 현재 `res://data/audio/` 폴더는 미생성 상태이고 빈 `res://assets/audio/`만 존재하며, `AssetManager.gd:838-839`는 `res://assets/audio/`를, `SoundManager.gd:103-104`는 `data/audio/`를 탐색해 경로가 이원화됨. 루트 `audio/`나 `assets/audio/`에 외부 교체 오디오를 넣으면 빌드 시 복사되지 않음. |
| 🟡 주의 | 유물 드래프트 출처 라벨 누락 | `scripts/ui/RelicDraftOverlay.gd:308-319`<br>`scripts/dungeon/DungeonMapScene.gd:5992, 6044` | `DungeonMapScene.gd`가 전달하는 `"mini_dungeon"`(`5992`) 및 `"sector_clear"`(`6044`) 태그가 `RelicDraftOverlay.gd:309-319`의 `_format_source_tag_korean()` 분기에 없음(`"miniboss"`, `"mini_dungeon_boss"`만 정의됨). 해당 드래프트 오픈 시 모달 제목에 영문 원문(`★ 유물 선택 — mini_dungeon`, `★ 유물 선택 — sector_clear`)이 그대로 출력됨. |
| 🟢 개선 | 방어전 소환수 처치 수 카운트 | `scripts/defense/DefenseScene.gd:2406, 2418, 2496, 2665, 3314` | 승리 판정(`2508`)은 `_spawned_count >= wave_total and _active_monsters.is_empty()` 기준이라 정상 동작하지만, `SUMMON_ESCORT`(`3314`)와 `BROODMOTHER` 분열 유충(`2406`) 처치도 `2418`에서 `_killed_count += 1` 되어 HUD/패배 리포트의 `처치: %d / %d` 표기가 `wave_total`을 초과할 수 있음. |
| 🟢 개선 | 유물 드래프트 완료 콜백 규약 단일화 | `scripts/autoload/GlobalData.gd:8012, 8054`<br>`scripts/ui/RelicDraftOverlay.gd:295, 305` | 빈 풀 폴백(`GlobalData.gd:8012`, `Dictionary` 1인자)과 `RelicDraftOverlay` 정상 종료(`295, 305`, `String, bool, int` 3인자)의 콜백 시그니처가 이원화되어 있음. 호출 규약을 단일 포맷(예: `Dictionary` 1인자)으로 통일해 향후 호출처 실수를 원천 방지할 것을 권장함. |
| 🟢 개선 | 중간보스 `boss_kills` 통계 혼용 | `scripts/dungeon/OffenseScene.gd:780-788, 806, 3347` | `_normalize_wave_spec()`(`780-788`)에서 `MINIBOSS` 티어도 `w_is_boss = true`로 지정되어 `_is_boss_battle`이 `true`가 됨. `DungeonMapScene` 보상 분기는 `_pending_combat_context`가 우선해 충돌은 없으나, `OffenseScene.gd:3347`의 영웅 이력 `boss_kills`에 중간보스 격파가 진짜 보스 격파와 동일하게 누적됨. |

---

### 항목별 정상 확인(Pass) 내역
1. **오토로드 · 오버레이 · Export 무결성**
   - `project.godot:29`에 `SoundManager="*res://scripts/autoload/SoundManager.gd"` 등록 정상, `SaveManager.gd:27-28, 698-750` 설정 저장/복원 정상.
   - `CombatReportOverlay.gd`·`RelicDraftOverlay.gd`는 `GlobalData.gd:6-7, 7975-7984, 8113-8127`에서 동적 생성·관리되며 문법·헬퍼 참조(`AssetManager`, `DataManager`, `GlobalData`) 누락 없음.
   - `addons/export_data_copier/export_data_copier.gd:7-9, 159-200`는 `res://data` 전체를 재귀 스캔해 `relics.json`, `temperaments.json`, `world_sectors.json` 복사 포함 정상.
   - `OffenseScene.gd:1863-1864, 2629-2630, 2980-2981, 5656-5657, 5734-5735`의 모든 `await` 및 트윈 완료 콜백에 `is_instance_valid`·`is_inside_tree`·시퀀스 번호 가드 정상 적용(`DefenseScene.gd`, `DungeonMapScene.gd`에는 `await` 없음).
2. **속성 통일 · 적 티어 · 보스 패턴**
   - `data/equipments.json`, `data/skills.json`은 `"element"` 단일 키로, `data/classes.json`은 `"fixed_element"` 단일 키로 통일되어 `DataManager.gd:2475-2479, 2751-2787` 및 `GlobalData.gd:6069-6071`에 반영되며, `CombatCalculator.resolve_attack_element_and_resonance()`(`CombatCalculator.gd:130-164`)가 `DefenseScene.gd:327, 1138, 2048, 2214-2215`와 `OffenseScene.gd:1023, 2315-2317, 3204-3207` 양쪽에 연동됨.
   - `enemy_tier`(`NORMAL`/`ELITE`/`MINIBOSS`/`BOSS`) 및 `boss_config`의 2페이즈 광폭화(`DefenseScene.gd:3260-3273`, `OffenseScene.gd:5561-5599`), `cc_resist`(`StatusEffectManager.gd:305-314`, `DefenseMonster.gd:181`, `OffenseScene.gd:1320, 1347`), 방어전 패턴 4종(`SUMMON_ESCORT`, `WALL_SLAM_CHARGE`, `LANE_ROAR_DEBUFF`, `SELF_BARRIER` — `DefenseScene.gd:3300-3352`) 및 파훼 그로기(`3377-3388`) 실제 발동 확인.
3. **유물 시스템 (`data/relics.json` · `RELIC_EFFECT_TYPES`)**
   - `data/relics.json` 21종 및 `DataManager.RELIC_EFFECT_TYPES`(`DataManager.gd:54-77`) 22종 효과가 전부 실제 전투/경제/탐험 수식에 연결됨(**Dead Effect 0건**).
   - `offer_relic_draft()` 호출처 4곳(방어전 보스 `DefenseScene.gd:2620`, 대형야영지 `DungeonMapScene.gd:5975`, 미니던전 `5992`, 구획 점령 `6044`) 모두 존재(단, 위 치명/주의 항목의 콜백·모달 분기 결함 수정 필요).
4. **연속전투(`waves`) · 구획 영속성 · 이전 규칙 회귀**
   - `OffenseScene` 연속전투 승계(`3618-3650`), 중간 정비(`5015-5022, 5363-5372`), 전술 철수(누적 전리품 60% 정산 및 미클리어 처리 — `3678-3711, 5375-5473`, `DungeonMapScene.gd:3160-3180`) 정상 연동.
   - `data/world_sectors.json` 1년차(`ROGUELIKE_1Y`, 8구획)/3년차(`SCENARIO_3Y`, 14구획) 모드 분리(`DataManager.gd:4891, 5011-5016`, `GlobalData.gd:6707-6721`) 및 구획 영속성·방어전 주기 순찰 리스폰(`SaveManager.gd:240-242, 548-555`, `GlobalData.gd:7080-7134`, `TimeManager.gd:209`) 정상.
   - 이전 규칙 회귀 없음 확인: 영웅 레벨 캡 미강제(`GlobalData.gd:5678-5710, 5730-5840`), `MAX_TOWN_AP = 4`(`GlobalData.gd:357, 1824-1825`), 일일 급여 및 금전 기질(`GlobalData.gd:172, 177, 1869-1886, 4179-4199, 5405-5407`, `MainGame.gd:280-347`), `deploy_cost` 제한(`GlobalData.gd:66, 5127-5184, 5269`, `TownPhaseScene.gd:6704, 7080`), 예비 파티 2·3군 주둔/파견(`GlobalData.gd:2124-2132, 5188-5262, 6973-7075`, `MainGame.gd:350-364`).
