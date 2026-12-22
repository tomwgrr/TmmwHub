-- Un constructeur par type de ligne présent dans les JSON.
local env = ...
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Anim = if env then env.Anim else require(script.Parent.Anim)
local Logic = if env then env.Logic else require(script.Parent.Logic)
local Notify = if env then env.Notify else require(script.Parent.Notify)
local Preview = if env then env.Preview else require(script.Parent.Preview)
local Theme = if env then env.Theme else require(script.Parent.Theme)
local Window = if env then env.Window else require(script.Parent.Window)

local gui = if env then env.gui else script.Parent.Parent
local templates = gui:WaitForChild("Templates")
local Rows = {}

-- Réglages enregistrables : [id] = { get, set, trigger }. L'id vient du JSON ou de « Onglet/Libellé ».
local items = {}

-- Effets réels, tous limités au menu lui-même. Choisis par « effect » dans les JSON.
local sound = { on = true, volume = 0.5, name = "Clic" }
local effects = {
	sound = function(value)
		sound.on = value
	end,
	volume = function(value)
		sound.volume = value / 100
	end,
	chamOpacity = function(value)
		Preview.setChamOpacity(value / 100)
	end,
	soundName = function(value)
		sound.name = value
	end,
	scale = function(value)
		Window.setScale(value / 100)
	end,
	theme = function(value)
		Theme.setPreset(value)
	end,
	opacity = function(value)
		Window.setOpacity(value / 100)
	end,
	blur = function(value)
		Window.setBlur(value)
	end,
}
local function runEffect(info, value)
	if info.effect then
		effects[info.effect](value)
	end
end

-- Infobulles au survol (champ optionnel `desc` dans les JSON)
local tooltip = gui:FindFirstChild("Tooltip")
local activeTooltipRow
local function positionTooltip()
	if not tooltip or not tooltip.Visible then
		return
	end
	local mouse = UserInputService:GetMouseLocation()
	local screen = gui.AbsoluteSize
	local size = tooltip.AbsoluteSize
	local x = math.clamp(mouse.X + 14, 8, math.max(8, screen.X - size.X - 8))
	local y = math.clamp(mouse.Y + 14, 8, math.max(8, screen.Y - size.Y - 8))
	tooltip.Position = UDim2.fromOffset(x, y)
end
local function attachTooltip(row, desc)
	if not tooltip or type(desc) ~= "string" or desc == "" then
		return
	end
	row.MouseEnter:Connect(function()
		activeTooltipRow = row
		tooltip.BackgroundColor3 = Theme.bg
		if tooltip:FindFirstChild("Line") then
			tooltip.Line.Color = Theme.off
		end
		tooltip.Text.TextColor3 = Theme.text
		tooltip.Text.Text = desc
		tooltip.Visible = true
		positionTooltip()
	end)
	row.MouseMoved:Connect(function()
		if activeTooltipRow == row then
			positionTooltip()
		end
	end)
	row.MouseLeave:Connect(function()
		if activeTooltipRow == row then
			activeTooltipRow = nil
			tooltip.Visible = false
		end
	end)
end

-- Favoris épinglables sur la page Home
local favoriteIds = {}
local favoriteMeta = {}
local favoriteButtons = {}
local refreshFavorites = function() end

local function paintFavButton(btn, pinned)
	btn.Text = if pinned then "★" else "☆"
	btn.TextColor3 = if pinned then Theme.accent else Theme.muted
	btn.TextTransparency = if pinned then 0 else 0.45
end

local function toggleFavorite(id)
	local idx = table.find(favoriteIds, id)
	if idx then
		table.remove(favoriteIds, idx)
	else
		table.insert(favoriteIds, id)
	end
	local btn = favoriteButtons[id]
	if btn then
		paintFavButton(btn, idx == nil)
	end
	refreshFavorites()
end

