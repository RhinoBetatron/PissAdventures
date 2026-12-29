# BudgetVampires: Content Brainstorm

The run loop now exists: room-based floors, 3 acts, bosses, shops, vaults,
events and a backpack. This document is about filling it with things to
discover. It follows on from `roguelike-coop-brainstorm.md`, most of which
is now built.

Effort tags: **[S]** an afternoon, **[M]** a few days, **[L]** a week or more.

---

## 0. Where the gaps are

What a run contains today:

| Area | Have |
|---|---|
| Enemies | Blob, Raupi, Eye Bat, Froggy, Blob Bot, plus 4 elite affixes |
| Bosses | Regional Manager, King Froggy |
| Characters | 6 (Beekeeper, Clerk, Fisher, Gardener, Hunter, Student) |
| Weapons | 6 (revolver, bee, fish, pencil, cactus, sniper) |
| Items | ~33 trinkets, 3 backpack conditions, 2 special effects |
| Rooms | combat, elite, treasure, shop, vault, exit, boss |
| Events | 5 floor events |
| Biomes | 2 tilesets (stone, wood), alternating by act; the enemy mix is the same everywhere |
| Sound | **none**: the project has no audio files |

The three biggest gaps:

1. **No sound at all.** This is the cheapest way to make the game feel finished.
2. **Every act plays the same.** The floor tiles alternate between stone and wood, but the enemy mix, hazards and feel don't change.
3. **The final boss is a repeat.** Bosses take turns by act, so floor 9 is the
   Regional Manager again. The last fight of a run should be its own thing.

---

## 1. Acts as biomes [M]

Give each act its own tileset, enemy pool, room hazard and boss. Floors already
alternate between the STONE and WOOD tilesets by act (`FloorManager.next_floor`),
so act 3 mainly needs a third tileset.

| Act | Biome | Enemy pool | Hazard | Boss |
|---|---|---|---|---|
| 1 | **The Stockroom** (stone) | Blob, Raupi, Roomba | spikes (have) | The Regional Manager |
| 2 | **The Flea Market** (wood) | Froggy, Eye Bat, Raccoon, Mannequin | rolling carts | King Froggy |
| 3 | **The Landfill** (new tileset) | Blob Bot, Pigeons, Runaway Cart, elites more often | toxic puddles | **The Final Bill** (new) |

`EnemySpawner.pick_enemy` gets an act-keyed pool instead of one list.
Endless mode cycles the three biomes with harder numbers.

---

## 2. Enemies

Each one has a single clear rule the player learns. That matters more than
stats. Several reuse the existing states (Idle, Follow, Attack) with one new behaviour.

| Enemy | Rule | Why it's fun | Effort |
|---|---|---|---|
| **Roomba** | Ignores you and hoovers up coupons and pickups lying on the floor. Drops everything when killed. | Makes you race to loot before it does. A gentle act 1 enemy. | S |
| **Raccoon** | Steals coupons when it touches you, then flees. Kill it within a few seconds and you get them back with a bonus. | Push-your-luck: chase it or keep fighting the wave? | M |
| **Mannequin** | Only moves while no player is aiming at it. | Great in co-op: one player watches it while the other shoots the rest. | M |
| **Runaway Cart** | Winds up, then charges in a straight line and bounces off walls. Stunned when it hits a wall. | Teaches the dash. Can also run over other enemies. | S |
| **Pigeon flock** | 6–8 weak fliers that scatter when one is hit, then regroup. | Rewards spread weapons (bee, fish). | M |
| **Cash Register** | Stationary turret that lobs coins in arcs. Drops a pile of coupons. | A priority target that's also a reward. | S |
| **Bubble Wrap Blob** | Pops into a ring of small slow shots when it dies. | Punishes killing it up close. | S |
| **Mimic Crate** | Looks like a treasure pickup. Bites when you get close. | Rare and memorable. Only appears in treasure and vault rooms. | M |

**New elite affixes** [S each]:
- *Vampiric*: heals by damaging you (finally, a vampire).
- *Thrifty*: flees from you; drops 3× coupons if caught.
- *Magnetic*: pulls your bullets towards it, so it shields the enemies around it.
- *Haunted*: when it dies, a ghost copy comes back for 5s.

