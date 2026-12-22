return function(enabled, state)
    local ReplicatedStorage = game:GetService("ReplicatedStorage")
    local Players = game:GetService("Players")
    local RunService = game:GetService("RunService")
    local LocalPlayer = Players.LocalPlayer

    if state.allChamsCleanup then
        state.allChamsCleanup()
        state.allChamsCleanup = nil
    end

    if not enabled then
        return
    end

    local remotes = ReplicatedStorage:WaitForChild("Remotes")
    local gameplay = remotes:WaitForChild("Gameplay")
    local getCurrentPlayerData = gameplay:WaitForChild("GetCurrentPlayerData")
    local playerDataChangedRemote = gameplay:WaitForChild("PlayerDataChanged")

    local connections = {}
    local diedConnections = {}
    local highlights = {}
    local playerData = {}

    local ROLE_COLORS = {
        Murderer = Color3.fromRGB(215, 95, 100),
        Sheriff = Color3.fromRGB(70, 145, 255),
        Hero = Color3.fromRGB(70, 145, 255),
        Innocent = Color3.fromRGB(85, 215, 120),
    }
    local MAX_DISTANCE = 250

    local function removeHighlight(key)
        local hl = highlights[key]
        if hl then
            hl:Destroy()
            highlights[key] = nil
        end
    end

    local function clearDiedConnection(key)
        local conn = diedConnections[key]
        if conn then
            conn:Disconnect()
            diedConnections[key] = nil
        end
    end

    local function getPlayerRole(player)
        local entry = playerData[player.Name] or playerData[tostring(player.UserId)]
        if type(entry) ~= "table" then
            return nil
        end
        if entry.Dead == true then
            return nil
        end
        local role = entry.Role
        if role == "Murderer" or role == "Sheriff" or role == "Hero" then
            return role
        end
        return "Innocent"
    end

    local function isAlive(character)
        local humanoid = character and character:FindFirstChildOfClass("Humanoid")
        return humanoid ~= nil and humanoid.Health > 0
    end

    local function isInRange(character, camera)
        local root = character and (character:FindFirstChild("HumanoidRootPart") or character.PrimaryPart)
        if not root then
            return false
        end
        local myChar = LocalPlayer.Character
        local myRoot = myChar and (myChar:FindFirstChild("HumanoidRootPart") or myChar.PrimaryPart)
        local origin = (myRoot and myRoot.Position) or (camera and camera.CFrame.Position)
        if not origin then
            return false
        end
        return (root.Position - origin).Magnitude <= MAX_DISTANCE
    end

    local function bindDied(player, character)
        clearDiedConnection(player.Name)
        local humanoid = character and character:FindFirstChildOfClass("Humanoid")
        if humanoid then
            diedConnections[player.Name] = humanoid.Died:Connect(function()
                removeHighlight(player.Name)
            end)
        end
    end

    local function applyVisuals(player)
        if player == LocalPlayer or state.espRoundActive == false then
            removeHighlight(player.Name)
            return
        end

        local role = getPlayerRole(player)
        local character = player.Character
        local camera = workspace.CurrentCamera
        if not role or not character or not isAlive(character) or not isInRange(character, camera) then
            removeHighlight(player.Name)
            return
        end

        bindDied(player, character)

        local color = ROLE_COLORS[role] or ROLE_COLORS.Innocent
        local hl = highlights[player.Name]
        if not hl or hl.Parent ~= character then
            removeHighlight(player.Name)
            hl = Instance.new("Highlight")
            hl.Name = "AdminAllChams"
            hl.FillColor = color
            hl.OutlineColor = color
            hl.FillTransparency = 0.35
            hl.OutlineTransparency = 1
            hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
            hl.Adornee = character
            hl.Parent = character
            highlights[player.Name] = hl
        else
            hl.FillColor = color
            hl.OutlineColor = color
            hl.Enabled = true
        end
    end

    local function refreshAll()
        for _, player in ipairs(Players:GetPlayers()) do
            applyVisuals(player)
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
                removeHighlight(key)
                clearDiedConnection(key)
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
                    removeHighlight(key)
                    clearDiedConnection(key)
                else
                    playerData[key] = value
                end
            end
        end
    end

    table.insert(connections, RunService.RenderStepped:Connect(function()
        local camera = workspace.CurrentCamera
        if not camera then
            return
        end

        for _, player in ipairs(Players:GetPlayers()) do
            if player ~= LocalPlayer then
                if state.espRoundActive == false then
                    if highlights[player.Name] then
                        highlights[player.Name].Enabled = false
                    end
                    continue
                end

                local role = getPlayerRole(player)
                local character = player.Character
                if not role or not character or not isAlive(character) or not isInRange(character, camera) then
                    if highlights[player.Name] then
                        removeHighlight(player.Name)
                    end
                    continue
                end

                applyVisuals(player)
            end
        end
    end))

    local ok, initialData = pcall(function()
        return getCurrentPlayerData:InvokeServer()
    end)

    if ok and type(initialData) == "table" then
        playerData = initialData
        refreshAll()
    end

    table.insert(connections, playerDataChangedRemote.OnClientEvent:Connect(function(payload)
        applyDelta(payload)
        refreshAll()
    end))

    for _, player in ipairs(Players:GetPlayers()) do
        if player ~= LocalPlayer then
            table.insert(connections, player.CharacterAdded:Connect(function(char)
                bindDied(player, char)
                task.defer(applyVisuals, player)
            end))
            table.insert(connections, player.CharacterRemoving:Connect(function()
                clearDiedConnection(player.Name)
                removeHighlight(player.Name)
            end))
        end
    end

    table.insert(connections, Players.PlayerAdded:Connect(function(player)
        if player == LocalPlayer then
            return
        end
        table.insert(connections, player.CharacterAdded:Connect(function(char)
            bindDied(player, char)
            task.defer(applyVisuals, player)
        end))
        table.insert(connections, player.CharacterRemoving:Connect(function()
            clearDiedConnection(player.Name)
            removeHighlight(player.Name)
        end))
        applyVisuals(player)
    end))

    table.insert(connections, Players.PlayerRemoving:Connect(function(player)
        playerData[player.Name] = nil
        playerData[tostring(player.UserId)] = nil
        clearDiedConnection(player.Name)
        removeHighlight(player.Name)
    end))

    state.allChamsCleanup = function()
        for _, conn in ipairs(connections) do
            conn:Disconnect()
        end
        table.clear(connections)
        for key in pairs(diedConnections) do
            clearDiedConnection(key)
        end
        for key in pairs(highlights) do
            removeHighlight(key)
        end
        table.clear(playerData)
    end
end
