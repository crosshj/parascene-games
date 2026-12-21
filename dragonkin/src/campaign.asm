; Campaign engine and scene director.
; Saved campaign state is a 16-bit story position, 32 decision bits and
; 16 reusable objective bits. Diary v6 stores those eight bytes after the
; v5 payload.
; Live state is contiguous with the staged v5 record, so the existing
; slot copy, CRC and final signature commit cover all eight new bytes.
.define campaign_position diary_record+DIARY_V5_SIZE
.define campaign_decisions campaign_position+2
.define campaign_objectives campaign_position+6
.define director_active $7F09B0
.define director_ptr $7F09B1
.define director_bank $7F09B3
.define director_wait $7F09B4
.define director_timer $7F09B5
.define director_battle $7F09B6
.define route_latch $7F09B7
.define director_choices $7F09B8 ; two (speech, sequence) pairs
.include "campaign.inc"
.include "regions.asm"

CampaignNewGame:
	php
	rep #$20
	.accu 16
	lda #MILESTONE_MORNING
	sta.l campaign_position
	lda #0
	sta.l campaign_decisions
	sta.l campaign_decisions+2
	sta.l campaign_objectives
	jsr CampaignRestore
	plp
	rtl

; DEPRECATED v1-v5 only. Ignore the unchecked tail entirely. The last
; representable event is teaching the song, even on a late-game map.
CampaignMigrateLegacy:
	php
	sep #$30
	.accu 8
	.index 8
	lda #0
	sta.l campaign_decisions
	sta.l campaign_decisions+1
	sta.l campaign_decisions+2
	sta.l campaign_decisions+3
	sta.l campaign_objectives
	sta.l campaign_objectives+1
	lda.l song_flags
	and #SONG_VILLAGE
	beq LegacyScanStart
	lda #1
	sta.l campaign_decisions
	lda.l song_flags
	ora #SONG_KEEPERS
	sta.l song_flags
LegacyScanStart:
	; Older verse saves predate separate wolf combat/completion bits.
	lda.l song_flags
	and #VERSE_LYRA
	beq LegacyScanReady
	lda.l song_flags
	ora #WOLF_BEATEN+WOLF_DONE
	sta.l song_flags
LegacyScanReady:
	ldx #0
LegacyScan:
	lda.l OpeningStages+2,x
	and.l festival_flags
	cmp.l OpeningStages+2,x
	bne LegacyNext
	lda.l OpeningStages+3,x
	and.l song_flags
	cmp.l OpeningStages+3,x
	beq LegacyFound
LegacyNext:
	inx
	inx
	inx
	inx
	bra LegacyScan
LegacyFound:
	rep #$20
	.accu 16
	lda.l OpeningStages,x
	sta.l campaign_position
	cmp #MILESTONE_PARTS
	bne LegacyReady
	lda.l festival_flags
	and #7
	sta.l campaign_objectives
LegacyReady:
	jsr CampaignRestore
	plp
	rtl

CampaignRestore:
	php
	sep #$30
	.accu 8
	.index 8
	lda #0
	sta.l director_active
	sta.l director_wait
	sta.l director_timer
	sta.l director_battle
	sta.l route_latch
	jsr CampaignProject
	plp
	rts

CampaignWolfWon:
	rep #$20
	.accu 16
	lda #MILESTONE_WOLFWON
	jsr CampaignAdvance
	rtl

; A16 new milestone. Local objectives expire only on forward progress.
CampaignAdvance:
	.accu 16
	cmp.l campaign_position
	bcc CampaignKeep
	beq CampaignKeep
	sta.l campaign_position
	lda #0
	sta.l campaign_objectives
CampaignKeep:
	sep #$20
	.accu 8
; The original renderers, collisions and quest handlers consume cached
; flag bytes. Rebuild those from campaign state on transitions and load.
CampaignProject:
	php
	sep #$10
	.index 8
	ldx #0
	rep #$20
	.accu 16
	lda.l campaign_position
	cmp #MILESTONE_MORNING
	bcs ProjectScan
	lda #MILESTONE_MORNING
