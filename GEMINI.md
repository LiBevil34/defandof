# DefAndOf 프로젝트 AI 개발 지침 (`GEMINI.md`)

이 문서는 본 Godot 4 프로젝트(`TownPhaseScene`, `ManagementScene`, `DungeonMapScene`, `OffenseScene`, `DefenseScene`, `MainGame` 및 공용 UI 패널)에서 UI 레이아웃 겹침·잘림·해상도 이탈 버그를 원천 방지하기 위한 필수 규칙입니다. 모든 AI 에이전트와 개발자는 UI 코드를 신규 작성하거나 수정할 때 아래 **4대 철칙**을 반드시 준수해야 합니다.

---

## UI 작성 및 수정 4대 철칙

### 1. 동적 UI 재생성 전 반드시 `GlobalData.clear_children(container)` 호출
- 동적 버튼·카드·행·슬롯을 재생성하는 모든 `_refresh_*`, `_rebuild_*`, `_update_*_list`, `_build_*` 함수에서는 **기존 자식 노드를 `child.queue_free()` 단독으로 지우는 것을 절대 금지**합니다.
- 반드시 공용 헬퍼인 **`GlobalData.clear_children(container)`** 를 호출하세요.
  ```gdscript
  # 올바른 예
  GlobalData.clear_children(list_vbox)
  for item in items:
      list_vbox.add_child(_create_row(item))

  # 금지 (동일 프레임 내 높이 계산 꼬임 및 순간 겹침 유발)
  for child in list_vbox.get_children():
      child.queue_free()
  ```
- `GlobalData.clear_children(node)`는 `is_instance_valid(node)` 검사 후 `node.remove_child(child)`를 먼저 호출한 뒤 `child.queue_free()`를 실행하여, 동일 프레임 내에서 레이아웃 높이 계산 오류와 잔존 노드 겹침을 원천 차단합니다.

### 2. 일반 `Panel` / `Control` / `MarginContainer`에 다수 UI 노드 직접 `add_child()` 금지
- 다수의 UI 노드를 일반 `Panel`, `Control`, `PanelContainer`, `MarginContainer`에 직접 `add_child()` 하면 모든 자식이 좌표 `(0, 0)`에 겹쳐 그려집니다.
- 여러 UI 요소를 배치할 때는 **반드시 `VBoxContainer`, `HBoxContainer`, `GridContainer` 내부에 추가**해야 합니다.
- 특히 런타임에 `some_button.get_parent().get_parent()` 형태로 조상 노드를 탐색해 동적 카드를 삽입하는 패턴은 `MarginContainer`나 `PanelContainer`를 잘못 가리켜 겹침 버그를 유발하므로 금지합니다. 대신 `.tscn`에 명시적인 `VBoxContainer` 슬롯(예: `%DynamicFacilityCardsVBox`)을 두거나, 대상 부모가 `BoxContainer` / `GridContainer`인지 검증한 뒤 추가하세요.

### 3. 목록·카드형 및 세로 누적 UI는 반드시 `ScrollContainer`로 감쌀 것
- 항목 수가 늘어나거나 해상도가 낮아질 때 상·하단 잘림을 방지하기 위해, 목록·카드형 패널과 세로 콘텐츠가 많이 쌓이는 영역(`TownPhaseScene`의 `[마을]`, `[성벽]`, `[대장간]`, `[연구소]`, `[보급 상점]` 탭, `ManagementScene`의 좌우 패널, 모달 목록 등)은 **반드시 `ScrollContainer`로 감싸야** 합니다.
- `ScrollContainer` 표준 설정:
  - `size_flags_horizontal = Control.SIZE_EXPAND_FILL`
  - `size_flags_vertical = Control.SIZE_EXPAND_FILL`
  - `horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED` (세로 목록 기준)
  - `follow_focus = false` (포커스 이동으로 상단 행이 의도치 않게 스크롤되어 잘리는 현상 방지)
- `ScrollContainer` 내부의 루트 `VBoxContainer`는 반드시 `size_flags_horizontal = Control.SIZE_EXPAND_FILL`을 지정하고, 내부 카드/패널(예: `WorkforceManagementPanel`)에는 `size_flags_vertical = Control.SIZE_SHRINK_BEGIN` 및 충분한 `custom_minimum_size.y`와 상하 여백을 부여해 첫 줄이 잘리거나 압축되지 않도록 합니다.

