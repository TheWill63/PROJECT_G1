# g1_hud.verse
# The on-screen HUD each player sees. One g1_player_hud per player.
#
#   Top center:   (YOUR TEAM 1)  ( 1:23 / ROUND 2 )  (2 ENEMY)     rounded panels
#                 alive players for each side ( O O O x x )
#                 zone bars: your capture (blue) and enemy capture (red) + status
#   Center:       big banner on a rounded panel ("ROUND WON", "STORM CLOSING", 3-2-1)
#   Bottom:       your class on a small rounded tag
#
# Rounded corners come from white rounded-rectangle textures in Content/G1_UI
# (source PNGs in the repo's assets/ui folder), tinted with any color.
# The match manager decides WHAT to show; this file decides HOW it looks.
# Text is only re-sent to the screen when it changes, which keeps things smooth.

using { /Fortnite.com/UI }
using { /UnrealEngine.com/Temporary/UI }
using { /Verse.org/Colors }
using { /Verse.org/Simulation }

# ---- Colors ----
G1Ally<public>:color = MakeColorFromHex("3D8BFFFF")      # your team (blue)
G1Enemy<public>:color = MakeColorFromHex("FF4757FF")     # enemy team (red)
G1Dark<public>:color = MakeColorFromHex("0E1116FF")      # panel background
G1Gold<public>:color = MakeColorFromHex("FFC83DFF")      # zone / highlights
G1Muted<public>:color = MakeColorFromHex("8A949EFF")     # idle

BarWidth<public>:float = 300.0
BarHeight<public>:float = 12.0

# A text line that only updates when its text actually changes.
g1_text := class:
    Widget:text_block
    var LastText:string = "~init~"
    Set(Text:string):void =
        if (Text <> LastText):
            set LastText = Text
            Widget.SetText(G1Msg(Text))

# A rounded bar whose fill width only updates when it changes noticeably.
g1_bar := class:
    Fill:texture_block
    var LastWidth:float = -10.0
    Set(Progress:float):void =
        Width := BarWidth * Progress
        if (Width < LastWidth - 1.0 or Width > LastWidth + 1.0):
            set LastWidth = Width
            Fill.SetDesiredSize(vector2{X := Width, Y := BarHeight})

