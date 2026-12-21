-- Dessine l'interface dans StarterGui (mode Edit) ou dans un conteneur cible (mode standalone).
local buildOptions = ...
local standalone = type(buildOptions) == "table" and buildOptions.standalone == true
local StarterGui = game:GetService("StarterGui")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
if not standalone then
	assert(not StarterGui:FindFirstChild("Mirage"), "StarterGui.Mirage existe déjà")
end

local hex = Color3.fromHex
local BG, PANEL, CARD = hex("#18191B"), hex("#131416"), hex("#1F2023")
local OFF, LINE = hex("#3A3C40"), hex("#2A2C2F")
local TEXT, MUTED, ACCENT = hex("#E8E8E8"), hex("#9A9CA1"), hex("#D9D9D9")
local U, O, S = UDim2.new, UDim2.fromOffset, UDim2.fromScale
local V = Vector2.new
local CENTER = V(0.5, 0.5)
local BOLD, MED, REG = Enum.FontWeight.SemiBold, Enum.FontWeight.Medium, Enum.FontWeight.Regular
local WIDTH, HEIGHT, SIDE, HEAD = 820, 520, 190, 60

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
		FontFace = Font.fromName("BuilderSans", weight), BackgroundTransparency = 1,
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

local gui = new("ScreenGui", nil, { Name = "Mirage", ResetOnSpawn = false, DisplayOrder = 10, ZIndexBehavior = Enum.ZIndexBehavior.Sibling })

-- Hors fenêtre (dessiné derrière elle)
local active = new("Frame", gui, { Name = "ActiveList", Visible = false, AnchorPoint = V(1, 0), Position = U(1, 0, 0, 12), Size = O(240, 400), BackgroundTransparency = 1 })
list(active, 2)
local toasts = new("Frame", gui, { Name = "Toasts", Visible = false, ZIndex = 3, AnchorPoint = V(1, 1), Position = U(1, -16, 1, -16), Size = O(260, 400), BackgroundTransparency = 1 })
list(toasts, 8, { VerticalAlignment = Enum.VerticalAlignment.Bottom })

-- Fenêtre : Window change de taille, Shell découpe, Body garde sa taille fixe
local window = new("Frame", gui, { Name = "Window", ZIndex = 2, AnchorPoint = CENTER, Position = S(0.5, 0.5), Size = O(WIDTH, HEIGHT), BackgroundTransparency = 1 })
new("UIScale", window, { Name = "Scale" })
for i = 1, 10 do
	new("Frame", window, { Name = "Shadow" .. i, AnchorPoint = CENTER, Position = U(0.5, 0, 0.5, 5), Size = U(1, i * 4, 1, i * 4), BackgroundColor3 = Color3.new(), BackgroundTransparency = 0.97 })
end
local shell = new("Frame", window, { Name = "Shell", Size = S(1, 1), BackgroundColor3 = BG, ClipsDescendants = true, Active = true })
stroke(shell, OFF)
local body = new("Frame", shell, { Name = "Body", AnchorPoint = CENTER, Position = S(0.5, 0.5), Size = O(WIDTH, HEIGHT), BackgroundTransparency = 1 })

-- Colonne de gauche
local side = new("Frame", body, { Name = "Sidebar", Size = U(0, SIDE, 1, 0), BackgroundColor3 = PANEL })
new("Frame", side, { Name = "Divider", AnchorPoint = V(1, 0), Position = S(1, 0), Size = U(0, 1, 1, 0), BackgroundColor3 = LINE })
text("TextLabel", side, "Title", "Mirage", 20, BOLD, TEXT, { Position = O(20, 14), Size = U(1, -40, 0, 22) })
text("TextLabel", side, "Version", "", 13, REG, MUTED, { Position = O(20, 36), Size = U(1, -40, 0, 16) })
local search = text("TextBox", side, "Search", "", 15, REG, TEXT, { Position = O(11, 70), Size = U(1, -22, 0, 34), PlaceholderText = "Rechercher", PlaceholderColor3 = MUTED, BackgroundColor3 = BG, BackgroundTransparency = 0, ClearTextOnFocus = false, ClipsDescendants = true })
stroke(search, OFF)
pad(search, 10, 0)
local indicator = new("Frame", side, { Name = "Indicator", Visible = false, Position = O(10, 118), Size = U(1, -20, 0, 40), BackgroundColor3 = CARD })
new("Frame", indicator, { Name = "Mark", Size = U(0, 2, 1, 0), BackgroundColor3 = ACCENT })
local tabs = new("Frame", side, { Name = "Tabs", Position = O(10, 118), Size = U(1, -20, 1, -190), BackgroundTransparency = 1 })
list(tabs, 4)
new("Frame", side, { Name = "FooterLine", AnchorPoint = V(0, 1), Position = U(0, 0, 1, -60), Size = U(1, 0, 0, 1), BackgroundColor3 = LINE })
new("ImageLabel", side, { Name = "Avatar", AnchorPoint = V(0, 1), Position = U(0, 12, 1, -12), Size = O(36, 36), BackgroundColor3 = CARD })
text("TextLabel", side, "PlayerName", "", 15, MED, TEXT, { AnchorPoint = V(0, 1), Position = U(0, 58, 1, -30), Size = U(1, -66, 0, 18), TextTruncate = Enum.TextTruncate.AtEnd })
text("TextLabel", side, "Notice", "Sans effet en jeu", 13, REG, MUTED, { AnchorPoint = V(0, 1), Position = U(0, 58, 1, -13), Size = U(1, -66, 0, 16) })

