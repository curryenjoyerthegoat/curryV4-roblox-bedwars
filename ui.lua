--[[
	CURRYV4 :: src/ui.lua
	Port of AeroV4's guis/new.lua: same window shape, rows, components, notifications,
	tooltips, search, settings pane and mobile button. Rebranded CURRYV4, wired to the
	CURRYV4 module list instead of Aero's.

	Shapes it must keep for the rest of the build:
		C.newCat(name, glyph) / C.addPage() / C.addModule / C.addSlider / C.addButton
		C.toggles[name] / C.rows entries {name,label,on,set,row,sub,isSub}
		C.toast, C.open, C.note, C.mark, C.act, global win
]]

local C = _G.CURRYV4
if not C or not C.make then error("CURRYV4: core not loaded", 0) end

local Players, UIS, TS = C.Players, C.UIS, C.TS
local S, conns, rows, toggles = C.S, C.conns, C.rows, C.toggles
local make, WORD = C.make, C.WORD
local gui = C.gui
local LP = C.LP

local TweenInfo2 = TweenInfo.new(0.22, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
local uipallet = {
	Main = Color3.fromRGB(26, 25, 26),
	Text = Color3.fromRGB(200, 200, 200),
	Font = Font.fromEnum(Enum.Font.Arial),
	FontSemiBold = Font.fromEnum(Enum.Font.Arial, Enum.FontWeight.SemiBold),
	Tween = TweenInfo2,
}

local color = {}
function color.Dark(col, num)
	local h, s, v = col:ToHSV()
	return Color3.fromHSV(h, s, math.clamp(v + num, 0, 1))
end
function color.Light(col, num)
	local h, s, v = col:ToHSV()
	return Color3.fromHSV(h, s, math.clamp(v - num, 0, 1))
end

local accent = { Hue = 0.00, Sat = 0.85, Value = 0.92 }
local function accentColor()
	return Color3.fromHSV(accent.Hue, accent.Sat, accent.Value)
end

-- ===== assets =====
local ASSET = {
	close = "rbxassetid://14368309446",
	closemini = "rbxassetid://14368310467",
	expandright = "rbxassetid://14368316544",
	expandup = "rbxassetid://14368317595",
	expandicon = "rbxassetid://14368353032",
	bind = "rbxassetid://14368304734",
	bindbkg = "rbxassetid://14368305655",
	dots = "rbxassetid://14368314459",
	guisettings = "rbxassetid://14368318994",
	search = "rbxassetid://14425646684",
	add = "rbxassetid://14368300605",
	star = "rbxassetid://14368342301",
	combaticon = "rbxassetid://14368312652",
	blatanticon = "rbxassetid://14368306745",
	rendericon = "rbxassetid://14368350193",
	worldicon = "rbxassetid://14368362492",
	utilityicon = "rbxassetid://14368359107",
	notification = "rbxassetid://16738721069",
	info = "rbxassetid://14368324807",
	alert = "rbxassetid://14368301329",
	warning = "rbxassetid://14368361552",
	guislider = "rbxassetid://14368320020",
	guisliderrain = "rbxassetid://14368321228",
	colorpreview = "rbxassetid://14368311578",
	range = "rbxassetid://14368347435",
}
local function asset(name)
	return ASSET[name] or ""
end

-- ===== scaffolding =====
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.DisplayOrder = 990

local scaledgui = make("Frame", {
	Parent = gui, Name = "Scaled", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1,
})
local clickgui = make("Frame", {
	Parent = scaledgui, Name = "Click", Size = UDim2.fromScale(1, 1),
	BackgroundTransparency = 1, Visible = false,
})

local function autoScale()
	local vp = gui.AbsoluteSize
	if vp.X <= 0 or vp.Y <= 0 then return 1 end
	if UIS.TouchEnabled and not UIS.KeyboardEnabled then
		return math.clamp(vp.Y / 665, 0.55, 1)
	end
	return math.clamp(math.min(vp.X / 1600, vp.Y / 900), 0.7, 1)
end

local scale = make("UIScale", { Parent = scaledgui, Scale = autoScale() })
scaledgui.Size = UDim2.fromScale(1 / scale.Scale, 1 / scale.Scale)
table.insert(conns, gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
	scale.Scale = autoScale()
end))
table.insert(conns, scale:GetPropertyChangedSignal("Scale"):Connect(function()
	scaledgui.Size = UDim2.fromScale(1 / scale.Scale, 1 / scale.Scale)
end))

local modal = make("TextButton", {
	Parent = clickgui, BackgroundTransparency = 1, Text = "", Modal = true,
})

local notifications = make("Folder", { Parent = scaledgui, Name = "Notifications" })

local tooltip = make("TextLabel", {
	Parent = scaledgui, Name = "Tooltip", Position = UDim2.fromScale(-1, -1), ZIndex = 5,
	BackgroundColor3 = color.Dark(uipallet.Main, 0.02), Visible = false, Text = "",
	TextColor3 = color.Dark(uipallet.Text, 0.16), TextSize = 12, FontFace = uipallet.Font,
	TextXAlignment = Enum.TextXAlignment.Left, AutomaticSize = Enum.AutomaticSize.XY,
})
tooltip.BackgroundTransparency = 0
local toolBkg = make("Frame", {
	Parent = tooltip, Size = UDim2.new(1, -2, 1, -2), Position = UDim2.fromOffset(1, 1),
	ZIndex = 6, BackgroundTransparency = 1,
})
make("UICorner", { Parent = toolBkg, CornerRadius = UDim.new(0, 4) })
make("UIStroke", { Parent = toolBkg, Color = color.Light(uipallet.Main, 0.02) })
local toolPad = make("UIPadding", {
	Parent = tooltip, PaddingLeft = UDim.new(0, 6), PaddingRight = UDim.new(0, 6),
	PaddingTop = UDim.new(0, 4), PaddingBottom = UDim.new(0, 4),
})
local showTips = true

local function addTooltip(obj, text)
	if not text then return end
	obj.MouseEnter:Connect(function(x, y)
		if not showTips then return end
		local str = tostring(type(text) == "function" and text() or text)
		tooltip.Text = str
		local right = x + 16 + tooltip.AbsoluteSize.X > scaledgui.AbsoluteSize.X
		tooltip.Position = UDim2.fromOffset(
			(right and x - tooltip.AbsoluteSize.X - 16 or x + 16) / scale.Scale,
			(y + 11 - tooltip.AbsoluteSize.Y / 2) / scale.Scale
		)
		tooltip.Visible = true
	end)
	obj.MouseMoved:Connect(function(x, y)
		if not tooltip.Visible then return end
		local right = x + 16 + tooltip.AbsoluteSize.X > scaledgui.AbsoluteSize.X
		tooltip.Position = UDim2.fromOffset(
			(right and x - tooltip.AbsoluteSize.X - 16 or x + 16) / scale.Scale,
			(y + 11 - tooltip.AbsoluteSize.Y / 2) / scale.Scale
		)
	end)
	obj.MouseLeave:Connect(function() tooltip.Visible = false end)
end

local function addCorner(parent, r)
	return make("UICorner", { Parent = parent, CornerRadius = r or UDim.new(0, 9) })
end

