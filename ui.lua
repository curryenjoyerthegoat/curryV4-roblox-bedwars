--[[
	CURRYV4 :: src/ui.lua
	Honey-style shell: rounded cards, honey accent, pill tabs, sliding open.
	Builds every widget and keeps the module API that features.lua calls.
	Never starts a module by itself.
]]

local C = _G.CURRYV4
if not C or not C.make then error("CURRYV4: core not loaded", 0) end

local Players, UIS, TS = C.Players, C.UIS, C.TS
local S, conns, rows, toggles = C.S, C.conns, C.rows, C.toggles
local make = C.make
local WORD = C.WORD
local gui = C.gui
local vp, W, H = C.vp, C.W, C.H
local LP = C.LP

-- palette: honey on near-black
local SHELL   = Color3.fromRGB(13, 12, 11)
local BAR     = Color3.fromRGB(17, 16, 14)
local CARD    = Color3.fromRGB(23, 22, 20)
local CARD_ON = Color3.fromRGB(31, 28, 23)
local WELL    = Color3.fromRGB(15, 14, 13)
local HAIR    = Color3.fromRGB(42, 39, 34)
local TEXT    = Color3.fromRGB(236, 231, 223)
local SOFT    = Color3.fromRGB(178, 170, 158)
local DIM     = Color3.fromRGB(122, 114, 103)
local OFF     = Color3.fromRGB(48, 44, 38)
local HONEY   = Color3.fromRGB(245, 176, 66)
local HONEY_L = Color3.fromRGB(255, 208, 126)
local INK     = Color3.fromRGB(26, 18, 5)

local sets = {}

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
			TextColor3 = Color3.fromHSV((i - 1) / #WORD, 0.85, 1),
			TextXAlignment = Enum.TextXAlignment.Left, ZIndex = z,
		})
	end
	table.insert(sets, set)
end

task.spawn(function()
	local t = 0
	while gui.Parent do
		t = (t + 0.012) % 1
		for _, set in ipairs(sets) do
			for i, l in ipairs(set) do
				l.TextColor3 = Color3.fromHSV(((i - 1) / #set + t) % 1, 0.85, 1)
			end
		end
		task.wait(0.1)
	end
end)

-- ===== window =====
C.win = make("Frame", {
	Parent = gui, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.45),
	Size = UDim2.fromOffset(W, H), BackgroundColor3 = SHELL, BorderSizePixel = 0,
	ClipsDescendants = true, ZIndex = 30, Visible = true,
})
make("UICorner", { CornerRadius = UDim.new(0, 16), Parent = C.win })
local shellStroke = make("UIStroke", { Color = HAIR, Thickness = 1, Parent = C.win })
local scale = make("UIScale", { Scale = 0.94, Parent = C.win })

local head = make("Frame", {
	Parent = C.win, Size = UDim2.new(1, 0, 0, 66), BackgroundColor3 = BAR, BorderSizePixel = 0, ZIndex = 31,
})
make("Frame", {
	Parent = head, Position = UDim2.new(0, 0, 1, -1), Size = UDim2.new(1, 0, 0, 1),
	BackgroundColor3 = HAIR, BorderSizePixel = 0, ZIndex = 32,
})
local glow = make("Frame", {
	Parent = head, Position = UDim2.new(0, 0, 0, 0), Size = UDim2.new(1, 0, 0, 34),
	BackgroundColor3 = Color3.fromRGB(120, 90, 40), BorderSizePixel = 0, ZIndex = 31,
})
make("UIGradient", {
	Parent = glow, Rotation = 90,
	Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.55),
		NumberSequenceKeypoint.new(1, 1),
	}),
})
glow.BackgroundTransparency = 0.55

rainbow(head, 16, 13, 19, 24, 35)

local sub = make("TextLabel", {
	Parent = head, Position = UDim2.new(0, 16, 0, 39), Size = UDim2.new(1, -90, 0, 13),
	BackgroundTransparency = 1, Text = "BEDWARS  ·  reach 26  ·  hitreg 36",
	Font = Enum.Font.Code, TextSize = 10, TextColor3 = DIM,
	TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 35,
})

