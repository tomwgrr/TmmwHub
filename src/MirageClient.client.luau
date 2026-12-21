-- Client : remplit l'interface en clonant les modèles du dossier Templates.
-- Purement décoratif : aucun bouton n'agit sur le jeu.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local gui = script.Parent
local window = gui:WaitForChild("Window")
local templates = gui:WaitForChild("Templates")
local activeList = gui:WaitForChild("ActiveList")
local toasts = gui:WaitForChild("Toasts")
local sidebar, header, pages = window.Sidebar, window.Header, window.Pages

local OFF, CARD = Color3.fromHex("#3A3C40"), Color3.fromHex("#1F2023")
local INK, SAND, MUTED = Color3.fromHex("#18191B"), Color3.fromHex("#E8E8E8"), Color3.fromHex("#9A9CA1")
local accent = Color3.fromHex("#D9D9D9")
local repaint = {} -- fonctions à rappeler quand la couleur change
local previewParts = {}
local previewState = {}

local function tween(object, props, duration)
	TweenService:Create(object, TweenInfo.new(duration or 0.16, Enum.EasingStyle.Quad), props):Play()
end

local function clone(name, parent)
	local copy = templates[name]:Clone()
	copy.Visible = true
	copy.Parent = parent
	return copy
end

local function onAccent(callback)
	table.insert(repaint, callback)
	callback()
end

local function setAccent(color)
	accent = color
	for _, callback in repaint do
		callback()
	end
end

local function toast(text)
	if not toasts.Visible then
		return
	end
	local item = clone("Toast", toasts)
	item.Label.Text = text
	item.Scale.Scale = 0.8
	tween(item.Scale, { Scale = 1 })
	task.delay(1.8, function()
		tween(item.Scale, { Scale = 0 })
		task.wait(0.18)
		item:Destroy()
	end)
end

-- Un constructeur par type de ligne trouvé dans les JSON
local rows = {}

function rows.toggle(info, parent)
	local row = clone("Toggle", parent)
	row.Label.Text = info.label
	local on = info.on == true
	local activeItem

	local function apply(instant)
		local duration = if instant then 0 else 0.16
		tween(row.Track, { BackgroundColor3 = if on then accent else OFF }, duration)
		tween(row.Track.Knob, { Position = UDim2.new(0, if on then 21 else 3, 0.5, 0), BackgroundColor3 = if on then INK else SAND }, duration)
		row.Label.TextColor3 = if on then SAND else MUTED
		if info.ui then
			gui[info.ui].Visible = on
		elseif info.preview then
			previewState[info.preview] = on
			if previewParts[info.preview] then
				previewParts[info.preview].Visible = on
			end
		end
		if on and not info.ui and not activeItem then
			activeItem = clone("ActiveItem", activeList)
			activeItem.Text = info.label
			activeItem.LayoutOrder = -utf8.len(info.label)
		elseif not on and activeItem then
			activeItem:Destroy()
			activeItem = nil
		end
	end

	onAccent(function()
		apply(true)
	end)
	row.Activated:Connect(function()
		on = not on
		apply()
		toast(info.label .. if on then " activé" else " désactivé")
	end)
end

function rows.slider(info, parent)
	local row = clone("Slider", parent)
	row.Label.Text = info.label
	local bar = row.Hit.Bar

	local function set(value)
		value = math.clamp(math.round(value), info.min, info.max)
		local ratio = (value - info.min) / (info.max - info.min)
		bar.Fill.Size = UDim2.fromScale(ratio, 1)
		bar.Knob.Position = UDim2.fromScale(ratio, 0.5)
		row.Value.Text = value .. (info.suffix or "")
	end
	local function fromPointer(position)
		local ratio = math.clamp((position.X - bar.AbsolutePosition.X) / bar.AbsoluteSize.X, 0, 1)
		set(info.min + ratio * (info.max - info.min))
	end

	set(info.value)
	row.Hit.Drag.DragStart:Connect(fromPointer)
	row.Hit.Drag.DragContinue:Connect(fromPointer)
	onAccent(function()
		bar.Fill.BackgroundColor3 = accent
	end)
end

function rows.choice(info, parent)
	local row = clone("Choice", parent)
	row.Label.Text = info.label
	local index = 1
	row.Pick.Text = info.options[index]
	row.Pick.Activated:Connect(function()
		index = index % #info.options + 1
		row.Pick.Text = info.options[index]
	end)