local function addCloseButton(parent, offset)
	local b = make("ImageButton", {
		Parent = parent, Name = "Close", Size = UDim2.fromOffset(24, 24),
		Position = UDim2.new(1, -35, 0, offset or 9), BackgroundTransparency = 1,
		AutoButtonColor = false, Image = asset("close"),
		ImageColor3 = color.Light(uipallet.Text, 0.2), ImageTransparency = 0.5,
	})
	addCorner(b, UDim.new(1, 0))
	b.MouseEnter:Connect(function()
		b.ImageTransparency = 0.3
		b.BackgroundTransparency = 0.6
	end)
	b.MouseLeave:Connect(function()
		b.ImageTransparency = 0.5
		b.BackgroundTransparency = 1
	end)
	return b
end

-- ===== draggable =====
local function makeDraggable(obj, onlyHeader)
	obj.InputBegan:Connect(function(i)
		if i.UserInputType ~= Enum.UserInputType.MouseButton1
			and i.UserInputType ~= Enum.UserInputType.Touch then return end
		local base = obj.AbsolutePosition
		local from = obj.Position
		if onlyHeader and i.Position.Y - base.Y > 40 * scale.Scale then return end
		local moved = false
		local move
		move = UIS.InputChanged:Connect(function(m)
			if m.UserInputType ~= Enum.UserInputType.MouseMovement
				and m.UserInputType ~= Enum.UserInputType.Touch then return end
			local d = (m.Position - i.Position) / scale.Scale
			if d.Magnitude > 3 then moved = true end
			obj.Position = UDim2.fromOffset(from.X.Offset + d.X, from.Y.Offset + d.Y)
		end)
		local endConn
		endConn = UIS.InputEnded:Connect(function(m)
			if m.UserInputType == Enum.UserInputType.MouseButton1
				or m.UserInputType == Enum.UserInputType.Touch then
				move:Disconnect()
				endConn:Disconnect()
				obj:SetAttribute("Dragged", moved)
			end
		end)
	end)
end

-- ===== notifications =====
local stack = {}
local function notifSlot(k)
	return UDim2.new(1, 0, 1, -(29 + 78 * k))
end

local function restack()
	for k, n in ipairs(stack) do
		if n.Parent then
			TS:Create(n, TweenInfo.new(0.25, Enum.EasingStyle.Quad), { Position = notifSlot(k) }):Play()
		end
	end
end

