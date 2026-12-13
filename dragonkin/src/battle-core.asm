; Battle rules. Call with 8-bit A and indexes, direct page zero.
MaxHp:
	.dw 48, 43, 35, 38
MaxMp:
	.db 18, 12, 28, 30
AtkTab:
	.db 12, 13, 9, 8
WpnTab:
	.db 4, 4, 3, 2
MightTab:
	.db 0, 2, 0, 0

RngByte:
	.accu 8
	lda.l btl_rng
	asl a
	bcc RngKeep
	eor #$1d
RngKeep:
	sta.l btl_rng
	rts

FightDmg:
	.accu 8
	.index 8
	lda.l btl_actor
	tax
	lda.l AtkTab,x
	clc
	adc.l WpnTab,x
	adc.l MightTab,x
	sec
	sbc #2
	bcc FightMin
	cmp #2
	bcs FightHave
FightMin:
	lda #2
FightHave:
	rts

; One chance in eight to double a damaging hit. Keep the rolled value in the
; shared scratch byte so physical, skill, spell, and enemy attacks all use it.
DamageRoll:
	.accu 8
	sta $0098
	lda #$00
	sta.l btl_dcrit
	jsr RngByte
	and #$07
	beq DamageRollCrit
	lda $0098
	rts
DamageRollCrit:
	lda $0098
	asl a
	bcc DamageRollStore
	lda #$ff
DamageRollStore:
	sta $0098
	lda #$01
	sta.l btl_dcrit
	lda $0098
DamageRollOut:
	rts

; Resolve the active actor's Fight at impact. Carry set on defeat.
CoreFight:
	jsr FightDmg
	; Fall through with base damage in A.
CoreHit:
	.accu 8
	jsr DamageRoll
	.accu 8
	stz $0099
	rep #$20
	.accu 16
	lda.l btl_enemy
	cmp $0098
	bcc HurtEnemySmall
	lda $0098
	bra HurtEnemySave
HurtEnemySmall:
	lda.l btl_enemy
HurtEnemySave:
	sta.l btl_dmg
	lda.l btl_enemy
	sec
	sbc $0098
	bpl HurtKeep
	lda #$0000
HurtKeep:
	sta.l btl_enemy
	sep #$20
	.accu 8
	lda.l btl_enemy
	ora.l btl_enemy+1
	beq HurtDead
	clc
	rts
HurtDead:
	sec
	rts

HealOne:
	.accu 8
	.index 8
	sta $0098
	stz $0099
	txa
	asl a
	tax
	rep #$20
	.accu 16
	lda.l btl_hp,x
	clc
	adc $0098
	cmp.l MaxHp,x
	bcc HealStore
	beq HealStore
	lda.l MaxHp,x
HealStore:
	sta.l btl_hp,x
	sep #$20
	.accu 8
	txa
	lsr a
	tax
	rts

; Use the queued item and target. Carry set if inventory was spent.
CoreItem:
	.accu 8
	.index 8
	lda.l btl_arg
	tax
	lda.l btl_pot,x
	beq CoreItemEmpty
	dec a
	sta.l btl_pot,x
	lda.l btl_arg
	cmp #2
	beq ExecEther
	lda #25
	cpx #$00
	beq ExecPour
	lda #12
ExecPour:
	pha
	lda.l btl_victim
	tax
	pla
	jsr HealOne
	.accu 8
	sec
	rts
ExecEther:
	lda.l btl_victim
	tax
	lda.l btl_mp,x
	clc
	adc #12
	cmp.l MaxMp,x
	bcc ExecEtherSt
	lda.l MaxMp,x
ExecEtherSt:
	sta.l btl_mp,x
	sec
	rts
CoreItemEmpty:
	clc
	rts

CoreWin:
	rep #$20
	.accu 16
	lda.l btl_gold
	clc
	adc #45
	sta.l btl_gold
	lda.l btl_xp
	clc
	adc #32
	sta.l btl_xp
	sep #$20
	.accu 8
	rts
