; Town services and the delivery board.
.define TOWN_SHIPMENT_PAY 5
.define TOWN_INN_PRICE 10
.define TOWN_POTION_PRICE 8
.define TOWN_HERB_PRICE 4
.define TOWN_QUEST_REWARD 20

TownServiceObject:
	.accu 8
	.index 8
	lda map_id
	cmp #STORY_OPEN_MAP
	beq TownExteriorService
	cmp #TOWN_HOME_MAP
	beq TownHouseService
	lda tile_x
	cmp #8
	bne TownServiceMiss
	lda tile_y
	cmp #6
	bne TownServiceMiss
	lda map_id
	tax
	lda.l TownServiceByMap,x
	beq TownServiceMiss
	cmp #TOWN_WEAPONS
	bcc TownSimpleService
	jmp GearShopOpen
TownSimpleService:
	jmp TalkCounter
TownHouseService:
	lda tile_x
	cmp #12
	beq TownCheckStorage
	cmp #3
	beq TownCheckStorage
	cmp #11
	beq TownStove
	cmp #6
	bne TownServiceMiss
	lda tile_y
	cmp #6
	bne TownServiceMiss
	lda #TOWN_EAT
	jmp TownOpenChoice
TownCheckStorage:
	jmp StorageObject
TownStove:
	lda tile_y
	cmp #4
	bne TownServiceMiss
	lda #TOWN_COOK
	jmp TownOpenChoice
TownExteriorService:
	jsr FestivalFind
	bcc TownRegularService
	jmp FestivalInteract
TownRegularService:
	lda tile_x
	cmp #TOWN_SHIP_X
	bne TownBoardCheck
	lda tile_y
	cmp #TOWN_SHIP_Y
	bne TownBoardCheck
	lda #TOWN_SHIPPING
	jmp TownOpenChoice
TownBoardCheck:
	lda tile_x
	cmp #TOWN_BOARD_X
	bne TownServiceMiss
	lda tile_y
	cmp #TOWN_BOARD_Y
	bne TownServiceMiss
	jmp TownReadBoard
TownServiceMiss:
	clc
	rtl

TownServiceAction:
	cmp #TOWN_COOK
	beq TownCook
	cmp #TOWN_EAT
	beq TownEat
	cmp #TOWN_SHIPPING
	bne TownServicePaid
	jmp TownShip
TownServicePaid:
	cmp #TOWN_PAID_REST
	bne TownServiceShop
	jmp TownInnRest
TownServiceShop:
	cmp #TOWN_POTION
	bne TownServiceHerb
	jmp TownBuyPotion
TownServiceHerb:
	jmp TownBuyHerb

TownCook:
	lda.l town_meals
	cmp #$ff
	bne TownCookRoom
	jmp TownServiceFull
TownCookRoom:
	lda.l farm_vegetables
	rep #$20
	.accu 16
	and #$00ff
	clc
	adc.l fridge_stock+6
	cmp #2
	bcc TownCookNeedsFood
	sep #$20
	.accu 8
	ldx #2
TownUseIngredient:
	lda.l farm_vegetables
	beq TownUseFridge
	dec a
	sta.l farm_vegetables
	bra TownIngredientUsed
TownUseFridge:
	rep #$20
	.accu 16
	lda.l fridge_stock+6
	dec a
	sta.l fridge_stock+6
	sep #$20
	.accu 8
TownIngredientUsed:
	dex
	bne TownUseIngredient
	lda.l town_meals
	inc a
	sta.l town_meals
	jmp TownCancel
TownCookNeedsFood:
	sep #$20
	.accu 8
	jmp TownServiceProduce
TownEat:
	lda.l town_meals
	beq TownServiceNoMeal
	rep #$20
	.accu 16
	lda.l btl_hp
	beq TownServiceHealthy
	cmp.l btl_maxhp
	bcs TownServiceHealthy
	clc
	adc #20
	bcs TownMealMax
	cmp.l btl_maxhp
	bcc TownMealApply
TownMealMax:
	lda.l btl_maxhp
TownMealApply:
	sta.l btl_hp
	sep #$20
	.accu 8
	lda.l town_meals
	dec a
	sta.l town_meals
	jmp TownCancel
TownServiceHealthy:
	sep #$20
	.accu 8
	lda #TOWN_FULL_HP
	bra TownServiceNotice