local function headBtn(glyph, xo, cb)
	local b = make("TextButton", {
		Parent = head, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, xo, 0, 12),
		Size = UDim2.fromOffset(24, 24), BackgroundColor3 = WELL, BorderSizePixel = 0, Text = glyph,
		Font = Enum.Font.GothamBold, TextSize = 13, TextColor3 = DIM, AutoButtonColor = false, ZIndex = 36,
	})
	make("UICorner", { CornerRadius = UDim.new(0, 7), Parent = b })
	b.MouseEnter:Connect(function() b.BackgroundColor3 = CARD_ON; b.TextColor3 = TEXT end)
	b.MouseLeave:Connect(function() b.BackgroundColor3 = WELL; b.TextColor3 = DIM end)
	b.MouseButton1Click:Connect(cb)
	return b
end

headBtn("x", -12, function() C.win.Visible = false end)
headBtn("–", -42, function() C.win.Visible = false end)

-- ===== search =====
local searchWrap = make("Frame", {
	Parent = C.win, Position = UDim2.new(0, 12, 0, 74), Size = UDim2.new(1, -24, 0, 30),
	BackgroundColor3 = WELL, BorderSizePixel = 0, ZIndex = 32,
})
make("UICorner", { CornerRadius = UDim.new(1, 0), Parent = searchWrap })
make("UIStroke", { Color = HAIR, Thickness = 1, Parent = searchWrap })
make("TextLabel", {
	Parent = searchWrap, Position = UDim2.new(0, 11, 0, 0), Size = UDim2.fromOffset(14, 30),
	BackgroundTransparency = 1, Text = "⌕", Font = Enum.Font.Gotham, TextSize = 15,
	TextColor3 = DIM, ZIndex = 33,
})
local search = make("TextBox", {
	Parent = searchWrap, Position = UDim2.new(0, 29, 0, 0), Size = UDim2.new(1, -40, 1, 0),
	BackgroundTransparency = 1, Font = Enum.Font.Gotham, TextSize = 11, TextColor3 = TEXT,
	PlaceholderText = "search modules", PlaceholderColor3 = DIM, Text = "",
	TextXAlignment = Enum.TextXAlignment.Left, ClearTextOnFocus = false, ZIndex = 33,
})

-- ===== tabs =====
local tabRow = make("ScrollingFrame", {
	Parent = C.win, Position = UDim2.new(0, 0, 0, 110), Size = UDim2.new(1, 0, 0, 30),
	BackgroundTransparency = 1, BorderSizePixel = 0, CanvasSize = UDim2.new(),
	AutomaticCanvasSize = Enum.AutomaticSize.X, ScrollBarThickness = 0,
	ScrollingDirection = Enum.ScrollingDirection.X, ZIndex = 32,
})
make("UIPadding", { Parent = tabRow, PaddingLeft = UDim.new(0, 12), PaddingRight = UDim.new(0, 12) })
make("UIListLayout", {
	Parent = tabRow, FillDirection = Enum.FillDirection.Horizontal,
	SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 6),
	VerticalAlignment = Enum.VerticalAlignment.Center,
})

-- ===== content =====
local list = make("ScrollingFrame", {
	Parent = C.win, Position = UDim2.new(0, 0, 0, 146), Size = UDim2.new(1, 0, 1, -180),
	BackgroundTransparency = 1, BorderSizePixel = 0, CanvasSize = UDim2.new(),
	AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollBarThickness = 3,
	ScrollBarImageColor3 = HAIR, ScrollingDirection = Enum.ScrollingDirection.Y, ZIndex = 32,
})
make("UIListLayout", { Parent = list, SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 5) })
make("UIPadding", { Parent = list, PaddingLeft = UDim.new(0, 12), PaddingRight = UDim.new(0, 12), PaddingBottom = UDim.new(0, 8) })

