; All enemies use BG2 tilemaps. Species IDs 1..N follow enemies.png sheet order; 0 is an empty slot.
.section "Woodland" superfree

WoodInit:
	.accu 8
	.index 8
	lda #0
	sta.l wood_draw_slot
	sta.l wood_draw_row
	sta.l wood_cursor
	sta.l wood_target
	sta.l wood_actor
	sta.l wood_damage
	sta.l wood_melt_ticks
	sta.l wood_melt_mode
	sta.l wood_melt_ready
	sta.l wood_melt_wait
	sta.l wood_melt_rebase
	sta.l wood_exp
	sta.l wood_exp+1
	sta.l wood_crowns
	sta.l wood_crowns+1
	lda #$ff
	sta.l wood_fx_slot
	sta.l wood_fx_want
	sta.l wood_melt_slot
	sta.l wood_melt_step
	lda #0
	ldx #BATTLE_MAX_ENEMIES - 1
WoodInitClear:
	sta.l wood_id,x
	sta.l wood_hp,x
	sta.l wood_pos_x,x
	sta.l wood_pos_y,x
	dex
	bpl WoodInitClear
	lda #1
	sta.l wood_dirty
	lda.l scripted_encounter
	beq WoodInitWild
	cmp #ENCOUNTER_PLATEAU_WOLF
	beq WoodInitWolf
	bra WoodInitBoss
WoodInitWolf:
	lda #ENCOUNTER_BRIARWOLF
	bra WoodInitEncounter
WoodInitBoss:
	lda.l scripted_fight
	bra WoodInitEncounter
WoodInitWild:
	lda map_id
	cmp #FORMATION_MAP_COUNT
	bcc WoodInitMapPool
	lda #0
WoodInitMapPool:
	tax
	lda.l FormationPoolCount,x
	sta.l wood_target
	lda.l FormationPoolOffset,x
	sta.l wood_cursor
	lda.l wood_roll
WoodInitMod:
	cmp.l wood_target
	bcc WoodInitPick
	sec
	sbc.l wood_target
	bra WoodInitMod
WoodInitPick:
	clc
	adc.l wood_cursor
	tax
	lda #0
	sta.l wood_cursor
	sta.l wood_target
	lda.l FormationRandomPool,x
WoodInitEncounter:
	sta.l wood_encounter
	tax
	lda.l FormationEncounterCount,x
	sta.l wood_count
	lda.l FormationEncounterLayout,x
	sta.l wood_layout
	rep #$30
	.accu 16
	.index 16
	lda.l wood_encounter
	and #$00ff
	asl a
	asl a
	asl a
	tax
	ldy #0
	sep #$20
	.accu 8
WoodInitIdLoop:
	lda.l FormationEncounterMembers,x
	phx
	tyx
	sta.l wood_id,x
	plx
	inx
	iny
	cpy #BATTLE_MAX_ENEMIES
	bcc WoodInitIdLoop
	rep #$20
	.accu 16
	lda.l wood_layout
	and #$00ff
	asl a
	asl a
	asl a
	tax
	ldy #0
	sep #$20
	.accu 8
WoodInitPosLoop:
	lda.l FormationLayoutPosX,x
	phx
	tyx
	sta.l wood_pos_x,x
	plx
	lda.l FormationLayoutPosY,x
	phx
	tyx
	sta.l wood_pos_y,x
	plx
	inx
	iny
	cpy #BATTLE_MAX_ENEMIES
	bcc WoodInitPosLoop
	sep #$10
	.index 8
	ldx #0
WoodInitHpLoop:
	lda.l wood_id,x
	beq WoodInitHpNext
	phx
	tax
	lda.l WoodHp,x
	plx
	sta.l wood_hp,x
WoodInitHpNext:
	inx
	cpx #BATTLE_MAX_ENEMIES
	bcc WoodInitHpLoop
	lda.l wood_encounter
	tax
	lda.l FormationSoloHp,x
	beq WoodDefaultHp
	sta.l wood_hp
WoodDefaultHp:
	lda #0
	bra WoodChoose

; Step forward/backward through 0..wood_count-1 from A for the next living foe.
; Returns A = living slot with carry clear, or original A with carry set if none.
WoodNextAlive:
	.accu 8
	.index 8
	phy
	pha
	tax
	lda.l wood_count
	beq WoodScanNone
	tay
