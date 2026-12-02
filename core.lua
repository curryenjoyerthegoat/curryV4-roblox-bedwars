--[[
	CURRYV4 :: src/core.lua
	Services, palette, shared state table S, registries, GUI parent, shared helpers.
	Loaded first. Every later file reads from _G.CURRYV4 and never from a local of this file.
]]

if _G.CURRYV4_UNLOAD then pcall(_G.CURRYV4_UNLOAD) end

local function wipe(t)
	for k in pairs(t) do t[k] = nil end
end

local C = {}
_G.CURRYV4 = C
C.loading = true
C.failed = {}

local Players  = game:GetService("Players")
local UIS      = game:GetService("UserInputService")
local TS       = game:GetService("TweenService")
local RS       = game:GetService("RunService")
local Lighting = game:GetService("Lighting")
local VU       = game:GetService("VirtualUser")
local Stats    = game:GetService("Stats")
local RStorage = game:GetService("ReplicatedStorage")
local LP       = Players.LocalPlayer

local BG     = Color3.fromRGB(8, 8, 8)
local PANEL  = Color3.fromRGB(13, 13, 13)
local ROW    = Color3.fromRGB(20, 20, 20)
local SUB    = Color3.fromRGB(16, 16, 16)
local LINE   = Color3.fromRGB(38, 38, 38)
local TEXT   = Color3.fromRGB(233, 233, 233)
local DIM    = Color3.fromRGB(120, 120, 120)
local OFF    = Color3.fromRGB(44, 44, 44)
local RED    = Color3.fromRGB(214, 48, 44)
local REDD   = Color3.fromRGB(74, 18, 16)
local WORD   = "CURRYV4"

local S = {
	ka = false, kaRange = 26, kaHitreg = 36, teamCheck = true, face = true, itemsOnly = true,
	reqSword = true, los = true,
	reach = 18, trigger = false, triggerCps = 8, hitbox = false, hitboxSize = 18,
	velocity = false, autoclick = false, cps = 20, autotool = false,
	fly = false, speed = false, speedValue = 60, longjump = false, jumpPower = 55,
	nofall = false, antvoid = false, blink = false, phase = false, spin = false, spinSpeed = 320,
	esp = false, kitesp = true, bedesp = false, chams = false, tracers = false, chestesp = false,
	fullbright = false, watermark = true,
	nuke = false, nukeRange = 22, nukeHits = 6, skipOwn = true,
	antiafk = false,
}

local KITS = { "Vanessa", "Vulcan", "Raven", "Baker", "Jade", "Warden", "Nikola",
	"Ivan", "Amara", "Lani", "Coco", "Triton", "Sigrid", "Krystal", "Yuzi",
	"Zephyr", "Fisherman", "Beekeeper", "Pyro", "Builder", "Grim", "Azalea", "Evelynn" }

local conns, toggles, rows, restores = {}, {}, {}, {}
local espMap, chamMap, tracerMap, chestMarks, bedMarks, hboxStore, bedCache = {}, {}, {}, {}, {}, {}, {}
local fbStore, velAnchor, velTime, blinkHold, lastGround = nil, nil, 0, nil, nil
local kaAcc, acAcc, espAcc, hbAcc, hitAcc, nukeAcc, bedRefresh, nextNuke, trAcc, spinTick = 0, 0, 0, 0, 0, 0, 0, 0, 0
local attackRemote, attackArgs, firing = nil, nil, false
local tryCount, okCount, losChecks, losBlocked = 0, 0, 0, 0
local capturing, openCat = nil, nil

local function make(class, props, kids)
	local o = Instance.new(class)
	for k, v in pairs(props) do
		if k ~= "Parent" then o[k] = v end
	end
	if kids then
		for _, c in ipairs(kids) do c.Parent = o end
	end
	if props.Parent then o.Parent = props.Parent end
	return o
end

local function parentOf()
	local ok, hui = pcall(function() return gethui() end)
	if ok and hui then return hui end
	local ok2, core = pcall(function() return game:GetService("CoreGui") end)
	if ok2 and core then return core end
	return LP:WaitForChild("PlayerGui")
end

for _, c in ipairs({ game:GetService("CoreGui"), LP:WaitForChild("PlayerGui") }) do
	local old = c:FindFirstChild("CURRYV4")
	if old then old:Destroy() end
end

local vp = workspace.CurrentCamera.ViewportSize
local W = math.clamp(math.floor(vp.X * 0.9), 300, 380)
local H = math.clamp(math.floor(vp.Y * 0.66), 290, 430)

local gui = make("ScreenGui", {
	Name = "CURRYV4", ResetOnSpawn = false, IgnoreGuiInset = true,
	DisplayOrder = 990, ZIndexBehavior = Enum.ZIndexBehavior.Sibling, Parent = parentOf(),
})

