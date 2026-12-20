; Lyra holds the plateau wolf on Veyrwood map 0. Bits 64 and 128 of
; song_flags persist the fight and the well talk across diary saves.
.define PLATEAU_LYRA_X 14
.define PLATEAU_LYRA_Y 4
.define PLATEAU_WOLF_X 16
.define PLATEAU_WOLF_Y 4
; Field-only 16x16 names. Each uses n,n+1 and n+16,n+17.
.define FOREST_ELDER_TILE 66
.define PLATEAU_LYRA_TILE 68
.define SCENE_WOLF_FIGHT 4
.define SCENE_WOLF_TALK 5

; Carry set when Lyra is still standing on the plateau.
PlateauLyraHere:
	.accu 8
	lda map_id
	bne PlateauGone
	lda.l song_flags
	and #WOLF_DONE+VERSE_LYRA
	bne PlateauGone
	sec
	rts
PlateauGone:
	clc
	rts

; Carry set when the wolf is still facing her.
PlateauWolfHere:
	.accu 8
	jsr PlateauLyraHere
	bcc PlateauGone
	lda.l festival_flags
	and #FEST_MENDED
	beq PlateauGone
	lda.l song_flags
	and #WOLF_BEATEN
	bne PlateauGone
	sec
	rts

; FrontTile is the faced cell. Either of them starts the talk.
PlateauInteract:
	.accu 8
	.index 8
	lda map_id
	bne PlateauMiss
	jsr PlateauLyraHere
	bcc PlateauMiss
	lda tile_x
	cmp #PLATEAU_LYRA_X
	bne PlateauWolfTalkCheck
	lda tile_y
	cmp #PLATEAU_LYRA_Y
	beq PlateauTalk
PlateauWolfTalkCheck:
	jsr PlateauWolfHere
	bcc PlateauMiss
	lda tile_x
	cmp #PLATEAU_WOLF_X
	bne PlateauMiss
	lda tile_y
	cmp #PLATEAU_WOLF_Y
	bne PlateauMiss
PlateauTalk:
	lda.l festival_flags
	and #FEST_MENDED
	beq PlateauHelloOpen
	lda.l song_flags
	and #VERSE_LIO
	bne PlateauQuestTalk
	lda #0
	sta.l scene_action
	rep #$20
	.accu 16
	lda #PlateauWaitSong
	jmp SceneOpen
PlateauHelloOpen:
	.accu 8
	lda #0
	sta.l scene_action
	rep #$20
	.accu 16
	lda #PlateauHello
	jmp SceneOpen
PlateauQuestTalk:
	.accu 8
	lda.l song_flags
	and #WOLF_BEATEN
	bne PlateauWellTalk
	lda #SCENE_WOLF_FIGHT
	sta.l scene_action
	rep #$20
	.accu 16
	lda #PlateauWolfTalk
	jmp SceneOpen
PlateauWellTalk:
	.accu 8
	lda #SCENE_WOLF_TALK
	sta.l scene_action
	rep #$20
	.accu 16
	lda #PlateauWellText
	jmp SceneOpen
PlateauMiss:
	.accu 8
	jmp ForestQuestInteract

PlateauFightDone:
	.accu 8
	jsr SceneReset
	lda #HERO_LYRA
	jsr JoinHero
	lda #ENCOUNTER_PLATEAU_WOLF
	sta.l scripted_encounter
	jsl StartFieldBattleFar
	sec
	rtl

PlateauTalkDone:
	.accu 8
	jsr SceneReset
	lda.l song_flags
	ora #WOLF_DONE+VERSE_LYRA
	sta.l song_flags
	sec
	rtl

; Called from the field return after a scripted fight.
PlateauWolfReturn:
	.accu 8
	.index 8
	lda.l scripted_encounter
	cmp #ENCOUNTER_PLATEAU_WOLF
	bne PlateauReturnDone
	lda #0
	sta.l scripted_encounter
	lda.l song_flags
	and #WOLF_BEATEN
	beq PlateauReturnDone
	lda #SCENE_WOLF_TALK
	sta.l scene_action
	rep #$20
	.accu 16
	lda #PlateauWellText
	jmp SceneOpen
PlateauReturnDone:
	rtl

; Carry set when this map cell is occupied by Lyra or the wolf.
; A/X/Y stay 16-bit for StoryColSolid.
PlateauSolid:
	.accu 16
	.index 16
	sep #$20
	.accu 8
	jsr PlateauLyraHere
	bcc PlateauSolidNo
	lda tile_x
	cmp #PLATEAU_LYRA_X
	bne PlateauSolidWolf
	lda tile_y
	cmp #PLATEAU_LYRA_Y
	beq PlateauSolidYes
PlateauSolidWolf:
	jsr PlateauWolfHere
	bcc PlateauSolidNo
	lda tile_x
	cmp #PLATEAU_WOLF_X
	bne PlateauSolidNo
	lda tile_y
	cmp #PLATEAU_WOLF_Y
	bne PlateauSolidNo
PlateauSolidYes:
	rep #$20
	.accu 16
	sec
	rts
PlateauSolidNo:
	rep #$20
	.accu 16
	clc
	rts

