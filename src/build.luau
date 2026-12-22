-- Dessine l'interface dans StarterGui (mode Edit) ou dans un conteneur cible (mode standalone).
local buildOptions = ...
local standalone = type(buildOptions) == "table" and buildOptions.standalone == true
local StarterGui = game:GetService("StarterGui")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
if not standalone then
	assert(not StarterGui:FindFirstChild("Mirage"), "StarterGui.Mirage existe déjà")
end

local hex = Color3.fromHex
local BG, PANEL, ROW = hex("#1D1D1D"), hex("#232323"), hex("#2C2C2C")
local OFF, LINE = hex("#404040"), hex("#383838")
local TEXT, MUTED, ACCENT = hex("#F2F2F2"), hex("#A8A8A8"), hex("#FF8A1F")
local U, O, S = UDim2.new, UDim2.fromOffset, UDim2.fromScale
local V = Vector2.new
local CENTER = V(0.5, 0.5)
local BOLD, MED, REG = Enum.FontWeight.SemiBold, Enum.FontWeight.Medium, Enum.FontWeight.Regular
local WIDTH, HEIGHT, SIDE, HEAD = 760, 560, 150, 32

local function new(class, parent, props)
	local object = Instance.new(class)
	if object:IsA("GuiObject") then
		object.BorderSizePixel = 0
	end
	if object:IsA("GuiButton") then
		object.AutoButtonColor = false
	end
	for key, value in props or {} do
		object[key] = value
	end
	object.Parent = parent
	return object
end
local function text(class, parent, name, content, size, weight, color, props)
	local label = new(class, nil, {
		Name = name, Text = content, TextSize = size, TextColor3 = color,
		FontFace = Font.fromName("Montserrat", weight), BackgroundTransparency = 1,
		TextXAlignment = Enum.TextXAlignment.Left,
	})
	for key, value in props or {} do
		label[key] = value
	end
	label.Parent = parent
	return label
end
local function list(parent, gap, props)
	local layout = new("UIListLayout", parent, { Padding = UDim.new(0, gap), SortOrder = Enum.SortOrder.LayoutOrder })
	for key, value in props or {} do
		layout[key] = value
	end
end
local function pad(parent, x, y)
	new("UIPadding", parent, {
		Name = "Pad",
		PaddingLeft = UDim.new(0, x), PaddingRight = UDim.new(0, x),
		PaddingTop = UDim.new(0, y), PaddingBottom = UDim.new(0, y),
	})
end
local function stroke(parent, color, name)
	return new("UIStroke", parent, {
		Name = name or "Line", Color = color, Thickness = 1,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border, LineJoinMode = Enum.LineJoinMode.Miter,
	})
end

-- Police d'icônes fournie par Roblox : le texte est le nom de l'icône
local ICONS = "rbxasset://LuaPackages/Packages/_Index/BuilderIcons/BuilderIcons/BuilderIcons.json"
local function icon(parent, name, size, props)
	local label = text("TextLabel", parent, "Icon", name, size, REG, TEXT, props)
	label.FontFace = Font.new(ICONS, Enum.FontWeight.Regular)
	label.TextXAlignment = Enum.TextXAlignment.Center
	return label
end
-- Trait de couleur qui s'efface vers la droite
local function underline(parent, name, props)
	local line = new("Frame", parent, { Name = name, BackgroundColor3 = ACCENT })
	for key, value in props do
		line[key] = value
	end
	new("UIGradient", line, { Transparency = NumberSequence.new(0, 1) })
	return line
end

local gui = new("ScreenGui", nil, { Name = "Mirage", ResetOnSpawn = false, DisplayOrder = 10, ZIndexBehavior = Enum.ZIndexBehavior.Sibling })

