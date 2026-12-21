; The Last Dragonkin. Studio logo, brokentoyz logo, then the title screen.
;
; A looping theme starts while the screen is still black, so it is playing
; as the Parascene logo fades in.
; Each splash matches Runner's clock at 60 Hz: 20 frames black, 30-frame
; fade in, hold, 30-frame fade out, then black. Confirm during a hold skips
; to that splash's fade out. The title screen fades the game logo in over
; 30 frames, then shows PRESS START and the copyright. Any button
; leaves the title and starts the field.

.memorymap
	defaultslot 0
	slotsize $8000
	slot 0 $8000
	slot 1 $0000 $2000
.endme

.ifdef STORY_ATLAS
.rombankmap
	bankstotal 128
	banksize $8000
	banks 128
.endro
.else
.rombankmap
	bankstotal 4
	banksize $8000
	banks 4
.endro
.endif

.base $80

.snesheader
	id "SNES"
	name "THE LAST DRAGONKIN   "
	slowrom
	lorom
.ifdef STORY_ATLAS
	cartridgetype $02 ; ROM, RAM, battery
	romsize $0c
	sramsize $03 ; 8 KiB of LoROM battery SRAM
.else
	cartridgetype $00
	romsize $07
	sramsize $00
.endif
	country $01
	licenseecode $00
	version $00
.endsnes

.snesnativevector
	cop Empty
	brk Empty
	abort Empty
	nmi VBlank
	irq Empty
.endnativevector

.snesemuvector
	cop Empty
	abort Empty
	nmi Empty
	reset Start
	irqbrk Empty
.endemuvector

.define frame $0000
.define phase $0002
.define pick $0003
.define held $0004
.define prev $0006
.define edge $0008
.define shown $000a
.define note $000c
.define prefix $000e
.define player_x $0010
.define player_y $0013
.define camera_x $0016
.define camera_y $0018
.define screen_x $001a
.define screen_y $001c
.define facing $001e
.define walk_time $001f
.define walk_frame $0020
.define speed_lo $0022
.define speed_hi $0023
.define move_dx $0024
.define move_dy $0025
.define moved $0026
.define feet_x $0028
.define feet_y $002a
.define tile_x $002c
.define tile_y $002e
.define moved_x $0030
.define moved_y $0031
.define pos_save $0032
.define slide_neg $0038
.define slide_pos $0039
.define slide_dist $003a
.define slide_sign $003b
.define slide_axis $003c
.define slide_tmp $003e
.define anim_time $0040
.define anim_frame $0041
.define map_id $0042
.define subject_chr $7F09CE ; word, zero for terrain
.define subject_solid $7F09D0
.define subject_loaded $7F09D1 ; word
.define subject_blocking $7F09D3
.define region_map $7F09C6
.define region_x $7F09C7
.define region_y $7F09C8
.define subject_map region_map
.define subject_x region_x
.define subject_y region_y
.define region_forms $7F09C9
.define region_scene $7F09CA
.define region_journal $7F09CC
.define col_ptr $0044
.define warp_ptr $0047
.define cam_max_x $004a
.define cam_max_y $004c
.define map_w $0050
.define map_h $0052
.define warp_left $0054
.define land_px $0056
.define land_py $0058
; $005a-$0065 is the warp scan scratch. The field clock has to survive that.
.define idle_time $0066
.define step_side $006c
.define garden_exit_held $006d
.define warp_effect $006e
.define WARP_WIPE 1
.define WARP_FADE 2
.define toast_time $0070
; Past the direct page and past the audio driver's RAM at $0100-$0117.
.define BATTLE_SCRIPT_FADE 8
.define battle $0120
.define battle_time $0121
.define battle_pick $0122
.define battle_latch $0123
.define battle_hold $0124
; The battle picture chosen when the fight starts. 0 is the forest.
; It lives past the six hold bytes.
.define battle_bg $012a
; 1 when the fight was won. Loss and run leave it clear.
.define battle_end $012b
; Party stats live in the high WRAM bank so a field reload does not clear them.
; EnterStory initializes the party before any field input.
.include "battle-core-ram.inc"
.include "field-ui-ram.inc"
.define btl_init $7F0214
.define btl_gone $7F0215
.define btl_dragon $7F0216
.define btl_mode $7F0220
.define btl_cmd $7F0221
.define btl_row $7F0222
.define btl_hold $7F0224
.define btl_next $7F0225
.define btl_from $7F0226
.define btl_pend $7F0227
.define btl_n $7F0228
.define btl_guard $7F022C
.define btl_brace $7F022D
.define btl_team $7F022E
.define btl_dused $7F022F
.define btl_dirty $7F0230
.define btl_outcome $7F0231
.define btl_canrun $7F0232
.define btl_keep $7F0233
.define btl_pending_arg $7F0235
; ATB gauges, phases and queue addresses live in battle-core-ram.inc.
; Pace 0 Active, 1 Wait. Meet 0 normal, 1 preemptive, 2 ambush.
.define btl_pace $7F04FD
.define btl_meet $7F04FE
.define btl_eq $7F0500
; Death stipple. Counts down like a closing sign. btl_ash names the copy to upload.
.define btl_melt $7F0507
.define btl_ash $7F0508
; Beat clock for PartyResultPose, independent of the victory message timing.
.define btl_fan $7F0509
.define FANFARE_TICKS 160
; Floating damage popup: value, target slot, critical flag, and remaining frames.
.define btl_dtarget $7F050D
.define btl_dtime $7F050F
.define btl_dhund $7F0510
.define btl_dtens $7F0511
.define btl_dones $7F0512
.define FIGHT_IMPACT 12
; 24 four-byte OBJ records, published to NMI only after the last write.
.define btl_oam $7F0600
.define BATTLE_OAM_BYTES 96
.define btl_ready $7F0660
; Three rows of the result banner, 32 map words each.
.define btl_banner $7F0520
.define btl_kinds $7F0260
.define btl_args $7F0268
.define btl_note $7F0270
.define btl_left $7F0290
.define btl_right $7F02E0
.define btl_scratch $7F0360
.define btl_tiles ui_map ; battle owns the first eight rows of field UI scratch
; Scratch for the Mode 7 capture. It runs with NMI off, before the next joypad read.
.define cap_n $0140
.define cap_finex $0142
.define cap_finey $0144
.define cap_src $0146
.define cap_map $0148
.define cap_last $014c
.define cap_dest $014e
.define cap_row $0150
.define cap_col $0152
.define cap_tx $0154
.define cap_uy $0156
.define cap_ux $0158
.define name_ptr $0071
.define sign_ptr $0074
.define sign_count $0077
.define sign_open $0078
.define JOB_BOARD_OPEN 2
.define SPEECH_OPEN 3
.define SPEECH_MORE 4
; Zero while a sign is held. Once the walker moves, the window counts down
; through the stippled tiles. The two light copies hold for two frames.
; The two sparse copies hold for one, so the dissolve speeds up as it goes.
.define sign_fade $015a
.define shown_x $015c
.define shown_y $015e
.define shown_anim $0160
.define overlay_end $0161
.define resident_end $0162
; 0 is the blue window block. 1 is the gold signboard block, 128 bytes later.
.define menu_tone $7F0100
.define QUICK_LEFT 136
.define QUICK_TOP 32
.define QUICK_COLS 14
.define QUICK_ROWS 8
.define MENU_TONE_BLUE 0
.define MENU_TONE_GOLD 1
.define MENU_TONE_SPEECH 2
; Battle BG2 map ownership: victory banner rows 0-2, enemy canvases 3-19,
; and the full-width command/status windows rows 20-27.
.define BTL_BG2_MAP $5800
.define BTL_BG2_ENEMY_FIRST_ROW 3
.define BTL_BG2_MENU_FIRST_ROW 20
.define BTL_BG2_MENU_ROWS 8
.define text_ptr $0079
.define text_x $007c
.define text_y $007d
.define text_x0 $007e
.define oam_n $007f
.define oam_pos $0080
; 8.8 pixels per frame. Diagonal uses the same speed on each axis times 181/256.
.define MOVE_LO $40
.define MOVE_HI $01
.define DIAG_LO $E2
.define DIAG_HI $00
.define WALK_PERIOD 10
; Feet box, centered under the 16-wide sprite and shorter than the body.
; Corner correction looks this many pixels along open ground beside a blocked step.
; The search stops at the first solid on that side, so a wider reach cannot see through a wall.
.define FEET_X 4
.define FEET_Y 11
.define FEET_W 8
.define FEET_H 4
.define CORNER_TOLERANCE 8
.define SPAWN_X 160
.define SPAWN_Y 224
.define BOOT_IN 20
.define BOOT_SHOWN 50
.define BOOT_HOLD 170
.define BOOT_OUT 200
.define BOOT_END 220
.define FADE 30
.define SOON_HOLD 180
.define CONFIRM $8090
.define LOROM
.define TAD_DEFAULT_AUDIO_MODE 1
; Leave time for field and Mode 7 work before the next NMI.
.define TAD_DEFAULT_TRANSFER_PER_FRAME 640
.define tcc__r0 $f0

.include "songid.inc"

.accu 8
.index 8

.bank 0 slot 0
.org $0000
.section "Main" force

Start:
	sei
	clc
	xce
	rep #$30
	.accu 16
	.index 16
	lda #$0000
	tcd
	ldx #$1FFF
	txs
	stz frame
	stz phase
	stz held
	stz prev
	stz edge
	stz shown
	stz note
	stz prefix
	sep #$30
	.accu 8
	.index 8
	lda #$00
	pha
	plb
	lda #$8f
	sta $2100
	stz $4200
	stz $420b
	stz $420c
	stz $420d
	lda #$ff
	sta $4201
	ldx #$00
ClearPpu:
	stz $2101,x
	inx
	cpx #$33
	bne ClearPpu
	jsr DmaBoot
	lda #$03
	sta $2105
	stz $2107
	lda #$01
	sta $210b
	sta $212c
	lda #$04
	sta $2101
	stz $210d
	stz $210d
	lda #$ff
	sta $210e
	lda #$07
	sta $210e
	jsl tad_init
	.accu 8
	.index 8
	rep #$20
	.accu 16
	lda #SONG_BOOT
	pha
	jsl tad_loadSong
	pla
	sep #$30
	.accu 8
	.index 8
	; DEV_FIELD is the local skip-intro ROM. The published ROM boots the
	; studio splash, the brokentoyz card, and the title before the field.
	; The field upload turns NMI off. Doing that while the song is still
	; loading drops the loader's handshake: effects beep, and the vblank
	; handler can sit in the transfer spin forever, so the walker never moves.
.ifdef DEV_FIELD
	lda #$81
	sta $4200
	cli
DevSongWait:
	wai
	rep #$20
	.accu 16
	stz frame
	sep #$20
	.accu 8
	jsl tad_isSongLoaded
	.accu 8
	lda tcc__r0
	beq DevSongWait
	jmp StartFieldDev
.endif
	lda #$81
	sta $4200
Hold:
	wai
	jsr Poll
	.accu 8
	lda phase
	cmp #$02
	bcs TitleMain
	rep #$20
	.accu 16
	lda frame
	cmp #BOOT_END
	bcs SplashDone
	cmp #BOOT_SHOWN
	bcc Hold16
	cmp #BOOT_HOLD
	bcs Hold16
	lda edge
	and #CONFIRM
	beq Hold16
	lda #BOOT_HOLD
	sta frame
Hold16:
	sep #$20
	.accu 8
	jmp Hold
SplashDone:
	sep #$20
	.accu 8
	stz $4200
	lda #$8f
	sta $2100
	lda phase
	bne ToTitle
	jsr DmaToy
	.accu 8
	lda #$01
	sta phase
	bra SplashOn
ToTitle:
	.accu 8
	jsr UploadTitle
	.accu 8
.ifdef STORY_ATLAS
	jsl TitleCheckSaves
.endif
	lda #$02
	sta phase
SplashOn:
	rep #$20
	.accu 16
	stz frame
	sep #$20
	.accu 8
	lda #$81
	sta $4200
	jmp Hold

TitleMain:
	lda phase
	cmp #$03
	bcs FieldMain
	rep #$20
	.accu 16
	.index 8
	lda frame
	cmp #FADE
	bcc TitleIdle
	lda edge
	bne StartField
TitleIdle:
	sep #$20
	.accu 8
	jmp Hold

StartField:
	sep #$30
	.accu 8
	.index 8
.ifdef STORY_ATLAS
	jsl FadeToBlack
.endif
StartFieldDev:
	sep #$30
	.accu 8
	.index 8
.ifdef STORY_ATLAS
	jsl TitleCheckSaves
.endif
	jsr EnterField
.ifdef STORY_ATLAS
	jsl DiaryContinue

.endif
	jmp Hold

FieldMain:
	sep #$20
	.accu 8
.ifdef STORY_ATLAS
	lda battle
	bne RunBattle
	jsl FieldControls
	.accu 8
	bcs FieldBuildAndHold
	lda toast_time
	beq StoryToastHeld
	dec toast_time
StoryToastHeld:
.endif
	jsr FieldStep
.ifdef STORY_ATLAS
	jsr CheckStoryWarp
	.accu 8
	jsr CheckForestEncounter
	.accu 8
