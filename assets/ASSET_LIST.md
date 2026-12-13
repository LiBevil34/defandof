# 에셋 파일명 체크리스트 (`res://assets/`)

> 이미지(`.png` / `.webp` / `.svg` / `.jpg`)를 아래 경로·파일명으로 넣고 **Godot 에디터를 한 번 열어 자동 임포트**한 뒤 Export하면 `.exe` 안에 자동 내장됩니다.
> - 영웅은 `portraits/`와 `sprites/` 중 **한쪽만 넣어도** 초상화·전투 양쪽에 자동 공유됩니다.
> - 개별 영웅 이미지가 없으면 `assets/classes/<직업명>.png` → `assets/classes/<직군명>.png` 순으로 자동 폴백됩니다.

## 1. 영웅 (`assets/heroes/portraits/` 또는 `assets/heroes/sprites/`) — 총 19명

| 파일명 (복사용) | 이름 | 등급 | 직군 / 세부직업 | 속성 | 비고 |
|---|---|---|---|---|---|
| `hero_apprentice.png` | 견습 사수 | N | 저격 / 장궁병 | NONE | - |
| `hero_archer.png` | 궁수 | R | 저격 / 석궁병 | NONE | ★시작 영웅 |
| `hero_bard.png` | 왕실 음유시인 | N | 보조 / 음유시인 | NONE | - |
| `hero_brawler.png` | 질풍 무투가 | N | 선봉 / 무투가 | NONE | - |
| `hero_frost_mage.png` | 서리 술사 | N | 술사 / 빙결술사 | ICE | - |
| `hero_herbalist.png` | 약초사 | N | 의료 / 약초학자 | NONE | - |
| `hero_knight.png` | 기사 | N | 근위 / 검투사 | NONE | ★시작 영웅, 임시 테스트 PNG 적용됨 |
| `hero_militia.png` | 민병대 | N | 중장 / 방패수호자 | NONE | ★시작 영웅 |
| `hero_named_elena.png` | 엘레나 | SSR | 술사 / 빙결술사 | ICE | 네임드 |
| `hero_named_gideon.png` | 기데온 | SR | 중장 / 심연의 파수꾼 | EARTH | 네임드 |
| `hero_named_leon.png` | 레온 | SSR | 근위 / 검투사 | FIRE | 네임드 |
| `hero_named_moros.png` | 모로스 | SSR | 술사 / 강령술사 | DARK | 네임드 |
| `hero_named_seraphina.png` | 세라피나 | SR | 의료 / 대사제 | LIGHT | 네임드 |
| `hero_named_silvia.png` | 실비아 | SSR | 보조 / 연금술사 | DARK | 네임드 |
| `hero_named_valkyrie.png` | 카밀라 | SSR | 저격 / 석궁병 | LIGHTNING | 네임드 |
| `hero_named_vela.png` | 벨라 | SR | 특수 / 그림자 암살자 | DARK | 네임드 |
| `hero_priest.png` | 사제 | R | 의료 / 대사제 | LIGHT | ★시작 영웅 |
| `hero_scout.png` | 척후병 | N | 특수 / 척후병 | NONE | - |
| `hero_shieldbearer.png` | 방패병 | R | 중장 / 중갑돌격병 | NONE | ★시작 영웅 |

## 2. 직군 · 전직 공용 이미지 (`assets/classes/`)

### 대분류 직군 (가장 빠르게 전체 영웅 외형 적용)
| 파일명 (복사용) | 설명 |
|---|---|
| `중장.png` | 중장 직군 공용 초상화/스프라이트 |
| `근위.png` | 근위 직군 공용 초상화/스프라이트 |
| `선봉.png` | 선봉 직군 공용 초상화/스프라이트 |
| `특수.png` | 특수 직군 공용 초상화/스프라이트 |
| `보조.png` | 보조 직군 공용 초상화/스프라이트 |
| `저격.png` | 저격 직군 공용 초상화/스프라이트 |
| `술사.png` | 술사 직군 공용 초상화/스프라이트 |
| `의료.png` | 의료 직군 공용 초상화/스프라이트 |

