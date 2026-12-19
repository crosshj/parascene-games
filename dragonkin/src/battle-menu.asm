; Battle commands. The left window is Fight, Magic, Skill, Item.
; The right window is the enemy line and the party, or a list, and a note.
; Letters are MenuGlyph tiles in the BG2 map. Compose fills two text
; buffers. Paint runs in vblank, or while the screen is still blank.

.define line_c $90
.define paint_c $80
.define src_c $93
.define MODE_ROOT 0
.define MODE_ENEMY 1
.define MODE_SKILL 2
.define MODE_ITEM 3
.define MODE_MAGIC 4
.define MODE_ALLY 5
.define MODE_HOLD 6
.define MODE_RESULT 7
.define MODE_IDLE 8
.define MODE_MELT 9
.define ACT_FIGHT 1
.define ACT_SKILL 2
.define ACT_DEFEND 3
.define ACT_DAWN 4
.define ACT_TIDE 5
.define ACT_GEM 6
.define ACT_ITEM 7
.define ACT_DRAGON 8
.define ACT_EMPTY 9
.define NEXT_ADV 1
.define NEXT_AFTER 2
.define NEXT_WIN 3
.define OUT_WIN 1
.define OUT_LOSS 2
.define OUT_RUN 3

.macro NoteMsg
	rep #$20
	.accu 16
	lda #\1
	sta src_c
	sep #$20
	.accu 8
	lda #:\1
	sta src_c+2
	jsr SetNote
.endm

.include "battle-core.asm"

SkillMp:
	.db 0, 0, 4, 5, 0
SkillKind:
	.db 0, 0, 1, 2, 0
; Indexed by hero ID. ActorSpeed handles the enemy slot separately.
SpdTab:
	.db 30, 34, 26, 28, 24
GemWho:
	.db 0, 2, 3
CmdWords:
	.dw CmdFight, CmdMagic, CmdSkill, CmdItem
PartyNames:
	.dw NameKael, NameLyra, NameTheron, NameMira, NameBram
SkillNames:
	.dw NameHearth, NameCross, NameArcane, NameHeal, NameHammer
GemNames:
	.dw NameEmber, NameTide, NameGale
ItemNames:
	.dw NamePotion, NameHerb, NameEther

CmdFight: .db "Fight", 0
CmdMagic: .db "Magic", 0
CmdSkill: .db "Skill", 0
CmdItem: .db "Item", 0
NameKael: .db "Kael", 0
NameLyra: .db "Lyra", 0
NameTheron: .db "Theron", 0
NameMira: .db "Mira", 0
NameBram: .db "Bram", 0
NameHammer: .db "Hammer Blow", 0
NameHearth: .db "Hearth Strike", 0
NameCross: .db "Cross Cut", 0
NameArcane: .db "Arcane Shot", 0
NameHeal: .db "Healing Art", 0
NameDefend: .db "Defend", 0
NameDawn: .db "Dawnbreakers", 0
NameTidal: .db "Tidal Comet", 0
NameWyrm: .db "Ember Wyrm", 0
NameEmber: .db "Ember", 0
NameTide: .db "Tide", 0
NameGale: .db "Gale", 0
NamePotion: .db "Potion", 0
NameHerb: .db "Herb", 0
NameEther: .db "Ether", 0
NameEmpty: .db "Nothing socketed", 0
MsgAttack:
	.dw MsgAtk0, MsgAtk1, MsgAtk2, MsgAtk3, MsgAtk4
MsgAtk4: .db "Bram attacks.", 0
MsgAtk0: .db "Kael attacks.", 0
MsgAtk1: .db "Lyra attacks.", 0
MsgAtk2: .db "Theron attacks.", 0
MsgAtk3: .db "Mira attacks.", 0
MsgHits: .db "Briarwolf hits.", 0
MsgNope: .db "Not enough MP", 0
MsgFull: .db "Already full", 0
MsgNone: .db "None left", 0
MsgFalls: .db "The party falls.", 0
MsgAway: .db "Got away.", 0
MsgWin: .db "Briarwolf falls.", 0
MsgCrowns: .db " crowns", 0
MsgXp: .db " xp", 0
MsgSkill:
	.dw MsgHearth, MsgCross, MsgArcane, MsgHeal, MsgHammer
MsgHammer: .db "Hammer Blow.", 0
MsgHearth: .db "Hearth Strike.", 0
MsgCross: .db "Cross Cut.", 0
MsgArcane: .db "Arcane Shot.", 0
MsgHeal: .db "Healing Art.", 0
MsgDefNote: .db "Defend.", 0
MsgDawn: .db "Dawnbreakers.", 0
MsgTide: .db "Tidal Comet.", 0
MsgWyrm: .db "Ember Wyrm.", 0
MsgEmber: .db "Ember.", 0
MsgTideN: .db "Tide.", 0
MsgGale: .db "Gale.", 0
MsgGem:
	.dw MsgEmber, MsgTideN, MsgGale
MsgPot: .db "Potion.", 0
MsgHerbN: .db "Herb.", 0
MsgEth: .db "Ether.", 0
MsgItem:
	.dw MsgPot, MsgHerbN, MsgEth

MaybePaint:
	.accu 8
	lda.l btl_dirty
	beq MaybeOut
	jsl BattlePaint
MaybeOut:
	rts

BattleBoot:
	php
	sep #$30
	.accu 8
	.index 8
	lda.l btl_init
	bne BootHave
	jsr InitParty
	.accu 8
	lda #1
	sta.l btl_init
BootHave:
	jsr SnapParty
	.accu 8
	ldx #$00
	lda #$00
BootClr:
	sta.l btl_mode,x
	inx
	cpx #21
	bne BootClr
	jsl WoodInit
	jsl WoodBattlePalettes
	lda #1
	sta.l btl_canrun
	lda #$ff
	sta.l btl_busy
	lda #$00
	sta.l btl_qhead
	sta.l btl_qtail
	sta.l btl_eq
	sta.l btl_pace
	sta.l btl_melt
	sta.l btl_ash
	sta.l btl_dtime
	sta.l btl_dcrit
	lda.l btl_meet
	cmp #3
	bcc BootMeet
	lda #$00
	sta.l btl_meet
BootMeet:
	jsr AtbSeed
	.accu 8
	jsr AtbFocus
	.accu 8
	jsr ClearNote
	.accu 8
	jsr Compose
	.accu 8
	plp
	rtl

BattleNewGame:
	php
	sep #$30
	.accu 8
	.index 8
	jsr CoreInit
	jsl SoloStart
	lda #1
	sta.l btl_init
	jsr PrefBoot
	plp
	rtl

InitParty:
	jmp CoreInit
SnapParty:
	jmp CoreBeginBattle
RestoreSnap:
	jmp CoreRollback

; Pace 0 is Active: gauges advance during commands and swings. Pace 1 is Wait:
; gauges hold while a command menu is open. The two policies share AtbTick.
AtbTick:
	.accu 8
	.index 8
	lda.l btl_mode
	cmp #MODE_RESULT
	beq TickOut
	cmp #MODE_MELT
	beq TickOut
	lda.l btl_pace
	beq TickRun
	lda.l btl_mode
	cmp #MODE_HOLD
	beq TickRun
	cmp #MODE_IDLE
	beq TickRun
	rts
TickRun:
	ldx #$00
TickParty:
	phx
	jsr ActorAlive
	.accu 8
	bcc TickSkip
	jsr AtbGain
	.accu 8
TickSkip:
	plx
	inx
	cpx #$04
	bne TickParty
	lda.l btl_enemy
	beq TickOut
	ldx #$04
	jsr AtbGain
	.accu 8
TickOut:
	rts

AtbGain:
	.accu 8
	.index 8
	phx
	txa
	asl a
	sta $0096
	tax
	rep #$20
	.accu 16
	lda.l btl_atb,x
	cmp #$ffff
	bne GainAdd
	sep #$20
	.accu 8
	plx
	rts
GainAdd:
	sta $0098
	sep #$20
	.accu 8
	plx
	phx
	jsr ActorSpeed
	rep #$20
	.accu 16
	and #$00ff
	asl a
	asl a
	asl a
	clc
	adc $0098
	bcc GainFit
	lda #$ffff
GainFit:
	ldx $0096
	sta.l btl_atb,x
	cmp #$ffff
	sep #$20
	.accu 8
	plx
	bcc GainOut
	jmp AtbReady
GainOut:
	rts

AtbReady:
	.accu 8
	.index 8
	cpx #$04
	bcs ReadyFoe
	lda #1
	sta.l btl_phase,x
	lda.l btl_mode
	cmp #MODE_IDLE
	bne ReadyOut
	jmp HandOff
ReadyFoe:
	lda.l btl_phase,x
	bne ReadyOut
	jsr QueueFoe
	.accu 8
ReadyOut:
	rts

; Move the command window onto the next ready party member.
HandOff:
AtbFocus:
	.accu 8
	.index 8
	jsr PartyUp
	.accu 8
	bcs FocusWipe
	jsr FindReady
	.accu 8
	bcc FocusIdle
	sta.l btl_actor
	jsr PrefRestoreCmd
	lda #MODE_ROOT
	sta.l btl_mode
	rts
FocusIdle:
	lda #MODE_IDLE
	sta.l btl_mode
	rts
FocusWipe:
	lda #OUT_LOSS
	sta.l btl_outcome
	NoteMsg MsgFalls
	lda #MODE_RESULT
	sta.l btl_mode
	lda #180
	sta.l btl_hold
	rts

AtbClear:
	.accu 8
	.index 8
	lda.l btl_busy
	cmp #$ff
	beq ClearOut
	cmp #$05
	bcs ClearOut
	cmp #$04
	bne ClearGauge
	lda #$00
	sta.l btl_eq
ClearGauge:
	lda.l btl_busy
	asl a
	tax
	rep #$20
	.accu 16
	lda #$0000
	sta.l btl_atb,x
	sep #$20
	.accu 8
	lda #$ff
	sta.l btl_busy
ClearOut:
	rts

AtbPump:
	.accu 8
	.index 8
	lda.l btl_mode
	cmp #MODE_RESULT
	beq PumpOut
	cmp #MODE_MELT
	beq PumpOut
	lda.l btl_busy
	cmp #$ff
	beq PumpTake
	lda.l btl_hold
	beq PumpDone
	dec a
	sta.l btl_hold
	jsr SwingSound
	.accu 8
	lda.l btl_hold
	cmp #40-FIGHT_IMPACT
	bne PumpMonster
	lda.l btl_busy
	cmp #4
	bcs PumpOut
	lda.l btl_action
	cmp #ACT_FIGHT
	bne PumpOut
	jmp ExecFight
PumpMonster:
	; The attacking monster signals for two four-on/four-off cycles first.
	cmp #24
	bne PumpOut
	lda.l btl_busy
	cmp #4
	bne PumpOut
	jmp ExecEnemy
PumpDone:
	jsr FinishExec
	.accu 8
	lda.l btl_mode
	cmp #MODE_RESULT
	beq PumpOut
	cmp #MODE_MELT
	beq PumpOut
