extends CanvasLayer
## Интерфейс: подсказки по управлению, состояние Бульбика, счёт голов и сейвов,
## прицел. На устройствах с сенсорным экраном добавляет экранные кнопки
## и джойстик (TouchControls).

const CONTROLS_DESKTOP := "WASD — бег   •   мышь — камера   •   Shift — ускорение\nSpace — прыжок (в воздухе ещё раз — двойной)\nПКМ — прицел   •   ЛКМ / E — бросок бутылки   •   F — удар ногой\nQ — поймать / подобрать   •   R — на старт   •   Esc — курсор\nМинионы — вратари: бегают в воротах, прыгают и ловят твои бутылки\nЗабей больше голов! Бутылок на поле 50: подбирай (Q) и бросай"
const CONTROLS_TOUCH := "Джойстик слева — бег • свайп справа — камера\nКнопки: Прыжок, Бросок, Удар, Поймать, Прицел, Бег, Сброс\nМинионы — вратари: бегают в воротах, прыгают и ловят твои бутылки\nЗабей больше голов! Бутылок на поле 50: подбирай и бросай"

## Принудительно включить сенсорное управление (для проверки на ПК).
@export var force_touch_controls := false

var _player: BulbikPlayer
var _goal: FootballGoal
var _state_label: Label
var _score_label: Label
var _bottle_label: Label
var _minion_label: Label
var _controls_label: Label
var _hint_label: Label
var _crosshair: Crosshair
var _touch: TouchControls
var _goal_flash := 0.0


func _ready() -> void:
	_player = get_tree().get_first_node_in_group("player") as BulbikPlayer
	_goal = get_tree().get_first_node_in_group("football_goal") as FootballGoal

	var panel := PanelContainer.new()
	panel.position = Vector2(16.0, 16.0)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.08, 0.1, 0.12, 0.62)
	style.set_corner_radius_all(10)
	style.content_margin_left = 16.0
	style.content_margin_right = 16.0
	style.content_margin_top = 12.0
	style.content_margin_bottom = 12.0
	panel.add_theme_stylebox_override("panel", style)
	add_child(panel)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.add_child(box)

	var title := Label.new()
	title.text = "Бульбик на футболе"
	title.add_theme_font_size_override("font_size", 22)
	box.add_child(title)

	_score_label = Label.new()
	_score_label.add_theme_font_size_override("font_size", 19)
	_score_label.add_theme_color_override("font_color", Color(0.62, 0.95, 0.68))
	box.add_child(_score_label)

	_state_label = Label.new()
	_state_label.add_theme_font_size_override("font_size", 18)
	_state_label.add_theme_color_override("font_color", Color(1.0, 0.86, 0.45))
	box.add_child(_state_label)

	_bottle_label = Label.new()
	_bottle_label.add_theme_font_size_override("font_size", 17)
	box.add_child(_bottle_label)

	_minion_label = Label.new()
	_minion_label.add_theme_font_size_override("font_size", 17)
	_minion_label.add_theme_color_override("font_color", Color(0.95, 0.95, 0.62))
	box.add_child(_minion_label)

	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0.0, 6.0)
	box.add_child(gap)

	_controls_label = Label.new()
	_controls_label.text = CONTROLS_DESKTOP
	_controls_label.add_theme_font_size_override("font_size", 15)
	_controls_label.add_theme_color_override("font_color", Color(0.86, 0.9, 0.94))
	box.add_child(_controls_label)

	_hint_label = Label.new()
	_hint_label.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint_label.position = Vector2(0.0, -64.0)
	_hint_label.add_theme_font_size_override("font_size", 24)
	_hint_label.add_theme_color_override("font_color", Color(1.0, 0.92, 0.6))
	_hint_label.add_theme_color_override("font_outline_color", Color(0.05, 0.05, 0.05))
	_hint_label.add_theme_constant_override("outline_size", 6)
	add_child(_hint_label)

	_crosshair = Crosshair.new()
	add_child(_crosshair)

	if force_touch_controls or DisplayServer.is_touchscreen_available():
		enable_touch_controls()

	if _player != null and _player.state_machine != null:
		_player.state_machine.state_changed.connect(_on_state_changed)
	if _goal != null:
		_goal.goal_scored.connect(_on_goal_scored)


## Включить экранные кнопки и джойстик (телефон или принудительно).
func enable_touch_controls() -> void:
	if _touch != null:
		return
	_touch = TouchControls.new()
	add_child(_touch)
	if _controls_label != null:
		_controls_label.text = CONTROLS_TOUCH


func _on_state_changed(_previous: StringName, current: StringName) -> void:
	if _state_label != null:
		_state_label.text = "Состояние: %s" % String(current)


func _on_goal_scored(_goals: int) -> void:
	_goal_flash = 1.6


func _process(delta: float) -> void:
	if _player == null:
		return
	if _player.held_bottle != null:
		_bottle_label.text = "В руках: бутылка (ЛКМ / E — бросить)"
		_bottle_label.add_theme_color_override("font_color", Color(0.62, 0.95, 0.68))
	elif _player.find_catch_target() != null:
		_bottle_label.text = "Рядом бутылка (Q — поймать / подобрать)"
		_bottle_label.add_theme_color_override("font_color", Color(0.62, 0.95, 0.68))
	else:
		_bottle_label.text = "В руках: пусто"
		_bottle_label.add_theme_color_override("font_color", Color(0.8, 0.84, 0.88))

	var saves := 0
	for node in get_tree().get_nodes_in_group("minions"):
		var minion := node as Minion
		if minion != null:
			saves += minion.keeper_saves
	_minion_label.text = "Сейвы вратарей: %d" % saves
	if _score_label != null:
		_score_label.text = "Голы: %d" % (_goal.goal_count if _goal != null else 0)

	_goal_flash = maxf(_goal_flash - delta, 0.0)
	if _goal_flash > 0.0:
		_hint_label.text = "ГОЛ!"
	elif _player.held_bottle == null and _player.can_catch_flying():
		_hint_label.text = "Q — поймать бутылку!"
	else:
		_hint_label.text = ""
