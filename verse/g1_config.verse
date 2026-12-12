# g1_config.verse
# The "data" side of the game: what a CLASS is and what a MAP needs.
# You fill these in from the Details panel of the g1_match_manager device in UEFN.
# You never need to edit this file to add a class or a map.

using { /Fortnite.com/Devices }
using { /Verse.org/Simulation }

# Turns a string into on-screen text. Used by the HUD.
G1Msg<localizes>(Text:string):message = "{Text}"

# ---------------------------------------------------------------------------
# CLASS
# A class = 1 Class Designer (health, shield, speed...) + the items in its kit.
# Everything in the kit is a normal inventory item: guns, dynamite, peppers, a bush, heals...
# ---------------------------------------------------------------------------
g1_class := class<concrete>:
    # Placeholder names are fine, e.g. "Cowboy". Shown on the HUD.
    @editable
    Name:string = "New Class"

    # The Class Designer device for this class. Set its stats there.
    # Tip: also add the kit's items to the Class Designer's inventory so the class menu shows them.
    # The first Loadout granter clears the inventory at round start, so nobody ends up with doubles.
    @editable
    ClassDesigner:class_designer_device = class_designer_device{}

    # The kit. One Item Granter per item is the simplest (set the amount in each granter).
    # The game fires them in order at the start of every round.
    #   - The FIRST granter: "On Grant Action" = "Clear Items" (wipes last round's leftovers).
    #   - Every other granter: "On Grant Action" = "Keep All".
    @editable
    Loadout:[]item_granter_device = array{}

# ---------------------------------------------------------------------------
# MAP
# Everything the game needs to know about one map. Build the map however you like;
# just place these devices in it and pick them here.
# ---------------------------------------------------------------------------
g1_map := class<concrete>:
    @editable
    Name:string = "Map"

    # ---- The capture zone ----
    # A Map Indicator device placed at the CENTER of the zone. It shows the objective
    # marker on screen and on the minimap, and the game measures the zone from it.
    @editable
    ZoneMarker:map_indicator_device = map_indicator_device{}

    # Zone size, measured from the Zone Marker. 1 tile = 5.12 m, so 10 m is about 2 tiles.
    @editable
    ZoneRadiusMeters:float = 10.0

    # How far above/below the marker still counts as "in the zone".
    @editable
    ZoneHeightMeters:float = 4.0

    # Optional: a Beacon device at the zone center (a light beam everyone can see). Turned on during rounds.
    @editable
    ZoneBeacon:beacon_device = beacon_device{}

    # Optional: VFX Creator devices around the zone (e.g. a glowing ring). Turned on during rounds.
    @editable
    ZoneEffects:[]vfx_creator_device = array{}

    # ---- The storm ----
    # Optional: a Basic Storm Controller centered on the zone. The game starts it when a round
    # starts and removes it when the round ends. Set it up in the device:
    #   Generate Storm On Game Start = No, wait 20 s, then shrink slowly toward the zone, 2 damage per tick.
    @editable
    Storm:basic_storm_controller_device = basic_storm_controller_device{}

    # ---- Spawns ----
    # Two spawn sides. Teams swap sides every round.
    # Player Spawn Pads on SIDE A (5 = one per player).
    # Set "Enabled During Phase" to "None": the game teleports players here, Fortnite never spawns anyone here.
    @editable
    SideASpawns:[]player_spawner_device = array{}

    # Same for SIDE B.
    @editable
    SideBSpawns:[]player_spawner_device = array{}

    # Barriers that keep each side in its spawn during class select. They drop when the round starts.
    @editable
    SideABarriers:[]barrier_device = array{}

    @editable
    SideBBarriers:[]barrier_device = array{}