local function attachFavorite(row, info)
	if not info.id or not info.label or info.noFav then
		return
	end
	local label = row:FindFirstChild("Label")
	if not label then
		return
	end
	favoriteMeta[info.id] = { label = info.label, tab = info._tab, type = info.type }
	label.Position = UDim2.fromOffset(label.Position.X.Offset + 22, label.Position.Y.Offset)
	label.Size = UDim2.new(label.Size.X.Scale, label.Size.X.Offset - 22, label.Size.Y.Scale, label.Size.Y.Offset)

	local star = Instance.new("TextButton")
	star.Name = "Fav"
	star.Text = "☆"
	star.TextSize = 15
	star.FontFace = Font.fromName("Montserrat", Enum.FontWeight.Medium)
	star.BackgroundTransparency = 1
	star.AutoButtonColor = false
	star.AnchorPoint = Vector2.new(0, 0.5)
	star.Position = UDim2.new(0, 8, 0, 19)
	star.Size = UDim2.fromOffset(22, 22)
	star.ZIndex = 3
	star.Parent = row

	favoriteButtons[info.id] = star
	paintFavButton(star, table.find(favoriteIds, info.id) ~= nil)
	star.Activated:Connect(function()
		Rows.click()
		toggleFavorite(info.id)
	end)
	Theme.onAccent(function()
		paintFavButton(star, table.find(favoriteIds, info.id) ~= nil)
	end)
	Theme.onTheme(function()
		paintFavButton(star, table.find(favoriteIds, info.id) ~= nil)
	end)
end

items["_favorites"] = {
	get = function()
		return table.clone(favoriteIds)
	end,
	set = function(list)
		table.clear(favoriteIds)
		if type(list) == "table" then
			for _, id in list do
				if type(id) == "string" and not table.find(favoriteIds, id) then
					table.insert(favoriteIds, id)
				end
			end
		end
		for id, btn in favoriteButtons do
			paintFavButton(btn, table.find(favoriteIds, id) ~= nil)
		end
		refreshFavorites()
	end,
}

function Rows.getValue(id)
	local item = items[id]
	if item and item.get then
		return item.get()
	end
	return nil
end

function Rows.click()
	local player = gui.Audio:FindFirstChild(sound.name)
	if sound.on and player then
		player.Volume = sound.volume
		player.TimePosition = 0
		player:Play()
	end
end

local function clone(name, parent)
	local copy = templates[name]:Clone()
	copy.Visible = true
	copy.Parent = parent
	return copy
end

