-- Logique de l'onglet MM2 (fonctions vides reliées à l'interface).
local MM2 = {}

-- Visuals
MM2["MM2/Roles"] = function(roles, state)
end

MM2["MM2/All Esp"] = function(enabled, state)
end

MM2["MM2/Esp Murderer Only"] = function(enabled, state)
 local ReplicatedStorage = game:GetService("ReplicatedStorage")
    local Players = game:GetService("Players")
    local RunService = game:GetService("RunService")
    local Camera = workspace.CurrentCamera
    local LocalPlayer = Players.LocalPlayer

    if state.murdererEspCleanup then
        state.murdererEspCleanup()
        state.murdererEspCleanup = nil
    end

    if not enabled then
        return
    end

    local remotes = ReplicatedStorage:WaitForChild("Remotes")
    local gameplay = remotes:WaitForChild("Gameplay")
    local getCurrentPlayerData = gameplay:WaitForChild("GetCurrentPlayerData")
    local playerDataChangedRemote = gameplay:WaitForChild("PlayerDataChanged")

    local connections = {}
    local highlights = {}
    local espCards = {}
    local playerData = {}

    local PLAYER_COLOR = Color3.fromRGB(220, 75, 85)

    local playerGui = LocalPlayer:WaitForChild("PlayerGui")
    local gui = Instance.new("ScreenGui")
    gui.Name = "AdminMurdererEspGui"
    gui.ResetOnSpawn = false
    gui.IgnoreGuiInset = true
    gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    gui.Parent = playerGui

    local function removeVisuals(key)
        local hl = highlights[key]
        if hl then
            hl:Destroy()
            highlights[key] = nil
        end
        local card = espCards[key]
        if card then
            card.root:Destroy()
            espCards[key] = nil
        end
    end

    local function removeHighlight(playerKey)
        local key = typeof(playerKey) == "Instance" and playerKey.Name or tostring(playerKey)
        removeVisuals(key)
    end

    local function isMurderer(player)
        local entry = playerData[player.Name] or playerData[tostring(player.UserId)]
        if type(entry) == "table" then
            if entry.Dead == true then
                return false
            end
            return entry.Role == "Murderer"
        end
        return false
    end

    local function ensureCard(player)
        if espCards[player.Name] then
            return espCards[player.Name]
        end

        local root = Instance.new("Frame")
        root.Name = "Esp_" .. player.Name
        root.BackgroundTransparency = 1
        root.BorderSizePixel = 0
        root.Visible = false
        root.Parent = gui

        local nameLabel = Instance.new("TextLabel")
        nameLabel.Name = "NameLabel"
        nameLabel.BackgroundTransparency = 1
        nameLabel.Text = player.Name
        nameLabel.TextColor3 = PLAYER_COLOR
        nameLabel.TextStrokeTransparency = 0.65
        nameLabel.TextStrokeColor3 = Color3.fromRGB(15, 15, 15)
        nameLabel.Font = Enum.Font.GothamMedium
        nameLabel.TextSize = 15
        nameLabel.TextXAlignment = Enum.TextXAlignment.Left
        nameLabel.TextYAlignment = Enum.TextYAlignment.Bottom
        nameLabel.Parent = root

        local box = Instance.new("Frame")
        box.Name = "Box"
        box.BackgroundTransparency = 1
        box.BorderSizePixel = 0
        box.Parent = root

        local stroke = Instance.new("UIStroke")
        stroke.Color = PLAYER_COLOR
        stroke.Thickness = 1.25
        stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
        stroke.Parent = box

        local hpBg = Instance.new("Frame")
        hpBg.Name = "HpBg"
        hpBg.BackgroundColor3 = Color3.fromRGB(55, 55, 55)
        hpBg.BorderSizePixel = 0
        hpBg.Parent = root

        local hpFill = Instance.new("Frame")
        hpFill.Name = "HpFill"
        hpFill.BackgroundColor3 = Color3.fromRGB(240, 240, 240)
        hpFill.BorderSizePixel = 0
        hpFill.AnchorPoint = Vector2.new(0, 1)
        hpFill.Position = UDim2.new(0, 0, 1, 0)
        hpFill.Size = UDim2.new(1, 0, 1, 0)
        hpFill.Parent = hpBg

        local card = {
            root = root,
            nameLabel = nameLabel,
            box = box,
            hpBg = hpBg,
            hpFill = hpFill,
        }
        espCards[player.Name] = card
        return card
    end

    local function applyHighlight(player)
        if player == LocalPlayer then
            removeVisuals(player.Name)
            return
        end

        local character = player.Character
        if not character or not isMurderer(player) then
            removeVisuals(player.Name)
            return
        end

        ensureCard(player)

        local hl = highlights[player.Name]
        if not hl or hl.Parent ~= character then
            if hl then
                hl:Destroy()
            end
            hl = Instance.new("Highlight")
            hl.Name = "AdminMurdererESP"
            hl.FillColor = PLAYER_COLOR
            hl.OutlineColor = PLAYER_COLOR
            hl.FillTransparency = 0.42
            hl.OutlineTransparency = 0.25
            hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
            hl.Adornee = character
            hl.Parent = character
            highlights[player.Name] = hl
        end
    end

    local function refreshAll()
        for _, player in ipairs(Players:GetPlayers()) do
            applyHighlight(player)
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
                removeVisuals(key)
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
                    removeVisuals(key)
                else
                    playerData[key] = value
                end
            end
        end
    end

    local function getCharacterBounds(character)
        local cf, size = character:GetBoundingBox()
        local hx, hy, hz = size.X * 0.5, size.Y * 0.5, size.Z * 0.5
        local corners = {
            cf * Vector3.new(-hx, -hy, -hz),
            cf * Vector3.new(-hx, -hy,  hz),
            cf * Vector3.new(-hx,  hy, -hz),
            cf * Vector3.new(-hx,  hy,  hz),
            cf * Vector3.new( hx, -hy, -hz),
            cf * Vector3.new( hx, -hy,  hz),
            cf * Vector3.new( hx,  hy, -hz),
            cf * Vector3.new( hx,  hy,  hz),
        }

        local minX, minY = math.huge, math.huge
        local maxX, maxY = -math.huge, -math.huge
        local anyOnScreen = false

        for _, corner in ipairs(corners) do
            local screenPos, onScreen = Camera:WorldToViewportPoint(corner)
            if screenPos.Z > 0 then
                if onScreen then
                    anyOnScreen = true
                end
                if screenPos.X < minX then minX = screenPos.X end
                if screenPos.Y < minY then minY = screenPos.Y end
                if screenPos.X > maxX then maxX = screenPos.X end
                if screenPos.Y > maxY then maxY = screenPos.Y end
            end
        end

        if not anyOnScreen or minX == math.huge then
            return nil
        end

        return minX, minY, maxX, maxY
    end

    table.insert(connections, RunService.RenderStepped:Connect(function()
        Camera = workspace.CurrentCamera
        if not Camera then
            return
        end

        for playerName, card in pairs(espCards) do
            local player = Players:FindFirstChild(playerName)
            local character = player and player.Character
            local humanoid = character and character:FindFirstChildOfClass("Humanoid")

            if not player or not character or not humanoid or humanoid.Health <= 0 or not isMurderer(player) then
                card.root.Visible = false
                continue
            end

            local minX, minY, maxX, maxY = getCharacterBounds(character)
            if not minX then
                card.root.Visible = false
                continue
            end

            local width = math.max(maxX - minX, 16)
            local height = math.max(maxY - minY, 24)
            local barWidth = 5
            local barGap = 6
            local nameHeight = 20

            card.root.Visible = true
            card.root.Position = UDim2.fromOffset(minX - (barWidth + barGap), minY - nameHeight)
            card.root.Size = UDim2.fromOffset(width + barWidth + barGap, height + nameHeight)

            card.nameLabel.Position = UDim2.fromOffset(barWidth + barGap, 0)
            card.nameLabel.Size = UDim2.fromOffset(width + 80, nameHeight)

            card.box.Position = UDim2.fromOffset(barWidth + barGap, nameHeight)
            card.box.Size = UDim2.fromOffset(width, height)

            card.hpBg.Position = UDim2.fromOffset(0, nameHeight)
            card.hpBg.Size = UDim2.fromOffset(barWidth, height)

            local hpRatio = math.clamp(humanoid.Health / math.max(humanoid.MaxHealth, 1), 0, 1)
            card.hpFill.Size = UDim2.new(1, 0, hpRatio, 0)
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
            table.insert(connections, player.CharacterAdded:Connect(function()
                task.defer(applyHighlight, player)
            end))
            table.insert(connections, player.CharacterRemoving:Connect(function()
                removeVisuals(player.Name)
            end))
        end
    end

    table.insert(connections, Players.PlayerAdded:Connect(function(player)
        if player == LocalPlayer then
            return
        end
        table.insert(connections, player.CharacterAdded:Connect(function()
            task.defer(applyHighlight, player)
        end))
        table.insert(connections, player.CharacterRemoving:Connect(function()
            removeVisuals(player.Name)
        end))
        applyHighlight(player)
    end))

    table.insert(connections, Players.PlayerRemoving:Connect(function(player)
        playerData[player.Name] = nil
        playerData[tostring(player.UserId)] = nil
        removeVisuals(player.Name)
    end))

    state.murdererEspCleanup = function()
        for _, conn in ipairs(connections) do
            conn:Disconnect()
        end
        table.clear(connections)
        for key in pairs(espCards) do
            removeVisuals(key)
        end
        table.clear(playerData)
        gui:Destroy()
    end
end

MM2["MM2/Esp Sheriff Only"] = function(enabled, state)
end

MM2["gunesp"] = function(enabled, state)
end

MM2["MM2/All Cham"] = function(enabled, state)
end

MM2["MM2/Cham Murderer Only"] = function(enabled, state)
end

MM2["MM2/Cham Sheriff Only"] = function(enabled, state)
end

MM2["MM2/Cham Coins"] = function(enabled, state)
end

MM2["MM2/Cham Opacity (%)"] = function(value, state)
end

MM2["MM2/Names"] = function(enabled, state)
end

MM2["MM2/Health Bar"] = function(enabled, state)
end

MM2["MM2/Distance"] = function(enabled, state)
end

MM2["MM2/Tracers"] = function(enabled, state)
end

MM2["MM2/Render Distance"] = function(value, state)
end

-- Auto Farm
MM2["autofarm"] = function(enabled, state)
end

MM2["MM2/Reset when full"] = function(enabled, state)
end

MM2["MM2/Farm Mode"] = function(option, state)
end

MM2["MM2/Speed"] = function(value, state)
end

-- Gun
MM2["autograb"] = function(enabled, state)
end

MM2["grabgun"] = function(state)
end

MM2["MM2/Notify when dropped"] = function(enabled, state)
end

-- Round
MM2["MM2/Show Round Timer"] = function(enabled, state)
end

MM2["MM2/Notify Roles"] = function(enabled, state)
end

MM2["MM2/Teleport to Lobby"] = function(state)
end

MM2["MM2/Teleport to Map"] = function(state)
end

return MM2
