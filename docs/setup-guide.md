# Setup guide: putting the game systems into UEFN

This is the one-time setup that makes the game playable. After this, adding classes and maps is just filling in lists (see `class-guide.md` and `map-guide.md`).

Everything below is built-in UEFN devices plus three Verse files. The Verse files do the parts devices can't: the round loop, the capture rules (contested, drain, overtime), abilities with cooldowns, side swap, and the HUD.

## 1. Copy the Verse files and build

1. Copy everything in the repo's `verse/` folder into your project's Verse folder (in UEFN: **Verse > Explore Verse Files** opens it, or open the **Verse Explorer** panel).
   - `g1_config.verse` (what a class, ability and map are)
   - `g1_hud.verse` (the on-screen HUD)
   - `g1_match_manager.verse` (the game itself)
2. In UEFN click **Verse > Build Verse Code** (or the Build button in the toolbar). It should finish with no red errors.
3. In the **Content Browser**, open your project folder. You'll see a device called **g1_match_manager**. Drag ONE into the level, anywhere (under the map is fine).

## 2. Island Settings

Select **IslandSettings** in the Outliner and set:

| Setting | Value | Why |
| --- | --- | --- |
| Max Players | 10 | 5v5 |
| Teams | 2 | Attack and defense |
| Team Size | Dynamic / 5 | |
| Join in Progress | Spawn | Late joiners sit in the lobby until the next round |
| Spawn Location | Player Spawn Pads | The game controls where people go |
| Spawn Limit | Infinite | Verse handles "1 life per round". Eliminated players respawn in the lobby. |
| Respawn Time | 2 | Short, so eliminated players get to the lobby quickly |
| Allow Building | None | Tactical game |
| Eliminated Player's Items | Delete | Nobody picks up the enemy's kit |
| Keep Items When Respawning | Off | Fresh inventory every round (the loadout granter gives it back) |
| Friendly Fire | Off | |
| Total Rounds | 1 | The match manager runs its own rounds inside one Fortnite round |

If a name is a little different in your version, pick the closest one.

## 3. The lobby (also the spectator room)

Build a small sealed room away from the map. Players wait here before the match, and eliminated players wait here until the next round. They can't be hurt in here.

1. Place 4 to 10 **Player Spawn Pads** in the room. Leave them enabled. These are the ONLY pads that should be enabled at game start.
2. Optional: place a **Button** device and put it in the match manager's **StartNowButton**. Pressing it starts the match right away (great for testing alone).
3. Optional: place a **Fixed Point Camera** pointed at the capture zone and put it in **SpectatorCamera**. Eliminated players watch it while they wait.

## 4. Classes

1. Place one **Class Selector UI** device. Add your classes to its list (it uses the Class Designers). Turn OFF any "respawn on class change" style option, if it has one: the game teleports players itself.
2. Put it in the match manager's **ClassSelectorUI** slot.
3. Make your classes: see `class-guide.md`. Placeholder classes are fine.

## 5. Ability keys

Place three **Input Trigger** devices. Pick a different input for each (whatever feels right, for example the ones labeled for abilities or custom actions). Put them in **AbilityKey1**, **AbilityKey2**, **AbilityKey3**. Every class's ability slot 1 uses key 1, and so on.

## 6. Maps

See `map-guide.md`. Each map is one entry in the match manager's **Maps** list.

## 7. HUD Controller (clean up Fortnite's HUD)

Place a **HUD Controller** device and hide what a tactical shooter doesn't need: build menu, resources, and the storm/minimap info if you want. Keep health, shield, ammo and the elimination feed.

## 8. Lighting

The map's look is your call, but here's a good starting setup for a readable competitive map. Readability (seeing enemies clearly) matters more than mood.

1. **Day Sequence** device: set a fixed time of day (late morning or mid-afternoon reads best) and turn off the day/night cycle so every round looks the same.
2. **Environment Light Rig**: set the sun to a high-ish angle so shadows aren't long and dark, and raise sky light a bit so shadowed corners aren't black. Avoid fog that hides players at range.
3. **Post Process** device (one, unbound/global): mild contrast and a little saturation. Keep exposure fixed (no auto exposure) so walking from inside to outside doesn't blind anyone.
4. Inside rooms, add a few **lights** so nobody can hide in a dark corner.
5. Test: stand at each spawn and look down each lane. If a player-sized prop is hard to see at 25 tiles, brighten it up.

## 9. Test it

1. Set **MinPlayersToStart** to 1 and launch a session.
2. You spawn in the lobby. Press the Start button (or wait for the countdown).
3. You're teleported to a spawn behind a barrier and the class menu opens. Pick a class.
4. The barrier drops, you get your loadout, and the timer runs. Stand on the zone and watch CAPTURE % rise.
5. Capture, and you should see "BLUE WINS THE ROUND". Keep going to check halftime (after round 4) and match end.

With 2+ players, also test: eliminations ending a round, contested capture, overtime (be on the zone when the timer hits 0), and late join.

## Match manager settings, all in one place

| Setting | Default | What it does |
| --- | --- | --- |
| Classes | empty | Your classes (see class guide) |
| Maps | empty | Your maps (see map guide). With 2+ maps, each match uses the next one. |
| MinPlayersToStart | 2 | Players needed before the lobby countdown. 1 for solo testing. |
| LobbyCountdownSeconds | 20 | |
| RoundsToWin | 5 | |
| HalftimeAfterRound | 4 | Sides swap after this round |
| FirstClassSelectSeconds / ClassSelectSeconds | 15 / 10 | Class select time, first round / later rounds |
| RoundSeconds | 100 | |
| CaptureSeconds1/2/3 | 10 / 8 / 7 | Capture time with 1, 2, 3+ attackers on the zone |
| DrainPerSecond | 0.01 | Capture progress lost per second with no attacker on the zone |
| OvertimeGraceSeconds | 1 | Overtime ends after the zone is empty of attackers this long |
| TeamNames | BLUE, RED | Shown on the HUD |
| EndGameAfterMatch | off | Off: back to the lobby for another match. On: the End Game device ends the session. |
| RoundWinScore | empty | Optional Score Manager: gives the round winners a point on Fortnite's scoreboard |
