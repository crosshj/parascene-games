; Town interactions use the shared full-screen field UI. A is confirm and B
; is cancel. A modal consumes the whole input frame, including on dismissal.
.bank 26 slot 0
.org $0000
.section "Town" force

.define TOWN_PLANT_CROP 1
.define TOWN_PLANT_TREE 2
.define TOWN_HARVEST 3
.define TOWN_GROWING 4
.define TOWN_COOK 5
.define TOWN_EAT 6
.define TOWN_SHIPPING 7
.define TOWN_PAID_REST 8
.define TOWN_POTION 9
.define TOWN_HERB 10
.define TOWN_NEED_PRODUCE 11
.define TOWN_NO_CAPACITY 12
.define TOWN_NEED_GOLD 13
.define TOWN_NO_MEAL 14
.define TOWN_FULL_HP 15
.define TOWN_CALENDAR 16
.define TOWN_PLANT_WEATHER 17
.define TOWN_PLANT_SEASON 18
.define TOWN_JOURNAL 19
.define TOWN_BRAM 20
.define TOWN_FESTIVAL_PAID 21
.define TOWN_FESTIVAL_FULL 22
.define TOWN_SONG 23
.define TOWN_SWITCH 24
.define TOWN_WEAPONS 25
.define TOWN_ARMOR 26
.define TOWN_EQUIP 27
.define TOWN_DIARY 32
.define TOWN_DIARY_SLOTS 33
.define TOWN_DIARY_CONFIRM 34
.define TOWN_STORAGE_MODE 35
.define TOWN_STORAGE_ITEM 36

TownNewGame:
	php
	rep #$10
	.index 16
	phx
	lda #0
	ldx #TOWN_STATE_BYTES-1
TownClearState:
	sta.l town_day,x
	dex
	bpl TownClearState
	lda #1
	sta.l town_day
	jsr ReserveInit
	jsl CampaignNewGame
	plx
	plp
	rtl

TownNoObject:
	clc
	rtl

TownInteract:
	.accu 8
	.index 8
	jsl CampaignInteract
	bcc TownInteractExisting
	rtl
TownInteractExisting:
	lda map_id
	cmp #STORY_OPEN_MAP
	beq TownCheckWell
	cmp #TOWN_HOME_MAP
	beq TownCheckHome
	cmp #TOWN_FARM_MAP
	beq TownCheckFarm
	lda map_id
	bne TownAdditionalObject
	jmp PlateauInteract
TownAdditionalObject:
	jmp TownServiceObject
TownCheckWell:
	jmp TownAdditionalObject
TownCheckHome:
	lda tile_x
	cmp #9
	bne TownHomeFurniture
	lda tile_y
	cmp #4
	bne TownAdditionalObject
	lda #TOWN_CALENDAR
	jmp TownOpenChoice
TownHomeFurniture:
	cmp #3
	bne TownAdditionalObject
	lda tile_y
	cmp #4
	beq TownCheckBed
	cmp #5
	bne TownAdditionalObject
TownCheckBed:
	jmp TownSleep
TownOpenSave:
	.accu 8
	.index 8
	lda #0
	sta.l diary_notice
	ldy #0
	lda #TOWN_DIARY
	bra TownOpenDialog
TownCheckFarm:
	ldx #0
TownFindPlot:
	lda.l FarmPlotCoords,x
	cmp tile_x
	bne TownNextPlot
	lda.l FarmPlotCoords+1,x
	cmp tile_y
	beq TownHavePlot
TownNextPlot:
	inx
	inx
	cpx #FARM_PLOT_COUNT*2
	bcc TownFindPlot
	bra TownNoObject
TownHavePlot:
	txa
	lsr a
	tax
	sta.l farm_selected
	jsr FarmReadStage
	beq TownPlantPrompt
	cmp #3
	beq TownHarvestPrompt
	lda #TOWN_GROWING
	bra TownOpenChoice
TownHarvestPrompt:
	lda #TOWN_HARVEST
	bra TownOpenChoice
TownPlantPrompt:
	jsr FarmPlantingChoice
