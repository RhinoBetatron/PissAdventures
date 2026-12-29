# Level design and the run loop

How a run is put together: how floors are generated, what each room does,
and where the numbers live if you want to tune them.

## The loop

1. **Character select:** pick a character; they start with their weapon and
   starting items in the backpack.
2. **Each floor:** a banner names the floor, its act and its event (or the
   boss). You start in the start room.
3. **Explore:** walk into a fight room and its doors lock. Clear every wave to
   unlock them; the room drops coupons, sometimes a heart, sometimes an item.
   The minimap fills in as you go.
4. **Optional rooms:** the treasure room (pick one of two items), the shop
   (items, a heart, a key), the vault (needs a key).
5. **Exit:** clearing the exit room opens the portal to the next floor.
6. **Acts:** every third floor's exit is a boss room. The boss alternates by
   act: The Regional Manager, King Froggy, then the Manager again.
7. **Win:** beating the floor 9 boss wins the run. You can keep going in
   endless mode or go back to the menu. Dying banks part of your coupons for
   the Pawn Shop either way.

## Floor generation (`Scripts/Level/FloorPlan.gd`)

A floor is built from a seed (`RunState.get_floor_seed()`: the run seed plus
the floor number), so the same run always gets the same floors.

- **Rooms on a grid:** each room sits in a 26×26 tile cell with at least
  3 tiles of solid wall around it. Rooms grow as a random tree from the start
  room, then any two neighbouring rooms get a corridor 25% of the time, which
  makes loops.
- **Room count:** 6 on floor 1, one more per floor, up to 10.
- **Corridors:** 3 tiles wide with one bend, which always stays 2 tiles
  clear of both rooms. The only places a corridor touches a room are its
  3-tile doors, so walling up the doors fully seals a room.
- **Shapes** (combat and elite rooms): rectangle, pillars, cross, ring, cave,
  aisles. A 3-wide path from the middle to every door is always kept open.

### Room types

| Type | Where | What happens |
|---|---|---|
| Start | first room | safe |
| Combat | most rooms | locks, 2-4 waves, coupons + 30% item + 35% heart |
| Elite | from floor 2, depth 2+ | locks, 2 waves with an elite each, guaranteed item, heart and key |
| Treasure | a dead end | two items, keep one |
| Shop | from floor 2, 70% of floors, a dead end | 3 items, a heart, a key if there's a vault, and a returns desk (sell at 2x) |
| Vault | from floor 2, 50% of floors, always a dead end | sealed until you bring a key; 3 items + coupons |
| Claw Machine | from floor 2, 60% of floors get this or a Break Room | 5 goes at 4 + floor coupons; 35% win an item (8% of wins legendary) |
| Break Room | as above | pick one: full heal, or rank up your lowest trinket |
| Exit | furthest from the start | locks, 3 bigger waves, the last led by an elite; opens the portal |
| Boss | the exit on floors 3, 6, 9... | the act's boss; legendary item, key, coupons, portal |

### Hazards and events

- **Spike traps** (`SpikeField`): 40% of combat and elite rooms from floor 2
  get a pattern (stripe, corners, ring, checker), never on the safe paths.
  They only cycle while the room is locked and hurt enemies too.
- **Floor events** (`FloorEvent`): from floor 2, half of the non-boss floors
  get one of Rush Hour, Clearance Sale, Overtime, Lucky Day, Power Cut,
  Black Friday (huge waves, coupons everywhere), Health Inspection (no
  hearts, better items), Grand Opening (first shop item free) or Stocktake
  (nothing already in your backpack can move).

### Acts (`Scripts/Level/Biome.gd`)

Each act has its own floor tiles, music and enemy mix. Endless mode cycles
through them again.