ProjectScan:
	cmp.l OpeningStages,x
	bcs ProjectFound
	inx
	inx
	inx
	inx
	bra ProjectScan
ProjectFound:
	; ReserveInit already owns Bram's stats. Never reset his formation on load.
	cmp #MILESTONE_ENLISTED
	bcc ProjectDragon
	sep #$20
	.accu 8
	lda.l roster_mask
	ora #(1 << HERO_BRAM)
	sta.l roster_mask
	rep #$20
	.accu 16
	lda.l campaign_position
ProjectDragon:
	cmp #EMBER_WYRM_THRESHOLD
	sep #$20
	.accu 8
	lda #0
	rol a
	sta.l btl_dragon
	lda.l festival_flags
	and #$20 ; retain the unused v1 festival bit
	sta.l festival_flags
	lda.l OpeningStages+2,x
	cmp #FEST_ACCEPTED
	bne ProjectFestival
	ora.l campaign_objectives
ProjectFestival:
	ora.l festival_flags
	sta.l festival_flags
	lda.l OpeningStages+3,x
	sta.l song_flags
	and #SONG_KEEPERS
	beq ProjectDone
	lda.l campaign_decisions
	and #1
	beq ProjectDone
	lda.l song_flags
	eor #SONG_KEEPERS+SONG_VILLAGE
	sta.l song_flags
ProjectDone:
	jsr RegionProject
	plp
	rts

; Carry set when the position has reached the 16-bit milestone in $92.
CampaignReached:
	rep #$20
	.accu 16
	lda.l campaign_position
	cmp $92
	sep #$20
	.accu 8
	rts

; A is the destination map. Carry set when the route is closed.
; A blocked route opens its authored message.
CampaignRouteBlocked:
	.accu 8
	.index 8
	sta $94
	ldx #0
	bra RouteScan
RouteOpen:
	lda #0
	sta.l route_latch
	clc
	rts
RouteNext:
	txa
	clc
	adc #11
	tax
RouteScan:
	lda.l CampaignRoutes,x
	cmp #$ff
	beq RouteOpen
	cmp map_id
	bne RouteNext
	lda.l CampaignRoutes+1,x
	cmp $94
	bne RouteNext
	lda.l CampaignRoutes+4,x
	beq RouteOpen
	rep #$20
	.accu 16
	lda.l CampaignRoutes+2,x
	sta $92
	sep #$20
	.accu 8
	jsr CampaignReached
	bcs RouteOpen
	rep #$20
	.accu 16
	; A guarded exit can launch a scene at one exact pre-unlock milestone.
	lda.l CampaignRoutes+7,x
	beq RouteRefusal
	cmp.l campaign_position
	bne RouteRefusal
	sep #$20
	.accu 8
	jsr RouteBlockedQuiet
	rep #$20
	.accu 16
	lda.l CampaignRoutes+9,x
	jsl DirectorStart
	sec
	rts
RouteRefusal:
	lda.l CampaignRoutes+5,x
	sta $96
	sep #$20
	.accu 8
	lda.l route_latch
	bne RouteBlockedQuiet
	lda #1
	sta.l route_latch
	lda #0
	sta.l scene_action
	rep #$20
	.accu 16
	lda $96
	jsl SceneOpen
	sep #$20
	.accu 8
RouteBlockedQuiet:
	; Step away from the exit so the closed route does not retrigger.
	lda facing
	beq RouteBackUp
	cmp #1
	beq RouteBackDown
	; Step off a horizontal seam as well as north/south exits.
	rep #$20
	.accu 16
	lda player_x+1
	ldy facing
	cpy #2
	bne RouteRight
	sec
	sbc #16
	bra RouteSetX
RouteRight:
	clc
	adc #16