FieldBuildAndHold:
	lda battle
	bne FieldSkipOam
	lda.l field_ui
	cmp #2
	bcs FieldSkipOam
	jsl BuildFieldOam
FieldSkipOam:
.endif
	jmp Hold
.ifdef STORY_ATLAS
RunBattle:
	jsr BattleStep
	.accu 8
	jmp Hold
.endif

EnterField:
.ifdef STORY_ATLAS
	jmp EnterStory
.else
	sei
	stz $4200
	lda #$80
	sta $2100
	jsr UploadField
	.accu 8
	stz player_x
	rep #$20
	.accu 16
	lda #SPAWN_X
	sta player_x+1
	sep #$20
	.accu 8
	stz player_y
	rep #$20
	.accu 16
	lda #SPAWN_Y
	sta player_y+1
	sep #$20
	.accu 8
	stz facing
	stz walk_time
	stz walk_frame
	stz step_side
	stz garden_exit_held
	jsr UpdateFieldCamera
	.accu 8
	jsr UpdateFieldPlayer
	.accu 8
	jsl BuildFieldOam
	.accu 8
	jsr FlushFieldPpu
	.accu 8
	lda #$0f
	sta $2100
	lda #$03
	sta phase
	stz frame
	stz anim_time
	stz anim_frame
	lda #$81
	sta $4200
	cli
	rts
.endif

.ifndef STORY_ATLAS
UploadField:
	.accu 8
	rep #$20
	.accu 16
	lda #FieldTilesEnd-FieldTiles
	sta $4305
	lda #FieldTiles
	sta $4302
	lda #$1000
	sta $2116
	sep #$20
	.accu 8
	lda #:FieldTiles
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
	lda #FieldMapEnd-FieldMap
	sta $4305
	lda #FieldMap
	sta $4302
	lda #$0000
	sta $2116
	sep #$20
	.accu 8
	lda #:FieldMap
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
	lda #FieldPaletteEnd-FieldPalette
	sta $4305
	lda #FieldPalette
	sta $4302
	sep #$20
	.accu 8
	lda #:FieldPalette
	sta $4304
	lda #$00
	sta $4300
	lda #$22
	sta $4301
	stz $2121
	lda #$01
	sta $420b

	rep #$20
	.accu 16
	lda #FieldActorTilesEnd-FieldActorTiles
	sta $4305
	lda #FieldActorTiles
	sta $4302
	lda #$4000
	sta $2116
	sep #$20
	.accu 8
	lda #:FieldActorTiles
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
	lda #FieldActorPaletteEnd-FieldActorPalette
	sta $4305
	lda #FieldActorPalette
	sta $4302
	sep #$20
	.accu 8
	lda #:FieldActorPalette
	sta $4304
	lda #$00
	sta $4300
	lda #$22
	sta $4301
	; OBJ palette 7 occupies CGRAM $F0-$FF, clear of the current BG palette.
	lda #$f0
	sta $2121
	lda #$01
	sta $420b

	; Field BG characters span VRAM words $1000-$301F. Keep OBJ characters
	; at base 2 (word $4000) so the 8bpp field upload cannot overwrite them.
	lda #$02
	sta $2101
	lda #$03
	sta $2107
	lda #$11
	sta $212c
	stz $210d
	stz $210d
	stz $210e
	stz $210e
	lda #$00
	sta $2102
	sta $2103
	ldx #$80
HideOam:
	lda #$f0
	sta $2104
	stz $2104
	stz $2104
	stz $2104
	dex
	bne HideOam
	lda #$03
	sta $2105
	rts
.endif

FieldStep:
	; D-pad is the high byte of the joypad read. Held, so the walk continues
	; every frame instead of stepping once per press.
	.accu 8
	stz move_dx
	stz move_dy
	lda held+1
	and #$08
	beq StepDown
	lda #$ff
	sta move_dy
StepDown:
	; Consume the south gate press until release, but allow immediate turns.
	lda garden_exit_held
	beq StepReadDown
	lda held+1
	and #$04
	bne StepLeft
	stz garden_exit_held
StepReadDown:
	lda held+1
	and #$04
	beq StepLeft
	lda move_dy
	bmi StepCancelY
	lda #$01
	sta move_dy
	bra StepLeft
StepCancelY:
	stz move_dy
StepLeft:
	lda held+1
	and #$02
	beq StepRight
	lda #$ff
	sta move_dx
StepRight:
	lda held+1
	and #$01
	beq StepSpeed
	lda move_dx
	bmi StepCancelX
	lda #$01
	sta move_dx
	bra StepSpeed
StepCancelX:
	stz move_dx
StepSpeed:
	lda move_dx
	beq StepFull
	lda move_dy
	beq StepFull
	lda #DIAG_LO
	sta speed_lo
	lda #DIAG_HI
	sta speed_hi
	bra StepFace
StepFull:
	lda #MOVE_LO
	sta speed_lo
	lda #MOVE_HI
	sta speed_hi
StepFace:
	lda move_dx
	beq StepFaceY
	cmp #$01
	bne StepFaceLeft
	lda #$02
	bra StepFaceStore
StepFaceLeft:
	lda #$03
	bra StepFaceStore
StepFaceY:
	lda move_dy
	beq StepMove
	cmp #$01
	bne StepFaceUp
	lda #$00
	bra StepFaceStore
StepFaceUp:
	lda #$01
StepFaceStore:
	sta facing
StepMove:
	stz moved
	stz moved_x
	stz moved_y
	jsr MoveAxisX
	.accu 8
	jsr MoveAxisY
	.accu 8
	jsr CornerSlide
	.accu 8
	jsr UpdateWalk
	.accu 8
	jsr UpdateFieldCamera
	.accu 8
	jsr UpdateFieldPlayer
	.accu 8
.ifdef STORY_ATLAS
	lda sign_open
	beq StoryTalkNow
	lda sign_fade
	bne SignFading
	; Gold map signs (sign_open == 1 with sign_count > 0) stay open while facing
	; them; StoryTalk starts their fade once the walker turns or steps away.
	; Job-board popups and non-gold notices fade on movement.
	lda sign_count
	beq SignFadeCheck
	lda sign_open
	cmp #1
	bne SignFadeCheck
	lda.l menu_tone
	cmp #MENU_TONE_GOLD
	beq StoryTalkNow
SignFadeCheck:
	lda held+1
	and #$0f
	beq StoryTalkNow
	lda #9
	sta sign_fade
SignFading:
	; 8,7,6,5 step one at a time. 4 and 2 skip ahead, so the last two
	; stipple copies last a single frame.
	lda sign_fade
	cmp #5
	bcs SignFadeOne
	dec sign_fade
SignFadeOne:
	dec sign_fade
	bne StoryTalkNow
	stz sign_open
	lda #MENU_TONE_BLUE
	sta.l menu_tone
StoryTalkNow:
	jsl StoryTalk
	.accu 8
	jsr CheckBossFight
	.accu 8
.endif
	rts

MoveAxisX:
	.accu 8
	lda move_dx
	beq MoveAxisXDone
	lda player_x+2
	pha
	lda player_x+1
	pha
	lda player_x
	pha
	lda move_dx
	bmi MoveAxisXNeg
	jsr AddSpeedX
	.accu 8
	bra MoveAxisXTest
MoveAxisXNeg:
	jsr SubSpeedX
	.accu 8
MoveAxisXTest:
	jsr FeetBlocked
	.accu 8
	bcc MoveAxisXKeep
	pla
	sta player_x
	pla
	sta player_x+1
	pla
	sta player_x+2
	rts
MoveAxisXKeep:
	lda #$01
	sta moved
	sta moved_x
	pla
	pla
	pla
MoveAxisXDone:
	rts

MoveAxisY:
	.accu 8
	lda move_dy
	beq MoveAxisYDone
	lda player_y+2
	pha
	lda player_y+1
	pha
	lda player_y
	pha
	lda move_dy
	bmi MoveAxisYNeg
	jsr AddSpeedY
	.accu 8
	bra MoveAxisYTest
MoveAxisYNeg:
	jsr SubSpeedY
	.accu 8
MoveAxisYTest:
	jsr FeetBlocked
	.accu 8
	bcc MoveAxisYKeep
	pla
	sta player_y
	pla
	sta player_y+1
	pla
	sta player_y+2
	rts
MoveAxisYKeep:
	lda #$01
	sta moved
	sta moved_y
	pla
	pla
	pla
MoveAxisYDone:
	rts

; Cardinal movement into a corner slides one pixel toward the nearer opening
; within CORNER_TOLERANCE. Diagonal input keeps the per-axis wall slide.
CornerSlide:
	.accu 8
	lda move_dx
	beq CornerSlideY
	lda move_dy
	bne CornerSlideDone
	lda moved_x
	bne CornerSlideDone
	stz slide_axis
	jmp SlideOpen
CornerSlideY:
	lda move_dy
	beq CornerSlideDone
	lda moved_y
	bne CornerSlideDone
	lda #$01
	sta slide_axis
	jmp SlideOpen
CornerSlideDone:
	rts

SlideOpen:
	.accu 8
	stz slide_neg
	stz slide_pos
	lda #$01
	sta slide_dist
SlideOpenLoop:
	lda slide_neg
	bne SlideSawNeg
	lda #$ff
	sta slide_sign
	jsr ProbePerp
	.accu 8
	bcc SlideNegOpen
	lda #$80
	sta slide_neg
	bra SlideSawNeg
SlideNegOpen:
	jsr ProbeForward
	.accu 8
	bcs SlideSawNeg
	lda slide_dist
	sta slide_neg
SlideSawNeg:
	lda slide_pos
	bne SlideOpenNext
	stz slide_sign
	jsr ProbePerp
	.accu 8
	bcc SlidePosOpen
	lda #$80
	sta slide_pos
	bra SlideOpenNext
SlidePosOpen:
	jsr ProbeForward
	.accu 8
	bcs SlideOpenNext
	lda slide_dist
	sta slide_pos
SlideOpenNext:
	lda slide_neg
	beq SlideOpenInc
	lda slide_pos
	bne SlideOpenPick
SlideOpenInc:
	inc slide_dist
	lda slide_dist
	cmp #CORNER_TOLERANCE+1
	bcc SlideOpenLoop
SlideOpenPick:
	lda slide_neg
	bmi SlideNegNone
	bne SlideHaveNeg
SlideNegNone:
	lda slide_pos
	bmi SlideNone
	beq SlideNone
	bra SlideUsePos
SlideHaveNeg:
	lda slide_pos
	bmi SlideUseNeg
	beq SlideUseNeg
	cmp slide_neg
	beq SlideNone
	bcc SlideUsePos
SlideUseNeg:
	lda #$ff
	sta slide_sign
	bra SlideNudge
SlideUsePos:
	lda slide_pos
	beq SlideNone
	stz slide_sign
SlideNudge:
	jsr NudgePerp
	.accu 8
	bcc SlideMoved
	lda slide_sign
	bne SlideTryPos
	lda slide_neg
	beq SlideNone
	bmi SlideNone
	lda #$ff
	sta slide_sign
	bra SlideNudgeAlt
SlideTryPos:
	lda slide_pos
	beq SlideNone
	bmi SlideNone
	stz slide_sign
SlideNudgeAlt:
	jsr NudgePerp
	.accu 8
	bcs SlideNone
SlideMoved:
	lda #$01
	sta moved
	lda slide_axis
	bne SlideRetryY
	jsr MoveAxisX
	.accu 8
	rts
SlideRetryY:
	jsr MoveAxisY
	.accu 8
SlideNone:
	rts

; Carry set when the feet overlap a solid at the perpendicular offset, before
; any forward step. A solid here ends the search on that side.
ProbePerp:
	.accu 8
	jsr SavePlayer
	.accu 8
	jmp ProbeShift

; Carry set when the blocked step is still blocked after shifting the
; perpendicular axis by slide_sign * slide_dist pixels. Position is restored.
ProbeForward:
	.accu 8
	jsr SavePlayer
	.accu 8
	lda slide_axis
	bne ProbeStepY
	lda move_dx
	bmi ProbeStepXNeg
	jsr AddSpeedX
	.accu 8
	bra ProbeShift
ProbeStepXNeg:
	jsr SubSpeedX
	.accu 8
	bra ProbeShift
ProbeStepY:
	lda move_dy
	bmi ProbeStepYNeg
	jsr AddSpeedY
	.accu 8
	bra ProbeShift
ProbeStepYNeg:
	jsr SubSpeedY
	.accu 8
ProbeShift:
	lda slide_axis
	bne ProbeShiftX
	jsr ShiftY
	.accu 8
	bra ProbeFeet
ProbeShiftX:
	jsr ShiftX
	.accu 8
ProbeFeet:
	jsr FeetBlocked
	.accu 8
	php
	jsr LoadPlayer
	.accu 8
	plp
	rts

; One pixel on the perpendicular axis. Carry set when that pixel is blocked.
NudgePerp:
	.accu 8
	lda #$01
	sta slide_dist
	lda slide_axis
	bne NudgeSaveX
	lda player_y+2
	pha
	lda player_y+1
	pha
	lda player_y
	pha
	jsr ShiftY
	.accu 8
	bra NudgeTest
NudgeSaveX:
	lda player_x+2
	pha
	lda player_x+1
	pha
	lda player_x
	pha
	jsr ShiftX
	.accu 8
