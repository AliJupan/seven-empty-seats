class_name SoundBox
extends Resource
## The recorded sounds, cut and mixed by tools/bake_sounds.gd

@export var kinds := {} # its name: some AudioStreamWAV to pick from
@export var loops := {} # its name: one AudioStreamWAV that never ends
