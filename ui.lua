--[[
	CURRYV4 :: src/ui.lua
	Black window, icon rail, checkbox rows with bind chips, expandable settings,
	search, footer actions, watermark, toast, draggable V dock.
	Builds every widget. Never starts a module by itself.
]]

local C = _G.CURRYV4
if not C or not C.make then error("CURRYV4: core not loaded", 0) end

local Players, UIS, TS = C.Players, C.UIS, C.TS
local TweenService = TS
local S, conns, rows, toggles, restores = C.S, C.conns, C.rows, C.toggles, C.restores
local make = C.make
local BG, PANEL, ROW, SUB, LINE = C.BG, C.PANEL, C.ROW, C.SUB, C.LINE
local TEXT, DIM, OFF, RED, REDD, WORD = C.TEXT, C.DIM, C.OFF, C.RED, C.REDD, C.WORD
local gui = C.gui
local vp, W, H = C.vp, C.W, C.H
local LP = C.LP

local sets = {}
local tracingGui = nil

local function rainbow(parent, x, y, size, h, z)
	local hold = make("Frame", {
		Parent = parent, BackgroundTransparency = 1, Position = UDim2.new(0, x, 0, y),
		Size = UDim2.new(0, math.ceil(size * 0.78 * #WORD), 0, h), ZIndex = z,
	})
	local set = {}
	for i = 1, #WORD do
		set[i] = make("TextLabel", {
			Parent = hold, Position = UDim2.new(0, (i - 1) * math.ceil(size * 0.78), 0, 0),
			Size = UDim2.new(0, math.ceil(size * 0.92), 0, h), BackgroundTransparency = 1,
			Text = WORD:sub(i, i), Font = Enum.Font.GothamBold, TextSize = size,
			TextColor3 = Color3.fromHSV((i - 1) / #WORD, 0.9, 1),
			TextXAlignment = Enum.TextXAlignment.Left, ZIndex = z,
		})
	end
	table.insert(sets, set)
end

C.win = make("Frame", {
	Parent = gui, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.45),
	Size = UDim2.fromOffset(W, H), BackgroundColor3 = BG, BorderSizePixel = 0,
	ClipsDescendants = true, ZIndex = 30,
})
make("UIStroke", { Color = LINE, Thickness = 1, Parent = C.win })

local head = make("Frame", {
	Parent = C.win, Size = UDim2.new(1, 0, 0, 32), BackgroundColor3 = PANEL, BorderSizePixel = 0, ZIndex = 31,
})
make("Frame", {
	Parent = head, Position = UDim2.new(0, 0, 1, -1), Size = UDim2.new(1, 0, 0, 1),
	BackgroundColor3 = LINE, BorderSizePixel = 0, ZIndex = 32,
})
rainbow(head, 11, 6, 15, 20, 33)

local headBtn = function(glyph, xo, cb)
	local b = make("TextButton", {
		Parent = head, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, xo, 0, 7),
		Size = UDim2.fromOffset(18, 18), BackgroundTransparency = 1, Text = glyph,
		Font = Enum.Font.GothamBold, TextSize = 14, TextColor3 = DIM, AutoButtonColor = false, ZIndex = 34,
	})
	b.MouseButton1Click:Connect(cb)
	return b
end
headBtn("x", -8, function() C.win.Visible = false end)
headBtn("-", -28, function() C.win.Visible = false end)

local perf = make("TextLabel", {
	Parent = head, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -52, 0, 6),
	Size = UDim2.fromOffset(76, 20), BackgroundTransparency = 1, Text = "0 fps  0ms",
	Font = Enum.Font.Code, TextSize = 11, TextColor3 = DIM, TextXAlignment = Enum.TextXAlignment.Right, ZIndex = 34,
})

local rail = make("Frame", {
	Parent = C.win, Position = UDim2.new(0, 0, 0, 32), Size = UDim2.new(0, 44, 1, -52),
	BackgroundColor3 = PANEL, BorderSizePixel = 0, ZIndex = 31,
})
make("Frame", {
	Parent = rail, Position = UDim2.new(1, -1, 0, 0), Size = UDim2.new(0, 1, 1, 0),
	BackgroundColor3 = LINE, BorderSizePixel = 0, ZIndex = 32,
})

