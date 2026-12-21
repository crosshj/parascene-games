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
; Legacy festival bit $20 is ignored and preserved in diaries.
.define FEST_FRAME 4
.define ENCOUNTER_PLATEAU_WOLF 3
.define WOLF_BEATEN 64
.define WOLF_DONE 128
.define scripted_fight $7F083E ; Boss encounter index when scripted_encounter is 2
.define scripted_encounter $7F083F
.define FEST_MENDED 16
.define festival_flags $7F084F
.define chest_stock $7F0850 ; six 16-bit item totals
.define fridge_stock $7F085C
.define cabinet_stock $7F0868
; v2 appends campaign data without moving the v1 payload.
.define song_flags $7F0874
.define roster_mask $7F0875
.define bonds $7F087B ; one byte per permanent character ID
; One reserve for the five playable heroes. Keep its record with its ID.
.define reserve_id $7F0887
.define reserve_hp $7F0888
.define reserve_mp $7F088A
.define reserve_level $7F088B
.define reserve_exp $7F088C
.define reserve_maxhp $7F088E
.define reserve_maxmp $7F0890
.define reserve_attack $7F0891
.define reserve_weapon $7F0892
.define reserve_armor $7F0893
.define gear_stock $7F0894
.define GEAR_COUNT 15
.define TOWN_STATE_BYTES gear_stock+GEAR_COUNT-town_day
; Transient. Recount occupied slots when reading a diary.
.define party_count $7F09E4
.define scene_action $7F09E5
.define scene_next $7F09E6
.define scene_actor $7F09E9
.define scene_loaded $7F09EA
.define scene_facing $7F09EB
.define scene_step $7F09EC
.define speech_gfx $7F09ED
.define scene_exit $7F09EE
.define scene_tick $7F09E8
.define gear_item $7F09E0
.define gear_kind $7F09E1
.define gear_note $7F09E2
.define gear_old $7F09E3
.define field_oam $7F0C00 ; 512-byte low + 32-byte high OAM shadow buffer
.define field_oam_hi $7F0E00
.define field_oam_ready $7F0E20
.define sign_dwell $7F0E21 ; frames held facing (closed) or off (open) a map sign
.define sign_hold $7F0E22 ; minimum visible frames before an open sign can fade
.define sign_y $7F0E23 ; latched popup Y while a sign is dissolving
.define title_has_save $7F0E24 ; 1 when at least one valid diary slot exists
.define load_window $7F0E25 ; 13-byte HDMA table for the diary reveal
.define TITLE_CARD_UI 9
.define diary_record $7F0900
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

; Transient forest travel and up to eight enemy slots. Never serialized.
.define BATTLE_MAX_ENEMIES 8
.define wood_steps $7F0E34
.define wood_roll $7F0E35
.define wood_target $7F0E3A
.define wood_cursor $7F0E3B
.define wood_actor $7F0E3C
.define wood_damage $7F0E3D
.define MAP_UI 8
.define chart_page $7F0E3E
.define chart_tick $7F0E3F
.define wood_layout $7F0E40
.define wood_count $7F0E43
.define wood_encounter $7F0E44
.define wood_maskptr $7F0E45
.define wood_refptr $7F0E47
.define wood_row $7F0E49
.define wood_col $7F0E4A
.define wood_cell $7F0E4B
.define wood_bits $7F0E4C
.define wood_maskbyte $7F0E4D
.define wood_mapaddr $7F0E4E
.define wood_species $7F0E50
.define wood_variant $7F0E51
.define wood_srcptr $7F0E52
.define wood_tileidx $7F0E54
.define wood_paloffset $7F0E56
.define wood_width $7F0E58
.define wood_height $7F0E59
.define wood_x $7F0E5A
.define wood_y $7F0E5B
.define wood_slot $7F0E5D
.define wood_show $7F0E5E
.define wood_dirty $7F0E5F
.define wood_draw_slot $7F0E60
.define wood_draw_row $7F0E61
.define wood_palcount $7F0E62
.define wood_type_species $7F0E63 ; 3 bytes: distinct species IDs (1..N) loaded into VRAM
.define wood_type_base $7F0E66    ; 3 bytes: BG2 tile low-byte base ($03..$7F) per type
.define wood_tilebase $7F0E69
.define wood_vram_next $7F0E6A
.define wood_type_idx $7F0E6B
.define wood_curid $7F0E6C
.define wood_enc_off $7F0E6D      ; 2 bytes: wood_encounter * BATTLE_MAX_ENEMY_TYPES
.define wood_tilecnt $7F0E6F      ; 2 bytes: tile count remaining for WoodUploadTiles
.define wood_attr $7F0E71         ; BG2 tilemap high byte ($35/$39/$3d) for active slot
.define wood_id $7F0E72           ; 8 bytes: species ID per slot (0 = empty)
.define wood_hp $7F0E7A           ; 8 bytes: current HP per slot
.define wood_pos_x $7F0E82        ; 8 bytes: 8px grid foot anchor X (0..31)
.define wood_pos_y $7F0E8A        ; 8 bytes: 8px grid foot anchor Y (0..27)
.define wood_fx_slot $7F0E92      ; slot currently using BG2 palette 4 ($FF = none)
.define wood_fx_want $7F0E93      ; desired flash slot for this frame ($FF = none)
.define wood_fx_var $7F0E94       ; desired flash variant (1 = hit, 2 = attack)
.define wood_melt_slot $7F0E95    ; dissolving slot ($FF = none)
.define wood_melt_ticks $7F0E96   ; non-final dissolve countdown (20..0)
.define wood_melt_step $7F0E97    ; last prepared Bayer step (0..3, $FF = none)
.define wood_melt_species $7F0E98 ; species ID (1..N) being dissolved
.define wood_melt_base $7F0E99    ; BG2 tile low-byte base ($03..$7F) for dissolve
.define wood_melt_rebase $7F0E9A  ; 1 if slot tilemap must be re-pointed to scratch base
.define wood_melt_mode $7F0E9B    ; 0 = idle, 1 = 1x1 Bayer stipple, 2 = 8x8 fallback
.define wood_melt_ready $7F0E9C   ; VBlank cmd: 0=none, 1=DMA, 2=DMA+rebase, 3=clear, 4=8x8
.define wood_melt_bytes $7F0E9D   ; 2 bytes: unique_count * 32 for dissolve DMA
.define wood_melt_vram $7F0E9F    ; 2 bytes: destination VRAM word address
.define wood_melt_wait $7F0EA1    ; 1 if final-kill dissolve tracks btl_melt/btl_ash
.define wood_exp $7F0EA2          ; 2 bytes: total EXP from defeated enemies
.define wood_crowns $7F0EA4       ; 2 bytes: total crowns from defeated enemies
; Per-hero battle menu memory: cmd, skill row, magic row, item row, enemy, ally.
.define btl_pref $7F09F0
.define BTL_PREF_HEROES 5
.define BTL_PREF_STRIDE 6
.define BTL_PREF_BYTES 30
.define BTL_PREF_SRAM $701802
.define BTL_PREF_MARK $701820
.define BTL_PREF_MAGIC $5a
.define wood_melt_buf $7F8000     ; 4000 bytes: transient masked 4bpp tiles (up to 125)
