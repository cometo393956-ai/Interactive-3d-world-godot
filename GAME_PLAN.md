# GAME PLAN: Snowbound (working title)
Godot 4 (latest stable), GDScript, single player, Windows PC.
Open-area survival shooter with magical guns. All combat is real time.

## Platform
- Keyboard and mouse. My PC has 10 GB VRAM and 36 GB RAM
- Target 60 FPS at 1080p, Godot Forward+ renderer
- Graphics settings: Low / Medium / High / Ultra
- Keep input actions separate from game logic, so an Android version can
  be added later
- Do not commit builds to git

## Opening
Main menu: Play, Story, Settings, Quit. Story text:
"Alex and Lucy, both 19, are students at a hidden school of magic. For
their final trial, their teachers send them to a lonely house in a frozen
land far from any kingdom. The portal home is locked for seven nights.
By day, Alex must search the snow, caves and swamp for food, treasure and
power. By night, creatures leave a haunted villa and march toward the
light of their house. Lucy knows the old spells. Alex has steady hands
and an enchanted rifle. Together they must eat, prepare, and hold the
balcony until dawn. Seven nights. One house. No help is coming."

Play starts in the living room. Lucy says supplies are low and asks Alex
to fetch some. She goes to the basement when he leaves. This is the tutorial.

## Time
24 game hours = 30 real minutes.
Day 06-18 (15 min), evening 18-20 (2.5 min), night 20-06 (12.5 min).
Once the night's attackers are dead, the player may sleep until 06:00.

## Daily loop
Morning: talk to Lucy, repair the house
Day: explore, hunt, raid caves, loot, shop
Evening: a mystical talking bird brings Lucy's message; go home, cook, eat
Night: Alex and Lucy defend the house from the balcony
Lose: Alex dies, Lucy dies, or the house is destroyed.
Win: beat the Vampire Lord on night 7; the school portal unlocks.
Autosave every morning and on quit.

## Map: 1000 x 1000 m, snowy hills
- Centre: two-storey house with living room, kitchen, basement, balcony
- Near the house: elf shop, and the locked school portal
- Swamp, then the violet ghost forest with crooked trees, owls and fog
- Haunted villa 300 m from the house: walls, outer gate, huge door
- Pine forest, frozen lake, animals, 6 cave entrances
- Border: thick clouds that drain health, with a warning on entry
- Caves and villa interior are separate scenes

## Camera and combat
- Third person for exploring, first person while aiming
- Hip fire: left mouse shoots without aiming and stays in third person.
  Alex turns to face the crosshair and the shot goes where it points, with
  more spread and recoil than aiming and a wider crosshair
- Holding right mouse gives the accurate first-person view
- Fast, punchy feel: recoil, hit markers, headshots, hit reactions,
  dodge, crouch, stealth bonus on unaware enemies
- Balcony at night: long-range rifle and scope, slower and tenser

## Magical guns (mana crystals are ammo, 3 upgrade levels each)
- Ember Rifle: starter, steady fire damage
- Frost Shotgun: close range, slows enemies
- Storm Repeater: rapid fire, lightning jumps between enemies
- Light Longrifle: scoped, strong against undead
- Rune Launcher: explosive, rare ammo

## Enemy behaviour
Villa monsters, DAY:
- Wander inside the villa grounds and ignore Alex
- Shooting one alerts it and any monster within 25 m; they chase him
- If Alex gets outside the villa gate they give up and walk back
- Those killed do not join that night's attack
Villa monsters, NIGHT:
- Attack Alex on sight if he is near, and the gate no longer stops them
- Some groups march to the house and attack its doors and walls
- Later nights bring more and stronger monsters
Cave monsters: always hostile, stay inside their cave.
States: wander, alert, chase, attack, return, march, dead.

## Creatures
Animals: rabbit, deer, wolf, snow bird, duck
Caves: goblin, giant snake, ice spider
Villa: ghoul, vampire, ghost, bat swarm, stone brute (big, breaks walls)
Bosses: bone dragon (cave 6), Vampire Lord (night 7)

