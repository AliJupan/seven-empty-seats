# Seven Empty Seats: game design

Design as of 2026-12-22.

## The game in short

Eight people have eight nights to repair an old bus and escape a zombie-infested mountain town. Each night you send one of them out for a part. If they turn, you play on as their zombie, and later survivors have to face it.

- **Genre:** 3D stealth and survival seen from above, single player, playable in a browser
- **Feel:** tense as a human, chaotic as a zombie
- **Core idea:** every survivor finishes what the last one started, and your worst enemy is your previous self
- **Nightly question:** who is best for this place, and can the group manage without them tonight?

## Story and endings

The town has fallen, and eight healthy survivors are hiding in the school. The snow will soon close the only mountain pass for the winter. They have eight nights to find the parts, and two more to get the bus out. The old town bus beside the school can carry everyone, but it needs five parts.

The ending depends on who is still alive when the bus is ready:

| Result | Ending |
| --- | --- |
| All eight alive | The best ending, and very hard to reach |
| Some alive | They escape, and the bus passes the zombies of the people you lost |
| One alive | They drive out alone past seven empty seats |
| Parts not home by night 8, or bus not out by night 10 | The pass closes and the town wins |

Each ending shows who made it, who didn't, and a short line about each person's life afterwards. People whose story you uncovered sit together on the bus.

## How a night works

One person goes out each night, and sunrise is the only limit until they are bitten.

1. Choose who goes.
2. Search for a part.
3. Not bitten: get home by sunrise and rest.
4. Bitten: a 3-minute clock starts.
   - At the gate in time: hand the part over and walk away.
   - Not in time: play as the zombie, which then becomes an enemy in the town.

### As a human

- You mostly sneak, run and block doors. You can shove zombies away, but you are weak in a fight.
- Zombies hunt by sound, so running, smashing doors and shooting all draw them. A thrown bottle draws them somewhere else.
- They only notice one kind of light: your flashlight, shining in their face from close by.
- After a trip, a person rests for three nights. Almost nobody can go out more than twice, so you need at least four different people.

### After a bite

- You have three minutes before you turn. Panicking makes the clock run faster.
- If you reach the school, the part is safe but you can't come in. You pass it through the gate and walk back into the snow.
- If you are killed before the clock runs out, you turn at once and get a shorter zombie phase.

### As a zombie

- You have about two minutes of control, and other zombies ignore you.
- Use them to carry your part closer to home, or to open a path through a place no human could survive.
- Your own group shoots at you, because they don't know it's you.
- When control runs out, your zombie stays in town as a tougher enemy, holding any part you didn't deliver.

### Facing your old self

A later survivor can get the part back by fighting the zombie, stealing from it or luring it into a trap. Fighting is the riskiest.

## The eight characters

Everyone is best at one thing outside and has a job at the school. Anyone can go anywhere, but the wrong person has to do it the hard way.

| Survivor | Best outside at | Lost while they're away | As a zombie |
| --- | --- | --- | --- |
| **Boris**, butcher | Market: pushes through the horde | The gate is weaker, and zombies may break in | Hits hardest, grabs from further away |
| **Dani**, courier | Gas station: crosses open ground fast | No decoy to pull zombies off the gate | Sprints |
| **Elena**, police officer | Police station: knows the alarm code | No covering fire near home | Body armor, so bullets barely work |
| **Teo**, teenage thief | Apartments: picks locks silently | Nobody starts a night with a bottle | Makes no sound |
| **Viktor**, mechanic | Factory: switches off the machines | Fitting parts to the bus takes much longer | Breaks through barricades |
| **Mira**, nurse | Pharmacy: finds the right medicine | A bite gives two minutes, not three | Very hard to put down |
| **Mr. Petrov**, retired teacher | Church: rings the bell safely | Resting takes one night longer | Slow, but his groan calls others |
| **Ana**, radio operator | Unknown places: senses nearby zombies | No hint about where the part is | Senses you through walls |

If someone dies, their job is gone for good. Viktor's can partly be replaced: anyone can fit parts using his notes, but it takes three times as long.

### Strengths with a cost

