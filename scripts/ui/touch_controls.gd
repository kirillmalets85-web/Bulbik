class_name TouchControls
extends Control
## Экранное управление для телефона.
## Слева — джойстик движения, свайп по свободной части справа — обзор камеры,
## справа круглые кнопки: Прыжок, Бросок, Удар, Поймать, Прицел, Бег, Сброс.
## Кнопки нажимают обычные действия ввода (Input.action_press), поэтому
## остальной код игры не различает клавиатуру, мышь и касания.
## Джойстик читает BulbikPlayer (move_vec), свайп — CameraRig (look_delta).

const BTN_JUMP := 0
const BTN_THROW := 1
const BTN_CATCH := 2
const BTN_AIM := 3
const BTN_SPRINT := 4
const BTN_RESET := 5
const BTN_KICK := 6

const JOY_MARGIN := 112.0
const JOY_BASE_RADIUS := 78.0
const JOY_KNOB_RADIUS := 34.0
## Сколько держать нажатие кнопки-касания, чтобы игра его точно заметила (с).
const TAP_HOLD := 0.12

## Вектор движения от джойстика: x — вправо, y — назад (как у Input.get_vector).
var move_vec := Vector2.ZERO
## Накопленное смещение свайпа для камеры (пиксели); CameraRig обнуляет его.
var look_delta := Vector2.ZERO
## Прицел и бег на телефоне — переключатели (нажал — включилось, нажал ещё — выключилось).
var aim_enabled := false
var sprint_enabled := false

var _joy_finger := -1
var _look_finger := -1
var _btn_fingers: Dictionary = {}
var _release_timers: Dictionary = {}
var _joy_center := Vector2.ZERO
var _knob := Vector2.ZERO
var _buttons: Array[Dictionary] = []
var _font: Font


func _ready() -> void:
	add_to_group("touch_controls")
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_font = ThemeDB.fallback_font
	resized.connect(_layout)
	_layout()


func _exit_tree() -> void:
	# Отпускаем всё, что могли зажать, чтобы действия не «залипли».
	for action: StringName in [&"jump", &"aim", &"sprint", &"throw_bottle", &"catch_bottle", &"reset_player", &"kick"]:
		if Input.is_action_pressed(action):
			Input.action_release(action)


func _layout() -> void:
	_buttons.clear()
	var s := size
	if s.x < 10.0 or s.y < 10.0:
		s = get_viewport_rect().size
	_joy_center = Vector2(JOY_MARGIN, s.y - JOY_MARGIN)
	var jump_pos := Vector2(s.x - 98.0, s.y - 110.0)
	_buttons.append({"id": BTN_JUMP, "pos": jump_pos, "radius": 52.0, "label": "Прыжок"})
	_buttons.append({"id": BTN_THROW, "pos": jump_pos + Vector2(-122.0, 12.0), "radius": 44.0, "label": "Бросок"})
	_buttons.append({"id": BTN_CATCH, "pos": jump_pos + Vector2(-100.0, -108.0), "radius": 40.0, "label": "Поймать"})
	_buttons.append({"id": BTN_AIM, "pos": jump_pos + Vector2(4.0, -124.0), "radius": 40.0, "label": "Прицел"})
	_buttons.append({"id": BTN_SPRINT, "pos": jump_pos + Vector2(-212.0, -110.0), "radius": 38.0, "label": "Бег"})
	_buttons.append({"id": BTN_KICK, "pos": jump_pos + Vector2(-228.0, 66.0), "radius": 44.0, "label": "Удар"})
	_buttons.append({"id": BTN_RESET, "pos": Vector2(s.x - 46.0, 46.0), "radius": 30.0, "label": "Сброс"})
	queue_redraw()


func _process(delta: float) -> void:
	if _release_timers.is_empty():
		return
	for action: Variant in _release_timers.keys():
		var left: float = _release_timers[action] - delta
		if left <= 0.0:
			Input.action_release(action)
			_release_timers.erase(action)
		else:
			_release_timers[action] = left


func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		var touch := event as InputEventScreenTouch
		if touch.pressed:
			_on_press(touch.index, touch.position)
		else:
			_on_release(touch.index)
	elif event is InputEventScreenDrag:
		var drag := event as InputEventScreenDrag
		if drag.index == _joy_finger:
			_update_joystick(drag.position)
		elif drag.index == _look_finger:
			look_delta += drag.relative


