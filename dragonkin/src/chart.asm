; 32 x 28 parchment tiles. Blue diamond = party, pulsing gold = search area.
.section "Veyrwood atlas" superfree
.accu 8
.index 8
ChartOpen:
	lda #0
	sta.l chart_tick
	lda map_id
	beq ChartWoods
	lda #0
	bra ChartSet
ChartWoods:
	lda #1
ChartSet:
	sta.l chart_page
	jmp ChartDisplay

ChartInput:
	lda edge+1
	and #$90
	bne ChartClose
	lda edge+1
	and #3
	beq ChartIdle
	lda.l chart_page
	eor #1
	bra ChartSet
ChartIdle:
	rtl
ChartClose:
	jsl FadeToBlack
	lda #1
	sta.l field_ui
	jsl CloseFieldScreen
	jsl FieldMenuCompose
	rtl

.macro ChartDma
	lda #:\1
	sta $4304
	rep #$20
	.accu 16
	lda #\1
	sta $4302
	lda #\2
	sta $4305
	sep #$20
	.accu 8
	lda #1
	sta $420b
.endm

ChartDisplay:
	jsl FadeToBlack
	sei
	stz $4200
	lda #$80
	sta $2100
	sta $2115
	lda #MAP_UI
	sta.l field_ui
	jsl ChartClear
	lda #1
	sta $2105
	sta $4300
	lda #$18
	sta $4301
	lda #$40
	sta $2107
	stz $210b
	stz $210d
	stz $210d
	stz $210e
	stz $210e
	lda #$11
	sta $212c
	stz $212d
	stz $2116
	stz $2117
	lda.l chart_page
	bne ChartForest
	ChartDma VillageChr,28672
	bra ChartTiles
ChartForest:
	ChartDma ForestChr,28672
ChartTiles:
	rep #$20
	.accu 16
	lda #$4000
	sta $2116
	lda #0
ChartTile:
	sta $2118
	inc a
	cmp #896
	bne ChartTile
	lda #$6000
	sta $2116
	sep #$20
	.accu 8
	lda #3
	sta $2101
	ChartDma ChartObj,1024
	stz $4300
	lda #$22
	sta $4301
	stz $2121
	lda.l chart_page
	bne ChartForestPal
	ChartDma VillagePal,32
	bra ChartPins
ChartForestPal:
	ChartDma ForestPal,32
ChartPins:
	lda #$83
	sta $2121
	ldx #0
ChartColors:
	lda.l PinColors,x
	sta $2122
	inx
	cpx #6
	bne ChartColors
	stz $2102
	lda #1
	sta $2103
	lda #$aa
	sta $2104
	stz $2102
	stz $2103
	jsr ChartLocate
	jsr ChartGoals
	jsl CampaignChartMarkers
	stz $2102
	stz $2103
	stz $2100
	lda #$81
	sta $4200
	cli
	jsl FadeFromBlack
	rtl

PinColors: .dw $1422,$7100,$7fff
; Project tile centers at (35+6x,39+5y), subtract the seven-pixel OBJ pivot.
ChartLocate:
	lda map_id
	beq ChartOnTrail
	cmp #STORY_OPEN_MAP
	bne ChartNoPin
	lda.l chart_page
	bne ChartNoPin
	bra ChartPin
ChartOnTrail:
	lda.l chart_page
	beq ChartNoPin
ChartPin:
	rep #$20
	.accu 16
	lda player_x+1
	clc
	adc #FEET_X
	lsr a
	lsr a
	lsr a
	lsr a
	asl a
	sta $98
	asl a
	clc
	adc $98
	adc #28
	sep #$20
	.accu 8
	sta $2104
	rep #$20
	.accu 16
	lda player_y+1
	clc
	adc #FEET_Y
	lsr a
	lsr a
	lsr a
	lsr a
	sta $98
	asl a
	asl a
	clc
	adc $98
	adc #32
	sep #$20
	.accu 8
	sta $2104
	lda #2
	sta $2104
	lda #$30
	sta $2104
ChartNoPin:
	rts

ChartGoals:
	lda.l chart_page
	beq ChartVillage
	jmp ChartForestGoals