local catHead = make("TextLabel", {
	Parent = list, Size = UDim2.new(1, 0, 0, 18), BackgroundTransparency = 1, Text = "",
	Font = Enum.Font.Code, TextSize = 10, TextColor3 = HONEY,
	TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 33,
})

-- ===== footer =====
local foot = make("Frame", {
	Parent = C.win, AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 0, 1, 0),
	Size = UDim2.new(1, 0, 0, 34), BackgroundColor3 = BAR, BorderSizePixel = 0, ZIndex = 31,
})
make("Frame", {
	Parent = foot, Position = UDim2.new(0, 0, 0, 0), Size = UDim2.new(1, 0, 0, 1),
	BackgroundColor3 = HAIR, BorderSizePixel = 0, ZIndex = 32,
})
local note = make("TextLabel", {
	Parent = foot, Position = UDim2.new(0, 12, 0, 0), Size = UDim2.new(0, 70, 1, 0),
	BackgroundTransparency = 1, Text = "26 / 36", Font = Enum.Font.Code,
	TextSize = 10, TextColor3 = DIM, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 33,
})
local perf = make("TextLabel", {
	Parent = foot, Position = UDim2.new(0, 86, 0, 0), Size = UDim2.new(0, 58, 1, 0),
	BackgroundTransparency = 1, Text = "0 fps  0 ms", Font = Enum.Font.Code, TextSize = 10,
	TextColor3 = DIM, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 33,
})

local act = {}

local function fbtn(txt, xo, cb)
	local b = make("TextButton", {
		Parent = foot, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, xo, 0.5, 0),
		Size = UDim2.fromOffset(40, 20), BackgroundColor3 = WELL, BorderSizePixel = 0, Text = txt,
		Font = Enum.Font.GothamBold, TextSize = 9, TextColor3 = SOFT, AutoButtonColor = false, ZIndex = 33,
	})
	make("UICorner", { CornerRadius = UDim.new(0, 6), Parent = b })
	b.MouseButton1Click:Connect(cb)
	return b
end

fbtn("PANIC", -10, function() if act.panic then act.panic() end end)
fbtn("SAVE", -54, function() if act.save then act.save() end end)
fbtn("LOAD", -98, function() if act.load then act.load() end end)

-- ===== categories =====
local cats, catBtns, catPages, catPills = {}, {}, {}, {}
local currentParent = nil
local openCat = nil

local function newCat(name, glyph)
	local pill = make("TextButton", {
		Parent = tabRow, Size = UDim2.fromOffset(64, 24), BackgroundColor3 = CARD, BorderSizePixel = 0,
		Text = string.upper(name), Font = Enum.Font.GothamBold, TextSize = 9, TextColor3 = DIM,
		AutoButtonColor = false, ZIndex = 33,
	})
	make("UICorner", { CornerRadius = UDim.new(1, 0), Parent = pill })
	make("UIStroke", { Color = HAIR, Thickness = 1, Parent = pill })

	local dot = make("TextLabel", {
		Parent = pill, Position = UDim2.new(0, 8, 0, 0), Size = UDim2.fromOffset(6, 24),
		BackgroundTransparency = 1, Text = glyph, Font = Enum.Font.GothamBold, TextSize = 8,
		TextColor3 = HONEY, Visible = false, ZIndex = 34,
	})

	table.insert(catBtns, pill)
	table.insert(catPills, dot)
	local i = #catBtns
	pill.MouseButton1Click:Connect(function()
		openCat = name
		catHead.Text = string.upper(name)
		search.Text = ""
		for j = 1, #catBtns do
			local on = j == i
			catBtns[j].BackgroundColor3 = on and HONEY or CARD
			catBtns[j].TextColor3 = on and INK or DIM
			catPills[j].Visible = on
			catPages[j].Visible = on
		end
	end)
	cats[name] = {}
	return name
end

