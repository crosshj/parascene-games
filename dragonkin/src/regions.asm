; Active regional objective. Rebuilt on milestone changes and diary loads.
; RegionalSteps: position, scene, journal offset, recruited mask (words),
; then map, x, y, forms, sprite pointer (word), solidity. No new save fields.
RegionProject:
	rep #$30
	.accu 16
	.index 16
	lda #0
	sta.l region_scene
	sta.l subject_chr
	sta.l region_journal
	ldx #0
RegionFind:
	lda.l RegionalSteps,x
	cmp #$ffff
	beq RegionNone
	cmp.l campaign_position
	beq RegionMatch
	bcs RegionNone
	txa
	clc
	adc #15
	tax
	bra RegionFind
RegionNone:
	sep #$20
	.accu 8
	lda #$ff
	sta.l region_map
	lda #0
	sta.l region_forms
	rts
RegionMatch:
	.accu 16
	lda.l RegionalSteps+2,x
	sta.l region_scene
	lda.l RegionalSteps+4,x
	sta.l region_journal
	lda.l RegionalSteps+6,x
	ora.l roster_mask
	sta.l roster_mask
	lda.l RegionalSteps+8,x
	sta.l region_map
	lda.l RegionalSteps+10,x
	sta.l region_y
	lda.l RegionalSteps+12,x
	sta.l subject_chr
	sep #$20
	.accu 8
	lda.l RegionalSteps+14,x
	sta.l subject_solid
	lda #0
	sta.l subject_blocking
	rts

; A when facing the subject or standing on its cell. Do not steal other A presses.
RegionInteract:
	.accu 8
	.index 8
	lda map_id
	cmp #FIRST_VILLAGE_MAP
	bcc CheckRegionSubject
	cmp #FIRST_SERVICE_MAP
	bcs CheckRegionSubject
	lda tile_y
	cmp #22
	bne CheckRegionSubject
	; The sign straddles columns 15 and 16.
	lda tile_x
	sec
	sbc #15
	cmp #2
	bcs CheckRegionSubject
	lda #0
	sta.l scene_action
	lda map_id
	sec
	sbc #FIRST_VILLAGE_MAP
	asl a
	tax
	rep #$20
	.accu 16
	lda.l VillageSigns,x
	jsl SceneOpen
	sec
	rts
CheckRegionSubject:
	.accu 8
	lda.l region_map
	cmp map_id
	bne RegionMiss
	lda.l region_x
	cmp tile_x
	bne RegionUnderfoot
	lda.l region_y
	cmp tile_y
	beq RegionStart
RegionUnderfoot:
	rep #$20
	.accu 16
	lda player_x+1
	clc
	adc #FEET_X+(FEET_W-1)/2
	lsr a
	lsr a
	lsr a
	lsr a
	sep #$20
	.accu 8
	cmp.l region_x
	bne RegionMiss
	rep #$20
	.accu 16
	lda player_y+1
	clc
	adc #FEET_Y+2
	lsr a
	lsr a
	lsr a
	lsr a
	sep #$20
	.accu 8
	cmp.l region_y
	bne RegionMiss
RegionStart:
	rep #$20
	.accu 16
	lda.l region_scene
	jsl DirectorStart
	sec
	rts
RegionMiss:
	clc
	rts

RegionJournal:
	.accu 16
	.index 16
	tay
	sep #$20
	.accu 8
	ldx #4*32+4
	jsr RegionLine
	ldx #8*32+4
RegionBody:
	phx
	jsr RegionLine
	tyx
	lda.l RegionalSteps,x
	plx
	cmp #0
	beq RegionPrinted
	rep #$20
	.accu 16
	txa
	clc
	adc #64
	tax
	sep #$20
	.accu 8
	bra RegionBody
RegionPrinted:
	sec
	rts
RegionLine:
	phx
	tyx
	lda.l RegionalSteps,x
	plx
	iny
	cmp #0
	beq RegionLineEnd
	sta.l ui_text,x
	inx
	bra RegionLine
RegionLineEnd:
	rts