RouteSetX:
	sta player_x+1
	sep #$20
	.accu 8
	sec
	rts
RouteBackUp:
	rep #$20
	.accu 16
	lda player_y+1
	sec
	sbc #16
	sta player_y+1
	sep #$20
	.accu 8
	sec
	rts
RouteBackDown:
	rep #$20
	.accu 16
	lda player_y+1
	clc
	adc #16
	sta player_y+1
	sep #$20
	.accu 8
	sec
	rts

CampaignCheckRoute:
	php
	rep #$10
	.index 16
	phx
	sep #$10
	.index 8
	; The old gate keeps its location, but the town beyond it has fallen.
	lda map_id
	bne CheckRouteTarget
	lda $62
	cmp #STORY_OPEN_MAP
	bne CheckRouteTarget
	rep #$20
	.accu 16
	lda.l campaign_position
	cmp #MILESTONE_KEYCOMPLETE
	sep #$20
	.accu 8
	bcc CheckRouteTarget
	lda #RUINS_MAP
	sta $62
CheckRouteTarget:
	lda $62
	jsr CampaignRouteBlocked
	rep #$10
	.index 16
	plx
	bcs CampaignCheckRouteYes
	plp
	clc
	rtl
CampaignCheckRouteYes:
	plp
	sec
	rtl

; X is the boss-site index. Carry set when that boss may be fought or marked.
CampaignBossAllowed:
	.accu 8
	.index 8
	lda.l BossSiteMap,x
	sta $94
	lda.l BossSiteX,x
	sta $95
	lda.l BossSiteY,x
	sta $98
	ldx #0
BossRuleScan:
	lda.l CampaignBosses,x
	cmp #$ff
	beq BossRuleAllow
	cmp $94
	bne BossRuleNext
	lda.l CampaignBosses+3,x
	beq BossRuleCheck
	lda.l CampaignBosses+1,x
	cmp $95
	bne BossRuleNext
	lda.l CampaignBosses+2,x
	cmp $98
	bne BossRuleNext
	lda.l CampaignBosses+3,x
	cmp #2
	beq BossRuleDeny
BossRuleCheck:
	lda.l CampaignBosses+6,x
	beq BossRuleUntil
	rep #$20
	.accu 16
	lda.l CampaignBosses+4,x
	sta $92
	sep #$20
	.accu 8
	jsr CampaignReached
	bcc BossRuleDeny
BossRuleUntil:
	lda.l CampaignBosses+9,x
	beq BossRuleAllow
	rep #$20
	.accu 16
	lda.l CampaignBosses+7,x
	sta $92
	sep #$20
	.accu 8
	jsr CampaignReached
	bcs BossRuleDeny
BossRuleAllow:
	sec
	rts
BossRuleDeny:
	clc
	rts
BossRuleNext:
	rep #$20
	.accu 16
	txa
	clc
	adc #15
	tax
	sep #$20
	.accu 8
	bra BossRuleScan

CampaignBossGate:
	php
	rep #$10
	.index 16
	phx
	sep #$10
	.index 8
	jsr CampaignBossAllowed
	rep #$10
	.index 16
	plx
	bcs CampaignBossGateYes
	plp
	clc
	rtl
CampaignBossGateYes:
	plp
	sec
	rtl

; Called while returning from battle, before the scripted encounter is cleared.
CampaignBattleReturn:
	sep #$30
	.accu 8
	.index 8
	lda.l scripted_encounter
	cmp #2
	bne CampaignReturnDirector
	lda.l btl_outcome
	cmp #OUT_WIN
	beq BossVictoryBegin
	lda #0
	sta.l director_battle
	rtl
BossVictoryBegin:
	ldx #0
