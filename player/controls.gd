extends Node
## Convert each physical control into a press and a release before the grapple reads it.
signal trigger(index: int, down: bool)
signal retract_requested(index: int)
signal reset_requested
signal interrupted

enum Device { PAD, DESKTOP, TOUCH }
const ACTIONS = [&"grapple_left", &"grapple_right"]
@export_range(30.0, 320.0) var degrees_per_second: float = 145.0
@export_range(0.01, 0.5, 0.01) var mouse_degrees: float = 0.12
@export_range(0.01, 0.6, 0.01) var touch_degrees: float = 0.16
@export_range(0.05, 0.4, 0.01) var stick_dead_zone: float = 0.16
@export_group("Retract")
@export var left_button: JoyButton = JOY_BUTTON_X
@export var right_button: JoyButton = JOY_BUTTON_B
@export var left_key: Key = KEY_X
@export var right_key: Key = KEY_B
var device := Device.PAD
var can_retract: Callable
var angles := Vector2.ZERO
var held := [false, false]
var fingers := {}
var desktop := not OS.has_feature("mobile") and DisplayServer.get_name() != "headless"


func _ready() -> void:
	if desktop:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	if Input.get_connected_joypads().is_empty():
		device = Device.TOUCH if OS.has_feature("mobile") else Device.DESKTOP
	Input.joy_connection_changed.connect(_pad_changed)


func _pad_changed(_id: int, connected: bool) -> void:
	if connected:
		device = Device.PAD
	else:
		_clear()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		_clear()


func _clear() -> void:
	held = [false, false]
	fingers.clear()
	interrupted.emit()


func _look(offset: Vector2) -> void:
	angles.x = clampf(angles.x - offset.y, -89.8, 89.8)
	angles.y = wrapf(angles.y - offset.x, -180.0, 180.0)


func step(delta: float) -> void:
	var stick := Input.get_vector(
		"look_left", "look_right", "look_up", "look_down", stick_dead_zone
	)
	_look(stick * (0.35 + 0.65 * stick.length()) * degrees_per_second * delta)


func _edge(index: int, down: bool) -> void:
	if held[index] != down:
		held[index] = down
		trigger.emit(index, down)


func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch or event is InputEventScreenDrag:
		device = Device.TOUCH
		_touch(event)
		return
	if event is InputEventMouseMotion:
		if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
			_look(event.relative * mouse_degrees)
			if event.relative.length() > 1.0:
				device = Device.DESKTOP
		return
	if event is InputEventMouseButton and desktop and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		if event.pressed:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		return
	if event is InputEventKey and event.keycode == KEY_ESCAPE and event.pressed:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		_clear()
		return
	if (
		event is InputEventJoypadButton
		or (event is InputEventJoypadMotion and absf(event.axis_value) > stick_dead_zone)
	):
		device = Device.PAD
	elif event is InputEventMouseButton or event is InputEventKey:
		device = Device.DESKTOP
	if event.is_action_pressed("reset_room"):
		reset_requested.emit()
		return
	if event.is_pressed() and not event.is_echo():
		var cut := _cut_index(event)
		if cut >= 0:
			retract_requested.emit(cut)
			return
	for i in 2:
		if event.is_action(ACTIONS[i]):
			if event is InputEventJoypadMotion:
				# Hysteresis avoids a second press when a trigger hovers around its threshold.
				var limit := InputMap.action_get_deadzone(ACTIONS[i])
				_edge(i, event.axis_value > (limit * 0.55 if held[i] else limit))
			elif not event.is_echo():
				_edge(i, event.is_pressed())


func _cut_index(event: InputEvent) -> int:
	for i in 2:
		if event is InputEventJoypadButton and event.button_index == [left_button, right_button][i]:
			return i
		if (
			event is InputEventKey
			and [left_key, right_key][i] in [event.physical_keycode, event.keycode]
		):
			return i
	return -1


func _touch(event: InputEvent) -> void:
	var size := get_viewport().get_visible_rect().size
	if event is InputEventScreenDrag:
		if fingers.get(event.index, -2) == -1:
			_look(event.relative * touch_degrees)
		return
	if not event.pressed:
		var key: int = fingers.get(event.index, -1)
		fingers.erase(event.index)
		if key >= 0 and not fingers.values().has(key):
			_edge(key, false)
		return
	var p: Vector2 = event.position
	if p.x < 230 and p.y < 96:
		reset_requested.emit()
	elif retract_pad(0, size).has_point(p):
		retract_requested.emit(0)
	elif retract_pad(1, size).has_point(p):
		retract_requested.emit(1)
	elif p.y > size.y - 135 and (p.x < 320 or p.x > size.x - 320):
		var key := 0 if p.x < size.x * 0.5 else 1
		fingers[event.index] = key
		_edge(key, true)
	else:
		fingers[event.index] = -1


func retract_pad(index: int, size: Vector2) -> Rect2:
	if can_retract.is_valid() and not can_retract.call(index):
		return Rect2()
	return Rect2(26 if index == 0 else size.x - 174, size.y - 196, 148, 58)
