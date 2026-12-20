; Battle transition and the command menu. Included from the story bank.

EncounterReveal:
	.db 0, 1, 1, 2, 3, 4, 5, 7, 8, 10, 11, 12, 13, 14, 14, 15

BattleVBlank:
	php
	sep #$20
	.accu 8
	lda battle
	cmp #2
	beq VWhirlpool
	cmp #BATTLE_SCRIPT_FADE
	beq VOut
	stz $420c
	jsr SendBattleOam
	lda.l wood_id
	beq BattleNoWildBg
	jsl WoodMeltVBlank
	lda.l wood_dirty
	beq BattleWildMapReady
	jsl WoodBgDraw
BattleWildMapReady:
	jsl WoodBattlePalettes
	jsl WoodMenuPalHdma
BattleNoWildBg:
	lda battle
	cmp #5
	beq VOut
	cmp #6
	beq VIn
	jsr MaybePaint
	.accu 8
	lda #$0f
	plp
	rtl
VOut:
	jsr FadeDown
	.accu 8
	plp
	rtl
VIn:
	jsr MaybePaint
	rep #$30
	.accu 16
	.index 16
	lda battle_time
	and #$000f
	tax
	sep #$20
	.accu 8
	lda.l EncounterReveal,x
	.accu 8
	plp
	rtl
VWhirlpool:
	jsr EncounterWhirlpool
	.accu 8
	plp
	rtl

BattleBright:
	php
	sep #$20
	.accu 8
	jsr FadeUp
	.accu 8
	plp
	rtl

FadeUp:
	.accu 8
	lda battle_time
	cmp #15
	bcc FadeUpHave
	lda #15
FadeUpHave:
	rts

FadeDown:
	.accu 8
	lda battle_time
	cmp #15
	bcc FadeSub
	lda #$00
	rts
FadeSub:
	sta $000e
	lda #15
	sec
	sbc $000e
	rts

; HDMA channels 1 and 2 change the Mode 7 matrix every scanline.
; Channel 0 remains available for the normal VRAM and OAM transfers.
EncounterWhirlpool:
	stz $420c
	rep #$30
	.accu 16
	.index 16
	lda battle_time
	and #$00ff
	cmp #WhirlpoolFrames
	bcc WhirlpoolStep
	lda #WhirlpoolFrames-1
WhirlpoolStep:
	asl a
	asl a
	tax
	lda #$1b03
	sta $4310
	lda #$1d03
	sta $4320
	lda.l WhirlpoolIndex,x
	sta $4312
	clc
	adc #WhirlpoolStride
	sta $4322
	sep #$20
	.accu 8
	lda.l WhirlpoolIndex+2,x
	sta $4314
	sta $4324
	lda #$06
	sta $420c
	lda.l WhirlpoolIndex+3,x
	rts

; Slot 0 is unused padding (all enemies render on BG2). Four party members sit
; on the right, facing west with OBJ palette 5. X, Y, tile, attribute. Feet
; stay above the menu at y=160.
BattleActors:
	.db 0, 0, 0, 0
	.db 152, 88, KAEL_STAND, KAEL_ATTR
	.db 168, 104, LYRA_STAND, LYRA_ATTR
	.db 184, 120, THERON_STAND, THERON_ATTR
	.db 200, 136, MIRA_STAND, MIRA_ATTR

; Party slot X, Y coordinates indexed by (party_count - 1) * 8 + slot * 2.
; Centered on (176, 112) along the clearing diagonal; 4 heroes keep the original layout.
PartyFormations:
	.db 176, 112, 176, 112, 176, 112, 176, 112 ; 1 hero
	.db 164, 100, 188, 124, 188, 124, 188, 124 ; 2 heroes
	.db 160,  96, 176, 112, 192, 128, 192, 128 ; 3 heroes
	.db 152,  88, 168, 104, 184, 120, 200, 136 ; 4 heroes