BossVictoryScan:
	lda.l CampaignBosses,x
	cmp #$ff
	beq BossVictoryDone
	cmp map_id
	bne BossVictoryNext
	lda.l CampaignBosses+12,x
	cmp.l scripted_fight
	bne BossVictoryNext
	rep #$20
	.accu 16
	lda.l CampaignBosses+10,x
	beq BossVictoryDone
	sta $92
	lda.l campaign_position
	cmp $92
	bcs BossVictoryDone
	; A scripted encounter may reuse the same enemy before the route opens.
	lda.l campaign_position
	cmp.l CampaignBosses+4,x
	bcc BossVictoryDone
	lda.l CampaignBosses+13,x
	beq BossVictoryDone
	jmp DirectorStart
BossVictoryNext:
	rep #$20
	.accu 16
	txa
	clc
	adc #15
	tax
	sep #$20
	.accu 8
	bra BossVictoryScan
BossVictoryDone:
	sep #$20
	.accu 8
CampaignReturnDirector:
	lda.l director_battle
	beq CampaignReturnDone
	lda #0
	sta.l director_battle
	lda #1
	sta.l director_active
CampaignReturnDone:
	rtl

; Carry set when a campaign interaction handled the button press.
CampaignInteract:
	.accu 8
	.index 8
	jsr RegionInteract
	bcc CheckOpeningInteraction
	rtl
CheckOpeningInteraction:
	jsr TowerFocus
	ldx #0
InteractScan:
	lda.l CampaignInteractions,x
	cmp #$ff
	beq InteractMiss
	cmp map_id
	bne InteractNext
	lda.l CampaignInteractions+1,x
	cmp tile_x
	bne InteractNext
	lda.l CampaignInteractions+2,x
	cmp tile_y
	bne InteractNext
	lda.l CampaignInteractions+5,x
	beq InteractStart
	rep #$20
	.accu 16
	lda.l CampaignInteractions+3,x
	sta $92
	sep #$20
	.accu 8
	lda.l CampaignInteractions+6,x
	beq InteractAtLeast
	rep #$20
	.accu 16
	lda.l campaign_position
	cmp $92
	sep #$20
	.accu 8
	bne InteractNext
	bra InteractStart
InteractAtLeast:
	jsr CampaignReached
	bcc InteractNext
InteractStart:
	rep #$20
	.accu 16
	lda.l CampaignInteractions+7,x
	jsl DirectorStart
	sep #$20
	.accu 8
	sec
	rtl
InteractNext:
	rep #$20
	.accu 16
	txa
	clc
	adc #9
	tax
	sep #$20
	.accu 8
	jmp InteractScan
InteractMiss:
	clc
	rtl

; All scene pointers use the shared sequence bank.
DirectorStart:
	.accu 16
	pha
	lda #0
	sep #$20
	.accu 8
	sta.l scene_action
	rep #$20
	.accu 16
	pla
DirectorContinue:
	.accu 16
	sta.l director_ptr
	sep #$20
	.accu 8
	lda #:Scene_WakeText
	sta.l director_bank
	lda #1
	sta.l director_active
	lda #0
	sta.l director_wait
	sta.l director_timer
	sta.l director_battle
	jsr DirectorStep
	sec
	rtl

DirectorUpdate:
	.accu 8
	.index 8
	lda.l route_latch
	beq DirectorUpdateActive
	lda sign_open
	bne DirectorUpdateActive
	lda #0
	sta.l route_latch
DirectorUpdateActive:
	lda.l director_active
	beq DirectorIdle
	lda battle
	bne DirectorIdle
	lda.l director_battle
	bne DirectorIdle
	lda.l director_wait
	cmp #1
	beq DirectorWaitSpeech
	cmp #2
	beq DirectorWaitTimer
	cmp #3
	bne DirectorReady
	jmp DirectorWalkTick
DirectorReady:
	jsr DirectorStep
	sec
	rtl
DirectorIdle:
	clc
	rtl
DirectorWaitSpeech:
	lda sign_open
	cmp #SPEECH_OPEN
	bcs DirectorIdle
	lda.l scene_actor
	bne DirectorIdle
	lda.l scene_exit
	bne DirectorIdle
	lda #0
	sta.l director_wait
	jsr DirectorStep
	sec
	rtl