local function toast(title, body, duration, kind)
	if C.notifOn == false then return end
	task.spawn(function()
		if not notifications.Parent then return end
		local n = make("ImageLabel", {
			Parent = notifications, Name = "Notification", BackgroundTransparency = 1,
			Size = UDim2.fromOffset(266, 75), Image = asset("notification"),
			ScaleType = Enum.ScaleType.Slice, SliceCenter = Rect.new(7, 7, 9, 9),
			AnchorPoint = Vector2.new(0, 0), ZIndex = 5, Visible = true,
		})
		table.insert(stack, n)
		n.Position = notifSlot(#stack)
		n.AnchorPoint = Vector2.new(1, 0)
		TS:Create(n, TweenInfo.new(0.4, Enum.EasingStyle.Exponential), { AnchorPoint = Vector2.new(0, 0) }):Play()

		local shadowIcon = make("ImageLabel", {
			Parent = n, Size = UDim2.fromOffset(60, 60), Position = UDim2.fromOffset(-5, -8),
			BackgroundTransparency = 1, ZIndex = 5,
			Image = asset(kind or "info"), ImageColor3 = Color3.new(0, 0, 0), ImageTransparency = 0.5,
		})
		make("ImageLabel", {
			Parent = shadowIcon, Size = UDim2.fromScale(1, 1), Position = UDim2.fromOffset(1, 1),
			BackgroundTransparency = 1, Image = shadowIcon.Image, ImageColor3 = Color3.new(1, 1, 1),
		})

		make("TextLabel", {
			Parent = n, Name = "Title", Size = UDim2.new(1, -56, 0, 20),
			Position = UDim2.fromOffset(46, 16), BackgroundTransparency = 1, ZIndex = 5,
			Text = title, TextXAlignment = Enum.TextXAlignment.Left,
			TextYAlignment = Enum.TextYAlignment.Top, TextColor3 = Color3.fromRGB(209, 209, 209),
			TextSize = 14, FontFace = uipallet.FontSemiBold,
		})
		make("TextLabel", {
			Parent = n, Name = "Body", Size = UDim2.new(1, -56, 1, -46),
			Position = UDim2.fromOffset(46, 36), BackgroundTransparency = 1, ZIndex = 5,
			Text = tostring(body or ""), TextXAlignment = Enum.TextXAlignment.Left,
			TextYAlignment = Enum.TextYAlignment.Top, TextWrapped = true,
			TextColor3 = Color3.fromRGB(170, 170, 170), TextSize = 12, FontFace = uipallet.Font,
		})
		local bar = make("Frame", {
			Parent = n, Name = "Progress", Size = UDim2.new(1, -13, 0, 2),
			Position = UDim2.new(0, 3, 1, -4), ZIndex = 5, BorderSizePixel = 0,
			BackgroundColor3 = accentColor(),
		})
		TS:Create(bar, TweenInfo.new(tonumber(duration) or 3, Enum.EasingStyle.Linear),
			{ Size = UDim2.fromOffset(0, 2) }):Play()

		task.delay(tonumber(duration) or 3, function()
			TS:Create(n, TweenInfo.new(0.4, Enum.EasingStyle.Exponential), { AnchorPoint = Vector2.new(1, 0) }):Play()
			task.wait(0.25)
			for i, v in ipairs(stack) do
				if v == n then table.remove(stack, i) break end
			end
			n:Destroy()
			restack()
		end)
	end)
end

function C.toast(msg)
	toast("CURRYV4", msg, 3)
end

-- ===== keybinds =====
local capturing = nil

table.insert(conns, UIS.InputBegan:Connect(function(i, busy)
	if busy then return end
	local k = tostring(i.KeyCode)
	if k == "Enum.KeyCode.Unknown" then k = tostring(i.UserInputType) end
	if capturing then
		local chip = capturing
		capturing = nil
		chip.Text = (k:gsub("Enum.KeyCode.", ""):gsub("Enum.UserInputType.", ""):sub(1, 4))
		chip.TextColor3 = accentColor()
		chip:SetAttribute("Bind", k)
		return
	end
	for _, e in ipairs(rows) do
		local chip = e.chip
		if chip and chip:GetAttribute("Bind") == k then e.set(not e.on) end
	end
end))

-- ===== components =====
local comp = {}

function comp.Button(settings, parent, api)
	local b = make("TextButton", {
		Parent = parent, Size = UDim2.new(1, 0, 0, 35), BorderSizePixel = 0,
		AutoButtonColor = false, Text = "", BackgroundColor3 = color.Dark(parent.BackgroundColor3, 0.02),
		Visible = settings.Visible ~= false,
	})
	addTooltip(b, settings.Tooltip)
	local bkg = make("Frame", {
		Parent = b, Size = UDim2.new(1, -20, 0, 27), Position = UDim2.fromOffset(10, 2),
		BackgroundColor3 = color.Light(uipallet.Main, 0.05),
	})
	addCorner(bkg)
	make("TextLabel", {
		Parent = bkg, Size = UDim2.new(1, -4, 1, -4), Position = UDim2.fromOffset(2, 2),
		BackgroundColor3 = uipallet.Main, Text = settings.Name,
		TextColor3 = color.Dark(uipallet.Text, 0.16), TextSize = 14, FontFace = uipallet.Font,
	})
	b.MouseEnter:Connect(function()
		bkg.BackgroundColor3 = color.Light(uipallet.Main, 0.0875)
	end)
	b.MouseLeave:Connect(function()
		bkg.BackgroundColor3 = color.Light(uipallet.Main, 0.05)
	end)
	b.MouseButton1Click:Connect(settings.Function or function() end)
	return b
end

function comp.Toggle(settings, parent, api)
	local api2 = { Enabled = false, Object = nil, Type = "Toggle" }
	local hovered = false
	local t = make("TextButton", {
		Parent = parent, Size = UDim2.new(1, 0, 0, 30), BorderSizePixel = 0,
		AutoButtonColor = false, Text = "          " .. settings.Name,
		TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = color.Dark(uipallet.Text, 0.16),
		TextSize = 14, FontFace = uipallet.Font, Visible = settings.Visible ~= false,
	})
	addTooltip(t, settings.Tooltip)
	local knob = make("Frame", {
		Parent = t, Size = UDim2.fromOffset(22, 12), Position = UDim2.new(1, -30, 0, 9),
		BackgroundColor3 = color.Light(uipallet.Main, 0.14),
	})
	addCorner(knob, UDim.new(1, 0))
	local dot = make("Frame", {
		Parent = knob, Size = UDim2.fromOffset(8, 8), Position = UDim2.fromOffset(2, 2),
		BackgroundColor3 = uipallet.Main,
	})
	addCorner(dot, UDim.new(1, 0))
	api2.Object = t

	function api2:Toggle()
		self.Enabled = not self.Enabled
		TS:Create(knob, uipallet.Tween, {
			BackgroundColor3 = self.Enabled and accentColor()
				or (hovered and color.Light(uipallet.Main, 0.37) or color.Light(uipallet.Main, 0.14)),
		}):Play()
		TS:Create(dot, uipallet.Tween, { Position = UDim2.fromOffset(self.Enabled and 12 or 2, 2) }):Play()
		if settings.Function then settings.Function(self.Enabled) end
	end

	t.MouseEnter:Connect(function()
		hovered = true
		if not api2.Enabled then knob.BackgroundColor3 = color.Light(uipallet.Main, 0.37) end
	end)
	t.MouseLeave:Connect(function()
		hovered = false
		if not api2.Enabled then knob.BackgroundColor3 = color.Light(uipallet.Main, 0.14) end
	end)
	t.MouseButton1Click:Connect(function() api2:Toggle() end)

	if settings.Default then api2:Toggle() end
	return api2
end

function comp.Slider(settings, parent, api)
	local min, max = settings.Min or 0, settings.Max or 1
	local value = settings.Default or min
	local decimal = settings.Decimal or 1
	local function ratio(v)
		local span = max - min
		if span == 0 then return 0 end
		return math.clamp((v - min) / span, 0, 1)
	end
	local api2 = { Value = value, Object = nil, Type = "Slider" }

	local wrap = make("TextButton", {
		Parent = parent, Size = UDim2.new(1, 0, 0, 50), BorderSizePixel = 0,
		AutoButtonColor = false, Text = "", Visible = settings.Visible ~= false,
		BackgroundColor3 = color.Dark(uipallet.Main, 0.02),
	})
	addTooltip(wrap, settings.Tooltip)
	make("TextLabel", {
		Parent = wrap, Size = UDim2.fromOffset(90, 30), Position = UDim2.fromOffset(10, 2),
		BackgroundTransparency = 1, Text = settings.Name,
		TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = color.Dark(uipallet.Text, 0.16),
		TextSize = 11, FontFace = uipallet.Font,
	})
	local label = make("TextLabel", {
		Parent = wrap, Size = UDim2.fromOffset(60, 15), Position = UDim2.new(1, -69, 0, 9),
		BackgroundTransparency = 1, Text = tostring(value),
		TextXAlignment = Enum.TextXAlignment.Right, TextColor3 = color.Dark(uipallet.Text, 0.16),
		TextSize = 11, FontFace = uipallet.Font,
	})
	local track = make("Frame", {
		Parent = wrap, Size = UDim2.new(1, -20, 0, 2), Position = UDim2.fromOffset(10, 37),
		BackgroundColor3 = color.Light(uipallet.Main, 0.034),
	})
	local fill = make("Frame", {
		Parent = track, Size = UDim2.fromScale(math.clamp(ratio(value), 0.04, 0.96), 1),
		BackgroundColor3 = accentColor(), BorderSizePixel = 0,
	})
	local holder = make("Frame", {
		Parent = fill, Size = UDim2.fromOffset(24, 4), AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(1, 0.5), BackgroundColor3 = wrap.BackgroundColor3,
	})
	local knob = make("Frame", {
		Parent = holder, Size = UDim2.fromOffset(14, 14), AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5), BackgroundColor3 = accentColor(),
	})
	addCorner(knob, UDim.new(1, 0))
	api2.Object = wrap

	function api2:SetValue(v, pos, final)
		v = tonumber(v)
		if not v then return end
		local changed = self.Value ~= v
		self.Value = math.floor(v * decimal + 0.5) / decimal
		TS:Create(fill, uipallet.Tween, { Size = UDim2.fromScale(math.clamp(pos or ratio(self.Value), 0.04, 0.96), 1) }):Play()
		label.Text = tostring(self.Value)
		if (changed or final) and settings.Function then settings.Function(self.Value) end
	end

	wrap.InputBegan:Connect(function(i)
		if i.UserInputType ~= Enum.UserInputType.MouseButton1
			and i.UserInputType ~= Enum.UserInputType.Touch then return end
		if i.Position.Y - wrap.AbsolutePosition.Y < 20 * scale.Scale then return end
		local function place(x)
			local p = math.clamp((x - track.AbsolutePosition.X) / math.max(track.AbsoluteSize.X, 1), 0, 1)
			api2:SetValue(min + (max - min) * p, p)
		end
		place(i.Position.X)
		local move
		move = UIS.InputChanged:Connect(function(m)
			if m.UserInputType == Enum.UserInputType.MouseMovement
				or m.UserInputType == Enum.UserInputType.Touch then place(m.Position.X) end
		end)
		local done
		done = UIS.InputEnded:Connect(function(m)
			if m.UserInputType == Enum.UserInputType.MouseButton1
				or m.UserInputType == Enum.UserInputType.Touch then
				move:Disconnect()
				done:Disconnect()
			end
		end)
	end)
	knob.MouseEnter:Connect(function() knob.Size = UDim2.fromOffset(16, 16) end)
	knob.MouseLeave:Connect(function() knob.Size = UDim2.fromOffset(14, 14) end)
	return api2
end

