# Progress
Engine: Godot 4.8 stable, Forward+, Jolt Physics. Plan: GAME_PLAN.md

## Done
- **Milestones 1 to 4**, tested on the Windows PC: movement, camera, aiming, hip fire,
  Ember Rifle, targets, villa ghouls and gate, day/night cycle, snowfall, fog
- **Milestone 5**: health for Alex, house and front door (E opens and shuts it). Ghouls
  break the door, come in and hurt Alex anywhere, also upstairs and on the balcony.
  Shots pass the balcony railing. Attack over: sleep in the bed until 06:00. Attackers per
  night: 3, 5, 7, 9, 12, 15, 18. Win on the morning after night 7. Win/lose screens, restart
- Test keys: **N** starts the night attack at once, **T** skips time

**STOP**: first playable version, check that it is fun. Then Milestone 6: real models

## Chosen for Milestone 5, easy to change
- Alex slowly recovers 6 s after the last blow, until there is food (7, 8); sleep heals fully
- Every morning the door is mended and 35% of the house repaired, until Alex does it himself
- Attackers still alive at 06:00 go home; that night counts as survived

## Left for later milestones on purpose
- Limited crystals, stats (7), Lucy and basement (8), 300 m to the villa (10), upgrades (9),
  Vampire Lord and portal ending (13), sound, graphics settings, saving (14)

## Where things are
- `data/config/*.tres` balance: player, `house`, `nights` (rules, N key), `villa` (attack sizes),
  `time`, `sky`. `data/guns`, `data/monsters`, `data/targets`: one file per type
- `scripts/game/night_watch.gd` win, lose, sleep; `scripts/monsters/` minds, looks, spawns
- `scripts/world/house.gd` attack spots, shelter; `front_door.gd`; `nav_ground.gd` walkable ground
- `scripts/game/interactable.gd` anything used with E; physics layer 5 "fence" lets shots through

## Build (Windows .exe)
1. Install Godot 4.8 and its export templates, then `godot --headless --import`
2. `mkdir -p build/windows`, then `godot --headless --export-release "Windows Desktop" build/windows/Snowbound.exe`
3. Zip the .exe (`build/` is ignored). Finished game: test keys off in `time.tres`, `nights.tres`

## Test: `godot --headless --fixed-fps 60 --script res://tests/siege_test.gd`
Also movement, combat, day_night, monster. A Jolt "maximum number of jobs" warning is harmless.
Not verified: this milestone's .exe on Windows, frame rate with 21 ghouls, how hard it feels