PumpTake:
	lda.l btl_qhead
	cmp.l btl_qtail
	beq PumpOut
	jsr Dequeue
	.accu 8
PumpOut:
	rts

SwingSound:
	.accu 8
	; Lead each impact by the length of the corresponding air sweep.
	cmp #40-FIGHT_IMPACT+7
	bne PumpClaw
	lda.l btl_busy
	cmp #4
	bcs SweepOut
	lda.l btl_action
	cmp #ACT_FIGHT
	bne SweepOut
	lda #SFX_SWIPE
	jsl PlayEffect
	rts
PumpClaw:
	cmp #24+9
	bne SweepOut
	lda.l btl_busy
	cmp #4
	bne SweepOut
	lda #SFX_CLAW
	jsl PlayEffect
	rts
SweepOut:
	rts

; The swing owns the battlefield. The command window stays where HandOff put it.
FinishExec:
	.accu 8
	.index 8
	lda.l btl_busy
	cmp #$04
	bne FinGauge
	lda #$00
	sta.l btl_eq
	jsl WoodRotate
FinGauge:
	lda.l btl_busy
	asl a
	tax
	rep #$20
	.accu 16
	lda #$0000
	sta.l btl_atb,x
	sep #$20
	.accu 8
	lda.l btl_busy
	tax
	lda #$00
	sta.l btl_phase,x
	lda #$ff
	sta.l btl_busy
	lda.l btl_next
	cmp #NEXT_WIN
	bne FinLive
	lda #SFX_DOWN
	jsl PlayEffect
	lda #MODE_MELT
	sta.l btl_mode
	lda #17
	sta.l btl_melt
	rts
FinLive:
	jsr PartyUp
	.accu 8
	bcc FinOut
	jmp FocusWipe
FinOut:
	rts

Dequeue:
	.accu 8
	.index 8
	jsr CoreDequeue
	bcs DequeueReady
	rts
DequeueReady:
	; The pending menu belongs to the next fighter, even during enemy turns.
	lda #40
	sta.l btl_hold
	lda.l btl_busy
	cmp #4
	bne DeqParty
	rts
DeqParty:
	jsl WoodBind
	lda.l btl_action
	cmp #ACT_FIGHT
	bne DeqNotFight
	rts ; AtbPump resolves the strike at FIGHT_IMPACT.
DeqNotFight:
	cmp #ACT_DEFEND
	bne DeqNotDef
	jmp ExecDefend
DeqNotDef:
	cmp #ACT_SKILL
	bne DeqNotSkill
	jmp ExecSkill
DeqNotSkill:
	cmp #ACT_ITEM
	bne DeqNotItem
	jmp ExecItem
DeqNotItem:
	cmp #ACT_GEM
	bne DeqNotGem
	jmp ExecGem
DeqNotGem:
	cmp #ACT_DAWN
	bne DeqNotDawn
	jmp ExecDawn
DeqNotDawn:
	cmp #ACT_TIDE
	bne DeqNotTide
	jmp ExecTide
DeqNotTide:
	cmp #ACT_DRAGON
	bne ExecPlain
	jmp ExecWyrm
ExecPlain:
	lda #NEXT_ADV
	sta.l btl_next
	rts

UseBusy:
	.accu 8
	lda.l btl_actor
	sta $67
	lda.l btl_busy
	sta.l btl_actor
	rts

RestoreActor:
	.accu 8
	lda $67
	sta.l btl_actor
	rts

ExecFight:
	.accu 8
	.index 8
	jsr UseBusy
	.accu 8
	jsr CoreFight
	jsr ShowEnemyHit
	.accu 8
	php
	jsr ClearNote
	.accu 8
	plp
	jsr RestoreActor
	.accu 8
	bcc ExecFightOk
	jmp ExecMarkWin
ExecFightOk:
	lda #NEXT_ADV
	sta.l btl_next
	rts

ExecDefend:
	.accu 8
	.index 8
	lda.l btl_busy
	tax
	lda #$01
ExecDefShift:
	cpx #$00
	beq ExecDefStore
	asl a
	dex
	bra ExecDefShift
ExecDefStore:
	ora.l btl_guard
	sta.l btl_guard
	NoteMsg MsgDefNote
	lda #NEXT_ADV
	sta.l btl_next
	rts

ExecSkill:
	.accu 8
	.index 8
	jsr UseBusy
	.accu 8
	lda.l btl_actor
	tax
	jsr ActorSkillMp
	jsr SpendMp
	.accu 8
	lda.l active_ids,x
	tax
	lda.l SkillKind,x
	cmp #2
	beq ExecHeal
	cmp #$00
	bne ExecArcane
	jsr FightDmg
	.accu 8
	clc
	adc #6
	bra ExecSkillHit
ExecArcane:
	lda #18
ExecSkillHit:
	jsr HurtEnemy
	.accu 8
	php
	jsr NoteSkill
	.accu 8
	plp
	jsr RestoreActor
	.accu 8
	bcc ExecSkillOk
	jmp ExecMarkWin
ExecSkillOk:
	lda #NEXT_ADV
	sta.l btl_next
	rts

ExecHeal:
	jsr NoteSkill
	.accu 8
	jsr RestoreActor
	.accu 8
	lda.l btl_victim
	tax
	lda #24
	jsr HealOne
	.accu 8
	lda #NEXT_ADV
	sta.l btl_next
	rts

ExecItem:
	jsr CoreItem
	bcc ExecItemEnd
	jsr NoteItem
ExecItemEnd:
	lda #NEXT_ADV
	sta.l btl_next
	rts

ExecGem:
	.accu 8
	jsr UseBusy
	.accu 8
	lda #4
	jsr SpendMp
	.accu 8
	lda #15
	jsr HurtEnemy
	.accu 8
	php
	jsr NoteGem
	.accu 8
	plp
	jsr RestoreActor
	.accu 8
	bcc ExecGemOk
	jmp ExecMarkWin
ExecGemOk:
	lda #NEXT_ADV
	sta.l btl_next
	rts

ExecDawn:
	.accu 8
	lda #0
	jsr PairOk
	bcs ExecDawnUnavailable
	jsr SpendPair
	.accu 8
	bcc ExecDawnGo
ExecDawnUnavailable:
	lda #NEXT_ADV
	sta.l btl_next
	rts
ExecDawnGo:
	lda.l btl_team
	ora #$01
	sta.l btl_team
	lda #36
	jsr HurtEnemy
	.accu 8
	php
	NoteMsg MsgDawn
	plp
	bcc ExecDawnLive
	jmp ExecMarkWin
ExecDawnLive:
	lda #NEXT_ADV
	sta.l btl_next
	rts

ExecTide:
	.accu 8
	.index 8
	lda #2
	jsr PairOk
	bcs ExecTideUnavailable
	jsr SpendPair
	.accu 8
	bcc ExecTideGo
ExecTideUnavailable:
	lda #NEXT_ADV
	sta.l btl_next
	rts
ExecTideGo:
	lda.l btl_team
	ora #$02
	sta.l btl_team
	lda #30
	jsr HurtEnemy
	.accu 8
	ldx #$00
ExecTideHeal:
	phx
	jsr ActorAlive
	.accu 8
	plx
	bcc ExecTideNext
	lda #10
	jsr HealOne
	.accu 8
ExecTideNext:
	inx
	cpx #$04
	bne ExecTideHeal
	NoteMsg MsgTide
	lda.l btl_enemy
	ora.l btl_enemy+1
	bne ExecTideLive
	jmp ExecMarkWin
ExecTideLive:
	lda #NEXT_ADV
	sta.l btl_next
	rts

ExecWyrm:
	.accu 8
	lda #1
	sta.l btl_dused
	lda #26
	jsr HurtEnemy
	.accu 8
	php
	NoteMsg MsgWyrm
	plp
	bcc ExecWyrmLive
	jmp ExecMarkWin
ExecWyrmLive:
	lda #NEXT_ADV
	sta.l btl_next
	rts

ExecMarkWin:
	; Store rewards at the finishing impact, before dissolve or presentation.
	rep #$20
	.accu 16
	lda.l wood_exp
	sta.l core_grant
	lda.l wood_crowns
	sta.l core_crowns
	sep #$20
	.accu 8
	jsr CoreWin
	.accu 8
	lda #NEXT_WIN
	sta.l btl_next
	rts

ExecEnemy:
	.accu 8
	.index 8
	lda.l btl_actor
	sta $67
	lda.l btl_victim
	sta.l btl_actor
	jsr ApplyHit
	.accu 8
	lda $67
	sta.l btl_actor
	lda #$00
	sta.l btl_guard
	sta.l btl_brace
	jsr ClearNote
	.accu 8
	lda #NEXT_AFTER
	sta.l btl_next
	rts

; A confirmed command waits in the queue. The gauge stays full until the
; action finishes, and the window moves to another ready character.
CommitTurn:
	.accu 8
	jsr PrefRemember
	lda #SFX_SELECT
	jsl PlayEffect
	.index 8
	lda.l btl_pend
	cmp #ACT_ITEM
	beq CommitRow
	cmp #ACT_SKILL
	bne CommitFoe
	lda.l btl_actor
	tax
	lda.l active_ids,x
	tax
	lda.l SkillKind,x
	cmp #2
	beq CommitRow
CommitFoe:
	lda.l wood_cursor
	bra CommitHave
CommitRow:
	lda.l btl_row
CommitHave:
	sta $66
	lda.l btl_qhead
	tax
	lda.l btl_actor
	sta.l btl_qwho,x
	lda.l btl_pend
	sta.l btl_qact,x
	lda.l btl_pending_arg
	sta.l btl_qarg,x
	lda $66
	sta.l btl_qtgt,x
	txa
	inc a
	and #$07
	sta.l btl_qhead
	lda.l btl_actor
	tax
	lda #2
	sta.l btl_phase,x
	jsr HandOff
	.accu 8
	jmp Compose

OpenPhases:
	.accu 8
	.index 8
	ldx #$00
OpenOne:
	phx
	txa
	asl a
	tax
	rep #$20
	.accu 16
	lda.l btl_atb,x
	cmp #$ffff
	sep #$20
	.accu 8
	plx
	bcc OpenZero
	cpx #$04
	bcs OpenFoe
	lda #1
	sta.l btl_phase,x
	bra OpenNext
OpenFoe:
	phx
	jsr QueueFoe
	.accu 8
	plx
	bra OpenNext
OpenZero:
	lda #$00
	sta.l btl_phase,x
OpenNext:
	inx
	cpx #$05
	bne OpenOne
	rts

PhaseReady:
	.accu 8
	.index 8
	lda.l btl_phase,x
	cmp #1
	beq PhaseYes
	clc
	rts
PhaseYes:
	sec
	rts

MpReady:
	.accu 8
	.index 8
	sta $0098
	lda.l btl_actor
	tax
	lda.l btl_mp,x
	cmp $0098
	rts

ActingHero:
	.accu 8
	.index 8
	lda.l btl_actor
	tax
	lda.l active_ids,x
	rts

ActorSpeed:
	cpx #4
	bcc HeroSpeed
	jsl WoodSpeedSum
	rts