; Input: A = party slot (0..3). Output: $005b = X, $005a = Y.
; Preserves X, Y, and processor flags (including 16-bit X).
PartySlotPos:
	php
	rep #$10
	.index 16
	phx
	sep #$30
	.accu 8
	.index 8
	and #3
	asl a
	sta $005b
	lda.l party_count
	bne PartyPosClamp
	lda #1
PartyPosClamp:
	cmp #5
	bcc PartyPosIndex
	lda #4
PartyPosIndex:
	dec a
	asl a
	asl a
	asl a
	ora $005b
	tax
	lda.l PartyFormations,x
	sta $005b
	lda.l PartyFormations+1,x
	sta $005a
	rep #$10
	.index 16
	plx
	plp
	rts

; Strike tile, then windup tile, for Kael, Lyra, Theron, and Mira.
PartySwing:
	.db KAEL_HIT, KAEL_WIND
	.db LYRA_HIT, LYRA_WIND
	.db THERON_HIT, THERON_WIND
	.db MIRA_HIT, MIRA_WIND

PartyWin:
	.db KAEL_WIN, LYRA_WIN, THERON_WIN, MIRA_WIN
PartyDead:
	.db KAEL_DEAD, LYRA_DEAD, THERON_DEAD, MIRA_DEAD

; Picture 0 is the forest. Later pictures are chosen in BattlePicFromMap.
BattlePicFor:
	.db 0, 0, 0, 0, 0

SendBattleOam:
	.accu 8
	lda.l btl_ready
	beq SendBattleDone
	stz $2102
	stz $2103
	rep #$20
	.accu 16
	lda #$0400
	sta $4300
	lda #(btl_oam & $ffff)
	sta $4302
	lda #BATTLE_OAM_BYTES
	sta $4305
	sep #$20
	.accu 8
	lda #$7f ; btl_oam bank
	sta $4304
	lda #1
	sta $420b
	lda #0
	sta.l btl_ready
SendBattleDone:
	rts

; Build the next frame in main time. NMI skips incomplete frames.
BattleOam:
	php
	sep #$20
	.accu 8
	lda.l wood_id
	beq BattleOamNoWood
	jsl WoodTick
BattleOamNoWood:
	rep #$10
	.index 16
	lda #0
	sta.l btl_ready
	rep #$20
	.accu 16
	ldx #BATTLE_OAM_BYTES-4
HideBattleSlots:
	lda #$f000
	sta.l btl_oam,x
	lda #0
	sta.l btl_oam+2,x
	dex
	dex
	dex
	dex
	bpl HideBattleSlots
	sep #$20
	.accu 8
DrawHeroes:
	ldx #$0004
BattleActor:
	.accu 8
	.index 16
	txa
	lsr a
	lsr a
	sta $005e
	dec a
	jsr PartySlotPos
	.accu 8
	.index 16
	lda.l BattleActors+2,x
	sta $005c
	lda.l BattleActors+3,x
	sta $005d
	inx
	inx
	inx
	inx
	jsr PoseSwing
	.accu 8
	jsr PartyResultPose
	.accu 8
	lda $005b
	sta.l btl_oam+PARTY_OAM_OFFSET-8,x
	lda $005a
	sta.l btl_oam+PARTY_OAM_OFFSET-7,x
	lda $005c
	sta.l btl_oam+PARTY_OAM_OFFSET-6,x
	lda $005d
	sta.l btl_oam+PARTY_OAM_OFFSET-5,x
	cpx #20
	bcc BattleActor
	jsr BattleMark
	.accu 8
	jsr BattleDamageOam
	.accu 8
	lda #1
	sta.l btl_ready
	plp
	rtl

; Slot 20 is the triangle. Slots 21-23 hold stationary, white damage digits.
BattleDamageOam:
	php
	sep #$30
	.accu 8
	.index 8
	lda.l btl_dtime
	bne DamageLive
	plp
	rts
DamageLive:
	dec a
	sta.l btl_dtime
	lda.l btl_dmg
	ldx #0