### 4. `1280x720` 및 `1920x1080` 양대 해상도 대응 (`autowrap_mode` + `SIZE_EXPAND_FILL`)
- 모든 본문·설명·요약·상태 `Label`과 긴 문구를 담는 `Button`에는 반드시 `autowrap_mode = TextServer.AUTOWRAP_WORD_SMART` (`.tscn`에서는 `autowrap_mode = 3`)와 `size_flags_horizontal = Control.SIZE_EXPAND_FILL`을 적용합니다.
- 좌우 분할 패널(`HBoxContainer`)의 고정 `custom_minimum_size.x` 합계가 `1280px`을 초과하지 않도록 설계하고, 비율 배분은 `size_flags_horizontal = Control.SIZE_EXPAND_FILL`과 `size_flags_stretch_ratio`로 처리합니다.
- 한 행에 긴 버튼과 체크박스/보조 컨트롤을 무리하게 가로 배치해 `1280px`에서 넘칠 우려가 있으면 `VBoxContainer`로 수직 분리합니다.

---

## 공용 상세 정보 팝업(`DetailInspectOverlay`) 및 통합 카드 상호작용 규칙

영웅, 장비, 아이템, 스킬, 커스텀 포탑, 건물 등 상세 설명이 필요한 모든 UI 카드는 기본 화면에 **핵심 요약(등급·이름·주스탯 2~3개·비용/액션 버튼)**만 배치하고, 긴 스탯 비교·패시브·기질·플레이버 텍스트는 아래 공용 모듈로 분리합니다.

### 1. 한 줄 호출 공용 상세 팝업 API (`GlobalData.show_detail_popup`)
- `scripts/ui/DetailInspectOverlay.gd` (`CanvasLayer`, `layer = 95`)가 `GlobalData` 산하에서 전역으로 재사용됩니다.
- 어느 씬(여관, 술집, 대장간, 보급 상점, 던전 가방 등)에서든 아래 한 줄로 일관된 디자인의 상세 모달(배경 클릭 또는 `ESC` 키로 즉시 닫힘, `ScrollContainer` + BBCode 지원)을 띄울 수 있습니다:
  ```gdscript
  GlobalData.show_detail_popup(title, subtitle, body_bbcode, badge_color)
  # 또는 도메인 전용 헬퍼 활용:
  GlobalData.show_hero_detail_popup(hero_or_tpl, is_candidate, cost)
  GlobalData.show_equipment_detail_popup(tpl, inst_id, upgrade_level, craft_cost, hero_context)
  GlobalData.show_tower_detail_popup(t_tpl)
  ```

### 2. 통합 카드 상호작용 바인딩 (`GlobalData.bind_inspect_interaction`)
- 카드(`PanelContainer`)나 슬롯 버튼(`Button`)에 아래 헬퍼를 연결해 **우클릭 / 길게 누르기(0.45초) / 더블클릭**으로 상세 팝업을 열고, **일반 좌클릭**으로 선택 하이라이트 또는 기본 액션을 충돌 없이 수행합니다:
  ```gdscript
  GlobalData.bind_inspect_interaction(card_panel, inspect_cb, primary_action_cb)
  row_hbox.add_child(GlobalData.create_inspect_icon_button(inspect_cb)) # 우측 [ⓘ] 버튼
  ```
- 카드 내부의 비활성 자식(`MarginContainer`, `VBoxContainer`, 요약 `Label`)에는 `mouse_filter = Control.MOUSE_FILTER_IGNORE`를 부여해 카드 어느 영역을 우클릭·더블클릭·길게 눌러도 `card_panel`의 상호작용이 정상 전달되도록 유지합니다.

---

## 추가 체크리스트 (UI 작업 완료 전 점검)
- [ ] `scripts/` 내 새로 추가·수정한 동적 컨테이너 갱신 코드에 `queue_free()` 단독 루프가 남아 있지 않은가?
- [ ] 동적으로 추가한 카드/행의 부모가 `VBoxContainer` / `HBoxContainer` / `GridContainer`인가? (`MarginContainer` / `PanelContainer` / `Panel` 직접 추가 여부 확인)
- [ ] 새 패널/탭의 세로 오버플로우를 감당할 `ScrollContainer` (`SIZE_EXPAND_FILL`, `follow_focus = false`)가 존재하는가?
- [ ] `1280x720` 기준으로 가로 최소 폭 합계와 긴 텍스트 줄바꿈(`autowrap_mode`)을 검증했는가?
- [ ] 새 콘텐츠 카드/목록 행이 기본 화면에 장문 설명을 욱여넣지 않고 `GlobalData.show_detail_popup()` + `GlobalData.bind_inspect_interaction()`으로 상세 정보를 분리했는가?
