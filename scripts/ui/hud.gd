extends CanvasLayer
## Подсказки по управлению и текущее состояние движения Бульбика.

const CONTROLS_TEXT := "WASD — бег   •   Shift — ускорение\nSpace — прыжок (в воздухе ещё раз — двойной)\nE — бросить бутылку   •   Q — поймать / подобрать\nR — вернуться на старт"

var _player: BulbikPlayer
var _state_label: Label
var _bottle_label: Label
var _hint_label: Label


func _ready() -> void:
	_player = get_tree().get_first_node_in_group("player") as BulbikPlayer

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
	title.text = "Бульбик на площадке"
	title.add_theme_font_size_override("font_size", 22)
	box.add_child(title)

	_state_label = Label.new()
	_state_label.add_theme_font_size_override("font_size", 18)
	_state_label.add_theme_color_override("font_color", Color(1.0, 0.86, 0.45))
	box.add_child(_state_label)

	_bottle_label = Label.new()
	_bottle_label.add_theme_font_size_override("font_size", 17)
	box.add_child(_bottle_label)

	var gap := Control.new()
	gap.custom_minimum_size = Vector2(0.0, 6.0)
	box.add_child(gap)

	var controls := Label.new()
	controls.text = CONTROLS_TEXT
	controls.add_theme_font_size_override("font_size", 15)
	controls.add_theme_color_override("font_color", Color(0.86, 0.9, 0.94))
	box.add_child(controls)

	_hint_label = Label.new()
	_hint_label.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint_label.position = Vector2(0.0, -64.0)
	_hint_label.add_theme_font_size_override("font_size", 24)
	_hint_label.add_theme_color_override("font_color", Color(1.0, 0.92, 0.6))
	_hint_label.add_theme_color_override("font_outline_color", Color(0.05, 0.05, 0.05))
	_hint_label.add_theme_constant_override("outline_size", 6)
	add_child(_hint_label)

	if _player != null and _player.state_machine != null:
		_player.state_machine.state_changed.connect(_on_state_changed)


func _on_state_changed(_previous: StringName, current: StringName) -> void:
	if _state_label != null:
		_state_label.text = "Состояние: %s" % String(current)


func _process(_delta: float) -> void:
	if _player == null:
		return
	if _player.held_bottle != null:
		_bottle_label.text = "В руках: бутылка (E — бросить)"
		_bottle_label.add_theme_color_override("font_color", Color(0.62, 0.95, 0.68))
	elif _player.find_catch_target() != null:
		_bottle_label.text = "Рядом бутылка (Q — поймать / подобрать)"
		_bottle_label.add_theme_color_override("font_color", Color(0.62, 0.95, 0.68))
	else:
		_bottle_label.text = "В руках: пусто"
		_bottle_label.add_theme_color_override("font_color", Color(0.8, 0.84, 0.88))

	if _player.held_bottle == null and _player.can_catch_flying():
		_hint_label.text = "Q — поймать бутылку!"
	else:
		_hint_label.text = ""
