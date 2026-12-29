class_name PlayerInput
extends RefCounted
## Снимок ввода игрока за один физический кадр.
## Состояния читают только эти поля и не зависят от Input напрямую.
## Сюда сходятся клавиатура, мышь и сенсорные кнопки (они нажимают те же действия).

## x: вправо (+), влево (-); y: назад (+), вперёд (-).
var move := Vector2.ZERO
var jump_pressed := false
var jump_held := false
var sprint_held := false
var throw_pressed := false
var catch_pressed := false
var reset_pressed := false
## Удерживается ли прицеливание (ПКМ на ПК или кнопка «Прицел» на телефоне).
var aim_held := false
## Нажат ли удар ногой (F на ПК или кнопка «Удар» на телефоне).
var kick_pressed := false


## touch_move — вектор джойстика (нулевой, если его нет).
## allow_mouse — можно ли бросать левой кнопкой мыши (только при захваченном курсоре).
func update(touch_move: Vector2 = Vector2.ZERO, allow_mouse: bool = true) -> void:
	if touch_move.length_squared() > 0.0001:
		move = touch_move
	else:
		move = Input.get_vector(&"move_left", &"move_right", &"move_forward", &"move_back")
	jump_pressed = Input.is_action_just_pressed(&"jump")
	jump_held = Input.is_action_pressed(&"jump")
	sprint_held = Input.is_action_pressed(&"sprint")
	throw_pressed = Input.is_action_just_pressed(&"throw_bottle")
	throw_pressed = throw_pressed or (allow_mouse and Input.is_action_just_pressed(&"throw_mouse"))
	catch_pressed = Input.is_action_just_pressed(&"catch_bottle")
	reset_pressed = Input.is_action_just_pressed(&"reset_player")
	aim_held = Input.is_action_pressed(&"aim")
	kick_pressed = Input.is_action_just_pressed(&"kick")