| Act | Biome | Tiles | Enemies (weight) | Boss |
|---|---|---|---|---|
| 1 | The Stockroom | stone | Blob 3, Raupi 2, Roomba 2, Froggy 1, Eye Bat 1 | The Regional Manager |
| 2 | The Flea Market | wood | Froggy 3, Eye Bat 2, Raccoon 2, Blob 1, Raupi 1 | King Froggy |
| 3 | The Landfill | landfill | Blob Bot 3, Runaway Cart 2, Eye Bat 2, Froggy 1, Raccoon 1 | The Final Bill |

Shooting enemies are still left out of floor 1 (`EnemySpawner.ranged_from_floor`).

- **Roomba:** ignores you and hoovers up pickups lying on the floor; spills them when killed.
- **Raccoon:** steals coupons on touch, then flees. Kill it within 5s for double back; otherwise it escapes with them.
- **Runaway Cart:** winds up (with an aim line), charges until it hits a wall, then is stunned. Hits harder while charging.
- **The Final Bill** (floor 9): every attack is a line item shown under the
  receipt and on the boss bar before it fires: Service Charge (ring), Late Fee
  (aimed fans), Tax (a wall sweeping across the room with one gap), Paper Cuts
  (spiral) and Subtotal (a raccoon and a roomba). Every 5 minutes of run time
  adds a line item, up to 4, making each attack bigger. At half health it
  offers to end the fight for all your coupons (at least 30); after 6 seconds
  the offer goes and it gets faster.

## Tuning knobs

| What | Where |
|---|---|
| Wave sizes, waves per room, gap between waves | `RoomDirector`: `base_budget`, `budget_per_floor`, `budget_per_wave`, `wave_gap` |
| Room rewards | `RoomDirector`: `combat_item_chance`, `heart_chance` |
| Enemy health per floor | `RunState.HEALTH_PER_FLOOR` |
| Elite chance | `EnemySpawner`: `elite_base_chance`, `elite_chance_per_floor`, `elite_max_chance` |
| Room enemies' aggro range | `EnemySpawner.room_aggro_range` |
| Spawn warning time | `EnemySpawner.spawn_warning_time` |
| Enemy drops (coupons, items, keys) | `ExperienceHook`: `coupon_drop_chance`, `item_drop_chance`, `elite_key_chance` |
| Shop prices | `FloorManager` (Shop group): `shop_prices`, `shop_price_per_floor`, `heart_price`, `key_price` |
| Treasure choices | `FloorManager.treasure_choices` |
| Room counts, loop / shop / vault / side room / spike chances | constants at the top of `FloorPlan.gd` |
| Claw machine odds and price | `ClawMachine` exports |
| Floors per act, final floor | `RunState.FLOORS_PER_ACT`, `RunState.FINAL_FLOOR` |
| Bosses | exported on `boss.tscn`, `king_froggy.tscn` and `final_bill.tscn` |
| Spike timing and damage | `SpikeField` exports |
| Each act's enemy mix, tiles and music | `Biome.gd` |
| Roomba, Raccoon, Runaway Cart behaviour | exported on their scripts in `Scripts/Entities/Enemies/` |

## Playtest bot

`Tests/Sim/` has a bot that plays whole runs headless, as fast as the machine
allows, and reports how far it got, floor times, level, coupons and damage
taken by source:

```
godot --headless --fixed-fps 60 --path . res://Tests/Sim/playtest.tscn
```

Environment variables: `RUNS` (default 6), `START` (first run index, which
picks the character), `STRATEGY` (`clear` or `rush`), `MAX_FLOOR` (default 9).
Several processes with different `START` values can run side by side.

The bot is a mediocre player: decent at kiting and dodging, with no build
planning. It's good at finding soft-locks and crashes, and at showing the
shape of the difficulty curve; don't treat its numbers as how a person plays.

## Tests

`Tests/room_tests.tscn` covers the generator (property tests over 60 seeds:
everything connected, doors are the only openings, roles, spikes, vaults) and
the encounters, shop, bosses, events, vaults and end screens.
