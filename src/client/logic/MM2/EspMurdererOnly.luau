return function(enabled, state)
    local ReplicatedStorage = game:GetService("ReplicatedStorage")
    local Players = game:GetService("Players")
    local RunService = game:GetService("RunService")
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
    local diedConnections = {}
    local highlights = {}
    local espBoxes = {}
    local playerData = {}

    local BOX_COLOR = Color3.fromRGB(215, 95, 100)
    local MAX_DISTANCE = 250 -- portée max en studs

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
        local boxData = espBoxes[key]
        if boxData then
            boxData.box:Destroy()
            espBoxes[key] = nil
        end
    end

    local function clearDiedConnection(key)
        local conn = diedConnections[key]
        if conn then
            conn:Disconnect()
            diedConnections[key] = nil
        end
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

    local function ensureBox(player)
        if espBoxes[player.Name] then
            return espBoxes[player.Name]
        end

        local box = Instance.new("Frame")
        box.Name = "EspBox_" .. player.Name
        box.BackgroundColor3 = Color3.fromRGB(20, 20, 20)
        box.BackgroundTransparency = 0.9
        box.BorderSizePixel = 0
        box.Visible = false
        box.Parent = gui

        local stroke = Instance.new("UIStroke")
        stroke.Color = BOX_COLOR
        stroke.Thickness = 1
        stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
        stroke.Parent = box

        local data = {
            box = box,
        }
        espBoxes[player.Name] = data
        return data
    end

    local function bindDied(player, character)
        clearDiedConnection(player.Name)
        local humanoid = character and character:FindFirstChildOfClass("Humanoid")
        if humanoid then
            diedConnections[player.Name] = humanoid.Died:Connect(function()
                removeVisuals(player.Name)
            end)
        end
    end

    local function applyVisuals(player)
        if player == LocalPlayer then
            removeVisuals(player.Name)
            return
        end

        local character = player.Character
        local camera = workspace.CurrentCamera
        if not character or not isMurderer(player) or not isAlive(character) or not isInRange(character, camera) then
            removeVisuals(player.Name)
            return
        end

        bindDied(player, character)
        ensureBox(player)

        local hl = highlights[player.Name]
        if not hl or hl.Parent ~= character then
            if hl then
                hl:Destroy()
            end
            hl = Instance.new("Highlight")
            hl.Name = "AdminMurdererChams"
            hl.FillColor = BOX_COLOR
            hl.OutlineColor = BOX_COLOR
            hl.FillTransparency = 0.35
            hl.OutlineTransparency = 1
            hl.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
            hl.Adornee = character
            hl.Parent = character
            highlights[player.Name] = hl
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
                removeVisuals(key)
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
                    removeVisuals(key)
                    clearDiedConnection(key)
                else
                    playerData[key] = value
                end
            end
        end
    end

    local function getCharacterBounds(character, camera)
        local root = character:FindFirstChild("HumanoidRootPart") or character.PrimaryPart
        if not root then
            return nil
        end

        local head = character:FindFirstChild("Head")
        local topPos = (head and head.Position + Vector3.new(0, head.Size.Y * 0.65, 0))
            or (root.Position + Vector3.new(0, 2.5, 0))
        local bottomPos = root.Position - Vector3.new(0, 3.0, 0)

        local topScreen, topOnScreen = camera:WorldToViewportPoint(topPos)
        local bottomScreen, bottomOnScreen = camera:WorldToViewportPoint(bottomPos)

        if topScreen.Z <= 0 or bottomScreen.Z <= 0 then
            return nil
        end
        if not topOnScreen and not bottomOnScreen then
            return nil
        end

        local height = math.abs(bottomScreen.Y - topScreen.Y)
        if height < 4 then
            return nil
        end

        local width = height * 0.58
        local centerX = (topScreen.X + bottomScreen.X) * 0.5
        local minY = math.min(topScreen.Y, bottomScreen.Y)
        local maxY = math.max(topScreen.Y, bottomScreen.Y)
        local minX = centerX - width * 0.5
        local maxX = centerX + width * 0.5

        return minX, minY, maxX, maxY
    end

    table.insert(connections, RunService.RenderStepped:Connect(function()
        local camera = workspace.CurrentCamera
        if not camera then
            return
        end

        for _, player in ipairs(Players:GetPlayers()) do
            if player ~= LocalPlayer then
                local character = player.Character
                if not character or not isMurderer(player) or not isAlive(character) or not isInRange(character, camera) then
                    if espBoxes[player.Name] or highlights[player.Name] then
                        removeVisuals(player.Name)
                    end
                    continue
                end

                if not espBoxes[player.Name] or not highlights[player.Name] then
                    applyVisuals(player)
                end

                local data = espBoxes[player.Name]
                if not data then
                    continue
                end

                local minX, minY, maxX, maxY = getCharacterBounds(character, camera)
                if not minX then
                    data.box.Visible = false
                    continue
                end

                local width = math.max(maxX - minX, 16)
                local height = math.max(maxY - minY, 24)

                data.box.Visible = true
                data.box.Position = UDim2.fromOffset(minX, minY)
                data.box.Size = UDim2.fromOffset(width, height)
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
                removeVisuals(player.Name)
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
            removeVisuals(player.Name)
        end))
        applyVisuals(player)
    end))

    table.insert(connections, Players.PlayerRemoving:Connect(function(player)
        playerData[player.Name] = nil
        playerData[tostring(player.UserId)] = nil
        clearDiedConnection(player.Name)
        removeVisuals(player.Name)
    end))

    state.murdererEspCleanup = function()
        for _, conn in ipairs(connections) do
            conn:Disconnect()
        end
        table.clear(connections)
        for key in pairs(diedConnections) do
            clearDiedConnection(key)
        end
        for key in pairs(espBoxes) do
            removeVisuals(key)
        end
        for key in pairs(highlights) do
            removeVisuals(key)
        end
        table.clear(playerData)
        gui:Destroy()
    end
end
