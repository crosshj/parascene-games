; Field speech. Each page has up to two 26-cell lines (1 = newline).
; 2/3 are angle brackets, 4 is a colon. Reserve the final cell of a
; continuing page for the down arrow. A second zero ends the conversation.
.define SCENE_WAKE 1
.define SCENE_CHOOSE 7
; Prefix a speech page with this cue for a temporary party speaker.
; Resident characters already on the map use plain pages.
.macro StepOut
	.db 6, \1
.endm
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

.macro StorySpeak
	lda #0
	sta.l scene_action
	rep #$20
	.accu 16
	lda #Scene_\1
	jmp DirectorContinue
.endm

MorningScene:
	.accu 8
	.index 8
	lda #SCENE_WAKE
	sta.l scene_action
	rep #$20
	.accu 16
	lda #Scene_WakeText
	jmp DirectorContinue
SceneOpen:
	.accu 16
	sta text_ptr
	sep #$20
	.accu 8
	lda #:WakeText
	sta text_ptr+2
	lda #0
	sta.l scene_exit
	ldy #0
	lda [text_ptr],y
	cmp #6
	bne SceneSpeakerSet
	iny
	lda [text_ptr],y
	tax
	rep #$20
	.accu 16
	inc text_ptr
	inc text_ptr
SceneEntrance:
	sep #$20
	.accu 8
	; A reserve speaker can step out, even when absent from active_ids.
	lda.l JoinBits,x
	and.l roster_mask
	beq SceneSpeakerSet
	txa
	sta.l scene_actor
	lda facing
	sta.l scene_facing
	; Keep the guest on the free side during a horizontal interaction.
	lda screen_x
	cmp #20
	bcc SceneGuestEast
	cmp #216
	bcs SceneGuestWest
	jsr SubjectHere
	bcc SceneGuestEast
	lda facing
	cmp #2
	bne SceneGuestEast
SceneGuestWest:
	lda #3
	bra SceneTurn
SceneGuestEast:
	lda #2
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

; Mode 3 intertitles. Enter from black with story font resident.
; CardLine takes a tile row (0-27), ink and up to 32 ASCII characters.
; PlayCard takes hold frames, frames per brightness step and black pause.
.define CARD_WHITE $0000
.define CARD_MUTED $0400
.macro CardLine
	bra @draw\@
@text\@:
	.db \3
@draw\@:
	rep #$20
	.accu 16
	lda #$5800+32*\1+((32-(@draw\@-@text\@))/2)
	sta $2116
	sep #$20
	.accu 8
	ldy #0
@next\@:
	tya
	tax
	lda.l @text\@,x
	tax
	lda.l MenuGlyph,x
	sta $2118
	lda #(\2 >> 8)
	sta $2119
	iny
	cpy #@draw\@-@text\@
	bne @next\@
.endm

.macro PlayCard
	lda #\2
	sta.l scene_tick
	jsr CardReveal
	rep #$10
	.index 16
	ldx #\1
@hold\@:
	wai
	dex
	bne @hold\@
	sep #$10
	.index 8
	jsr CardHide
	ldx #\3
@pause\@:
	wai
	dex
	bne @pause\@
.endm

.include "cards.inc"

EndCards:
	lda #0
	sta.l field_ui
	jsl RestoreAfterTitleCards
	rtl

BeginCards:
	sei
	stz $4200
	stz $420c
	lda #$80
	sta $2100
	lda #TITLE_CARD_UI
	sta.l field_ui
	lda #3
	sta $2105
	lda #$60
	sta $210b
	lda #$58
	sta $2108
	lda #2
	sta $212c
	stz $212d
	stz $210f
	stz $210f
	stz $2110
	stz $2110
	; Both palettes black out the menu glyph's scanline fills.
	stz $2121
	ldx #0
CardPalette:
	lda.l CardColors,x
	sta $2122
	inx
	cpx #64
	bne CardPalette