local function pageFor()
	return catPages[#catPages]
end

local function addPage()
	local p = make("Frame", {
		Parent = list, Size = UDim2.fromScale(1, 0), BackgroundTransparency = 1,
		AutomaticSize = Enum.AutomaticSize.Y, Visible = false, ZIndex = 32,
	})
	make("UIListLayout", { Parent = p, SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 5) })
	table.insert(catPages, p)
	return p
end

-- ===== widgets =====
local bindFnLater = {}
local capturing = nil

local function addModule(name, opts)
	opts = opts or {}
	local card = make("TextButton", {
		Parent = currentParent or pageFor(), Size = UDim2.new(1, 0, 0, 44), BackgroundColor3 = CARD,
		BorderSizePixel = 0, Text = "", AutoButtonColor = false, AutomaticSize = Enum.AutomaticSize.Y, ZIndex = 33,
	})
	make("UICorner", { CornerRadius = UDim.new(0, 10), Parent = card })
	local edge = make("UIStroke", { Color = HAIR, Thickness = 1, Parent = card })
	make("UIListLayout", { Parent = card, SortOrder = Enum.SortOrder.LayoutOrder })
	local pad = make("UIPadding", { Parent = card, PaddingBottom = UDim.new(0, 2) })

	local top = make("Frame", {
		Parent = card, Size = UDim2.new(1, 0, 0, 44), BackgroundTransparency = 1, ZIndex = 34,
	})
	local accent = make("Frame", {
		Parent = top, Position = UDim2.new(0, 0, 0, 11), Size = UDim2.fromOffset(3, 22),
		BackgroundColor3 = OFF, BorderSizePixel = 0, ZIndex = 35,
	})
	make("UICorner", { CornerRadius = UDim.new(1, 0), Parent = accent })

	local label = make("TextLabel", {
		Parent = top, Position = UDim2.new(0, 14, 0, 8), Size = UDim2.new(1, -110, 0, 16),
		BackgroundTransparency = 1, Text = name, Font = Enum.Font.GothamBold, TextSize = 12,
		TextColor3 = TEXT, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 35,
	})
	local hint = make("TextLabel", {
		Parent = top, Position = UDim2.new(0, 14, 0, 24), Size = UDim2.new(1, -110, 0, 12),
		BackgroundTransparency = 1, Text = opts.settings and "tap v for settings" or "toggle",
		Font = Enum.Font.Code, TextSize = 9, TextColor3 = DIM,
		TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 35,
	})

	local sw = make("Frame", {
		Parent = top, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -12, 0.5, 0),
		Size = UDim2.fromOffset(34, 18), BackgroundColor3 = OFF, BorderSizePixel = 0, ZIndex = 35,
	})
	make("UICorner", { CornerRadius = UDim.new(1, 0), Parent = sw })
	local knob = make("Frame", {
		Parent = sw, AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 2, 0.5, 0),
		Size = UDim2.fromOffset(13, 13), BackgroundColor3 = SOFT, BorderSizePixel = 0, ZIndex = 36,
	})
	make("UICorner", { CornerRadius = UDim.new(1, 0), Parent = knob })

	local on = false
	local subFrame
	local entry = { name = name:lower(), label = name, row = card, isSub = false }

	local function paint()
		TS:Create(sw, TweenInfo.new(0.12), { BackgroundColor3 = on and HONEY or OFF }):Play()
		TS:Create(knob, TweenInfo.new(0.12), {
			Position = UDim2.new(0, on and 18 or 2, 0.5, 0),
			BackgroundColor3 = on and INK or SOFT,
		}):Play()
		TS:Create(accent, TweenInfo.new(0.12), { BackgroundColor3 = on and HONEY or OFF }):Play()
		edge.Color = on and Color3.fromRGB(72, 58, 30) or HAIR
		card.BackgroundColor3 = on and CARD_ON or CARD
	end

	local function set(v, fire)
		on = v
		entry.on = v
		paint()
		if fire ~= false and opts.cb then opts.cb(v) end
	end
	entry.set = set

	card.MouseButton1Click:Connect(function() set(not on) end)
	toggles[name] = function() set(not on) end
	table.insert(rows, entry)

	if opts.settings then
		subFrame = make("Frame", {
			Parent = card, Size = UDim2.new(1, -20, 0, 0), BackgroundColor3 = WELL,
			BorderSizePixel = 0, Visible = false, AutomaticSize = Enum.AutomaticSize.Y, ZIndex = 34,
		})
		make("UICorner", { CornerRadius = UDim.new(0, 8), Parent = subFrame })
		make("UIListLayout", { Parent = subFrame, SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 4) })
		make("UIPadding", {
			Parent = subFrame, PaddingTop = UDim.new(0, 6), PaddingBottom = UDim.new(0, 6),
			PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 8),
		})

		local arrow = make("TextButton", {
			Parent = top, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -52, 0.5, 0),
			Size = UDim2.fromOffset(18, 18), BackgroundTransparency = 1, Text = "v",
			Font = Enum.Font.GothamBold, TextSize = 10, TextColor3 = DIM, AutoButtonColor = false, ZIndex = 36,
		})
		arrow.MouseButton1Click:Connect(function()
			subFrame.Visible = not subFrame.Visible
			arrow.Text = subFrame.Visible and "^" or "v"
			arrow.TextColor3 = subFrame.Visible and HONEY or DIM
			TS:Create(pad, TweenInfo.new(0.15), {
				PaddingBottom = UDim.new(0, subFrame.Visible and 7 or 2),
			}):Play()
		end)

		entry.sub = subFrame
		currentParent = subFrame
		opts.settings(subFrame)
		currentParent = nil
	end

	local chip = make("TextButton", {
		Parent = top, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -76, 0.5, 0),
		Size = UDim2.fromOffset(24, 15), BackgroundColor3 = WELL, BorderSizePixel = 0, Text = "",
		Font = Enum.Font.Code, TextSize = 9, TextColor3 = DIM, AutoButtonColor = false, ZIndex = 36,
	})
	make("UICorner", { CornerRadius = UDim.new(0, 4), Parent = chip })
	bindFnLater[chip] = toggles[name]
	chip.MouseButton1Click:Connect(function()
		capturing = chip
		chip.Text = "…"
		chip.TextColor3 = HONEY
	end)

	if opts.def then set(true) end
	return entry