-- En-tête
local header = new("Frame", body, { Name = "Header", Position = O(SIDE, 0), Size = U(1, -SIDE, 0, HEAD), BackgroundTransparency = 1, Active = true })
new("UIDragDetector", header, { Name = "Drag", ResponseStyle = Enum.UIDragDetectorResponseStyle.CustomOffset })
text("TextLabel", header, "Title", "", 22, BOLD, TEXT, { Position = O(20, 0), Size = U(1, -90, 1, 0) })
text("TextButton", header, "Close", "×", 26, REG, MUTED, { AnchorPoint = V(1, 0.5), Position = U(1, -12, 0.5, 0), Size = O(38, 38), BackgroundColor3 = CARD, TextXAlignment = Enum.TextXAlignment.Center })
new("Frame", header, { Name = "Divider", AnchorPoint = V(0, 1), Position = S(0, 1), Size = U(1, 0, 0, 1), BackgroundColor3 = LINE })
local progress = new("Frame", header, { Name = "Progress", AnchorPoint = V(0, 1), Position = S(0, 1), Size = U(1, 0, 0, 2), BackgroundTransparency = 1, ClipsDescendants = true })
new("Frame", progress, { Name = "Fill", Position = S(-0.3, 0), Size = S(0.3, 1), BackgroundColor3 = ACCENT })

-- Pages, et voile qui sert au fondu entre deux onglets
local pages = new("Frame", body, { Name = "Pages", Position = O(SIDE + 16, HEAD + 14), Size = U(1, -SIDE - 26, 1, -HEAD - 14), BackgroundTransparency = 1, ClipsDescendants = true })
text("TextLabel", pages, "Empty", "Aucun résultat", 16, REG, MUTED, { Visible = false, Size = U(1, 0, 0, 80), TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Center })
new("Frame", body, { Name = "Veil", ZIndex = 2, Position = pages.Position, Size = pages.Size, BackgroundColor3 = BG, BackgroundTransparency = 1 })

local open = text("TextButton", gui, "OpenButton", "Mirage", 16, BOLD, TEXT, { AnchorPoint = V(0.5, 0), Position = U(0.5, 0, 0, -130), Size = O(120, 44), BackgroundColor3 = BG, BackgroundTransparency = 0, TextXAlignment = Enum.TextXAlignment.Center })
stroke(open, OFF)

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

local tab = text("TextButton", T, "Tab", "Onglet", 16, MED, MUTED, { Visible = false, Size = U(1, 0, 0, 40) })
pad(tab, 14, 0)
text("TextLabel", tab, "Count", "", 13, REG, MUTED, { AnchorPoint = V(1, 0), Position = S(1, 0), Size = U(0, 24, 1, 0), TextXAlignment = Enum.TextXAlignment.Right })