TownOpenChoice:
	ldy #0
TownOpenDialog:
	sta.l town_dialog
	tya
	sta.l ui_row
	lda toast_time
	sta.l ui_toast
	lda #TOWN_UI
	sta.l field_ui
	jsl OpenFieldScreen
	sec
	rtl

TownInput:
	.accu 8
	.index 8
	lda.l town_dialog
	cmp #TOWN_STORAGE_MODE
	bcc TownNonStorageInput
	jmp StorageInput
TownNonStorageInput:
	cmp #TOWN_DIARY
	bcc TownChoiceInput
	jmp DiaryInput
TownChoiceInput:
	cmp #TOWN_WEAPONS
	bcc TownEarlierGearInput
	jmp GearInput
TownEarlierGearInput:
	cmp #TOWN_SWITCH
	bne TownNotSwitch
	jmp FormationInput
TownNotSwitch:
	cmp #TOWN_SONG
	bcc TownEarlierInput
	jmp SongInput
TownEarlierInput:
	cmp #TOWN_JOURNAL
	bcc TownRegularChoice
	jmp FestivalInput
TownRegularChoice:
	lda edge+1
	bmi TownCancelInput
	and #$0f
	beq TownConfirm
	lda.l town_dialog
	cmp #TOWN_GROWING
	beq TownInputDone
	cmp #TOWN_NEED_PRODUCE
	bcs TownInputDone
	lda.l ui_row
	eor #1
	sta.l ui_row
	jsl FieldMenuCompose
	rtl
TownConfirm:
	lda edge
	bpl TownInputDone
	lda.l town_dialog
	cmp #TOWN_GROWING
	beq TownCancelInput
	cmp #TOWN_NEED_PRODUCE
	bcs TownCancelInput
	lda.l ui_row
	bne TownCancelInput
	lda.l town_dialog
	cmp #TOWN_HARVEST
	beq TownHarvest
	cmp #TOWN_COOK
	bcc TownApplyPlant
	jmp TownServiceAction
TownApplyPlant:
	lda.l farm_selected
	tax
	lda #1
	jsr FarmWriteStage
TownCancelInput:
	jmp TownCancel
TownEnterWell:
	lda #STORY_WELL_MAP
	jsr CampaignRouteBlocked
	bcs TownInputDone
	lda #STORY_WELL_MAP
	sta map_id
	stz facing
	rep #$20
	.accu 16
	; One tile south of the chamber's return stair.
	lda #8*16+4
	sta land_px
	lda #3*16+1
	sta land_py
	sep #$20
	.accu 8
	jsl StoryTransition
	sec
TownInputDone:
	rtl
TownHarvest:
	lda.l farm_selected
	tax
	cpx #FARM_FIRST_TREE
	bcs TownPickFruit
	lda.l farm_vegetables
	cmp #$ff
	beq TownCancel
	inc a
	sta.l farm_vegetables
	lda #0
	jsr FarmWriteStage
	bra TownCancel
TownPickFruit:
	lda.l farm_fruit
	cmp #$ff
	beq TownCancel
	inc a
	sta.l farm_fruit
	lda #2
	jsr FarmWriteStage
	bra TownCancel
TownSleep:
	rep #$20
	.accu 16
	lda.l town_day
	cmp #$ffff
	beq TownDayMax
	inc a
	sta.l town_day
TownDayMax:
	jsr TownPayShipments
	sep #$20
	.accu 8
	jsr FarmAdvanceGrowth
	lda #1
	sta.l rest_phase
	lda #0
	sta.l rest_tick
	sec
	rtl
TownCancel:
	lda.l field_ui
	beq TownFieldDone
	jsr TownClose
TownFieldDone:
	rtl
TownClose:
	lda #0
	sta.l field_ui
	sta.l town_dialog
	jsl CloseFieldScreen
	rts

.macro TownText args row, column, message
	rep #$30
	.accu 16
	.index 16
	ldx #row*32+column
	ldy #message-TownTextStart
	sep #$20
	.accu 8
	jsr TownCopyText