end

local function addSlider(parent, label, min, max, def, cb)
	local wrap = make("Frame", {
		Parent = parent, Size = UDim2.new(1, 0, 0, 36), BackgroundTransparency = 1, ZIndex = 34,
	})
	local lbl = make("TextLabel", {
		Parent = wrap, Position = UDim2.new(0, 2, 0, 1), Size = UDim2.new(1, -44, 0, 12),
		BackgroundTransparency = 1, Text = label, Font = Enum.Font.Gotham, TextSize = 10,
		TextColor3 = SOFT, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 35,
	})
	local val = make("TextLabel", {
		Parent = wrap, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -2, 0, 0),
		Size = UDim2.fromOffset(38, 14), BackgroundColor3 = CARD, BorderSizePixel = 0, Text = tostring(def),
		Font = Enum.Font.Code, TextSize = 10, TextColor3 = HONEY, ZIndex = 35,
	})
	make("UICorner", { CornerRadius = UDim.new(0, 4), Parent = val })

	local track = make("Frame", {
		Parent = wrap, Position = UDim2.new(0, 2, 0, 26), Size = UDim2.new(1, -4, 0, 5),
		BackgroundColor3 = OFF, BorderSizePixel = 0, ZIndex = 35,
	})
	make("UICorner", { CornerRadius = UDim.new(1, 0), Parent = track })
	local fill = make("Frame", {
		Parent = track, Size = UDim2.new((def - min) / (max - min), 0, 1, 0),
		BackgroundColor3 = HONEY, BorderSizePixel = 0, ZIndex = 36,
	})
	make("UICorner", { CornerRadius = UDim.new(1, 0), Parent = fill })
	local knob = make("Frame", {
		Parent = track, AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new((def - min) / (max - min), 0, 0.5, 0),
		Size = UDim2.fromOffset(13, 13), BackgroundColor3 = HONEY_L, BorderSizePixel = 0, ZIndex = 37,
	})
	make("UICorner", { CornerRadius = UDim.new(1, 0), Parent = knob })
	make("UIStroke", { Color = INK, Thickness = 1, Parent = knob })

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
	return wrap
