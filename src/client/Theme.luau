-- Couleurs partagées par les modules du client. L'accent vient de data/theme.json.
local Theme = {
	bg = Color3.fromHex("#1D1D1D"),
	row = Color3.fromHex("#2C2C2C"),
	off = Color3.fromHex("#404040"),
	text = Color3.fromHex("#F2F2F2"),
	muted = Color3.fromHex("#A8A8A8"),
	danger = Color3.fromHex("#F05050"),
	yes = Color3.fromHex("#5CC85C"),
	no = Color3.fromHex("#D95050"),
	accent = Color3.fromHex("#FF8A1F"),
}

local listeners = {}

-- Appelle la fonction maintenant, puis à chaque changement d'accent.
function Theme.onAccent(callback)
	table.insert(listeners, callback)
	callback(true)
end

function Theme.setAccent(color)
	Theme.accent = color
	for _, callback in listeners do
		callback(false)
	end
end

return Theme
