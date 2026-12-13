-- Mesen --testRunner dragonkin/tools/test_battle.lua dragonkin/build/dragonkin.sfc
-- Deterministic single-wolf encounter. No Lua file access required.
local skipVictory = false -- set true to test a fresh press after the minimum
local n, hits, duration = 0, 0, 0
local function obj(i) return emu.read(i, emu.memType.snesSpriteRam) end
local function ram(i) return emu.read(i, emu.memType.snesDebug) end
local function check(ok, msg)
    if not ok then
        emu.log("Battle frame " .. n .. ": " .. msg)
        emu.stop(1)
    end
end

-- Checksums of the packed digit strip and eight rows of each OBJ atlas.
local function verifyTiles(tile, size, expected)
    local hash = 0
    for i = 0, size-1 do
        local b = emu.read(0xc000 + tile*32 + i, emu.memType.snesVideoRam)
        hash = (hash*257+b)%2147483647
    end
    check(hash==expected, "VRAM tile " .. tile)
end

local function verifyAtlas()
    local party = {1976346980, 1873925499, 1679995326, 1245172125, 223285929, 1792782325, 1291339039, 1935518916}
    local wolf = {0, 717805183, 1952448403, 1859902230, 1326303709, 320979433, 263507833, 0}
    verifyTiles(96, 320, 1869691018)
    for row = 0, 7 do
        verifyTiles(224+row*16, 320, party[row+1])
        verifyTiles(384+row*16, 256, wolf[row+1])
    end
    local marker = {255,255,126,126,60,60,24,24}
    for i = 0, 31 do
        check(emu.read(0xff80 + i, emu.memType.snesVideoRam) == (marker[i-15] or 0), "triangle")
        check(obj(512+i) == (i < 5 and 170 or 0), "OBJ size " .. i)
    end
    for i = 0, 3 do
        check(obj(66+i*4) == (224+i*32)%256 and obj(67+i*4) == (i==0 and 58 or 59), "party " .. i)
    end
end

emu.addEventCallback(function()
    n = n + 1
    if n == 500 then emu.setInput({start=true}, 0)
    elseif n>=506 and n<539 then emu.setInput({down=true},0)
    elseif n==539 then emu.setInput({},0)
    elseif n==948 then emu.write16(0x7f0206,0,emu.memType.snesDebug)
    elseif n>=950 and n<960 then emu.setInput({b=true},0)
    elseif n>=970 and n<1060 then emu.setInput({a=true},0)
    elseif skipVictory and n>=1070 and n<1080 then emu.setInput({b=true},0)
    elseif n==960 or n==1060 or n==1080 then emu.setInput({},0)
    elseif n == 540 then
        emu.write16(0x7e0011, 260, emu.memType.snesDebug)
        emu.write16(0x7e0014, 369, emu.memType.snesDebug)
    elseif n==695 or n==696 then emu.setInput({b=true},0)
    elseif n==697 then emu.setInput({},0)
    elseif n==703 or n==704 then emu.setInput({a=true},0)
    elseif n==705 then emu.setInput({},0)
    elseif n == 849 then
        -- Make the next normal attack lethal to exercise the victory transition.
        emu.write16(0x7f022a, 1, emu.memType.snesDebug)
    elseif n == 689 or n == 699 or n == 859 or n == 869 then emu.setInput({a=true}, 0)
    elseif n == 504 or n == 692 or n == 702 or n == 862 or n == 872 then emu.setInput({}, 0) end
end, emu.eventType.inputPolled)

