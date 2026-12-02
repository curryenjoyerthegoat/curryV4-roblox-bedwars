--[[
	CURRYV4 :: src/loop.lua
	The brain. One heartbeat reads S and drives every module, plus ESP / tracer /
	bed upkeep and the second-by-second state readout.
]]

local C = _G.CURRYV4
if not C or not C.fireAttack then error("CURRYV4: attack not loaded", 0) end

local Players, UIS, RS, Lighting, Stats = C.Players, C.UIS, C.RS, C.Lighting, C.Stats
local LP = C.LP
local S, conns, rows = C.S, C.conns, C.rows
local make, getTool, kitName, wipe = C.make, C.getTool, C.kitName, C.wipe
local fireAttack, canSee, raiseRay = C.fireAttack, C.canSee, C.raiseRay
local toast = C.toast
local clearHitbox, clearESP, clearChams = C.clearHitbox, C.clearESP, C.clearChams
local clearTracers, clearChest, clearBeds = C.clearTracers, C.clearChest, C.clearBeds
local setFullbright, setSpeed = C.setFullbright, C.setSpeed
local RED, REDD, TEXT, DIM = C.RED, C.REDD, C.TEXT, C.DIM
local vp = C.vp

local espMap, chamMap, tracerMap = C.espMap, C.chamMap, C.tracerMap
local chestMarks, bedMarks, hboxStore, bedCache = C.chestMarks, C.bedMarks, C.hboxStore, C.bedCache
local tracerGui = nil
C.tracerGui = nil

local fbStore, spinTick = nil, 0
local kaAcc, acAcc, espAcc, hbAcc, hitAcc, nukeAcc, trAcc = 0, 0, 0, 0, 0, 0, 0
local lastGround = nil
C.lastGround = nil

-- ===== beds =====
function collectBeds()
	wipe(bedCache)
	for _, d in ipairs(workspace:GetDescendants()) do
		if d:IsA("Model") and d.Name:lower():find("bed", 1, true)
			and not d.Name:lower():find("bedrock", 1, true) and d:FindFirstChildWhichIsA("BasePart") then
			table.insert(bedCache, d)
		end
	end
end

function ownBed(bed)
	if not LP.Team then return false end
	local a = bed:GetAttribute("Team") or bed:GetAttribute("TeamName")
	if type(a) == "string" and a ~= "" then
		return a:lower() == LP.Team.Name:lower()
	end
	return bed.Name:lower():find(LP.Team.Name:lower(), 1, true) ~= nil
end


