@tool
extends EditorPlugin
## EditorExportPlugin(ExportDataCopier)을 에디터에 등록/해제하는 진입 플러그인입니다.

const ExportDataCopierScript = preload("res://addons/export_data_copier/export_data_copier.gd")

var _export_plugin: EditorExportPlugin = null


func _enter_tree() -> void:
	_export_plugin = ExportDataCopierScript.new()
	add_export_plugin(_export_plugin)


func _exit_tree() -> void:
	if _export_plugin != null:
		remove_export_plugin(_export_plugin)
		_export_plugin = null