NudgeTest:
	jsr FeetBlocked
	.accu 8
	bcs NudgeRevert
	pla
	pla
	pla
	clc
	rts
NudgeRevert:
	lda slide_axis
	bne NudgeRevertX
	pla
	sta player_y
	pla
	sta player_y+1
	pla
	sta player_y+2
	sec
	rts
NudgeRevertX:
	pla
	sta player_x
	pla
	sta player_x+1
	pla
	sta player_x+2
	sec
	rts

ShiftY:
	.accu 8
	lda slide_sign
	bmi ShiftYNeg
	rep #$20
	.accu 16
	lda slide_dist
	and #$00ff
	clc
	adc player_y+1
	sta player_y+1
	sep #$20
	.accu 8
	rts
ShiftYNeg:
	rep #$20
	.accu 16
	lda slide_dist
	and #$00ff
	sta slide_tmp
	lda player_y+1
	sec
	sbc slide_tmp
	sta player_y+1
	sep #$20
	.accu 8
	rts

ShiftX:
	.accu 8
	lda slide_sign
	bmi ShiftXNeg
	rep #$20
	.accu 16
	lda slide_dist
	and #$00ff
	clc
	adc player_x+1
	sta player_x+1
	sep #$20
	.accu 8
	rts
ShiftXNeg:
	rep #$20
	.accu 16
	lda slide_dist
	and #$00ff
	sta slide_tmp
	lda player_x+1
	sec
	sbc slide_tmp
	sta player_x+1
	sep #$20
	.accu 8
	rts

SavePlayer:
	.accu 8
	lda player_x
	sta pos_save
	lda player_x+1
	sta pos_save+1
	lda player_x+2
	sta pos_save+2
	lda player_y
	sta pos_save+3
	lda player_y+1
	sta pos_save+4
	lda player_y+2
	sta pos_save+5
	rts

LoadPlayer:
	.accu 8
	lda pos_save
	sta player_x
	lda pos_save+1
	sta player_x+1
	lda pos_save+2
	sta player_x+2
	lda pos_save+3
	sta player_y
	lda pos_save+4
	sta player_y+1
	lda pos_save+5
	sta player_y+2
	rts

AddSpeedX:
	.accu 8
	clc
	lda player_x
	adc speed_lo
	sta player_x
	lda player_x+1
	adc speed_hi
	sta player_x+1
	lda player_x+2
	adc #$00
	sta player_x+2
	rts

SubSpeedX:
	.accu 8
	sec
	lda player_x
	sbc speed_lo
	sta player_x
	lda player_x+1
	sbc speed_hi
	sta player_x+1
	lda player_x+2
	sbc #$00
	sta player_x+2
	rts

AddSpeedY:
	.accu 8
	clc
	lda player_y
	adc speed_lo
	sta player_y
	lda player_y+1
	adc speed_hi
	sta player_y+1
	lda player_y+2
	adc #$00
	sta player_y+2
	rts

SubSpeedY:
	.accu 8
	sec
	lda player_y
	sbc speed_lo
	sta player_y
	lda player_y+1
	sbc speed_hi
	sta player_y+1
	lda player_y+2
	sbc #$00
	sta player_y+2
	rts

; TAD expects a 16-bit stack argument. Called from field and battle banks.
PlayEffect:
	php
	rep #$20
	.accu 16
	and #$00ff
	pha
	jsl tad_queueSoundEffect
	pla
	plp
	rtl

UpdateWalk:
	.accu 8
	lda moved
	bne WalkAdvance
	stz walk_time
	stz walk_frame
	rts
WalkAdvance:
	inc walk_time
	lda walk_time
	cmp #WALK_PERIOD
	bcc WalkDone
	stz walk_time
	lda walk_frame
	eor #$01
	sta walk_frame
	beq WalkDone
	; One contact per full walk cycle, only after actual movement.
	lda step_side
	eor #1
	sta step_side
	beq WalkLeft
	lda #SFX_STEP2
	bra WalkSound
WalkLeft:
	lda #SFX_STEP
WalkSound:
	jsl PlayEffect
WalkDone:
	rts

; Carry set when any corner of the feet box is in a solid map cell or off the map.
; A negative sprite origin is also blocked. The feet sit below and to the right of
; the origin, so they can still be on the map after the origin underflows. That
; underflow is a 16-bit value near $FFFF, which the camera reads as the far edge.
FeetBlocked:
	php
	rep #$30
	.accu 16
	.index 16
	lda player_x+1
	bmi FeetHit
	lda player_y+1
	bmi FeetHit
	lda player_x+1
	clc
	adc #FEET_X
	sta feet_x
	lda player_y+1
	clc
	adc #FEET_Y
	sta feet_y
	jsr PointSolid
	.accu 16
	bcs FeetHit
	lda feet_x
	clc
	adc #FEET_W-1
	sta feet_x
	jsr PointSolid
	.accu 16
	bcs FeetHit
	lda feet_x
	sec
	sbc #FEET_W-1
	sta feet_x
	lda feet_y
	clc
	adc #FEET_H-1
	sta feet_y
	jsr PointSolid
	.accu 16
	bcs FeetHit
	lda feet_x
	clc
	adc #FEET_W-1
	sta feet_x
	jsr PointSolid
	.accu 16
	bcs FeetHit
	plp
	clc
	sep #$30
	.accu 8
	.index 8
	rts
FeetHit:
	plp
	sec
	sep #$30
	.accu 8
	.index 8
	rts

PointSolid:
	.accu 16
	.index 16
	lda feet_x
	bmi PointYes
	lda feet_y
	bmi PointYes
	lda feet_x
	lsr a
	lsr a
	lsr a
	lsr a
	sta tile_x
	lda feet_y
	lsr a
	lsr a
	lsr a
	lsr a
.ifdef STORY_ATLAS
	cmp map_h
	bcs PointYes
	sta tile_y
	lda tile_x
	cmp map_w
	bcs PointYes
	lda #$0000
	ldy tile_y
	beq StoryIndexed
StoryMul:
	clc
	adc map_w
	dey
	bne StoryMul
StoryIndexed:
	clc
	adc tile_x
	tay
	jsl StoryColSolid
	bcs PointYes
.else
	cmp #FIELD_MAP_H
	bcs PointYes
	sta tile_y
	lda tile_x
	cmp #FIELD_MAP_W
	bcs PointYes
	lda #$0000
	ldy tile_y
	beq PointIndexed
PointMul:
	clc
	adc #FIELD_MAP_W
	dey
	bne PointMul
PointIndexed:
	clc
	adc tile_x
	tax
	sep #$20
	.accu 8
	lda.l FieldCollision,x
	rep #$20
	.accu 16
	and #$0001
	bne PointYes
.endif
	clc
	rts
PointYes:
	sec
	rts

; Scene commands can reposition the player or change the viewpoint
; while normal field movement is suspended.
SceneRecenter:
	jsr UpdateFieldCamera
SceneReproject:
	jsr UpdateFieldPlayer
	rtl

UpdateFieldCamera:
	rep #$30
	.accu 16
	.index 16
	lda player_x+1
	bmi CameraXZero
	cmp #$0078
	bcs CameraXMove
CameraXZero:
	lda #$0000
	bra CameraXStore
CameraXMove:
	sec
	sbc #$0078
.ifdef STORY_ATLAS
	cmp cam_max_x
	bcc CameraXStore
	beq CameraXStore
	lda cam_max_x
.else
	cmp #FIELD_CAMERA_MAX_X+1
	bcc CameraXStore
	lda #FIELD_CAMERA_MAX_X
.endif
CameraXStore:
	sta camera_x
	lda player_y+1
	bmi CameraYZero
	cmp #$0068
	bcs CameraYMove
CameraYZero:
	lda #$0000
	bra CameraYStore
CameraYMove:
	sec
	sbc #$0068
.ifdef STORY_ATLAS
	cmp cam_max_y
	bcc CameraYStore
	beq CameraYStore
	lda cam_max_y
.else
	cmp #FIELD_CAMERA_MAX_Y+1
	bcc CameraYStore
	lda #FIELD_CAMERA_MAX_Y
.endif
CameraYStore:
	sta camera_y
	sep #$30
	.accu 8
	.index 8
	rts

UpdateFieldPlayer:
	rep #$30
	.accu 16
	.index 16
	lda player_x+1
	sec
	sbc camera_x
	bpl ScreenXOk
	lda #$0000
ScreenXOk:
	sta screen_x
	lda player_y+1
	sec
	sbc camera_y
	bpl ScreenYOk
	lda #$0000
ScreenYOk:
	sta screen_y
	sep #$30
	.accu 8
	.index 8
	rts

.ifdef STORY_ATLAS
; Count successful movement on encounter maps. Towns and interiors stay safe.
CheckForestEncounter:
	.accu 8
	lda map_id
	cmp #16
	bcs TouchOut
	lda moved
	beq TouchOut
	lda sign_open
	bne TouchOut
	jsr FieldTile
	.accu 8
	jsl CampaignApproach
	bcs TouchOut
	jsr FieldSafeTile
	.accu 8
	bcs TouchOut
	lda.l wood_steps
	beq TouchRoll
	dec a
	sta.l wood_steps
	rts
TouchRoll:
	; Use a separate field roll so walking does not consume battle RNG.
	lda idle_time
	eor player_x+1
	clc
	adc player_y+1
	eor.l wood_roll
	sta.l wood_roll
	and #$7f
	clc
	adc #112
	sta.l wood_steps
	lda.l wood_roll
	lsr a
	lsr a
	sta.l wood_roll
	lda #0
	sta.l scripted_encounter
	jmp StartFieldBattle
TouchOut:
	rts

; Feet tile under the walker. Used by encounters, safe ground, and boss sites.
FieldTile:
	php
	rep #$30
	.accu 16
	.index 16
	lda player_x+1
	clc
	adc #FEET_X
	lsr a
	lsr a
	lsr a
	lsr a
	sta tile_x
	lda player_y+1
	clc
	adc #FEET_Y
	lsr a
	lsr a
	lsr a
	lsr a
	sta tile_y
	plp
	.accu 8
	rts

; Carry set when this tile is a settlement pocket.
FieldSafeTile:
	.accu 8
	lda map_id
	cmp #2
	bne SafeCoast
	lda tile_x
	cmp #18
	bcc SafeNo
	cmp #24
	bcs SafeNo
	lda tile_y
	cmp #12
	bcc SafeNo
	cmp #17
	bcs SafeNo
	sec
	rts
SafeCoast:
	cmp #3
	bne SafeNo
	lda tile_x
	cmp #10
	bcs SafeNo
	lda tile_y
	cmp #11
	bcs SafeNo
	sec
	rts
SafeNo:
	clc
	rts

StartFieldBattle:
	.accu 8
	lda #2
	sta battle
	lda #1
	sta battle_latch
	stz battle_time
	jsr PickBattleBg
	.accu 8
	jsr BuildMode7
	.accu 8
	; The pickup and looping battle theme share a single SPC clock.
	lda #SONG_ENCOUNTER
	jsr PlaySong
	.accu 8
	rts

StartFieldBattleFar:
	jsr StartFieldBattle
	.accu 8
	rtl

; A or B on a boss tile starts that fight. Story flags can wait.
; DrawBossMarks puts a white "!" on each of those tiles while the field is open.
CheckBossFight:
	.accu 8
	lda map_id
	cmp #16
	bcs BossOut
	lda sign_open
	bne BossOut
	lda battle
	bne BossOut
	lda edge
	ora edge+1
	bpl BossOut
	jsr FieldTile
	.accu 8
	jsr BossScanTile
	.accu 8
	bcs BossBegin
	jsl FrontTile
	.accu 8
	jsr BossScanTile
	.accu 8
	bcc BossOut
BossBegin:
	lda #2
	sta.l scripted_encounter
	jmp StartFieldBattle
BossOut:
	rts

BossScanTile:
	.accu 8
	.index 8
	ldx #0
BossScan:
	txa
	cmp.l BossSiteCount
	bcs BossMiss
	lda.l BossSiteMap,x
	cmp map_id
	bne BossNext
	lda.l BossSiteX,x
	cmp tile_x
	bne BossNext
	lda.l BossSiteY,x
	cmp tile_y
	bne BossNext
	lda.l BossSiteEncounter,x
	sta.l scripted_fight
	jsl CampaignBossGate
	.accu 8
	bcc BossNext
	sec
	rts
BossNext:
	inx
	bra BossScan
BossMiss:
	clc
	rts

BattleStep:
	.accu 8
	inc battle_time
	lda battle
	cmp #BATTLE_SCRIPT_FADE
	beq BattleScriptFade
	cmp #2
	beq BattleWhirlpool
	cmp #6
	beq BattleFadeIn
	cmp #5
	beq BattleFadeOut
	cmp #7
	beq FieldFadeIn
	cmp #4
	bne BattleStepDone
	jsl BattleInput
	jsl BattleOam
	.accu 8
	rts
; Town has more than 255 tiles. Fade directly instead of capturing Mode 7.
BattleScriptFade:
	lda battle_time
	cmp #16
	bcc BattleStepDone
	bra BattleLoad
BattleWhirlpool:
	lda battle_time
	cmp #WhirlpoolFrames
	bcc BattleStepDone
