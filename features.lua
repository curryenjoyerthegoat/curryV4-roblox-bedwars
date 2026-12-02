--[[
	CURRYV4 :: src/features.lua
	Every module, wired to its tab. Toggles write to S; the loop acts on S.
	Order matters: a category is created and filled immediately, because addModule
	parents to the newest page.
]]

local C = _G.CURRYV4
if not C or not C.addModule then error("CURRYV4: ui not loaded", 0) end
if not C.fireAttack then error("CURRYV4: attack not loaded", 0) end

local LP, Players = C.LP, C.Players
local S, toggles = C.S, C.toggles
local addModule, addSlider, addButton = C.addModule, C.addSlider, C.addButton
local newCat, addPage = C.newCat, C.addPage
local toast = C.toast
local clearESP, clearChams, clearTracers = C.clearESP, C.clearChams, C.clearTracers
local clearChest, clearBeds, clearHitbox = C.clearChest, C.clearBeds, C.clearHitbox
local setFullbright, setSpeed, getTool, raiseRay = C.setFullbright, C.setSpeed, C.getTool, C.raiseRay
local fireAttack, canSee = C.fireAttack, C.canSee

-- ===== Combat =====
newCat("Combat", "C")
addPage()

addModule("Kill Aura", {
	cb = function(v)
		S.ka = v
		if v then
			local t = getTool("weapon")
			if t then pcall(function() t:Activate() end) end
		end
	end,
	settings = function(sub)
		addSlider(sub, "Range", 6, 40, 26, function(v) S.kaRange = v; C.note.Text = "range " .. v end)
		addSlider(sub, "Hitreg", 4, 60, 36, function(v) S.kaHitreg = v end)
		addModule("Face Target", { cb = function(v) S.face = v end, def = true })
		addModule("Items Only", { cb = function(v) S.itemsOnly = v end, def = true })
		addModule("Require Sword", { cb = function(v) S.reqSword = v end, def = true })
		addModule("Line of Sight", { cb = function(v) S.los = v end, def = true })
		addModule("Team Check", { cb = function(v) S.teamCheck = v end, def = true })
	end,
})

addModule("Reach", {
	cb = function(v) if not v then S.reach = 0 end raiseRay() end,
	settings = function(sub)
		addSlider(sub, "Studs", 0, 18, 18, function(v) S.reach = v; raiseRay() end)
	end,
})

addModule("TriggerBot", {
	cb = function(v) S.trigger = v end,
	settings = function(sub)
		addSlider(sub, "CPS", 2, 16, 8, function(v) S.triggerCps = v end)
	end,
})

addModule("HitBoxes", {
	cb = function(v) S.hitbox = v; if not v then clearHitbox() end end,
	settings = function(sub)
		addSlider(sub, "Size", 6, 30, 18, function(v) S.hitboxSize = v end)
	end,
})

addModule("Velocity", { cb = function(v) S.velocity = v; C.velAnchor = nil end })
addModule("AutoClicker", {
	cb = function(v) S.autoclick = v end,
	settings = function(sub)
		addSlider(sub, "CPS", 4, 60, 20, function(v) S.cps = v end)
	end,
})
addModule("AutoTool", {
	cb = function(v)
		S.autotool = v
		if v then
			local hum = LP.Character and LP.Character:FindFirstChildOfClass("Humanoid")
			local t = getTool("weapon")
			if hum and t then hum:EquipTool(t) end
		end
	end,
})

-- ===== Blatant =====
newCat("Blatant", "B")
addPage()

addModule("Fly", { cb = function(v) S.fly = v end })
addModule("Speed", {
	cb = function(v) S.speed = v; setSpeed(v) end,
	settings = function(sub)
		addSlider(sub, "Value", 16, 120, 60, function(v) S.speedValue = v; if S.speed then setSpeed(true) end end)
	end,
})
addModule("LongJump", {
	cb = function(v) S.longjump = v end,
	settings = function(sub)
		addSlider(sub, "Power", 20, 120, 55, function(v) S.jumpPower = v end)
	end,
})
addModule("NoFall", { cb = function(v) S.nofall = v end })
addModule("AntiVoid", { cb = function(v) S.antvoid = v; if v then C.lastGround = nil end end })
addModule("Blink", { cb = function(v) S.blink = v; C.blinkHold = nil end })
addModule("Phase", {
	cb = function(v)
		S.phase = v
		if not v and LP.Character then
			for _, p in ipairs(LP.Character:GetDescendants()) do
				if p:IsA("BasePart") then p.CanCollide = true end
			end
		end
	end,
})
addModule("Spinbot", {
	cb = function(v) S.spin = v end,
	settings = function(sub)
		addSlider(sub, "Speed", 60, 720, 320, function(v) S.spinSpeed = v end)
	end,
})

