extends "res://player/controls.gd"
## Keep aim and trigger input separate from the stick's steering and hop gestures.
signal enemy_reel(down: bool)
signal drop_requested
signal tutorial_requested
signal launch_requested
signal side_pull(side: int, down: bool)
signal hop_requested(direction: Vector2)

enum Pad { LEFT, RIGHT, LEAN_LEFT, LEAN_RIGHT, CUT, GRAPPLE, HOP, LAUNCH, REEL, DROP }
const CAPTIONS := [
	"PULL L", "PULL R", "LEAN L", "LEAN R", "CUT", "GRAPPLE", "HOP", "LAUNCH", "REEL", "DROP"
]
@export_group("Enemy tether")
@export var drop_button: JoyButton = JOY_BUTTON_X
@export var drop_key: Key = KEY_X
@export var reel_key: Key = KEY_Q
@export_group("Quick pulls")
@export var pull_left: JoyButton = JOY_BUTTON_LEFT_SHOULDER
@export var pull_right: JoyButton = JOY_BUTTON_RIGHT_SHOULDER
@export var pull_left_key: Key = KEY_Z
@export var pull_right_key: Key = KEY_C
@export_group("Feet")
@export_range(0.45, 1.0, 0.01) var flick_threshold := 0.78
@export var launch_button: JoyButton = JOY_BUTTON_A
@export var launch_key: Key = KEY_SPACE
@export var steer_key: Key = KEY_SHIFT
@export_range(10, 90, 1) var swipe_threshold := 32.0
var winding := false
var lean := 0.0
var towing := false
var _enemy_owner := &""
var _armed := true
var _directions := [false, false, false, false]
var _stick := Vector2.ZERO
var _queued := Vector2.ZERO
var _steer_source := &""
var _shift := false
var _swipes := {}
var _pending_look := Vector2.ZERO


# Combine mouse and touch events with the stick before limiting angular speed.
func _look(offset: Vector2) -> void:
	_pending_look += offset


func step(delta: float) -> void:
	super.step(delta)
	super._look(_pending_look)
	_pending_look = Vector2.ZERO


func _clear() -> void:
	_enemy_owner = &""
	_pending_look = Vector2.ZERO
	_armed = true
	lean = 0.0
	_directions.fill(false)
	_stick = Vector2.ZERO
	_queued = Vector2.ZERO
	_shift = false
	winding = false
	_steer_source = &""
	_swipes.clear()
	super._clear()


func _feet(direction: Vector2) -> void:
	_stick = direction
	var strength := _stick.length()
	if strength <= stick_dead_zone:
		_armed = true
	elif _armed and strength >= flick_threshold:
		_armed = false
		_queued = _stick
	elif not _queued.is_zero_approx() and strength >= flick_threshold:
		# Both axes can arrive in separate events before the same physics tick.
		_queued = _stick
	lean = (
		signf(_stick.x) * clampf((absf(_stick.x) - stick_dead_zone) / (1.0 - stick_dead_zone), 0, 1)
	)


func begin_windup() -> void:
	winding = true
	if _enemy_owner != &"":
		_enemy_owner = &""
		enemy_reel.emit(false)
	# The second trigger on this controller steers until launch or cut.
	if String(_owner).begins_with("joy_"):
		var prefix := String(_owner).get_slice("_", 1)
		var other := JOY_AXIS_TRIGGER_RIGHT if left_owns() else JOY_AXIS_TRIGGER_LEFT
		_steer_source = StringName("joy_%s_%d" % [prefix, other])


func left_owns() -> bool:
	return String(_owner).ends_with("_%d" % JOY_AXIS_TRIGGER_LEFT)


func end_windup() -> void:
	if winding:
		if steering():
			guard_steering()
		winding = false
		_owner = &""
		_steer_source = &""


func steering() -> bool:
	return winding and (_shift or _pressed.has(_steer_source))


func begin_tow() -> void:
	towing = true
	# Keep the analog press latched until release. A drifting RT cannot fire twice.
	if left_owns():
		_enemy_owner = _owner
		enemy_reel.emit(true)
	_owner = &""


func end_tow() -> void:
	towing = false
	_enemy_owner = &""


