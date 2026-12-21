-- Aperçu : une copie de ton avatar dans un ViewportFrame, avec les repères par-dessus.
local env = ...
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Anim = if env then env.Anim else require(script.Parent.Anim)
local Theme = if env then env.Theme else require(script.Parent.Theme)

local Preview = {}
local state = {}
local frame
local roleColor -- couleur du rôle affiché, sinon celle du thème
local cycleId = 0
local chamOpacity = 0.7

-- Chaque repère a sa propre animation d'apparition.
local show = {
	Box = function(on, t)
		Anim.tween(frame.Box, t, { Size = if on then UDim2.fromOffset(130, 200) else UDim2.fromOffset(160, 230) })
		Anim.tween(frame.Box.Line, t, { Transparency = if on then 0 else 1 })
	end,
	PlayerName = function(on, t)
		Anim.tween(frame.PlayerName, t, { TextTransparency = if on then 0 else 1 })
	end,
	Distance = function(on, t)
		Anim.tween(frame.Distance, t, { TextTransparency = if on then 0 else 1 })
	end,
	Health = function(on, t)
		Anim.tween(frame.Health, t, { Size = UDim2.fromOffset(4, if on then 200 else 0) })
	end,
	Chams = function(on, t)
		-- Teinte l'avatar avec la couleur du rôle.
		local color = if on then Color3.new(1, 1, 1):Lerp(roleColor or Theme.accent, chamOpacity) else Color3.new(1, 1, 1)
		Anim.tween(frame.View, t, { ImageColor3 = color })
	end,
	Gun = function(on, t)
		local transparency = if on then 0 else 1
		Anim.tween(frame.Gun.Line, t, { Transparency = transparency })
		Anim.tween(frame.Gun.Barrel, t, { BackgroundTransparency = transparency })
		Anim.tween(frame.Gun.Grip, t, { BackgroundTransparency = transparency })
		Anim.tween(frame.Gun.Tag, t, { TextTransparency = transparency })
	end,
	Tracer = function(on, t)
		Anim.tween(frame.Tracer, t, { Size = UDim2.fromOffset(1, if on then 45 else 0) })
	end,
}

function Preview.set(name, on, instant)
	state[name] = on
	if frame then
		show[name](on, if instant then 0 else 0.35)
	end
end

local function paint(t)
	local color = roleColor or Theme.accent
	Anim.tween(frame.Box.Line, t, { Color = color })
	Anim.tween(frame.Tracer, t, { BackgroundColor3 = color })
	Anim.tween(frame.PlayerName, t, { TextColor3 = roleColor or Theme.text })
	show.Chams(state.Chams == true, t)
end

function Preview.setChamOpacity(value)
	chamOpacity = value
	if frame then
		show.Chams(state.Chams == true, 0.2)
	end
end

-- Une couleur : fixe. Plusieurs : l'aperçu passe de l'une à l'autre. Aucune : couleur du thème.
function Preview.setColors(colors, index)
	cycleId += 1
	local id = cycleId
	local function applyColor()
		roleColor = colors[index]
		if frame then
			paint(0.35)
		end
	end
	applyColor()
	if #colors < 2 then
		return
	end
	task.spawn(function()
		while true do
			task.wait(1.6)
			if id ~= cycleId or (frame and not frame.Parent) then
				return
			end
			index = index % #colors + 1
			applyColor()
		end
	end)
end

local function loadAvatar(world)
	local player = Players.LocalPlayer
	local character = player.Character or player.CharacterAdded:Wait()
	local humanoid = character:WaitForChild("Humanoid", 10)
	if not humanoid then
		return nil
	end
	local deadline = os.clock() + 10
	while not player:HasAppearanceLoaded() and os.clock() < deadline do
		task.wait(0.1)
	end

	local archivable = character.Archivable
	character.Archivable = true
	local copy = character:Clone()
	character.Archivable = archivable
	if not copy then
		return nil
	end
	for _, item in copy:GetDescendants() do
		if item:IsA("LuaSourceContainer") or item:IsA("ForceField") or item:IsA("Sound") then
			item:Destroy()
		end
	end
	local root = copy:FindFirstChild("HumanoidRootPart")
	if not root then
		return nil
	end
	root.Anchored = true
	copy:PivotTo(CFrame.new())
	copy.Parent = world

	local copyHumanoid = copy.Humanoid
	copyHumanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	local idle = Instance.new("Animation")
	idle.AnimationId = if copyHumanoid.RigType == Enum.HumanoidRigType.R15 then "rbxassetid://507766388" else "rbxassetid://180435571"
	local animator = copyHumanoid:FindFirstChildOfClass("Animator") or Instance.new("Animator", copyHumanoid)
	pcall(function()
		local track = animator:LoadAnimation(idle)
		track.Looped = true
		track:Play()
	end)
	return copy
end

function Preview.start(row)
	frame = row
	frame.PlayerName.Text = Players.LocalPlayer.DisplayName
	for name in show do
		Preview.set(name, state[name] == true, true)
	end
	Theme.onAccent(function()
		paint(0)
	end)

	-- Fausse barre de vie qui varie
	task.spawn(function()
		while frame.Parent do
			Anim.tween(frame.Health.Fill, 0.8, { Size = UDim2.fromScale(1, math.random(35, 100) / 100) })
			task.wait(2.2)
		end
	end)

	task.spawn(function()
		local view = frame.View
		local copy = loadAvatar(view.World)
		if not copy then
			return
		end
		local camera = Instance.new("Camera")
		camera.FieldOfView = 30
		camera.Parent = view
		view.CurrentCamera = camera

		local box, size = copy:GetBoundingBox()
		local center = box.Position
		local distance = size.Y * 1.5 / (2 * math.tan(math.rad(15)))
		local angle, dragging, lastX = 0.4, false, 0
		view.Drag.DragStart:Connect(function(position)
			dragging, lastX = true, position.X
		end)
		view.Drag.DragContinue:Connect(function(position)
			angle -= (position.X - lastX) * 0.012
			lastX = position.X
		end)
		view.Drag.DragEnd:Connect(function()
			dragging = false
		end)
		local renderConn = RunService.RenderStepped:Connect(function(dt)
			if not dragging then
				angle += dt * 0.35
			end
			local offset = CFrame.Angles(0, angle, 0) * Vector3.new(0, 0, -distance)
			camera.CFrame = CFrame.lookAt(center + offset, center)
		end)
		frame.Destroying:Connect(function()
			renderConn:Disconnect()
		end)
		Anim.tween(view, 0.5, { ImageTransparency = 0 })
	end)
end

return Preview