- **Boris** is slow and can't fit through windows.
- **Dani** is loud, and heavy parts slow him down a lot.
- **Teo** is quiet but weak, so he can't push his way out of a grab.
- **Mr. Petrov** is slow, but he never panics, so his bite clock never speeds up.
- **Elena** starts with a gun and three bullets, and every shot is loud.

## Relationships and hidden objects

Five relationships change how the group works, and each has one hidden object in town that tells its story. Searching for one costs time you need for a part.

| Tie | At the start | Object and place | What it reveals | What changes |
| --- | --- | --- | --- | --- |
| **Boris and Viktor** | They don't speak, so bus repairs take longer | Envelope, Viktor's garage | Viktor was saving to repay his debt | Normal repair speed, and Boris can take over repairs |
| **Elena and Teo** | She arrested him twice and won't cover him at the gate | Teo's case file, police station | She asked the judge to let him go | She covers him from then on |
| **Mr. Petrov and Dani** | Dani is quieter only when Petrov is at the school | Undelivered parcel, gas station | Dani was returning a borrowed book with an apology | Dani stays quieter without him |
| **Ana and Elena** | Ana hides that she heard Elena's partner die | Radio tape, church tower | His last words were for Elena | Elena loses one night to grief, then rests one night less after each trip |
| **Mira and Teo** | Siblings. If one dies, the other can't go out the next night | Their mother's scarf, apartments | Mira promised to keep Teo safe | The survivor can still go out the next night |

### How the objects work

- Who finds an object matters. Teo reads his own file alone in the snow, but Elena must decide whether to show him.
- Objects can come too late. If one of the pair is dead, you get the scene but no bonus.
- A zombie hesitates for one second when it meets someone it loved. Carrying the scarf makes Mira's or Teo's zombie hesitate for three.

### Boris and Viktor's other ways forward

- **Peace at home:** if both stay at the school for two nights in a row, they repair the bus together and finally talk.
- **Too late for peace:** if Viktor turns, Boris can bring back the part he was carrying. Boris then takes over the repairs, slower than Viktor but faster than anyone else working from Viktor's notes.

### What Dani's noise and Elena's silence do

- **Dani:** a loud run past the market pulls four or five zombies, and a quiet one about two. The noise can also help, because he can draw a horde away on purpose.
- **Teo:** Elena's cover clears about three zombies near the gate. Without it, he has to sneak past them as sunrise gets closer.
- **Fair warning:** before you send Teo uncovered, Elena says, "He's on his own out there."

## The town and the bus parts

The setting is a small Balkan mountain town at night, in winter. Five places can hide a bus part, and each has its own danger.

| Place | Distance from school | Danger |
| --- | --- | --- |
| Gas station | Close | Open ground with nowhere to hide |
| Market square | Center | The biggest horde, on every shortcut. Five of them stand close around one crate |
| Apartment block | Middle | Dark, narrow stairs, with only a front and a back door |
| Police station | Far | Locked doors, and an alarm that wakes the area |
| Old factory | Farthest | A maze of noisy machines, and a long way back |

**The five parts:** fuel can (heavy), snow chains, bus keys, battery and engine belt.

**Other places:**

- **Pharmacy:** medicine adds 60 seconds to the bite clock, once per survivor.
- **Church:** the bell pulls every zombie in town toward it and clears other areas for a while.
- **Viktor's garage:** holds the envelope.

### Rules of the town

- Parts are shuffled each game. Ana's radio tells which part is in which place.
- Broken doors, dropped items and old zombies stay from night to night.
- The weather gets worse: blizzards become likelier every night. When there is none, you can follow footprints, including your old self's.

## The look

The town is in 3D, seen from above, and almost completely dark. Each kind of light means something.

- **Cold blue:** snow, moonlight and the few street lamps that still work, everywhere outside. Zombies don't notice street lamps
- **Warm yellow:** safety, such as the school windows, your flashlight and the bus headlights
- **Red:** appears only after a bite, creeping in from the edges of the screen
- **Zombie view:** the town turns grey and clear, living people glow, and the warm school light hurts to look at

The camera hangs above whoever you play and a little behind, like looking down into a model of the town. It always faces north, so W is always up, and it shows at least 290 pixels of the town on every side, so danger is on screen in time. 3D never hides what you would have seen from straight above:

