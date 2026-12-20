; The Song Before Dawn. v2 saves carry stable hero IDs independently of
; battle slots. Never use the party position as a bond index.
.define VERSE_LIO 1
.define VERSE_ELDER 2
.define VERSE_LYRA 4
.define VERSES_ALL 7
.define VERSE_RETURN 8
.define SONG_KEEPERS 16
.define SONG_VILLAGE 32
.define song_page $7F0838

; V1 diaries predate recruitment. Preserve their original party and rewards.
LegacyCampaignInit:
	.accu 8
	.index 16
	lda #0
	ldx #bonds+HERO_COUNT-1-song_flags
CampaignClear:
	sta.l song_flags,x
	dex
	bpl CampaignClear
	ldx #3
CampaignParty:
	lda.l OpeningParty,x
	sta.l active_ids,x
	dex
	bpl CampaignParty
	lda #(1 << HERO_KAEL)+(1 << HERO_LYRA)+(1 << HERO_THERON)+(1 << HERO_MIRA)
	sta.l roster_mask
	jsr ReserveInit
	lda.l festival_flags
	and #FEST_MENDED
	beq CampaignDone
LegacyBram:
	lda.l roster_mask
	ora #(1 << HERO_BRAM)
	sta.l roster_mask
CampaignDone:
	rts
OpeningParty: .db HERO_KAEL, HERO_LYRA, HERO_THERON, HERO_MIRA

; Each page is a list of null-terminated lines followed by an empty line.
; The offset table keeps the renderer independent of the story text.
.define PAGE_LOCKED 0
.define PAGE_START 1
.define PAGE_ELDER 2
.define PAGE_LYRA 3
.define PAGE_HINT 4
.define PAGE_RETURN 5
.define PAGE_READY 6
.define PAGE_CHOICE 7
.define PAGE_KEEPERS 8
.define PAGE_VILLAGE 9
.define PAGE_FULL 10
.define PAGE_SEARCH 11
.define PAGE_MISSING 12

SongMeet:
	.accu 8
	.index 8
	lda.l festival_flags
	and #FEST_MENDED
	bne SongAvailable
	StorySpeak LanternHint
SongAvailable:
	.accu 8
	lda.l song_flags
	and #SONG_KEEPERS+SONG_VILLAGE
	beq SongIncomplete
	StorySpeak SongFinished
SongIncomplete:
	.accu 8
	cpx #4
	bne SongVerse
	jmp SongLio
SongVerse:
	lda.l song_flags
	and #VERSE_LIO
	bne SongCollect
	StorySpeak SongFindLio
SongCollect:
	.accu 8
	cpx #5
	beq SongElderCheck
	StorySpeak SongYardHint
SongElderCheck:
	.accu 8
	; Lyra joins before combat. Only the post-victory verse unlocks the elder.
	lda.l song_flags
	and #VERSE_LYRA
	bne SongElder
	StorySpeak SongYardHint
SongElder:
	.accu 8
	lda.l song_flags
	ora #VERSE_ELDER
	sta.l song_flags
	lda.l roster_mask
	and #(1 << HERO_MIRA)
	bne ElderRepeat
	lda #HERO_MIRA
	jsr JoinHero
	StorySpeak ElderMeeting
ElderRepeat:
	.accu 8
	StorySpeak ElderAgain
SongLio:
	.accu 8
	lda.l song_flags
	beq SongBegin
	and #$3f
	cmp #VERSES_ALL
	bcc LioSearching
	StorySpeak LioReturn
LioSearching:
	.accu 8
	StorySpeak LioSearch
SongBegin:
	.accu 8
	StorySpeak LioFirst
SongJournal:
	.accu 8
	.index 8
	lda.l song_flags
	beq SongHint
	and #$3f
	cmp #VERSES_ALL
	bcc SongSearch
	beq SongReturn
	and #SONG_KEEPERS+SONG_VILLAGE
	bne SongEnding
	bra SongReturn
SongHint:
	lda #PAGE_HINT
	jmp SongOpen
SongSearch:
	lda #PAGE_SEARCH
	jmp SongOpen
SongReturn:
	lda #PAGE_RETURN
	jmp SongOpen
SongEnding:
	and #SONG_KEEPERS
	beq SongShared
	lda #PAGE_KEEPERS
	jmp SongOpen
SongShared:
	lda #PAGE_VILLAGE
SongOpen:
	sta.l song_page
	lda #TOWN_SONG
	ldy #0
	jmp TownOpenDialog

SongInput:
	.accu 8
	.index 8
	lda edge
	ora edge+1
	bpl SongIdle
	jmp TownCancel
SongIdle:
	sec
	rtl

; Hold the page through the call, a rest, and a softer reply.
SongListen:
	.accu 8
	lda.l scene_tick
	inc a
	sta.l scene_tick
	cmp #1
	bne SongCall
	jsl tad_queueCommandOverride_pauseMusicPlaySfx
	bra SongWait
SongCall:
	cmp #3
	bne SongEcho
	lda #SFX_DAWN
	jsl PlayEffect
	bra SongWait
SongEcho:
	cmp #100
	bne SongResume
	lda #SFX_ANSWER
	jsl PlayEffect
	bra SongWait
SongResume:
	cmp #150
	bne SongWait
	jsl tad_queueCommandOverride_unpause
	jmp SceneAdvance
SongWait:
	sec
	rtl
BondPoint:
	lda.l bonds,x
	cmp #255
	beq BondMax
	inc a
	sta.l bonds,x
BondMax:
	rts

SongCompose:
	php
	jsr CampaignJournalCompose
	bcs SongDismiss
	lda.l song_flags
	and #SONG_KEEPERS+SONG_VILLAGE
	beq SongOldTitle
	TownText 4, 5, TowerTitle
	bra SongBody
