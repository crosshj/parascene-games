; A Festival Mended. Keep the bits stable across diary versions.
.define FEST_WICK 1
.define FEST_GLASS 2
.define FEST_ACCEPTED 8
.define FEST_MENDED 16
.define FEST_READY FEST_ACCEPTED+FEST_WICK+FEST_GLASS+FEST_FRAME

FestivalX: .db FESTIVAL_BRAM_X, FESTIVAL_WICK_X, FESTIVAL_GLASS_X, FESTIVAL_FRAME_X, FESTIVAL_LIO_X, FESTIVAL_ELDER_X, FESTIVAL_YARD_X
FestivalY: .db FESTIVAL_BRAM_Y, FESTIVAL_WICK_Y, FESTIVAL_GLASS_Y, FESTIVAL_FRAME_Y, FESTIVAL_LIO_Y, FESTIVAL_ELDER_Y, FESTIVAL_YARD_Y
FestivalBit: .db 0, FEST_WICK, FEST_GLASS, FEST_FRAME
FestivalFind:
	.accu 8
	.index 8
	ldx #6
FestivalScan:
	lda.l FestivalX,x
	cmp tile_x
	bne FestivalNext
	lda.l FestivalY,x
	cmp tile_y
	beq FestivalMatch
FestivalNext:
	dex
	bpl FestivalScan
	clc
	rts
FestivalMatch:
	sec
	rts

FestivalJournal:
	.accu 8
	.index 8
	lda.l festival_flags
	and #FEST_MENDED
	beq LanternJournal
	jmp SongJournal
LanternJournal:
	lda #TOWN_JOURNAL
	ldy #0
	jmp TownOpenDialog
FestivalInteract:
	cpx #4
	bcc FestivalOriginal
	jmp SongMeet
FestivalOriginal:
	cpx #0
	beq BramTalk
	jmp FestivalCrate
BramTalk:
	lda.l festival_flags
	and #$1f
	beq BramAsk
	cmp #FEST_READY
	beq BramReturn
	and #FEST_MENDED
	bne BramLit
	Speak BramProgress
BramLit:
	.accu 8
	Speak BramThanks
BramAsk:
	.accu 8
	lda #SCENE_JOB
	sta.l scene_action
	rep #$20
	.accu 16
	lda #BramRequest
	jmp SceneOpen
BramReturn:
	.accu 8
	lda #SCENE_REWARD
	sta.l scene_action
	rep #$20
	.accu 16
	lda #BramOffer
	jmp SceneOpen
BramRequest: .db "BRAM",4," Find my three",1,"lantern parts? A Yes B No",0,0
BramOffer: .db "BRAM",4," All three parts!",1,"Hand them over? A Yes B No",0,0
BramProgress: .db "BRAM",4," Still missing parts.",1,"Check your journal.",0,0
BramThanks: .db "BRAM",4," The lanterns glow!",1,"Listen to Lio's song.",0,0
FestivalCrate:
	.accu 8
	lda.l festival_flags
	and #FEST_MENDED
	bne FestivalLit
	lda.l festival_flags
	and #$1f
	beq FestivalLocked
	and.l FestivalBit,x
	bne FestivalEmpty
	cpx #3
	beq FestivalGuard
FestivalCollect:
	lda.l festival_flags
	ora.l FestivalBit,x
	sta.l festival_flags
	and #$1f
	cmp #FEST_READY
	beq FestivalLast
	rep #$20
	.accu 16
	lda #FestivalFoundText
	jmp BoardShow
FestivalLast:
	rep #$20
	.accu 16
	lda #FestivalLastText
	jmp BoardShow
FestivalLit:
	rep #$20
	.accu 16
	lda #FestivalLitText
	jmp BoardShow
FestivalLocked:
	rep #$20
	.accu 16
	lda #FestivalLockedText
	jmp BoardShow
FestivalEmpty:
	rep #$20
	.accu 16
	lda #FestivalEmptyText
	jmp BoardShow
FestivalGuard:
	rep #$20
	.accu 16
	lda #FestivalGuardText
	jmp BoardShow
FestivalFoundText: .db "Found a lantern part!", 1, "See Start - Journal.", 0
FestivalLastText: .db "All three parts found!", 1, "Return to Bram.", 0
FestivalLitText: .db "A festival lantern.", 1, "Warm light spills out.", 0
FestivalLockedText: .db "For Bram, engineer.", 1, "Find him by the board.", 0
FestivalEmptyText: .db "An empty crate.", 1, "Part already taken.", 0
FestivalGuardText: .db "A wolf guards the frame!", 1, "A: Fight    B: Leave", 0

; Called once on field return, after LoadStoryMap has cleared the old sign.
FestivalGuardReturn:
	.accu 8
	lda.l scripted_encounter
	cmp #ENCOUNTER_LANTERN_GUARD
	bne FestivalReturnDone
	lda #0
	sta.l scripted_encounter
	lda.l festival_flags
	and #FEST_FRAME
	beq FestivalReturnDone
	lda.l festival_flags
	and #$1f
	cmp #FEST_READY
	bne FestivalFrameMessage
	jmp FestivalLast
FestivalFrameMessage:
	rep #$20
	.accu 16
	lda #FestivalFrameFound
	jmp BoardShow
FestivalReturnDone:
	rtl
FestivalFrameFound: .db "Found the frame!", 1, "See Start - Journal.", 0