- Houses you can enter have no roof.
- Walls and roofs between the camera and you open up.
- Someone you have a clear line to, but who stands behind a wall for the camera, shows through it faintly.
- Things you can see over, like cars and shelves, throw a shadow in the flashlight beam, but never a completely dark one.

Snow falls and fog drifts everywhere outside. Fog and flakes never hide danger, but a blizzard shortens the flashlight's reach. The living breathe out clouds in the cold, and zombies don't. Whatever stands in the flashlight beam throws a long shadow. Stains and torn clothes are never red, so that red still only means a bite.

Each character has a shape you can recognize from above. Boris is wide, Dani wears a courier bag, and Mr. Petrov has a hat and cane.

## The version as it is now

It began as a small first version with three people, three nights and two parts. It now covers the whole game except what is listed under Later.

**In this version:**

- All eight characters, with their skills outside and as zombies
- The whole town: the school, the five places with a part, the church, the pharmacy and Viktor's garage
- Eight nights to find five parts, with rest between trips
- A last night to start the bus and get out
- Sneaking, noise, shoving and carrying a part
- The bite, the three-minute clock and the zombie phase
- Simple 3D shapes, with the dark flashlight look

**Starting assumptions, to be tuned by playing:**

- Five bus parts, one in each of the five places, shuffled each game
- One part carried at a time
- All parts must be home by the end of night 8. Then the last night begins, and you win if the bus gets out with someone alive
- Five relationships, each with a hidden object that tells its story
- A night lasts four and a half minutes
- After a trip a person rests for three nights

**Rules agreed (2026-12-22):**

- **Choosing:** before you choose who goes, the game shows which part is in which place, as long as Ana is alive to hear it on the radio.
- **Caught by sunrise:** a survivor who isn't bitten but isn't home by sunrise turns, with no zombie phase. They stay in town as a zombie, holding any part they carried.
- **Bite and death:** the first grab you fail to shove off is a bite. A second failed grab kills you, and you turn at once with a shorter zombie phase.
- **Handing over at the gate:** a bitten survivor who hands over their part still turns and stays in town, but without a part.
- **Your old self:** shove it down and grab the part, which is loud and risky, sneak up behind it and steal the part, or lead it into a trap.
- **Gate guard:** an unnamed guard at the school gate shoots at your zombie when it comes close. Elena stands there while she is at the school.

**Details filled in while building, open to change:**