HeroSpeed:
	phx
	lda.l active_ids,x
	cmp #$ff
	bne SpeedPresent
	plx
	lda #0
	rts
SpeedPresent:
	tax
	lda.l SpdTab,x
	plx
	rts

ActorSkillMp:
	phx
	lda.l active_ids,x
	tax
	lda.l SkillMp,x
	plx
	rts

; A = first hero ID of a team. Resolve both IDs at selection and execution
; so moved partners pay their own MP and a fallen partner blocks the move.
PairOk:
	.accu 8
	.index 8
	sta $9d
	jsr PairMember
	bcs PairNo
	stx $9e
	inc $9d
	jsr PairMember
	bcs PairNo
	stx $9f
	clc
	rts
PairMember:
	ldx #3
PairSearch:
	lda.l active_ids,x
	cmp $9d
	beq PairFound
	dex
	bpl PairSearch
PairNo:
	sec
	rts
PairFound:
	jsr ActorAlive
	bcc PairNo
	lda.l btl_mp,x
	cmp #4
	bcc PairNo
	clc
	rts

AtbSeed:
	.accu 8
	.index 8
	; Preserve the guard's original opening order across forest visits.
	lda.l scripted_encounter
	beq SeedWild
	lda #4
	bra SeedMix
SeedWild:
	lda.l wood_roll
SeedMix:
	eor frame
	eor #$a5
	bne SeedOk
	lda #$3c
SeedOk:
	sta.l btl_rng
	ldx #$00
SeedOne:
	phx
	lda.l btl_meet
	cmp #1
	beq SeedPre
	cmp #2
	beq SeedAmb
	jsr RngByte
	.accu 8
	and #$1f
	sta $0098
	plx
	phx
	jsr ActorSpeed
	sec
	sbc #22
	bcs SeedSpd
	lda #$00
SeedSpd:
	clc
	adc $0098
	clc
	adc #40
	cmp #86
	bcc SeedPct
	lda #85
	bra SeedPct
SeedPre:
	plx
	phx
	cpx #$04
	bcs SeedLow
	bra SeedFull
SeedAmb:
	plx
	phx
	cpx #$04
	bcc SeedLow
	bra SeedFull
SeedLow:
	jsr RngByte
	.accu 8
	and #$07
	bra SeedPct
SeedFull:
	rep #$20
	.accu 16
	lda #$ffff
	sta $009A
	sep #$20
	.accu 8
	bra SeedStore
SeedPct:
	sta $0098
	jsr PctGauge
	.accu 8
SeedStore:
	plx
	phx
	txa
	asl a
	tax
	rep #$20
	.accu 16
	lda $009A
	sta.l btl_atb,x
	sep #$20
	.accu 8
	plx
	inx
	cpx #$05
	bne SeedOne
	jmp OpenPhases

PctGauge:
	.accu 8
	.index 8
	rep #$20
	.accu 16
	lda $0098
	and #$00ff
	sta $009A
	asl a
	asl a
	asl a
	asl a
	asl a
	asl a
	asl a
	sta $009C
	lda $009A
	asl a
	asl a
	asl a
	asl a
	asl a
	asl a
	asl a
	asl a
	asl a
	clc
	adc $009C
	sta $009C
	lda $009A
	asl a
	asl a
	asl a
	asl a
	sec
	sbc $009A
	clc
	adc $009C
	sta $009A
	sep #$20
	.accu 8
	rts

FindReady:
	.accu 8
	.index 8
	ldx #$00
FindLoop:
	phx
	jsr ActorAlive
	.accu 8
	bcc FindNext
	jsr PhaseReady
	.accu 8
	bcs FindYes
FindNext:
	plx
	inx
	cpx #$04
	bne FindLoop
	clc
	rts
FindYes:
	plx
	txa
	sec
	rts

GaugeFull:
	.accu 8
	.index 8
	phx
	txa
	asl a
	tax
	rep #$20
	.accu 16
	lda.l btl_atb,x
	cmp #$ffff
	sep #$20
	.accu 8
	plx
	rts

PartyUp:
	.accu 8
	.index 8
	ldx #$00
PartyUpLoop:
	phx
	jsr ActorAlive
	.accu 8
	bcs PartyLives
	plx
	inx
	cpx #$04
	bne PartyUpLoop
	sec
	rts
PartyLives:
	plx
	clc
	rts

CycleReady:
	.accu 8
	.index 8
	sta $0096
	lda.l btl_actor
	sta $0097
	ldy #$04
CycleLoop:
	lda.l btl_actor
	clc
	adc $0096
	and #$03
	sta.l btl_actor
	tax
	jsr ActorAlive
	.accu 8
	bcc CycleNext
	jsr PhaseReady
	.accu 8
	bcc CycleNext
	lda.l btl_actor
	cmp $0097
	beq CycleSame
	jsr PrefRestoreCmd
	sec
	rts
CycleSame:
	clc
	rts
CycleNext:
	dey
	bne CycleLoop
	lda $0097
	sta.l btl_actor
	clc
	rts

QueueFoe:
	.accu 8
	.index 8
	ldx #$00
QueueSeek:
	phx
	jsr ActorAlive
	.accu 8
	plx
	bcs QueueGot
	inx
	cpx #$04
	bne QueueSeek
	rts
QueueGot:
	stx $0096
	lda.l btl_qhead
	tax
	lda #$04
	sta.l btl_qwho,x
	lda #ACT_FIGHT
	sta.l btl_qact,x
	lda #$00
	sta.l btl_qarg,x
	lda $0096
	sta.l btl_qtgt,x
	txa
	inc a
	and #$07
	sta.l btl_qhead
	lda #$01
	sta.l btl_eq
	ldx #$04
	lda #2
	sta.l btl_phase,x
	rts

; Five tiles, 40 pixels, one column clear of the HP. Codes 1-23 are the white
; strip. Codes 24-26 are the same frame with a yellow strip.
DrawGauge:
	.accu 8
	.index 8
	phx
	txa
	asl a
	tax
	rep #$20
	.accu 16
	sep #$20
	.accu 8
	lda.l btl_mode
	cmp #MODE_RESULT
	bne GaugeUseAtb
	lda.l btl_outcome
	cmp #OUT_WIN
	bne GaugeUseAtb
	jsr VictoryGauge
	bra GaugeValueReady
GaugeUseAtb:
	rep #$20
	.accu 16
	lda.l btl_atb,x
	sta $0098
	sep #$20
	.accu 8
GaugeValueReady:
	lda $0098
	and $0099
	cmp #$ff
	beq GaugeGold
	rep #$20
	.accu 16
	lda $0098
	xba
	and #$00ff
	sta $009A
	asl a
	asl a
	sta $009C
	asl a
	asl a
	asl a
	clc
	adc $009C
	xba
	and #$00ff
	sta $009A
	sep #$20
	.accu 8
	rep #$10
	.index 16
	ldx #$0000
	sep #$10
	.index 8
	ldx #$00
GaugeCell:
	lda $009A
	sec
	sbc.l GaugeWide,x
	bcc GaugePart
	sta $009A
	lda.l GaugeWide,x
	clc
	adc.l GaugeBase,x
	jsr GaugePut
	.accu 8
	bra GaugeStep
GaugePart:
	lda $009A
	clc
	adc.l GaugeBase,x
	jsr GaugePut
	.accu 8
	stz $009A
GaugeStep:
	inx
	cpx #5
	bne GaugeCell
	plx
	rts
GaugeGold:
	rep #$10
	.index 16
	ldx #$0000
	sep #$10
	.index 8
	ldx #$00
GaugeGoldLoop:
	lda.l GaugeGoldCode,x
	jsr GaugePut
	.accu 8
	inx
	cpx #5
	bne GaugeGoldLoop
	plx
	rts

GaugePut:
	.accu 8
	.index 8
	pha
	txa
	clc
	adc #12
	tay
	pla
	sta [line_c],y
	rts

GaugeWide:
	.db 6, 8, 8, 8, 6
GaugeBase:
	.db 1, 8, 8, 8, 17
GaugeGoldCode:
	.db 24, 25, 25, 25, 26

; Bit 7 selects the yellow letter. Only the character taking a command wears it.
TintName:
	.accu 8
	.index 8
	lda.l btl_actor
	sta $66
	cpx $66
	bne TintOut
	lda.l btl_mode
	cmp #MODE_HOLD
	bcs TintOut
	ldy #$01
TintLoop:
	lda [line_c],y
	ora #$80
	sta [line_c],y
	iny
	cpy #$07
	bne TintLoop
TintOut:
	rts

BattleInput:
	php
	sep #$30
	.accu 8
	.index 8
	jsr AtbTick
	.accu 8
	jsr AtbPump
	.accu 8
	lda.l btl_mode
	cmp #MODE_HOLD
	beq InHold
	cmp #MODE_RESULT
	beq InResult
	cmp #MODE_MELT
	beq InMelt
	cmp #MODE_IDLE
	beq InOut
	jsr CanRun
	.accu 8
	bcc InMenu
	jsr BeginRun
	.accu 8
	bra InOut
InMenu:
	lda.l btl_mode
	bne InNotRoot
	jsr DoRoot
	.accu 8
	bra InOut
InNotRoot:
	jsr PressedB
	.accu 8
	bcc InDeeper
	jsr GoBack
	.accu 8
	bra InOut
InDeeper:
	lda.l btl_mode
	cmp #MODE_ENEMY
	beq InEnemy
	cmp #MODE_ALLY
	beq InAlly
	jsr DoList
	.accu 8
	bra InOut
InEnemy:
	jsr DoEnemy
	.accu 8
	bra InOut
InAlly:
	jsr DoAlly
	.accu 8
	bra InOut
InHold:
	jsr PressedA
	.accu 8
	bcs InFinish
	jsr PressedB
	.accu 8
	bcs InFinish
	lda.l btl_hold
	beq InFinish
	dec a
	sta.l btl_hold
	bra InOut
InFinish:
	jsr FinishMsg
	.accu 8
	bra InOut
InResult:
	jsr ResultWait
	.accu 8
	bcc InLeave
	bra InOut
InLeave:
	jsr LeaveFight
	.accu 8
	bra InOut
InMelt:
	jsr MeltStep
	.accu 8
InOut:
	jsr Compose
	.accu 8
	plp
	rtl

; Carry set keeps the result up. Victory presents stored rewards; losses and
; escapes use the short hold. Carry clear leaves the fight.
ResultWait:
	.accu 8
	lda.l btl_outcome
	cmp #OUT_WIN
	bne ResultInput
	jmp VictoryWait
ResultInput:
	jsr PressedA
	bcs ResultEnd
	jsr PressedB
	bcs ResultEnd
ResultHold:
	lda.l btl_hold
	beq ResultEnd
	dec a
	sta.l btl_hold
	sec
	rts
ResultEnd:
	clc
	rts

