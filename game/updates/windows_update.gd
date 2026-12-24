extends VBoxContainer
## Only the main menu can start a Windows update.

signal busy_changed(value: bool)

const BUILD := 10
const FEED := "https://github.com/ibrahem0alhaj/gonorrhea/releases/latest/download/10-Unread-Windows-x64"
const PRODUCT := "10-unread/windows-x64/stable"
const MAX_BYTES := 512 * 1024 * 1024
const UNAVAILABLE := "Updates unavailable. Try again later."
const FAILED := "Update failed. Try again."

var busy := false
var _request := HTTPRequest.new()
var _stage := ""
var _handed_off := false

@onready var _progress: ProgressBar = $Progress
@onready var _message: Label = $Message
@onready var _button: Button = $Update


func _ready() -> void:
	set_process(false)
	_request.use_threads = true
	_request.accept_gzip = false
	_request.max_redirects = 3
	add_child(_request)
	_button.pressed.connect(_update)
	if OS.has_feature("template") and OS.get_name() == "Windows":
		_confirm_restart.call_deferred()


func _confirm_restart() -> void:
	var args := OS.get_cmdline_user_args()
	if args.has("--update-failed"):
		_status(FAILED)
		return
	if args.size() != 1 or not args[0].begins_with("--updated="):
		return
	var token := args[0].trim_prefix("--updated=")
	if token.length() != 32 or not token.is_valid_hex_number():
		return
	await RenderingServer.frame_post_draw
	if not _button.is_visible_in_tree():
		return
	var receipt := FileAccess.open(OS.get_executable_path() + "." + token + ".ready", FileAccess.WRITE)
	if receipt:
		receipt.store_string(str(BUILD))
		receipt.close()
		_status("Updated.")


func _update() -> void:
	if busy or not is_visible_in_tree() or multiplayer.multiplayer_peer is ENetMultiplayerPeer:
		return
	if OS.get_name() != "Windows" or not OS.has_feature("template"):
		_status(UNAVAILABLE)
		return
	busy = true
	_button.disabled = true
	busy_changed.emit(true)
	_status("Checking for updates…")
	_request.body_size_limit = 2048
	_request.timeout = 12
	_request.download_file = ""
	if _request.request(FEED + ".txt") != OK:
		_finish(UNAVAILABLE)
		return
	var response: Array = await _request.request_completed
	if response[0] != HTTPRequest.RESULT_SUCCESS or response[1] != 200:
		_finish(UNAVAILABLE)
		return
	var release := _verify(response[3])
	if release.is_empty():
		_finish("Couldn’t verify update.")
		return
	if release.build <= BUILD:
		_finish("Already up to date.")
		return
	await _download(release)


# The signature covers the exact first four lines, joined by LF.
func _verify(body: PackedByteArray) -> Dictionary:
	var fields := body.get_string_from_ascii().strip_edges().split("\n")
	if fields.size() != 5 or fields[0] != PRODUCT:
		return {}
	if not fields[1].is_valid_int() or not fields[2].is_valid_int():
		return {}
	var build := fields[1].to_int()
	var size := fields[2].to_int()
	if build < 1 or build > 2147483647 or size < 1 or size > MAX_BYTES:
		return {}
	if fields[3].length() != 64 or not fields[3].is_valid_hex_number():
		return {}
	var key := CryptoKey.new()
	if key.load_from_string(FileAccess.get_file_as_string("res://updates/public.txt"), true) != OK:
		return {}
	var digest := "\n".join(fields.slice(0, 4)).sha256_buffer()
	var signature := Marshalls.base64_to_raw(fields[4])
	if not Crypto.new().verify(HashingContext.HASH_SHA256, digest, signature, key):
		return {}
	return {"build": build, "size": size, "sha256": fields[3]}


func _download(release: Dictionary) -> void:
	var exe := OS.get_executable_path()
	var folder := DirAccess.open(exe.get_base_dir())
	if not folder or folder.get_space_left() < release.size + 8 * 1024 * 1024:
		_finish("Free up space and try again.")
		return
	var token := Crypto.new().generate_random_bytes(16).hex_encode()
	_stage = exe + "." + token + ".tmp"
	_request.body_size_limit = release.size
	_request.download_file = _stage
	_request.timeout = 300
	_progress.max_value = release.size
	_progress.value = 0
	_progress.show()
	_status("Downloading update…")
	if _request.request(FEED + ".exe") != OK:
		_finish(FAILED)
		return
	set_process(true)
	var response: Array = await _request.request_completed
	set_process(false)
	if response[0] != HTTPRequest.RESULT_SUCCESS or response[1] != 200 \
			or FileAccess.get_size(_stage) != release.size:
		_finish(FAILED)
		return
	_progress.value = release.size
	_status("Verifying update…")
	await get_tree().process_frame
	if FileAccess.get_sha256(_stage) != release.sha256:
		_finish("Couldn’t verify update.")
		return
	await _replace(token, release)


func _process(_delta: float) -> void:
	_progress.value = _request.get_downloaded_bytes()
	_message.text = "Downloading update… %d%%" % floori(_progress.ratio * 100)


func _replace(token: String, release: Dictionary) -> void:
	# Only generated integers and hex cross the command boundary. The helper
	# resolves our executable by PID, including names with spaces or quotes.
	var script := FileAccess.get_file_as_string("res://updates/replace.ps1")
	var powershell := OS.get_environment("SystemRoot").path_join("System32/WindowsPowerShell/v1.0/powershell.exe")
	var command := "& {\n%s\n} %d '%s' '%s' %d" % [
		script, OS.get_process_id(), token, release.sha256, release.build]
	var pid := OS.create_process(powershell, [
		"-NoProfile", "-NonInteractive", "-WindowStyle", "Hidden", "-Command", command])
	var deadline := Time.get_ticks_msec() + 15000
	while pid > 0 and OS.is_process_running(pid) and Time.get_ticks_msec() < deadline:
		if FileAccess.file_exists(_stage + ".waiting"):
			_handed_off = true
			_status("Restarting…")
			get_tree().quit()
			return
		await get_tree().create_timer(0.1).timeout
	_finish(FAILED)


func _status(message: String) -> void:
	_message.text = message
	_message.show()


func _finish(message: String) -> void:
	_clean_stage()
	_progress.hide()
	_status(message)
	busy = false
	_button.disabled = false
	busy_changed.emit(false)
	_button.grab_focus()


func _exit_tree() -> void:
	if busy and not _handed_off:
		_request.cancel_request()
		_clean_stage()


func _clean_stage() -> void:
	if not _stage.is_empty() and FileAccess.file_exists(_stage):
		DirAccess.remove_absolute(_stage)
	_stage = ""
