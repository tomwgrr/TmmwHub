-- La fenêtre : ouverture, fermeture, déplacement et adaptation à l'écran.
local env = ...
local RunService = game:GetService("RunService")
local Anim = if env then env.Anim else require(script.Parent.Anim)

local WIDTH, HEIGHT, TITLE = 760, 560, 32
local Window = {}

function Window.start(gui)
	local window = gui.Window
	local header = window.Shell.Body.Header
	local openButton = gui.OpenButton
	local isOpen, minimized, changeId, fit, userScale = false, false, 0, 1, 1
	local target = Vector2.zero -- décalage voulu par rapport au centre
	local shown = Vector2.zero -- décalage affiché, qui rattrape target

	local function clampTarget()
		local screen = gui.AbsoluteSize
		local maxX = math.max(0, screen.X / 2 - 60)
		local maxUp = math.max(0, (screen.Y - HEIGHT * fit) / 2)
		local maxDown = math.max(0, (screen.Y + HEIGHT * fit) / 2 - 60)
		target = Vector2.new(math.clamp(target.X, -maxX, maxX), math.clamp(target.Y, -maxUp, maxDown))
	end

	-- La fenêtre est ancrée par le haut pour se déplier vers le bas.
	local function place()
		window.Position = UDim2.new(0.5, shown.X, 0.5, shown.Y - HEIGHT * fit / 2)
	end

	local function updateFit()
		fit = math.min(userScale, gui.AbsoluteSize.X / (WIDTH + 24), gui.AbsoluteSize.Y / (HEIGHT + 24))
		window.Scale.Scale = fit
		clampTarget()
		place()
	end

	local function setOpen(value)
		isOpen = value
		changeId += 1
		local id = changeId
		if isOpen then
			minimized = false
			window.Visible = true
			Anim.tween(openButton, 0.25, { Position = UDim2.new(0.5, 0, 0, -130) })
			-- Une ligne s'étire, puis la fenêtre se déplie.
			Anim.tween(window, 0.22, { Size = UDim2.fromOffset(WIDTH, math.max(2, window.Size.Y.Offset)) }).Completed:Wait()
			if id == changeId then
				Anim.tween(window, 0.42, { Size = UDim2.fromOffset(WIDTH, HEIGHT) })
			end
		else
			Anim.tween(window, 0.24, { Size = UDim2.fromOffset(WIDTH, 2) }).Completed:Wait()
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
	end)

	gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(updateFit)
	updateFit()

	function Window.toggle()
		setOpen(not isOpen)
	end
	function Window.setScale(value)
		userScale = value
		updateFit()
	end

	-- Réduit la fenêtre à sa barre de titre, ou la redéplie.
	function Window.minimize()
		if not isOpen then
			return
		end
		minimized = not minimized
		changeId += 1
		Anim.tween(window, 0.35, { Size = UDim2.fromOffset(WIDTH, if minimized then TITLE else HEIGHT) })
	end
	window.Size = UDim2.fromOffset(0, 2)
	task.spawn(setOpen, true)
end

return Window
