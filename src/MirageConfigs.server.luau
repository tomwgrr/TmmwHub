-- Serveur : garde les configs de chaque joueur dans un DataStore.
-- Si le DataStore est indisponible (place non publiée), elles durent le temps de la partie.
local DataStoreService = game:GetService("DataStoreService")
local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local MAX_SIZE = 100000
local SAVE_EVERY = 10

local remote = ReplicatedStorage:WaitForChild("MirageConfigs")
local storeOk, store = pcall(function()
	return DataStoreService:GetDataStore("MirageConfigs")
end)
local sessions = {} -- [player] = { data, persistent, dirty }

local function keyFor(player)
	return "User_" .. player.UserId
end

local function getSession(player)
	local session = sessions[player]
	if session then
		while session.loading do
			task.wait()
		end
		return session
	end
	session = { loading = true, persistent = false, dirty = false }
	sessions[player] = session
	if storeOk then
		local ok, data = pcall(function()
			return store:GetAsync(keyFor(player))
		end)
		-- Lecture ratée : on n'écrira pas non plus, pour ne rien écraser.
		session.persistent = ok
		session.data = if ok then data else nil
	end
	session.loading = false
	return session
end

local function flush(player)
	local session = sessions[player]
	if not session or not session.dirty or not session.persistent then
		return
	end
	session.dirty = false
	local ok, err = pcall(function()
		store:SetAsync(keyFor(player), session.data, { player.UserId })
	end)
	if not ok then
		session.dirty = true
		warn("[Mirage] Sauvegarde ratée : " .. tostring(err))
	end
end

remote.OnServerInvoke = function(player, action, data)
	local session = getSession(player)
	if action == "save" then
		if type(data) ~= "table" then
			return { ok = false }
		end
		local ok, encoded = pcall(HttpService.JSONEncode, HttpService, data)
		if not ok or #encoded > MAX_SIZE then
			return { ok = false }
		end
		session.data = data
		session.dirty = true
	end
	return { ok = true, data = if action == "load" then session.data else nil, persistent = session.persistent }
end

Players.PlayerRemoving:Connect(function(player)
	flush(player)
	sessions[player] = nil
end)
game:BindToClose(function()
	for player in sessions do
		flush(player)
	end
end)
while true do
	task.wait(SAVE_EVERY)
	for player in table.clone(sessions) do
		flush(player)
	end
end