-- ===== Render =====
newCat("Render", "R")
addPage()

addModule("Player ESP", { cb = function(v) S.esp = v; if not v then clearESP() end end })
addModule("Kit ESP", { cb = function(v) S.kitesp = v end, def = true })
addModule("Chams", { cb = function(v) S.chams = v; if not v then clearChams() end end })
addModule("Tracers", { cb = function(v) S.tracers = v; if not v then clearTracers() end end })
addModule("Chest ESP", { cb = function(v) S.chestesp = v; if not v then clearChest() end end })
addModule("Bed ESP", { cb = function(v) S.bedesp = v; if not v then clearBeds() end end })
addModule("Fullbright", { cb = function(v) S.fullbright = v; setFullbright(v) end })
addModule("Watermark", { cb = function(v) S.watermark = v; if C.mark then C.mark.Visible = v end end, def = true })

-- ===== World =====
newCat("World", "W")
local pgWorld = addPage()

addModule("Bed Nuker", { cb = function(v) S.nuke = v end })
addSlider(pgWorld, "Nuke Range", 6, 40, 22, function(v) S.nukeRange = v end)
addSlider(pgWorld, "Nuke Hits/s", 1, 20, 6, function(v) S.nukeHits = v end)
addModule("Skip Own Bed", { cb = function(v) S.skipOwn = v end, def = true })
addButton(pgWorld, "TP to nearest enemy", function()
	local hrp = LP.Character and LP.Character:FindFirstChild("HumanoidRootPart")
	if not hrp then return end
	local best, bestD
	for _, p in ipairs(Players:GetPlayers()) do
		local c = p.Character
		local ph = c and c:FindFirstChildOfClass("Humanoid")
		local pr = c and c:FindFirstChild("HumanoidRootPart")
		if ph and pr and ph.Health > 0 and p ~= LP then
			local d = (pr.Position - hrp.Position).Magnitude
			if not bestD or d < bestD then best, bestD = pr, d end
		end
	end
	if best then hrp.CFrame = best.CFrame + Vector3.new(0, 2, 0) end
end)
addButton(pgWorld, "TP to own bed", function()
	local hrp = LP.Character and LP.Character:FindFirstChild("HumanoidRootPart")
	if not hrp or not LP.Team then return end
	for _, d in ipairs(workspace:GetDescendants()) do
		if d:IsA("Model") and d.Name:lower():find("bed", 1, true) and d.Name:lower():find(LP.Team.Name:lower(), 1, true) then
			local part = d:FindFirstChildWhichIsA("BasePart")
			if part then hrp.CFrame = part.CFrame + Vector3.new(0, 4, 0) return end
		end
	end
end)
addButton(pgWorld, "Refresh bed list", function() collectBeds() end)

-- ===== Utility =====
newCat("Utility", "U")
local pgUtility = addPage()

addModule("Anti AFK", { cb = function(v) S.antiafk = v end })
addSlider(pgUtility, "Ping limit (ms)", 100, 600, 250, function(v) S.pingLimit = v end)
addButton(pgUtility, "DISABLE ALL", function()
	for _, r in pairs(toggles) do pcall(r) end
	for k, v in pairs(S) do
		if type(v) == "boolean" then S[k] = false end
	end
	clearHitbox(); clearESP(); clearChams(); clearTracers(); clearChest(); clearBeds()
	setFullbright(false); setSpeed(false)
	C.velAnchor = nil; C.blinkHold = nil
end)
addButton(pgUtility, "Unload CURRYV4", function() if _G.CURRYV4_UNLOAD then _G.CURRYV4_UNLOAD() end end)
addButton(pgUtility, "Re-center window", function() if C.win then C.win.Position = UDim2.fromScale(0.5, 0.45) end end)
