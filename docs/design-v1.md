# PROJECT G1: v1 design doc

_Draft 1, December 2026. Working title. Every number here is a starting point to change after playtests._

> **Update (Dec 12, after playtests):** Will changed the core rules. There is **no attack/defend**: both teams race to capture one zone in the **middle** of the map, an enemy in the zone pauses capture, teams **swap spawn sides every round**, matches are **best of 5** (first to 3), and a **storm** holds for 20 s and then closes in on the zone (2 damage per tick). Class kits are plain inventory items. Sections below that talk about attackers/defenders, halftime and first-to-5 are out of date; the guides (`setup-guide.md`, `class-guide.md`, `map-guide.md`) describe the current game.

## 1. The pitch

Two teams of up to 5. Each player picks a class with a fixed loadout and two abilities. One team attacks a capture zone, the other defends it. You get one life per round. First team to win 5 rounds wins the match.

It's Valorant's round structure and tension (no respawns, careful play, halftime side swap) with Overwatch's hero feel (each class plays differently and has abilities on cooldowns), and a capture zone instead of a bomb.

**No buy phase and no economy.** Your class is your loadout, every round.

## 2. What v1 includes (and what it doesn't)

**In v1:**
- 1 map (built by Will)
- 5 classes
- Full round loop: class select, pre-round barrier, attack/defend, round end, halftime swap, match end
- Basic HUD: round score, round timer, capture progress, ability cooldowns
- Works from 1v1 up to 5v5

**Not in v1 (later):**
- More maps (the original had 3) and more classes (the original had about 10)
- Ultimates, ranked or stats tracking, cosmetics, custom models or animations
- Fancy UI beyond what devices and simple Verse UI can do

Why so small: the original version had all of this and was buggy. v1 is about a round system that never breaks. Everything else stacks on top of that.

## 3. Match and round rules

| Setting | Starting value | Notes |
| --- | --- | --- |
| Team size | 1 to 5 per team | Should be playable 2v2 for testing |
| Match length | First to **5** round wins (max 9 rounds) | Valorant's 13 is too long for Fortnite sessions. Try 5, maybe 7 later. |
| Halftime | Swap attack/defend after round 4 | If 4-4, round 9 decides it |
| Class select | 15 s at match start; can change class between rounds (10 s) | |
| Pre-round | 10 s, players locked behind barriers at spawn | Time to plan |
| Round timer | 100 s | |
| Lives | 1 per round | Eliminated players spectate teammates |
| Building | Off | Keeps it tactical |
| Health / shield | 100 HP for all; shield depends on class | See classes |
| Fall damage | On | |

### How a round is won

**Attackers win if:**
- they finish capturing the zone, or
- every defender is eliminated.

**Defenders win if:**
- every attacker is eliminated, or
- the timer hits 0 and no attacker is in the zone.

### Capture rules

- Capture takes **10 s** with one attacker in the zone. More attackers speed it up a bit (2 = 8 s, 3+ = 7 s). Try it; drop this if it's confusing.
- If any defender is in the zone, capture **pauses** (contested).
- If attackers leave the zone, progress **slowly drains** (about 1% per second) instead of resetting. That way a half-finished capture still matters.
- **Overtime (the Overwatch part):** if the timer hits 0 while an attacker is in the zone, the round keeps going until the zone is empty of attackers for 1 second. This creates the best last-second moments, so it's worth doing, but it needs Verse (see section 7).

## 4. Classes

> **Update (Dec 12):** Will's class template is now **1 gun + 3 abilities**, where an ability can be anything (a second weapon, a fireball, heals...). Will designs the classes; the kits below are old placeholders. How to build a class in UEFN: `class-guide.md`.

Each class follows the same template so they're easy to compare and balance:

- **Primary weapon**
- **Secondary** (a second weapon or a utility item)
- **Ability 1** on a cooldown
- **Ability 2** on a cooldown
- **Passive** (a stat tweak, usually set in the Class Designer)

Abilities start each round **ready** and their cooldowns reset when a new round starts.

**About item names:** Fortnite renames and rotates weapons between seasons, and not every item is in Creative. Every item below needs checking in the Item Granter's item picker in UEFN. Items marked ⚠ are the ones I'm least sure are available right now. If one is missing, pick the closest thing that is there. All of these are standard Fortnite items, not licensed collab items.

### Cowboy (the duelist)

The one class from the original game, reworked. High risk, high damage, wins one-on-one fights.

| Slot | What | Notes |
| --- | --- | --- |
| Primary | **Six Shooter** ⚠ (bump to rare/blue) | The original was green. Rare gives it more punch as a main weapon. |
| Secondary | **Lever Action Rifle** ⚠ | Gives the Cowboy a ranged option. If missing, use a Hunting Rifle. |
| Ability 1 | **Dynamite**: throw a stick of dynamite (big fuse, big boom). 1 charge, **30 s** cooldown. | Original item. Good for clearing a corner or the zone. |
| Ability 2 | **Quickdraw**: eat a pepper for a **4 s** speed burst (+30% move speed). **25 s** cooldown. | Replaces the old Pepper item. Done with a speed effect, not the item, so we control it exactly. |
| Passive | **Steady Hands**: +10% movement speed | |
| Shield | 0 | Glass cannon |

