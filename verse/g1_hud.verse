# g1_hud.verse
# The on-screen HUD each player sees. One g1_player_hud per player.
#
#   Top center:     [ YOUR TEAM  2 ]  [ 1:23 ]  [ 1  ENEMY ]
#                   alive players for each side ( O O O x x )
#                   phase line ("ROUND 3 - ATTACKING", "PICK YOUR CLASS - 3/4 ready")
#                   capture bar + "CAPTURING 45%" (only during a round)
#   Center:         big banner ("ROUND WON", "HALFTIME", "ELIMINATED", 3-2-1 countdown)
#   Bottom center:  your class
#
# The match manager decides WHAT to show; this file decides HOW it looks.
# To restyle: change the colors/sizes below. Nothing else depends on them.
# Text is only re-sent to the screen when it changes, which keeps things smooth.

using { /Fortnite.com/UI }
using { /UnrealEngine.com/Temporary/UI }
using { /Verse.org/Colors }
using { /Verse.org/Simulation }

# ---- Colors ----
G1Ally<public>:color = MakeColorFromHex("4FA3FFFF")      # your team (blue)
G1Enemy<public>:color = MakeColorFromHex("FF4F5EFF")     # enemy team (red)
G1Dark<public>:color = MakeColorFromHex("101418FF")      # panel background
G1Gold<public>:color = MakeColorFromHex("FFC83DFF")      # capture progress
G1Muted<public>:color = MakeColorFromHex("8A949EFF")     # draining / idle

CaptureBarWidth<public>:float = 360.0

# A text line that only updates when its text actually changes.
g1_text := class:
    Widget:text_block
    var LastText:string = "~init~"
    Set(Text:string):void =
        if (Text <> LastText):
            set LastText = Text
            Widget.SetText(G1Msg(Text))

