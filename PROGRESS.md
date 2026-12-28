# Progress
Engine: Godot 4.8 stable, Forward+, Jolt Physics. Plan: GAME_PLAN.md

## Now: version 1.0, all five stages are done
- **Milestones 1 to 6B**: movement, camera, Ember Rifle, villa, ghouls, house, day/night, woods, climbing trees, flytraps
- **Stage 1**: main menu, opening text, autosave each morning, "Try again", Free Roam; levels, XP, coins, hunger, food,
  bag, crystals as ammo; Elira's shop, armour, potion, Frost Shotgun; bats, Giant Bat, the seven nights; Miss Lucy's
  study with the grade, and Julie's hug
- **Stage 2**: rabbits, does, stags and ravens to hunt for hide, raw meat and feathers; Bartholomew the owl with a task
  a day (100 XP, 40 coins) and a warning each evening; spike traps and frost runes, placed with **X**; dawn report
- **Stage 3**: vampires (rush, heal by their blows), ghosts (float, throw wisps), the Stone Brute (night 5) and the
  Vampire Lord (night 7), each with a glowing weak point and a health bar; fog, blizzard and blood moon on nights 2,
  4 and 6; Storm Repeater, Light Longrifle with its scope, and two upgrades for every gun in the shop
- **Stage 4**: 1 km of land with clouds at its edges that drain health, the villa 300 m away, a frozen lake, a swamp and
  the locked school portal; six caves with guards, chests and gems; the bone
  dragon and the Rune Launcher; the villa's rooms with the monster portal; five lost pages for the grade
- **Stage 5**: sounds for guns, hits, monsters, animals, places and screens; music for day, night, bosses and caves;
  bursts of light for kills and levels; 41 short hints, each shown once per story; graphics Low, Medium, High, Ultra;
  a bot that plays the seven nights, and the balance made from its runs
- Test keys, off until "Test keys" is on in the settings: **T** skips time, **N** starts the attack, **M** next night,
  **L** level, **K** 100 coins

## Choices made, easy to change
- One kind of crystal for every gun, 15 for 10 coins. The Ember Rifle uses 1 a shot, the Frost Shotgun 2
- House points are its average health at each dawn, before repairs. A death costs 10 points and stays on his record
- Leaving the game in the middle of a day carries on from that morning; the pause menu says so
- Free Roam is the same world after the exam, with endless nights: nights 4 to 7 come round again
- A boss that is not beaten leaves at dawn. Living through night 7 is a pass
- Monsters get 8% stronger blows each night, their health stays. Groups follow 16 seconds apart on night 1, 8 on night 7. The villa's guards make room for the 25-monster limit
- Every morning the door is mended and 35% of the house repaired. 60 blows shake Alex out of a tree
- Hide sells for 12, raw meat 5, a feather 6. Animals do not give XP. New ones come every morning
- At most 12 traps, within 45 m of the house. Spikes work three times, a rune twice. New traps can be picked up again
- The daily task lasts until the next dawn. The first one is always the rabbits, the others come in random order
- The Stone Brute walks to the house and only turns on Alex when he is close. Its crystals are always open to shots
- The Vampire Lord feeds every 16 seconds or after a blow that lands; then his heart glows for some seconds
- The Longrifle does 1.9 times the damage to ghouls, vampires and ghosts. One crystal is two shots of the Repeater
- Monsters see less in fog and blizzard. Ghosts and bats do not step on traps
- With no crystals at all, four grow back, one every 2 seconds, so he is never helpless
- Lucy's bun, the shop and the new parts of the guns were made for this project, on CC0 bases

- A cave is its own place far above the land, made when Alex goes in from a list of rooms and tunnels. Time goes on outside
- Cave guards are back each morning, the dragon is not. A chest opens once, gems grow back after two days
- Going into the villa is as safe as its guards let you: some follow a shot in the yard, those inside stay inside
- The monster portal stands in the villa's last room, needs 1500 damage and is whole again the next morning
- Full accuracy points need 75% hits, as planned. The good bot hits about half and gets a grade of 74 to 82
- The dragon breathes blue fire from afar and bites up close. Stone pillars stop the fire

## The bot's runs
`godot --headless --fixed-fps 60 --script res://tests/play_test.gd -- normal explorer 7 3` (skill poor, normal or good;
home or explorer; nights; seed). It aims, shops, eats, dodges and explores, and prints a line for each day and night.
- Good and normal live through all seven nights, with caves or without, and end with 30 to 90 crystals to spare
- Poor falls on night 6 or 7, by the house or by its health. It knows where monsters are, so a person may find it harder

## Where things are
- `data/dens/*.tres` one file per cave, and the villa's rooms as a map of letters; `scripts/dens/`, `scenes/dens/`
- `data/world/walkable.res` is where monsters can walk outside, worked out beforehand. After changing the land, the
  plants, the house or a place on the map run `godot --headless --script res://tools/bake_walkable.gd` (15 seconds)
- `data/config/*.tres` balance: progress, shop, exam, villa, nights, house, player, forest and more. `data/nights`: who
  attacks. `data/guns`, `items`, `monsters`, `plants`: one file per sort
- `scripts/game/game.gd` modes and save files, `world.gd` mornings, `night_watch.gd` rules, `exam.gd` points
- `scripts/sound/` and `data/config/sounds.tres` sounds and music; `data/graphics/` the four levels; `data/config/hints.tres`
- `scripts/progress/` level, hunger, bag, effects; `scripts/ui/` screens; `scripts/ending/` the study
- `scripts/world/weather.gd` the special nights (`data/config/weather.tres`)
- `scripts/wildlife/` animals and the owl, `scripts/traps/`, `scripts/game/daily_task.gd`; `data/animals`, `tasks`, `traps`
- Nodes in the group "saved" have `save_key()`, `to_save()` and `from_save()`
- `flytrap.gd` bites every body with `health` and `take_hit` on the player and monster layers
- New models: VRAM textures, shadow meshes off (Godot 4.8 drops faces in them)
## Build (Windows .exe)
1. Install Godot 4.8 and its export templates, then `godot --headless --import`
2. `mkdir -p build/windows`, then `godot --headless --export-release "Windows Desktop" build/windows/Snowbound.exe`
3. Zip the .exe (`build/` is ignored)
## Test: `godot --headless --fixed-fps 60 --script res://tests/progress_test.gd`
Also play, sound, hints, dens, world, march, bosses, wildlife, nights, siege, forest, climb, flytrap, models, movement, combat, day_night, monster, snow_villa.
Not verified: the .exe on Windows, frame rate on a real graphics card, sounds by ear