- **Zombie senses:** zombies hear, but barely see. Apart from sound, they only notice you when you touch, or when your flashlight shines in their face.
- **Flashlight:** F switches it off and on. A calm zombie within about five meters that faces you stirs when the beam hits it, and comes after about a second. From behind, from further away or with the light off, it notices nothing.
- **Elena:** key 3 fires her gun, three bullets a night. It puts down the first zombie in line for a minute, frees her from a grab, and makes an old self drop its part. Every shot is loud.
- **Viktor:** takes locks apart in five seconds, with less noise than smashing. He starts the engine fastest and mends the gate best.
- **Mira:** carries a bandage of her own every night, and one gives her 90 seconds instead of 45.
- **Mr. Petrov:** his bite clock never runs faster, and he has a moment longer to break free. He is the slowest and can't climb.
- **Ana:** sees zombies near her through walls, also the ones that make no sound.
- **Bottles:** everyone starts the night with one and can carry three. More lie around town, picked up by walking over them. R or a right click throws one to the cursor. It breaks loudly where it lands or at the first wall, and every zombie that hears it goes there, even one that was hunting you. Boris throws furthest, Teo throws without a sound, and only Dani can throw while running.
- **Grabs:** a zombie lunges for a moment before it grabs, and you can still get away. A lunge catches anyone who only walks away. Breaking free takes several quick shoves, fewest for Boris, more if several zombies hold you. Teo can't break free at all, so for him every grab is a bite.
- **Speed:** a hunting zombie is faster than a walk and slower than a run. Dani can't outrun every one while carrying the heavy part. Running is how you escape, but it's loud, so running everywhere should get you killed.
- **Shoving:** Boris knocks down everyone in front of him, Dani, Elena and Viktor two, and the others one. Zombies get up again.
- **Doors:** closing a door blocks zombies until they break it. Locked doors can be smashed loudly by anyone, and picked silently by Teo. Broken doors can't be closed again.
- **The apartment block's back door:** it is never locked, but it is rusty, and opening it is heard about seven meters away. The doors of the apartments are thin, so smashing one takes two blows and is quieter.
- **Searching fast:** Dani needs only 60% of the time for a crate.
- **Hints:** each is shown once, the first time it is needed. The menu can bring them back, under How to play.
- **Police station:** the only door is locked and has an alarm. It rings for 26 seconds when the door is opened, unless Elena enters the code. The wires inside can be torn out. It rings once in a game.
- **Factory:** every six seconds one of the machines bangs, and the zombies in there go to it. That keeps them moving, but it can also lead them away from you. Only Viktor can switch the machines off, and they stay off.
- **Church bell:** it brings the whole town to the church for 24 seconds, once a night. Mr. Petrov can tie the rope so that it starts 18 seconds after he has gone.
- **Pharmacy:** three doses of medicine in each game. Finding one takes nine seconds, and three for Mira. Key 4 adds 60 seconds to the bite clock, once per person.
- **Hidden objects:** each lies in a small chest that glints, always in the same spot. Opening it takes five seconds, and picking one up from the ground takes a moment. It must be brought home to count. If its finder turns, it lies on the ground where that happened, so it is never lost.
- **Boris and Viktor:** fitting a part takes 1.6 times longer while they don't speak, and 1.8 times longer if Boris has taken over from Viktor.
- **Dani's noise:** he makes a fifth less noise while Mr. Petrov is alive, or once the parcel is delivered.
- **Elena and the file:** if she finds it herself, she decides in the morning whether to show it to Teo. If she keeps it, that is final.
- **Hesitating:** once a night for each old self. Mira's and Teo's always hesitate before each other. The other pairs only do so once their story is out.
- **Ending:** each survivor gets a line about their life afterwards, and pairs whose story came out sit together on the bus.
- **Weather:** the choosing screen says what the night will be like. The first night is always light snow. After that a blizzard gets likelier every night, and a clear sky rarer.
  - **Blizzard:** noise carries 30% less far and light wakes zombies only from closer by, but you see a third less far and tracks are gone after 15 seconds. Only the church bell and the bus are as loud as ever.
  - **Clear sky:** you see further, but noise carries further, light gives you away from further off, and tracks stay for three minutes.
- **Footprints:** you leave them outdoors. A zombie that is searching for you can follow fresh ones through deep snow, slower than you sneak. On streets they are too faint to follow, and indoors there are none. A calm zombie ignores them.
- **Tracking an old self:** its dragging trail leads from the gate towards where it is, all night long, unless there is a blizzard.
- **Windows:** everyone can climb through slowly, except Boris, Mr. Petrov and zombies.
- **Parts:** the fuel can is heavy, and the other four are light. A heavy part slows Dani most and Boris least.
- **Searching:** each place has three crates, in different spots each game, and only one can hold the part. A searched crate stays open for later survivors.
- **The crate amid the horde:** one of the market's three crates stands out in the open, with five zombies close around it who return to their places. It is broken open already, so searching takes 2.5 seconds, not four. Half of the time it holds the part, and otherwise a bandage, a flare and medicine. Boris shoves everyone around him over, and they stay down just long enough. The others can send the horde away with a bottle or a flare, or leave that crate for last.
- **Finds:** most crates without a part hold something else: three bandages, three flares and three pairs of bottles in each game. Unused bandages, flares and medicine brought home, or handed through the gate, go to whoever goes out next.
- **Bandage:** key 1 adds 45 seconds to the bite clock, once per person.
- **Flare:** key 2 throws it. It burns for nine seconds, lights the area, and hisses, so every zombie that hears it goes there and stays. It burns cold white, because red is only for a bite.
- **Traps:** the school has two hunting traps, and whoever goes out takes one along, so that one is left if they turn. Holding key 5 for two and a half seconds sets one where they stand. Any zombie of the town that steps on it is held: an old self for 12 seconds, the others for 20. An old self drops its part, which falls on the survivor's side. The snap is loud. The trap must then be picked up and set again. The living never step into one, and neither does the zombie you play. A trap stays where it is from night to night, and whoever turns leaves theirs where it happened, so none is ever lost. The choosing screen says where they are.
- **A different town each game:** the army closed three streets, and there is always a way around. Two apartments with a crate are locked, and one without. One of the two market hall doors may be locked, and so may the gas station and the pharmacy. One of the police cells is locked.
- **Dropping:** a part can be put down anywhere and stays there. The choosing screen shows where every part was last seen.
- **Jobs at the school:** a job is done as long as its person is alive, also on their own trip. Only Dani's and Elena's need them at the school.
  - **Boris:** without him the gate takes 85 blows on the last night, not 115.
  - **Dani:** as a decoy he keeps every zombie 420 pixels from the gate when the night starts. Without him it is 290.
  - **Elena:** shoots up to three zombies a night that hunt a survivor near the gate. She doesn't cover Teo until he has read his file. Without her nobody covers you, but the guard still shoots at your zombie.
  - **Teo:** without him nobody starts with a bottle.
  - **Viktor:** fitting a part takes four seconds. Without him it takes three times as long, unless Boris takes over.
  - **Mira:** without her a bite gives two minutes, not three.
  - **Ana:** without her the game doesn't say where parts and old selves are.
  - **Mr. Petrov:** without him everyone rests for four nights, not three.
