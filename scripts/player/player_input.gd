class_name PlayerInput
extends RefCounted
## Снимок ввода игрока за один физический кадр.
## Состояния читают только эти поля и не зависят от Input напрямую.

## x: вправо (+), влево (-); y: назад (+), вперёд (-).
var move := Vector2.ZERO
var jump_pressed := false
var jump_held := false
var sprint_held := false
var throw_pressed := false
var catch_pressed := false
var reset_pressed := false


func update() -> void:
	move = Input.get_vector(&"move_left", &"move_right", &"move_forward", &"move_back")
	jump_pressed = Input.is_action_just_pressed(&"jump")
	jump_held = Input.is_action_pressed(&"jump")
	sprint_held = Input.is_action_pressed(&"sprint")
	throw_pressed = Input.is_action_just_pressed(&"throw_bottle")
	catch_pressed = Input.is_action_just_pressed(&"catch_bottle")
	reset_pressed = Input.is_action_just_pressed(&"reset_player")
