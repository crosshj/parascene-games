; Field speech. Each page has up to two 26-cell lines (1 = newline).
; 2/3 are angle brackets, 4 is a colon. Reserve the final cell of a
; continuing page for the down arrow. A second zero ends the conversation.
.define SCENE_WAKE 1
.define SCENE_JOB 2
.define SCENE_REWARD 3
.macro Speak
	lda #0
	sta.l scene_action
	rep #$20
	.accu 16
	lda #\1
	jmp SceneOpen
.endm

MorningScene:
	.accu 8
	.index 8
	lda #SCENE_WAKE
	sta.l scene_action
	rep #$20
	.accu 16
	lda #WakeText
SceneOpen:
	.accu 16
	sta text_ptr
	ldx #HERO_LYRA
	cmp #LyraMeeting
	beq SceneEntrance
	cmp #LyraAgain
	beq SceneEntrance
	ldx #HERO_THERON
	cmp #TheronEntry
	beq SceneEntrance
	ldx #HERO_MIRA
	cmp #MiraEntry
	bne SceneSpeakerSet
SceneEntrance:
	sep #$20
	.accu 8
	txa
	sta.l scene_actor
	lda facing
	sta.l scene_facing
	lda screen_x
	cmp #216
	lda #2
	bcc SceneTurn
	inc a
SceneTurn:
	sta facing
	lda #0
	sta.l scene_loaded
	sta.l scene_tick
SceneSpeakerSet:
	sep #$20
	.accu 8
	lda #:WakeText
	sta text_ptr+2
	lda #MENU_TONE_SPEECH
	sta.l menu_tone
	stz sign_fade
	stz toast_time
	lda #0
	sta.l scene_tick
	sta.l speech_gfx
	ldy #0
SceneScan:
	lda [text_ptr],y
	iny
	cmp #0
	bne SceneScan
	tya
	rep #$20
	.accu 16
	and #$ff
	clc
	adc text_ptr
	sta.l scene_next
	sep #$20
	.accu 8
	lda [text_ptr],y
	beq SceneLast
	lda #SPEECH_MORE
	bra ScenePublish
SceneLast:
	lda #SPEECH_OPEN
ScenePublish:
	sta sign_open
	sec
	rtl

SceneInput:
	.accu 8
	.index 8
	lda.l scene_actor
	beq SceneNoGuest
	lda.l scene_tick
	cmp #24
	bcs SceneKeys
	inc a
	sta.l scene_tick
	bra SceneKeys
SceneNoGuest:
	; Kael stretches as he wakes.
	lda.l scene_action
	cmp #SCENE_WAKE
	bne SceneKeys
	lda.l scene_tick
	cmp #24
	bcs SceneKeys
	inc a
	sta.l scene_tick
	cmp #7
	bne SceneStill
	lda #1
	sta walk_frame
	bra SceneKeys
SceneStill:
	cmp #19
	bne SceneKeys
	stz walk_frame
SceneKeys:
	; Explicit A/B prompts keep A = confirm and B = decline/leave on their final page.
	lda sign_open
	cmp #SPEECH_MORE
	beq SceneAnyButton
	lda.l scene_action
	cmp #TOWN_PAID_REST
	bcs SceneChoiceKeys
	cmp #SCENE_JOB
	beq SceneChoiceKeys
	cmp #SCENE_REWARD
	beq SceneChoiceKeys
SceneAnyButton:
	; Any non-directional button advances dialogue (edge = AXLR----, edge+1 = BYStSeUDLR).
	lda edge
	ora edge+1
	and #$f0
	beq SceneIdle
	bra SceneAccept
SceneChoiceKeys:
	lda edge
	bmi SceneAccept
	lda edge+1
	bmi SceneClose
	bra SceneIdle
SceneAccept:
	lda sign_open
	cmp #SPEECH_MORE
	bne SceneFinish
	rep #$20
	.accu 16
	lda.l scene_next
	jmp SceneOpen
SceneFinish:
	.accu 8
	lda.l scene_action
	cmp #TOWN_PAID_REST
	bcc SceneStory
	pha
	jsr SceneReset
	pla
	jmp TownServiceAction
SceneStory:
	cmp #SCENE_JOB
	bne ScenePayCheck
	jsr SceneReset
	jmp FestivalAccept
ScenePayCheck:
	cmp #SCENE_REWARD
	bne SceneClose
	jsr SceneReset
	jmp FestivalPay
SceneClose:
	jsr SceneReset
SceneIdle:
	sec
	rtl
SceneReset:
	lda.l scene_actor
	beq SceneFaceDone
	lda.l scene_facing
	sta facing
SceneFaceDone:
	stz sign_open
	stz walk_frame
	lda #0
	sta.l scene_action
	sta.l scene_actor
	sta.l menu_tone
	rts