.endm

TownCompose:
	.accu 8
	lda.l town_dialog
	cmp #TOWN_STORAGE_MODE
	bcc TownComposeOther
	jmp StorageCompose
TownComposeOther:
	cmp #TOWN_DIARY
	bcc TownComposeChoice
	jmp DiaryCompose
TownComposeChoice:
	cmp #TOWN_WEAPONS
	bcc TownEarlierGearCompose
	jmp GearCompose
TownEarlierGearCompose:
	cmp #TOWN_SWITCH
	bne TownNotSwitchCompose
	jmp FormationCompose
TownNotSwitchCompose:
	cmp #TOWN_SONG
	bcc TownEarlierCompose
	jmp SongCompose
TownEarlierCompose:
	cmp #TOWN_JOURNAL
	bcc TownRegularCompose
	jmp FestivalCompose
TownRegularCompose:
	cmp #TOWN_CALENDAR
	bne TownComposePrompt
	jmp CalendarCompose
TownComposePrompt:
	php
	rep #$30
	.accu 16
	.index 16
	lda.l town_dialog
	and #$00ff
	dec a
	asl a
	asl a
	tax
	lda.l TownPrompts,x
	tay
	lda.l TownPrompts+2,x
	pha
	ldx #4*32+5
	sep #$20
	.accu 8
	jsr TownCopyText
	ply
	ldx #8*32+5
	jsr TownCopyText
	lda.l town_dialog
	jsr TownServiceDetails
	lda.l town_dialog
	cmp #TOWN_GROWING
	beq TownComposeInfo
	cmp #TOWN_NEED_PRODUCE
	bcs TownComposeInfo
	TownText 14, 7, TownYes
	TownText 14, 19, TownNo
	ldx #14*32+5
	lda.l ui_row
	beq TownMarkChoice
	ldx #14*32+17
TownMarkChoice:
	lda #$3e
	sta.l ui_text,x
	plp
	rtl
TownComposeInfo:
	TownText 14, 7, TownOkay
	plp
	rtl

TownCopyText:
	phx
	tyx
	lda.l TownTextStart,x
	beq TownCopyDone
	plx
	sta.l ui_text,x
	inx
	iny
	bra TownCopyText
TownCopyDone:
	plx
	rts

TownTextStart:
TownHomeTitle: .db "KAEL'S HOUSE", 0
TownFarmTitle: .db "KAEL'S FARM", 0
TownSeedPrompt: .db "PLANT A VEGETABLE SEED?", 0
TownTreePrompt: .db "PLANT A TREE SAPLING?", 0
TownHarvestPromptText: .db "HARVEST THIS PLOT?", 0
TownGrowingPrompt: .db "THIS PLOT IS STILL GROWING.", 0
TownYes: .db "YES", 0
TownNo: .db "NO", 0
TownOkay: .db "> CLOSE", 0
TownPrompts:
	.dw TownFarmTitle-TownTextStart, TownSeedPrompt-TownTextStart
	.dw TownFarmTitle-TownTextStart, TownTreePrompt-TownTextStart
	.dw TownFarmTitle-TownTextStart, TownHarvestPromptText-TownTextStart
	.dw TownFarmTitle-TownTextStart, TownGrowingPrompt-TownTextStart
	.dw TownHomeTitle-TownTextStart, TownCookPrompt-TownTextStart
	.dw TownHomeTitle-TownTextStart, TownEatPrompt-TownTextStart
	.dw TownBinTitle-TownTextStart, TownShipPrompt-TownTextStart
	.dw TownInnTitle-TownTextStart, TownInnPrompt-TownTextStart
	.dw TownPotionTitle-TownTextStart, TownPotionPrompt-TownTextStart
	.dw TownStoreTitle-TownTextStart, TownHerbPrompt-TownTextStart
	.dw TownNoticeTitle-TownTextStart, TownProduceNeeded-TownTextStart
	.dw TownNoticeTitle-TownTextStart, TownNoSpace-TownTextStart
	.dw TownNoticeTitle-TownTextStart, TownMoneyNeeded-TownTextStart
	.dw TownNoticeTitle-TownTextStart, TownMealNeeded-TownTextStart
	.dw TownNoticeTitle-TownTextStart, TownNoInjury-TownTextStart
	.dw CalendarTitle-TownTextStart, CalendarTitle-TownTextStart
	.dw TownFarmTitle-TownTextStart, FarmWeatherBlocked-TownTextStart
	.dw TownFarmTitle-TownTextStart, FarmSeasonBlocked-TownTextStart

