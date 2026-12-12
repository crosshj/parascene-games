; Battle transition and the command menu. Included from the story bank.

; One encounter swirl. Each row is M7A, M7B. M7C is -M7B and M7D is M7A.
; Scale swings in and out while a few degrees of rotation drift across it.
; battle_time counts frames. Each row is held for two frames.
SwirlM7:
	.dw $0100, $0000
	.dw $0113, $0004
	.dw $0124, $0009
	.dw $0130, $000D
	.dw $0132, $0010
	.dw $012A, $0010
	.dw $0119, $000E
	.dw $0100, $0009
	.dw $00E5, $0004
	.dw $00CC, $FFFF
	.dw $00BD, $FFFA
	.dw $00BA, $FFF6
	.dw $00C5, $FFF2
	.dw $00DE, $FFEE
	.dw $00FF, $FFEC
	.dw $0123, $FFEC
	.dw $0142, $FFF1
	.dw $0156, $FFFA
	.dw $0159, $0006
	.dw $0149, $0011
	.dw $0129, $0018
	.dw $00FF, $001A
	.dw $00D2, $0017
	.dw $00AD, $0012
	.dw $0097, $000D
	.dw $0094, $0008
	.dw $00A7, $0002
	.dw $00CE, $FFF9
	.dw $00FF, $FFED
	.dw $0133, $FFDE
	.dw $015E, $FFD2
	.dw $0178, $FFCC
	.dw $017C, $FFD1
	.dw $0166, $FFDE
	.dw $013A, $FFF0
	.dw $0100, $0000
SwirlBright:
	.db $0F, $0F, $0E, $0E, $0D, $0D, $0C, $0C, $0C, $0B, $0B, $0A
	.db $0A, $09, $09, $09, $08, $08, $07, $07, $06, $06, $06, $05
	.db $05, $04, $04, $03, $03, $03, $02, $02, $01, $01, $00, $00

BattleVBlank:
	php
	sep #$20
	.accu 8
	lda battle
	cmp #2
	beq VSwirl
	cmp #5
	beq VOut
	cmp #6
	beq VIn
	jsr MaybePaint
	.accu 8
	jsr MeltDma
	.accu 8
	jsr BattleOam
	.accu 8
	lda #$0f
	plp
	rtl
VOut:
	jsr BattleOam
	.accu 8
	jsr FadeDown
	.accu 8
	plp
	rtl
VIn:
	jsr MaybePaint
	.accu 8
	jsr BattleOam
	.accu 8
	jsr FadeUp
	.accu 8
	plp
	rtl
VSwirl:
	jsr SwirlNow
	.accu 8
	jsr FadeSwirl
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

FadeSwirl:
	rep #$30
	.accu 16
	.index 16
	lda battle_time
	and #$00ff
	lsr a
	cmp #SWIRL_STEPS
	bcc FadeSwirlIx
	lda #35
FadeSwirlIx:
	tax
	sep #$20
	.accu 8
	lda.l SwirlBright,x
	rts

; M7A through M7D are write-twice ports. A 16-bit store splits the high
; byte onto the next address, and M7A shares its latch with M7B.
SwirlNow:
	php
	rep #$30
	.accu 16
	.index 16
	lda battle_time
	and #$00ff
	lsr a
	cmp #SWIRL_STEPS
	bcc SwirlIndex
	lda #35
SwirlIndex:
	asl a
	asl a
	tax
	lda.l SwirlM7,x
	sta m7_a
	lda.l SwirlM7+2,x
	sta m7_b
	sep #$20
	.accu 8
	lda m7_a
	sta $211b
	lda m7_a+1
	sta $211b
	lda m7_b
	sta $211c
	lda m7_b+1
	sta $211c
	rep #$20
	.accu 16
	lda m7_b
	eor #$ffff
	inc a
	sta m7_b
	sep #$20
	.accu 8
	lda m7_b
	sta $211d
	lda m7_b+1
	sta $211d
	lda m7_a
	sta $211e
	lda m7_a+1
	sta $211e
	plp
	rts

