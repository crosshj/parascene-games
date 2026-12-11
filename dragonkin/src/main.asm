; The Last Dragonkin. Studio logo, brokentoyz logo, then the title screen.
;
; A looping theme starts while the screen is still black, so it is playing
; as the Parascene logo fades in.
; Each splash matches Runner's clock at 60 Hz: 20 frames black, 30-frame
; fade in, hold, 30-frame fade out, then black. Confirm during a hold skips
; to that splash's fade out. The title screen fades the game logo in over
; 30 frames, then shows PRESS START and the copyright. Any button swaps
; that line for a dim mark of the button, then COMING SOON!, for three
; seconds, then puts PRESS START back. Another press starts it over.

.memorymap
	defaultslot 0
	slotsize $8000
	slot 0 $8000
	slot 1 $0000 $2000
.endme

.rombankmap
	bankstotal 4
	banksize $8000
	banks 4
.endro

.base $80

.snesheader
	id "SNES"
	name "THE LAST DRAGONKIN   "
	slowrom
	lorom
	cartridgetype $00
	romsize $07
	sramsize $00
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
.define TAD_DEFAULT_TRANSFER_PER_FRAME 800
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
	lda #$81
	sta $4200
Hold:
	wai
	jsl tad_process
	.accu 8
	.index 8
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
	rep #$20
	.accu 16
	.index 8
	lda frame
	cmp #FADE
	bcc TitleIdle
	lda edge
	beq TitleIdle
	ldx #$00
FindButton:
	lda.w ButtonMask,x
	and edge
	bne FoundButton
	inx
	inx
	cpx #ButtonMaskEnd-ButtonMask
	bne FindButton
	bra TitleIdle
FoundButton:
	lda.w PrefixWord,x
	sta prefix
	lda #SOON_HOLD
	sta note
TitleIdle:
	sep #$20
	.accu 8
	jmp Hold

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
	rep #$20
	.accu 16
	.index 16
	lda phase
	and #$00ff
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
	jsr UpdatePrompt
	.accu 16
	pla
StoreLevel:
	sep #$20
	.accu 8
	sta $2100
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

.include "prompt.inc"
.include "logo.inc"
.include "toy.inc"

.ends

.bank 1 slot 0
.org $0000
.section "TitleArt" force

.include "title.inc"

.ends

.include "tad-audio.asm"
.include "audio.asm"
