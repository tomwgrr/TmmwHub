-- Client : construit les onglets à partir des JSON (serveur ou loader standalone).
-- Purement décoratif : aucun bouton n'agit sur le jeu.
local env = ...
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Anim = if env then env.Anim else require(script:WaitForChild("Anim"))
local Theme = if env then env.Theme else require(script:WaitForChild("Theme"))
local Window = if env then env.Window else require(script:WaitForChild("Window"))
local Rows = if env then env.Rows else require(script:WaitForChild("Rows"))

local gui = if env then env.gui else script.Parent
local templates = gui.Templates
local body = gui.Window.Shell.Body
local sidebar, header, pages, veil = body.Sidebar, body.Header, body.Pages, body.Veil

local TAB_STEP = 44
local tabs = {} -- { name, button, page, cards = { { frame, rows = { { row, text } } } } }
local current

local function clone(name, parent)
	local copy = templates[name]:Clone()
	copy.Visible = true
	copy.Parent = parent
	return copy
end

local function paintTab(tab, over)
	local selected = tabs[current] == tab
	Anim.tween(tab.button, 0.25, { TextColor3 = if selected or over then Theme.text else Theme.muted })
	Anim.tween(tab.button.Pad, 0.3, { PaddingLeft = UDim.new(0, if selected then 20 elseif over then 17 else 14) })
end

local function selectTab(index)
	if current == index then
		return
	end
	local previous = tabs[current]
	current = index
	local tab = tabs[index]
	if previous then
		previous.page.Visible = false
		paintTab(previous)
	end
	paintTab(tab)
	Anim.tween(sidebar.Indicator, 0.35, { Position = UDim2.fromOffset(10, sidebar.Tabs.Position.Y.Offset + (index - 1) * TAB_STEP) })

	header.Title.Text = tab.name
	header.Title.TextTransparency = 1
	header.Title.Position = UDim2.fromOffset(28, 0)
	Anim.tween(header.Title, 0.35, { TextTransparency = 0, Position = UDim2.fromOffset(20, 0) })

	-- Les colonnes montent l'une après l'autre pendant que le voile disparaît.
	tab.page.Visible = true
	veil.BackgroundTransparency = 0
	Anim.tween(veil, 0.35, { BackgroundTransparency = 1 }, Enum.EasingStyle.Quad)
	for i = 1, 2 do
		local column = tab.page["Col" .. i]
		local x = column.Position.X
		column.Position = UDim2.new(x, UDim.new(0, 14 + i * 14))
		Anim.tween(column, 0.4 + i * 0.08, { Position = UDim2.new(x, UDim.new(0, 1)) })
	end
end

-- Recherche sans tenir compte des accents ni des majuscules
local PLAIN = { ["é"] = "e", ["è"] = "e", ["ê"] = "e", ["É"] = "e", ["à"] = "a", ["â"] = "a", ["î"] = "i", ["ô"] = "o", ["ù"] = "u", ["û"] = "u", ["ç"] = "c" }
local function normalize(value)
	return (value:gsub("[\194-\244][\128-\191]*", PLAIN):lower())
end

local function search(query)
	query = normalize(query)
	local firstMatch
	for index, tab in tabs do
		local count = 0
		for _, card in tab.cards do
			local cardCount = 0
			for _, item in card.rows do
				local match = query == "" or item.text:find(query, 1, true) ~= nil
				item.row.Visible = match
				if match then
					cardCount += 1
				end
			end
			card.frame.Visible = cardCount > 0
			count += cardCount
		end
		tab.count = count
		tab.button.Count.Text = if query == "" then "" else tostring(count)
		if count > 0 and not firstMatch then
			firstMatch = index
		end
	end
	pages.Empty.Visible = firstMatch == nil
	if firstMatch and tabs[current].count == 0 then
		selectTab(firstMatch)
	end
end