function comp.Dropdown(settings, parent, api)
	local list = settings.List or { "None" }
	local api2 = { Value = list[1], Object = nil, Type = "Dropdown" }
	local open = false

	local wrap = make("TextButton", {
		Parent = parent, Size = UDim2.new(1, 0, 0, 40), BorderSizePixel = 0,
		AutoButtonColor = false, Text = "", Visible = settings.Visible ~= false,
		BackgroundColor3 = color.Dark(uipallet.Main, 0.02),
	})
	addTooltip(wrap, settings.Tooltip or settings.Name)
	local bkg = make("Frame", {
		Parent = wrap, Size = UDim2.new(1, -20, 1, -9), Position = UDim2.fromOffset(10, 4),
		BackgroundColor3 = color.Light(uipallet.Main, 0.034),
	})
	addCorner(bkg, UDim.new(0, 6))
	local head = make("TextButton", {
		Parent = bkg, Size = UDim2.new(1, -2, 1, -2), Position = UDim2.fromOffset(1, 1),
		BackgroundColor3 = uipallet.Main, AutoButtonColor = false, Text = "",
	})
	addCorner(head, UDim.new(0, 6))
	local title = make("TextLabel", {
		Parent = head, Size = UDim2.new(1, 0, 0, 29), BackgroundTransparency = 1,
		Text = "          " .. settings.Name .. " - " .. api2.Value,
		TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = color.Dark(uipallet.Text, 0.16),
		TextSize = 13, TextTruncate = Enum.TextTruncate.AtEnd, FontFace = uipallet.Font,
	})
	local arrow = make("ImageLabel", {
		Parent = head, Size = UDim2.fromOffset(4, 8), Position = UDim2.new(1, -17, 0, 11),
		BackgroundTransparency = 1, Image = asset("expandright"),
		ImageColor3 = Color3.fromRGB(140, 140, 140), Rotation = 90,
	})
	local body
	api2.Object = wrap

	function api2:SetValue(v)
		self.Value = v
		title.Text = "          " .. settings.Name .. " - " .. v
		if body then
			body:Destroy()
			body = nil
			arrow.Rotation = 90
			wrap.Size = UDim2.new(1, 0, 0, 40)
		end
		if settings.Function then settings.Function(v) end
	end

	head.MouseButton1Click:Connect(function()
		open = not open
		if not open then
			if body then body:Destroy() body = nil end
			arrow.Rotation = 90
			wrap.Size = UDim2.new(1, 0, 0, 40)
			return
		end
		arrow.Rotation = 270
		body = make("Frame", { Parent = head, BackgroundTransparency = 1, Position = UDim2.fromOffset(0, 27) })
		local lay = make("UIListLayout", { Parent = body })
		local n = 0
		for _, v in ipairs(list) do
			if v ~= api2.Value then
				n += 1
				local o = make("TextButton", {
					Parent = body, Size = UDim2.new(1, 0, 0, 26), LayoutOrder = n,
					BackgroundColor3 = uipallet.Main, BorderSizePixel = 0, AutoButtonColor = false,
					Text = "          " .. v, TextXAlignment = Enum.TextXAlignment.Left,
					TextColor3 = color.Dark(uipallet.Text, 0.16), TextSize = 13,
					TextTruncate = Enum.TextTruncate.AtEnd, FontFace = uipallet.Font,
				})
				o.MouseEnter:Connect(function() o.BackgroundColor3 = color.Light(uipallet.Main, 0.02) end)
				o.MouseLeave:Connect(function() o.BackgroundColor3 = uipallet.Main end)
				o.MouseButton1Click:Connect(function() api2:SetValue(v) end)
			end
		end
		body.Size = UDim2.new(1, 0, 0, n * 26)
		wrap.Size = UDim2.new(1, 0, 0, 40 + 28 + n * 26)
	end)
	wrap.MouseEnter:Connect(function() bkg.BackgroundColor3 = color.Light(uipallet.Main, 0.0875) end)
	wrap.MouseLeave:Connect(function() bkg.BackgroundColor3 = color.Light(uipallet.Main, 0.034) end)
	return api2
end

function comp.Divider(_settings, parent, _api, text)
	local d = make("Frame", {
		Parent = parent, Size = UDim2.new(1, 0, 0, 1),
		BackgroundColor3 = color.Light(uipallet.Main, 0.02), BorderSizePixel = 0,
	})
	if text then
		local l = make("TextLabel", {
			Parent = d, Size = UDim2.fromOffset(200, 22), BackgroundTransparency = 1,
			Text = "          " .. text:upper(), TextXAlignment = Enum.TextXAlignment.Left,
			TextColor3 = color.Dark(uipallet.Text, 0.43), TextSize = 9, FontFace = uipallet.Font,
			Position = UDim2.fromOffset(0, -11),
		})
		d.Position = UDim2.fromOffset(0, 22)
		d.Parent = parent
		l.Parent = parent
	end
	return d
end

-- ===== rows =====
local currentCat = nil
local currentParent = nil
local cats = {}

local function newCat(name, glyph)
	local cat = { Name = name, Expanded = false, modules = {} }

	local win = make("TextButton", {
		Parent = clickgui, Name = name .. "Category", Size = UDim2.fromOffset(220, 41),
		Position = UDim2.fromOffset(236, 60), BackgroundColor3 = uipallet.Main,
		AutoButtonColor = false, Visible = false, Text = "",
	})
	addCorner(win)
	makeDraggable(win, true)
	make("UIStroke", { Parent = win, Color = color.Light(uipallet.Main, 0.04) })

	local iconName = ({ Combat = "combaticon", Blatant = "blatanticon", Render = "rendericon",
		World = "worldicon", Utility = "utilityicon" })[name]
	local icon = make("ImageLabel", {
		Parent = win, Size = UDim2.fromOffset(14, 14), AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, 13, 0.5, 0), BackgroundTransparency = 1,
		Image = iconName and asset(iconName) or "", ImageColor3 = uipallet.Text,
	})
	local title = make("TextLabel", {
		Parent = win, Size = UDim2.new(1, -84, 0, 41), Position = UDim2.fromOffset(35, 0),
		BackgroundTransparency = 1, Text = name, TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd, TextColor3 = uipallet.Text,
		TextSize = 13, FontFace = uipallet.Font,
	})

	local arrowBtn = make("TextButton", {
		Parent = win, Size = UDim2.fromOffset(28, 40), Position = UDim2.new(1, -29, 0, 0),
		BackgroundTransparency = 1, Text = "",
	})
	local arrow = make("ImageLabel", {
		Parent = arrowBtn, Size = UDim2.fromOffset(9, 4), Position = UDim2.fromOffset(9, 18),
		BackgroundTransparency = 1, Image = asset("expandup"),
		ImageColor3 = Color3.fromRGB(140, 140, 140), Rotation = 180,
	})

	local children = make("ScrollingFrame", {
		Parent = win, Name = "Children", Size = UDim2.new(1, 0, 1, -41),
		Position = UDim2.fromOffset(0, 37), BackgroundTransparency = 1,
		BorderSizePixel = 0, Visible = false, ScrollBarThickness = 2,
		ScrollBarImageTransparency = 0.75, CanvasSize = UDim2.new(),
	})
	make("UIListLayout", { Parent = children, SortOrder = Enum.SortOrder.LayoutOrder })
	local pad = make("UIPadding", { Parent = children, PaddingLeft = UDim.new(0, 4), PaddingRight = UDim.new(0, 4) })

	table.insert(conns, children.UIListLayout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
		children.CanvasSize = UDim2.fromOffset(0, children.UIListLayout.AbsoluteContentSize.Y / scale.Scale)
		if cat.Expanded then
			win.Size = UDim2.fromOffset(220, math.min(41 + children.UIListLayout.AbsoluteContentSize.Y / scale.Scale, 601))
		end
	end))

	function cat.Expand()
		cat.Expanded = not cat.Expanded
		children.Visible = cat.Expanded
		TS:Create(arrow, TweenInfo.new(0.25, Enum.EasingStyle.Quart), { Rotation = cat.Expanded and 0 or 180 }):Play()
		win.Size = UDim2.fromOffset(220, cat.Expanded
			and math.min(41 + children.UIListLayout.AbsoluteContentSize.Y / scale.Scale, 601)
			or 41)
	end

	arrowBtn.MouseButton1Click:Connect(function() cat.Expand() end)
	arrowBtn.MouseEnter:Connect(function() arrow.ImageColor3 = Color3.fromRGB(220, 220, 220) end)
	arrowBtn.MouseLeave:Connect(function() arrow.ImageColor3 = Color3.fromRGB(140, 140, 140) end)

	win.InputBegan:Connect(function(i)
		if i.UserInputType ~= Enum.UserInputType.MouseButton1
			and i.UserInputType ~= Enum.UserInputType.Touch then return end
		if i.Position.Y - win.AbsolutePosition.Y > 41 * scale.Scale then return end
		if i.Position.X - win.AbsolutePosition.X > 29 * scale.Scale
			and i.Position.X - win.AbsolutePosition.X < 200 * scale.Scale then return end
		task.delay(0.05, function()
			if win:GetAttribute("Dragged") ~= true then cat.Expand() end
		end)
	end)

	cat.Object = win
	cat.Children = children
	cat.Icon = icon
	cat.Title = title
	cats[name] = cat
	currentCat = cat
	return name