WoodNextLoop:
	inx
	txa
	cmp.l wood_count
	bcc WoodNextCheck
	ldx #0
WoodNextCheck:
	lda.l wood_hp,x
	bne WoodScanFound
	dey
	bne WoodNextLoop
WoodScanNone:
	pla
	ply
	sec
	rts
WoodScanFound:
	pla
	txa
	ply
	clc
	rts

WoodPrevAlive:
	.accu 8
	.index 8
	phy
	pha
	tax
	lda.l wood_count
	beq WoodScanNone
	tay
WoodPrevLoop:
	txa
	bne WoodPrevDec
	lda.l wood_count
WoodPrevDec:
	dec a
	tax
	lda.l wood_hp,x
	bne WoodScanFound
	dey
	bne WoodPrevLoop
	bra WoodScanNone

; The core operates on one HP word. Bind it at dequeue, never at cursor move.
WoodBind:
	lda.l btl_victim
	cmp.l wood_count
	bcc WoodChoose
	lda #0
WoodChoose:
	tax
	lda.l wood_hp,x
	bne WoodValid
	txa
	jsr WoodNextAlive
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
	lda.l wood_hp,x
	tay
	lda.l btl_enemy
	sta.l wood_hp,x
	bne WoodAlive
	cpy #0
	beq WoodHitNoExp
	lda.l wood_id,x
	beq WoodHitNoExp
	phx
	asl a
	tax
	rep #$20
	.accu 16
	lda.l wood_exp
	clc
	adc.l WoodExperience,x
	bcc WoodHitExpStore
	lda #$ffff
WoodHitExpStore:
	sta.l wood_exp
	lda.l wood_crowns
	clc
	adc.l WoodCrowns,x
	bcc WoodHitCrownsStore
	lda #$ffff
WoodHitCrownsStore:
	sta.l wood_crowns
	sep #$20
	.accu 8
	plx
WoodHitNoExp:
	txa
	jsr WoodNextAlive
	bcs WoodHitWon
	pha
	lda.l wood_target
	clc
	jsl WoodStartMelt
	lda 1,s
	tax
	lda.l wood_hp,x
	sta.l btl_enemy
	lda.l wood_cursor
	tax
	lda.l wood_hp,x
	bne WoodHitKeepCursor
	lda 1,s
	sta.l wood_cursor
WoodHitKeepCursor:
	lda.l wood_actor
	tax
	lda.l wood_hp,x
	bne WoodHitKeepActor
	lda 1,s
	sta.l wood_actor
WoodHitKeepActor:
	pla
WoodAlive:
	clc
	rtl
WoodHitWon:
	lda.l wood_target
	sec
	jsl WoodStartMelt
WoodWon:
	sec
	rtl

; The formation shares the enemy queue entry. Living members contribute
; speed (clamped at 255) and rotate attacks. A lone survivor acts alone.
WoodSpeedSum:
	phx
	lda #0
	sta $9e
	lda.l wood_count
	beq WoodSumDone
	dec a
	tax
WoodSumLoop:
	lda.l wood_hp,x
	beq WoodSkip
	phx
	lda.l wood_id,x
	tax
	lda.l WoodSpeed,x
	clc
	adc $9e
	bcc WoodSumStore
	lda #$ff
WoodSumStore:
	sta $9e
	plx
WoodSkip:
	dex
	bpl WoodSumLoop
WoodSumDone:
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
	jsr WoodNextAlive
	bcs WoodStay
	sta.l wood_actor
WoodStay:
	rtl
WoodCycle:
	lda edge+1
	and #15
	beq WoodStay
	and #$0a
	bne WoodCyclePrev
	lda.l wood_cursor
	jsr WoodNextAlive
	bcs WoodStay
	sta.l wood_cursor
	rtl
WoodCyclePrev:
	lda.l wood_cursor
	jsr WoodPrevAlive
	bcs WoodStay
	sta.l wood_cursor
	rtl
WoodName:
	lda.l wood_cursor
	tax
	lda.l wood_id,x
