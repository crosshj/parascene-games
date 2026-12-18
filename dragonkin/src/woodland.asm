; All enemies use BG2 tilemaps. Species IDs 1..N follow enemies.png sheet order; 0 is an empty slot.
.section "Woodland" superfree

WoodInit:
	.accu 8
	.index 8
	lda #0
	sta.l wood_draw_slot
	sta.l wood_draw_row
	lda #1
	sta.l wood_dirty
	lda #0
	sta.l wood_cursor
	sta.l wood_target
	sta.l wood_actor
	sta.l wood_hp+1
	sta.l wood_id+1
	sta.l wood_id
	lda.l scripted_encounter
	beq WoodInitWild
	lda #ENCOUNTER_BRIARWOLF
	bra WoodInitEncounter
WoodInitWild:
	lda.l wood_roll
	and #7
	tax
	lda.l FormationRandomPool,x
WoodInitEncounter:
	sta.l wood_encounter
	tax
	lda.l FormationEncounterCount,x
	sta.l wood_count
	txa
	asl a
	asl a
	asl a
	tax
	lda.l FormationEncounterMembers,x
	sta.l wood_id
	lda.l FormationEncounterMembers+1,x
	sta.l wood_id+1
	lda.l wood_encounter
	tax
	lda.l FormationEncounterLayout,x
	sta.l wood_layout
	asl a
	asl a
	asl a
	tax
	lda.l FormationLayoutPositions,x
	sta.l wood_pos
	lda.l FormationLayoutPositions+1,x
	sta.l wood_pos+1
	lda.l wood_id+1
	beq WoodFirstHp
	tax
	lda.l WoodHp,x
	sta.l wood_hp+1
WoodFirstHp:
	lda.l wood_id
	tax
	lda.l WoodHp,x
	sta.l wood_hp
	bra WoodInitDone
WoodInitDone:
	lda #0
	bra WoodChoose
; The core operates on one HP word. Bind it at dequeue, never at cursor move.
WoodBind:
	lda.l btl_victim
	and #1
WoodChoose:
	tax
	lda.l wood_hp,x
	bne WoodValid
	txa
	eor #1
	tax
WoodValid:
	txa
	sta.l wood_target
	lda.l wood_hp,x
	sta.l btl_enemy
	lda.l wood_id,x
	tax
	lda.l WoodDefense,x
	sta.l core_enemydef
	rtl

; Carry means the entire formation fell. Redirect stale selections to a survivor.
WoodHit:
	lda.l wood_target
	tax
	sta.l wood_damage
	lda.l btl_enemy
	sta.l wood_hp,x
	bne WoodAlive
	lda #0
	sta.l wood_dirty
	sta.l wood_draw_slot
	sta.l wood_draw_row
	lda #1
	sta.l wood_dirty
	txa
	eor #1
	tax
	lda.l wood_hp,x
	beq WoodWon
	sta.l btl_enemy
	txa
	sta.l wood_cursor
	sta.l wood_actor
WoodAlive:
	clc
	rtl
WoodWon:
	sec
	rtl

; The formation shares the enemy queue entry. Living members contribute
; speed and alternate attacks. A lone survivor acts at its own speed.
WoodSpeedSum:
	phx
	ldx #1
	lda #0
	sta $9e
WoodSumLoop:
	lda.l wood_hp,x
	beq WoodSkip
	phx
	lda.l wood_id,x
	tax
	lda.l WoodSpeed,x
	clc
	adc $9e
	sta $9e
	plx
WoodSkip:
	dex
	bpl WoodSumLoop
	lda $9e
	plx
	rtl
WoodStrike:
	lda.l wood_actor
	tax
	lda.l wood_id,x
	tax
	lda.l WoodAttack,x
	rtl
WoodRotate:
	lda.l wood_actor
	eor #1
	tax
	lda.l wood_hp,x
	beq WoodStay
	txa
	sta.l wood_actor
WoodStay:
	rtl
WoodCycle:
	lda edge+1
	and #15
	beq WoodStay
	lda.l wood_cursor
	eor #1
	tax
	lda.l wood_hp,x
	beq WoodStay
	txa
	sta.l wood_cursor
	rtl
WoodName:
	lda.l wood_cursor
	tax
	lda.l wood_id,x
	asl a
	tax
	rep #$20
	.accu 16
	lda.l WoodNames,x
	sta src_c
	sep #$20
	.accu 8
	lda #:WoodNames
	rtl
.ends

