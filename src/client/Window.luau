-- La fenêtre : ouverture, fermeture, déplacement, redimensionnement, opacité et flou.
local env = ...
local Lighting = game:GetService("Lighting")
local RunService = game:GetService("RunService")
local Anim = if env then env.Anim else require(script.Parent.Anim)

local MIN_W, MAX_W = 620, 1100
local MIN_H, MAX_H = 420, 780
local TITLE = 32
local BLUR_SIZE = 12

local Window = {}

function Window.start(gui)
	local window = gui.Window
	local shell = window.Shell
	local body = shell.Body
	local header = body.Header
	local sidebar = body.Sidebar
	local openButton = gui.OpenButton
	local resizeGrip = shell:FindFirstChild("Resize")

	local width, height = 760, 560
	local isOpen, minimized, changeId, fit, userScale = false, false, 0, 1, 1
	local opacity, blurEnabled = 1, false
	local target = Vector2.zero -- décalage voulu par rapport au centre
	local shown = Vector2.zero -- décalage affiché, qui rattrape target

	local blurEffect: BlurEffect? = nil
	local function ensureBlur(): BlurEffect
		if blurEffect and blurEffect.Parent then
			return blurEffect
		end
		local existing = Lighting:FindFirstChild("MirageBlur")
		if existing and existing:IsA("BlurEffect") then
			blurEffect = existing
		else
			local created = Instance.new("BlurEffect")
			created.Name = "MirageBlur"
			created.Size = 0
			created.Enabled = false
			created.Parent = Lighting
			blurEffect = created
		end
		return blurEffect :: BlurEffect
	end

	local function updateBlur()
		local wantBlur = blurEnabled and isOpen and not minimized
		if not wantBlur and not blurEffect then
			return
		end
		local blur = ensureBlur()
		if wantBlur then
			blur.Enabled = true
			Anim.tween(blur, 0.3, { Size = BLUR_SIZE })
		else
			local tw = Anim.tween(blur, 0.25, { Size = 0 })
			task.delay(0.26, function()
				if blurEffect and (not blurEnabled or not isOpen or minimized) then
					blurEffect.Enabled = false
				end
			end)
			local _ = tw
		end
	end

	local function applyOpacity()
		local t = 1 - opacity
		shell.BackgroundTransparency = t
		sidebar.BackgroundTransparency = math.clamp(t * 0.9, 0, 0.65)
		header.BackgroundTransparency = math.clamp(t * 0.75, 0, 0.55)
	end

	local function clampTarget()
		local screen = gui.AbsoluteSize
		local maxX = math.max(0, screen.X / 2 - 60)
		local maxUp = math.max(0, (screen.Y - height * fit) / 2)
		local maxDown = math.max(0, (screen.Y + height * fit) / 2 - 60)
		target = Vector2.new(math.clamp(target.X, -maxX, maxX), math.clamp(target.Y, -maxUp, maxDown))
	end

	-- La fenêtre est ancrée par le haut pour se déplier vers le bas.
	local function place()
		window.Position = UDim2.new(0.5, shown.X, 0.5, shown.Y - height * fit / 2)
	end

	local function updateFit()
		fit = math.min(userScale, gui.AbsoluteSize.X / (width + 24), gui.AbsoluteSize.Y / (height + 24))
		window.Scale.Scale = fit
		clampTarget()
		place()
	end

	local function setOpen(value)
		isOpen = value
		changeId += 1
		local id = changeId
		updateBlur()
		if isOpen then
			minimized = false
			window.Visible = true
			Anim.tween(openButton, 0.25, { Position = UDim2.new(0.5, 0, 0, -130) })
			-- Une ligne s'étire, puis la fenêtre se déplie.
			Anim.tween(window, 0.22, { Size = UDim2.fromOffset(width, math.max(2, window.Size.Y.Offset)) }).Completed:Wait()
			if id == changeId then
				Anim.tween(window, 0.42, { Size = UDim2.fromOffset(width, height) })
			end
		else
			Anim.tween(window, 0.24, { Size = UDim2.fromOffset(width, 2) }).Completed:Wait()
			if id ~= changeId then
				return
			end
			Anim.tween(window, 0.18, { Size = UDim2.fromOffset(0, 2) }).Completed:Wait()
			if id == changeId then
				window.Visible = false
				Anim.tween(openButton, 0.35, { Position = UDim2.new(0.5, 0, 0, 10) })
			end
		end
	end

	local dragFrom, targetFrom
	header.Drag.DragStart:Connect(function(position)
		dragFrom, targetFrom = Vector2.new(position.X, position.Y), target
	end)
	header.Drag.DragContinue:Connect(function(position)
		target = targetFrom + Vector2.new(position.X, position.Y) - dragFrom
		clampTarget()
	end)

	-- Redimensionnement libre par le coin en bas à droite
	if resizeGrip and resizeGrip:FindFirstChild("Drag") then
		local rStart, wStart, hStart
		resizeGrip.Drag.DragStart:Connect(function(position)
			if minimized then
				return
			end
			rStart = Vector2.new(position.X, position.Y)
			wStart, hStart = width, height
		end)
		resizeGrip.Drag.DragContinue:Connect(function(position)
			if not rStart or minimized then
				return
			end
			local delta = (Vector2.new(position.X, position.Y) - rStart) / math.max(fit, 0.2)
			width = math.clamp(math.round(wStart + delta.X), MIN_W, MAX_W)
			height = math.clamp(math.round(hStart + delta.Y), MIN_H, MAX_H)
			body.Size = UDim2.fromOffset(width, height)
			window.Size = UDim2.fromOffset(width, height)
			updateFit()
		end)
		resizeGrip.Drag.DragEnd:Connect(function()
			rStart = nil
		end)
	end

	local renderConn = RunService.RenderStepped:Connect(function(dt)
		if shown ~= target then
			shown = shown:Lerp(target, 1 - math.exp(-22 * dt))
			if (shown - target).Magnitude < 0.3 then
				shown = target
			end
			place()
		end
	end)
	gui.Destroying:Connect(function()
		renderConn:Disconnect()
		if blurEffect then
			blurEffect:Destroy()
			blurEffect = nil
		end
	end)

	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(updateFit)
	updateFit()
	applyOpacity()

	function Window.isOpen()
		return isOpen and not minimized
	end
	function Window.toggle()
		setOpen(not isOpen)
	end
	function Window.setScale(value)
		userScale = value
		updateFit()
	end
	function Window.setOpacity(value)
		opacity = math.clamp(value, 0.5, 1)
		applyOpacity()
	end
	function Window.setBlur(enabled)
		blurEnabled = enabled == true
		updateBlur()
	end

	-- Réduit la fenêtre à sa barre de titre, ou la redéplie.
	function Window.minimize()
		if not isOpen then
			return
		end
		minimized = not minimized
		changeId += 1
		updateBlur()
		Anim.tween(window, 0.35, { Size = UDim2.fromOffset(width, if minimized then TITLE else height) })
	end
	window.Size = UDim2.fromOffset(0, 2)
	task.spawn(setOpen, true)
end

return Window