g1_player_hud := class:
    Player:player

    # ---- Widgets ----
    AllyScoreW:text_block = text_block:
        DefaultTextColor := NamedColors.White
        DefaultTextSize := 36.0
        DefaultJustification := text_justification.Center
        DefaultShadowOffset := option{vector2{X := 2.0, Y := 2.0}}
        DefaultShadowColor := NamedColors.Black
    EnemyScoreW:text_block = text_block:
        DefaultTextColor := NamedColors.White
        DefaultTextSize := 36.0
        DefaultJustification := text_justification.Center
        DefaultShadowOffset := option{vector2{X := 2.0, Y := 2.0}}
        DefaultShadowColor := NamedColors.Black
    TimerW:text_block = text_block:
        DefaultTextColor := NamedColors.White
        DefaultTextSize := 36.0
        DefaultJustification := text_justification.Center
        DefaultShadowOffset := option{vector2{X := 2.0, Y := 2.0}}
        DefaultShadowColor := NamedColors.Black
    AllyPipsW:text_block = text_block:
        DefaultTextColor := G1Ally
        DefaultTextSize := 20.0
        DefaultJustification := text_justification.Center
        DefaultShadowOffset := option{vector2{X := 2.0, Y := 2.0}}
        DefaultShadowColor := NamedColors.Black
    EnemyPipsW:text_block = text_block:
        DefaultTextColor := G1Enemy
        DefaultTextSize := 20.0
        DefaultJustification := text_justification.Center
        DefaultShadowOffset := option{vector2{X := 2.0, Y := 2.0}}
        DefaultShadowColor := NamedColors.Black
    PhaseW:text_block = text_block:
        DefaultTextColor := NamedColors.White
        DefaultTextSize := 20.0
        DefaultJustification := text_justification.Center
        DefaultShadowOffset := option{vector2{X := 2.0, Y := 2.0}}
        DefaultShadowColor := NamedColors.Black
    CaptureLabelW:text_block = text_block:
        DefaultTextColor := G1Gold
        DefaultTextSize := 18.0
        DefaultJustification := text_justification.Center
        DefaultShadowOffset := option{vector2{X := 2.0, Y := 2.0}}
        DefaultShadowColor := NamedColors.Black
    BannerW:text_block = text_block:
        DefaultTextColor := NamedColors.White
        DefaultTextSize := 64.0
        DefaultJustification := text_justification.Center
        DefaultShadowOffset := option{vector2{X := 2.0, Y := 2.0}}
        DefaultShadowColor := NamedColors.Black
    SubBannerW:text_block = text_block:
        DefaultTextColor := NamedColors.LightGray
        DefaultTextSize := 26.0
        DefaultJustification := text_justification.Center
        DefaultShadowOffset := option{vector2{X := 2.0, Y := 2.0}}
        DefaultShadowColor := NamedColors.Black
    ClassW:text_block = text_block:
        DefaultTextColor := NamedColors.White
        DefaultTextSize := 20.0
        DefaultJustification := text_justification.Center
        DefaultShadowOffset := option{vector2{X := 2.0, Y := 2.0}}
        DefaultShadowColor := NamedColors.Black

    CaptureFill:color_block = color_block:
        DefaultColor := G1Gold
        DefaultDesiredSize := vector2{X := 0.0, Y := 12.0}
    CaptureBack:color_block = color_block:
        DefaultColor := G1Dark
        DefaultOpacity := 0.7
        DefaultDesiredSize := vector2{X := CaptureBarWidth, Y := 12.0}

    # Cached setters
    var AllyScore:?g1_text = false
    var EnemyScore:?g1_text = false
    var Timer:?g1_text = false
    var AllyPips:?g1_text = false
    var EnemyPips:?g1_text = false
    var Phase:?g1_text = false
    var CaptureLabel:?g1_text = false
    var Banner:?g1_text = false
    var SubBanner:?g1_text = false
    var ClassLine:?g1_text = false
    var LastFill:float = -1.0
    var LastCaptureColor:int = -1
    var CaptureShown:logic = true

    var MaybeCanvas:?canvas = false

    ScoreBox(Text:text_block, Color:color, Width:float):overlay =
        overlay:
            Slots := array:
                overlay_slot:
                    Widget := color_block{DefaultColor := Color, DefaultOpacity := 0.85, DefaultDesiredSize := vector2{X := Width, Y := 56.0}}
                overlay_slot{Widget := Text, HorizontalAlignment := horizontal_alignment.Center, VerticalAlignment := vertical_alignment.Center}

    # Puts the HUD on the player's screen. Safe to call more than once.
    Show():void =
        if (MaybeCanvas?):
            return
        set AllyScore = option{g1_text{Widget := AllyScoreW}}
        set EnemyScore = option{g1_text{Widget := EnemyScoreW}}
        set Timer = option{g1_text{Widget := TimerW}}
        set AllyPips = option{g1_text{Widget := AllyPipsW}}
        set EnemyPips = option{g1_text{Widget := EnemyPipsW}}
        set Phase = option{g1_text{Widget := PhaseW}}
        set CaptureLabel = option{g1_text{Widget := CaptureLabelW}}
        set Banner = option{g1_text{Widget := BannerW}}
        set SubBanner = option{g1_text{Widget := SubBannerW}}
        set ClassLine = option{g1_text{Widget := ClassW}}

        ScoreRow := stack_box:
            Orientation := orientation.Horizontal
            Slots := array:
                stack_box_slot{Widget := ScoreBox(AllyScoreW, G1Ally, 150.0)}
                stack_box_slot{Widget := ScoreBox(TimerW, G1Dark, 150.0), Padding := margin{Left := 6.0, Right := 6.0}}
                stack_box_slot{Widget := ScoreBox(EnemyScoreW, G1Enemy, 150.0)}
        PipsRow := stack_box:
            Orientation := orientation.Horizontal
            Slots := array:
                stack_box_slot{Widget := AllyPipsW, Padding := margin{Right := 90.0}}
                stack_box_slot{Widget := EnemyPipsW, Padding := margin{Left := 90.0}}
        CaptureBar := overlay:
            Slots := array:
                overlay_slot{Widget := CaptureBack}
                overlay_slot{Widget := CaptureFill, HorizontalAlignment := horizontal_alignment.Left}
        TopStack := stack_box:
            Orientation := orientation.Vertical
            Slots := array:
                stack_box_slot{Widget := ScoreRow, HorizontalAlignment := horizontal_alignment.Center}
                stack_box_slot{Widget := PipsRow, HorizontalAlignment := horizontal_alignment.Center, Padding := margin{Top := 4.0}}
                stack_box_slot{Widget := PhaseW, HorizontalAlignment := horizontal_alignment.Center, Padding := margin{Top := 2.0}}
                stack_box_slot{Widget := CaptureBar, HorizontalAlignment := horizontal_alignment.Center, Padding := margin{Top := 10.0}}
                stack_box_slot{Widget := CaptureLabelW, HorizontalAlignment := horizontal_alignment.Center, Padding := margin{Top := 2.0}}
        BannerStack := stack_box:
            Orientation := orientation.Vertical
            Slots := array:
                stack_box_slot{Widget := BannerW, HorizontalAlignment := horizontal_alignment.Center}
                stack_box_slot{Widget := SubBannerW, HorizontalAlignment := horizontal_alignment.Center}
        NewCanvas := canvas:
            Slots := array:
                canvas_slot:
                    Widget := TopStack
                    Anchors := anchors{Minimum := vector2{X := 0.5, Y := 0.0}, Maximum := vector2{X := 0.5, Y := 0.0}}
                    Offsets := margin{Top := 24.0}
                    Alignment := vector2{X := 0.5, Y := 0.0}
                    SizeToContent := true
                canvas_slot:
                    Widget := BannerStack
                    Anchors := anchors{Minimum := vector2{X := 0.5, Y := 0.33}, Maximum := vector2{X := 0.5, Y := 0.33}}
                    Alignment := vector2{X := 0.5, Y := 0.5}
                    SizeToContent := true
                canvas_slot:
                    Widget := ClassW
                    Anchors := anchors{Minimum := vector2{X := 0.5, Y := 1.0}, Maximum := vector2{X := 0.5, Y := 1.0}}
                    Offsets := margin{Top := -150.0}
                    Alignment := vector2{X := 0.5, Y := 1.0}
                    SizeToContent := true
        if (PlayerUI := GetPlayerUI[Player]):
            PlayerUI.AddWidget(NewCanvas)
            set MaybeCanvas = option{NewCanvas}
        SetCapture(false, 0.0, 0)

    Hide():void =
        if (C := MaybeCanvas?, PlayerUI := GetPlayerUI[Player]):
            PlayerUI.RemoveWidget(C)
        set MaybeCanvas = false

    SetScores(Ally:string, Enemy:string):void =
        if (T := AllyScore?) { T.Set(Ally) }
        if (T := EnemyScore?) { T.Set(Enemy) }
    SetTimer(Text:string):void = if (T := Timer?) { T.Set(Text) }
    SetPips(Ally:string, Enemy:string):void =
        if (T := AllyPips?) { T.Set(Ally) }
        if (T := EnemyPips?) { T.Set(Enemy) }
    SetPhase(Text:string):void = if (T := Phase?) { T.Set(Text) }
    SetClass(Text:string):void = if (T := ClassLine?) { T.Set(Text) }
    SetBanner(Title:string, Subtitle:string):void =
        if (T := Banner?) { T.Set(Title) }
        if (T := SubBanner?) { T.Set(Subtitle) }
    ClearBanner():void = SetBanner("", "")

    # Shown = bar visible. Progress 0.0-1.0. State: 0 idle/draining, 1 capturing, 2 contested.
    SetCapture(Shown:logic, Progress:float, State:int):void =
        if (Shown <> CaptureShown):
            set CaptureShown = Shown
            Vis := if (Shown?) then widget_visibility.Visible else widget_visibility.Collapsed
            CaptureBack.SetVisibility(Vis)
            CaptureFill.SetVisibility(Vis)
            CaptureLabelW.SetVisibility(Vis)
        if (not Shown?):
            return
        Width := CaptureBarWidth * Progress
        if (Width < LastFill - 1.0 or Width > LastFill + 1.0):
            set LastFill = Width
            CaptureFill.SetDesiredSize(vector2{X := Width, Y := 12.0})
        if (State <> LastCaptureColor):
            set LastCaptureColor = State
            NewColor := if (State = 2) then G1Enemy else if (State = 1) then G1Gold else G1Muted
            CaptureFill.SetColor(NewColor)
            CaptureLabelW.SetTextColor(NewColor)
        Percent := Floor[Progress * 100.0] or 0
        Label := if (State = 2) then "CONTESTED  {Percent}%" else if (State = 1) then "CAPTURING  {Percent}%" else "ZONE  {Percent}%"
        if (T := CaptureLabel?) { T.Set(Label) }
