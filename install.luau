-- Installe Mirage dans Studio (mode Edit), ou le lance directement en client via loader.luau.
local BASE = ... or "https://raw.githubusercontent.com/tomwgrr/TmmwHub/main/"
if BASE:sub(-1) ~= "/" then
	BASE ..= "/"
end

local HttpService = game:GetService("HttpService")
local RunService = game:GetService("RunService")

local function noCache(url)
	local sep = if url:find("?", 1, true) then "&" else "?"
	return url .. sep .. "v=" .. tostring(os.time()) .. "_" .. tostring(math.random(1000, 9999))
end

-- Hors mode Edit de Studio (exécuteur, jeu lancé, Studio Play), on passe au loader client.
if not RunService:IsStudio() or RunService:IsRunning() then
	local loaderUrl = noCache(BASE .. "loader.luau")
	local ok, loaderSource = pcall(function()
		return game:HttpGet(loaderUrl)
	end)
	if not ok or type(loaderSource) ~= "string" then
		local req = (type(request) == "function" and request)
			or (type(http_request) == "function" and http_request)
			or (type(syn) == "table" and type(syn.request) == "function" and syn.request)
			or (type(http) == "table" and type(http.request) == "function" and http.request)
		if req then
			local res = req({ Url = loaderUrl, Method = "GET", Headers = { ["Cache-Control"] = "no-cache" } })
			loaderSource = res and res.Body
		else
			loaderSource = HttpService:GetAsync(loaderUrl, true)
		end
	end
	return assert(loadstring(loaderSource, "loader.luau"))(BASE)
end

local ServerScriptService = game:GetService("ServerScriptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterGui = game:GetService("StarterGui")

-- Tout télécharger d'abord : si une requête rate, la place n'est pas modifiée.
local function get(path)
	return HttpService:GetAsync(noCache(BASE .. path), true)
end

-- Résout le dernier commit SHA pour éviter le cache ~5 min de raw.githubusercontent.com sur main.
do
	local owner, repo, branch = BASE:match("^https?://raw%.githubusercontent%.com/([^/]+)/([^/]+)/([^/]+)/$")
	if owner and repo and branch and not branch:match("^%x%x%x%x%x%x%x+$") then
		local ok, sha = pcall(function()
			local body = HttpService:GetAsync(noCache("https://api.github.com/repos/" .. owner .. "/" .. repo .. "/commits/" .. branch), true)
			local parsed = HttpService:JSONDecode(body)
			return type(parsed) == "table" and type(parsed.sha) == "string" and parsed.sha or nil
		end)
		if ok and sha then
			BASE = "https://raw.githubusercontent.com/" .. owner .. "/" .. repo .. "/" .. sha .. "/"
		end
	end
end
local build = assert(loadstring(get("src/build.luau"), "build.luau"))
local clientSource = get("src/client/init.client.luau")
local modules = {}
for _, name in { "Anim", "Theme", "Window", "Notify", "Preview", "Logic", "Rows" } do
	modules[name] = get("src/client/" .. name .. ".luau")
end
local logicIndexSource = get("src/client/logic/index.luau")
local logicIndex = assert(loadstring(logicIndexSource, "logic/index.luau"))()
local logicSources = {}
for _, relPath in logicIndex do
	if not logicSources[relPath] then
		logicSources[relPath] = get("src/client/logic/" .. relPath .. ".luau")
	end
end
local serverSource = get("src/MirageLoader.server.luau")
local configsSource = get("src/MirageConfigs.server.luau")

for parent, names in {
	[StarterGui] = { "Mirage" },
	[ServerScriptService] = { "MirageLoader", "MirageConfigs" },
	[ReplicatedStorage] = { "MirageInput", "MirageGetData", "MirageConfigs" },
} do
	for _, name in names do
		local old = parent:FindFirstChild(name)
		if old then
			old:Destroy()
		end
	end
end

local gui = build()

local client = Instance.new("LocalScript")
client.Name = "MirageClient"
client.Source = clientSource
for name, source in modules do
	local module = Instance.new("ModuleScript")
	module.Name = name
	module.Source = source
	module.Parent = client
end
local logicFolder = Instance.new("Folder")
logicFolder.Name = "logic"
local indexModule = Instance.new("ModuleScript")
indexModule.Name = "index"
indexModule.Source = logicIndexSource
indexModule.Parent = logicFolder
local tabFolders = {}
for relPath, source in logicSources do
	local folderName, fileName = relPath:match("^([^/]+)/(.+)$")
	local folder = tabFolders[folderName]
	if not folder then
		folder = Instance.new("Folder")
		folder.Name = folderName
		folder.Parent = logicFolder
		tabFolders[folderName] = folder
	end
	local module = Instance.new("ModuleScript")
	module.Name = fileName
	module.Source = source
	module.Parent = folder
end
logicFolder.Parent = client
client.Parent = gui

local server = Instance.new("Script")
server.Name = "MirageLoader"
server.Source = serverSource
server:SetAttribute("BaseUrl", BASE .. "data/")
server.Parent = ServerScriptService

local configs = Instance.new("Script")
configs.Name = "MirageConfigs"
configs.Source = configsSource
configs.Parent = ServerScriptService

print("[Mirage] Installé. Lance le jeu pour voir le menu.")