; LoadStoryMap calls this while the display is blank and VRAM increments
; after each word. The farm and the room tiles share the same character set.
DrawFarmPlots:
	.accu 8
	.index 8
	lda map_id
	bne FarmTownDraw
	jmp FestivalDraw
FarmTownDraw:
	cmp #STORY_OPEN_MAP
	bne FarmDrawCheck
	jmp FestivalDraw
FarmDrawCheck:
	cmp #TOWN_FARM_MAP
	beq FarmDrawBegin
	rtl
FarmDrawBegin:
	php
	rep #$10
	.index 16
	ldx #0
FarmDrawPlot:
	jsr FarmReadStage
	beq FarmDrawNext
	cpx #FARM_FIRST_TREE
	bcc FarmDrawCrop
	clc
	adc #4
FarmDrawCrop:
	rep #$20
	.accu 16
	and #$00ff
	asl a
	asl a
	asl a
	tay
	phx
	txa
	asl a
	tax
	lda.l FarmPlotVram,x
	sta $2116
	sta $90
	tyx
	lda.l FarmPlotTiles,x
	sta $2118
	lda.l FarmPlotTiles+2,x
	sta $2118
	lda $90
	clc
	adc #32
	sta $2116
	lda.l FarmPlotTiles+4,x
	sta $2118
	lda.l FarmPlotTiles+6,x
	sta $2118
	plx
	sep #$20
	.accu 8
FarmDrawNext:
	inx
	cpx #FARM_PLOT_COUNT
	bcc FarmDrawPlot
	plp
	rtl
; Four 2-bit stages per saved byte. Slots 0..7 retain their original low bits.
; Call with 8-bit A. Preserve X and Y for both the interaction and VRAM loops.
FarmReadStage:
    phx
    phy
    php
    sep #$10
    .index 8
    txa
    lsr a
    lsr a
    lsr a
    tay
    txa
    and #7
    tax
    lda.l farm_plots,x
    cpy #0
    beq FarmReadDone
FarmReadShift:
    lsr a
    lsr a
    dey
    bne FarmReadShift
FarmReadDone:
    plp
    ply
    plx
    and #3
    rts

FarmWriteStage:
    .accu 8
    .index 8
    ; All writers use 8-bit indices. $90 and $91 are local scratch.
    pha
    sta $90
    phx
    phy
    txa
    lsr a
    lsr a
    lsr a
    tay
    lda #3
    cpy #0
    beq FarmWriteMask
FarmWriteShift:
    asl a
    asl a
    asl $90
    asl $90
    dey
    bne FarmWriteShift
FarmWriteMask:
    eor #$ff
    sta $91
    txa
    and #7
    tax
    lda.l farm_plots,x
    and $91
    ora $90
    sta.l farm_plots,x
    ply
    plx
    pla
    rts

.include "town-save.asm"
.macro CalendarWord args row, column, index, table
	rep #$30
	.accu 16
	.index 16
	lda.l index
	and #$00ff
	asl a
	tax
	lda.l table,x
	tay
	ldx #row*32+column
	sep #$20
	.accu 8
	jsr TownCopyText
.endm

; Input: 16-bit A/X/Y, Y = tile_y * map_w + tile_x, feet_x/feet_y = pixel point.
; Output: C set if point is blocked, C clear if open. Preserves 16-bit A/X/Y.
StoryColSolid:
	.accu 16
	.index 16
	sep #$20
	.accu 8
	lda [col_ptr],y
	and #$0f
	beq StoryColOpen
	lsr a
	bcs StoryColHit
	dec a
	beq StoryColTop
	dec a
	beq StoryColBot
	dec a
	beq StoryColLeft
	dec a
	beq StoryColRight
	bra StoryColHit
