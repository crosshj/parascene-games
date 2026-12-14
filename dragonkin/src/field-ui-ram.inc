; Presentation state only. Persistent game rules remain in battle-core-ram.inc.
.define field_ui $7F0800 ; 0 field, 1 quick, 2 items, 3 target, 4 status, 5 party, 6 commands
.define ui_row $7F0801
.define ui_ally $7F0802
.define ui_item $7F0803
.define ui_reason $7F0804
.define ui_dirty $7F0805
.define ui_toast $7F0806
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
