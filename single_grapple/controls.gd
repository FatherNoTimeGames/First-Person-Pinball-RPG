extends "res://player/controls.gd"
## Keep the original aim, RT threshold, mouse capture, focus and restart behavior.
signal side_pull(side: int, down: bool)
signal flicked(side: int)

enum Pad { LEFT, RIGHT, LEAN_LEFT, LEAN_RIGHT, CUT, GRAPPLE }
const CAPTIONS := ["PULL L", "PULL R", "LEAN L", "LEAN R", "CUT", "GRAPPLE"]
@export_group("Quick pulls")
@export var pull_left: JoyButton = JOY_BUTTON_LEFT_SHOULDER
@export var pull_right: JoyButton = JOY_BUTTON_RIGHT_SHOULDER
@export var pull_left_key: Key = KEY_Z
@export var pull_right_key: Key = KEY_C
@export_group("Feet")
@export_range(0.45, 1.0, 0.01) var flick_threshold := 0.78
var lean := 0.0
var _armed := true
var _directions := [false, false]


func _clear() -> void:
	_armed = true
	lean = 0.0
	_directions = [false, false]
	super._clear()


func _feet(value: float) -> void:
	lean = signf(value) * clampf((absf(value) - stick_dead_zone) / (1.0 - stick_dead_zone), 0, 1)
	if lean == 0.0:
		_armed = true
	elif _armed and absf(value) >= flick_threshold:
		_armed = false
		flicked.emit(int(signf(value)))


func _pad_action(pad: int, down: bool) -> void:
	match pad:
		Pad.LEFT, Pad.RIGHT:
			side_pull.emit(-1 if pad == Pad.LEFT else 1, down)
		Pad.LEAN_LEFT, Pad.LEAN_RIGHT:
			_directions[pad - Pad.LEAN_LEFT] = down
			_feet(float(_directions[1]) - float(_directions[0]))
		Pad.CUT:
			if down:
				retract_requested.emit()
		Pad.GRAPPLE:
			_edge(down)


func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch or event is InputEventScreenDrag:
		device = Device.TOUCH
		_touch(event)
		return
	super._input(event)
	if event is InputEventJoypadMotion and event.axis == JOY_AXIS_LEFT_X:
		_feet(event.axis_value)
	elif event is InputEventJoypadButton:
		if event.button_index == pull_left:
			_pad_action(Pad.LEFT, event.pressed)
		elif event.button_index == pull_right:
			_pad_action(Pad.RIGHT, event.pressed)
	elif event is InputEventKey and not event.echo:
		var keys := [pull_left_key, pull_right_key, KEY_LEFT, KEY_RIGHT]
		for i in keys.size():
			if keys[i] in [event.physical_keycode, event.keycode]:
				_pad_action(i, event.pressed)
				return


func touch_rect(pad: int, area: Vector2) -> Rect2:
	var x := 26.0 if pad < Pad.CUT else area.x - 212.0
	if pad < Pad.CUT:
		x += (pad % 2) * 128.0
	var bottom := pad in [Pad.LEAN_LEFT, Pad.LEAN_RIGHT, Pad.GRAPPLE]
	return Rect2(x, area.y - (94 if bottom else 174), 118 if pad < Pad.CUT else 186, 68)


func _touch(event: InputEvent) -> void:
	if event is InputEventScreenDrag:
		if fingers.get(event.index, -2) == -1:
			_look(event.relative * touch_degrees)
		return
	if not event.pressed:
		var pad: int = fingers.get(event.index, -1)
		fingers.erase(event.index)
		if pad >= 0 and not fingers.values().has(pad):
			_pad_action(pad, false)
		return
	var area := get_viewport().get_visible_rect().size
	if event.position.x < 230 and event.position.y < 96:
		reset_requested.emit()
		return
	for i in CAPTIONS.size():
		if touch_rect(i, area).has_point(event.position):
			fingers[event.index] = i
			_pad_action(i, true)
			return
	fingers[event.index] = -1


func guard_steering() -> void:
	# A partial lean on exit must also center before a stronger tilt can dash.
	if lean != 0.0:
		_armed = false