ClearCard:
	stz $4200
	lda #$80
	sta $2100
	sta $2115
	rep #$30
	.accu 16
	.index 16
	lda #$5800
	sta $2116
	ldx #1024
	lda #MENU_FILL
CardBlank:
	sta $2118
	dex
	bne CardBlank
	sep #$30
	.accu 8
	.index 8
	rts

CardReveal:
	stz $2100
	lda #$81
	sta $4200
	cli
	ldx #0
CardUp:
	jsr CardStep
	inx
	cpx #16
	bne CardUp
	rts
CardHide:
	ldx #15
CardDown:
	jsr CardStep
	dex
	bpl CardDown
	rts
CardStep:
	lda.l scene_tick
	tay
CardWait:
	wai
	dey
	bne CardWait
	txa
	sta $2100
	rts
CardColors:
	.dsb 30,0
	.dw $7fff
	.dsb 30,0
	.dw $6318

SceneInput:
	.accu 8
	.index 8
	lda.l scene_action
	cmp #SCENE_CHOOSE
	bne SceneCheckMusic
	jmp DirectorChoosing
SceneCheckMusic:
	rep #$20
	.accu 16
	lda text_ptr
	cmp #DawnMusic
	sep #$20
	.accu 8
	bne SceneCheckExit
	jmp SongListen
SceneCheckExit:
	lda.l scene_exit
	beq SceneCheckGuest
	lda.l scene_tick
	beq SceneReturned
	dec a
	sta.l scene_tick
	sec
	rtl
SceneReturned:
	lda.l scene_facing
	sta facing
	lda #0
	sta.l scene_actor
	sta.l scene_exit
	jmp SceneAdvance
SceneCheckGuest:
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
	beq SceneWait
	bra SceneAccept
SceneChoiceKeys:
	lda edge
	bmi SceneAccept
	lda edge+1
	bpl SceneWait
	jmp SceneClose
SceneWait:
	sec
	rtl
SceneAccept:
	lda.l scene_actor
	beq SceneAdvance
	lda #1
	sta.l scene_exit
	lda.l scene_tick
	cmp #10
	bcc SceneIdle
	lda #10
	sta.l scene_tick
	bra SceneIdle
SceneAdvance:
	sep #$20
	.accu 8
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
	beq ScenePayNow
	cmp #SCENE_WOLF_FIGHT
	bne SceneWellCheck
	jmp PlateauFightDone
SceneWellCheck:
	cmp #SCENE_WOLF_TALK
	bne SceneClose
	jmp PlateauTalkDone
ScenePayNow:
	jsr SceneReset
	jmp FestivalPay
SceneClose:
	jsr SceneReset
	jsl DirectorUpdate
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
JoinBits: .db 1,2,4,8,16

; A recruit enters from beside Kael. OAM slot 1 normally belongs to the
; forest enemy. Town can borrow its palette and unused tile pair 78/94.
SceneActor:
	.accu 8
	.index 8
	lda sign_open
	cmp #SPEECH_OPEN
	bcs ActorSpeech
	clc
	rtl
ActorSpeech:
	lda.l scene_actor
	beq ActorAbsent
ActorReady:
	; Ease out from behind Kael, then traverse the same arc in reverse.
	lda.l scene_tick
	cmp #10
	bcc ActorMoving
	lda #10
ActorMoving:
	tax
	lda.l ActorDistance,x
ActorStep:
	sta.l scene_step
	lda facing
	cmp #3
	lda screen_x
	bcs ActorWest
	clc
	adc.l scene_step
	rep #$10
	.index 16
	ldx oam_pos
	sta.l field_oam,x
	lda #$3c
	bra ActorHeight
ActorWest:
	sec
	sbc.l scene_step
	rep #$10
	.index 16
	ldx oam_pos
	sta.l field_oam,x
	lda #$7c
ActorHeight:
	pha
	phx
	lda.l scene_tick
	rep #$20
	.accu 16
	and #$ff
	tax
	sep #$20
	.accu 8
	lda screen_y
	sec
	sbc.l ActorLift,x
	plx
	sta.l field_oam+1,x
	lda #78
	sta.l field_oam+2,x
	lda map_id
	bne ActorDefaultPal
	; The forest has a dedicated party palette. Preserve facing.
	pla
	and #$f1
	ora #$02
	bra ActorSetPal
