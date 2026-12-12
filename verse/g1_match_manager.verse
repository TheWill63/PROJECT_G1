# g1_match_manager.verse
# The brain of the game. Place ONE of these devices in the level and fill in its settings.
#
# The match goes like this:
#   1. LOBBY        Everyone waits in the lobby. When enough players are in, a countdown starts.
#   2. MATCH START  Teams get balanced, a map is picked, score is 0-0.
#   3. CLASS SELECT Everyone is teleported to their side's spawn behind barriers and picks a class.
#   4. ROUND        Barriers drop. Attackers try to capture the zone. 1 life each.
#                   Attackers win by capturing or eliminating all defenders.
#                   Defenders win by eliminating all attackers or running out the clock.
#                   If time hits 0 while an attacker is on the zone, OVERTIME keeps going until they leave.
#   5. ROUND END    Show who won, add a point. After round HalftimeAfterRound, teams swap sides.
#   6. Repeat 3-5 until a team has RoundsToWin. Then show the winner and go back to the lobby
#      (or end the game, if EndGameAfterMatch is on).
#
# Players who get eliminated respawn in the lobby / spectator room and wait for the next round.

using { /Fortnite.com/Devices }
using { /Fortnite.com/Characters }
using { /Fortnite.com/Game }
using { /Fortnite.com/Teams }
using { /Fortnite.com/Playspaces }
using { /Fortnite.com/FortPlayerUtilities }
using { /Verse.org/Simulation }
using { /Verse.org/Random }
using { /UnrealEngine.com/Temporary/SpatialMath }

g1_phase := enum:
    Lobby
    ClassSelect
    Live
    RoundEnd
    MatchEnd

# What we remember about each player.
g1_player_state := class:
    Player:player
    Hud:g1_player_hud
    var Charges:[]int = array{}
    var NextChargeAt:[]float = array{}

# Small helper so each ability key knows which slot it is.
g1_ability_key := class:
    Manager:g1_match_manager
    Slot:int
    OnPressed(Agent:agent):void = Manager.TryUseAbility(Agent, Slot)