BattleLoad:
	stz $420c
	lda #6
	sta battle
	stz battle_time
	jsr BuildBattleScreen
	.accu 8
	rts
BattleFadeIn:
	lda battle_time
	cmp #16
	bcc BattleStepDone
	lda #4
	sta battle
	stz battle_time
	rts
BattleFadeOut:
	lda battle_time
	cmp #16
	bcc BattleStepDone
	jmp BattleRestore
FieldFadeIn:
	lda battle_time
	cmp #16
	bcc BattleStepDone
	stz battle
BattleStepDone:
	rts

; Preserve the new travel countdown across win, loss and flight.
BattleRestore:
	sep #$30
	.accu 8
	.index 8
	lda #7
	sta battle
	stz battle_time
	lda #1
	sta battle_latch
BattleReload:
	jsr RestoreFieldDisplay
	.accu 8
	jsl PlateauWolfReturn
	.accu 8
	jsl CampaignBattleReturn
	.accu 8
	lda.l scripted_encounter
	cmp #2
	bcc BattleKeepScript
	lda #0
	sta.l scripted_encounter
BattleKeepScript:
	stz toast_time
	stz battle_time
	lda #7
	sta battle
	lda #1
	sta battle_latch
	lda #0
	sta $2100
	lda #$81
	sta $4200
	cli
	lda #SONG_BOOT
	jsr PlaySong
	.accu 8
	rts

; Display restoration is shared by battle return and closing the field menu.
; Encounter placement/latches and song changes belong to BattleReload above.
RestoreFieldDisplay:
	sei
	stz $4200
	stz $420c
	lda #$80
	sta $2100
	ldx #0
RestoreDisplaySave:
	lda player_x,x
	sta battle_hold,x
	inx
	cpx #6
	bne RestoreDisplaySave
	jsr UploadStoryGfx
	jsr LoadStoryMap
	.accu 8
	ldx #0
RestoreDisplayLoad:
	lda battle_hold,x
	sta player_x,x
	inx
	cpx #6
	bne RestoreDisplayLoad
	stz $2106
	jsr UpdateFieldCamera
	jsr UpdateFieldPlayer
	jsl BuildFieldOam
	.accu 8
	jsr FlushFieldPpu
	.accu 8
	rts

OpenFieldScreen:
	php
	sep #$30
	.accu 8
	.index 8
	sei
	stz $4200
	lda #$80
	sta $2100
	jsr ClearOam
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
	; The field menu uses one solid indigo palette and the party's sprite colors.
	stz $4300
	lda #$22
	sta $4301
	lda #$30
	sta $2121
	rep #$20
	.accu 16
	lda #32
	sta $4305
	lda #FieldWindowPal
	sta $4302
	sep #$20
	.accu 8
	lda #:FieldWindowPal
	sta $4304
	lda #1
	sta $420b
	; Palettes 0-2 hold green / yellow / red fills for the party HP bars.
	jsl FieldUploadHpBarPals
	; Palette 5 is the same window with gray ink for commands that are not built yet.
	lda #$50
	sta $2121
	rep #$20
	.accu 16
	lda #32
	sta $4305
	lda #FieldWindowPal
	sta $4302
	sep #$20
	.accu 8
	lda #:FieldWindowPal
	sta $4304
	lda #1
	sta $420b
	lda #$5f
	sta $2121
	lda #$52
	sta $2122
	lda #$4a
	sta $2122
	; Portraits use palette 4. The gray upload moved the CGRAM address.
	lda #$40
	sta $2121
	rep #$20
	.accu 16
	lda #32
	sta $4305
	lda #PartyPal
	sta $4302
	sep #$20
	.accu 8
	lda #:PartyPal
	sta $4304
	lda #1
	sta $420b
	; Copy the first pose from each strip into contiguous BG tiles 256-271.
	lda #$80
	sta $2115
	lda #1
	sta $4300
	lda #$18
	sta $4301
	lda #:PartyChr
	sta $4304
	rep #$20
	.accu 16
	lda #$7000
	sta $2116
	ldx #0
FieldPortraitStrip:
	jsl FormationStrip
	sta $4302
	lda #64
	sta $4305
	sep #$20
	.accu 8
	lda #1
	sta $420b
	rep #$20
	.accu 16
	inx
	inx
	cpx #16
	bne FieldPortraitStrip
	sep #$20
	.accu 8
	jsl FieldMenuCompose
	jsl FieldMenuPaint
	lda #15
	sta $2100
	lda #$81
	sta $4200
	cli
	plp
	rtl

; Keep the PPU blank until the saved field and its clipping window are ready.
RevealLoadedField:
	php
	sep #$30
	.accu 8
	.index 8
	jsr RestoreFieldDisplay
	.accu 8
	jsl OpenLoadWindow
	plp
	rtl

RestoreAfterTitleCards:
	sep #$30
	.accu 8
	.index 8
	jsr RestoreFieldDisplay
	.accu 8
	lda #WARP_FADE
	sta warp_effect
	stz $2100
	lda #$81
	sta $4200
	cli
	jsl FadeFromBlack
	stz warp_effect
	rtl

CloseFieldScreen:
	php
	sep #$30
	.accu 8
	.index 8
	jsr RestoreFieldDisplay
	.accu 8
	lda.l ui_toast
	sta toast_time
	lda #15
	sta $2100
	lda #$81
	sta $4200
	cli
	plp
	rtl

PlaySong:
	php
	rep #$20
	.accu 16
	and #$00ff
	pha
	jsl tad_loadSong
	pla
	plp
	rts

; Battle commands live in another bank. A jsr from there would land in this
; bank's data instead of PlaySong.
PlaySongFar:
	jsr PlaySong
	rtl

BuildMode7:
	php
	sei
	sep #$20
	.accu 8
	stz $4200
	jsl CaptureField
	.accu 8
	; Never reveal the new tilemap halfway down a scanline.
Mode7Ready:
	lda $4212
	bpl Mode7Ready
	lda #$0f
	sta $2100
	lda #$81
	sta $4200
	cli
	plp
	rts

; The high nibble of the cell under the enemy. Off the map stays forest.
PickBattleBg:
	php
	rep #$30
	.accu 16
	.index 16
	lda player_x+1
	clc
	adc #FEET_X
	lsr a
	lsr a
	lsr a
	lsr a
	sta tile_x
	lda player_y+1
	clc
	adc #FEET_Y
	lsr a
	lsr a
	lsr a
	lsr a
	cmp map_h
	bcs BattleBgForest
	sta tile_y
	lda tile_x
	cmp map_w
	bcs BattleBgForest
	lda #$0000
	ldy tile_y
	beq BattleBgIndexed
BattleBgMul:
	clc
	adc map_w
	dey
	bne BattleBgMul
BattleBgIndexed:
	clc
	adc tile_x
	tay
	sep #$20
	.accu 8
	lda [col_ptr],y
	lsr a
	lsr a
	lsr a
	lsr a
	sta battle_bg
	jsr BattlePicFromMap
	.accu 8
	plp
	rts
BattleBgForest:
	sep #$20
	.accu 8
	stz battle_bg
	jsr BattlePicFromMap
	.accu 8
	plp
	rts

; Ashen Coast picks shore, woods, or jetty from the ground. Other encounter
; maps pick from the painted zone in the high nibble. Outdoor towns share the town square.
.define BATTLE_PIC_MARKET 25
.define BATTLE_PIC_TOWN 41
BattlePicFromMap:
	.accu 8
	php
	sep #$30
	.accu 8
	.index 8
	lda map_id
	cmp #3
	bne BattlePicNotCoast
	lda battle_bg
	cmp #2
	bne BattlePicCoastNotSand
	lda #1
	sta battle_bg
	bra BattlePicDone
BattlePicCoastNotSand:
	cmp #0
	bne BattlePicCoastJetty
	lda #2
	sta battle_bg
	bra BattlePicDone
BattlePicCoastJetty:
	lda #3
	sta battle_bg
	bra BattlePicDone
BattlePicNotCoast:
	cmp #16
	bcs BattlePicSettlement
	lda battle_bg
	and #3
	sta battle_bg
	lda map_id
	asl a
	asl a
	clc
	adc battle_bg
	tax
	lda.l BattlePicByMap,x
	sta battle_bg
	bra BattlePicDone
BattlePicSettlement:
	cmp #16
	beq BattlePicTown
	cmp #RUINS_MAP
	beq BattlePicTown
	cmp #FIRST_VILLAGE_MAP
	bcc BattlePicInterior
	cmp #FIRST_SERVICE_MAP
	bcs BattlePicInterior
BattlePicTown:
	lda #BATTLE_PIC_TOWN
	sta battle_bg
	bra BattlePicDone
BattlePicInterior:
	stz battle_bg
BattlePicDone:
	plp
	rts

; Battle VRAM, in words:
; $0000-$501F  the picture, 8bpp. Tile 0 is empty. Tiles 1-640 are the scene.
; $5020-$57FF  BG2 enemy characters: transparent tile plus up to 125 art tiles.
; $5800-$5BFF  BG2 tilemap, enemies above the two menu windows.
; $5C00-$5FFF  BG1 tilemap. The bottom eight rows stay empty for the menu.
; $6000-$7EBF  existing BG2 menu characters and OBJ graphics.
; $7FF0        one blank OBJ tile, so empty actor cells stay transparent.
; Picture colors sit at CGRAM 128. Menu palettes 0-7 are colors 0-127.
BuildBattleScreen:
	php
	sei
	sep #$20
	.accu 8
	stz $4200
	lda #$80
	sta $2100
	stz $2106
	lda #$03
	sta $2105
	lda #$5c
	sta $2107
	lda #$58
	sta $2108
	lda #$40
	sta $210b
	lda #$13
	sta $212c
	stz $212d
	stz $2130
	stz $2131
	; Sprite base 3 is word $6000. Size pair 0 lets OAM select 8x8 or 16x16.
	lda #$03
	sta $2101
	stz $210d
	stz $210d
	stz $210e
	stz $210e
	jsr ClearOam
	.accu 8
	; Actor colors go down first. That upload also writes a window block at
	; $A0, and the picture palette now lives across those same colors.
	jsr UploadStoryActorPal
	.accu 8
	jsr UploadBattlePic
	.accu 8
	jsl BattleWindows
	.accu 8
	jsl BattleBoot
	.accu 8
	; UploadWood runs after BattleBoot (WoodInit) so only the active
	; encounter's distinct enemy types (max 3) are loaded into VRAM.
	jsl UploadWood
	.accu 8
	jsl BattlePaint
	jsl BattleOam
	jsl BattleSetOamSizeFlags
	.accu 8
	; Keep forced blank until the next real VBlank starts (StoreLevel clears
	; bit 7 at brightness 0). Waiting out any in-progress VBlank and reading
	; $4210 prevents a latched NMI from firing mid-VBlank after a long
	; UploadWood and spilling WoodBattlePalettes / HDMA into active display.
BuildBattleWaitActive:
	lda $4212
	bmi BuildBattleWaitActive
	lda $4210
	lda #$81
	sta $4200
	cli
	plp
	rts

; battle_bg names the packed picture. Forest is 0.
UploadBattlePic:
	php
	sep #$30
	.accu 8
	.index 8
	lda battle_bg
	cmp #BattlePicCount
	bcc BattlePicHave
	lda #0
BattlePicHave:
	sta $5a
	rep #$30
	.accu 16
	.index 16
	and #$00ff
	asl a
	tax
	lda #BattleChrAEnd-BattleChrA
	sta $4305
	lda.l BattlePicChrA,x
	sta $4302
	stz $2116
	; Index must be 8-bit here. A 16-bit TAX keeps the high byte of the
	; picture address, and the bank table is then read from the wrong place.
	sep #$30
	.accu 8
	.index 8
	ldx $5a
	lda.l BattlePicChrABank,x
	sta $4304
	lda #$01
	sta $4300
	lda #$18
	sta $4301
	lda #$80
	sta $2115
	lda #$01
	sta $420b
	rep #$30
	.accu 16
	.index 16
	lda $5a
	and #$00ff
	asl a
	tax
	lda #BattleChrBEnd-BattleChrB
	sta $4305
	lda.l BattlePicChrB,x
	sta $4302
	lda #$4000
	sta $2116
	sep #$30
	.accu 8
	.index 8
	ldx $5a
	lda.l BattlePicChrBBank,x
	sta $4304
	lda #$01
	sta $420b
	rep #$20
	.accu 16
	lda #BattleMapEnd-BattleMap
	sta $4305
	lda #BattleMap
	sta $4302
	lda #$5c00
	sta $2116
	sep #$20
	.accu 8
	lda #:BattleMap
	sta $4304
	lda #$01
	sta $420b
	rep #$30
	.accu 16
	.index 16
	lda $5a
	and #$00ff
	asl a
	tax
	lda #128
	sta $4305
	lda.l BattlePicPal,x
	sta $4302
	sep #$30
	.accu 8
	.index 8
	ldx $5a
	lda.l BattlePicPalBank,x
	sta $4304
	lda #$00
	sta $4300
	lda #$22
	sta $4301
	lda #128
	sta $2121
	lda #$01
	sta $420b
	rep #$20
	.accu 16
	lda #StoryActorChrEnd-StoryActorChr
	sta $4305
	lda #StoryActorChr
	sta $4302
	lda #$6000
	sta $2116
	sep #$20
	.accu 8
	lda #:StoryActorChr
	sta $4304
	lda #$01
	sta $4300
	lda #$18
	sta $4301
	lda #$80
	sta $2115
	lda #$01
	sta $420b
	; Yellow name letters sit on the sign-fade tiles battle does not draw.
	rep #$20
	.accu 16
	lda #YellowChrEnd-YellowChr
	sta $4305
	lda #YellowChr
	sta $4302
	lda #YELLOW_VRAM
	sta $2116
	sep #$20
	.accu 8
	lda #:YellowChr
	sta $4304
	lda #$01
	sta $420b
	; Gauge tiles follow the yellow letters, still inside the fade copies.
	rep #$20
	.accu 16
	lda #GaugeChrEnd-GaugeChr
	sta $4305
	lda #GaugeChr
	sta $4302
	lda #GAUGE_VRAM
	sta $2116
	sep #$20
	.accu 8
	lda #:GaugeChr
	sta $4304
	lda #$01
	sta $420b
	; Four party members. Eight strips: five pose tops and bottoms for each
	; actor. The victory and prone frames are part of the same character block.
	rep #$10
	.index 16
	ldx #$0000
