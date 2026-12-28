# Progress
Engine: Godot 4.8 stable, Forward+, Jolt Physics. Plan: GAME_PLAN.md

## Done
- **Milestones 1, 2**: movement, camera, snowy test ground, placeholder house,
  aiming, hip fire, Ember Rifle, targets, hit feedback
- **Milestone 4**: 30-minute day/night cycle, sun and moon, fog, snowfall (none
  indoors), clock on screen. T skips to evening, night or morning (testing)
- **Milestone 3**: ghoul with all seven states, villa grounds and gate, dodge (Q),
  stealth bonus. Six ghouls; three march to the house at 20:00

**Next, Milestone 5**: night attack, house health, balcony, win/lose

## Left for later milestones on purpose
- Ghoul blows push Alex and flash red, and claws hit the house, but neither has
  health yet (5). Hooks: `Player.was_hit`, `House.struck`
- Sleeping until 06:00, bigger later nights, a real front door (5). Until then
  Alex is safe inside and on the balcony
- Villa is about 100 m from the house, not 300 m, until the full map (10)
- Limited crystals (7), basement (8), upgrades (9), sound and graphics settings (14)

## Where things are
- `data/config/*.tres` balance: player, ground, `time`, `sky`, `villa`
- `data/guns`, `data/monsters`, `data/targets`: one file per type
- `scripts/time/game_clock.gd` the time and its phases; `scripts/world/day_night.gd` the look
- `scripts/monsters/` Monster (mind), MonsterBody (looks), VillaMonsters (spawns, alarm)
- `NavGround` bakes walkable ground from the "navigation" group at start

## Build (Windows .exe)
1. Install Godot 4.8 and its export templates, then `godot --headless --import`
2. `mkdir -p build/windows`, then `godot --headless --export-release "Windows Desktop" build/windows/Snowbound.exe`
3. Zip the .exe (`build/` is ignored by git). Finished game: `skip_key_enabled` off in `time.tres`

## Test
`godot --headless --fixed-fps 60 --script res://tests/movement_test.gd` (also combat, day_night, monster).
A Jolt "maximum number of jobs" warning here only comes from the fast run

## Not verified
- Frame rate on a real graphics card; running the .exe on Windows
