# defandof 전수 감사 리포트 — [파트 3] UI/UX · `GEMINI.md` · 데드 코드 · 리팩터링

| 심각도 | 건수 | 핵심 요약 |
| :---: | :---: | :--- |
| 🔴 치명 | 0건 | 크래시·진행 불가 수준의 UI/데드 코드 결함은 없음 (핵심 치명 이슈는 파트 1·2에 집중) |
| 🟡 주의 | 5건 | 모달 뒤 전투 단축키 누수 · 방어전 보스 HUD `1280x720` 가림 · `HelpGuideOverlay` 오표기 6건 · 에디터 `follow_focus` 15곳 누락 · 구 SFX 호출 무음 |
| 🟢 개선 | 5건 | 미사용 `MainTestUI` 씬/스크립트 · 구 던전 전환 데드 코드 · 중복 기질 하드코딩 · 유물행 삭제 `remove_child` · 초대형 스크립트 상위 5개 안전 분리 |

---

## 🔴 치명

- 해당 사항 없음 (파트 3 점검 범위 내 치명 결함 0건).

---

## 🟡 주의

#### 1. 전투 씬 단축키 입력이 최상위 모달 뒤로 누수 (`is_blocking_overlay_visible` 미검사)
- **위치:** `scripts/defense/DefenseScene.gd:184-191`, `scripts/dungeon/OffenseScene.gd:252-295`
- **문제:** `DefenseScene._unhandled_input()`(`R`/`3` 궁극기 일괄 발동)과 `OffenseScene._unhandled_input()`(`1`/`2`/`3`/`R` 스킬 발동)이 `GlobalData.is_blocking_overlay_visible()`을 검사하지 않습니다. 또한 마을·전투 내부 모달 다수(`dismiss_confirm_overlay`, `equip_picker_overlay`, `_defense_deploy_overlay`, `defense_item_overlay`, `item_overlay`, `wave_intermission_overlay`, `victory_overlay`, `post_prep_overlay`)가 `register_blocking_overlay()`에 등록되어 있지 않습니다.
- **영향:** 상세 팝업(`DetailInspectOverlay`), 도움말(`HelpGuideOverlay`), 전투 리포트(`CombatReportOverlay`), 달력, 설정창이 열린 상태에서 숫자·`R` 키를 누르면 모달 뒤의 스킬이나 궁극기가 그대로 발동합니다.
- **수정 방향:** 두 전투 씬의 `_unhandled_input()` 시작부에 `if GlobalData.is_blocking_overlay_visible(): return` 가드를 추가하고, 주요 내부 모달을 `register_blocking_overlay()`에 등록하세요.

#### 2. 방어전 보스 HUD·배너의 `1280x720` 전장 상단 가림 및 라벨 잘림 위험
- **위치:** `scripts/defense/DefenseScene.gd:2996-3136` (`_boss_hud_panel`, `_boss_banner_panel`, `_boss_name_label`, `_boss_charge_label`), `scenes/dungeon/OffenseScene.tscn:248` (`BossHpTextLabel`)
- **문제:** 방어전 `_boss_hud_panel`(`y: 8~96`, 폭 620px)과 `_boss_banner_panel`(`y: 104~176`, 폭 660px)이 `battlefield` 위에 절대 좌표로 겹쳐 배치되며, `_boss_name_label`(`3035`)·`_boss_charge_label`(`3104`)과 공격전 `BossHpTextLabel`(`OffenseScene.tscn:248`)에 `clip_text` 및 말줄임(`OVERRUN_TRIM_ELLIPSIS`) 설정이 없습니다.
- **영향:** `1280x720` 월말 보스 방어전 시 상단 1~2레인 영웅·몬스터가 HUD에 가려 시인성이 떨어지고, 긴 보스 칭호나 행동 예고 문구가 표시되면 패널 폭이 팽창하거나 HP 바 영역을 벗어납니다.
- **수정 방향:** 방어전 보스 HUD를 상단 `hud_vbox` 슬롯으로 편입하거나 컴팩트화하고, 양쪽 보스 이름·HP·차지 라벨에 `clip_text = true`와 말줄임 처리를 적용하세요.