local page = template("ScrollingFrame", "Page", { Size = S(1, 1), BackgroundTransparency = 1, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollBarThickness = 3, ScrollBarImageColor3 = OFF, ScrollingDirection = Enum.ScrollingDirection.Y })
for i = 1, 2 do
	local column = new("Frame", page, { Name = "Col" .. i, Position = U((i - 1) * 0.5, 1, 0, 1), Size = U(0.5, -11, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1 })
	list(column, 12)
	new("UIPadding", column, { PaddingBottom = UDim.new(0, 16) })
end

local card = template("Frame", "Card", { Size = U(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundColor3 = CARD })
stroke(card, LINE)
pad(card, 14, 10)
list(card, 2)
text("TextLabel", card, "Title", "Carte", 14, REG, MUTED, { Size = U(1, 0, 0, 24) })

local function rowLabel(row, reserved, height)
	text("TextLabel", row, "Label", "Option", 16, REG, TEXT, { Size = U(1, -reserved, 0, height), TextTruncate = Enum.TextTruncate.AtEnd })
end

local toggle = template("TextButton", "Toggle", { Text = "", Size = U(1, 0, 0, 40), BackgroundTransparency = 1 })
new("Frame", toggle, { Name = "Hover", Position = O(-14, 0), Size = U(1, 28, 1, 0), BackgroundColor3 = Color3.new(1, 1, 1), BackgroundTransparency = 1 })
rowLabel(toggle, 52, 40)
local track = new("Frame", toggle, { Name = "Track", AnchorPoint = V(1, 0.5), Position = S(1, 0.5), Size = O(40, 22), BackgroundColor3 = OFF })
new("Frame", track, { Name = "Knob", AnchorPoint = V(0, 0.5), Position = U(0, 3, 0.5, 0), Size = O(16, 16), BackgroundColor3 = TEXT })

local slider = template("Frame", "Slider", { Size = U(1, 0, 0, 58), BackgroundTransparency = 1 })
rowLabel(slider, 84, 32)
text("TextBox", slider, "Value", "0", 15, REG, MUTED, { AnchorPoint = V(1, 0), Position = S(1, 0), Size = O(80, 32), TextXAlignment = Enum.TextXAlignment.Right, ClearTextOnFocus = false })
text("TextLabel", slider, "Warning", "", 14, REG, MUTED, { Visible = false, Position = O(0, 56), Size = U(1, 0, 0, 20), TextTruncate = Enum.TextTruncate.AtEnd })
local hit = new("Frame", slider, { Name = "Hit", Position = O(0, 28), Size = U(1, 0, 0, 28), BackgroundTransparency = 1, Active = true })
new("UIDragDetector", hit, { Name = "Drag", ResponseStyle = Enum.UIDragDetectorResponseStyle.CustomOffset })
local bar = new("Frame", hit, { Name = "Bar", AnchorPoint = V(0, 0.5), Position = U(0, 3, 0.5, 0), Size = U(1, -6, 0, 4), BackgroundColor3 = OFF })
new("Frame", bar, { Name = "Fill", Size = S(0.5, 1), BackgroundColor3 = ACCENT })
new("Frame", bar, { Name = "Knob", AnchorPoint = CENTER, Position = S(0.5, 0.5), Size = O(6, 14), BackgroundColor3 = TEXT })

local choice = template("Frame", "Choice", { Size = U(1, 0, 0, 44), BackgroundTransparency = 1, ClipsDescendants = true })
rowLabel(choice, 146, 44)
local pick = text("TextButton", choice, "Pick", "", 15, REG, TEXT, { AnchorPoint = V(1, 0), Position = U(1, -1, 0, 6), Size = O(136, 32), BackgroundColor3 = BG, BackgroundTransparency = 0 })
stroke(pick, OFF)
pad(pick, 10, 0)
local sign = new("Frame", pick, { Name = "Sign", AnchorPoint = V(1, 0.5), Position = S(1, 0.5), Size = O(9, 9), BackgroundTransparency = 1 })
new("Frame", sign, { Name = "Horizontal", Position = O(0, 4), Size = O(9, 1), BackgroundColor3 = MUTED })
new("Frame", sign, { Name = "Vertical", AnchorPoint = V(0, 0.5), Position = O(4, 4), Size = O(1, 9), BackgroundColor3 = MUTED })
local options = new("Frame", choice, { Name = "Options", AnchorPoint = V(1, 0), Position = U(1, -1, 0, 46), Size = O(136, 90), BackgroundColor3 = BG })
stroke(options, OFF)
list(options, 0)
local option = text("TextButton", T, "Option", "Choix", 15, REG, MUTED, { Visible = false, Size = U(1, 0, 0, 30), BackgroundColor3 = LINE })
pad(option, 10, 0)
new("Frame", option, { Name = "Mark", AnchorPoint = V(0, 0.5), Position = U(0, -10, 0.5, 0), Size = O(2, 0), BackgroundColor3 = ACCENT })

local key = template("Frame", "Key", { Size = U(1, 0, 0, 44), BackgroundTransparency = 1 })
rowLabel(key, 140, 44)
local cap = text("TextButton", key, "Cap", "", 15, REG, TEXT, { AnchorPoint = V(1, 0.5), Position = U(1, -1, 0.5, 0), Size = O(128, 32), BackgroundColor3 = BG, BackgroundTransparency = 0, TextXAlignment = Enum.TextXAlignment.Center })
stroke(cap, OFF)

text("TextLabel", T, "Note", "", 14, REG, MUTED, { Visible = false, Size = U(1, 0, 0, 40), TextWrapped = true })
template("Frame", "ButtonRow", { Size = U(1, 0, 0, 44), BackgroundTransparency = 1 })
local button = text("TextButton", T, "Button", "Bouton", 15, MED, TEXT, { Visible = false, BackgroundColor3 = BG, BackgroundTransparency = 0, TextXAlignment = Enum.TextXAlignment.Center })
stroke(button, OFF)
local inputRow = template("Frame", "InputRow", { Size = U(1, 0, 0, 44), BackgroundTransparency = 1 })
local inputBox = text("TextBox", inputRow, "Box", "", 15, REG, TEXT, { Position = O(1, 5), Size = U(1, -2, 0, 34), PlaceholderColor3 = MUTED, BackgroundColor3 = BG, BackgroundTransparency = 0, ClearTextOnFocus = false, ClipsDescendants = true })
stroke(inputBox, OFF)
pad(inputBox, 10, 0)
local stack = template("Frame", "Stack", { Size = U(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1 })
list(stack, 2)
local configItem = text("TextButton", T, "ConfigItem", "Config", 15, REG, MUTED, { Visible = false, Size = U(1, 0, 0, 36), BackgroundColor3 = LINE, TextTruncate = Enum.TextTruncate.AtEnd })
pad(configItem, 12, 0)
new("Frame", configItem, { Name = "Mark", AnchorPoint = V(0, 0.5), Position = U(0, -12, 0.5, 0), Size = O(2, 0), BackgroundColor3 = ACCENT })
text("TextLabel", configItem, "State", "", 13, REG, MUTED, { AnchorPoint = V(1, 0), Position = S(1, 0), Size = U(0, 80, 1, 0), TextXAlignment = Enum.TextXAlignment.Right })

local swatches = template("Frame", "Swatches", { Size = U(1, 0, 0, 80), BackgroundTransparency = 1 })
rowLabel(swatches, 0, 32)
local swatchList = new("Frame", swatches, { Name = "List", Position = O(1, 36), Size = U(1, -2, 0, 34), BackgroundTransparency = 1 })
list(swatchList, 10, { FillDirection = Enum.FillDirection.Horizontal })
local swatch = template("TextButton", "Swatch", { Text = "", Size = O(34, 34), BackgroundTransparency = 1 })
stroke(swatch, ACCENT, "Ring").Enabled = false
new("Frame", swatch, { Name = "Fill", AnchorPoint = CENTER, Position = S(0.5, 0.5), Size = S(1, 1), BackgroundColor3 = ACCENT })

-- Sélecteur de rôles : chaque segment s'active séparément
local roles = template("Frame", "Roles", { Size = U(1, 0, 0, 80), BackgroundTransparency = 1 })
rowLabel(roles, 0, 32)
local rolesBar = new("Frame", roles, { Name = "Bar", Position = O(1, 36), Size = U(1, -2, 0, 36), BackgroundColor3 = BG })
stroke(rolesBar, OFF)
local rolesList = new("Frame", rolesBar, { Name = "List", Size = S(1, 1), BackgroundTransparency = 1 })
list(rolesList, 0, { FillDirection = Enum.FillDirection.Horizontal })
local role = text("TextButton", T, "Role", "Rôle", 15, MED, MUTED, { Visible = false, TextXAlignment = Enum.TextXAlignment.Center })
new("Frame", role, { Name = "Mark", AnchorPoint = V(0.5, 1), Position = S(0.5, 1), Size = O(0, 2) })

local toast = template("Frame", "Toast", { Size = O(260, 46), BackgroundTransparency = 1 })
local inner = new("Frame", toast, { Name = "Inner", Size = O(260, 46), BackgroundColor3 = PANEL })
stroke(inner, OFF)
text("TextLabel", inner, "Label", "", 15, MED, TEXT, { Position = O(14, 0), Size = U(1, -110, 1, 0), TextTruncate = Enum.TextTruncate.AtEnd })
text("TextLabel", inner, "State", "", 14, REG, MUTED, { AnchorPoint = V(1, 0), Position = U(1, -14, 0, 0), Size = U(0, 80, 1, 0), TextXAlignment = Enum.TextXAlignment.Right })
new("Frame", inner, { Name = "Time", AnchorPoint = V(0, 1), Position = S(0, 1), Size = U(1, 0, 0, 2), BackgroundColor3 = ACCENT })

local item = template("Frame", "ActiveItem", { Size = U(1, 0, 0, 26), BackgroundTransparency = 1 })
local itemLabel = text("TextLabel", item, "Label", "Module", 15, REG, TEXT, { AnchorPoint = V(1, 0), Position = S(1, 0), AutomaticSize = Enum.AutomaticSize.X, Size = O(0, 26), BackgroundColor3 = PANEL, BackgroundTransparency = 0.2 })
pad(itemLabel, 12, 0)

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
local gun = new("Frame", preview, { Name = "Gun", AnchorPoint = CENTER, Position = U(1, -36, 0.5, 70), Size = O(42, 28), BackgroundTransparency = 1 })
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