end

local function addButton(parent, label, cb)
	local b = make("TextButton", {
		Parent = parent, Size = UDim2.new(1, 0, 0, 32), BackgroundColor3 = CARD, BorderSizePixel = 0,
		Text = label, Font = Enum.Font.GothamBold, TextSize = 11, TextColor3 = TEXT,
		AutoButtonColor = false, ZIndex = 33,
	})
	make("UICorner", { CornerRadius = UDim.new(0, 9), Parent = b })
	make("UIStroke", { Color = HAIR, Thickness = 1, Parent = b })
	b.MouseButton1Click:Connect(cb)
	return b
end

-- ===== watermark =====
C.markGui = make("ScreenGui", {
	Name = "CURRYV4_WM", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 991, Parent = gui.Parent,
})
C.mark = make("Frame", {
	Parent = C.markGui, Position = UDim2.new(0, 10, 0, 10), Size = UDim2.new(0, 132, 0, 0),
	BackgroundColor3 = SHELL, BorderSizePixel = 0, AutomaticSize = Enum.AutomaticSize.Y,
	Visible = true, ZIndex = 5,
})
make("UICorner", { CornerRadius = UDim.new(0, 10), Parent = C.mark })
make("UIStroke", { Color = HAIR, Thickness = 1, Parent = C.mark })
rainbow(C.mark, 10, 8, 11, 15, 7)
make("Frame", {
	Parent = C.mark, Position = UDim2.new(0, 10, 0, 26), Size = UDim2.new(1, -20, 0, 1),
	BackgroundColor3 = HAIR, BorderSizePixel = 0, ZIndex = 6,
})
local markList = make("TextLabel", {
	Parent = C.mark, Position = UDim2.new(0, 10, 0, 32), Size = UDim2.new(1, -20, 0, 0),
	BackgroundTransparency = 1, Text = "", Font = Enum.Font.Code, TextSize = 10,
	TextColor3 = SOFT, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Top,
	AutomaticSize = Enum.AutomaticSize.Y, ZIndex = 6,
})
make("UIPadding", { Parent = C.mark, PaddingBottom = UDim.new(0, 8) })

task.spawn(function()
	while gui.Parent do
		task.wait(0.4)
		if C.mark.Visible then
			local out = {}
			for _, e in ipairs(rows) do
				if e.on and not e.isSub and e.label then table.insert(out, e.label) end
			end
			markList.Text = table.concat(out, "\n")
		end
	end
end)

-- ===== toast =====
local function toast(msg)
	local f = make("Frame", {
		Parent = gui, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -16),
		Size = UDim2.fromOffset(210, 32), BackgroundColor3 = SHELL, BorderSizePixel = 0, ZIndex = 60,
	})
	make("UICorner", { CornerRadius = UDim.new(0, 10), Parent = f })
	make("UIStroke", { Color = HAIR, Thickness = 1, Parent = f })
	make("Frame", {
		Parent = f, Position = UDim2.new(0, 0, 0, 6), Size = UDim2.fromOffset(3, 20),
		BackgroundColor3 = HONEY, BorderSizePixel = 0, ZIndex = 61,
	})
	local tx = make("TextLabel", {
		Parent = f, Position = UDim2.new(0, 12, 0, 0), Size = UDim2.new(1, -14, 1, 0),
		BackgroundTransparency = 1, Text = msg, Font = Enum.Font.Gotham, TextSize = 11,
		TextColor3 = TEXT, TextXAlignment = Enum.TextXAlignment.Left, ZIndex = 61,
	})
	f.BackgroundTransparency = 1
	tx.TextTransparency = 1
	TS:Create(f, TweenInfo.new(0.18), { BackgroundTransparency = 0 }):Play()
	TS:Create(tx, TweenInfo.new(0.18), { TextTransparency = 0 }):Play()
	task.delay(1.9, function()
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
		for i, p in ipairs(catPages) do p.Visible = (catBtns[i] and catBtns[i].BackgroundColor3 == HONEY) end
		for _, e in ipairs(rows) do
			e.row.Visible = true
			if e.isSub and e.sub then e.sub.Visible = false end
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
			if e.sub then e.sub.Visible = false end
		end
	end
end)