#### 3. `HelpGuideOverlay.gd`의 핵심 수치·규칙 설명과 실제 코드 불일치 (6건)
- **위치:** `scripts/ui/HelpGuideOverlay.gd:298, 303-305, 319, 324, 334-338, 353`
- **문제:** ① 속성을 "6대 속성"으로 설명하나 실제 `data/elements.json`은 **8대 속성**(얼음·바람 누락)입니다(`303-305`). ② 일일 급여가 "등급과 레벨 비례"라 적혀 있으나 실제 `GlobalData.gd:1869-1879`는 등급+네임드 여부만 반영하고 레벨은 무관합니다(`298`). ③ 방어전 배치에도 지휘 코스트 한도가 적용된다고 적혀 있으나 실제 `DefenseScene.gd:19, 1105`는 인원 10명 제한만 있습니다(`319`). ④ 유물 중첩을 일반 규칙처럼 안내하나 `data/relics.json` 21종 중 20종이 `stackable: false`이며(`338`), 대형야영지(45%/60%)·미니던전(40%) 유물은 확정이 아닌 확률 드랍입니다(`334-335, 353`). ⑤ 이미 구현된 예비 파티 구획 파견을 "연동될 기반이 마련되어 있습니다"로 구버전 서술합니다(`324`).
- **영향:** 플레이어가 실제 게임 규칙과 다른 정보를 보고 속성 상성·로스터 급여·방어전 배치·유물 파밍을 잘못 판단하게 됩니다.
- **수정 방향:** `HelpGuideOverlay.gd`의 6개 문구를 실제 `elements.json`, `relics.json`, `world_sectors.json`, `GlobalData.gd`, `DefenseScene.gd` 동작에 맞춰 최신화하세요.

#### 4. `DataEditorScene` `ScrollContainer` 15곳의 `follow_focus = false` 누락 (`GEMINI.md` 3원칙 위반)
- **위치:** `scenes/ui/DataEditorScene.tscn:99, 490, 837, 1059, 1451, 1744, 1832, 1906, 2028, 2041, 2114, 2299`, `scripts/ui/DataEditorScene.gd:1289, 2157, 2214`
- **문제:** `DataEditorScene.tscn`의 폼/목록 `ScrollContainer` 12곳과 `DataEditorScene.gd`에서 동적 생성하는 `ScrollContainer` 3곳에 `follow_focus = false`가 설정되어 있지 않습니다.
- **영향:** `1280x720` 해상도에서 에디터 입력 필드 간 포커스가 이동할 때 상단 행이 의도치 않게 스크롤되어 잘리는 현상이 발생합니다.
- **수정 방향:** 해당 15곳의 `ScrollContainer`에 모두 `follow_focus = false`를 추가하세요.

#### 5. 구 오디오 호출(`AssetManager.play_sfx`) 잔존으로 일부 UI/스토리 효과음 무음 처리
- **위치:** `scripts/management/TownPhaseScene.gd:3924, 3937`, `scripts/ui/StoryPlayerOverlay.gd:391`, `scripts/autoload/AssetManager.gd:871-882`
- **문제:** 프로젝트 효과음 체계가 `SoundManager`로 전환됐으나, 상점 구매 2곳(`TownPhaseScene.gd:3924, 3937`)과 스토리 효과음(`StoryPlayerOverlay.gd:391`)이 여전히 비어 있는 `res://assets/audio/sfx/`를 탐색하는 구 `AssetManager.play_sfx()`를 호출합니다.
- **영향:** 해당 시점에 절차적 신스 폴백이나 `data/audio/` 커스텀 오디오가 재생되지 않고 무음으로 처리됩니다.
- **수정 방향:** 3곳의 호출을 `SoundManager.play_sfx()`로 통합하고 `AssetManager.gd`의 중복 `_sfx_players` 풀을 제거하세요.

---

## 🟢 개선

#### 1. 미사용 프로토타입 씬·스크립트(`MainTestUI`) 제거
- **위치:** `scenes/ui/MainTestUI.tscn:1-149`, `scripts/ui/MainTestUI.gd`
- **문제:** 초기 페이즈 순환 테스트용 `MainTestUI.tscn`과 전용 스크립트 `MainTestUI.gd`가 프로젝트 전체에서 전혀 참조되지 않은 채 남아 있습니다.
- **영향:** 전역 검색 노이즈와 불필요한 export 리소스를 늘립니다.
- **수정 방향:** 별도 테스트 용도가 없다면 `MainTestUI.tscn`과 `MainTestUI.gd`(및 `.uid`)를 함께 삭제하세요.