table.insert(conns, RS.Heartbeat:Connect(function(dt)
	local char = LP.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	if not (hum and hrp and hum.Health > 0) then return end

	if S.phase then
		for _, p in ipairs(char:GetDescendants()) do
			if p:IsA("BasePart") then p.CanCollide = false end
		end
	end

	if S.fly then
		hrp.AssemblyLinearVelocity = Vector3.new(0, 0, 0)
	end

	if S.blink then
		if not C.blinkHold then C.blinkHold = hrp.CFrame end
		hrp.AssemblyLinearVelocity = Vector3.new(0, 0, 0)
		hrp.CFrame = C.blinkHold
	elseif C.blinkHold then
		C.blinkHold = nil
	end

	if S.velocity then
		if hum.MoveDirection.Magnitude < 0.1 then
			if not C.velAnchor or os.clock() - C.velTime > 0.5 then
				C.velAnchor, C.velTime = hrp.Position, os.clock()
			end
			if (hrp.Position - C.velAnchor).Magnitude > 2 then
				hrp.CFrame = CFrame.new(C.velAnchor) * (hrp.CFrame - hrp.CFrame.Position)
			end
		else
			C.velAnchor = nil
		end
	else
		C.velAnchor = nil
	end

	if S.nofall and hrp.AssemblyLinearVelocity.Y < -55 and hrp.Position.Y < 12 then
		hrp.AssemblyLinearVelocity = Vector3.new(hrp.AssemblyLinearVelocity.X, 0, hrp.AssemblyLinearVelocity.Z)
	end

	if S.antvoid then
		if hrp.Position.Y > 2 then C.lastGround = hrp.Position end
		if hrp.Position.Y < -35 then
			local back = C.lastGround or (hrp.Position + Vector3.new(0, 60, 0))
			hrp.CFrame = CFrame.new(back)
		end
	end

	if S.spin then
		C.spinTick = C.spinTick + dt * S.spinSpeed
		local rad = math.rad(C.spinTick % 360)
		hrp.CFrame = CFrame.lookAt(hrp.Position, hrp.Position + Vector3.new(math.cos(rad), 0, math.sin(rad)))
	end

	if S.autotool and not getTool("weapon") then
		local t = getTool("pick")
		if t then hum:EquipTool(t) end
	end

	if S.speed and hum.WalkSpeed ~= S.speedValue then
		hum.WalkSpeed = S.speedValue
	elseif not S.speed and hum.WalkSpeed ~= 16 then
		hum.WalkSpeed = 16
	end

	local sword = getTool("weapon")
	if S.ka and (sword or not S.reqSword) then
		local cands = {}
		for _, p in ipairs(Players:GetPlayers()) do
			if p ~= LP then
				local c = p.Character
				local ph = c and c:FindFirstChildOfClass("Humanoid")
				local pr = c and c:FindFirstChild("HumanoidRootPart")
				if ph and pr and ph.Health > 0 then
					local okTeam = not (S.teamCheck and LP.Team and p.Team == LP.Team)
					local okItem = (not S.itemsOnly) or (c:FindFirstChildOfClass("Tool") ~= nil)
					local d = (pr.Position - hrp.Position).Magnitude
					if okTeam and okItem and d <= S.kaRange then
						table.insert(cands, { pr = pr, c = c, d = d })
					end
				end
			end
		end
		if #cands > 1 then
			table.sort(cands, function(a, b) return a.d < b.d end)
		end
		local best = cands[1] and cands[1].pr
		local bestD = cands[1] and cands[1].d
		if best and sword then
			if S.face and bestD > 6 then
				local flat = Vector3.new(best.Position.X, hrp.Position.Y, best.Position.Z)
				if (flat - hrp.Position).Magnitude > 0.4 then
					hrp.CFrame = CFrame.lookAt(hrp.Position, flat)
				end
			end
			kaAcc = kaAcc + dt
			if kaAcc >= 1 / math.max(S.kaHitreg, 1) then
				kaAcc = 0
				local target = cands[1]
				if S.los then
					target = nil
					for i = 1, math.min(#cands, 5) do
						C.losChecks = C.losChecks + 1
						if canSee(hrp.Position, cands[i].pr.Position, cands[i].c) then
							target = cands[i]
							break
						end
					end
				end
				if target then fireAttack(target.pr, sword) else C.losBlocked = C.losBlocked + 1 end
			end
		end
	end

	if S.trigger then
		acAcc = acAcc + dt
		if acAcc >= 1 / math.max(S.triggerCps, 1) then
			acAcc = 0
			local unit = LP:GetMouse().UnitRay
			local rp = RaycastParams.new()
			rp.FilterType = Enum.RaycastFilterType.Exclude
			rp.FilterDescendantsInstances = { LP.Character }
			local ray = workspace:Raycast(unit.Origin, unit.Direction * 300, rp)
			if ray then
				local model = ray.Instance:FindFirstAncestorOfClass("Model")
				local plr = model and Players:GetPlayerFromCharacter(model)
				if plr and plr ~= LP and model:FindFirstChild("HumanoidRootPart") then
					fireAttack(model.HumanoidRootPart, sword)
				end
			end
		end
	end

	if S.autoclick then
		hbAcc = hbAcc + dt
		if hbAcc >= 1 / math.max(S.cps, 1) then
			hbAcc = 0
			local t = char:FindFirstChildOfClass("Tool")
			if t then pcall(function() t:Activate() end) end
		end
	end

	if S.hitbox then
		hitAcc = hitAcc + dt
		if hitAcc > 0.4 then
			hitAcc = 0
			for _, p in ipairs(Players:GetPlayers()) do
				local c = p.Character
				local pr = c and c:FindFirstChild("HumanoidRootPart")
				if pr and not hboxStore[pr] then hboxStore[pr] = pr.Size end
			end
			for box in pairs(hboxStore) do
				if not box.Parent then
					hboxStore[box] = nil
				elseif box.Size.X ~= S.hitboxSize then
					box.Size = Vector3.new(S.hitboxSize, S.hitboxSize, S.hitboxSize)
				end
			end
		end
	end

	if S.esp then
		espAcc = espAcc + dt
		if espAcc > 0.5 then
			espAcc = 0
			for _, p in ipairs(Players:GetPlayers()) do
				if p ~= LP then
					local c = p.Character
					local ph = c and c:FindFirstChildOfClass("Humanoid")
					local pr = c and c:FindFirstChild("HumanoidRootPart")
					if ph and pr and ph.Health > 0 then
						local rec = espMap[p]
						if rec and rec.g and rec.g.Parent and rec.hrp == pr then
							local kit = S.kitesp and kitName(p) or ""
							rec.lbl.Text = string.format("%s%s  [%d]", p.Name, kit ~= "" and (" | " .. kit) or "",
								math.floor((pr.Position - hrp.Position).Magnitude))
						else
							if rec and rec.g then rec.g:Destroy() end
							local bb = Instance.new("BillboardGui")
							bb.Size = UDim2.fromOffset(150, 30)
							bb.StudsOffset = Vector3.new(0, 2.6, 0)
							bb.AlwaysOnTop = true
							bb.Adornee = pr
							local lbl = Instance.new("TextLabel")
							lbl.Size = UDim2.fromScale(1, 1)
							lbl.BackgroundTransparency = 1
							lbl.Font = Enum.Font.GothamBold
							lbl.TextSize = 11
							lbl.TextStrokeTransparency = 0.4
							lbl.TextColor3 = Color3.fromRGB(255, 255, 255)
							lbl.Parent = bb
							bb.Parent = pr
							espMap[p] = { g = bb, lbl = lbl, hrp = pr }
						end
					end
				end
			end
			for p, rec in pairs(espMap) do
				if not p.Parent or not rec.g or not rec.g.Parent then
					if rec.g then rec.g:Destroy() end
					espMap[p] = nil
				end
			end
		end
	end

	if S.chams then
		for _, p in ipairs(Players:GetPlayers()) do
			local c = p.Character
			if p ~= LP and c and c:FindFirstChild("HumanoidRootPart") then
				local h = chamMap[c]
				if not h or not h.Parent or h.Parent ~= c then
					if h then h:Destroy() end
					local hl = Instance.new("Highlight")
					hl.FillColor = RED
					hl.FillTransparency = 0.55
					hl.OutlineColor = RED
					hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
					hl.Parent = c
					chamMap[c] = hl
				end
			end
		end
		for c, h in pairs(chamMap) do
			if not c.Parent then
				if h then h:Destroy() end
				chamMap[c] = nil
			end
		end
	end

	if S.tracers then
		trAcc = trAcc + dt
		if trAcc > 0.08 then
			trAcc = 0
			local cam = workspace.CurrentCamera
			for _, p in ipairs(Players:GetPlayers()) do
				local c = p.Character
				local pr = c and c:FindFirstChild("HumanoidRootPart")
				if p ~= LP and pr and (pr.Position - cam.CFrame.Position).Magnitude < 400 then
					local sp, onScreen = cam:WorldToViewportPoint(pr.Position)
					local f = tracerMap[p]
					if not f or not f.Parent then
						f = make("Frame", {
							Parent = C.tracerGui, BackgroundColor3 = RED, BorderSizePixel = 0,
							AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(1, 1), ZIndex = 2,
						})
						tracerMap[p] = f
					end
					if onScreen and sp.Z > 0 then
						f.Visible = true
						local origin = Vector2.new(vp.X / 2, vp.Y)
						local b = Vector2.new(sp.X, sp.Y)
						local d = b - origin
						f.AnchorPoint = Vector2.new(0.5, 0.5)
						f.Position = UDim2.fromOffset((origin.X + b.X) / 2, (origin.Y + b.Y) / 2)
						f.Size = UDim2.fromOffset(math.max(d.Magnitude, 1), 1)
						f.Rotation = math.deg(math.atan2(d.Y, d.X))
					else
						f.Visible = false
					end
				elseif tracerMap[p] then
					tracerMap[p]:Destroy()
					tracerMap[p] = nil
				end
			end
		end
	elseif trAcc ~= 0 then
		trAcc = 0
	end

	if S.chestesp and #chestMarks == 0 then
		for _, d in ipairs(workspace:GetDescendants()) do
			local n = d.Name:lower()
			if d:IsA("BasePart") and (n:find("chest") or n:find("crate") or n:find("vault") or n:find("loot")) then
				local bb = Instance.new("BillboardGui")
				bb.Size = UDim2.fromOffset(70, 14)
				bb.StudsOffset = Vector3.new(0, 1.5, 0)
				bb.AlwaysOnTop = true
				bb.Adornee = d
				local l = Instance.new("TextLabel")
				l.Size = UDim2.fromScale(1, 1)
				l.BackgroundTransparency = 1
				l.Font = Enum.Font.GothamBold
				l.TextSize = 10
				l.TextColor3 = RED
				l.Text = string.upper(d.Name)
				l.Parent = bb
				bb.Parent = d
				table.insert(chestMarks, bb)
			end
		end
	end

	if S.bedesp and #bedMarks == 0 then
		for _, d in ipairs(workspace:GetDescendants()) do
			if d:IsA("Model") and d.Name:lower():find("bed", 1, true) and not d.Name:lower():find("bedrock", 1, true) then
				local h = Instance.new("Highlight")
				h.FillColor = RED
				h.FillTransparency = 0.7
				h.OutlineColor = RED
				h.Parent = d
				table.insert(bedMarks, h)
			end
		end
	end

	if S.nuke then
		C.nukeAcc = C.nukeAcc + dt
		if C.nukeAcc > 0.5 then
			C.nukeAcc = 0
			if os.clock() - C.bedRefresh > 4 then
				C.bedRefresh = os.clock()
				collectBeds()
			end
		end
		if os.clock() >= C.nextNuke then
			local pick = getTool("pick") or getTool("weapon")
			local best, bestD
			for _, bed in ipairs(bedCache) do
				if bed.Parent then
					local part = bed.PrimaryPart or bed:FindFirstChildWhichIsA("BasePart")
					if part and not (S.skipOwn and ownBed(bed)) then
						local d = (part.Position - hrp.Position).Magnitude
						if d <= S.nukeRange and (not bestD or d < bestD) then
							best, bestD = part, d
						end
					end
				end
			end
			if best then
				C.nextNuke = os.clock() + 1 / math.max(S.nukeHits, 1)
				local orig = hrp.CFrame
				if bestD > 7 then
					local dir = orig.Position - best.Position
					dir = dir.Magnitude > 0.2 and dir.Unit or Vector3.new(0, 0, 1)
					hrp.CFrame = CFrame.lookAt(best.Position + dir * 3 + Vector3.new(0, 1, 0), best.Position)
				else
					hrp.CFrame = CFrame.lookAt(hrp.Position, best.Position)
				end
				fireAttack(best, pick)
				hrp.CFrame = orig
			end
		end
	end
end))

table.insert(conns, UIS.JumpRequest:Connect(function()
	local hrp = LP.Character and LP.Character:FindFirstChild("HumanoidRootPart")
	if not hrp then return end
	if S.longjump then
		local hum = LP.Character:FindFirstChildOfClass("Humanoid")
		local dir = hum and hum.MoveDirection.Magnitude > 0.1 and hum.MoveDirection.Unit or hrp.CFrame.LookVector
		hrp.AssemblyLinearVelocity = dir * S.jumpPower + Vector3.new(0, 50, 0)
	elseif S.infjump or S.fly then
		hrp.AssemblyLinearVelocity = Vector3.new(hrp.AssemblyLinearVelocity.X, 55, hrp.AssemblyLinearVelocity.Z)
	end
end))

table.insert(conns, LP.Idled:Connect(function()
	if S.antiafk then
		VU:CaptureController()
		VU:ClickButton2(Vector2.new())
	end
end))


C.ownBed, C.collectBeds = ownBed, collectBeds
