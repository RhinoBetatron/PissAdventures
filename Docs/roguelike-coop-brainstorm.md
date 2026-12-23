# BudgetVampires: Roguelike & Co-op Brainstorm

Grounded in what the game already is: a top-down, mouse-aimed survivors-like with
junk weapons (revolver, bee gun, fish gun, pencil, cactus gun, sniper), score-budget
waves, random-walk levels, and 8 stat upgrades. Ideas are tagged by effort:
**[S]** an afternoon, **[M]** a few days, **[L]** a week or more.

---

## 1. Pick a north star

Three pitches. They're not exclusive, but pick one to decide arguments by.

**A. "Thrift Store Apocalypse"** *(recommended)*
You're broke. Every weapon is garbage you found. Lean all the way into "budget":
currency is coupons, shops are garage sales, upgrades are "duct tape," and the meta
progression is a pawn shop. This explains the weird weapon roster and gives every
system a joke to hang on.

**B. "Descend the Dungeon"**
Classic floor-by-floor roguelike: clear a floor, take the portal, go deeper. Biomes,
bosses every few floors. Straightforward, and the Portal sprite already exists.

**C. "Hold the Line"**
Pure survivors format: one arena, a timer, escalating waves, then a boss at minute
X. The least new structure; most of the work goes into builds.

The rest of this document assumes **A's flavour on top of B's structure**:
short floors linked by portals, themed around being broke.

---

## 2. Run structure

### Floors [M]
- A run = **3 acts × 3 floors + an act boss**. A floor is one walker-generated map.
- Clearing N waves (or a kill budget) opens the **Portal**. The asset exists and
  `feature/add-exit-to-level` was merged at some point, so check what remains.
- **Lingering is optional but risky.** The portal stays open while waves keep
  coming and get harder, so you can farm XP and coupons at growing risk.
  It's a natural push-your-luck lever.
- Between floors: a **choice screen** with 2–3 doors showing what comes next
  (shop, elite floor, treasure, event, rest).

### Biomes [M]
`LevelGenerator` already has a `Tileset` enum (STONE, WOOD), and there are
`world_tiles_2/3`. Per act:
1. **The Basement** (stone): blobs, raupis. Teaches the basics.
2. **The Flea Market** (wood): stalls as obstacles, eye-bats, froggies.
3. **The Landfill**: blob_bots, toxic puddles, everything bigger.

The walker can vary per biome. Corridors suit the basement (more `iterations`,
smaller `size`), open markets suit the flea market (bigger `size`). Add **post-processing
passes** (`Walker.post_process` is an empty stub right now): punch out rooms, add
pillars, scatter destructible crates.

### Floor modifiers [S each]
Rolled per floor and shown on the door:
- *Blackout*: small light radius around the player
- *Sale day*: enemies drop double coupons but have +30% HP
- *Slippery floors*: momentum-based movement
- *Rush hour*: waves spawn twice as fast, half the wait between them
- *Recall notice*: your weapon jams every 20s and you must reload by pressing a key

---

## 3. Builds: the heart of a roguelike

Right now a level-up offers flat stats and swaps your only weapon. That's the
biggest gap. Builds need **choices that change how you play**, not just numbers.

### Weapon slots instead of replacement [M]
- Carry **2 weapons** (3 with an upgrade). Hold left-click to fire the primary.
  The secondary either fires automatically or on right-click (try both).
- Weapon pickups ask "swap which?" instead of replacing silently.
- Each weapon has **levels 1–5**. Picking up a duplicate levels it up.

### Weapon fusions [M]
Two max-level weapons plus a fusion item combine into a new weapon. Original
combos for this roster:
| Combo | Result |
|---|---|
| Bee gun + Fish gun | **Beekeeper's Bait**: fish land and become hives that release bees |
| Pencil + Sniper | **Mechanical Pencil**: hitscan line that leaves a damaging ink trail |
| Cactus + Revolver | **Six-Shooter Succulent**: each shot spawns a mini cactus turret |
| Fish + Pencil | **Sushi Chef**: a short-range flurry of fish-knife slashes (uses `FishMeleeAttack.png`) |
| Bee + Cactus | **Pollinator**: bees that plant cacti where enemies die |
| Revolver + Sniper | **Penny Pincher**: ricochets home in on coupons and enemies |

