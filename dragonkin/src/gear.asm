; Spare copies only. Worn gear travels with the hero, including in reserve.
.if EQUIPMENT_COUNT != GEAR_COUNT
.fail "Update the diary layout for new equipment IDs"
.endif
GearOffers: .db EQUIP_IRONBOUND_BLADE, EQUIP_TRAILGUARD_MAIL
GearPrices: .dw 60, 45

GearShopOpen:
	.accu 8
	.index 8
	pha
	sec
	sbc #TOWN_WEAPONS
	sta.l gear_kind
	tax
	lda.l GearOffers,x
	sta.l gear_item
	lda #0
	sta.l gear_note
	pla
	jmp TownOpenChoice

GearOpen:
	lda #TOWN_EQUIP
	sta.l town_dialog
	lda #TOWN_UI
	sta.l field_ui
	lda #0
	sta.l gear_kind
	sta.l gear_item
	sta.l gear_note
	jsl FieldMenuCompose
	rtl

GearInput:
	.accu 8
	.index 8
	lda edge+1
	bpl GearAction
	lda.l town_dialog
	cmp #TOWN_EQUIP
	beq GearBack
	jmp TownCancel
GearBack:
	lda #0
	sta.l town_dialog
	lda #6
	sta.l field_ui
	lda #1
	sta.l ui_row
GearRefresh:
	jsl FieldMenuCompose
	rtl
GearAction:
	lda.l town_dialog
	cmp #TOWN_EQUIP
	beq GearChoose
	lda edge
	bpl GearIdle
	lda.l gear_note
	beq GearAsk
	cmp #1
	bne GearDismiss
	lda.l gear_item
	tax
	lda.l gear_stock,x
	cmp #99
	bcs GearFull
	lda.l gear_kind
	asl a
	tax
	rep #$20
	.accu 16
	lda.l btl_gold
	sec
	sbc.l GearPrices,x
	bcc GearPoor
	sta.l btl_gold
	sep #$20
	.accu 8
	lda.l gear_item
	tax
	lda.l gear_stock,x
	inc a
	sta.l gear_stock,x
	lda #2
	bra GearNote
GearPoor:
	sep #$20
	.accu 8
	lda #3
	bra GearNote
GearAsk:
	lda #1
	bra GearNote
GearDismiss:
	lda #0
	bra GearNote
GearFull:
	lda #4
GearNote:
	sta.l gear_note
	jmp GearRefresh
GearIdle:
	rtl

GearChoose:
	lda edge
	bmi GearApply
	and #$30
	bne GearToggleSlot
	lda edge+1
	and #3
	beq GearCycle
GearToggleSlot:
	lda.l gear_kind
	eor #1
	sta.l gear_kind
	lda #0
	bra GearSelect
GearCycle:
	lda edge+1
	and #12
	beq GearIdle
	lda.l gear_item
	tax
GearNext:
	lda edge+1
	and #8
	beq GearForward
	dex
	bpl GearCheck
	ldx #GEAR_COUNT-1
	bra GearCheck
GearForward:
	inx
	cpx #GEAR_COUNT
	bcc GearCheck
	ldx #0
GearCheck:
	cpx #0
	beq GearFound
	lda.l gear_stock,x
	beq GearNext
	lda.l gear_kind
	inc a
	cmp.l EquipmentKind,x
	bne GearNext
GearFound:
	txa
GearSelect:
	sta.l gear_item
	bra GearDismiss
GearApply:
	lda.l gear_old
	beq GearAllowed
	tax
	lda.l gear_stock,x
	cmp #99
	bcs GearFull
GearAllowed:
	lda.l ui_ally
	sta.l btl_actor
	lda.l gear_kind
	sta.l core_slot
	lda.l gear_item
	sta.l core_equipment
	jsl GearApplyFar
	bcs GearExchange
	lda #5
	jmp GearNote
GearExchange:
	lda.l gear_item
	beq GearReturnOld
	tax
	lda.l gear_stock,x
	dec a
	sta.l gear_stock,x
