; Shared game rules. A and indexes enter and return in 8-bit mode, DP=0.
; Clobbers A/X/Y and DP $90-$bf. No graphics, map, sound or input access.
; core_result: 0 success, 1 none left, 2 full, 3 fallen, 4 invalid,
;              5 queue empty, 6 rewards already applied.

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
	jsr CoreStatus
	lda.l core_attack
	sec
	sbc.l core_enemydef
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
	lda.l btl_actor
	asl a
	tax
	lda.l btl_hp,x
	ora.l btl_hp+1,x
	bne CoreFightAlive
	lda #0
	sta.l btl_dmg
	sta.l btl_dmg+1
	lda #3
	jmp CoreRefuse
CoreFightAlive:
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
	bcs HurtKeep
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

; Initialize a new game, never a field reload or ordinary battle entry.
CoreInit:
	ldx #0
CoreInitWords:
	rep #$20
	.accu 16
	lda.l Initial_hp,x
	sta.l btl_hp,x
	lda.l Initial_max_hp,x
	sta.l btl_maxhp,x
	lda.l Initial_experience,x
	sta.l btl_exp,x
	sep #$20
	.accu 8
	inx
	inx
	cpx #8
	bne CoreInitWords
	ldx #0
CoreInitBytes:
	txa
	sta.l active_ids,x
	lda.l Initial_mp,x
	sta.l btl_mp,x
	lda.l Initial_max_mp,x
	sta.l btl_maxmp,x
	lda.l Initial_attack,x
	sta.l btl_attack,x
	lda.l Initial_level,x
	sta.l btl_level,x
	lda.l Initial_weapon,x
	sta.l btl_weapon,x
	lda.l Initial_armor,x
	sta.l btl_armor,x
	inx
	cpx #4
	bne CoreInitBytes
	ldx #0
CoreInitItems:
	lda.l InitialItems,x
	sta.l btl_pot,x
	inx
	cpx #3
	bne CoreInitItems
	rep #$20
	.accu 16
	lda #RULE_STARTING_CROWNS
	sta.l btl_gold
	lda #0
	sep #$20
	.accu 8
	sta.l core_rewarded
	sta.l core_result
	rts

; Start a battle from the existing persistent party. Save rollback data.
CoreBeginBattle:
	ldx #0
CoreSnapshot:
	lda.l btl_hp,x
	sta.l core_snapshot,x
	inx
	cpx #$15
	bne CoreSnapshot
	ldx #0
CoreSnapshotStats:
	lda.l btl_level,x
	sta.l core_snapshot+$20,x
	inx
	cpx #$24
	bne CoreSnapshotStats
	lda #0
	sta.l core_rewarded
	lda #BRIARWOLF_DEFENSE
	sta.l core_enemydef
	rep #$20
	.accu 16
	lda #BRIARWOLF_HP
	sta.l btl_enemy
	lda #RULE_VICTORY_EXPERIENCE
	sta.l core_grant
	lda #RULE_VICTORY_CROWNS
	sta.l core_crowns
	sep #$20
	.accu 8
	rts

CoreRollback:
	ldx #0
CoreRestore:
	lda.l core_snapshot,x
	sta.l btl_hp,x
	inx
	cpx #$15
	bne CoreRestore
	ldx #0
CoreRestoreStats:
	lda.l core_snapshot+$20,x
	sta.l btl_level,x
	inx
	cpx #$24
	bne CoreRestoreStats
	rts

; Status and Fight share the same equipment calculation. btl_actor selects ally.
CoreStatus:
	lda.l btl_actor
	cmp #4
	bcc CoreStatusValid
	jmp CoreInvalid
CoreStatusValid:
	tax
	lda.l btl_attack,x
	sta $90
	stz $91
	lda.l btl_weapon,x
	tay
	lda.l btl_armor,x
	tax
	phx
	tyx
	lda.l EquipmentBonus,x
	plx
	sta $92
	phx
	tyx
	lda.l EquipmentMight,x
	plx
	sta $93
	lda.l EquipmentMight,x
	sta $94
	lda.l EquipmentBonus,x
	sta.l core_defense
	lda #0
	sta.l core_defense+1
	rep #$20
	.accu 16
	lda $92
	and #$00ff
	clc
	adc $90
	sta $90
	lda $93
	and #$00ff
	clc
	adc $90
	sta $90
	lda $94
	and #$00ff
	clc
	adc $90
	sta.l core_attack
	sep #$20
	.accu 8
	lda.l btl_actor
	tax
	jsr CoreNeeded
	lda #0
	sta.l core_result
	rts