WoodSpeciesName:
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
	lda.l wood_pos_x,x
	asl a
	asl a
	asl a
	sta $5b
	lda.l wood_pos_y,x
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
	lda.l wood_melt_mode
	beq WoodBgNotMelting
	lda.l wood_slot
	cmp.l wood_melt_slot
	bne WoodBgNotMelting
	jmp WoodBgNextSlot
WoodBgNotMelting:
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
	txa
	asl a
	asl a
	clc
	adc #$35
	sta.l wood_attr
	lda.l wood_slot
	cmp.l wood_fx_slot
	bne WoodBgAttrReady
	lda #$31
	sta.l wood_attr
WoodBgAttrReady:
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
	lda.l wood_pos_x,x
	sta.l wood_x
	lda.l wood_pos_y,x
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
	lda.l wood_attr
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
	cmp.l wood_count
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

; Copy wood_tilecnt 4bpp tiles starting at WoodChr + wood_srcptr to VRAM.
; Expects and returns .accu 16, .index 16 with wood_tilecnt > 0.
WoodUploadTiles:
	.accu 16
	.index 16
WoodUploadTile:
	ldy #16
WoodUploadWord:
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
	bne WoodUploadWord
	lda.l wood_tilecnt
	dec a
	sta.l wood_tilecnt
	bne WoodUploadTile
	rts

; Species palettes occupy BG2 rows 5-7 ($50-$7F, always normal variant 0).
; BG2 palette 4 ($40-$4F) is the dedicated per-slot flash palette: only the
; single attacking or hit slot has its BG2 tilemap attribute remapped to $31,
; so duplicates of the same species never flash together.
WoodBattlePalettes:
	php
	rep #$30
	phx
	phy
	.accu 16
	.index 16
	lda $005a
	pha
	lda $005c
	pha
	lda $005e
	pha
	lda $0060
	pha
	sep #$20
	.accu 8
	lda #0
	sta.l wood_slot
WoodPaletteSlot:
	rep #$20
	.accu 16
	lda.l wood_slot
	and #$00ff
	tax
	lda.l wood_type_species,x
	and #$00ff
	beq WoodPaletteNext
	dec a
	jsr WoodPalOffset96
	sep #$20
	.accu 8
	lda.l wood_slot
	asl a
	asl a
	asl a
	asl a
	clc
	adc #$50
	jsr WoodCopyPal32
WoodPaletteNext:
	sep #$20
	.accu 8
	lda.l wood_slot
	inc a
	sta.l wood_slot
	cmp #BATTLE_MAX_ENEMY_TYPES
	bcc WoodPaletteSlot

	; Determine active per-slot flash (hit takes priority over enemy attack).
	lda #$ff
	sta.l wood_fx_want
	lda #0
	sta.l wood_fx_var
	lda.l btl_dtarget
	bne WoodFxAttackCheck
	lda.l btl_dtime
	cmp #57
	bcc WoodFxAttackCheck
	lda.l wood_damage
	cmp.l wood_count
	bcs WoodFxAttackCheck
	sta.l wood_fx_want
	lda #1
	sta.l wood_fx_var
	bra WoodFxApply
WoodFxAttackCheck:
	lda.l btl_busy
	cmp #4
	bne WoodFxApply
	lda.l btl_hold
	cmp #25
	bcc WoodFxApply
	lda.l wood_actor
	cmp.l wood_count
	bcs WoodFxApply
	sta.l wood_fx_want
	lda.l btl_hold
	dec a
	and #4
	beq WoodFxApply
	lda #2
	sta.l wood_fx_var
WoodFxApply:
	lda.l wood_fx_want
	cmp #$ff
	beq WoodFxSwapCheck
	rep #$20
	.accu 16
	and #$00ff
	tax
	lda.l wood_id,x
	and #$00ff
	beq WoodFxClearWant
	dec a
	jsr WoodPalOffset96
	stx $005e
	lda.l wood_fx_var
	and #$00ff
	asl a
	asl a
	asl a
	asl a
	asl a
	clc
	adc $005e
	tax
	sep #$20
	.accu 8
	lda #$40
	jsr WoodCopyPal32
	bra WoodFxSwapCheck
WoodFxClearWant:
	sep #$20
	.accu 8
	lda #$ff
	sta.l wood_fx_want
