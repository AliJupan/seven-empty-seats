class_name Config
## Every balance number of the game. Meters, seconds and hours.

# Time
const DAY_MINUTES := 20.0 # real minutes for one day in the game
const START_HOUR := 8.0
const SUNRISE := 7.0
const SUNSET := 17.0
const TWILIGHT := 1.0 # hours it takes to get light or dark

const SAVE_EVERY := 60.0 # real seconds, and at every pause and when the window closes

# Player
const SNEAK_SPEED := 1.6
const WALK_SPEED := 3.2
const RUN_SPEED := 6.2
const ACCELERATION := 18.0
const JUMP_SPEED := 4.6
const GRAVITY := 14.0
const STAMINA := 8.0 # seconds of running
const STAMINA_BACK := 0.6 # seconds regained for each second without running
const STAMINA_TO_START := 1.5 # needed to run again once it is used up
const REACH := 2.0

# Camera
const CAMERA_DISTANCE := 3.8
const CAR_CAMERA := 7.0
const CAMERA_HEIGHT := 1.55
const CAMERA_ASIDE := 0.65
const MOUSE_SPEED := 0.0024

# Town
const BLOCK := 44.0 # from the middle of one street to the next
const BLOCKS := 4 # on each side
const ROAD := 8.0
const LOT := 18.0
const HOUSE_CHANCE := 0.82
const WALL := 0.25
const STOREY := 3.0
const DOOR_WIDTH := 1.2
const DOOR_HEIGHT := 2.2
const YARD_TREES := 90

# World
const TILE := 300.0 # each side of an area
const KINDS := {"town": 0.1, "village": 0.22, "farm": 0.24, "lake": 0.1} # chances. The rest is forest
const TREES := {"town": 700, "village": 950, "farm": 420, "lake": 520, "forest": 1000}
const ROAD_CHANCE := 0.72 # between two areas without a town or village
const HUT_CHANCE := 0.55 # a hut in the forest
const SAWMILL_CHANCE := 0.3 # that it is a sawmill instead
const TOWN_PLACES: Array[String] = ["market", "police", "pharmacy"] # one of each in every town
const VILLAGE_PLACE := 0.6 # chance of a market or pharmacy
const PLACES_AWAY := 45.0 # meters from where a game starts
const GUESTS := {"market": 5, "police": 4, "pharmacy": 3, "sawmill": 3} # zombies waiting inside
# Rare places in the wild, far from the start
const LANDMARKS: Array[String] = ["helicopter", "army", "hospital"]
const LANDMARK_CHANCE := 0.16 # for each farm, lake and forest
# There is only one of each of these. from, to: how many areas away. kinds: where
const BIG_PLACES := {
	"mine": {"from": 2, "to": 3, "kinds": ["forest"]},
	"station": {"from": 3, "to": 4, "kinds": ["forest", "farm"]},
	"tower": {"from": 2, "to": 4, "kinds": ["forest", "farm"]},
}
const BIG_ROOM := 20.0 # meters around it without trees and rocks
const BIG_GUARDS := { # the first of them are always these
	"mine": ["brute", "plain", "plain"], "station": ["runner", "runner", "runner", "runner"], "tower": ["screamer", "screamer"],
}
const MINERS := 5 # so many guards of the mine are inside
const FREIGHT_TIME := 8.0 # seconds to break it open
const FREIGHT_HOLDS := 5 # zombies
const NOISE_FREIGHT := 40.0
const TOWER_TIME := 5.0
const TOWER_RINGS := 25.0 # seconds that it is heard
const NOISE_TOWER := 100.0
const TOWER_SHOWS := 6 # areas around it whose rare places it shows
const COAT := 0.55 # share of the cold that comes through the conductor's coat
const GUARDS := {"helicopter": 4, "army": 8, "hospital": 6, "mine": 6, "station": 11, "tower": 7} # zombies around it
const GUARDS_LATER := 4 # days further on than the others
const RUMOR_CHANCE := 0.12 # that something you search holds a note about one
const RUMOR_FAR := 4 # areas away
const ARMOR := 0.65 # share of a strike that comes through body armor
const PACK_ROOM := 8 # more places in an army backpack than in a rucksack
const VIEW := 260.0 # areas closer than this are built
const LIVE := 100.0 # and those closer than this have zombies
const VIEW_SPARE := 50.0 # they go when they are this much further away
const BUILD_BUDGET := 2.5 # milliseconds for building in each frame

