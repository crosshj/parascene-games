; Minimal ROM using the same packed music and TAD driver as the game.
; Browser commands and status use the harness cartridge SRAM.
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
 id "DKAU"
 name "THE LAST DRAGONKIN   "
 slowrom
 lorom
 cartridgetype $02
 sramsize $03
 romsize $07
 country $01
 licenseecode $00
 version $00
.endsnes
.snesnativevector
 nmi VBlank
.endnativevector
.snesemuvector
 nmi VBlank
 reset Start
.endemuvector
.define LOROM
.define TAD_DEFAULT_AUDIO_MODE 1
.define TAD_DEFAULT_TRANSFER_PER_FRAME 800
.define tcc__r0 $f0
.include "songid.inc"
; SRAM layout shared by the player and the diagnostic ROM.
.define MAIL_REQUEST $700000
.define MAIL_REPLY   $700001
.define MAIL_FRAME   $700002 ; 16 bits, wraps
.define MAIL_STATE   $700004 ; TAD state
.define MAIL_VERSION $700005
.define MAIL_SONG    $700006
.define MAIL_COMMAND $700007
.define MAIL_VALUE   $700008
.define MAIL_CHANNELS $700009 ; enabled TAD music-channel mask
.define MAIL_LAST_SFX $70000a ; last sound effect accepted by the harness
.define MAIL_SELECT 1
.define MAIL_PAUSE  2
.define MAIL_RESUME 3
.define MAIL_CHANNEL_MASK 4
.define MAIL_PLAY_SFX 5
.define MAIL_PAUSE_MUSIC_SFX 6

.ramsection "player_vars" BANK $0 SLOT 1 WINDOW $0000 $0100
 player_song: db
 player_reply: db
 player_frame: dw
.ends
.bank 0 slot 0
.org 0
Start:
 sei
 clc
 xce
 rep #$30
 .accu 16
 .index 16
 lda #0
 tcd
 ldx #$1fff
 txs
 sep #$30
 .accu 8
 .index 8
 lda #$00
 pha
 plb
 lda #$80
 sta $2100
 stz $4200
 stz player_frame
 stz player_frame+1
 stz player_reply
 lda #0
 sta.l MAIL_REQUEST
 sta.l MAIL_REPLY
 sta.l MAIL_STATE
 sta.l MAIL_VERSION
 lda #$ff
 sta.l MAIL_CHANNELS
 sta.l MAIL_LAST_SFX
 ; TAD needs an active song state to dispatch SFX. Song 0 is its built-in
 ; blank, silent song, so sound-effect previews do not start the Boot track.
 lda #0
 sta player_song
 stz $212c
 jsl tad_init
 rep #$20
 .accu 16
 lda #0
 pha
 jsl tad_loadSong
 pla
 sep #$20
 .accu 8
 lda #$80
 sta $4200
MainLoop:
 wai
 bra MainLoop

.ifndef SRAM_PROBE
ReadCommand:
 lda.l MAIL_REQUEST
 cmp player_reply
 bne +
 jmp CommandDone
 +
 sta player_reply
 lda.l MAIL_COMMAND
 cmp #MAIL_SELECT
 beq SelectSong
 cmp #MAIL_PAUSE
 beq PauseSong
 cmp #MAIL_RESUME
 beq ResumeSong
 cmp #MAIL_PAUSE_MUSIC_SFX
 beq PauseMusicForSfx
 cmp #MAIL_CHANNEL_MASK
 beq SetChannels
 cmp #MAIL_PLAY_SFX
 bne CommandDone
 lda.l MAIL_VALUE
 rep #$20
 .accu 16
 and #$00ff
 pha
 jsl tad_queueSoundEffect
 pla
 sep #$20
 .accu 8
 lda.l MAIL_VALUE
 sta.l MAIL_LAST_SFX
 rts
SetChannels:
 lda.l MAIL_VALUE
 rep #$20
 .accu 16
 and #$00ff
 pha
 jsl tad_queueCommandOverride_setMusicChannels
 pla
 sep #$20
 .accu 8
 lda.l MAIL_VALUE
 sta.l MAIL_CHANNELS
 rts
ResumeSong:
 jsl tad_queueCommandOverride_unpause
 rts
PauseMusicForSfx:
 jsl tad_queueCommandOverride_pauseMusicPlaySfx
 rts
PauseSong:
 jsl tad_queueCommandOverride_pause
 rts
SelectSong:
 lda.l MAIL_VALUE
 beq CommandDone
 cmp #SONG_COUNT+1
 bcs CommandDone
 sta player_song
 rep #$20
 .accu 16
 lda.l MAIL_VALUE
 and #$00ff
 pha
 jsl tad_loadSong
 pla
 sep #$20
 .accu 8
 lda #$ff
 sta.l MAIL_CHANNELS
 rep #$20
 .accu 16
 lda #$00ff
 pha
 jsl tad_queueCommandOverride_setMusicChannels
 pla
 sep #$20
 .accu 8
CommandDone:
 rts
.endif

VBlank:
 pha
 phx
 phy
 phb
 phd
 rep #$20
 .accu 16
 lda #0
 tcd
 sep #$20
 .accu 8
 lda #0
 pha
 plb
.ifdef SRAM_PROBE
 lda.l MAIL_REQUEST
 sta player_reply
.else
 jsr ReadCommand
.endif
 jsl tad_process
 ; The frame counter and reply live in WRAM so SRAM reloads cannot rewind them.
 rep #$20
 .accu 16
 inc player_frame
 lda player_frame
 sta.l MAIL_FRAME
 sep #$20
 .accu 8
 lda.w tadPrivate_state
 sta.l MAIL_STATE
 lda player_song
 sta.l MAIL_SONG
 lda #4
 sta.l MAIL_VERSION
 lda player_reply
 sta.l MAIL_REPLY
 pld
 plb
 ply
 plx
 pla
 rti
.include "tad-audio.asm"
.include "audio.asm"
