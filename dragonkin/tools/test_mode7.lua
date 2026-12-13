-- Mesen --testRunner dragonkin/tools/test_mode7.lua dragonkin/build/dragonkin.sfc
-- Compare the field in live VRAM with all 53x49 captured tiles, including
-- the scroll remainder and the offscreen band used during rotation.
local px, py, trigger = 253, 325, 555
local frame, field, checked = 0, {}, false
local firstFrame, swirlFrames, totalFrames
local function read(addr) return emu.read(addr, emu.memType.snesDebug) end
local function word(addr) return emu.read16(addr, emu.memType.snesDebug) end
local function set(addr, value) emu.write16(addr, value, emu.memType.snesDebug) end
local function vram(addr) return emu.read(addr, emu.memType.snesVideoRam) end

local function compare()
    local cx = math.floor(word(0x15c)/8) - 10
    local cy = math.floor(word(0x15e)/8) - 10
    for row = 0, 48 do
        for col = 0, 52 do
            local x, y = (cx+col)%64, (cy+row)%64
            local page = math.floor(y/32)*2 + math.floor(x/32)
            local addr = 2*(page*1024 + (y%32)*32 + x%32)
            local tile = field[addr] + 256*field[addr+1]
            local name = vram(row*256 + col*2)
            for dy = 0, 7 do
                for dx = 0, 7 do
                    local color = 0
                    for plane = 0, 7 do
                        local byte = field[0x2000 + tile*64 + dy*2 + math.floor(plane/2)*16 + plane%2]
                        color = color + (math.floor(byte/2^(7-dx))%2)*2^plane
                    end
                    if color ~= vram(name*128 + dy*16 + dx*2 + 1) then
                        emu.log("Mode 7 mismatch at field tile " .. x .. "," .. y)
                        return false
                    end
                end
            end
        end
    end
    return true
end

emu.addEventCallback(function()
    frame = frame + 1
    if frame == 500 then emu.setInput({start=true}, 0)
    elseif frame == 504 then emu.setInput({}, 0)
    elseif frame == 540 then set(0x11, px); set(0x14, py)
    elseif frame == trigger then
        set(0x118, word(0x11))
        set(0x11a, word(0x14))
    end
end, emu.eventType.inputPolled)

emu.addEventCallback(function()
    if frame > trigger and read(0x120)==2 and read(0x121)==1 then
        firstFrame = frame-1
    elseif firstFrame and not swirlFrames and read(0x120)==6 then
        swirlFrames = frame-firstFrame
    elseif firstFrame and not totalFrames and read(0x120)==4 then
        totalFrames = frame-firstFrame+1
    end
    if frame == trigger+1 then
        -- The field stays live while CaptureField builds its WRAM buffer.
        for i = 0, 0x7fff do field[i] = vram(i) end
    elseif frame>trigger and read(0x120)==2 and read(0x121)==2 then
        checked = compare()
        if not checked then emu.stop(1) end
    elseif frame == trigger+155 then
        emu.stop(checked and swirlFrames==52 and totalFrames==72 and read(0x120)==4 and 0 or 2)
    end
end, emu.eventType.endFrame)
