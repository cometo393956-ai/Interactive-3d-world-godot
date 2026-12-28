# GAME PLAN: Snowbound (working title)
Godot 4 (latest stable), GDScript, single player, Windows PC.
Open-area survival shooter with magical guns. All combat is real time.

## Platform
- Keyboard and mouse. The PC has 10 GB VRAM and 36 GB RAM
- 60 FPS at 1080p, Forward+ renderer, at most 25 active enemies
- Graphics settings: Low / Medium / High / Ultra
- Input actions stay separate from game logic, for an Android version later
- Do not commit builds to git

## Story
Miss Lucy is Alex's magic school teacher. She sent him here by portal to
survive 7 nights as his final exam. Alex defends the house alone; Lucy is not
a companion and there is no basement. A proud, funny talking owl brings Miss
Lucy's messages.

## Time
24 game hours = 30 real minutes. Day 06-18 (15 min), evening 18-20 (2.5 min),
night 20-06 (12.5 min). Once the night's attackers are dead, Alex may sleep
until 06:00. Autosave every morning.

## Daily loop
Morning: dawn report, repairs. Day: hunt, explore, raid caves and the villa,
shop, do the owl's task. Evening: the owl's warning, set traps, eat.
Night: defend the house from the balcony, a tree or the snow.
Lose: Alex dies or collapses, or the house is destroyed.
Win: survive night 7 and its boss, the Vampire Lord.

## Core rules
- Levels 1 to 10 replace shards and stats. XP for each next level: 200, 325,
  450, 575, 700, 825, 950, 1075, 1200
- Health 200, +50 per level. Gun damage +5% per level
- XP: ghoul 50, bat 25, vampire 75, ghost 75, cave monsters 40, bone dragon
  300, night bosses 300 / 600 / 1200
- Coins: start 50. Ghoul 10, bat 5, vampire 20, ghost 20, cave monsters 10,
  bosses 100
- Monster health: ghoul 200, bat 100, vampire 300, ghost 250. Monster damage
  suits Alex's health
- Ember Rifle: body 50, headshot 100, 20% of headshots are critical for 200.
  With its burn a ghoul takes about 4 body shots
- Hunger: a full bar empties in 30 real minutes and flashes at 20%. At zero,
  no natural healing and 1% of health lost per second, then "You have
  collapsed". Sleeping uses only a little
- Death: "Try again" restarts from that morning with the XP, coins and items
  he had then. "Exit" goes to the menu

## Food (each fills one third of the hunger bar)
| food | coins | bonus |
|---|---|---|
| Rice | 10 | none |
| Milk | 12 | heals 25 |
| Fruit basket | 15 | heals 50 |
| Veggie soup | 18 | slow healing, 2 min |
| Honey | 18 | faster running, 2 min |
| Meat | 20 | +10% gun damage, 2 min |

## Elira the elf's shop, near the house, open by day
- Food, crystals (ammo), healing potion 25, armour 120 (20% less damage)
- Frost Shotgun 150, Storm Repeater 350, Light Longrifle 500
- Two upgrades per gun: 75, then 150
- Traps to place around the house: spike trap 20, frost rune 30
- Buys hides, raw meat, feathers and gems

## Nights, in small groups with short breaks
| night | ghouls | bats | vampires | ghosts | special |
|---|---|---|---|---|---|
| 1 | 5 | 5 | | | |
| 2 | 7 | 6 | | | from two sides, light fog |
| 3 | 7 | 6 | | | boss Giant Bat (dives at the balcony) |
| 4 | 8 | 4 | 3 (fast) | | blizzard |
| 5 | 8 | 4 | 3 | | boss Stone Brute (smashes the house) |
| 6 | 9 | 6 | 4 | 4 (ranged) | blood moon: faster monsters |
| 7 | 8 | 4 | 4 | 4 | boss Vampire Lord |

Daytime kills at the villa reduce that night's normal attackers, but by no
more than a third. Damaging the monster portal in the villa by day makes the
night 30% smaller, on top of that. The owl warns Alex the evening before.

## Camera and combat
- Third person for exploring, first person while aiming (right mouse)
- Hip fire: left mouse shoots without aiming, with more spread and recoil
- Recoil, hit markers, headshots, hit reactions, dodge, crouch, stealth bonus
- Guns: Ember Rifle (starter, fire), Frost Shotgun (close, slows), Storm
  Repeater (rapid, lightning jumps between enemies), Light Longrifle (scoped,
  strong against undead), Rune Launcher (explosive, found in the dragon cave)