local search = make("TextBox", {
	Parent = C.win, Position = UDim2.new(0, 44, 0, 32), Size = UDim2.new(1, -44, 0, 22),
	BackgroundColor3 = SUB, BorderSizePixel = 0, Font = Enum.Font.Gotham, TextSize = 11,
	TextColor3 = TEXT, PlaceholderText = "  search modules", PlaceholderColor3 = DIM,
	Text = "", TextXAlignment = Enum.TextXAlignment.Left, ClearTextOnFocus = false, ZIndex = 33,
})
make("Frame", {
	Parent = C.win, Position = UDim2.new(0, 44, 0, 54), Size = UDim2.new(1, -44, 0, 1),
	BackgroundColor3 = LINE, BorderSizePixel = 0, ZIndex = 32,
})

local list = make("ScrollingFrame", {
	Parent = C.win, Position = UDim2.new(0, 44, 0, 55), Size = UDim2.new(1, -44, 1, -75),
	BackgroundTransparency = 1, BorderSizePixel = 0, CanvasSize = UDim2.new(),
	AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollBarThickness = 2,
	ScrollBarImageColor3 = REDD, ScrollingDirection = Enum.ScrollingDirection.Y, ZIndex = 32,
})
make("UIListLayout", { Parent = list, SortOrder = Enum.SortOrder.LayoutOrder })
make("UIPadding", { Parent = list, PaddingLeft = UDim.new(0, 6), PaddingRight = UDim.new(0, 8), PaddingTop = UDim.new(0, 4) })

local catHead = make("TextLabel", {
	Parent = list, Size = UDim2.new(1, 0, 0, 20), BackgroundTransparency = 1, Text = "",
	Font = Enum.Font.GothamBold, TextSize = 10, TextColor3 = RED,
	TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 33,
})

local foot = make("Frame", {
	Parent = C.win, AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 0, 1, 0),
	Size = UDim2.new(1, 0, 0, 20), BackgroundColor3 = PANEL, BorderSizePixel = 0, ZIndex = 31,
})
make("Frame", {
	Parent = foot, Position = UDim2.new(0, 0, 0, 0), Size = UDim2.new(1, 0, 0, 1),
	BackgroundColor3 = LINE, BorderSizePixel = 0, ZIndex = 32,
})
local note = make("TextLabel", {
	Parent = foot, Position = UDim2.new(0, 46, 0, 0), Size = UDim2.new(0, 120, 1, 0),
	BackgroundTransparency = 1, Text = "26 studs / 36 hitreg", Font = Enum.Font.Code,
	TextSize = 10, TextColor3 = DIM, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 33,
})
local act = {}
local fbtn = function(txt, xo, cb)
	local b = make("TextButton", {
		Parent = foot, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, xo, 0.5, 0),
		Size = UDim2.fromOffset(52, 14), BackgroundTransparency = 1, Text = txt,
		Font = Enum.Font.GothamBold, TextSize = 10, TextColor3 = DIM, AutoButtonColor = false, ZIndex = 33,
	})
	b.MouseButton1Click:Connect(cb)
end
fbtn("PANIC", -8, function() if act.panic then act.panic() end end)
fbtn("SAVE", -62, function() if act.save then act.save() end end)
fbtn("LOAD", -104, function() if act.load then act.load() end end)

local cats, catBtns, catPages = {}, {}, {}

