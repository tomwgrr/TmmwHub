-- Notifications en bas à droite et liste des modules actifs en haut à droite.
local env = ...
local Anim = if env then env.Anim else require(script.Parent.Anim)
local Theme = if env then env.Theme else require(script.Parent.Theme)

local gui = if env then env.gui else script.Parent.Parent
local templates = gui:WaitForChild("Templates")
local Notify = {}
local LIFETIME = 2.2

function Notify.toast(name, on, stateText)
	if not gui.Toasts.Visible then
		return
	end
	local item = templates.Toast:Clone()
	local inner = item.Inner
	inner.Label.Text = name
	inner.State.Text = stateText or if on then "Activé" else "Désactivé"
	inner.Time.BackgroundColor3 = Theme.accent
	inner.Position = UDim2.new(1, 40, 0, 0)
	item.Visible = true
	item.Parent = gui.Toasts
	Anim.tween(inner, 0.4, { Position = UDim2.new() })
	Anim.tween(inner.Time, LIFETIME, { Size = UDim2.new(0, 0, 0, 2) }, Enum.EasingStyle.Linear)
	task.delay(LIFETIME, function()
		Anim.tween(inner, 0.3, { Position = UDim2.new(1, 40, 0, 0) }, nil, Enum.EasingDirection.In).Completed:Wait()
		Anim.tween(item, 0.2, { Size = UDim2.fromOffset(item.Size.X.Offset, 0) }).Completed:Wait()
		item:Destroy()
	end)
end

local active = {}
function Notify.setActive(name, on)
	local item = active[name]
	if on and not item then
		item = templates.ActiveItem:Clone()
		item.Label.Text = name
		item.Label.Position = UDim2.fromScale(1.4, 0)
		item.LayoutOrder = -utf8.len(name)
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
