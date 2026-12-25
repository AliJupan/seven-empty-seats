class_name Mixer
## The ways sound takes to the ear: in the open, in the same room, through a
## wall, or echoing over the land.

static var world: OpenWorld
static var home: Array = [] # where the player is, as from world.home_at
static var sheltered := false # within walls of their own


static func set_up() -> void:
	if AudioServer.get_bus_index("World") >= 0:
		return
	AudioServer.add_bus_effect(0, AudioEffectHardLimiter.new())
	_bus("World", "Master")
	_bus("Music", "Master", _reverb(0.85, 0.32, 0.5))
	_bus("Room", "World", _reverb(0.28, 0.13, 0.55))
	var wall := AudioEffectLowPassFilter.new()
	wall.cutoff_hz = 1500.0
	_bus("Wall", "World", wall)
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Wall"), 2.0) # as easy to notice, but duller
	var echo := _reverb(0.95, 0.3, 0.65)
	echo.predelay_msec = 140.0
	echo.predelay_feedback = 0.35
	_bus("Echo", "World", echo)
	var wind := AudioEffectLowPassFilter.new()
	wind.cutoff_hz = 5000.0
	_bus("Wind", "World", wind)


static func _bus(name: String, to: String, effect: AudioEffect = null) -> void:
	AudioServer.add_bus()
	var bus := AudioServer.bus_count - 1
	AudioServer.set_bus_name(bus, name)
	AudioServer.set_bus_send(bus, to)
	if effect:
		AudioServer.add_bus_effect(bus, effect)


static func _reverb(size: float, wet: float, damping: float) -> AudioEffectReverb:
	var reverb := AudioEffectReverb.new()
	reverb.room_size = size
	reverb.wet = wet
	reverb.dry = 1.0
	reverb.damping = damping
	reverb.hipass = 0.15
	return reverb


static func way(at: Vector3, echoes: bool) -> String:
	if not is_instance_valid(world):
		return "World"
	var there := world.home_at(at)
	if (not home.is_empty() and there == home) or (sheltered and world.homestead.encloses(at)):
		return "Room"
	if sheltered or not home.is_empty() or not there.is_empty():
		return "Wall"
	return "Echo" if echoes else "World"


static func wind_heard(cutoff: float) -> void:
	(AudioServer.get_bus_effect(AudioServer.get_bus_index("Wind"), 0) as AudioEffectLowPassFilter).cutoff_hz = cutoff