DamageHundreds:
	cmp #100
	bcc DamageTensStart
	sec
	sbc #100
	inx
	bra DamageHundreds
DamageTensStart:
	sta $009e
	txa
	sta.l btl_dhund
	lda $009e
	ldx #0
DamageTens:
	cmp #10
	bcc DamageOnes
	sec
	sbc #10
	inx
	bra DamageTens
DamageOnes:
	sta.l btl_dones
	txa
	sta.l btl_dtens
	ldx #0
	lda.l btl_dhund
	bne DamageFirst
	inx
	lda.l btl_dtens
	bne DamageFirst
	inx
DamageFirst:
	stx $009d
	lda.l btl_dtarget
	beq DamageEnemy
	dec a
	jsr PartySlotPos
	; Right-align at the ally's left edge, centered on the torso.
	lda $009d
	asl a
	asl a
	asl a
	clc
	adc $005b
	sec
	sbc #26
	sta $0098
	lda $005a
	clc
	adc #4
	bra DamageY
DamageEnemy:
	phx
	lda.l wood_damage
	jsl WoodPosition
	plx
	lda $5b
	clc
	adc #49
	sta $98
	lda $5a
DamageY:
	sta $0099
	ldx $009d
DamageDigit:
	lda.l btl_dhund,x
	clc
	adc #96
	sta $009e
	txa
	asl a
	asl a
	tax
	lda $0098
	sta.l btl_oam+84,x
	clc
	adc #8
	sta $0098
	lda $0099
	sta.l btl_oam+85,x
	lda $009e
	sta.l btl_oam+86,x
	lda #$38
	sta.l btl_oam+87,x
	inc $009d
	ldx $009d
	cpx #3
	bcc DamageDigit
	plp
	rts

; Dead party members stay prone. Living members raise their swords once
; per beat, starting on the downbeat. The result timer ticks at 30 Hz.
PartyResultPose:
	.accu 8
	.index 16
	lda $005e
	beq PartyResultOut
	phx
	dec a
	sep #$10
	.index 8
	tax
	jsr ActorAlive
	rep #$10
	.index 16
	plx
	bcc PartyPoseDead
	lda.l btl_mode
	cmp #MODE_RESULT
	bne PartyResultOut
	lda.l btl_outcome
	cmp #OUT_WIN
	bne PartyResultOut
	; Six result ticks up, six down. Keep the normal stand tile on the
	; downstroke. The small upward bounce makes the raised pose legible.
	lda #FANFARE_TICKS
	sec
	sbc.l btl_fan
PartyBeat:
	cmp #12
	bcc PartyBeatPhase
	sbc #12
	bra PartyBeat
PartyBeatPhase:
	cmp #6
	bcs PartyResultOut
	cmp #4
	bcs PartyRaise
	dec $005a
	cmp #2
	bcs PartyRaise
	dec $005a
PartyRaise:
	phx
	lda $005e
	dec a
	sep #$10
	.index 8
	tax
	lda.l PartyWin,x
	rep #$10
	.index 16
	sta $005c
	plx
	bra PartyResultOut
PartyPoseDead:
	phx
	lda $005e
	dec a
	sep #$10
	.index 8
	tax
	lda.l active_ids,x
	cmp #$ff
	bne PartyFallen
	lda #$f0
	sta $005a
PartyFallen:
	lda.l PartyDead,x
	rep #$10
	.index 16
	sta $005c
	plx
PartyResultOut:
	rts

; The target marker sits over the actor whose turn it is, or the ally being
; aimed at. It uses OBJ palette 4 and the free tile 364 at word $76C0.
; Wide row on top, point underneath. Planes 2 and 3 only, so the
; color is index 12 of the white palette.
MarkTile:
	.db $00, $00, $00, $00, $00, $00, $00, $00
	.db $00, $00, $00, $00, $00, $00, $00, $00
	.db $ff, $ff, $7e, $7e, $3c, $3c, $18, $18
	.db $00, $00, $00, $00, $00, $00, $00, $00