# Noise: how many meters away zombies hear it
const NOISE_SNEAK := 1.5
const NOISE_WALK := 7.0
const NOISE_RUN := 18.0
const NOISE_LAND := 9.0
const NOISE_DOOR := 5.0
const NOISE_HIT := 10.0
const NOISE_BASH := 14.0
const STEP_EVERY := 0.4 # seconds between two footsteps that can be heard

# Fighting
const HEALTH := 100.0
const HEAL_AFTER := 12.0 # seconds without being hurt
const HEAL := 0.4 # each second, for someone who is fed and warm
const HEAL_FOOD := 40.0
const HEAL_WARMTH := 30.0
const SAFE_AFTER_HURT := 0.9
## lands: seconds from the click until it hits. wait: seconds from one blow to the next. angle: radians to each side
## hands: what one hand holds is quick, and the other can carry a torch or shove
## right after a blow. What takes both is slow and tiring, but strong and long.
## most: how many a swing hits. knocks: they fall over.
const WEAPONS := {
	"crowbar": {"hands": 1, "blows": 1, "lands": 0.26, "reach": 2.0, "angle": 0.75, "wait": 0.65, "breath": 0.7},
	"knife": {"hands": 1, "blows": 1, "lands": 0.16, "reach": 1.75, "angle": 0.65, "wait": 0.46, "breath": 0.45},
	"hammer": {"hands": 1, "blows": 1, "lands": 0.26, "reach": 1.8, "angle": 0.7, "wait": 0.65, "breath": 0.65},
	"machete": {"hands": 1, "blows": 1.5, "lands": 0.24, "reach": 2.1, "angle": 0.8, "wait": 0.65, "breath": 0.7},
	"axe": {"hands": 2, "blows": 2, "most": 2, "lands": 0.36, "reach": 2.0, "angle": 0.75, "wait": 1.0, "breath": 1.15},
	"bat": {"hands": 2, "blows": 1.5, "most": 3, "lands": 0.36, "reach": 2.2, "angle": 0.95, "wait": 1.15, "breath": 1.35},
	"sledge": {"hands": 2, "blows": 3, "most": 2, "knocks": true, "lands": 0.5, "reach": 2.2, "angle": 0.75, "wait": 1.6, "breath": 1.9},
	"spear": {"hands": 2, "blows": 1, "lands": 0.24, "reach": 3.1, "angle": 0.4, "wait": 0.95, "breath": 1.0},
	"pick": {"hands": 2, "blows": 3, "lands": 0.42, "reach": 2.0, "angle": 0.6, "wait": 1.35, "breath": 1.5},
	"torch": {"hands": 1, "blows": 1, "lands": 0.26, "reach": 1.9, "angle": 0.75, "wait": 0.8, "breath": 0.7},
	"bow": {"hands": 2, "blows": 2, "reach": 45.0, "angle": 0.0, "wait": 1.5, "breath": 0.6},
	"pistol": {"hands": 1, "blows": 4, "reach": 40.0, "angle": 0.0, "wait": 0.45, "breath": 0.0},
}
const SWEEP_SHARE := 0.5 # of the blow, for everyone after the first
## Weapons wear out with every blow that hits something. The crowbar and the hammer don't.
const LASTS := {"axe": 90, "spear": 45, "knife": 60, "machete": 80, "bat": 50, "sledge": 110} # blows
const MENDS := {"axe": "stone", "spear": "nails", "knife": "stone", "machete": "stone", "bat": "cloth", "sledge": "wood"} # one of these makes it like new
const WEAR_WARNS := 0.8 # share after which one is told
const NOISE_SHOT := 45.0
# Quiet ways to fight
const BOW_DRAW := 0.45 # seconds from the click until the arrow flies
const NOISE_BOW := 4.0
const NOISE_ARROW := 5.0 # where it hits
const ARROW_SPEED := 48.0
const ARROW_UNAWARE := 2.0 # times harder for one that knows nothing of you
const ARROW_BREAKS := 0.25
const SILENT_BLOWS := 5.0 # from behind, sneaking: enough for all but the strongest
const SILENT_ANGLE := 1.4 # radians away from where it looks, at least
const NOISE_SILENT := 3.0
const GATHER_BREATH := 0.55 # share of the breath that a blow at a tree or a thing costs
const GATHER_WAIT := 0.78 # seconds between those, at least
const DROP_AHEAD := 0.8 # meters away lies what one puts down
const DROP_JOINS := 1.3 # and joins what already lies this close
const SHOVE_REACH := 1.8
const SHOVE_ANGLE := 1.0
const SHOVE_EVERY := 0.9
const SHOVE_STAMINA := 1.5
const SHOVE_MOST := 3 # zombies pushed over at once

