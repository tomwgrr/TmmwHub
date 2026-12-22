-- Lance Mirage directement en client via loadstring (exécuteur, jeu, Studio en mode Play).
local BASE = ... or "https://raw.githubusercontent.com/tomwgrr/TmmwHub/main/"
if BASE:sub(-1) ~= "/" then
	BASE ..= "/"
end

local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")

local function noCache(url)
	local sep = if url:find("?", 1, true) then "&" else "?"
	return url .. sep .. "v=" .. tostring(os.time()) .. "_" .. tostring(math.random(1000, 9999))
end

local function httpGet(url)
	url = noCache(url)
	local ok, body = pcall(function()
		return game:HttpGet(url)
	end)
	if ok and type(body) == "string" then
		return body
	end

	local req = (type(request) == "function" and request)
		or (type(http_request) == "function" and http_request)
		or (type(syn) == "table" and type(syn.request) == "function" and syn.request)
		or (type(http) == "table" and type(http.request) == "function" and http.request)
	if req then
		local res = req({ Url = url, Method = "GET", Headers = { ["Cache-Control"] = "no-cache" } })
		if type(res) == "table" and type(res.Body) == "string" and (res.StatusCode == nil or (res.StatusCode >= 200 and res.StatusCode < 300)) then
			return res.Body
		end
		error("HTTP " .. tostring(res and res.StatusCode) .. " pour " .. url, 0)
	end

	return HttpService:GetAsync(url, true)
end

-- raw.githubusercontent.com ignore souvent ?v= sur la branche main (cache Fastly ~5 min).
-- On résout donc le dernier commit SHA via l'API GitHub pour avoir instantanément la dernière version.
do
	local owner, repo, branch = BASE:match("^https?://raw%.githubusercontent%.com/([^/]+)/([^/]+)/([^/]+)/$")
	if owner and repo and branch and not branch:match("^%x%x%x%x%x%x%x+$") then
		local ok, sha = pcall(function()
			local body = httpGet("https://api.github.com/repos/" .. owner .. "/" .. repo .. "/commits/" .. branch)
			local parsed = HttpService:JSONDecode(body)
			return type(parsed) == "table" and type(parsed.sha) == "string" and parsed.sha or nil
		end)
		if ok and sha then
			BASE = "https://raw.githubusercontent.com/" .. owner .. "/" .. repo .. "/" .. sha .. "/"
		end
	end
end

local function fetchAll(paths)
	local results, pending, failure = {}, #paths, nil
	for i, path in paths do
		task.spawn(function()
			local ok, result = pcall(httpGet, BASE .. path)
			if ok then
				results[i] = result
			else
				failure = path .. " : " .. tostring(result)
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
	return results
end

local function fetchJson(path)
	local lastError
	for attempt = 1, 3 do
		local ok, result = pcall(function()
			return HttpService:JSONDecode(httpGet(BASE .. "data/" .. path))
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

local function loadData()
	local ok, result = pcall(function()
		local manifest = fetchJson("manifest.json")
		local data = { name = manifest.name, version = manifest.version, autostart = manifest.autostart, tabs = {} }
		local paths = { manifest.theme }
		for _, path in manifest.tabs do
			table.insert(paths, path)
		end

		local results, pending, failure = {}, #paths, nil
		for i, path in paths do
			task.spawn(function()
				local itemOk, item = pcall(fetchJson, path)
				if itemOk then
					results[i] = item
				else
					failure = item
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
	end)
	if ok then
		return { ok = true, data = result }
	end
	warn("[Mirage] Téléchargement raté : " .. tostring(result))
	return { ok = false }
end

local function getGuiParent()
	if type(gethui) == "function" then
		local ok, container = pcall(gethui)
		if ok and typeof(container) == "Instance" then
			return container
		end
	end
	local ok, coreGui = pcall(function()
		return game:GetService("CoreGui")
	end)
	if ok and coreGui then
		local probe = Instance.new("Folder")
		local canParent = pcall(function()
			probe.Parent = coreGui
		end)
		probe:Destroy()
		if canParent then
			return coreGui
		end
	end
	local player = Players.LocalPlayer or Players.PlayerAdded:Wait()
	return player:WaitForChild("PlayerGui")
end

local moduleNames = { "Anim", "Theme", "Window", "Notify", "Preview", "Logic", "Rows" }
local scriptPaths = { "src/build.luau", "src/client/init.client.luau", "src/client/logic/index.luau" }
for _, name in moduleNames do
	table.insert(scriptPaths, "src/client/" .. name .. ".luau")
end

local sources = fetchAll(scriptPaths)
local build = assert(loadstring(sources[1], "build.luau"))
local initClient = assert(loadstring(sources[2], "init.client.luau"))
local logicIndexChunk = assert(loadstring(sources[3], "logic/index.luau"))

if not Players.LocalPlayer then
	Players:GetPropertyChangedSignal("LocalPlayer"):Wait()
end

local guiParent = getGuiParent()
local old = guiParent:FindFirstChild("Mirage")
if old then
	old:Destroy()
end

local gui = build({ standalone = true, parent = guiParent })

local env
env = {
	gui = gui,
	keybind = {
		keyCode = Enum.KeyCode.RightShift,
		enabled = true,
	},
	loadData = loadData,
	logicIndex = logicIndexChunk(),
	loadLogic = function(relPath)
		local src = httpGet(BASE .. "src/client/logic/" .. relPath .. ".luau")
		return assert(loadstring(src, "logic/" .. relPath .. ".luau"))(env)
	end,
}

for i, name in moduleNames do
	local chunk = assert(loadstring(sources[i + 3], name .. ".luau"))
	env[name] = chunk(env)
end

initClient(env)
return gui