; Joypad matches the field walk. High byte: B, Y, Select, Start, Up, Down, Left, Right.
; Low byte: A, X, L, R. L+R is both shoulders newly pressed, and only when the fight allows it.
CanRun:
	.accu 8
	lda.l btl_canrun
	beq RunNo
	lda held
	and #$30
	cmp #$30
	bne RunNo
	lda edge
	and #$30
	beq RunNo
	sec
	rts
RunNo:
	clc
	rts

PressedA:
	.accu 8
	lda edge
	and #$80
	bne PressYes
	clc
	rts
PressYes:
	sec
	rts

PressedB:
	.accu 8
	lda edge+1
	and #$80
	bne PressBYes
	clc
	rts
PressBYes:
	sec
	rts

DoRoot:
	.accu 8
	.index 8
	lda edge+1
	and #$02
	beq RootRight
	lda #$ff
	jsr CycleReady
	.accu 8
	bcc RootUp
	jmp Compose
RootRight:
	lda edge+1
	and #$01
	beq RootUp
	lda #$01
	jsr CycleReady
	.accu 8
	bcc RootUp
	jmp Compose
RootUp:
	lda edge+1
	and #$08
	beq RootDown
	lda.l btl_cmd
	bne RootDec
	lda #3
	bra RootStore
RootDec:
	dec a
RootStore:
	sta.l btl_cmd
	jsr ClearNote
	.accu 8
	jmp Compose
RootDown:
	lda edge+1
	and #$04
	beq RootConfirm
	lda.l btl_cmd
	inc a
	and #$03
	bra RootStore
RootConfirm:
	jsr PressedA
	.accu 8
	bcc RootDone
	lda #SFX_SELECT
	jsl PlayEffect
	lda.l btl_cmd
	beq OpenFight
	cmp #1
	beq OpenMagic
	cmp #2
	bne RootItem
	jmp OpenSkill
RootItem:
	jmp OpenItems
RootDone:
	rts

OpenFight:
	.accu 8
	lda #ACT_FIGHT
	sta.l btl_pend
	lda #MODE_ROOT
	sta.l btl_from
	lda #MODE_ENEMY
	sta.l btl_mode
	jsr PrefRestoreEnemy
	jsr ClearNote
	.accu 8
	jmp Compose

OpenMagic:
	.accu 8
	.index 8
	lda #$00
	sta.l btl_n
	ldx #$00
MagicScan:
	phx
	jsr ActingHero
	plx
	cmp.l GemWho,x
	bne MagicNext
	txa
	jsr PushGem
	.accu 8
MagicNext:
	inx
	cpx #$03
	bne MagicScan
	lda.l btl_n
	bne MagicOpen
	lda #ACT_EMPTY
	jsr PushKind
	.accu 8
MagicOpen:
	lda #2
	jsr PrefRestoreRow
	lda #MODE_MAGIC
	sta.l btl_mode
	jsr ClearNote
	.accu 8
	jmp Compose

OpenSkill:
	.accu 8
	.index 8
	lda #$00
	sta.l btl_n
	lda #ACT_SKILL
	jsr PushKind
	.accu 8
	lda #ACT_DEFEND
	jsr PushKind
	.accu 8
	jsr TeamOk
	.accu 8
	bcc SkillDragon
	jsr ActingHero
	cmp #2
	bcs SkillTide
	lda #ACT_DAWN
	jsr PushKind
	.accu 8
	bra SkillDragon
SkillTide:
	lda #ACT_TIDE
	jsr PushKind
	.accu 8
SkillDragon:
	lda.l btl_actor
	bne SkillOpen
	lda.l btl_dragon
	beq SkillOpen
	lda.l btl_dused
	bne SkillOpen
	lda #ACT_DRAGON
	jsr PushKind
	.accu 8
SkillOpen:
	lda #1
	jsr PrefRestoreRow
	lda #MODE_SKILL
	sta.l btl_mode
	jsr ClearNote
	.accu 8
	jmp Compose

OpenItems:
	.accu 8
	.index 8
	lda #$00
	sta.l btl_n
	lda #$00
	jsr PushItem
	.accu 8
	lda #$01
	jsr PushItem
	.accu 8
	lda #$02
	jsr PushItem
	.accu 8
	lda #3
	jsr PrefRestoreRow
	lda #MODE_ITEM
	sta.l btl_mode
	jsr ClearNote
	.accu 8
	jmp Compose

PushKind:
	.accu 8
	.index 8
	pha
	lda.l btl_n
	tax
	pla
	sta.l btl_kinds,x
	inx
	txa
	sta.l btl_n
	rts

PushGem:
	.accu 8
	.index 8
	pha
	lda #ACT_GEM
	jsr PushKind
	.accu 8
	lda.l btl_n
	tax
	dex
	pla
	sta.l btl_args,x
	rts

PushItem:
	.accu 8
	.index 8
	pha
	lda #ACT_ITEM
	jsr PushKind
	.accu 8
	lda.l btl_n
	tax
	dex
	pla
	sta.l btl_args,x
	rts

TeamOk:
	.accu 8
	.index 8
	jsr ActingHero
	cmp #HERO_BRAM
	bcs TeamBad
	cmp #HERO_THERON
	bcs TeamTideOk
	lda.l btl_team
	and #1
	bne TeamBad
	lda #HERO_KAEL
	bra TeamCheck
TeamTideOk:
	lda.l btl_team
	and #2
	bne TeamBad
	lda #HERO_THERON
TeamCheck:
	jsr PairOk
	bcs TeamBad
	sec
	rts
TeamBad:
	clc
	rts

DoList:
	.accu 8
	.index 8
	lda edge+1
	and #$08
	beq ListDown
	lda.l btl_row
	bne ListDec
	lda.l btl_n
	dec a
	bra ListStore
ListDec:
	dec a
ListStore:
	sta.l btl_row
	jsr ClearNote
	.accu 8
	jmp Compose
ListDown:
	lda edge+1
	and #$04
	beq ListA
	lda.l btl_row
	inc a
	cmp.l btl_n
	bcc ListStore
	lda #$00
	bra ListStore
ListA:
	jsr PressedA
	.accu 8
	bcc ListDone
	lda.l btl_row
	tax
	lda.l btl_kinds,x
	cmp #ACT_EMPTY
	beq ListDone
	cmp #ACT_DEFEND
	beq ListDefend
	cmp #ACT_SKILL
	beq ListSkill
	cmp #ACT_DAWN
	beq ListDawn
	cmp #ACT_TIDE
	beq ListTide
	cmp #ACT_DRAGON
	beq ListDragon
	cmp #ACT_GEM
	beq ListGem
	lda.l btl_args,x
	sta.l btl_pending_arg
	lda #ACT_ITEM
	sta.l btl_pend
	jmp OpenAlly
ListDone:
	rts

ListDefend:
	.accu 8
	lda #ACT_DEFEND
	sta.l btl_pend
	jmp CommitTurn

ListSkill:
	.accu 8
	.index 8
	lda.l btl_actor
	tax
	lda.l active_ids,x
	tax
	lda.l SkillKind,x
	cmp #2
	bne ListSkillHit
	lda #ACT_SKILL
	sta.l btl_pend
	jmp OpenAlly
ListSkillHit:
	lda #ACT_SKILL
	sta.l btl_pend
	jmp OpenEnemy

ListDawn:
	.accu 8
	lda #ACT_DAWN
	sta.l btl_pend
	jmp OpenEnemy

ListTide:
	.accu 8
	lda #ACT_TIDE
	sta.l btl_pend
	jmp OpenEnemy

ListDragon:
	.accu 8
	lda #ACT_DRAGON
	sta.l btl_pend
	jmp OpenEnemy

ListGem:
	.accu 8
	.index 8
	lda.l btl_row
	tax
	lda.l btl_args,x
	sta.l btl_pending_arg
	lda #ACT_GEM
	sta.l btl_pend
	jmp OpenEnemy

OpenEnemy:
	.accu 8
	lda #SFX_SELECT
	jsl PlayEffect
	lda.l btl_row
	sta.l btl_keep
	lda.l btl_mode
	sta.l btl_from
	lda #MODE_ENEMY
	sta.l btl_mode
	jsr PrefRestoreEnemy
	jsr ClearNote
	.accu 8
	jmp Compose

OpenAlly:
	.accu 8
	lda #SFX_SELECT
	jsl PlayEffect
	lda.l btl_row
	sta.l btl_keep
	lda.l btl_mode
	sta.l btl_from
	lda #MODE_ALLY
	sta.l btl_mode
	lda.l btl_pend
	cmp #ACT_ITEM
	bne AllyHp
	lda.l btl_pending_arg
	cmp #2
	bne AllyHp
	jsr PickLowMp
	.accu 8
	bra AllyOpen
AllyHp:
	jsr PickLowHp
	.accu 8
AllyOpen:
	jsr PrefRestoreAlly
	jsr ClearNote
	.accu 8
	jmp Compose

GoBack:
	.accu 8
	lda #SFX_BACK
	jsl PlayEffect
	lda.l btl_from
	sta.l btl_mode
	lda.l btl_keep
	sta.l btl_row
	jsr ClearNote
	.accu 8
	jmp Compose

DoEnemy:
	jsl WoodCycle
	.accu 8
	jsr PressedA
	.accu 8
	bcc EnemyDone
	jsr ResolveEnemy
	.accu 8
EnemyDone:
	rts

DoAlly:
	.accu 8
	.index 8
	lda edge+1
	and #$08
	beq AllyDown
	jsr AllyStep
	.accu 8
	lda #$ff
	jsr AllyMove
	.accu 8
	jmp Compose
AllyDown:
	lda edge+1
	and #$04
	beq AllyA
	lda #$01
	jsr AllyMove
	.accu 8
	jmp Compose
AllyA:
	jsr PressedA
	.accu 8
	bcc AllyDone
	jsr ResolveAlly
	.accu 8
AllyDone:
	rts

; A is +1 or -1 ($FF). Skips a fallen ally.
AllyMove:
	.accu 8
	.index 8
	sta $0098
	lda.l btl_row
	sta $0099
AllyHunt:
	lda.l btl_row
	clc
	adc $0098
	and #$03
	sta.l btl_row
	cmp $0099
	beq AllyStay
	tax
	jsr ActorAlive
	.accu 8
	bcc AllyHunt
AllyStay:
	rts

AllyStep:
	rts

ResolveEnemy:
	.accu 8
	.index 8
	lda.l btl_pend
	cmp #ACT_FIGHT
	bne ResNotFight
	jmp ResFight
ResNotFight:
	cmp #ACT_SKILL
	bne ResNotSkill
	jmp ResSkill
ResNotSkill:
	cmp #ACT_GEM
	bne ResNotGem
	jmp ResGem
ResNotGem:
	cmp #ACT_DAWN
	bne ResNotDawn
	jmp ResDawn
ResNotDawn:
	cmp #ACT_TIDE
	bne ResNotTide
	jmp ResTide
ResNotTide:
	cmp #ACT_DRAGON
	bne ResNotWyrm
	jmp ResWyrm
ResNotWyrm:
	rts

ResFight:
	.accu 8
	lda #ACT_FIGHT
	sta.l btl_pend
	jmp CommitTurn

