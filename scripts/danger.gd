class_name Danger
extends Control
## Arcs around the middle of the screen, pointing to zombies that hunt you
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
		var angle := -angle_difference(player.look.x, atan2(-away.x, -away.z)) - PI / 2
		var near := 1.0 - away.length() / 25.0
		var color := Color(1.0, 0.55, 0.2) if zombie.state == Zombie.State.WINDUP else Color(1, 1, 1)
		color.a = 0.25 + 0.65 * near
		var half := 0.06 + 0.1 * near
		draw_arc(size / 2, 170.0, angle - half, angle + half, 12, color, 3.0 + 4.0 * near, true)