; Upward gold arrow with a dark outline, using party palette indices 3 and 2.
LevelArrowTile:
	.db $00,$18,$18,$3c,$3c,$7e,$7e,$ff
	.db $18,$ff,$18,$3c,$18,$3c,$00,$3c
	.db $00,$00,$00,$00,$00,$00,$00,$00
	.db $00,$00,$00,$00,$00,$00,$00,$00

; OBJ palette 4. Color 0 stays clear. Every other index is white, so whichever
; sprite points here turns into a solid flash without changing its tile.
FlashPal:
	.dw $0000
	.dw $7fff, $7fff, $7fff, $7fff, $7fff, $7fff, $7fff, $7fff
	.dw $7fff, $7fff, $7fff, $7fff, $7fff, $7fff, $7fff

; Attack cue: transparent zero, white index 1, black indices 2-15.
AttackPal:
	.dw $0000
	.dw $7fff, $0000, $0000, $0000, $0000, $0000, $0000, $0000
	.dw $0000, $0000, $0000, $0000, $0000, $0000, $0000

BattleMark:
	php
	sep #$30
	.accu 8
	.index 8
	lda.l btl_mode
	cmp #MODE_RESULT
	bne MarkIdle
	lda.l btl_outcome
	cmp #OUT_WIN
	bne MarkResultHide
	lda.l victory_step
	cmp #2
	bne MarkResultHide
	jmp DrawLevelOverlay
MarkResultHide:
	jmp MarkHide
MarkIdle:
	cmp #MODE_IDLE
	bne MarkMelt
	jmp MarkHide
MarkMelt:
	cmp #MODE_MELT
	bne MarkLive
	jmp MarkHide
MarkLive:
	cmp #MODE_ENEMY
	beq MarkEnemy
	cmp #MODE_ALLY
	beq MarkRow
	cmp #MODE_HOLD
	beq MarkHold
	lda.l btl_actor
	bra MarkParty
MarkEnemy:
	lda #$00
	bra MarkSlot
MarkRow:
	lda.l btl_row
	bra MarkParty
MarkHold:
	lda.l btl_next
	cmp #NEXT_AFTER
	bne MarkHoldFight
	jmp MarkHide
MarkHoldFight:
	lda.l btl_pend
	cmp #ACT_FIGHT
	bne MarkHoldOn
	jmp MarkHide
MarkHoldOn:
	lda.l btl_pend
	cmp #ACT_ITEM
	beq MarkRow
	cmp #ACT_SKILL
	bne MarkFoe
	lda.l btl_actor
	tax
	lda.l SkillKind,x
	cmp #2
	beq MarkRow
MarkFoe:
	lda #$00
	bra MarkSlot
MarkParty:
	inc a
MarkSlot:
	cmp #5
	bcc MarkSlotValid
	jmp MarkHide
MarkSlotValid:
	sta $005e
	cmp #0
	beq MarkEnemyPos
	dec a
	jsr PartySlotPos
	lda $005b
	clc
	adc #4
	sta $005b
	lda $005a
	sec
	sbc #6
	sta $005a
	bra MarkEmit
MarkEnemyPos:
	lda.l wood_cursor
	jsl WoodPosition
	lda.l wood_cursor
	tax
	lda.l wood_id,x
	dec a
	tax
	lda.l WoodAnchorX,x
	asl a
	asl a
	asl a
	sta $0098
	lda.l WoodWidth,x
	asl a
	asl a
	sta $0099
	lda $5b
	sec
	sbc $0098
	clc
	adc $0099
	sec
	sbc #4
	sta $005b
	lda.l wood_cursor
	tax
	lda.l wood_id,x
	dec a
	tax
	lda.l WoodAnchorY,x
	asl a
	asl a
	asl a
	sta $0098
	lda $5a
	sec
	sbc $0098
	sec
	sbc #8
	sta $005a