ResSkill:
	.accu 8
	.index 8
	lda.l btl_actor
	tax
	jsr ActorSkillMp
	jsr MpReady
	.accu 8
	bcs ResSkillGo
	NoteMsg MsgNope
	jmp Compose
ResSkillGo:
	lda #ACT_SKILL
	sta.l btl_pend
	jmp CommitTurn

ResGem:
	.accu 8
	lda #4
	jsr MpReady
	.accu 8
	bcs ResGemGo
	NoteMsg MsgNope
	jmp Compose
ResGemGo:
	jmp CommitTurn

ResDawn:
	.accu 8
	lda #0
	jsr PairOk
	.accu 8
	bcc ResDawnGo
	NoteMsg MsgNope
	jmp Compose
ResDawnGo:
	lda #ACT_DAWN
	sta.l btl_pend
	jmp CommitTurn

ResTide:
	.accu 8
	lda #2
	jsr PairOk
	.accu 8
	bcc ResTideGo
	NoteMsg MsgNope
	jmp Compose
ResTideGo:
	lda #ACT_TIDE
	sta.l btl_pend
	jmp CommitTurn

ResWyrm:
	.accu 8
	lda #ACT_DRAGON
	sta.l btl_pend
	jmp CommitTurn

ResolveAlly:
	.accu 8
	.index 8
	lda.l btl_row
	tax
	jsr ActorAlive
	.accu 8
	bcs AllyLive
	rts
AllyLive:
	lda.l btl_pend
	cmp #ACT_ITEM
	beq AllyItem
	lda.l btl_actor
	tax
	jsr ActorSkillMp
	jsr MpReady
	.accu 8
	bcs AllyHeal
	NoteMsg MsgNope
	jmp Compose
AllyHeal:
	lda.l btl_row
	tax
	jsr HpFull
	.accu 8
	bcc AllyHealGo
	NoteMsg MsgFull
	jmp Compose
AllyHealGo:
	jmp CommitTurn

AllyItem:
	.accu 8
	.index 8
	lda.l btl_pending_arg
	tax
	lda.l btl_pot,x
	bne AllyHave
	NoteMsg MsgNone
	jmp Compose
AllyHave:
	lda.l btl_pending_arg
	cmp #2
	beq AllyEther
	lda.l btl_row
	tax
	jsr HpFull
	.accu 8
	bcc AllyDrink
	NoteMsg MsgFull
	jmp Compose
AllyDrink:
	jmp CommitTurn
AllyEther:
	lda.l btl_row
	tax
	lda.l btl_mp,x
	cmp.l btl_maxmp,x
	bcc EtherRoom
	NoteMsg MsgFull
	jmp Compose
EtherRoom:
	jmp CommitTurn

; Same stipple as a closing sign, held longer so the sprite can be seen
; thinning. Each of the four copies lasts four frames, then the reward.
MeltStep:
	.accu 8
	lda.l btl_melt
	dec a
	sta.l btl_melt
	bne MeltShade
	lda #5
	sta.l btl_ash
	jmp FinishWin
MeltShade:
	lda.l btl_melt
	cmp #13
	bcc MeltMid
	lda #1
	bra MeltStore
MeltMid:
	cmp #9
	bcc MeltThin
	lda #2
	bra MeltStore
MeltThin:
	cmp #5
	bcc MeltSparse
	lda #3
	bra MeltStore
MeltSparse:
	lda #4
MeltStore:
	sta.l btl_ash
	rts

BeginHold:
	.accu 8
	sta.l btl_next
	lda.l btl_busy
	cmp #$ff
	bne HoldMode
	lda.l btl_actor
	sta.l btl_busy
HoldMode:
	lda #MODE_HOLD
	sta.l btl_mode
	lda #40
	sta.l btl_hold
	jmp Compose

BeginRun:
	.accu 8
	lda #OUT_RUN
	sta.l btl_outcome
	NoteMsg MsgAway
	lda #MODE_RESULT
	sta.l btl_mode
	lda #180
	sta.l btl_hold
	jmp Compose

FinishMsg:
	.accu 8
	jsr AtbClear
	.accu 8
	lda.l btl_next
	cmp #NEXT_WIN
	beq FinishWin
	jsr AtbFocus
	.accu 8
	rts
FinishWin:
	jsr VictoryStart
	.accu 8
	; The target has dissolved. Clear its number before the fanfare.
	lda #0
	sta.l btl_dtime
	lda #OUT_WIN
	sta.l btl_outcome
	lda #MODE_RESULT
	sta.l btl_mode
	rep #$20
	.accu 16
	; Keep the existing celebration beat; messages have their own timers.
	lda #FANFARE_TICKS
	sta.l btl_fan
	sep #$20
	.accu 8
	lda #SONG_FANFARE
	jsl PlaySongFar
	.accu 8
	jmp Compose
FinishAfter:
	lda #$00
	sta.l btl_actor
	jsr SkipDead
	.accu 8
	bcs FinishRoot
	lda #OUT_LOSS
	sta.l btl_outcome
	NoteMsg MsgFalls
	lda #MODE_RESULT
	sta.l btl_mode
	lda #180
	sta.l btl_hold
	jmp Compose
FinishRoot:
	lda #MODE_ROOT
	sta.l btl_mode
	jsr ClearNote
	.accu 8
	jmp Compose

Advance:
	.accu 8
	lda.l btl_actor
	inc a
	sta.l btl_actor
	jsr SkipDead
	.accu 8
	bcs AdvanceRoot
	jmp EnemyPhase
AdvanceRoot:
	lda #MODE_ROOT
	sta.l btl_mode
	jsr ClearNote
	.accu 8
	jmp Compose

SkipDead:
	.accu 8
	.index 8
SkipLoop:
	lda.l btl_actor
	cmp #4
	bcs SkipNone
	tax
	jsr ActorAlive
	.accu 8
	bcs SkipYes
	lda.l btl_actor
	inc a
	sta.l btl_actor
	bra SkipLoop
SkipNone:
	clc
	rts
SkipYes:
	sec
	rts

EnemyPhase:
	.accu 8
	.index 8
	lda #$00
	sta.l btl_actor
	jsr SkipDead
	.accu 8
	bcs EnemyHit
	lda #OUT_LOSS
	sta.l btl_outcome
	NoteMsg MsgFalls
	lda #MODE_RESULT
	sta.l btl_mode
	lda #180
	sta.l btl_hold
	jmp Compose
EnemyHit:
	lda #4
	sta.l btl_busy
	jsr ApplyHit
	.accu 8
	lda #$00
	sta.l btl_guard
	sta.l btl_brace
	jsr ClearNote
	.accu 8
	lda #NEXT_AFTER
	jmp BeginHold

ApplyHit:
	.accu 8
	.index 8
	jsr CoreStatus
	jsl WoodStrike
	sec
	sbc.l core_defense
	bcs HitDef
	lda #$00
HitDef:
	sta $0098
	jsr GuardBit
	.accu 8
	beq HitBrace
	lda $0098
	sec
	sbc #7
	bcs HitGuard
	lda #$00
HitGuard:
	sta $0098
HitBrace:
	lda.l btl_brace
	beq HitMin
	lda $0098
	sec
	sbc #6
	bcs HitBraced
	lda #$00
HitBraced:
	sta $0098
HitMin:
	lda $0098
	bne HitGo
	lda #1
	sta $0098
HitGo:
	lda $0098
	jsr DamageRoll
	.accu 8
	pha
	lda.l btl_actor
	tax
	pla
	jmp HurtOne

GuardBit:
	.accu 8
	.index 8
	lda.l btl_actor
	tax
	lda #$01
GuardShift:
	cpx #$00
	beq GuardMask
	asl a
	dex
	bra GuardShift
GuardMask:
	and.l btl_guard
	rts

SpendMp:
	.accu 8
	.index 8
	sta $0098
	lda.l btl_actor
	tax
	lda.l btl_mp,x
	cmp $0098
	bcc SpendNo
	sec
	sbc $0098
	sta.l btl_mp,x
	clc
	rts
SpendNo:
	sec
	rts

SpendPair:
	.accu 8
	.index 8
	ldx $009E
	lda.l btl_mp,x
	cmp #4
	bcc SpendNo
	ldx $009F
	lda.l btl_mp,x
	cmp #4
	bcc SpendNo
	ldx $009E
	lda.l btl_mp,x
	sec
	sbc #4
	sta.l btl_mp,x
	ldx $009F
	lda.l btl_mp,x
	sec
	sbc #4
	sta.l btl_mp,x
	clc
	rts

HurtEnemy:
	jsr CoreHit
ShowEnemyHit:
	jsl WoodHit
	php
	lda #$00
	sta.l btl_dtarget
	jsr DamageShow
	plp
	rts

HurtOne:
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
	cmp $0098
	bcc HurtOneSmall
	lda $0098
	bra HurtOneSave
HurtOneSmall:
	lda.l btl_hp,x
HurtOneSave:
	sta.l btl_dmg
	lda.l btl_hp,x
	sec
	sbc $0098
	bpl HurtOneOk
	lda #$0000
HurtOneOk:
	sta.l btl_hp,x
	sep #$20
	.accu 8
	txa
	lsr a
	tax
	inc a
	sta.l btl_dtarget
	jsr DamageShow
	.accu 8
	rts

; Start a fresh popup after HP has actually been reduced. The battle OAM pass
; runs once per video frame, so 60 ticks keep the popup visible for ~1s.
DamageShow:
	.accu 8
	lda.l btl_dmg
	ora.l btl_dmg+1
	beq DamageShowOut
	lda.l btl_dtarget
	beq DamageEnemySound
	lda #SFX_HURT
	bra DamageSound
DamageEnemySound:
	lda #SFX_STRIKE
DamageSound:
	jsl PlayEffect
	lda #60
	sta.l btl_dtime
DamageShowOut:
	rts

HpFull:
	.accu 8
	.index 8
	txa
	asl a
	tax
	rep #$20
	.accu 16
	lda.l btl_hp,x
	cmp.l btl_maxhp,x
	sep #$20
	.accu 8
	php
	txa
	lsr a
	tax
	plp
	rts

ActorAlive:
	.accu 8
	.index 8
	txa
	asl a
	tax
	rep #$20
	.accu 16
	lda.l btl_hp,x
	sep #$20
	.accu 8
	php
	txa
	lsr a
	tax
	plp
	beq ActorDead
	sec
	rts
ActorDead:
	clc
	rts

PickLowHp:
	.accu 8
	.index 8
	rep #$20
	.accu 16
	lda #$ffff
	sta $0098
	sep #$20
	.accu 8
	lda #$ff
	sta $009E
	ldx #$00
PickHpLoop:
	phx
	jsr ActorAlive
	.accu 8
	plx
	bcc PickHpNext
	phx
	txa
	asl a
	tax
	rep #$20
	.accu 16
	lda.l btl_hp,x
	cmp $0098
	bcs PickHpSkip
	sta $0098
	sep #$20
	.accu 8
	pla
	sta $009E
	pha
PickHpSkip:
	sep #$20
	.accu 8
	pla
	tax