GearReturnOld:
	lda.l gear_old
	beq GearChanged
	tax
	lda.l gear_stock,x
	inc a
	sta.l gear_stock,x
GearChanged:
	lda #0
	sta.l gear_item
	lda #6
	jmp GearNote

.macro GearNumber
	sep #$10
	.index 8
	UiAt \1, \2
	lda.l \4
	tax
	rep #$20
	.accu 16
	lda.l \3,x
	and #$ff
	jsl TownDiaryNumber
.endm

GearCompose:
	php
	sep #$30
	.accu 8
	.index 8
	lda.l town_dialog
	cmp #TOWN_EQUIP
	beq GearHero
	cmp #TOWN_WEAPONS
	bne GearShield
	TownText 4, 4, GearSwordTitle
	bra GearCost
GearShield:
	TownText 4, 4, GearShieldTitle
GearCost:
	TownText 7, 4, GearPrice
	sep #$10
	.index 8
	UiAt 7, 9
	lda.l gear_kind
	asl a
	tax
	rep #$20
	.accu 16
	lda.l GearPrices,x
	jsl TownDiaryNumber
	UiAt 7, 22
	rep #$20
	.accu 16
	lda.l btl_gold
	jsl TownDiaryNumber
	TownText 21, 4, GearBuy
	jmp GearPreview
GearHero:
	TownText 4, 4, GearEquipTitle
	sep #$10
	.index 8
	lda.l ui_ally
	tax
	lda.l active_ids,x
	rep #$10
	.index 16
	ldx #4*32+14
	jsr FormationName
	lda.l gear_kind
	bne GearArmor
	TownText 7, 3, GearWeaponTitle
	bra GearCurrent
GearArmor:
	TownText 7, 3, GearArmorTitle
GearCurrent:
	sep #$10
	.index 8
	UiAt 9, 4
	lda.l ui_ally
	tax
	lda.l gear_kind
	bne GearWornArmor
	lda.l btl_weapon,x
	bra GearWorn
GearWornArmor:
	lda.l btl_armor,x
GearWorn:
	sta.l gear_old
	jsl GearNameFar
	GearNumber 9, 22, EquipmentBonus, gear_old
	TownText 21, 4, GearKeys
	TownText 23, 4, GearConfirm
GearPreview:
	sep #$10
	.index 8
	UiAt 12, 4
	lda.l gear_item
	jsl GearNameFar
	lda.l gear_item
	beq GearFeedback
	TownText 15, 4, GearStats
	GearNumber 15, 9, gear_stock, gear_item
	GearNumber 15, 22, EquipmentBonus, gear_item
GearFeedback:
	sep #$20
	.accu 8
	lda.l gear_note
	beq GearDone
	cmp #1
	bne GearBought
	TownText 18, 4, GearAskText
	bra GearDone
GearBought:
	cmp #2
	bne GearFunds
	TownText 18, 4, GearSuccess
	bra GearDone
GearFunds:
	cmp #3
	bne GearLimit
	TownText 18, 4, TownMoneyNeeded
	bra GearDone
GearLimit:
	cmp #4
	bne GearDenied
	TownText 18, 4, TownNoSpace
	bra GearDone
GearDenied:
	cmp #5
	bne GearUpdated
	TownText 18, 4, GearCannot
	bra GearDone
GearUpdated:
	TownText 18, 4, GearSaved
GearDone:
	plp
	rtl

GearSwordTitle: .db "Weapon shop",0
GearShieldTitle: .db "Armor shop",0
GearPrice: .db "Price       Crowns",0
GearBuy: .db "A Buy         B Leave",0
GearAskText: .db "Buy one? A Yes  B Exit",0
GearSuccess: .db "Purchased. A Continue",0
GearEquipTitle: .db "Equip",0
GearWeaponTitle: .db ">Weapon     Armor",0
GearArmorTitle: .db " Weapon    >Armor",0
GearStats: .db "Spare      Bonus",0
GearKeys: .db "L/R Slot    U/D Item",0
GearConfirm: .db "A Apply     B Back",0
GearCannot: .db "Cannot wear this.",0
GearSaved: .db "Equipment updated.",0