-- Hors fenêtre (dessiné derrière elle)
local active = new("Frame", gui, { Name = "ActiveList", Visible = false, AnchorPoint = V(1, 0), Position = U(1, 0, 0, 12), Size = O(240, 400), BackgroundTransparency = 1 })
list(active, 2)
local toasts = new("Frame", gui, { Name = "Toasts", Visible = false, ZIndex = 3, AnchorPoint = V(1, 1), Position = U(1, -16, 1, -16), Size = O(260, 400), BackgroundTransparency = 1 })
list(toasts, 8, { VerticalAlignment = Enum.VerticalAlignment.Bottom })

-- Compteurs en haut à gauche
local stats = new("Frame", gui, { Name = "Stats", Position = O(12, 12), Size = O(400, 26), BackgroundTransparency = 1 })
list(stats, 4, { FillDirection = Enum.FillDirection.Horizontal })
for i, name in { "StatFps", "StatPing", "StatTime" } do
	local stat = text("TextLabel", stats, name, "", 15, MED, TEXT, { Visible = false, LayoutOrder = i, AutomaticSize = Enum.AutomaticSize.X, Size = O(0, 26), BackgroundColor3 = BG, BackgroundTransparency = 0.2 })
	pad(stat, 10, 0)
end

-- Sons du menu
local audio = new("Folder", gui, { Name = "Audio" })
local output = new("AudioDeviceOutput", audio, { Name = "Output" })
for name, file in { Clic = "volume_slider.ogg", Rebond = "action_jump_land.mp3" } do
	local player = new("AudioPlayer", audio, { Name = name, Asset = "rbxasset://sounds/" .. file, Volume = 0.5 })
	new("Wire", player, { SourceInstance = player, TargetInstance = output })
end

-- Fenêtre : Window change de taille depuis le haut, Shell découpe, Body garde sa taille fixe
local window = new("Frame", gui, { Name = "Window", ZIndex = 2, AnchorPoint = V(0.5, 0), Position = U(0.5, 0, 0.5, -HEIGHT / 2), Size = O(WIDTH, HEIGHT), BackgroundTransparency = 1 })
new("UIScale", window, { Name = "Scale" })
for i = 1, 10 do
	new("Frame", window, { Name = "Shadow" .. i, AnchorPoint = CENTER, Position = U(0.5, 0, 0.5, 4), Size = U(1, i * 4, 1, i * 4), BackgroundColor3 = Color3.new(), BackgroundTransparency = 0.97 })
end
local shell = new("Frame", window, { Name = "Shell", Size = S(1, 1), BackgroundColor3 = PANEL, ClipsDescendants = true, Active = true })
stroke(shell, hex("#111111"))
local body = new("Frame", shell, { Name = "Body", AnchorPoint = V(0.5, 0), Position = S(0.5, 0), Size = O(WIDTH, HEIGHT), BackgroundTransparency = 1 })

-- Colonne de gauche
local side = new("Frame", body, { Name = "Sidebar", Position = O(0, HEAD), Size = U(0, SIDE, 1, -HEAD), BackgroundColor3 = hex("#191919") })
local tabs = new("Frame", side, { Name = "Tabs", Position = O(0, 4), Size = U(1, 0, 1, -4), BackgroundTransparency = 1 })
list(tabs, 4)
underline(side, "Indicator", { Visible = false, ZIndex = 2, Position = O(0, 40), Size = U(1, 0, 0, 2) })

