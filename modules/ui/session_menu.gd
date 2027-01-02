extends CanvasLayer
## The start screen, for continuing, starting over and joining, and the small panel shown
## while playing.

const ADDRESS_HINT := "Your friend joins with: %s"
const LOADING := "Loading the map..."

var _player_ids: Array[int] = []
## New game was pressed once. The second time it happens.
var _is_sure := false

@onready var _start: Control = $Start
@onready var _address: LineEdit = %Address
@onready var _port: SpinBox = %Port
@onready var _host_button: Button = %HostButton
@onready var _new_button: Button = %NewGameButton
@onready var _join_button: Button = %JoinButton
@onready var _status: Label = %Status
@onready var _playing: Control = $Playing
@onready var _players: Label = %Players
@onready var _address_hint: Label = %AddressHint
@onready var _paused: Control = $Paused
@onready var _test_panel: Control = $TestPanel


func _ready() -> void:
	_port.value = Net.DEFAULT_PORT
	_host_button.pressed.connect(_host)
	_new_button.pressed.connect(_start_over)
	_join_button.pressed.connect(_join)
	_address.text_submitted.connect(func(_text: String) -> void: _join())
	%ResumeButton.pressed.connect(_set_paused.bind(false))
	%SaveButton.pressed.connect(func() -> void: Events.save_requested.emit())
	%LeaveButton.pressed.connect(func() -> void: Events.leave_requested.emit())
	%QuitButton.pressed.connect(func() -> void: get_tree().quit())

	Events.session_starting.connect(_on_session_starting)
	Events.session_started.connect(_on_session_started)
	Events.session_ended.connect(_on_session_ended)
	Events.player_joined.connect(_on_player_joined)
	Events.player_left.connect(_on_player_left)
	$Playing/Controls.text += ", G fly, F1 test menu" if OS.is_debug_build() else ""
	_show_start(LOADING if OS.has_feature("editor") else "")


func _unhandled_input(event: InputEvent) -> void:
	if not _playing.visible:
		return
	if event.is_action_pressed("pause"):
		_set_paused(not _paused.visible and not _test_panel.visible)
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("test_menu") and OS.is_debug_build() and not _paused.visible:
		_test_panel.visible = not _test_panel.visible
		_update_mouse()
		get_viewport().set_input_as_handled()


func _host() -> void:
	await _show_loading()
	Events.host_requested.emit(int(_port.value))


## The old world is only put aside, but nobody should do that by accident.
func _start_over() -> void:
	if not _is_sure:
		_is_sure = true
		_status.text = "This puts your old world aside. Press New game again to start over."
	elif SaveGame.put_aside(SaveGame.slot) == OK:
		_host()
	else:
		_status.text = "Your old world could not be put aside."


func _join() -> void:
	var address := _address.text.strip_edges()
	if address.is_empty():
		_status.text = "Type the host's address first."
		return
	await _show_loading()
	Events.join_requested.emit(address, int(_port.value))


## Waits until the text is on the screen, because loading the map stops the picture.
func _show_loading() -> void:
	_status.text = LOADING
	_set_buttons_disabled(true)
	await get_tree().process_frame
	await get_tree().process_frame


func _on_session_starting() -> void:
	_player_ids.clear()
	_status.text = "Connecting..."
	_set_buttons_disabled(true)


func _on_session_started(is_host: bool) -> void:
	_start.hide()
	_playing.show()
	_address_hint.visible = is_host
	# The world belongs to the host, who also keeps it.
	%SaveButton.visible = is_host
	%LeaveButton.text = "Save and leave" if is_host else "Leave game"
	if is_host:
		var addresses := Net.local_addresses()
		_address_hint.text = ADDRESS_HINT % (
				" or ".join(addresses) if not addresses.is_empty() else "no home network found"
		)
	_update_players()
	_set_paused(false)


func _on_session_ended(reason: String) -> void:
	_show_start(reason)


func _on_player_joined(peer_id: int) -> void:
	_player_ids.append(peer_id)
	_update_players()


func _on_player_left(peer_id: int) -> void:
	_player_ids.erase(peer_id)
	_update_players()


func _show_start(message: String) -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_playing.hide()
	_paused.hide()
	_test_panel.hide()
	_start.show()
	_status.text = message
	_set_buttons_disabled(false)
	_is_sure = false
	var has_save := SaveGame.has_save(SaveGame.slot)
	_host_button.text = "Continue" if has_save else "New game"
	_new_button.visible = has_save
	_host_button.grab_focus()


func _set_buttons_disabled(disabled: bool) -> void:
	for button: Button in [_host_button, _new_button, _join_button]:
		button.disabled = disabled


func _set_paused(paused: bool) -> void:
	_paused.visible = paused
	_test_panel.hide()
	_update_mouse()
	if paused:
		%ResumeButton.grab_focus()


func _update_mouse() -> void:
	var in_menu := _paused.visible or _test_panel.visible
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if in_menu else Input.MOUSE_MODE_CAPTURED


func _update_players() -> void:
	_players.text = "Players: %d of %d" % [_player_ids.size() + 1, Net.MAX_PLAYERS]
