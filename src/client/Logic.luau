-- Routeur central : relie chaque contrôle de l'interface (par son `id`) à son fichier logique (1 fonction = 1 fichier).
local env = ...

local index = if env and env.logicIndex then env.logicIndex else require(script.Parent:WaitForChild("logic"):WaitForChild("index"))
local logicFolder = if not env then script.Parent:WaitForChild("logic") else nil
local MISSING = newproxy(false)

local Logic = {
	state = {},
	handlers = {},
	index = index,
}

local function getHandler(id: string)
	local cached = Logic.handlers[id]
	if cached ~= nil then
		return if cached == MISSING then nil else cached
	end

	local relPath = index[id]
	if not relPath then
		warn("[Mirage] Aucun fichier logique dans index.luau pour : " .. tostring(id))
		Logic.handlers[id] = MISSING
		return nil
	end

	local ok, fn = pcall(function()
		if env and env.loadLogic then
			return env.loadLogic(relPath)
		end
		local folderName, fileName = relPath:match("^([^/]+)/(.+)$")
		return require(logicFolder:WaitForChild(folderName):WaitForChild(fileName))
	end)

	if ok and type(fn) == "function" then
		Logic.handlers[id] = fn
		return fn
	end

	if not ok then
		warn("[Mirage] Impossible de charger la logique (" .. relPath .. ") : " .. tostring(fn))
	else
		warn("[Mirage] Le fichier logique (" .. relPath .. ") doit retourner une fonction, reçu : " .. typeof(fn))
	end
	Logic.handlers[id] = MISSING
	return nil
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
	local handler = getHandler(id)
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
	local handler = getHandler(id)
	if handler then
		local ok, err = pcall(handler, Logic.state)
		if not ok then
			warn("[Mirage] Erreur logique (" .. id .. ") : " .. tostring(err))
		end
	end
end

return Logic
