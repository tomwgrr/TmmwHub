-- Couleurs partagées par les modules du client. L'accent vient de data/theme.json.
local Theme = {
	bg = Color3.fromHex("#18191B"),
	card = Color3.fromHex("#1F2023"),
	off = Color3.fromHex("#3A3C40"),
	line = Color3.fromHex("#2A2C2F"),
	text = Color3.fromHex("#E8E8E8"),
	muted = Color3.fromHex("#9A9CA1"),
	danger = Color3.fromHex("#E5484D"),
	accent = Color3.fromHex("#D9D9D9"),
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
