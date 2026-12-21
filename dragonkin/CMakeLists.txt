cmake_minimum_required(VERSION 3.21)

project(dragonkin LANGUAGES NONE VERSION 0.1.0
	DESCRIPTION "The Last Dragonkin, a Super Nintendo ROM")

find_package(Python3 COMPONENTS Interpreter REQUIRED)
find_program(WLA_65816 wla-65816
	HINTS "$ENV{HOME}/wla-dx/bin" "$ENV{WLA_DX}/bin")
find_program(WLALINK wlalink
	HINTS "$ENV{HOME}/wla-dx/bin" "$ENV{WLA_DX}/bin")
if(NOT WLA_65816 OR NOT WLALINK)
	message(FATAL_ERROR "The battle ROMs require wla-65816 and wlalink. See docs/development-macos.md.")
endif()

file(GLOB_RECURSE RULE_DATA CONFIGURE_DEPENDS "${CMAKE_CURRENT_SOURCE_DIR}/data/*.json")
set(RULES_INC "${CMAKE_CURRENT_BINARY_DIR}/rules.inc")
add_custom_command(OUTPUT "${RULES_INC}"
    COMMAND "${Python3_EXECUTABLE}" "${CMAKE_CURRENT_SOURCE_DIR}/tools/pack_rules.py"
        "${CMAKE_CURRENT_SOURCE_DIR}/data" "${RULES_INC}"
    DEPENDS ${RULE_DATA} tools/pack_rules.py
    VERBATIM)

set(HARNESS_ROM "${CMAKE_CURRENT_BINARY_DIR}/battle-harness.sfc")
file(GENERATE OUTPUT "${CMAKE_CURRENT_BINARY_DIR}/battle-harness.link" CONTENT "[objects]\nbattle-harness.o\n")
add_custom_command(
	OUTPUT "${HARNESS_ROM}"
	COMMAND "${WLA_65816}" -I "${CMAKE_CURRENT_SOURCE_DIR}/src" -I "${CMAKE_CURRENT_BINARY_DIR}" -o battle-harness.o
		"${CMAKE_CURRENT_SOURCE_DIR}/tests/fixtures/battle/harness.asm"
	COMMAND "${WLALINK}" battle-harness.link "${HARNESS_ROM}"
	DEPENDS "${RULES_INC}" tests/fixtures/battle/harness.asm src/battle-core.asm src/battle-core-ram.inc
	VERBATIM)
add_custom_target(battle-harness DEPENDS "${HARNESS_ROM}")

# The Node assertions read the results of running each fixture ROM in snes9x.
function(add_battle_test_target target)
	add_custom_target(${target}
		COMMAND "${CMAKE_COMMAND}" -E env
			"DRAGONKIN_HARNESS_ROM=${HARNESS_ROM}" "PYTHON=${Python3_EXECUTABLE}"
			node --test --test-concurrency=1 ${ARGN}
                "${CMAKE_CURRENT_SOURCE_DIR}/tests/battle/battle-core.test.mjs"
                "${CMAKE_CURRENT_SOURCE_DIR}/tests/battle/data.test.mjs"
		DEPENDS battle-harness
		USES_TERMINAL
		VERBATIM)
endfunction()
add_battle_test_target(check-battle-core)
add_battle_test_target(check-core-fight --test-name-pattern=^Fight)
add_battle_test_target(check-core-item --test-name-pattern=^Potion)
add_battle_test_target(check-core-win --test-name-pattern=^Victory)

option(DRAGONKIN_CORE_ONLY "Configure only the battle harness and its tests" OFF)
if(DRAGONKIN_CORE_ONLY)
	return()
endif()

find_program(WLA_SPC700 wla-spc700
	HINTS "$ENV{HOME}/wla-dx/bin" "$ENV{WLA_DX}/bin")
find_program(TAD_COMPILER tad-compiler
	HINTS "$ENV{HOME}/tad/bin" "$ENV{TAD}/bin")
if(NOT WLA_SPC700)
	message(FATAL_ERROR
		"wla-spc700 was not found.\n"
		"  python3 scripts/ci/install_dragonkin_sdk.py --destination \"$ENV{HOME}/wla-dx\"")
endif()
if(NOT TAD_COMPILER)
	message(FATAL_ERROR
		"tad-compiler was not found.\n"
		"  python3 scripts/ci/install_tad.py --destination \"$ENV{HOME}/tad\"")
