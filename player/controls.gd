extends Node
## Convert each physical control into a press and a release before the grapple reads it.
signal trigger(down: bool)
signal retract_requested
signal reset_requested
signal interrupted

enum Device { PAD, DESKTOP, TOUCH }
const GRAPPLE := &"grapple_right"
@export_range(30.0, 320.0) var degrees_per_second: float = 145.0
@export_range(0.01, 0.5, 0.01) var mouse_degrees: float = 0.12
@export_range(0.01, 0.6, 0.01) var touch_degrees: float = 0.16
@export_range(0.05, 0.4, 0.01) var stick_dead_zone: float = 0.16
@export_group("Retract")
@export var cut_button: JoyButton = JOY_BUTTON_B
@export var cut_key: Key = KEY_B
var device := Device.PAD
var angles := Vector2.ZERO
var fingers := {}
var desktop := not OS.has_feature("mobile") and DisplayServer.get_name() != "headless"
# Record even ignored presses. A held second trigger cannot steal a release
# or become a fresh press when its analog value changes.
var _pressed := {}
var _owner := &""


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
	_pressed.clear()
	_owner = &""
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


func _edge(down: bool, source: StringName = &"touch") -> void:
	if down == _pressed.has(source):
		return
	if down:
		_pressed[source] = true
		if _owner == &"":
			_owner = source
			trigger.emit(true)
	else:
		_pressed.erase(source)
		if _owner == source:
			_owner = &""
			trigger.emit(false)


func _input(event: InputEvent) -> void:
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
		if event is InputEventJoypadButton and event.button_index == cut_button:
			retract_requested.emit()
			return
		if event is InputEventKey and cut_key in [event.physical_keycode, event.keycode]:
			retract_requested.emit()
			return
	# Mirror the existing trigger action without overwriting a local project.godot.
	if event is InputEventJoypadMotion:
		if event.axis == JOY_AXIS_TRIGGER_LEFT or event.is_action(GRAPPLE):
			var source := StringName("joy_%d_%d" % [event.device, event.axis])
			var limit := InputMap.action_get_deadzone(GRAPPLE)
			_edge(event.axis_value > (limit * 0.55 if _pressed.has(source) else limit), source)
	elif event.is_action(GRAPPLE) and not event.is_echo():
		_edge(event.is_pressed(), &"mouse" if event is InputEventMouseButton else &"key")