PartyStrip:
	rep #$20
	.accu 16
	lda #320
	sta $4305
	lda.l PartyDst,x
	sta $2116
	jsl FormationStrip
	sta $4302
	sep #$20
	.accu 8
	lda #:PartyChr
	sta $4304
	lda #$01
	sta $420b
	inx
	inx
	cpx #16
	bne PartyStrip
	sep #$10
	.index 8
	; Eight blue palettes, one per menu row, at colors 0-127. The picture
	; owns colors 128-191, so it can keep its 63 colors.
	rep #$20
	.accu 16
	lda #256
	sta $4305
	lda #WindowPal
	sta $4302
	sep #$20
	.accu 8
	lda #:WindowPal
	sta $4304
	lda #$00
	sta $4300
	lda #$22
	sta $4301
	stz $2121
	lda #$01
	sta $420b
	; Palette 4 is the hit flash. The picture stops at color 191.
	lda #$c0
	sta $2121
	rep #$20
	.accu 16
	lda #32
	sta $4305
	lda #FlashPal
	sta $4302
	sep #$20
	.accu 8
	lda #:FlashPal
	sta $4304
	lda #$00
	sta $4300
	lda #$22
	sta $4301
	lda #$01
	sta $420b
	; OBJ palette 7 is the monochrome pre-attack cue.
	lda #$f0
	sta $2121
	rep #$20
	.accu 16
	lda #32
	sta $4305
	lda #AttackPal
	sta $4302
	sep #$20
	.accu 8
	lda #:AttackPal
	sta $4304
	lda #$00
	sta $4300
	lda #$22
	sta $4301
	lda #$01
	sta $420b
	; OBJ palette 5. The three companions share it. Color 0 stays clear.
	lda #$d0
	sta $2121
	rep #$20
	.accu 16
	lda #PartyPalEnd-PartyPal
	sta $4305
	lda #PartyPal
	sta $4302
	sep #$20
	.accu 8
	lda #:PartyPal
	sta $4304
	lda #$01
	sta $420b
	lda #$80
	sta $2115
	rep #$20
	.accu 16
	; Target triangle (364) and rising level arrow (365).
	lda #$76c0
	sta $2116
	lda #64
	sta $4305
	lda #MarkTile
	sta $4302
	sep #$20
	.accu 8
	lda #:MarkTile
	sta $4304
	lda #1
	sta $4300
	lda #$18
	sta $4301
	lda #1
	sta $420b
	plp
	rts

ChartClear:
	jsr ClearOam
	rtl
ClearOam:
	php
	sep #$20
	rep #$10
	.accu 8
	.index 16
	stz $2102
	stz $2103
	ldy #$0080
ClearOamLow:
	stz $2104
	lda #$f0
	sta $2104
	stz $2104
	stz $2104
	dey
	bne ClearOamLow
	lda #$01
	sta $2103
	stz $2102
	ldy #$0020
ClearOamHigh:
	stz $2104
	dey
	bne ClearOamHigh
	plp
	rts
.endif

; Scroll and the player sprite. Only call this in vblank or forced blank.
; A mid-frame write to these ports latches on the scanline the CPU has reached.
FlushFieldPpu:
.ifdef STORY_ATLAS
	; Collision can advance the camera after the last displayed field.
	rep #$20
	.accu 16
	lda camera_x
	sta shown_x
	lda camera_y
	sta shown_y
.endif
	sep #$20
	.accu 8
	lda camera_x
	sta $210d
	lda camera_x+1
	sta $210d
	; The PPU shows one line below the value written here.
	rep #$20
	.accu 16
	lda camera_y
	dec a
	sep #$20
	.accu 8
	sta $210e
	xba
	sta $210e
.ifdef STORY_ATLAS
	jsl FlushStoryVBlank
	.accu 8
	rts
.else
	stz $2102
	stz $2103
	lda screen_x
	sta $2104
	lda screen_y
	sta $2104
	; facing 0 down, 1 up, 2 right, 3 left. Each has its own stride pair.
	lda facing
	asl a
	clc
	adc walk_frame
	asl a
	sta $2104
	lda #$3e
	sta $2104
	stz $2102
	lda #$01
	sta $2103
	lda #$02
	sta $2104
	stz $2104
	rts
.endif

Poll:
	sep #$20
	.accu 8
PollWait:
	lda $4212
	and #$01
	bne PollWait
	rep #$20
	.accu 16
	lda $4218
	sta held
	eor prev
	and held
	sta edge
	lda held
	sta prev
	sep #$20
	.accu 8
	rts

DmaBoot:
	.accu 8
	rep #$20
	.accu 16
	lda #LogoTilesEnd-LogoTiles
	sta $4305
	lda #LogoTiles
	sta $4302
	lda #$1000
	sta $2116
	sep #$20
	.accu 8
	stz $4304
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
	lda #LogoMapEnd-LogoMap
	sta $4305
	lda #LogoMap
	sta $4302
	lda #$0000
	sta $2116
	sep #$20
	.accu 8
	lda #$01
	sta $420b
	rep #$20
	.accu 16
	lda #LogoPalEnd-LogoPal
	sta $4305
	lda #LogoPal
	sta $4302
	sep #$20
	.accu 8
	stz $2121
	lda #$00
	sta $4300
	lda #$22
	sta $4301
	lda #$01
	sta $420b
	rts

DmaToy:
	.accu 8
	rep #$20
	.accu 16
	lda #ToyTilesEnd-ToyTiles
	sta $4305
	lda #ToyTiles
	sta $4302
	lda #$1000
	sta $2116
	sep #$20
	.accu 8
	lda #:ToyTiles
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
	lda #ToyMapEnd-ToyMap
	sta $4305
	lda #ToyMap
	sta $4302
	lda #$0000
	sta $2116
	sep #$20
	.accu 8
	lda #:ToyMap
	sta $4304
	lda #$01
	sta $420b
	rep #$20
	.accu 16
	lda #ToyPalEnd-ToyPal
	sta $4305
	lda #ToyPal
	sta $4302
	sep #$20
	.accu 8
	lda #:ToyPal
	sta $4304
	stz $2121
	lda #$00
	sta $4300
	lda #$22
	sta $4301
	lda #$01
	sta $420b
	rts

UploadTitle:
	.accu 8
	rep #$20
	.accu 16
	lda #TitleTilesEnd-TitleTiles
	sta $4305
	lda #TitleTiles
	sta $4302
	lda #$1000
	sta $2116
	sep #$20
	.accu 8
	lda #:TitleTiles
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
	lda #TitleMapEnd-TitleMap
	sta $4305
	lda #TitleMap
	sta $4302
	lda #$0000
	sta $2116
	sep #$20
	.accu 8
	lda #:TitleMap
	sta $4304
	lda #$01
	sta $420b
	rep #$20
	.accu 16
	lda #TitlePalEnd-TitlePal
	sta $4305
	lda #TitlePal
	sta $4302
	sep #$20
	.accu 8
	lda #:TitlePal
	sta $4304
	stz $2121
	lda #$00
	sta $4300
	lda #$22
	sta $4301
	lda #$01
	sta $420b
	lda #$03
	sta $2105
	stz $2107
	lda #$01
	sta $210b
	sta $212c
	rts

Empty:
	rti

VBlank:
	rep #$30
	.accu 16
	.index 16
	pha
	phx
	phy
	phb
	phd
	lda #$0000
	tcd
	sep #$20
	.accu 8
	lda #$00
	pha
	plb
	rep #$30
	.accu 16
	.index 16
	lda phase
	and #$00ff
	cmp #$0003
	bcs FieldVBlank
	cmp #$0002
	bcs TitleVBlank
	jsr BootLevel
	.accu 16
	bra StoreLevel
TitleVBlank:
	.accu 16
	jsr TitleLevel
	.accu 16
	pha
.ifndef STORY_ATLAS
	jsr UpdatePrompt
.endif
	.accu 16
	pla
	bra StoreLevel
FieldVBlank:
.ifdef STORY_ATLAS
	lda battle
	and #$00ff
	beq FieldDraw
	cmp #$0007
	beq ReturnFade
	jsl BattleVBlank
	bra StoreLevel
ReturnFade:
	jsl AdvanceFieldAnim
	.accu 16
	jsr FlushFieldPpu
	.accu 8
	jsl BattleBright
	bra StoreLevel
FieldDraw:
	.accu 16
	lda.l field_ui
	and #$00ff
	beq FieldDrawWorld
	cmp #$0001
	beq FieldDrawWorld
	cmp #MAP_UI
	bne FieldNormalUi
	jsl ChartPulse
	bra FieldUiLit
FieldNormalUi:
	cmp #TITLE_CARD_UI
	bne FieldPaintMenu
	jmp FieldBrightDone
FieldPaintMenu:
	jsl FieldMenuPaint
FieldUiLit:
	.accu 16
	lda #$000f
	bra StoreLevel
FieldDrawWorld:
.endif
	jsl AdvanceFieldAnim
	.accu 16
	jsr FlushFieldPpu
	.accu 8
	rep #$20
	.accu 16
FieldBright:
	; The village fade owns brightness until WarpTransition clears it.
	; An NMI that forces level 15 here shows one lit frame, then the fade
	; starts over. That flash is the exit from Veyrwood onto the forest.
	sep #$20
	.accu 8
	lda warp_effect
	cmp #WARP_FADE
	beq FieldBrightDone
	rep #$20
	.accu 16
	lda #$000f
.ifdef STORY_ATLAS
	jsl RestBrightness
.endif
StoreLevel:
	sep #$20
	.accu 8
	sta $2100
FieldBrightDone:
	; A song transfer can span most of a refresh. Finish all PPU work,
	; including the whirlpool HDMA pointers, before servicing the APU.
	jsl tad_process
	rep #$30
	.accu 16
	.index 16
	pld
	plb
	ply
	plx
	pla
	rti

BootLevel:
	.accu 16
	lda frame
	cmp #BOOT_END
	bcs BootReady
	inc frame
BootReady:
	lda frame
	cmp #BOOT_IN
	bcc BootDark
	cmp #BOOT_SHOWN
	bcc BootIn
	cmp #BOOT_HOLD
	bcc BootLit
	cmp #BOOT_OUT
	bcc BootOut
BootDark:
	lda #$0000
	rts
BootIn:
	sec
	sbc #BOOT_IN
	lsr a
	rts
BootLit:
	lda #$000f
	rts
BootOut:
	lda #BOOT_OUT
	sec
	sbc frame
	lsr a
	rts

TitleLevel:
	.accu 16
	lda frame
	cmp #FADE
	bcs TitleReady
	inc frame
TitleReady:
	lda frame
	cmp #FADE
	bcc TitleFade
	lda #$000f
	rts
TitleFade:
	lsr a
	rts

.ifndef STORY_ATLAS
UpdatePrompt:
	.accu 16
	lda note
	beq ShowPress
	lda shown
	bne RefreshMark
	inc shown
	lda #SoonRow
	jsr CopyPrompt
	.accu 16
RefreshMark:
	lda #$02A9
	sta $2116
	sep #$20
	.accu 8
	lda #$80
	sta $2115
	rep #$20
	.accu 16
	lda prefix
	sta $2118
	dec note
	rts
ShowPress:
	.accu 16
	lda shown
	beq PromptDone
	stz shown
	lda #PressRow
	jsr CopyPrompt
	.accu 16
PromptDone:
	rts

CopyPrompt:
	.accu 16
	pha
	lda #$02A0
	sta $2116
	pla
	sta $4302
	lda #PressRowEnd-PressRow
	sta $4305
	sep #$20
	.accu 8
	lda #:PressRow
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
	rts
.endif