### 세부 직업 / 전직별
| 파일명 (복사용) | 소속 직군 | 티어 |
|---|---|---|
| `방패수호자.png` | 중장 | - |
| `성기사.png` | 중장 | - |
| `심연의 파수꾼.png` | 중장 | - |
| `중갑돌격병.png` | 중장 | - |
| `검투사.png` | 근위 | - |
| `광전사.png` | 근위 | - |
| `마검사.png` | 근위 | - |
| `피의 기사.png` | 근위 | - |
| `용기사.png` | 선봉 | - |
| `무투가.png` | 선봉 | - |
| `공병대장.png` | 선봉 | - |
| `야수조련사.png` | 선봉 | - |
| `척후병.png` | 특수 | - |
| `그림자 암살자.png` | 특수 | - |
| `창술사.png` | 특수 | - |
| `의적.png` | 특수 | - |
| `쌍검무희.png` | 특수 | - |
| `음유시인.png` | 보조 | - |
| `연금술사.png` | 보조 | - |
| `사냥꾼.png` | 보조 | - |
| `주술사.png` | 보조 | - |
| `풍수사.png` | 보조 | - |
| `기계공학자.png` | 보조 | - |
| `장궁병.png` | 저격 | - |
| `석궁병.png` | 저격 | - |
| `포격수.png` | 저격 | - |
| `원소술사.png` | 술사 | - |
| `빙결술사.png` | 술사 | - |
| `시간술사.png` | 술사 | - |
| `소환사.png` | 술사 | - |
| `강령술사.png` | 술사 | - |
| `천문학자.png` | 술사 | - |
| `대사제.png` | 의료 | - |
| `전투사제.png` | 의료 | - |
| `약초학자.png` | 의료 | - |
| `점성술사.png` | 의료 | - |

## 3. 적 유닛 (`assets/enemies/`) — 총 42종

### 타입별 공용 폴백 (개별 적 이미지가 없을 때 자동 사용)
- `normal.png` (일반 적 공용 — **임시 테스트 PNG 적용됨**)
- `elite.png` (정예 적 공용)
- `siege.png` (공성 적 공용)
- `boss.png` (보스 공용)