; X is character slot. Result word is level times that hero's GrowthStep.
CoreNeeded:
	phx
	lda.l active_ids,x
	tax
	lda.l GrowthStep,x
	plx
	tay
	lda.l btl_level,x
	rep #$20
	.accu 16
	and #$00ff
	sta $90
	lda #0
CoreNeededAdd:
	clc
	adc $90
	dey
	bne CoreNeededAdd
	sta.l core_needed
	sep #$20
	.accu 8
	rts

; Equip or unequip (id 0) only the selected slot, refusing before any writes.
; core_slot: 0 weapon, 1 armor. core_equipment is a packed equipment id.
CoreEquip:
	lda.l btl_actor
	cmp #4
	bcs CoreInvalid
	lda.l core_slot
	cmp #2
	bcs CoreInvalid
	lda.l core_equipment
	cmp #EQUIPMENT_COUNT
	bcs CoreInvalid
	tax
	beq CoreEquipAllowed
	lda.l core_slot
	inc a
	cmp.l EquipmentKind,x
	bne CoreInvalid
	lda.l EquipmentAllowed,x
	sta $90
	lda.l btl_actor
	tax
	lda.l active_ids,x
	tax
	lda #1
CoreEquipMask:
	cpx #0
	beq CoreEquipCheck
	asl a
	dex
	bra CoreEquipMask
CoreEquipCheck:
	and $90
	beq CoreInvalid
CoreEquipAllowed:
	lda.l btl_actor
	tax
	lda.l core_slot
	bne CoreEquipArmor
	lda.l core_equipment
	sta.l btl_weapon,x
	bra CoreEquipDone
CoreEquipArmor:
	lda.l core_equipment
	sta.l btl_armor,x
CoreEquipDone:
	jsr CoreStatus
	sec
	rts
CoreInvalid:
	lda #4
	sta.l core_result
	clc
	rts

; Shared HP effect. A amount, X ally. Living-only callers check HP beforehand.
HealOne:
	sta $98
	stz $99
CoreHealHp:
	txa
	asl a
	tax
	rep #$20
	.accu 16
	lda.l btl_hp,x
	clc
	adc $98
	bcs CoreHealCap
	cmp.l btl_maxhp,x
	bcc CoreHealStore
CoreHealCap:
	lda.l btl_maxhp,x
CoreHealStore:
	sta.l btl_hp,x
	sep #$20
	.accu 8
	txa
	lsr a
	tax
	rts

; Shared MP effect. A amount, X ally. Also used by level growth and rest.
CoreHealMp:
	sta $98
	lda.l btl_mp,x
	clc
	adc $98
	bcs CoreMpCap
	cmp.l btl_maxmp,x
	bcc CoreMpStore
CoreMpCap:
	lda.l btl_maxmp,x
CoreMpStore:
	sta.l btl_mp,x
	rts

; Field and battle item effects share eligibility and the same write routines.
CoreItem:
	lda.l btl_arg
	cmp #3
	bcs CoreInvalid
	tax
	lda.l btl_pot,x
	beq CoreItemNone
	lda.l btl_victim
	cmp #4
	bcs CoreInvalid
	asl a
	tax
	lda.l btl_hp,x
	ora.l btl_hp+1,x
	beq CoreItemFallen
	lda.l btl_arg
	tay
	phx
	tyx
	lda.l ItemResource,x
	plx
	cmp #0
	bne CoreItemMp
	rep #$20
	.accu 16
	lda.l btl_hp,x
	cmp.l btl_maxhp,x
	sep #$20
	.accu 8
	bcs CoreItemFull
	lda.l btl_victim
	tax
	phx
	tyx
	lda.l ItemAmount,x
	plx
	jsr HealOne
	bra CoreItemSpend
CoreItemMp:
	lda.l btl_victim
	tax
	lda.l btl_mp,x
	cmp.l btl_maxmp,x
	bcs CoreItemFull
	phx
	tyx
	lda.l ItemAmount,x
	plx
	jsr CoreHealMp
