--[[
	CURRYV4 :: src/config.lua
	SAVE / LOAD to a plain text file on the device, PANIC, and the global unload.
	Also prints the ready banner once every earlier file has loaded.
]]

local C = _G.CURRYV4
if not C or not C.fireAttack then error("CURRYV4: attack not loaded", 0) end

local LP, S, conns, rows, restores = C.LP, C.S, C.conns, C.rows, C.restores
local LP, toast, act, gui = C.LP, C.toast, C.act, C.gui

-- ===== configs =====
local CFG = "CURRYV4_config.txt"
act.save = function()
	local ok = pcall(function()
		local out = {}
		for k, v in pairs(S) do
			if type(v) == "boolean" or type(v) == "number" then
				table.insert(out, tostring(k) .. "=" .. tostring(v))
			end
		end
		writefile(CFG, table.concat(out, "\n"))
	end)
	C.toast(ok and "config saved" or "save failed")
end
act.load = function()
	local ok, data = pcall(function() return readfile(CFG) end)
	if not ok or not data then C.toast("no config found") return end
	local nums = {}
	for line in data:gmatch("[^\n]+") do
		local k, v = line:match("^([%w_]+)=(.+)$")
		if k and S[k] ~= nil then
			if v == "true" or v == "false" then
				S[k] = (v == "true")
			else
				nums[k] = tonumber(v)
			end
		end
	end
	for k, v in pairs(nums) do S[k] = v end
	local map = {
				["Kill Aura"] = "ka", ["TriggerBot"] = "trigger", ["HitBoxes"] = "hitbox",
				["Velocity"] = "velocity", ["AutoClicker"] = "autoclick", ["AutoTool"] = "autotool",
				["Fly"] = "fly", ["Speed"] = "speed", ["LongJump"] = "longjump", ["NoFall"] = "nofall",
				["AntiVoid"] = "antvoid", ["Blink"] = "blink", ["Phase"] = "phase", ["Spinbot"] = "spin",
				["Player ESP"] = "esp", ["Kit ESP"] = "kitesp", ["Chams"] = "chams", ["Tracers"] = "tracers",
				["Chest ESP"] = "chestesp", ["Bed ESP"] = "bedesp", ["Fullbright"] = "fullbright",
				["Watermark"] = "watermark", ["Bed Nuker"] = "nuke", ["Skip Own Bed"] = "skipOwn",
				["Anti AFK"] = "antiafk", ["Face Target"] = "face", ["Items Only"] = "itemsOnly",
		["Require Sword"] = "reqSword", ["Line of Sight"] = "los", ["Team Check"] = "teamCheck",
	}
	for _, e in ipairs(C.rows) do
		if not e.isSub and e.label and map[e.label] and S[map[e.label]] ~= nil and S[map[e.label]] ~= e.on then
			e.set(S[map[e.label]])
		end
	end
	C.raiseRay(); C.setSpeed(S.speed); C.setFullbright(S.fullbright)
	C.toast("config loaded")
end
act.panic = function()
	for _, e in ipairs(C.rows) do
		if e.on and e.set then e.set(false) end
	end
	C.clearHitbox(); C.clearESP(); C.clearChams(); C.clearTracers(); C.clearChest(); C.clearBeds()
	C.setFullbright(false); C.setSpeed(false)
	C.velAnchor, C.blinkHold = nil, nil
	C.toast("all modules off")
end


-- ===== unload =====
_G.CURRYV4_UNLOAD = function()
	for _, c in ipairs(C.conns) do pcall(function() c:Disconnect() end) end
	for _, f in ipairs(C.restores) do pcall(f) end
	C.clearHitbox(); C.clearESP(); C.clearChams(); C.clearTracers(); C.clearChest(); C.clearBeds()
	C.setFullbright(false); C.setSpeed(false)
	if S.phase and LP.Character then
		for _, p in ipairs(LP.Character:GetDescendants()) do
			if p:IsA("BasePart") then p.CanCollide = true end
		end
	end
	if C.tracerGui then C.tracerGui:Destroy() end
	if C.markGui then C.markGui:Destroy() end
	if C.gui then C.gui:Destroy() end
	_G.CURRYV4_UNLOAD = nil
end

C.loading = false
C.finish = function()
	C.toast("CURRYV4 loaded")
	print("[CURRYV4] loaded")
end
