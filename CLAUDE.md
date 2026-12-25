# Seven Empty Seats: Open World

A 3D open-world survival game in Godot 4.8. `DESIGN.md` is the design. Read it before planning any feature.

## Rules

- Build the steps in `DESIGN.md` in order, small enough that each one can be played. If the design is unclear, ask.
- When a design decision changes, update `DESIGN.md` in the same commit.
- GDScript with types. Small files by job, in `scripts/`.
- Every balance number is in `scripts/config.gd`.
- Rules that need no picture (time, stamina, the plan of the town) are plain classes without nodes, so they can be tested alone.
- What must be saved survives `JSON.stringify`. New things that can change in an area go into `to_dict` and `from_dict` of `scripts/town_builder.gd`. Raise `FORMAT` in `scripts/save_game.gd` when old saves no longer fit, such as when towns are laid out differently.
- Tests never touch the player's own save: they set `SaveGame.path` and `OldSelf.path`. They also set `Weather.calm`, so that no blizzard, group, horde or plane disturbs them, and turn `Settings.injuries` off.
- People move after the Universal Animation Library 1 and 2 by Quaternius (CC0). `tools/bake_moves.gd` turns the moves in use into `assets/moves.res`. The packs themselves lie in `packs/`, which git leaves out.
- Blows are our own moves, drawn by hand in `scripts/blows.gd`, which also says how weapons for two hands are carried. Each weapon has its `hands` in `Config.WEAPONS`. The left arm reaches for the handle in `Figure._place`; `tools/hands.gd` shows all hands up close.
- The survivor is made of pieces (`scripts/wear.gd`) from MakeHuman's community: body, hair and clothes, each a `Cloth` that knows which of its corners others hide. `tools/paint_survivor.py` paints them, `tools/bake_people.gd -- textures Own_` packs the pictures, and `tools/bake_survivor.gd` fits them to the joints our moves need. `tools/undressed.gd` shows them. The body is never shown without T-shirt, shorts and socks. Take only pieces under CC0 or CC BY, and name the makers of the latter in `build/README.txt` and `build/LICENSES.txt`. Vest and scarf are our own (`tools/bake_clothes.gd`, `tools/paint_clothes.py`).
- Nobody starts with a backpack. Tests and tools that need the room set `Rucksack.at_start`.
- Things from the backpack are modeled in code with `scripts/solids.gd`: tools and weapons in `scripts/tool_models.gd`, food, clothes and materials in `scripts/goods_models.gd`, radios and car parts in `scripts/gear_models.gd`. `tools/bake_items.gd` works them out and saves them in `assets/items`; run it after any change to these files. `tools/items.gd -- knife bread` shows them up close. Handles are about three centimeters thick, or the hands don't close around them.
- A new item needs a shape in one of those files and its name in `ItemShapes.BAKED`, a few words in `scripts/item_notes.gd` and a new `tools/bake_icons.gd`, which makes the pictures for the backpack. A new recipe needs a page in `BagScreen.KINDS`, or a place in `BuildMenu.ALL` if it is built.
- Skills grow by doing: `player.practise(skill, what)` with a number in `Config.PRACTICE`. Tests and tools that measure something set `Skills.still`.
- Furniture and goods are models too (the list is in `tools/bake_world.gd`), and `Models.furnish` places them in a room. Wardrobes, lockers, safes, stoves, rugs and curtains are drawn. What stands in many houses is worked out once, with `MeshKit.piece`, or houses take too long to build.
- Zombies, the wolf and the deer come from Microsoft Rocketbox (MIT, so its license must go with every build). `tools/paint_people.py` paints them (Python with Pillow), `tools/bake_people.gd` turns them into `assets/people`, and again with `-- textures` packs all pictures. `Body` and `Figure` move people, `Beast` moves animals. Zombie sorts must stay easy to tell apart.
- Photos of surfaces and scanned things come from Poly Haven (CC0). `tools/paint_world.py` prepares the surfaces for `assets/world` (packed by `tools/bake_people.gd -- textures`), and `Paints.photo` gives them any color. `tools/bake_world.gd` makes `assets/models`, and `Models.put` places them. Shaders lie in `shaders/`.
- Large things in the wild (`train.gd`, `station.gd`, `wreck.gd`, `camp.gd`, `mine.gd`, `radio_tower.gd`) are drawn with `Shapes` and `Hull`. List their parts in `Landmarks.parts_of`, so that each is worked out in a step of its own. The supply plane does the same with `PlaneShape.prepare`.
- All other shapes and textures are made in code. Don't add outside assets unless the user agrees.
- Most sounds are recordings from OpenGameArt (CC0; the pistol asks to name Vincent Sevedge, CC BY 3.0). They lie in `packs/sounds`, which git leaves out. `tools/unflac.py` makes FLAC files readable, and `tools/bake_sounds.gd` cuts, mixes and levels all into `assets/sounds.res`. The rest is made in `scripts/sounds.gd`. All are played with `Sounds.play_at`, which sends them through a room, a wall or the open land (`scripts/mixer.gd`). Zombies must stay clearly louder than music and wind: after a change run `res://tools/listen.gd` (each sound) and `res://tools/levels.gd` (all together).
- The game pauses when its window loses focus.
- Raise `config/version` in `project.godot` with every update, and tag the commit `v<version>`.

