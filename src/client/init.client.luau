-- Client : construit les onglets à partir des JSON (serveur ou loader standalone).
-- Purement décoratif : aucun bouton n'agit sur le jeu.
local env = ...
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Anim = if env then env.Anim else require(script:WaitForChild("Anim"))
local Logic = if env then env.Logic else require(script:WaitForChild("Logic"))
local Theme = if env then env.Theme else require(script:WaitForChild("Theme"))
local Window = if env then env.Window else require(script:WaitForChild("Window"))
local Rows = if env then env.Rows else require(script:WaitForChild("Rows"))

local gui = if env then env.gui else script.Parent
local templates = gui.Templates
local body = gui.Window.Shell.Body
local sidebar, header, pages, veil = body.Sidebar, body.Header, body.Pages, body.Veil

local TAB_STEP = 42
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
	local shift = if selected then 4 elseif over then 2 else 0
	Anim.tween(tab.button.Icon, 0.25, { Position = UDim2.fromOffset(8 + shift, 0) })
	Anim.tween(tab.button.Label, 0.25, { Position = UDim2.fromOffset(38 + shift, 0) })
	if not tab.highlight then
		tab.button.Icon.TextColor3 = Theme.text
		tab.button.Label.TextColor3 = Theme.text
		Anim.tween(tab.button.Back, 0.25, { BackgroundColor3 = if selected or over then Theme.row else Theme.tabIdle })
	end
end

local function refreshTabBadges()
	if body.Search.Text ~= "" then
		return
	end
	for _, tab in tabs do
		local activeCount = 0
		for _, id in tab.toggleIds do
			if Rows.getValue(id) == true then
				activeCount += 1
			end
		end
		tab.button.Count.Text = if activeCount > 0 then tostring(activeCount) else ""
		tab.button.Count.TextColor3 = Theme.accent
	end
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
	Anim.tween(sidebar.Indicator, 0.35, { Position = UDim2.fromOffset(0, sidebar.Tabs.Position.Y.Offset + index * TAB_STEP - 6) })

	-- La page monte pendant que le voile disparaît.
	tab.page.Visible = true
	veil.BackgroundTransparency = 0
	Anim.tween(veil, 0.35, { BackgroundTransparency = 1 }, Enum.EasingStyle.Quad)
	tab.page.Column.Position = UDim2.fromOffset(0, 24)
	Anim.tween(tab.page.Column, 0.45, { Position = UDim2.new() })
end

-- Replie ou déplie une section
local function setupCollapse(frame)
	local holder, rows, vertical = frame.Holder, frame.Holder.Rows, frame.Header.Collapse.Vertical
	local isOpen, id = true, 0
	frame.Header.Collapse.Activated:Connect(function()
		isOpen = not isOpen
		id += 1
		local mine = id
		local scale = gui.Window.Scale.Scale
		holder.AutomaticSize = Enum.AutomaticSize.None
		holder.Size = UDim2.new(1, 0, 0, if isOpen then holder.Size.Y.Offset else rows.AbsoluteSize.Y / scale)
		Anim.tween(vertical, 0.25, { Size = UDim2.fromOffset(2, if isOpen then 0 else 18) })
		local target = if isOpen then rows.AbsoluteSize.Y / scale else 0
		Anim.tween(holder, 0.35, { Size = UDim2.new(1, 0, 0, target) }).Completed:Wait()
		if isOpen and mine == id then
			holder.Size = UDim2.fromScale(1, 0)
			holder.AutomaticSize = Enum.AutomaticSize.Y -- les listes déroulantes peuvent de nouveau l'agrandir
		end
	end)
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
		if query == "" then
			tab.button.Count.TextColor3 = Theme.accent
		else
			tab.button.Count.TextColor3 = Theme.muted
			tab.button.Count.Text = tostring(count)
		end
		if count > 0 and not firstMatch then
			firstMatch = index
		end
	end
	if query == "" then
		refreshTabBadges()
	end
	pages.Empty.Visible = firstMatch == nil
	if firstMatch and tabs[current].count == 0 then
		selectTab(firstMatch)
	end
end