DirectorWaitTimer:
	lda.l director_timer
	beq DirectorTimerDone
	dec a
	sta.l director_timer
	sec
	rtl
DirectorTimerDone:
	lda #0
	sta.l director_wait
	jsr DirectorStep
	sec
	rtl

DirectorReadByte:
	lda.l director_ptr
	sta $80
	lda.l director_ptr+1
	sta $81
	lda.l director_bank
	sta $82
	ldy #0
	lda [$80],y
	pha
	rep #$20
	.accu 16
	lda.l director_ptr
	inc a
	sta.l director_ptr
	sep #$20
	.accu 8
	pla
	rts

DirectorReadWord:
	sep #$20
	.accu 8
	jsr DirectorReadByte
	sta $84
	jsr DirectorReadByte
	sta $85
	rep #$20
	.accu 16
	lda $84
	rts

DirectorStep:
	.accu 8
	.index 8
DirectorNext:
	jsr DirectorReadByte
	cmp #23
	bcs DirectorEnd
	cmp #0
	bne DirectorDispatch
DirectorEnd:
	lda #0
	sta.l director_active
	rts
DirectorDispatch:
	asl a
	tax
	jmp (DirectorOps-2,x)
DirectorOps:
	.dw DirectorSay, DirectorSound, DirectorWait, DirectorMilestone
	.dw DirectorChoice, DirectorBattle, DirectorPauseMusic, DirectorResumeMusic
	.dw DirectorFadeOut, DirectorFadeIn, DirectorCard, DirectorDecision
	.dw DirectorGoto, DirectorMove, DirectorCamera, DirectorReward
	.dw DirectorIfDecision, DirectorObjective, DirectorIfObjective, DirectorWalk
	.dw DirectorTravel, DirectorRest

DirectorRest:
	jsl DirectorRestParty
	jmp DirectorNext

; Transfer control to the map loader without returning input to the player.
DirectorTravel:
	jsl FadeToBlack
	jsr DirectorReadByte
	sta map_id
	jsr DirectorCoordinate
	.accu 16
	sta land_px
	sep #$20
	.accu 8
	jsr DirectorCoordinate
	.accu 16
	inc a
	sta land_py
	sep #$20
	.accu 8
	stz facing
	jsl ResetForestTravel
	lda #WARP_FADE
	sta warp_effect
	jsl WarpTransition
	jmp DirectorNext

DirectorSay:
	rep #$20
	.accu 16
	jsr DirectorReadWord
	pha
	sep #$20
	.accu 8
	lda #1
	sta.l director_wait
	rep #$20
	.accu 16
	pla
	jsl SceneOpen
	sep #$20
	.accu 8
	rts

DirectorSound:
	jsr DirectorReadByte
	jsl PlayEffect
	jmp DirectorNext

DirectorWait:
	jsr DirectorReadByte
	sta.l director_timer
	lda #2
	sta.l director_wait
	rts

DirectorMilestone:
	rep #$20
	.accu 16
	jsr DirectorReadWord
	jsr CampaignAdvance
	jmp DirectorNext

DirectorBattle:
	.accu 8
	jsr DirectorReadByte
	sta.l scripted_fight
	lda #2
	sta.l scripted_encounter
	lda #1
	sta.l director_battle
	lda #0
	sta.l director_active
	jsl StartFieldBattleFar
	rts

DirectorPauseMusic:
	jsl tad_queueCommandOverride_pauseMusicPlaySfx
	jmp DirectorNext
DirectorResumeMusic:
	jsl tad_queueCommandOverride_unpause
	jmp DirectorNext

DirectorFadeOut:
	jsl FadeToBlack
	jmp DirectorNext
DirectorFadeIn:
	jsl FadeFromBlack
	jmp DirectorNext