func _edge(down: bool, source: StringName = &"touch") -> void:
	var left := String(source).ends_with("_%d" % JOY_AXIS_TRIGGER_LEFT)
	var dedicated := source in [&"reel_key", &"reel_touch"]
	if dedicated or (towing and left and not winding):
		if down == _pressed.has(source):
			return
		if down:
			_pressed[source] = true
			if towing and _enemy_owner == &"" and not winding:
				_enemy_owner = source
				enemy_reel.emit(true)
		else:
			_pressed.erase(source)
			if source == _enemy_owner:
				_enemy_owner = &""
				enemy_reel.emit(false)
		return
	if not winding:
		super._edge(down, source)
		return
	if down == _pressed.has(source):
		return
	if down:
		_pressed[source] = true
	else:
		_pressed.erase(source)
	if source == _owner:
		trigger.emit(down)
	elif source == _steer_source:
		guard_steering()


func reset_feet() -> void:
	_pending_look = Vector2.ZERO
	_swipes.clear()
	guard_steering()


func guard_steering() -> void:
	_armed = _stick.length() <= stick_dead_zone
	_queued = Vector2.ZERO


func read_feet(charging: bool) -> float:
	if charging and steering():
		guard_steering()
		return lean
	if not _queued.is_zero_approx():
		hop_requested.emit(_queued.normalized())
		_queued = Vector2.ZERO
	if charging:
		var pads := fingers.values()
		return float(pads.has(Pad.LEAN_RIGHT)) - float(pads.has(Pad.LEAN_LEFT))
	return 0.0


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
			if down and not winding:
				hop_requested.emit(Vector2.LEFT if pad == Pad.LEAN_LEFT else Vector2.RIGHT)
		Pad.LAUNCH:
			if down:
				launch_requested.emit()
		Pad.CUT:
			if down:
				retract_requested.emit()
		Pad.GRAPPLE:
			_edge(down)
		Pad.REEL:
			_edge(down, &"reel_touch")
		Pad.DROP:
			if down:
				drop_requested.emit()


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
		if event.button_index == JOY_BUTTON_START and event.pressed:
			tutorial_requested.emit()
		elif event.button_index == drop_button and event.pressed:
			drop_requested.emit()
		elif event.button_index == pull_left:
			_pad_action(Pad.LEFT, event.pressed)
		elif event.button_index == pull_right:
			_pad_action(Pad.RIGHT, event.pressed)
		elif event.button_index == launch_button and event.pressed:
			launch_requested.emit()
	elif event is InputEventKey and not event.echo:
		if KEY_T in [event.physical_keycode, event.keycode] and event.pressed:
			tutorial_requested.emit()
			return
		if reel_key in [event.physical_keycode, event.keycode]:
			_edge(event.pressed, &"reel_key")
			return
		if drop_key in [event.physical_keycode, event.keycode] and event.pressed:
			drop_requested.emit()
			return
		var keys := [
			pull_left_key,
			pull_right_key,
			KEY_LEFT,
			KEY_RIGHT,
			KEY_UP,
			KEY_DOWN,
			launch_key,
			steer_key
		]
		for i in keys.size():
			if keys[i] in [event.physical_keycode, event.keycode]:
				if i < 2:
					_pad_action(i, event.pressed)
				elif i == 6:
					if event.pressed:
						launch_requested.emit()
				elif i == 7:
					_shift = event.pressed
					if winding:
						guard_steering()
				else:
					_arrow(i - 2, event.pressed)
				return


func pad_visible(pad: int) -> bool:
	if pad == Pad.LAUNCH:
		return winding
	if pad in [Pad.REEL, Pad.DROP]:
		return towing and (pad == Pad.DROP or not winding)
	return true


func touch_rect(pad: int, area: Vector2) -> Rect2:
	if pad in [Pad.REEL, Pad.DROP]:
		var y := area.y - (334 if winding else 254)
		return Rect2(area.x - (212 if pad == Pad.REEL else 115), y, 89, 68)
	if pad == Pad.LAUNCH:
		return Rect2(area.x - 212, area.y - 254, 186, 68)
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


func tutorial_button(area: Vector2) -> Rect2:
	return Rect2(area.x * 0.5 + 158, 22, 148, 54)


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
	if tutorial_button(area).has_point(event.position):
		tutorial_requested.emit()
		return
	if event.position.x < 230 and event.position.y < 96:
		reset_requested.emit()
		return
	for i in CAPTIONS.size():
		if not pad_visible(i):
			continue
		if touch_rect(i, area).has_point(event.position):
			fingers[event.index] = i
			if i == Pad.HOP:
				_swipes[event.index] = event.position
			_pad_action(i, true)
			return
	fingers[event.index] = -1