WakeText:
	.db "KAEL",4,1,2,"yawn",3,0
	.db "KAEL",4,1,"Today is the festival!!",0
	.db "KAEL",4," Guess I better",1,"check out the square...",0,0

; Classic 4-row blue gradient matching the battle window. Unused border
; scanline slots in rows 0 and 3 feed the two 16x16 left-edge sprites.
SpeechPal:
	.dw $0000, $5129, $4d08, $48e7, $596b, $596b, $596b, $554a, $554a, $2084, $49ad, $6ad6, $0000, $1000, $239f, $7fff
	.dw $0000, $554a, $5129, $5129, $5129, $4d08, $4d08, $4d08, $48e7, $2084, $49ad, $6ad6, $0000, $1000, $239f, $7fff
	.dw $0000, $48e7, $48e7, $44c6, $44c6, $44c6, $40a5, $40a5, $40a5, $2084, $49ad, $6ad6, $0000, $1000, $239f, $7fff
	.dw $0000, $3c84, $3c84, $3c84, $3863, $3863, $48e7, $44c6, $40a5, $2084, $49ad, $6ad6, $0000, $1000, $239f, $7fff

; New games keep the shared core's Kael record. Inactive slots are a
; contiguous suffix with zero resources and a non-character ID.
SoloStart:
	.accu 8
	.index 8
	lda #1
	sta.l roster_mask
	sta.l party_count
	lda #0
	sta.l scene_actor
	ldx #3
SoloClear:
	lda #$ff
	sta.l active_ids,x
	lda #0
	sta.l btl_mp,x
	sta.l btl_maxmp,x
	sta.l btl_attack,x
	sta.l btl_weapon,x
	sta.l btl_armor,x
	sta.l btl_level,x
	dex
	bne SoloClear
	ldx #7
SoloWords:
	sta.l btl_hp,x
	sta.l btl_maxhp,x
	sta.l btl_exp,x
	dex
	cpx #1
	bne SoloWords
	rtl

CountParty:
	.accu 8
	.index 16
	ldx #1
CountNext:
	lda.l active_ids,x
	cmp #$ff
	beq CountDone
	inx
	cpx #4
	bne CountNext
CountDone:
	txa
	sta.l party_count
	rts

; A is a permanent character ID. Duplicate visits preserve personal stats.
JoinHero:
	.accu 8
	.index 8
	tax
	lda.l JoinBits,x
	and.l roster_mask
	bne JoinSkip
	lda.l party_count
	cmp #4
	bcc JoinAdd
JoinSkip:
	rts
JoinAdd:
	tay
	lda.l JoinBits,x
	ora.l roster_mask
	sta.l roster_mask
	txa
	phx
	tyx
	sta.l active_ids,x
	plx
	lda.l Initial_mp,x
	phx
	tyx
	sta.l btl_mp,x
	plx
	lda.l Initial_max_mp,x
	phx
	tyx
	sta.l btl_maxmp,x
	plx
	lda.l Initial_attack,x
	phx
	tyx
	sta.l btl_attack,x
	plx
	lda.l Initial_weapon,x
	phx
	tyx
	sta.l btl_weapon,x
	plx
	lda.l Initial_armor,x
	phx
	tyx
	sta.l btl_armor,x
	plx
	lda.l Initial_level,x
	phx
	tyx
	sta.l btl_level,x
	plx
	tya
	asl a
	tay
	txa
	asl a
	tax
	rep #$20
	.accu 16
	lda.l Initial_hp,x
	phx
	tyx
	sta.l btl_hp,x
	plx
	lda.l Initial_max_hp,x
	phx
	tyx
	sta.l btl_maxhp,x
	plx
	lda.l Initial_experience,x
	phx
	tyx
	sta.l btl_exp,x
	plx
	sep #$20
	.accu 8
	lda.l party_count
	inc a
	sta.l party_count
JoinDone:
	rts
JoinBits: .db 1,2,4,8

; A recruit enters from beside Kael. OAM slot 1 normally belongs to the
; forest enemy. Town can borrow its palette and unused tile pair 78/94.
SceneActor:
	.accu 8
	.index 8
	lda sign_open
	cmp #SPEECH_OPEN
	bcc ActorAbsent
	lda.l scene_actor
	beq ActorAbsent
ActorReady:
	lda.l scene_tick
	cmp #16
	bcs ActorStop
	lsr a
	bra ActorStep
ActorStop:
	lda #8
ActorStep:
	sta.l scene_step
	lda screen_x
	cmp #216
	bcs ActorWest
	clc
	adc #28
	sec
	sbc.l scene_step
	rep #$10
	.index 16
	ldx oam_pos
	sta.l field_oam,x
	lda #$3c
	bra ActorHeight
ActorWest:
	sec
	sbc #28
	clc
	adc.l scene_step
	rep #$10
	.index 16
	ldx oam_pos
	sta.l field_oam,x
	lda #$7c