### Tagged upgrades [M]
Give each `UpgradeData` **tags** (`projectile`, `area`, `crit`, `homing`,
`economy`, `defense`), and give weapons tags too. Upgrades that share a tag with
your weapons show up more often. This makes builds emerge without being a pure
gamble.

### Upgrades that change behaviour [S–M each]
Mix these in alongside the stat upgrades:
- **Duct Tape**: projectiles that hit a wall split into 2 smaller ones
- **Expired Coupon**: crits explode for 30% damage in a small area
- **Hand-Me-Down**: when you swap weapons, the old one becomes a 10s turret
- **Buy One Get One**: every 7th shot fires twice
- **Price Tag**: enemies you hit take +10% damage from all sources for 3s (good in co-op)
- **Clearance Rack**: lower max HP, but every level-up offers 4 choices
- **The cactus mechanic, generalised**: "the longer you hold fire, the faster you
  shoot" as an upgrade any weapon can get (`CactusWeapon` already has the ramp logic)

### Rarity & rerolls [S]
- Common / Rare / Legendary with border colours on the upgrade cards.
- Spend coupons to **reroll** or **banish** an option. Cheap to add,
  and players love it.

### Curses ("Debt") [M]
Optional upgrades with a strong upside and a lasting downside. "Payday Loan: +50%
damage, but you lose 1 HP per second until you kill an elite." Curses can stack.

---

## 4. Economy: coupons and garage sales [M]

- Enemies drop **coupons**. Pick them up by walking over them, with a magnet-radius stat.
  The `Upgrades` collision layer already exists and is unused, so use it for drops.
- **Garage Sale** rooms between floors: buy upgrades, heal, weapon levels, rerolls.
  Prices are hand-written price tags (a fun art task).
- **Haggling** [S]: click the shopkeeper to roll for a discount, with a chance they
  raise the price instead. Pure flavour, very on-theme.
- **Vending machine** on the floor: pay 5 coupons for a random consumable.

### Consumables (active items) [M]
One slot, bound to the `dash` key's neighbour or Q:
- *Bubble wrap*: 2s invulnerability
- *Stink bomb*: enemies flee for 3s
- *Lucky penny*: next level-up has a guaranteed legendary
- *Leaf blower*: knocks back everything in a cone

### Dash [S]
`dash` is already bound to Space in `project.godot` but nothing uses it.
Short dash with i-frames, 1.5s cooldown. Mechanically, it's the single biggest
"feels like a real roguelike" upgrade.

---

## 5. Enemies, elites, bosses

### New enemies from existing art [S–M each]
- **Froggy** (`all_froggies.aseprite`): hops in arcs and is only hittable when
  landed. Telegraphs its landing spot with a shadow.
- **Blob Bot** (`blob_bot.aseprite`): blob with armour. Front hits deal 50%, so
  you have to flank it. Great in co-op.
- **Eye-bat variants**: fires 3-shot spreads, or a slow homing orb.

### Behaviour archetypes for the state machine
The state machine is generic, so add states rather than enemy scripts:
`Charge` (wind-up then dash), `Flee` (keeps distance and shoots),
`Burrow` (vanishes, resurfaces under you), `Split` (splits on death, like blobs).

### Elites [M]
Random affixes on a normal enemy, shown with a coloured outline (you already
duplicate materials per enemy in `MakeMaterialsUnique`, ideal for a shader outline):
*Shielded*, *Fast*, *Vampiric* (heals on hit, which fits the name!), *Splitter*,
*Magnetic* (pulls your projectiles toward it).

### Act bosses [L each]
1. **The Landlord**: spawns "eviction notice" walls that close in on you.
   Pay coupons mid-fight to skip a phase.
2. **The Garage Sale Mimic**: a pile of junk that copies one of your weapons
   each phase.
3. **The Final Bill**: a giant receipt that unrolls across the arena. Bullet
   patterns are line items, with more lines the longer you took.

### Waves [S]
`EnemySpawner` uses a score budget (`wave_score += 20`), a solid base. Add:
- **Wave compositions** per biome rather than `pick_random()` from all enemies
- **Spawn telegraphs** that scale with danger (placeholders already exist)
- **Breather waves** every 4th wave (fewer, juicier enemies)

