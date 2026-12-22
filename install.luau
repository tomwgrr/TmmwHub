-- Installe Mirage dans Studio (mode Edit), ou le lance directement en client via loader.luau.
local BASE = ... or "https://raw.githubusercontent.com/tomwgrr/TmmwHub/main/"
if BASE:sub(-1) ~= "/" then
	BASE ..= "/"
end

local HttpService = game:GetService("HttpService")
local RunService = game:GetService("RunService")

-- Hors mode Edit de Studio (exécuteur, jeu lancé, Studio Play), on passe au loader client.
if not RunService:IsStudio() or RunService:IsRunning() then
	local ok, loaderSource = pcall(function()
		return game:HttpGet(BASE .. "loader.luau")
	end)
	if not ok or type(loaderSource) ~= "string" then
		local req = (type(request) == "function" and request)
			or (type(http_request) == "function" and http_request)
			or (type(syn) == "table" and type(syn.request) == "function" and syn.request)
			or (type(http) == "table" and type(http.request) == "function" and http.request)
		if req then
			local res = req({ Url = BASE .. "loader.luau", Method = "GET" })
			loaderSource = res and res.Body
		else
			loaderSource = HttpService:GetAsync(BASE .. "loader.luau", true)
		end
	end
	return assert(loadstring(loaderSource, "loader.luau"))(BASE)
end

local ServerScriptService = game:GetService("ServerScriptService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local StarterGui = game:GetService("StarterGui")

-- Tout télécharger d'abord : si une requête rate, la place n'est pas modifiée.
local function get(path)
	return HttpService:GetAsync(BASE .. path, true)
end
local build = assert(loadstring(get("src/build.luau"), "build.luau"))
local clientSource = get("src/client/init.client.luau")
local modules = {}
for _, name in { "Anim", "Theme", "Window", "Notify", "Preview", "Logic", "Rows" } do
	modules[name] = get("src/client/" .. name .. ".luau")
end
local logicModules = {}
for _, name in { "MM2", "Universal", "Scripts", "Premium", "Settings", "Chat", "Audios", "Control", "Sniper", "TradeBot" } do
	logicModules[name] = get("src/client/logic/" .. name .. ".luau")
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
for name, source in logicModules do
	local module = Instance.new("ModuleScript")
	module.Name = name
	module.Source = source
	module.Parent = logicFolder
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
