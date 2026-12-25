# Bugs

Found by playtesting. Levels: blocker, major, minor. A fixed bug is removed once it was tested again.

## Tested on 2026-12-25: 0.44.0 (commit 9a73d2b)

All 1,008 tests pass. The bugs below were found on an unchanged copy of that commit.

### 1. Meat that doesn't fit is lost (major)

- **Steps:** have one free place, kill a deer, hold E at it.
- **Happens:** you get one piece of meat. The deer is gone, and the second piece with it. The hide is laid on the ground, and the message "The rest lies here" sounds as if nothing were lost.
- **Should:** the second piece lies on the ground, like the hide.
- **Why it matters now:** with six pockets, one free place is common. The code is older than 0.44.0.
- **Where:** `Animal.use` in `scripts/animal.gd`

### 2. A rucksack holds more than it can after a swap (minor)

- **Steps:** wear the army backpack with 24 places taken, one of them by a rucksack. Put on the rucksack.
- **Happens:** the rucksack shows 23 of 16. Only the army backpack is laid down.
- **Should:** what doesn't fit lies on the ground too, as when a backpack is taken off.
- **Where:** `Player.consume` in `scripts/player.gd`
- **State:** fixed in 0.44.1, with a test. Waits for the playtester to check it.

### 3. No message when a rucksack is picked up (minor)

- **Steps:** without a backpack, hold E at a rucksack that lies alone on the ground.
- **Happens:** it goes onto the back, but no text says so.
- **Should:** "Found: Rucksack", as when it is found in a wardrobe.
- **Where:** `Pile.use` in `scripts/pile.gd`

### 4. A new weapon is as worn as the last one (minor)

- **Steps:** use an axe until it has 2 of 90 blows left. Put it down, walk away, and find another axe.
- **Happens:** the new axe has 2 percent left. Wear belongs to the kind of weapon, not to the thing.
- **Should:** a weapon that was found is new.
- **Where:** `wear` in `scripts/player.gd`. Older than 0.44.0.

### 5. A rucksack in the pocket doesn't count (minor)

- **Steps:** take the rucksack off, keep it in a pocket, and search wardrobes.
- **Happens:** another rucksack turns up within six searches, as often as you like.
- **Should:** `DESIGN.md` says "as long as you have none". Either the pockets count too, or the text says "wear none".
- **Where:** `Rucksack.finds`, before `Player.finds_rucksack`

### 6. `tools/pictures.gd` stops halfway (minor, tool only)

- **Steps:** run `res://tools/pictures.gd`.
- **Happens:** "Nonexistent function 'finish' in base 'Nil'". The spike trap doesn't fit into the pockets, so nothing is placed. `base_outside.png` isn't made anymore, and an old one may lie in `shots/`.
- **Should:** it begins with a rucksack, like the other tools. With one it runs through.

## Unclear for a new player

- The start menu promises "Backpack +2" for the builder skill, but nobody has a backpack at the start. The places are added to the pockets as well, so "Places to carry +2" would be right.
- "A rucksack would help" doesn't say where to look. A word about wardrobes and cars would help.
- The place for the right hand is empty while the crowbar is held, although the survivor beside it shows it.