WoodFxSwapCheck:
	lda.l wood_fx_slot
	cmp.l wood_fx_want
	beq WoodPaletteDone
	cmp #$ff
	beq WoodFxSetNew
	jsr WoodSpeciesAttr
	sta.l wood_attr
	lda.l wood_fx_slot
	jsr WoodSetSlotAttr
WoodFxSetNew:
	lda.l wood_fx_want
	cmp #$ff
	beq WoodFxStore
	lda #$31
	sta.l wood_attr
	lda.l wood_fx_want
	jsr WoodSetSlotAttr
WoodFxStore:
	lda.l wood_fx_want
	sta.l wood_fx_slot
WoodPaletteDone:
	rep #$20
	.accu 16
	pla
	sta $0060
	pla
	sta $005e
	pla
	sta $005c
	pla
	sta $005a
	ply
	plx
	plp
	rtl

; Input: A (16-bit) = 0-based species index. Output: X = species * 96.
WoodPalOffset96:
	.accu 16
	.index 16
	sta $005a
	asl a
	clc
	adc $005a
	asl a
	asl a
	asl a
	asl a
	asl a
	tax
	rts

; Input: A (8-bit) = CGRAM index, X (16-bit) = offset into WoodPal.
WoodCopyPal32:
	.accu 8
	.index 16
	sta $2121
	ldy #32
WoodCopyPalLoop:
	lda.l WoodPal,x
	sta $2122
	inx
	dey
	bne WoodCopyPalLoop
	rts

; Input: A (8-bit) = slot (0..7). Output: A = species BG2 high byte ($35/$39/$3d).
WoodSpeciesAttr:
	.accu 8
	.index 16
	rep #$20
	.accu 16
	and #$00ff
	tax
	sep #$20
	.accu 8
	lda.l wood_id,x
	sta.l wood_curid
	ldx #0
WoodSpAttrLoop:
	lda.l wood_type_species,x
	cmp.l wood_curid
	beq WoodSpAttrFound
	inx
	cpx #BATTLE_MAX_ENEMY_TYPES
	bcc WoodSpAttrLoop
	ldx #0
WoodSpAttrFound:
	txa
	asl a
	asl a
	clc
	adc #$35
	rts

; Input: A (8-bit) = slot (0..7).
; Output: $5a = BG2 map word addr, $5c = width, $5d = height, $5e = species-1.
; Carry set if slot is empty.
WoodSlotBaseMap:
	.accu 8
	.index 16
	rep #$20
	.accu 16
	and #$00ff
	tax
	sep #$20
	.accu 8
	lda.l wood_id,x
	beq WoodSlotEmpty
	dec a
	sta $005e
	lda.l wood_pos_x,x
	sta $005a
	lda.l wood_pos_y,x
	sta $005b
	rep #$20
	.accu 16
	lda $005e
	and #$00ff
	tax
	sep #$20
	.accu 8
	lda.l WoodWidth,x
	sta $005c
	lda.l WoodHeight,x
	sta $005d
	lda $005a
	sec
	sbc.l WoodAnchorX,x
	sta $005a
	lda $005b
	sec
	sbc.l WoodAnchorY,x
	rep #$20
	.accu 16
	and #$00ff
	asl a
	asl a
	asl a
	asl a
	asl a
	clc
	adc #BTL_BG2_MAP
	sta $005f
	lda $005a
	and #$00ff
	clc
	adc $005f
	sta $005a
	sep #$20
	.accu 8
	clc
	rts
WoodSlotEmpty:
	sec
	rts

; Rewrite BG2 tilemap attribute high byte ($2119) for one slot.
WoodSetSlotAttr:
	.accu 8
	.index 16
	jsr WoodSlotBaseMap
	bcs WoodSetAttrDone
	lda #$80
	sta $2115
WoodSetAttrRow:
	ldx $005a
	stx $2116
	rep #$20
	.accu 16
	lda $005c
	and #$00ff
	tay
	sep #$20
	.accu 8
	lda.l wood_attr
WoodSetAttrCol:
	sta $2119
	dey
	bne WoodSetAttrCol
	rep #$20
	.accu 16
	lda $005a
	clc
	adc #32
	sta $005a
	sep #$20
	.accu 8
	dec $005d
	bne WoodSetAttrRow
WoodSetAttrDone:
	rts