PickHpNext:
	inx
	cpx #$04
	bne PickHpLoop
	lda $009E
	sta.l btl_row
	rts

PickLowMp:
	.accu 8
	.index 8
	lda #$ff
	sta $0098
	sta $009E
	ldx #$00
PickMpLoop:
	phx
	jsr ActorAlive
	.accu 8
	plx
	bcc PickMpNext
	lda.l btl_mp,x
	cmp $0098
	bcs PickMpNext
	sta $0098
	stx $009E
PickMpNext:
	inx
	cpx #$04
	bne PickMpLoop
	lda $009E
	sta.l btl_row
	rts

NoteActor:
	.accu 8
	.index 8
	jsr ActingHero
	asl a
	tax
	rep #$20
	.accu 16
	lda.l MsgAttack,x
	sta src_c
	sep #$20
	.accu 8
	lda #:MsgAtk0
	sta src_c+2
	jmp SetNote

NoteSkill:
	.accu 8
	.index 8
	jsr ActingHero
	asl a
	tax
	rep #$20
	.accu 16
	lda.l MsgSkill,x
	sta src_c
	sep #$20
	.accu 8
	lda #:MsgHearth
	sta src_c+2
	jmp SetNote

NoteGem:
	.accu 8
	.index 8
	lda.l btl_arg
	asl a
	tax
	rep #$20
	.accu 16
	lda.l MsgGem,x
	sta src_c
	sep #$20
	.accu 8
	lda #:MsgEmber
	sta src_c+2
	jmp SetNote

NoteItem:
	.accu 8
	.index 8
	lda.l btl_arg
	asl a
	tax
	rep #$20
	.accu 16
	lda.l MsgItem,x
	sta src_c
	sep #$20
	.accu 8
	lda #:MsgPot
	sta src_c+2
	jmp SetNote

SetNote:
	.accu 8
	.index 8
	ldx #$00
	lda #$20
NotePad:
	sta.l btl_note,x
	inx
	cpx #17
	bne NotePad
	ldy #$00
NoteCopy:
	lda [src_c],y
	beq NoteCopyDone
	sta $0088
	tya
	tax
	lda $0088
	sta.l btl_note,x
	iny
	cpy #17
	bne NoteCopy
NoteCopyDone:
	rts

ClearNote:
	.accu 8
	.index 8
	ldx #$00
	lda #$20
ClearNoteLoop:
	sta.l btl_note,x
	inx
	cpx #17
	bne ClearNoteLoop
	rts

LeaveFight:
	.accu 8
	.index 8
	lda.l btl_outcome
	cmp #OUT_WIN
	bne LeaveLoss
	bra LeaveGo
LeaveLoss:
	jsr RestoreSnap
	.accu 8
LeaveGo:
	stz battle_end
	lda #5
	sta battle
	stz battle_time
	rts

Compose:
	.accu 8
	.index 8
	lda #$00
	sta.l btl_dirty
	jsr BlankBars
	.accu 8
	lda.l btl_mode
	cmp #MODE_HOLD
	beq ComposeFoe
	cmp #MODE_RESULT
	beq ComposeFoe
	cmp #MODE_IDLE
	beq ComposeFoe
	cmp #MODE_MELT
	beq ComposeFoe
	cmp #MODE_ENEMY
	beq ComposeFoe
	cmp #MODE_ALLY
	beq ComposeFoe
	jsr DrawCmds
	.accu 8
	bra ComposeSide
ComposeFoe:
	jsr DrawFoe
	.accu 8
ComposeSide:
	lda.l btl_mode
	cmp #MODE_SKILL
	beq ComposeList
	cmp #MODE_ITEM
	beq ComposeList
	cmp #MODE_MAGIC
	beq ComposeList
	cmp #MODE_RESULT
	bne ComposeParty
	jsr ClearNote
	.accu 8
ComposeParty:
	jsr DrawParty
	.accu 8
	jsr DrawNoteLine
	.accu 8
	lda.l btl_mode
	cmp #MODE_RESULT
	bne ComposeDirty
	jsr DrawBanner
	.accu 8
	bra ComposeDirty
ComposeList:
	jsr DrawList
	.accu 8
	jsr DrawNoteLine
	.accu 8
	bra ComposeDirty
ComposeDirty:
	jsr ExpandTiles
	.accu 8
	lda #1
	sta.l btl_dirty
	rts

BlankBars:
	.accu 8
	.index 8
	ldx #$00
	lda #$20
BlankLeft:
	sta.l btl_left,x
	inx
	cpx #66
	bne BlankLeft
	ldx #$00
BlankRight:
	sta.l btl_right,x
	inx
	cpx #102
	bne BlankRight
	rts

DrawCmds:
	.accu 8
	.index 8
	ldx #$00
CmdLoop:
	phx
	txa
	ldx #$00
	jsr OpenLine
	.accu 8
	plx
	lda.l btl_mode
	cmp #MODE_RESULT
	beq CmdText
	txa
	cmp.l btl_cmd
	bne CmdText
	lda #$3e
	ldy #$01
	sta [line_c],y
CmdText:
	phx
	txa
	asl a
	tax
	rep #$20
	.accu 16
	lda.l CmdWords,x
	sta src_c
	sep #$20
	.accu 8
	lda #:CmdFight
	sta src_c+2
	jsr LoadStr
	.accu 8
	lda #2
	sta $0096
	lda #7
	sta $0097
	jsr Blit
	.accu 8
	plx
	inx
	cpx #$04
	bne CmdLoop
	rts

; The left window lists each distinct living enemy species (up to 6 rows) across
; 11 interior tiles. When more than one of a species is alive, its count is drawn
; at the far right (column 10). The command window is the same height and sits
; inset one tile on each side, so the enemy window's outer borders stay visible.
DrawFoe:
	.accu 8
	.index 8
	lda.l wood_count
	bne FoeStart
	rts
FoeStart:
	sta $64
	stz $60
	stz $61
FoeSlot:
	ldx $61
	cpx $64
	bcc FoeCheckHp
	rts
FoeCheckHp:
	lda.l wood_hp,x
	beq FoeNext
	lda.l wood_id,x
	beq FoeNext
	sta $62
	; Skip if this species already appeared in an earlier living slot.
	ldx #$00
FoeSeen:
	cpx $61
	bcs FoeCountStart
	lda.l wood_hp,x
	beq FoeSeenNext
	lda.l wood_id,x
	cmp $62
	beq FoeNext
FoeSeenNext:
	inx
	bra FoeSeen
FoeCountStart:
	stz $63
	ldx $61
FoeCount:
	cpx $64
	bcs FoeEmit
	lda.l wood_hp,x
	beq FoeCountNext
	lda.l wood_id,x
	cmp $62
	bne FoeCountNext
	inc $63
FoeCountNext:
	inx
	bra FoeCount
FoeEmit:
	lda $60
	cmp #6
	bcs FoeDone
	ldx #$00
	jsr OpenLine
	.accu 8
	lda $62
	jsl WoodSpeciesName
	sta src_c+2
	jsr LoadStr
	.accu 8
	stz $0096
	lda #11
	ldx $63
	cpx #2
	bcc FoeSoloLen
	lda #10
FoeSoloLen:
	sta $0097
	jsr Blit
	.accu 8
	lda $63
	cmp #2
	bcc FoeRowInc
	clc
	adc #$30
	ldy #10
	sta [line_c],y
FoeRowInc:
	inc $60
FoeNext:
	inc $61
	jmp FoeSlot
FoeDone:
	rts

DrawParty:
	.accu 8
	.index 8
	ldx #$00
PartyLoop:
	lda.l active_ids,x
	cmp #$ff
	bne PartyOccupied
	jmp PartyDone
PartyOccupied:
	phx
	txa
	ldx #$01
	jsr OpenLine
	.accu 8
	plx
	lda #$20
	ldy #$00
	sta [line_c],y
PartyName:
	phx
	lda.l active_ids,x
	asl a
	tax
	rep #$20
	.accu 16
	lda.l PartyNames,x
	sta src_c
	sep #$20
	.accu 8
	lda #:NameKael
	sta src_c+2
	jsr LoadStr
	.accu 8
	lda #1
	sta $0096
	lda #6
	sta $0097
	jsr Blit
	.accu 8
	plx
	jsr TintName
	.accu 8
	lda.l btl_mode
	cmp #MODE_RESULT
	bne PartyShowHp
	lda.l btl_outcome
	cmp #OUT_WIN
	bne PartyShowHp
	; Leave one tile after a six-letter name.
	ldy #8
	lda #'L'
	sta [line_c],y
	iny
	lda #'v'
	sta [line_c],y
	lda #10
	sta $96
	lda.l victory_step
	cmp #2
	bne PartyShowLevel
	lda.l VictoryBits,x
	and.l victory_pending
	beq PartyShowLevel
	ldy #0
	lda #'>'
	sta [line_c],y
	lda.l victory_level,x
	inc a
	bra PartyPrintLevel
PartyShowLevel:
	lda.l victory_level,x
PartyPrintLevel:
	jsr Print2
	bra PartyDrawGauge
PartyShowHp:
	phx
	txa
	asl a
	tax
	lda #8
	sta $0096
	lda.l btl_hp,x
	jsr Print3
	.accu 8
	plx
PartyDrawGauge:
	jsr DrawGauge
	.accu 8
	inx
	cpx #$04
	beq PartyDone
	jmp PartyLoop
PartyDone:
	rts

DrawList:
	.accu 8
	.index 8
	ldx #$00
ListDraw:
	lda.l btl_n
	sta $0098
	cpx $0098
	bcs ListDrawDone
	phx
	txa
	ldx #$01
	jsr OpenLine
	.accu 8
	plx
	lda #$20
	ldy #$00
	sta [line_c],y
	txa
	cmp.l btl_row
	bne ListBody
	lda #$3e
	ldy #$00
	sta [line_c],y
ListBody:
	phx
	jsr DrawKind
	.accu 8
	plx
	inx
	bra ListDraw
ListDrawDone:
	rts

DrawKind:
	.accu 8
	.index 8
	lda.l btl_kinds,x
	cmp #ACT_SKILL
	bne KindNotSkill
	jmp KindSkill
KindNotSkill:
	cmp #ACT_DEFEND
	bne KindNotDefend
	jmp KindDefend
KindNotDefend:
	cmp #ACT_DAWN
	bne KindNotDawn
	jmp KindDawn
KindNotDawn:
	cmp #ACT_TIDE
	bne KindNotTide
	jmp KindTide
KindNotTide:
	cmp #ACT_DRAGON
	bne KindNotWyrm
	jmp KindWyrm
KindNotWyrm:
	cmp #ACT_GEM
	bne KindNotGem
	jmp KindGem
KindNotGem:
	cmp #ACT_ITEM
	bne KindNotItem
	jmp KindItem
KindNotItem:
	rep #$20
	.accu 16
	lda #NameEmpty
	sta src_c
	sep #$20
	.accu 8
	lda #:NameEmpty
	sta src_c+2
	jsr LoadStr
	.accu 8
	lda #1
	sta $0096
	lda #16
	sta $0097
	jmp Blit

