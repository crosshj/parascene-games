; The diary's existing absolute day is the source of truth. Dates and both
; forecasts are derived from it, so old saves retain their state and weather.
.define calendar_season $7F0B00
.define calendar_date $7F0B01
.define calendar_weather $7F0B03
.define calendar_tomorrow $7F0B04
.define CAL_SPRING 0
.define CAL_SUMMER 1
.define CAL_FALL 2
.define CAL_WINTER 3
.define WEATHER_CLEAR 0
.define WEATHER_RAIN 1
.define WEATHER_STORM 2
.define WEATHER_SNOW 3

CalendarRead:
	.accu 16
	.index 8
	cmp #1
	bcs CalendarAbsolute
	lda #1
CalendarAbsolute:
	dec a
CalendarYear:
	cmp #112
	bcc CalendarWithinYear
	sbc #112
	bra CalendarYear
CalendarWithinYear:
	ldx #0
CalendarSeasonLoop:
	cmp #28
	bcc CalendarWithinSeason
	sbc #28
	inx
	bra CalendarSeasonLoop
CalendarWithinSeason:
	inc a
	sta.l calendar_date
	dec a
	sep #$20
	.accu 8
	pha
	txa
	sta.l calendar_season
	asl a
	asl a
	asl a
	sta $a6
	pla
	and #7
	ora $a6
	tax
	lda.l CalendarWeatherLoop,x
	rts

CalendarToday:
	rep #$20
	.accu 16
	lda.l town_day
	jsr CalendarRead
	sta.l calendar_weather
	rts

FarmPlantingChoice:
	.accu 8
	.index 8
	jsr CalendarToday
	lda.l calendar_season
	cmp #CAL_WINTER
	beq FarmSeasonRefusal
	ldx #TOWN_PLANT_CROP
	lda.l farm_selected
	cmp #FARM_FIRST_TREE
	bcc FarmPlantWeather
	ldx #TOWN_PLANT_TREE
	lda.l calendar_season
	cmp #CAL_SUMMER
	beq FarmSeasonRefusal
FarmPlantWeather:
	lda.l calendar_weather
	cmp #WEATHER_STORM
	bcs FarmWeatherRefusal
	txa
	rts
FarmWeatherRefusal:
	lda #TOWN_PLANT_WEATHER
	rts
FarmSeasonRefusal:
	lda #TOWN_PLANT_SEASON
	rts

; Rain adds one step to garden crops. Storms and winter pause growth.
FarmAdvanceGrowth:
	jsr CalendarToday
	lda.l calendar_season
	cmp #CAL_WINTER
	beq FarmGrowthDone
	lda.l calendar_weather
	cmp #WEATHER_STORM
	bcs FarmGrowthDone
	ldx #FARM_PLOT_COUNT-1
FarmGrowPlot:
	lda.l farm_plots,x
	beq FarmGrowNext
	cmp #3
	bcs FarmGrowNext
	inc a
	sta.l farm_plots,x
	cpx #FARM_FIRST_TREE
	bcs FarmGrowNext
	cmp #3
	bcs FarmGrowNext
	lda.l calendar_weather
	cmp #WEATHER_RAIN
	bne FarmGrowNext
	lda #3
	sta.l farm_plots,x
FarmGrowNext:
	dex
	bpl FarmGrowPlot
FarmGrowthDone:
	rts

.macro CalendarWord args row, column, index, table
	rep #$30
	.accu 16
	.index 16
	lda.l index
	and #$00ff
	asl a
	tax
	lda.l table,x
	tay
	ldx #row*32+column
	sep #$20
	.accu 8
	jsr TownCopyText
.endm

CalendarCompose:
	php
	sep #$10
	.index 8
	rep #$20
	.accu 16
	lda.l town_day
	cmp #$ffff
	beq CalendarForecastRead
	inc a
CalendarForecastRead:
	jsr CalendarRead
	sta.l calendar_tomorrow
	jsr CalendarToday
	TownText 4, 5, CalendarTitle
	CalendarWord 7, 5, calendar_season, CalendarSeasons
	TownText 7, 16, CalendarDay
	StorageNumber 7, 20, calendar_date
	TownText 10, 5, CalendarTodayText
	CalendarWord 10, 16, calendar_weather, CalendarWeatherNames
	TownText 12, 5, CalendarTomorrowText
	CalendarWord 12, 16, calendar_tomorrow, CalendarWeatherNames
	TownText 16, 5, CalendarPlantingText
	CalendarWord 18, 5, calendar_season, CalendarPlantingNames
	TownText 23, 5, TownOkay
	plp
	rtl

CalendarWeatherLoop:
	.db WEATHER_CLEAR, WEATHER_CLEAR, WEATHER_CLEAR, WEATHER_RAIN, WEATHER_CLEAR, WEATHER_STORM, WEATHER_RAIN, WEATHER_CLEAR
	.db WEATHER_CLEAR, WEATHER_RAIN, WEATHER_CLEAR, WEATHER_CLEAR, WEATHER_STORM, WEATHER_CLEAR, WEATHER_CLEAR, WEATHER_CLEAR
	.db WEATHER_CLEAR, WEATHER_RAIN, WEATHER_STORM, WEATHER_CLEAR, WEATHER_RAIN, WEATHER_CLEAR, WEATHER_CLEAR, WEATHER_CLEAR
	.db WEATHER_CLEAR, WEATHER_SNOW, WEATHER_SNOW, WEATHER_CLEAR, WEATHER_SNOW, WEATHER_CLEAR, WEATHER_CLEAR, WEATHER_SNOW
CalendarSeasons:
	.dw CalendarSpring-TownTextStart, CalendarSummer-TownTextStart, CalendarFall-TownTextStart, CalendarWinter-TownTextStart
CalendarWeatherNames:
	.dw CalendarClear-TownTextStart, CalendarRain-TownTextStart, CalendarStorm-TownTextStart, CalendarSnow-TownTextStart
CalendarPlantingNames:
	.dw CalendarSpringPlant-TownTextStart, CalendarSummerPlant-TownTextStart, CalendarFallPlant-TownTextStart, CalendarWinterPlant-TownTextStart
CalendarCropNames:
	.dw CalendarTurnip-TownTextStart, CalendarTomato-TownTextStart, CalendarSquash-TownTextStart, CalendarWinterPlant-TownTextStart
CalendarTitle: .db "FARM CALENDAR", 0
CalendarSpring: .db "SPRING", 0
CalendarSummer: .db "SUMMER", 0
CalendarFall: .db "FALL", 0
CalendarWinter: .db "WINTER", 0
CalendarDay: .db "DAY", 0
CalendarClear: .db "CLEAR", 0
CalendarRain: .db "RAIN", 0
CalendarStorm: .db "STORM", 0
CalendarSnow: .db "SNOW", 0
CalendarTodayText: .db "TODAY", 0
CalendarTomorrowText: .db "TOMORROW", 0
CalendarPlantingText: .db "IN SEASON", 0
CalendarSpringPlant: .db "TURNIPS AND SAPLINGS", 0
CalendarSummerPlant: .db "TOMATOES", 0
CalendarFallPlant: .db "SQUASH AND SAPLINGS", 0
CalendarWinterPlant: .db "NO OUTDOOR PLANTING", 0
CalendarTurnip: .db "SPRING TURNIPS", 0
CalendarTomato: .db "SUMMER TOMATOES", 0
CalendarSquash: .db "FALL SQUASH", 0
FarmWeatherBlocked: .db "TOO STORMY TO PLANT", 0
FarmSeasonBlocked: .db "OUT OF PLANTING SEASON", 0
