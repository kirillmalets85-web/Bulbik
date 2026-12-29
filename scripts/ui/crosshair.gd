class_name Crosshair
extends Control
## Прицел по центру экрана.
## В обычном режиме — маленькая точка, при прицеливании — крест с зазором.
## Если под перекрестием (или в конусе помощи) миньон — прицел становится оранжевым.

var _player: BulbikPlayer


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _process(_delta: float) -> void:
	if _player == null or not is_instance_valid(_player):
		_player = get_tree().get_first_node_in_group("player") as BulbikPlayer
	queue_redraw()


func _draw() -> void:
	var aiming := _player != null and _player.is_aiming()
	var on_minion := _player != null and _player.aim_on_minion
	var center := size * 0.5
	var col := Color(1.0, 0.62, 0.2, 1.0) if on_minion else Color(1.0, 1.0, 1.0, 0.92)
	var outline := Color(0.0, 0.0, 0.0, 0.55)

	if aiming:
		var gap := 7.0
		var length := 9.0
		var dirs: Array[Vector2] = [Vector2.RIGHT, Vector2.LEFT, Vector2.UP, Vector2.DOWN]
		for d in dirs:
			draw_line(center + d * gap, center + d * (gap + length), outline, 5.0, true)
		for d in dirs:
			draw_line(center + d * gap, center + d * (gap + length), col, 2.5, true)
		draw_circle(center, 5.0, outline)
		draw_circle(center, 2.8, col)
	else:
		draw_circle(center, 3.4, outline)
		draw_circle(center, 1.7, col)