; Draw only residents of this map. The interaction and collision paths
; consult the same presence predicates.
DrawFieldActors:
	php
	sep #$20
	.accu 8
	rep #$10
	.index 16
	lda map_id
	bne FieldActorsDone
	FieldActor FOREST_ELDER_X, FOREST_ELDER_Y, FOREST_ELDER_TILE, $3c
	jsr PlateauLyraHere
	bcc FieldActorsDone
	FieldActor PLATEAU_LYRA_X, PLATEAU_LYRA_Y, PLATEAU_LYRA_TILE, $32
	jsr PlateauWolfHere
	bcc FieldActorsDone
	FieldActor PLATEAU_WOLF_X, PLATEAU_WOLF_Y, 64, $7c
FieldActorsDone:
	lda oam_n
	sta resident_end
	plp
	rtl

; Forced blank. Upload the two rows of the party stand.
UploadPlateauLyra:
	php
	sep #$30
	.accu 8
	.index 8
	lda map_id
	beq PlateauUploadStart
	plp
	rtl
PlateauUploadStart:
	; Map 0 reserves CGRAM $90-$9f. No IRQ or sign palette sharing.
	lda #$90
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
	lda #$80
	sta $2115
	lda #$01
	sta $4300
	lda #$18
	sta $4301
	lda #:PartyChr
	sta $4304
	rep #$20
	.accu 16
	lda #$6000+PLATEAU_LYRA_TILE*16
	sta $2116
	lda.l PartyOff+4
	clc
	adc #PartyChr
	sta $4302
	lda #64
	sta $4305
	sep #$20
	.accu 8
	lda #$01
	sta $420b
	rep #$20
	.accu 16
	lda #$6000+(PLATEAU_LYRA_TILE+16)*16
	sta $2116
	lda.l PartyOff+6
	clc
	adc #PartyChr
	sta $4302
	lda #64
	sta $4305
	sep #$20
	.accu 8
	lda #$01
	sta $420b
	plp
	rtl

; Forced blank. Reuse the wolf blink frame only in the field.
UploadForestElder:
	php
	sep #$30
	.accu 8
	.index 8
	lda map_id
	bne ForestElderUploadDone
	lda #$80
	sta $2115
	lda #$01
	sta $4300
	lda #$18
	sta $4301
	lda #:ForestElderChr
	sta $4304
	rep #$20
	.accu 16
	lda #$6000+FOREST_ELDER_TILE*16
	sta $2116
	lda #ForestElderChr
	sta $4302
	lda #64
	sta $4305
	sep #$20
	.accu 8
	lda #$01
	sta $420b
	rep #$20
	.accu 16
	lda #$6000+(FOREST_ELDER_TILE+16)*16
	sta $2116
	lda #ForestElderChr+64
	sta $4302
	lda #64
	sta $4305
	sep #$20
	.accu 8
	lda #$01
	sta $420b
ForestElderUploadDone:
	plp
	rtl

; Keep the region name off Lyra and the wolf. $003e is the name width in pixels.
PlateauToastClear:
	php
	sep #$20
	.accu 8
	rep #$10
	.index 16
	lda map_id
	bne PlateauToastDone
	jsr PlateauLyraHere
	bcc PlateauToastDone
	lda #PLATEAU_LYRA_X
	sta $0082
	lda #PLATEAU_LYRA_Y
	sta $0083
	jsr PlateauToastHit
	bcs PlateauToastFlip
	jsr PlateauWolfHere
	bcc PlateauToastDone
	lda #PLATEAU_WOLF_X
	sta $0082
	lda #PLATEAU_WOLF_Y
	sta $0083
	jsr PlateauToastHit
	bcc PlateauToastDone
PlateauToastFlip:
	lda text_x
	cmp #8
	beq PlateauToastRight
	lda #8
	sta text_x
	bra PlateauToastDone
PlateauToastRight:
	rep #$20
	.accu 16
	lda #240
	sec
	sbc $003e
	sep #$20
	.accu 8
	sta text_x
PlateauToastDone:
	plp
	rtl

; Carry set when the 16x16 actor in $0082/$0083 overlaps the toast.
PlateauToastHit:
	php
	rep #$20
	.accu 16
	lda $0082
	and #$00ff
	asl a
	asl a
	asl a
	asl a
	sec
	sbc camera_x
	sta $0086
	clc
	adc #16
	sta $0088
	lda text_x
	and #$00ff
	cmp $0088
	bcs PlateauToastMiss
	clc
	adc $003e
	cmp $0086
	beq PlateauToastMiss
	bcc PlateauToastMiss
	lda $0083
	and #$00ff
	asl a
	asl a
	asl a
	asl a
	sec
	sbc camera_y
	sta $0086
	clc
	adc #16
	sta $0088
	lda text_y
	and #$00ff
	cmp $0088
	bcs PlateauToastMiss
	clc
	adc #8
	cmp $0086
	beq PlateauToastMiss
	bcc PlateauToastMiss
	plp
	sec
	rts
PlateauToastMiss:
	plp
	clc
	rts

PlateauHello: .db "LYRA",4," The north path is",1,"quiet for now.",0,0
PlateauWaitSong: .db "LYRA",4," Hear Lio in the",1,"square, then come back.",0,0
PlateauWolfTalk:
	.db "LYRA",4," Something must've",1,"driven it off the ridge.",0
	.db "LYRA",4," Help me drive it",1,"back. I'll fight with you.",0
	.db "Lyra joined the party.",0,0
PlateauWellText:
	.db "LYRA",4," My sister sang",1,"that song every winter.",0
	.db "LYRA",4," I sang her verse",1,"all the way home.",0
	.db "LYRA",4," The old well knows",1,"the rest. We should go.",0,0