; One enemy on the left, four party members on the right. All party sprites
; face west and use OBJ palette 5. X, Y, tile, attribute. Feet stay above the
; menu at y=160.
BattleActors:
	.db 48, 112, 68, $3c
	.db 152, 88, KAEL_STAND, KAEL_ATTR
	.db 168, 104, LYRA_STAND, LYRA_ATTR
	.db 184, 120, THERON_STAND, THERON_ATTR
	.db 200, 136, MIRA_STAND, MIRA_ATTR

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

; Ground 0-4 all use picture 0, the forest, until the others are drawn.
BattlePicFor:
	.db 0, 0, 0, 0, 0

BattleOam:
	.accu 8
	rep #$10
	.index 16
	stz $2102
	stz $2103
	stz oam_n
	ldx #$0000
BattleActor:
	lda.l BattleActors,x
	sta $005b
	inx
	lda.l BattleActors,x
	sta $005a
	inx
	lda.l BattleActors,x
	sta $005c
	inx
	lda.l BattleActors,x
	sta $005d
	inx
	txa
	lsr a
	lsr a
	dec a
	sta $005e
	jsr PoseSwing
	.accu 8
	jsr PartyResultPose
	.accu 8
	lda $005e
	bne ActorDraw
	lda.l btl_mode
	cmp #MODE_RESULT
	bne ActorDraw
	lda #$f0
	sta $005a
ActorDraw:
	lda $005b
	sta $2104
	lda $005a
	sta $2104
	lda $005c
	sta $2104
	lda $005d
	sta $2104
	inc oam_n
	cpx #20
	bcc BattleActor
	jsr BattleMark
	.accu 8
	jmp BattlePad

; Dead party members lie down. Living party members hold the raised-sword pose
; for the win fanfare. Slot zero is the enemy; slots 1-4 map to party rows 0-3.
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
	phx
	lda $005e
	dec a
	tax
	lda.l PartyWin,x
	sta $005c
	plx
	bra PartyResultOut
PartyPoseDead:
	phx
	lda $005e
	dec a
	tax
	lda.l PartyDead,x
	sta $005c
	plx
PartyResultOut:
	rts
; Upload one stipple of the east stand, then the rows beneath it. btl_ash is
; 1-4 for the four sign dissolves and 5 for the empty copy.
MeltDma:
	php
	sep #$20
	.accu 8
	lda.l btl_ash
	beq MeltDmaOut
	dec a
	rep #$20
	.accu 16
	and #$00ff
	asl a
	asl a
	asl a
	asl a
	asl a
	asl a
	asl a
	clc
	adc #EnemyFade
	sta $4302
	lda #$6440
	sta $2116
	lda #64
	sta $4305
	sep #$20
	.accu 8
	lda #:EnemyFade
	sta $4304
	lda #$01
	sta $4300
	lda #$18
	sta $4301
	lda #$80
	sta $2115
	lda #$01
	sta $420b
	rep #$20
	.accu 16
	lda $4302
	clc
	adc #64
	sta $4302
	lda #$6540
	sta $2116
	lda #64
	sta $4305
	sep #$20
	.accu 8
	lda #$01
	sta $420b
	lda #$00
	sta.l btl_ash
MeltDmaOut:
	plp
	rts

BattlePad:
	lda oam_n
	cmp #128
	bcs BattleHigh
	stz $2104
	lda #$f0
	sta $2104
	stz $2104
	stz $2104
	inc oam_n
	bra BattlePad
BattleHigh:
	stz $2102
	lda #$01
	sta $2103
	; Sprites 0-4 are the 16x16 actors. The rest stay small and off screen.
	lda #$aa
	sta $2104
	lda #$02
	sta $2104
	ldy #$000e
BattleZero:
	stz $2104
	dey
	bne BattleZero
	rts

; Sprite 5. A downward triangle over the actor whose turn it is, or over the
; head being aimed at. Color 12 of the peon palette is near-white. The tile
; sits just past the uploaded actor characters, at word $7EB0.
; Wide row on top, point underneath. Planes 2 and 3 only, so the
; color is index 12 of the peon palette.
MarkTile:
	.db $00, $00, $00, $00, $00, $00, $00, $00
	.db $00, $00, $00, $00, $00, $00, $00, $00
	.db $ff, $ff, $7e, $7e, $3c, $3c, $18, $18
	.db $00, $00, $00, $00, $00, $00, $00, $00

