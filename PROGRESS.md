# Progress
Engine: Godot 4.8 stable, Forward+, Jolt Physics. Plan: GAME_PLAN.md

## Done
- **Milestone 1**: project, Windows export, walk/sprint/jump/crouch,
  third-person camera with wall avoidance, 240 m snowy test ground,
  walk-in two-storey placeholder house with balcony, FPS counter, pause menu

## Next
- **Milestone 2**: aiming (first person), Ember Rifle, targets, hit feedback

## Left for later milestones on purpose
- Dodge and stealth (combat), basement (8), graphics settings (14)

## Where things are
- `data/config/*.tres` balance values (speeds, camera, ground shape)
- `scripts/player/player_input.gd` device-free input; keyboard/mouse is a
  subclass, and touch can be another
- `scenes/world/house.tscn` built from Block, Wall and Stairs pieces

## Build (Windows .exe)
1. Install Godot 4.8 and its export templates (Editor > Manage Export Templates)
2. `godot --headless --import`
3. `mkdir -p build/windows`
4. `godot --headless --export-release "Windows Desktop" build/windows/Snowbound.exe`
5. Zip `build/windows/Snowbound.exe`. `build/` is ignored by git

## Test
`godot --headless --fixed-fps 60 --script res://tests/movement_test.gd`
- A Jolt "maximum number of jobs" warning can appear here. It comes from
  running faster than real time; it is absent without `--fixed-fps 60`

## Not verified
- Frame rate on a real graphics card