function Rows.toggle(info, parent)
	local row = clone("Toggle", parent)
	local knob = row.Track.Knob
	local on, held = info.on == true, false
	row.Label.Text = info.label
	Anim.rowHover(row)

	local function paint(instant)
		local t = if instant then 0 else 0.28
		local width = if held then 46 else 36 -- le bouton s'étire tant qu'on appuie
		Anim.tween(knob, t, {
			Size = UDim2.fromOffset(width, 22),
			Position = UDim2.new(0, if on then 81 - width else 3, 0.5, 0),
			BackgroundColor3 = if on then Theme.yes else Theme.no,
		})
	end
	local function apply(instant)
		if info.ui then
			gui:FindFirstChild(info.ui, true).Visible = on
		elseif not info.quiet then
			Notify.setActive(info.label, on)
		end
		if info.preview then
			Preview.set(info.preview, on, instant)
		end
		runEffect(info, on)
		Logic.set(info.id, on, instant == true)
		if Rows.onToggleChanged then
			Rows.onToggleChanged()
		end
		refreshFavorites()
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
	local function press()
		on, held = not on, false
		paint()
		apply()
		Rows.click()
		Notify.toast(info.label, on)
	end
	row.Activated:Connect(press)
	Theme.onAccent(paint)
	Theme.onTheme(function()
		row.BackgroundColor3 = Theme.row
		row.Label.TextColor3 = Theme.text
		row.Track.BackgroundColor3 = Theme.bg
		paint(true)
	end)
	attachTooltip(row, info.desc)
	attachFavorite(row, info)
	apply(true)
	items[info.id] = {
		trigger = press,
		get = function()
			return on
		end,
		set = function(value)
			if on ~= (value == true) then
				on = value == true
				paint()
				apply()
			end
		end,
	}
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
		row.Size = UDim2.new(1, 0, 0, 62)
	end

	-- Au-dessus de warnAbove, le curseur et l'avertissement passent au rouge.
	local function paintRisk(t)
		local risky = info.warnAbove ~= nil and value > info.warnAbove
		Anim.tween(bar.Fill, t, { BackgroundColor3 = (if risky then Theme.danger else Theme.accent):Lerp(Color3.new(), 0.35) })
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
		Anim.tween(bar.Knob, 0.2, { Size = if big then UDim2.fromOffset(6, 20) else UDim2.fromOffset(4, 14) })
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
		-- Au relâchement seulement : changer la taille du menu pendant le geste le ferait trembler.
		runEffect(info, value)
		Logic.set(info.id, value, false)
		Rows.click()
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
		runEffect(info, value)
		Logic.set(info.id, value, false)
	end)

	Theme.onAccent(function()
		paintRisk(0)
	end)
	Theme.onTheme(function()
		row.BackgroundColor3 = Theme.row
		row.Label.TextColor3 = Theme.text
		bar.BackgroundColor3 = Theme.bg
		bar.Knob.BackgroundColor3 = Theme.text
		box.BackgroundColor3 = Theme.bg
		box.TextColor3 = Theme.text
		if box:FindFirstChild("Line") then
			box.Line.Color = Theme.bg
		end
		paintRisk(0)
	end)
	attachTooltip(row, info.desc)
	attachFavorite(row, info)
	set(value, 0)
	runEffect(info, value)
	Logic.set(info.id, value, true)
	items[info.id] = {
		get = function()
			return value
		end,
		set = function(new)
			set(tonumber(new) or info.value, 0.35)
			runEffect(info, value)
			Logic.set(info.id, value, false)
		end,
	}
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
		Anim.tween(row, 0.32, { Size = UDim2.new(1, 0, 0, if isOpen then 48 + #info.options * 30 else 38) })
		Anim.tween(pick.Sign.Vertical, 0.25, { Size = UDim2.fromOffset(1, if isOpen then 0 else 9) })
		Anim.tween(pick.Line, 0.25, { Color = if isOpen then Theme.muted else Theme.bg })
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
			runEffect(info, option)
			Logic.set(info.id, option, false)
			Rows.click()
		end)
	end
	Anim.hover(pick, function(over)
		if not isOpen then
			Anim.tween(pick.Line, 0.2, { Color = if over then Theme.muted else Theme.bg })
		end
	end)
	pick.Activated:Connect(function()
		setOpen(not isOpen)
	end)
	Theme.onAccent(paint)
	Theme.onTheme(function()
		row.BackgroundColor3 = Theme.row
		row.Label.TextColor3 = Theme.text
		pick.BackgroundColor3 = Theme.bg
		pick.TextColor3 = Theme.text
		pick.Line.Color = if isOpen then Theme.muted else Theme.bg
		row.Options.BackgroundColor3 = Theme.bg
		for _, button in buttons do
			button.BackgroundColor3 = Theme.line
		end
		paint()
	end)
	attachTooltip(row, info.desc)
	attachFavorite(row, info)
	Logic.set(info.id, info.options[selected], true)
	items[info.id] = {
		get = function()
			return info.options[selected]
		end,
		set = function(value)
			selected = table.find(info.options, value) or 1
			pick.Text = info.options[selected]
			paint()
			runEffect(info, info.options[selected])
			Logic.set(info.id, info.options[selected], false)
		end,
	}
	return row
end

-- Touches ---------------------------------------------------------------

local KEY_NAMES = { RightShift = "Maj droite", LeftShift = "Maj gauche", RightControl = "Ctrl droite", LeftControl = "Ctrl gauche", LeftAlt = "Alt gauche", RightAlt = "Alt droite", Space = "Espace", Return = "Entrée", None = "Aucune" }
local binds = {} -- [action] = { key, set }
local listening = false

-- La touche du menu est gérée par init.client.luau, on ne fait que la changer ici.
local function setMenuKey(keyCode)
	if env then
		env.keybind.keyCode = keyCode
	else
		ReplicatedStorage:WaitForChild("MirageInput").ToggleMenu.Keyboard.KeyCode = keyCode
	end
end
local function setMenuEnabled(value)
	if env then
		env.keybind.enabled = value
	else
		ReplicatedStorage:WaitForChild("MirageInput").Enabled = value
	end
end

local keyConnection = UserInputService.InputBegan:Connect(function(input, gameProcessed)
	if gameProcessed or listening or input.UserInputType ~= Enum.UserInputType.Keyboard then
		return
	end
	for action, bind in binds do
		if action ~= "menu" and bind.key == input.KeyCode and items[action] then
			items[action].trigger()
		end
	end
end)
gui.Destroying:Connect(function()
	keyConnection:Disconnect()
end)

function Rows.key(info, parent)
	local row = clone("Key", parent)
	local cap = row.Cap
	local isMenu = info.action == "menu"
	local bind = {}
	binds[info.action] = bind
	row.Label.Text = info.label

	function bind.set(name, silent)
		local ok, keyCode = pcall(function()
			return Enum.KeyCode[name]
		end)
		if not ok or (isMenu and keyCode == Enum.KeyCode.None) then
			return
		end
		bind.key = if keyCode ~= Enum.KeyCode.None then keyCode else nil
		cap.Text = KEY_NAMES[name] or name
		cap.TextColor3 = if bind.key then Theme.text else Theme.muted
		if isMenu then
			setMenuKey(keyCode)
		end
		Logic.set(info.id, if bind.key then bind.key.Name else "None", silent == true)
	end
	bind.set(info.key or "None", true)
	Theme.onTheme(function()
		row.BackgroundColor3 = Theme.row
		row.Label.TextColor3 = Theme.text
		cap.BackgroundColor3 = Theme.bg
		cap.Line.Color = Theme.bg
		cap.TextColor3 = if bind.key then Theme.text else Theme.muted
	end)
	attachTooltip(row, info.desc)
	items[info.id] = {
		get = function()
			return if bind.key then bind.key.Name else "None"
		end,
		set = bind.set,
	}

	cap.Activated:Connect(function()
		if listening then
			return
		end
		listening = true
		setMenuEnabled(false) -- la touche choisie ne doit pas fermer le menu
		local before = if bind.key then bind.key.Name else "None"
		cap.Text = "Appuie..."
		Anim.tween(cap.Line, 0.2, { Color = Theme.accent })
		local connection
		connection = UserInputService.InputBegan:Connect(function(input)
			local isKey = input.UserInputType == Enum.UserInputType.Keyboard
			local isClick = input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch
			if not isKey and not isClick then
				return
			end
			connection:Disconnect()
			local key = input.KeyCode
			if not isKey or key == Enum.KeyCode.Escape or key == Enum.KeyCode.Unknown then
				bind.set(before)
			elseif key == Enum.KeyCode.Backspace then
				bind.set(if isMenu then before else "None")
			else
				-- Une touche ne sert qu'à une action. Celle du menu ne peut pas être prise.
				local menu = binds.menu
				if not isMenu and menu and menu.key == key then
					bind.set(before)
					Notify.toast(info.label, false, "Touche prise")
				else
					for _, other in binds do
						if other ~= bind and other.key == key then
							other.set("None")
						end
					end
					bind.set(key.Name)
				end
			end
			Anim.tween(cap.Line, 0.2, { Color = Theme.bg })
			task.wait(0.3)
			setMenuEnabled(true)
			listening = false
		end)
	end)
	return row
end

function Rows.heading(info, parent)
	local row = clone("Heading", parent)
	row.Text = info.text
	return row
end

-- Accueil ---------------------------------------------------------------

function Rows.banners(info, parent)
	local row = clone("BannerRow", parent)
	local player = Players.LocalPlayer
	local x = 0
	for i, item in info.items do
		local banner = clone("Banner", row)
		local last = i == #info.items
		banner.Position = UDim2.new(x, if i > 1 then 5 else 0, 0, 0)
		banner.Size = UDim2.new(item.width, (if i > 1 then -5 else 0) + (if last then 0 else -5), 1, 0)
		x += item.width
		banner.Colors.Color = ColorSequence.new(Color3.fromHex(item.colors[1]), Color3.fromHex(item.colors[2]))
		if item.image == "avatar" then
			banner.Icon.Visible = false
			banner.Image.Visible = true
			banner.Image.Image = `rbxthumb://type=AvatarHeadShot&id={player.UserId}&w=150&h=150`
			banner.Text.Position = UDim2.fromOffset(80, 22)
			banner.Text.Size = UDim2.new(1, -88, 0, 28)
		else
			banner.Icon.Text = item.icon
		end
		if item.small then
			banner.Small.Text = item.small
			banner.Text.Position = UDim2.fromOffset(64, 31)
			banner.Text.Size = UDim2.new(1, -72, 0, 28)
		end

		local function fill()
			local count = #Players:GetPlayers()
			local values = { player = player.DisplayName, user = player.Name, count = count .. if count > 1 then " joueurs" else " joueur" }
			banner.Text.Text = item.text:gsub("{(%w+)}", values)
		end
		fill()
		if item.text:find("{count}", 1, true) then
			local connections = {
				Players.PlayerAdded:Connect(fill),
				Players.PlayerRemoving:Connect(function()
					task.defer(fill)
				end),
			}
			gui.Destroying:Connect(function()
				for _, connection in connections do
					connection:Disconnect()
				end
			end)
		end
	end
	return row
end

function Rows.changelog(info, parent)
	local row = clone("Changelog", parent)
	row.Title.Text = info.title
	row.Lines.Text = table.concat(info.lines, "\n")
	return row
end

function Rows.note(info, parent)
	local row = clone("Note", parent)
	row.Text = info.text
	return row
end

-- Boutons ---------------------------------------------------------------

local function makeButton(row, label, x, width, callback)
	local button = clone("Button", row)
	button.Text = label
	button.Position = UDim2.new(x, 1 + x * 6, 0, 1)
	button.Size = UDim2.new(width, if width < 1 then -5 else -2, 0, 36)
	Theme.onTheme(function()
		button.BackgroundColor3 = Theme.row
		button.TextColor3 = Theme.text
		button.Line.Color = Theme.row
	end)
	Anim.hover(button, function(over)
		Anim.tween(button.Line, 0.2, { Color = if over then Theme.muted else Theme.row })
	end)
	local function press()
		button.BackgroundColor3 = Theme.off
		Anim.tween(button, 0.5, { BackgroundColor3 = Theme.row })
		Rows.click()
		callback()
	end
	button.Activated:Connect(press)
	return button, press
end

function Rows.button(info, parent)
	local row = clone("ButtonRow", parent)
	local _, press = makeButton(row, info.label, 0, 1, function()
		Logic.trigger(info.id)
		if not info.quiet then
			Notify.toast(info.label, true, "Sans effet")
		end
	end)
	attachTooltip(row, info.desc)
	items[info.id] = { trigger = press }
	return row
end

function Rows.favorites(_, parent)
	local row = clone("Stack", parent)
	local empty = clone("Note", row)
	empty.Text = "Clique sur ☆ à côté d'une option pour l'épingler ici."
	local listFrame = clone("Stack", row)
	listFrame.LayoutOrder = 2

	refreshFavorites = function()
		for _, child in listFrame:GetChildren() do
			if child:IsA("GuiObject") then
				child:Destroy()
			end
		end
		local count = 0
		for i, id in favoriteIds do
			local meta = favoriteMeta[id]
			local item = items[id]
			if meta and item then
				count += 1
				local entry = clone("FavItem", listFrame)
				entry.LayoutOrder = i
				entry.BackgroundColor3 = Theme.row
				entry.Action.TextColor3 = Theme.text
				entry.Action.Text = meta.label .. (if meta.tab then "  ·  " .. meta.tab else "")
				entry.Unpin.TextColor3 = Theme.accent
				if item.get then
					local val = item.get()
					if type(val) == "boolean" then
						entry.State.Text = if val then "ON" else "OFF"
						entry.State.TextColor3 = if val then Theme.yes else Theme.no
					else
						entry.State.Text = tostring(val)
						entry.State.TextColor3 = Theme.muted
					end
				else
					entry.State.Text = ""
				end
				entry.Action.Activated:Connect(function()
					if item.trigger then
						item.trigger()
					elseif meta.tab and Rows.onJumpToTab then
						Rows.click()
						Rows.onJumpToTab(meta.tab)
					end
				end)
				entry.Unpin.Activated:Connect(function()
					Rows.click()
					toggleFavorite(id)
				end)
			end
		end
		empty.Visible = count == 0
	end

	Theme.onTheme(function()
		empty.TextColor3 = Theme.muted
		refreshFavorites()
	end)
	Theme.onAccent(refreshFavorites)
	refreshFavorites()
	return row
end

function Rows.configTransfer(_, parent)
	local row = clone("Stack", parent)
	local input = clone("InputRow", row)
	input.LayoutOrder = 1
	input.Box.PlaceholderText = "Colle une config JSON ici..."
	local btnRow = clone("ButtonRow", row)
	btnRow.LayoutOrder = 2
	local status = clone("Note", row)
	status.LayoutOrder = 3
	status.Text = "Exporte tes réglages en JSON ou importe une config partagée."

	Theme.onTheme(function()
		input.Box.BackgroundColor3 = Theme.bg
		input.Box.TextColor3 = Theme.text
		input.Box.PlaceholderColor3 = Theme.muted
		input.Box.Line.Color = Theme.off
		status.TextColor3 = Theme.muted
	end)

	makeButton(btnRow, "Exporter JSON", 0, 0.5, function()
		local ok, encoded = pcall(HttpService.JSONEncode, HttpService, capture())
		if not ok then
			status.Text = "Erreur d'export JSON."
			return
		end
		input.Box.Text = encoded
		local copied = false
		if type(setclipboard) == "function" then
			copied = pcall(setclipboard, encoded)
		end
		status.Text = if copied then "Config JSON copiée dans le presse-papier !" else "Config JSON prête dans le champ ci-dessus."
	end)

	makeButton(btnRow, "Importer JSON", 0.5, 0.5, function()
		local raw = input.Box.Text:match("^%s*(.-)%s*$")
		if raw == "" then
			status.Text = "Colle d'abord une config JSON dans le champ."
			return
		end
		local ok, decoded = pcall(HttpService.JSONDecode, HttpService, raw)
		if not ok or type(decoded) ~= "table" then
			status.Text = "JSON invalide : vérifie le texte collé."
			return
		end
		applyValues(decoded)
		activeName = nil
		refresh()
		status.Text = "Config importée avec succès !"
	end)

	return row
end

-- Configs ---------------------------------------------------------------

local MAX_CONFIGS, MAX_NAME = 20, 24
local configs = {} -- { { name, values } }
local autoName -- config chargée au démarrage
local selected -- config sélectionnée dans la liste
local activeName -- dernière config chargée ou enregistrée
local defaults = {}
local persistent = false
local ready = false
local refreshList, refreshEdit = function() end, function() end
local setStatus = function(_) end

local function capture()
	local values = {}
	for id, item in items do
		if item.get then
			values[id] = item.get()
		end
	end
	return values
end
local function applyValues(values)
	for id, item in items do
		if item.set then
			local value = values[id]
			if value == nil then
				value = defaults[id]
			end
			pcall(item.set, value)
		end
	end
end
local function refresh()
	refreshList()
	refreshEdit()
end

local function findConfig(name)
	for i, config in configs do
		if config.name:lower() == name:lower() then
			return config, i
		end
	end
	return nil
end
local function checkName(raw, except)
	local name = raw:match("^%s*(.-)%s*$")
	local length = utf8.len(name)
	if name == "" then
		return nil, "Donne un nom à la config."
	elseif not length or length > MAX_NAME then
		return nil, "Nom trop long (" .. MAX_NAME .. " caractères maximum)."
	end
	local existing = findConfig(name)
	if existing and existing ~= except then
		return nil, "Ce nom existe déjà."
	end
	return name
end

local lastValues -- derniers réglages envoyés par la sauvegarde automatique

local function send()
	if env then
		return -- pas de serveur : tout reste en mémoire
	end
	task.spawn(function()
		local remote = ReplicatedStorage:WaitForChild("MirageConfigs")
		local ok, response = pcall(function()
			return remote:InvokeServer("save", { list = configs, auto = autoName, last = lastValues })
		end)
		if not ok or not response.ok then
			setStatus("Sauvegarde impossible.")
		end
	end)
end
local function store(message)
	refresh()
	setStatus(message)
	send()
end

local function same(a, b)
	if type(a) ~= "table" or type(b) ~= "table" then
		return a == b
	end
	for key, value in a do
		if not same(value, b[key]) then
			return false
		end
	end
	for key in b do
		if a[key] == nil then
			return false
		end
	end
	return true
end
-- Compare les réglages toutes les 2 secondes et n'envoie que s'ils ont changé.
local function autosaveLoop()
	while gui.Parent do
		task.wait(2)
		local values = capture()
		if values.autosave == false then
			values = { autosave = false } -- on ne retient que le fait qu'elle est coupée
		end
		if not same(values, lastValues) then
			lastValues = values
			send()
		end
	end
end

-- Compteurs affichés à l'écran
local function startStats()
	local frames, elapsed = 0, 0
	local connection = RunService.RenderStepped:Connect(function(dt)
		frames += 1
		elapsed += dt
		if elapsed >= 0.5 then
			gui.Stats.StatFps.Text = math.round(frames / elapsed) .. " ips"
			gui.Stats.StatPing.Text = math.round(Players.LocalPlayer:GetNetworkPing() * 1000) .. " ms"
			gui.Stats.StatTime.Text = os.date("%H:%M")
			frames, elapsed = 0, 0
		end
	end)
	gui.Destroying:Connect(function()
		connection:Disconnect()
	end)
end

function Rows.configList(_, parent)
	local row = clone("Stack", parent)
	local input = clone("InputRow", row)
	input.LayoutOrder = 1
	input.Box.PlaceholderText = "Nom de la config"
	local buttonRow = clone("ButtonRow", row)
	buttonRow.LayoutOrder = 2
	local listFrame = clone("Stack", row)
	listFrame.LayoutOrder = 3
	local status = clone("Note", row)
	status.LayoutOrder = 4

	setStatus = function(message)
		status.Text = message
	end
	setStatus("Chargement...")

	local function create()
		if not ready then
			return
		end
		local name, problem = checkName(input.Box.Text)
		if not name then
			setStatus(problem)
			return
		elseif #configs >= MAX_CONFIGS then
			setStatus("Limite de " .. MAX_CONFIGS .. " configs atteinte.")
			return
		end
		selected = { name = name, values = capture() }
		activeName = name
		table.insert(configs, selected)
		input.Box.Text = ""
		store("« " .. name .. " » enregistrée.")
	end
	makeButton(buttonRow, "Enregistrer les réglages actuels", 0, 1, create)
	input.Box.FocusLost:Connect(function(enter)
		if enter then
			create()
		end
	end)

	refreshList = function()
		for _, child in listFrame:GetChildren() do
			if child:IsA("GuiButton") then
				child:Destroy()
			end
		end
		for i, config in configs do
			local button = clone("ConfigItem", listFrame)
			local on = config == selected
			button.LayoutOrder = i
			button.Text = config.name
			button.TextColor3 = if on then Theme.text else Theme.muted
			button.BackgroundTransparency = if on then 0 else 1
			button.Mark.BackgroundColor3 = Theme.accent
			button.Mark.Size = UDim2.new(0, 3, if on then 1 else 0, 0)
			button.State.Text = if config.name == activeName then "Active" elseif config.name == autoName then "Auto" else ""
			Anim.hover(button, function(over)
				if config ~= selected then
					Anim.tween(button, 0.15, { BackgroundTransparency = if over then 0.5 else 1 })
				end
			end)
			button.Activated:Connect(function()
				selected = config
				refresh()
			end)
		end
	end
	Theme.onAccent(function()
		refreshList()
	end)
	return row
end

function Rows.configEdit(_, parent)
	local row = clone("Stack", parent)
	local empty = clone("Note", row)
	empty.Text = "Choisis une config dans la liste."
	local editor = clone("Stack", row)
	editor.LayoutOrder = 1
	local input = clone("InputRow", editor)
	input.LayoutOrder = 1
	local rowsOfButtons = {}
	for i = 1, 3 do
		rowsOfButtons[i] = clone("ButtonRow", editor)
		rowsOfButtons[i].LayoutOrder = i + 1
	end
	local resetRow = clone("ButtonRow", row)
	resetRow.LayoutOrder = 2
	local confirmId = 0

	local function rename()
		local config = selected
		if not config then
			return
		end
		local name, problem = checkName(input.Box.Text, config)
		if not name then
			setStatus(problem)
			input.Box.Text = config.name
			return
		elseif name == config.name then
			return
		end
		if autoName == config.name then
			autoName = name
		end
		if activeName == config.name then
			activeName = name
		end
		config.name = name
		store("Renommée en « " .. name .. " ».")
	end

	makeButton(rowsOfButtons[1], "Charger", 0, 0.5, function()
		applyValues(selected.values)
		activeName = selected.name
		refresh()
		setStatus("« " .. selected.name .. " » chargée.")
	end)
	makeButton(rowsOfButtons[1], "Remplacer", 0.5, 0.5, function()
		selected.values = capture()
		activeName = selected.name
		store("« " .. selected.name .. " » mise à jour.")
	end)
	makeButton(rowsOfButtons[2], "Renommer", 0, 0.5, rename)
	input.Box.FocusLost:Connect(function(enter)
		if enter then
			rename()
		end
	end)
	local deleteButton
	deleteButton = makeButton(rowsOfButtons[2], "Supprimer", 0.5, 0.5, function()
		if deleteButton.Text == "Supprimer" then
			deleteButton.Text = "Confirmer"
			deleteButton.TextColor3 = Theme.danger
			confirmId += 1
			local id = confirmId
			task.delay(2.5, function()
				if id == confirmId then
					refreshEdit()
				end
			end)
			return
		end
		local name = selected.name
		table.remove(configs, table.find(configs, selected))
		selected = nil
		if autoName == name then
			autoName = nil
		end
		if activeName == name then
			activeName = nil
		end
		store("« " .. name .. " » supprimée.")
	end)
	local autoButton = makeButton(rowsOfButtons[3], "", 0, 1, function()
		autoName = if autoName ~= selected.name then selected.name else nil
		store(if autoName then "« " .. autoName .. " » sera chargée au démarrage." else "Chargement au démarrage désactivé.")
	end)
	makeButton(resetRow, "Remettre les réglages par défaut", 0, 1, function()
		if ready then
			applyValues(defaults)
			activeName = nil
			refresh()
			setStatus("Réglages par défaut remis.")
		end
	end)

	refreshEdit = function()
		confirmId += 1
		empty.Visible = selected == nil
		editor.Visible = selected ~= nil
		deleteButton.Text = "Supprimer"
		deleteButton.TextColor3 = Theme.text
		if selected then
			if not input.Box:IsFocused() then
				input.Box.Text = selected.name
			end
			autoButton.Text = if autoName == selected.name then "Ne plus charger au démarrage" else "Charger au démarrage"
		end
	end
	refreshEdit()
	return row
end

-- À appeler une fois tous les onglets construits.
function Rows.ready()
	defaults = capture()
	if not env then
		local ok, response = pcall(function()
			return ReplicatedStorage:WaitForChild("MirageConfigs"):InvokeServer("load")
		end)
		if ok and response.ok then
			persistent = response.persistent
			if response.data then
				configs = response.data.list or {}
				autoName = response.data.auto
				lastValues = response.data.last
			end
		end
	end
	ready = true
	local auto = autoName and findConfig(autoName)
	if auto then
		applyValues(auto.values)
		selected, activeName = auto, auto.name
	elseif lastValues then
		applyValues(lastValues)
	end
	refresh()
	startStats()
	task.spawn(autosaveLoop)
	setStatus(if persistent then "Réglages et configs gardés d'une partie à l'autre." else "Réglages et configs gardés pour cette partie seulement.")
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
			Logic.set(info.id, color, false)
		end)
		Theme.onAccent(function()
			local selected = Theme.accent == color
			Anim.tween(swatch.Fill, 0.25, { Size = if selected then UDim2.new(1, -8, 1, -8) else UDim2.fromScale(1, 1) })
			swatch.Ring.Enabled = selected
			swatch.Ring.Color = color
		end)
	end
	Logic.set(info.id, Theme.accent, true)
	Theme.onTheme(function()
		row.BackgroundColor3 = Theme.row
		row.Label.TextColor3 = Theme.text
	end)
	attachTooltip(row, info.desc)
	items[info.id] = {
		get = function()
			return Theme.accent:ToHex()
		end,
		set = function(value)
			local color = Color3.fromHex(value)
			Theme.setAccent(color)
			Logic.set(info.id, color, false)
		end,
	}
	return row
end

function Rows.textbox(info, parent)
	local row = clone("TextRow", parent)
	local box = row.Box
	row.Label.Text = info.label
	box.PlaceholderText = info.placeholder or ""
	local value = ""
	box.Focused:Connect(function()
		Anim.tween(box.Line, 0.2, { Color = Theme.muted })
	end)
	box.FocusLost:Connect(function()
		value = box.Text:sub(1, 100)
		if not utf8.len(value) then
			value = "" -- coupé au milieu d'un caractère spécial
		end
		box.Text = value
		Anim.tween(box.Line, 0.2, { Color = Theme.bg })
		Logic.set(info.id, value, false)
	end)
	Logic.set(info.id, value, true)
	Theme.onTheme(function()
		row.BackgroundColor3 = Theme.row
		row.Label.TextColor3 = Theme.text
		box.BackgroundColor3 = Theme.bg
		box.TextColor3 = Theme.text
		box.PlaceholderColor3 = Theme.muted
		box.Line.Color = Theme.bg
	end)
	attachTooltip(row, info.desc)
	attachFavorite(row, info)
	items[info.id] = {
		get = function()
			return value
		end,
		set = function(new)
			value = tostring(new or "")
			box.Text = value
			Logic.set(info.id, value, false)
		end,
	}
	return row
end

function Rows.roles(info, parent)
	local row = clone("Roles", parent)
	local selected = {}
	local painters = {}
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

	local function getNames()
		local names = {}
		for i, option in info.options do
			if selected[i] then
				table.insert(names, option.name)
			end
		end
		return names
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
		painters[i] = paint
		Anim.hover(button, function(value)
			over = value
			paint(0.2)
		end)
		button.Activated:Connect(function()
			selected[i] = not selected[i]
			paint(0.3)
			Rows.click()
			updatePreview(i)
			Logic.set(info.id, getNames(), false)
		end)
		paint(0)
	end
	updatePreview()
	Logic.set(info.id, getNames(), true)
	Theme.onTheme(function()
		row.BackgroundColor3 = Theme.row
		row.Label.TextColor3 = Theme.text
		row.Bar.BackgroundColor3 = Theme.bg
		for _, paint in painters do
			paint(0)
		end
	end)
	attachTooltip(row, info.desc)
	items[info.id] = {
		get = getNames,
		set = function(names)
			for i, option in info.options do
				selected[i] = table.find(names, option.name) ~= nil
				painters[i](0.3)
			end
			updatePreview()
			Logic.set(info.id, getNames(), false)
		end,
	}
	return row
end

function Rows.preview(_, parent)
	local row = clone("Preview", parent)
	Preview.start(row)
	return row
end

return Rows