TownServiceNoMeal:
	lda #TOWN_NO_MEAL
	bra TownServiceNotice
TownServiceProduce:
	lda #TOWN_NEED_PRODUCE
	bra TownServiceNotice
TownServiceFull:
	lda #TOWN_NO_CAPACITY
	bra TownServiceNotice
TownServicePoor:
	lda #TOWN_NEED_GOLD
TownServiceNotice:
	pha
	lda.l field_ui
	bne TownMenuNotice
	pla
	cmp #TOWN_NEED_GOLD
	bne CounterCapacity
	Speak CounterPoor
CounterCapacity:
	.accu 8
	Speak CounterFull
TownMenuNotice:
	.accu 8
	pla
	sta.l town_dialog
	lda #1
	sta.l ui_row
	jsl FieldMenuCompose
	rtl

TownShip:
	lda.l town_shipments
	cmp #$ff
	beq TownServiceFull
	lda.l farm_vegetables
	beq TownShipFruit
	dec a
	sta.l farm_vegetables
	bra TownShipQueue
TownShipFruit:
	lda.l farm_fruit
	beq TownServiceProduce
	dec a
	sta.l farm_fruit
TownShipQueue:
	lda.l town_shipments
	inc a
	sta.l town_shipments
	jmp TownCancel

TownPayShipments:
	.accu 16
	lda.l town_shipments
	and #$00ff
	beq TownShipmentPaid
	lda.l btl_gold
	clc
	adc #TOWN_SHIPMENT_PAY
	bcs TownShipmentPaid
	sta.l btl_gold
	sep #$20
	.accu 8
	lda.l town_shipments
	dec a
	sta.l town_shipments
	rep #$20
	.accu 16
	bra TownPayShipments
TownShipmentPaid:
	rts

TownInnRest:
	.accu 8
	lda #TOWN_INN_PRICE
	jsr TownSpendGold
	bcc TownShopPoor
	lda #1
	sta.l rest_phase
	lda #0
	sta.l rest_tick
	rtl
TownBuyPotion:
	lda.l btl_pot
	cmp #$ff
	beq TownShopFull
	lda #TOWN_POTION_PRICE
	jsr TownSpendGold
	bcc TownShopPoor
	lda.l btl_pot
	inc a
	sta.l btl_pot
	jmp TownCancel
TownBuyHerb:
	lda.l btl_herb
	cmp #$ff
	beq TownShopFull
	lda #TOWN_HERB_PRICE
	jsr TownSpendGold
	bcc TownShopPoor
	lda.l btl_herb
	inc a
	sta.l btl_herb
	jmp TownCancel
TownShopPoor:
	jmp TownServicePoor
TownShopFull:
	jmp TownServiceFull

TownSpendGold:
	rep #$20
	.accu 16
	and #$00ff
	sta $90
	lda.l btl_gold
	sec
	sbc $90
	bcc TownSpendDone
	sta.l btl_gold
TownSpendDone:
	sep #$20
	.accu 8
	rts

; Use the field sign window. Reading the job never spends vegetables.
TownReadBoard:
	.accu 8
	lda.l town_quest
	cmp #2
	bcs BoardDone
	lda #1
	sta.l town_quest
	lda.l farm_vegetables
	cmp #2
	bcc BoardNeedsFood
	rep #$20
	.accu 16
	lda #BoardReadyText
	bra BoardShow
BoardNeedsFood:
	rep #$20
	.accu 16
	lda #BoardNeedText
	bra BoardShow
BoardDone:
	rep #$20
	.accu 16
	lda #BoardDoneText
BoardShow:
	sta text_ptr
	sep #$20
	.accu 8
	lda #:BoardReadyText
	sta text_ptr+2
	lda #MENU_TONE_GOLD
	sta.l menu_tone
	stz sign_fade
	lda #JOB_BOARD_OPEN
	sta sign_open
	sec
	rtl

TownBoardInput:
	.accu 8
	lda sign_fade
	bne BoardWalkAway
	lda edge+1
	bmi BoardClose
	lda edge
	bpl BoardWalkAway
	rep #$20
	.accu 16
	lda text_ptr
	cmp #FestivalGuardText
	bne BoardCheckDelivery
	sep #$20
	.accu 8
	lda #ENCOUNTER_LANTERN_GUARD
	sta.l scripted_encounter
	stz battle_time
	stz battle_bg
	lda #BATTLE_SCRIPT_FADE
	sta battle
	lda #SONG_ENCOUNTER
	jsl PlaySongFar
	.accu 8
	bra BoardClose
