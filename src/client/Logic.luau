-- Routeur central : relie chaque contrôle de l'interface (par son `id`) à sa fonction logique.
local env = ...

local LOGIC_MODULES = {
	"MM2",
	"Universal",
	"Scripts",
	"Premium",
	"Settings",
	"Chat",
	"Audios",
	"Control",
	"Sniper",
	"TradeBot",
}

local Logic = {
	state = {},
	handlers = {},
	modules = {},
}

for _, name in LOGIC_MODULES do
	local mod = if env and env.logic then env.logic[name] else require(script.Parent:WaitForChild("logic"):WaitForChild(name))
	Logic.modules[name] = mod
	if type(mod) == "table" then
		for id, fn in mod do
			if type(fn) == "function" then
				Logic.handlers[id] = fn
			end
		end
	end
end

function Logic.get(id: string)
	return Logic.state[id]
end

function Logic.set(id: string?, value: any, silent: boolean?)
	if not id then
		return
	end
	Logic.state[id] = value
	if silent then
		return
	end
	local handler = Logic.handlers[id]
	if handler then
		local ok, err = pcall(handler, value, Logic.state)
		if not ok then
			warn("[Mirage] Erreur logique (" .. id .. ") : " .. tostring(err))
		end
	end
end

function Logic.trigger(id: string?)
	if not id then
		return
	end
	local handler = Logic.handlers[id]
	if handler then
		local ok, err = pcall(handler, Logic.state)
		if not ok then
			warn("[Mirage] Erreur logique (" .. id .. ") : " .. tostring(err))
		end
	end
end

return Logic