-- Barre de titre
local header = new("Frame", body, { Name = "Header", Size = U(1, 0, 0, HEAD), BackgroundColor3 = BG, Active = true })
new("UIDragDetector", header, { Name = "Drag", ResponseStyle = Enum.UIDragDetectorResponseStyle.CustomOffset })
text("TextLabel", header, "Title", "Mirage", 15, MED, TEXT, { Position = O(14, 0), Size = U(1, -110, 1, 0) })
text("TextButton", header, "Minimize", "–", 20, BOLD, TEXT, { AnchorPoint = V(1, 0), Position = U(1, -40, 0, 0), Size = U(0, 38, 1, 0), BackgroundColor3 = ROW, TextXAlignment = Enum.TextXAlignment.Center })
text("TextButton", header, "Close", "×", 28, MED, hex("#F05050"), { AnchorPoint = V(1, 0), Position = S(1, 0), Size = U(0, 40, 1, 0), BackgroundColor3 = ROW, TextXAlignment = Enum.TextXAlignment.Center })
new("Frame", header, { Name = "Divider", AnchorPoint = V(0, 1), Position = S(0, 1), Size = U(1, 0, 0, 2), BackgroundColor3 = ACCENT })
local progress = new("Frame", header, { Name = "Progress", AnchorPoint = V(0, 1), Position = S(0, 1), Size = U(1, 0, 0, 2), BackgroundTransparency = 1, ClipsDescendants = true })
new("Frame", progress, { Name = "Fill", Position = S(-0.3, 0), Size = S(0.3, 1), BackgroundColor3 = TEXT })

-- Recherche
local search = text("TextBox", body, "Search", "", 16, MED, TEXT, { Position = O(SIDE + 12, HEAD + 10), Size = U(1, -SIDE - 24, 0, 34), PlaceholderText = "Rechercher (Ctrl + K)", PlaceholderColor3 = MUTED, BackgroundColor3 = BG, BackgroundTransparency = 0, ClearTextOnFocus = false, ClipsDescendants = true })
stroke(search, BG)
new("UIPadding", search, { PaddingLeft = UDim.new(0, 42), PaddingRight = UDim.new(0, 34) })
icon(search, "magnifying-glass", 20, { Position = O(-32, 0), Size = U(0, 22, 1, 0), TextColor3 = MUTED })
text("TextButton", search, "Clear", "×", 20, MED, MUTED, { Visible = false, AnchorPoint = V(1, 0.5), Position = U(1, 28, 0.5, 0), Size = O(26, 26), TextXAlignment = Enum.TextXAlignment.Center })

-- Poignée de redimensionnement en bas à droite
local resize = new("Frame", shell, { Name = "Resize", ZIndex = 4, AnchorPoint = V(1, 1), Position = S(1, 1), Size = O(18, 18), BackgroundTransparency = 1, Active = true })
new("UIDragDetector", resize, { Name = "Drag", ResponseStyle = Enum.UIDragDetectorResponseStyle.CustomOffset })
new("Frame", resize, { Name = "Grip1", AnchorPoint = V(1, 1), Position = U(1, -3, 1, -3), Size = O(10, 2), Rotation = -45, BackgroundColor3 = OFF })
new("Frame", resize, { Name = "Grip2", AnchorPoint = V(1, 1), Position = U(1, -3, 1, -3), Size = O(5, 2), Rotation = -45, BackgroundColor3 = MUTED })

-- Infobulle flottante au survol
local tooltip = new("Frame", gui, { Name = "Tooltip", Visible = false, ZIndex = 10, AutomaticSize = Enum.AutomaticSize.XY, Size = O(0, 0), BackgroundColor3 = BG })
stroke(tooltip, OFF)
pad(tooltip, 10, 6)
text("TextLabel", tooltip, "Text", "", 13, MED, TEXT, { AutomaticSize = Enum.AutomaticSize.XY, Size = O(0, 0), TextWrapped = true })
new("UISizeConstraint", tooltip.Text, { MaxSize = Vector2.new(260, 200) })

-- Pages, et voile qui sert au fondu entre deux onglets
local pages = new("Frame", body, { Name = "Pages", Position = O(SIDE + 12, HEAD + 54), Size = U(1, -SIDE - 16, 1, -HEAD - 54), BackgroundTransparency = 1, ClipsDescendants = true })
text("TextLabel", pages, "Empty", "Aucun résultat", 17, MED, MUTED, { Visible = false, Size = U(1, 0, 0, 80), TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Center })
new("Frame", body, { Name = "Veil", ZIndex = 2, Position = pages.Position, Size = pages.Size, BackgroundColor3 = PANEL, BackgroundTransparency = 1 })

