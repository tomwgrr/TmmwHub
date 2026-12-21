-- À lancer une fois en mode Edit : dessine l'interface dans StarterGui.
local StarterGui = game:GetService("StarterGui")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
assert(not StarterGui:FindFirstChild("Mirage"), "StarterGui.Mirage existe déjà")

local hex = Color3.fromHex
local BG, PANEL, CARD, OFF = hex("#18191B"), hex("#131416"), hex("#1F2023"), hex("#3A3C40")
local SAND, MUTED, ACCENT = hex("#E8E8E8"), hex("#9A9CA1"), hex("#D9D9D9")
local U, C = UDim2.new, Vector2.new(0.5, 0.5)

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
local function round(parent, radius)
	new("UICorner", parent, { CornerRadius = radius and UDim.new(0, radius) or UDim.new(1, 0) })
end
local function text(class, parent, name, content, size, weight, color, props)
	local label = new(class, parent, {
		Name = name, Text = content, TextSize = size, TextColor3 = color,
		FontFace = Font.fromName("BuilderSans", weight), BackgroundTransparency = 1,
		TextXAlignment = Enum.TextXAlignment.Left,
	})
	for key, value in props or {} do
		label[key] = value
	end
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
		PaddingLeft = UDim.new(0, x), PaddingRight = UDim.new(0, x),
		PaddingTop = UDim.new(0, y), PaddingBottom = UDim.new(0, y),
	})
end
local BOLD, SEMI, MED = Enum.FontWeight.SemiBold, Enum.FontWeight.Medium, Enum.FontWeight.Regular
local CENTER, RIGHT = Enum.TextXAlignment.Center, Enum.TextXAlignment.Right

local gui = new("ScreenGui", nil, { Name = "Mirage", ResetOnSpawn = false, DisplayOrder = 10, ZIndexBehavior = Enum.ZIndexBehavior.Sibling })

-- Fenêtre
local window = new("Frame", gui, { Name = "Window", AnchorPoint = C, Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(780, 500), BackgroundColor3 = BG, Active = true })
round(window, 8)
new("UIScale", window, { Name = "Scale" })
new("UIStroke", window, { Color = OFF, Thickness = 1 })

local side = new("Frame", window, { Name = "Sidebar", Position = UDim2.fromOffset(10, 10), Size = U(0, 180, 1, -20), BackgroundColor3 = PANEL })
round(side, 6)
text("TextLabel", side, "Title", "Mirage", 18, BOLD, SAND, { Position = UDim2.fromOffset(24, 16), Size = U(1, -40, 0, 22) })
text("TextLabel", side, "Version", "Version 1.0", 13, MED, MUTED, { Position = UDim2.fromOffset(24, 38), Size = U(1, -40, 0, 16) })
local tabs = new("Frame", side, { Name = "Tabs", Position = UDim2.fromOffset(10, 76), Size = U(1, -20, 1, -130), BackgroundTransparency = 1 })
list(tabs, 4)
text("TextLabel", side, "Notice", "Interface sans effet en jeu", 13, MED, MUTED, { AnchorPoint = Vector2.new(0, 1), Position = U(0, 16, 1, -12), Size = U(1, -32, 0, 34), TextWrapped = true })

local header = new("Frame", window, { Name = "Header", Position = UDim2.fromOffset(206, 10), Size = U(1, -216, 0, 62), BackgroundTransparency = 1, Active = true })
new("UIDragDetector", header, { Name = "Drag", ResponseStyle = Enum.UIDragDetectorResponseStyle.CustomOffset })
text("TextLabel", header, "Title", "", 22, BOLD, SAND, { Position = UDim2.fromOffset(4, 12), Size = U(1, -60, 0, 30) })
text("TextLabel", header, "Desc", "", 14, MED, MUTED, { Position = UDim2.fromOffset(4, 42), Size = U(1, -60, 0, 18) })
local close = text("TextButton", header, "Close", "", 14, BOLD, SAND, { AnchorPoint = Vector2.new(1, 0), Position = U(1, -2, 0, 8), Size = UDim2.fromOffset(38, 38), BackgroundColor3 = CARD, BackgroundTransparency = 0 })
round(close, 5)
for _, angle in { 45, -45 } do
	local line = new("Frame", close, { Name = "Line", AnchorPoint = C, Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(16, 2), Rotation = angle, BackgroundColor3 = SAND })
	round(line)
end
new("Frame", window, { Name = "Pages", Position = UDim2.fromOffset(206, 82), Size = U(1, -216, 1, -92), BackgroundTransparency = 1 })