.ifdef STORY_ATLAS
EnterStory:
	sep #$30
	.accu 8
	.index 8
	sei
	stz $4200
	lda #$80
	sta $2100
	jsr UploadStoryGfx
	.accu 8
	; The bed occupies (3,4)-(3,5). Start on the first free tile below it.
	lda #TOWN_HOME_MAP
	sta map_id
	rep #$20
	.accu 16
	lda #48
	sta land_px
	lda #97
	sta land_py
	sep #$20
	.accu 8
	jsr LoadStoryMap
	.accu 8
	stz facing
	stz walk_time
	stz walk_frame
	stz step_side
	stz garden_exit_held
	stz warp_effect
	stz idle_time
	stz battle
	stz battle_time
	stz battle_latch
	stz battle_end
	stz battle_bg
	lda #$00
	sta.l scripted_encounter
	sta.l btl_meet
	sta.l btl_gone
	sta.l btl_dragon
	jsl BattleNewGame
	lda #0
	sta.l wood_roll
	sta.l field_ui
	sta.l rest_phase
	.accu 8
	jsl ResetForestTravel
	jsr UpdateFieldCamera
	.accu 8
	jsr UpdateFieldPlayer
	.accu 8
	jsr FlushFieldPpu
	.accu 8
	lda #$03
	sta phase
	stz frame
	stz anim_time
	stz anim_frame
	; Stay in forced blank with NMI off; StartFieldDev either opens CONTINUE
	; directly via OpenFieldScreen or fades Kael's room in from black.
	rts

UploadStoryGfx:
	sep #$20
	.accu 8
	jsr ClearOam
	stz overlay_end
	stz shown_anim
	lda #0
	sta.l speech_gfx
	sta.l scene_loaded
	sta.l field_oam_ready
	rep #$20
	.accu 16
	lda #StoryChrEnd-StoryChr
	sta $4305
	lda #StoryChr
	sta $4302
	lda #$1000
	sta $2116
	sep #$20
	.accu 8
	lda #:StoryChr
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
	lda #StoryActorChrEnd-StoryActorChr
	sta $4305
	lda #StoryActorChr
	sta $4302
	lda #$6000
	sta $2116
	sep #$20
	.accu 8
	lda #:StoryActorChr
	sta $4304
	lda #$01
	sta $4300
	lda #$18
	sta $4301
	lda #$80
	sta $2115
	lda #$01
	sta $420b
	jsr UploadStoryActorPal
	; Battle points BG1 at word $0000 and turns BG2 on. The field picture
	; lives at word $1000, and BG2 stays off. OBJ names sit at word $6000,
	; with the battle sprites, so an 8bpp field can pass word $4000.
	lda #$01
	sta $210b
	stz $2108
	lda #$03
	sta $2101
	lda #$03
	sta $2107
	lda #$11
	sta $212c
	lda #$03
	sta $2105
	rts

LoadStoryMap:
	php
	rep #$30
	.accu 16
	.index 16
	; StoryGfx is 16 bytes per map. StoryHeads is 32, so one shift turns a
	; header index into a graphics index. Long loads are indexed by X.
	lda map_id
	and #$00ff
	asl a
	asl a
	asl a
	asl a
	asl a
	pha
	lsr a
	tax
	lda.l StoryGfx,x
	beq StoryGfxReady
	sta $4305
	lda.l StoryGfx+2,x
	sta $4302
	lda #$1000
	sta $2116
	sep #$20
	.accu 8
	lda.l StoryGfx+4,x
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
StoryGfxReady:
	pla
	tax
	lda.l StoryHeads,x
	sta map_w
	lda.l StoryHeads+2,x
	sta map_h
	lda.l StoryHeads+4,x
	sta cam_max_x
	lda.l StoryHeads+6,x
	sta cam_max_y
	sep #$20
	.accu 8
	lda.l StoryHeads+9,x
	sta warp_left
	lda.l StoryHeads+14,x
	sta $4304
	lda.l StoryHeads+12,x
	sta $4302
	lda.l StoryHeads+13,x
	sta $4303
	rep #$20
	.accu 16
	lda #$2000
	sta $4305
	lda #$0000
	sta $2116
	sep #$20
	.accu 8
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
	txa
	pha
	lsr a
	tax
	lda.l StoryGfx+6,x
	sta $4302
	lda #$0200
	sta $4305
	sep #$20
	.accu 8
	lda.l StoryGfx+8,x
	sta $4304
	rep #$20
	.accu 16
	pla
	tax
	sep #$20
	.accu 8
	lda #$00
	sta $4300
	lda #$22
	sta $4301
	stz $2121
	lda #$01
	sta $420b
	lda.l StoryHeads+16,x
	sta col_ptr
	lda.l StoryHeads+17,x
	sta col_ptr+1
	lda.l StoryHeads+18,x
	sta col_ptr+2
	lda.l StoryHeads+20,x
	sta warp_ptr
	lda.l StoryHeads+21,x
	sta warp_ptr+1
	lda.l StoryHeads+22,x
	sta warp_ptr+2
	rep #$20
	.accu 16
	lda.l StoryHeads+10,x
	sta name_ptr
	lda.l StoryHeads+28,x
	sta sign_ptr
	sep #$20
	.accu 8
	lda.l StoryHeads+30,x
	sta sign_ptr+2
	lda #:StoryHeads
	sta name_ptr+2
	lda.l StoryHeads+31,x
	sta sign_count
	jsl SetStoryToast
	stz sign_open
	stz sign_fade
	lda #MENU_TONE_BLUE
	sta.l menu_tone
	stz player_x
	stz player_y
	rep #$20
	.accu 16
	lda land_px
	sta player_x+1
	lda land_py
	sta player_y+1
	sep #$30
	.accu 8
	.index 8
	jsr UploadStoryActorPal
	jsl DrawFarmPlots
	jsl UploadPlateauLyra
	jsl UploadForestElder
	plp
	rts

; The story map palette is 256 colors and occupies all of CGRAM. The sprite
; colors have to be written after that, or the walker is a black silhouette.
; Field guests use OBJ palette 6 at $E0 and the walker is palette 7 at $F0.
UploadStoryActorPal:
	rep #$20
	.accu 16
	lda #StoryActorPalEnd-StoryActorPal
	sta $4305
	lda #StoryActorPal
	sta $4302
	sep #$20
	.accu 8
	lda #:StoryActorPal
	sta $4304
	lda #$00
	sta $4300
	lda #$22
	sta $4301
	lda #$e0
	sta $2121
	lda #$01
	sta $420b
	rep #$20
	.accu 16
	lda #128
	sta $4305
	lda #WindowPal
	sta $4302
	sep #$20
	.accu 8
	lda #:WindowPal
	sta $4304
	lda #$00
	sta $4300
	lda #$22
	sta $4301
	; OBJ palettes 2-5, the first half of the blue block. Signs swap in gold.
	; The field picture stops at color 159, so $A0 is free.
	lda #$a0
	sta $2121
	lda #$01
	sta $420b
	rts

CheckStoryWarp:
	php
	rep #$30
	.accu 16
	.index 16
	lda warp_left
	and #$00ff
	bne HaveWarps
	jmp WarpNone
HaveWarps:
	lda player_x+1
	clc
	adc #FEET_X
	lsr a
	lsr a
	lsr a
	lsr a
	sta tile_x
	lda player_y+1
	clc
	adc #FEET_Y
	lsr a
	lsr a
	lsr a
	lsr a
	sta tile_y
	sep #$20
	.accu 8
	lda warp_left
	sta $5a
	ldy #$0000
WarpScan:
	lda [warp_ptr],y
	sta $60
	iny
	lda [warp_ptr],y
	sta $61
	iny
	lda [warp_ptr],y
	sta $62
	iny
	lda [warp_ptr],y
	sta $63
	iny
	lda [warp_ptr],y
	sta $64
	iny
	lda [warp_ptr],y
	sta $65
	iny
	; The garden arch and 8px-offset building doors straddle a tile boundary.
	jsl StoryWarpMatchX
	.accu 8
	bcs WarpXOk
	jmp WarpMore
WarpXOk:
	lda $61
	cmp tile_y
	beq WarpYOk
	jmp WarpMore
WarpYOk:
	lda $65
	beq WarpDirect
	; Side 2 lands on the named tile. Side 1 steps one tile past it.
	cmp #$02
	bne WarpCheckSide
WarpDirect:
	jmp WarpPlace
WarpCheckSide:
	cmp #$03
	beq WarpOverlap
	cmp #WARP_NORTH_DOOR
	beq WarpDoor
	cmp #$04
	bne WarpStair
	; Side 4: the bottom pixel of the sprite has reached the bottom of this tile.
	rep #$20
	.accu 16
	lda $61
	and #$00ff
	asl a
	asl a
	asl a
	asl a
	cmp player_y+1
	sep #$20
	.accu 8
	bcc WarpPlace
	beq WarpPlace
	jmp WarpMore
WarpDoor:
	; A town door shares its return tile. Only walking north into the
	; facade may enter it, so standing at the return point is safe.
	lda move_dy
	inc a
	bne WarpDoorMiss
	lda $62
	cmp #TOWN_FARM_MAP
	bne WarpOverlap
	; At the garden, walk up to the fence. Allow one pixel of
	; tolerance because movement can skip over the last pixel.
	lda player_y+1
	clc
	adc #FEET_Y
	and #$0f
	cmp #2
	bcc WarpPlace
WarpDoorMiss:
	jmp WarpMore
WarpOverlap:
	; Side 3: the sprite top enters the door graphic (or a top-half wall).
	jsl StoryWarpDoorHit
	bcs WarpPlace
	jmp WarpMore
WarpStair:
	lda move_dy
	beq WarpSideX
	cmp #$01
	beq WarpDown
	dec $64
	bra WarpPlace
WarpDown:
	inc $64
	bra WarpPlace
WarpSideX:
	lda move_dx
	beq WarpByFacing
	cmp #$01
	beq WarpRight
	dec $63
	bra WarpPlace
WarpRight:
	inc $63
	bra WarpPlace
WarpByFacing:
	lda facing
	beq WarpDown
	cmp #$01
	beq WarpUp
	cmp #$02
	beq WarpRight
	dec $63
	bra WarpPlace
WarpUp:
	dec $64
WarpPlace:
	stz garden_exit_held
	rep #$20
	.accu 16
	lda $63
	and #$00ff
	asl a
	asl a
	asl a
	asl a
	sta land_px
	sep #$20
	.accu 8
	; Room doors and the garden gate are one tile wide. Center the
	; 16px player in that tile in both directions, except at the town arch.
	lda $65
	cmp #WARP_NORTH_DOOR
	beq WarpDestinationReady
	lda map_id
	cmp #TOWN_FARM_MAP
	beq WarpTownArch
	cmp #FIRST_TOWN_INTERIOR
	bcs WarpCheckHalfExit
	lda #4
	bra WarpOffset
WarpCheckHalfExit:
	lda $5b
	beq WarpDestinationReady
	lda #8
	bra WarpOffset
WarpTownArch:
	lda #1
	sta garden_exit_held
	lda #8
WarpOffset:
	rep #$20
	.accu 16
	and #$00ff
	clc
	adc land_px
	sta land_px
	sep #$20
	.accu 8
WarpDestinationReady:
	jsl CampaignCheckRoute
	.accu 8
	bcc WarpRouteAllowed
	jmp WarpNone
WarpRouteAllowed:
	jsl SetWarpDestination
	rep #$20
	.accu 16
	lda $64
	and #$00ff
	asl a
	asl a
	asl a
	asl a
	clc
	adc #$0001
	sta land_py
	sep #$20
	.accu 8
	lda $65
	cmp #WARP_NORTH_DOOR
	bne WarpCheckGardenReturn
	lda map_id
	cmp #TOWN_FARM_MAP
	beq WarpLandingReady
	; Stand just above the threshold, clear of the south exit trigger.
	rep #$20
	.accu 16
	lda land_py
	clc
	adc #9
	sta land_py
	bra WarpLandingReady
WarpCheckGardenReturn:
	.accu 8
	lda garden_exit_held
	beq WarpLandingReady
	; Center the feet (origin + 13) on the path (tile top + 8).
	rep #$20
	.accu 16
	lda land_py
	sec
	sbc #6
	sta land_py
WarpLandingReady:
	sep #$30
	.accu 8
	.index 8
	plp
	jsl WarpTransition
	.accu 8
	rts
WarpMore:
	dec $5a
	beq WarpNone
	jmp WarpScan
WarpNone:
	sep #$30
	.accu 8
	.index 8
	plp
	rts

StoryTransition:
	sei
	stz $4200
	lda #$80
	sta $2100
	jsr LoadStoryMap
	.accu 8
	jsr UpdateFieldCamera
	.accu 8
	jsr UpdateFieldPlayer
	.accu 8
	jsl BuildFieldOam
	.accu 8
	jsr FlushFieldPpu
	.accu 8
	; Keep the destination dark through the first frame of a town arrival.
	lda warp_effect
	cmp #WARP_FADE
	bne StoryFullBrightness
	lda #0
	bra StoryShowMap
StoryFullBrightness:
	lda #$0f
StoryShowMap:
	sta $2100
	lda #$81
	sta $4200
	cli
	rtl
.endif

.include "prompt.inc"
.include "logo.inc"
.include "toy.inc"

.ends

.bank 1 slot 0
.org $0000
.ifdef STORY_ATLAS
.section "Battle picture zones" superfree
; map_id 0-15, four zones each. Coast is unused here.
BattlePicByMap:
	.db 0, 0, 0, 0
	.db 7, 8, 9, 9
	.db 4, 5, 6, 6
	.db 2, 1, 3, 3
	.db 10, 11, 11, 11
	.db 12, 13, 14, 14
	.db 15, 16, 17, 17
	.db 24, BATTLE_PIC_MARKET, BATTLE_PIC_MARKET, BATTLE_PIC_MARKET
	.db 26, 26, 26, 26
	.db 18, 20, 19, 19
	.db 27, 28, 28, 28
	.db 23, 22, 21, 21
	.db 29, 30, 31, 31
	.db 32, 33, 34, 34
	.db 37, 36, 35, 35
	.db 40, 39, 38, 38