## Caves (built from reusable pieces)
1 Goblin tunnels (easy)      2 Old stone mine (easy, many gems)
3 Snake den (medium)         4 Ice cavern (medium)
5 Spider hollow (hard)       6 Dragon-bone cave (boss)
Many treasure chests, collectables, and gems to mine from the walls.

## Villa interior
Hard enemies, best loot. One room holds the monster portal. Damaging it
by day makes that night's attack 30% smaller; it heals by the next day.

## Growth and economy
- Shards: raise Health, Stamina, Gun Power, Defence or Reload Speed
- Monster coins: spent at the shop of Elira, the elf
- Shop: guns, upgrades, ammo, potions, armour, cooked food
- Sells for coins: meat, hides, feathers, gems
- Lucy cooks raw meat at home for night buffs
- Stats: health, stamina, hunger. Simple grid inventory

## Lucy
Hides in the basement by day, eats with Alex, joins him on the balcony.
Marks targets, passes ammo, casts slowing spells. Clever, warm, teasing.

## Look and assets
- Realistic-leaning snow, warm house light, violet ghost area
- Volumetric fog, soft shadows, ambient occlusion, glow, dense snowfall
- Free assets with CC0 or clear reuse licences only
- One consistent art style; list every source in CREDITS.md
- Textures up to 2K, 4K for important objects. Use LOD
- Up to 25 active enemies

## Rules for the AI
- Build ONLY the milestone I ask for, then stop
- Use placeholder shapes until a milestone asks for models
- Small separate scenes and scripts; guns, items and enemies are data files
- All balance values in config files. Do not rewrite working files
- Run Godot headless to check for errors before finishing
- Every milestone ends with a Windows build (.exe in a zip) sent to me
  and a short test list
- Say clearly what failed or what you could not test
- Keep PROGRESS.md updated in under 40 lines, including build steps

## Milestone 6B: living forest (built in this order)
1. Richer fantasy vegetation
   - More trees and bushes in natural groups with open paths between them.
     The view from the balcony to the villa stays clear
   - Trunks and branches sway in the wind, more in heavy snow. Bushes shake
     when Alex or a monster pushes through. Snow sometimes falls from
     branches, and shooting a tree shakes snow loose
   - A few rare trees with glowing blue leaves and drifting lights at night.
     Near the villa, twisted trees that creak, move and glow faintly purple
2. Climbable trees: a few very large trees away from the house
   - "Climb" when close, "Climb down" to leave. Alex sits on a strong branch,
     looks around and snipes with less sway. That branch never moves his aim
   - Monsters gather below and hit the tree; enough hits knock him down
3. Giant flytraps, 2 to 3 m tall, mostly near the villa
   - They sit still, open as a warning when Alex comes near, and bite if he
     comes too close. They can be shot and killed
   - They also bite ghouls and animals that come too close
Performance: wind in shaders, repeated plants drawn together, simpler models
far away, 60 FPS. Monsters must never get stuck on plants.

## Milestones
1. Godot project, Windows export working, player movement, camera,
   snowy test ground, simple house, FPS counter
2. Aiming, hip fire, Ember Rifle, targets, hit feedback
3. One villa monster with all day/night behaviour, and the villa gate
4. Day/night cycle, snowfall, fog
5. Night attack, house health, balcony, win/lose
   <- STOP: first playable version, check that it is fun
6. Real models and animations for Alex, one monster and the house
6B. Living forest: richer plants, climbable trees, giant flytraps (see below)
7. Inventory, coins, shards, stats
8. Lucy: opening scene, basement, meals, balcony help; talking bird
9. Hunting and the elf shop
10. Full 1 km map with cloud border and locked portal
11. First cave with chests and mining; then the other five
12. Swamp, ghost forest, villa interior, monster portal
13. All guns, enemies, bosses and the ending
14. Remaining models, sound, menus, saving, balancing.
