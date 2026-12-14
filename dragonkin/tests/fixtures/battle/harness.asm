; One reset, one fixture, one call. capture.py reads WRAM after the call.
.memorymap
	defaultslot 0
	slotsize $8000
	slot 0 $8000
.endme
.rombankmap
	bankstotal 2
	banksize $8000
	banks 2
.endro
.base $80
.snesheader
	id "DKTC"
	name "DRAGONKIN BATTLE TEST"
	slowrom
	lorom
	cartridgetype $00
	romsize $06
	sramsize $00
	country $01
	licenseecode $00
	version $00
.endsnes
.snesemuvector
	reset Start
.endemuvector

.include "battle-core-ram.inc"
.bank 0 slot 0
.org 0
Start:
	sei
	clc
	xce
	rep #$30
	.accu 16
	.index 16
	ldx #$1fff
	txs
	lda #0
	tcd
	; Bank 1 holds the routine selector followed by the starting bytes of
	; bank $7F WRAM. Copy one word at a time before calling the battle core.
	ldx #0
LoadState:
	lda.l InitialState,x
	sta.l $7F0000,x
	inx
	inx
	cpx #$2000
	bne LoadState
	sep #$30
	.accu 8
	.index 8
	stz $e0
CallNext:
	ldx $e0
	lda.l RoutineIndex,x
	cmp #$ff
	beq Finished
	asl a
	tax
	jsr (BattleRoutines,x)
	inc $e0
	bra CallNext
Finished:
	bra Finished

BattleRoutines:
	.dw CoreFight, CoreItem, CoreWin, CoreInit, CoreBeginBattle, CoreRollback
	.dw CoreStatus, CoreEquip, CoreDequeue, CoreGrantExperience, CoreRest, CoreChooseTarget

.include "rules.inc"
.include "battle-core.asm"

.bank 1 slot 0
.org 0
RoutineIndex:
	.dsb 32, $ff
InitialState:
	.dsb $2000, 0
