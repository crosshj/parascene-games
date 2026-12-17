; Presentation state only. Persistent game rules remain in battle-core-ram.inc.
.define field_ui $7F0800 ; 0 field, 1 quick, 2 items, 3 target, 4 status, 5 party, 6 commands
.define ui_row $7F0801
.define ui_ally $7F0802
.define ui_item $7F0803
.define ui_reason $7F0804
.define ui_dirty $7F0805
.define ui_toast $7F0806
.define town_dialog $7F0809 ; Current deliberate town interaction
.define farm_selected $7F080A
.define diary_action $7F080B
.define diary_slot $7F080C
.define diary_notice $7F080D
.define town_day $7F0840
.define farm_vegetables $7F0842
.define farm_fruit $7F0843
.define farm_plots $7F0844 ; 0 bare, 1 planted, 2 sprout, 3 ripe
.define town_meals $7F084C
.define town_shipments $7F084D
.define town_quest $7F084E ; 0 available, 1 accepted, 2 completed
; Former padding, zeroed by TownNewGame and included in v1 diary CRC.
.define FEST_WOLF_WON $20
.define FEST_FRAME 4
.define ENCOUNTER_LANTERN_GUARD 1
.define scripted_encounter $7F083F
.define festival_flags $7F084F
.define chest_stock $7F0850 ; six 16-bit item totals
.define fridge_stock $7F085C
.define cabinet_stock $7F0868
.define TOWN_STATE_BYTES cabinet_stock+12-town_day
.define diary_record $7F0880
.define storage_kind $7F080E
.define storage_direction $7F080F
.define diary_continue $7F0829
.define storage_quantity $7F0828
.define TOWN_UI 7
.define rest_phase $7F0807 ; 1 fade out, 2 fade in, 3 visible recovery line
.define rest_tick $7F0808
.define victory_step $7F0810 ; 0 EXP hold, 1 gauges, 2 threshold hold, 3 crowns
.define victory_tick $7F0811
.define victory_pending $7F0813
.define victory_level $7F0814
.define victory_exp $7F0818
.define victory_left $7F0820
.define ui_map $7F1000 ; 32x32 BG2 tilemap
.define ui_text $7F1800 ; 32x28 readable character buffer