- **Staying in:** the group can also send nobody out, so that someone can rest.
- **Coming home:** going in through the gate ends the night, with or without a part.
- **During the day:** zombies calm down, any near the gate move away from it, and those far from their own part of town drift back there.
- **Losing early:** the game ends once there are fewer nights left than missing parts, since only one part can come home each night. It also ends when nobody is left alive, even with all parts home.
- **The last night:** it starts as soon as all parts are home. Anyone alive can do it, also without rest. In the school yard they fit the parts, then start the engine. Its noise brings most of the town to the gate, the only way in.
- **Warming up:** the bus can leave after 75 seconds of running. The engine dies three times on the way, and stays cold until someone starts it again. All work happens at the front of the bus.
- **Holding the gate:** zombies break the gate like a door, and until it breaks nothing gets through it. With Boris or Viktor leaning on it, it stays strong. With Teo, Mira, Mr. Petrov or Ana it nearly breaks. Leaning on it takes most of the force out of their blows and mends it slowly. Bottles and flares lead them away for a few seconds. After a failed try the horde drifts back into town, so the next try isn't harder.
- **Who is best at it:** Boris holds the gate best but works slowly on the engine. Dani gets from the gate to the bus fastest. Teo starts the engine twice as fast, but is weak at the gate.
- **The pass:** snow closes it after night 10. Until then the last night can be tried again, once each night.
- **Failing the last night:** there is no sunrise limit. Someone who turns is lost, and someone else tries again the next night with the parts still fitted and the gate mended. A bitten driver can still send the bus off, but stays behind. The guard doesn't shoot this night, and there is no zombie phase.
- **Ending screen:** it shows who got out and who is an empty seat.
- **Panic:** the bite clock runs 1.5 times as fast while you run, and twice as fast while something holds you.
- **After a bite:** sunrise no longer matters, only your own clock. Without a part, a bitten survivor isn't let in.
- **Playing as the zombie:** two minutes of control, or one if you were killed. You are slow, can't search, open doors or climb, but you can strike doors down. The noise draws other zombies, so you can lead them somewhere.
- **Zombie traits while you play:** Boris breaks a door in one blow. Dani can sprint, which uses up control twice as fast. Teo strikes without a sound.
- **The others as zombies:** Elena's armor makes the guard's shots cost a quarter. Viktor breaks doors in two blows, and can break a hole in a roadblock that stays open. Mira has 40 seconds more control. Mr. Petrov is slower, but his blows are heard twice as far. Ana's zombie has no advantage while you play it.
- **Delivering as a zombie:** you can push the part through the gate, but it takes a while in front of the guard. A line shows where the guard aims, and it stops following you just before the shot. A hit costs 40 seconds of control.
- **Old selves are tougher:** the first shove only makes them stagger, and a second within four seconds knocks them over and frees the part. Shoving them is loud. They hold on tighter and get up sooner.
- **Old selves keep a trait:** Boris reaches further and holds on hardest. Dani outruns a walk, but not a run. Teo makes no sound, so he gives no ripples or groans. Elena gets up quickly. Viktor breaks doors in a few blows. Mira needs three shoves in a row. Mr. Petrov is slow, but his groan calls the others while he hunts. Ana feels anyone who moves near her, also through walls, so stand still.
- **Old selves guard:** an old self with empty hands starts each night near a part that is still out there, and keeps coming back to it. The choosing screen says where each one was last seen.
- **Stealing:** stand still behind an old self that hasn't noticed you and hold E for a moment. It makes no noise.
- **Choosing screen:** it fits on a laptop without scrolling. Everyone has one line, and pointing at someone tells the rest: their weak side, what is lost with them, and how they get along with the others. For someone who turned, it tells what they can still do.
- **Morning map:** the report shows the way someone went, where they found a part, and where they were bitten and turned. The line is warm yellow for the living, red after a bite and pale after turning. Whoever reaches the gate can tell the others, but where the lost went only Ana hears on the radio. Without her there is no map of them.
- **Menu:** the page opens with it, and it can also be reached from the pause and the choosing screen. It offers to go on, start over or read how to play. Behind it the bus waits in the school yard under the mountains, with everyone who is still alive around it, so the yard empties as the group does.
- **Slow computers:** when pictures take too long, the game draws them with fewer dots, and never leaves anything out. It needs WebGL 2, which every current browser has, and says so if it is missing.
- **Saving:** the game saves itself in the browser, also during a night. There is one save.
- **Sound:** every sound is made in code, with no sound files. You hear which side danger comes from, how far away it is, and whether a wall is between you. Teo's old self makes no sound until it lunges. M switches between everything, no music, and no sound.
- **Music:** also made in code. One theme in an uneven 7/8 beat runs through the game. The menu plays all of it, and the school half of it. Outside there is almost nothing, and drums come in as zombies hunt closer. A bite makes it a lament that hurries as time runs out, and after turning it plays backwards and muffled. The last night has everything at once, and those who get out hear it in a major key. It stays quieter than the zombies, and it never gives away someone who makes no sound.
- **Hearing danger:** zombies you can't see also show up as small ripples, and a groan as arcs. They stay now that there is sound, so the game is fair with the sound off.