MarkEmit:
	lda $005b
	sta.l btl_oam+80
	lda $005a
	sta.l btl_oam+81
	; Tile 364. Bit 0 selects the second OBJ name table; palette 4 is white.
	lda #$6c
	sta.l btl_oam+82
	lda #$39
	sta.l btl_oam+83
MarkHide:
	plp
	rts

; Slots 20-23 each belong to one party member during victory.
DrawLevelOverlay:
	ldx #0
LevelIconEach:
	lda.l VictoryBits,x
	and.l victory_pending
	beq LevelIconNext
	txa
	jsr PartySlotPos
	phx
	txa
	asl a
	asl a
	tax
	lda $005b
	clc
	adc #4
	sta.l btl_oam+80,x
	lda.l victory_tick
	lsr a
	lsr a
	clc
	adc $005a
	sec
	sbc #17
	sta.l btl_oam+81,x
	lda #$6d
	sta.l btl_oam+82,x
	lda #$3b
	sta.l btl_oam+83,x
	plx
LevelIconNext:
	inx
	cpx #4
	bne LevelIconEach
	plp
	rts

; Two windows across the whole bottom 64 pixels. The command list is the
; left 12 columns. The party list is the other 20. They meet, so nothing of
; the picture shows between them or at the sides. Letters are BG2 tiles from
; MenuGlyph, written into the interior. BG2 sits in front of the picture.
; Each row has its own palette, and the fill inside a row steps down.
BattleWindows:
	php
	sep #$20
	rep #$10
	.accu 8
	.index 16
	lda #$80
	sta $2115
	ldx #$7ff0
	stx $2116
	ldy #$0010
	lda #$00
BattleBlank:
	sta $2118
	sta $2119
	dey
	bne BattleBlank
	ldx #BTL_BG2_MAP
	stx $2116
	; Clear the entire 32x32 BG2 map with the blank tile at $7FF0 (name $03FF
	; relative to BG2 base $4000) so rows 0-19 and off-bottom rows 28-31 stay
	; transparent in both wild and scripted battles. BattleFrame populates
	; rows 20-27 immediately below.
	ldy #$0400
BattleBg2Clear:
	lda #$ff
	sta $2118
	lda #$03
	sta $2119
	dey
	bne BattleBg2Clear
	sep #$10
	.index 8
	ldx #$00
	ldy #BTL_BG2_MENU_FIRST_ROW
	lda #13
	sta $5a
	lda #8
	sta $5b
	jsr BattleFrame
	.accu 8
	.index 8
	ldx #13
	ldy #BTL_BG2_MENU_FIRST_ROW
	lda #19
	sta $5a
	lda #8
	sta $5b
	jsr BattleFrame
	.accu 8
	plp
	rtl

BattleFrame:
	php
	sep #$30
	.accu 8
	.index 8
	stx $5c
	sty $5d
	sty $5e
	lda $5b
	sta $5f
	lda $5c
	clc
	adc $5a
	dec a
	sta $61
FrameRow:
	jsr FrameAddr
	.accu 8
	.index 8
	lda $5a
	sta $60
	ldy $5c
FrameCell:
	jsr FrameTile
	.accu 8
	sta $2180
	jsr FrameAttr
	.accu 8
	iny
	dec $60
	bne FrameCell
	inc $5e
	dec $5f
	bne FrameRow
	plp
	rts

FrameTile:
	.accu 8
	.index 8
	lda $5e
	cmp $5d
	beq FrameTop
	lda $5d
	clc
	adc $5b
	dec a
	cmp $5e
	beq FrameBottom
	cpy $5c
	beq FrameLeft
	cpy $61
	beq FrameRight
	lda #MENU_FILL
	rts
FrameTop:
	cpy $5c
	beq FrameTL
	cpy $61
	beq FrameTR
	lda #MENU_T
	rts
FrameTL:
	lda #MENU_TL
	rts
FrameTR:
	lda #MENU_TR
	rts