func _on_press(finger: int, pos: Vector2) -> void:
	if _joy_finger == -1 and pos.distance_to(_joy_center) <= JOY_BASE_RADIUS * 1.5:
		_joy_finger = finger
		_update_joystick(pos)
		return
	var id := _button_at(pos)
	if id >= 0:
		_btn_fingers[finger] = id
		_press_button(id)
		return
	if _look_finger == -1 and pos.x > _look_zone_left():
		_look_finger = finger


func _on_release(finger: int) -> void:
	if finger == _joy_finger:
		_joy_finger = -1
		move_vec = Vector2.ZERO
		_knob = Vector2.ZERO
		queue_redraw()
	elif _btn_fingers.has(finger):
		var id: int = _btn_fingers[finger]
		_btn_fingers.erase(finger)
		if id == BTN_JUMP:
			Input.action_release(&"jump")
		queue_redraw()
	elif finger == _look_finger:
		_look_finger = -1


func _look_zone_left() -> float:
	var w := size.x if size.x > 10.0 else get_viewport_rect().size.x
	return w * 0.36


func _update_joystick(pos: Vector2) -> void:
	var offset := (pos - _joy_center) / JOY_BASE_RADIUS
	if offset.length() > 1.0:
		offset = offset.normalized()
	move_vec = offset
	_knob = offset * JOY_BASE_RADIUS * 0.55
	queue_redraw()


func _button_at(pos: Vector2) -> int:
	for b in _buttons:
		if pos.distance_to(b.pos) <= float(b.radius) + 10.0:
			return int(b.id)
	return -1


func _press_button(id: int) -> void:
	match id:
		BTN_JUMP:
			Input.action_press(&"jump")
		BTN_THROW:
			_tap(&"throw_bottle")
		BTN_CATCH:
			_tap(&"catch_bottle")
		BTN_RESET:
			_tap(&"reset_player")
		BTN_KICK:
			_tap(&"kick")
		BTN_AIM:
			aim_enabled = not aim_enabled
			if aim_enabled:
				Input.action_press(&"aim")
			else:
				Input.action_release(&"aim")
		BTN_SPRINT:
			sprint_enabled = not sprint_enabled
			if sprint_enabled:
				Input.action_press(&"sprint")
			else:
				Input.action_release(&"sprint")
	queue_redraw()


func _tap(action: StringName) -> void:
	Input.action_press(action)
	_release_timers[action] = TAP_HOLD


func _draw() -> void:
	# --- Джойстик ---
	draw_circle(_joy_center, JOY_BASE_RADIUS, Color(0.05, 0.07, 0.09, 0.25))
	draw_arc(_joy_center, JOY_BASE_RADIUS, 0.0, TAU, 44, Color(1.0, 1.0, 1.0, 0.55), 2.5, true)
	draw_circle(_joy_center + _knob, JOY_KNOB_RADIUS, Color(1.0, 1.0, 1.0, 0.5))
	draw_arc(_joy_center + _knob, JOY_KNOB_RADIUS, 0.0, TAU, 32, Color(1.0, 1.0, 1.0, 0.8), 2.0, true)

	# --- Кнопки ---
	for b in _buttons:
		var id: int = b.id
		var pos: Vector2 = b.pos
		var r: float = b.radius
		var active := false
		match id:
			BTN_AIM:
				active = aim_enabled
			BTN_SPRINT:
				active = sprint_enabled
			BTN_JUMP:
				active = _btn_fingers.values().has(BTN_JUMP)
		var fill := Color(0.05, 0.07, 0.09, 0.42)
		var ring := Color(1.0, 1.0, 1.0, 0.72)
		if id == BTN_AIM and active:
			fill = Color(0.95, 0.55, 0.15, 0.68)
			ring = Color(1.0, 0.9, 0.62, 1.0)
		elif id == BTN_SPRINT and active:
			fill = Color(0.2, 0.65, 0.35, 0.62)
			ring = Color(0.75, 1.0, 0.8, 1.0)
		elif active:
			fill = Color(0.35, 0.45, 0.6, 0.65)
		draw_circle(pos, r, fill)
		draw_arc(pos, r, 0.0, TAU, 44, ring, 2.5, true)
		var text: String = b.label
		var fs := 16
		var text_size := _font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs)
		if text_size.x > r * 1.75:
			fs = 14
			text_size = _font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs)
		draw_string(_font, pos + Vector2(-text_size.x * 0.5, fs * 0.36), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(1.0, 1.0, 1.0, 0.95))
