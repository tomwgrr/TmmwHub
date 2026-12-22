-- Serveur : télécharge les JSON, puis les donne aux clients.
-- L'adresse se règle dans l'attribut BaseUrl de ce script.
local HttpService = game:GetService("HttpService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local remote = ReplicatedStorage:WaitForChild("MirageGetData")
local baseUrl = script:GetAttribute("BaseUrl")

local function noCache(url)
	local sep = if url:find("?", 1, true) then "&" else "?"
	return url .. sep .. "v=" .. tostring(os.time()) .. "_" .. tostring(math.random(1000, 9999))
end

local function fetchJson(path)
	local lastError
	for attempt = 1, 3 do
		local ok, result = pcall(function()
			return HttpService:JSONDecode(HttpService:GetAsync(noCache(baseUrl .. path), true))
		end)
		if ok then
			return result
		end
		lastError = result
		if attempt < 3 then
			task.wait(attempt)
		end
	end
	error(path .. " : " .. tostring(lastError), 0)
end

local function loadAll()
	local manifest = fetchJson("manifest.json")
	local data = { name = manifest.name, version = manifest.version, autostart = manifest.autostart, tabs = {} }
	local paths = { manifest.theme }
	for _, path in manifest.tabs do
		table.insert(paths, path)
	end

	-- Toutes les requêtes partent en même temps.
	local results, pending, failure = {}, #paths, nil
	for i, path in paths do
		task.spawn(function()
			local ok, result = pcall(fetchJson, path)
			if ok then
				results[i] = result
			else
				failure = result
			end
			pending -= 1
		end)
	end
	while pending > 0 do
		task.wait()
	end
	if failure then
		error(failure, 0)
	end

	data.theme = results[1]
	for i = 2, #paths do
		data.tabs[i - 1] = results[i]
	end
	return data
end

local response
remote.OnServerInvoke = function()
	while not response do
		task.wait()
	end
	return response
end

local ok, result = pcall(loadAll)
if ok then
	response = { ok = true, data = result }
else
	warn("[Mirage] Téléchargement raté : " .. tostring(result))
	response = { ok = false }
end
