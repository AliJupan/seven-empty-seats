class_name Mirror
extends SubViewportContainer
## The survivor as they are now, in the backpack. Drag to turn them around.

signal given(from: ItemSlot) # something was dropped on them

var _view := SubViewport.new()
var _figure: Figure
var _turn := PI + 0.4


func _ready() -> void:
	stretch = true
	tooltip_text = "Drag to turn"
	_view.own_world_3d = true
	_view.transparent_bg = true
	_view.msaa_3d = Viewport.MSAA_4X
	_view.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	add_child(_view)
	var surroundings := WorldEnvironment.new()
	surroundings.environment = Environment.new()
	surroundings.environment.background_mode = Environment.BG_COLOR
	surroundings.environment.background_color = Color(0, 0, 0, 0)
	surroundings.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	surroundings.environment.ambient_light_color = Color(0.6, 0.7, 0.85)
	surroundings.environment.ambient_light_energy = 0.55
	surroundings.environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	_view.add_child(surroundings)
	for one: Array in [[Vector3(-0.6, 0.7, 0), 1.7, Color(1.0, 0.9, 0.76)], [Vector3(-0.4, -2.4, 0), 1.5, Color(0.6, 0.76, 1.0)]]:
		var light := DirectionalLight3D.new()
		light.rotation = one[0]
		light.light_energy = one[1]
		light.light_color = one[2]
		_view.add_child(light)
	var camera := Camera3D.new()
	camera.fov = 26
	_view.add_child(camera)
	camera.look_at_from_position(Vector3(0, 1.15, 4.6), Vector3(0, 0.93, 0))


## Made when it is first looked at
func show_like(player: Player) -> void:
	if _figure == null:
		_figure = Figure.new()
		_view.add_child(_figure)
	_figure.hold(player.weapon)
	_figure.dress(Wear.pieces(player.needs.layers, player.gear), player.gear.has("pack"), player.needs.lacks)
	_figure.carry_pack(player.gear.has("pack") or player.bag.size() > 0)


func _process(delta: float) -> void:
	if _figure and is_visible_in_tree():
		_figure.rotation.y = _turn
		_figure.animate(0.0, false, true, delta)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and event.button_mask & MOUSE_BUTTON_MASK_LEFT:
		_turn += event.relative.x * 0.012


func _can_drop_data(_at: Vector2, data: Variant) -> bool:
	return data is ItemSlot and data.place == "bag"


func _drop_data(_at: Vector2, data: Variant) -> void:
	given.emit(data)
