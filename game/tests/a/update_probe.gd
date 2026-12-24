extends Node
## Installed only in disposable Windows exports by Test-WindowsUpdate.ps1.

var _folder := OS.get_executable_path().get_base_dir()
var _saw_progress := false


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var shell := get_node("/root/Main/HUD/Shell")
	var updates := shell.get_node("%Updates")
	var button: Button = updates.get_node("Update")
	var bar: ProgressBar = updates.get_node("Progress")
	var message: Label = updates.get_node("Message")
	if OS.get_cmdline_user_args().is_empty():
		shell.settings.set_reduced_shake(true)
		button.pressed.emit()
		while updates.busy:
			if not button.disabled or not shell.get_node("%Host").disabled:
				_finish("Menu still active")
				return
			if bar.is_visible_in_tree() and bar.value > 0 and bar.value < bar.max_value and not _saw_progress:
				_saw_progress = true
				FileAccess.open(_folder.path_join("progress"), FileAccess.WRITE).close()
			await get_tree().process_frame
	else:
		# Wait for the background replacement process to consume the receipt.
		while FileAccess.file_exists(OS.get_executable_path() + ".updating"):
			await get_tree().process_frame
	if not shell.settings.reduced_shake or not button.is_visible_in_tree() or button.disabled:
		_finish("Settings or menu lost")
		return
	var launch := "restarted " if not OS.get_cmdline_user_args().is_empty() else ""
	_finish("%s%d %s" % [launch, updates.BUILD, message.text])


func _finish(result: String) -> void:
	var file := FileAccess.open(_folder.path_join("result.txt"), FileAccess.WRITE)
	file.store_string(result)
	file.close()
	get_tree().quit()