-- Hors fenêtre
local open = text("TextButton", gui, "OpenButton", "Mirage", 16, BOLD, SAND, { AnchorPoint = Vector2.new(0.5, 0), Position = U(0.5, 0, 0, 10), Size = UDim2.fromOffset(110, 44), BackgroundColor3 = CARD, BackgroundTransparency = 0, TextXAlignment = CENTER, Visible = false })
round(open, 6)
local active = new("Frame", gui, { Name = "ActiveList", Visible = false, AnchorPoint = Vector2.new(1, 0), Position = U(1, -16, 0, 12), Size = UDim2.fromOffset(220, 300), BackgroundTransparency = 1 })
list(active, 2, { HorizontalAlignment = Enum.HorizontalAlignment.Right })
local toasts = new("Frame", gui, { Name = "Toasts", Visible = false, AnchorPoint = Vector2.new(1, 1), Position = U(1, -16, 1, -16), Size = UDim2.fromOffset(300, 300), BackgroundTransparency = 1 })
list(toasts, 8, { HorizontalAlignment = Enum.HorizontalAlignment.Right, VerticalAlignment = Enum.VerticalAlignment.Bottom })

-- Modèles clonés par le client
local T = new("Folder", gui, { Name = "Templates" })
local function template(class, name, props)
	local object = new(class, T, { Name = name, Visible = false })
	for key, value in props or {} do
		object[key] = value
	end
	return object
end
local function rowLabel(row)
	text("TextLabel", row, "Label", "Option", 15, SEMI, SAND, { Size = U(1, -60, 1, 0), TextTruncate = Enum.TextTruncate.AtEnd })
end

local tab = text("TextButton", T, "Tab", "Onglet", 16, SEMI, MUTED, { Size = U(1, 0, 0, 44), Visible = false })
round(tab, 5)
pad(tab, 14, 0)