### Medic (the support)

Keeps the team alive. Weak alone, strong with friends.

| Slot | What | Notes |
| --- | --- | --- |
| Primary | **Submachine Gun** (any common SMG in the picker) | Good up close, weak at range |
| Secondary | **Chug Splash** ⚠ x2 per round | Thrown heal. Does not refill mid-round. |
| Ability 1 | **Patch Up**: heal yourself and teammates within about 5 m for **40 HP** over 4 s. **35 s** cooldown. | Verse ability |
| Ability 2 | **Shield Bubble** ⚠: drop a bubble that blocks bullets. **45 s** cooldown. | Uses the Shield Bubble item if it's in Creative |
| Passive | **Field Training**: regen 2 HP/s after 5 s without taking damage | Health regen setting in the Class Designer, if it has one |
| Shield | 25 | |

### Warden (the controller)

Shapes the fight. Blocks sightlines and slows pushes. The class defenders will love.

| Slot | What | Notes |
| --- | --- | --- |
| Primary | **Assault Rifle** (rare) | All-rounder |
| Secondary | **Pistol** | Backup |
| Ability 1 | **Smoke**: throw a **Smoke Grenade** ⚠ that blocks vision for about 8 s. 2 charges, **30 s** cooldown per charge. | Two charges let you smoke two lanes |
| Ability 2 | **Barricade**: put up a wall in front of you for **10 s** (about 2 tiles wide). **40 s** cooldown. | Verse ability. Hardest one in v1; see section 7. |
| Passive | **Stonewall**: +25 shield | |
| Shield | 50 | |

### Scout (the initiator)

Finds enemies and gets the team into the zone.

| Slot | What | Notes |
| --- | --- | --- |
| Primary | **DMR** or **Burst Assault Rifle** ⚠ | Mid to long range |
| Secondary | **Pistol** | |
| Ability 1 | **Recon Pulse**: reveals enemies within about 30 m to your team for **3 s**. **40 s** cooldown. | Verse ability. If reveals are too hard for v1, swap in a Shockwave dash. |
| Ability 2 | **Shockwave Grenade** ⚠: launch yourself (or enemies). 1 charge, **25 s** cooldown. | Mobility and off-angles |
| Passive | **Light Feet**: no fall damage, +5% movement speed | |
| Shield | 25 | |

### Heavy (the tank)

Big, slow, hard to kill. Holds the zone.

| Slot | What | Notes |
| --- | --- | --- |
| Primary | **Pump Shotgun** (rare) | |
| Secondary | **Assault Rifle** (common) | So the Heavy isn't helpless at range |
| Ability 1 | **Overshield**: instantly gain **50 shield** (up to the max). **35 s** cooldown. | Verse ability |
| Ability 2 | **Shoulder Charge**: a short forward dash for **1.5 s** (+60% speed). **30 s** cooldown. | Same tech as Quickdraw |
| Passive | **Tough**: 100 max shield, -10% movement speed | |
| Shield | 100 | |

### Quick balance table

| Class | Max HP + shield | Speed | Range | Job |
| --- | --- | --- | --- | --- |
| Cowboy | 100 | +10% | close/mid | Win duels, entry |
| Medic | 125 | normal | close | Heal, sustain |
| Warden | 150 | normal | mid | Block, delay |
| Scout | 125 | +5% | mid/long | Info, mobility |
| Heavy | 200 | -10% | close | Hold the zone |

Things to watch in playtests: Heavy might be too strong in a small zone; Cowboy might feel weak if the Six Shooter is slow; Medic heals might make 2v2s drag.

### Ideas for the next classes (after v1)

Trapper (traps and tripwires), Sniper (long range, slow), Pyro (area denial), Ghost (short invisibility), Mechanic (deployable turret). That gets back to about 10 classes.

## 5. Map requirements

Will builds the map. These are the rules it should follow, not a layout. One Fortnite grid tile is 5.12 m; distances below are in tiles and in sprint time, because sprint time is easiest to test (just run it with a stopwatch).

**Overall**
- Playable area roughly **40 x 40 to 60 x 60 tiles**. Too big and 2v2s get boring; too small and 5v5s turn into chaos.
- Hard map edges (walls, cliffs, barriers) so nobody wanders off.
- One capture zone, one attacker spawn, one defender spawn.

**The capture zone**
- Circle or square about **6 tiles across** (about 30 m). Big enough for a fight inside it, small enough to contest.
- Some cover **inside** the zone (crates, low walls) so it can be held, but no spot inside it that can't be seen from anywhere.
- At least **3 entrances** to the zone.

**Spawns**
- **Defenders:** about **8 to 12 s** sprint to the zone. They need time to set up.
- **Attackers:** about **20 to 30 s** sprint to the zone.
- Neither spawn can see the zone or the other spawn. No shooting into a spawn.
- A **barrier** in front of each spawn for the pre-round (Barrier device).

