extends SceneTree
## Временная проверка: улица, магазин, охота миньонов и забег Бульбика.

var failures := 0
var seen_minion: Dictionary = {}
var seen_player: Dictionary = {}
var player: BulbikPlayer
var shop: RecycleShop
var main: Node3D


func check(cond: bool, msg: String) -> void:
	if cond:
		print("OK: ", msg)
	else:
		failures += 1
		print("FAIL: ", msg)


func frames(n: int) -> void:
	for i in n:
		await physics_frame


func _initialize() -> void:
	var scene: PackedScene = load("res://scenes/main.tscn")
	main = scene.instantiate()
	root.add_child(main)
	await frames(2)
	player = get_first_node_in_group("player") as BulbikPlayer
	shop = get_first_node_in_group("recycle_shop") as RecycleShop
	if player == null or shop == null:
		print("FAIL: сцена не загрузилась: player=%s shop=%s" % [str(player), str(shop)])
		quit(1)
		return
	check(true, "player и магазин на сцене")
	check(get_nodes_in_group("football_goal").is_empty(), "футбольных ворот больше нет")
	check(main.get_node_or_null("City") is CityStreet, "улица CityStreet на сцене")
	check(not shop.arrived, "финиш в начале открыт")
	var sign_label := shop.get_node_or_null("Body/Sign") as Label3D
	check(sign_label != null and sign_label.text == "СДАЧА СТЕКЛОТАРЫ", "вывеска магазина на месте")

	var minions := get_nodes_in_group("minions")
	check(minions.size() == 4, "4 миньона на сцене (сейчас %d)" % minions.size())
	var all_idle := true
	for node in minions:
		var m := node as Minion
		if m == null or m.global_position.distance_to(m.home_position) > 0.1 or m.state_machine.current_name != Minion.STATE_IDLE:
			all_idle = false
	check(all_idle, "все миньоны на стартовых местах в покое")
	player.state_machine.state_changed.connect(_on_player_state)

	await frames(6)
	var bottles := get_nodes_in_group("bottles")
	check(bottles.size() == 50, "50 бутылок на улице (сейчас %d)" % bottles.size())
	var bottles_ok := true
	for node in bottles:
		var b := node as Bottle
		if b == null or not b.visible or absf(b.global_position.x) > 7.3 or b.global_position.z > 27.0 or b.global_position.z < -38.0 or b.global_position.y < 0.05:
			bottles_ok = false
	check(bottles_ok, "бутылки лежат на улице, а не у магазина и не на старте")
	check(absf(player.global_position.y - 0.03) < 0.06, "Бульбик стоит на покрытии улицы (y=%.3f)" % player.global_position.y)
	var start_dist := Vector2(player.global_position.x - shop.arrival_point().x, player.global_position.z - shop.arrival_point().y).length()
	check(start_dist > 65.0 and start_dist < 80.0, "от старта до магазина %.1f м" % start_dist)

	# Коллизии: стены домов, фасад магазина и пол улицы.
	var space := main.get_world_3d().direct_space_state
	var side_hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(0.0, 1.0, 0.0), Vector3(12.0, 1.0, 0.0), 1))
	check(not side_hit.is_empty() and absf(side_hit.position.x - 8.0) < 0.3, "дом слева/справа перекрывает улицу (x=%.2f)" % (side_hit.position.x if not side_hit.is_empty() else 999.0))
	var shop_hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(0.0, 1.0, -38.0), Vector3(0.0, 1.0, -50.0), 1))
	check(not shop_hit.is_empty() and absf(shop_hit.position.z - (-44.0)) < 0.3, "фасад магазина закрывает конец улицы (z=%.2f)" % (shop_hit.position.z if not shop_hit.is_empty() else 999.0))
	var floor_hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(0.0, 4.0, 12.0), Vector3(0.0, -2.0, 12.0), 1))
	check(not floor_hit.is_empty() and absf(floor_hit.position.y - 0.03) < 0.05, "пол улицы на высоте 0.03 (y=%.3f)" % (floor_hit.position.y if not floor_hit.is_empty() else 999.0))

	# --- Сценарий 1: Бульбик бежит к магазину (вперёд + ускорение). ---
	_mark_minions()
	seen_minion.clear()
	seen_player.clear()
	Input.action_press(&"move_forward")
	Input.action_press(&"sprint")
	var arrived_time := -1.0
	var t := 0.0
	for i in 3600:
		await physics_frame
		t += 1.0 / 60.0
		if shop.arrived:
			arrived_time = t
			break
	Input.action_release(&"move_forward")
	Input.action_release(&"sprint")
	var throws := 0
	for node in minions:
		throws += (node as Minion).throws_count
	print("RUN: время=%.1f с, сбит=%d, пойман=%d, бросков=%d, z=%.1f" % [arrived_time, player.knocked_count, player.capture_count, throws, player.global_position.z])
	print("RUN minion states: ", seen_minion.keys())
	print("RUN player states: ", seen_player.keys())
	check(arrived_time > 0.0, "Бульбик добежал до магазина (t=%.1f с)" % arrived_time)
	check(shop.arrived and player.reached_shop, "финиш засчитан")
	check(player.knocked_count >= 1, "миньоны сбили Бульбика по пути (%d раз)" % player.knocked_count)
	check(player.capture_count >= 1, "миньоны ловили Бульбика по пути (%d раз)" % player.capture_count)
	check(throws >= 1, "миньоны бросали бутылки (%d шт.)" % throws)
	check(seen_minion.has(Minion.STATE_HUNT), "был переход в охоту")
	check(seen_minion.has(Minion.STATE_TACKLE), "был рывок (сбить)")
	check(seen_minion.has(Minion.STATE_GRAB), "была ловля")
	check(seen_player.has(BulbikPlayer.STATE_KNOCKED), "Бульбик падал")
	check(seen_player.has(BulbikPlayer.STATE_CAPTURED), "Бульбик был пойман")
	check(arrived_time < 40.0, "забег не затянут (%.1f с)" % arrived_time)

	# На финише Бульбика нельзя сбить, а миньоны прекращают охоту.
	var k_before := player.knocked_count
	player.knock_down(Vector3(2.0, 3.0, 0.0))
	await frames(30)
	check(player.knocked_count == k_before and not player.is_down(), "на финише Бульбика не сбить")
	var idle_after := true
	for node in minions:
		if (node as Minion).state_machine.current_name != Minion.STATE_IDLE:
			idle_after = false
	check(idle_after, "после финиша миньоны успокоились")

	# --- Сброс (R) возвращает всех на старт. ---
	player.reset_to_spawn()
	await frames(5)
	check(not shop.arrived and not player.reached_shop, "сброс снова открывает финиш")
	check(player.global_position.distance_to(player.spawn_point) < 0.3, "Бульбик снова на старте")
	var reset_ok := true
	for node in minions:
		var m := node as Minion
		if m.global_position.distance_to(m.home_position) > 0.2 or m.state_machine.current_name != Minion.STATE_IDLE or m.throws_count != 0:
			reset_ok = false
	check(reset_ok, "миньоны вернулись на места, счёт бросков сброшен")
	check(player.knocked_count == 0 and player.capture_count == 0, "счёт сбитых и пойманных сброшен")

	# --- Сценарий 2: Бульбик стоит на месте — миньоны сами находят его. ---
	seen_minion.clear()
	seen_player.clear()
	var thrown_before := 0
	for node in minions:
		thrown_before += (node as Minion).throws_count
	for i in 1200:
		await physics_frame
		if player.capture_count >= 1 and player.knocked_count >= 1 and player.capture_count >= 2:
			break
	await frames(120)
	var thrown_idle := 0
	for node in minions:
		thrown_idle += (node as Minion).throws_count
	print("IDLE: сбит=%d, пойман=%d, бросков=%d, states=%s, player=%s" % [player.knocked_count, player.capture_count, thrown_idle - thrown_before, str(seen_minion.keys()), str(seen_player.keys())])
	check(player.knocked_count >= 1, "стоящего Бульбика сбили (%d раз)" % player.knocked_count)
	check(player.capture_count >= 1, "стоящего Бульбика поймали (%d раз)" % player.capture_count)
	check(thrown_idle - thrown_before >= 1, "миньоны бросили бутылки в стоящего Бульбика (%d шт.)" % (thrown_idle - thrown_before))
	check(not player.is_captured() and not player.is_down(), "Бульбик в итоге свободен и на ногах")

	print("FAILURES=", failures)
	quit(1 if failures > 0 else 0)


func _mark_minions() -> void:
	for node in get_nodes_in_group("minions"):
		var m := node as Minion
		m.state_machine.state_changed.connect(func(_prev: StringName, cur: StringName) -> void: _on_minion_state(m, cur))


func _on_minion_state(m: Minion, cur: StringName) -> void:
	seen_minion[cur] = true


func _on_player_state(_prev: StringName, cur: StringName) -> void:
	seen_player[cur] = true