end

local function addPage()
	return currentCat
end

local function addModule(name, opts)
	opts = opts or {}
	local parent = currentParent or (currentCat and currentCat.Children)
	if not parent then return nil end

	local row
	if currentParent then
		local api2 = { Enabled = false, Type = "Toggle" }
		local hovered = false
		row = make("TextButton", {
			Parent = parent, Size = UDim2.new(1, 0, 0, 30), BorderSizePixel = 0,
			AutoButtonColor = false, Text = "        " .. name,
			TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = color.Dark(uipallet.Text, 0.16),
			TextSize = 13, FontFace = uipallet.Font, BackgroundColor3 = uipallet.Main,
			AutomaticSize = Enum.AutomaticSize.Y,
		})
		local knob = make("Frame", {
			Parent = row, Size = UDim2.fromOffset(22, 12), Position = UDim2.new(1, -30, 0, 9),
			BackgroundColor3 = color.Light(uipallet.Main, 0.14),
		})
		addCorner(knob, UDim.new(1, 0))
		local dot = make("Frame", {
			Parent = knob, Size = UDim2.fromOffset(8, 8), Position = UDim2.fromOffset(2, 2),
			BackgroundColor3 = uipallet.Main,
		})
		addCorner(dot, UDim.new(1, 0))

		local entry = { name = name:lower(), label = name, row = row, on = false, isSub = true }
		function entry.set(v, fire)
			entry.on = v
			api2.Enabled = v
			TS:Create(knob, uipallet.Tween, {
				BackgroundColor3 = v and accentColor() or color.Light(uipallet.Main, 0.14),
			}):Play()
			TS:Create(dot, uipallet.Tween, { Position = UDim2.fromOffset(v and 12 or 2, 2) }):Play()
			row.TextColor3 = v and uipallet.Text or color.Dark(uipallet.Text, 0.16)
			if fire ~= false and opts.cb then opts.cb(v) end
		end
		row.MouseEnter:Connect(function() hovered = true if not entry.on then row.TextColor3 = uipallet.Text end end)
		row.MouseLeave:Connect(function() hovered = false if not entry.on then row.TextColor3 = color.Dark(uipallet.Text, 0.16) end end)
		row.MouseButton1Click:Connect(function() entry.set(not entry.on) end)
		toggles[name] = function() entry.set(not entry.on) end
		table.insert(rows, entry)
		if opts.def then entry.set(true) end
		return entry
	end

	-- top level: full Aero row
	row = make("TextButton", {
		Parent = parent, Size = UDim2.new(1, 0, 0, 40), BackgroundColor3 = uipallet.Main,
		BorderSizePixel = 0, AutoButtonColor = false, Text = "",
		TextXAlignment = Enum.TextXAlignment.Left, TextColor3 = color.Dark(uipallet.Text, 0.16),
		TextSize = 14, FontFace = uipallet.Font,
	})
	addTooltip(row, opts.tooltip or name)
	local title = make("TextLabel", {
		Parent = row, Size = UDim2.new(1, -51, 1, 0), Position = UDim2.fromOffset(16, 0),
		BackgroundTransparency = 1, Text = name, TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd, TextColor3 = row.TextColor3,
		TextSize = 14, FontFace = uipallet.Font,
	})
	local gradient = make("UIGradient", { Parent = row, Rotation = 90, Enabled = false })
	local divider = make("Frame", {
		Parent = row, Size = UDim2.new(1, 0, 0, 1), Position = UDim2.new(0, 0, 1, -1),
		BackgroundColor3 = Color3.fromRGB(48, 48, 48), BorderSizePixel = 0, Visible = false,
	})

	local dotsBtn = make("TextButton", {
		Parent = row, Size = UDim2.fromOffset(25, 40), Position = UDim2.new(1, -25, 0, 0),
		BackgroundTransparency = 1, Text = "",
	})
	local dots = make("ImageLabel", {
		Parent = dotsBtn, Size = UDim2.fromOffset(3, 16), Position = UDim2.fromOffset(4, 12),
		BackgroundTransparency = 1, Image = asset("dots"),
		ImageColor3 = color.Light(uipallet.Main, 0.37),
	})

	local chip = make("TextButton", {
		Parent = row, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -36, 0, 9),
		Size = UDim2.fromOffset(20, 21), BackgroundColor3 = Color3.new(1, 1, 1),
		BackgroundTransparency = 0.92, AutoButtonColor = false, Text = "",
		FontFace = uipallet.Font, TextSize = 12, TextColor3 = color.Dark(uipallet.Text, 0.43),
		Visible = UIS.TouchEnabled,
	})
	addCorner(chip, UDim.new(0, 4))
	chip.MouseButton1Click:Connect(function()
		capturing = chip
		chip.Text = "..."
		chip.TextColor3 = accentColor()
	end)

	local children = make("Frame", {
		Parent = parent, Size = UDim2.new(1, 0, 0, 0), BackgroundColor3 = color.Dark(uipallet.Main, 0.02),
		Visible = false, AutomaticSize = Enum.AutomaticSize.Y,
	})
	make("UIListLayout", { Parent = children, SortOrder = Enum.SortOrder.LayoutOrder })
	make("UIPadding", {
		Parent = children, PaddingLeft = UDim.new(0, 4), PaddingRight = UDim.new(0, 4),
		PaddingTop = UDim.new(0, 4), PaddingBottom = UDim.new(0, 4),
	})

	local entry = { name = name:lower(), label = name, row = row, on = false, isSub = false,
		sub = children, chip = chip }
	entry.childCount = 0

	function entry.set(v, fire)
		entry.on = v
		gradient.Enabled = v
		divider.Visible = v
		row.BackgroundColor3 = v and accentColor() or (row:GetAttribute("Hover") and color.Light(uipallet.Main, 0.02) or uipallet.Main)
		row.TextColor3 = v and Color3.fromRGB(25, 25, 25) or (row:GetAttribute("Hover") and uipallet.Text or color.Dark(uipallet.Text, 0.16))
		title.TextColor3 = row.TextColor3
		dots.ImageColor3 = v and Color3.fromRGB(50, 50, 50) or color.Light(uipallet.Main, 0.37)
		chip.TextColor3 = v and Color3.fromRGB(35, 35, 35) or color.Dark(uipallet.Text, 0.43)
		if fire ~= false and opts.cb then opts.cb(v) end
	end

	row.MouseEnter:Connect(function()
		row:SetAttribute("Hover", true)
		if not entry.on then
			row.BackgroundColor3 = color.Light(uipallet.Main, 0.02)
			title.TextColor3 = uipallet.Text
		end
		chip.Visible = true
	end)
	row.MouseLeave:Connect(function()
		row:SetAttribute("Hover", false)
		if not entry.on then
			row.BackgroundColor3 = uipallet.Main
			title.TextColor3 = color.Dark(uipallet.Text, 0.16)
		end
		chip.Visible = UIS.TouchEnabled or chip.Text ~= ""
	end)

	local function toggleChildren()
		children.Visible = not children.Visible
		dots.ImageColor3 = children.Visible and uipallet.Text or (entry.on and Color3.fromRGB(50, 50, 50) or color.Light(uipallet.Main, 0.37))
	end
	dotsBtn.MouseButton1Click:Connect(toggleChildren)
	row.MouseButton2Click:Connect(toggleChildren)

	row.MouseButton1Click:Connect(function()
		if opts.settings and row:GetAttribute("Dragged") == true then return end
		entry.set(not entry.on)
	end)

	if opts.settings then
		local prevCat, prevParent = currentCat, currentParent
		currentParent = children
		opts.settings(children)
		currentCat, currentParent = prevCat, prevParent
		dots.Visible = true
	else
		dots.Visible = false
	end

	toggles[name] = function() entry.set(not entry.on) end
	table.insert(rows, entry)
	table.insert(currentCat.modules, entry)
	if opts.def then entry.set(true) end
	return entry