local function newCat(name, glyph)
	local b = make("TextButton", {
		Parent = rail, Position = UDim2.new(0, 0, 0, #catBtns * 34 + 4), Size = UDim2.new(1, -1, 0, 30),
		BackgroundColor3 = PANEL, BorderSizePixel = 0, Text = glyph, Font = Enum.Font.GothamBold,
		TextSize = 13, TextColor3 = DIM, AutoButtonColor = false, ZIndex = 33,
	})
	local bar = make("Frame", {
		Parent = b, Size = UDim2.new(0, 2, 1, 0), BackgroundColor3 = RED, BorderSizePixel = 0,
		Visible = false, ZIndex = 34,
	})
	table.insert(catBtns, b)
	local i = #catBtns
	b.MouseButton1Click:Connect(function()
		openCat = name
		catHead.Text = string.upper(name)
		for j = 1, #catBtns do
			local on = j == i
			catBtns[j].TextColor3 = on and TEXT or DIM
			catBtns[j].BackgroundColor3 = on and ROW or PANEL
			catBtns[j]:FindFirstChildOfClass("Frame").Visible = on
			catPages[j].Visible = on
		end
		search.Text = ""
	end)
	cats[name] = {}
	return name
end

local function pageFor()
	return catPages[#catPages]
end

local function addPage(name)
	local p = make("Frame", {
		Parent = list, Size = UDim2.fromScale(1, 0), BackgroundTransparency = 1,
		AutomaticSize = Enum.AutomaticSize.Y, Visible = false, ZIndex = 32,
	})
	make("UIListLayout", { Parent = p, SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 2) })
	table.insert(catPages, p)
	return p
end

local bindFnLater = {}
local function addModule(name, opts)
	opts = opts or {}
	local cat = opts.cat or "Misc"
	local row = make("Frame", {
		Parent = currentParent or pageFor(), Size = UDim2.new(1, 0, 0, 24), BackgroundColor3 = ROW,
		BorderSizePixel = 0, ZIndex = 33,
	})
	local box = make("TextButton", {
		Parent = row, Position = UDim2.new(0, 7, 0.5, -6), Size = UDim2.fromOffset(12, 12),
		BackgroundColor3 = OFF, BorderSizePixel = 0, Text = "", AutoButtonColor = false, ZIndex = 34,
	})
	make("UIStroke", { Color = LINE, Thickness = 1, Parent = box })
	local tick = make("Frame", {
		Parent = box, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(6, 6), BackgroundColor3 = Color3.fromRGB(255, 255, 255),
		BorderSizePixel = 0, Visible = false, ZIndex = 35,
	})
	make("TextLabel", {
		Parent = row, Position = UDim2.new(0, 26, 0, 0), Size = UDim2.new(1, -80, 1, 0),
		BackgroundTransparency = 1, Text = name, Font = Enum.Font.Gotham, TextSize = 12,
		TextColor3 = Color3.fromRGB(196, 196, 196), TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 34,
	})
	local label = row:FindFirstChildOfClass("TextLabel")

	local on = false
	local sub
	local entry = { name = name:lower(), row = row, sub = sub, set = function() end }

	local function paint()
		box.BackgroundColor3 = on and RED or OFF
		label.TextColor3 = on and Color3.fromRGB(255, 255, 255) or Color3.fromRGB(196, 196, 196)
		tick.Visible = on
	end

	local function set(v, fire)
		on = v
		entry.on = v
		entry.label = name
		paint()
		if fire ~= false and opts.cb then opts.cb(v) end
	end
	entry.set = set

	box.MouseButton1Click:Connect(function() set(not on) end)
	toggles[name] = function() set(not on) end
	table.insert(rows, entry)

	if opts.settings then
		sub = make("Frame", {
			Parent = currentParent or pageFor(), Size = UDim2.new(1, 0, 0, 0), BackgroundColor3 = SUB,
			BorderSizePixel = 0, Visible = false, AutomaticSize = Enum.AutomaticSize.Y, ZIndex = 33,
		})
		make("UIListLayout", { Parent = sub, SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 2) })
		make("UIPadding", { Parent = sub, PaddingTop = UDim.new(0, 3), PaddingBottom = UDim.new(0, 3) })
		make("Frame", {
			Parent = sub, Size = UDim2.new(0, 2, 1, 0), BackgroundColor3 = REDD, BorderSizePixel = 0, ZIndex = 34,
		})
		local arrow = make("TextButton", {
			Parent = row, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -6, 0.5, 0),
			Size = UDim2.fromOffset(16, 16), BackgroundTransparency = 1, Text = "v",
			Font = Enum.Font.GothamBold, TextSize = 10, TextColor3 = DIM, AutoButtonColor = false, ZIndex = 34,
		})
		arrow.MouseButton1Click:Connect(function()
			sub.Visible = not sub.Visible
			arrow.Text = sub.Visible and "^" or "v"
			arrow.TextColor3 = sub.Visible and TEXT or DIM
		end)
		entry.sub = sub
		currentParent = sub
		opts.settings(sub)
		currentParent = nil
		table.insert(rows, { name = name:lower(), row = sub, isSub = true })
	end

	local chip = make("TextButton", {
		Parent = row, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -26, 0.5, 0),
		Size = UDim2.fromOffset(20, 13), BackgroundColor3 = SUB, BorderSizePixel = 0, Text = "",
		Font = Enum.Font.Code, TextSize = 9, TextColor3 = DIM, AutoButtonColor = false, ZIndex = 34,
	})
	opts.keys = chip
	bindFnLater[chip] = toggles[name]
	chip.MouseButton1Click:Connect(function()
		capturing = chip
		chip.Text = "..."
		chip.TextColor3 = RED
	end)

	if opts.def then set(true) end
	return entry