StoryColTop:
	lda feet_y
	and #$08
	beq StoryColHit
	bra StoryColOpen
StoryColBot:
	lda feet_y
	and #$08
	bne StoryColHit
	bra StoryColOpen
StoryColLeft:
	lda feet_x
	and #$08
	beq StoryColHit
	bra StoryColOpen
StoryColRight:
	lda feet_x
	and #$08
	bne StoryColHit
StoryColOpen:
	jsr SubjectSolid
	bcs StoryColHit
	jsr PlateauSolid
	bcs StoryColHit
	jsr ForestQuestSolid
	bcs StoryColHit
	rep #$20
	.accu 16
	clc
	rtl
StoryColHit:
	rep #$20
	.accu 16
	sec
	rtl

; Input: 8-bit A, 16-bit X/Y. $60 = warp x, $62 = dest map, $65 = raw side byte.
; Saves bit 7 of $65 (half-tile X straddling x and x+1) in $5b and strips it
; from $65. Output: C set if player matches warp X.
StoryWarpMatchX:
	.accu 8
	.index 16
	lda $65
	and #$80
	sta $5b
	lda $65
	and #$7f
	sta $65
	cmp #WARP_NORTH_DOOR
	bne StoryWarpCheckFarm
	lda $5b
	bne StoryWarpHalfX
StoryWarpCheckFarm:
	lda $62
	cmp #TOWN_FARM_MAP
	bne StoryWarpNormX
StoryWarpHalfX:
	rep #$20
	.accu 16
	lda player_x+1
	lsr a
	lsr a
	lsr a
	lsr a
	sep #$20
	.accu 8
	cmp $60
	beq StoryWarpXHit
	clc
	rtl
StoryWarpNormX:
	lda $60
	cmp tile_x
	beq StoryWarpXHit
	clc
	rtl
StoryWarpXHit:
	sec
	rtl

; Input: 8-bit A, 16-bit X/Y. $60/$61 = door tile_x/tile_y.
; Output: C set if player_y+1 reaches the door face (adjusted for top-half walls).
StoryWarpDoorHit:
	.accu 8
	.index 16
	phy
	rep #$20
	.accu 16
	lda $61
	and #$00ff
	tay
	beq StoryWarpRow0
	lda #$0000
StoryWarpMul:
	clc
	adc map_w
	dey
	bne StoryWarpMul
StoryWarpRow0:
	pha
	lda $60
	and #$00ff
	clc
	adc 1,s
	tay
	pla
	sep #$20
	.accu 8
	lda [col_ptr],y
	and #$0f
	cmp #$02
	beq StoryWarpHalf
	rep #$20
	.accu 16
	lda $61
	and #$00ff
	asl a
	asl a
	asl a
	asl a
	sec
	sbc #4
	bra StoryWarpCmp
StoryWarpHalf:
	.accu 8
	rep #$20
	.accu 16
	lda $61
	and #$00ff
	asl a
	asl a
	asl a
	asl a
	sec
	sbc #2
StoryWarpCmp:
	.accu 16
	cmp player_y+1
	sep #$20
	.accu 8
	ply
	rtl

.include "field-actors.asm"
.include "field-subject.asm"
.include "capture-actors.asm"
.include "plateau-wolf.asm"
.include "scenes.asm"
.include "festival.asm"
.include "village-song.asm"
.include "formation.asm"
.include "gear.asm"
.include "town-services.asm"
.include "town-storage.asm"
.include "town-calendar.asm"
.include "campaign.asm"
.ends


.section "Field subject art" superfree
FieldSubjectArt:
.include "field-subjects.inc"
.ends

.section "Story sequences" superfree
.include "scenes.inc"
.ends

; All speech pointers are relative to this bank, including shop prompts.
.section "Story dialogue" superfree
.include "dialogue.inc"
.ends