end

local function addSlider(parent, label, min, max, def, cb)
	if type(parent) == "table" then parent = parent.Children
	elseif type(parent) == "string" then parent = currentCat.Children end
	return comp.Slider({
		Name = label, Min = min, Max = max, Default = def, Function = cb,
	}, parent, {})
end

local function addButton(parent, label, cb)
	if type(parent) == "table" then parent = parent.Children
	elseif type(parent) == "string" then parent = currentCat.Children end
	return comp.Button({ Name = label, Function = cb }, parent, {})
end

C.newCat, C.addPage, C.addModule = newCat, addPage, addModule
C.addSlider, C.addButton, C.addComponent = addSlider, addButton, comp

-- ===== watermark =====
local markGui = make("ScreenGui", {
	Parent = gui.Parent, Name = "CURRYV4_WM", IgnoreGuiInset = true, DisplayOrder = 991,
})
C.markGui = markGui
local mark = make("Frame", {
	Parent = markGui, Name = "Mark", Position = UDim2.fromOffset(10, 10),
	Size = UDim2.fromOffset(108, 26), BackgroundColor3 = uipallet.Main,
	BorderSizePixel = 0, Visible = true,
})
C.mark = mark
_G.mark = mark
addCorner(mark, UDim.new(0, 6))
make("UIStroke", { Parent = mark, Color = color.Light(uipallet.Main, 0.1) })

