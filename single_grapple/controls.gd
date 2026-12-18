extends "res://player/controls.gd"
## Keep aim and trigger input separate from the stick's steering and hop gestures.
signal side_pull(side: int, down: bool)
signal hop_requested(direction: Vector2)

enum Pad { LEFT, RIGHT, LEAN_LEFT, LEAN_RIGHT, CUT, GRAPPLE, HOP }
const CAPTIONS := ["PULL L", "PULL R", "LEAN L", "LEAN R", "CUT", "GRAPPLE", "HOP"]
@export_group("Quick pulls")
@export var pull_left: JoyButton = JOY_BUTTON_LEFT_SHOULDER
@export var pull_right: JoyButton = JOY_BUTTON_RIGHT_SHOULDER
@export var pull_left_key: Key = KEY_Z
@export var pull_right_key: Key = KEY_C
@export_group("Feet")
@export_range(0.45, 1.0, 0.01) var flick_threshold := 0.78
@export var hop_button: JoyButton = JOY_BUTTON_LEFT_STICK
@export var hop_key: Key = KEY_SPACE
@export_range(10, 90, 1) var swipe_threshold := 32.0
var lean := 0.0
var _armed := true
var _directions := [false, false, false, false]
var _stick := Vector2.ZERO
var _queued := Vector2.ZERO
var _click := false
var _explicit := false
var _suppress_lean := false
var _swipes := {}


func _clear() -> void:
	_armed = true
	lean = 0.0
	_directions.fill(false)
	_stick = Vector2.ZERO
	_queued = Vector2.ZERO
	_click = false
	_explicit = false
	_suppress_lean = false
	_swipes.clear()
	super._clear()


func _feet(direction: Vector2) -> void:
	_stick = direction
	var strength := _stick.length()
	if strength <= stick_dead_zone:
		_armed = true
		_suppress_lean = false
	elif _armed and strength >= flick_threshold:
		_armed = false
		_queued = _stick
		_explicit = _click
		_suppress_lean = _click
	elif not _queued.is_zero_approx() and strength >= flick_threshold:
		# Both axes can arrive in separate events before the same physics tick.
		_queued = _stick
	lean = (
		signf(_stick.x) * clampf((absf(_stick.x) - stick_dead_zone) / (1.0 - stick_dead_zone), 0, 1)
	)


func _click_hop(down: bool) -> void:
	_click = down
	if down and _stick.length() > stick_dead_zone:
		_explicit = true
		_suppress_lean = true
		_armed = false
		_queued = _stick


func reset_feet() -> void:
	# Discard gestures that started before the restart, even between physics ticks.
	_queued = Vector2.ZERO
	_explicit = false
	_swipes.clear()
	_armed = _stick.length() <= stick_dead_zone
	_suppress_lean = not _armed


func guard_steering() -> void:
	# A held heading adjustment must never become a hop on trigger release.
	if not _click and _stick.length() > stick_dead_zone:
		_armed = false
	if not _explicit:
		_queued = Vector2.ZERO


func read_feet(charging: bool) -> float:
	if charging:
		guard_steering()
	if not _queued.is_zero_approx():
		hop_requested.emit(_queued.normalized())
		_queued = Vector2.ZERO
		_explicit = false
	return 0.0 if _suppress_lean or _click else lean


func _arrow(index: int, down: bool) -> void:
	_directions[index] = down
	_feet(
		Vector2(
			float(_directions[1]) - float(_directions[0]),
			float(_directions[2]) - float(_directions[3])
		)
	)


func _pad_action(pad: int, down: bool) -> void:
	match pad:
		Pad.LEFT, Pad.RIGHT:
			side_pull.emit(-1 if pad == Pad.LEFT else 1, down)
		Pad.LEAN_LEFT, Pad.LEAN_RIGHT:
			_arrow(pad - Pad.LEAN_LEFT, down)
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
	if event is InputEventJoypadMotion:
		if event.axis == JOY_AXIS_LEFT_X:
			_feet(Vector2(event.axis_value, _stick.y))
		elif event.axis == JOY_AXIS_LEFT_Y:
			_feet(Vector2(_stick.x, -event.axis_value))
	elif event is InputEventJoypadButton:
		if event.button_index == pull_left:
			_pad_action(Pad.LEFT, event.pressed)
		elif event.button_index == pull_right:
			_pad_action(Pad.RIGHT, event.pressed)
		elif event.button_index == hop_button:
			_click_hop(event.pressed)
	elif event is InputEventKey and not event.echo:
		var keys := [pull_left_key, pull_right_key, KEY_LEFT, KEY_RIGHT, KEY_UP, KEY_DOWN, hop_key]
		for i in keys.size():
			if keys[i] in [event.physical_keycode, event.keycode]:
				if i < 2:
					_pad_action(i, event.pressed)
				elif i == 6:
					_click_hop(event.pressed)
				else:
					_arrow(i - 2, event.pressed)
				return


func touch_rect(pad: int, area: Vector2) -> Rect2:
	if pad == Pad.HOP:
		return Rect2(26, area.y - 254, 246, 68)
	var x := 26.0 if pad < Pad.CUT else area.x - 212.0
	if pad < Pad.CUT:
		x += (pad % 2) * 128.0
	var bottom := pad in [Pad.LEAN_LEFT, Pad.LEAN_RIGHT, Pad.GRAPPLE]
	return Rect2(x, area.y - (94 if bottom else 174), 118 if pad < Pad.CUT else 186, 68)


func _swipe(event: InputEvent) -> void:
	if _swipes.has(event.index):
		var offset: Vector2 = event.position - _swipes[event.index]
		if offset.length() >= swipe_threshold:
			_swipes.erase(event.index)
			hop_requested.emit(Vector2(offset.x, -offset.y).normalized())


func _touch(event: InputEvent) -> void:
	if event is InputEventScreenDrag:
		if fingers.get(event.index, -2) == -1:
			_look(event.relative * touch_degrees)
		else:
			_swipe(event)
		return
	if not event.pressed:
		var pad: int = fingers.get(event.index, -1)
		_swipe(event)
		_swipes.erase(event.index)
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
			if i == Pad.HOP:
				_swipes[event.index] = event.position
			_pad_action(i, true)
			return
	fingers[event.index] = -1
