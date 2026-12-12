# g1_match_manager.verse
# The brain of the game. Place ONE of these devices in the level and fill in its settings.
#
# The match goes like this:
#   1. LOBBY        Everyone waits in the lobby. When enough players are in, a countdown starts.
#   2. MATCH START  Teams get balanced, a map is picked, score is 0-0.
#   3. CLASS PICK   Every round: everyone is teleported into their side's spawn (behind barriers)
#                   and the class menu opens. 15 seconds, or less once everyone has picked.
#   4. ROUND        Barriers drop, everyone gets their class kit. 1 life each.
#                   Attackers win by capturing the zone or eliminating all defenders.
#                   Defenders win by eliminating all attackers or running out the clock.
#                   If time hits 0 while an attacker is in the zone, OVERTIME runs until they leave.
#   5. ROUND END    Show who won, add a point. After round HalftimeAfterRound, teams swap sides.
#   6. Repeat 3-5 until a team has RoundsToWin. Show the winner, then back to the lobby
#      (or end the game, if EndGameAfterMatch is on).
#
# Eliminated players respawn in the lobby (which doubles as the spectator room) until the next round.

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

g1_match_manager := class(creative_device):

    # ======================= SETTINGS (Details panel) =======================

    # ---- Content: your classes and maps ----
    # The first class is the default for anyone who doesn't pick.
    @editable
    Classes:[]g1_class = array{}

    @editable
    Maps:[]g1_map = array{}

    # Class Selector UI device (it lists your Class Designers automatically).
    @editable
    ClassSelectorUI:class_selector_ui_device = class_selector_ui_device{}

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

    # Class pick time at the start of every round. Ends early once everyone has picked.
    @editable
    ClassSelectSeconds:float = 15.0

    @editable
    RoundSeconds:float = 100.0

    @editable
    RoundEndSeconds:float = 5.0

    @editable
    HalftimeSeconds:float = 5.0

    @editable
    MatchEndSeconds:float = 10.0

    # ---- Capture rules ----
    # Seconds to capture with 1, 2, and 3+ attackers in the zone.
    @editable
    CaptureSeconds1:float = 10.0
    @editable
    CaptureSeconds2:float = 8.0
    @editable
    CaptureSeconds3:float = 7.0

    # How fast progress drains when no attacker is in the zone (0.01 = 1% per second).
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
    var Picked:[]player = array{}       # players who picked (or confirmed) a class this round
    var Placed:[]player = array{}       # players teleported to their side this round
    var Progress:float = 0.0            # capture progress 0.0 to 1.0
    var CaptureState:int = 0            # 0 idle/draining, 1 capturing, 2 contested
    var TimeLeft:float = 0.0
    var InOvertime:logic = false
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
            SetZoneVisible(M, false)
        for (S : LobbySpawns):
            S.Enable()
            S.SpawnedEvent.Subscribe(OnLobbySpawn)

        ClassSelectorUI.ClassSelectedEvent.Subscribe(OnClassPicked)
        ClassSelectorUI.UIClosedEvent.Subscribe(OnClassPicked)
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

    SetZoneVisible(M:g1_map, Visible:logic):void =
        if (Visible?):
            M.ZoneMarker.Enable()
            M.ZoneBeacon.Enable()
            for (V : M.ZoneEffects):
                V.Enable()
                V.BeginForAll()
        else:
            M.ZoneMarker.Disable()
            M.ZoneBeacon.Disable()
            for (V : M.ZoneEffects):
                V.EndForAll()
                V.Disable()

    # ======================= PLAYERS JOINING / LEAVING =======================
    OnPlayerAdded(P:player):void =
        if (not States[P]):
            NewState := g1_player_state{Player := P, Hud := g1_player_hud{Player := P}}
            if (set States[P] = NewState) {}
            NewState.Hud.Show()
        # Joined mid-match: join the smaller team and sit out until the next round.
        if (Phase <> g1_phase.Lobby):
            AddToSmallerTeam(P)
            MarkDead(P)

    OnPlayerRemoved(P:player):void =
        var NewStates:[player]g1_player_state = map{}
        for (Key -> Value : States, Key <> P):
            if (set NewStates[Key] = Value) {}
        set States = NewStates
        set RoundPlayers = RoundPlayers.RemoveAllElements(P)

    # Anyone who spawns in the lobby can't be hurt. If it happens mid-round, they were eliminated.
    OnLobbySpawn(Agent:agent):void =
        if (Char := Agent.GetFortCharacter[]):
            Char.SetVulnerability(false)
        if (Phase = g1_phase.Live or Phase = g1_phase.RoundEnd):
            if (P := player[Agent]) { MarkDead(P) }
            SpectatorCamera.AddTo(Agent)

    OnClassPicked(Agent:agent):void =
        if (Phase = g1_phase.ClassSelect, P := player[Agent], not Picked.Find[P]):
            set Picked += array{P}

    OnStartNow(Agent:agent):void = set ForceStart = true

    MarkDead(P:player):void =
        if (not Dead.Find[P]) { set Dead += array{P} }

    # ======================= LOBBY =======================
    RunLobby()<suspends>:void =
        set Phase = g1_phase.Lobby
        set ForceStart = false
        set PhaseEndsAt = 0.0
        SpectatorCamera.RemoveFromAll()
        loop:
            if (ForceStart?):
                break
            if (GetPlayspace().GetPlayers().Length >= MinPlayersToStart):
                set PhaseEndsAt = GetSimulationElapsedTime() + LobbyCountdownSeconds
                # Count down; stop if players leave, skip ahead if the Start button is pressed.
                var Started:logic = false
                loop:
                    Sleep(0.2)
                    if (ForceStart? or GetSimulationElapsedTime() >= PhaseEndsAt):
                        set Started = true
                        break
                    if (GetPlayspace().GetPlayers().Length < MinPlayersToStart):
                        break
                set PhaseEndsAt = 0.0
                if (Started?) { break }
            Sleep(0.5)

    # ======================= MATCH =======================
    RunMatch()<suspends>:void =
        Teams := GetPlayspace().GetTeamCollection().GetTeams()
        if (Teams.Length < 2):
            Print("G1: The island needs 2 teams. Set Island Settings > Teams to 2.")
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
        SetBannerForAll("MATCH START", "First to {RoundsToWin} rounds")
        Sleep(2.0)

        loop:
            set RoundNumber += 1
            Winner := RunRound()
            if (set Score[Winner] = (Score[Winner] or 0) + 1) {}
            if ((Score[Winner] or 0) >= RoundsToWin):
                ShowMatchEnd(Winner)
                break
            Sleep(RoundEndSeconds)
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

        # ---------- CLASS PICK ----------
        set Phase = g1_phase.ClassSelect
        set Dead = array{}
        set Placed = array{}
        set Picked = array{}
        set Progress = 0.0
        set CaptureState = 0
        set InOvertime = false
        SpectatorCamera.RemoveFromAll()
        SetBannerForAll("PICK YOUR CLASS", "Round {RoundNumber}")
        for (B : Map.AttackerBarriers) { B.Enable() }
        for (B : Map.DefenderBarriers) { B.Enable() }
        SetZoneVisible(Map, true)

        # Everyone on a team takes part in this round.
        set RoundPlayers = for (P : GetPlayspace().GetPlayers(), TeamIndexOf[P] >= 0) { P }

        set PhaseEndsAt = GetSimulationElapsedTime() + ClassSelectSeconds
        for (P : RoundPlayers):
            PlaceAtSideSpawn(P, Map)
            ClassSelectorUI.Show(P)
        # Wait for the timer, or until everyone has picked. Keep retrying anyone
        # who was still respawning when we teleported.
        var LastCount:int = -1
        loop:
            Sleep(0.25)
            for (P : RoundPlayers, not Placed.Find[P]):
                PlaceAtSideSpawn(P, Map)
            if (RoundPlayers.Length > 0, AllPicked[], PhaseEndsAt - GetSimulationElapsedTime() > 3.0):
                # Everyone's ready: short 3-2-1 instead of waiting out the timer.
                set PhaseEndsAt = GetSimulationElapsedTime() + 3.0
            Remaining := PhaseEndsAt - GetSimulationElapsedTime()
            if (Remaining <= 0.0):
                break
            Count := Ceil[Remaining] or 0
            if (Count <= 3 and Count <> LastCount):
                set LastCount = Count
                SetBannerForAll("{Count}", "Get ready")

        # ---------- ROUND START ----------
        set Phase = g1_phase.Live
        set TimeLeft = RoundSeconds
        set PhaseEndsAt = 0.0
        for (P : RoundPlayers):
            PlaceAtSideSpawn(P, Map) # last chance for late respawns; does nothing if already placed
            GiveLoadout(P)
            if (Char := P.GetFortCharacter[]):
                Char.SetVulnerability(true)
            spawn{ WatchElimination(P, RoundOver) }
        for (B : Map.AttackerBarriers) { B.Disable() }
        for (B : Map.DefenderBarriers) { B.Disable() }
        for (P : RoundPlayers, TeamIndexOf[P] = AttackingTeam):
            Map.ZoneMarker.ActivateObjectivePulse(P)
        SetBannerForAll("GO!", "")
        spawn{ ClearBannerAfter(1.5) }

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
            if (AtkInZone > 0 and DefInZone > 0):
                set CaptureState = 2
            else if (AtkInZone > 0):
                set CaptureState = 1
                CapSeconds := if (AtkInZone >= 3) then CaptureSeconds3 else if (AtkInZone = 2) then CaptureSeconds2 else CaptureSeconds1
                set Progress = Min(1.0, Progress + Dt / Max(CapSeconds, 0.1))
            else:
                set CaptureState = 0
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
        for (P : RoundPlayers):
            Map.ZoneMarker.DeactivateObjectivePulse(P)
        SetZoneVisible(Map, false)
        for (P : GetPlayspace().GetPlayers()):
            if (Char := P.GetFortCharacter[]):
                Char.SetVulnerability(false)
        RoundWinners := for (P : RoundPlayers, TeamIndexOf[P] = Winner) { P }
        if (FirstRoundWinner := RoundWinners[0]):
            RoundWinScore.Activate(FirstRoundWinner)
        # Each player sees "ROUND WON" or "ROUND LOST" from their own point of view.
        for (P -> State : States):
            MyTeam := TeamIndexOf[P] or -1
            Title := if (MyTeam = Winner) then "ROUND WON" else if (MyTeam < 0) then "{TeamName(Winner)} WINS THE ROUND" else "ROUND LOST"
            State.Hud.SetBanner(Title, Reason)
        Winner

    ShowMatchEnd(Winner:int)<suspends>:void =
        set Phase = g1_phase.MatchEnd
        Sleep(RoundEndSeconds)
        for (P -> State : States):
            MyTeam := TeamIndexOf[P] or -1
            Title := if (MyTeam = Winner) then "VICTORY" else if (MyTeam < 0) then "{TeamName(Winner)} WINS" else "DEFEAT"
            State.Hud.SetBanner(Title, "{TeamName(0)} {Score[0] or 0} - {Score[1] or 0} {TeamName(1)}")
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
                    MarkDead(P)
                    if (State := States[P]):
                        State.Hud.SetBanner("ELIMINATED", "You'll be back next round")
                        spawn{ ClearPlayerBannerAfter(State, 3.0) }

    ClearPlayerBannerAfter(State:g1_player_state, Seconds:float)<suspends>:void =
        Sleep(Seconds)
        if (Phase = g1_phase.Live) { State.Hud.ClearBanner() }

    AllPicked()<transacts><decides>:void =
        NotPicked := for (P : RoundPlayers, not Picked.Find[P]) { P }
        NotPicked.Length = 0

    # ======================= TEAMS =======================
    # 0 or 1 for the two teams, -1 if on some other team. Fails if not on a team.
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

    IsAlive(P:player)<transacts><decides>:void =
        not Dead.Find[P]
        Char := P.GetFortCharacter[]
        Char.IsActive[]

    # Players of a team in this round. AliveOnly=true counts only those still alive.
    CountOnTeam(Team:int, AliveOnly:logic)<transacts>:int =
        var N:int = 0
        for (P : RoundPlayers, TeamIndexOf[P] = Team):
            if (AliveOnly?):
                if (IsAlive[P]) { set N += 1 }
            else:
                set N += 1
        N

    # Alive players of a team standing in the zone (measured from the map's Zone Marker).
    CountInZone(Map:g1_map, Team:int)<transacts>:int =
        Center := Map.ZoneMarker.GetTransform().Translation
        Radius := Map.ZoneRadiusMeters * 100.0
        Height := Map.ZoneHeightMeters * 100.0
        var N:int = 0
        for (P : RoundPlayers, TeamIndexOf[P] = Team, IsAlive[P], Char := P.GetFortCharacter[]):
            Pos := Char.GetTransform().Translation
            Dz := Pos.Z - Center.Z
            if (DistanceXY(Pos, Center) <= Radius, Dz <= Height, Dz >= -Height):
                set N += 1
        N

    # ======================= SPAWNING =======================
    # Teleports a player to a free pad on their side (or respawns them there if they are dead).
    PlaceAtSideSpawn(P:player, Map:g1_map):void =
        if (Placed.Find[P]):
            return
        Team := TeamIndexOf[P] or -1
        if (Team < 0):
            return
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
                    set Placed += array{P}
            else:
                P.Respawn(Spot, PadTransform.Rotation)
                set Placed += array{P}

    SendEveryoneToLobby():void =
        set Placed = array{}
        set RoundPlayers = array{}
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
        if (Char := P.GetFortCharacter[]):
            Char.SetHealth(Char.GetMaxHealth())
            Char.SetShield(Char.GetMaxShield())

    # ======================= HUD =======================
    SetBannerForAll(Title:string, Subtitle:string):void =
        for (P -> State : States) { State.Hud.SetBanner(Title, Subtitle) }

    ClearBannerForAll():void =
        for (P -> State : States) { State.Hud.ClearBanner() }

    HudLoop()<suspends>:void =
        loop:
            Sleep(0.2)
            Now := GetSimulationElapsedTime()
            for (P -> State : States):
                UpdateHud(P, State, Now)

    # "O O O x x": O = alive, x = eliminated.
    Pips(Alive:int, Total:int)<transacts>:string =
        var Line:string = ""
        for (I := 0..Total - 1):
            if (I < Alive):
                set Line += "O "
            else:
                set Line += "x "
        Line

    UpdateHud(P:player, State:g1_player_state, Now:float):void =
        Hud := State.Hud
        if (Phase = g1_phase.Lobby):
            Count := GetPlayspace().GetPlayers().Length
            Hud.SetScores("-", "-")
            if (PhaseEndsAt > 0.0):
                Hud.SetTimer(FormatTime(PhaseEndsAt - Now))
                Hud.SetPhase("MATCH STARTING")
            else:
                Hud.SetTimer("--:--")
                Hud.SetPhase("WAITING FOR PLAYERS  {Count}/{MinPlayersToStart}")
            Hud.SetPips("", "")
            Hud.SetCapture(false, 0.0, 0)
            Hud.SetClass("")
            return

        MyTeam := TeamIndexOf[P] or 0
        EnemyTeam := 1 - MyTeam
        Hud.SetScores("{TeamName(MyTeam)}  {Score[MyTeam] or 0}", "{Score[EnemyTeam] or 0}  {TeamName(EnemyTeam)}")
        Hud.SetPips(Pips(CountOnTeam(MyTeam, true), CountOnTeam(MyTeam, false)), Pips(CountOnTeam(EnemyTeam, true), CountOnTeam(EnemyTeam, false)))
        Role := if (MyTeam = AttackingTeam) then "ATTACKING" else "DEFENDING"
        ClassName := (Classes[ClassIndexOf(P)] or g1_class{}).Name

        case (Phase):
            g1_phase.ClassSelect =>
                Hud.SetTimer(FormatTime(PhaseEndsAt - Now))
                Hud.SetPhase("ROUND {RoundNumber}  -  {Role}  -  {Picked.Length}/{RoundPlayers.Length} READY")
                Hud.SetCapture(false, 0.0, 0)
                Hud.SetClass(ClassName)
            g1_phase.Live =>
                if (InOvertime?):
                    Hud.SetTimer("OT")
                    Hud.SetPhase("OVERTIME  -  {Role}")
                else:
                    Hud.SetTimer(FormatTime(TimeLeft))
                    Hud.SetPhase("ROUND {RoundNumber}  -  {Role}")
                Hud.SetCapture(true, Progress, CaptureState)
                Hud.SetClass(ClassName)
            _ =>
                Hud.SetPhase("ROUND {RoundNumber}")
                Hud.SetCapture(false, 0.0, 0)
                Hud.SetClass("")

    FormatTime(Seconds:float)<transacts>:string =
        Total := Ceil[Max(Seconds, 0.0)] or 0
        Minutes := Quotient[Total, 60] or 0
        Secs := Mod[Total, 60] or 0
        Pad := if (Secs < 10) then "0" else ""
        "{Minutes}:{Pad}{Secs}"