local white, black = false, false
local cue = 0
-- TAD driver state $82 means playing. Use the game clock to verify the
-- continuous intro and loop, including the unskipped fanfare and return to the field.
local songs, victoryStart = {}, nil
local pose, changes = nil, 0
-- TAD's pending effect and last command sent to the SPC.
local effects, pending, command = {}, nil, nil
emu.addEventCallback(function()
    if n>=510 and ram(0x102)==0x82 then
        if pending then
            check(ram(0x105)~=command and ram(0x105)%32-ram(0x105)%2==6, "missing SPC effect "..pending)
            effects[pending]=true
            pending=nil
        end
        if ram(0x110)~=255 then pending,command=ram(0x110),ram(0x105) end
    end
    if n>=935 and n<=1060 then
        local raised=obj(66)==230
        local offset=raised and 6 or 0
        for i=0,3 do
            if i~=3 or n<948 or n>954 then
                local tile=(224+i*32)%256 + ((i==3 and n>954) and 8 or offset)
                check(obj(66+i*4)==tile, "victory pose "..i)
            end
        end
        if pose~=nil and pose~=raised then changes=changes+1 end
        pose=raised
    end
    if n >= 540 and ram(0x102)==0x82 then
        local song = ram(0x10c)
        if song==4 and not victoryStart then victoryStart=n end
        if song==1 and victoryStart then
            check(changes>=9, "swords stopped moving")
            for _,id in ipairs({0,1,2,3,4,5,6,7,8}) do check(effects[id], "missing effect "..id) end
            if skipVictory then
                check(n>=1070 and n<1100, "late press failed")
            else
                check(n-victoryStart>=300, "fanfare cut short")
            end
            check(songs[5] and songs[4], "missing battle music")
            emu.stop(0)
            return
        end
        if song>=2 then songs[song]=true end
        if n==690 or n==845 then check(song==5, "battle soundtrack restarted") end
    end
    if n>=1300 then emu.stop(2); return end
    if n < 679 or n>979 then return end
    if n == 679 then verifyAtlas() end
    if n == 694 then
        check(obj(80)==76 and obj(81)==91 and obj(82)==252 and obj(83)==57, "wolf marker")
    end
    for i = 0, 15 do
        local col, row = i%4, math.floor(i/4)
        check(obj(i*4)==48+col*16 and obj(i*4+1)==72+row*16, "wolf position")
        check(obj(i*4+2)==128+row*32+col*2 and obj(i*4+3)==obj(3), "wolf tile or palette")
    end
    if obj(3)==57 then white = true end
    local flashing = 0
    for slot = 0, 4 do
        local attr = obj(slot==0 and 3 or 63+slot*4)
        if attr==56 or attr==57 then
            flashing = flashing+1
            check(obj(93)~=240 and ram(0x7f050d)==slot, "flash without damage")
        end
    end
    check(flashing==((obj(93)~=240 and duration<4) and 1 or 0), "single hit flash")
    if ram(0x7f04ff)==4 then
        if obj(3)==63 or cue>0 then
            if cue<16 then
                check(obj(3)==(cue%8<4 and 63 or 61) and (obj(93)==240 or ram(0x7f050d)==0), "attack timing")
                cue = cue+1
            end
            black = true
        end
    end
    if obj(93)~=240 then
        duration = duration + 1
        local value = 0
        for i = 84, 92, 4 do
            if obj(i+1)~=240 then
                check(obj(i+3)==56 and obj(i+2)>=96 and obj(i+2)<=105, "digit")
                value = value*10 + obj(i+2)-96
            end
        end
        local target = ram(0x7f050d)
        check(value>0 and value==ram(0x7f050b), "damage changed")
        if target==0 then
            if duration==1 then
                local actor = ram(0x7f04ff)
                check(obj(66+actor*4)==(224+actor*32+4)%256, "damage before strike")
            end
            check(obj(93)==96 and obj(92)==(value>=10 and 118 or 110), "wolf damage")
        else
            check(obj(92)==142+16*(target-1) and obj(93)==92+16*(target-1), "ally damage")
        end
    elseif duration>0 then
        -- The final popup ends with the dissolve.
        check(duration==60 or (hits==2 and ram(0x7f0220)==7 and duration>=44 and duration<=50), "damage duration " .. duration)
        hits, duration = hits+1, 0
    end
    if n == 979 then
        check(hits==3 and white and black and cue==16 and ram(0x7f0220)==7, "missing attack or victory")
    end
end, emu.eventType.endFrame)