- The world loads while you walk. Anything built in an area is a small step in `scripts/town_builder.gd`, and must not read meshes back from the graphics card. Measure with the journey below.
- Never make a new texture for each paint: `scripts/paints.gd` shares them. A new one stops the game for a moment when it first comes into sight.

## Commands

Godot is in `../engine`.

- Play: `Play.cmd`
- Test: `godot --headless --fixed-fps 60 --path . -s res://tests/run.gd`
- Take pictures: `godot --path . -s res://tools/pictures.gd`, saved in `shots/`
- Pictures of the weather: `godot --path . -s res://tools/outdoors.gd`. Several pictures in one: `godot --headless --path . -s res://tools/join.gd -- start night`
- Pictures of shops, upper floors and the map: `godot --path . -s res://tools/places.gd`. Of fishing, hunting and snares: `res://tools/hunting.gd`. Of felling and taking things apart: `res://tools/gathering.gd`. Of a base: `res://tools/homestead.gd`. Of all zombies: `res://tools/lineup.gd`. Of the rare places: `res://tools/landmarks.gd`. Of moves: `res://tools/moves.gd -- Walk_Loop` with `--resolution 1280x420`. Of falling, work and sleep: `res://tools/actions.gd`. Of rooms: `res://tools/rooms.gd`. Of the car, with a drive to the next area: `res://tools/drive.gd`. Of wolves: `res://tools/wolves.gd`. Of the backpack: `res://tools/backpack.gd`. Of clothes: `res://tools/clothes.gd` (and with `-- more`). Of all cars from all sides: `res://tools/cars.gd`. Of how weapons are held: `res://tools/weapons.gd` with `--resolution 1600x430`. Of the bow and a silent attack: `res://tools/quiet.gd`. Of a horde, the plane and its supplies: `res://tools/events.gd`
- Build the .exe: `godot --headless --path . --export-release Windows build/SevenEmptySeats.exe`. It needs `../engine/templates/windows_release_x86_64.exe`, from Godot's export templates of the same version. When you try it, set `APPDATA` to another folder, so that it doesn't touch the player's save
- Measure the balance with a computer player: `godot --headless --fixed-fps 60 --path . -s res://tools/balance.gd -- fights brute`, or `-- wolves`, or `-- hordes`, or `-- sieges`, or `-- food`. The word `injuries` behind it turns those on. Do this before and after changing numbers
- Pictures of people, animals and things up close: `godot --path . -s res://tools/people.gd`
- Pictures of furniture up close: `godot --path . -s res://tools/homes.gd`
- Measure how long a picture takes: `godot --path . --disable-vsync --resolution 1920x1080 -s res://tools/speed.gd`. In 0.34.0 the town took 7.2 ms on an RTX 3050
- Measure stutter on a journey: `godot --path . -s res://tools/journey.gd`
