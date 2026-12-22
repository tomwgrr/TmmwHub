return function(enabled, state)
    local ReplicatedStorage = game:GetService("ReplicatedStorage")
    local Players = game:GetService("Players")
    local LocalPlayer = Players.LocalPlayer

    if state.autoClearEspCleanup then
        state.autoClearEspCleanup()
        state.autoClearEspCleanup = nil
    end

    if not enabled then
        state.espRoundActive = true
        return
    end

    local remotes = ReplicatedStorage:WaitForChild("Remotes")
    local gameplay = remotes:WaitForChild("Gameplay")
    local getCurrentPlayerData = gameplay:WaitForChild("GetCurrentPlayerData")
    local playerDataChangedRemote = gameplay:WaitForChild("PlayerDataChanged")

    local connections = {}
    local playerData = {}
    local running = true
    local CHECK_INTERVAL = 0.5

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

    local function evaluateRoundState()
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
        local shouldBeActive = not (onlyMurdererLeft or noMurdererLeft)

        if state.espRoundActive ~= shouldBeActive then
            state.espRoundActive = shouldBeActive

            -- Nettoyage visuel immédiat des ScreenGui/Highlights sans tuer les scripts
            if not shouldBeActive then
                local playerGui = LocalPlayer:FindFirstChildOfClass("PlayerGui")
                if playerGui then
                    for _, child in ipairs(playerGui:GetChildren()) do
                        if child:IsA("ScreenGui") and (
                            string.find(child.Name, "Admin.*Esp")
                            or string.find(child.Name, "Admin.*Cham")
                        ) then
                            for _, obj in ipairs(child:GetChildren()) do
                                if obj:IsA("GuiObject") then
                                    obj.Visible = false
                                end
                            end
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
                                obj.Enabled = false
                            end
                        end
                    end
                end
            end
        end
    end

    local ok, initialData = pcall(function()
        return getCurrentPlayerData:InvokeServer()
    end)

    if ok and type(initialData) == "table" then
        playerData = initialData
        evaluateRoundState()
    end

    table.insert(connections, playerDataChangedRemote.OnClientEvent:Connect(function(payload)
        applyDelta(payload)
        evaluateRoundState()
    end))

    table.insert(connections, Players.PlayerRemoving:Connect(function(player)
        playerData[player.Name] = nil
        playerData[tostring(player.UserId)] = nil
        task.defer(evaluateRoundState)
    end))

    task.spawn(function()
        while running do
            task.wait(CHECK_INTERVAL)
            if not running then
                break
            end
            evaluateRoundState()
        end
    end)

    state.autoClearEspCleanup = function()
        running = false
        state.espRoundActive = true
        for _, conn in ipairs(connections) do
            conn:Disconnect()
        end
        table.clear(connections)
        table.clear(playerData)
    end
end
