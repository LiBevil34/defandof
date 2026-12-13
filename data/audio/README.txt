# 외부 교체 오디오 표준 폴더 (res://data/audio/)
# 빌드(Export) 시 export_data_copier 플러그인이 이 폴더를 <실행파일폴더>/data/audio/로 자동 복사합니다.
#
# [탐색 우선순위]
# 1) user://mods/audio/         (유저 모드 최우선 덮어쓰기)
# 2) <실행파일폴더>/data/audio/  (배포 빌드 외부 교체)
# 3) res://data/audio/          (프로젝트 기본 외부 오디오)
#
# [SFX 키 목록 — <key>.ogg 또는 <key>.wav 배치]
# - ui_click
# - hit
# - crit
# - heal
# - buff
# - boss_warn
# - level_up
# - gacha_open
# - wave_start
#
# [BGM 배치 경로 — bgm/<track_key>.ogg (.wav / .mp3)]
# 예: data/audio/bgm/town.ogg, data/audio/bgm/defense.ogg, data/audio/bgm/offense.ogg