local function build(data)
	header.Title.Text = data.name .. " - v" .. data.version
	Theme.accent = Color3.fromHex(data.theme.accent)
	Theme.onAccent(function()
		sidebar.Indicator.BackgroundColor3 = Theme.accent
		header.Divider.BackgroundColor3 = Theme.accent
		gui.OpenButton.Mark.BackgroundColor3 = Theme.accent
		refreshTabBadges()
	end)
	Theme.onTheme(function()
		gui.Window.Shell.BackgroundColor3 = Theme.panel
		if gui.Window.Shell:FindFirstChild("Line") then
			gui.Window.Shell.Line.Color = Theme.border
		end
		sidebar.BackgroundColor3 = Theme.side
		header.BackgroundColor3 = Theme.bg
		header.Title.TextColor3 = Theme.text
		header.Minimize.BackgroundColor3 = Theme.row
		header.Minimize.TextColor3 = Theme.text
		header.Close.BackgroundColor3 = Theme.row
		body.Search.BackgroundColor3 = Theme.bg
		body.Search.TextColor3 = Theme.text
		body.Search.PlaceholderColor3 = Theme.muted
		body.Search.Icon.TextColor3 = Theme.muted
		if body.Search:FindFirstChild("Clear") then
			body.Search.Clear.TextColor3 = Theme.muted
		end
		body.Search.Line.Color = if body.Search:IsFocused() then Theme.muted else Theme.bg
		veil.BackgroundColor3 = Theme.panel
		pages.Empty.TextColor3 = Theme.muted
		gui.OpenButton.BackgroundColor3 = Theme.bg
		gui.OpenButton.TextColor3 = Theme.text
		gui.OpenButton.Line.Color = Theme.off
		for _, stat in gui.Stats:GetChildren() do
			if stat:IsA("TextLabel") then
				stat.BackgroundColor3 = Theme.bg
				stat.TextColor3 = Theme.text
			end
		end
		for _, tab in tabs do
			paintTab(tab)
			tab.page.ScrollBarImageColor3 = Theme.off
			for _, card in tab.cards do
				if card.frame.Header.Visible then
					card.frame.Header.Title.TextColor3 = Theme.text
					card.frame.Header.Collapse.Horizontal.BackgroundColor3 = Theme.text
					card.frame.Header.Collapse.Vertical.BackgroundColor3 = Theme.text
				end
			end
		end
	end)

	for i, info in data.tabs do
		local button = clone("Tab", sidebar.Tabs)
		button.Label.Text = info.name
		button.Icon.Text = info.icon
		button.LayoutOrder = i
		if info.highlight then
			button.Back.BackgroundColor3 = Color3.new(1, 1, 1)
			button.Back.Highlight.Enabled = true
		end
		local page = clone("Page", pages)
		page.Visible = false
		local tab = { name = info.name, button = button, page = page, highlight = info.highlight, cards = {}, toggleIds = {} }
		tabs[i] = tab

		for order, cardInfo in info.cards do
			local frame = clone("Card", page.Column)
			frame.LayoutOrder = order
			if cardInfo.title then
				frame.Header.Title.Text = cardInfo.title
				setupCollapse(frame)
				Theme.onAccent(function()
					frame.Header.Underline.BackgroundColor3 = Theme.accent
				end)
			else
				frame.Header.Visible = false
			end
			local card = { frame = frame, rows = {} }
			table.insert(tab.cards, card)
			for position, rowInfo in cardInfo.rows do
				local builder = Rows[rowInfo.type]
				if builder then
					rowInfo.id = rowInfo.id or (info.name .. "/" .. tostring(rowInfo.label or rowInfo.type))
					rowInfo._tab = info.name
					local row = builder(rowInfo, frame.Holder.Rows, data)
					row.LayoutOrder = position
					if rowInfo.type == "toggle" and not rowInfo.ui and not rowInfo.quiet then
						table.insert(tab.toggleIds, rowInfo.id)
					end
					table.insert(card.rows, { row = row, text = normalize((rowInfo.label or rowInfo.text or "") .. " " .. (cardInfo.title or "")) })
				else
					warn("[Mirage] Type de ligne inconnu : " .. tostring(rowInfo.type))
				end
			end
		end

		Anim.hover(button, function(over)
			paintTab(tab, over)
		end)
		button.Activated:Connect(function()
			Rows.click()
			selectTab(i)
		end)
	end

	sidebar.Indicator.Visible = true
	Rows.onToggleChanged = refreshTabBadges
	Rows.onJumpToTab = function(tabName)
		for idx, t in tabs do
			if t.name == tabName then
				selectTab(idx)
				break
			end
		end
	end
	selectTab(1)
	refreshTabBadges()
	task.spawn(Rows.ready)
	local box = body.Search
	local clearBtn = box:FindFirstChild("Clear")
	box:GetPropertyChangedSignal("Text"):Connect(function()
		if clearBtn then
			clearBtn.Visible = box.Text ~= ""
		end
		search(box.Text)
	end)
	if clearBtn then
		clearBtn.Activated:Connect(function()
			Rows.click()
			box.Text = ""
		end)
	end
	box.Focused:Connect(function()
		Anim.tween(box.Line, 0.2, { Color = Theme.muted })
	end)
	box.FocusLost:Connect(function()
		Anim.tween(box.Line, 0.2, { Color = Theme.bg })
	end)

	-- Raccourci Ctrl + K pour focus la recherche instantanément
	local searchShortcut = UserInputService.InputBegan:Connect(function(input, gameProcessed)
		if gameProcessed or not Window.isOpen() then
			return
		end
		if input.UserInputType == Enum.UserInputType.Keyboard and input.KeyCode == Enum.KeyCode.K then
			if UserInputService:IsKeyDown(Enum.KeyCode.LeftControl) or UserInputService:IsKeyDown(Enum.KeyCode.RightControl) then
				box:CaptureFocus()
			end
		end
	end)
	gui.Destroying:Connect(function()
		searchShortcut:Disconnect()
	end)
end

-- Boutons d'ouverture et de fermeture
Window.start(gui)
header.Close.Activated:Connect(Window.toggle)
header.Minimize.Activated:Connect(Window.minimize)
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
for _, button in { header.Close, header.Minimize } do
	Anim.hover(button, function(over)
		Anim.tween(button, 0.2, { BackgroundTransparency = if over then 0 else 1 })
	end)
end
Anim.hover(gui.OpenButton, function(over)
	Anim.tween(gui.OpenButton.Line, 0.2, { Color = if over then Theme.muted else Theme.off })
end)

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

header.Title.Text = "Mirage - chargement"
local response = if env and env.loadData then env.loadData() else ReplicatedStorage:WaitForChild("MirageGetData"):InvokeServer()
loading = false
if response.ok then
	build(response.data)
	if type(response.data.autostart) == "table" then
		for _, id in response.data.autostart do
			if type(id) == "string" then
				task.spawn(Logic.set, id, true, false)
			end
		end
	end
else
	header.Title.Text = "Mirage - connexion impossible"
	pages.Empty.Text = if env then "Impossible de télécharger les fichiers JSON." else "Vérifie l'adresse BaseUrl et l'option « Allow HTTP Requests »."
	pages.Empty.Visible = true
end
