-- Couleurs partagées par les modules du client : thèmes complets + couleur d'accent.
local hex = Color3.fromHex

local PRESETS = {
	Sombre = {
		bg = hex("#1D1D1D"),
		panel = hex("#232323"),
		side = hex("#191919"),
		tabIdle = hex("#202020"),
		row = hex("#2C2C2C"),
		off = hex("#404040"),
		line = hex("#383838"),
		border = hex("#111111"),
		text = hex("#F2F2F2"),
		muted = hex("#A8A8A8"),
		danger = hex("#F05050"),
		yes = hex("#5CC85C"),
		no = hex("#D95050"),
	},
	Minuit = {
		bg = hex("#121622"),
		panel = hex("#181E2E"),
		side = hex("#0E121C"),
		tabIdle = hex("#151A28"),
		row = hex("#21293E"),
		off = hex("#35415E"),
		line = hex("#2B3650"),
		border = hex("#090C14"),
		text = hex("#EDF2FF"),
		muted = hex("#8E9BB8"),
		danger = hex("#F05050"),
		yes = hex("#4FD17B"),
		no = hex("#E05858"),
	},
	Obsidienne = {
		bg = hex("#0D0D0F"),
		panel = hex("#131316"),
		side = hex("#09090B"),
		tabIdle = hex("#101013"),
		row = hex("#1B1B20"),
		off = hex("#2E2E36"),
		line = hex("#25252C"),
		border = hex("#050506"),
		text = hex("#F5F5F7"),
		muted = hex("#8E8E98"),
		danger = hex("#F05050"),
		yes = hex("#5CC85C"),
		no = hex("#D95050"),
	},
	Clair = {
		bg = hex("#E6E8EC"),
		panel = hex("#F4F5F7"),
		side = hex("#DCDFE5"),
		tabIdle = hex("#E4E7EC"),
		row = hex("#FFFFFF"),
		off = hex("#C8CDD6"),
		line = hex("#D2D6DF"),
		border = hex("#BFC5D0"),
		text = hex("#1B1E24"),
		muted = hex("#5C6473"),
		danger = hex("#D93838"),
		yes = hex("#2E9E47"),
		no = hex("#D94242"),
	},
}

local Theme = {
	preset = "Sombre",
	presets = PRESETS,
	accent = hex("#FF8A1F"),
}

for key, value in PRESETS.Sombre do
	Theme[key] = value
end

local accentListeners = {}
local themeListeners = {}

-- Appelle la fonction maintenant, puis à chaque changement d'accent.
function Theme.onAccent(callback)
	table.insert(accentListeners, callback)
	callback(true)
end

-- Appelle la fonction maintenant, puis à chaque changement de thème complet.
function Theme.onTheme(callback)
	table.insert(themeListeners, callback)
	callback(true)
end

function Theme.setAccent(color)
	Theme.accent = color
	for _, callback in accentListeners do
		callback(false)
	end
end

function Theme.setPreset(name)
	local palette = PRESETS[name]
	if not palette then
		return
	end
	Theme.preset = name
	for key, value in palette do
		Theme[key] = value
	end
	for _, callback in themeListeners do
		callback(false)
	end
	for _, callback in accentListeners do
		callback(false)
	end
end

return Theme
