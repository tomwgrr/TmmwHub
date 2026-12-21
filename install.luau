-- Installe (ou met à jour) Mirage depuis GitHub. À lancer dans la barre de commande de Studio.
local BASE = ... or "https://raw.githubusercontent.com/tomwgrr/TmmwHub/main/"

local HttpService = game:GetService("HttpService")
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
for _, name in { "Anim", "Theme", "Window", "Notify", "Preview", "Rows" } do
	modules[name] = get("src/client/" .. name .. ".luau")
end
local serverSource = get("src/MirageLoader.server.luau")

for parent, names in {
	[StarterGui] = { "Mirage" },
	[ServerScriptService] = { "MirageLoader" },
	[ReplicatedStorage] = { "MirageInput", "MirageGetData" },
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
client.Parent = gui

local server = Instance.new("Script")
server.Name = "MirageLoader"
server.Source = serverSource
server:SetAttribute("BaseUrl", BASE .. "data/")
server.Parent = ServerScriptService

print("[Mirage] Installé. Lance le jeu pour voir le menu.")