---

## 3. Bosses

### The Final Bill (act 3, floor 9) [L]
A giant receipt that unrolls across the arena.
- **Line items:** each attack is a printed line ("BULLETS ×12", "LATE FEE", "SERVICE CHARGE") shown before it fires, so you can read what's coming.
- **The bill grows:** it gains one extra line item for every 5 minutes the run has taken, so fast runs get an easier final fight.
- **Phase 2:** "PAYMENT DUE". It offers to skip the rest of the fight for all your coupons. You can say yes.
- **Victory screen:** shows the receipt itemised with your run stats, which `VictoryScreen` already has.

### Act 1 and 2 alternatives [L each]
These could replace or rotate with the existing bosses so repeat runs differ:
- **The Landlord:** eviction-notice walls close in on you. Pay coupons to push them back.
- **The Garage Sale Mimic:** a junk pile that copies one weapon from your backpack each phase.
- **The Night Shift:** a security guard with a torch. It's a Power Cut fight where you only see inside its torch beam.

### Mini-bosses [M]
A named elite, such as "MANAGER ON DUTY" or "HEAD OF RETURNS", guards one room per
floor from act 2. It drops a guaranteed rare item. This uses the existing ELITE room type with a health bar.

---

## 4. Items: lean into the backpack

The backpack grid is the most distinctive system in the game. New items should
care about *where* they are, not just add numbers.

### New conditions [S each]
Added to `ItemData.Condition`:
- `FULL_ROW`: works only when its row is full.
- `EDGE`: works only along the backpack's edge.
- `PER_EMPTY_NEIGHBOR`: counts once per *empty* tile next to it, the opposite of PER_NEIGHBOR.
- `SAME_RARITY`: stronger for each neighbour of the same rarity.

### Item sets [M]
Three or more items from a set touching each other give a set bonus, shown
with a coloured outline in the grid:
- **Office supplies** (Pencil, Push Pin, Glue Stick, Calculator, + new Stapler):
  crits pin enemies in place for 0.5s.
- **Kitchen** (Hot Sauce, Espresso, Lunchbox, + new Toaster): every room cleared heals 5%.
- **Stationery cupboard** (Rubber Band, Bookend, Bouncy Ball): ricochets gain damage on each bounce.

### Items that change the grid [M]
- **Fanny Pack:** +1 backpack row. A rare and exciting find.
- **Jumper Cables** (2×1): when the weapon at one end fires, the weapon at the other end fires too, at 30% damage.
- **Piggy Bank** (2×2): gains 2 coupons each room you clear. Break it (sell it) for everything inside.
- **Moving Box:** once per floor, rotate every item in your backpack for free.

### Items with special effects [S each]
New entries in `SPECIAL_TEXT`:
- **Snow Globe:** dashing freezes nearby enemies for 0.5s.
- **Whoopee Cushion:** dashing leaves a cloud that slows enemies.
- **Fortune Cookie:** treasure rooms offer 3 items instead of 2.
- **Rubber Duck:** reveals elite rooms and vaults on the minimap (a smaller Store Map).
- **Smoke Alarm:** enemies take 50% more damage during their first second after spawning.
- **Magic 8-Ball:** a random stat bonus that rerolls each floor.

### Debt items (curses) [M]
Sold in shops "on credit": you take them for free but pay a price later.
- **Payday Loan:** +50% damage. Lose 10 coupons per room until you pay 60 at a shop.
- **Credit Card:** buy one shop item for free; the next shop costs double.
- **Store Brand:** a copy of the item next to it at half strength. It's ugly and takes up space.

---

## 5. Weapons and characters

### New junk weapons [M each]
| Weapon | How it plays |
|---|---|
| **Leaf Blower** | Short cone that does little damage but huge knockback. Pushes enemies into spikes. |
| **Stapler** | 3-shot burst. Staples pin enemies to walls they're knocked into. |
| **Umbrella** | Melee swing. Opening it blocks bullets in front of you. |
| **Frisbee** | Thrown, flies out and back, hits on both passes. |
| **Garden Hose** | A continuous beam that slows enemies. Pairs with the Gardener. |
| **Price Gun** | Tags enemies; tagged enemies drop double coupons. A support weapon for co-op. |