### 개별 적 유닛 목록
| 파일명 (복사용) | 이름 | 티어 | 타입 | 속성 | 카테고리 |
|---|---|---|---|---|---|
| `enemy_abyss_overlord.png` | 심연의 재앙 군주 (BOSS) | BOSS | BOSS | DARK | MONSTER |
| `enemy_apostate_commander.png` | 배교자 군단 지휘관 (BOSS) | BOSS | BOSS | FIRE | HUMANOID |
| `enemy_crimson_archfiend.png` | 진홍 재앙 마왕 (BOSS) | BOSS | BOSS | FIRE | MONSTER |
| `enemy_var_frost_commander.png` | 서리 반란군 총사령관 (BOSS) | BOSS | BOSS | ICE | HUMANOID |
| `enemy_var_light_abyssal.png` | 태양식 타락 군주 (BOSS) | BOSS | BOSS | LIGHT | MONSTER |
| `enemy_abyss_broodmother.png` | 기생 군체 어미 (ELITE) | ELITE | ELITE | DARK | MONSTER |
| `enemy_siege_ram.png` | 공성 충차 기술병 | ELITE | SIEGE | LIGHTNING | HUMANOID |
| `enemy_siege_ram_juggernaut.png` | 강철 외골격 거수 (ELITE) | ELITE | ELITE | EARTH | MONSTER |
| `enemy_summer_salamander.png` | 열파 외골격 샐러맨더 | ELITE | ELITE | FIRE | MONSTER |
| `enemy_var_dark_bomber.png` | 암흑 산적 폭파차량 | ELITE | SIEGE | DARK | HUMANOID |
| `enemy_var_frost_golem.png` | 서리 골렘 | ELITE | ELITE | ICE | MONSTER |
| `enemy_var_light_inquisitor.png` | 성광 배교 심문관 (ELITE) | ELITE | ELITE | LIGHT | HUMANOID |
| `enemy_var_plague_hydra.png` | 역병 히드라 | ELITE | ELITE | DARK | MONSTER |
| `enemy_var_rebel_siege_ram.png` | 반란군 공성충차 | ELITE | SIEGE | EARTH | HUMANOID |
| `enemy_void_catapult.png` | 공허 마도 공성기 | ELITE | SIEGE | DARK | MONSTER |
| `enemy_void_disruptor.png` | 왜곡의 심연 교란사 (ELITE) | ELITE | ELITE | DARK | HUMANOID |
| `enemy_winter_wraith.png` | 빙결 교단 망령기사 | ELITE | ELITE | ICE | HUMANOID |
| `enemy_miniboss_abyssal_inquisitor.png` | 심연 성물 수호 심문관 | MINIBOSS | MINIBOSS | DARK | HUMANOID |
| `enemy_miniboss_ashen_executioner.png` | 잿빛 화염 처형인 | MINIBOSS | MINIBOSS | FIRE | HUMANOID |
| `enemy_miniboss_frost_matriarch.png` | 서리동굴 여왕거미 | MINIBOSS | MINIBOSS | ICE | MONSTER |
| `enemy_miniboss_iron_warden.png` | 철갑 지하감옥 간수장 | MINIBOSS | MINIBOSS | EARTH | HUMANOID |
| `enemy_miniboss_storm_behemoth.png` | 뇌전 외골격 수호거수 | MINIBOSS | MINIBOSS | LIGHTNING | MONSTER |
| `enemy_abyss_hellhound.png` | 심연 사냥개 군체 | NORMAL | NORMAL | DARK | MONSTER |
| `enemy_acid_spitter.png` | 부식 포자 분출체 | NORMAL | NORMAL | WATER | MONSTER |
| `enemy_bomb_imp.png` | 화약 자폭 변이체 | NORMAL | NORMAL | FIRE | MONSTER |
| `enemy_cult_doomsayer.png` | 심연 교단 파멸사 | NORMAL | NORMAL | DARK | HUMANOID |
| `enemy_feral_swarmer.png` | 황무지 군집 짐승 | NORMAL | NORMAL | WIND | MONSTER |
| `enemy_goblin_raider.png` | 고블린 약탈자 | NORMAL | NORMAL | WIND | HUMANOID |
| `enemy_hook_chain_raider.png` | 사슬 척후 암살자 | NORMAL | NORMAL | WIND | HUMANOID |
| `enemy_iron_phalanx.png` | 반란군 중장 방패기사 | NORMAL | NORMAL | EARTH | HUMANOID |
| `enemy_rebel_arbalest.png` | 반란군 마도석궁수 | NORMAL | NORMAL | LIGHTNING | HUMANOID |
| `enemy_shadow_acolyte.png` | 교단 주술 사제 | NORMAL | NORMAL | DARK | HUMANOID |
| `enemy_thorny_orc.png` | 가시 갑각 수인 | NORMAL | NORMAL | EARTH | MONSTER |
| `enemy_var_bandit_arbalest.png` | 산적 약탈 석궁수 | NORMAL | NORMAL | WIND | HUMANOID |
| `enemy_var_bandit_assassin.png` | 산적 자객 | NORMAL | NORMAL | WIND | HUMANOID |
| `enemy_var_cult_footman.png` | 이단 뇌전 광신병 | NORMAL | NORMAL | LIGHTNING | HUMANOID |
| `enemy_var_fire_imp.png` | 화염 임프 | NORMAL | NORMAL | FIRE | MONSTER |
| `enemy_var_heretic_pyromancer.png` | 이단 화염술사 | NORMAL | NORMAL | FIRE | HUMANOID |
| `enemy_var_lightning_thornback.png` | 뇌전 가시 거북 | NORMAL | NORMAL | LIGHTNING | MONSTER |
| `enemy_var_rebel_phalanx.png` | 반란군 철갑 중보병 | NORMAL | NORMAL | EARTH | HUMANOID |
| `enemy_var_water_hound.png` | 조류 사냥개 | NORMAL | NORMAL | WATER | MONSTER |
| `enemy_var_water_spitter.png` | 심해 부식 포자체 | NORMAL | NORMAL | WATER | MONSTER |