.section "Woodland sprites" superfree
WoodPosition:
	php
	sep #$10
	.index 8
	tax
	lda.l wood_pos,x
	and #$0f
	asl a
	asl a
	asl a
	sta $5b
	lda.l wood_pos,x
	lsr a
	lsr a
	lsr a
	lsr a
	asl a
	asl a
	asl a
	sta $5a
	plp
	rtl

; Draw one canvas row per VBlank for each active formation member. The mask is
; row-major, low bit first; refs are consumed only for set bits.
WoodBgDraw:
	php
	rep #$30
	.accu 16
	.index 16
	sep #$20
	.accu 8
	lda.l wood_draw_slot
	sta.l wood_slot
	lda.l wood_draw_row
	sta.l wood_row
	lda #$80
	sta $2115
WoodBgSlot:
	lda.l wood_slot
	tax
	lda.l wood_id,x
	bne WoodBgHasEnemy
	jmp WoodBgNextSlot
WoodBgHasEnemy:
	sta.l wood_curid
	ldx #0
WoodBgFindType:
	lda.l wood_type_species,x
	cmp.l wood_curid
	beq WoodBgTypeFound
	inx
	cpx #BATTLE_MAX_ENEMY_TYPES
	bcc WoodBgFindType
WoodBgTypeFound:
	lda.l wood_type_base,x
	sta.l wood_tilebase
	rep #$20
	.accu 16
	lda.l wood_curid
	and #$00ff
	dec a
	tax
	sep #$20
	.accu 8
	sta.l wood_species
	lda.l WoodWidth,x
	sta.l wood_width
	lda.l WoodHeight,x
	sta.l wood_height
	lda.l wood_slot
	tax
	lda.l wood_pos,x
	and #$0f
	sta.l wood_x
	lda.l wood_pos,x
	lsr a
	lsr a
	lsr a
	lsr a
	sta.l wood_y
	lda.l wood_species
	tax
	lda.l wood_x
	sec
	sbc.l WoodAnchorX,x
	sta.l wood_x
	lda.l wood_y
	sec
	sbc.l WoodAnchorY,x
	sta.l wood_y
	lda.l wood_slot
	tax
	lda.l wood_hp,x
	beq WoodBgDead
	lda #1
	bra WoodBgShow
WoodBgDead:
	lda #0
WoodBgShow:
	sta.l wood_show
	lda.l wood_row
	bne WoodBgPointersReady
	lda.l wood_species
	asl a
	tax
	rep #$20
	.accu 16
	lda.l WoodMaskOffset,x
	sta.l wood_maskptr
	lda.l WoodRefOffset,x
	sta.l wood_refptr
	sep #$20
	.accu 8
	lda #0
	sta.l wood_cell
	sta.l wood_bits
	sta.l wood_maskbyte
WoodBgPointersReady:
	rep #$20
	.accu 16
	lda.l wood_y
	and #$00ff
	asl a
	asl a
	asl a
	asl a
	asl a
	clc
	adc #BTL_BG2_MAP
	sta.l wood_mapaddr
	lda.l wood_x
	and #$00ff
	clc
	adc.l wood_mapaddr
	sta.l wood_mapaddr
	lda.l wood_row
	and #$00ff
	asl a
	asl a
	asl a
	asl a
	asl a
	clc
	adc.l wood_mapaddr
	sta.l wood_mapaddr
	sep #$20
	.accu 8
WoodBgRow:
	lda.l wood_row
	cmp.l wood_height
	bcc WoodBgHasRow
	jmp WoodBgNextSlot
WoodBgHasRow:
	lda #0
	sta.l wood_col
WoodBgCell:
	lda.l wood_col
	cmp.l wood_width
	bcc WoodBgHasCell
	jmp WoodBgEndRow
WoodBgHasCell:
	lda.l wood_cell
	and #$07
	bne WoodBgMaskReady
	rep #$20
	.accu 16
	lda.l wood_maskptr
	tax
	lda.l wood_maskptr
	inc a
	sta.l wood_maskptr
	sep #$20
	.accu 8
	lda.l WoodMasks,x
	sta.l wood_maskbyte
	lda #8
	sta.l wood_bits
WoodBgMaskReady:
	lda.l wood_maskbyte
	lsr a
	sta.l wood_maskbyte
	lda.l wood_bits
	dec a
	sta.l wood_bits
	bcc WoodBgTransparent
	rep #$20
	.accu 16
	lda.l wood_refptr
	tax
	lda.l wood_refptr
	inc a
	sta.l wood_refptr
	sep #$20
	.accu 8
	lda.l WoodRefs,x
	clc
	adc.l wood_tilebase
	sta $005a
	lda.l wood_show
	beq WoodBgTransparent
	bra WoodBgWrite