# Hunger and cold
const FOOD_START := 75.0
const FOOD_LASTS := 26.0 # minutes from full to starving: over a day
const HUNGER_RUNNING := 1.8
const STARVING := 0.35 # health lost each second
const WARM_OUTSIDE := 9.0 # minutes from warm to freezing, by day
const WARM_INSIDE := 28.0 # in a house without a fire
const COLD_NIGHT := 2.0 # times faster by night
const CLOTHES_HELP := 0.75 # share of the cold that is left, for each piece
const CLOTHES_MOST := 3
## How much faster the cold comes without these. In underwear it is 2.8 times
const BARE := {"hat": 1.15, "shirt": 1.4, "jeans": 1.35, "boots": 1.3}
const FREEZING := 0.6
const FIRE_WARMS := 1.6 # each second
const FIRE_TIME := 150.0 # seconds one piece of wood burns: three hours of the game
const FIRE_MOST := 750.0
const FIRE_LIGHT_TIME := 1.2
const CAMPFIRE_WARMS := 0.9
const CAMPFIRE_REACH := 3.5 # meters
const CAMPFIRE_MOST := 450.0
const CAMPFIRE_STORM := 3.0 # times faster it burns in a blizzard
const WARN_FOOD := 30.0
const WARN_WARMTH := 30.0

# Injuries. They can be turned off in the pause menu.
const BITE_INFECTS := 0.12 # chance for each strike that hurts
const BITE_CLEAN := 150.0 # seconds in which a bandage is enough
const FEVER_LASTS := 2400.0 # seconds without medicine: two days
const FEVER_COSTS := 0.06 # health each second
const FEVER_LEAVES := 0.4 # share of the health below which it takes nothing
const LEG_LASTS := 600.0
const LEG_SPEED := 0.65 # share of the running speed: just faster than zombies
const LEG_FALL := 8.0 # speed of a fall from which it can happen
const LEG_BRUTE := 0.3 # chance when a brute strikes
const LEG_CRASH := 0.5 # and in a hard crash with the car
const LEG_CRASH_FROM := 9.0 # speed lost at once
const SPLINT_SPEED := 0.88
const SPLINT_HELPS := 0.4 # share of the time that is left with one
const FROST_BELOW := 12.0 # warmth
const FROST_ABOVE := 50.0 # from which it gets better away from a fire
const FROST_AFTER := 50.0 # seconds
const FROST_SLOWS := 1.35 # times longer for work and between blows

