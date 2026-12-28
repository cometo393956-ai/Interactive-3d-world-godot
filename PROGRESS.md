# Progress
Engine: Godot 4.8 stable, Forward+, Jolt Physics. Plan: GAME_PLAN.md

## Done
- **Milestones 1 to 5**, tested on the Windows PC: movement, camera, aiming, Ember Rifle,
  targets, villa ghouls, day/night, snowfall; the house attack with health, front door,
  sleep, 7 nights (3, 5, 7, 9, 12, 15, 18 attackers), win/lose screens
- **Milestone 6**: real models and clips for Alex, the ghoul and the Ember Rifle (idle, walk,
  run, sprint, crouch, jump, aim, shoot, reload, hit, attack, death), gloved arms in first
  person, log house with furniture and fire, snowy firs, rocks, new snow. All CC0, see CREDITS.md
- Test keys: **N** starts the night attack at once, **T** skips time

**STOP**: check looks and frame rate on the PC. Then Milestone 7

## Chosen earlier, easy to change
- Alex slowly recovers 6 s after the last blow; sleep heals fully. Attackers go home at 06:00
- Every morning the door is mended and 35% of the house repaired, until Alex does it himself

## Left for later milestones on purpose
- Limited crystals, stats (7), Lucy and basement (8), 300 m to the villa (10), upgrades (9),
  Vampire Lord and portal ending (13), sound, graphics settings, saving (14)

## Where things are
- `data/config/*.tres` balance: player, `house`, `nights` (rules, N key), `villa` (attack sizes),
  `time`, `sky`. `data/guns`, `data/monsters`, `data/targets`: one file per type
- `scripts/game/night_watch.gd` win, lose, sleep; `scripts/monsters/` minds, looks, spawns
- `scripts/world/house.gd` attack spots, shelter; `front_door.gd`; `nav_ground.gd` walkable ground
- `scripts/player/alex_body.gd`, `scripts/monsters/monster_body.gd` mix the clips
- `assets/models`, `assets/textures`, `assets/shaders`, `assets/materials`: looks. New models:
  VRAM textures with mipmaps, shadow meshes off (Godot 4.8 drops faces in them)

## Build (Windows .exe)
1. Install Godot 4.8 and its export templates, then `godot --headless --import`
2. `mkdir -p build/windows`, then `godot --headless --export-release "Windows Desktop" build/windows/Snowbound.exe`
3. Zip the .exe (`build/` is ignored). Finished game: test keys off in `time.tres`, `nights.tres`

## Test: `godot --headless --fixed-fps 60 --script res://tests/models_test.gd`
Also movement, combat, day_night, monster, siege. A Jolt "maximum number of jobs" warning is harmless.
Not verified: this milestone's .exe on Windows, frame rate on a real graphics card