.ends

.section "Field capture" superfree
.include "capture.asm"
.ends
.endif
.section "TitleArt" superfree

.include "title.inc"

.ends


.ifdef STORY_ATLAS
.bank 1 slot 0
.org $0000
.section "GameRules" superfree
.include "rules.inc"
.ends

.section "StoryText" force

; Append one byte to the WRAM shadow OAM buffer during main-loop building.
; Callers keep 8-bit A and 16-bit X/Y. Preserves A (OamByte), X, and Y.
OamZero:
	.accu 8
	.index 16
	lda #0
OamByte:
	.accu 8
	.index 16
	phx
	ldx oam_pos
	sta.l field_oam,x
	inx
	stx oam_pos
	plx
	rts

; Slot 1 is reserved for scene actors. The field clock also seeds travel.
DrawFieldGuest:
	php
	sep #$30
	.accu 8
	.index 8
	inc idle_time
	jsl SceneActor
	bcc HideFieldGuest
	plp
	rts
HideFieldGuest:
	rep #$10
	.index 16
	ldx oam_pos
	lda #0
	sta.l field_oam,x
	sta.l field_oam+2,x
	sta.l field_oam+3,x
	lda #$f0
	sta.l field_oam+1,x
	plp
	rts

; Main time (or forced blank): assemble the complete 544-byte field OAM table
; in WRAM so VBlank only performs a single short DMA instead of poking $2104.
BuildFieldOam:
	php
	sep #$20
	.accu 8
	lda #0
	sta.l field_oam_ready
	rep #$30
	.accu 16
	.index 16
	lda #$0000
	ldx #30
ClearFieldHi:
	sta.l field_oam_hi,x
	dex
	dex
	bpl ClearFieldHi
	sep #$20
	.accu 8
	lda.l field_ui
	cmp #1
	bne BuildFieldNormal
	jmp BuildQuickFieldOam
BuildFieldNormal:
	lda screen_x
	sta.l field_oam
	lda screen_y
	sta.l field_oam+1
	; facing 0 down, 1 up, 2 right, 3 left. Each has its own stride pair.
	lda facing
	asl a
	clc
	adc walk_frame
	asl a
	sta.l field_oam+2
	lda #$3e
	sta.l field_oam+3
	rep #$20
	.accu 16
	lda #4
	sta oam_pos
	sep #$20
	.accu 8
	jsr DrawFieldGuest
	.accu 8
	rep #$30
	.accu 16
	.index 16
	lda #$0008
	sta oam_pos
	sep #$20
	.accu 8
	lda #2
	sta oam_n
	; Speech keeps sprites 2 and 3 for the box corners, so plateau actors
	; are appended after the overlay and mark their own large bits.
	jsl DrawStoryOverlay
	.accu 8
	sta.l field_oam_hi
	jsl DrawFieldActors
	.accu 8
	jmp HideFieldTail
BuildQuickFieldOam:
	; Lower OAM indices win ties, so the Start menu is written before the
	; player and world sprites.
	lda #0
	sta oam_n
	rep #$20
	.accu 16
	lda #0
	sta oam_pos
	sep #$20
	.accu 8
	jsr DrawQuickMenu
	.accu 8
	lda oam_n
	sta overlay_end
	jsr AppendFieldWalker
	jsr MarkOamLarge
	rep #$20
	.accu 16
	lda oam_pos
	clc
	adc #4
	sta oam_pos
	sep #$20
	.accu 8
	inc oam_n
	jsr DrawFieldGuest
	.accu 8
	jsr MarkOamLarge
	rep #$20
	.accu 16
	lda oam_pos
	clc
	adc #4
	sta oam_pos
HideFieldTail:
	sep #$20
	.accu 8
	jsl DrawBossMarks
	rep #$30
	.accu 16
	.index 16
	ldx oam_pos
HideFieldRem:
	cpx #512
	bcs FieldOamDone
	lda #$f000
	sta.l field_oam,x
	lda #$0000
	sta.l field_oam+2,x
	inx
	inx
	inx
	inx
	bra HideFieldRem
FieldOamDone:
	sep #$20
	.accu 8
	lda #1
	sta.l field_oam_ready
	plp
	rtl

AppendFieldWalker:
	.accu 8
	.index 16
	rep #$10
	ldx oam_pos
	lda screen_x
	sta.l field_oam,x
	lda screen_y
	sta.l field_oam+1,x
	lda facing
	asl a
	clc
	adc walk_frame
	asl a
	sta.l field_oam+2,x
	lda #$3e
	sta.l field_oam+3,x
	rts

; A is unused. Marks the sprite at oam_n as 16x16.
MarkOamLarge:
	.accu 8
	.index 16
	rep #$10
	lda oam_n
	pha
	lsr a
	lsr a
	rep #$20
	.accu 16
	and #$00ff
	tax
	sep #$20
	.accu 8
	pla
	and #3
	phx
	rep #$20
	.accu 16
	and #$00ff
	tax
	sep #$20
	.accu 8
	lda.l OamLargeBit,x
	plx
	ora.l field_oam_hi,x
	sta.l field_oam_hi,x
	rts
OamLargeBit:
	.db $02, $08, $20, $80

; VBlank (or forced blank) only: upload overlay palettes, lazy one-time speech
; CHR tiles, and DMA the shadow OAM buffer prepared by BuildFieldOam.
FlushStoryVBlank:
	php
	sep #$20
	rep #$10
	.accu 8
	.index 16
	; Keep palettes, speech CHR, and OAM atomic so a late NMI cannot recolor
	; the previous frame's sprites mid-build.
	lda.l field_oam_ready
	beq FlushStoryDone
	lda.l field_ui
	cmp #1
	bne FlushStoryPal
	jsr QuickMenuColors
	bra FlushStoryChr
FlushStoryPal:
	jsr MenuColors
FlushStoryChr:
	jsl FlushFieldSubject
	jsl FlushTowerFrame
	lda sign_open
	cmp #SPEECH_OPEN
	bcc FlushStoryDma
	lda.l speech_gfx
	bne FlushSpeechReady
	jsl UploadSpeechCorners
FlushSpeechReady:
	lda.l scene_actor
	beq FlushStoryDma
	lda.l scene_loaded
	bne FlushStoryDma
	jsl UploadSceneActor
FlushStoryDma:
	stz $2102
	stz $2103
	stz $4300
	lda #$04
	sta $4301
	rep #$20
	.accu 16
	lda #(field_oam & $ffff)
	sta $4302
	lda #544
	sta $4305
	sep #$20
	.accu 8
	lda #$7f
	sta $4304
	lda #$01
	sta $420b
	lda #0
	sta.l field_oam_ready
FlushStoryDone:
	plp
	rtl

; Region name and sign text are sprites, so they stay put while the field scrolls.
; The name sits in the upper corner away from the walker and clears itself.
DrawStoryOverlay:
	php
	sep #$20
	rep #$10
	.accu 8
	.index 16
	lda.l field_ui
	cmp #1
	bne OverlayIdle
	jsr DrawQuickMenu
	.accu 8
	.index 16
	bra OverlayPad
OverlayIdle:
	lda sign_open
	bne OverlaySign
	lda toast_time
	beq OverlayPad
	jsr DrawToast
	.accu 8
	.index 16
	bra OverlayPad
OverlaySign:
	jsr DrawSign
	.accu 8
	.index 16
OverlayPad:
	lda oam_n
	sta overlay_end
	lda.l field_ui
	cmp #1
	beq OverlaySmall
	lda sign_open
	cmp #SPEECH_OPEN
	bcc OverlaySmall
	lda #$aa
	bra OverlayMask
OverlaySmall:
	; Toast letters stay 8x8. Speech already returned the large mask above.
	lda #$0a
OverlayMask:
	plp
	rtl

DrawToast:
	.accu 8
	.index 16
	ldy #$0000
ToastLen:
	lda [name_ptr],y
	beq ToastHave
	iny
	cpy #18
	bcc ToastLen
ToastHave:
	rep #$20
	.accu 16
	tya
	asl a
	asl a
	asl a
	sta $003e
	lda #240
	sec
	sbc $003e
	sep #$20
	.accu 8
	sta text_x
	; Keep the name in the top corner that the walker is not standing in.
	lda screen_y+1
	bne ToastSpot
	lda screen_y
	cmp #32
	bcs ToastSpot
	lda screen_x+1
	bne ToastLeft
	lda screen_x
	clc
	adc #16
	cmp text_x
	bcc ToastSpot
	beq ToastSpot
ToastLeft:
	lda #8
	sta text_x
ToastSpot:
	lda #8
	sta text_y
	; Lyra and the wolf stand on the north plateau, where the name sits.
	jsl PlateauToastClear
	.accu 8
	.index 16
	lda name_ptr
	sta text_ptr
	lda name_ptr+1
	sta text_ptr+1
	lda name_ptr+2
	sta text_ptr+2
	jmp DrawText

.include "window.inc"
.include "window.asm"

; The box sits low unless the walker is already down there.
; Speech fills the full width flush to the edge; signs keep the small popup.
DrawSign:
	.accu 8
	.index 16
	lda sign_open
	cmp #SPEECH_OPEN
	bcc SignPopup
	lda #191
	sta text_y
	lda screen_y+1
	bne SpeechHigh
	lda screen_y
	cmp #144
	bcc SpeechDraw
SpeechHigh:
	stz text_y
SpeechDraw:
	jmp DrawSpeech
SignPopup:
	lda #16
	sta text_x
	lda sign_fade
	beq SignPickY
	lda.l sign_y
	sta text_y
	bra SignDraw
SignPickY:
	lda #184
	sta text_y
	lda screen_y+1
	bne SignHigh
	lda screen_y
	cmp #144
	bcc SignSaveY
SignHigh:
	lda #8
	sta text_y
SignSaveY:
	lda text_y
	sta.l sign_y
SignDraw:
	jmp DrawWindow

DrawText:
	.accu 8
	.index 16
	lda text_x
	sta text_x0
	ldy #$0000
TextLoop:
	lda [text_ptr],y
	beq TextDone
	cmp #$01
	beq TextBreak
	sta $003e
	rep #$20
	.accu 16
	lda $003e
	and #$00ff
	tax
	sep #$20
	.accu 8
	lda.l StoryGlyph,x
	beq TextAdvance
	jsr EmitSprite
	.accu 8
	.index 16
TextAdvance:
	lda text_x
	clc
	adc #8
	sta text_x
	cmp #248
	bcs TextDone
	iny
	bra TextLoop
TextBreak:
	lda text_x0
	sta text_x
	lda text_y
	clc
	adc #10
	sta text_y
	iny
	bra TextLoop
TextDone:
	rts

EmitSprite:
	.accu 8
	.index 16
	pha
	lda oam_n
	cmp #40
	bcs EmitSkip
	lda text_x
	jsr OamByte
	lda text_y
	jsr OamByte
	pla
	jsr OamByte
	lda #$3e
	jsr OamByte
	inc oam_n
	rts
EmitSkip:
	pla
	rts

; Delay before auto-opening a faced sign, minimum frames it stays open before
; fading, and grace frames after turning away so signs never flash on and off.
.define SIGN_OPEN_DELAY 15
.define SIGN_MIN_HOLD 20
.define SIGN_CLOSE_DELAY 6

StoryTalk:
	.accu 8
	.index 8
	lda sign_count
	beq TalkRet
	lda sign_open
	beq TalkSigns
	cmp #1
	bne TalkRet
	lda.l menu_tone
	cmp #MENU_TONE_GOLD
	bne TalkRet
	; Let an active dissolve finish instead of snapping the sign back on.
	lda sign_fade
	beq TalkTickHold
	lda #0
	sta.l sign_dwell
	sta.l sign_hold
TalkRet:
	rtl
TalkTickHold:
	lda.l sign_hold
	beq TalkSigns
	dec a
	sta.l sign_hold
TalkSigns:
	jsl FrontTile
	.accu 8
	.index 8
	lda sign_count
	sta $003e
	php
	sep #$20
	rep #$10
	.accu 8
	.index 16
	ldy #$0000
TalkScan:
	lda [sign_ptr],y
	cmp tile_x
	bne TalkNext
	iny
	lda [sign_ptr],y
	dey
	cmp tile_y
	bne TalkNext
	lda sign_open
	bne TalkKeepOpen
	; A or B opens the sign immediately; auto-open waits while still and facing it.
	lda edge
	ora edge+1
	bmi TalkOpen
	lda moved
	bne TalkWaitReset
	lda.l sign_dwell
	inc a
	cmp #SIGN_OPEN_DELAY
	bcs TalkOpen
	sta.l sign_dwell
	plp
	.accu 8
	.index 8
	rtl
TalkWaitReset:
	.accu 8
	.index 16
	lda #0
	sta.l sign_dwell
	plp
	.accu 8
	.index 8
	rtl
TalkOpen:
	.accu 8
	.index 16
	lda #SIGN_MIN_HOLD
	sta.l sign_hold