; Clear one slot's BG2 tilemap cells to the transparent stencil tile ($0102).
WoodClearSlot:
	.accu 8
	.index 16
	jsr WoodSlotBaseMap
	bcs WoodClearDone
	lda #$80
	sta $2115
WoodClearRow:
	ldx $005a
	stx $2116
	rep #$20
	.accu 16
	lda $005c
	and #$00ff
	tay
	sep #$20
	.accu 8
WoodClearCol:
	lda #$02
	sta $2118
	lda #$35
	sta $2119
	dey
	bne WoodClearCol
	rep #$20
	.accu 16
	lda $005a
	clc
	adc #32
	sta $005a
	sep #$20
	.accu 8
	dec $005d
	bne WoodClearRow
WoodClearDone:
	rts

; 4x4 Bayer row masks matching pack_window.py (thresholds 4, 8, 12, 15).
WoodBayerMasks:
	.db $55, $ff, $55, $ff ; step 0: 75% visible
	.db $55, $aa, $55, $aa ; step 1: 50% visible
	.db $00, $aa, $00, $aa ; step 2: 25% visible
	.db $00, $00, $00, $88 ; step 3: 1/16 visible

; Begin per-slot death dissolve. Input: A (8-bit) = slot, C = 1 if final enemy.
WoodStartMelt:
	php
	sep #$30
	.accu 8
	.index 8
	pha
	lda #0
	rol a
	sta.l wood_melt_wait
	lda.l wood_melt_mode
	beq WoodStartMeltFresh
	; If a prior dissolve was still active, let WoodBgDraw sweep that corpse.
	lda #0
	sta.l wood_draw_slot
	sta.l wood_draw_row
	lda #1
	sta.l wood_dirty
WoodStartMeltFresh:
	pla
	sta.l wood_melt_slot
	tax
	lda.l wood_id,x
	sta.l wood_melt_species
	lda #$ff
	sta.l wood_melt_step
	lda #0
	sta.l wood_melt_ready
	sta.l wood_melt_rebase
	lda #20
	sta.l wood_melt_ticks
	; Check unique tile count fits the 125-tile transient WRAM staging buffer.
	lda.l wood_melt_species
	dec a
	tax
	lda.l WoodSpeciesUniqueCount,x
	cmp #126
	bcc WoodStartTileFits
	jmp WoodStartMeltFallback
WoodStartTileFits:
	sta.l wood_tilecnt
	; Check if any other living slot shares this species.
	ldx #0
WoodStartSibLoop:
	txa
	cmp.l wood_count
	bcs WoodStartNoSib
	cmp.l wood_melt_slot
	beq WoodStartSibNext
	lda.l wood_hp,x
	beq WoodStartSibNext
	lda.l wood_id,x
	cmp.l wood_melt_species
	beq WoodStartHasSib
WoodStartSibNext:
	inx
	bra WoodStartSibLoop
WoodStartNoSib:
	; Last survivor of its species: dissolve its VRAM tiles in place.
	ldx #0
WoodStartFindBase:
	lda.l wood_type_species,x
	cmp.l wood_melt_species
	beq WoodStartUseOwn
	inx
	cpx #BATTLE_MAX_ENEMY_TYPES
	bcc WoodStartFindBase
	bra WoodStartMeltFallback
WoodStartUseOwn:
	lda.l wood_type_base,x
	sta.l wood_melt_base
	bra WoodStartComputeDma
WoodStartHasSib:
	; Duplicate still alive: use unused tail of the 126-tile BG2 reserve.
	lda.l wood_vram_next
	clc
	adc.l wood_tilecnt
	cmp #127
	bcs WoodStartMeltFallback
	lda.l wood_vram_next
	clc
	adc #$02
	sta.l wood_melt_base
	lda #1
	sta.l wood_melt_rebase
WoodStartComputeDma:
	rep #$20
	.accu 16
	lda.l wood_tilecnt
	and #$00ff
	asl a
	asl a
	asl a
	asl a
	asl a
	sta.l wood_melt_bytes
	lda.l wood_melt_base
	and #$00ff
	sec
	sbc #$0002
	asl a
	asl a
	asl a
	asl a
	clc
	adc #$5020
	sta.l wood_melt_vram
	sep #$20
	.accu 8
	lda #1
	sta.l wood_melt_mode
	plp
	rtl