endif()

set(LOGO_PNG "${CMAKE_CURRENT_SOURCE_DIR}/../runner/screens/parascene.png")
set(TITLE_PNG "${CMAKE_CURRENT_SOURCE_DIR}/screens/title_full_2.png")
set(STACK_PNG "${CMAKE_CURRENT_SOURCE_DIR}/screens/title-stack.png")
set(TOY_PNG "${CMAKE_CURRENT_SOURCE_DIR}/screens/brokentoyz.png")
set(PACK_DIR "${CMAKE_CURRENT_BINARY_DIR}")
set(LOGO_INC "${PACK_DIR}/logo.inc")
set(TOY_INC "${PACK_DIR}/toy.inc")
set(TITLE_INC "${PACK_DIR}/title.inc")
set(SONG_INC "${PACK_DIR}/songid.inc")
set(AUDIO_ASM "${PACK_DIR}/audio.asm")
set(PLAYLIST_JSON "${PACK_DIR}/playlist.json")
set(SFX_PLAYLIST_JSON "${PACK_DIR}/sfx-playlist.json")
set(FIELD_INC "${PACK_DIR}/field-assets.inc")
set(BATTLE_INC "${PACK_DIR}/battle.inc")
set(ROM "${PACK_DIR}/dragonkin.sfc")
set(DEV_ROM "${PACK_DIR}/dragonkin-dev.sfc")
get_filename_component(DISC_DIR "${CMAKE_CURRENT_SOURCE_DIR}/../build" ABSOLUTE)

add_custom_command(
	OUTPUT
		"${LOGO_INC}"
		"${TOY_INC}"
		"${TITLE_INC}"
		"${PACK_DIR}/logo.chr"
		"${PACK_DIR}/logo.map"
		"${PACK_DIR}/logo.pal"
		"${PACK_DIR}/toy.chr"
		"${PACK_DIR}/toy.map"
		"${PACK_DIR}/toy.pal"
		"${PACK_DIR}/toy-expected.png"
		"${PACK_DIR}/title.chr"
		"${PACK_DIR}/title.map"
		"${PACK_DIR}/title.pal"
		"${PACK_DIR}/stack.chr"
		"${PACK_DIR}/stack.map"
		"${PACK_DIR}/stack.pal"
		"${PACK_DIR}/expected.png"
		"${PACK_DIR}/title-expected.png"
		"${PACK_DIR}/stack-expected.png"
		"${PACK_DIR}/cover.png"
		"${PACK_DIR}/prompt.inc"
		"${PACK_DIR}/press.row"
		"${PACK_DIR}/soon.row"
COMMAND "${Python3_EXECUTABLE}" "${CMAKE_CURRENT_SOURCE_DIR}/tools/pack_screens.py"
		"${PACK_DIR}"
	DEPENDS
		"${CMAKE_CURRENT_SOURCE_DIR}/tools/pack_screens.py"
		"${CMAKE_CURRENT_SOURCE_DIR}/tools/pack_logo.py"
		"${CMAKE_CURRENT_SOURCE_DIR}/tools/snes_rom.py"
		"${LOGO_PNG}"
		"${TITLE_PNG}"
		"${STACK_PNG}"
		"${TOY_PNG}"
		"${CMAKE_CURRENT_SOURCE_DIR}/../runner/tools/pack_sprites.py"
	VERBATIM
)

