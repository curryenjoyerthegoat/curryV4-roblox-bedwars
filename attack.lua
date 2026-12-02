--[[
	CURRYV4 :: src/attack.lua
	The reach engine: combat module patch, namecall spoof on FireServer,
	attack remote discovery, fireAttack with a pushed selfPosition, sight raycast.
]]

local C = _G.CURRYV4
if not C or not C.make then error("CURRYV4: core not loaded", 0) end
if not C.addModule then error("CURRYV4: ui not loaded", 0) end

local UIS, RS = C.UIS, C.RS
local LP, RStorage = C.LP, C.RStorage
local S, conns, restores = C.S, C.conns, C.restores
local make, getTool, wipe = C.make, C.getTool, C.wipe
local RED, TEXT, DIM = C.RED, C.TEXT, C.DIM

local function canSee(fromPos, toPos, targetChar)
	local delta = toPos - fromPos
	if delta.Magnitude < 0.5 then return true end
	losParams.FilterDescendantsInstances = { LP.Character }
	local hit = workspace:Raycast(fromPos, delta, losParams)
	if not hit then return true end
	if hit.Instance:IsDescendantOf(LP.Character) then return true end
	if targetChar and hit.Instance:IsDescendantOf(targetChar) then return true end
	return false
end


-- ===== reach hook =====
local function raiseRay()
	for _, d in ipairs(RStorage:GetDescendants()) do
		if d:IsA("ModuleScript") and d.Name:lower():find("combat") then
			pcall(function()
				local m = require(d)
				if type(m) == "table" and m.RAYCAST_SWORD_CHARACTER_DISTANCE ~= nil then
					m.RAYCAST_SWORD_CHARACTER_DISTANCE = S.reach + 2
				end
			end)
		end
	end
end
raiseRay()

do
	local uf = table.unpack or unpack
	local ok, meta = pcall(function() return getrawmetatable(game) end)
	if ok and meta and newcclosure and setreadonly and getnamecallmethod then
		local old = meta.__namecall
		table.insert(restores, function()
			pcall(function()
				setreadonly(meta, false)
				meta.__namecall = old
				setreadonly(meta, true)
			end)
		end)
		pcall(function()
			setreadonly(meta, false)
			meta.__namecall = newcclosure(function(self, ...)
				local args = { ... }
				if getnamecallmethod() ~= "FireServer" then
					return old(self, uf(args))
				end
				local t = args[1]
				if type(t) == "table" and type(t.validate) == "table" then
					if not C.firing then
						C.attackRemote, C.attackArgs = self, t
					end
					local sp, tp = t.validate.selfPosition, t.validate.targetPosition
					local raw = type(sp) == "table" and sp.value or sp
					local tgt = type(tp) == "table" and tp.value or tp
					if not C.firing and type(raw) == "Vector3" and type(tgt) == "Vector3" then
						local d = (tgt - raw).Magnitude
						if d > 14.4 then
							local pushed = raw + (tgt - raw).Unit * math.min(d - 14.399, S.reach)
							if type(sp) == "table" then
								sp.value = pushed
							else
								t.validate.selfPosition = pushed
							end
						end
					end
				end
				return old(self, uf(args))
			end)
			setreadonly(meta, true)
			print("[CURRYV4] reach spoof active")
		end)
	else
		print("[CURRYV4] no metatable access - reach stays around 14")
	end
end

function findAttackRemote()
	if C.attackRemote then return C.attackRemote end
	for _, d in ipairs(RStorage:GetDescendants()) do
		if d:IsA("RemoteEvent") and d.Name:lower():find("attack", 1, true) then
			C.attackRemote = d
			print("[CURRYV4] attack remote found: " .. d:GetFullName())
			return d
		end
	end
	return nil
end

function fireAttack(target, tool)
	local char = LP.Character
	local hrp = char and char:FindFirstChild("HumanoidRootPart")
	local t = tool or getTool("weapon")
	if not hrp or not t or not target then
		if t then pcall(function() t:Activate() end) end
		return
	end
	local remote = findAttackRemote()
	if not remote then
		pcall(function() t:Activate() end)
		return
	end
	local cam = workspace.CurrentCamera
	local orig, tgt = hrp.Position, target.Position
	local delta = tgt - orig
	local dist = delta.Magnitude
	local dir = dist > 0.2 and delta.Unit or cam.CFrame.LookVector
	local args = C.attackArgs and table.clone(C.attackArgs) or {}
	args.weapon = t
	args.entityInstance = target.Parent
	args.chargedAttack = { chargeRatio = 1 }
	args.validate = {
		raycast = {
			cameraPosition = { value = cam.CFrame.Position },
			cursorDirection = { value = dir },
		},
		targetPosition = { value = tgt },
		selfPosition = { value = orig + dir * math.max(dist - 14.399, 0) },
	}
	if cam.CFrame.LookVector:Dot(dir) < 0.985 then
		cam.CFrame = CFrame.lookAt(cam.CFrame.Position, tgt)
	end
	C.tryCount = C.tryCount + 1
	C.firing = true
	if pcall(function() remote:FireServer(args) end) then
		C.okCount = C.okCount + 1
	end
	C.firing = false
end


C.canSee, C.findAttackRemote, C.fireAttack = canSee, findAttackRemote, fireAttack
C.raiseRay = raiseRay
