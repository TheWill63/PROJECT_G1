# Map guide: building maps that work with the game systems

Build the map however you want: terrain, buildings, lanes, art. The game only needs **a few devices** placed in it, and an entry in the match manager's **Maps** list. That's it. The rest of the level is yours.

For layout rules of thumb (zone size, spawn distances, lanes), see section 5 of `design-v1.md`. Those are suggestions, not requirements.

## What every map needs

| Device | How many | Notes |
| --- | --- | --- |
| **Capture Area** | 1 | Put it on the zone. Its **radius and height** are the zone's size. Leave its scoring settings alone: the game turns its own scoring off and runs the capture itself. |
| **Player Spawn Pad** (attacker side) | 5 | One per player. Set them to **disabled at game start**. They're just markers: the game teleports players onto them. |
| **Player Spawn Pad** (defender side) | 5 | Same. |
| **Barrier** (attacker side) | 1 or more | Blocks the attacker spawn exit during class select. Make it cover every way out. |
| **Barrier** (defender side) | 1 or more | Same for defenders. |

"Attacker side" means where whoever is attacking that round starts. At halftime the TEAMS swap, the spawns stay put. You never need to move anything.

## Hooking the map up

1. Select **g1_match_manager**. Find **Maps**, click **+**.
2. Fill in the new entry:
   - **Name**: shows on the HUD during class select.
   - **CaptureArea**: pick the Capture Area.
   - **AttackerSpawns**: click + for each attacker pad and pick it.
   - **DefenderSpawns**: same for defender pads.
   - **AttackerBarriers** / **DefenderBarriers**: pick the barriers.
3. Launch a session and run one round on it.

## Rules so you don't break anything

1. **Don't enable the side spawn pads.** Only the lobby pads should be enabled at game start. If a side pad is enabled, eliminated players could respawn on the map mid-round.
2. **Barriers must fully close the spawn.** If there's a gap, people can leave during class select.
3. **Leave space above each spawn pad.** Players are teleported about 1 m above the pad. A low ceiling right over a pad can make the teleport fail.
4. **Keep the map away from the lobby.** The lobby is where eliminated players wait. It should be sealed and out of sight.
5. **One Capture Area per map.** Don't reuse another map's devices in a new map's entry.
6. **Rename devices in the Outliner** (e.g. `Map1_AtkSpawn_1`, `Map1_Zone`). With several maps it's the only way to tell them apart.

## More maps

Each map is just another entry in **Maps**. Build it in another part of the island with its own devices. With 2+ maps, each new match uses the next map in the list.

## Testing a new map (checklist)

- [ ] 1 player, MinPlayersToStart = 1: spawn, barriers hold, barriers drop, capture works
- [ ] Both sides: play to halftime (or temporarily set HalftimeAfterRound to 1) and check you land on the other side
- [ ] Run each lane from attacker spawn to zone with a stopwatch
- [ ] 2 players: elimination ends the round, contested capture pauses, overtime works
