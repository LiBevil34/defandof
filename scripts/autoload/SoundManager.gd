extends Node
## 외부 오디오 파일 우선 재생 + 경량 절차적 신스 폴백 + 카메라 쉐이크 싱글톤 (Autoload: SoundManager)
##
## [외부 오디오 파일 덮어쓰기 규칙]
## 아래 경로에 <key>.ogg 또는 <key>.wav 파일을 넣으면 즉시 우선 재생됩니다:
##   1) user://mods/audio/<key>.ogg (.wav)   (최우선 · 유저 모드)
##   2) <실행파일폴더>/data/audio/<key>.ogg (.wav)
##   3) res://data/audio/<key>.ogg (.wav)
##
## [지원 효과음 키]
##   ui_click, hit, crit, heal, buff, boss_warn, level_up, gacha_open, wave_start
##
## 외부 파일이 없는 키에 한해 procedural_sfx_enabled == true 일 때만
## AudioStreamGenerator 기반 경량 임시 신스음을 폴백 재생합니다.

const SFX_KEYS: Array[String] = [
	"ui_click",
	"hit",
	"crit",
	"heal",
	"buff",
	"boss_warn",
	"level_up",
	"gacha_open",
	"wave_start",
]

const POOL_SIZE: int = 8
const SYNTH_MIX_RATE: float = 22050.0

var master_volume: float = 1.0
var sfx_volume: float = 0.8
var procedural_sfx_enabled: bool = true

var _external_streams: Dictionary = {} # key -> AudioStream
var _players: Array[AudioStreamPlayer] = []
var _player_tokens: Array[int] = []
var _next_pool_idx: int = 0
var _play_token_counter: int = 0
var _last_play_msec: Dictionary = {} # key -> int (동일 키 과다 중첩 스로틀)

# 카메라 쉐이크 상태 (instance_id -> { "origin": Vector2, "tween": Tween })
var _shake_states: Dictionary = {}


func _ready() -> void:
	_init_player_pool()
	reload_audio_overrides()
	if SaveManager != null:
		apply_volume_settings(
			SaveManager.master_volume,
			SaveManager.sfx_volume,
			SaveManager.procedural_sfx_enabled
		)


func _ensure_sfx_bus_and_sync_players() -> String:
	if AudioServer.get_bus_index("SFX") == -1:
		var idx: int = AudioServer.bus_count
		AudioServer.add_bus(idx)
		AudioServer.set_bus_name(idx, "SFX")
		AudioServer.set_bus_send(idx, "Master")
	var target_bus: String = "SFX" if AudioServer.get_bus_index("SFX") != -1 else "Master"
	for p in _players:
		if is_instance_valid(p) and p.bus != target_bus:
			p.bus = target_bus
	return target_bus


func _init_player_pool() -> void:
	_players.clear()
	_player_tokens.clear()
	var bus_name: String = _ensure_sfx_bus_and_sync_players()
	for i in range(POOL_SIZE):
		var p := AudioStreamPlayer.new()
		p.name = "SfxPlayer_%d" % i
		p.bus = bus_name
		add_child(p)
		_players.append(p)
		_player_tokens.append(0)


func apply_volume_settings(p_master: float, p_sfx: float, p_procedural_enabled: bool) -> void:
	master_volume = clampf(p_master, 0.0, 1.0)
	sfx_volume = clampf(p_sfx, 0.0, 1.0)
	procedural_sfx_enabled = p_procedural_enabled


func _compute_player_volume_db(extra_gain: float = 1.0) -> float:
	var has_sfx_bus: bool = (AudioServer.get_bus_index("SFX") != -1)
	var lin: float = (1.0 if has_sfx_bus else sfx_volume) * extra_gain
	if master_volume <= 0.001 or sfx_volume <= 0.001 or lin <= 0.001:
		return -80.0
	return linear_to_db(clampf(lin, 0.0001, 2.0))


func reload_audio_overrides() -> void:
	_external_streams.clear()
	var search_dirs: Array[String] = _get_audio_search_dirs()
	for key in SFX_KEYS:
		var stream: AudioStream = _find_external_stream_for_key(key, search_dirs)
		if stream != null:
			_external_streams[key] = stream


func has_external_override(key: String) -> bool:
	return _external_streams.has(key)


func _get_audio_search_dirs() -> Array[String]:
	var dirs: Array[String] = []
	dirs.append(ProjectSettings.globalize_path("user://mods/audio"))
	if not OS.has_feature("editor"):
		var exe_dir: String = OS.get_executable_path().get_base_dir()
		if not exe_dir.is_empty():
			dirs.append(exe_dir.path_join("data/audio"))
	dirs.append(ProjectSettings.globalize_path("res://data/audio"))
	return dirs