---

## 6. Meta progression: the Pawn Shop [M–L]

Between runs, spend banked coupons (keep 10% of what you earned) at the
**Pawn Shop**:
- **Unlock weapons** for the pickup pool (start with only revolver + pencil)
- **Unlock characters** (`Player_Variations.png` already has colour variants):
  - *The Couponer*: +economy, weak damage
  - *The Hoarder*: starts with 3 weapon slots, slower
  - *The Intern*: every upgrade is random, but you get 2 per level
- **Permanent tiny buffs** (+2% damage per rank). Keep these small;
  unlocks are more fun than raw power.
- **"Debt" difficulty levels** (like ascension tiers): each level adds a modifier
  (elites more common, shops pricier, boss gains a phase).

Achievements that unlock items ("kill 500 enemies with the pencil → unlock
*Eraser*") give long-term goals cheaply.

---

## 7. Game feel quick wins [S each]

These make the game *feel* expensive while being budget:
- Hit-stop (2–3 frames) on crits and kills
- Screen shake on player damage, scaled to damage
- Enemy knockback on hit (needs `velocity` impulse in `Enemy`)
- Death bursts: coupons and confetti
- The `feature/shockwave-shader` branch: use it on big cactus hits and boss slams
- XP gems flying to the player instead of XP being instant
- Sound: a cash-register "ka-ching" on level-up is non-negotiable

---

## 8. Co-op

### Design: what changes in co-op

**Shared or separate XP?**
Recommend **shared XP bar, individual upgrade picks**. Everyone levels up
together, and each player picks from their own 3 cards. It avoids "my friend stole
the gems" and keeps everyone at the same power level.

**Pausing on level-up is a problem.**
`UpgradeUI` currently pauses the whole tree. In co-op either:
- *Option 1*: brief slow-mo (time scale 0.2) while players pick, with a 10s timeout
- *Option 2*: **bank level-ups** and pick them whenever you like from a quick radial
  menu, without pausing (recommended for online)

**Downed, not dead.**
A downed player crawls slowly. A teammate standing nearby for 3s revives them. If
everyone is down, the run ends. Revives could cost coupons in higher Debt levels.

**Camera.**
- Local co-op: a shared camera that zooms out to fit everyone, plus a **tether**
  (a soft leash at max distance). The current camera is a child of the Player,
  so it has to move.
- Online: each player gets their own camera, with off-screen teammate arrows.

**Co-op synergies** (things that only exist with friends):
- **Combo damage**: an enemy hit by 2 different players within 1s takes bonus damage
- **Price Tag** debuff (above) shines when one player tags and another kills
- **Hand-off**: drop a weapon for a teammate (the weapon pickup scenes already exist)
- **Team fusions**: player A's bee gun + player B's fish gun → a temporary shared fusion
- **Role upgrades**: "Medic" (your projectiles heal allies), "Tank" (taunt)
- Enemy HP scales with player count (×1.0, ×1.7, ×2.3, ×2.8)

**Player identity.**
`Player_Colors.aseprite` / `Player_Variations.png` → each player gets a colour,
plus a coloured outline on their projectiles so you can tell whose is whose.

### Technical: what blocks co-op today

Fixing these is worth doing **before** the roguelike work. Each one gets harder
as more code builds on the single-player assumptions.

| Blocker | Where | Fix |
|---|---|---|
| One global player | `Global.player`, `Global.player_stats`, used in enemy states, `Enemy.spawn_attack` | `PlayerRegistry` autoload with `players: Array[Player]` and `get_nearest_player(pos)` |
| Enemies target "the player" | `EnemyIdle/Follow/Attack` cache `Global.player` in `@onready` | Retarget the nearest living player every N frames |
| Mouse aiming baked in | `Weapon._process` (`look_at(get_global_mouse_position())`), `Player.point_weapon`, `Weapon.spawn_attack` | An **aim provider** per player: mouse for keyboard players, right stick for gamepads. The weapon asks the player for `aim_direction` |
| Input read globally | `Player._input`, `Weapon._input` check actions directly | Per-player input with a device id, e.g. `move_left_p1`… or a `PlayerInput` node that filters `event.device` |
| Stats on a node | `PlayerStats` is a child node, found via a global | Fine per player. Just stop going through the global |
| Global pause for upgrades | `UpgradeUI.pause()` → `get_tree().paused` | See the level-up design above |
| Camera on the player | `main.tscn` → `Player/Camera2D` | Separate `CoopCamera` node |
| Death = game over | `Player.on_death` → `DeathMenu` | Downed state; game over when all players are down |
| Pickups emit to one manager | `WeaponSpawner.pick_up` → `WeaponManager` | Pickups pass *which player* collided (the hurtbox's owner) |

The hitbox overhaul (PR #30) already helps. Pickups and damage now go through
player hurtboxes, which know their owner.

### Local first, then online

1. **Couch co-op (2–4 gamepads)** [L]: no networking, and it forces every
   refactor above. Most of the design problems get solved here.
2. **Online co-op** [L+]: Godot's high-level multiplayer (`MultiplayerSpawner`,
   `MultiplayerSynchronizer`, ENet; Steam later via GodotSteam).
   - **Host-authoritative**: the host simulates enemies, spawns and damage.
     Clients send input and get positions back.
   - Clients predict their own movement and projectiles for responsiveness. The
     host confirms damage.
   - Deterministic seeds: the host sends a level seed, and everyone runs `Walker`
     locally. Swap `randi()`/`shuffle()` for a seeded `RandomNumberGenerator`
     in `Walker` and `LevelGenerator` so this works.
   - Enemy count matters: syncing 200 enemies' positions is fine at 20 Hz with
     interpolation. Projectiles should be spawned by an RPC event, not synced
     every frame.

---

## 9. Suggested roadmap

| Milestone | Contents | Why this order |
|---|---|---|
| **M1: Feel** | Dash, hit-stop, knockback, XP gems, sounds | Cheap, and improves every later playtest |
| **M2: Co-op-ready core** | PlayerRegistry, aim provider, per-player input, non-pausing level-ups | Cheaper now than after more systems depend on the globals |
| **M3: Builds** | 2 weapon slots, weapon levels, tags, 10 behaviour upgrades, rerolls | The roguelike heart |
| **M4: Run structure** | Portal, 3 floors per act, door choices, garage sale, coupons | Turns sessions into runs |
| **M5: Content** | Froggy, Blob Bot, elites, 1 boss, 2nd biome | Something to discover |
| **M6: Couch co-op** | Camera, downed/revive, scaling, player colours | The refactors from M2 pay off |
| **M7: Meta** | Pawn shop, characters, Debt levels | Retention |
| **M8: Online co-op** | Host-authoritative netcode | Biggest risk, do it last |

---

## 10. Rapid-fire wild ideas

- **Receipt screen** at the end of a run: itemised damage per weapon,
  "you saved 340 coupons," a barcode made of your build
- **Weapon durability**: junk breaks. When it does, it explodes. Upgrade: "Built
  to last"
- **Infomercial events**: a TV appears and offers a "limited time deal" upgrade
  with a hidden catch
- **Shopping cart mount**: hold to ride it with momentum, ram enemies
- **Lost & Found**: weapons you dropped in previous runs can show up again
- **Ghost of the last run**: your previous death spot has a ghost carrying your old build
- **Bargain bin floor**: everything costs 1 coupon, but enemies are elites
- **Pencil "Be-gay-do-criminizer"** gets a rainbow trail at max level (the
  comment in `PencilWeapon.gd` is basically a design spec)
- **Co-op emotes** that are also buffs: high-five for +10% speed for 3s, on a cooldown
- **Daily run** with a fixed seed and a leaderboard (the seeded RNG from M8 makes this free)
- **Taxes**: every 5 floors, a tax collector takes 20% of your coupons unless you
  beat its mini-game
- **Couch co-op "budget split"**: one shared coupon wallet, so the team has to agree what to buy

---

## 11. Things to avoid

- Don't add more flat stat upgrades. There are already 8, and they don't create builds.
- Don't build online co-op before couch co-op. Couch co-op flushes out the design problems for free.
- Don't add meta-progression power that makes early runs trivial. Unlocks > numbers.
- Don't grow the 6 near-identical `*WeaponPickup` scripts. Collapse them into one
  with an exported `weapon_type` before adding weapons.
