-- Notifications en bas à droite et liste des modules actifs en haut à droite.
local env = ...
local Anim = if env then env.Anim else require(script.Parent.Anim)
local Theme = if env then env.Theme else require(script.Parent.Theme)

local gui = if env then env.gui else script.Parent.Parent
local templates = gui:WaitForChild("Templates")
local Notify = {}
local LIFETIME = 2.2
local MAX_TOASTS = 4

local liveToasts = {}

local function dismissToast(entry)
	if entry.dismissed then
		return
	end
	entry.dismissed = true
	local idx = table.find(liveToasts, entry)
	if idx then
		table.remove(liveToasts, idx)
	end
	local item, inner = entry.item, entry.inner
	if not item or not item.Parent then
		return
	end
	Anim.tween(inner, 0.25, { Position = UDim2.new(1, 40, 0, 0) }, nil, Enum.EasingDirection.In).Completed:Wait()
	if item.Parent then
		Anim.tween(item, 0.18, { Size = UDim2.fromOffset(item.Size.X.Offset, 0) }).Completed:Wait()
		item:Destroy()
	end
end

function Notify.toast(name, on, stateText)
	if not gui.Toasts.Visible then
		return
	end
	while #liveToasts >= MAX_TOASTS do
		local oldest = liveToasts[1]
		task.spawn(dismissToast, oldest)
		table.remove(liveToasts, 1)
	end

	local item = templates.Toast:Clone()
	local inner = item.Inner
	inner.BackgroundColor3 = Theme.bg
	if inner:FindFirstChild("Line") then
		inner.Line.Color = Theme.off
	end
	inner.Label.Text = name
	inner.Label.TextColor3 = Theme.text
	inner.State.Text = stateText or if on then "Activé" else "Désactivé"
	inner.State.TextColor3 = if stateText then Theme.muted elseif on then Theme.yes else Theme.no
	if inner:FindFirstChild("Dot") then
		inner.Dot.BackgroundColor3 = if stateText then Theme.accent elseif on then Theme.yes else Theme.no
	end
	inner.Time.BackgroundColor3 = Theme.accent
	inner.Position = UDim2.new(1, 40, 0, 0)
	item.Visible = true
	item.Parent = gui.Toasts

	local entry = { item = item, inner = inner, dismissed = false }
	table.insert(liveToasts, entry)

	Anim.tween(inner, 0.4, { Position = UDim2.new() })
	Anim.tween(inner.Time, LIFETIME, { Size = UDim2.new(0, 0, 0, 2) }, Enum.EasingStyle.Linear)
	task.delay(LIFETIME, function()
		dismissToast(entry)
	end)
end

local active = {}
local function paintActiveItem(item)
	item.Label.BackgroundColor3 = Theme.bg
	item.Label.TextColor3 = Theme.text
	local bar = item.Label:FindFirstChild("Bar")
	if bar then
		bar.BackgroundColor3 = Theme.accent
	end
end

Theme.onAccent(function()
	for _, item in active do
		paintActiveItem(item)
	end
end)
Theme.onTheme(function()
	for _, item in active do
		paintActiveItem(item)
	end
end)

function Notify.setActive(name, on)
	local item = active[name]
	if on and not item then
		item = templates.ActiveItem:Clone()
		item.Label.Text = name
		item.Label.Position = UDim2.fromScale(1.4, 0)
		item.LayoutOrder = -utf8.len(name)
		paintActiveItem(item)
		item.Visible = true
		item.Parent = gui.ActiveList
		active[name] = item
		Anim.tween(item.Label, 0.35, { Position = UDim2.fromScale(1, 0) })
	elseif not on and item then
		active[name] = nil
		Anim.tween(item.Label, 0.25, { Position = UDim2.fromScale(1.4, 0), TextTransparency = 1, BackgroundTransparency = 1 })
		task.delay(0.15, function()
			Anim.tween(item, 0.15, { Size = UDim2.new(1, 0, 0, 0) }).Completed:Wait()
			item:Destroy()
		end)
	end
end

return Notify