-- ===== keybinds =====
local chipBinds, bindFn = {}, {}
for chip, fn in pairs(bindFnLater) do bindFn[chip] = fn end
local function shortName(k)
	return (k:gsub("Enum.KeyCode.", ""):gsub("Enum.UserInputType.", ""):sub(1, 4))
end

table.insert(conns, UIS.InputBegan:Connect(function(i, gp)
	if gp then return end
	local k = tostring(i.KeyCode)
	if k == "Enum.KeyCode.Unknown" then k = tostring(i.UserInputType) end
	if capturing then
		local chip = capturing
		capturing = nil
		chipBinds[chip] = k
		chip.Text = shortName(k)
		chip.TextColor3 = HONEY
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
	Parent = gui, Name = "Dock", AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -14, 1, -104),
	Size = UDim2.fromOffset(42, 42), BackgroundColor3 = HONEY, BorderSizePixel = 0, Text = "C",
	Font = Enum.Font.GothamBold, TextSize = 17, TextColor3 = INK, AutoButtonColor = false, ZIndex = 40,
})
make("UICorner", { CornerRadius = UDim.new(0, 13), Parent = dock })
make("UIStroke", { Color = HONEY_L, Thickness = 1, Transparency = 0.35, Parent = dock })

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
	if C.win.Visible then
		C.win.Visible = false
	else
		C.open()
	end
end)

-- ===== perf =====
task.spawn(function()
	local StatsSvc = game:GetService("Stats")
	local fps, last = 60, os.clock()
	while gui.Parent do
		task.wait(0.5)
		local d = os.clock() - last
		last = os.clock()
		if d > 0 then fps = math.floor(0.5 / d + 0.5) end
		local ping = 0
		pcall(function()
			ping = math.floor(StatsSvc.Network.ServerStatsItem["Data Ping"]:GetValue())
		end)
		perf.Text = string.format("%d fps  %d ms", fps, ping)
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
	local cache = C.bedCache
	for i = #cache, 1, -1 do cache[i] = nil end
	for _, d in ipairs(workspace:GetDescendants()) do
		if d:IsA("Model") and d.Name:lower():find("bed", 1, true)
			and not d.Name:lower():find("bedrock", 1, true) and d:FindFirstChildWhichIsA("BasePart") then
			table.insert(cache, d)
		end
	end
end

-- ===== tracers =====
C.tracerGui = make("ScreenGui", {
	Name = "CURRYV4_TR", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 5, Parent = gui.Parent,
})

-- ===== first tab =====
catHead.Text = "COMBAT"
catBtns[1].BackgroundColor3 = HONEY
catBtns[1].TextColor3 = INK
catPills[1].Visible = true
catPages[1].Visible = true
openCat = "Combat"

-- ===== exports =====
C.rainbow = rainbow
C.addModule, C.addSlider, C.addButton = addModule, addSlider, addButton
C.newCat, C.addPage, C.pageFor = newCat, addPage, pageFor
C.toast, C.act, C.note = toast, act, note
C.catBtns, C.catPages, C.catHead = catBtns, catPages, catHead
C.open = function()
	C.win.Visible = true
	scale.Scale = 0.94
	TS:Create(scale, TweenInfo.new(0.18, Enum.EasingStyle.Quad), { Scale = 1 }):Play()
end
task.spawn(function()
	TS:Create(scale, TweenInfo.new(0.22, Enum.EasingStyle.Quad), { Scale = 1 }):Play()
end)