# Skills: numbers from 1 to 10
const SKILL_POINTS := 10 # at the start
## What one gets better at by doing it: how much of it counts
const SKILL_FIRST := 70.0 # practice from 1 to 2
const SKILL_MORE := 30.0 # and more for every level after that
const PRACTICE := {
	"blow": 3.0, "kill": 12.0, "horde": 60.0, # fighter
	"run": 0.25, # runner, each step
	"sneak": 0.3, "sneak_near": 1.2, "silent": 20.0, # quiet: each step, near a zombie that knows nothing, and a silent kill
	"eat": 4.0, "cook": 8.0, "heal": 6.0, "hunt": 10.0, "night": 40.0, # survivor
	"make": 5.0, "build": 10.0, "board": 4.0, "mend": 4.0, "gather": 1.2, # builder
}
const PRACTICE_NEAR := 18.0 # meters to that zombie
## What each skill does at 1 and at 10, and evenly in between. Shares of the
## usual, except for health, planks and room, which are added.
const SKILLS := {
	"fighter": {"blows": [1.0, 2.0], "health": [0.0, 60.0], "breath": [1.0, 0.5]},
	"runner": {"breath": [1.0, 1.8], "recovery": [1.0, 2.0], "speed": [1.0, 1.15]},
	"quiet": {"walking": [1.0, 0.5], "running": [1.0, 0.55], "hands": [1.0, 0.4]},
	"survivor": {"hunger": [1.0, 0.55], "cold": [1.0, 0.55], "healing": [1.0, 2.5]},
	"builder": {"work": [1.0, 0.4], "planks": [0.0, 3.0], "room": [0.0, 9.0]},
}

# Searching
const SEARCH_TIME := 2.4
const SAFE_TIME := 7.0
const NOISE_SEARCH := 3.0
const BAG_SIZE := 16 # places in a chest, and with a rucksack
const POCKETS := 6 # places without one
const RUCKSACK_CHANCE := 0.2 # of finding one where people keep them, while you have none
const RUCKSACK_SURE := 6 # the search that finds one for certain
const RUCKSACK_IN: Array[String] = ["wardrobe", "attic", "car", "locker", "luggage"]
const BAG_START: Array[String] = ["chocolate", "bandage", "wood"]

# Blizzards
const STORM_FIRST := 1.3 # days until the first can come
const STORM_PAUSE := 0.7 # days between two, up to two and a half times that
const STORM_SHORT := 3.0 # hours
const STORM_LONG := 6.0
const STORM_RISES := 35.0 # seconds to its full strength
const STORM_WARNS := 45.0 # seconds before it begins
const STORM_MUFFLE := 0.5 # share of the usual distance at which you are heard
const STORM_HIDES := 0.5 # and at which your light is seen
const STORM_COLD := 1.8 # times colder outside

# Footprints
const PRINTS_MOST := 420
const PRINTS_EVERY := 0.75 # meters
const PRINTS_LAST := 200.0 # seconds
const PRINTS_STORM := 14.0 # times faster gone in a blizzard
const PRINTS_FELT := 1.3 # how close a zombie has to come
const PRINTS_LOOK := 0.7 # seconds between two looks at the ground

# Groups that wander through the country
const GROUP_FIRST := 2.2 # days until the first can come
const GROUP_PAUSE := 0.7 # days between two, up to twice that
const GROUP_SIZE := 5 # and one more each day
const GROUP_MOST := 24
const GROUP_FROM := 85.0 # meters away: over half a minute to prepare
const GROUP_NEAR := 11.0 # they pass you at this distance
const GROUP_PASSES := 20.0 # up to this one
const ZOMBIE_MARCH := 0.62 # share of the hunting speed for groups, and along footprints

# Big events
const HORDE_EVERY := 7 # days: on the evening of day 7, 14 and so on
const HORDE_HOUR := 19.0
const HORDE_WARNS := 1.5 # days before: on the morning of the day before
const HORDE_NEAR := 2.0 # hours before
const HORDE_SIZE := 15 # in the first one
const HORDE_MORE := 3 # each week
const HORDE_MOST := 50
const HORDE_WAVES := 5
const HORDE_PAUSE := 60.0 # seconds between two waves
const HORDE_CALLS := 15.0 # seconds after which they know again where you are
const DROP_FIRST := 2.3 # days until the first plane
const DROP_PAUSE := 2.0 # days from one drop to the next, up to 1.7 times that
const DROP_PLANNED := 0.5 # days ahead that the radio knows of it
const DROP_HOURS := Vector2(8.0, 14.0) # by daylight
const DROP_FAR := 3 # areas away, at least two
const DROP_CLOSE := 0.35 # how many come down in sight instead
const DROP_NEAR := Vector2(70.0, 120.0) # meters away, then
const DROP_LASTS := 1.0 # days
const DROP_GUARDS := 3 # zombies that are there at once
const DROP_GUARDS_HOUR := 1.2 # and more for each hour
const DROP_GUARDS_MOST := 16
const DROP_GUARDS_WALK := 200.0 # whoever is closer sees them walk in
const PLANE_SPEED := 48.0