WoodBgTransparent:
	lda #$02
	sta $005a
	lda #$01
WoodBgWrite:
	rep #$20
	.accu 16
	lda.l wood_mapaddr
	tax
	sep #$20
	.accu 8
	stx $2116
	lda $005a
	sta $2118
	sta $005b
	lda.l wood_slot
	beq WoodBgWritePalFront
	lda #$3d
	bra WoodBgWriteAttr
WoodBgWritePalFront:
	lda #$39
WoodBgWriteAttr:
	sta $2119
	rep #$20
	.accu 16
	lda.l wood_mapaddr
	clc
	adc #1
	sta.l wood_mapaddr
	sep #$20
	.accu 8
	lda.l wood_col
	inc a
	sta.l wood_col
	lda.l wood_cell
	inc a
	sta.l wood_cell
	jmp WoodBgCell
WoodBgEndRow:
	lda.l wood_row
	inc a
	sta.l wood_row
	lda.l wood_row
	cmp.l wood_height
	bcs WoodBgNextSlot
	sta.l wood_draw_row
	jmp WoodBgDone
WoodBgNextSlot:
	lda.l wood_slot
	inc a
	sta.l wood_draw_slot
	lda #0
	sta.l wood_draw_row
	lda.l wood_draw_slot
	cmp #2
	bcc WoodBgDone
	lda #0
	sta.l wood_draw_slot
	sta.l wood_draw_row
	sta.l wood_dirty
WoodBgDone:
	plp
	rtl

; Upload only the active encounter's distinct enemy species (at most
; BATTLE_MAX_ENEMY_TYPES = 3) into the BG2 enemy reserve at VRAM $5020-$57FF
; (1 blank stencil tile + up to 125 art tiles). Must run during forced blank
; after WoodInit has populated wood_encounter.
UploadWood:
	php
	sei
	rep #$30
	.accu 16
	.index 16
	lda #$5020
	sta $2116
	sep #$20
	.accu 8
	lda #$80
	sta $2115
	ldx #0
	lda #0
WoodClearTypes:
	sta.l wood_type_species,x
	sta.l wood_type_base,x
	inx
	cpx #BATTLE_MAX_ENEMY_TYPES
	bcc WoodClearTypes
	; Tile 0 of WoodChr is the dedicated blank stencil tile at $5020 ($0102).
	rep #$20
	.accu 16
	lda #0
	sta.l wood_srcptr
	lda #1
	sta.l wood_tilecnt
	jsr WoodUploadTiles
	sep #$20
	.accu 8
	lda #1
	sta.l wood_vram_next
	; wood_enc_off = wood_encounter * 3 (BATTLE_MAX_ENEMY_TYPES).
	rep #$20
	.accu 16
	lda.l wood_encounter
	and #$00ff
	sta.l wood_enc_off
	asl a
	clc
	adc.l wood_enc_off
	sta.l wood_enc_off
	sep #$20
	.accu 8
	lda #0
	sta.l wood_type_idx
WoodUploadTypeLoop:
	rep #$20
	.accu 16
	lda.l wood_type_idx
	and #$00ff
	cmp #BATTLE_MAX_ENEMY_TYPES
	bcs WoodUploadDone
	clc
	adc.l wood_enc_off
	tax
	sep #$20
	.accu 8
	lda.l FormationEncounterTypes,x
	beq WoodUploadDone
	sta.l wood_curid
	rep #$20
	.accu 16
	lda.l wood_type_idx
	and #$00ff
	tax
	sep #$20
	.accu 8
	lda.l wood_curid
	sta.l wood_type_species,x
	; BG2 CHR base is $4000, so $5020 is tile $0102; offset wood_vram_next -> low byte + $02.
	lda.l wood_vram_next
	clc
	adc #$02
	sta.l wood_type_base,x
	rep #$20
	.accu 16
	lda.l wood_curid
	and #$00ff
	dec a
	tax
	lda.l WoodSpeciesUniqueCount,x
	and #$00ff
	sta.l wood_tilecnt
	sep #$20
	.accu 8
	clc
	adc.l wood_vram_next
	sta.l wood_vram_next
	rep #$20
	.accu 16
	txa
	asl a
	tax
	lda.l WoodSpeciesChrOffset,x
	sta.l wood_srcptr
	lda.l wood_tilecnt
	beq WoodUploadNextType
	jsr WoodUploadTiles
WoodUploadNextType:
	sep #$20
	.accu 8
	lda.l wood_type_idx
	inc a
	sta.l wood_type_idx
	jmp WoodUploadTypeLoop
WoodUploadDone:
	plp
	rtl