local open = text("TextButton", gui, "OpenButton", "Mirage", 16, BOLD, TEXT, { AnchorPoint = V(0.5, 0), Position = U(0.5, 0, 0, -130), Size = O(130, 44), BackgroundColor3 = BG, BackgroundTransparency = 0, TextXAlignment = Enum.TextXAlignment.Center })
stroke(open, OFF)
new("Frame", open, { Name = "Mark", AnchorPoint = V(0, 1), Position = S(0, 1), Size = U(1, 0, 0, 2), BackgroundColor3 = ACCENT })

-- Modèles clonés par le client
local T = new("Folder", gui, { Name = "Templates" })
local function template(class, name, props)
	local object = new(class, nil, { Name = name, Visible = false })
	for key, value in props or {} do
		object[key] = value
	end
	object.Parent = T
	return object
end

local tab = template("TextButton", "Tab", { Text = "", Size = U(1, 0, 0, 38), BackgroundTransparency = 1 })
local back = new("Frame", tab, { Name = "Back", Size = S(1, 1), BackgroundColor3 = hex("#202020") })
new("UIGradient", back, { Name = "Highlight", Enabled = false, Color = ColorSequence.new(hex("#33408F"), hex("#5A2A8C")) })
icon(tab, "star", 20, { Position = O(8, 0), Size = U(0, 24, 1, 0) })
text("TextLabel", tab, "Label", "Onglet", 17, MED, TEXT, { Position = O(38, 0), Size = U(1, -38, 1, 0) })
text("TextLabel", tab, "Count", "", 13, MED, MUTED, { AnchorPoint = V(1, 0), Position = U(1, -8, 0, 0), Size = U(0, 24, 1, 0), TextXAlignment = Enum.TextXAlignment.Right })