func _find_external_stream_for_key(key: String, search_dirs: Array[String]) -> AudioStream:
	# 1) 외부 파일 시스템 우선 탐색 (user://mods/audio -> exe/data/audio -> res://data/audio)
	for dir_path in search_dirs:
		if dir_path.is_empty():
			continue
		for ext in ["ogg", "wav"]:
			var full_path: String = dir_path.path_join("%s.%s" % [key, ext])
			if FileAccess.file_exists(full_path):
				var loaded: AudioStream = _load_external_audio_file(full_path, ext)
				if loaded != null:
					return loaded
	# 2) 임포트된 res://data/audio 리소스 폴백
	for ext in ["ogg", "wav"]:
		var res_path: String = "res://data/audio/%s.%s" % [key, ext]
		if ResourceLoader.exists(res_path):
			var r: Resource = ResourceLoader.load(res_path)
			if r is AudioStream:
				return r as AudioStream
	return null


func _load_external_audio_file(abs_path: String, ext: String) -> AudioStream:
	if ext == "ogg":
		if AudioStreamOggVorbis.has_method("load_from_file"):
			var ogg: Variant = AudioStreamOggVorbis.call("load_from_file", abs_path)
			if ogg is AudioStream:
				return ogg as AudioStream
	elif ext == "wav":
		if AudioStreamWAV.has_method("load_from_file"):
			var wav: Variant = AudioStreamWAV.call("load_from_file", abs_path)
			if wav is AudioStream:
				return wav as AudioStream
	return null


func play_sfx(key: String, volume_scale: float = 1.0) -> void:
	if _players.is_empty():
		return
	if master_volume <= 0.001 or sfx_volume <= 0.001:
		return

	var clean_key: String = key.strip_edges().to_lower()
	if clean_key.is_empty():
		return

	# 초고속 다단 히트 시 동일 효과음 45ms 스로틀
	var now_ms: int = Time.get_ticks_msec()
	var prev_ms: int = int(_last_play_msec.get(clean_key, -9999))
	if now_ms - prev_ms < 45:
		return
	_last_play_msec[clean_key] = now_ms

	var slot_bus: String = _ensure_sfx_bus_and_sync_players()
	# 1) 외부 오디오 파일 우선 재생
	if _external_streams.has(clean_key):
		var ext_stream: AudioStream = _external_streams[clean_key]
		if ext_stream != null:
			var slot_i: int = _acquire_player_slot()
			var p: AudioStreamPlayer = _players[slot_i]
			p.stop()
			p.bus = slot_bus
			p.stream = ext_stream
			p.volume_db = _compute_player_volume_db(volume_scale)
			p.pitch_scale = randf_range(0.97, 1.03) if clean_key in ["hit", "crit"] else 1.0
			p.play()
			return

	# 2) 외부 파일이 없으면 임시 절차적 신스음 폴백 (설정 토글 준수)
	if not procedural_sfx_enabled:
		return
	_play_procedural_synth(clean_key, volume_scale)


func _acquire_player_slot() -> int:
	for i in range(_players.size()):
		if not _players[i].playing:
			_play_token_counter += 1
			_player_tokens[i] = _play_token_counter
			return i
	var idx: int = _next_pool_idx % _players.size()
	_next_pool_idx += 1
	_play_token_counter += 1
	_player_tokens[idx] = _play_token_counter
	return idx


func _play_procedural_synth(key: String, volume_scale: float = 1.0) -> void:
	var spec: Dictionary = _get_synth_spec(key)
	var duration: float = float(spec.get("duration", 0.12))
	var slot_i: int = _acquire_player_slot()
	var token: int = _player_tokens[slot_i]
	var p: AudioStreamPlayer = _players[slot_i]

	var gen := AudioStreamGenerator.new()
	gen.mix_rate = SYNTH_MIX_RATE
	gen.buffer_length = duration + 0.08

	p.stop()
	p.bus = _ensure_sfx_bus_and_sync_players()
	p.stream = gen
	p.pitch_scale = 1.0
	p.volume_db = _compute_player_volume_db(volume_scale * 0.65)
	p.play()

	var pb := p.get_stream_playback() as AudioStreamGeneratorPlayback
	if pb == null:
		p.stop()
		return

	var total_frames: int = mini(int(SYNTH_MIX_RATE * duration), pb.get_frames_available())
	var f0: float = float(spec.get("f0", 440.0))
	var f1: float = float(spec.get("f1", 440.0))
	var f2: float = float(spec.get("f2", 0.0))
	var wave_type: String = str(spec.get("wave", "sine"))
	var noise_mix: float = float(spec.get("noise", 0.0))
	var gain: float = float(spec.get("gain", 0.35))
	var pulses: int = maxi(1, int(spec.get("pulses", 1)))
	var notes: Array = spec.get("notes", [])

	var phase: float = 0.0
	var phase2: float = 0.0
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(key) + Time.get_ticks_usec()

	for i in range(total_frames):
		var t_norm: float = float(i) / float(maxi(1, total_frames - 1))
		var freq: float = lerpf(f0, f1, t_norm)
		if not notes.is_empty():
			var n_idx: int = mini(notes.size() - 1, int(floor(t_norm * float(notes.size()))))
			freq = float(notes[n_idx])

		var env: float = 1.0
		if pulses > 1:
			var local_t: float = fmod(t_norm * float(pulses), 1.0)
			env = sin(minf(local_t / 0.12, 1.0) * PI * 0.5) * pow(1.0 - local_t, 1.4)
		else:
			var attack: float = minf(t_norm / 0.06, 1.0)
			var decay: float = pow(maxf(0.0, 1.0 - t_norm), 1.55)
			env = attack * decay

		phase += (TAU * freq) / SYNTH_MIX_RATE
		var s: float = 0.0
		match wave_type:
			"square":
				s = 1.0 if sin(phase) >= 0.0 else -1.0
			"triangle":
				s = (2.0 / PI) * asin(sin(phase))
			"saw":
				s = 2.0 * (fmod(phase / TAU, 1.0)) - 1.0
			_:
				s = sin(phase)

		if f2 > 0.0:
			phase2 += (TAU * f2) / SYNTH_MIX_RATE
			s = s * 0.7 + sin(phase2) * 0.3

		if noise_mix > 0.0:
			s = lerpf(s, rng.randf_range(-1.0, 1.0), noise_mix)

		var out_v: float = clampf(s * env * gain, -0.95, 0.95)
		pb.push_frame(Vector2(out_v, out_v))

	var timer: SceneTreeTimer = get_tree().create_timer(duration + 0.05)
	timer.timeout.connect(func() -> void:
		if is_instance_valid(p) and _player_tokens[slot_i] == token:
			p.stop()
	)