- Boss weak points: Giant Bat's chest while it dives, Stone Brute's glowing
  back, Vampire Lord's heart after he feeds

## Enemy behaviour
Villa monsters, DAY: wander inside the grounds and ignore Alex. Shooting one
alerts those within 25 m; they chase him and give up outside the gate.
Villa monsters, NIGHT: attack Alex on sight; groups march to the house and
attack its doors and walls.
Cave monsters: always hostile, stay inside their cave.

## Living forest (done)
Woods in groups with trails, wind, falling snow, blue glowing trees, twisted
villa trees, 4 giant trees to climb and snipe from, giant flytraps that bite
Alex, monsters and animals. Monsters must never get stuck on plants.

# STAGES (they replace milestones 7 to 14; milestones 1 to 6B are done)

## Stage 1: complete game, simple version
- Levels, XP, coins, hunger, food, simple inventory, limited ammo, the damage
  and health numbers above
- Elira's shop with food, ammo, potion, armour and Frost Shotgun
- Bats and the Giant Bat. Nights 4 to 7 use ghouls and bats for now
- Main menu: Story Mode, Free Roam (unlocked after passing), Settings, Quit,
  in glowing blue crystal letters. Small text stays plain
- Short opening story text, and autosave every morning
- Ending: Alex appears in Miss Lucy's study, an original, elegant 1900s-style
  magic school room. She sits at her desk with a pen and grades him out of
  100: 60 for accuracy (75% hits earns all 60), 20 for house health, 20 for
  not dying. Above 90 she claps, "Excellent!"; 70 to 90, "Well done."; below
  70, "You passed, but keep practising." Alex leaves the room, his school
  friend Julie hugs him, and the game returns to the menu

## Stage 2: a reason to go out
- Rabbits, deer and birds to hunt. Flytraps can eat them too
- The owl, and Miss Lucy's optional daily task, such as "3 headshots from a
  tree" or "lure a ghoul into a flytrap". Reward 100 XP and 40 coins
- Traps. Kills by traps and flytraps count for Alex
- Dawn report: kills, accuracy, headshots, house damage, coins

## Stage 3: all monsters and guns
- Vampires, ghosts, Stone Brute, Vampire Lord, nights 4 to 7 as listed
- Boss weak points, Storm Repeater, Light Longrifle, gun upgrades
- Special nights 2, 4 and 6, with the owl's warning the evening before

## Stage 4: the full world
- 1 km map, villa 300 m from the house, cloud border that drains health with
  a warning, locked school portal, frozen lake, swamp
- 6 caves from reusable pieces, with chests and gems to mine: goblin tunnels,
  old mine, snake den, ice cavern, spider hollow, and a dragon cave where a
  bone dragon guards the Rune Launcher
- Villa interior with the monster portal
- Five lost pages: 3 in caves, 2 in the villa. They tell the story of the
  villa's owner, a student who failed this exam. Each adds 1 point to the
  grade, never above 100

## Stage 5: polish
- Clear sound and effects for every hit, kill, purchase and level-up
- A different sound for each monster. Quiet music by day, tense at night, its
  own music for bosses
- Short hints the first time something new appears
- Settings: graphics Low / Medium / High / Ultra, sound, mouse sensitivity
- Play through all 7 nights automatically to find bugs, then balance the XP,
  coins, ammo and difficulty
- Test keys off in normal play, with one setting to turn them on

## Later, do not build
At level 10, a portal to a moon world under a galaxy sky with bigger monsters.

## Look and assets
- Realistic-leaning snow, warm house light, violet ghost area
- Volumetric fog, soft shadows, ambient occlusion, glow, dense snowfall
- New models and sounds match the present style. CC0 or clear reuse licences
  only, every source listed in CREDITS.md
- Textures up to 2K, 4K for important objects. Use LOD

## Rules for the AI
- Build all stages in order without waiting for approval between them. Stop
  only if something truly blocks the work. Note choices in PROGRESS.md
- Small steps: test, commit and push each before the next. One branch, one
  pull request, not merged by the AI
- After each stage the game runs from start to finish, and a Windows build
  (.exe in a zip) is sent
- Run all existing and new tests. Never weaken a test to make it pass
- If something takes too long, make a simple good-looking version, note it and
  move on. Never leave anything half working
- Small separate scenes and scripts; guns, items and enemies are data files.
  All balance values in config files. Do not rewrite working files needlessly
- Test keys: skip time, start attack, next night, +1 level, +100 coins
- Keep PROGRESS.md short and current. Say clearly what could not be tested
