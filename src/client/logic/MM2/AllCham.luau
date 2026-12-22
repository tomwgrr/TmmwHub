return function(enabled, state)
    local ReplicatedStorage = game:GetService("ReplicatedStorage")
    local Players = game:GetService("Players")
    local RunService = game:GetService("RunService")
    local LocalPlayer = Players.LocalPlayer

    if state.skeletonEspCleanup then
        state.skeletonEspCleanup()
        state.skeletonEspCleanup = nil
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
    local skeletons = {}
    local playerData = {}

    local ROLE_COLORS = {
        Murderer = Color3.fromRGB(215, 95, 100),
        Sheriff = Color3.fromRGB(70, 145, 255),
        Innocent = Color3.fromRGB(85, 215, 120),
    }
    local MAX_DISTANCE = 250
    local LINE_THICKNESS = 1.5

    local BONE_PAIRS_R15 = {
        { "Head", "UpperTorso" },
        { "UpperTorso", "LowerTorso" },
        { "UpperTorso", "LeftUpperArm" },
        { "LeftUpperArm", "LeftLowerArm" },
        { "LeftLowerArm", "LeftHand" },
        { "UpperTorso", "RightUpperArm" },
        { "RightUpperArm", "RightLowerArm" },
        { "RightLowerArm", "RightHand" },
        { "LowerTorso", "LeftUpperLeg" },
        { "LeftUpperLeg", "LeftLowerLeg" },
        { "LeftLowerLeg", "LeftFoot" },
        { "LowerTorso", "RightUpperLeg" },
        { "RightUpperLeg", "RightLowerLeg" },
        { "RightLowerLeg", "RightFoot" },
    }

    local BONE_PAIRS_R6 = {
        { "Head", "Torso" },
        { "Torso", "Left Arm" },
        { "Torso", "Right Arm" },
        { "Torso", "Left Leg" },
        { "Torso", "Right Leg" },
    }

    local playerGui = LocalPlayer:WaitForChild("PlayerGui")
    local gui = Instance.new("ScreenGui")
    gui.Name = "AdminSkeletonEspGui"
    gui.ResetOnSpawn = false
    gui.IgnoreGuiInset = true
    gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
    gui.Parent = playerGui

    local function removeSkeleton(key)
        local skel = skeletons[key]
        if skel then
            for _, line in ipairs(skel.lines) do
                line:Destroy()
            end
            skeletons[key] = nil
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
        if role == "Murderer" or role == "Sheriff" then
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

    local function getPairsForRig(character)
        if character:FindFirstChild("UpperTorso") then
            return BONE_PAIRS_R15
        end
        return BONE_PAIRS_R6
    end

    local function ensureSkeleton(player, character, role)
        local color = ROLE_COLORS[role] or ROLE_COLORS.Innocent
        local pairsList = getPairsForRig(character)
        local existing = skeletons[player.Name]

        if existing and #existing.lines == #pairsList then
            if existing.role ~= role then
                existing.role = role
                for _, line in ipairs(existing.lines) do
                    line.BackgroundColor3 = color
                end
            end
            return existing
        end

        removeSkeleton(player.Name)

        local lines = {}
        for i = 1, #pairsList do
            local line = Instance.new("Frame")
            line.Name = "Bone_" .. player.Name .. "_" .. i
            line.AnchorPoint = Vector2.new(0.5, 0.5)
            line.BackgroundColor3 = color
            line.BorderSizePixel = 0
            line.Visible = false
            line.Parent = gui
            lines[i] = line
        end

        local data = {
            lines = lines,
            role = role,
        }
        skeletons[player.Name] = data
        return data
    end

    local function bindDied(player, character)
        clearDiedConnection(player.Name)
        local humanoid = character and character:FindFirstChildOfClass("Humanoid")
        if humanoid then
            diedConnections[player.Name] = humanoid.Died:Connect(function()
                removeSkeleton(player.Name)
            end)
        end
    end

    local function applyVisuals(player)
        if player == LocalPlayer then
            removeSkeleton(player.Name)
            return
        end

        local role = getPlayerRole(player)
        local character = player.Character
        local camera = workspace.CurrentCamera
        if not role or not character or not isAlive(character) or not isInRange(character, camera) then
            removeSkeleton(player.Name)
            return
        end

        bindDied(player, character)
        ensureSkeleton(player, character, role)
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
                removeSkeleton(key)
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
                    removeSkeleton(key)
                    clearDiedConnection(key)
                else
                    playerData[key] = value
                end
            end
        end
    end

    local function drawLine(line, p1, p2)
        local dx = p2.X - p1.X
        local dy = p2.Y - p1.Y
        local dist = math.sqrt(dx * dx + dy * dy)
        if dist < 1 then
            line.Visible = false
            return
        end
        line.Visible = true
        line.Position = UDim2.fromOffset((p1.X + p2.X) * 0.5, (p1.Y + p2.Y) * 0.5)
        line.Size = UDim2.fromOffset(dist, LINE_THICKNESS)
        line.Rotation = math.deg(math.atan2(dy, dx))
    end

    table.insert(connections, RunService.RenderStepped:Connect(function()
        local camera = workspace.CurrentCamera
        if not camera then
            return
        end

        for _, player in ipairs(Players:GetPlayers()) do
            if player ~= LocalPlayer then
                local role = getPlayerRole(player)
                local character = player.Character
                if not role or not character or not isAlive(character) or not isInRange(character, camera) then
                    if skeletons[player.Name] then
                        removeSkeleton(player.Name)
                    end
                    continue
                end

                local data = ensureSkeleton(player, character, role)
                local pairsList = getPairsForRig(character)

                for i, pair in ipairs(pairsList) do
                    local line = data.lines[i]
                    local partA = character:FindFirstChild(pair[1])
                    local partB = character:FindFirstChild(pair[2])

                    if partA and partB then
                        local posA, onA = camera:WorldToViewportPoint(partA.Position)
                        local posB, onB = camera:WorldToViewportPoint(partB.Position)

                        if posA.Z > 0 and posB.Z > 0 and (onA or onB) then
                            drawLine(line, posA, posB)
                        else
                            line.Visible = false
                        end
                    else
                        line.Visible = false
                    end
                end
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
                removeSkeleton(player.Name)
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
            removeSkeleton(player.Name)
        end))
        applyVisuals(player)
    end))

    table.insert(connections, Players.PlayerRemoving:Connect(function(player)
        playerData[player.Name] = nil
        playerData[tostring(player.UserId)] = nil
        clearDiedConnection(player.Name)
        removeSkeleton(player.Name)
    end))

    state.skeletonEspCleanup = function()
        for _, conn in ipairs(connections) do
            conn:Disconnect()
        end
        table.clear(connections)
        for key in pairs(diedConnections) do
            clearDiedConnection(key)
        end
        for key in pairs(skeletons) do
            removeSkeleton(key)
        end
        table.clear(playerData)
        gui:Destroy()
    end
end
