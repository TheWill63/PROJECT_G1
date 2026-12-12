# g1_config.verse
# The "data" side of the game: what a CLASS is, what an ABILITY is, and what a MAP needs.
# You fill these in from the Details panel of the g1_match_manager device in UEFN.
# You never need to edit this file to add a class or a map.

using { /Fortnite.com/Devices }
using { /Verse.org/Simulation }

# Turns a string into on-screen text. Used by the HUD.
G1Msg<localizes>(Text:string):message = "{Text}"

# ---------------------------------------------------------------------------
# ABILITY
# One ability slot of a class. An ability can be "anything" by combining these:
#   - give the player items (a second weapon, a fireball item, a heal item, grenades...)
#   - heal health and/or shield (yourself, or you + teammates nearby)
#   - a speed boost (Movement Modulator device)
#   - fire Trigger devices, which can start any other device you wire up
#
# Two ways an ability can work:
#   - Activated (default): the player presses the ability key. Then it goes on cooldown.
#   - Given at round start: turn on GiveAtRoundStart. Good for "my 2nd ability is a second weapon".
#     It is handed out when the round starts and has no key or cooldown.
# ---------------------------------------------------------------------------
g1_ability := class<concrete>:
    # Shown on the HUD, e.g. "Fireball".
    @editable
    Name:string = "Ability"

    # Seconds before a used charge comes back.
    @editable
    CooldownSeconds:float = 30.0

    # How many uses you can save up (1 = normal; 2 = use it twice before waiting).
    @editable
    Charges:int = 1

    # If true, the ability is ready when the round starts. If false, it starts on cooldown.
    @editable
    ReadyAtRoundStart:logic = true

    # If true: hand out GrantItems once when the round starts (no key, no cooldown).
    @editable
    GiveAtRoundStart:logic = false

    # Item Granters to fire when the ability is used. Set each one's "On Grant Action" to "Keep All Items"
    # so it does not wipe the player's gun.
    @editable
    GrantItems:[]item_granter_device = array{}

    # Health and shield to restore when used (0 = none).
    @editable
    HealHealth:float = 0.0

    @editable
    HealShield:float = 0.0

    # 0 = heal only yourself. More than 0 = also heal teammates within this many meters.
    @editable
    HealRadiusMeters:float = 0.0

    # Optional speed burst. Place a Movement Modulator, set its speed and duration, and pick it here.
    @editable
    SpeedBoost:movement_modulator_device = movement_modulator_device{}

    # Optional: Trigger devices fired with the player as the instigator. Use these to chain
    # into any other device (explosions, VFX, sounds, props...).
    @editable
    Triggers:[]trigger_device = array{}

# ---------------------------------------------------------------------------
# CLASS
# A class = 1 Class Designer (health, shield, speed, etc.) + a loadout + up to 3 abilities.
# ---------------------------------------------------------------------------
g1_class := class<concrete>:
    # Placeholder names are fine, e.g. "Fireball Guy".
    @editable
    Name:string = "New Class"

    # The Class Designer device for this class. Set its stats there.
    # Leave the Class Designer's own starting items EMPTY; the loadout below handles items.
    @editable
    ClassDesigner:class_designer_device = class_designer_device{}

    # The gun. Usually one Item Granter. Set its "On Grant Action" to "Clear All Items"
    # so every round starts with a fresh inventory and full ammo.
    # If you add more than one granter, only the FIRST should clear items.
    @editable
    Loadout:[]item_granter_device = array{}

    # Up to 3 abilities. Slot 1 = Ability Key 1, slot 2 = Ability Key 2, slot 3 = Ability Key 3.
    @editable
    Abilities:[]g1_ability = array{}

# ---------------------------------------------------------------------------
# MAP
# Everything the game needs to know about one map. Build the map however you like;
# just place these devices in it and pick them here.
# ---------------------------------------------------------------------------
g1_map := class<concrete>:
    @editable
    Name:string = "Map"

    # The objective. A Capture Area device placed on the zone. Its radius/height is the zone size.
    @editable
    CaptureArea:capture_area_device = capture_area_device{}

    # Player Spawn Pads where the ATTACKING team starts each round (1 per player, so 5 is ideal).
    # Set "Enabled During Phase" to "None" (or uncheck Enabled at start) - the game teleports players here.
    @editable
    AttackerSpawns:[]player_spawner_device = array{}

    # Same for the DEFENDING team.
    @editable
    DefenderSpawns:[]player_spawner_device = array{}

    # Barriers that block each spawn during class select. They drop when the round starts.
    @editable
    AttackerBarriers:[]barrier_device = array{}

    @editable
    DefenderBarriers:[]barrier_device = array{}