CoreItemSpend:
	lda.l btl_arg
	tax
	lda.l btl_pot,x
	dec a
	sta.l btl_pot,x
	lda #0
	sta.l core_result
	sec
	rts
CoreItemNone:
	lda #1
	bra CoreRefuse
CoreItemFull:
	lda #2
	bra CoreRefuse
CoreItemFallen:
	lda #3
CoreRefuse:
	sta.l core_result
	clc
	rts

; Drop one fallen queue entry without executing it or spending resources.
; Carry set means the selected action can be dispatched by the battle caller.
CoreDequeue:
	lda.l btl_qtail
	cmp.l btl_qhead
	beq CoreQueueEmpty
	tax
	lda.l btl_qwho,x
	sta.l btl_busy
	lda.l btl_qact,x
	sta.l btl_action
	lda.l btl_qarg,x
	sta.l btl_arg
	lda.l btl_qtgt,x
	sta.l btl_victim
	txa
	inc a
	and #7
	sta.l btl_qtail
	lda.l btl_busy
	cmp #4
	beq CoreQueueLive
	bcs CoreQueueBad
	asl a
	tax
	lda.l btl_hp,x
	ora.l btl_hp+1,x
	bne CoreQueueLive
	lda #0
	sta.l btl_atb,x
	sta.l btl_atb+1,x
	lda.l btl_busy
	tax
	lda #0
	sta.l btl_phase,x
	lda #$ff
	sta.l btl_busy
	lda #3
	jmp CoreRefuse
CoreQueueLive:
	lda.l btl_busy
	tax
	lda #3
	sta.l btl_phase,x
	lda #0
	sta.l core_result
	sec
	rts
CoreQueueEmpty:
	lda #5
	jmp CoreRefuse
CoreQueueBad:
	jmp CoreInvalid

; Grant core_grant XP to btl_actor, crossing as many thresholds as needed.
CoreGrantExperience:
	lda.l btl_actor
	cmp #4
	bcc CoreGrantValid
	jmp CoreInvalid
CoreGrantValid:
	tax
	lda #0
	sta.l core_levels,x
	txa
	asl a
	tay
	rep #$20
	.accu 16
	phx
	tyx
	lda.l btl_exp,x
	plx
	clc
	adc.l core_grant
	bcc CoreGrantStore
	lda #$ffff
CoreGrantStore:
	phx
	tyx
	sta.l btl_exp,x
	plx
	sep #$20
	.accu 8
CoreGrantLoop:
	jsr CoreNeeded
	txa
	asl a
	tay
	rep #$20
	.accu 16
	phx
	tyx
	lda.l btl_exp,x
	plx
	cmp.l core_needed
	bcc CoreGrantDone
	sec
	sbc.l core_needed
	phx
	tyx
	sta.l btl_exp,x
	plx
	sep #$20
	.accu 8
	jsr CoreLevel
	bra CoreGrantLoop
CoreGrantDone:
	sep #$20
	.accu 8
	lda #0
	sta.l core_result
	rts

; Apply one growth increment. X slot. Never revives a fallen character.
CoreLevel:
	lda.l btl_level,x
	inc a
	sta.l btl_level,x
	lda.l core_levels,x
	inc a
	sta.l core_levels,x
	lda.l btl_attack,x
	clc
	adc #RULE_LEVEL_ATTACK
	sta.l btl_attack,x
	lda #RULE_LEVEL_CURRENT_MP
	jsr CoreHealMp
	txa
	pha
	asl a
	tax
	rep #$20
	.accu 16
	lda.l btl_maxhp,x
	clc
	adc #RULE_LEVEL_MAX_HP
	sta.l btl_maxhp,x
	lda.l btl_hp,x
	beq CoreLevelHpDone
	clc
	adc #RULE_LEVEL_MAX_HP
	cmp.l btl_maxhp,x
	bcc CoreLevelHpStore
	lda.l btl_maxhp,x
CoreLevelHpStore:
	sta.l btl_hp,x
CoreLevelHpDone:
	sep #$20
	.accu 8
	pla
	tax
	rts

; Capture display origins and apply rewards once on victory entry.
; Caller supplies total victory EXP in core_grant and crowns in core_crowns.
CoreWin:
	lda.l core_rewarded
	beq CoreWinApply
	lda #6
	jmp CoreRefuse