SongOldTitle:
	TownText 4, 6, SongTitle
SongBody:
	lda.l song_page
	asl a
	rep #$20
	.accu 16
	and #$00ff
	tax
	lda.l SongPages,x
	tay
	ldx #8*32+4
	sep #$20
	.accu 8
	jsr DialogueLines
	lda.l song_page
	cmp #PAGE_SEARCH
	bne SongDismiss
	lda.l song_flags
	and #VERSE_ELDER
	bne SongCheckLyra
	TownText 12, 4, SongWell
SongCheckLyra:
	lda.l song_flags
	and #VERSE_LYRA
	bne SongDismiss
	TownText 15, 4, SongYard
SongDismiss:
	TownText 21, 4, TownOkay
	plp
	rtl
; A8, X16 destination cell, Y16 string offset relative to TownTextStart.
DialogueLines:
	phx
	jsr TownCopyText
	iny
	tyx
	lda.l TownTextStart,x
	plx
	cmp #0
	beq DialogueDone
	rep #$20
	.accu 16
	txa
	clc
	adc #64
	tax
	sep #$20
	.accu 8
	bra DialogueLines
DialogueDone:
	rts

SongTitle: .db "THE SONG BEFORE DAWN", 0
SongWell: .db "ELDER BY THE OLD WELL", 0
SongYard: .db "LYRA ON THE NORTH PLATEAU", 0
TowerTitle: .db "AN ANSWER IN THE HILLS",0
SongPages:
	.dw SongLockedText-TownTextStart, SongStartText-TownTextStart
	.dw SongElderText-TownTextStart, SongLyraText-TownTextStart
	.dw SongHintText-TownTextStart, SongReturnText-TownTextStart
	.dw SongReadyText-TownTextStart, SongChoiceText-TownTextStart
	.dw SongKeepersText-TownTextStart, SongVillageText-TownTextStart
	.dw SongFullText-TownTextStart, SongSearchText-TownTextStart
	.dw SongMissingText-TownTextStart
SongLockedText:
	.db "THE LANTERNS ARE DARK.",0,"BRAM NEEDS HELP BY THE",0,"JOB BOARD.",0,0
SongStartText:
	.db "LIO",0,"GRAN SANG THIS WHEN THE",0,"ROADS WERE CLOSED.",0,"I FORGOT TWO VERSES.",0,"ASK LYRA AND THE ELDER.",0,"CHECK YOUR JOURNAL.",0,0
SongElderText:
	.db "ELDER",0,"BEFORE THE SANCTUARY,",0,"WE SANG A PROMISE.",0,"CHILD OR STRANGER,",0,"THERE IS ROOM FOR YOU",0,"BESIDE OUR FIRE.",0,0
SongLyraText:
	.db "LYRA",0,"MY SISTER SANG THAT.",0,"I USED TO LAUGH AT HER.",0,"ONE WINTER ON THE ROAD",0,"I SANG IT EVERY NIGHT.",0,"IT BROUGHT ME HOME.",0,0
SongHintText:
	.db "THE LANTERNS ARE LIT.",0,"FIND LIO IN THE SQUARE",0,"SOUTH OF THE JOB BOARD.",0,0
SongReturnText:
	.db "BOTH VERSES FOUND.",0,"RETURN TO LIO IN THE",0,"VILLAGE SQUARE.",0,0
SongReadyText:
	.db "LIO",0,"NOW I REMEMBER THE END!",0,"WHO SHOULD LEARN IT?",0,"OPEN YOUR JOURNAL",0,"TO DECIDE.",0,0
SongChoiceText:
	.db "LIO KNOWS BOTH VERSES.",0,"WHO CARRIES THE SONG?",0,0
SongKeepersText:
	.db "THE KEEPERS LEARNED IT.",0
	.db "A MELODY ANSWERED FROM",0,"THE OLD WATCHTOWER.",0,"INVESTIGATE THE TOWER",0,"IN THE NORTHEAST FOREST.",0,0
SongVillageText:
	.db "THE WHOLE VILLAGE SANG.",0
	.db "A MELODY ANSWERED FROM",0,"THE OLD WATCHTOWER.",0,"INVESTIGATE THE TOWER",0,"IN THE NORTHEAST FOREST.",0,0
SongFullText:
	.db "MAKE ROOM FOR 90G.",0,"CHOOSE AGAIN LATER.",0,0
SongSearchText:
	.db "FIND THE LOST VERSES",0,0
SongMissingText:
	.db "FIND LYRA FIRST.",0,0

; Append campaign details after the base menu has composed the text buffer.
CampaignPanel:
	php
	sep #$30
	.accu 8
	.index 8
	lda.l field_ui
	cmp #4
	beq CampaignStatus
	cmp #5
	bne CampaignPanelDone
	lda.l roster_mask
	and #(1 << HERO_BRAM)
	beq CampaignPanelDone
	TownText 19, 4, CampaignReserve
	lda.l reserve_id
	ldx #19*32+14
	jsr FormationName
	bra CampaignPanelDone
CampaignStatus:
	TownText 23, 3, CampaignBond
	sep #$10
	.index 8
	lda.l ui_ally
	tax
	lda.l active_ids,x
	cmp #HERO_COUNT
	bcs CampaignPanelDone
	tax
	UiAt 23, 14
	rep #$20
	.accu 16
	lda.l bonds,x
	and #$ff
	jsl TownDiaryNumber
CampaignPanelDone:
	plp
	rtl
CampaignReserve: .db "Reserve", 0
CampaignBond: .db "Bond", 0