DirectorCard:
	rep #$20
	.accu 16
	jsr DirectorReadWord
	dec a
	sta $84
	sep #$20
	.accu 8
	; Call the authored title card through the stack, then return here.
	phk
	per DirectorCardReturn-1
	lda #:Cards_Prologue
	pha
	rep #$20
	.accu 16
	lda $84
	pha
	sep #$20
	.accu 8
	rtl
DirectorCardReturn:
	jmp DirectorNext

; Bit operands are compiled to a byte offset and mask.
DirectorBit:
	jsr DirectorReadByte
	tax
	jmp DirectorReadByte
DirectorDecision:
	jsr DirectorBit
	ora.l campaign_decisions,x
	sta.l campaign_decisions,x
	jmp DirectorNext
DirectorObjective:
	jsr DirectorBit
	ora.l campaign_objectives,x
	sta.l campaign_objectives,x
	jmp DirectorNext
DirectorIfDecision:
	jsr DirectorBit
	and.l campaign_decisions,x
	bra DirectorBranch
DirectorIfObjective:
	jsr DirectorBit
	and.l campaign_objectives,x
DirectorBranch:
	bne DirectorGoto
	jsr DirectorReadWord
	sep #$20
	.accu 8
	jmp DirectorNext

DirectorGoto:
	rep #$20
	.accu 16
	jsr DirectorReadWord
	sta.l director_ptr
	sep #$20
	.accu 8
	jmp DirectorNext

DirectorCoordinate:
	jsr DirectorReadByte
	rep #$20
	.accu 16
	and #$ff
	asl a
	asl a
	asl a
	asl a
	rts

DirectorMove:
	.accu 8
	stz player_x
	stz player_y
	jsr DirectorCoordinate
	.accu 16
	sta player_x+1
	sep #$20
	.accu 8
	jsr DirectorCoordinate
	.accu 16
	sta player_y+1
	sep #$20
	.accu 8
	jsl SceneRecenter
	jmp DirectorNext

DirectorCamera:
	jsr DirectorCoordinate
	.accu 16
	cmp cam_max_x
	bcc SceneCameraX
	lda cam_max_x
SceneCameraX:
	sta camera_x
	sep #$20
	.accu 8
	jsr DirectorCoordinate
	.accu 16
	cmp cam_max_y
	bcc SceneCameraY
	lda cam_max_y
SceneCameraY:
	sta camera_y
	sep #$20
	.accu 8
	jsl SceneReproject
	jmp DirectorNext

; Choice pages and destinations are fixed when the prompt opens.
; B leaves the milestone unchanged, allowing a later retry.
DirectorChoice:
	ldx #0
ChoiceCopy:
	jsr DirectorReadByte
	sta.l director_choices,x
	inx
	cpx #8
	bne ChoiceCopy
	lda #0
	sta.l ui_row
	lda #SCENE_CHOOSE
	sta.l scene_action
	lda #1
	sta.l director_wait
	jsr ChoiceShow
	rts
ChoiceShow:
	lda.l ui_row
	asl a
	asl a
	tax
	rep #$20
	.accu 16
	lda.l director_choices,x
	jsl SceneOpen
	.accu 8
	rts
DirectorChoosing:
	lda edge+1
	bpl ChoiceMove
	jmp SceneClose
ChoiceMove:
	and #$0c
	beq ChoiceConfirm
	lda.l ui_row
	eor #1
	sta.l ui_row
	jsr ChoiceShow
	sec
	rtl
ChoiceConfirm:
	lda edge
	bmi ChoiceTaken
	sec
	rtl
ChoiceTaken:
	jsr SceneReset
	lda.l ui_row
	asl a
	asl a
	tax
	rep #$20
	.accu 16
	lda.l director_choices+2,x
	jmp DirectorStart

; Reject an overflowing purse before changing any bonds or story bits.
DirectorReward:
	jsr DirectorReadWord
	.accu 16
	clc
	adc.l btl_gold
	bcc RewardFits
	jsr DirectorReadWord
	jsl DirectorContinue
	rts
