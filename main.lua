--[[
	CURRYV4 :: main.lua
	Loader only. Pulls src/ over HTTPS in a fixed order and runs each file once.

	Run it from the executor with:
		loadstring(game:HttpGet("https://raw.githubusercontent.com/CURRYENJOYERV4/curryv4/main/main.lua?v=" .. os.time()))()

	The ?v= stamp beats raw.githubusercontent's cache. Without it the CDN can hand
	back the previous push for a few minutes after you edit.

	Order matters: core -> ui -> attack -> features -> loop -> config.
	core, ui, attack, features and loop are required; a failure in any of them stops
	the load with a readable reason. config is optional, so no SAVE / LOAD / PANIC
	if it fails and everything else still runs.
]]

local BASE = "https://raw.githubusercontent.com/CURRYENJOYERV4/curryv4/main/"
local STAMP = "?v=" .. tostring(os.time())
local FILES = { "core", "ui", "attack", "features", "loop", "config" }
local REQUIRED = { core = true, ui = true, attack = true, features = true, loop = true }

if type(game.HttpGet) ~= "function" and not game.HttpGet then
	local ok, http = pcall(function() return game:GetService("HttpService") end)
	if not ok or not http then
		warn("[CURRYV4] no HttpService - this build cannot load remote files")
		return
	end
end

local function fetch(name)
	local url = BASE .. "src/" .. name .. ".lua" .. STAMP
	local ok, body = pcall(function()
		return game:HttpGet(url, true)
	end)
	if not ok or type(body) ~= "string" or body == "" then
		return nil, tostring(body)
	end
	if body:sub(1, 1) == "{" or body:find("404: Not Found", 1, true) then
		return nil, "404 at " .. url
	end
	return body
end

local function say(msg)
	print("[CURRYV4] " .. msg)
	local C = _G.CURRYV4
	if C and C.toast then
		pcall(C.toast, msg)
	end
end

local failed = {}

for _, name in ipairs(FILES) do
	local body, err = fetch(name)
	if not body then
		failed[name] = err
		if REQUIRED[name] then
			say("load stopped at " .. name .. ": " .. tostring(err))
			if _G.CURRYV4_UNLOAD then pcall(_G.CURRYV4_UNLOAD) end
			return
		end
		say("skipped " .. name .. " (optional)")
	else
		local chunk, compileErr = loadstring(body, "=CURRYV4/" .. name)
		if not chunk then
			failed[name] = tostring(compileErr)
			if REQUIRED[name] then
				say("syntax error in " .. name .. ": " .. tostring(compileErr))
				if _G.CURRYV4_UNLOAD then pcall(_G.CURRYV4_UNLOAD) end
				return
			end
			say("skipped " .. name .. " (optional)")
		else
			local ok, runErr = pcall(chunk)
			if not ok then
				failed[name] = tostring(runErr)
				if REQUIRED[name] then
					say(name .. " failed to start: " .. tostring(runErr))
					if _G.CURRYV4_UNLOAD then pcall(_G.CURRYV4_UNLOAD) end
					return
				end
				say("skipped " .. name .. " (optional)")
			end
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