local marks = {}
for i = 1, #WORD do
	marks[i] = make("TextLabel", {
		Parent = mark, Position = UDim2.fromOffset(9 + (i - 1) * 12, 5), Size = UDim2.fromOffset(13, 16),
		BackgroundTransparency = 1, Text = WORD:sub(i, i), Font = Enum.Font.Arial,
		TextSize = 13, TextColor3 = Color3.fromHSV((i - 1) / #WORD, 0.85, 1),
		TextXAlignment = Enum.TextXAlignment.Left,
	})
end

task.spawn(function()
	local hue = 0
	while gui.Parent do
		hue = (hue + 0.008) % 1
		for i = 1, #marks do
			marks[i].TextColor3 = Color3.fromHSV(((i - 1) / #WORD + hue) % 1, 0.85, 1)
		end
		task.wait(0.1)
	end
end)

-- ===== main window =====
local win = make("TextButton", {
	Parent = clickgui, Name = "Main", Position = UDim2.fromOffset(6, 60),
	Size = UDim2.fromOffset(220, 42), BackgroundColor3 = color.Dark(uipallet.Main, 0.02),
	AutoButtonColor = false, Text = "",
})
_G.win = win
addCorner(win)
make("UIStroke", { Parent = win, Color = color.Light(uipallet.Main, 0.05) })
makeDraggable(win, true)

local logo = make("Frame", { Parent = win, Size = UDim2.fromOffset(106, 22), Position = UDim2.fromOffset(11, 8),
	BackgroundTransparency = 1 })
for i = 1, #WORD do
	make("TextLabel", {
		Parent = logo, Position = UDim2.fromOffset((i - 1) * 11, 2), Size = UDim2.fromOffset(12, 18),
		BackgroundTransparency = 1, Text = WORD:sub(i, i), Font = Enum.Font.Arial,
		TextSize = 15, TextColor3 = Color3.fromHSV((i - 1) / #WORD, 0.85, 1),
		TextXAlignment = Enum.TextXAlignment.Left,
	})
end
make("TextLabel", {
	Parent = logo, Position = UDim2.fromOffset(92, 5), Size = UDim2.fromOffset(14, 14),
	BackgroundTransparency = 1, Text = "1.0", TextSize = 9, TextColor3 = color.Dark(uipallet.Text, 0.43),
	FontFace = uipallet.Font,
})

local hide = make("TextButton", {
	Parent = win, Size = UDim2.fromOffset(24, 24), Position = UDim2.new(1, -70, 0, 9),
	BackgroundTransparency = 1, Text = "x", Font = Enum.Font.Arial, TextSize = 13,
	TextColor3 = color.Dark(uipallet.Text, 0.43), AutoButtonColor = false,
})
hide.MouseButton1Click:Connect(function() clickgui.Visible = false end)
hide.MouseEnter:Connect(function() hide.TextColor3 = uipallet.Text end)
hide.MouseLeave:Connect(function() hide.TextColor3 = color.Dark(uipallet.Text, 0.43) end)

local gear = make("TextButton", {
	Parent = win, Size = UDim2.fromOffset(34, 40), Position = UDim2.new(1, -34, 0, 0),
	BackgroundTransparency = 1, Text = "",
})
local gearIcon = make("ImageLabel", {
	Parent = gear, Size = UDim2.fromOffset(14, 14), Position = UDim2.fromOffset(15, 12),
	BackgroundTransparency = 1, Image = asset("guisettings"),
	ImageColor3 = color.Light(uipallet.Main, 0.37),
})

local list = make("Frame", {
	Parent = win, Name = "Children", Size = UDim2.new(1, 0, 1, -37),
	Position = UDim2.fromOffset(0, 37), BackgroundTransparency = 1,
})
make("UIListLayout", { Parent = list, SortOrder = Enum.SortOrder.LayoutOrder })

table.insert(conns, list.UIListLayout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
	win.Size = UDim2.fromOffset(220, 42 + list.UIListLayout.AbsoluteContentSize.Y / scale.Scale)
end))

local function catButton(name)
	local btn = make("TextButton", {
		Parent = list, Name = name, Size = UDim2.fromOffset(220, 40), BackgroundColor3 = uipallet.Main,
		BorderSizePixel = 0, AutoButtonColor = false, Text = "", Visible = false,
	})
	local label = make("TextLabel", {
		Parent = btn, Size = UDim2.new(1, -30, 1, 0), Position = UDim2.fromOffset(16, 0),
		BackgroundTransparency = 1, Text = name, TextXAlignment = Enum.TextXAlignment.Left,
		TextColor3 = color.Dark(uipallet.Text, 0.16), TextSize = 14, FontFace = uipallet.Font,
	})
	local iconName = ({ Combat = "combaticon", Blatant = "blatanticon", Render = "rendericon",
		World = "worldicon", Utility = "utilityicon" })[name]
	if iconName then
		make("ImageLabel", {
			Parent = btn, Size = UDim2.fromOffset(13, 14), Position = UDim2.fromOffset(11, 13),
			BackgroundTransparency = 1, Image = asset(iconName), ImageColor3 = color.Dark(uipallet.Text, 0.16),
		})
		label.Position = UDim2.fromOffset(32, 0)
		label.Size = UDim2.new(1, -46, 1, 0)
	end
	local arrow = make("ImageLabel", {
		Parent = btn, Size = UDim2.fromOffset(4, 8), Position = UDim2.new(1, -20, 0, 16),
		BackgroundTransparency = 1, Image = asset("expandright"),
		ImageColor3 = color.Light(uipallet.Main, 0.37),
	})
	local enabled = false

	local function paint()
		btn.TextColor3 = enabled and accentColor() or color.Dark(uipallet.Text, 0.16)
		label.TextColor3 = btn.TextColor3
		btn.BackgroundColor3 = enabled and color.Light(uipallet.Main, 0.02) or uipallet.Main
		arrow.Position = UDim2.new(1, enabled and -14 or -20, 0, 16)
	end

	btn.MouseButton1Click:Connect(function()
		enabled = not enabled
		if enabled then
			for _, c in pairs(cats) do
				c.Object.Visible = false
			end
			local c = cats[name]
			if c then c.Object.Visible = true end
		else
			local c = cats[name]
			if c then c.Object.Visible = false end
		end
		paint()
	end)
	btn.MouseEnter:Connect(paint)
	btn.MouseLeave:Connect(function()
		if not enabled then paint() end
	end)
	return btn
end

-- ===== search =====
local searchBkg = make("Frame", {
	Parent = clickgui, Name = "Search", Size = UDim2.fromOffset(220, 37),
	Position = UDim2.new(0.5, 0, 0, 13), AnchorPoint = Vector2.new(0.5, 0),
	BackgroundColor3 = color.Dark(uipallet.Main, 0.02), Visible = false,
})
addCorner(searchBkg)
make("UIStroke", { Parent = searchBkg, Color = color.Light(uipallet.Main, 0.06) })
local searchIcon = make("ImageLabel", {
	Parent = searchBkg, Size = UDim2.fromOffset(14, 14), Position = UDim2.new(1, -23, 0, 11),
	BackgroundTransparency = 1, Image = asset("search"),
	ImageColor3 = color.Light(uipallet.Main, 0.37),
})
local searchBox = make("TextBox", {
	Parent = searchBkg, Size = UDim2.new(1, -10, 0, 37), Position = UDim2.fromOffset(10, 0),
	BackgroundTransparency = 1, Text = "", PlaceholderText = "search modules",
	PlaceholderColor3 = color.Light(uipallet.Main, 0.3), TextXAlignment = Enum.TextXAlignment.Left,
	TextColor3 = uipallet.Text, TextSize = 12, FontFace = uipallet.Font,
	ClearTextOnFocus = false,
})

searchBox:GetPropertyChangedSignal("Text"):Connect(function()
	local q = searchBox.Text:lower():gsub("^%s+", ""):gsub("%s+$", "")
	searchIcon.ImageColor3 = q ~= "" and uipallet.Text or color.Light(uipallet.Main, 0.37)
	for _, e in ipairs(rows) do
		if e.isSub then
			e.row.Visible = true
		else
			local hit = q == "" or e.name:find(q, 1, true) ~= nil
			e.row.Visible = hit
			if q ~= "" and hit then e.sub.Visible = true end
		end
	end
	if q ~= "" then
		for _, c in pairs(cats) do c.Object.Visible = true end
	else
		for _, c in pairs(cats) do c.Object.Visible = false end
	end
end))

-- ===== settings pane =====
local pane = make("TextButton", {
	Parent = win, Size = UDim2.fromScale(1, 1), BackgroundColor3 = color.Dark(uipallet.Main, 0.02),
	AutoButtonColor = false, Visible = false, Text = "", ZIndex = 10,
})
addCorner(pane)
make("TextLabel", {
	Parent = pane, Size = UDim2.new(1, -36, 0, 20), Position = UDim2.fromOffset(36, 11),
	BackgroundTransparency = 1, Text = "Settings", TextXAlignment = Enum.TextXAlignment.Left,
	TextColor3 = uipallet.Text, TextSize = 13, FontFace = uipallet.Font, ZIndex = 11,
})
local paneClose = addCloseButton(pane)
make("ImageLabel", {
	Parent = pane, Size = UDim2.fromOffset(16, 16), Position = UDim2.fromOffset(11, 13),
	BackgroundTransparency = 1, Image = asset("guisettings"),
	ImageColor3 = color.Light(uipallet.Main, 0.37), ZIndex = 11,
})
local paneList = make("ScrollingFrame", {
	Parent = pane, Size = UDim2.new(1, 0, 1, -57), Position = UDim2.fromOffset(0, 41),
	BackgroundColor3 = uipallet.Main, BorderSizePixel = 0, ScrollBarThickness = 2,
	ScrollBarImageTransparency = 0.75, CanvasSize = UDim2.new(), ZIndex = 11,
})
make("UIListLayout", { Parent = paneList, SortOrder = Enum.SortOrder.LayoutOrder })
table.insert(conns, paneList.UIListLayout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
	paneList.CanvasSize = UDim2.fromOffset(0, paneList.UIListLayout.AbsoluteContentSize.Y / scale.Scale)
end))

make("TextLabel", {
	Parent = pane, Size = UDim2.new(1, -10, 0, 14), Position = UDim2.new(0, 0, 1, -16),
	BackgroundTransparency = 1, Text = "CURRYV4 1.0", TextXAlignment = Enum.TextXAlignment.Right,
	TextColor3 = color.Dark(uipallet.Text, 0.43), TextSize = 9, FontFace = uipallet.Font, ZIndex = 11,
})

local function paneTitle(text)
	make("TextLabel", {
		Parent = paneList, Size = UDim2.fromOffset(200, 20), BackgroundTransparency = 1,
		Text = text:upper(), TextXAlignment = Enum.TextXAlignment.Left,
		TextColor3 = color.Dark(uipallet.Text, 0.43), TextSize = 9, FontFace = uipallet.Font,
	})
end

local paintAccent

paneTitle("accent")
local hueTrack = make("Frame", {
	Parent = paneList, Size = UDim2.new(1, -20, 0, 8), BackgroundColor3 = Color3.new(1, 1, 1),
})
addCorner(hueTrack, UDim.new(1, 0))
make("UIGradient", {
	Parent = hueTrack,
	Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(250, 50, 56)),
		ColorSequenceKeypoint.new(0.25, Color3.fromRGB(252, 179, 22)),
		ColorSequenceKeypoint.new(0.5, Color3.fromRGB(5, 133, 104)),
		ColorSequenceKeypoint.new(0.75, Color3.fromRGB(47, 122, 229)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(126, 84, 217)),
	}),
})
hueTrack.InputBegan:Connect(function(i)
	if i.UserInputType ~= Enum.UserInputType.MouseButton1
		and i.UserInputType ~= Enum.UserInputType.Touch then return end
	local function setAt(x)
		local p = math.clamp((x - hueTrack.AbsolutePosition.X) / math.max(hueTrack.AbsoluteSize.X, 1), 0, 1)
		accent.Hue = p
		paintAccent()
	end
	setAt(i.Position.X)
	local m
	m = UIS.InputChanged:Connect(function(inp)
		if inp.UserInputType == Enum.UserInputType.MouseMovement
			or inp.UserInputType == Enum.UserInputType.Touch then setAt(inp.Position.X) end
	end)
	local d
	d = UIS.InputEnded:Connect(function(inp)
		if inp.UserInputType == Enum.UserInputType.MouseButton1
			or inp.UserInputType == Enum.UserInputType.Touch then
			m:Disconnect()
			d:Disconnect()
		end
	end)
end)

