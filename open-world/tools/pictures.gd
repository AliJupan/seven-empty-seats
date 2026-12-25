extends SceneTree
## Takes pictures of the game, to look at it without playing.
## godot --path . -s res://tools/pictures.gd

const VIEWS := [
	["start", 10.0, Vector3(0, 0.1, 6), Vector2(0.5, -0.12)],
	["dusk", 16.6, Vector3(-44, 0.1, -20), Vector2(-0.35, -0.05)],
	["night", 22.0, Vector3(0, 0.1, -30), Vector2(0.25, -0.1)],
	["torch", 23.0, Vector3(-30, 0.1, 16), Vector2(0.15, -0.1)],
	["square", 12.0, Vector3(5, 0.1, 5), Vector2(-2.3, -0.2)],
	["inside", 11.0, Vector3.ZERO, Vector2.ZERO],
]


func _initialize() -> void:
	var main: Node3D = load("res://scenes/main.tscn").instantiate()
	main.pauses = false
	main.seed_number = 1
	root.add_child(main)
	for i in 5:
		await process_frame
	for zombie in get_nodes_in_group("zombies"):
		zombie.free()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	await _survival(main)
	await _base(main)
	await _fight(main)
	for view: Array in VIEWS:
		main.clock.hour = view[1]
		main.player.look = view[3]
		main.player.figure.rotation.y = view[3].x
		main.player.global_position = view[2]
		main.player._torch.visible = view[0] == "torch"
		if view[0] == "inside":
			var house: Dictionary = main.plan.houses[0]
			main.player.global_position = Vector3(house.at.x, 0.1, house.at.y - 1.5)
			main.player.look = Vector2(0.6, -0.25)
		for i in 90:
			await process_frame
		var time := Time.get_ticks_msec()
		for i in 60:
			await process_frame
		print("%s: %.0f frames per second, %d draw calls" % [view[0], 60000.0 / (Time.get_ticks_msec() - time),
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)])
		root.get_texture().get_image().save_png("res://shots/%s.png" % view[0])
	await _crowd(main)
	main.hud.show_pause(true)
	await process_frame
	await process_frame
	root.get_texture().get_image().save_png("res://shots/pause.png")
	main.hud.show_pause(false)
	for zombie in get_nodes_in_group("zombies"):
		zombie.free()
	var sorts := ["plain", "runner", "screamer", "brute"]
	for i in 4:
		main.horde.add(main.player.global_position + Vector3(-1.5 + i * 1.2, 0, -3.5), -1, sorts[i])._turn = PI
	main.player.look = Vector2(0, -0.1)
	for i in 12:
		await process_frame
	root.get_texture().get_image().save_png("res://shots/sorts.png")
	for zombie in get_nodes_in_group("zombies"):
		zombie.free()
	main.player.global_position = Vector3(0, 0.1, 22)
	main.player.look.x = 0.0
	for at: Vector3 in [Vector3(-8, 0, 32), Vector3(12, 0, 22)]: # behind on the left, and right
		main.horde.add(at).hear(main.player.global_position, INF)
	for i in 20:
		await process_frame
	root.get_texture().get_image().save_png("res://shots/arcs.png")
	main.player.skills = Skills.new({"fighter": 4, "runner": 3, "quiet": 2, "survivor": 4, "builder": 2})
	for one: Array in [["fighter", 90.0], ["runner", 40.0], ["quiet", 12.0], ["survivor", 130.0], ["builder", 65.0]]:
		main.player.skills.practise(one[0], one[1])
	main._choose_skills(true)
	for i in 5:
		await process_frame
	root.get_texture().get_image().save_png("res://shots/grow.png")
	main.menu.finish()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	for i in 5:
		await process_frame
	root.get_texture().get_image().save_png("res://shots/point.png")
	var offer := ContinueMenu.new(main.clock)
	root.add_child(offer)
	for i in 5:
		await process_frame
	root.get_texture().get_image().save_png("res://shots/continue.png")
	offer.free()
	main.player.needs.food = 0.0
	main.player._lose(1000000.0, "The town got you")
	for i in 330:
		await process_frame
	root.get_texture().get_image().save_png("res://shots/end.png")
	var menu := StartMenu.new()
	root.add_child(menu)
	for id: String in ["quiet", "quiet", "quiet", "builder", "builder", "fighter"]:
		menu.skills.raise(id)
	menu._show()
	for i in 10:
		await process_frame
	root.get_texture().get_image().save_png("res://shots/menu.png")
	quit()