# The radio
const RADIO_MORNING := 8.0 # hours at which it speaks by itself
const RADIO_EVENING := 16.0
const RADIO_KNOWS := 1.0 # days ahead that it knows the weather
const RADIO_HORDE := 3 # and of a horde
const RADIO_NOISE := 8.0
const RADIO_SHOWN := 16.0 # seconds its words stay on the screen

# The car
const CAR_SPEED := 15.0 # meters per second on a road
const CAR_SPEED_SNOW := 9.0
const CAR_BACK := 4.5
const CAR_GAINS := 5.0 # speed won each second
const CAR_BRAKES := 14.0
const CAR_ROLLS := 3.0 # and lost without gas
const CAR_GRIP := 9.0 # how quickly it goes where it points
const CAR_GRIP_SNOW := 3.2
const CAR_NOISE := 42.0 # meters, at full speed
const CAR_NOISE_IDLE := 16.0
const CAR_KILLS := 5.0 # speed from which it runs someone over
const CAR_BLOWS := 0.65 # for each meter per second
const CAR_BUMP := 4.0 # what a zombie of the usual size costs it, of 100
const CAR_CRASH := 4.0 # speed lost at once without harm
const CAR_CRASH_COSTS := 2.2 # for each meter per second more
const CAR_STRUCK := 0.35 # share of a zombie's strike that the car takes
const CAR_FOUND := 55.0 # condition of a car nobody has mended
const CAR_NAILS := 4
const CAR_MENDS := 25.0
const CAR_WORK := 3.0 # seconds
const CAR_SEEN := 22.0 # meters
const CAN_LASTS := 900.0 # meters: three areas
const TANK := 4.0 # cans
const TRUNK_SIZE := 24
# What one can fit to it
const BIG_TANK := 8.0 # cans
const CHAINS_SPEED := 13.0 # in snow
const CHAINS_GRIP := 7.0
const RAM_BUMP := 0.25 # share of the damage from running someone over
const RAM_SLOWS := 0.35 # share of the speed this costs
const RAM_CRASH := 0.6 # share of the damage from a crash
const RAM_BLOWS := 1.6 # times harder
const MUFFLER := 0.6 # share of the noise
const WRECK_WHEEL := 0.5 # chance that a stripped car gives one
const WRECK_BATTERY := 0.35

# Hunting and fishing. Food that comes back, but costs time and warmth
const ANIMALS := {
	"deer": {"lives": 2, "speed": 8.5, "meat": 2},
	"hare": {"lives": 1, "speed": 7.5, "meat": 1},
	"wolf": {"lives": 2, "speed": 8.0, "meat": 1},
}
const GAME := { # how many live in an area
	"forest": {"deer": 2, "hare": 3}, "farm": {"deer": 1, "hare": 2}, "lake": {"deer": 1, "hare": 2},
}
const GAME_BACK := 5.0 # days without hunting until all are back
const ANIMAL_EARS := 1.6 # they hear you from so much further than zombies
const ANIMAL_FLEES := 5.0 # seconds
const MEAT_TIME := 1.6
const FISH_TIME := 14.0
const FISH_CHANCE := 0.5
const FISH_A_DAY := 1 # in one hole
const SNARE_SHORT := 0.8 # days until something is caught
const SNARE_LONG := 2.2
const SNARE_BREAKS := 0.35