KindSkill:
	.accu 8
	.index 8
	jsr ActingHero
	asl a
	tax
	rep #$20
	.accu 16
	lda.l SkillNames,x
	sta src_c
	sep #$20
	.accu 8
	lda #:NameHearth
	sta src_c+2
	jsr LoadStr
	.accu 8
	lda #1
	sta $0096
	lda #13
	sta $0097
	jsr Blit
	.accu 8
	lda.l btl_actor
	tax
	lda #15
	sta $0096
	jsr ActorSkillMp
	jmp Print2

KindDefend:
	.accu 8
	rep #$20
	.accu 16
	lda #NameDefend
	sta src_c
	sep #$20
	.accu 8
	lda #:NameDefend
	sta src_c+2
	jsr LoadStr
	.accu 8
	lda #1
	sta $0096
	lda #6
	sta $0097
	jmp Blit

KindDawn:
	.accu 8
	rep #$20
	.accu 16
	lda #NameDawn
	sta src_c
	sep #$20
	.accu 8
	lda #:NameDawn
	sta src_c+2
	jsr ShowCost4
	.accu 8
	rts

KindTide:
	.accu 8
	rep #$20
	.accu 16
	lda #NameTidal
	sta src_c
	sep #$20
	.accu 8
	lda #:NameTidal
	sta src_c+2
	jsr ShowCost4
	.accu 8
	rts

KindWyrm:
	.accu 8
	rep #$20
	.accu 16
	lda #NameWyrm
	sta src_c
	sep #$20
	.accu 8
	lda #:NameWyrm
	sta src_c+2
	jsr LoadStr
	.accu 8
	lda #1
	sta $0096
	lda #10
	sta $0097
	jmp Blit

KindGem:
	.accu 8
	.index 8
	lda.l btl_args,x
	asl a
	tax
	rep #$20
	.accu 16
	lda.l GemNames,x
	sta src_c
	sep #$20
	.accu 8
	lda #:NameEmber
	sta src_c+2
	jsr ShowCost4
	.accu 8
	rts

KindItem:
	.accu 8
	.index 8
	lda.l btl_args,x
	pha
	asl a
	tax
	rep #$20
	.accu 16
	lda.l ItemNames,x
	sta src_c
	sep #$20
	.accu 8
	lda #:NamePotion
	sta src_c+2
	jsr LoadStr
	.accu 8
	lda #1
	sta $0096
	lda #8
	sta $0097
	jsr Blit
	.accu 8
	ldy #14
	lda #$78
	sta [line_c],y
	pla
	tax
	lda #15
	sta $0096
	lda.l btl_pot,x
	jmp Print2

ShowCost4:
	.accu 8
	jsr LoadStr
	.accu 8
	lda #1
	sta $0096
	lda #13
	sta $0097
	jsr Blit
	.accu 8
	lda #15
	sta $0096
	lda #4
	jmp Print2

DrawNoteLine:
	.accu 8
	.index 8
	lda #5
	ldx #$01
	jsr OpenLine
	.accu 8
	ldy #$00
NoteLine:
	tya
	tax
	lda.l btl_note,x
	sta [line_c],y
	iny
	cpy #17
	bne NoteLine
	rts

; One line across the top of the battlefield. The party panel stays.
DrawBanner:
	.accu 8
	.index 8
	rep #$10
	.index 16
	ldx #$0000
	sep #$10
	.index 8
	ldx #$00
	lda #$20
BannerPad:
	sta.l btl_scratch,x
	inx
	cpx #30
	bne BannerPad
	rep #$20
	.accu 16
	lda #btl_scratch & $FFFF
	sta line_c
	sep #$20
	.accu 8
	lda #$7F
	sta line_c+2
	lda.l btl_outcome
	cmp #OUT_WIN
	beq BannerWin
	cmp #OUT_RUN
	beq BannerRun
	rep #$20
	.accu 16
	lda #MsgFalls
	sta src_c
	sep #$20
	.accu 8
	lda #:MsgFalls
	sta src_c+2
	lda #$00
	sta $0096
	jsr BannerPut
	.accu 8
	jmp BannerPack
BannerRun:
	rep #$20
	.accu 16
	lda #MsgAway
	sta src_c
	sep #$20
	.accu 8
	lda #:MsgAway
	sta src_c+2
	lda #$00
	sta $0096
	jsr BannerPut
	.accu 8
	jmp BannerPack
BannerWin:
	jsr VictoryBanner
BannerPack:
	php
	sep #$30
	.accu 8
	.index 8
	ldy #$00
PackRow:
	phy
	cpy #$01
	beq PackMid
	lda #$ae ; palette 3, priority, menu character-name bit 9, vertical flip
	bra PackAttr
PackMid:
	lda #$2e ; palette 3, priority, menu character-name bit 9
PackAttr:
	sta $009F
	ldx #$00
PackCol:
	phx
	phy
	jsr BannerTile
	.accu 8
	ply
	plx
	sta $008E
	jsr BannerStore
	.accu 8
	inx
	cpx #32
	bne PackCol
	ply
	iny
	cpy #3
	bne PackRow
	plp
	rts

; Copy src_c into the banner line at column $0096.
BannerPut:
	.accu 8
	.index 8
	ldy #$00
BannerPutLoop:
	lda [src_c],y
	beq BannerPutDone
	sta $66
	tya
	clc
	adc $0096
	tax
	lda $66
	sta.l btl_scratch,x
	iny
	bra BannerPutLoop
BannerPutDone:
	rts

; Y is the row, X is the column. The middle row's interior is the line.
BannerTile:
	.accu 8
	.index 8
	cpy #$00
	beq TileTop
	cpy #$02
	beq TileBot
	cpx #$00
	beq TileLeft
	cpx #31
	beq TileRight
	dex
	lda.l btl_scratch,x
	tax
	lda.l MenuGlyph,x
	bne TileHave
	lda #MENU_FILL
TileHave:
	rts
; The top row is the squarer bottom edge, flipped so that edge faces up.
; The bottom row is the rounder top edge, flipped so the curve faces down.
TileTop:
	cpx #$00
	beq TileSquL
	cpx #31
	beq TileSquR
	lda #MENU_B
	rts
TileSquL:
	lda #MENU_BL
	rts
TileSquR:
	lda #MENU_BR
	rts
TileBot:
	cpx #$00
	beq TileRoundL
	cpx #31
	beq TileRoundR
	lda #MENU_T
	rts
TileRoundL:
	lda #MENU_TL
	rts
TileRoundR:
	lda #MENU_TR
	rts
TileLeft:
	lda #MENU_L
	rts
TileRight:
	lda #MENU_R
	rts

BannerStore:
	.accu 8
	.index 8
	lda $009F
	sta $008F
	rep #$20
	.accu 16
	tya
	and #$00ff
	asl a
	asl a
	asl a
	asl a
	asl a
	asl a
	sta $0084
	txa
	and #$00ff
	asl a
	clc
	adc $0084
	clc
	adc #btl_banner & $FFFF
	sta $0087
	sep #$20
	.accu 8
	lda #$7F
	sta $0089
	lda $008E
	sta [$0087]
	rep #$20
	.accu 16
	inc $0087
	sep #$20
	.accu 8
	lda $008F
	sta [$0087]
	rts

BannerDma:
	php
	rep #$20
	.accu 16
	lda #btl_banner & $FFFF
	sta $4302
	lda #BTL_BG2_MAP
	sta $2116
	lda #192
	sta $4305
	sep #$20
	.accu 8
	lda #$7F ; btl_banner is stored in bank $7F
	sta $4304
	lda #$01
	sta $4300
	lda #$18
	sta $4301
	lda #$80
	sta $2115
	lda #$01
	sta $420b
	plp
	rts

; A is the row. X is 0 for the command window and 1 for the party window.
OpenLine:
	.accu 8
	.index 8
	stz $009B
	sta $009A
	stz $009D
	stx $009C
	rep #$20
	.accu 16
	lda $009C
	bne OpenRight
	lda $009A
	asl a
	clc
	adc $009A
	sta $009C
	lda $009A
	asl a
	asl a
	asl a
	clc
	adc $009C
	clc
	adc #btl_left & $FFFF
	bra OpenStore
OpenRight:
	lda $009A
	asl a
	asl a
	asl a
	asl a
	clc
	adc $009A
	clc
	adc #btl_right & $FFFF
OpenStore:
	sta line_c
	sep #$20
	.accu 8
	lda #$7F
	sta line_c+2
	rts

LoadStr:
	.accu 8
	.index 8
	ldx #$00
	lda #$20
LoadPad:
	sta.l btl_scratch,x
	inx
	cpx #18
	bne LoadPad
	ldy #$00
LoadCopy:
	lda [src_c],y
	beq LoadDone
	sta $0088
	tya
	tax
	lda $0088
	sta.l btl_scratch,x
	iny
	cpy #18
	bne LoadCopy
LoadDone:
	rts

Blit:
	.accu 8
	.index 8
	ldx #$00
BlitLoop:
	cpx $0097
	bcs BlitDone
	lda.l btl_scratch,x
	sta $0098
	txa
	clc
	adc $0096
	tay
	lda $0098
	sta [line_c],y
	inx
	bra BlitLoop
BlitDone:
	rts

Print3:
	.accu 8
	.index 8
	sta $0098
	stz $0099
PrintHundred:
	lda $0098
	cmp #100
	bcc PrintTen
	sec
	sbc #100
	sta $0098
	inc $0099
	bra PrintHundred
PrintTen:
	stz $009A
PrintTenLoop:
	lda $0098
	cmp #10
	bcc PrintOnes
	sec
	sbc #10
	sta $0098
	inc $009A
	bra PrintTenLoop
PrintOnes:
	ldy $0096
	lda $0099
	jsr PutLead
	.accu 8
	iny
	lda $0099
	bne PrintTenRaw
	lda $009A
	jsr PutLead
	.accu 8
	bra PrintOne
PrintTenRaw:
	lda $009A
	jsr PutRaw
	.accu 8
PrintOne:
	iny
	lda $0098
	jmp PutRaw

Print2:
	.accu 8
	.index 8
	sta $0098
	stz $009A
Print2Loop:
	lda $0098
	cmp #10
	bcc Print2Out
	sec
	sbc #10
	sta $0098
	inc $009A
	bra Print2Loop
Print2Out:
	ldy $0096
	lda $009A
	jsr PutLead
	.accu 8
	iny
	lda $0098
	jmp PutRaw

PutLead:
	.accu 8
	bne PutRaw
	lda #$20
	sta [line_c],y
	rts

PutRaw:
	.accu 8
	clc
	adc #$30
	sta [line_c],y
	rts

; A cell-by-cell upload does not finish before the picture turns back on, so the
; last menu row never reaches VRAM. Compose already built the words. Vblank
; only starts the DMA.
BattlePaint:
	php
	sep #$30
	.accu 8
	.index 8
	lda #$80
	sta $2115
	ldy #$00