end

function rows.key(info, parent)
	local row = clone("Key", parent)
	row.Label.Text = info.label
	row.Cap.Text = info.key
end

function rows.swatches(info, parent, data)
	local row = clone("Swatches", parent)
	row.Label.Text = info.label
	for _, hex in data.theme.accents do
		local color = Color3.fromHex(hex)
		local swatch = clone("Swatch", row.List)
		swatch.BackgroundColor3 = color
		swatch.Activated:Connect(function()
			setAccent(color)
		end)
		onAccent(function()
			swatch.Ring.Enabled = accent == color
		end)
	end
end

function rows.preview(_, parent)
	local row = clone("Preview", parent)
	for _, name in { "Box", "PlayerName", "Health", "Distance", "Tracer" } do
		previewParts[name] = row[name]
		row[name].Visible = previewState[name] == true
	end
	onAccent(function()
		row.Box.Line.Color = accent
		row.Tracer.BackgroundColor3 = accent
	end)
end

local function build(data)
	sidebar.Title.Text = data.name
	sidebar.Version.Text = "Version " .. data.version
	accent = Color3.fromHex(data.theme.accent)

	local current
	local selectTab
	for i, tab in data.tabs do
		local button = clone("Tab", sidebar.Tabs)
		button.Text = tab.name
		button.LayoutOrder = i
		local page = clone("Page", pages)
		page.Visible = false
		for order, card in tab.cards do
			local frame = clone("Card", page["Col" .. card.col])
			frame.LayoutOrder = order
			frame.Title.Text = card.title
			for _, info in card.rows do
				local builder = rows[info.type]
				if builder then
					builder(info, frame, data)
				else
					warn("[Mirage] Type de ligne inconnu : " .. tostring(info.type))
				end
			end
			-- L'ordre des lignes suit celui du JSON.
			local position = 0
			for _, child in frame:GetChildren() do
				if child:IsA("GuiObject") and child.Name ~= "Title" then
					position += 1
					child.LayoutOrder = position
				end
			end
		end

		local function paint()
			local selected = current == i
			button.BackgroundTransparency = if selected then 0 else 1
			button.BackgroundColor3 = CARD
			button.TextColor3 = if selected then SAND else MUTED
			page.Visible = selected
		end
		onAccent(paint)
		button.Activated:Connect(function()
			selectTab(i)
		end)
	end

	selectTab = function(i)
		current = i
		header.Title.Text = data.tabs[i].name
		header.Desc.Text = data.tabs[i].desc or ""
		setAccent(accent)
	end
	selectTab(1)
end

-- Taille : la fenêtre rétrécit sur les petits écrans
local fit = 1
local isOpen = true
local function updateScale()
	fit = math.min(1, gui.AbsoluteSize.X / 820, gui.AbsoluteSize.Y / 540)
	if isOpen then
		window.Scale.Scale = fit
	end
end
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(updateScale)
updateScale()

local toggleId = 0
local function toggleWindow()
	isOpen = not isOpen
	toggleId += 1
	local id = toggleId
	gui.OpenButton.Visible = not isOpen
	if isOpen then
		window.Visible = true
		tween(window.Scale, { Scale = fit })
	else
		tween(window.Scale, { Scale = fit * 0.9 }, 0.1)
		task.wait(0.1)
		if id == toggleId then
			window.Visible = false
		end
	end
end
header.Close.Activated:Connect(toggleWindow)
gui.OpenButton.Activated:Connect(toggleWindow)
ReplicatedStorage:WaitForChild("MirageInput").ToggleMenu.Pressed:Connect(toggleWindow)

-- Déplacement par l'en-tête
local dragFrom, windowFrom
header.Drag.DragStart:Connect(function(position)
	dragFrom, windowFrom = position, window.Position
end)
header.Drag.DragContinue:Connect(function(position)
	local delta = position - dragFrom
	window.Position = windowFrom + UDim2.fromOffset(delta.X, delta.Y)
end)

header.Title.Text = "Chargement"
header.Desc.Text = "Téléchargement des onglets..."
local response = ReplicatedStorage:WaitForChild("MirageGetData"):InvokeServer()
if response.ok then
	build(response.data)
else
	header.Title.Text = "Connexion impossible"
	header.Desc.Text = "Vérifie l'adresse et l'option « Allow HTTP Requests »."
end