# Wolves
const WOLVES_FROM := 2 # day
const WOLVES := {"forest": 0.5, "lake": 0.3, "farm": 0.15} # chance that a pack lives in an area
const WOLVES_PACK := 3
const WOLVES_MORE := 5 # one more after so many days
const WOLVES_MOST := 6
const WOLVES_IN_PAIRS := 4 # a pack this large sends two at a time
const WOLVES_BACK := 4.0 # days until a pack is whole again
const WOLF_SMELLS := 38.0 # meters
const WOLF_SMELLS_NIGHT := 55.0
const WOLF_CIRCLES := 15.0 # seconds from the howl to the first attack
const WOLF_AGAIN := 6.0 # and after leaving a fire
const WOLF_RING := 13.0 # meters
const WOLF_FIRE := 8.0 # as close as they come to a campfire
const WOLF_PATIENCE := 45.0 # seconds they wait beside one
const WOLF_RESTS := 80.0 # seconds until they come back
const WOLF_LOSES := 75.0 # meters
const WOLF_FEARS_NOISE := 36.0 # louder than this
const WOLF_SCARED := 14.0 # seconds
const WOLF_EVERY := 0.8 # seconds between two attacks at least
const WOLF_LEAPS_FROM := 2.3 # meters. A crowbar just reaches it
const WOLF_CROUCH := 0.55 # seconds: the warning
const WOLF_AIMS := 0.2 # seconds before the leap from which it no longer turns: step aside
const WOLF_LANDS := 0.8 # seconds it needs after a leap that missed
const WOLF_LEAP := 0.32
const WOLF_LEAP_FAR := 2.9
const WOLF_APART := 1.1 # meters it keeps from the survivor, except in a leap
const WOLF_BITES := 1.05
const WOLF_DAMAGE := 12.0
const WOLF_BACK := 2.2 # seconds
const TORCH_LASTS := 150.0 # seconds in the hand
const TORCH_STORM := 2.0 # times faster in a blizzard

# Sound
const MUSIC_KNOWS := 25.0 # meters. As far as the arcs on the screen
const MUSIC_RESTS := 150.0 # seconds of silence between two pieces, about
const TREAD_HEARD := 16.0 # meters from which one hears the feet of zombies
const HEART_BELOW := 0.35 # share of the health under which one hears it

# Farming
const PLANTS_MOST := 3 # in one bed
const PLANTS_TAKE := 3.0 # days
const PLANTS_GIVE := 3 # potatoes from each
const PLANT_TIME := 2.0

# Gathering: what blows get out of the world. tools: how much a blow with it
# counts. Whatever isn't named is no use for it.
const GATHER := {
	"tree": {"tools": {"axe": 1.0, "crowbar": 0.35, "machete": 0.4}},
	"rock": {"blows": 6, "tools": {"pick": 3.0, "sledge": 2.0, "crowbar": 1.0, "axe": 0.5}, "gives": {"stone": 2}},
	"vein": {"blows": 9, "tools": {"pick": 3.0, "sledge": 2.0, "crowbar": 1.0, "axe": 0.5}, "gives": {"iron": 3, "stone": 1}},
	"car": {"blows": 8, "tools": {"sledge": 2.0, "crowbar": 1.0, "pick": 1.0, "axe": 0.5}, "gives": {"nails": 6, "cloth": 2}},
	"table": {"blows": 4, "tools": {"sledge": 2.0, "axe": 1.0, "crowbar": 1.0, "hammer": 0.7}, "gives": {"planks": 3, "nails": 2}},
	"crate": {"blows": 2, "tools": {"sledge": 2.0, "axe": 1.0, "crowbar": 1.0, "hammer": 0.7}, "gives": {"planks": 2, "nails": 1}},
	"stall": {"blows": 5, "tools": {"sledge": 2.0, "axe": 1.0, "crowbar": 1.0, "hammer": 0.7}, "gives": {"planks": 4, "nails": 2, "cloth": 2}},
}
const GATHER_REACH := 1.6 # meters from its side
const TREE_BLOWS := 0.62 # with an axe, for each meter of its height
const TREE_WOOD := 0.37 # pieces for each meter
const TREE_WOOD_MOST := 4
const TREE_FALLS := 1.3 # seconds
const ROCKS := {"town": 12, "village": 14, "farm": 12, "lake": 18, "forest": 24}
const ROCK_IRON := 0.6 # chance that there is iron in it
const HIDES := {"deer": 1, "wolf": 1}
const NOISE_CHOP := 15.0
const NOISE_TIMBER := 35.0 # a tree that falls
const TREES_CLOSE := 85.0 # further away trees have fewer branches