### New characters [S each, using the dino recolour and hat style]
| Character | Starting item | Twist |
|---|---|---|
| **Janitor** | Garden Hose | Spike traps don't hurt them |
| **Office Temp** | Stapler | Starts with a Fanny Pack (a bigger backpack) but less health |
| **Coupon Clipper** | Price Gun | Shops are 20% cheaper; 10% less damage |
| **Bin Raccoon** (unlockable) | Frisbee | Collects items twice as fast, can't use shops |

Unlocks can tie into `SaveData`, for example "beat act 2 to unlock the Janitor", giving runs a goal before the first win.

---

## 6. Rooms

New `FloorPlan.RoomType`s, each placed by `assign_types` like shops and vaults.

| Room | What happens | Effort |
|---|---|---|
| **Claw Machine** | Spend 5 coupons for a random item. Small chance it's legendary; most of the time it drops it. | S |
| **Challenge Room** | Optional. Survive 30 seconds without being hit to win a legendary. Doors stay open, so you can leave. | M |
| **Lost & Found** | Swap one backpack item for a random item one rarity higher. | S |
| **Break Room** | Pick one: heal fully, or upgrade one item's rarity. | S |
| **Returns Desk** | Sell items for half their shop price. The backpack can already sell items, but only for about a quarter. | S |
| **Scratch Card Stand** | Pay 3 coupons per card. Scratch to win coupons, a key, or a curse. | M |

### Room hazards [M each]
- **Conveyor belts** (checkout lanes): push players and enemies.
- **Wet floor signs**: slippery patches where movement carries momentum.
- **Falling shelves**: warning shadow, then a shelf falls. Crushes enemies too.
- **Sprinklers**: put out fire and slow everything.

---

## 7. Floor events

More entries in `FloorEvent.Type`:
- **Black Friday:** waves double, everything drops coupons, the shop restocks.
- **Fire Drill:** every fight room has a timer; clearing it in time gives a bonus.
- **Health Inspection:** no hearts drop this floor, but items drop rarer.
- **Grand Opening:** the first item in every shop is free.
- **Stocktake:** the backpack is locked for the floor; you can't move anything.

---

## 8. Sound: the missing piece [M]

Nothing in the game makes a sound yet. A first pass needs about 20 sounds:
- **Combat:** a shot per weapon, enemy hit, crit, enemy death, player hurt, dash.
- **Economy:** coupon pickup, ka-ching on level-up and purchases, "need more coupons" buzz.
- **Rooms:** door lock slam, room clear jingle, portal open, boss intro sting, vault unlock.
- **Music:** one loop per biome, and a boss track.

Generated chiptune sound effects (sfxr/jsfxr style) fit the pixel art and cost
nothing. A small `Sfx` autoload with `Sfx.play(&"coupon")` and pitch variation
keeps it tidy.

---

## 9. Meta and replayability

- **More Debt levels:** Debt 1–5 already exist and make enemies tougher and
  elites more common. Each level could also add a rule, such as pricier shops,
  fewer hearts, or bosses gaining a move.
- **Daily run:** floors are already seeded by `run_seed`, so a shared daily
  seed costs almost nothing. A leaderboard can come later.
- **Codex:** a menu page listing every item and enemy you've seen, filled in as
  you discover them. It gives completionists a goal.
- **Receipt screen:** the end-of-run stats as an itemised receipt with a barcode.

---

## 10. Suggested order

| Step | Contents | Why |
|---|---|---|
| 1 | Sound pass | Biggest feel gain per hour; every later playtest is better for it |
| 2 | Act biomes + Roomba, Runaway Cart, Raccoon | Makes the three acts feel different, using art and code that mostly exist |
| 3 | The Final Bill | Gives the run a proper ending |
| 4 | Backpack conditions, Fanny Pack, Jumper Cables, item sets | Deepens the system that sets the game apart |
| 5 | Claw Machine, Returns Desk, Break Room | Cheap rooms that give coupons more uses |
| 6 | New weapons and characters | Run variety |
| 7 | Debt rules, daily run, codex | Reasons to keep playing after the first win |