local sets = {}
C.mark = nil
C.velAnchor, C.velTime, C.blinkHold, C.lastGround = nil, 0, nil, nil
C.spinTick, C.bedRefresh, C.nukeAcc, C.nextNuke = 0, 0, 0, 0
C.tryCount, C.okCount, C.losChecks, C.losBlocked = 0, 0, 0, 0
C.attackRemote, C.attackArgs, C.firing = nil, nil, false
C.tracerGui, C.markGui = nil, nil

-- ===== helpers =====
local collectBeds
local function getTool(match)
	local char = LP.Character
	if not char then return nil end
	for _, t in ipairs(char:GetChildren()) do
		if t:IsA("Tool") and t:FindFirstChild("Handle") then
			if not match then return t end
			local n = t.Name:lower()
			if match == "weapon" then
				if n:find("sword") or n:find("blade") or n:find("axe") or n:find("scythe")
					or n:find("hammer") or n:find("dagger") or n:find("katana") or n:find("bow") then
					return t
				end
			elseif match == "pick" then
				if n:find("pick") or n:find("axe") or n:find("drill") then return t end
			end
		end
	end
	return nil
end

local losParams = RaycastParams.new()
losParams.FilterType = Enum.RaycastFilterType.Exclude
losParams.IgnoreWater = true

local function kitName(p)
	local a = p:GetAttribute("Kit")
	if type(a) == "string" and a ~= "" then return a end
	local char = p.Character
	if char then
		local k = char:FindFirstChild("Kit")
		if k then return k.Name end
	end
	return ""
end

local function setFullbright(on)
	if on then
		fbStore = {
			Ambient = Lighting.Ambient, OutdoorAmbient = Lighting.OutdoorAmbient,
			Brightness = Lighting.Brightness, FogEnd = Lighting.FogEnd,
			ClockTime = Lighting.ClockTime, GlobalShadows = Lighting.GlobalShadows,
		}
		Lighting.Ambient = Color3.fromRGB(255, 255, 255)
		Lighting.OutdoorAmbient = Color3.fromRGB(255, 255, 255)
		Lighting.Brightness = 3
		Lighting.FogEnd = 1e6
		Lighting.ClockTime = 14
		Lighting.GlobalShadows = false
	elseif fbStore then
		for k, v in pairs(fbStore) do Lighting[k] = v end
		fbStore = nil
	end
end

local function clearHitbox()
	for hrp, size in pairs(hboxStore) do
		if hrp and hrp.Parent then hrp.Size = size end
	end
	wipe(hboxStore)
end

local function clearESP()
	for _, d in pairs(espMap) do
		if d.g then d.g:Destroy() end
	end
	wipe(espMap)
end

local function clearChams()
	for _, h in pairs(chamMap) do
		if h and h.Parent then h:Destroy() end
	end
	wipe(chamMap)
end

local function clearTracers()
	for _, f in pairs(tracerMap) do
		if f and f.Parent then f:Destroy() end
	end
	wipe(tracerMap)
end

local function clearChest()
	for _, b in ipairs(chestMarks) do
		if b and b.Parent then b:Destroy() end
	end
	wipe(chestMarks)
end

local function clearBeds()
	for _, h in ipairs(bedMarks) do
		if h and h.Parent then h:Destroy() end
	end
	wipe(bedMarks)
	wipe(bedCache)
end

local function setSpeed(on)
	local c = LP.Character
	local hum = c and c:FindFirstChildOfClass("Humanoid")
	if hum then hum.WalkSpeed = on and S.speedValue or 16 end
end


C.Players, C.UIS, C.TS, C.RS = Players, UIS, TS, RS
C.Lighting, C.VU, C.Stats, C.RStorage, C.LP = Lighting, VU, Stats, RStorage, LP
C.BG, C.PANEL, C.ROW, C.SUB, C.LINE = BG, PANEL, ROW, SUB, LINE
C.TEXT, C.DIM, C.OFF, C.RED, C.REDD = TEXT, DIM, OFF, RED, REDD
C.WORD = WORD
C.S, C.KITS = S, KITS
C.conns, C.toggles, C.rows, C.restores = conns, toggles, rows, restores
C.espMap, C.chamMap, C.tracerMap = espMap, chamMap, tracerMap
C.chestMarks, C.bedMarks, C.hboxStore, C.bedCache = chestMarks, bedMarks, hboxStore, bedCache
C.fbStore = nil
C.gui, C.vp, C.W, C.H = gui, vp, W, H
C.make, C.parentOf, C.wipe = make, parentOf, wipe
C.getTool, C.kitName = getTool, kitName
C.setFullbright, C.setSpeed = setFullbright, setSpeed
C.clearHitbox, C.clearESP, C.clearChams = clearHitbox, clearESP, clearChams
C.clearTracers, C.clearChest, C.clearBeds = clearTracers, clearChest, clearBeds