RewardFits:
	sta.l btl_gold
	jsr DirectorReadWord
	sep #$20
	.accu 8
	jsr DirectorReadByte
	sta $94
	jsr DirectorReadByte
	sta $95
RewardRound:
	ldx $94
	cpx #$ff
	beq RewardParty
	jsr BondPoint
	bra RewardNext
RewardParty:
	ldx #3
RewardEach:
	phx
	lda.l active_ids,x
	cmp #HERO_COUNT
	bcs RewardSkip
	tax
	jsr BondPoint
RewardSkip:
	plx
	dex
	bpl RewardEach
RewardNext:
	dec $95
	bne RewardRound
	jmp DirectorNext

; Carry set when the campaign journal replaced the song journal.
CampaignJournalCompose:
	rep #$30
	.accu 16
	.index 16
	lda.l region_journal
	beq OpeningJournal
	jmp RegionJournal
OpeningJournal:
	sep #$20
	sep #$10
	.accu 8
	.index 8
	ldx #0
JournalScan:
	rep #$20
	.accu 16
	lda.l CampaignJournal,x
	cmp #$ffff
	beq JournalMiss
	sta $92
	lda.l campaign_position
	cmp $92
	bcc JournalNext
	lda.l CampaignJournal+2,x
	cmp.l campaign_position
	bcc JournalNext
	beq JournalNext
	rep #$10
	.index 16
	lda.l CampaignJournal+4,x
	tay
	sep #$20
	.accu 8
	ldx #4*32+4
	; Title occupies the first line; body follows below it.
	phx
	jsr TownCopyText
	plx
	iny
	ldx #8*32+4
	jsr DialogueLines
	sec
	rts
JournalNext:
	rep #$20
	.accu 16
	txa
	clc
	adc #6
	tax
	sep #$20
	.accu 8
	jmp JournalScan
JournalMiss:
	rep #$10
	.index 16
	sep #$20
	.accu 8
	clc
	rts

; Draw campaign objective markers on the chart for the current map.
CampaignChartMarkers:
	.accu 8
	.index 8
	ldx #0
MarkerScan:
	lda.l CampaignMarkers,x
	cmp #$ff
	beq MarkerDone
	sta $94
	rep #$20
	.accu 16
	lda.l CampaignMarkers+1,x
	sta $92
	sep #$20
	.accu 8
	jsr CampaignReached
	bcc MarkerNext
	rep #$20
	.accu 16
	lda.l campaign_position
	cmp.l CampaignMarkers+3,x
	sep #$20
	.accu 8
	bcs MarkerNext
	lda $94
	cmp #16
	beq MarkerVillage
	; Forest markers appear on the forest chart page.
	lda.l chart_page
	beq MarkerNext
	phx
	lda.l CampaignMarkers+5,x
	sta $98
	asl a
	sta $99
	lda $98
	asl a
	asl a
	clc
	adc $99
	adc #28
	sta $2104
	plx
	phx
	lda.l CampaignMarkers+6,x
	jsr MarkerRing
	plx
	bra MarkerNext
MarkerVillage:
	lda.l chart_page
	bne MarkerNext
	phx
	lda.l CampaignMarkers+5,x
	sta $98
	asl a
	clc
	adc $98
	adc #28
	sta $2104
	lda.l CampaignMarkers+6,x
	jsr MarkerRing
	plx
MarkerNext:
	rep #$20
	.accu 16
	txa
	clc
	adc #7
	tax
	sep #$20
	.accu 8
	jmp MarkerScan
MarkerDone:
	rtl

; A is the marker's tile Y. Write the same pulsing ring the chart uses.
MarkerRing:
	sta $98
	asl a
	asl a
	clc
	adc $98
	adc #32
	sta $2104
	stz $2104
	lda #$30
	sta $2104
	rts

.include "tower.asm"
