# Map guide: building maps that work with the game systems

Build the map however you want: terrain, buildings, lanes, art. The game only needs **a few devices** placed in it, and an entry in the match manager's **Maps** list. That's it. The rest of the level is yours.

For layout ideas see section 5 of `design-v1.md` (written for attack/defend; now the zone sits in the middle and both spawns are the same distance from it). Suggestions, not requirements.

## What every map needs

| Device | How many | Notes |
| --- | --- | --- |
| **Map Indicator** | 1 | Put it at the **center of the zone**. It shows the objective marker on screen and on the minimap, and the game measures the zone from it. |
| **Player Spawn Pad** (Side A) | 5 | One per player. Set **Enabled During Phase** to **None**. They're just markers: the game teleports players onto them. |
| **Player Spawn Pad** (Side B) | 5 | Same, at the other end. |
| **Barrier** (Side A) | 1 or more | Seals the spawn during class select. Cover every way out. |
| **Barrier** (Side B) | 1 or more | Same for Side B. |
| **Basic Storm Controller** (optional) | 1 | Centered on the zone. Generate Storm On Game Start = No. Wait 20 s, then shrink slowly to about the zone size, 2 damage per tick. The game starts it each round and removes it after. |
| **Beacon** (optional) | 1 | At the zone center. A light beam so everyone can find the zone. Turned on only during rounds. |
| **VFX Creator** (optional) | any | A ring or glow around the zone. Turned on only during rounds. |

The zone is a circle around the Map Indicator. Its size is set in the map entry (**ZoneRadiusMeters**, default 10 m, about 2 tiles; **ZoneHeightMeters**, how far above/below counts). Mark it on the floor however you like (colored floor, a ring of props) so players can see the edge. Don't use a Capture Area device: the game doesn't need one.

Both teams race for the same zone, so put it in the **middle**, the same distance from both spawns. Teams swap sides every round; the spawns stay put.

## Hooking the map up

1. Select **g1_match_manager**. Find **Maps**, click **+**.
2. Fill in the new entry:
   - **Name**: shows nowhere important yet, but name it.
   - **ZoneMarker**: the Map Indicator. **ZoneRadiusMeters / ZoneHeightMeters**: zone size.
   - **ZoneBeacon / ZoneEffects**: optional visuals.
   - **Storm**: the Basic Storm Controller (optional).
   - **SideASpawns / SideBSpawns**: click + for each pad.
   - **SideABarriers / SideBBarriers**: the barriers.
3. Launch a session and run one round on it.

## Rules so you don't break anything

1. **Don't enable the side spawn pads.** Only the lobby pads should be enabled at game start. If a side pad is enabled, eliminated players could respawn on the map mid-round.
2. **Barriers must fully close the spawn.** If there's a gap, people can leave during class select.
3. **Leave space above each spawn pad.** Players are teleported about 1 m above the pad. A low ceiling right over a pad can make the teleport fail.
4. **Keep the map away from the lobby.** The lobby is where eliminated players wait. It should be sealed and out of sight.
5. **One zone marker per map.** Don't reuse another map's devices in a new map's entry.
6. **Rename devices in the Outliner** (e.g. `Map1_AtkSpawn_1`, `Map1_ZoneMarker`). With several maps it's the only way to tell them apart.

## More maps

Each map is just another entry in **Maps**. Build it in another part of the island with its own devices. With 2+ maps, each new match uses the next map in the list.

## Testing a new map (checklist)

- [ ] 1 player, MinPlayersToStart = 1: spawn, barriers hold, barriers drop, capture works
- [ ] Play 2 rounds and check you start on the other side in round 2
- [ ] Run each lane from both spawns to the zone with a stopwatch; both sides should be equal
- [ ] Walk the zone edge and check CAPTURING starts and stops where the floor marking is (adjust ZoneRadiusMeters)
- [ ] 2 players: elimination ends the round, contested capture pauses, overtime works
