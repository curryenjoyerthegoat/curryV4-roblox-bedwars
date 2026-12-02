--[[
	CURRYV4 :: main.lua
	Loader only. Pulls the module files over HTTPS in a fixed order and runs each once.

	Run it from the executor with:
		loadstring(game:HttpGet("https://raw.githubusercontent.com/curryenjoyerthegoat/curryV4-roblox-bedwars/main/main.lua?v=" .. os.time()))()

	The ?v= stamp beats raw.githubusercontent's cache. Without it the CDN can hand
	back the previous push for a few minutes after you edit.

	The base URL is probed, not hardcoded: both account spellings and both layouts
	(root or src/) are tried on the first file and whichever answers is used for the
	rest. So it works whether the files sit flat at the repo root or in src/.

	Order matters: core -> ui -> attack -> features -> loop -> config.
	core, ui, attack, features and loop are required; a failure in any of them stops
	the load with a readable reason. config is optional, so no SAVE / LOAD / PANIC
	if it fails and everything else still runs.
]]

local REPO   = "curryV4-roblox-bedwars"
local BRANCH = "main"
local STAMP  = "?v=" .. tostring(os.time())
local FILES  = { "core", "ui", "attack", "features", "loop", "config" }
local REQUIRED = { core = true, ui = true, attack = true, features = true, loop = true }

local USERS   = { "curryenjoyerthegoat", "CURRYENJOYERV4", "curryenjoyerv4" }
local LAYOUTS = { "", "src/" }

local ok, http = pcall(function() return game:GetService("HttpService") end)
if not ok or not http or not game.HttpGet then
	warn("[CURRYV4] no HttpService - this build cannot load remote files")
	return
end

local function urlFor(base, name)
	return base .. name .. ".lua" .. STAMP
end

local function fetch(url)
	local fine, body = pcall(function()
		return game:HttpGet(url, true)
	end)
	if not fine or type(body) ~= "string" or body == "" then
		return nil
	end
	if body:find("404: Not Found", 1, true) or body:sub(1, 1) == "{" then
		return nil
	end
	return body
end

-- probe until a base answers on the first file
local BASE, probeBody
local tried = {}
for _, user in ipairs(USERS) do
	for _, layout in ipairs(LAYOUTS) do
		local base = "https://raw.githubusercontent.com/" .. user .. "/" .. REPO .. "/" .. BRANCH .. "/" .. layout
		local url = urlFor(base, "core")
		table.insert(tried, url)
		local body = fetch(url)
		if body and body:find("CURRYV4", 1, true) then
			BASE, probeBody = base, body
			break
		end
	end
	if BASE then break end
end

local function say(msg)
	print("[CURRYV4] " .. msg)
	local C = _G.CURRYV4
	if C and C.toast then
		pcall(C.toast, msg)
	end
end

if not BASE then
	say("no module answered - is the repo public and spelled right?")
	for _, u in ipairs(tried) do
		print("   tried " .. u)
	end
	return
end

print("[CURRYV4] base: " .. BASE)

local function run(name, body)
	local chunk, compileErr = loadstring(body, "=CURRYV4/" .. name)
	if not chunk then
		return false, tostring(compileErr)
	end
	local fine, runErr = pcall(chunk)
	if not fine then
		return false, tostring(runErr)
	end
	return true
end

local failed = {}

for _, name in ipairs(FILES) do
	local body = (name == "core") and probeBody or fetch(urlFor(BASE, name))
	if not body then
		failed[name] = "not fetched"
		if REQUIRED[name] then
			say("load stopped at " .. name .. ": not fetched")
			if _G.CURRYV4_UNLOAD then pcall(_G.CURRYV4_UNLOAD) end
			return
		end
		say("skipped " .. name .. " (optional)")
	else
		local fine, err = run(name, body)
		if fine then
			-- loaded
		else
			failed[name] = err
			if REQUIRED[name] then
				say(name .. " failed: " .. err)
				if _G.CURRYV4_UNLOAD then pcall(_G.CURRYV4_UNLOAD) end
				return
			end
			say("skipped " .. name .. " (optional)")
		end
	end
end

local C = _G.CURRYV4
if C then
	C.failed = failed
	C.loading = false
	if C.finish then
		pcall(C.finish)
	end
end