CoreWinApply:
	lda #1
	sta.l core_rewarded
	lda.l btl_actor
	pha
	rep #$20
	.accu 16
	lda.l btl_gold
	clc
	adc.l core_crowns
	bcc CoreWinGoldStore
	lda #$ffff
CoreWinGoldStore:
	sta.l btl_gold
	sep #$20
	.accu 8
	lda #0
	sta.l btl_actor
CoreWinEach:
	lda.l btl_actor
	tax
	lda.l active_ids,x
	cmp #$ff
	beq CoreWinEnd
	lda.l btl_level,x
	sta.l core_oldlevel,x
	txa
	asl a
	tax
	rep #$20
	.accu 16
	lda.l btl_exp,x
	sta.l core_oldexp,x
	sep #$20
	.accu 8
	jsr CoreGrantExperience
	lda.l btl_actor
	inc a
	sta.l btl_actor
	cmp #4
	bne CoreWinEach
CoreWinEnd:
	pla
	sta.l btl_actor
	lda #0
	sta.l core_result
	sec
	rts

; Rest uses the same saturating HP/MP effects, with enough to fill each bar.
CoreRest:
	ldx #0

CoreRestEach:
	txa
	asl a
	tay
	phx
	tyx
	rep #$20
	.accu 16
	lda.l btl_maxhp,x
	sta $98
	sep #$20
	.accu 8
	plx
	jsr CoreHealHp
	lda #$ff
	jsr CoreHealMp
	inx
	cpx #4
	bne CoreRestEach
	lda #0
	sta.l core_result
	rts

; Default Item target: lowest living HP or MP fraction, ties in party order.
; Cross products use software 16x16 -> 32 bits, without hardware registers.
CoreChooseTarget:
	lda.l btl_arg
	cmp #3
	bcc CoreChooseValid
	jmp CoreInvalid
CoreChooseValid:
	tax
	lda.l ItemResource,x
	sta $bc
	lda #$ff
	sta.l btl_victim
	ldx #0
CoreChooseEach:
	txa
	asl a
	tay
	phx
	tyx
	rep #$20
	.accu 16
	lda.l btl_hp,x
	sta $ac
	lda.l btl_maxhp,x
	sta $ae
	sep #$20
	.accu 8
	plx
	lda $ac
	ora $ad
	beq CoreChooseNext
	lda $bc
	beq CoreChooseCompare
	lda.l btl_mp,x
	sta $ac
	stz $ad
	lda.l btl_maxmp,x
	sta $ae
	stz $af
CoreChooseCompare:
	lda.l btl_victim
	cmp #$ff
	beq CoreChooseSave
	rep #$20
	.accu 16
	lda $ac
	sta $a0
	lda $b6
	sta $a2
	jsr CoreMultiply
	lda $a4
	sta $b0
	lda $a6
	sta $b2
	lda $b4
	sta $a0
	lda $ae
	sta $a2
	jsr CoreMultiply
	lda $b2
	cmp $a6
	bcc CoreChooseSmaller
	bne CoreChooseLarger
	lda $b0
	cmp $a4
	bcc CoreChooseSmaller
CoreChooseLarger:
	sep #$20
	.accu 8
	bra CoreChooseNext
CoreChooseSmaller:
	sep #$20
	.accu 8
CoreChooseSave:
	txa
	sta.l btl_victim
	rep #$20
	.accu 16
	lda $ac
	sta $b4
	lda $ae
	sta $b6
	sep #$20
	.accu 8
CoreChooseNext:
	inx
	cpx #4
	beq CoreChooseDone
	jmp CoreChooseEach
CoreChooseDone:
	lda.l btl_victim
	cmp #$ff
	bne CoreChooseSuccess
	jmp CoreItemFallen
CoreChooseSuccess:
	lda #0
	sta.l core_result
	sec
	rts

; 16-bit A on entry and exit; preserves X.
CoreMultiply:
	.accu 16
	stz $a4
	stz $a6
	stz $a8
	ldy #16
CoreMultiplyBit:
	lsr $a2
	bcc CoreMultiplyShift
	lda $a4
	clc
	adc $a0
	sta $a4
	lda $a6
	adc $a8
	sta $a6
CoreMultiplyShift:
	asl $a0
	rol $a8
	dey
	bne CoreMultiplyBit
	rts