set(FIELD_ATLAS "${CMAKE_CURRENT_SOURCE_DIR}/assets/punyworld-overworld-tileset.png")
add_custom_command(
	OUTPUT
		"${FIELD_INC}"
		"${PACK_DIR}/field.chr"
		"${PACK_DIR}/field.map"
		"${PACK_DIR}/field.pal"
		"${PACK_DIR}/field-assets.json"
		"${PACK_DIR}/field-preview.png"
		"${PACK_DIR}/field-actor.chr"
		"${PACK_DIR}/field-actor.pal"
		"${PACK_DIR}/field-actor-preview.png"
		"${PACK_DIR}/field-anim.chr"
	COMMAND "${Python3_EXECUTABLE}" "${CMAKE_CURRENT_SOURCE_DIR}/tools/pack_field_assets.py"
		"${PACK_DIR}"
	DEPENDS
		"${CMAKE_CURRENT_SOURCE_DIR}/tools/pack_field_assets.py"
		"${CMAKE_CURRENT_SOURCE_DIR}/../runner/tools/pack_sprites.py"
		"${CMAKE_CURRENT_SOURCE_DIR}/tools/pack_logo.py"
		"${FIELD_ATLAS}"
		"${CMAKE_CURRENT_SOURCE_DIR}/assets/puny_example_usage/g1-map.json"
        "${CMAKE_CURRENT_SOURCE_DIR}/tools/tile_sheets.py"
        "${CMAKE_CURRENT_SOURCE_DIR}/assets/tile-objects.json"
		"${CMAKE_CURRENT_SOURCE_DIR}/assets/PUNY_WORLD_v1/Tiled/punyworld-overworld-tiles.tsx"
		"${CMAKE_CURRENT_SOURCE_DIR}/assets/Puny-Characters/Human-Worker-Cyan.png"
	VERBATIM
)

add_custom_command(
	OUTPUT
		"${SONG_INC}"
		"${AUDIO_ASM}"
		"${PLAYLIST_JSON}"
		"${SFX_PLAYLIST_JSON}"
		"${PACK_DIR}/audio.bin"
COMMAND "${Python3_EXECUTABLE}" "${CMAKE_CURRENT_SOURCE_DIR}/tools/pack_music.py"
		"${PACK_DIR}" "${TAD_COMPILER}"
	DEPENDS
		"${CMAKE_CURRENT_SOURCE_DIR}/tools/pack_music.py"
		"${CMAKE_CURRENT_SOURCE_DIR}/audio/boot.mml"
		"${CMAKE_CURRENT_SOURCE_DIR}/audio/alert.mml"
		"${CMAKE_CURRENT_SOURCE_DIR}/audio/effects.txt"
		"${CMAKE_CURRENT_SOURCE_DIR}/audio/battle.mml"
		"${CMAKE_CURRENT_SOURCE_DIR}/audio/fanfare.mml"
		"${CMAKE_CURRENT_SOURCE_DIR}/audio/dragonkin.terrificaudio"
		"${CMAKE_CURRENT_SOURCE_DIR}/src/tad-audio.asm"
	VERBATIM
)

set(AUDIO_HARNESS_ROM "${PACK_DIR}/audio-harness.sfc")
file(GENERATE OUTPUT "${PACK_DIR}/audio-harness.link" CONTENT "[objects]\naudio-harness.o\n")
add_custom_command(
	OUTPUT "${AUDIO_HARNESS_ROM}"
	WORKING_DIRECTORY "${PACK_DIR}"
	COMMAND "${WLA_65816}" -I "${CMAKE_CURRENT_SOURCE_DIR}/src" -I "${PACK_DIR}"
		-o audio-harness.o "${CMAKE_CURRENT_SOURCE_DIR}/src/audio-harness.asm"
	COMMAND "${WLALINK}" audio-harness.link "${AUDIO_HARNESS_ROM}"
	DEPENDS "${AUDIO_ASM}" "${SONG_INC}" "${PLAYLIST_JSON}"
		"${CMAKE_CURRENT_SOURCE_DIR}/src/audio-harness.asm"
		"${CMAKE_CURRENT_SOURCE_DIR}/src/tad-audio.asm"
	VERBATIM)
add_custom_target(audio-harness DEPENDS "${AUDIO_HARNESS_ROM}" "${SFX_PLAYLIST_JSON}")

# Serve the opt-in probe through the existing local server's static file handler.
set(SRAM_PROBE_ROM "${CMAKE_CURRENT_SOURCE_DIR}/../web/sram-audio-probe.sfc")
file(GENERATE OUTPUT "${PACK_DIR}/sram-audio-probe.link" CONTENT "[objects]\nsram-audio-probe.o\n")
add_custom_command(
	OUTPUT "${SRAM_PROBE_ROM}"
	WORKING_DIRECTORY "${PACK_DIR}"
	COMMAND "${WLA_65816}" -D SRAM_PROBE -I "${CMAKE_CURRENT_SOURCE_DIR}/src" -I "${PACK_DIR}"
		-o sram-audio-probe.o "${CMAKE_CURRENT_SOURCE_DIR}/src/audio-harness.asm"
	COMMAND "${WLALINK}" sram-audio-probe.link "${SRAM_PROBE_ROM}"
	DEPENDS "${AUDIO_ASM}" "${SONG_INC}" "${PACK_DIR}/audio.bin"
		"${CMAKE_CURRENT_SOURCE_DIR}/src/audio-harness.asm"
		"${CMAKE_CURRENT_SOURCE_DIR}/src/tad-audio.asm"
	VERBATIM)
