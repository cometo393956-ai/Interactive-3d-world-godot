# Progress
Engine: Godot 4.8 stable, Forward+, Jolt Physics. Plan: GAME_PLAN.md

## Done
- **Milestone 1**: project, Windows export, walk/sprint/jump/crouch,
  third-person camera with wall avoidance, 240 m snowy test ground,
  walk-in two-storey placeholder house with balcony, FPS counter, pause menu
- **Milestone 2**: first-person aiming, hip fire, Ember Rifle (magazine, reload, recoil,
  burn), six targets (two moving), hit markers, headshots, hit reactions

## Next
- **Milestone 3**: one villa monster with all day/night behaviour, villa gate

## Left for later milestones on purpose
- Dodge and stealth bonus (with monsters), limited crystals (7), basement (8),
  gun upgrades (9), sound and graphics settings (14)

## Where things are
- `data/config/*.tres` balance values (speeds, camera, ground shape)
- `data/guns/*.tres` one file per gun, `data/targets/*.tres` target types
- `scripts/combat/` Gun, Hit, Health, Hurtbox; monsters can reuse Health and
  Hurtbox. Shots hit layers 1 (world) and 3 (hurtbox)
- `scripts/player/player_input.gd` device-free input; each device is a subclass
- `scenes/world/house.tscn` built from Block, Wall and Stairs pieces

## Build (Windows .exe)
1. Install Godot 4.8 and its export templates (Editor > Manage Export Templates)
2. `godot --headless --import`
3. `mkdir -p build/windows`, then `godot --headless --export-release "Windows Desktop" build/windows/Snowbound.exe`
4. Zip `build/windows/Snowbound.exe`. `build/` is ignored by git

## Test
`godot --headless --fixed-fps 60 --script res://tests/movement_test.gd`
and the same with `combat_test.gd`
- A Jolt "maximum number of jobs" warning here only comes from the fast run

## Not verified
- Frame rate on a real graphics card, and running the .exe on Windows