local page = template("ScrollingFrame", "Page", { Size = S(1, 1), BackgroundTransparency = 1, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollBarThickness = 4, ScrollBarImageColor3 = OFF, ScrollingDirection = Enum.ScrollingDirection.Y })
local column = new("Frame", page, { Name = "Column", Size = U(1, -14, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1 })
list(column, 12)
new("UIPadding", column, { PaddingBottom = UDim.new(0, 14) })

-- Section repliable : Header, puis Holder qui découpe Rows
local card = template("Frame", "Card", { Size = U(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1 })
list(card, 6)
local cardHeader = new("Frame", card, { Name = "Header", LayoutOrder = 1, Size = U(1, 0, 0, 34), BackgroundTransparency = 1 })
text("TextLabel", cardHeader, "Title", "Section", 19, MED, TEXT, { Size = U(1, -44, 1, -4) })
underline(cardHeader, "Underline", { AnchorPoint = V(0, 1), Position = S(0, 1), Size = U(0.5, 0, 0, 2) })
local collapse = new("TextButton", cardHeader, { Name = "Collapse", Text = "", AnchorPoint = V(1, 0), Position = S(1, 0), Size = O(40, 34), BackgroundTransparency = 1 })
new("Frame", collapse, { Name = "Horizontal", AnchorPoint = CENTER, Position = S(0.5, 0.5), Size = O(18, 2), BackgroundColor3 = TEXT })
new("Frame", collapse, { Name = "Vertical", AnchorPoint = CENTER, Position = S(0.5, 0.5), Size = O(2, 0), BackgroundColor3 = TEXT })
local holder = new("Frame", card, { Name = "Holder", LayoutOrder = 2, Size = U(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1, ClipsDescendants = true })
local rows = new("Frame", holder, { Name = "Rows", Size = U(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1 })
list(rows, 5)

local H = 38 -- hauteur d'une ligne
local function strip(name, props)
	local row = template("Frame", name, { Size = U(1, 0, 0, H), BackgroundColor3 = ROW })
	for key_, value in props or {} do
		row[key_] = value
	end
	return row
end
local function rowLabel(row, reserved)
	text("TextLabel", row, "Label", "Option", 17, MED, TEXT, { Position = O(12, 0), Size = U(1, -12 - reserved, 0, H), TextTruncate = Enum.TextTruncate.AtEnd })
end
local function chip(class, row, name, width)
	local object = text(class, row, name, "", 15, MED, TEXT, { AnchorPoint = V(1, 0), Position = U(1, -10, 0, 5), Size = O(width, 28), BackgroundColor3 = BG, BackgroundTransparency = 0, TextXAlignment = Enum.TextXAlignment.Center })
	stroke(object, BG)
	return object
end

text("TextLabel", T, "Heading", "", 17, MED, TEXT, { Visible = false, Size = U(1, 0, 0, 26) })
text("TextLabel", T, "Note", "", 14, MED, MUTED, { Visible = false, Size = U(1, 0, 0, 38), TextWrapped = true })

local toggle = template("TextButton", "Toggle", { Text = "", Size = U(1, 0, 0, H), BackgroundColor3 = ROW })
new("Frame", toggle, { Name = "Hover", Size = S(1, 1), BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 1 })
rowLabel(toggle, 100)
local track = new("Frame", toggle, { Name = "Track", AnchorPoint = V(1, 0.5), Position = U(1, -10, 0.5, 0), Size = O(84, 28), BackgroundColor3 = BG })
new("Frame", track, { Name = "Knob", AnchorPoint = V(0, 0.5), Position = U(0, 3, 0.5, 0), Size = O(36, 22), BackgroundColor3 = hex("#D95050") })

local slider = strip("Slider")
rowLabel(slider, 0)
slider.Label.Size = U(0.4, -16, 0, H)
chip("TextBox", slider, "Value", 84).ClearTextOnFocus = false
text("TextLabel", slider, "Warning", "", 14, MED, MUTED, { Visible = false, Position = O(12, 36), Size = U(1, -24, 0, 20), TextTruncate = Enum.TextTruncate.AtEnd })
local hit = new("Frame", slider, { Name = "Hit", Position = S(0.4, 0), Size = U(0.6, -106, 0, H), BackgroundTransparency = 1, Active = true })
new("UIDragDetector", hit, { Name = "Drag", ResponseStyle = Enum.UIDragDetectorResponseStyle.CustomOffset })
local bar = new("Frame", hit, { Name = "Bar", AnchorPoint = V(0, 0.5), Position = S(0, 0.5), Size = U(1, 0, 0, 14), BackgroundColor3 = BG })
new("Frame", bar, { Name = "Fill", Size = S(0.5, 1), BackgroundColor3 = ACCENT })
new("Frame", bar, { Name = "Knob", AnchorPoint = CENTER, Position = S(0.5, 0.5), Size = O(4, 14), BackgroundColor3 = TEXT })

local choice = strip("Choice", { ClipsDescendants = true })
rowLabel(choice, 180)
local pick = chip("TextButton", choice, "Pick", 160)
pick.TextXAlignment = Enum.TextXAlignment.Left
pad(pick, 10, 0)
local sign = new("Frame", pick, { Name = "Sign", AnchorPoint = V(1, 0.5), Position = S(1, 0.5), Size = O(9, 9), BackgroundTransparency = 1 })
new("Frame", sign, { Name = "Horizontal", Position = O(0, 4), Size = O(9, 1), BackgroundColor3 = MUTED })
new("Frame", sign, { Name = "Vertical", AnchorPoint = V(0, 0.5), Position = O(4, 4), Size = O(1, 9), BackgroundColor3 = MUTED })
local options = new("Frame", choice, { Name = "Options", AnchorPoint = V(1, 0), Position = U(1, -10, 0, 40), Size = O(160, 90), BackgroundColor3 = BG })
list(options, 0)
local option = text("TextButton", T, "Option", "Choix", 15, MED, MUTED, { Visible = false, Size = U(1, 0, 0, 30), BackgroundColor3 = LINE })
pad(option, 10, 0)
new("Frame", option, { Name = "Mark", AnchorPoint = V(0, 0.5), Position = U(0, -10, 0.5, 0), Size = O(2, 0), BackgroundColor3 = ACCENT })

local key = strip("Key")
rowLabel(key, 180)
chip("TextButton", key, "Cap", 160)

template("Frame", "ButtonRow", { Size = U(1, 0, 0, H), BackgroundTransparency = 1 })
local button = text("TextButton", T, "Button", "Bouton", 16, MED, TEXT, { Visible = false, BackgroundColor3 = ROW, BackgroundTransparency = 0, TextXAlignment = Enum.TextXAlignment.Center })
stroke(button, ROW)
local inputRow = template("Frame", "InputRow", { Size = U(1, 0, 0, H), BackgroundTransparency = 1 })
local inputBox = text("TextBox", inputRow, "Box", "", 16, MED, TEXT, { Position = O(1, 1), Size = U(1, -2, 0, H - 2), PlaceholderColor3 = MUTED, BackgroundColor3 = BG, BackgroundTransparency = 0, ClearTextOnFocus = false, ClipsDescendants = true })
stroke(inputBox, OFF)
pad(inputBox, 12, 0)
local stack = template("Frame", "Stack", { Size = U(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1 })
list(stack, 5)
local configItem = text("TextButton", T, "ConfigItem", "Config", 16, MED, MUTED, { Visible = false, Size = U(1, 0, 0, H), BackgroundColor3 = ROW, TextTruncate = Enum.TextTruncate.AtEnd })
pad(configItem, 12, 0)
new("Frame", configItem, { Name = "Mark", AnchorPoint = V(0, 0.5), Position = U(0, -12, 0.5, 0), Size = O(3, 0), BackgroundColor3 = ACCENT })
text("TextLabel", configItem, "State", "", 14, MED, MUTED, { AnchorPoint = V(1, 0), Position = S(1, 0), Size = U(0, 80, 1, 0), TextXAlignment = Enum.TextXAlignment.Right })

local textRow = strip("TextRow")
rowLabel(textRow, 260)
local textBox = chip("TextBox", textRow, "Box", 240)
textBox.ClearTextOnFocus = false
textBox.ClipsDescendants = true
textBox.PlaceholderColor3 = MUTED

local swatches = strip("Swatches")
rowLabel(swatches, 220)
local swatchList = new("Frame", swatches, { Name = "List", AnchorPoint = V(1, 0), Position = U(1, -10, 0, 6), Size = O(200, 26), BackgroundTransparency = 1 })
list(swatchList, 10, { FillDirection = Enum.FillDirection.Horizontal, HorizontalAlignment = Enum.HorizontalAlignment.Right })
local swatch = template("TextButton", "Swatch", { Text = "", Size = O(26, 26), BackgroundTransparency = 1 })
stroke(swatch, ACCENT, "Ring").Enabled = false
new("Frame", swatch, { Name = "Fill", AnchorPoint = CENTER, Position = S(0.5, 0.5), Size = S(1, 1), BackgroundColor3 = ACCENT })

-- Sélecteur de rôles : chaque segment s'active séparément
local roles = strip("Roles")
rowLabel(roles, 330)
local rolesBar = new("Frame", roles, { Name = "Bar", AnchorPoint = V(1, 0), Position = U(1, -10, 0, 5), Size = O(310, 28), BackgroundColor3 = BG })
local rolesList = new("Frame", rolesBar, { Name = "List", Size = S(1, 1), BackgroundTransparency = 1 })
list(rolesList, 0, { FillDirection = Enum.FillDirection.Horizontal })
local role = text("TextButton", T, "Role", "Rôle", 15, MED, MUTED, { Visible = false, TextXAlignment = Enum.TextXAlignment.Center })
new("Frame", role, { Name = "Mark", AnchorPoint = V(0.5, 1), Position = S(0.5, 1), Size = O(0, 2) })

-- Accueil : bandeaux colorés et liste des nouveautés
template("Frame", "BannerRow", { Size = U(1, 0, 0, 72), BackgroundTransparency = 1 })
local banner = template("Frame", "Banner", { BackgroundColor3 = Color3.new(1, 1, 1), ClipsDescendants = true })
new("UIGradient", banner, { Name = "Colors" })
icon(banner, "star", 40, { Position = O(8, 0), Size = U(0, 48, 1, 0) })
new("ImageLabel", banner, { Name = "Image", Visible = false, AnchorPoint = V(0, 1), Position = U(0, 6, 1, 0), Size = O(64, 64), BackgroundTransparency = 1 })
text("TextLabel", banner, "Small", "", 14, MED, TEXT, { Position = O(64, 13), Size = U(1, -72, 0, 18), TextTruncate = Enum.TextTruncate.AtEnd })
local bannerText = text("TextLabel", banner, "Text", "", 21, MED, TEXT, { Position = O(64, 22), Size = U(1, -72, 0, 28), TextScaled = true })
new("UITextSizeConstraint", bannerText, { MaxTextSize = 21, MinTextSize = 13 })
local changelog = template("Frame", "Changelog", { Size = U(1, 0, 0, 250), BackgroundColor3 = Color3.new(1, 1, 1) })
new("UIGradient", changelog, { Rotation = 35, Color = ColorSequence.new(hex("#2A1806"), hex("#121212")) })
text("TextLabel", changelog, "Title", "", 18, Enum.FontWeight.Bold, TEXT, { Position = O(14, 10), Size = U(1, -28, 0, 24) })
text("TextLabel", changelog, "Lines", "", 17, MED, TEXT, { Position = O(14, 38), Size = U(1, -28, 1, -48), TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top, LineHeight = 1.2 })

local toast = template("Frame", "Toast", { Size = O(260, 46), BackgroundTransparency = 1 })
local inner = new("Frame", toast, { Name = "Inner", Size = O(260, 46), BackgroundColor3 = BG })
stroke(inner, OFF)
new("Frame", inner, { Name = "Dot", AnchorPoint = V(0, 0.5), Position = U(0, 12, 0.5, 0), Size = O(6, 6), BackgroundColor3 = ACCENT })
text("TextLabel", inner, "Label", "", 15, MED, TEXT, { Position = O(26, 0), Size = U(1, -122, 1, 0), TextTruncate = Enum.TextTruncate.AtEnd })
text("TextLabel", inner, "State", "", 14, MED, MUTED, { AnchorPoint = V(1, 0), Position = U(1, -14, 0, 0), Size = U(0, 90, 1, 0), TextXAlignment = Enum.TextXAlignment.Right })
new("Frame", inner, { Name = "Time", AnchorPoint = V(0, 1), Position = S(0, 1), Size = U(1, 0, 0, 2), BackgroundColor3 = ACCENT })

local item = template("Frame", "ActiveItem", { Size = U(1, 0, 0, 26), BackgroundTransparency = 1 })
local itemLabel = text("TextLabel", item, "Label", "Module", 15, MED, TEXT, { AnchorPoint = V(1, 0), Position = S(1, 0), AutomaticSize = Enum.AutomaticSize.X, Size = O(0, 26), BackgroundColor3 = BG, BackgroundTransparency = 0.2 })
pad(itemLabel, 12, 0)
new("Frame", itemLabel, { Name = "Bar", AnchorPoint = V(1, 0), Position = U(1, 12, 0, 0), Size = U(0, 2, 1, 0), BackgroundColor3 = ACCENT })

-- Élément de favori sur la page Home
local favItem = template("Frame", "FavItem", { Size = U(1, 0, 0, H), BackgroundColor3 = ROW })
text("TextButton", favItem, "Action", "", 15, MED, TEXT, { Position = O(12, 0), Size = U(1, -92, 1, 0), TextTruncate = Enum.TextTruncate.AtEnd })
text("TextLabel", favItem, "State", "", 13, MED, MUTED, { AnchorPoint = V(1, 0), Position = U(1, -38, 0, 0), Size = U(0, 48, 1, 0), TextXAlignment = Enum.TextXAlignment.Right })
text("TextButton", favItem, "Unpin", "★", 16, MED, ACCENT, { AnchorPoint = V(1, 0.5), Position = U(1, -8, 0.5, 0), Size = O(24, 24), TextXAlignment = Enum.TextXAlignment.Center })

-- Aperçu : l'avatar est ajouté dans View.World par le module Preview
local preview = template("Frame", "Preview", { Size = U(1, 0, 0, 290), BackgroundColor3 = BG, ClipsDescendants = true })
local view = new("ViewportFrame", preview, { Name = "View", Size = S(1, 1), BackgroundTransparency = 1, ImageTransparency = 1, Active = true, Ambient = hex("#A0A0A0"), LightColor = hex("#FFFFFF"), LightDirection = Vector3.new(-1, -1, 1) })
new("WorldModel", view, { Name = "World" })
new("UIDragDetector", view, { Name = "Drag", ResponseStyle = Enum.UIDragDetectorResponseStyle.CustomOffset })
local box = new("Frame", preview, { Name = "Box", AnchorPoint = CENTER, Position = S(0.5, 0.5), Size = O(130, 200), BackgroundTransparency = 1 })
stroke(box, ACCENT)
local health = new("Frame", preview, { Name = "Health", AnchorPoint = V(0.5, 1), Position = U(0.5, -73, 0.5, 100), Size = O(4, 200), BackgroundColor3 = OFF })
new("Frame", health, { Name = "Fill", AnchorPoint = V(0, 1), Position = S(0, 1), Size = S(1, 0.72), BackgroundColor3 = TEXT })
new("Frame", preview, { Name = "Tracer", AnchorPoint = V(0.5, 1), Position = S(0.5, 1), Size = O(1, 45), BackgroundColor3 = ACCENT })
text("TextLabel", preview, "PlayerName", "", 15, MED, TEXT, { AnchorPoint = V(0.5, 1), Position = U(0.5, 0, 0.5, -106), Size = O(200, 20), TextXAlignment = Enum.TextXAlignment.Center, TextTruncate = Enum.TextTruncate.AtEnd })
text("TextLabel", preview, "Distance", "42 m", 14, REG, MUTED, { Position = U(0.5, 10, 0.5, 106), Size = O(60, 18) })

-- Repère du Gun ESP, à droite de l'avatar
local GOLD = hex("#E8C158")
local gun = new("Frame", preview, { Name = "Gun", AnchorPoint = CENTER, Position = U(0.5, 110, 0.5, 70), Size = O(42, 28), BackgroundTransparency = 1 })
stroke(gun, GOLD)
new("Frame", gun, { Name = "Barrel", Position = O(9, 8), Size = O(24, 5), BackgroundColor3 = GOLD })
new("Frame", gun, { Name = "Grip", Position = O(9, 13), Size = O(7, 8), BackgroundColor3 = GOLD })
text("TextLabel", gun, "Tag", "Gun", 14, MED, GOLD, { AnchorPoint = V(0.5, 1), Position = U(0.5, 0, 0, -4), Size = O(60, 18), TextXAlignment = Enum.TextXAlignment.Center })

if standalone then
	gui.Parent = buildOptions.parent
	return gui
end

-- Raccourci clavier et liaison client-serveur (mode Studio)
local context = new("InputContext", ReplicatedStorage, { Name = "MirageInput" })
local action = new("InputAction", context, { Name = "ToggleMenu", Type = Enum.InputActionType.Bool })
new("InputBinding", action, { Name = "Keyboard", KeyCode = Enum.KeyCode.RightShift })
new("RemoteFunction", ReplicatedStorage, { Name = "MirageGetData" })
new("RemoteFunction", ReplicatedStorage, { Name = "MirageConfigs" })
gui.Parent = StarterGui
return gui