# Sleeping
const SLEEP_SPEED := 40.0 # times faster than usual
const SLEEP_FROM := 18.0 # hours
const SLEEP_UNTIL := 7.0
const SLEEP_HUNGER := 0.5 # share of the usual hunger
const SLEEP_WAKES := 28.0 # meters to someone who comes for you
const SLEEP_COLD := 18.0 # the cold wakes you
const SLEEP_FOOD := 8.0

# Zombies
const ZOMBIES := 28 # on the first day
const ZOMBIES_MORE := 7 # each day after that
const ZOMBIES_MOST := 90
const ZOMBIES_SHARE := {"town": 1.0, "village": 0.4, "farm": 0.2, "lake": 0.12, "forest": 0.14}
const ZOMBIES_INSIDE := 0.25 # share that starts in a house
const ZOMBIE_CLEAR_START := 32.0 # none closer than this at the start
const ZOMBIE_LIVES := 3 # blows
## Later on, more dangerous sorts come. from: the first day. more: share that
## is added each day. most: the largest share.
const SORTS := {
	"plain": {"lives": ZOMBIE_LIVES, "speed": 1.0, "damage": 1.0, "bash": 1, "size": 1.0},
	"runner": {"lives": 2, "speed": 1.35, "damage": 1.0, "bash": 1, "down": 0.5, "size": 0.95, "from": 4, "more": 0.02, "most": 0.33},
	"climber": {"lives": 2, "speed": 1.05, "damage": 0.9, "bash": 1, "size": 1.0, "from": 5, "more": 0.012, "most": 0.15},
	"screamer": {"lives": 2, "speed": 0.9, "damage": 0.8, "bash": 1, "size": 1.0, "from": 6, "more": 0.008, "most": 0.12},
	"brute": {"lives": 6, "speed": 0.8, "damage": 1.4, "bash": 4, "size": 1.28, "from": 8, "more": 0.012, "most": 0.3},
	"lurker": {"lives": 2, "speed": 1.1, "damage": 1.2, "bash": 1, "size": 1.0}, # only where it lies
	"old": {"lives": 5, "speed": 1.08, "damage": 1.2, "bash": 2, "size": 1.0}, # one in a game
}
# Who you were in the last game
const OLD_SELF_NEAR := 50.0 # meters from the start
const OLD_SELF_FAR := 90.0
const OLD_SELF_DAY := 0.4 # blows more for each day they lasted
const OLD_SELF_MOST := 12.0
const LURK_FROM := 3 # day
const LURK_SHARE := 0.1 # of those outside on that day
const LURK_MORE := 0.01 # each day after
const LURK_MOST := 0.25
const LURK_WAKES := 2.8 # meters
const LURK_SNEAK := 1.4 # for someone who sneaks
const LURK_RISES := 0.9 # seconds until it is up: the warning
const LURK_WHEEZE := 11.0 # meters from which it is heard
const CLIMB_WALL := 2.6 # seconds a climber takes for a wall without a roof
const SCREAM_AFTER := 1.6 # seconds in which one can still stop it
const SCREAM_REACH := 45.0
const SCREAM_AGAIN := 20.0
const ZOMBIE_WANDER := 0.7
const ZOMBIE_HUNT := 3.8 # faster than walking, slower than running
const ZOMBIE_SPREAD := 0.12 # each is up to this much faster or slower
const ZOMBIE_TOUCH := 1.3 # even a calm one notices this
const ZOMBIE_REACH := 1.35 # where one that hunts begins to strike
const ZOMBIE_WINDUP := 0.55 # the warning before it strikes
const ZOMBIE_STRIKE := 1.7 # how far the strike reaches
const ZOMBIE_DAMAGE := 18.0
const ZOMBIE_REST := 0.7 # after a strike
const ZOMBIE_SEARCH := 7.0 # seconds it looks around where a sound was
const ZOMBIE_DOWN := 1.8
const ZOMBIE_STAGGER := 0.45
const ZOMBIE_SLEEP := 75.0 # calm ones further away than this stand still
const LIGHT_REACH := 12.0 # a flashlight in the face from this close
const LIGHT_TIME := 0.8
const DOOR_STRENGTH := 8 # blows
const DOOR_BASH_EVERY := 0.9
const ZOMBIE_PATIENCE := 30.0 # seconds it beats on something without a new sound
const ZOMBIE_CLIMB := 1.6 # through a broken window

