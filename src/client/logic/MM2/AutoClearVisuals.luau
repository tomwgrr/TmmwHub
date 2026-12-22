return function(enabled, state)
    local ReplicatedStorage = game:GetService("ReplicatedStorage")
    local Players = game:GetService("Players")
    local LocalPlayer = Players.LocalPlayer

    if state.autoClearEspCleanup then
        state.autoClearEspCleanup()
        state.autoClearEspCleanup = nil
    end

    if not enabled then
        return
    end

    local remotes = ReplicatedStorage:WaitForChild("Remotes")
    local gameplay = remotes:WaitForChild("Gameplay")
    local getCurrentPlayerData = gameplay:WaitForChild("GetCurrentPlayerData")
    local playerDataChangedRemote = gameplay:WaitForChild("PlayerDataChanged")

    local connections = {}
    local playerData = {}
    local running = true
    local CHECK_INTERVAL = 0.5 -- en secondes

    local CLEANUP_KEYS = {
        "murdererEspCleanup",
        "sheriffEspCleanup",
        "allEspCleanup",
        "skeletonEspCleanup",
        "chamsCleanup",
        "murdererChamsCleanup",
        "sheriffChamsCleanup",
        "allChamsCleanup",
    }

    local function clearAllVisuals()
        for _, key in ipairs(CLEANUP_KEYS) do
            local fn = state[key]
            if type(fn) == "function" then
                pcall(fn)
                state[key] = nil
            end
        end

        local playerGui = LocalPlayer:FindFirstChildOfClass("PlayerGui")
        if playerGui then
            for _, child in ipairs(playerGui:GetChildren()) do
                if child:IsA("ScreenGui") and (
                    string.find(child.Name, "Admin.*Esp")
                    or string.find(child.Name, "Admin.*Cham")
                ) then
                    child:Destroy()
                end
            end
        end

        for _, player in ipairs(Players:GetPlayers()) do
            local character = player.Character
            if character then
                for _, obj in ipairs(character:GetChildren()) do
                    if obj:IsA("Highlight") and (
                        string.find(obj.Name, "Admin.*ESP")
                        or string.find(obj.Name, "Admin.*Cham")
                    ) then
                        obj:Destroy()
                    end
                end
            end
        end
    end

    local function applyDelta(data)
        if type(data) ~= "table" then
            return
        end

        if data.PlayerData and type(data.PlayerData) == "table" then
            playerData = data.PlayerData
            return
        end

        if data.Removed and type(data.Removed) == "table" then
            for key in pairs(data.Removed) do
                playerData[key] = nil
            end
        end

        if data.Player and data.Data ~= nil then
            playerData[tostring(data.Player)] = data.Data
            return
        end

        for key, value in pairs(data) do
            if key ~= "Removed" then
                if value == nil then
                    playerData[key] = nil
                else
                    playerData[key] = value
                end
            end
        end
    end

    local function isPlayerAlive(player, entry)
        if entry.Dead == true then
            return false
        end
        local character = player and player.Character
        local humanoid = character and character:FindFirstChildOfClass("Humanoid")
        if humanoid then
            return humanoid.Health > 0
        end
        return false
    end

    local function evaluateAndClear()
        local murdererAlive = false
        local otherAliveCount = 0

        for _, player in ipairs(Players:GetPlayers()) do
            local entry = playerData[player.Name] or playerData[tostring(player.UserId)]
            if type(entry) == "table" and isPlayerAlive(player, entry) then
                if entry.Role == "Murderer" then
                    murdererAlive = true
                else
                    otherAliveCount += 1
                end
            end
        end

        local onlyMurdererLeft = murdererAlive and otherAliveCount == 0
        local noMurdererLeft = not murdererAlive

        if onlyMurdererLeft or noMurdererLeft then
            clearAllVisuals()
        end
    end

    local ok, initialData = pcall(function()
        return getCurrentPlayerData:InvokeServer()
    end)

    if ok and type(initialData) == "table" then
        playerData = initialData
        evaluateAndClear()
    end

    table.insert(connections, playerDataChangedRemote.OnClientEvent:Connect(function(payload)
        applyDelta(payload)
        evaluateAndClear()
    end))

    table.insert(connections, Players.PlayerRemoving:Connect(function(player)
        playerData[player.Name] = nil
        playerData[tostring(player.UserId)] = nil
        task.defer(evaluateAndClear)
    end))

    task.spawn(function()
        while running do
            task.wait(CHECK_INTERVAL)
            if not running then
                break
            end
            evaluateAndClear()
        end
    end)

    state.autoClearEspCleanup = function()
        running = false
        for _, conn in ipairs(connections) do
            conn:Disconnect()
        end
        table.clear(connections)
        table.clear(playerData)
    end
end
