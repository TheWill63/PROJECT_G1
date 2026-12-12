# Class guide: making and editing classes

A class is a **Class Designer** (stats) plus a **kit of inventory items**. Guns, dynamite, peppers, a bush, heals: everything is a normal item in your inventory. No code.

## What a class is made of

| Part | Device | Where it goes in the match manager |
| --- | --- | --- |
| Stats (health, shield, speed...) | 1 **Class Designer** | Classes > ClassDesigner |
| Each item in the kit | 1 **Item Granter** per item | Classes > Loadout (in order) |

## Make a class, step by step

1. **Class Designer.** Place one. Give it the next free class number (slot). Set max health, shield, speed and so on. Also add the kit's items to its inventory so the class menu shows them (the first loadout granter clears inventory at round start, so nobody gets doubles). The Class Selector UI picks it up automatically.
2. **Items.** Place one **Item Granter** per item. In each: pick the item, set the amount (e.g. 3 peppers), and turn off granting on game start / respawn.
   - The **first** granter in the kit: **On Grant Action = Clear Items**. This wipes last round's leftovers, so everyone starts each round fresh.
   - **Every other** granter: **On Grant Action = Keep All**.
3. Select **g1_match_manager**. Under **Classes**, click **+**. Fill in:
   - **Name**: shows on the HUD (placeholder names are fine).
   - **ClassDesigner**: the Class Designer from step 1.
   - **Loadout**: click + for each granter, first one (the clearing one) on top.

The first class in the list is the default for anyone who doesn't pick.

## The two test classes

| Class | Kit |
| --- | --- |
| Cowboy (slot 1) | Uncommon (green) Six Shooter, Dynamite, Pepper x3, Bush |

Ammo is kept low on purpose (about 2-3 reloads per gun).
| Soldier (slot 2) | Common Assault Rifle, Frag Grenade x2, Bandages x4, Common Pistol |
| Juggernaut (slot 3) | Common Hammer Assault Rifle, Shield Keg, Bubble Shield x2 (Jr. Shield Bubble isn't available in UEFN), Chug Splash x4 |

## Class picking in a match

At the start of **every** round the class menu opens. You have 15 seconds. Once everyone has picked, the timer drops to a 3-2-1. Your kit is handed out when the barrier drops.

**Item availability:** only use items you can find in the Item Granter's picker. No collab/licensed items (devlogs).

## Editing a class later

Change items or amounts right in the granters, and stats in the Class Designer. No Verse rebuild needed; just relaunch the session.
