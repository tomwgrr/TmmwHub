-- Un constructeur par type de ligne présent dans les JSON.
local env = ...
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local Anim = if env then env.Anim else require(script.Parent.Anim)
local Notify = if env then env.Notify else require(script.Parent.Notify)
local Preview = if env then env.Preview else require(script.Parent.Preview)
local Theme = if env then env.Theme else require(script.Parent.Theme)

local gui = if env then env.gui else script.Parent.Parent
local templates = gui:WaitForChild("Templates")
local Rows = {}

local function clone(name, parent)
	local copy = templates[name]:Clone()
	copy.Visible = true
	copy.Parent = parent
	return copy
end

function Rows.toggle(info, parent)
	local row = clone("Toggle", parent)
	local track, knob = row.Track, row.Track.Knob
	local on, held = info.on == true, false
	row.Label.Text = info.label
	Anim.rowHover(row)

	local function paint(instant)
		local t = if instant then 0 else 0.28
		local width = if held then 22 else 16 -- le bouton s'étire tant qu'on appuie
		Anim.tween(track, t, { BackgroundColor3 = if on then Theme.accent else Theme.off })
		Anim.tween(knob, t, {
			Size = UDim2.fromOffset(width, 16),
			Position = UDim2.new(0, if on then 37 - width else 3, 0.5, 0),
			BackgroundColor3 = if on then Theme.bg else Theme.text,
		})
		Anim.tween(row.Label, t, { TextColor3 = if on then Theme.text else Theme.muted })
	end
	local function apply(instant)
		if info.ui then
			gui[info.ui].Visible = on
		else
			Notify.setActive(info.label, on)
		end
		if info.preview then
			Preview.set(info.preview, on, instant)
		end
	end

	local function setHeld(value)
		if held ~= value then
			held = value
			paint()
		end
	end
	row.MouseButton1Down:Connect(function()
		setHeld(true)
	end)
	row.MouseButton1Up:Connect(function()
		setHeld(false)
	end)
	row.MouseLeave:Connect(function()
		setHeld(false)
	end)
	row.Activated:Connect(function()
		on, held = not on, false
		paint()
		apply()
		Notify.toast(info.label, on)
	end)
	Theme.onAccent(paint)
	apply(true)
	return row
end

function Rows.slider(info, parent)
	local row = clone("Slider", parent)
	local bar, box = row.Hit.Bar, row.Value
	local suffix = info.suffix or ""
	local value, dragging, over = info.value, false, false
	row.Label.Text = info.label
	if info.warning then
		row.Warning.Text = info.warning
		row.Warning.Visible = true
		row.Size = UDim2.new(1, 0, 0, 82)
	end

	-- Au-dessus de warnAbove, le curseur et l'avertissement passent au rouge.
	local function paintRisk(t)
		local risky = info.warnAbove ~= nil and value > info.warnAbove
		Anim.tween(bar.Fill, t, { BackgroundColor3 = if risky then Theme.danger else Theme.accent })
		Anim.tween(row.Warning, t, { TextColor3 = if risky then Theme.danger else Theme.muted })
	end

	local function set(new, t)
		value = math.clamp(math.round(new), info.min, info.max)
		local ratio = (value - info.min) / (info.max - info.min)
		Anim.tween(bar.Fill, t, { Size = UDim2.fromScale(ratio, 1) })
		Anim.tween(bar.Knob, t, { Position = UDim2.fromScale(ratio, 0.5) })
		box.Text = value .. suffix
		paintRisk(0.2)
	end
	local function paint()
		local big = dragging or over
		Anim.tween(bar.Knob, 0.2, { Size = if big then UDim2.fromOffset(8, 20) else UDim2.fromOffset(6, 14) })
		Anim.tween(box, 0.2, { TextColor3 = if big then Theme.text else Theme.muted })
	end
	local function fromPointer(position)
		local ratio = math.clamp((position.X - bar.AbsolutePosition.X) / bar.AbsoluteSize.X, 0, 1)
		set(info.min + ratio * (info.max - info.min), 0.12)
	end

	row.Hit.Drag.DragStart:Connect(function(position)
		dragging = true
		paint()
		fromPointer(position)
	end)
	row.Hit.Drag.DragContinue:Connect(fromPointer)
	row.Hit.Drag.DragEnd:Connect(function()
		dragging = false
		paint()
	end)
	Anim.hover(row.Hit, function(value_)
		over = value_
		paint()
	end)

	-- La valeur peut aussi être tapée au clavier.
	box.Focused:Connect(function()
		box.Text = tostring(value)
	end)
	box.FocusLost:Connect(function()
		set(tonumber((box.Text:match("%-?%d+"))) or value, 0.3)
	end)

	Theme.onAccent(function()
		paintRisk(0)
	end)
	set(value, 0)
	return row
end

local closeOpenChoice -- un seul menu déroulant ouvert à la fois