ActorDefaultPal:
	pla
ActorSetPal:
	sta.l field_oam+3,x
	sec
	rtl
ActorAbsent:
	clc
	rtl

ActorDistance: .db 0,2,5,8,11,14,16,18,19,20,20
ActorLift: .db 0,1,2,3,4,4,3,2,1,0
	.dsb 15,0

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
	lda map_id
	beq SceneUploadChr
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
SceneUploadChr:
	lda #1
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

; Field-only names 70-77 and 86-93. The paired bars have a transparent
; outer row so the 16x16 sprites never count against the text scanlines.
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
	lda #$6000+70*16
	sta $2116
	lda #SpeechCornerTop
	sta $4302
	lda #256
	sta $4305
	sep #$20
	.accu 8
	lda #1
	sta $420b
	rep #$20
	.accu 16
	lda #$6000+86*16
	sta $2116
	lda #SpeechCornerBot
	sta $4302
	lda #256
	sta $4305
	sep #$20
	.accu 8
	lda #1
	sta $420b
	sta.l speech_gfx
	plp
	rtl

SpeechCornerTop:
	.dsb 64,0
	.incbin "story-actor.chr" skip MENU_B*32 read 32
	.incbin "story-actor.chr" skip MENU_B*32 read 32
	.db $1f, $00, $3f, $1f, $7f, $3f, $e0, $60, $ff, $c0, $c0, $ff, $ff, $ff, $c0, $c0
	.db $00, $1f, $1f, $3f, $20, $7f, $5f, $e0, $bf, $c0, $bf, $c0, $bf, $c0, $80, $ff
	.db $ff, $00, $ff, $ff, $ff, $ff, $00, $00, $ff, $00, $00, $ff, $ff, $ff, $00, $00
	.db $00, $ff, $ff, $ff, $00, $ff, $ff, $00, $ff, $00, $ff, $00, $ff, $00, $00, $ff
	.db $c0, $ff, $c0, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $c0, $c0, $c0, $c0, $c0, $c0
	.db $bf, $c0, $bf, $c0, $bf, $c0, $bf, $c0, $bf, $c0, $80, $ff, $80, $ff, $80, $ff
	.db $00, $ff, $00, $ff, $ff, $ff, $ff, $ff, $ff, $ff, $00, $00, $00, $00, $00, $00
	.db $ff, $00, $ff, $00, $ff, $00, $ff, $00, $ff, $00, $00, $ff, $00, $ff, $00, $ff
SpeechCornerBot:
	.incbin "story-actor.chr" skip MENU_T*32 read 32
	.incbin "story-actor.chr" skip MENU_T*32 read 32
	.dsb 64,0
	.db $ff, $ff, $ff, $c0, $ff, $c0, $ff, $c0, $c0, $ff, $c0, $ff, $c0, $ff, $ff, $ff
	.db $bf, $c0, $80, $c0, $80, $c0, $80, $c0, $80, $c0, $80, $c0, $80, $c0, $80, $c0
	.db $ff, $ff, $ff, $00, $ff, $00, $ff, $00, $00, $ff, $00, $ff, $00, $ff, $ff, $ff
	.db $ff, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00, $00
	.db $ff, $c0, $c0, $ff, $ff, $ff, $c0, $c0, $ff, $c0, $ff, $ff, $80, $7f, $7f, $00
	.db $80, $c0, $80, $c0, $80, $c0, $bf, $c0, $bf, $c0, $80, $ff, $00, $ff, $00, $7f
	.db $ff, $00, $00, $ff, $ff, $ff, $00, $00, $ff, $00, $ff, $ff, $00, $ff, $ff, $00
	.db $00, $00, $00, $00, $00, $00, $ff, $00, $ff, $00, $00, $ff, $00, $ff, $00, $ff