FestivalInput:
	.accu 8
	.index 8
	lda edge+1
	bmi FestivalClose
	lda edge
	bpl FestivalIdle
	bra FestivalClose
FestivalIdle:
	sec
	rtl
FestivalClose:
	jmp TownCancel

FestivalPay:
	; Check both limits before awarding anything.
	lda.l btl_pot
	cmp #254
	bcs FestivalFull
	rep #$20
	.accu 16
	lda.l btl_gold
	clc
	adc #90
	bcs FestivalGoldFull
	sta.l btl_gold
	sep #$20
	.accu 8
	lda.l btl_pot
	inc a
	inc a
	sta.l btl_pot
	lda.l festival_flags
	ora #FEST_MENDED
	sta.l festival_flags
	lda #HERO_THERON
	jsr JoinHero
	Speak LanternReward
FestivalGoldFull:
	sep #$20
	.accu 8
FestivalFull:
	Speak LanternFull
FestivalAccept:
	.accu 8
	lda.l festival_flags
	ora #FEST_ACCEPTED
	sta.l festival_flags
	Speak LanternAccepted
LanternAccepted: .db "BRAM",4," Wick, glass, frame.",1,"I marked your journal.",0,0
LanternFull: .db "BRAM",4," Make room for 90G",1,"and two potions first.",0,0
LanternReward:
	.db "BRAM",4," Let there be light!",1,"Take 90G and two potions.",0
TheronEntry:
	.db "THERON",4," Hear that tune?",1,"Let's find Lio together.",0
	.db "Theron joined the party.",0,0

FestivalCompose:
	.accu 8
	php
	TownText 4, 6, FestivalTitle
	lda.l festival_flags
	and #FEST_MENDED
	beq FestivalPending
	TownText 9, 4, FestivalThanks
	jmp FestivalDismiss
FestivalPending:
	lda.l festival_flags
	and #$1f
	bne FestivalActive
	TownText 10, 4, FestivalMeet
	jmp FestivalDismiss
FestivalActive:
	lda.l festival_flags
	and #$1f
	cmp #FEST_READY
	bne FestivalMissing
	TownText 10, 4, FestivalGoBack
	jmp FestivalDismiss
FestivalMissing:
	lda.l festival_flags
	and #$1f
	cmp #FEST_ACCEPTED
	bne FestivalSome
	TownText 8, 4, FestivalSearch
	bra FestivalList
FestivalSome:
	TownText 8, 4, FestivalProgress
FestivalList:
	lda.l festival_flags
	and #FEST_WICK
	bne FestivalNextGlass
	TownText 11, 4, FestivalWick
FestivalNextGlass:
	lda.l festival_flags
	and #FEST_GLASS
	bne FestivalNextFrame
	TownText 13, 4, FestivalGlass
FestivalNextFrame:
	lda.l festival_flags
	and #FEST_FRAME
	bne FestivalDismiss
	TownText 15, 4, FestivalFrame
FestivalDismiss:
	TownText 20, 4, TownOkay
	plp
	rtl

FestivalTitle: .db "A FESTIVAL MENDED", 0
FestivalMeet: .db "MEET BRAM AT THE BOARD", 0
FestivalPlea: .db "BRAM: NO LIGHT TONIGHT!", 0
FestivalAsk: .db "FIND MY 3 LANTERN PARTS?", 0
FestivalYes: .db "A HELP       B DECLINE", 0
FestivalSearch: .db "BRAM: CHECK THE CRATES", 0
FestivalProgress: .db "BRAM: STILL MISSING...", 0
FestivalWick: .db "WICK NEAR KAEL'S HOUSE", 0
FestivalGlass: .db "GLASS EAST OF THE SQUARE", 0
FestivalFrame: .db "FRAME AT THE SOUTH GATE", 0
FestivalGoBack: .db "RETURN TO BRAM AT BOARD", 0
FestivalReady: .db "BRAM: ALL THREE PARTS!", 0
FestivalGive: .db "A GIVE PARTS   B WAIT", 0
FestivalThanks: .db "BRAM: THE LANTERNS GLOW!", 0
FestivalReserve: .db "BRAM JOINS THE RESERVE", 0
FestivalLio: .db "FIND LIO IN THE SQUARE", 0
FestivalReward: .db "GOT 90G AND 2 POTIONS", 0
FestivalCapacity: .db "MAKE ROOM FOR 90G AND 2P", 0

; LoadStoryMap runs under forced blank. Replace the crates on every reload.
FestivalDraw:
	.accu 8
	.index 8
	lda.l festival_flags
	and #FEST_MENDED
	beq FestivalDrawDone
	rep #$20
	.accu 16
	ldx #4
FestivalDrawLoop:
	lda.l FestivalAddresses,x
	sta $2116
	lda.l FestivalTiles,x
	sta $2118
	inc a
	sta $2118
	lda.l FestivalAddresses,x
	clc
	adc #32
	sta $2116
	lda.l FestivalTiles,x
	inc a
	inc a
	sta $2118
	inc a
	sta $2118
	dex
	dex
	bpl FestivalDrawLoop
	sep #$20
	.accu 8
FestivalDrawDone:
	rtl
FestivalAddresses:
	.dw FESTIVAL_WICK_VRAM, FESTIVAL_GLASS_VRAM, FESTIVAL_FRAME_VRAM
FestivalTiles:
	.dw FESTIVAL_LAMP, FESTIVAL_LAMP+4, FESTIVAL_LAMP+8
