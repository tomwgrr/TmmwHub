-- Petites aides d'animation. Respecte l'option « Réduire les animations » de Roblox.
local GuiService = game:GetService("GuiService")
local TweenService = game:GetService("TweenService")

local Anim = {}

-- Lu une seule fois au chargement
local ok, value = pcall(function()
	return GuiService.ReducedMotionEnabled
end)
local reducedMotion = ok and value

function Anim.tween(object, duration, props, style, direction)
	if reducedMotion then
		duration = 0
	end
	local info = TweenInfo.new(duration, style or Enum.EasingStyle.Quint, direction or Enum.EasingDirection.Out)
	local tween = TweenService:Create(object, info, props)
	tween:Play()
	return tween
end

-- Appelle callback(true) au survol, callback(false) à la sortie.
function Anim.hover(object, callback)
	object.MouseEnter:Connect(function()
		callback(true)
	end)
	object.MouseLeave:Connect(function()
		callback(false)
	end)
end

-- Voile clair au survol d'une ligne
function Anim.rowHover(row)
	Anim.hover(row, function(over)
		Anim.tween(row.Hover, 0.2, { BackgroundTransparency = if over then 0.96 else 1 })
	end)
end

return Anim