end

local function addSlider(parent, label, min, max, def, cb)
	local row = make("Frame", {
		Parent = parent, Size = UDim2.new(1, 0, 0, 30), BackgroundColor3 = SUB, BorderSizePixel = 0, ZIndex = 33,
	})
	make("UIPadding", { Parent = row, PaddingLeft = UDim.new(0, 12) })
	local lbl = make("TextLabel", {
		Parent = row, Position = UDim2.new(0, 0, 0, 4), Size = UDim2.new(1, -46, 0, 13),
		BackgroundTransparency = 1, Text = label, Font = Enum.Font.Gotham, TextSize = 11,
		TextColor3 = Color3.fromRGB(170, 170, 170), TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 34,
	})
	local val = make("TextLabel", {
		Parent = row, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -10, 0, 4),
		Size = UDim2.fromOffset(40, 13), BackgroundTransparency = 1, Text = tostring(def),
		Font = Enum.Font.Code, TextSize = 11, TextColor3 = RED,
		TextXAlignment = Enum.TextXAlignment.Right, ZIndex = 34,
	})
	local track = make("Frame", {
		Parent = row, Position = UDim2.new(0, 0, 0, 22), Size = UDim2.new(1, -12, 0, 3),
		BackgroundColor3 = OFF, BorderSizePixel = 0, ZIndex = 34,
	})
	local fill = make("Frame", {
		Parent = track, Size = UDim2.new((def - min) / (max - min), 0, 1, 0),
		BackgroundColor3 = RED, BorderSizePixel = 0, ZIndex = 35,
	})
	local knob = make("Frame", {
		Parent = track, AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new((def - min) / (max - min), 0, 0.5, 0),
		Size = UDim2.fromOffset(7, 9), BackgroundColor3 = Color3.fromRGB(240, 240, 240),
		BorderSizePixel = 0, ZIndex = 36,
	})

	local function put(px)
		local rel = math.clamp((px - track.AbsolutePosition.X) / math.max(track.AbsoluteSize.X, 1), 0, 1)
		local v = math.floor(min + rel * (max - min) + 0.5)
		fill.Size = UDim2.new(rel, 0, 1, 0)
		knob.Position = UDim2.new(rel, 0, 0.5, 0)
		val.Text = tostring(v)
		cb(v)
	end

	local press = false
	track.InputBegan:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
			press = true
			put(i.Position.X)
		end
	end)
	table.insert(conns, UIS.InputChanged:Connect(function(i)
		if not press then return end
		if i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch then
			put(i.Position.X)
		end
	end))
	table.insert(conns, UIS.InputEnded:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
			press = false
		end
	end))
	return row
end

local function addButton(parent, label, cb)
	local b = make("TextButton", {
		Parent = parent, Size = UDim2.new(1, 0, 0, 24), BackgroundColor3 = ROW, BorderSizePixel = 0,
		Text = label, Font = Enum.Font.GothamBold, TextSize = 11, TextColor3 = TEXT,
		AutoButtonColor = false, ZIndex = 33,
	})
	b.MouseButton1Click:Connect(cb)
	return b
end


-- ===== watermark =====
C.markGui = make("ScreenGui", {
	Name = "CURRYV4_WM", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 991, Parent = gui.Parent,
})
C.mark = make("Frame", {
	Parent = C.markGui, Position = UDim2.new(0, 8, 0, 8), Size = UDim2.new(0, 120, 0, 0),
	BackgroundColor3 = BG, BorderSizePixel = 0, AutomaticSize = Enum.AutomaticSize.Y, Visible = true, ZIndex = 5,
})
make("UIStroke", { Color = LINE, Thickness = 1, Parent = C.mark })
make("Frame", {
	Parent = C.mark, Size = UDim2.new(1, 0, 0, 1), BackgroundColor3 = RED, BorderSizePixel = 0, ZIndex = 6,
})
rainbow(C.mark, 6, 5, 12, 16, 7)
local markList = make("TextLabel", {
	Parent = C.mark, Position = UDim2.new(0, 0, 0, 22), Size = UDim2.new(1, -10, 0, 0),
	BackgroundTransparency = 1, Text = "", Font = Enum.Font.Code, TextSize = 11,
	TextColor3 = TEXT, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top,
	AutomaticSize = Enum.AutomaticSize.Y, ZIndex = 6,
})

