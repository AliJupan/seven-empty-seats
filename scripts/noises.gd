class_name Noises
## Sounds that things in the town make for zombies. What you hear with your
## own ears is in sounds.gd.

static func make(tree: SceneTree, at: Vector3, loudness: float, by: Node = null) -> void:
	if loudness <= 0:
		return
	for zombie: Zombie in tree.get_nodes_in_group("zombies"):
		if zombie != by:
			zombie.hear(at, loudness)


## How far the survivor's steps can be heard
static func of_steps(speed: float, sneaking: bool, running: bool) -> float:
	if speed < 0.4:
		return 0.0
	return Config.NOISE_SNEAK if sneaking else Config.NOISE_RUN if running else Config.NOISE_WALK