BoardCheckDelivery:
	.accu 16
	cmp #BoardReadyText
	bne BoardDismiss
	lda.l btl_gold
	clc
	adc #TOWN_QUEST_REWARD
	bcs BoardFull
	sta.l btl_gold
	sep #$20
	.accu 8
	lda.l farm_vegetables
	sec
	sbc #2
	sta.l farm_vegetables
	lda #2
	sta.l town_quest
	rep #$20
	.accu 16
	lda #BoardPaidText
	bra BoardShow
BoardFull:
	lda #BoardFullText
	bra BoardShow
BoardDismiss:
	sep #$20
	.accu 8
BoardClose:
	stz sign_open
	lda #MENU_TONE_BLUE
	sta.l menu_tone
	sec
	rtl
BoardWalkAway:
	clc
	rtl

BoardNeedText: .db "Farm delivery - 20G", 1, "Bring 2 vegetables.", 0
BoardReadyText: .db "2 vegetables for 20G", 1, "A: Deliver   B: Cancel", 0
BoardPaidText: .db "Delivery complete!", 1, "Received 20G.", 0
BoardDoneText: .db "Farm delivery complete.", 1, "No open jobs.", 0
BoardFullText: .db "No room for 20G.", 1, "Keep the vegetables.", 0

TownServiceDetails:
	cmp #TOWN_PLANT_CROP
	bne TownNonCropDetail
	CalendarWord 11, 5, calendar_season, CalendarCropNames
	rts
TownNonCropDetail:
	cmp #TOWN_COOK
	beq TownRecipeDetail
	cmp #TOWN_SHIPPING
	beq TownShippingDetail
	rts
TownRecipeDetail:
	TownText 11, 5, TownRecipeCost
	rts
TownShippingDetail:
	TownText 11, 5, TownShipPay
	rts

TownCookPrompt: .db "COOK VEGETABLE STEW?", 0
TownRecipeCost: .db "NEEDS 2 VEGETABLES", 0
TownEatPrompt: .db "EAT STEW? RESTORES 20 HP", 0
TownBinTitle: .db "SHIPPING BIN", 0
TownShipPrompt: .db "SHIP ONE VEGETABLE OR FRUIT?", 0
TownShipPay: .db "PAYS 5G IN THE MORNING", 0
TownInnTitle: .db "VEYRWOOD INN", 0
TownInnPrompt: .db "REST THE PARTY FOR 10G?", 0
TownPotionTitle: .db "APOTHECARY", 0
TownPotionPrompt: .db "BUY ONE POTION FOR 8G?", 0
TownStoreTitle: .db "GENERAL STORE", 0
TownHerbPrompt: .db "BUY ONE HERB FOR 4G?", 0
TownNoticeTitle: .db "VEYRWOOD", 0
TownProduceNeeded: .db "NOT ENOUGH PRODUCE", 0
TownNoSpace: .db "NO ROOM FOR THIS", 0
TownMoneyNeeded: .db "NOT ENOUGH GOLD", 0
TownMealNeeded: .db "THERE IS NO STEW READY", 0
TownNoInjury: .db "KAEL CANNOT USE A MEAL NOW", 0

; A and B are the explicit purchase decision. These counters need no list.
TalkCounter:
	.accu 8
	.index 8
	sta.l scene_action
	sec
	sbc #TOWN_PAID_REST
	asl a
	tax
	rep #$20
	.accu 16
	lda.l CounterLines,x
	jmp SceneOpen
CounterLines:
	.dw CounterInn, CounterPotion, CounterHerb
CounterInn: .db "INNKEEPER",4," Rest for 10G?",1,"A Stay          B Leave",0,0
CounterPotion: .db "APOTHECARY",4," Potion for 8G?",1,"A Buy           B Leave",0,0
CounterHerb: .db "CLERK",4," One herb for 4G?",1,"A Buy           B Leave",0,0
CounterPoor: .db "KAEL",4," I need more crowns.",0,0
CounterFull: .db "KAEL",4," My bag is full.",0,0
