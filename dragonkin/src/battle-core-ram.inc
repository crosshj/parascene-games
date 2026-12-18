.define active_ids $7F0877 ; four permanent hero IDs in battle order
.define btl_hp $7F0200
.define btl_mp $7F0208
.define btl_pot $7F020C
.define btl_herb $7F020D
.define btl_ether $7F020E
.define btl_gold $7F0210
.define btl_actor $7F0223
.define btl_enemy $7F022A
.define btl_arg $7F0234
.define btl_rng $7F04FC
.define btl_victim $7F0506
.define btl_dmg $7F050B
.define btl_dcrit $7F050E

; Persistent personal progression. HP/MP retain their existing addresses.
.define btl_level $7F0700
.define btl_exp $7F0704
.define btl_maxhp $7F070C
.define btl_maxmp $7F0714
.define btl_attack $7F0718
.define btl_weapon $7F071C
.define btl_armor $7F0720
; Core call arguments and results, never display or input state.
.define core_result $7F0724
.define core_equipment $7F0725
.define core_slot $7F0726
.define core_grant $7F0728
.define core_attack $7F072A
.define core_defense $7F072C
.define core_needed $7F072E
.define core_rewarded $7F0730
.define core_oldlevel $7F0731
.define core_oldexp $7F0735
.define core_levels $7F073D
.define core_enemydef $7F0741
.define core_crowns $7F0742
.define core_snapshot $7F0780
.define btl_atb $7F04D0
.define btl_qwho $7F04DA
.define btl_qact $7F04E2
.define btl_qarg $7F04EA
.define btl_qtgt $7F04F2
.define btl_qhead $7F04FA
.define btl_qtail $7F04FB
.define btl_busy $7F04FF
; 0 charging, 1 ready, 2 queued, 3 executing.
.define btl_phase $7F0501
.define btl_action $7F0513