#### 2. 구 단일 던전 전환용 데드 코드 제거 (`_deploy_dungeon_switch_dialog`, `selected_field_dungeon_id`)
- **위치:** `scripts/management/TownPhaseScene.gd:286, 6790-6795, 7089-7091`, `scripts/autoload/GlobalData.gd:455, 6371`, `scripts/autoload/SaveManager.gd:187, 440`
- **문제:** 거대 구획 영속 탐사 도입 후 출정 시 던전 변경 확인창을 띄우지 않아 `_deploy_dungeon_switch_dialog`와 `_on_deploy_dungeon_switch_confirmed()`가 호출되지 않으며, `selected_field_dungeon_id`도 저장·초기화만 되고 읽는 코드가 없습니다.
- **영향:** 마을 씬에 미사용 `ConfirmationDialog` 노드가 상시 붙고 세이브 JSON에 죽은 키가 유지됩니다.
- **수정 방향:** `TownPhaseScene.gd`의 미사용 다이얼로그·핸들러와 `selected_field_dungeon_id` 변수를 제거하세요.

#### 3. `GlobalData.gd` 내 중복 하드코딩 기질 테이블(`TEMPERAMENT_DATA`) 정리
- **위치:** `scripts/autoload/GlobalData.gd:96-330`
- **문제:** `data/temperaments.json` 로더(`DataManager.gd:4499`)로 이관된 뒤에도 약 230줄 규모의 하드코딩 `TEMPERAMENT_DATA` 딕셔너리가 `GlobalData.gd` 상단에 그대로 남아 있습니다.
- **영향:** JSON 밸런스 변경 시 하드코딩 폴백과 수치 괴리가 생기기 쉽고 `GlobalData.gd` 가독성을 해칩니다.
- **수정 방향:** `DataManager.temperaments` 단일 소스로 일원화하고 `GlobalData.gd` 하드코딩 테이블은 제거하거나 최소 폴백만 남기세요.

#### 4. `DataEditorScene.gd` 유물 효과 행 삭제 시 `remove_child` 선행 보강
- **위치:** `scripts/ui/DataEditorScene.gd:6721`
- **문제:** 유물 효과 행 삭제 버튼 콜백에서 `row_panel.queue_free()`를 단독 호출해 `GEMINI.md` 1원칙(`remove_child` 선행)을 누락했습니다.
- **영향:** 삭제 직후 동일 프레임 내 폼 수집이나 높이 재계산 시 삭제 예정 노드가 순간 잔존할 수 있습니다.
- **수정 방향:** `row_panel.get_parent().remove_child(row_panel)` 호출 후 `row_panel.queue_free()`를 실행하세요.

#### 5. 초대형 스크립트 5종 안전 리팩터링 후보 상위 5개 (기능 변경 없는 모듈 분리)
- **위치:** `scripts/autoload/GlobalData.gd`(8,577줄), `scripts/management/TownPhaseScene.gd`(7,452줄), `scripts/ui/DataEditorScene.gd`(6,903줄), `scripts/dungeon/DungeonMapScene.gd`(6,073줄), `scripts/dungeon/OffenseScene.gd`(5,801줄)
- **문제:** 핵심 5개 스크립트가 합계 34,806줄로 비대화되어 있고, UI 생성·포맷팅·AI·독립 탭 로직이 코어 상태 관리와 한 파일에 혼재되어 있습니다.
- **영향:** 기능 수정 시 영향 범위 파악이 느려지고 에디터·AI 유지보수 비용이 커집니다.
- **수정 방향:** 아래 상위 5개 블록을 우선 분리하면 기능 변경 없이 총 약 **5,600~6,200줄**을 안전하게 축소할 수 있습니다:
  1. **`GlobalData.gd` 공용 상세 팝업·유물 HUD 바·방어전 브리핑 포맷터 분리** (`L7808-8577` 및 상세 팝업 구간, **예상 감소 ~1,100줄 / 리스크: 낮음**)
  2. **`DataEditorScene.gd` 신규 동적 탭 3종(종족·기질·유물 편집기) 독립 스크립트 분리** (`L5697-6903`, **예상 감소 ~1,200줄 / 리스크: 낮음**, `.tscn` 수정 불필요)
  3. **`DungeonMapScene.gd` 전역 구획 오버맵 및 소형 미니맵 뷰 분리** (`L5081-6048`, **예상 감소 ~970줄 / 리스크: 낮음~중간**)
  4. **`TownPhaseScene.gd` 대장간·연구소 탭 및 훈련시설(전직·승급·스킬전수) 탭 분리** (`L5277-6437`, `L7101-7452`, **예상 감소 ~1,500줄 / 리스크: 중간**)
  5. **`OffenseScene.gd` 자동전투 AI·스마트 타겟팅 및 연속전투 모달/보스 HUD 분리** (`L2969-3195`, `L5230-5740`, **예상 감소 ~850줄 / 리스크: 낮음~중간**)