local function build(data)
	sidebar.Title.Text = data.name
	sidebar.Version.Text = "Version " .. data.version
	Theme.accent = Color3.fromHex(data.theme.accent)
	Theme.onAccent(function()
		sidebar.Indicator.Mark.BackgroundColor3 = Theme.accent
	end)

	for i, info in data.tabs do
		local button = clone("Tab", sidebar.Tabs)
		button.Text = info.name
		button.LayoutOrder = i
		local page = clone("Page", pages)
		page.Visible = false
		local tab = { name = info.name, button = button, page = page, cards = {} }
		tabs[i] = tab

		for order, cardInfo in info.cards do
			local frame = clone("Card", page["Col" .. cardInfo.col])
			frame.LayoutOrder = order
			frame.Title.Text = cardInfo.title
			local card = { frame = frame, rows = {} }
			table.insert(tab.cards, card)
			for position, rowInfo in cardInfo.rows do
				local builder = Rows[rowInfo.type]
				if builder then
					rowInfo.id = rowInfo.id or (info.name .. "/" .. tostring(rowInfo.label or rowInfo.type))
					local row = builder(rowInfo, frame, data)
					row.LayoutOrder = position
					table.insert(card.rows, { row = row, text = normalize((rowInfo.label or "") .. " " .. cardInfo.title) })
				else
					warn("[Mirage] Type de ligne inconnu : " .. tostring(rowInfo.type))
				end
			end
		end

		Anim.hover(button, function(over)
			paintTab(tab, over)
		end)
		button.Activated:Connect(function()
			selectTab(i)
		end)
	end

	sidebar.Indicator.Visible = true
	selectTab(1)
	task.spawn(Rows.ready)
	local box = sidebar.Search
	box:GetPropertyChangedSignal("Text"):Connect(function()
		search(box.Text)
	end)
	box.Focused:Connect(function()
		Anim.tween(box.Line, 0.2, { Color = Theme.muted })
	end)
	box.FocusLost:Connect(function()
		Anim.tween(box.Line, 0.2, { Color = Theme.off })
	end)
end

-- Boutons d'ouverture et de fermeture
Window.start(gui)
header.Close.Activated:Connect(Window.toggle)
gui.OpenButton.Activated:Connect(Window.toggle)
if env and env.keybind then
	local inputConn = UserInputService.InputBegan:Connect(function(input, gameProcessed)
		if gameProcessed or not env.keybind.enabled then
			return
		end
		if input.UserInputType == Enum.UserInputType.Keyboard and input.KeyCode == env.keybind.keyCode then
			Window.toggle()
		end
	end)
	gui.Destroying:Connect(function()
		inputConn:Disconnect()
	end)
else
	ReplicatedStorage:WaitForChild("MirageInput"):WaitForChild("ToggleMenu").Pressed:Connect(Window.toggle)
end
Anim.hover(header.Close, function(over)
	Anim.tween(header.Close, 0.2, { BackgroundTransparency = if over then 0 else 1, TextColor3 = if over then Theme.text else Theme.muted })
end)
Anim.hover(gui.OpenButton, function(over)
	Anim.tween(gui.OpenButton.Line, 0.2, { Color = if over then Theme.muted else Theme.off })
end)

local player = Players.LocalPlayer
sidebar.PlayerName.Text = player.DisplayName
sidebar.Avatar.Image = `rbxthumb://type=AvatarHeadShot&id={player.UserId}&w=150&h=150`

-- Barre de chargement pendant les requêtes du serveur
local loading = true
task.spawn(function()
	local fill = header.Progress.Fill
	while loading do
		fill.Position = UDim2.fromScale(-0.3, 0)
		Anim.tween(fill, 0.8, { Position = UDim2.fromScale(1, 0) }, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut)
		task.wait(0.85)
	end
	header.Progress.Visible = false
end)

header.Title.Text = "Chargement"
local response = if env and env.loadData then env.loadData() else ReplicatedStorage:WaitForChild("MirageGetData"):InvokeServer()
loading = false
if response.ok then
	build(response.data)
else
	header.Title.Text = "Connexion impossible"
	pages.Empty.Text = if env then "Impossible de télécharger les fichiers JSON." else "Vérifie l'adresse BaseUrl et l'option « Allow HTTP Requests »."
	pages.Empty.Visible = true
end