WoodStartMeltFallback:
	lda #2
	sta.l wood_melt_mode
	plp
	rtl

; Active-display tick (called from BattleOam). Stages masked 4bpp tiles into
; wood_melt_buf ($7F8000) whenever the dissolve advances to a new Bayer step.
WoodTick:
	php
	sep #$20
	.accu 8
	lda.l wood_melt_mode
	beq WoodTickExit
	lda.l wood_melt_ready
	bne WoodTickExit
	lda.l wood_melt_wait
	beq WoodTickNonFinal
	lda.l btl_ash
	beq WoodTickExit
	cmp #5
	bcs WoodTickRequestClear
	dec a
	bra WoodTickCheckStep
WoodTickNonFinal:
	lda.l wood_melt_ticks
	beq WoodTickRequestClear
	dec a
	sta.l wood_melt_ticks
	cmp #16
	bcs WoodTickExit
	eor #$0f
	lsr a
	lsr a
WoodTickCheckStep:
	cmp.l wood_melt_step
	beq WoodTickExit
	sta.l wood_melt_step
	lda.l wood_melt_mode
	cmp #2
	bne WoodTickBuildBayer
	lda #4
	sta.l wood_melt_ready
WoodTickExit:
	plp
	rtl
WoodTickRequestClear:
	lda #3
	sta.l wood_melt_ready
	plp
	rtl

WoodTickBuildBayer:
	rep #$30
	.accu 16
	.index 16
	phx
	phy
	phb
	lda $005a
	pha
	lda $005c
	pha
	lda $005e
	pha
	lda $0060
	pha
	lda.l wood_melt_step
	and #$00ff
	asl a
	asl a
	tax
	sep #$20
	.accu 8
	lda.l WoodBayerMasks,x
	sta $005a
	sta $005b
	lda.l WoodBayerMasks+1,x
	sta $005c
	sta $005d
	lda.l WoodBayerMasks+2,x
	sta $005e
	sta $005f
	lda.l WoodBayerMasks+3,x
	sta $0060
	sta $0061
	rep #$20
	.accu 16
	lda.l wood_melt_species
	and #$00ff
	dec a
	asl a
	tax
	lda.l WoodSpeciesChrOffset,x
	tax
	ldy #0
	sep #$20
	.accu 8
	lda #$7f
	pha
	plb
	rep #$20
	.accu 16
WoodMaskLoop:
	lda.l WoodChr,x
	and $005a
	sta.w $8000,y ; wood_melt_buf ($7F8000)
	lda.l WoodChr+2,x
	and $005c
	sta.w $8002,y
	lda.l WoodChr+4,x
	and $005e
	sta.w $8004,y
	lda.l WoodChr+6,x
	and $0060
	sta.w $8006,y
	txa
	clc
	adc #8
	tax
	tya
	clc
	adc #8
	tay
	cpy wood_melt_bytes & $ffff
	bcc WoodMaskLoop
	pla
	sta $0060
	pla
	sta $005e
	pla
	sta $005c
	pla
	sta $005a
	plb
	ply
	plx
	sep #$20
	.accu 8
	lda.l wood_melt_rebase
	beq WoodTickReadyDma
	lda #0
	sta.l wood_melt_rebase
	lda #2
	sta.l wood_melt_ready
	plp
	rtl
WoodTickReadyDma:
	lda #1
	sta.l wood_melt_ready
	plp
	rtl

; VBlank upload/clear for active enemy dissolve (called from BattleVBlank).
WoodMeltVBlank:
	php
	sep #$20
	.accu 8
	lda.l wood_melt_ready
	bne WoodMeltVbRun
	plp
	rtl
WoodMeltVbRun:
	rep #$30
	.accu 16
	.index 16
	phx
	phy
	lda $005a
	pha
	lda $005c
	pha
	lda $005e
	pha
	lda $0060
	pha
	lda $0062
	pha
	lda $0064
	pha
	sep #$20
	.accu 8
	lda.l wood_melt_ready
	cmp #3
	beq WoodMeltVbClear
	cmp #4
	beq WoodMeltVbChecker
	; Command 1 or 2: DMA staged masked tiles to wood_melt_vram via channel 0.
	lda #$80
	sta $2115
	rep #$20
	.accu 16
	lda.l wood_melt_vram
	sta $2116
	lda #$1801
	sta $4300
	lda #wood_melt_buf & $ffff
	sta $4302
	sep #$20
	.accu 8
	lda #$7f
	sta $4304
	rep #$20
	.accu 16
	lda.l wood_melt_bytes
	sta $4305
	sep #$20
	.accu 8
	lda #$01
	sta $420b
	lda.l wood_melt_ready
	cmp #2
	bne WoodMeltVbDone
	jsr WoodRebaseSlot
	bra WoodMeltVbDone
