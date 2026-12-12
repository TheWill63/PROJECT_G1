# Class guide: making and editing classes

A class is **1 gun + 3 abilities**. You make everything in UEFN's Details panel. No code.

## What a class is made of

| Part | Device | Where it goes |
| --- | --- | --- |
| Stats (health, shield, speed...) | 1 **Class Designer** | Class > ClassDesigner |
| The gun | 1 **Item Granter** | Class > Loadout |
| Ability 1, 2, 3 | Whatever the ability needs (see below) | Class > Abilities |

## Make a class, step by step

1. **Class Designer.** Place one. Set max health, max shield, movement speed and any other stats. Leave its starting items **empty**. Add it to the **Class Selector UI**'s class list.
2. **Gun.** Place an **Item Granter**. Add your gun to its item list. Set **On Grant Action** to **Clear All Items** (every round starts fresh with full ammo). Turn off anything like "grant on game start" or "grant on respawn"; the game grants it at the right moment.
3. Select the **g1_match_manager**, find **Classes**, click **+**. In the new entry:
   - **Name**: a placeholder like "Fireball Guy". It shows on the HUD.
   - **ClassDesigner**: pick the Class Designer from step 1.
   - **Loadout**: click + and pick the Item Granter from step 2.
   - **Abilities**: click + three times (see below).

The first class in the list is the default for anyone who doesn't pick one.

## Abilities

Each ability is a mix of these. Use as many as you want in one ability:

| Field | What it does | Example |
| --- | --- | --- |
| Name | Shows on the HUD | "Fireball" |
| CooldownSeconds | Wait time before a used charge comes back | 30 |
| Charges | Uses you can save up | 2 = smoke twice, then wait |
| ReadyAtRoundStart | Ready right away, or start on cooldown | |
| GiveAtRoundStart | No key, no cooldown: hand out the items once each round. **Use this for "my ability is a second weapon".** | |
| GrantItems | Item Granters to fire. Set each one's **On Grant Action** to **Keep All Items**. | a fireball item, grenades, a heal item |
| HealHealth / HealShield | Restore health or shield | 40 |
| HealRadiusMeters | 0 = only you. More = you and teammates this close | 5 |
| SpeedBoost | A **Movement Modulator** (set its speed and duration there) | a 4 s sprint |
| Triggers | **Trigger** devices fired by the player. Wire them to ANY other device. | explosions, sounds, VFX |

How the player uses it: ability slot 1 is **Ability Key 1**, slot 2 is key 2, slot 3 is key 3 (the three Input Trigger devices). Cooldowns show bottom-left on the HUD and reset every round.

### Examples

- **Second weapon:** GiveAtRoundStart on, GrantItems = a granter with the weapon (Keep All Items).
- **Fireball:** GrantItems = a granter with a throwable/fire item, CooldownSeconds 25. Each press gives one, then cooldown.
- **Team heal:** HealHealth 40, HealRadiusMeters 5, CooldownSeconds 35.
- **Dash:** SpeedBoost = a Movement Modulator set to a short, big speed boost. CooldownSeconds 20.
- **Overshield:** HealShield 50, CooldownSeconds 35.

**Item availability:** only use items you can find in the Item Granter's picker. Collab/licensed items are off-limits (devlogs).

## Editing a class later

Change numbers right in the match manager's Classes list or in the devices. No rebuild needed for Details-panel changes; just relaunch the session.