add_custom_target(sram-audio-probe DEPENDS "${SRAM_PROBE_ROM}")

set(CARDS_INC "${PACK_DIR}/cards.inc")
add_custom_command(OUTPUT "${CARDS_INC}"
    COMMAND "${Python3_EXECUTABLE}" "${CMAKE_CURRENT_SOURCE_DIR}/tools/pack_cards.py"
        "${CMAKE_CURRENT_SOURCE_DIR}/data/story/cards.json" "${CARDS_INC}"
    DEPENDS tools/pack_cards.py data/story/cards.json
    VERBATIM)

add_custom_command(
    OUTPUT "${PACK_DIR}/atlas.inc"
    COMMAND "${Python3_EXECUTABLE}" "${CMAKE_CURRENT_SOURCE_DIR}/tools/pack_atlas.py" "${PACK_DIR}"
    DEPENDS "${PACK_DIR}/chart-maps.json" tools/pack_atlas.py tools/pack_window.py tools/pack_field_assets.py
    VERBATIM)

file(GLOB FIELD_SUBJECTS CONFIGURE_DEPENDS assets/field-subjects/*.png)
add_custom_command(
    OUTPUT
        "${PACK_DIR}/field-subjects.inc"
        "${PACK_DIR}/dialogue.inc"
        "${PACK_DIR}/campaign.inc"
        "${PACK_DIR}/scenes.inc"
    COMMAND "${Python3_EXECUTABLE}" "${CMAKE_CURRENT_SOURCE_DIR}/tools/pack_story.py"
        "${CMAKE_CURRENT_SOURCE_DIR}/data/story" "${PACK_DIR}"
    DEPENDS "${PACK_DIR}/chart-maps.json" ${FIELD_SUBJECTS} "${PACK_DIR}/story-actor.pal" tools/pack_field_subjects.py
        tools/pack_story.py tools/pack_regions.py tools/pack_rules.py data/battle-formations.json
        data/story/dialogue.json
        data/story/campaign.json
        data/story/regions.json
        data/story/villages.json
        data/story/scenes.json
    VERBATIM)

add_custom_command(
	OUTPUT "${ROM}"
	WORKING_DIRECTORY "${CMAKE_CURRENT_SOURCE_DIR}/.."
	COMMAND "${WLA_65816}" -D STORY_ATLAS -o "${PACK_DIR}/main.o"
		-I "${PACK_DIR}"
		-I "${CMAKE_CURRENT_SOURCE_DIR}/src"
		"${CMAKE_CURRENT_SOURCE_DIR}/src/main.asm"
	COMMAND "${WLALINK}" -v
		"${CMAKE_CURRENT_SOURCE_DIR}/linkfile"
		"${ROM}"
	COMMAND "${Python3_EXECUTABLE}" "${CMAKE_CURRENT_SOURCE_DIR}/tools/snes_rom.py" --fix "${ROM}"
	COMMAND "${Python3_EXECUTABLE}" "${CMAKE_CURRENT_SOURCE_DIR}/tools/check_rom.py"
		"${ROM}" --expect "${PACK_DIR}/expected.png"
		--toy "${PACK_DIR}/toy-expected.png"
		--title "${PACK_DIR}/title-expected.png"
		--field-chr "${PACK_DIR}/story.chr"
		--field-map "${PACK_DIR}/story.pal"
		--field-pal "${PACK_DIR}/story-actor.pal"
		--actor-chr "${PACK_DIR}/story-actor.chr"
		--actor-pal "${PACK_DIR}/story-actor.pal"
	COMMAND "${CMAKE_COMMAND}" -E make_directory "${DISC_DIR}"
	COMMAND "${CMAKE_COMMAND}" -E copy_if_different
		"${ROM}" "${DISC_DIR}/dragonkin.sfc"
	COMMAND "${WLA_65816}" -D STORY_ATLAS -D DEV_FIELD -o "${PACK_DIR}/main-dev.o"
		-I "${PACK_DIR}"
		-I "${CMAKE_CURRENT_SOURCE_DIR}/src"
		"${CMAKE_CURRENT_SOURCE_DIR}/src/main.asm"
	COMMAND "${WLALINK}" -v
		"${CMAKE_CURRENT_SOURCE_DIR}/linkfile-dev"
		"${DEV_ROM}"
	COMMAND "${Python3_EXECUTABLE}" "${CMAKE_CURRENT_SOURCE_DIR}/tools/snes_rom.py" --fix "${DEV_ROM}"
	COMMAND "${Python3_EXECUTABLE}" "${CMAKE_CURRENT_SOURCE_DIR}/tools/check_rom.py"
		"${DEV_ROM}" --expect "${PACK_DIR}/expected.png"
		--toy "${PACK_DIR}/toy-expected.png"
		--title "${PACK_DIR}/title-expected.png"
		--field-chr "${PACK_DIR}/story.chr"
		--field-map "${PACK_DIR}/story.pal"
		--field-pal "${PACK_DIR}/story-actor.pal"
		--actor-chr "${PACK_DIR}/story-actor.chr"
		--actor-pal "${PACK_DIR}/story-actor.pal"
	COMMAND "${CMAKE_COMMAND}" -E copy_if_different
		"${DEV_ROM}" "${DISC_DIR}/dragonkin-dev.sfc"
	DEPENDS "${RULES_INC}" "${CARDS_INC}"
		"${PACK_DIR}/dialogue.inc"
		"${PACK_DIR}/campaign.inc"
		"${PACK_DIR}/scenes.inc"
		"${CMAKE_CURRENT_SOURCE_DIR}/src/campaign.asm"
        src/regions.asm src/staging.asm src/field-subject.asm "${PACK_DIR}/field-subjects.inc"
		"${CMAKE_CURRENT_SOURCE_DIR}/src/tower.asm"
		"${CMAKE_CURRENT_SOURCE_DIR}/src/main.asm"
		"${CMAKE_CURRENT_SOURCE_DIR}/src/battle.asm"
        "${CMAKE_CURRENT_SOURCE_DIR}/src/woodland.asm"
        "${CMAKE_CURRENT_SOURCE_DIR}/src/chart.asm" "${PACK_DIR}/atlas.inc"
		"${CMAKE_CURRENT_SOURCE_DIR}/src/battle-menu.asm"
        "${CMAKE_CURRENT_SOURCE_DIR}/src/field-menu.asm"
        "${CMAKE_CURRENT_SOURCE_DIR}/src/town.asm"
        "${CMAKE_CURRENT_SOURCE_DIR}/src/town-save.asm"
        "${CMAKE_CURRENT_SOURCE_DIR}/src/town-services.asm"
        "${CMAKE_CURRENT_SOURCE_DIR}/src/festival.asm"
        "${CMAKE_CURRENT_SOURCE_DIR}/src/village-song.asm"
        "${CMAKE_CURRENT_SOURCE_DIR}/src/formation.asm"
        "${CMAKE_CURRENT_SOURCE_DIR}/src/scenes.asm"
        "${CMAKE_CURRENT_SOURCE_DIR}/src/field-actors.asm"
        "${CMAKE_CURRENT_SOURCE_DIR}/src/capture-actors.asm"
        "${CMAKE_CURRENT_SOURCE_DIR}/src/plateau-wolf.asm"
        "${CMAKE_CURRENT_SOURCE_DIR}/src/gear.asm"
        "${CMAKE_CURRENT_SOURCE_DIR}/src/town-storage.asm"
        "${CMAKE_CURRENT_SOURCE_DIR}/src/town-calendar.asm"
        "${CMAKE_CURRENT_SOURCE_DIR}/src/field-ui-ram.inc"
        "${CMAKE_CURRENT_SOURCE_DIR}/src/victory.asm"
		"${CMAKE_CURRENT_SOURCE_DIR}/src/battle-core.asm"
		"${CMAKE_CURRENT_SOURCE_DIR}/src/battle-core-ram.inc"
		"${CMAKE_CURRENT_SOURCE_DIR}/src/window.asm"
		"${CMAKE_CURRENT_SOURCE_DIR}/src/capture.asm"
		"${CMAKE_CURRENT_SOURCE_DIR}/linkfile"
		"${CMAKE_CURRENT_SOURCE_DIR}/linkfile-dev"
		"${CMAKE_CURRENT_SOURCE_DIR}/tools/snes_rom.py"
		"${CMAKE_CURRENT_SOURCE_DIR}/tools/check_rom.py"
		"${LOGO_INC}"
		"${TOY_INC}"
		"${TITLE_INC}"
		"${PACK_DIR}/prompt.inc"
		"${SONG_INC}"
		"${AUDIO_ASM}"
		"${FIELD_INC}"
		"${PACK_DIR}/field.chr"
		"${PACK_DIR}/field.map"
		"${PACK_DIR}/field.pal"
		"${PACK_DIR}/field-actor.chr"
		"${PACK_DIR}/field-actor.pal"
		"${PACK_DIR}/field-anim.chr"
		"${PACK_DIR}/story-field.inc"
		"${BATTLE_INC}"
		"${PACK_DIR}/battle-a.chr"
		"${PACK_DIR}/battle-b.chr"
		"${PACK_DIR}/battle.map"
		"${PACK_DIR}/battle.pal"
		"${PACK_DIR}/story.chr"
		"${PACK_DIR}/story.pal"
		"${PACK_DIR}/town.chr"
		"${PACK_DIR}/town.pix"
		"${PACK_DIR}/interior.pix"
		"${PACK_DIR}/town-lit.map"
		"${PACK_DIR}/town.pal"
		"${PACK_DIR}/interior.chr"
		"${PACK_DIR}/interior.pal"
		"${PACK_DIR}/story-elder.chr"
		"${PACK_DIR}/tower-objects.bin"
		"${PACK_DIR}/story-actor.chr"
		"${PACK_DIR}/story-actor.pal"
		"${PACK_DIR}/story-anim.chr"
		"${PACK_DIR}/whirlpool.bin"
		"${PACK_DIR}/window.inc"
		"${PACK_DIR}/window.pal"
		"${PACK_DIR}/logo.chr"
		"${PACK_DIR}/logo.map"
		"${PACK_DIR}/logo.pal"
		"${PACK_DIR}/expected.png"
		"${PACK_DIR}/title-expected.png"
	VERBATIM
)

file(GLOB TOWN_OBJECT_SHEETS CONFIGURE_DEPENDS
    "${CMAKE_CURRENT_SOURCE_DIR}/assets/Puny-Characters/*.png"
)
add_custom_command(
	OUTPUT
		"${PACK_DIR}/chart-maps.json"
		"${PACK_DIR}/story-field.inc"
		"${PACK_DIR}/story.chr"
		"${PACK_DIR}/story.pal"
		"${PACK_DIR}/town.chr"
		"${PACK_DIR}/town.pix"
		"${PACK_DIR}/interior.pix"
		"${PACK_DIR}/town-lit.map"
		"${PACK_DIR}/town.pal"
		"${PACK_DIR}/interior.chr"
		"${PACK_DIR}/interior.pal"
		"${PACK_DIR}/story-elder.chr"
		"${PACK_DIR}/tower-objects.bin"
		"${PACK_DIR}/story-actor.chr"
		"${PACK_DIR}/story-actor.pal"
		"${PACK_DIR}/whirlpool.bin"
		"${PACK_DIR}/story-anim.chr"
		"${PACK_DIR}/window.inc"
		"${PACK_DIR}/window.pal"
		"${PACK_DIR}/party-assets.inc"
	COMMAND "${Python3_EXECUTABLE}" "${CMAKE_CURRENT_SOURCE_DIR}/tools/pack_story_field.py"
		"${PACK_DIR}"
	DEPENDS
		"${CMAKE_CURRENT_SOURCE_DIR}/tools/pack_story_field.py"
		"${CMAKE_CURRENT_SOURCE_DIR}/tools/pack_veyrwood_town.py"
        tools/pack_villages.py
        data/story/villages.json
		"${CMAKE_CURRENT_SOURCE_DIR}/assets/veyrwood-town.json"
		"${CMAKE_CURRENT_SOURCE_DIR}/tools/pack_town_interiors.py"
		"${CMAKE_CURRENT_SOURCE_DIR}/docs/veyrwood-town-plan.png"
		"${CMAKE_CURRENT_SOURCE_DIR}/docs/veyrwood-town-puny.png"
		"${CMAKE_CURRENT_SOURCE_DIR}/assets/garden.png"
		"${CMAKE_CURRENT_SOURCE_DIR}/assets/ff1-town-tiles.png"
		"${CMAKE_CURRENT_SOURCE_DIR}/assets/town-signs.json"
        "${CMAKE_CURRENT_SOURCE_DIR}/assets/farm-tiles.png"
        "${CMAKE_CURRENT_SOURCE_DIR}/assets/veyrwood-farm.json"
        "${CMAKE_CURRENT_SOURCE_DIR}/assets/story-map-edits.json"
        "${CMAKE_CURRENT_SOURCE_DIR}/tools/story_editor_maps.py"
		"${CMAKE_CURRENT_SOURCE_DIR}/assets/tile-objects.json"
        "${CMAKE_CURRENT_SOURCE_DIR}/tools/tile_sheets.py"
        "${CMAKE_CURRENT_SOURCE_DIR}/assets/PUNY_DUNGEON_v1/Tiled/sample-characters.png"
        ${TOWN_OBJECT_SHEETS}
		"${CMAKE_CURRENT_SOURCE_DIR}/tools/pack_window.py"
		"${CMAKE_CURRENT_SOURCE_DIR}/../web/brand/m5x7.ttf"
		"${CMAKE_CURRENT_SOURCE_DIR}/tools/pack_field_assets.py"
		"${CMAKE_CURRENT_SOURCE_DIR}/../runner/tools/pack_sprites.py"
		"${FIELD_ATLAS}"
		"${CMAKE_CURRENT_SOURCE_DIR}/assets/PUNY_DUNGEON_v1/punyworld-dungeon-tileset.png"
		"${CMAKE_CURRENT_SOURCE_DIR}/assets/Puny-Characters/Human-Worker-Cyan.png"
		"${CMAKE_CURRENT_SOURCE_DIR}/assets/Puny-Characters/Warrior-Blue.png"
		"${CMAKE_CURRENT_SOURCE_DIR}/assets/Puny-Characters/Archer-Green.png"
		"${CMAKE_CURRENT_SOURCE_DIR}/assets/Puny-Characters/Mage-Cyan.png"
		"${CMAKE_CURRENT_SOURCE_DIR}/assets/Puny-Characters/Human-Worker-Red.png"
	VERBATIM
)

file(GLOB ENEMY_SPRITES CONFIGURE_DEPENDS "${CMAKE_CURRENT_SOURCE_DIR}/assets/enemies/*.png")
file(GLOB ENEMY_DATA CONFIGURE_DEPENDS "${CMAKE_CURRENT_SOURCE_DIR}/data/enemies/*.json")
add_custom_command(
	OUTPUT
		"${BATTLE_INC}"
		"${PACK_DIR}/battle-a.chr"
		"${PACK_DIR}/battle-b.chr"
		"${PACK_DIR}/battle.map"
		"${PACK_DIR}/battle.pal"
		"${PACK_DIR}/battle-preview.png"
		"${PACK_DIR}/WoodChr.bin"
		"${PACK_DIR}/WoodPal.bin"
		"${PACK_DIR}/WoodMasks.bin"
		"${PACK_DIR}/WoodRefs.bin"
		"${PACK_DIR}/ForestChr.bin"
		"${PACK_DIR}/ForestPal.bin"
		"${PACK_DIR}/VillageChr.bin"
		"${PACK_DIR}/VillagePal.bin"
		"${PACK_DIR}/chart-obj.chr"
	COMMAND "${Python3_EXECUTABLE}" "${CMAKE_CURRENT_SOURCE_DIR}/tools/pack_battle.py"
		"${PACK_DIR}"
	DEPENDS
		${ENEMY_SPRITES}
		${ENEMY_DATA}
		"${CMAKE_CURRENT_SOURCE_DIR}/assets/forest-chart.png"
		"${CMAKE_CURRENT_SOURCE_DIR}/assets/village-chart.png"
		"${CMAKE_CURRENT_SOURCE_DIR}/data/battle-formations.json"
		"${CMAKE_CURRENT_SOURCE_DIR}/tools/pack_battle.py"
		"${CMAKE_CURRENT_SOURCE_DIR}/tools/pack_field_assets.py"
		"${CMAKE_CURRENT_SOURCE_DIR}/screens/battle/forest.png"
		"${CMAKE_CURRENT_SOURCE_DIR}/screens/battle/coast-shore.png"
		"${CMAKE_CURRENT_SOURCE_DIR}/screens/battle/coast-woods.png"
		"${CMAKE_CURRENT_SOURCE_DIR}/screens/battle/coast-jetty.png"
		"${CMAKE_CURRENT_SOURCE_DIR}/screens/battle/briar-trail.png"
		"${CMAKE_CURRENT_SOURCE_DIR}/screens/battle/briar-hollow.png"
		"${CMAKE_CURRENT_SOURCE_DIR}/screens/battle/briar-gate.png"
		"${CMAKE_CURRENT_SOURCE_DIR}/screens/battle/tower-yard.png"
		"${CMAKE_CURRENT_SOURCE_DIR}/screens/battle/tower-archive.png"
		"${CMAKE_CURRENT_SOURCE_DIR}/screens/battle/tower-summit.png"
		"${CMAKE_CURRENT_SOURCE_DIR}/screens/battle/well-chamber.png"
		"${CMAKE_CURRENT_SOURCE_DIR}/screens/battle/well-envoy.png"
		"${CMAKE_CURRENT_SOURCE_DIR}/screens/battle/vault-threshold.png"
		"${CMAKE_CURRENT_SOURCE_DIR}/screens/battle/vault-atrium.png"
		"${CMAKE_CURRENT_SOURCE_DIR}/screens/battle/vault-genesis.png"
		"${CMAKE_CURRENT_SOURCE_DIR}/screens/battle/marches-settlement.png"
		"${CMAKE_CURRENT_SOURCE_DIR}/screens/battle/marches-field.png"
		"${CMAKE_CURRENT_SOURCE_DIR}/screens/battle/marches-city.png"
		"${CMAKE_CURRENT_SOURCE_DIR}/screens/battle/desert-oasis.png"
		"${CMAKE_CURRENT_SOURCE_DIR}/screens/battle/desert-palace.png"
		"${CMAKE_CURRENT_SOURCE_DIR}/screens/battle/desert-road.png"
		"${CMAKE_CURRENT_SOURCE_DIR}/screens/battle/ice-hold.png"
		"${CMAKE_CURRENT_SOURCE_DIR}/screens/battle/ice-lake.png"
		"${CMAKE_CURRENT_SOURCE_DIR}/screens/battle/ice-glacier.png"
		"${CMAKE_CURRENT_SOURCE_DIR}/screens/battle/elarion-crown.png"
		"${CMAKE_CURRENT_SOURCE_DIR}/screens/battle/elarion-market.png"
		"${CMAKE_CURRENT_SOURCE_DIR}/screens/battle/undercity.png"
		"${CMAKE_CURRENT_SOURCE_DIR}/screens/battle/buried-hall.png"
		"${CMAKE_CURRENT_SOURCE_DIR}/screens/battle/buried-vault.png"
		"${CMAKE_CURRENT_SOURCE_DIR}/screens/battle/kharduum-hold.png"
		"${CMAKE_CURRENT_SOURCE_DIR}/screens/battle/kharduum-foundry.png"
		"${CMAKE_CURRENT_SOURCE_DIR}/screens/battle/kharduum-crystal.png"
		"${CMAKE_CURRENT_SOURCE_DIR}/screens/battle/thalassar-harbor.png"
		"${CMAKE_CURRENT_SOURCE_DIR}/screens/battle/thalassar-coral.png"
		"${CMAKE_CURRENT_SOURCE_DIR}/screens/battle/thalassar-abyss.png"
		"${CMAKE_CURRENT_SOURCE_DIR}/screens/battle/aetherion-dock.png"
		"${CMAKE_CURRENT_SOURCE_DIR}/screens/battle/aetherion-gardens.png"
		"${CMAKE_CURRENT_SOURCE_DIR}/screens/battle/aetherion-archive.png"
		"${CMAKE_CURRENT_SOURCE_DIR}/screens/battle/dominion-crucible.png"
		"${CMAKE_CURRENT_SOURCE_DIR}/screens/battle/dominion-archive.png"
		"${CMAKE_CURRENT_SOURCE_DIR}/screens/battle/dominion-silent.png"
		"${CMAKE_CURRENT_SOURCE_DIR}/screens/battle/town-square.png"
	VERBATIM
)
add_custom_target(dragonkin ALL DEPENDS "${ROM}")