DmaRow:
	phy
	jsr DmaLeft
	.accu 8
	ply
	phy
	jsr DmaRight
	.accu 8
	ply
	iny
	cpy #$06
	bne DmaRow
	jsr PopFrame
	.accu 8
	lda.l btl_mode
	cmp #MODE_RESULT
	bne PaintClear
	jsr BannerDma
	.accu 8
PaintClear:
	lda #$00
	sta.l btl_dirty
	plp
	rtl

; Command window: same 64px height as the menu. Its left edge is one tile
; in from the enemy window, and its right edge stops one tile short of the
; enemy window's right border. Closing it puts the top and bottom back.
PopFrame:
	php
	sep #$30
	.accu 8
	.index 8
	lda.l btl_mode
	cmp #MODE_HOLD
	beq PopShut
	cmp #MODE_RESULT
	beq PopShut
	cmp #MODE_IDLE
	beq PopShut
	cmp #MODE_MELT
	beq PopShut
	cmp #MODE_ENEMY
	beq PopShut
	cmp #MODE_ALLY
	beq PopShut
	lda #20
	sta $60
	lda #1
	jsr PopCol
	.accu 8
	lda #MENU_TL
	jsr PopTile
	.accu 8
	ldy #9
PopTop:
	lda #MENU_T
	jsr PopTile
	.accu 8
	dey
	bne PopTop
	lda #MENU_TR
	jsr PopTile
	.accu 8
	lda #21
	sta $60
PopSide:
	lda #1
	jsr PopCol
	.accu 8
	lda #MENU_L
	jsr PopTile
	.accu 8
	lda #11
	jsr PopCol
	.accu 8
	lda #MENU_R
	jsr PopTile
	.accu 8
	inc $60
	lda $60
	cmp #27
	bcc PopSide
	lda #1
	jsr PopCol
	.accu 8
	lda #MENU_BL
	jsr PopTile
	.accu 8
	ldy #9
PopBot:
	lda #MENU_B
	jsr PopTile
	.accu 8
	dey
	bne PopBot
	lda #MENU_BR
	jsr PopTile
	.accu 8
	bra PopExit
PopShut:
	lda #20
	sta $60
	lda #1
	jsr PopCol
	.accu 8
	ldy #11
PopFixTop:
	lda #MENU_T
	jsr PopTile
	.accu 8
	dey
	bne PopFixTop
	lda #27
	sta $60
	lda #1
	jsr PopCol
	.accu 8
	ldy #11
PopFixBot:
	lda #MENU_B
	jsr PopTile
	.accu 8
	dey
	bne PopFixBot
PopExit:
	plp
	rts

PopCol:
	.accu 8
	.index 8
	sta $61
	rep #$20
	.accu 16
	lda $60
	and #$00ff
	asl a
	asl a
	asl a
	asl a
	asl a
	sta $62
	lda $61
	and #$00ff
	clc
	adc $62
	clc
	adc #BTL_BG2_MAP
	sta $2116
	sep #$20
	.accu 8
	rts

PopTile:
	.accu 8
	.index 8
	sta $2118
	lda $60
	sec
	sbc #BTL_BG2_MENU_FIRST_ROW
	asl a
	asl a
	ora #$22
	sta $2119
	rts

DmaLeft:
	.accu 8
	.index 8
	rep #$20
	.accu 16
	jsr TileRow
	.accu 16
	sta $4302
	jsr MapRow
	.accu 16
	clc
	adc #BTL_BG2_MAP+1
	sta $2116
	sep #$20
	.accu 8
	lda #22
	jsr DmaGo
	.accu 8
	rts

DmaRight:
	.accu 8
	.index 8
	rep #$20
	.accu 16
	jsr TileRow
	.accu 16
	clc
	adc #22
	sta $4302
	jsr MapRow
	.accu 16
	clc
	adc #BTL_BG2_MAP+$0E
	sta $2116
	sep #$20
	.accu 8
	lda #34
	jsr DmaGo
	.accu 8
	rts

DmaGo:
	.accu 8
	sta $4305
	stz $4306
	lda #$7F
	sta $4304
	lda #$01
	sta $4300
	lda #$18
	sta $4301
	lda #$01
	sta $420b
	rts

TileRow:
	.accu 16
	.index 8
	tya
	and #$00ff
	sta $0084
	asl a
	asl a
	asl a
	sta $0086
	asl a
	asl a
	asl a
	sec
	sbc $0086
	clc
	adc #btl_tiles & $FFFF
	rts

MapRow:
	.accu 16
	.index 8
	tya
	and #$00ff
	clc
	adc #21
	asl a
	asl a
	asl a
	asl a
	asl a
	rts

; Turn the two ASCII windows into tilemap words. Row r is 11 command words
; followed by 17 party words. The attribute is that row's blue palette.
ExpandTiles:
	php
	sep #$30
	.accu 8
	.index 8
	ldy #$00
ExpRow:
	phy
	tya
	inc a
	asl a
	asl a
	ora #$20
	sta $009F
	rep #$20
	.accu 16
	jsr TileRow
	.accu 16
	sta $0084
	sep #$20
	.accu 8
	lda #$7F
	sta $0086
	rep #$20
	.accu 16
	tya
	and #$00ff
	sta $008A
	asl a
	clc
	adc $008A
	sta $008C
	lda $008A
	asl a
	asl a
	asl a
	clc
	adc $008C
	clc
	adc #btl_left & $FFFF
	sta $0087
	sep #$20
	.accu 8
	lda #$7F
	sta $0089
	lda #11
	jsr ExpStrip
	.accu 8
	rep #$20
	.accu 16
	lda $0084
	clc
	adc #22
	sta $0084
	tya
	and #$00ff
	sta $008A
	asl a
	asl a
	asl a
	asl a
	clc
	adc $008A
	clc
	adc #btl_right & $FFFF
	sta $0087
	sep #$20
	.accu 8
	lda #$7F
	sta $0089
	lda #17
	jsr ExpStrip
	.accu 8
	ply
	iny
	cpy #$06
	bne ExpRow
	plp
	rts

ExpStrip:
	.accu 8
	.index 8
	sta $008A
	sty $008D
	stz $008C
ExpCell:
	ldy $008C
	lda [$0087],y
	sta $66
	and #$7F
	cmp #1
	bcc ExpLook
	cmp #27
	bcs ExpLook
	dec a
	clc
	adc #GAUGE_LO
	sta $008E
	lda $009F
	sta $008F
	lda $008E
	bra ExpTile
ExpLook:
	tax
	lda $66
	bpl ExpWhite
	lda.l YellowGlyph,x
	bne ExpAttr
	lda #MENU_FILL
	bra ExpAttr
ExpWhite:
	lda.l MenuGlyph,x
	bne ExpAttr
	lda #MENU_FILL
ExpAttr:
	sta $008E
	lda $009F
	sta $008F
	lda $008E
ExpTile:
	pha
	lda $008C
	asl a
	tay
	pla
	sta [$0084],y
	iny
	lda $008F
	ora #$02
	sta [$0084],y
	inc $008C
	lda $008C
	cmp $008A
	bcc ExpCell
	ldy $008D
	rts

; Remember each hero's last confirmed battle choices for this play session.
; SRAM keeps the same bytes across a diary load. A missing mark leaves Fight.
PrefBoot:
	.accu 8
	.index 8
	ldx #0
	lda #0
PrefClear:
	sta.l btl_pref,x
	inx
	cpx #BTL_PREF_BYTES
	bne PrefClear
	lda.l BTL_PREF_MARK
	cmp #BTL_PREF_MAGIC
	bne PrefBootDone
	ldx #0
PrefLoad:
	lda.l BTL_PREF_SRAM,x
	sta.l btl_pref,x
	inx
	cpx #BTL_PREF_BYTES
	bne PrefLoad
PrefBootDone:
	rts

PrefIndex:
	.accu 8
	.index 8
	jsr ActingHero
	cmp #BTL_PREF_HEROES
	bcc PrefIndexOk
	lda #0
PrefIndexOk:
	sta $96
	asl a
	clc
	adc $96
	asl a
	tax
	rts

PrefRestoreCmd:
	.accu 8
	.index 8
	jsr PrefIndex
	lda.l btl_pref,x
	cmp #4
	bcc PrefCmdOk
	lda #0
PrefCmdOk:
	sta.l btl_cmd
	rts

; A is the byte offset inside this hero's record.
PrefRestoreRow:
	.accu 8
	.index 8
	sta $97
	jsr PrefIndex
	txa
	clc
	adc $97
	tax
	lda.l btl_pref,x
	cmp.l btl_n
	bcc PrefRowOk
	lda #0
PrefRowOk:
	sta.l btl_row
	rts

PrefRestoreEnemy:
	.accu 8
	.index 8
	jsr PrefIndex
	lda.l btl_pref+4,x
	cmp.l wood_count
	bcs PrefEnemyDone
	tax
	lda.l wood_hp,x
	beq PrefEnemyDone
	txa
	sta.l wood_cursor
PrefEnemyDone:
	rts

PrefRestoreAlly:
	.accu 8
	.index 8
	jsr PrefIndex
	lda.l btl_pref+5,x
	cmp #4
	bcs PrefAllyDone
	tax
	jsr ActorAlive
	.accu 8
	bcc PrefAllyDone
	txa
	sta.l btl_row
PrefAllyDone:
	rts

PrefRemember:
	.accu 8
	.index 8
	jsr PrefIndex
	lda.l btl_cmd
	sta.l btl_pref,x
	cmp #0
	beq PrefRememberEnemy
	cmp #3
	beq PrefRememberItem
	lda.l btl_pend
	cmp #ACT_DEFEND
	bne PrefRememberKeep
	lda.l btl_row
	bra PrefRememberList
PrefRememberKeep:
	lda.l btl_keep
PrefRememberList:
	sta $97
	lda.l btl_cmd
	cmp #1
	bne PrefRememberSkill
	lda $97
	sta.l btl_pref+2,x
	bra PrefRememberTarget
PrefRememberSkill:
	lda $97
	sta.l btl_pref+1,x
	lda.l btl_pend
	cmp #ACT_SKILL
	bne PrefRememberTarget
	lda.l btl_actor
	phx
	tax
	lda.l active_ids,x
	tax
	lda.l SkillKind,x
	plx
	cmp #2
	bne PrefRememberTarget
	lda.l btl_row
	sta.l btl_pref+5,x
	bra PrefRememberWrite
PrefRememberItem:
	lda.l btl_keep
	sta.l btl_pref+3,x
	lda.l btl_row
	sta.l btl_pref+5,x
	bra PrefRememberWrite
PrefRememberEnemy:
	lda.l btl_pend
	cmp #ACT_DEFEND
	beq PrefRememberWrite
PrefRememberTarget:
	lda.l btl_pend
	cmp #ACT_ITEM
	beq PrefRememberWrite
	lda.l wood_cursor
	sta.l btl_pref+4,x
PrefRememberWrite:
	ldx #0
PrefSave:
	lda.l btl_pref,x
	sta.l BTL_PREF_SRAM,x
	inx
	cpx #BTL_PREF_BYTES
	bne PrefSave
	lda #BTL_PREF_MAGIC
	sta.l BTL_PREF_MARK
	rts