function Rows.choice(info, parent)
	local row = clone("Choice", parent)
	local pick = row.Pick
	local isOpen, selected = false, 1
	local buttons = {}
	row.Label.Text = info.label
	pick.Text = info.options[selected]
	row.Options.Size = UDim2.fromOffset(row.Options.Size.X.Offset, #info.options * 30)

	local setOpen
	local function close()
		setOpen(false)
	end
	setOpen = function(value)
		if value and closeOpenChoice then
			closeOpenChoice()
		end
		isOpen = value
		closeOpenChoice = if value then close else nil
		Anim.tween(row, 0.32, { Size = UDim2.new(1, 0, 0, if isOpen then 54 + #info.options * 30 else 44) })
		Anim.tween(pick.Sign.Vertical, 0.25, { Size = UDim2.fromOffset(1, if isOpen then 0 else 9) })
		Anim.tween(pick.Line, 0.25, { Color = if isOpen then Theme.muted else Theme.off })
	end
	local function paint()
		for i, button in buttons do
			button.TextColor3 = if i == selected then Theme.text else Theme.muted
			Anim.tween(button.Mark, 0.25, { Size = UDim2.new(0, 2, if i == selected then 1 else 0, 0) })
			button.Mark.BackgroundColor3 = Theme.accent
		end
	end

	for i, option in info.options do
		local button = clone("Option", row.Options)
		button.Text = option
		button.LayoutOrder = i
		buttons[i] = button
		Anim.hover(button, function(over)
			Anim.tween(button, 0.15, { BackgroundTransparency = if over then 0 else 1 })
		end)
		button.Activated:Connect(function()
			selected = i
			pick.Text = option
			paint()
			setOpen(false)
		end)
	end
	Anim.hover(pick, function(over)
		if not isOpen then
			Anim.tween(pick.Line, 0.2, { Color = if over then Theme.muted else Theme.off })
		end
	end)
	pick.Activated:Connect(function()
		setOpen(not isOpen)
	end)
	Theme.onAccent(paint)
	return row
end

function Rows.key(info, parent)
	local row = clone("Key", parent)
	local cap = row.Cap
	local keybind = if env then env.keybind else nil
	local context = if not keybind then ReplicatedStorage:WaitForChild("MirageInput") else nil
	local binding = if context then context.ToggleMenu.Keyboard else nil
	local listening = false
	row.Label.Text = info.label
	cap.Text = info.key

	local function setEnabled(value)
		if keybind then
			keybind.enabled = value
		else
			context.Enabled = value
		end
	end

	cap.Activated:Connect(function()
		if listening then
			return
		end
		listening = true
		setEnabled(false) -- la touche choisie ne doit pas fermer le menu
		local before = cap.Text
		cap.Text = "Appuie sur une touche"
		Anim.tween(cap.Line, 0.2, { Color = Theme.accent })
		local connection
		connection = UserInputService.InputBegan:Connect(function(input)
			local isKey = input.UserInputType == Enum.UserInputType.Keyboard
			local isClick = input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch
			if not isKey and not isClick then
				return
			end
			connection:Disconnect()
			if isKey and input.KeyCode ~= Enum.KeyCode.Escape and input.KeyCode ~= Enum.KeyCode.Unknown then
				if keybind then
					keybind.keyCode = input.KeyCode
				else
					binding.KeyCode = input.KeyCode
				end
				cap.Text = input.KeyCode.Name
			else
				cap.Text = before -- Échap ou un clic annule
			end
			Anim.tween(cap.Line, 0.2, { Color = Theme.off })
			task.wait(0.3)
			setEnabled(true)
			listening = false
		end)
	end)
	return row
end

function Rows.swatches(info, parent, data)
	local row = clone("Swatches", parent)
	row.Label.Text = info.label
	for i, hex in data.theme.accents do
		local color = Color3.fromHex(hex)
		local swatch = clone("Swatch", row.List)
		swatch.LayoutOrder = i
		swatch.Fill.BackgroundColor3 = color
		swatch.Activated:Connect(function()
			Theme.setAccent(color)
		end)
		Theme.onAccent(function()
			local selected = Theme.accent == color
			Anim.tween(swatch.Fill, 0.25, { Size = if selected then UDim2.new(1, -10, 1, -10) else UDim2.fromScale(1, 1) })
			swatch.Ring.Enabled = selected
			swatch.Ring.Color = color
		end)
	end
	return row
end

function Rows.roles(info, parent)
	local row = clone("Roles", parent)
	local selected = {}
	row.Label.Text = info.label

	-- Envoie les couleurs cochées à l'aperçu, en commençant par le rôle cliqué.
	local function updatePreview(clicked)
		local colors, first = {}, 1
		for i, option in info.options do
			if selected[i] then
				table.insert(colors, Color3.fromHex(option.color))
				if i == clicked then
					first = #colors
				end
			end
		end
		Preview.setColors(colors, first)
	end

	for i, option in info.options do
		local button = clone("Role", row.Bar.List)
		local color = Color3.fromHex(option.color)
		local over = false
		button.Text = option.name
		button.LayoutOrder = i
		button.Size = UDim2.fromScale(1 / #info.options, 1)
		button.BackgroundColor3 = color
		button.Mark.BackgroundColor3 = color
		selected[i] = option.on == true

		local function paint(t)
			local on = selected[i]
			Anim.tween(button, t, {
				BackgroundTransparency = if on then 0.8 elseif over then 0.94 else 1,
				TextColor3 = if on or over then Theme.text else Theme.muted,
			})
			Anim.tween(button.Mark, t, { Size = UDim2.new(if on then 1 else 0, 0, 0, 2) })
		end
		Anim.hover(button, function(value)
			over = value
			paint(0.2)
		end)
		button.Activated:Connect(function()
			selected[i] = not selected[i]
			paint(0.3)
			updatePreview(i)
		end)
		paint(0)
	end
	updatePreview()
	return row
end

function Rows.preview(_, parent)
	local row = clone("Preview", parent)
	Preview.start(row)
	return row
end

return Rows