ActorHeight:
	pha
	lda.l scene_tick
	lsr a
	lsr a
	and #1
	clc
	adc screen_y
	sta.l field_oam+1,x
	lda #78
	sta.l field_oam+2,x
	pla
	sta.l field_oam+3,x
	sec
	rtl
ActorAbsent:
	clc
	rtl

UploadSceneActor:
	php
	sep #$30
	.accu 8
	.index 8
	jsr SceneUpload
	lda #1
	sta.l scene_loaded
	plp
	rtl

SceneUpload:
	; Called only from the field sprite pass during blank.
	lda #$e0
	sta $2121
	stz $4300
	lda #$22
	sta $4301
	lda #:PartyPal
	sta $4304
	rep #$20
	.accu 16
	lda #PartyPal
	sta $4302
	lda #32
	sta $4305
	sep #$20
	.accu 8
	lda #1
	sta $420b
	sta $4300
	lda #$18
	sta $4301
	lda #$80
	sta $2115
	lda #:PartyChr
	sta $4304
	lda.l scene_actor
	asl a
	asl a
	tax
	rep #$20
	.accu 16
	lda #$6000+78*16
	jsr SceneStrip
	inx
	inx
	rep #$20
	.accu 16
	lda #$6000+94*16
SceneStrip:
	sta $2116
	lda.l PartyOff,x
	clc
	adc #PartyChr
	sta $4302
	lda #64
	sta $4305
	sep #$20
	.accu 8
	lda #1
	sta $420b
	rts

; Two 16x16 left-edge sprites (tiles 74/76, matching rows 90/92) reuse Kael's
; battle-only windup/strike slots during field speech so a full 32x4 box fits
; inside the 128-sprite OAM table. EnterBattle reloads StoryActorChr.
UploadSpeechCorners:
	php
	sep #$20
	.accu 8
	lda #$80
	sta $2115
	lda #$01
	sta $4300
	lda #$18
	sta $4301
	lda #:SpeechCornerTop
	sta $4304
	rep #$20
	.accu 16
	lda #$6000+74*16
	sta $2116
	lda #SpeechCornerTop
	sta $4302
	lda #128
	sta $4305
	sep #$20
	.accu 8
	lda #1
	sta $420b
	rep #$20
	.accu 16
	lda #$6000+90*16
	sta $2116
	lda #SpeechCornerBot
	sta $4302
	lda #128
	sta $4305
	sep #$20
	.accu 8
	lda #1
	sta $420b
	sta.l speech_gfx
	plp
	rtl

SpeechCornerTop:
	.db $1f, $00, $3f, $1f, $7f, $3f, $e0, $60, $ff, $c0, $c0, $ff, $ff, $ff, $c0, $c0
	.db $00, $1f, $1f, $3f, $20, $7f, $5f, $e0, $bf, $c0, $bf, $c0, $bf, $c0, $80, $ff
	.db $ff, $00, $ff, $ff, $ff, $ff, $00, $00, $ff, $00, $00, $ff, $ff, $ff, $00, $00
	.db $00, $ff, $ff, $ff, $00, $ff, $ff, $00, $ff, $00, $ff, $00, $ff, $00, $00, $ff
	.db $c0, $ff, $c0, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $c0, $c0, $c0, $c0, $c0, $c0
	.db $bf, $c0, $bf, $c0, $bf, $c0, $bf, $c0, $bf, $c0, $80, $ff, $80, $ff, $80, $ff
	.db $00, $ff, $00, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $00, $00, $00, $00, $00, $00
	.db $ff, $00, $ff, $00, $ff, $00, $ff, $00, $ff, $00, $00, $ff, $00, $ff, $00, $ff
SpeechCornerBot:
	.db $ff, $ff, $ff, $c0, $ff, $c0, $ff, $c0, $c0, $ff, $c0, $ff, $c0, $ff, $ff, $ff
	.db $bf, $c0, $80, $c0, $80, $c0, $80, $c0, $80, $c0, $80, $c0, $80, $c0, $80, $c0
	.db $ff, $ff, $ff, $00, $ff, $00, $ff, $00, $00, $ff, $00, $ff, $00, $ff, $ff, $ff
	.db $ff, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00
	.db $ff, $c0, $c0, $ff, $ff, $ff, $c0, $c0, $ff, $c0, $ff, $ff, $80, $7f, $7f, $00
	.db $80, $c0, $80, $c0, $80, $c0, $bf, $c0, $bf, $c0, $80, $ff, $00, $ff, $00, $7f
	.db $ff, $00, $00, $ff, $ff, $ff, $00, $00, $ff, $00, $ff, $ff, $00, $ff, $ff, $00
	.db $00, $00, $00, $00, $00, $00, $ff, $00, $ff, $00, $00, $ff, $00, $ff, $00, $ff
