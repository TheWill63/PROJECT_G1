# g1_hud.verse
# The on-screen HUD each player sees. One g1_player_hud per player.
#
#   Top center:    team score ("BLUE 2 - 1 RED"), phase + timer, your side and players alive
#   Under that:    capture progress (only during a round)
#   Center:        big banner ("ATTACKERS WIN", "HALFTIME", "ELIMINATED")
#   Bottom left:   your 3 abilities and their cooldowns
#
# The match manager (g1_match_manager.verse) decides WHAT to show. This file only decides HOW it looks.
# Want a different look? Change the sizes, colors and positions below. Nothing else depends on them.

using { /Fortnite.com/UI }
using { /UnrealEngine.com/Temporary/UI }
using { /Verse.org/Colors }
using { /Verse.org/Simulation }

g1_player_hud := class:
    Player:player

    # The widgets. Each is a text line we change with SetText.
    ScoreText:text_block = text_block:
        DefaultTextColor := NamedColors.White
        DefaultTextSize := 34.0
        DefaultJustification := text_justification.Center
        DefaultShadowOffset := option{vector2{X := 2.0, Y := 2.0}}
        DefaultShadowColor := NamedColors.Black

    PhaseText:text_block = text_block:
        DefaultTextColor := NamedColors.White
        DefaultTextSize := 24.0
        DefaultJustification := text_justification.Center
        DefaultShadowOffset := option{vector2{X := 2.0, Y := 2.0}}
        DefaultShadowColor := NamedColors.Black

    SideText:text_block = text_block:
        DefaultTextColor := NamedColors.LightGray
        DefaultTextSize := 20.0
        DefaultJustification := text_justification.Center
        DefaultShadowOffset := option{vector2{X := 2.0, Y := 2.0}}
        DefaultShadowColor := NamedColors.Black

    CaptureText:text_block = text_block:
        DefaultTextColor := NamedColors.Gold
        DefaultTextSize := 22.0
        DefaultJustification := text_justification.Center
        DefaultShadowOffset := option{vector2{X := 2.0, Y := 2.0}}
        DefaultShadowColor := NamedColors.Black

    BannerText:text_block = text_block:
        DefaultTextColor := NamedColors.White
        DefaultTextSize := 56.0
        DefaultJustification := text_justification.Center
        DefaultShadowOffset := option{vector2{X := 3.0, Y := 3.0}}
        DefaultShadowColor := NamedColors.Black

    SubBannerText:text_block = text_block:
        DefaultTextColor := NamedColors.LightGray
        DefaultTextSize := 26.0
        DefaultJustification := text_justification.Center
        DefaultShadowOffset := option{vector2{X := 2.0, Y := 2.0}}
        DefaultShadowColor := NamedColors.Black

    AbilityText:text_block = text_block:
        DefaultTextColor := NamedColors.White
        DefaultTextSize := 20.0
        DefaultJustification := text_justification.Left
        DefaultShadowOffset := option{vector2{X := 2.0, Y := 2.0}}
        DefaultShadowColor := NamedColors.Black

    var MaybeCanvas:?canvas = false

    # Puts the HUD on the player's screen. Safe to call more than once.
    Show():void =
        if (MaybeCanvas?):
            return
        TopStack := stack_box:
            Orientation := orientation.Vertical
            Slots := array:
                stack_box_slot{Widget := ScoreText, HorizontalAlignment := horizontal_alignment.Center}
                stack_box_slot{Widget := PhaseText, HorizontalAlignment := horizontal_alignment.Center}
                stack_box_slot{Widget := SideText, HorizontalAlignment := horizontal_alignment.Center}
                stack_box_slot{Widget := CaptureText, HorizontalAlignment := horizontal_alignment.Center, Padding := margin{Top := 6.0}}
        BannerStack := stack_box:
            Orientation := orientation.Vertical
            Slots := array:
                stack_box_slot{Widget := BannerText, HorizontalAlignment := horizontal_alignment.Center}
                stack_box_slot{Widget := SubBannerText, HorizontalAlignment := horizontal_alignment.Center}
        NewCanvas := canvas:
            Slots := array:
                # Top center
                canvas_slot:
                    Widget := TopStack
                    Anchors := anchors{Minimum := vector2{X := 0.5, Y := 0.0}, Maximum := vector2{X := 0.5, Y := 0.0}}
                    Offsets := margin{Top := 30.0}
                    Alignment := vector2{X := 0.5, Y := 0.0}
                    SizeToContent := true
                # Center, a bit above the crosshair
                canvas_slot:
                    Widget := BannerStack
                    Anchors := anchors{Minimum := vector2{X := 0.5, Y := 0.35}, Maximum := vector2{X := 0.5, Y := 0.35}}
                    Alignment := vector2{X := 0.5, Y := 0.5}
                    SizeToContent := true
                # Bottom left, above the health bar area
                canvas_slot:
                    Widget := AbilityText
                    Anchors := anchors{Minimum := vector2{X := 0.0, Y := 1.0}, Maximum := vector2{X := 0.0, Y := 1.0}}
                    Offsets := margin{Left := 40.0, Top := -220.0}
                    Alignment := vector2{X := 0.0, Y := 1.0}
                    SizeToContent := true
        if (PlayerUI := GetPlayerUI[Player]):
            PlayerUI.AddWidget(NewCanvas)
            set MaybeCanvas = option{NewCanvas}

    Hide():void =
        if (C := MaybeCanvas?, PlayerUI := GetPlayerUI[Player]):
            PlayerUI.RemoveWidget(C)
        set MaybeCanvas = false

    SetScore(Text:string):void = ScoreText.SetText(G1Msg(Text))
    SetPhase(Text:string):void = PhaseText.SetText(G1Msg(Text))
    SetSide(Text:string):void = SideText.SetText(G1Msg(Text))
    SetCapture(Text:string):void = CaptureText.SetText(G1Msg(Text))
    SetAbilities(Text:string):void = AbilityText.SetText(G1Msg(Text))
    SetBanner(Title:string, Subtitle:string):void =
        BannerText.SetText(G1Msg(Title))
        SubBannerText.SetText(G1Msg(Subtitle))
    ClearBanner():void = SetBanner("", "")
