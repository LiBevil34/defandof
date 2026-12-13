@tool
extends EditorExportPlugin
## 프로젝트 내보내기(_export_end) 완료 시 실행 파일(.exe) 옆 출력 디렉터리로
## 프로젝트의 res://data/ 폴더 전체(stories/, heroes/, events/, audio/ 및 모든 JSON 포함)를
## 재귀적으로 스캔·동기화 복사하는 내보내기 플러그인입니다.

const SOURCE_DATA_RES_PATH: String = "res://data"
const TARGET_DATA_DIR_NAME: String = "data"
const IGNORED_EXTENSIONS: PackedStringArray = ["import", "uid", "tmp"]

var _export_output_dir: String = ""
var _export_target_path: String = ""


func _get_name() -> String:
	return "ExportDataCopier"


func _export_begin(_features: PackedStringArray, _is_debug: bool, path: String, _flags: int) -> void:
	_export_output_dir = ""
	_export_target_path = path.strip_edges()
	if _export_target_path.is_empty():
		return

	var resolved_path: String = _resolve_export_path(_export_target_path)
	if resolved_path.is_empty():
		return

	# 출력 대상이 디렉터리 자체인 경우를 제외하고는 실행 파일(.exe/.pck 등)의 부모 디렉터리를 사용
	if DirAccess.dir_exists_absolute(resolved_path) and resolved_path.get_extension().is_empty():
		_export_output_dir = resolved_path.simplify_path()
	else:
		_export_output_dir = resolved_path.get_base_dir().simplify_path()


func _export_end() -> void:
	var output_dir: String = _export_output_dir
	_export_output_dir = ""
	_export_target_path = ""

	if output_dir.is_empty():
		return

	var src_root: String = ProjectSettings.globalize_path(SOURCE_DATA_RES_PATH).replace("\\", "/").simplify_path()
	var dst_root: String = output_dir.path_join(TARGET_DATA_DIR_NAME).replace("\\", "/").simplify_path()

	if not DirAccess.dir_exists_absolute(src_root):
		push_warning("[ExportDataCopier] 원본 data/ 폴더를 찾을 수 없어 복사를 건너뜁니다: %s" % src_root)
		return

	if _is_same_or_overlapping_path(src_root, dst_root):
		push_warning("[ExportDataCopier] 출력 대상(%s)이 원본 data/ 폴더(%s)와 동일하거나 겹쳐 복사를 건너뜁니다." % [dst_root, src_root])
		return

	var summary: Dictionary = sync_data_directory(src_root, dst_root)
	var copied_count: int = int(summary.get("copied_files", 0))
	var removed_files: int = int(summary.get("removed_files", 0))
	var removed_dirs: int = int(summary.get("removed_dirs", 0))
	var failed_count: int = int(summary.get("failed_files", 0))

	print(
		"[ExportDataCopier] 외부 data/ 동기화 완료: 총 %d개 파일 복사 (잔여 파일 %d개·폴더 %d개 정리) -> %s"
		% [copied_count, removed_files, removed_dirs, dst_root]
	)
	if failed_count > 0:
		push_error(
			"[ExportDataCopier] %d개 파일 복사에 실패했습니다. 출력 경로 쓰기 권한을 확인하세요: %s"
			% [failed_count, dst_root]
		)


## 원본 data/ 폴더를 대상 data/ 폴더로 깔끔하게 미러링 동기화합니다.
## 1) 원본 폴더의 모든 하위 폴더와 파일(JSON 포함)을 재귀 스캔
## 2) 대상 폴더에 남아 있는 삭제·오래된 잔여 파일 및 빈 폴더를 제거
## 3) 원본의 최신 파일 전체를 대상 폴더로 복사
func sync_data_directory(src_root: String, dst_root: String) -> Dictionary:
	var src_files: Dictionary = {} # rel_path -> src_abs_path
	var src_dirs: Dictionary = {} # rel_dir -> true
	_scan_source_recursive(src_root, "", src_files, src_dirs)

	var src_file_keys: Dictionary = {}
	for rel_path in src_files.keys():
		src_file_keys[_norm_rel_key(str(rel_path))] = true

	var src_dir_keys: Dictionary = {}
	for rel_dir in src_dirs.keys():
		src_dir_keys[_norm_rel_key(str(rel_dir))] = true

	var stats: Dictionary = {
		"copied_files": 0,
		"failed_files": 0,
		"removed_files": 0,
		"removed_dirs": 0,
	}

	if DirAccess.dir_exists_absolute(dst_root):
		_prune_stale_destination_recursive(dst_root, "", src_file_keys, src_dir_keys, stats)

	var mkdir_err: Error = DirAccess.make_dir_recursive_absolute(dst_root)
	if mkdir_err != OK and not DirAccess.dir_exists_absolute(dst_root):
		push_error("[ExportDataCopier] 대상 data/ 디렉터리 생성 실패 (err=%d): %s" % [mkdir_err, dst_root])
		stats["failed_files"] = src_files.size()
		return stats

	var sorted_dirs: Array = src_dirs.keys()
	sorted_dirs.sort()
	for rel_dir in sorted_dirs:
		var target_sub_dir: String = dst_root.path_join(str(rel_dir))
		DirAccess.make_dir_recursive_absolute(target_sub_dir)

	var sorted_files: Array = src_files.keys()
	sorted_files.sort()
	for rel_path_var in sorted_files:
		var rel_path: String = str(rel_path_var)
		var src_abs: String = str(src_files[rel_path])
		var dst_abs: String = dst_root.path_join(rel_path)
		var dst_parent: String = dst_abs.get_base_dir()
		if not DirAccess.dir_exists_absolute(dst_parent):
			DirAccess.make_dir_recursive_absolute(dst_parent)

		var copy_err: Error = DirAccess.copy_absolute(src_abs, dst_abs)
		if copy_err == OK:
			stats["copied_files"] = int(stats["copied_files"]) + 1
		else:
			stats["failed_files"] = int(stats["failed_files"]) + 1
			push_error("[ExportDataCopier] 파일 복사 실패 (err=%d): %s -> %s" % [copy_err, src_abs, dst_abs])

	return stats


