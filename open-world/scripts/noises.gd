class_name Noises
## Sounds that things in the town make for zombies. What you hear with your
## own ears is in sounds.gd.

static var muffle := 1.0 # below 1 in a blizzard


## A zombie that beats on something tells the others where it wants to go.
static func of_bashing(by: Zombie) -> void:
	for zombie: Zombie in by.get_tree().get_nodes_in_group("zombies"):
		if zombie.state in [Zombie.State.IDLE, Zombie.State.LOOK] and zombie.global_position.distance_to(by.global_position) < Config.NOISE_BASH:
			zombie.hear(by.target, INF)


static func make(tree: SceneTree, at: Vector3, loudness: float, by: Node = null) -> void:
	if loudness <= 0:
		return
	for zombie: Zombie in tree.get_nodes_in_group("zombies"):
		if zombie != by:
			zombie.hear(at, loudness * muffle)
	for animal: Animal in tree.get_nodes_in_group("animals"):
		animal.hear(at, loudness * muffle)


## How far the survivor's steps can be heard
static func of_steps(speed: float, sneaking: bool, running: bool) -> float:
	if speed < 0.4:
		return 0.0
	return Config.NOISE_SNEAK if sneaking else Config.NOISE_RUN if running else Config.NOISE_WALK
