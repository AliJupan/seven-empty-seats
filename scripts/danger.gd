class_name Danger
extends Control
## Arcs around the middle of the screen, pointing to zombies and wolves that hunt you
## where you can't see them. So the game is also fair without sound.

var player: Player


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	if player == null or player.dead:
		return
	for zombie: Zombie in get_tree().get_nodes_in_group("zombies"):
		var away := zombie.global_position - player.global_position
		if not zombie.hunts() or away.length() > 25.0 or player.camera.is_position_in_frustum(zombie.global_position + Vector3.UP):
			continue
		_arc(away, Color(0.75, 0.85, 1.0) if zombie.slow else Color(1.0, 0.2, 0.1) if zombie.state == Zombie.State.WINDUP else Color(1.0, 0.62, 0.15))
	for wolf: Wolf in get_tree().get_nodes_in_group("wolves"):
		var away := wolf.global_position - player.global_position
		if wolf.pack.threatens() and away.length() < 25.0 and not player.camera.is_position_in_frustum(wolf.global_position + Vector3.UP * 0.6):
			_arc(away, Color(1.0, 0.2, 0.1) if wolf.act in [Wolf.Act.CROUCH, Wolf.Act.LEAP] else Color(1.0, 0.62, 0.15) if wolf.act == Wolf.Act.CHARGE else Color(1.0, 0.95, 0.7))


func _arc(away: Vector3, color: Color) -> void:
	var angle := -angle_difference(player.look.x, atan2(-away.x, -away.z)) - PI / 2
	var near := 1.0 - away.length() / 25.0
	color.a = 0.6 + 0.4 * near
	var half := 0.09 + 0.12 * near
	var thick := 6.0 + 6.0 * near
	draw_arc(size / 2, 210.0, angle - half - 0.015, angle + half + 0.015, 16, Color(0.05, 0.03, 0.02, color.a * 0.7), thick + 5.0, true)
	draw_arc(size / 2, 210.0, angle - half, angle + half, 16, color, thick, true)