WoodMeltVbClear:
	lda.l wood_melt_slot
	jsr WoodClearSlot
	lda.l wood_fx_slot
	cmp.l wood_melt_slot
	bne WoodMeltVbClearState
	lda #$ff
	sta.l wood_fx_slot
WoodMeltVbClearState:
	lda #0
	sta.l wood_melt_mode
	lda #$ff
	sta.l wood_melt_slot
	bra WoodMeltVbDone
WoodMeltVbChecker:
	jsr WoodCheckerSlot
WoodMeltVbDone:
	lda #0
	sta.l wood_melt_ready
	rep #$20
	.accu 16
	pla
	sta $0064
	pla
	sta $0062
	pla
	sta $0060
	pla
	sta $005e
	pla
	sta $005c
	pla
	sta $005a
	ply
	plx
WoodMeltVbExit:
	plp
	rtl

; Re-point wood_melt_slot's BG2 tile low bytes ($2118) to scratch wood_melt_base.
WoodRebaseSlot:
	.accu 8
	.index 16
	lda.l wood_melt_slot
	jsr WoodSlotBaseMap
	bcs WoodRebaseDone
	rep #$20
	.accu 16
	lda $005e
	and #$00ff
	asl a
	tax
	lda.l WoodMaskOffset,x
	sta $0060
	lda.l WoodRefOffset,x
	sta $0062
	sep #$20
	.accu 8
	stz $0064 ; cell index
	stz $0065 ; current mask byte
	lda #$00  ; increment VRAM address on low-byte write ($2118)
	sta $2115
WoodRebaseRow:
	ldx $005a
	stx $2116
	rep #$20
	.accu 16
	lda $005c
	and #$00ff
	tay
	sep #$20
	.accu 8
WoodRebaseCol:
	lda $0064
	and #$07
	bne WoodRebaseBit
	ldx $0060
	lda.l WoodMasks,x
	sta $0065
	inx
	stx $0060
WoodRebaseBit:
	inc $0064
	lsr $0065
	bcc WoodRebaseBlank
	ldx $0062
	lda.l WoodRefs,x
	inx
	stx $0062
	clc
	adc.l wood_melt_base
	sta $2118
	bra WoodRebaseNext
WoodRebaseBlank:
	lda #$02
	sta $2118
WoodRebaseNext:
	dey
	bne WoodRebaseCol
	rep #$20
	.accu 16
	lda $005a
	clc
	adc #32
	sta $005a
	sep #$20
	.accu 8
	dec $005d
	bne WoodRebaseRow
WoodRebaseDone:
	rts

; 8x8 checkerboard fallback clear when scratch VRAM cannot fit a duplicate.
WoodCheckerSlot:
	.accu 8
	.index 16
	lda.l wood_melt_slot
	jsr WoodSlotBaseMap
	bcs WoodCheckerDone
	lda #$80
	sta $2115
	stz $0060 ; row index
WoodCheckerRow:
	stz $0061 ; col index
WoodCheckerCol:
	lda $0060
	and #$01
	asl a
	sta $0062
	lda $0061
	and #$01
	ora $0062
	cmp.l wood_melt_step
	bne WoodCheckerNext
	rep #$20
	.accu 16
	lda $0061
	and #$00ff
	clc
	adc $005a
	sta $2116
	sep #$20
	.accu 8
	lda #$02
	sta $2118
	lda #$35
	sta $2119
WoodCheckerNext:
	inc $0061
	lda $0061
	cmp $005c
	bcc WoodCheckerCol
	rep #$20
	.accu 16
	lda $005a
	clc
	adc #32
	sta $005a
	sep #$20
	.accu 8
	inc $0060
	lda $0060
	cmp $005d
	bcc WoodCheckerRow
WoodCheckerDone:
	rts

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