**Later:**

- Final art

### Multiplayer, after single player works

Friends share one town and take turns, each playing a different night. The zombie you meet may be the survivor your friend lost.

- Players don't need to be online at the same time.
- The first version is single player, but it saves the whole town in a form that can be shared later.
- The shared town needs an online server, which may have a small monthly cost.
- **Players:** 2 to 4. Two friends play four nights each, and four friends play two each.
- **Choosing:** whoever plays that night picks the survivor, and the others live with the choice.
- **Notes:** you don't see your friend's night. They can leave a short note at the school, and you discover the rest in the town. A note can lie or leave things out.
- **Skipping:** if someone doesn't play for a day or two, the group can skip their turn.

## Selling on Steam (undecided)

This will be decided after playing the first version. No money is spent before then. If it happens, the browser game is packaged as a desktop app, for example with Electron. AI-made art, sound and writing that players see or hear must be declared. Any outside assets must be CC0 or properly licensed, with a list of where each one came from.

## Still open

- [ ] **Name:** is *Seven Empty Seats* final? Steam, itch.io, trademarks and web domains still need a direct check.
- [ ] **Length of a night:** is four and a half minutes right? The factory takes about three.
- [ ] **Balance:** all times, zombie counts and rest nights are still to be tuned by playing. A careful bot wins about 65% when it sends the best person to each place, and 48% when it sends the worst (40 games each, so give or take 8). It never lost once all five parts were home, so the last night still has to be judged by people. Traps don't change how often it wins, because it rarely has to go after an old self. But when a trap caught one, the part always came home, and 80% were unhurt instead of 28% (21 hunts).