local page = template("ScrollingFrame", "Page", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollBarThickness = 4, ScrollBarImageColor3 = OFF, ScrollingDirection = Enum.ScrollingDirection.Y })
for i = 1, 2 do
	local col = new("Frame", page, { Name = "Col" .. i, Position = U((i - 1) * 0.5, (i - 1) * 5, 0, 0), Size = U(0.5, -5, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1 })
	list(col, 10)
end

local card = template("Frame", "Card", { Size = U(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundColor3 = CARD })
round(card, 6)
pad(card, 14, 12)
list(card, 4)
text("TextLabel", card, "Title", "Carte", 14, SEMI, MUTED, { Size = U(1, 0, 0, 20), LayoutOrder = 0 })

local toggle = template("TextButton", "Toggle", { Text = "", Size = U(1, 0, 0, 40), BackgroundTransparency = 1 })
rowLabel(toggle)
local track = new("Frame", toggle, { Name = "Track", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.fromScale(1, 0.5), Size = UDim2.fromOffset(42, 24), BackgroundColor3 = OFF })
round(track)
local knob = new("Frame", track, { Name = "Knob", AnchorPoint = Vector2.new(0, 0.5), Position = U(0, 3, 0.5, 0), Size = UDim2.fromOffset(18, 18), BackgroundColor3 = SAND })
round(knob)

local slider = template("Frame", "Slider", { Size = U(1, 0, 0, 54), BackgroundTransparency = 1 })
text("TextLabel", slider, "Label", "Curseur", 15, SEMI, SAND, { Position = UDim2.fromOffset(0, 4), Size = U(1, -80, 0, 22) })
text("TextLabel", slider, "Value", "0", 14, SEMI, MUTED, { AnchorPoint = Vector2.new(1, 0), Position = U(1, 0, 0, 4), Size = UDim2.fromOffset(80, 22), TextXAlignment = RIGHT })
local hit = new("Frame", slider, { Name = "Hit", Position = UDim2.fromOffset(0, 26), Size = U(1, 0, 0, 28), BackgroundTransparency = 1, Active = true })
new("UIDragDetector", hit, { Name = "Drag", ResponseStyle = Enum.UIDragDetectorResponseStyle.CustomOffset })
local bar = new("Frame", hit, { Name = "Bar", AnchorPoint = Vector2.new(0, 0.5), Position = U(0, 8, 0.5, 0), Size = U(1, -16, 0, 6), BackgroundColor3 = OFF })
round(bar)
local fill = new("Frame", bar, { Name = "Fill", Size = UDim2.fromScale(0.5, 1), BackgroundColor3 = ACCENT })
round(fill)
local grip = new("Frame", bar, { Name = "Knob", AnchorPoint = C, Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(16, 16), BackgroundColor3 = SAND })
round(grip)

local function chipRow(name, class, child)
	local row = template("Frame", name, { Size = U(1, 0, 0, 44), BackgroundTransparency = 1 })
	rowLabel(row)
	row.Label.Size = U(1, -132, 1, 0)
	local chip = text(class, row, child, "Choix", 14, SEMI, SAND, { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.fromScale(1, 0.5), Size = UDim2.fromOffset(122, 34), BackgroundColor3 = BG, BackgroundTransparency = 0, TextXAlignment = CENTER })
	round(chip, 5)
end
chipRow("Choice", "TextButton", "Pick")
chipRow("Key", "TextLabel", "Cap")

local swatches = template("Frame", "Swatches", { Size = U(1, 0, 0, 76), BackgroundTransparency = 1 })
text("TextLabel", swatches, "Label", "Couleur", 15, SEMI, SAND, { Position = UDim2.fromOffset(0, 4), Size = U(1, 0, 0, 22) })
local swatchList = new("Frame", swatches, { Name = "List", Position = UDim2.fromOffset(3, 32), Size = U(1, -3, 0, 36), BackgroundTransparency = 1 })
list(swatchList, 12, { FillDirection = Enum.FillDirection.Horizontal, VerticalAlignment = Enum.VerticalAlignment.Center })
local swatch = template("TextButton", "Swatch", { Text = "", Size = UDim2.fromOffset(32, 32) })
round(swatch)
new("UIStroke", swatch, { Name = "Ring", Color = SAND, Thickness = 3, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Enabled = false })

local toast = template("Frame", "Toast", { Size = UDim2.fromOffset(240, 38), BackgroundColor3 = PANEL })
round(toast, 6)
new("UIScale", toast, { Name = "Scale" })
text("TextLabel", toast, "Label", "Message", 14, SEMI, SAND, { Position = UDim2.fromOffset(14, 0), Size = U(1, -28, 1, 0), TextTruncate = Enum.TextTruncate.AtEnd })

local item = text("TextLabel", T, "ActiveItem", "Module", 14, SEMI, SAND, { AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromOffset(0, 26), BackgroundColor3 = PANEL, BackgroundTransparency = 0.15, Visible = false })
round(item, 4)
pad(item, 10, 0)

-- Aperçu : un petit personnage dessiné avec des Frames
local preview = template("Frame", "Preview", { Size = U(1, 0, 0, 270), BackgroundColor3 = BG, ClipsDescendants = true })
round(preview, 5)
local function shape(name, x, y, w, h, color, radius)
	local frame = new("Frame", preview, { Name = name, AnchorPoint = Vector2.new(0.5, 0), Position = U(0.5, x, 0, y), Size = UDim2.fromOffset(w, h), BackgroundColor3 = color })
	if radius then
		round(frame, radius)
	end
	return frame
end
shape("Ground", 0, 222, 130, 14, PANEL, 7)
shape("LegL", -15, 160, 28, 68, hex("#55575C"), 5)
shape("LegR", 15, 160, 28, 68, hex("#4C4E53"), 5)
shape("ArmL", -44, 94, 26, 66, hex("#8A8C91"), 6)
shape("ArmR", 44, 94, 26, 66, hex("#7D7F84"), 6)
shape("Torso", 0, 92, 60, 72, hex("#696B70"), 6)
shape("Head", 0, 48, 42, 42, hex("#8A8C91"), 12)
shape("EyeL", -8, 64, 5, 8, PANEL, 3)
shape("EyeR", 8, 64, 5, 8, PANEL, 3)
local box = shape("Box", 0, 40, 132, 194, SAND)
box.BackgroundTransparency = 1
new("UIStroke", box, { Name = "Line", Color = ACCENT, Thickness = 2 })
local health = shape("Health", -76, 40, 6, 194, PANEL)
new("Frame", health, { Name = "Fill", AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.fromScale(1, 0.72), BackgroundColor3 = hex("#C4C4C4") })
shape("Tracer", 0, 234, 2, 36, ACCENT)
text("TextLabel", preview, "PlayerName", "Mannequin", 14, BOLD, SAND, { AnchorPoint = Vector2.new(0.5, 0), Position = U(0.5, 0, 0, 16), Size = UDim2.fromOffset(140, 18), TextXAlignment = CENTER })
text("TextLabel", preview, "Distance", "42 m", 14, SEMI, SAND, { Position = U(0.5, 12, 0, 240), Size = UDim2.fromOffset(60, 18) })

-- Raccourci clavier et liaison client-serveur
local context = new("InputContext", ReplicatedStorage, { Name = "MirageInput" })
local action = new("InputAction", context, { Name = "ToggleMenu", Type = Enum.InputActionType.Bool })
new("InputBinding", action, { Name = "Keyboard", KeyCode = Enum.KeyCode.RightShift })
new("RemoteFunction", ReplicatedStorage, { Name = "MirageGetData" })
gui.Parent = StarterGui
return gui