; Expand wood_tilecnt 3bpp tiles starting at WoodChr + wood_srcptr to 4bpp VRAM.
; Expects and returns .accu 16, .index 16 with wood_tilecnt > 0.
WoodUploadTiles:
	.accu 16
	.index 16
WoodUploadTile:
	ldy #8
WoodUploadPlanes01:
	lda.l wood_srcptr
	tax
	sep #$20
	.accu 8
	lda.l WoodChr,x
	sta $2118
	inx
	lda.l WoodChr,x
	sta $2119
	inx
	rep #$20
	.accu 16
	txa
	sta.l wood_srcptr
	dey
	bne WoodUploadPlanes01
	ldy #8
WoodUploadPlane2:
	lda.l wood_srcptr
	tax
	sep #$20
	.accu 8
	lda.l WoodChr,x
	sta $2118
	stz $2119
	inx
	rep #$20
	.accu 16
	txa
	sta.l wood_srcptr
	dey
	bne WoodUploadPlane2
	lda.l wood_tilecnt
	dec a
	sta.l wood_tilecnt
	bne WoodUploadTile
	rts

; Per-instance palettes occupy BG palette rows 6 and 7. Their normal, hit,
; and attack variants share the same 3bpp tile graphics.
; Reapply per-slot palette variants with direct CGRAM writes. Keep the saved
; index width consistent with PHX/PHY so returns remain balanced.
WoodBattlePalettes:
	php
	rep #$30
	phx
	phy
	.accu 16
	.index 16
	ldx #0
	sep #$20
	.accu 8
	lda #0
	sta.l wood_slot
	rep #$20
	.accu 16
WoodPaletteSlot:
	lda.l wood_slot
	and #$00ff
	tax
	lda.l wood_id,x
	and #$00ff
	bne WoodPaletteHasEnemy
	jmp WoodPaletteNext
WoodPaletteHasEnemy:
	dec a
	sta $005a
	asl a
	clc
	adc $005a
	asl a
	asl a
	asl a
	asl a
	asl a
	sta.l wood_paloffset
	sep #$20
	.accu 8
	lda.l wood_slot
	sta.l wood_slot
	lda #0
	sta.l wood_variant
	lda.l btl_dtarget
	bne WoodPaletteAttackCheck
	lda.l btl_dtime
	cmp #57
	bcc WoodPaletteAttackCheck
	lda.l wood_damage
	cmp.l wood_slot
	bne WoodPaletteAttackCheck
	lda #1
	sta.l wood_variant
	bra WoodPaletteVariantOffset
WoodPaletteAttackCheck:
	lda.l btl_busy
	cmp #4
	bne WoodPaletteVariantOffset
	lda.l wood_actor
	cmp.l wood_slot
	bne WoodPaletteVariantOffset
	lda.l btl_hold
	cmp #25
	bcc WoodPaletteVariantOffset
	dec a
	and #4
	beq WoodPaletteVariantOffset
	lda #2
	sta.l wood_variant
WoodPaletteVariantOffset:
	rep #$20
	.accu 16
	lda.l wood_variant
	and #$00ff
	asl a
	asl a
	asl a
	asl a
	asl a
	clc
	adc.l wood_paloffset
	sta.l wood_paloffset
	sep #$20
	.accu 8
	lda.l wood_slot
	cmp #1
	beq WoodPaletteBack
	lda #$60
	bra WoodPaletteAddress
WoodPaletteBack:
	lda #$70
WoodPaletteAddress:
	sta $2121
	rep #$20
	.accu 16
	lda.l wood_paloffset
	tax
	sep #$20
	.accu 8
	lda #32
	sta.l wood_palcount
WoodPaletteByte:
	lda.l WoodPal,x
	sta $2122
	inx
	lda.l wood_palcount
	dec a
	sta.l wood_palcount
	bne WoodPaletteByte
WoodPaletteNext:
	sep #$20
	.accu 8
	lda.l wood_slot
	inc a
	sta.l wood_slot
	cmp #2
	bcs WoodPaletteDone
	rep #$20
	.accu 16
	jmp WoodPaletteSlot
WoodPaletteDone:
	ply
	plx
	plp
	rtl

; Must only be called during VBlank (never mid-frame during forced blank), so
; HDMA channel 7 initializes its table address and line counter at scanline 0.
WoodMenuPalHdma:
	php
	rep #$20
	.accu 16
	lda #$2103
	sta $4370
	lda #BattleMenuPalHdma & $ffff
	sta $4372
	sep #$20
	.accu 8
	lda #:BattleMenuPalHdma
	sta $4374
	lda #$80
	sta $420c
	plp
	rtl
.ends