# The base
const GLASS_STRENGTH := 5 # blows
const BOARD_STRENGTH := 45
const BOARDS_MOST := 3 # on one door or window
const BOARD_TIME := 1.6 # seconds
const UNBOARD_TIME := 1.2
const CLIMB_TIME := 0.9
const BUILD_TIME := {"chest": 3.0, "door": 3.0, "spikes": 2.5, "snare": 1.5, "campfire": 2.0, "wall": 2.5, "gate": 3.5, "roof": 2.5, "bed": 3.0, "planter": 3.0, "slit": 3.0, "lure": 2.0, "lamp": 2.5} # seconds, once the place is chosen
const PLACE_TIME := 0.4 # for something that is ready made
const PLACE_NEAR := 1.0 # meters from the survivor
const PLACE_FAR := 3.2
const NOISE_NAIL := 12.0
const NOISE_CRAFT := 6.0
const CHEST_SIZE := 40
const SPIKES_LAST := 5 # zombies
# How zombies choose a way in: each counts like this many steps of half a meter
const WAY_DOOR := 8.0
const WAY_WINDOW := 10.0
const WAY_BROKEN := 5.0
const WAY_BOARD := 9.0
const WAY_WALL := 27.0
const WAY_PLATE := 24.0
# What you build yourself
const WALL_STRENGTH := 120 # blows
const WALL_MENDS := 40 # for a plank and a nail
# Stronger defenses
const PLATE_STRENGTH := 120 # blows an iron plate takes, on a door, window or wall
const SLIT_WEAPONS: Array[String] = ["spear", "bow", "pistol"] # these strike through gaps
const SLIT_BLOWS := 0.55 # share of a thrust: there is no room to put weight behind it
const NOISE_LURE := 45.0
const LURE_WAITS := 8.0 # seconds to get away
const LURE_RINGS := 60.0
const LURE_STRENGTH := 250.0 # seconds that one zombie needs to break it
const LURE_TOUCH := 1.6 # meters
const LAMP_REACH := 15.0
const LAMP_LASTS := 2100.0 # seconds of light: three nights
const ROOM_MOST := 150 # cells of two by two meters that count as closed in
const TAKE_DOWN_TIME := 2.0
const TAKE_DOWN_GIVES := 0.5 # share of the materials
# By night the light of a stove draws them
const GLOW_EVERY := 40.0 # seconds
const GLOW_OPEN := 60.0 # meters, with no window boarded up
const GLOW_CAMPFIRE := 50.0 # there is no wall around it
const GLOW_HIDDEN := 8.0 # with all of them boarded up
const GLOW_MORE := 1.0 # meters further each day
const GLOW_DRAWS := 2 # zombies each time, and one more every two days


static func zombies_on(day: int) -> int:
	return mini(ZOMBIES + ZOMBIES_MORE * (day - 1), ZOMBIES_MOST)


## How many live in an area
static func zombies_in(kind: String, day: int) -> int:
	return ceili(zombies_on(day) * ZOMBIES_SHARE[kind])


static func pack_on(day: int) -> int:
	return mini(WOLVES_PACK + (day - WOLVES_FROM) / WOLVES_MORE, WOLVES_MOST) if day >= WOLVES_FROM else 0


## Whether one that stands outside lies in the snow instead
static func lurks_on(day: int, roll: float) -> bool:
	return day >= LURK_FROM and roll < minf(LURK_MOST, LURK_SHARE + (day - LURK_FROM) * LURK_MORE)


## Which sort one new zombie is, for a roll between 0 and 1
static func sort_on(day: int, roll: float) -> String:
	for sort: String in ["brute", "screamer", "climber", "runner"]:
		var what: Dictionary = SORTS[sort]
		if day >= what.from:
			roll -= minf(what.most, (day - what.from + 1) * what.more)
			if roll < 0:
				return sort
	return "plain"