paneTitle("gui")
comp.Toggle({
	Name = "Show tooltips",
	Default = true,
	Function = function(v) showTips = v tooltip.Visible = false end,
}, paneList, {})

comp.Toggle({
	Name = "Search bar",
	Function = function(v)
		searchBkg.Visible = v
		if not v then searchBox.Text = "" end
	end,
}, paneList, {})

comp.Toggle({
	Name = "Notifications",
	Default = true,
	Function = function(v) C.notifOn = v end,
}, paneList, {})
C.notifOn = true

if UIS.TouchEnabled then
	comp.Toggle({
		Name = "Mobile button",
		Default = true,
		Function = function(v) if C.dock then C.dock.Visible = v end end,
	}, paneList, {})
end

paneTitle("window")
comp.Button({
	Name = "Re-centre window",
	Function = function() win.Position = UDim2.fromScale(0.5, 0.45) end,
}, paneList, {})
comp.Button({
	Name = "Reset positions",
	Function = function()
		win.Position = UDim2.fromOffset(6, 60)
		local i = 0
		for _, c in pairs(cats) do
			c.Object.Position = UDim2.fromOffset(236 + i * 8, 60 + i * 8)
			i += 1
		end
	end,
}, paneList, {})

paneTitle("config")
comp.Button({ Name = "Save", Function = function() if C.act and C.act.save then C.act.save() end end }, paneList, {})
comp.Button({ Name = "Load", Function = function() if C.act and C.act.load then C.act.load() end end }, paneList, {})
comp.Button({ Name = "Panic - all off", Function = function() if C.act and C.act.panic then C.act.panic() end end }, paneList, {})

local paneOpen = false
gear.MouseButton1Click:Connect(function()
	paneOpen = not paneOpen
	pane.Visible = paneOpen
end)
paneClose.MouseButton1Click:Connect(function()
	paneOpen = false
	pane.Visible = false
end)
gear.MouseEnter:Connect(function() gearIcon.ImageColor3 = uipallet.Text end)
gear.MouseLeave:Connect(function() gearIcon.ImageColor3 = color.Light(uipallet.Main, 0.37) end)

-- ===== footer note =====
local foot = make("Frame", {
	Parent = win, Size = UDim2.new(1, 0, 0, 16), Position = UDim2.new(0, 0, 1, -16),
	BackgroundTransparency = 1,
})
C.note = make("TextLabel", {
	Parent = foot, Size = UDim2.new(1, -16, 1, 0), Position = UDim2.fromOffset(8, 0),
	BackgroundTransparency = 1, Text = "26 stud / 36 hitreg", FontFace = Enum.Font.Code,
	TextSize = 10, TextColor3 = color.Dark(uipallet.Text, 0.5),
	TextXAlignment = Enum.TextXAlignment.Left,
})

function paintAccent()
	for _, e in ipairs(rows) do
		if e.on then e.set(true, false) end
	end
	if C.mark then
		for i = 1, #marks do
			marks[i].TextColor3 = Color3.fromHSV(((i - 1) / #WORD + accent.Hue) % 1, 0.85, 1)
		end
	end
end

-- ===== dock =====
if UIS.TouchEnabled then
	local dock = make("TextButton", {
		Parent = gui, Name = "Dock", AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.new(1, -14, 1, -104), Size = UDim2.fromOffset(42, 42),
		BackgroundColor3 = accentColor(), Text = "C", Font = Enum.Font.Arial, TextSize = 17,
		TextColor3 = Color3.fromRGB(25, 25, 25), AutoButtonColor = false, ZIndex = 40,
	})
	C.dock = dock
	addCorner(dock, UDim.new(0, 12))
	make("UIStroke", { Parent = dock, Color = color.Light(accentColor(), 0.25) })
	local moved = false
	dock.InputBegan:Connect(function(i)
		if i.UserInputType ~= Enum.UserInputType.MouseButton1
			and i.UserInputType ~= Enum.UserInputType.Touch then return end
		local from = dock.Position
		moved = false
		local m
		m = UIS.InputChanged:Connect(function(inp)
			if inp.UserInputType ~= Enum.UserInputType.MouseMovement
				and inp.UserInputType ~= Enum.UserInputType.Touch then return end
			local d = inp.Position - i.Position
			if d.Magnitude > 6 then moved = true end
			dock.Position = UDim2.fromOffset(from.X.Offset + d.X, from.Y.Offset + d.Y)
		end)
		local en
		en = UIS.InputEnded:Connect(function(inp)
			if inp.UserInputType == Enum.UserInputType.MouseButton1
				or inp.UserInputType == Enum.UserInputType.Touch then
				m:Disconnect()
				en:Disconnect()
			end
		end)
	end)
	dock.MouseButton1Click:Connect(function()
		if moved then moved = false return end
		if clickgui.Visible then
			clickgui.Visible = false
		else
			C.open()
		end
	end)
end

-- ===== open/close =====
function C.open()
	if clickgui.Visible then return end
	clickgui.Visible = true
	scale.Scale = autoScale() * 0.95
	TS:Create(scale, TweenInfo.new(0.16), { Scale = autoScale() }):Play()
end

table.insert(conns, UIS.InputBegan:Connect(function(i, busy)
	if busy then return end
	local k = i.KeyCode
	if k == Enum.KeyCode.LeftControl or k == Enum.KeyCode.LeftShift then return end
	if capturing then return end
	if k ~= Enum.KeyCode.RightShift then return end
	if UIS:GetFocusedTextBox() then return end
	if clickgui.Visible then
		clickgui.Visible = false
	else
		C.open()
	end
end))

-- ===== category buttons + first tab =====
for _, name in ipairs({ "Combat", "Blatant", "Render", "World", "Utility" }) do
	catButton(name)
end
local first = cats.Combat
if first then first.Object.Visible = true end

-- ===== tracer gui after loop loads =====
-- loop.lua clears C.tracerGui at its own load, so build it only once every file is in
task.spawn(function()
	while C.loading do task.wait(0.1) end
	C.tracerGui = make("ScreenGui", {
		Parent = gui.Parent, Name = "CURRYV4_TR", IgnoreGuiInset = true, DisplayOrder = 5,
	})
end)

-- show the window once the whole build is in, like the old shell did
task.spawn(function()
	while C.loading do task.wait(0.1) end
	task.wait(0.2)
	if not clickgui.Visible then C.open() end
end)

C.catBtns, C.catPages = {}, {}
C.act = C.act or {}
