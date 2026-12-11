-- Headless MesenCE smoke capture: boot, press Start, save the field frame.
local frames = 0
local captured = false
local title_captured = false
local diagnostics = io.open(emu.getScriptDataFolder() .. "\\dragonkin-movement-diagnostics.txt", "w")
local movement_captures = {
	{ filename = "dragonkin-move-right.png", frame = 580, x = 16, y = 14, cx = 136, cy = 120 },
	{ filename = "dragonkin-move-left-edge.png", frame = 644, x = 4, y = 14, cx = 0, cy = 120 },
	{ filename = "dragonkin-move-right-return.png", frame = 680, x = 10, y = 14, cx = 40, cy = 120 },
	{ filename = "dragonkin-move-down.png", frame = 720, x = 10, y = 20, cx = 40, cy = 216 },
	{ filename = "dragonkin-move-up-edge.png", frame = 784, x = 10, y = 8, cx = 40, cy = 24 },
	{ filename = "dragonkin-move-down-return.png", frame = 820, x = 10, y = 14, cx = 40, cy = 120 },
}
local move_presses = {}

local function schedule(button, first, count)
	for i = 0, count - 1 do move_presses[first + i * 4] = button end
end

schedule("right", 550, 6)
schedule("left", 590, 12)
schedule("right", 650, 6)
schedule("down", 690, 6)
schedule("up", 730, 12)
schedule("down", 790, 6)

local function save_png(filename)
	local path = emu.getScriptDataFolder() .. "\\" .. filename
	local png = emu.takeScreenshot()
	local file = io.open(path, "wb")
	if not file then return false end
	file:write(png)
	file:close()
	return true
end

local function verify_state(capture)
	local x = emu.read(0x7e0010, emu.memType.snesDebug)
	local y = emu.read(0x7e0011, emu.memType.snesDebug)
	local cx = emu.read16(0x7e0012, emu.memType.snesDebug)
	local cy = emu.read16(0x7e0014, emu.memType.snesDebug)
	local message = string.format("movement frame=%d player=(%d,%d) camera=(%d,%d)", frames, x, y, cx, cy)
	emu.log(message)
	if diagnostics then diagnostics:write(message .. "\n"); diagnostics:flush() end
	if x ~= capture.x or y ~= capture.y or cx ~= capture.cx or cy ~= capture.cy then
		emu.log("movement assertion failed: " .. capture.filename)
		if diagnostics then diagnostics:write("assertion failed: " .. capture.filename .. "\n"); diagnostics:flush() end
		emu.stop(4)
		return false
	end
	return true
end

emu.addEventCallback(function()
	frames = frames + 1
	if frames == 500 then
		emu.setInput({ start = true }, 0)
	elseif frames == 504 then
		emu.setInput({ start = false }, 0)
	elseif frames >= 550 then
		local button = move_presses[frames]
		if button then emu.setInput({ [button] = true }, 0)
		else emu.setInput({}, 0) end
	end
end, emu.eventType.inputPolled)

emu.addEventCallback(function()
	if not title_captured and frames >= 480 then
		title_captured = true
		if not save_png("dragonkin-title-capture.png") then emu.stop(3) end
		return
	end
	if not captured and frames >= 540 then
		captured = true
		local start = { filename = "field-start", x = 10, y = 14, cx = 40, cy = 120 }
		if not verify_state(start) then return end
		if not save_png("dragonkin-field-capture.png") then emu.stop(3); return end
	end
	for _, capture in ipairs(movement_captures) do
		if frames == capture.frame then
			if not verify_state(capture) then return end
			if not save_png(capture.filename) then emu.stop(3); return end
		end
	end
	if frames >= 820 then emu.stop(0) end
end, emu.eventType.endFrame)