g1_match_manager := class(creative_device):

    # ======================= SETTINGS (Details panel) =======================

    # ---- Content: your classes and maps ----
    @editable
    Classes:[]g1_class = array{}

    @editable
    Maps:[]g1_map = array{}

    # Class Selector UI device. Its class list should match the Class Designers above.
    @editable
    ClassSelectorUI:class_selector_ui_device = class_selector_ui_device{}

    # The 3 ability keys. Place 3 Input Trigger devices, pick a key for each.
    @editable
    AbilityKey1:input_trigger_device = input_trigger_device{}
    @editable
    AbilityKey2:input_trigger_device = input_trigger_device{}
    @editable
    AbilityKey3:input_trigger_device = input_trigger_device{}

    # ---- Lobby ----
    # Spawn pads in the lobby / spectator room. New and eliminated players appear here.
    @editable
    LobbySpawns:[]player_spawner_device = array{}

    # Optional camera that eliminated players watch while they wait (e.g. pointed at the zone).
    @editable
    SpectatorCamera:gameplay_camera_fixed_point_device = gameplay_camera_fixed_point_device{}

    # Optional button in the lobby that starts the match right away (handy for testing alone).
    @editable
    StartNowButton:button_device = button_device{}

    # Players needed before the lobby countdown starts. Set to 1 to test alone.
    @editable
    MinPlayersToStart:int = 2

    @editable
    LobbyCountdownSeconds:float = 20.0

    # ---- Match rules (see docs/design-v1.md) ----
    @editable
    RoundsToWin:int = 5

    # Teams swap attack/defense after this round.
    @editable
    HalftimeAfterRound:int = 4

    # Class select at the start of the match, and between rounds.
    @editable
    FirstClassSelectSeconds:float = 15.0
    @editable
    ClassSelectSeconds:float = 10.0

    @editable
    RoundSeconds:float = 100.0

    @editable
    RoundEndSeconds:float = 5.0

    @editable
    HalftimeSeconds:float = 5.0

    @editable
    MatchEndSeconds:float = 10.0

    # ---- Capture rules ----
    # Seconds to capture with 1, 2, and 3+ attackers on the zone.
    @editable
    CaptureSeconds1:float = 10.0
    @editable
    CaptureSeconds2:float = 8.0
    @editable
    CaptureSeconds3:float = 7.0

    # How fast progress drains when no attacker is on the zone (0.01 = 1% per second).
    @editable
    DrainPerSecond:float = 0.01

    # Overtime ends after the zone has had no attacker for this long.
    @editable
    OvertimeGraceSeconds:float = 1.0

    # ---- Teams ----
    @editable
    TeamNames:[]string = array{"BLUE", "RED"}

    # ---- End of match ----
    # Off: everyone goes back to the lobby and a new match can start.
    # On: the End Game device below ends the session.
    @editable
    EndGameAfterMatch:logic = false
    @editable
    EndGame:end_game_device = end_game_device{}

    # Optional: a Score Manager that gives the winning team a point each round
    # (shows on Fortnite's own scoreboard). Leave empty to skip.
    @editable
    RoundWinScore:score_manager_device = score_manager_device{}

    # ======================= STATE (don't edit) =======================
    var Phase:g1_phase = g1_phase.Lobby
    var States:[player]g1_player_state = map{}
    var Score:[]int = array{0, 0}
    var AttackingTeam:int = 0          # 0 or 1: index into the team list
    var RoundNumber:int = 0
    var MapIndex:int = 0
    var MatchCount:int = 0
    var RoundPlayers:[]player = array{} # players who started this round on a team
    var Dead:[]player = array{}         # players eliminated this round
    var Progress:float = 0.0            # capture progress 0.0 to 1.0
    var TimeLeft:float = 0.0
    var InOvertime:logic = false
    var Contested:logic = false
    var PhaseEndsAt:float = 0.0
    var ForceStart:logic = false
    var RoundOver:event() = event(){}

    # ======================= STARTUP =======================
    OnBegin<override>()<suspends>:void =
        # Side spawn pads are only teleport markers: never let Fortnite spawn people there.
        for (M : Maps):
            for (S : M.AttackerSpawns) { S.Disable() }
            for (S : M.DefenderSpawns) { S.Disable() }
            for (B : M.AttackerBarriers) { B.Disable() }
            for (B : M.DefenderBarriers) { B.Disable() }
            M.CaptureArea.DisallowCapture()
            M.CaptureArea.Disable()
        for (S : LobbySpawns):
            S.Enable()
            S.SpawnedEvent.Subscribe(OnLobbySpawn)

        Key1 := g1_ability_key{Manager := Self, Slot := 0}
        Key2 := g1_ability_key{Manager := Self, Slot := 1}
        Key3 := g1_ability_key{Manager := Self, Slot := 2}
        AbilityKey1.PressedEvent.Subscribe(Key1.OnPressed)
        AbilityKey2.PressedEvent.Subscribe(Key2.OnPressed)
        AbilityKey3.PressedEvent.Subscribe(Key3.OnPressed)
        StartNowButton.InteractedWithEvent.Subscribe(OnStartNow)

        GetPlayspace().PlayerAddedEvent().Subscribe(OnPlayerAdded)
        GetPlayspace().PlayerRemovedEvent().Subscribe(OnPlayerRemoved)
        for (P : GetPlayspace().GetPlayers()) { OnPlayerAdded(P) }

        if (Classes.Length = 0) { Print("G1: No classes set on the match manager. Add at least one.") }
        if (Maps.Length = 0) { Print("G1: No maps set on the match manager. Add at least one.") }

        spawn{ HudLoop() }
        loop:
            RunLobby()
            RunMatch()

    # ======================= PLAYERS JOINING / LEAVING =======================
    OnPlayerAdded(P:player):void =
        if (not States[P]):
            NewState := g1_player_state{Player := P, Hud := g1_player_hud{Player := P}}
            if (set States[P] = NewState) {}
            NewState.Hud.Show()
        # Joined mid-match: join the smaller team and sit out until the next round.
        if (Phase <> g1_phase.Lobby):
            AddToSmallerTeam(P)
            set Dead += array{P}

    OnPlayerRemoved(P:player):void =
        var NewStates:[player]g1_player_state = map{}
        for (Key -> Value : States, Key <> P):
            if (set NewStates[Key] = Value) {}
        set States = NewStates
        set RoundPlayers = RoundPlayers.RemoveAllElements(P)

    # Anyone who spawns in the lobby can't be hurt, and watches the spectator camera mid-round.
    OnLobbySpawn(Agent:agent):void =
        if (Char := Agent.GetFortCharacter[]):
            Char.SetVulnerability(false)
        if (Phase = g1_phase.Live or Phase = g1_phase.RoundEnd):
            SpectatorCamera.AddTo(Agent)

    OnStartNow(Agent:agent):void = set ForceStart = true

    # ======================= LOBBY =======================
    RunLobby()<suspends>:void =
        set Phase = g1_phase.Lobby
        set ForceStart = false
        SpectatorCamera.RemoveFromAll()
        loop:
            Count := GetPlayspace().GetPlayers().Length
            if (ForceStart?):
                break
            if (Count >= MinPlayersToStart):
                set PhaseEndsAt = GetSimulationElapsedTime() + LobbyCountdownSeconds
                # Count down, but stop if players leave.
                Started := race:
                    block:
                        Sleep(LobbyCountdownSeconds)
                        true
                    block:
                        loop:
                            Sleep(0.5)
                            if (GetPlayspace().GetPlayers().Length < MinPlayersToStart, not ForceStart?):
                                break
                        false
                    block:
                        loop:
                            Sleep(0.2)
                            if (ForceStart?) { break }
                        true
                set PhaseEndsAt = 0.0
                if (Started?) { break }
            Sleep(0.5)

    # ======================= MATCH =======================
    RunMatch()<suspends>:void =
        Teams := GetPlayspace().GetTeamCollection().GetTeams()
        if (Teams.Length < 2):
            Print("G1: The island needs 2 teams. Set Island Settings > Team Settings > Teams to 2.")
            Sleep(5.0)
            return
        if (Maps.Length = 0):
            Sleep(5.0)
            return

        BalanceTeams()
        set MapIndex = Mod[MatchCount, Maps.Length] or 0
        set MatchCount += 1
        set Score = array{0, 0}
        set AttackingTeam = 0
        set RoundNumber = 0

        loop:
            set RoundNumber += 1
            Winner := RunRound()
            if (set Score[Winner] = (Score[Winner] or 0) + 1) {}
            if ((Score[Winner] or 0) >= RoundsToWin):
                ShowMatchEnd(Winner)
                break
            ShowRoundEnd(Winner)
            if (RoundNumber = HalftimeAfterRound):
                set AttackingTeam = 1 - AttackingTeam
                SetBannerForAll("HALFTIME", "Switching sides")
                Sleep(HalftimeSeconds)
                ClearBannerForAll()

        if (EndGameAfterMatch?):
            Winners := for (P : GetPlayspace().GetPlayers(), TeamIndexOf[P] = WinnerOfMatch()) { P }
            if (FirstWinner := Winners[0]):
                EndGame.Activate(FirstWinner)
                return
        SendEveryoneToLobby()

    WinnerOfMatch()<transacts>:int =
        if ((Score[1] or 0) > (Score[0] or 0)) then 1 else 0

    # Returns the index (0 or 1) of the team that won the round.
    RunRound()<suspends>:int =
        Map := Maps[MapIndex] or Maps[0] or g1_map{}
        set RoundOver = event(){}

        # ---------- CLASS SELECT ----------
        set Phase = g1_phase.ClassSelect
        set Dead = array{}
        set Placed = array{}
        set Progress = 0.0
        set InOvertime = false
        set Contested = false
        SpectatorCamera.RemoveFromAll()
        ClearBannerForAll()
        for (B : Map.AttackerBarriers) { B.Enable() }
        for (B : Map.DefenderBarriers) { B.Enable() }
        Map.CaptureArea.Reset()
        Map.CaptureArea.DisallowCapture()
        Map.CaptureArea.Enable()

        # Everyone on a team takes part in this round.
        set RoundPlayers = for (P : GetPlayspace().GetPlayers(), TeamIndexOf[P] >= 0) { P }

        SelectTime := if (RoundNumber = 1) then FirstClassSelectSeconds else ClassSelectSeconds
        set PhaseEndsAt = GetSimulationElapsedTime() + SelectTime
        for (P : RoundPlayers):
            PlaceAtSideSpawn(P, Map)
            ClassSelectorUI.Show(P)
        # Keep retrying anyone who was still dead/respawning when we teleported.
        race:
            Sleep(SelectTime)
            loop:
                Sleep(1.0)
                for (P : RoundPlayers, not IsAtSide[P]):
                    PlaceAtSideSpawn(P, Map)

        # ---------- ROUND START ----------
        set Phase = g1_phase.Live
        set TimeLeft = RoundSeconds
        set PhaseEndsAt = 0.0
        for (P : RoundPlayers):
            PlaceAtSideSpawn(P, Map) # last chance for late respawns; no-op if already placed
            GiveLoadout(P)
            if (Char := P.GetFortCharacter[]):
                Char.SetVulnerability(true)
            spawn{ WatchElimination(P, RoundOver) }
        for (B : Map.AttackerBarriers) { B.Disable() }
        for (B : Map.DefenderBarriers) { B.Disable() }
        Map.CaptureArea.ActivateObjectivePulse()
        SetBannerForAll("ROUND {RoundNumber}", "GO!")
        spawn{ ClearBannerAfter(2.0) }

        # ---------- LIVE ----------
        var Winner:int = 0
        var Reason:string = ""
        var LastTime:float = GetSimulationElapsedTime()
        var NoAttackerFor:float = 0.0
        loop:
            Sleep(0.1)
            Now := GetSimulationElapsedTime()
            Dt := Now - LastTime
            set LastTime = Now
            TickAbilities(Now)

            Defending := 1 - AttackingTeam
            AtkTotal := CountOnTeam(AttackingTeam, false)
            DefTotal := CountOnTeam(Defending, false)
            AtkAlive := CountOnTeam(AttackingTeam, true)
            DefAlive := CountOnTeam(Defending, true)

            # Elimination wins (skipped when a team is empty, so you can test alone).
            if (AtkTotal > 0 and AtkAlive = 0):
                set Winner = Defending
                set Reason = "All attackers eliminated"
                break
            if (DefTotal > 0 and DefAlive = 0):
                set Winner = AttackingTeam
                set Reason = "All defenders eliminated"
                break

            # Capture progress.
            AtkInZone := CountInZone(Map, AttackingTeam)
            DefInZone := CountInZone(Map, Defending)
            set Contested = logic{AtkInZone > 0 and DefInZone > 0}
            if (AtkInZone > 0 and DefInZone = 0):
                CapSeconds := if (AtkInZone >= 3) then CaptureSeconds3 else if (AtkInZone = 2) then CaptureSeconds2 else CaptureSeconds1
                set Progress = Min(1.0, Progress + Dt / Max(CapSeconds, 0.1))
            else if (AtkInZone = 0):
                set Progress = Max(0.0, Progress - DrainPerSecond * Dt)
            if (Progress >= 1.0):
                set Winner = AttackingTeam
                set Reason = "Zone captured"
                break

            # Timer and overtime.
            set TimeLeft = Max(0.0, TimeLeft - Dt)
            if (AtkInZone > 0):
                set NoAttackerFor = 0.0
            else:
                set NoAttackerFor += Dt
            if (TimeLeft <= 0.0):
                if (AtkInZone > 0):
                    set InOvertime = true
                else if (not InOvertime? or NoAttackerFor >= OvertimeGraceSeconds):
                    set Winner = Defending
                    set Reason = "Time ran out"
                    break

        # ---------- ROUND OVER ----------
        set Phase = g1_phase.RoundEnd
        RoundOver.Signal()
        Map.CaptureArea.DeactivateObjectivePulse()
        Map.CaptureArea.Disable()
        for (P : GetPlayspace().GetPlayers()):
            if (Char := P.GetFortCharacter[]):
                Char.SetVulnerability(false)
        RoundWinners := for (P : RoundPlayers, TeamIndexOf[P] = Winner) { P }
        if (FirstRoundWinner := RoundWinners[0]):
            RoundWinScore.Activate(FirstRoundWinner)
        WinnerName := TeamName(Winner)
        Side := if (Winner = AttackingTeam) then "ATTACKERS" else "DEFENDERS"
        SetBannerForAll("{WinnerName} WINS THE ROUND", "{Side}: {Reason}")
        Winner

    ShowRoundEnd(Winner:int)<suspends>:void =
        Sleep(RoundEndSeconds)
        ClearBannerForAll()

    ShowMatchEnd(Winner:int)<suspends>:void =
        set Phase = g1_phase.MatchEnd
        Sleep(RoundEndSeconds)
        SetBannerForAll("{TeamName(Winner)} WINS THE MATCH", "{Score[0] or 0} - {Score[1] or 0}")
        Sleep(MatchEndSeconds)
        ClearBannerForAll()

    ClearBannerAfter(Seconds:float)<suspends>:void =
        Sleep(Seconds)
        if (Phase = g1_phase.Live) { ClearBannerForAll() }

    # Waits for a player to be eliminated during this round.
    WatchElimination(P:player, ThisRound:event())<suspends>:void =
        if (Char := P.GetFortCharacter[]):
            race:
                ThisRound.Await()
                block:
                    Char.EliminatedEvent().Await()
                    set Dead += array{P}
                    if (State := States[P]):
                        State.Hud.SetBanner("ELIMINATED", "Wait for the next round")
                        spawn{ ClearPlayerBannerAfter(State, 3.0) }

    ClearPlayerBannerAfter(State:g1_player_state, Seconds:float)<suspends>:void =
        Sleep(Seconds)
        if (Phase = g1_phase.Live) { State.Hud.ClearBanner() }

    # ======================= TEAMS =======================
    # 0 or 1 for the two teams, -1 if not on one.
    TeamIndexOf(P:agent)<transacts><decides>:int =
        Teams := GetPlayspace().GetTeamCollection().GetTeams()
        T := GetPlayspace().GetTeamCollection().GetTeam[P]
        if (T = Teams[0]) then 0 else if (T = Teams[1]) then 1 else -1

    TeamName(Index:int)<transacts>:string =
        TeamNames[Index] or "TEAM {Index + 1}"

    BalanceTeams():void =
        Teams := GetPlayspace().GetTeamCollection().GetTeams()
        Shuffled := Shuffle(GetPlayspace().GetPlayers())
        for (I -> P : Shuffled, Team := Teams[Mod[I, 2]]):
            if (GetPlayspace().GetTeamCollection().AddToTeam[P, Team]) {}

    AddToSmallerTeam(P:player):void =
        Teams := GetPlayspace().GetTeamCollection().GetTeams()
        var Counts:[]int = array{0, 0}
        for (Other : GetPlayspace().GetPlayers(), Other <> P, I := TeamIndexOf[Other], I >= 0):
            if (set Counts[I] = (Counts[I] or 0) + 1) {}
        Smaller := if ((Counts[1] or 0) < (Counts[0] or 0)) then 1 else 0
        if (Team := Teams[Smaller], GetPlayspace().GetTeamCollection().AddToTeam[P, Team]) {}

    # Players of a team in this round. Alive=true counts only those still alive.
    CountOnTeam(Team:int, AliveOnly:logic)<transacts>:int =
        var N:int = 0
        for (P : RoundPlayers, TeamIndexOf[P] = Team):
            if (AliveOnly?):
                if (not Dead.Find[P], Char := P.GetFortCharacter[], Char.IsActive[]):
                    set N += 1
            else:
                set N += 1
        N

    CountInZone(Map:g1_map, Team:int)<transacts>:int =
        var N:int = 0
        for (P : RoundPlayers, TeamIndexOf[P] = Team, not Dead.Find[P], Map.CaptureArea.IsInArea[P]):
            set N += 1
        N

    # ======================= SPAWNING =======================
    var Placed:[]player = array{}

    IsAtSide(P:player)<transacts><decides>:void = Placed.Find[P]

    # Teleports a player to a free pad on their side (or respawns them there if they are dead).
    PlaceAtSideSpawn(P:player, Map:g1_map):void =
        if (Placed.Find[P]):
            return
        Team := TeamIndexOf[P] or -1
        if (Team < 0) { return }
        Pads := if (Team = AttackingTeam) then Map.AttackerSpawns else Map.DefenderSpawns
        if (Pads.Length = 0):
            Print("G1: Map '{Map.Name}' has no spawn pads for one side.")
            return
        # Spread teammates over the pads.
        var Slot:int = 0
        for (Other : RoundPlayers, Other <> P, TeamIndexOf[Other] = Team, Placed.Find[Other]):
            set Slot += 1
        if (Pad := Pads[Mod[Slot, Pads.Length]]):
            PadTransform := Pad.GetTransform()
            Spot := PadTransform.Translation + vector3{X := 0.0, Y := 0.0, Z := 100.0}
            if (Char := P.GetFortCharacter[], Char.IsActive[]):
                if (Char.TeleportTo[Spot, PadTransform.Rotation]):
                    Char.SetVulnerability(false)
                    Char.SetHealth(Char.GetMaxHealth())
                    Char.SetShield(Char.GetMaxShield())
                    MarkPlaced(P)
            else:
                P.Respawn(Spot, PadTransform.Rotation)
                MarkPlaced(P)

    MarkPlaced(P:player):void =
        if (not Placed.Find[P]) { set Placed += array{P} }

    SendEveryoneToLobby():void =
        set Placed = array{}
        var I:int = 0
        for (P : GetPlayspace().GetPlayers()):
            if (Pad := LobbySpawns[Mod[I, Max(LobbySpawns.Length, 1)]]):
                PadTransform := Pad.GetTransform()
                Spot := PadTransform.Translation + vector3{X := 0.0, Y := 0.0, Z := 100.0}
                if (Char := P.GetFortCharacter[]):
                    if (Char.TeleportTo[Spot, PadTransform.Rotation]) {}
                    Char.SetVulnerability(false)
            set I += 1

    # ======================= CLASSES & LOADOUTS =======================
    # Which class (index into Classes) a player picked. Falls back to the first class.
    ClassIndexOf(P:agent)<transacts>:int =
        Matches := for (I -> C : Classes, C.ClassDesigner.IsOfClass[P]) { I }
        Matches[0] or 0

    GiveLoadout(P:player):void =
        if (Class := Classes[ClassIndexOf(P)]):
            for (G : Class.Loadout) { G.GrantItem(P) }
            for (A : Class.Abilities, A.GiveAtRoundStart?):
                for (G : A.GrantItems) { G.GrantItem(P) }
            if (Char := P.GetFortCharacter[]):
                Char.SetHealth(Char.GetMaxHealth())
                Char.SetShield(Char.GetMaxShield())
            ResetAbilities(P, Class)

    # ======================= ABILITIES =======================
    ResetAbilities(P:player, Class:g1_class):void =
        if (State := States[P]):
            Now := GetSimulationElapsedTime()
            set State.Charges = for (A : Class.Abilities):
                if (A.ReadyAtRoundStart?) then A.Charges else 0
            set State.NextChargeAt = for (A : Class.Abilities):
                if (A.ReadyAtRoundStart?) then 0.0 else Now + A.CooldownSeconds

    # Gives back charges whose cooldown is over.
    TickAbilities(Now:float):void =
        for (P -> State : States, Class := Classes[ClassIndexOf(P)]):
            for (I -> A : Class.Abilities, Charges := State.Charges[I], Charges < A.Charges, Next := State.NextChargeAt[I], Now >= Next):
                NewCharges := Charges + 1
                if (set State.Charges[I] = NewCharges) {}
                NewNext := if (NewCharges < A.Charges) then Now + A.CooldownSeconds else 0.0
                if (set State.NextChargeAt[I] = NewNext) {}

    TryUseAbility(Agent:agent, Slot:int):void =
        if:
            Phase = g1_phase.Live
            P := player[Agent]
            RoundPlayers.Find[P]
            not Dead.Find[P]
            State := States[P]
            Class := Classes[ClassIndexOf(P)]
            Ability := Class.Abilities[Slot]
            not Ability.GiveAtRoundStart?
            Charges := State.Charges[Slot]
            Charges > 0
            set State.Charges[Slot] = Charges - 1
        then:
            # If it was full, start the cooldown now.
            if (Charges = Ability.Charges, set State.NextChargeAt[Slot] = GetSimulationElapsedTime() + Ability.CooldownSeconds) {}
            UseAbility(P, Ability)

    UseAbility(P:player, Ability:g1_ability):void =
        for (G : Ability.GrantItems) { G.GrantItem(P) }
        if (Ability.HealHealth > 0.0 or Ability.HealShield > 0.0):
            if (Char := P.GetFortCharacter[]):
                HealOne(Char, Ability)
                if (Ability.HealRadiusMeters > 0.0, MyTeam := TeamIndexOf[P]):
                    MyPos := Char.GetTransform().Translation
                    for (Other : RoundPlayers, Other <> P, TeamIndexOf[Other] = MyTeam, not Dead.Find[Other], OtherChar := Other.GetFortCharacter[]):
                        if (Distance(MyPos, OtherChar.GetTransform().Translation) <= Ability.HealRadiusMeters * 100.0):
                            HealOne(OtherChar, Ability)
        Ability.SpeedBoost.Activate(P)
        for (T : Ability.Triggers) { T.Trigger(P) }

    HealOne(Char:fort_character, Ability:g1_ability):void =
        if (Ability.HealHealth > 0.0):
            Char.SetHealth(Min(Char.GetMaxHealth(), Char.GetHealth() + Ability.HealHealth))
        if (Ability.HealShield > 0.0):
            Char.SetShield(Min(Char.GetMaxShield(), Char.GetShield() + Ability.HealShield))

    # ======================= HUD =======================
    SetBannerForAll(Title:string, Subtitle:string):void =
        for (P -> State : States) { State.Hud.SetBanner(Title, Subtitle) }

    ClearBannerForAll():void =
        for (P -> State : States) { State.Hud.ClearBanner() }

    HudLoop()<suspends>:void =
        loop:
            Sleep(0.25)
            Now := GetSimulationElapsedTime()
            # Cooldowns also tick outside the live loop (cheap; keeps the HUD honest).
            if (Phase <> g1_phase.Live) { TickAbilities(Now) }
            for (P -> State : States):
                UpdateHud(P, State, Now)

    UpdateHud(P:player, State:g1_player_state, Now:float):void =
        Hud := State.Hud
        if (Phase = g1_phase.Lobby):
            Hud.SetScore("PROJECT G1")
            Count := GetPlayspace().GetPlayers().Length
            if (PhaseEndsAt > 0.0):
                Hud.SetPhase("Match starts in {FormatTime(PhaseEndsAt - Now)}")
            else:
                Hud.SetPhase("Waiting for players ({Count}/{MinPlayersToStart})")
            Hud.SetSide("")
            Hud.SetCapture("")
            Hud.SetAbilities("")
            return

        Hud.SetScore("{TeamName(0)} {Score[0] or 0}   -   {Score[1] or 0} {TeamName(1)}")
        MyTeam := TeamIndexOf[P] or -1
        Role := if (MyTeam < 0) then "SPECTATING" else if (MyTeam = AttackingTeam) then "ATTACKING" else "DEFENDING"
        AtkAlive := CountOnTeam(AttackingTeam, true)
        DefAlive := CountOnTeam(1 - AttackingTeam, true)
        MapName := (Maps[MapIndex] or g1_map{}).Name

        case (Phase):
            g1_phase.ClassSelect =>
                Hud.SetPhase("ROUND {RoundNumber}  |  Pick your class  {FormatTime(PhaseEndsAt - Now)}")
                Hud.SetSide("You are {Role} on {MapName}")
                Hud.SetCapture("")
            g1_phase.Live =>
                TimerText := if (InOvertime?) then "OVERTIME" else FormatTime(TimeLeft)
                Hud.SetPhase("ROUND {RoundNumber}  |  {TimerText}")
                Hud.SetSide("You are {Role}   |   {AtkAlive} ATK vs {DefAlive} DEF")
                Percent := Floor[Progress * 100.0] or 0
                Extra := if (Contested?) then "  CONTESTED" else ""
                Hud.SetCapture("CAPTURE {Percent}%{Extra}")
            _ =>
                Hud.SetPhase("ROUND {RoundNumber}")
                Hud.SetSide("")
                Hud.SetCapture("")

        Hud.SetAbilities(AbilityLine(P, State, Now))

    AbilityLine(P:player, State:g1_player_state, Now:float)<transacts>:string =
        if (Phase = g1_phase.Lobby or Phase = g1_phase.MatchEnd):
            return ""
        Class := Classes[ClassIndexOf(P)] or g1_class{}
        var Line:string = "{Class.Name}"
        for (I -> A : Class.Abilities):
            if (A.GiveAtRoundStart?):
                set Line += "\n[{I + 1}] {A.Name}"
            else:
                Charges := State.Charges[I] or 0
                Next := State.NextChargeAt[I] or 0.0
                Status := if (Charges > 0) then (if (A.Charges > 1) then "READY x{Charges}" else "READY") else FormatTime(Next - Now)
                set Line += "\n[{I + 1}] {A.Name}  {Status}"
        Line

    FormatTime(Seconds:float)<transacts>:string =
        Total := Ceil[Max(Seconds, 0.0)] or 0
        Minutes := Quotient[Total, 60] or 0
        Secs := Mod[Total, 60] or 0
        Pad := if (Secs < 10) then "0" else ""
        "{Minutes}:{Pad}{Secs}"
