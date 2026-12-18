; The six owned item types are stored in item order. Totals represent canonical
; stacks of 99, so putting an item away fills its partial stack first.
.define STORAGE_STACK 99
.define storage_bag_view $7F082A
.define storage_stock_view $7F082C
.define storage_maximum $7F082E
.define storage_used $7F0830
.define storage_limit $7F0832
.define storage_index $7F0834
.define storage_quantity_view $7F0836

StorageObject:
	.accu 8
	.index 8
	ldy #0
	lda tile_y
	cmp #8
	bne StorageFridge
	lda tile_x
	cmp #12
	beq StorageOpen
	iny
	iny
	cmp #3
	beq StorageOpen
	bra StorageMiss
StorageFridge:
	cmp #4
	bne StorageMiss
	lda tile_x
	cmp #12
	bne StorageMiss
	iny
StorageOpen:
	tya
	sta.l storage_kind
	ldy #0
	lda #TOWN_STORAGE_MODE
	jmp TownOpenDialog
StorageMiss:
	clc
	rtl

StorageInput:
	.accu 8
	.index 8
	lda.l town_dialog
	cmp #TOWN_STORAGE_ITEM
	beq StorageItemInput
	lda edge+1
	bmi StorageClose
	and #$0f
	beq StorageChooseMode
	lda.l ui_row
	eor #1
	sta.l ui_row
	jmp StorageRepaint
StorageChooseMode:
	lda edge
	bpl StorageInputDone
	lda.l ui_row
	sta.l storage_direction
	lda #TOWN_STORAGE_ITEM
	sta.l town_dialog
	lda.l storage_kind
	tax
	lda.l StorageMinItem,x
	bra StorageSetItem
StorageClose:
	jmp TownCancel
StorageInputDone:
	rtl
StorageItemInput:
	lda edge+1
	bmi StorageBack
	and #$0c
	bne StorageChangeItem
	lda edge+1
	and #3
	bne StorageChangeQuantity
	lda edge
	bpl StorageInputDone
	jmp StorageApply
StorageBack:
	lda #TOWN_STORAGE_MODE
	sta.l town_dialog
	lda.l storage_direction
	sta.l ui_row
	bra StorageRepaint
StorageChangeItem:
	lda.l storage_kind
	tax
	lda edge+1
	and #$08
	beq StorageNextItem
	lda.l ui_row
	cmp.l StorageMinItem,x
	bne StoragePrevious
	lda.l StorageMaxItem,x
	bra StorageSetItem
StoragePrevious:
	dec a
	bra StorageSetItem
StorageNextItem:
	lda.l ui_row
	cmp.l StorageMaxItem,x
	bcc StorageFollowing
	lda.l StorageMinItem,x
	bra StorageSetItem
StorageFollowing:
	inc a
StorageSetItem:
	sta.l ui_row
	jsr StorageRead
	jsr StorageSetDefaultQuantity
	bra StorageRepaint
StorageChangeQuantity:
	lda edge+1
	and #2
	beq StorageMore
	lda.l storage_quantity
	cmp #2
	bcc StorageInputDone
	dec a
	bra StorageSetQuantity
StorageMore:
	lda.l storage_quantity
	cmp.l storage_maximum
	bcs StorageInputDone
	inc a
StorageSetQuantity:
	sta.l storage_quantity
StorageRepaint:
	jsl FieldMenuCompose
	rtl

StorageApply:
	lda.l storage_quantity
	beq StorageCannotTransfer
	jsr StorageRead
	lda.l storage_quantity
	cmp.l storage_maximum
	beq StorageCanTransfer
	bcc StorageCanTransfer
StorageCannotTransfer:
	rtl
StorageCanTransfer:
	rep #$30
	.accu 16
	.index 16
	and #$00ff
	sta $96
	lda.l storage_index
	tax
	lda.l storage_direction
	and #$00ff
	bne StorageWithdraw
	lda.l chest_stock,x
	clc
	adc $96
	sta.l chest_stock,x
	sep #$20
	.accu 8
	lda [$90]
	sec
	sbc $96
	bra StorageWriteBag
StorageWithdraw:
	lda.l chest_stock,x
	sec
	sbc $96
	sta.l chest_stock,x
	sep #$20
	.accu 8
	lda [$90]
	clc
	adc $96
StorageWriteBag:
	sta [$90]
	sep #$10
	.index 8
	jsr StorageRead
	jsr StorageSetDefaultQuantity
	bra StorageRepaint

StorageSetDefaultQuantity:
	lda.l storage_maximum
	beq StorageQuantityReady
	lda #1
StorageQuantityReady:
	sta.l storage_quantity
	rts

; Prepare a transaction limit without changing inventory. Each full stack
; uses one slot; only the selected item's partial stack can take more units.
StorageRead:
	php
	rep #$30
	.accu 16
	.index 16
	lda.l ui_row
	and #$00ff
	asl a
	tay
	tyx
	lda.l StorageBagAddress,x
	sta $90
	; Set the bank before reading the item byte.
	sep #$20
	.accu 8
	lda #$7f
	sta $92
	lda [$90]
	rep #$20
	.accu 16
	and #$00ff
	sta.l storage_bag_view
	lda.l storage_kind
	and #$00ff
	asl a
	tax
	lda.l StorageLimits,x
	sta.l storage_limit
	lda.l StorageOffsets,x
	tax
	clc
	adc #12
	sta $94
	txa
	sta $96
	tya
	clc
	adc $96
	sta.l storage_index
	stz $98
	stz $9a
StorageCountItem:
	lda.l chest_stock,x
StorageCountFull:
	cmp #STORAGE_STACK
	bcc StoragePartial
	sbc #STORAGE_STACK
	inc $98
	bra StorageCountFull