ChartVillage:
	lda.l festival_flags
	and #FEST_MENDED
	bne ChartSong
	lda.l festival_flags
	and #FEST_ACCEPTED
	beq ChartDone
	lda.l festival_flags
	and #7
	cmp #7
	bne ChartDone
	ldx #0
	jmp ChartGoal
ChartDone:
	rts
ChartSong:
	lda.l song_flags
	and #SONG_VILLAGE+SONG_KEEPERS
	bne ChartDone
	lda.l festival_flags
	and #FEST_MENDED
	beq ChartDone
	lda.l song_flags
	and #VERSE_LIO
	beq ChartLio
	cmp #0
	lda.l song_flags
	and #VERSES_ALL
	cmp #VERSES_ALL
	bne ChartDone
ChartLio:
	ldx #1
	jmp ChartGoal
ChartForestGoals:
	lda.l festival_flags
	and #FEST_MENDED
	bne ChartForestSong
	lda.l festival_flags
	and #FEST_ACCEPTED
	bne ChartForestPartsStart
	jmp ChartDone
ChartForestPartsStart:
	ldx #2
ChartForestParts:
	lda.l ForestPartBit,x
	and.l festival_flags
	bne ChartForestNext
	phx
	lda.l ForestPartX,x
	jsr ChartForestRing
	plx
ChartForestNext:
	dex
	bpl ChartForestParts
	rts
ChartForestSong:
	lda.l song_flags
	and #SONG_VILLAGE+SONG_KEEPERS
	beq ChartForestSongOpen
	rep #$20
	.accu 16
	lda.l campaign_position
	cmp #MILESTONE_SUMMIT
	sep #$20
	.accu 8
	bcs ChartDone
	lda #28
	ldx #1
	jmp ChartForestAt
ChartForestSongOpen:
	lda.l song_flags
	and #VERSE_LIO
	bne ChartForestVerse
	jmp ChartDone
ChartForestVerse:
	lda.l song_flags
	and #VERSE_LYRA
	bne ChartForestElder
	lda #PLATEAU_LYRA_X
	ldx #PLATEAU_LYRA_Y
	jmp ChartForestAt
ChartForestElder:
	lda.l song_flags
	and #VERSE_ELDER
	beq ChartForestElderRing
	jmp ChartDone
ChartForestElderRing:
	lda #FOREST_WELL_X
	ldx #FOREST_WELL_Y
	jsr ChartForestAt
	lda #FOREST_ELDER_X
	ldx #FOREST_ELDER_Y
	jmp ChartForestAt
ChartForestRing:
	; A is the forest tile X. Y comes from the matching part table.
	pha
	lda.l ForestPartY,x
	tax
	pla
ChartForestAt:
	; A is tile X, X is tile Y.
	sta $98
	asl a
	sta $99
	lda $98
	asl a
	asl a
	clc
	adc $99
	adc #28
	sta $2104
	txa
	sta $98
	asl a
	asl a
	clc
	adc $98
	adc #32
	jsr ChartRing
	rts
ChartGoal:
	lda.l FestivalX,x
	asl a
	sta $98
	asl a
	clc
	adc $98
	adc #28
	sta $2104
	lda.l FestivalY,x
	sta $98
	asl a
	asl a
	clc
	adc $98
	adc #32
ChartRing:
	sta $2104
	stz $2104
	lda #$30
	sta $2104
	rts

; Only two colors change per NMI. No tile streaming while the map is open.
ChartPulse:
	sep #$30
	.accu 8
	.index 8
	lda.l chart_tick
	inc a
	and #63
	sta.l chart_tick
	cmp #32
	bcc ChartRising
	eor #63
ChartRising:
	and #$1c
	tax
	lda #$81
	sta $2121
	ldy #4
ChartPulseByte:
	lda.l ChartLight,x
	sta $2122
	inx
	dey
	bne ChartPulseByte
	rep #$30
	.accu 16
	.index 16
	rtl
ChartLight:
	.dw $0116,$01ff, $0138,$023f, $0159,$027f, $017a,$02bf
	.dw $019b,$0aff, $01bc,$1f5f, $01dd,$33bf, $01fe,$5fff
.ends