task.spawn(function()
	while gui.Parent do
		task.wait(0.4)
		if S.watermark then
			local out = {}
			for _, e in ipairs(rows) do
				if e.on and not e.isSub and e.label then table.insert(out, e.label) end
			end
			markList.Text = "  " .. table.concat(out, "\n  ")
		end
	end
end)

-- ===== toast =====
local function toast(msg)
	local f = make("Frame", {
		Parent = gui, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -14),
		Size = UDim2.fromOffset(190, 24), BackgroundColor3 = PANEL, BorderSizePixel = 0, ZIndex = 60,
	})
	make("UIStroke", { Color = LINE, Thickness = 1, Parent = f })
	make("Frame", { Parent = f, Size = UDim2.new(0, 2, 1, 0), BackgroundColor3 = RED, BorderSizePixel = 0, ZIndex = 61 })
	local tx = make("TextLabel", {
		Parent = f, Position = UDim2.new(0, 8, 0, 0), Size = UDim2.new(1, -8, 1, 0), BackgroundTransparency = 1,
		Text = msg, Font = Enum.Font.Gotham, TextSize = 11, TextColor3 = TEXT,
		TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 61,
	})
	task.delay(1.8, function()
		local ti = TweenInfo.new(0.25)
		TS:Create(f, ti, { BackgroundTransparency = 1 }):Play()
		TS:Create(tx, ti, { TextTransparency = 1 }):Play()
		task.wait(0.3)
		f:Destroy()
	end)
end

-- ===== search =====
search:GetPropertyChangedSignal("Text"):Connect(function()
	local q = search.Text:lower():gsub("^%s+", ""):gsub("%s+$", "")
	if q == "" then
		for _, p in ipairs(catPages) do p.Visible = false end
		local idx = openCat and table.find(openCat and { "Combat", "Blatant", "Render", "World", "Utility" } or {}, openCat) or 1
		catPages[idx].Visible = true
		for _, e in ipairs(rows) do
			e.row.Visible = true
			if e.isSub and e.sub then e.row.Visible = false end
		end
		return
	end
	for _, p in ipairs(catPages) do p.Visible = true end
	for _, e in ipairs(rows) do
		local hit = e.name:find(q, 1, true) ~= nil
		if e.isSub then
			e.row.Visible = false
		else
			e.row.Visible = hit
			if e.sub then
				e.sub.Visible = hit and e.sub.Visible
			end
		end
	end
end)

-- ===== keybinds =====
local chipBinds, bindFn, keyName = {}, {}, {}
for chip, fn in pairs(bindFnLater) do bindFn[chip] = fn end
local shortName = function(k) return (k:gsub("Enum.KeyCode.", ""):gsub("Enum.UserInputType.", ""):sub(1, 4)) end

table.insert(conns, UIS.InputBegan:Connect(function(i, gp)
	if gp then return end
	local k = tostring(i.KeyCode)
	if k == "Enum.KeyCode.Unknown" then k = tostring(i.UserInputType) end
	if capturing then
		local chip = capturing
		capturing = nil
		chipBinds[chip] = k
		chip.Text = shortName(k)
		chip.TextColor3 = TEXT
		return
	end
	for chip, bound in pairs(chipBinds) do
		if bound == k and bindFn[chip] then bindFn[chip]() end
	end
end))

-- ===== drag =====
local drag, dStart, dFrom = false, nil, nil
head.InputBegan:Connect(function(i)
	if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
		drag, dStart, dFrom = true, i.Position, C.win.Position
		table.insert(conns, i.Changed:Connect(function()
			if i.UserInputState == Enum.UserInputState.End then drag = false end
		end))
	end
end)
table.insert(conns, UIS.InputChanged:Connect(function(i)
	if not drag then return end
	if i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch then
		local d = i.Position - dStart
		C.win.Position = UDim2.new(dFrom.X.Scale, dFrom.X.Offset + d.X, dFrom.Y.Scale, dFrom.Y.Offset + d.Y)
	end
end))

