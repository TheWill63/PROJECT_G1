# g1_match_manager.verse
# The brain of the game. Place ONE of these devices in the level and fill in its settings.
#
# The match goes like this:
#   1. LOBBY        Everyone waits in the lobby. When enough players are in, a countdown starts.
#   2. MATCH START  Teams get balanced, a map is picked, score is 0-0. Best of 5 by default.
#   3. CLASS PICK   Every round: each team is teleported into its spawn (behind barriers) and
#                   the class menu opens. 15 seconds, or a quick 3-2-1 once everyone has picked.
#                   Teams swap spawn sides every round.
#   4. ROUND        Barriers drop, everyone gets their class kit. 1 life each.
#                   BOTH teams race to capture the zone in the middle.
#                   Only one team in the zone: that team captures. Enemies in the zone too: capture pauses.
#                   After 20 s the storm starts closing in on the zone.
#                   A team wins the round by capturing the zone or eliminating the whole other team.
#                   If time runs out: the team with more capture progress wins
#                   (tie: more players alive; still tied: sudden death until something changes).
#   5. ROUND END    Show who won, add a point, play the win/lose sounds.
#   6. Repeat 3-5 until a team has RoundsToWin (3 = best of 5). Then back to the lobby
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

    # Items EVERY player gets each round after their class kit (e.g. a Pickaxe granter).
    # Set these granters' "On Grant Action" to "Keep All".
    @editable
    CommonLoadout:[]item_granter_device = array{}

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

    # ---- Match rules ----
    # Round wins needed to win the match. 3 = best of 5.
    @editable
    RoundsToWin:int = 3

    # Class pick time at the start of every round. Drops to 3-2-1 once everyone has picked.
    @editable
    ClassSelectSeconds:float = 15.0

    @editable
    RoundSeconds:float = 120.0

    # When the storm starts closing (only used for the on-screen warning and sound;
    # the storm itself is set up in each map's Basic Storm Controller).
    @editable
    StormHoldSeconds:float = 20.0

    @editable
    RoundEndSeconds:float = 5.0

    @editable
    MatchEndSeconds:float = 10.0

    # ---- Capture rules ----
    # Seconds to capture with 1, 2, and 3+ teammates in the zone.
    @editable
    CaptureSeconds1:float = 10.0
    @editable
    CaptureSeconds2:float = 8.0
    @editable
    CaptureSeconds3:float = 7.0

    # How fast a team's progress drains while none of them are in the zone (0.01 = 1% per second).
    @editable
    DrainPerSecond:float = 0.01

    # ---- Teams ----
    @editable
    TeamNames:[]string = array{"BLUE", "RED"}

    # ---- Sounds (optional) ----
    # Place Audio Player devices, pick a sound in each, and set them so only the
    # instigating player hears them (the game plays each sound for the right players).
    @editable
    CountdownSound:audio_player_device = audio_player_device{}   # each 3-2-1 tick
    @editable
    RoundStartSound:audio_player_device = audio_player_device{}  # "GO!"
    @editable
    RoundWinSound:audio_player_device = audio_player_device{}
    @editable
    RoundLoseSound:audio_player_device = audio_player_device{}
    @editable
    MatchWinSound:audio_player_device = audio_player_device{}
    @editable
    MatchLoseSound:audio_player_device = audio_player_device{}
    @editable
    EliminatedSound:audio_player_device = audio_player_device{}  # you got eliminated
    @editable
    StormSound:audio_player_device = audio_player_device{}       # storm starts closing
    @editable
    EnemyCaptureSound:audio_player_device = audio_player_device{} # warning: the enemy is close to capturing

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
    var RoundNumber:int = 0
    var MapIndex:int = 0
    var MatchCount:int = 0
    var RoundPlayers:[]player = array{} # players who started this round on a team
    var Dead:[]player = array{}         # players eliminated this round
    var Picked:[]player = array{}       # players who picked (or confirmed) a class this round
    var Placed:[]player = array{}       # players teleported to their side this round
    var Progress:[]float = array{0.0, 0.0} # capture progress per team, 0.0 to 1.0
    var Capturing:int = -1              # team capturing right now, -1 nobody, 2 contested
    var TimeLeft:float = 0.0
    var SuddenDeath:logic = false
    var PhaseEndsAt:float = 0.0
    var ForceStart:logic = false
    var RoundOver:event() = event(){}

    # ======================= STARTUP =======================
    OnBegin<override>()<suspends>:void =
        # Side spawn pads are only teleport markers: never let Fortnite spawn people there.
        for (M : Maps):
            for (S : M.SideASpawns) { S.Disable() }
            for (S : M.SideBSpawns) { S.Disable() }
            for (B : M.SideABarriers) { B.Disable() }
            for (B : M.SideBBarriers) { B.Disable() }
            SetZoneVisible(M, false)
            M.Storm.DestroyStorm()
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
        set RoundNumber = 0
        SetBannerForAll("MATCH START", "First to {RoundsToWin} rounds wins")
        Sleep(2.0)

        loop:
            set RoundNumber += 1
            Winner := RunRound()
            if (set Score[Winner] = (Score[Winner] or 0) + 1) {}
            if ((Score[Winner] or 0) >= RoundsToWin):
                ShowMatchEnd(Winner)
                break
            Sleep(RoundEndSeconds)
            ClearBannerForAll()

        if (EndGameAfterMatch?):
            Winners := for (P : GetPlayspace().GetPlayers(), TeamIndexOf[P] = WinnerOfMatch()) { P }
            if (FirstWinner := Winners[0]):
                EndGame.Activate(FirstWinner)
                return
        SendEveryoneToLobby()

    WinnerOfMatch()<transacts>:int =
        if ((Score[1] or 0) > (Score[0] or 0)) then 1 else 0

    # Which spawn side a team uses this round: 0 = side A, 1 = side B. Swaps every round.
    SideOf(Team:int)<transacts>:int =
        if (Mod[RoundNumber, 2] = 1) then Team else 1 - Team

    # Returns the index (0 or 1) of the team that won the round.
    RunRound()<suspends>:int =
        Map := Maps[MapIndex] or Maps[0] or g1_map{}
        set RoundOver = event(){}

        # ---------- CLASS PICK ----------
        set Phase = g1_phase.ClassSelect
        set Dead = array{}
        set Placed = array{}
        set Picked = array{}
        set Progress = array{0.0, 0.0}
        set Capturing = -1
        set SuddenDeath = false
        set Warned75 = array{false, false}
        set LastAliveWarned = array{}
        SpectatorCamera.RemoveFromAll()
        SetBannerForAll("PICK YOUR CLASS", "Round {RoundNumber}")
        for (B : Map.SideABarriers) { B.Enable() }
        for (B : Map.SideBBarriers) { B.Enable() }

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
                PlayForAll(CountdownSound)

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
            Map.ZoneMarker.ActivateObjectivePulse(P)
        for (B : Map.SideABarriers) { B.Disable() }
        for (B : Map.SideBBarriers) { B.Disable() }
        SetZoneVisible(Map, true)
        Map.Storm.GenerateStorm()
        SetBannerForAll("GO!", "Capture the zone")
        PlayForAll(RoundStartSound)
        spawn{ ClearBannerAfter(1.5) }

        # ---------- LIVE ----------
        var Winner:int = 0
        var Reason:string = ""
        var LastTime:float = GetSimulationElapsedTime()
        var StormWarned:logic = false
        loop:
            Sleep(0.1)
            Now := GetSimulationElapsedTime()
            Dt := Now - LastTime
            set LastTime = Now

            Total0 := CountOnTeam(0, false)
            Total1 := CountOnTeam(1, false)
            Alive0 := CountOnTeam(0, true)
            Alive1 := CountOnTeam(1, true)

            # Elimination wins (skipped when a team is empty, so you can test alone).
            if (Total0 > 0 and Alive0 = 0 and Total1 > 0 and Alive1 = 0):
                # Both wiped at once (storm): more capture progress wins.
                set Winner = if ((Progress[1] or 0.0) > (Progress[0] or 0.0)) then 1 else 0
                set Reason = "Both teams eliminated"
                break
            if (Total0 > 0 and Alive0 = 0):
                set Winner = 1
                set Reason = "Team eliminated"
                break
            if (Total1 > 0 and Alive1 = 0):
                set Winner = 0
                set Reason = "Team eliminated"
                break

            # Capture: only one team in the zone captures; both in the zone pauses.
            In0 := CountInZone(Map, 0)
            In1 := CountInZone(Map, 1)
            set Capturing = if (In0 > 0 and In1 > 0) then 2 else if (In0 > 0) then 0 else if (In1 > 0) then 1 else -1
            for (Team := 0..1):
                Old := Progress[Team] or 0.0
                InZone := if (Team = 0) then In0 else In1
                var NewValue:float = Old # contested: paused
                if (Capturing = Team):
                    CapSeconds := if (InZone >= 3) then CaptureSeconds3 else if (InZone = 2) then CaptureSeconds2 else CaptureSeconds1
                    set NewValue = Min(1.0, Old + Dt / Max(CapSeconds, 0.1))
                else if (InZone = 0):
                    set NewValue = Max(0.0, Old - DrainPerSecond * Dt)
                if (set Progress[Team] = NewValue) {}
            Callouts()
            if ((Progress[0] or 0.0) >= 1.0):
                set Winner = 0
                set Reason = "Zone captured"
                break
            if ((Progress[1] or 0.0) >= 1.0):
                set Winner = 1
                set Reason = "Zone captured"
                break

            # Storm warning.
            if (not StormWarned?, RoundSeconds - TimeLeft >= StormHoldSeconds):
                set StormWarned = true
                SetBannerForAll("STORM CLOSING", "Get to the zone")
                PlayForAll(StormSound)
                spawn{ ClearBannerAfter(2.0) }

            # Timer: more progress wins, then more players alive, else sudden death.
            set TimeLeft = Max(0.0, TimeLeft - Dt)
            if (TimeLeft <= 0.0):
                P0 := Progress[0] or 0.0
                P1 := Progress[1] or 0.0
                if (P0 > P1 + 0.005):
                    set Winner = 0
                    set Reason = "More zone control"
                    break
                if (P1 > P0 + 0.005):
                    set Winner = 1
                    set Reason = "More zone control"
                    break
                if (Alive0 > Alive1):
                    set Winner = 0
                    set Reason = "More players alive"
                    break
                if (Alive1 > Alive0):
                    set Winner = 1
                    set Reason = "More players alive"
                    break
                if (not SuddenDeath?):
                    set SuddenDeath = true
                    SetBannerForAll("SUDDEN DEATH", "Next capture or elimination wins")
                    spawn{ ClearBannerAfter(2.0) }

        # ---------- ROUND OVER ----------
        set Phase = g1_phase.RoundEnd
        RoundOver.Signal()
        Map.Storm.DestroyStorm()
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
            if (MyTeam = Winner):
                State.Hud.SetBanner("ROUND WON", Reason)
                RoundWinSound.Play(P)
            else if (MyTeam < 0):
                State.Hud.SetBanner("{TeamName(Winner)} WINS THE ROUND", Reason)
            else:
                State.Hud.SetBanner("ROUND LOST", Reason)
                RoundLoseSound.Play(P)
        Winner

    # One-time callouts during a round: a team close to capturing, and the last player alive.
    var Warned75:[]logic = array{false, false}
    var LastAliveWarned:[]player = array{}

    Callouts():void =
        for (Team := 0..1, Value := Progress[Team], Value >= 0.75, Warned := Warned75[Team], not Warned?):
            if (set Warned75[Team] = true) {}
            for (P -> State : States, MyTeam := TeamIndexOf[P]):
                if (MyTeam = Team):
                    State.Hud.SetBanner("ALMOST THERE", "Your team has 75% of the zone")
                else:
                    State.Hud.SetBanner("ENEMY AT 75%", "Get in the zone to stop them!")
                    EnemyCaptureSound.Play(P)
            spawn{ ClearBannerAfter(2.0) }
        for (Team := 0..1, CountOnTeam(Team, true) = 1, CountOnTeam(Team, false) > 1):
            for (P : RoundPlayers, TeamIndexOf[P] = Team, IsAlive[P], not LastAliveWarned.Find[P], State := States[P]):
                set LastAliveWarned += array{P}
                State.Hud.SetBanner("LAST ONE STANDING", "It's all on you")
                spawn{ ClearPlayerBannerAfter(State, 2.5) }

    ShowMatchEnd(Winner:int)<suspends>:void =
        set Phase = g1_phase.MatchEnd
        Sleep(RoundEndSeconds)
        for (P -> State : States):
            MyTeam := TeamIndexOf[P] or -1
            ScoreLine := "{TeamName(0)} {Score[0] or 0} - {Score[1] or 0} {TeamName(1)}"
            if (MyTeam = Winner):
                State.Hud.SetBanner("VICTORY", ScoreLine)
                MatchWinSound.Play(P)
            else if (MyTeam < 0):
                State.Hud.SetBanner("{TeamName(Winner)} WINS", ScoreLine)
            else:
                State.Hud.SetBanner("DEFEAT", ScoreLine)
                MatchLoseSound.Play(P)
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
                    EliminatedSound.Play(P)
                    if (State := States[P]):
                        State.Hud.SetBanner("ELIMINATED", "You'll be back next round")
                        spawn{ ClearPlayerBannerAfter(State, 3.0) }

    ClearPlayerBannerAfter(State:g1_player_state, Seconds:float)<suspends>:void =
        Sleep(Seconds)
        if (Phase = g1_phase.Live) { State.Hud.ClearBanner() }

    AllPicked()<transacts><decides>:void =
        NotPicked := for (P : RoundPlayers, not Picked.Find[P]) { P }
        NotPicked.Length = 0

    PlayForAll(Sound:audio_player_device):void =
        for (P : GetPlayspace().GetPlayers()) { Sound.Play(P) }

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
    # Teleports a player to a free pad on their team's side this round
    # (or respawns them there if they are dead).
    PlaceAtSideSpawn(P:player, Map:g1_map):void =
        if (Placed.Find[P]):
            return
        Team := TeamIndexOf[P] or -1
        if (Team < 0):
            return
        Pads := if (SideOf(Team) = 0) then Map.SideASpawns else Map.SideBSpawns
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
        for (G : CommonLoadout) { G.GrantItem(P) }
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
            Hud.SetScores("", "-", "", "-")
            if (PhaseEndsAt > 0.0):
                Hud.SetTimer(FormatTime(PhaseEndsAt - Now), "STARTING")
            else:
                Hud.SetTimer("--:--", "WAITING {Count}/{MinPlayersToStart}")
            Hud.SetPips("", "")
            Hud.SetZone(false, 0.0, 0.0, 0)
            Hud.SetClass("")
            return

        MyTeam := TeamIndexOf[P] or 0
        EnemyTeam := 1 - MyTeam
        Hud.SetScores(TeamName(MyTeam), "{Score[MyTeam] or 0}", TeamName(EnemyTeam), "{Score[EnemyTeam] or 0}")
        Hud.SetPips(Pips(CountOnTeam(MyTeam, true), CountOnTeam(MyTeam, false)), Pips(CountOnTeam(EnemyTeam, true), CountOnTeam(EnemyTeam, false)))
        ClassName := (Classes[ClassIndexOf(P)] or g1_class{}).Name

        case (Phase):
            g1_phase.ClassSelect =>
                Hud.SetTimer(FormatTime(PhaseEndsAt - Now), "PICK CLASS  {Picked.Length}/{RoundPlayers.Length}")
                Hud.SetZone(false, 0.0, 0.0, 0)
                Hud.SetClass(ClassName)
            g1_phase.Live =>
                if (SuddenDeath?):
                    Hud.SetTimer("SD", "SUDDEN DEATH")
                else:
                    Hud.SetTimer(FormatTime(TimeLeft), "ROUND {RoundNumber}")
                ZoneState := if (Capturing = 2) then 3 else if (Capturing = MyTeam) then 1 else if (Capturing = EnemyTeam) then 2 else 0
                Hud.SetZone(true, Progress[MyTeam] or 0.0, Progress[EnemyTeam] or 0.0, ZoneState)
                Hud.SetClass(ClassName)
            _ =>
                Hud.SetTimer("0:00", "ROUND {RoundNumber}")
                Hud.SetZone(false, 0.0, 0.0, 0)
                Hud.SetClass("")

    FormatTime(Seconds:float)<transacts>:string =
        Total := Ceil[Max(Seconds, 0.0)] or 0
        Minutes := Quotient[Total, 60] or 0
        Secs := Mod[Total, 60] or 0
        Pad := if (Secs < 10) then "0" else ""
        "{Minutes}:{Pad}{Secs}"