TalkKeepOpen:
	.accu 8
	.index 16
	lda #0
	sta.l sign_dwell
	iny
	iny
	lda [sign_ptr],y
	sta text_ptr
	iny
	lda [sign_ptr],y
	sta text_ptr+1
	lda sign_ptr+2
	sta text_ptr+2
	lda #$01
	sta sign_open
	stz sign_fade
	lda #MENU_TONE_GOLD
	sta.l menu_tone
	plp
	.accu 8
	.index 8
	rtl
TalkNext:
	rep #$20
	.accu 16
	tya
	clc
	adc #$0004
	tay
	sep #$20
	.accu 8
	dec $003e
	bne TalkScan
	plp
	.accu 8
	.index 8
	lda sign_open
	beq TalkMissClosed
	lda.l sign_dwell
	cmp #SIGN_CLOSE_DELAY
	bcs TalkMaybeFade
	inc a
	sta.l sign_dwell
	rtl
TalkMaybeFade:
	lda.l sign_hold
	bne TalkDone
	; StoryTalk runs after SignFading, so start at 8 (first valid fade frame).
	lda #8
	sta sign_fade
TalkMissClosed:
	lda #0
	sta.l sign_dwell
TalkDone:
	rtl

FrontTile:
	php
	rep #$30
	.accu 16
	.index 16
	lda player_x+1
	clc
	; Use the left middle pixel of the even-width feet. The opening spawn
	; straddles the two path lanes, directly in front of the house.
	adc #FEET_X+(FEET_W-1)/2
	lsr a
	lsr a
	lsr a
	lsr a
	sta tile_x
	lda player_y+1
	clc
	adc #FEET_Y+2
	lsr a
	lsr a
	lsr a
	lsr a
	sta tile_y
	sep #$20
	.accu 8
	lda facing
	beq FrontDown
	cmp #$01
	beq FrontUp
	cmp #$02
	beq FrontRight
	dec tile_x
	bra FrontOut
FrontRight:
	inc tile_x
	bra FrontOut
FrontDown:
	inc tile_y
	bra FrontOut
FrontUp:
	dec tile_y
FrontOut:
	plp
	.accu 8
	.index 8
	rtl

.include "battle.asm"
.include "field-menu.asm"
.include "victory.asm"

; White "!" on each boss tile of this map. Font tile 62 is the bang.
; A black disk is written after the bang, so the bang stays in front.
.ends
.section "Field objective marks" superfree
; Drawn only while the field is open, and after the menu sprites, so the
; Start menu still covers the mark. Scratch $0082 holds the screen position.
DrawBossMarks:
	php
	sep #$30
	.accu 8
	.index 8
	lda.l field_ui
	bne BossMarksDone
	lda map_id
	cmp #16
	bcs BossMarksDone
	rep #$10
	.index 16
	ldx #0
BossMarkLoop:
	sep #$20
	.accu 8
	txa
	cmp.l BossSiteCount
	bcs BossMarksDone
	lda.l BossSiteMap,x
	cmp map_id
	bne BossMarkNext
	jsl CampaignBossGate
	.accu 8
	.index 16
	bcc BossMarkNext
	jsr BossMarkPlace
	.accu 8
	.index 16
BossMarkNext:
	inx
	bra BossMarkLoop
BossMarksDone:
	plp
	rtl

BossMarkPlace:
	.accu 8
	.index 16
	lda.l BossSiteY,x
	sta $0084
	lda.l BossSiteX,x
	rep #$20
	.accu 16
	and #$00ff
	asl a
	asl a
	asl a
	asl a
	sec
	sbc camera_x
	clc
	adc #4
	sta $0082
	bmi BossMarkSkip
	cmp #256
	bcs BossMarkSkip
	sep #$20
	.accu 8
	lda $0084
	rep #$20
	.accu 16
	and #$00ff
	asl a
	asl a
	asl a
	asl a
	sec
	sbc camera_y
	clc
	adc #4
	bmi BossMarkSkip
	cmp #224
	bcs BossMarkSkip
	; Y in the low byte, X already in $0082.
	sep #$20
	.accu 8
	xba
	lda $0082
	rep #$10
	.index 16
	phx
	lda oam_n
	cmp #127
	bcs BossMarkNoRoom
	jsl ClaimFieldOam
	bcc BossMarkNoRoom
	lda $0082
	sta.l field_oam,x
	xba
	sta.l field_oam+1,x
	sta $0083
	lda #62
	sta.l field_oam+2,x
	lda #$3e
	sta.l field_oam+3,x
	jsl FinishFieldOam
	; Same place, one sprite behind the bang. Lower OAM index wins.
	jsl ClaimFieldOam
	bcc BossMarkNoRoom
	lda $0082
	sta.l field_oam,x
	lda $0083
	sta.l field_oam+1,x
	lda #BOSS_BACK_TILE
	sta.l field_oam+2,x
	lda #BOSS_BACK_ATTR
	sta.l field_oam+3,x
	jsl FinishFieldOam
	plx
	rts
BossMarkNoRoom:
	plx
	rts

BossMarkSkip:
	sep #$30
	.accu 8
	.index 8
	rep #$10
	.index 16
	rts

.ends
.include "party-assets.inc"
.include "town.asm"
.include "woodland.asm"
.include "chart.asm"

.bank 16 slot 0
.section "StoryTransitionHelpers" free
; Copy the next water frame into the characters the river cells use.
; Frame list and timing come from the tileset. Tiles without an animation stay put.
AdvanceFieldAnim:
	php
	sep #$20
	.accu 8
	lda map_id
	cmp #STORY_OPEN_MAP
	bcc AnimSharedField
	plp
	rtl
AnimSharedField:
	rep #$30
	.accu 16
	.index 16
	phx
	phy
	sep #$20
	.accu 8
	inc anim_time
	lda anim_time
	cmp #FIELD_ANIM_HOLD
	bcc AnimWait
	stz anim_time
	inc anim_frame
	lda anim_frame
	cmp #FIELD_ANIM_FRAMES
	bcc AnimShow
	stz anim_frame
AnimShow:
	rep #$20
	.accu 16
	lda anim_frame
	and #$00ff
	pha
	asl a
	clc
	adc 1,s
	tax
	pla
	lda.l FieldAnimSrc,x
	sta $4302
	sep #$20
	.accu 8
	lda.l FieldAnimSrc+2,x
	sta $4304
	rep #$20
	.accu 16
	lda #FIELD_ANIM_BYTES
	sta $4305
	lda #FIELD_ANIM_VRAM
	sta $2116
	sep #$20
	.accu 8
	lda #$01
	sta $4300
	lda #$18
	sta $4301
	lda #$80
	sta $2115
	; A transfer that starts after vblank writes the river while the PPU is
	; reading those same characters. Leave the previous frame up instead.
	lda $4212
	bpl AnimWait
	lda #$01
	sta $420b
	lda anim_frame
	sta shown_anim
AnimWait:
	rep #$30
	.accu 16
	.index 16
	ply
	plx
	plp
	rtl

SetStoryToast:
	.accu 8
	lda #0
	sta.l sign_dwell
	sta.l sign_hold
	lda phase
	cmp #3
	beq StoryToastMap
	jsl TownNewGame
StoryToastMap:
	lda map_id
	cmp #FIRST_TOWN_INTERIOR
	bcc ShowStoryToast
	cmp #RUINS_MAP
	beq ShowStoryToast
	cmp #FIRST_VILLAGE_MAP
	bcc NoStoryToast
	cmp #FIRST_SERVICE_MAP
	bcs NoStoryToast
ShowStoryToast:
	lda #180
	sta toast_time
	rtl
NoStoryToast:
	stz toast_time
	rtl

; Clip the whole screen (including objects) outside color window 1.
; The normal field NMI keeps the music and display running between steps.
DoorWipeEdges:
	.db 0, 6, 20, 40, 64, 88, 108, 122
DoorWipeStep:
	.accu 8
	.index 8
	wai
	lda.l DoorWipeEdges,x
	sta $2126
	eor #$ff
	sta $2127
	lda #$20
	sta $2125
	lda #$40
	sta $2130
	rts

; Wait for the field NMI before setting brightness for the next frame.
TownFadeLevels:
	.db 15, 14, 12, 9, 6, 3, 1, 0
TownFadeStep:
	wai
	lda.l TownFadeLevels,x
	sta $2100
	rts

FadeToBlack:
	.accu 8
	.index 8
	ldx #1
FadeToBlackLoop:
	jsr TownFadeStep
	inx
	cpx #8
	bcc FadeToBlackLoop
	rtl

FadeFromBlack:
	.accu 8
	.index 8
	ldx #7
FadeFromBlackLoop:
	dex
	jsr TownFadeStep
	cpx #0
	bne FadeFromBlackLoop
	rtl

; HDMA 7 writes WH0/WH1. Inverted bounds hide the top and bottom.
; Split the visible rows in two so each run stays below 128 scanlines.
OpenLoadWindow:
	.accu 8
	.index 8
	lda #1
	sta $4370
	lda #$26
	sta $4371
	rep #$20
	.accu 16
	lda #(load_window & $ffff)
	sta $4372
	sep #$20
	.accu 8
	lda #$7f
	sta $4374
	lda #$ff
	sta.l load_window+1
	sta.l load_window+10
	lda #0
	sta.l load_window+2
	sta.l load_window+11
	sta.l load_window+12
	sta $2100
	lda #$20
	sta $2125
	lda #$40
	sta $2130
	lda #$81
	sta $4200
	cli
	ldx #0
LoadWindowStep:
	wai
	lda.l LoadHalfHeight,x
	sta.l load_window+3
	sta.l load_window+6
	eor #$ff
	clc
	adc #113
	sta.l load_window
	sta.l load_window+9
	lda.l LoadInset,x
	sta.l load_window+4
	sta.l load_window+7
	eor #$ff
	sta.l load_window+5
	sta.l load_window+8
	lda #$80
	sta $420c
	inx
	cpx #19
	bcc LoadWindowStep
	wai
	stz $420c
	stz $2130
	stz $2125
	rtl
LoadHalfHeight:
	.db 2, 4, 7, 11, 16, 22, 29, 37, 46, 56, 66, 75, 83, 90, 96, 101, 105, 108, 110
LoadInset:
	.db 126, 123, 120, 115, 110, 103, 95, 86, 75, 64, 53, 42, 33, 25, 18, 13, 8, 5, 2

WarpTransition:
	.accu 8
	.index 8
	jsl StoryTransition
	lda warp_effect
	beq WarpEffectDone
	ldx #7
	cmp #WARP_FADE
	beq TownFadeIn
DoorWipeOpen:
	jsr DoorWipeStep
	dex
	bpl DoorWipeOpen
	stz $2130
	stz $2125
	bra WarpEffectClear
TownFadeIn:
	dex
	jsr TownFadeStep
	cpx #0
	bne TownFadeIn
WarpEffectClear:
	stz warp_effect
WarpEffectDone:
	rtl

SetWarpDestination:
	.accu 8
	stz warp_effect
	; Fade through black in both directions between Veyrwood and forest map 0.
	lda map_id
	beq CheckTownArrival
	cmp #STORY_OPEN_MAP
	bne CheckDoorWipe
	lda $62
	bne CheckDoorWipe
	bra TownFadeBegin
CheckTownArrival:
	lda $62
	cmp #STORY_OPEN_MAP
	bne WarpFacing
TownFadeBegin:
	php
	sep #$10
	.index 8
	lda #WARP_FADE
	sta warp_effect
	ldx #1
TownFadeOut:
	jsr TownFadeStep
	inx
	cpx #8
	bcc TownFadeOut
	plp
	bra WarpFacing
CheckDoorWipe:
	; Only Veyrwood rooms and the garden occupy the interior map range.
	lda map_id
	cmp #FIRST_TOWN_INTERIOR
	bcs DoorWipeBegin
	lda $62
	cmp #FIRST_TOWN_INTERIOR
	bcc WarpFacing
DoorWipeBegin:
	php
	sep #$10
	.index 8
	ldx #WARP_WIPE
	stx warp_effect
DoorWipeClose:
	jsr DoorWipeStep
	inx
	cpx #8
	bcc DoorWipeClose
	wai
	; Keep the map upload hidden until the next field VBlank.
	lda #$c0
	sta $2130
	plp
WarpFacing:
	.accu 8
	lda $65
	cmp #WARP_NORTH_DOOR
	bne WarpFaceSouth
	lda #$01
	sta facing
	bra WarpSetMap
WarpFaceSouth:
	cmp #$04
	bne WarpSetMap
	stz facing
WarpSetMap:
	; Give the player safe travel after entering an encounter map.
	lda $62
	cmp #16
	bcs WarpStoreMap
	jsl ResetForestTravel
WarpStoreMap:
	lda $62
	sta map_id
	rtl

ResetForestTravel:
	lda idle_time
	and #63
	clc
	adc #128
	sta.l wood_steps
	rtl
.ends
.endif

.include "tad-audio.asm"
.include "audio.asm"

.ifndef STORY_ATLAS
.bank 3 slot 0
.org $0000
.section "FieldAssets" force

.include "field-assets.inc"

.ends
.endif

.ifdef STORY_ATLAS
.include "story-field.inc"
.include "battle.inc"
.endif
