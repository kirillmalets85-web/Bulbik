class_name State
extends RefCounted
## Базовое состояние для конечного автомата.
## Наследники переопределяют enter / exit / physics_update.

var machine: StateMachine
var context: Node


func enter(_msg: Dictionary = {}) -> void:
	pass


func exit() -> void:
	pass


func physics_update(_delta: float) -> void:
	pass