func _get_synth_spec(key: String) -> Dictionary:
	match key:
		"ui_click":
			return {"duration": 0.06, "f0": 820.0, "f1": 1120.0, "wave": "triangle", "gain": 0.28}
		"hit":
			return {"duration": 0.11, "f0": 210.0, "f1": 75.0, "wave": "triangle", "noise": 0.38, "gain": 0.42}
		"crit":
			return {"duration": 0.18, "f0": 520.0, "f1": 180.0, "f2": 1040.0, "wave": "saw", "noise": 0.25, "pulses": 2, "gain": 0.44}
		"heal":
			return {"duration": 0.24, "notes": [523.25, 659.25, 783.99], "wave": "sine", "gain": 0.30}
		"buff":
			return {"duration": 0.22, "notes": [440.0, 554.37, 659.25], "wave": "triangle", "gain": 0.28}
		"boss_warn":
			return {"duration": 0.42, "f0": 140.0, "f1": 110.0, "f2": 210.0, "wave": "saw", "pulses": 2, "gain": 0.40}
		"level_up":
			return {"duration": 0.34, "notes": [523.25, 659.25, 783.99, 1046.5], "wave": "triangle", "gain": 0.34}
		"gacha_open":
			return {"duration": 0.38, "notes": [587.33, 739.99, 880.0, 1174.66], "wave": "sine", "f2": 1174.66, "gain": 0.34}
		"wave_start":
			return {"duration": 0.32, "notes": [220.0, 329.63], "wave": "saw", "f2": 440.0, "gain": 0.34}
		_:
			return {"duration": 0.08, "f0": 480.0, "f1": 420.0, "wave": "sine", "gain": 0.24}


# ==========================================
# 공용 카메라/화면 쉐이크 (설정 ON/OFF 존중 · 원위치 안전 복구)
# ==========================================
func _get_item_position(target: CanvasItem) -> Vector2:
	if target is Control:
		return (target as Control).position
	if target is Node2D:
		return (target as Node2D).position
	return Vector2.ZERO


func _set_item_position(target: CanvasItem, pos: Vector2) -> void:
	if target is Control:
		(target as Control).position = pos
	elif target is Node2D:
		(target as Node2D).position = pos


func trigger_camera_shake(target: CanvasItem, intensity: float = 8.0, duration: float = 0.22) -> void:
	if target == null or not is_instance_valid(target):
		return
	if not (target is Control or target is Node2D):
		return
	if SaveManager != null and not SaveManager.camera_shake_enabled:
		return
	if intensity <= 0.1 or duration <= 0.02:
		return

	var tid: int = target.get_instance_id()
	var cur_pos: Vector2 = _get_item_position(target)
	var origin: Vector2 = cur_pos
	if _shake_states.has(tid):
		var prev: Dictionary = _shake_states[tid]
		origin = prev.get("origin", cur_pos)
		var prev_tw: Variant = prev.get("tween", null)
		if prev_tw is Tween and is_instance_valid(prev_tw):
			(prev_tw as Tween).kill()
		_set_item_position(target, origin)

	var steps: int = clampi(int(round(duration / 0.032)), 4, 9)
	var step_dt: float = duration / float(steps + 1)
	var tw: Tween = target.create_tween()
	_shake_states[tid] = {"origin": origin, "tween": tw}

	for i in range(steps):
		var decay: float = 1.0 - (float(i) / float(steps))
		var offset := Vector2(
			randf_range(-intensity, intensity) * decay,
			randf_range(-intensity * 0.75, intensity * 0.75) * decay
		)
		tw.tween_property(target, "position", origin + offset, step_dt)
	tw.tween_property(target, "position", origin, step_dt)
	tw.finished.connect(func() -> void:
		if is_instance_valid(target):
			_set_item_position(target, origin)
		_shake_states.erase(tid)
	)
