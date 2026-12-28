class_name StateMachine
extends Node
## Простой конечный автомат для персонажа.
## Состояния — отдельные объекты State, которые регистрируются по имени.
## Чтобы добавить новое движение: создайте скрипт-наследник State,
## зарегистрируйте его в player.gd и вызывайте transition_to(&"Имя").

signal state_changed(previous: StringName, current: StringName)

var context: Node = null
var current: State = null
var current_name: StringName = &""

var _states: Dictionary = {}


func register_states(states: Dictionary) -> void:
	for key: Variant in states:
		var state: State = states[key]
		var state_name: StringName = StringName(key)
		state.machine = self
		state.context = context
		_states[state_name] = state


func has_state(state_name: StringName) -> bool:
	return _states.has(state_name)


func start(initial: StringName, msg: Dictionary = {}) -> void:
	assert(_states.has(initial), "StateMachine: состояние '%s' не зарегистрировано" % initial)
	current = _states[initial]
	current_name = initial
	state_changed.emit(&"", current_name)
	current.enter(msg)


func transition_to(state_name: StringName, msg: Dictionary = {}) -> void:
	if not _states.has(state_name):
		push_error("StateMachine: состояние '%s' не зарегистрировано" % state_name)
		return
	if state_name == current_name:
		return
	var previous := current_name
	if current != null:
		current.exit()
	current_name = state_name
	current = _states[state_name]
	state_changed.emit(previous, current_name)
	current.enter(msg)


func physics_update(delta: float) -> void:
	if current != null:
		current.physics_update(delta)
