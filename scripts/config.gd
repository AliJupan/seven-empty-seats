class_name Config
## Every balance number of the game. Meters, seconds and hours.

# Time
const DAY_MINUTES := 20.0 # real minutes for one day in the game
const START_HOUR := 8.0
const SUNRISE := 7.0
const SUNSET := 17.0
const TWILIGHT := 1.0 # hours it takes to get light or dark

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
const CAMERA_HEIGHT := 1.55
const CAMERA_ASIDE := 0.45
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
const FOREST_TREES := 1100
const YARD_TREES := 90
const WORLD_HALF := 150.0 # the edge of the walkable world