func _resolve_export_path(raw_path: String) -> String:
	var normalized: String = raw_path.strip_edges().replace("\\", "/")
	if normalized.is_empty():
		return ""
	if normalized.begins_with("res://") or normalized.begins_with("user://"):
		return ProjectSettings.globalize_path(normalized).replace("\\", "/").simplify_path()
	if normalized.is_relative_path():
		var project_root: String = ProjectSettings.globalize_path("res://").replace("\\", "/").trim_suffix("/")
		return project_root.path_join(normalized).simplify_path()
	return normalized.simplify_path()


func _is_same_or_overlapping_path(path_a: String, path_b: String) -> bool:
	var a: String = path_a.replace("\\", "/").simplify_path().trim_suffix("/")
	var b: String = path_b.replace("\\", "/").simplify_path().trim_suffix("/")
	if OS.get_name() == "Windows":
		a = a.to_lower()
		b = b.to_lower()
	return a == b or a.begins_with(b + "/") or b.begins_with(a + "/")


func _norm_rel_key(rel_path: String) -> String:
	var norm: String = rel_path.replace("\\", "/")
	if OS.get_name() == "Windows":
		return norm.to_lower()
	return norm


func _scan_source_recursive(
	src_root: String,
	rel_prefix: String,
	out_files: Dictionary,
	out_dirs: Dictionary
) -> void:
	var current_dir: String = src_root if rel_prefix.is_empty() else src_root.path_join(rel_prefix)
	var dir := DirAccess.open(current_dir)
	if dir == null:
		return

	dir.include_hidden = false
	dir.include_navigational = false

	var sub_dirs: PackedStringArray = []
	var files: PackedStringArray = []
	dir.list_dir_begin()
	var entry: String = dir.get_next()
	while not entry.is_empty():
		if not entry.begins_with("."):
			if dir.current_is_dir():
				sub_dirs.append(entry)
			else:
				files.append(entry)
		entry = dir.get_next()
	dir.list_dir_end()

	sub_dirs.sort()
	files.sort()

	for file_name in files:
		var ext: String = file_name.get_extension().to_lower()
		if IGNORED_EXTENSIONS.has(ext):
			continue
		var rel_file: String = file_name if rel_prefix.is_empty() else rel_prefix.path_join(file_name)
		out_files[rel_file] = current_dir.path_join(file_name)

	for sub_name in sub_dirs:
		var rel_dir: String = sub_name if rel_prefix.is_empty() else rel_prefix.path_join(sub_name)
		out_dirs[rel_dir] = true
		_scan_source_recursive(src_root, rel_dir, out_files, out_dirs)


func _prune_stale_destination_recursive(
	dst_root: String,
	rel_prefix: String,
	src_file_keys: Dictionary,
	src_dir_keys: Dictionary,
	stats: Dictionary
) -> void:
	var current_dir: String = dst_root if rel_prefix.is_empty() else dst_root.path_join(rel_prefix)
	var dir := DirAccess.open(current_dir)
	if dir == null:
		return

	dir.include_hidden = true
	dir.include_navigational = false

	var sub_dirs: PackedStringArray = []
	var files: PackedStringArray = []
	dir.list_dir_begin()
	var entry: String = dir.get_next()
	while not entry.is_empty():
		if dir.current_is_dir():
			sub_dirs.append(entry)
		else:
			files.append(entry)
		entry = dir.get_next()
	dir.list_dir_end()

	for file_name in files:
		var rel_file: String = file_name if rel_prefix.is_empty() else rel_prefix.path_join(file_name)
		if not src_file_keys.has(_norm_rel_key(rel_file)):
			var del_err: Error = DirAccess.remove_absolute(current_dir.path_join(file_name))
			if del_err == OK:
				stats["removed_files"] = int(stats["removed_files"]) + 1

	for sub_name in sub_dirs:
		var rel_dir: String = sub_name if rel_prefix.is_empty() else rel_prefix.path_join(sub_name)
		_prune_stale_destination_recursive(dst_root, rel_dir, src_file_keys, src_dir_keys, stats)
		if not src_dir_keys.has(_norm_rel_key(rel_dir)):
			var del_dir_err: Error = DirAccess.remove_absolute(current_dir.path_join(sub_name))
			if del_dir_err == OK:
				stats["removed_dirs"] = int(stats["removed_dirs"]) + 1