---

## ✅ 정상 확인 요약 (파트 3)
- **`1280x720` 신규 UI 레이아웃:** 마을·던전·방어전 유물 아이콘 바 3곳 모두 가로 `ScrollContainer`(`follow_focus = false`)로 안전 래핑됨. `CombatReportOverlay`·`RelicDraftOverlay`는 뷰포트 비율 클램핑으로 `1280x720` 수용 정상. 구획 오버맵 1년차(8구획)·3년차(14구획) 카드 좌표 간 겹침 0쌍 확인, 카드 라벨 3줄 모두 `clip_text`·말줄임 적용됨. `TitleScene` 멀티 세이브·회차 연대기 모달(`ScrollContainer` `follow_focus = false`, `autowrap_mode`) 정상.
- **`GEMINI.md` 1원칙:** `GlobalData.clear_children()` 내부(`GlobalData.gd:577`)와 `DataEditorScene.gd:6721` 외 단독 `queue_free()` 루프 없음.

---

## 📌 종합 수정 우선순위 로드맵

기존 감사 리포트([AUDIT_REPORT.md](file:///c:/Users/lucky/Godot/defandof/AUDIT_REPORT.md), [AUDIT_PART2.md](file:///c:/Users/lucky/Godot/defandof/AUDIT_PART2.md))와 본 파트 3 결과를 통합한 실행 순서입니다.

### 1단계 — 치명 버그 즉시 수정 (5건)
- [ ] `[파트 1]` `SoundManager.gd` `trigger_camera_shake(target: CanvasItem)`의 `.position` 정적 타입 오류 수정 (`Control`/`Node2D` 안전 접근으로 오토로드 파싱 오류 해소)
- [ ] `[파트 1]` `DungeonMapScene.gd` ↔ `RelicDraftOverlay.gd` ↔ `GlobalData.gd` 유물 드래프트 완료 콜백 인자 규약 통일 (대형야영지·미니던전·구획 점령 후속 모달 누락 복구)
- [ ] `[파트 2]` `DataManager.gd` `save_dungeon()` / `_write_dungeons_file()`에 `boss_tier`·`preferred_elements`·`relic_draft_on_clear` 보존 추가
- [ ] `[파트 2]` `MainGame.gd` 오펜스 전투 중(`_in_offense_combat`) 및 방어전 웨이브 진행 중 `[저장]` 차단으로 전투 초기화 어뷰징 방지
- [ ] `[파트 2]` `MainGame.gd` 오펜스 전멸 시 `save_current_run()` 대신 `autosave_current_run()` 호출 (시나리오 자동저장 갱신 및 수동 슬롯 보호)

### 2단계 — 연동 · UI · 데이터 정비 (16건)
- [ ] `[파트 1]` `SoundManager.gd` ↔ `AssetManager.gd` SFX 버스 초기화 순서 일치화 (SFX 볼륨 슬라이더 정상 동작 복구)
- [ ] `[파트 1]` `DungeonMapScene.gd` `FIELD_BOSS` 격파 모달의 가방·귀환 버튼 선택 시 구획 점령 축하 및 `sector_clear` 유물 드래프트 누락 방지
- [ ] `[파트 1]` `OffenseScene.gd` AI 스마트 타겟팅(`_pick_smart_target_for_skill`)과 적 툴팁 예상 피해에 스킬 `element`·`damage_type`·`is_skill` 주입
- [ ] `[파트 1]` `GlobalData.gd` 구획 파견 시 `deploy_cost` 상한·1군 중복 검증 추가 및 주둔/파견 이중 보상 정책 정리
- [ ] `[파트 1]` `RelicDraftOverlay.gd` `_format_source_tag_korean()`에 `"mini_dungeon"`·`"sector_clear"` 한글 라벨 추가
- [ ] `[파트 1]` `export_data_copier.gd`·`SoundManager.gd`·`AssetManager.gd` 오디오 폴더 기준(`data/audio/` vs `assets/audio/`) 단일화
- [ ] `[파트 2]` `data/equipments.json` SSR 갑옷 `eq_aegis_plate`의 깨진 패시브 스킬 ID(`skill_passive_iron_resolve`) 복구
- [ ] `[파트 2]` `DataManager.gd` `save_tower()` / `_write_towers_file()`에 `boss_siege_bonus` 보존 추가
- [ ] `[파트 2]` `world_sectors.json` 포함 핵심 JSON 5종(478KB → ~170KB) 탭/2칸 들여쓰기 재포맷으로 공백 비대화 해소
- [ ] `[파트 2]` `dungeons.json`과 `world_sectors.json` 간 중복 키(`grid_width`/`height`, `difficulty_bonus`, `drop_equipment_ids`) 단일 기준(SSOT) 정리
- [ ] `[파트 2]` `OffenseScene.gd` `_sync_multi_wave_save_guard()`를 활성 구획 `world_sector_state.grid_state` 및 복원 로직에 연동
- [ ] `[파트 3]` `DefenseScene.gd`·`OffenseScene.gd` `_unhandled_input()`에 `GlobalData.is_blocking_overlay_visible()` 가드 추가 및 내부 모달 등록
- [ ] `[파트 3]` `DefenseScene.gd` 방어전 보스 HUD·배너 `1280x720` 레이아웃 개선 및 보스 라벨 `clip_text` 적용
- [ ] `[파트 3]` `HelpGuideOverlay.gd` 오표기 6건(8속성, 급여 공식, 방어전 코스트, 유물 중첩/확률, 구획 파견 현행화) 일괄 수정
- [ ] `[파트 3]` `DataEditorScene.tscn`(12곳) 및 `DataEditorScene.gd`(3곳) `ScrollContainer`에 `follow_focus = false` 적용
- [ ] `[파트 3]` `TownPhaseScene.gd`·`StoryPlayerOverlay.gd`의 잔여 `AssetManager.play_sfx()` 호출을 `SoundManager.play_sfx()`로 통합

### 3단계 — 데드 코드 정리 · 리팩터링 (7건)
- [ ] `[파트 1]` 방어전 소환 몬스터 `_killed_count` 표기 분리 및 연속전투 `MINIBOSS`의 `boss_kills` 통계 구분
- [ ] `[파트 2]` `DataEditorScene.gd` 적 `BOSS` 티어 하향 저장 시 `boss_config: {}` 명시 전달 및 `world_sectors.json` 빈 `large_camp_wave_templates` 정리
- [ ] `[파트 3]` 미사용 프로토타입 `scenes/ui/MainTestUI.tscn` 및 `scripts/ui/MainTestUI.gd` 삭제
- [ ] `[파트 3]` 구 단일 던전 전환 데드 코드(`_deploy_dungeon_switch_dialog`, `_on_deploy_dungeon_switch_confirmed`, `selected_field_dungeon_id`) 제거
- [ ] `[파트 3]` `GlobalData.gd` 중복 하드코딩 `TEMPERAMENT_DATA`(~230줄) 정리 및 `DataEditorScene.gd:6721` `remove_child` 선행 보강
- [ ] `[파트 3]` 저리스크 리팩터링 1차: `GlobalData` 공용 UI/브리핑 + `DataEditorScene` 신규 탭 3종 + `DungeonMapScene` 오버맵/미니맵 분리 (~3,270줄 축소)
- [ ] `[파트 3]` 중리스크 리팩터링 2차: `TownPhaseScene` 훈련/대장간·연구소 탭 + `OffenseScene` AI·연속전투 HUD 분리 (~2,350줄 축소)