FrameBottom:
	cpy $5c
	beq FrameBL
	cpy $61
	beq FrameBR
	lda #MENU_B
	rts
FrameBL:
	lda #MENU_BL
	rts
FrameBR:
	lda #MENU_BR
	rts
FrameLeft:
	lda #MENU_L
	rts
FrameRight:
	lda #MENU_R
	rts

FrameAttr:
	.accu 8
	; Palette is the row within the window, 0 through 7. Bit 5 is priority;
	; bit 1 selects the menu character page at $6000 (BG2 base is $4000).
	lda $5e
	sec
	sbc $5d
	asl a
	asl a
	ora #$22
	sta $2180
	rts

; Seed the permanent frame in WRAM. BattlePaint uploads it with the text.
FrameAddr:
	rep #$20
	.accu 16
	lda $5e
	and #$00ff
	asl a
	asl a
	asl a
	asl a
	asl a
	sta $64
	lda $5c
	and #$00ff
	clc
	adc $64
	asl a
	clc
	adc #((btl_tiles & $ffff)-BTL_BG2_MENU_FIRST_ROW*64)
	sta $2181
	sep #$20
	.accu 8
	lda #1
	sta $2183
	rts

.include "battle-menu.asm"

; Party fighters step forward. The wolf signals in place before impact,
; and turns the target white. $56 strike tile, $57 windup tile, $58 direction
; (0 toward the enemy, 1 toward the party), $59 step, $5f age. $5a-$5e are
; the sprite being written: y, x, tile, attribute, slot.
PoseSwing:
	.accu 8
	.index 16
	; The same damage event starts the number and one four-frame flash.
	lda.l btl_dtime
	cmp #57
	bcc PoseAction
	lda.l btl_dtarget
	cmp $005e
	bne PoseAction
	lda $005d
	and #1
	ora #$38
	sta $005d
	rts
PoseAction:
	lda.l btl_busy
	cmp #$ff
	beq PoseOut
	cmp #$04
	bcs PoseFoe
	lda.l btl_action
	cmp #ACT_FIGHT
	bne PoseOut
	lda.l btl_busy
	inc a
	cmp $005e
	bne PoseOut
	stz $0058
	phx
	rep #$20
	.accu 16
	lda.l btl_busy
	and #$0003
	asl a
	tax
	sep #$20
	.accu 8
	lda.l PartySwing,x
	sta $0056
	lda.l PartySwing+1,x
	sta $0057
	plx
	jsr PoseForward
	.accu 8
	bra PoseOut
PoseFoe:
	lda $005e
	bne PoseOut
	jsr PoseAge
	lda $005f
	cmp #16
	bcs PoseOut
	and #4
	bne PoseOut
	lda $005d
	and #1
	ora #$3e
	sta $005d
PoseOut:
	rts

PoseForward:
	.accu 8
	.index 16
	jsr PoseAge
	.accu 8
	jsr PoseStep
	.accu 8
	lda $0058
	bne PoseAdd
	lda $005b
	sec
	sbc $0059
	sta $005b
	bra PosePick
PoseAdd:
	lda $005b
	clc
	adc $0059
	sta $005b
PosePick:
	lda $005f
	cmp #FIGHT_IMPACT
	bcc PoseWind
	cmp #24
	bcc PoseHit
	rts
PoseWind:
	lda $0057
	sta $005c
	rts
PoseHit:
	lda $0056
	sta $005c
	rts

PoseAge:
	.accu 8
	.index 16
	lda #40
	sec
	sbc.l btl_hold
	sta $005f
	rts

PoseStep:
	.accu 8
	.index 16
	lda $005f
	cmp #12
	bcc PoseYoung
	cmp #24
	bcc PosePeak
	cmp #36
	bcs PoseHome
	lda #36
	sec
	sbc $005f
	sta $0059
	rts
PoseYoung:
	sta $0059
	rts
PosePeak:
	lda #12
	sta $0059
	rts
PoseHome:
	stz $0059
	rts