-- ===== dock =====
local dockMoved = false
local dock = make("TextButton", {
	Parent = gui, Name = "Dock", AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -12, 1, -100),
	Size = UDim2.fromOffset(36, 36), BackgroundColor3 = BG, BorderSizePixel = 0, Text = "V",
	Font = Enum.Font.GothamBold, TextSize = 16, TextColor3 = RED, AutoButtonColor = false, ZIndex = 40,
})
make("UIStroke", { Color = REDD, Thickness = 1, Parent = dock })

dock.InputBegan:Connect(function(i)
	if i.UserInputType ~= Enum.UserInputType.MouseButton1 and i.UserInputType ~= Enum.UserInputType.Touch then return end
	local s0, f0 = i.Position, dock.Position
	dockMoved = false
	local mv = UIS.InputChanged:Connect(function(m)
		if m.UserInputType ~= Enum.UserInputType.MouseMovement and m.UserInputType ~= Enum.UserInputType.Touch then return end
		local d = m.Position - s0
		if math.abs(d.X) > 6 or math.abs(d.Y) > 6 then dockMoved = true end
		dock.Position = UDim2.new(f0.X.Scale, f0.X.Offset + d.X, f0.Y.Scale, f0.Y.Offset + d.Y)
	end)
	local en
	en = UIS.InputEnded:Connect(function(m)
		if m.UserInputType == Enum.UserInputType.MouseButton1 or m.UserInputType == Enum.UserInputType.Touch then
			mv:Disconnect(); en:Disconnect()
		end
	end)
end)
dock.MouseButton1Click:Connect(function()
	if dockMoved then dockMoved = false return end
	C.win.Visible = not C.win.Visible
end)

-- ===== perf readout =====
task.spawn(function()
	local fps, last = 60, os.clock()
	while gui.Parent do
		task.wait(0.5)
		local d = os.clock() - last
		last = os.clock()
		if d > 0 then fps = math.floor(0.5 / d + 0.5) end
		local ping = 0
		pcall(function()
			ping = math.floor(Stats.Network.ServerStatsItem["Data Ping"]:GetValue())
		end)
		perf.Text = string.format("%d fps  %dms", fps, ping)
	end
end)

-- ===== KA readout =====
task.spawn(function()
	while gui.Parent do
		task.wait(2)
		if S.ka then
			print(string.format("[CURRYV4] KA swings=%d ok=%d remote=%s range=%d los=%s blocked=%d/%d",
				C.tryCount, C.okCount, C.attackRemote and C.attackRemote.Name or "none", S.kaRange,
				S.los and "on" or "off", C.losBlocked, C.losChecks))
			C.tryCount, C.okCount, C.losBlocked, C.losChecks = 0, 0, 0, 0
		end
	end
end)

-- ===== beds =====
function collectBeds()
	bedCache = {}
	for _, d in ipairs(workspace:GetDescendants()) do
		if d:IsA("Model") and d.Name:lower():find("bed", 1, true)
			and not d.Name:lower():find("bedrock", 1, true) and d:FindFirstChildWhichIsA("BasePart") then
			table.insert(bedCache, d)
		end
	end
end

local function ownBed(bed)
	if not LP.Team then return false end
	local a = bed:GetAttribute("Team") or bed:GetAttribute("TeamName")
	if type(a) == "string" and a ~= "" then
		return a:lower() == LP.Team.Name:lower()
	end
	return bed.Name:lower():find(LP.Team.Name:lower(), 1, true) ~= nil
end

-- ===== tracers =====
C.tracerGui = make("ScreenGui", {
	Name = "CURRYV4_TR", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 5, Parent = gui.Parent,
})


-- ===== first tab =====
catHead.Text = "COMBAT"
catBtns[1].TextColor3 = TEXT
catBtns[1].BackgroundColor3 = ROW
catBtns[1]:FindFirstChildOfClass("Frame").Visible = true
catPages[1].Visible = true


C.rainbow = rainbow
C.addModule, C.addSlider, C.addButton = addModule, addSlider, addButton
C.newCat, C.addPage, C.pageFor = newCat, addPage, pageFor
C.toast, C.act, C.note = toast, act, note
C.catBtns, C.catPages, C.catHead = catBtns, catPages, catHead
C.open = function()
	C.win.Visible = true
end