StoragePartial:
	cmp #0
	beq StorageCountNext
	inc $98
	sta $9c
	txa
	cmp.l storage_index
	bne StorageCountNext
	lda #STORAGE_STACK
	sec
	sbc $9c
	sta $9a
StorageCountNext:
	inx
	inx
	cpx $94
	bcc StorageCountItem
	lda $98
	sta.l storage_used
	lda.l storage_index
	tax
	lda.l chest_stock,x
	sta.l storage_stock_view
	lda.l storage_direction
	and #$00ff
	bne StorageReadWithdrawal
	lda.l storage_limit
	sec
	sbc $98
	tax
	lda $9a
StorageCountSpace:
	cpx #0
	beq StorageCapDeposit
	clc
	adc #STORAGE_STACK
	dex
	bra StorageCountSpace
StorageCapDeposit:
	cmp.l storage_bag_view
	bcc StorageReadDone
	lda.l storage_bag_view
	bra StorageReadDone
StorageReadWithdrawal:
	lda #$ff
	sec
	sbc.l storage_bag_view
	cmp.l storage_stock_view
	bcc StorageReadDone
	lda.l storage_stock_view
StorageReadDone:
	sta.l storage_maximum
	plp
	rts

.macro StorageNumber args row, column, value
	sep #$10
	.index 8
	UiAt row, column
	rep #$20
	.accu 16
	lda.l value
	jsl TownDiaryNumber
	.accu 8
	.index 8
.endm

StorageCompose:
	.accu 8
	.index 8
	php
	lda.l town_dialog
	cmp #TOWN_STORAGE_MODE
	bne StorageComposeRead
	lda.l ui_row
	sta.l storage_direction
	lda.l storage_kind
	tax
	lda.l ui_row
	pha
	lda.l StorageMinItem,x
	sta.l ui_row
	jsr StorageRead
	pla
	sta.l ui_row
	bra StorageComposeTitle
StorageComposeRead:
	jsr StorageRead
StorageComposeTitle:
	rep #$30
	.accu 16
	.index 16
	lda.l storage_kind
	and #$00ff
	asl a
	tax
	lda.l StorageTitles,x
	tay
	ldx #4*32+5
	sep #$20
	.accu 8
	jsr TownCopyText
	TownText 6, 5, StorageCapacityText
	StorageNumber 6, 13, storage_used
	TownText 6, 19, StorageSlash
	StorageNumber 6, 20, storage_limit
	lda.l town_dialog
	cmp #TOWN_STORAGE_ITEM
	beq StorageComposeItem
	TownText 12, 7, StorageDeposit
	TownText 15, 7, StorageWithdrawText
	ldx #12*32+5
	lda.l ui_row
	beq StorageMarkMode
	ldx #15*32+5
StorageMarkMode:
	lda #$3e
	sta.l ui_text,x
	plp
	rtl
StorageComposeItem:
	rep #$30
	.accu 16
	.index 16
	lda.l ui_row
	and #$00ff
	asl a
	tax
	lda.l StorageItemNames,x
	tay
	ldx #9*32+5
	sep #$20
	.accu 8
	jsr TownCopyText
	TownText 11, 5, StorageBagText
	StorageNumber 11, 16, storage_bag_view
	TownText 13, 5, StorageStockText
	StorageNumber 13, 16, storage_stock_view
	lda.l storage_direction
	bne StorageComposeWithdraw
	TownText 16, 5, StorageDeposit
	bra StorageComposeAmount
StorageComposeWithdraw:
	TownText 16, 5, StorageWithdrawText
StorageComposeAmount:
	lda.l storage_quantity
	rep #$20
	.accu 16
	and #$00ff
	sta.l storage_quantity_view
	StorageNumber 16, 16, storage_quantity_view
	TownText 21, 5, StorageHelp
	TownText 23, 5, StorageMoveHelp
	plp
	rtl

StorageTitles: .dw StorageChestName-TownTextStart, StorageFridgeName-TownTextStart, StorageCabinetName-TownTextStart
StorageItemNames:
	.dw StoragePotion-TownTextStart, StorageHerb-TownTextStart, StorageEther-TownTextStart
	.dw StorageVegetables-TownTextStart, StorageFruit-TownTextStart, StorageMeals-TownTextStart
StorageBagAddress:
	.dw btl_pot & $ffff, btl_herb & $ffff, btl_ether & $ffff
	.dw farm_vegetables & $ffff, farm_fruit & $ffff, town_meals & $ffff
StorageOffsets: .dw 0, fridge_stock-chest_stock, cabinet_stock-chest_stock
StorageLimits: .dw 100, 16, 8
StorageMinItem: .db 0, 3, 1
StorageMaxItem: .db 5, 5, 1
StorageChestName: .db "HOUSE CHEST", 0
StorageFridgeName: .db "REFRIGERATOR", 0
StorageCabinetName: .db "HERB CABINET", 0
StorageCapacityText: .db "STACKS", 0
StorageSlash: .db "/", 0
StorageDeposit: .db "DEPOSIT", 0
StorageWithdrawText: .db "WITHDRAW", 0
StoragePotion: .db "POTION", 0
StorageHerb: .db "HERB", 0
StorageEther: .db "ETHER", 0
StorageVegetables: .db "VEGETABLES", 0
StorageFruit: .db "FRUIT", 0
StorageMeals: .db "VEGETABLE STEW", 0
StorageBagText: .db "CARRYING", 0
StorageStockText: .db "STORED", 0
StorageHelp: .db "UP/DOWN: ITEM", 0
StorageMoveHelp: .db "LEFT/RIGHT: AMOUNT", 0