## By a burning stove at night, and with the backpack open
func _survival(main: Node3D) -> void:
	main.clock.hour = 20.0
	var stove: Stove = main.town.stoves[2]
	stove.left = 500.0
	var house: Dictionary = main.plan.houses[2]
	main.player.global_position = Vector3(house.at.x, 0.1, house.at.y)
	var to: Vector3 = stove.global_position - main.player.global_position
	main.player.look = Vector2(atan2(-to.x, -to.z), -0.15)
	main.player.needs.warmth = 25.0
	for i in 90:
		await process_frame
	root.get_texture().get_image().save_png("res://shots/stove.png")
	for id: String in Items.ALL:
		main.player.bag.add(id)
	main.hud.bag_screen.open(true)
	main.player.says.emit("Found: Canned beans, 2 x Firewood")
	for i in 20:
		await process_frame
	root.get_texture().get_image().save_png("res://shots/bag.png")
	main.hud.bag_screen.open(false)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


## A boarded house at night with zombies at it, from inside and outside
func _base(main: Node3D) -> void:
	main.clock.hour = 20.0
	var house: Dictionary = main.plan.houses[2]
	var room := Vector3(house.at.x, 0.1, house.at.y)
	main.player.global_position = room
	main.player.look = Vector2(house.turn + PI, -0.12)
	main.town.stoves[2].left = 500.0
	var many := 0
	for o: Opening in main.town.openings[2]:
		o._set_boards([3, 2, 3, 1, 0][many % 5])
		many += 1
	main.player.bag.counts = {"hammer": 1, "chest": 1, "planks": 6, "nails": 9, "cloth": 3, "wood": 2, "beans": 1}
	for i in 5:
		await process_frame
	main.player.bag.counts.nails = 13
	main.player.bag.counts.planks = 11
	main.player.look.y = -0.45
	main.player.look.x += 0.9
	main.player.hold("hammer")
	main.player.start_placing("chest", true)
	for i in 40:
		await process_frame
	root.get_texture().get_image().save_png("res://shots/placing.png")
	main.player.placing.fix()
	for i in 45:
		await process_frame
	root.get_texture().get_image().save_png("res://shots/building.png")
	main.player.placing.finish()
	main.player.stop_placing()
	main.player.look.x -= 0.9
	main.player.look.y = -0.12
	for i in 30:
		await process_frame
	root.get_texture().get_image().save_png("res://shots/base_inside.png")
	main.hud.bag_screen.open(true)
	for i in 10:
		await process_frame
	root.get_texture().get_image().save_png("res://shots/craft.png")
	main.hud.bag_screen.open(false)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var out := Basis(Vector3.UP, house.turn) * Vector3(2.5, 0, house.size.y / 2 + 6)
	main.player.global_position = room + out
	main.player.look = Vector2(atan2(out.x, out.z), -0.1)
	main.player.bag.add("spikes")
	main.player.consume("spikes")
	for i in 5:
		await process_frame
	main.player.placing.finish()
	main.player.stop_placing()
	for x: float in [-1.5, 0.5, 2.0]:
		main.horde.add(room + Basis(Vector3.UP, house.turn) * Vector3(x, 0, house.size.y / 2 + 2.5)).hear(room, INF)
	for i in 150:
		await process_frame
	root.get_texture().get_image().save_png("res://shots/base_outside.png")
	for zombie in get_nodes_in_group("zombies"):
		zombie.free()


## A few of them close by, seen by day and by night
func _fight(main: Node3D) -> void:
	main.player.global_position = Vector3(0, 0.1, 22)
	main.player.look = Vector2(0.15, -0.12)
	main.player.health = 100000.0
	for at: Vector3 in [Vector3(-1.2, 0, 17), Vector3(1.5, 0, 15), Vector3(3.2, 0, 18), Vector3(-3, 0, 12)]:
		main.horde.add(at).hear(main.player.global_position, 1000.0)
	for i in 40:
		await process_frame
	main.player.hit()
	for i in 18:
		await process_frame
	root.get_texture().get_image().save_png("res://shots/fight.png")
	main.clock.hour = 21.0
	main.player._torch.visible = true
	for i in 120:
		await process_frame
	root.get_texture().get_image().save_png("res://shots/fight_night.png")
	main.player._torch.visible = false
	for zombie in get_nodes_in_group("zombies"):
		zombie.free()


## The most there can ever be, all hunting at once
func _crowd(main: Node3D) -> void:
	main.player.global_position = Vector3(0, 0.1, 22)
	main.clock.hour = 12.0
	while main.horde.alive() < Config.ZOMBIES_MOST:
		main.horde.add(main.horde._outside(Vector2i.ZERO))
	var time := Time.get_ticks_msec()
	for i in 240:
		if i % 25 == 0:
			for zombie: Zombie in get_nodes_in_group("zombies"):
				zombie.hear(main.player.global_position, 1000.0)
		await process_frame
	print("%d hunting: %.0f frames per second" % [main.horde.alive(), 240000.0 / (Time.get_ticks_msec() - time)])
	root.get_texture().get_image().save_png("res://shots/crowd.png")