g1_player_hud := class:
    Player:player

    # ---- Text widgets ----
    AllyNameW:text_block = text_block:
        DefaultTextColor := NamedColors.White
        DefaultTextSize := 14.0
        DefaultJustification := text_justification.Center
    AllyScoreW:text_block = text_block:
        DefaultTextColor := NamedColors.White
        DefaultTextSize := 34.0
        DefaultJustification := text_justification.Center
    EnemyNameW:text_block = text_block:
        DefaultTextColor := NamedColors.White
        DefaultTextSize := 14.0
        DefaultJustification := text_justification.Center
    EnemyScoreW:text_block = text_block:
        DefaultTextColor := NamedColors.White
        DefaultTextSize := 34.0
        DefaultJustification := text_justification.Center
    TimerW:text_block = text_block:
        DefaultTextColor := NamedColors.White
        DefaultTextSize := 32.0
        DefaultJustification := text_justification.Center
    RoundW:text_block = text_block:
        DefaultTextColor := G1Gold
        DefaultTextSize := 13.0
        DefaultJustification := text_justification.Center
    AllyPipsW:text_block = text_block:
        DefaultTextColor := G1Ally
        DefaultTextSize := 18.0
        DefaultJustification := text_justification.Center
        DefaultShadowOffset := option{vector2{X := 1.0, Y := 1.0}}
        DefaultShadowColor := NamedColors.Black
    EnemyPipsW:text_block = text_block:
        DefaultTextColor := G1Enemy
        DefaultTextSize := 18.0
        DefaultJustification := text_justification.Center
        DefaultShadowOffset := option{vector2{X := 1.0, Y := 1.0}}
        DefaultShadowColor := NamedColors.Black
    ZoneLabelW:text_block = text_block:
        DefaultTextColor := G1Gold
        DefaultTextSize := 16.0
        DefaultJustification := text_justification.Center
        DefaultShadowOffset := option{vector2{X := 1.0, Y := 1.0}}
        DefaultShadowColor := NamedColors.Black
    BannerW:text_block = text_block:
        DefaultTextColor := NamedColors.White
        DefaultTextSize := 56.0
        DefaultJustification := text_justification.Center
    SubBannerW:text_block = text_block:
        DefaultTextColor := NamedColors.LightGray
        DefaultTextSize := 22.0
        DefaultJustification := text_justification.Center
    ClassW:text_block = text_block:
        DefaultTextColor := NamedColors.White
        DefaultTextSize := 18.0
        DefaultJustification := text_justification.Center

    # ---- Rounded shapes ----
    AllyBox:texture_block = texture_block:
        DefaultImage := G1_UI.T_G1_Box
        DefaultTint := G1Ally
        DefaultDesiredSize := vector2{X := 140.0, Y := 64.0}
    TimerBox:texture_block = texture_block:
        DefaultImage := G1_UI.T_G1_Box
        DefaultTint := G1Dark
        DefaultDesiredSize := vector2{X := 150.0, Y := 64.0}
    EnemyBox:texture_block = texture_block:
        DefaultImage := G1_UI.T_G1_Box
        DefaultTint := G1Enemy
        DefaultDesiredSize := vector2{X := 140.0, Y := 64.0}
    AllyBarBack:texture_block = texture_block:
        DefaultImage := G1_UI.T_G1_Pill
        DefaultTint := G1Dark
        DefaultDesiredSize := vector2{X := BarWidth, Y := BarHeight}
    AllyBarFill:texture_block = texture_block:
        DefaultImage := G1_UI.T_G1_Pill
        DefaultTint := G1Ally
        DefaultDesiredSize := vector2{X := 0.0, Y := BarHeight}
    EnemyBarBack:texture_block = texture_block:
        DefaultImage := G1_UI.T_G1_Pill
        DefaultTint := G1Dark
        DefaultDesiredSize := vector2{X := BarWidth, Y := BarHeight}
    EnemyBarFill:texture_block = texture_block:
        DefaultImage := G1_UI.T_G1_Pill
        DefaultTint := G1Enemy
        DefaultDesiredSize := vector2{X := 0.0, Y := BarHeight}
    BannerBack:texture_block = texture_block:
        DefaultImage := G1_UI.T_G1_Banner
        DefaultTint := G1Dark
        DefaultDesiredSize := vector2{X := 620.0, Y := 130.0}
    ClassBack:texture_block = texture_block:
        DefaultImage := G1_UI.T_G1_Tag
        DefaultTint := G1Dark
        DefaultDesiredSize := vector2{X := 200.0, Y := 40.0}

    # Containers we show/hide.
    var ZoneGroup:?widget = false
    var BannerGroup:?widget = false
    var ClassGroup:?widget = false

    # Cached setters
    var Texts:[]g1_text = array{}
    var AllyBar:?g1_bar = false
    var EnemyBar:?g1_bar = false
    var ZoneShown:logic = true
    var BannerShown:logic = true
    var ClassShown:logic = true
    var LastZoneState:int = -1

    var MaybeCanvas:?canvas = false

    T(Index:int, Text:string):void =
        if (Line := Texts[Index]) { Line.Set(Text) }

    # Puts the HUD on the player's screen. Safe to call more than once.
    Show():void =
        if (MaybeCanvas?):
            return
        # Order matters: indexes used by T() below.
        set Texts = array:
            g1_text{Widget := AllyNameW}    # 0
            g1_text{Widget := AllyScoreW}   # 1
            g1_text{Widget := EnemyNameW}   # 2
            g1_text{Widget := EnemyScoreW}  # 3
            g1_text{Widget := TimerW}       # 4
            g1_text{Widget := RoundW}       # 5
            g1_text{Widget := AllyPipsW}    # 6
            g1_text{Widget := EnemyPipsW}   # 7
            g1_text{Widget := ZoneLabelW}   # 8
            g1_text{Widget := BannerW}      # 9
            g1_text{Widget := SubBannerW}   # 10
            g1_text{Widget := ClassW}       # 11
        set AllyBar = option{g1_bar{Fill := AllyBarFill}}
        set EnemyBar = option{g1_bar{Fill := EnemyBarFill}}

        AllyPanel := overlay:
            Slots := array:
                overlay_slot{Widget := AllyBox}
                overlay_slot:
                    Widget := stack_box:
                        Orientation := orientation.Vertical
                        Slots := array:
                            stack_box_slot{Widget := AllyNameW, HorizontalAlignment := horizontal_alignment.Center}
                            stack_box_slot{Widget := AllyScoreW, HorizontalAlignment := horizontal_alignment.Center}
                    HorizontalAlignment := horizontal_alignment.Center
                    VerticalAlignment := vertical_alignment.Center
        TimerPanel := overlay:
            Slots := array:
                overlay_slot{Widget := TimerBox}
                overlay_slot:
                    Widget := stack_box:
                        Orientation := orientation.Vertical
                        Slots := array:
                            stack_box_slot{Widget := TimerW, HorizontalAlignment := horizontal_alignment.Center}
                            stack_box_slot{Widget := RoundW, HorizontalAlignment := horizontal_alignment.Center}
                    HorizontalAlignment := horizontal_alignment.Center
                    VerticalAlignment := vertical_alignment.Center
        EnemyPanel := overlay:
            Slots := array:
                overlay_slot{Widget := EnemyBox}
                overlay_slot:
                    Widget := stack_box:
                        Orientation := orientation.Vertical
                        Slots := array:
                            stack_box_slot{Widget := EnemyNameW, HorizontalAlignment := horizontal_alignment.Center}
                            stack_box_slot{Widget := EnemyScoreW, HorizontalAlignment := horizontal_alignment.Center}
                    HorizontalAlignment := horizontal_alignment.Center
                    VerticalAlignment := vertical_alignment.Center
        ScoreRow := stack_box:
            Orientation := orientation.Horizontal
            Slots := array:
                stack_box_slot{Widget := AllyPanel}
                stack_box_slot{Widget := TimerPanel, Padding := margin{Left := 8.0, Right := 8.0}}
                stack_box_slot{Widget := EnemyPanel}
        PipsRow := stack_box:
            Orientation := orientation.Horizontal
            Slots := array:
                stack_box_slot{Widget := AllyPipsW, Padding := margin{Right := 100.0}}
                stack_box_slot{Widget := EnemyPipsW, Padding := margin{Left := 100.0}}
        AllyBarW := overlay:
            Slots := array:
                overlay_slot{Widget := AllyBarBack}
                overlay_slot{Widget := AllyBarFill, HorizontalAlignment := horizontal_alignment.Left}
        EnemyBarW := overlay:
            Slots := array:
                overlay_slot{Widget := EnemyBarBack}
                overlay_slot{Widget := EnemyBarFill, HorizontalAlignment := horizontal_alignment.Left}
        Zone := stack_box:
            Orientation := orientation.Vertical
            Slots := array:
                stack_box_slot{Widget := ZoneLabelW, HorizontalAlignment := horizontal_alignment.Center}
                stack_box_slot{Widget := AllyBarW, HorizontalAlignment := horizontal_alignment.Center, Padding := margin{Top := 4.0}}
                stack_box_slot{Widget := EnemyBarW, HorizontalAlignment := horizontal_alignment.Center, Padding := margin{Top := 4.0}}
        TopStack := stack_box:
            Orientation := orientation.Vertical
            Slots := array:
                stack_box_slot{Widget := ScoreRow, HorizontalAlignment := horizontal_alignment.Center}
                stack_box_slot{Widget := PipsRow, HorizontalAlignment := horizontal_alignment.Center, Padding := margin{Top := 4.0}}
                stack_box_slot{Widget := Zone, HorizontalAlignment := horizontal_alignment.Center, Padding := margin{Top := 8.0}}
        Banner := overlay:
            Slots := array:
                overlay_slot{Widget := BannerBack, HorizontalAlignment := horizontal_alignment.Center, VerticalAlignment := vertical_alignment.Center}
                overlay_slot:
                    Widget := stack_box:
                        Orientation := orientation.Vertical
                        Slots := array:
                            stack_box_slot{Widget := BannerW, HorizontalAlignment := horizontal_alignment.Center}
                            stack_box_slot{Widget := SubBannerW, HorizontalAlignment := horizontal_alignment.Center}
                    HorizontalAlignment := horizontal_alignment.Center
                    VerticalAlignment := vertical_alignment.Center
        ClassTag := overlay:
            Slots := array:
                overlay_slot{Widget := ClassBack}
                overlay_slot{Widget := ClassW, HorizontalAlignment := horizontal_alignment.Center, VerticalAlignment := vertical_alignment.Center}
        set ZoneGroup = option{Zone}
        set BannerGroup = option{Banner}
        set ClassGroup = option{ClassTag}

        NewCanvas := canvas:
            Slots := array:
                canvas_slot:
                    Widget := TopStack
                    Anchors := anchors{Minimum := vector2{X := 0.5, Y := 0.0}, Maximum := vector2{X := 0.5, Y := 0.0}}
                    Offsets := margin{Top := 20.0}
                    Alignment := vector2{X := 0.5, Y := 0.0}
                    SizeToContent := true
                canvas_slot:
                    Widget := Banner
                    Anchors := anchors{Minimum := vector2{X := 0.5, Y := 0.32}, Maximum := vector2{X := 0.5, Y := 0.32}}
                    Alignment := vector2{X := 0.5, Y := 0.5}
                    SizeToContent := true
                canvas_slot:
                    Widget := ClassTag
                    Anchors := anchors{Minimum := vector2{X := 0.5, Y := 1.0}, Maximum := vector2{X := 0.5, Y := 1.0}}
                    Offsets := margin{Top := -150.0}
                    Alignment := vector2{X := 0.5, Y := 1.0}
                    SizeToContent := true
        if (PlayerUI := GetPlayerUI[Player]):
            PlayerUI.AddWidget(NewCanvas)
            set MaybeCanvas = option{NewCanvas}
        SetZone(false, 0.0, 0.0, 0)
        ClearBanner()
        SetClass("")

    Hide():void =
        if (C := MaybeCanvas?, PlayerUI := GetPlayerUI[Player]):
            PlayerUI.RemoveWidget(C)
        set MaybeCanvas = false

    ShowGroup(Group:?widget, Shown:logic):void =
        if (W := Group?):
            if (Shown?):
                W.SetVisibility(widget_visibility.Visible)
            else:
                W.SetVisibility(widget_visibility.Collapsed)

    SetScores(AllyName:string, Ally:string, EnemyName:string, Enemy:string):void =
        T(0, AllyName)
        T(1, Ally)
        T(2, EnemyName)
        T(3, Enemy)
    SetTimer(Time:string, Round:string):void =
        T(4, Time)
        T(5, Round)
    SetPips(Ally:string, Enemy:string):void =
        T(6, Ally)
        T(7, Enemy)
    SetClass(Text:string):void =
        T(11, Text)
        Shown := logic{Text <> ""}
        if (Shown <> ClassShown):
            set ClassShown = Shown
            ShowGroup(ClassGroup, Shown)
    SetBanner(Title:string, Subtitle:string):void =
        T(9, Title)
        T(10, Subtitle)
        Shown := logic{Title <> "" or Subtitle <> ""}
        if (Shown <> BannerShown):
            set BannerShown = Shown
            ShowGroup(BannerGroup, Shown)
    ClearBanner():void = SetBanner("", "")

    # State: 0 nobody, 1 your team capturing, 2 enemy capturing, 3 contested.
    SetZone(Shown:logic, AllyProgress:float, EnemyProgress:float, State:int):void =
        if (Shown <> ZoneShown):
            set ZoneShown = Shown
            ShowGroup(ZoneGroup, Shown)
        if (not Shown?):
            return
        if (B := AllyBar?) { B.Set(AllyProgress) }
        if (B := EnemyBar?) { B.Set(EnemyProgress) }
        if (State <> LastZoneState):
            set LastZoneState = State
            NewColor := if (State = 1) then G1Ally else if (State = 2) then G1Enemy else if (State = 3) then G1Gold else G1Muted
            ZoneLabelW.SetTextColor(NewColor)
        AllyPct := Floor[AllyProgress * 100.0] or 0
        EnemyPct := Floor[EnemyProgress * 100.0] or 0
        Label := if (State = 1) then "CAPTURING  {AllyPct}%" else if (State = 2) then "ENEMY CAPTURING  {EnemyPct}%" else if (State = 3) then "CONTESTED" else "CAPTURE THE ZONE"
        T(8, Label)
