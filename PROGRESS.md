# Progress
Engine: Godot 4.8 stable, Forward+, Jolt Physics. Plan: GAME_PLAN.md

## Done
- **Milestones 1 to 5**, tested on the Windows PC: movement, camera, Ember Rifle, villa ghouls,
  day/night, snowfall, house attack, front door, sleep, 7 nights (3 to 18 attackers), win/lose
- **Milestone 6**: real models and clips, log house, villa, snow steps, pumpkins, purple fog
- **Milestone 6B**: woods in groups with trails, wind, shaking bushes, falling snow, 7 blue glowing
  trees, twisted villa trees; 4 giant trees to climb and snipe from; 9 giant flytraps
- Test keys: **N** starts the night attack at once, **T** skips time

**STOP**: check looks, sound and frame rate on the PC. Then Milestone 7

## Chosen earlier, easy to change
- Alex slowly recovers 6 s after the last blow; sleep heals fully. Attackers go home at 06:00
- Every morning the door is mended and 35% of the house repaired, until Alex does it himself
- 60 blows shake Alex out of a tree; the fall costs 20 health. Dead flytraps do not grow back

## Left for later milestones on purpose
- Limited crystals, stats (7), Lucy and basement (8), 300 m to the villa (10), upgrades and animals (9),
  Vampire Lord and portal ending (13), sound, graphics settings, saving (14)

## Where things are
- `data/config/*.tres` balance: player, `forest` (trails, special trees, wind), `flytraps`, `house`, `nights`,
  `villa`, `time`, `sky`, `snow_steps`, `pumpkin`, `test_ground`. `data/plants`, `guns`, `monsters`: one file per sort
- `scripts/world/forest.gd` plants and shakes; `climb_tree.gd`, `scripts/player/climber.gd`; `flytrap.gd`: bites
  every body with `health` and `take_hit` on the player and monster layers, so new animals need only those
- `scripts/game/night_watch.gd` win, lose, sleep; `scripts/monsters/` minds, looks, spawns
- `scripts/world/house.gd` attack spots, shelter; `nav_ground.gd` walkable ground. Keep the porch free
- `assets/`: looks. New models: VRAM textures, shadow meshes off (Godot 4.8 drops faces in them)
## Build (Windows .exe)
1. Install Godot 4.8 and its export templates, then `godot --headless --import`
2. `mkdir -p build/windows`, then `godot --headless --export-release "Windows Desktop" build/windows/Snowbound.exe`
3. Zip the .exe (`build/` is ignored). Finished game: test keys off in `time.tres`, `nights.tres`
## Test: `godot --headless --fixed-fps 60 --script res://tests/forest_test.gd`
Also climb, flytrap, models, movement, combat, day_night, monster, siege, snow_villa. Not verified: this
milestone's .exe on Windows, frame rate on a real graphics card, sounds by ear