**Lanes (the Valorant part)**
- **3 lanes** from the attacker side to the zone: one long-range lane, one close-quarters lane, one mixed. Each class should have a lane it likes.
- Each lane has a **choke point** (a doorway or gap) about 1 to 2 tiles wide before it reaches the zone. Smokes and barricades are built for these.
- **1 or 2 rotation paths** for defenders that connect the lanes behind the zone, so they can shift to where the attack is.
- Lanes shouldn't connect to each other too close to the attacker spawn, or there's nothing to decide.

**Sightlines and cover**
- Longest open sightline about **25 to 30 tiles**. Longer than that and the Scout/rifles dominate.
- Cover roughly every **3 to 4 tiles** along each lane so nobody is caught in the open for long.
- Some height (stairs, ledges) but no spot that sees the whole map.

**Before calling the map done**
- Run each lane from attacker spawn to zone and time it. All three should be within about 5 s of each other.
- Test 1v1 and 2v2. If attackers or defenders win way more often, adjust spawn distances first.

## 6. Devices to use

These are all confirmed available in the project. Device-first, Verse only where it's needed.

| Device | What it does for us |
| --- | --- |
| **Island Settings** | Building off, spawn limit (1 life per round), team count, max players |
| **Team Settings and Inventory** | Team names and colors, shield/health per team if needed |
| **Class Designer** (one per class) | Loadout, max health/shield, speed and other passives |
| **Class Selector UI** | Lets players pick a class at match start and between rounds |
| **Player Spawners** | Spawn pads for each team, on each side |
| **Barrier** | Pre-round spawn walls; possibly the Warden's Barricade |
| **Capture Area** | The zone |
| **Round Settings** | Number of rounds, round win conditions, carrying score between rounds |
| **Item Granter** | Grants loadouts and ability items |
| **Timer** | Round timer on screen |
| **HUD Message** | "Attackers win the round", "Halftime, switching sides", and so on |
| **HUD Controller** | Hide parts of the Fortnite HUD we don't need (build menu, etc.) |
| **Elimination Manager** | Hooks for when a player is eliminated |

## 7. What needs Verse

Devices can't do all of this alone. These are the Verse pieces, from most to least important:

1. **Round manager**: one Verse device that runs the round loop. Start round, open barriers, watch for "all attackers out", "all defenders out", "zone captured", "time up", decide the winner, update the score, swap sides at halftime, end the match. This is the heart of the game and the first thing to build.
2. **Capture logic**: if the Capture Area device can't do pause-when-contested, slow drain and overtime the way we want, Verse tracks who is in the zone and runs the capture progress itself.
3. **Ability system**: cooldowns, charges, reset each round, and showing cooldowns on screen. One shared system that each class's abilities plug into, so adding a class later is easy.
4. **The abilities themselves**: speed bursts (Quickdraw, Shoulder Charge), heals (Patch Up), shields (Overshield), the wall (Barricade), the reveal (Recon Pulse). Some can be "grant an item, take it away, grant it again after the cooldown". Others need Verse to change the player directly.

**Open question: how does a player press an ability?** Two options to test early:
- **(a) Input Trigger device**: bind abilities to keys. Feels the most like Valorant/Overwatch, if it supports the inputs we need.
- **(b) Ability items**: each ability is an item in the inventory. Use it, Verse removes it and grants it back after the cooldown. Clunkier but very reliable.

Try (a) first in a test, fall back to (b).

**Before writing any of this:** add `Fortnite.digest.verse` and `UnrealEngine.digest.verse` to `digests/`. The device APIs are in there, and Claude checks every API against them.

## 8. Build order for the first playable version

Each step ends with something you can actually test. Don't start the next step until the current one works.

1. **Blockout map.** Rough version with plain blocks: two spawns, the zone, three lanes. Don't decorate yet. _(Will)_
2. **Teams and spawns.** Island Settings (building off, 2 teams), player spawners, spawn barriers. Test: two players spawn on opposite sides.
3. **One class.** Make the Cowboy in a Class Designer, with only the weapons (no abilities yet). Add the Class Selector UI. Test: pick Cowboy, spawn with the right guns.
4. **The zone.** Place the Capture Area. Test: standing in it captures it.
5. **Round loop (Verse).** The round manager: pre-round, round timer, win by capture/elimination/time, score, halftime swap, match end. Test a full match 1v1. **This is the big milestone.**
6. **The other 4 classes**, weapons and passives only. Test: each class spawns right.
7. **Ability system (Verse)** with Cowboy's Quickdraw and Dynamite first. Then the rest, one at a time.
8. **HUD**: round score, timer, capture progress, cooldowns.
9. **Playtest 2v2, then bigger.** Write down what feels off and change the numbers in this doc.
10. **Polish the map** (art, lighting) once the gameplay works.

When step 9 feels fun, that's v1. Then it's time to think about publishing.