; OBJ palette 4. Color 0 stays clear. Every other index is white, so whichever
; sprite points here turns into a solid flash without changing its tile.
FlashPal:
	.dw $0000
	.dw $7fff, $7fff, $7fff, $7fff, $7fff, $7fff, $7fff, $7fff
	.dw $7fff, $7fff, $7fff, $7fff, $7fff, $7fff, $7fff

BattleMark:
	php
	sep #$30
	.accu 8
	.index 8
	lda.l btl_mode
	cmp #MODE_RESULT
	bne MarkIdle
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
	bcs MarkHide
	asl a
	asl a
	tax
	lda.l BattleActors,x
	clc
	adc #4
	sta $005b
	inx
	lda.l BattleActors,x
	sec
	sbc #8
	sta $005a
	lda battle_time
	lsr a
	lsr a
	lsr a
	and #$03
	cmp #$03
	bne MarkOff
	lda #$01
MarkOff:
	clc
	adc $005a
	sta $005a
	lda $005b
	sta $2104
	lda $005a
	sta $2104
	; Tile 491. Bit 0 of the attribute is the tile's high bit, and
	; bits 1-3 are palette 6.
	lda #$eb
	sta $2104
	lda #$3d
	sta $2104
	inc oam_n
MarkHide:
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
	ldx #$5800
	stx $2116
	ldy #$0400
BattleBg2Clear:
	lda #$ff
	sta $2118
	lda #$01
	sta $2119
	dey
	bne BattleBg2Clear
	sep #$10
	.index 8
	ldx #$00
	ldy #20
	lda #12
	sta $5a
	lda #8
	sta $5b
	jsr BattleFrame
	.accu 8
	.index 8
	ldx #12
	ldy #20
	lda #20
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
	sta $2118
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
	; Palette is the row within the window, 0 through 7. Bit 5 is priority.
	lda $5e
	sec
	sbc $5d
	asl a
	asl a
	ora #$20
	sta $2119
	rts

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
	clc
	adc #$5800
	sta $2116
	sep #$20
	.accu 8
	lda #$80
	sta $2115
	rts

.include "battle-menu.asm"
.include "bitexpand.asm"

; A fight or the enemy's hit steps the attacker forward, plays the swing,
; and turns the target white. $56 strike tile, $57 windup tile, $58 direction
; (0 toward the enemy, 1 toward the party), $59 step, $5f age. $5a-$5e are
; the sprite being written: y, x, tile, attribute, slot.
PoseSwing:
	.accu 8
	.index 16
	lda.l btl_busy
	cmp #$ff
	beq PoseOut
	cmp #$04
	bcs PoseFoe
	lda.l btl_pend
	cmp #ACT_FIGHT
	bne PoseOut
	lda.l btl_busy
	inc a
	cmp $005e
	bne PosePartyHit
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
PosePartyHit:
	lda $005e
	bne PoseOut
	jsr PoseFlash
	.accu 8
	bra PoseOut
PoseFoe:
	lda $005e
	bne PoseFoeHit
	lda #1
	sta $0058
	lda #72
	sta $0056
	lda #70
	sta $0057
	jsr PoseForward
	.accu 8
	bra PoseOut
PoseFoeHit:
	lda.l btl_victim
	inc a
	cmp $005e
	bne PoseOut
	jsr PoseFlash
	.accu 8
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
	cmp #12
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

PoseFlash:
	.accu 8
	.index 16
	jsr PoseAge
	.accu 8
	lda $005f
	cmp #12
	bcc PoseOut
	cmp #20
	bcs PoseOut
	; Palette 4 is the white flash. Keep the tile's high bit so a companion
	; whose name is past 255 still flashes the pose on screen.
	lda $005d
	and #$01
	ora #$38
	sta $005d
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
